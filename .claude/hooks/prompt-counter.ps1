# UserPromptSubmit hook: standing-rule injector.
# 1) Is baslangici sinyali varsa skill yonlendirme tablosunu enjekte eder.
# 2) Her N prompt'ta bir bridge (Last-Session) hatirlaticisi basar.
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
$ErrorActionPreference = 'SilentlyContinue'
# Recursion guard: the v2 background summarizer/compiler call `claude -p`.
# Without this, that call could re-fire this hook from inside itself.
if ($env:BEYIN_INVOKED_BY) { exit 0 }

# PowerShell 5.1 writes stdout through the console code page (cp857/cp1254 on
# this machine) but Claude Code reads hook output as UTF-8. Every Turkish
# character coming out of a vault .md file arrived mangled -- "yigin" showed up
# in the injected memory as three U+FFFD replacement chars. Bypass the encoder and
# put real UTF-8 bytes on the pipe. Verified 2026-08-27.
function Emit-Utf8([string]$json) {
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
  $out = [System.Console]::OpenStandardOutput()
  $out.Write($bytes, 0, $bytes.Length)
  $out.Flush()
}

# Same problem on the way in: [Console]::In.ReadToEnd() decodes with the console
# code page. Read the raw bytes and decode them as UTF-8 ourselves.
function Read-StdinUtf8() {
  try {
    $in = [System.Console]::OpenStandardInput()
    $ms = New-Object System.IO.MemoryStream
    $buf = New-Object byte[] 8192
    while (($n = $in.Read($buf, 0, $buf.Length)) -gt 0) { $ms.Write($buf, 0, $n) }
    $bytes = $ms.ToArray(); $ms.Dispose()
    if (-not $bytes -or $bytes.Length -eq 0) { return '' }
    return [System.Text.Encoding]::UTF8.GetString($bytes)
  } catch { return '' }
}

$raw = Read-StdinUtf8
$prompt = ''
try { $prompt = ($raw | ConvertFrom-Json).prompt } catch { }
if (-not $prompt) { $prompt = '' }

$StateDir = Join-Path $PSScriptRoot ".state"
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
$countFile = Join-Path $StateDir "prompt_count"
$count = 0
if (Test-Path $countFile) { $count = [int](Get-Content -Raw $countFile) }
$count++
$count | Out-File -Encoding utf8 $countFile

$parts = @()

# --- 1. Skill yonlendirme -------------------------------------------------
# Is baslatan fiiller. Turkce ekler yuzunden govde eslemesi yapiliyor.
# 2026-08-22: regex daraltildi. Onceki hali 'proje|plan|test|hata|ui |yaz' gibi
# tek kelimelerle NEREDEYSE HER MESAJI tetikliyordu -- sohbet cumleleri dahil.
# Sonnet enjekte edilen tabloyu emir sanip konusma sirasinda is baslatiyordu.
$workSignal = 'yapal|yapar m|ekle|duzelt|dzelt|kural|olustur|gelistir|' +
              'refactor|implement|fix this|bugfix|patlad|calismiyor|' +
              'incele|review et|deploy et|commit at|kodla|yeniden yaz'

# Soru/sohbet guard: soru cumlesi is emri DEGILDIR. Tetikleme.
$isQuestion = ($prompt -match '\?') -or
              ($prompt -match '(?i)ne dersin|nasil olur|olur mu|sence|dusunuyorsun|' +
                              'konusal|anlat|nedir|neden |bakar m|ilgilen')
if ($isQuestion) { $workSignal = '(?!)' }   # eslesmeyen desen

if ($prompt -match $workSignal) {
  $parts += @(
    "[STANDING RULE - skill yonlendirme]",
    "Bu is muhtemelen kurulu bir skill'e denk geliyor. Elle baslamadan ONCE Skill tool'uyla cagir:",
    "  UI/arayuz kodu -> /no-slop (YAZMADAN once, sonra degil)",
    "  <3 dosya -> /quick-dev   |   3-10 dosya -> /plan sonra /quick-dev",
    "  yeni domain/teknoloji -> /blindspot   |   bir sey bozuldu -> /debug",
    "  kod incelemesi -> /review (buyukse /deep-review)   |   test-first -> /tdd",
    "  plan/tasarim sorgulamasi -> /grill-me   |   coklu ajan dagitimi -> /orchestrate",
    "  disaridan gelen rapor/oneri -> /deep-handoff   |   patlama cozuldu -> /gotcha",
    "  dusunce/not yakala -> /capture   |   vault bakimi -> /vault-health",
    "Skill'i cagirmayacaksan kullanıcıya NEDEN cagirmadigini tek cumleyle soyle.",
    "Sessizce elle yapmak YOK - Kullanicinin ucuncu kez tekrarladigi sitem tam olarak bu."
  ) -join "`n"
}

# --- 2. Bridge hatirlatici ------------------------------------------------
if ($count % 8 -eq 0) {
  $parts += @(
    "[STANDING RULE - bridge]",
    "Son is kalemi bittiyse 850-Echo/Last-Session.md'yi SIMDI guncelle, oturum sonunu bekleme.",
    "Token bitince kaybolan sey tam da o yazma anidir (2026-07-27'de yasandi)."
  ) -join "`n"
}

if ($parts.Count -gt 0) {
  $out = @{ hookSpecificOutput = @{
    hookEventName    = "UserPromptSubmit"
    additionalContext = ($parts -join "`n`n")
  } }
  Emit-Utf8 ($out | ConvertTo-Json -Compress -Depth 5)
}
exit 0
