# SessionStart hook: inject the v2 machine layer (rules, knowledge index,
# today's auto-written log, engine health).
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
# Runs ALONGSIDE session-start.ps1, which owns the v1 layer (Last-Session,
# Threads, Mem0). Two SessionStart hooks are fine: their additionalContext is
# concatenated. Keeping them separate means the older, load-bearing hook is
# never touched by an upgrade.
$ErrorActionPreference = 'SilentlyContinue'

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

$VaultDir = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$MemDir   = (Get-ChildItem -LiteralPath $VaultDir -Directory |
             Where-Object { $_.Name -like '*850-Echo' } | Select-Object -First 1).FullName
$StateDir = Join-Path $VaultDir ".claude\scripts\.state"

function Cap([string]$text, [int]$limit, [string]$note) {
  if ([string]::IsNullOrEmpty($text)) { return $text }
  if ($text.Length -le $limit) { return $text }
  return $text.Substring(0, [Math]::Max(0, $limit - $note.Length - 1)) + "`n" + $note
}

$parts = @()

# 1. Kurallar.md -- only the live rules, never the file's own instructions.
#
# Three brakes live here, all mechanical, because S53 proved that a written
# "keep this short" instruction does not keep anything short:
#   WARN  (>15 rules or >3000 chars) - still injected, but the session is told
#         to prune. Growth becomes visible before it becomes a problem.
#   REFUSE(>25 rules or >5000 chars) - the list is NOT injected at all, only a
#         demand to prune. A rule pile this big is worse than no rules.
# Nothing is ever silently truncated: the mem0 cap lesson (700 -> 1500 chars,
# where ShipSafe and Hataray silently fell off the end of the killed-projects
# list) says a half-list you cannot see is the dangerous failure, not a long one.
$RuleWarnCount = 15; $RuleWarnChars = 3000
$RuleStopCount = 25; $RuleStopChars = 5000
if ($MemDir) {
  $rulesFile = Join-Path $MemDir "Kurallar.md"
  if (Test-Path -LiteralPath $rulesFile) {
    $lines = Get-Content -Encoding UTF8 -LiteralPath $rulesFile
    $sb = @(); $capture = $false
    foreach ($l in $lines) {
      if ($l -match '^##\s') { $capture = ($l -match 'Aktif'); continue }
      if ($capture -and $l -match '^\s*-\s') { $sb += $l }
    }
    if ($sb.Count -gt 0) {
      $body = $sb -join "`n"
      if ($sb.Count -gt $RuleStopCount -or $body.Length -gt $RuleStopChars) {
        $parts += "[Beyin Uyarisi - Kurallar TIKANDI] 850-Echo/Kurallar.md " +
                  $sb.Count + " kural / " + $body.Length + " karakter; sinir " +
                  $RuleStopCount + " kural / " + $RuleStopChars + " karakter. " +
                  "Liste bu oturumda ENJEKTE EDILMEDI -- yarim liste, uzun listeden tehlikelidir. " +
                  "Dosyayi budayana kadar kural katmani devre disi. Kullanıcıya soyle."
      } else {
        $hdr = "[Hafiza - Kurallar] " + $sb.Count + " kural, kaynak 850-Echo/Kurallar.md. " +
               "CLAUDE.md Frenler bunlarin USTUNDEDIR; catisirsa Fren kazanir."
        if ($sb.Count -gt $RuleWarnCount -or $body.Length -gt $RuleWarnChars) {
          $hdr += " [UYARI: " + $sb.Count + " kural / " + $body.Length +
                  " karakter, budama esigi asildi -- kullanıcıya budamayi hatirlat.]"
        }
        $parts += $hdr + "`n" + $body
      }
    }
  }
}

# 2. knowledge/index.md -- skip while the compiler has produced nothing, an
#    empty markdown table in context is pure noise.
$indexFile = Join-Path $VaultDir "knowledge\index.md"
if (Test-Path -LiteralPath $indexFile) {
  $lines = Get-Content -Encoding UTF8 -LiteralPath $indexFile
  $rows = @($lines | Where-Object { $_ -match '^\|' -and $_ -notmatch '^\|\s*(-{2,}|Makale)' })
  if ($rows.Count -gt 0) {
    # Only the table itself. The YAML frontmatter and the file's own prose are
    # noise that would be re-read into context at every single session start.
    $head = $rows | Select-Object -First 150
    $parts += "[Bilgi Tabani - Indeks] " + $rows.Count + " makale, kaynak knowledge/index.md`n" +
              "| Makale | Ozet | Kaynak | Guncellendi |`n| --- | --- | --- | --- |`n" +
              (Cap (($head -join "`n")) 6000 "[...kirpildi: indeks 150 satir/6000 karakteri asti, ozet indeks zamani]")
  }
}

# 3. The machine-written daily log: today's if it exists, else yesterday's.
$dailyFile = $null
foreach ($d in @((Get-Date), (Get-Date).AddDays(-1))) {
  $cand = Join-Path $VaultDir ("daily\" + $d.ToString('yyyy-MM-dd') + ".md")
  if (Test-Path -LiteralPath $cand) { $dailyFile = $cand; break }
}
if ($dailyFile) {
  $tail = (Get-Content -Encoding UTF8 -LiteralPath $dailyFile | Select-Object -Last 25) -join "`n"
  if ($tail.Trim()) {
    $parts += "[Gunluk Log] " + (Split-Path $dailyFile -Leaf) + " (makine yazdi, son 25 satir)`n" +
              (Cap $tail 4000 "[...kirpildi]")
  }
}

# 4. Engine health: a silent failure is the whole failure mode v2 exists to kill.
$healthFile = Join-Path $StateDir "health.json"
if (Test-Path -LiteralPath $healthFile) {
  try {
    $h = (Get-Content -Raw -Encoding UTF8 -LiteralPath $healthFile) | ConvertFrom-Json
    if ($h.ts) {
      $ageH = ([DateTimeOffset]::UtcNow.ToUnixTimeSeconds() - [int64]$h.ts) / 3600
      if ($ageH -lt 48 -and $h.error) {
        $parts += ("[Beyin Uyarisi] Motor son {0} saat icinde hata kaydetti: {1} / {2}. " +
                   "/beyin-doktor calistir.") -f [math]::Round($ageH), $h.component, $h.error
      }
    }
  } catch { }
}
if (Test-Path -LiteralPath (Join-Path $StateDir "python3-missing")) {
  $parts += "[Beyin Uyarisi] python bulunamadi isareti duruyor: gunluk log ve bilgi derlemesi calismiyor. /beyin-doktor calistir."
}

if ($parts.Count -eq 0) { exit 0 }
$ctx = Cap ($parts -join "`n`n") 8000 "[...kirpildi: beyin baglami 8000 karakteri asti]"
Emit-Utf8 (@{ hookSpecificOutput = @{ hookEventName = "SessionStart"; additionalContext = $ctx } } |
  ConvertTo-Json -Compress -Depth 5)
exit 0
