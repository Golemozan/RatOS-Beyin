# RatOS Codex integration checks. Read-only: does not create or modify files.
[CmdletBinding()]
param(
  [switch]$SkipCli
)

$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$script:Passed = 0
$script:Failed = 0

function Pass([string]$Message) {
  $script:Passed++
  Write-Host "PASS  $Message"
}

function Fail([string]$Message) {
  $script:Failed++
  Write-Host "FAIL  $Message"
}

function Assert-True([bool]$Condition, [string]$Message) {
  if ($Condition) { Pass $Message } else { Fail $Message }
}

Push-Location $root
try {
  Assert-True (Test-Path -LiteralPath 'AGENTS.md' -PathType Leaf) 'AGENTS.md exists'

  $settingsPath = '.claude/settings.json'
  try {
    $settings = Get-Content -LiteralPath $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Pass "$settingsPath is valid JSON"
  } catch {
    Fail "$settingsPath is valid JSON: $($_.Exception.Message)"
    $settings = $null
  }

  if ($settings) {
    foreach ($hookGroup in $settings.hooks.PSObject.Properties) {
      foreach ($entry in $hookGroup.Value) {
        foreach ($hook in $entry.hooks) {
          $matches = [regex]::Matches($hook.command, '\.claude\\(?:hooks|scripts)\\[^" ]+\.ps1')
          foreach ($match in $matches) {
            $relative = $match.Value -replace '\\', [IO.Path]::DirectorySeparatorChar
            Assert-True (Test-Path -LiteralPath $relative -PathType Leaf) "hook target exists: $relative"
          }
        }
      }
    }
  }

  $powerShellFiles = @(
    '.claude/hooks/session-start.ps1',
    '.claude/hooks/handoff-codex.ps1',
    '.claude/hooks/mem0-refresh.ps1',
    '.claude/scripts/pas-codex.ps1',
    '.claude/scripts/test-codex-integration.ps1'
  )
  foreach ($file in $powerShellFiles) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
      Fail "PowerShell file exists: $file"
      continue
    }
    $tokens = $null
    $errors = $null
    [Management.Automation.Language.Parser]::ParseFile(
      (Resolve-Path -LiteralPath $file), [ref]$tokens, [ref]$errors
    ) | Out-Null
    Assert-True ($errors.Count -eq 0) "PowerShell parses: $file"
  }

  foreach ($runner in @('.claude/hooks/handoff-codex.ps1', '.claude/scripts/pas-codex.ps1')) {
    $runnerRaw = Get-Content -LiteralPath $runner -Raw -Encoding UTF8
    Assert-True ($runnerRaw -match '@\("-a",\s*"never",\s*"exec"') "approval flag precedes exec: $runner"
  }

  $bridgeCount = 0
  Get-ChildItem -LiteralPath '.agents/skills' -Directory | ForEach-Object {
    $skillPath = Join-Path $_.FullName 'SKILL.md'
    if (-not (Test-Path -LiteralPath $skillPath -PathType Leaf)) { return }
    $raw = Get-Content -LiteralPath $skillPath -Raw -Encoding UTF8
    # Bridge skills are identified by their canonical Claude skill reference;
    # avoid locale-dependent matching on the Turkish heading in Windows PS 5.1.
    if ($raw -notmatch '\.claude/skills/') { return }

    $bridgeCount++
    $escapedName = [regex]::Escape($_.Name)
    $namePattern = '(?m)^name:\s*["'']?{0}["'']?\s*$' -f $escapedName
    Assert-True ($raw -match $namePattern) "skill name matches directory: $($_.Name)"

    $yamlPath = Join-Path $_.FullName 'agents/openai.yaml'
    Assert-True (Test-Path -LiteralPath $yamlPath -PathType Leaf) "skill metadata exists: $($_.Name)"
    if (Test-Path -LiteralPath $yamlPath -PathType Leaf) {
      $yaml = Get-Content -LiteralPath $yamlPath -Raw -Encoding UTF8
      Assert-True ($yaml -match '(?m)^interface:\s*$') "skill metadata has interface: $($_.Name)"
      Assert-True ($yaml -match '(?m)^\s+display_name:\s*\S') "skill metadata has display_name: $($_.Name)"
      Assert-True ($yaml -match '(?m)^\s+short_description:\s*\S') "skill metadata has short_description: $($_.Name)"
      Assert-True ($yaml -match '(?m)^\s+default_prompt:\s*\S') "skill metadata has default_prompt: $($_.Name)"
      Assert-True ($yaml -match ('\$' + $escapedName + '(?:\s|\W|$)')) "default prompt invokes skill: $($_.Name)"
    }

    if ($raw -match '`(\.\./\.\./\.\./\.claude/skills/[^`]+\.md)`') {
      $canonical = [IO.Path]::GetFullPath((Join-Path $_.FullName $Matches[1]))
      Assert-True (Test-Path -LiteralPath $canonical -PathType Leaf) "canonical skill exists: $($_.Name)"
    } else {
      Fail "canonical skill reference found: $($_.Name)"
    }
  }
  Assert-True ($bridgeCount -gt 0) "Codex bridge skills discovered ($bridgeCount)"

  foreach ($ignoredPath in @('.build/', 'tmp/', '.codex/context-rehberi/')) {
    & git check-ignore -q -- $ignoredPath
    Assert-True ($LASTEXITCODE -eq 0) "git ignores $ignoredPath"
  }

  if (-not $SkipCli) {
    $codex = Join-Path $env:APPDATA 'npm\codex.cmd'
    Assert-True (Test-Path -LiteralPath $codex -PathType Leaf) "Codex CLI exists: $codex"
    if (Test-Path -LiteralPath $codex -PathType Leaf) {
      $topHelp = (& $codex --help 2>&1) -join "`n"
      Assert-True ($LASTEXITCODE -eq 0) 'codex --help succeeds'
      Assert-True ($topHelp -match '--ask-for-approval') 'Codex CLI supports --ask-for-approval'

      $execHelp = (& $codex -a never exec --help 2>&1) -join "`n"
      Assert-True ($LASTEXITCODE -eq 0) 'codex -a never exec --help succeeds'
      Assert-True ($execHelp -match '--sandbox') 'Codex CLI supports --sandbox'
      Assert-True ($execHelp -match '--output-last-message') 'Codex CLI supports --output-last-message'
    }
  }
} finally {
  Pop-Location
}

Write-Host ""
Write-Host "Result: $($script:Passed) passed, $($script:Failed) failed"
if ($script:Failed -gt 0) { exit 1 }
exit 0
