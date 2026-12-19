# pas-codex.ps1 — Echo'nun Codex'e is paslama mekanizmasi.
#
# NEDEN `codex exec`:
#   opencode'un aksine Codex'in acik TUI'sine disaridan is enjekte edilemez.
#   `codex remote-control` var ama experimental ve pairing kodu istiyor.
#   `codex exec` non-interactive calisir ve sonucu dosyaya yazar — script'ten
#   surulecek dogru arayuz bu. Port kesfi / oturum API'si / TUI kuyrugu yok.
#
# Kullanim:
#   .\pas-codex.ps1 -Text "gorev"                       # inline, biter beklenir
#   .\pas-codex.ps1 -File ".claude\handoff\GOREV-x.md"
#   .\pas-codex.ps1 -Text "..." -Mode review            # salt-okunur inceleme
#   .\pas-codex.ps1 -Text "..." -Background             # ayri pencere, hemen doner
#
# Cikis kodlari: 0 = bitti | 2 = kullanim hatasi | 3 = codex bulunamadi

param(
  [string]$Text,
  [string]$File,
  # verify = Echo'nun yaptigini test et (yazabilir)
  # review = diff/kod incelemesi (yazamaz)
  # analiz = arastirma/haritalama (yazamaz)
  [ValidateSet("verify", "review", "analiz")] [string]$Mode = "verify",
  [string]$WorkDir = (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent),
  [string]$Sandbox,          # verilmezse Mode'a gore secilir
  [switch]$Background,
  [string]$Model,
  # Codex'in dusunme butcesi. Varsayilan CLI'in kendi ayari; burada acikca
  # verilmek istendiginde -c model_reasoning_effort olarak gecer.
  [ValidateSet("minimal", "low", "medium", "high")] [string]$Effort
)

$ErrorActionPreference = "Stop"

# .ps1 shim argumanlari tek string'e yapistiriyor (Toolchain.md GOTCHAS).
# npm araclarini PowerShell'den cagirirken her zaman .cmd varyanti.
$codex = "$env:APPDATA\npm\codex.cmd"
if (-not (Test-Path $codex)) {
  Write-Host "HATA: codex bulunamadi: $codex"
  Write-Host "Kurulum: npm install -g @openai/codex@latest"
  exit 3
}

if (-not (Test-Path -LiteralPath $WorkDir -PathType Container)) {
  Write-Host "HATA: Calisma dizini yok: $WorkDir"; exit 2
}

$outDir = Join-Path $WorkDir ".claude\handoff"
if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Force $outDir | Out-Null }

# --- Gorev metnini kur ---
if ($File) {
  if (-not (Test-Path $File)) { Write-Host "HATA: Gorev dosyasi yok: $File"; exit 2 }
  $Text = "Su dosyayi oku ve icindeki gorevi yap: $((Resolve-Path $File).Path)"
}
if (-not $Text) { Write-Host "HATA: -Text veya -File vermelisin."; exit 2 }

# --- Yetki: en az ayricalik. Sadece verify yazabilir. ---
$sandboxExplicit = [bool]$Sandbox
if (-not $Sandbox) {
  $Sandbox = if ($Mode -eq "verify") { "workspace-write" } else { "read-only" }
}

$preamble = switch ($Mode) {
  "verify" {
@"
Echo (Claude Code) bir isi bitirdi. Sen onu DOGRULUYORSUN — yazan degil, sinayan taraf sensin.

1. Ilgili kodu calistir / testi kostur. Calistigini iddia etme, CALISTIR.
2. Kirilan varsa once RAPOR et, sonra duzelt. Sessizce duzeltip gecme.
3. Mimari degistirme, yeniden tasarlama. Kapsamin: bu is dogru calisiyor mu?
"@
  }
  "review" {
@"
Bu bir INCELEME gorevi. Hicbir dosyayi DEGISTIRME, hicbir sey yazma.
Bulgu basina tek satir:  dosya:satir - sorun - onerilen duzeltme.
Ovgu yok, ozet yok, kapsam disina cikma. Bulgu yoksa "temiz" yaz.
"@
  }
  "analiz" {
@"
Bu bir ANALIZ gorevi. Hicbir dosyayi DEGISTIRME.
Sorulan seyi arastir, bulgularini dosya:satir referanslariyla yaz.
Emin olmadigin yeri "emin degilim" diye isaretle — uydurma.
"@
  }
}

$prompt = @"
$preamble

--- GOREV ---
$Text

--- BITIRIRKEN ---
Sonunda "ECHO ICIN NOT" basligi altinda uc madde: ne yaptin, neyi yapmadin, nerede takildin.
"@

$stamp      = Get-Date -Format "yyyyMMdd-HHmmss"
$resultPath = Join-Path $outDir "RESULT-$stamp.md"
$lastMsg    = Join-Path $outDir ".last-$stamp.txt"
$logPath    = Join-Path $outDir "HANDOFF-LOG.md"

