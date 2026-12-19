# pas.ps1 — kullanıcı "bunu opencode'a pasla" dediginde calisan sey.
#
# Davranis:
#   1. Acik bir opencode TUI'si var mi diye bakar (port 4096).
#   2. Varsa: isi O pencereye gonderir. Kullanıcı orada calismasini izler,
#      isterse ustune yazmaya devam eder, model degistirir.
#   3. Yoksa: vault'ta YENI bir opencode TUI acar (gercek arayuz, yazilabilir),
#      ayaga kalkmasini bekler, sonra isi ona gonderir.
#
# Yani her durumda kullanicinin onunde CALISAN BIR OPENCODE olur — cikti basip
# olen bir terminal degil.
#
# Kullanim:
#   .\pas.ps1 -Text "gorev"
#   .\pas.ps1 -File ".claude\handoff\GOREV-x.md"

param(
  [string]$Text,
  [string]$File,
  [int]$Port = 4096,
  [string]$WorkDir = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
  [int]$StartTimeoutSec = 90
)

$ErrorActionPreference = "Stop"
$base    = "http://127.0.0.1:$Port"
$bridge  = Join-Path $PSScriptRoot "pas-pencere.ps1"
$opencode = "$env:APPDATA\npm\opencode.cmd"   # .ps1 shim argumanlari bozuyor

if ($File) {
  if (-not (Test-Path $File)) { Write-Host "HATA: Gorev dosyasi yok: $File"; exit 2 }
  $Text = "Su dosyayi oku ve icindeki gorevi yap: $((Resolve-Path $File).Path)"
}
if (-not $Text) { Write-Host "HATA: -Text veya -File vermelisin."; exit 2 }

function Test-Port([int]$p) {
  try { Invoke-RestMethod "http://127.0.0.1:$p/api/session/active" -TimeoutSec 4 | Out-Null; return $true }
  catch { return $false }
}

# Birden fazla opencode penceresi acik olabilir; profil sirayla 4096..4099 verir.
function Find-Window {
  foreach ($p in 4096..4099) { if (Test-Port $p) { return $p } }
  return 0
}

function Test-Window { return (Test-Port $Port) }

# --- 1. Acik pencere var mi? ---
$found = Find-Window
if ($found -ne 0) {
  $Port = $found
  $base = "http://127.0.0.1:$Port"
  Write-Host "Acik opencode penceresi bulundu (port $Port) - is oraya gonderiliyor."
} else {
  Write-Host "Acik pencere yok. Yeni opencode aciliyor (vault: $WorkDir)..."

  # Gercek TUI: kendi konsol penceresinde, yazilabilir, model degistirilebilir.
  # --port veriyoruz ki disaridan is gonderilebilsin.
  Start-Process -FilePath "cmd.exe" `
    -ArgumentList @("/c", "start", "`"RatOS - opencode`"", "cmd", "/k", "`"$opencode`" --port $Port") `
    -WorkingDirectory $WorkDir

  # Ayaga kalkmasini bekle
  $deadline = (Get-Date).AddSeconds($StartTimeoutSec)
  $up = $false
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 3
    if (Test-Window) { $up = $true; break }
  }
  if (-not $up) {
    Write-Host "opencode $StartTimeoutSec saniyede ayaga kalkmadi."
    Write-Host "Pencere acildi ama port $Port cevap vermiyor - isi elle yapistirman gerekebilir."
    exit 4
  }
  Write-Host "opencode hazir (port $Port)."
}

# --- 2. Isi gonder ---
& $bridge -Text $Text -Port $Port
$code = $LASTEXITCODE
if ($code -eq 0) {
  Write-Host ""
  Write-Host "Gonderildi. opencode penceresinde calisiyor - oradan takip et."
}
exit $code
