# Stop hook: bridge guard.
# Oturum bitmeden once Last-Session.md guncel mi diye bakar. Vault'ta Last-Session'dan
# daha yeni degismis bir dosya varsa bir kez blokla ve Echo'ya yazdir.
# Oturum basina EN FAZLA BIR KEZ bloklar - sonsuz donguye girmez.
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
$ErrorActionPreference = 'SilentlyContinue'

$raw = [Console]::In.ReadToEnd()
$sessionId = 'unknown'
$stopActive = $false
try {
  $j = $raw | ConvertFrom-Json
  if ($j.session_id)       { $sessionId  = $j.session_id }
  if ($j.stop_hook_active) { $stopActive = [bool]$j.stop_hook_active }
} catch { }

# Zaten bu hook yuzunden devam ediyorsak bir daha blokla ma.
if ($stopActive) { exit 0 }

$root = $env:CLAUDE_PROJECT_DIR
if (-not $root) { $root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent }

# Klasor adi emoji ile basliyor; kod noktasindan uretiliyor ki kaynak ASCII kalsin.
$echoDir = [char]::ConvertFromUtf32(0x1F52E) + " 850-Echo"
$bridge = Join-Path $root (Join-Path $echoDir "Last-Session.md")
if (-not (Test-Path $bridge)) {
  $bridge = (Get-ChildItem -Path $root -Filter "Last-Session.md" -Recurse -File |
             Select-Object -First 1).FullName
}
if (-not $bridge -or -not (Test-Path $bridge)) { exit 0 }

# Oturum basina tek atis.
$StateDir = Join-Path $PSScriptRoot ".state"
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
$firedFile = Join-Path $StateDir ("bridge_fired_" + ($sessionId -replace '[^A-Za-z0-9]', '_'))
if (Test-Path $firedFile) { exit 0 }

$bridgeTime = (Get-Item $bridge).LastWriteTime

# Vault icinde degismis is dosyalarini tara. Alt proje repolari ve gurultu haric.
$newer = Get-ChildItem -Path $root -Recurse -File -Include *.md,*.ps1,*.js,*.json |
  Where-Object {
    $_.FullName -notmatch '\\\.git\\' -and
    $_.FullName -notmatch '\\node_modules\\' -and
    $_.FullName -notmatch '\\\.state\\' -and
    $_.FullName -notmatch '\\bin\\' -and
    $_.FullName -notmatch '\\obj\\' -and
    $_.FullName -ne $bridge -and
    $_.LastWriteTime -gt $bridgeTime
  } | Select-Object -First 6

if ($newer.Count -eq 0) { exit 0 }

"fired" | Out-File -Encoding utf8 $firedFile

$names = ($newer | ForEach-Object { $_.Name }) -join ", "
$reason = @(
  "[BRIDGE GUARD] Last-Session.md bu oturumdaki isten daha eski.",
  "Bridge zamani: $($bridgeTime.ToString('HH:mm')). Daha yeni degismis dosyalar: $names",
  "",
  "Bitirmeden once:",
  "  1. 850-Echo/Last-Session.md - 4 bolumluk sablonu koruyarak bu oturumu yaz (~30 satir).",
  "  2. 850-Echo/Threads.md - biten thread'i Closed'a TASI, status degistirmek yetmez.",
  "  3. Onemli bir karar/kilometre tasi varsa Journal.md'ye kisa bir giris.",
  "",
  "Bu bir oneri degil - Kullanicinin surekli tekrarlamak zorunda kaldigi is bu.",
  "Yazdiktan sonra normal sekilde bitir; bu kontrol oturum basina bir kez calisir."
) -join "`n"

@{ decision = "block"; reason = $reason } | ConvertTo-Json -Compress -Depth 5
exit 0
