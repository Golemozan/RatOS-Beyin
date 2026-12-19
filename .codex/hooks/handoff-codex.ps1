# handoff-codex.ps1 — Echo'nun limiti dolunca isi Codex'e devreder.
#
# Tetikleyici: Claude Code `StopFailure` hook'u, matcher = rate_limit.
# StopFailure'in cikti ve exit kodu YOK SAYILIR (dokumantasyon), yani bu script
# Claude'u devam ettiremez; sadece disarida ayri bir surec baslatabilir.
#
# Iki asama:
#   collect (varsayilan) — hook'tan cagrilir, hizli doner. Brief yazar, cocugu baslatir.
#   run                   — detached cocuk. codex exec calistirir, sonucu dosyaya yazar.
#
# Onceli: handoff-opencode.ps1 (2026-08-07'de emekli edildi, diskte duruyor).
# Codex'te port/oturum API'si olmadigi icin `codex exec` kullaniliyor — opencode
# surumundeki pencere kesfi + kuyruk + headless dusus uclusu gereksiz kaldi.

param([ValidateSet("collect", "run")] [string]$Stage = "collect", [string]$BriefPath)

# ---- AYARLAR ---------------------------------------------------------------
$Sandbox          = "workspace-write"   # vault icine yazar, disina cikamaz
$CooldownMinutes  = 15                  # bu sure icinde ikinci kez tetiklenmez
$MaxTurns         = 25                  # brief'e alinacak son konusma turu
$MaxCharsPerTurn  = 1500
# ---------------------------------------------------------------------------

$ErrorActionPreference = "Stop"
$root    = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent   # vault koku
$outDir  = Join-Path $root ".claude\handoff"
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force $outDir | Out-Null }
$logPath = Join-Path $outDir "HANDOFF-LOG.md"

# .ps1 shim argumanlari bozuyor — .cmd sart (Toolchain.md GOTCHAS).
$codex = "$env:APPDATA\npm\codex.cmd"

function Write-Log([string]$msg) {
  $line = "- {0} — {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $msg
  Add-Content -Path $logPath -Value $line -Encoding utf8
}