# PROMPT ARGUMAN OLARAK GECMEZ — stdin'den gider.
# Sebep: .cmd shim cmd.exe uzerinden calisir, cmd.exe argumanin icinde newline
# tasiyamaz. Cok satirli prompt ilk satirda kesilir ve gorevin gerisi sessizce
# kaybolur (canli yasandi: Codex sadece "Bu bir ANALIZ gorevi" satirini aldi).
# `-` = "prompt'u stdin'den oku" — Codex'in kendi belgelendirdigi yol.
# `--approve-for-me` KULLANILMAZ: uygun onay isteklerini otomatik incelemeye
# gonderir. Bu arka plan/non-interactive akista insan yok; sinir disi bir istek
# fail-closed olmali. Bu nedenle onay politikasi varsayima birakilmaz ve `-a never`
# acikca verilir. `-a` global bayrak oldugu icin `exec`ten once gelmelidir;
# sandbox yine `-s` ile Mode'a gore belirlenir.
$argList = @("-a", "never", "exec", "-C", $WorkDir, "-s", $Sandbox, "-o", $lastMsg)
if ($Model)  { $argList += @("-m", $Model) }
if ($Effort) { $argList += @("-c", "model_reasoning_effort=`"$Effort`"") }
$argList += "-"

Add-Content -Path $logPath -Encoding utf8 -Value (
  "- {0} — pas-codex mod={1} sandbox={2} efor={3} -> RESULT-{4}.md" -f `
    (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Mode, $Sandbox, ($(if ($Effort) { $Effort } else { "varsayilan" })), $stamp)

# Prompt'u BOM'suz UTF-8 dosyaya yaz — hem arka plan yonlendirmesi hem de
# stdin borusu bunu kullanir.
$promptFile = Join-Path $outDir ".prompt-$stamp.txt"
[System.IO.File]::WriteAllText($promptFile, $prompt, (New-Object System.Text.UTF8Encoding($false)))

# --- Arka plan: gorunur pencerede baslat, hemen don ---
if ($Background) {
  # cmd'nin `<` yonlendirmesiyle prompt dosyadan stdin'e akar.
  $quoted = ($argList | ForEach-Object { '"' + $_ + '"' }) -join " "
  Start-Process -FilePath "cmd.exe" -WorkingDirectory $WorkDir `
    -ArgumentList @("/c", "start", "`"Codex - pas ($Mode)`"", "cmd", "/k",
                    "chcp 65001 >nul & `"$codex`" $quoted < `"$promptFile`"")
  Write-Host "Codex ayri pencerede basladi (mod=$Mode, yetki=$Sandbox)."
  Write-Host "Sonuc: $resultPath"
  exit 0
}

# --- Inline: ciktiyi hem goster hem topla ---
Write-Host "Codex calisiyor — mod=$Mode, yetki=$Sandbox, dizin=$WorkDir"
Write-Host ""

$env:NO_COLOR = 1
# Konsol UTF-8 olmazsa Codex'in Turkce ciktisi RESULT'a bozuk duser.
$prevEnc    = [Console]::OutputEncoding
$prevOutEnc = $OutputEncoding
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
# $OutputEncoding boruyu yonetir: prompt stdin'den gittigi icin bu UTF8 olmazsa
# Turkce karakterler Codex'e bozuk ulasir.
$OutputEncoding = New-Object System.Text.UTF8Encoding($false)
$ErrorActionPreference = "Continue"   # native exe stderr'i hata sayilmasin

# 2>&1 YOK: PS 5.1'de native exe stderr'i ErrorRecord'a sarilip cikti icine
# NativeCommandError golgesi dusuruyor. stderr dogrudan konsola aksin.
# Out-Null da YOK: Tee passthrough'u kesiyordu, canli cikti gorunmuyordu.
$lines = @()
Get-Content $promptFile -Raw -Encoding UTF8 | & $codex @argList | Tee-Object -Variable lines
$exit = $LASTEXITCODE

[Console]::OutputEncoding = $prevEnc
$OutputEncoding = $prevOutEnc
$ErrorActionPreference = "Stop"
Remove-Item $promptFile -ErrorAction SilentlyContinue

$output = $lines | Out-String
# NO_COLOR her seyi engellemiyor — ANSI dizilerini elle temizle.
$esc = [char]27
$output = [regex]::Replace($output, "$esc\[[0-9;]*[a-zA-Z]", "")

$final = ""
if (Test-Path $lastMsg) {
  $final = Get-Content $lastMsg -Raw -Encoding UTF8
  Remove-Item $lastMsg -ErrorAction SilentlyContinue
}

$header = @"
# Codex pas sonucu — $stamp

**Mod:** $Mode · **Yetki:** $Sandbox · **Dizin:** $WorkDir · **Cikis:** $exit

## Gorev

$Text

---

## Son mesaj

$final

---

## Tam cikti

"@
($header + $output) | Out-File $resultPath -Encoding utf8

Write-Host ""
Write-Host "Bitti (cikis $exit). Sonuc: $resultPath"
exit $exit
