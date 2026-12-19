# RatOS Beyin kurulumu (Windows).
# Klonladigin klasorde bir kez calistir:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\kur.ps1
# Python 3.11+ bulur ve asil kurulumu yapan .claude\scripts\ratos_kur.py'yi calistirir.

$ErrorActionPreference = 'Stop'

function Find-Python {
  foreach ($v in '3.13', '3.12', '3.11') {
    try {
      $exe = & py "-$v" -c "import sys; print(sys.executable)" 2>$null
      if ($LASTEXITCODE -eq 0 -and $exe) { return $exe.Trim() }
    } catch {}
  }
  foreach ($name in 'python', 'python3') {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) {
      try {
        $ok = & $cmd.Source -c "import sys; print(sys.version_info >= (3, 11))" 2>$null
        if ($ok -eq 'True') { return (& $cmd.Source -c "import sys; print(sys.executable)").Trim() }
      } catch {}
    }
  }
  return $null
}

$Python = Find-Python
if (-not $Python) {
  Write-Host "Python 3.11 veya ustu bulunamadi. https://www.python.org/downloads/ adresinden kur, sonra tekrar calistir." -ForegroundColor Red
  exit 1
}
Write-Host "Python: $Python"
& $Python (Join-Path $PSScriptRoot '.claude\scripts\ratos_kur.py')
exit $LASTEXITCODE
