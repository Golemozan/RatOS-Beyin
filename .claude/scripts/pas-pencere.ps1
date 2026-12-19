# pas-pencere.ps1 — Acik opencode penceresine is gonderir.
#
# kullanicinin acik TUI'si bir HTTP sunucusu tasir (opencode --port 4096 ile baslatilirsa).
# Bu script o sunucudaki AKTIF oturuma mesaj enjekte eder; mesaj kullanicinin
# ekraninda, kendi yazmis gibi belirir ve orada calisir.
#
# Kullanim:
#   .\pas-pencere.ps1 -Text "gorev metni"
#   .\pas-pencere.ps1 -File ".claude\handoff\GOREV-x.md" -Wait
#
# Pencere kapaliysa hata verir; cagiran taraf headless `opencode run`a duser.

param(
  [string]$Text,
  [string]$File,
  [int]$Port = 4096,
  [string]$ServerHost = "127.0.0.1",
  [switch]$Wait,                 # cevabi bekle ve yazdir
  [int]$WaitSec = 900,
  [string]$Model = "opencode-go/kimi-k3",
  [string]$Agent = "plan"
)

$ErrorActionPreference = "Stop"
$base = "http://${ServerHost}:${Port}"

# Cikis kodlari: 0 = gonderildi | 2 = kullanim hatasi | 3 = acik pencere yok
# (cagiran taraf 3'u gorunce headless `opencode run`a duser)
if ($File) {
  if (-not (Test-Path $File)) { Write-Host "HATA: Gorev dosyasi yok: $File"; exit 2 }
  $Text = "Su dosyayi oku ve icindeki gorevi yap: $((Resolve-Path $File).Path)"
}
if (-not $Text) { Write-Host "HATA: -Text veya -File vermelisin."; exit 2 }

function Invoke-Api($Path, $Method = "Get", $Body = $null, $TimeoutSec = 60) {
  $req = @{ Uri = "$base$Path"; Method = $Method; TimeoutSec = $TimeoutSec }
  if ($Body) { $req.ContentType = "application/json"; $req.Body = ($Body | ConvertTo-Json -Depth 8) }
  Invoke-RestMethod @req
}

# Asistan cevabi SADECE klasik uc noktada gorunur. /api/.../message yalnizca
# kuyruga alinan prompt'lari dondurur — oradan cevap beklemek sonsuza kadar bekler.
function Get-AssistantReply($SessionId) {
  # Duz for-dongusu bilerek: pipeline, mesaj dizisini tek nesneye duzlestirip
  # info.role'u dizi haline getiriyor ve filtre sessizce bos donuyor.
  $raw = Invoke-WebRequest "$base/session/$SessionId/message" -UseBasicParsing -TimeoutSec 60
  $arr = ConvertFrom-Json -InputObject $raw.Content
  if ($arr -isnot [array]) { $arr = @($arr) }
  $out = $null
  for ($i = 0; $i -lt $arr.Count; $i++) {
    $msg = $arr[$i]
    if ("$($msg.info.role)" -ne "assistant") { continue }
    $t = @()
    foreach ($pt in $msg.parts) { if ($pt.type -eq "text" -and $pt.text) { $t += $pt.text } }
    if ($t.Count -gt 0) { $out = ($t -join "`n").Trim() }
  }
  return $out
}

# --- 1. Pencere ayakta mi? ---
try { $active = Invoke-Api "/api/session/active" -TimeoutSec 8 }
catch {
  Write-Host "Acik opencode penceresi bulunamadi ($base)."
  Write-Host "Pencereyi soyle baslat:  opencode --port $Port"
  exit 3
}

# --- 2. Aktif oturumu bul, yoksa ac ---
$sid = $active.data.PSObject.Properties.Name | Where-Object { $_ -like "ses*" } | Select-Object -First 1

if (-not $sid) {
  $parts = $Model -split "/", 2
  $created = Invoke-Api "/api/session" "Post" @{
    agent = $Agent
    model = @{ providerID = $parts[0]; id = $parts[1] }
  }
  $sid = $created.data.id
  Write-Host "Aktif oturum yoktu, yenisi acildi: $sid"
} else {
  Write-Host "Aktif oturum: $sid"
}

# --- 3. Pencerenin gorunumunu bu oturuga cevir (best-effort) ---
try { Invoke-Api "/tui/select-session" "Post" @{ sessionID = $sid } -TimeoutSec 8 | Out-Null } catch { }

# --- 4. Isi baslat ---
# ONEMLI: /api/.../prompt sadece kuyruga koyar ve TUI kuyrugu DRAIN ETMIYOR
# (canli denendi, iki kez, hicbir sey olmadi). Calisan yol klasik uc nokta:
# modeli SUNUCU surer, TUI ayni sunucuya bagli oldugu icin ciktiyi canli gosterir.
# Cagri isin sonuna kadar blokladigi icin ayri bir surece atiyoruz.
$mp = $Model -split "/", 2
$payload = @{
  agent = $Agent
  model = @{ providerID = $mp[0]; modelID = $mp[1] }
  parts = @(@{ type = "text"; text = $Text })
} | ConvertTo-Json -Depth 8 -Compress

$payloadFile = Join-Path $env:TEMP ("pas-payload-" + (Get-Date -Format "yyyyMMddHHmmss") + ".json")
[System.IO.File]::WriteAllText($payloadFile, $payload, (New-Object System.Text.UTF8Encoding($false)))

$cmd = "`$b=[System.IO.File]::ReadAllText('$payloadFile');" +
       "try{Invoke-RestMethod '$base/session/$sid/message' -Method Post -ContentType 'application/json; charset=utf-8' -Body ([System.Text.Encoding]::UTF8.GetBytes(`$b)) -TimeoutSec 3600 | Out-Null}catch{};" +
       "Remove-Item '$payloadFile' -ErrorAction SilentlyContinue"

Start-Process -FilePath "powershell.exe" -WindowStyle Hidden -ArgumentList @(
  "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", $cmd
)
Write-Host "Gonderildi -> opencode penceresinde calisiyor. Oturum: $sid"

if (-not $Wait) { exit 0 }

# --- 5. Cevabi bekle ---
# Pencere bagliysa TUI kuyrugu isler. 30 saniyede kimse islemediyse pencere
# muhtemelen bagli degil; klasik uc nokta modeli sunucu tarafinda surer ve
# cikti yine ayni oturuma yazilir (kullanıcı geri donunce orada gorur).
$deadline = (Get-Date).AddSeconds($WaitSec)
$driveAfter = (Get-Date).AddSeconds(30)
$driven = $false

while ((Get-Date) -lt $deadline) {
  if (Get-AssistantReply $sid) { break }

  if (-not $driven -and (Get-Date) -gt $driveAfter) {
    $driven = $true
    $parts = $Model -split "/", 2
    Write-Host "Pencere kuyrugu islemedi - model sunucu uzerinden suruluyor."
    # agent'i acikca ver: verilmezse sunucu "build"e duser ve dosyaya yazar.
    Invoke-Api "/session/$sid/message" "Post" @{
      agent = $Agent
      model = @{ providerID = $parts[0]; modelID = $parts[1] }
      parts = @(@{ type = "text"; text = $Text })
    } -TimeoutSec $WaitSec | Out-Null
    break
  }
  Start-Sleep -Seconds 5
}

$last = Get-AssistantReply $sid
if ($last) { Write-Host "--- CEVAP ---"; Write-Host $last }
else { Write-Host "Sure doldu, cevap gelmedi. Oturum: $sid" }
exit 0