# =============================== ASAMA: RUN ================================
if ($Stage -eq "run") {
  $stamp      = Get-Date -Format "yyyyMMdd-HHmmss"
  $resultPath = Join-Path $outDir "RESULT-$stamp.md"
  $lastMsg    = Join-Path $outDir ".last-$stamp.txt"
  $workDir    = (Get-Content $BriefPath -TotalCount 40 -Encoding UTF8 |
                 Select-String -Pattern '^\*\*Dizin:\*\* (.+)$' |
                 ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -First 1)
  if (-not $workDir -or -not (Test-Path $workDir)) { $workDir = $root }

  Write-Log "codex devraldi — sandbox=$Sandbox brief=$(Split-Path $BriefPath -Leaf)"

  $prompt = @"
Echo (Claude Code) kullanim limitine takildi ve turu yarida kaldi. Isi sen devraliyorsun.

Once su devir notunu oku: $BriefPath

Sonra:
1. Isin nerede kaldigini tek paragrafla ozetle.
2. Siradaki somut adimi yap. Emin olamadigin yerde DURMA yerine varsayimini yazip devam et.
3. Sonunda "ECHO ICIN NOT" basligi altinda: ne yaptin, neyi yapmadin, nerede takildin.

Kural: buyuk mimari karar verme, geri donusu zor bir sey silme. Suphedeysen analiz uret.
"@

  $env:NO_COLOR = 1
  # Konsol UTF-8 olmazsa Codex'in Turkce ciktisi RESULT'a bozuk duser.
  $prevEnc    = [Console]::OutputEncoding
  $prevOutEnc = $OutputEncoding
  [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
  # Prompt stdin'den gidiyor — boru encoding'i UTF8 olmazsa Turkce bozulur.
  $OutputEncoding = New-Object System.Text.UTF8Encoding($false)
  $ErrorActionPreference = "Continue"   # native exe stderr'i hata sayilmasin

  # PROMPT ARGUMAN OLARAK GECMEZ, `-` ile stdin'den gider.
  # .cmd shim cmd.exe uzerinden calisir ve cmd.exe argumanin icinde newline
  # tasiyamaz — cok satirli prompt ilk satirda kesilir, gerisi sessizce kaybolur.
  #
  # `--approve-for-me` KULLANILMAZ: uygun onay isteklerini otomatik incelemeye
  # gonderir. Limit devri insansiz basladigi icin sinir disi istekler fail-closed
  # olmali; `-a never` bu davranisi acik kilar. `-a` global bayrak oldugu icin
  # `exec`ten once gelmelidir.
  $argList = @("-a", "never", "exec", "-C", $workDir, "-s", $Sandbox, "-o", $lastMsg, "-")

  # 2>&1 yok (PS 5.1 native stderr'i ErrorRecord'a sariyor),
  # Out-Null yok (Tee passthrough'unu kesip canli ciktiyi oldururdu).
  $lines = @()
  $prompt | & $codex @argList | Tee-Object -Variable lines
  $exit = $LASTEXITCODE

  [Console]::OutputEncoding = $prevEnc
  $OutputEncoding = $prevOutEnc
  $ErrorActionPreference = "Stop"

  $output = $lines | Out-String
  # ANSI renk/kontrol dizilerini temizle (NO_COLOR hepsini engellemiyor).
  $esc = [char]27
  $output = [regex]::Replace($output, "$esc\[[0-9;]*[a-zA-Z]", "")

  $final = ""
  if (Test-Path $lastMsg) {
    $final = Get-Content $lastMsg -Raw -Encoding UTF8
    Remove-Item $lastMsg -ErrorAction SilentlyContinue
  }

  $header = @"
# Codex devir sonucu — $stamp

**Yetki:** $Sandbox · **Dizin:** $workDir · **Cikis:** $exit
**Devir notu:** $(Split-Path $BriefPath -Leaf)

---

## Son mesaj

$final

---

## Tam cikti

"@
  ($header + $output) | Out-File $resultPath -Encoding utf8
  Write-Log "codex bitti (cikis $exit) -> $(Split-Path $resultPath -Leaf)"

  # Bildirim (BurntToast varsa). Yoksa sessizce gecer — dosya zaten yazildi.
  if (Get-Module -ListAvailable -Name BurntToast) {
    try {
      Import-Module BurntToast -ErrorAction Stop
      New-BurntToastNotification -Text "Codex isi devraldi", "Sonuc: $(Split-Path $resultPath -Leaf)"
    } catch {}
  }
  # Pencere acik baslatildigi icin: sonuc okunmadan kapanmasin.
  Write-Host ""
  Write-Host "Bitti. Sonuc dosyasi: $resultPath"
  Read-Host "Kapatmak icin Enter"
  exit 0
}

# ============================= ASAMA: COLLECT ==============================
$raw = [Console]::In.ReadToEnd()
if (-not $raw) { exit 0 }
try { $payload = $raw | ConvertFrom-Json } catch { Write-Log "payload cozulemedi"; exit 0 }

$errType    = $payload.error_type
$transcript = $payload.transcript_path
$cwd        = if ($payload.cwd) { $payload.cwd } else { $root }

# --- Cooldown: ayni limite arka arkaya Codex salma ---
$lockPath = Join-Path $outDir ".last-fire"
if (Test-Path $lockPath) {
  $last = [datetime](Get-Content $lockPath -Raw).Trim()
  if ((Get-Date) -lt $last.AddMinutes($CooldownMinutes)) {
    Write-Log "atlandi (cooldown, son tetik $last)"
    exit 0
  }
}
(Get-Date).ToString("o") | Out-File $lockPath -Encoding utf8 -NoNewline

# --- Transcript'ten konusmayi cikar ---
$turns = @()
if ($transcript -and (Test-Path $transcript)) {
  # -Encoding UTF8 sart: PS 5.1 varsayilan olarak ANSI okur, Turkce bozulur.
  foreach ($line in (Get-Content $transcript -Tail 600 -Encoding UTF8)) {
    $o = $null
    try { $o = $line | ConvertFrom-Json } catch { continue }
    if ($o.type -ne "user" -and $o.type -ne "assistant") { continue }

    $texts = @()
    $content = $o.message.content

    if ($content -is [string]) {
      # kullanicinin gercek prompt'lari duz string olarak yazilir — dizi gibi
      # dongue sokulursa TUM kullanici mesajlari sessizce dusar.
      $texts += $content
    } else {
      foreach ($b in $content) { if ($b.type -eq "text" -and $b.text) { $texts += $b.text } }
    }
    # Arac cagrilari ve arac ciktilari brief'e girmez — gurultu, devralana faydasi yok.
    if ($texts.Count -eq 0) { continue }

    $t = ($texts -join "`n")
    # Harness'in enjekte ettigi bloklari at.
    $t = [regex]::Replace($t, '(?s)<system-reminder>.*?</system-reminder>', '')
    $t = [regex]::Replace($t, '(?s)<local-command-(caveat|stdout)>.*?</local-command-\1>', '')
    $t = $t.Trim()
    if (-not $t -or $t.StartsWith("<command-")) { continue }

    if ($t.Length -gt $MaxCharsPerTurn) { $t = $t.Substring(0, $MaxCharsPerTurn) + " ...[kirpildi]" }
    $turns += [pscustomobject]@{ Role = $o.type; Text = $t }
  }
}
$turns = $turns | Select-Object -Last $MaxTurns

# --- Git durumu (devralanin en cok ihtiyaci olan sey) ---
$branch = ""; $status = ""; $commits = ""
$ErrorActionPreference = "Continue"
try {
  Push-Location $cwd
  $branch  = (git rev-parse --abbrev-ref HEAD) -join ""
  $status  = (git status --short | Select-Object -First 30) -join "`n"
  $commits = (git log --oneline -5) -join "`n"
} catch {} finally { Pop-Location -ErrorAction SilentlyContinue }
$ErrorActionPreference = "Stop"

$stamp     = Get-Date -Format "yyyyMMdd-HHmmss"
$briefPath = Join-Path $outDir "HANDOFF-$stamp.md"

$fence = '```'
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine("# Devir notu — $stamp")
[void]$sb.AppendLine()
[void]$sb.AppendLine("**Sebep:** Claude Code limiti ($errType) — tur yarida kesildi.")
[void]$sb.AppendLine("**Dizin:** $cwd")
[void]$sb.AppendLine("**Oturum:** $($payload.session_id)")
[void]$sb.AppendLine("**Branch:** $branch")
[void]$sb.AppendLine()
if ($status) {
  [void]$sb.AppendLine("## Commit'lenmemis degisiklikler")
  [void]$sb.AppendLine($fence); [void]$sb.AppendLine($status); [void]$sb.AppendLine($fence)
  [void]$sb.AppendLine()
}
if ($commits) {
  [void]$sb.AppendLine("## Son commit'ler")
  [void]$sb.AppendLine($fence); [void]$sb.AppendLine($commits); [void]$sb.AppendLine($fence)
  [void]$sb.AppendLine()
}
[void]$sb.AppendLine("## Konusmanin son hali (eskiden yeniye)")
[void]$sb.AppendLine()
foreach ($t in $turns) {
  $who = if ($t.Role -eq "user") { "OZAN" } else { "ECHO" }
  [void]$sb.AppendLine("### $who")
  [void]$sb.AppendLine($t.Text)
  [void]$sb.AppendLine()
}
$sb.ToString() | Out-File $briefPath -Encoding utf8

Write-Log "limit yakalandi ($errType) — devir notu yazildi: $(Split-Path $briefPath -Leaf), $($turns.Count) tur"

# --- Cocugu GORUNUR pencerede baslat, hemen don ---
# -WindowStyle Hidden yok: yeni konsol penceresi acilir, Codex ciktisi canli akar.
Start-Process -FilePath "powershell.exe" -ArgumentList @(
  "-NoProfile", "-ExecutionPolicy", "Bypass",
  "-File", "`"$PSCommandPath`"",
  "-Stage", "run",
  "-BriefPath", "`"$briefPath`""
)
exit 0
