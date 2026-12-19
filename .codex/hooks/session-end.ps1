# SessionEnd hook: if a real session ended without a memory write, leave a reflection marker
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
$ErrorActionPreference = 'SilentlyContinue'
# Recursion guard: the v2 background summarizer/compiler call `claude -p`.
# Without this, that call could re-fire this hook from inside itself.
if ($env:BEYIN_INVOKED_BY) { exit 0 }
$VaultDir = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$MemDir   = (Get-ChildItem -LiteralPath $VaultDir -Directory | Where-Object { $_.Name -like '*850-Echo' } | Select-Object -First 1).FullName
$StateDir = Join-Path $PSScriptRoot ".state"
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null

$start = 0
$startFile = Join-Path $StateDir "session_start_time"
if (Test-Path $startFile) { $start = [long](Get-Content -Raw $startFile) }

$prompts = 0
$countFile = Join-Path $StateDir "prompt_count"
if (Test-Path $countFile) { $prompts = [int](Get-Content -Raw $countFile) }

$modified = 0
if ($MemDir) {
  $lastFile = Join-Path $MemDir "Last-Session.md"
  if (Test-Path $lastFile) {
    $fm = [DateTimeOffset]((Get-Item $lastFile).LastWriteTimeUtc).ToUnixTimeSeconds()
    if ($fm -gt $start) { $modified = 1 }
  }
}

if ($prompts -ge 5 -and $modified -eq 0) {
  $stamp = (Get-Date -Format "yyyy-MM-dd HH:mm")
  "Oturum hafiza guncellemeden bitti. Prompt: $prompts. $stamp" | Out-File -Encoding utf8 (Join-Path $StateDir "needs_reflection")
}

Remove-Item (Join-Path $StateDir "session_start_time") -Force
Remove-Item (Join-Path $StateDir "prompt_count") -Force
exit 0
