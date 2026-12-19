# SessionEnd / PreCompact hook: hand the transcript to the background summarizer.
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
# The hook itself must be fast: it only parks stdin on disk and detaches python.
param([ValidateSet('sessionend','precompact')][string]$Reason = 'sessionend')

$ErrorActionPreference = 'SilentlyContinue'

# Recursion guard: the background summarizer calls `claude -p` itself. Without
# this, that call would re-fire the hooks and the brain would eat its own tail.
if ($env:BEYIN_INVOKED_BY) { exit 0 }

# PowerShell 5.1 writes stdout through the console code page (cp857/cp1254 here),
# but Claude Code reads hook output as UTF-8. Anything Turkish coming out of a
# vault .md file would arrive mangled. Bypass the PS encoder and put real UTF-8
# bytes on the pipe.
function Emit-Utf8([string]$json) {
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $out = [System.Console]::OpenStandardOutput()
  $out.Write($bytes, 0, $bytes.Length)
  $out.Flush()
}

$VaultDir  = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$ScriptDir = Join-Path $VaultDir ".claude\scripts"
$StateDir  = Join-Path $ScriptDir ".state"
$FlushPy   = Join-Path $ScriptDir "flush.py"
if (-not (Test-Path -LiteralPath $FlushPy)) { exit 0 }
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null

# Read the hook payload as raw bytes. Never decode: it is UTF-8 JSON and the
# PS 5.1 console decoder would corrupt every non-ASCII character in the paths.
$bytes = $null
try {
  $in = [System.Console]::OpenStandardInput()
  $ms  = New-Object System.IO.MemoryStream
  $buf = New-Object byte[] 8192
  while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $ms.Write($buf, 0, $n) }
  $bytes = $ms.ToArray()
  $ms.Dispose()
} catch { $bytes = $null }
if (-not $bytes -or $bytes.Length -eq 0) { exit 0 }

$HookIn = Join-Path $StateDir ("hookin-{0}.json" -f $PID)
try { [System.IO.File]::WriteAllBytes($HookIn, $bytes) } catch { exit 0 }

# Prefer the real CPython install over the WindowsApps stub, and prefer
# pythonw.exe so no console window flashes on session exit. flush.py passes
# its own sys.executable down to compile.py, so this choice propagates.
$py = $null
foreach ($c in (Get-Command python.exe -All -CommandType Application)) {
  if ($c.Source -notlike '*WindowsApps*') { $py = $c.Source; break }
}
if (-not $py) { $py = (Get-Command python.exe -CommandType Application | Select-Object -First 1).Source }
if (-not $py) {
  # Mirror the upstream marker so beyin-doktor can name the real fault.
  Set-Content -Encoding utf8 -Path (Join-Path $StateDir "python3-missing") `
    -Value ((Get-Date).ToString('s') + " python.exe PATH uzerinde bulunamadi")
  Remove-Item -LiteralPath $HookIn -Force
  $msg = "Beyin arka plan ozeti baslatilamadi: python bulunamadi. /beyin-doktor calistir."
  $ev  = if ($Reason -eq 'precompact') { 'PreCompact' } else { 'SessionEnd' }
  Emit-Utf8 (@{ hookSpecificOutput = @{ hookEventName = $ev; additionalContext = $msg } } |
    ConvertTo-Json -Compress -Depth 5)
  exit 0
}
$pyw = Join-Path (Split-Path $py -Parent) "pythonw.exe"
if (Test-Path -LiteralPath $pyw) { $py = $pyw }

$argList = @("`"$FlushPy`"", "--hook-input", "`"$HookIn`"")
if ($Reason -eq 'precompact') { $argList += @("--reason", "precompact") }

try {
  Start-Process -FilePath $py -ArgumentList $argList -WindowStyle Hidden `
    -WorkingDirectory $VaultDir | Out-Null
} catch {
  Remove-Item -LiteralPath $HookIn -Force
}
exit 0
