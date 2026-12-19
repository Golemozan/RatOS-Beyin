# SessionStart hook: inject continuity [last session, threads, identity]
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1). Unicode data is read from md files at runtime.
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
$VaultDir = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$MemDir   = (Get-ChildItem -LiteralPath $VaultDir -Directory | Where-Object { $_.Name -like '*850-Echo' } | Select-Object -First 1).FullName
$StateDir = Join-Path $PSScriptRoot ".state"
New-Item -ItemType Directory -Force -Path $StateDir | Out-Null
[DateTimeOffset]::UtcNow.ToUnixTimeSeconds() | Out-File -Encoding utf8 (Join-Path $StateDir "session_start_time")
"0" | Out-File -Encoding utf8 (Join-Path $StateDir "prompt_count")

$parts = @()

$reflectFile = Join-Path $StateDir "needs_reflection"
if (Test-Path $reflectFile) {
  $r = Get-Content -Raw -Encoding UTF8 $reflectFile
  $parts += "[Memory - Reflection] Onceki oturum hafiza guncellemeden bitti: $r Anlamli birsey olduysa 850-Echo dosyalarini guncelle."
  Remove-Item $reflectFile -Force
}

if ($MemDir) {
  $lastFile = Join-Path $MemDir "Last-Session.md"
  if (Test-Path $lastFile) {
    # Hard cap: Last-Session.md is injected verbatim every session. If the template
    # is violated and the file bloats, this stops it from eating the context window.
    $MaxLines = 45
    $lines = Get-Content -Encoding UTF8 $lastFile
    $sb = @(); $capture = $false; $truncated = $false
    foreach ($l in $lines) {
      # Newest card only: "## Session: ..." (old) or "## YYYY-MM-DD HH:MM ..." (current).
      if ($l -match '^## (Session:|\d{4}-\d{2}-\d{2} )') { if ($capture) { break }; $capture = $true }
      elseif ($l -match '^## Previous') { break }
      if ($capture) {
        if ($sb.Count -ge $MaxLines) { $truncated = $true; break }
        $sb += $l
      }
    }
    if ($truncated) {
      $sb += ""
      $sb += "[...KESILDI: Last-Session.md $MaxLines satiri asti. Sablon ihlali - " +
             "850-Echo/Last-Session.md'yi 4 bolumluk ~30 satirlik sablona geri cek, " +
             "detayi Journal.md'ye tasi.]"
    }
    if ($sb.Count -gt 0) { $parts += "[Memory - Last Session]`n" + ($sb -join "`n") }
  }

  $threadsFile = Join-Path $MemDir "Threads.md"
  if (Test-Path $threadsFile) {
    # Belt-and-braces: closed work must never reach the context. The primary rule is
    # to MOVE finished threads to '## Closed'; this filter catches the case where the
    # status was flipped to done/dead but the thread was left sitting under Active.
    # Marks built from code points, never literal glyphs: this file must stay ASCII.
    $DoneMark = [char]0x2705   # white heavy check mark
    $DeadMark = [char]0x26AB   # medium black circle
    $lines = Get-Content -Encoding UTF8 $threadsFile
    $sb = @(); $capture = $false; $pendingHeader = $null
    foreach ($l in $lines) {
      if ($l -match '^## Active') { $capture = $true; continue }
      if ($l -match '^## Closed') { break }
      if (-not $capture) { continue }
      if ($l -match '^### ') { $pendingHeader = $l; continue }
      if ($l -match '^\*\*Status:\*\*') {
        if ($l.Contains($DoneMark) -or $l.Contains($DeadMark)) { $pendingHeader = $null; continue }
        if ($pendingHeader) { $sb += $pendingHeader; $sb += $l; $pendingHeader = $null }
      }
    }
    if ($sb.Count -gt 0) { $parts += "[Memory - Active Threads]`n" + ($sb -join "`n") }
  }
}

# Mem0: cross-AI identity layer. Read is automatic on purpose -- it used to be a
# CLAUDE.md instruction telling the model to call search_memories itself, which is
# exactly the kind of rule that gets forgotten. Writing stays manual (never plugin
# mode) so daily chatter does not leak into the shared identity store.
# The Mem0 API takes ~14s to answer, which is far too long to block session start
# on. Mem0 is written manually and rarely, so a cached copy is almost always
# current: serve the cache instantly and refresh it in a detached process when it
# ages past the TTL. Only the very first run on a machine pays the full wait.
$mem0File    = Join-Path $StateDir "mem0_cache.json"
$mem0Refresh = Join-Path $PSScriptRoot "mem0-refresh.ps1"
$TtlHours    = 6
$cacheAge = $null
if (Test-Path $mem0File) { $cacheAge = ((Get-Date) - (Get-Item $mem0File).LastWriteTime).TotalHours }
if ($null -eq $cacheAge -and $env:MEM0_API_KEY) {
  # No cache at all: pay the ~14s wait once, otherwise the layer never appears.
  & powershell -NoProfile -ExecutionPolicy Bypass -File $mem0Refresh -Dest $mem0File | Out-Null
  if (Test-Path $mem0File) { $cacheAge = 0 }
}
$mem0Json = $null
$stale = $false
if ($null -ne $cacheAge) {
  $mem0Json = Get-Content -Raw -Encoding UTF8 $mem0File
  if ($cacheAge -gt $TtlHours -and $env:MEM0_API_KEY) {
    # Detached refresh: this session serves the stale copy, the next one is current.
    $stale = $true
    Start-Process powershell -WindowStyle Hidden -ArgumentList @(
      '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$mem0Refresh`"", '-Dest', "`"$mem0File`""
    ) | Out-Null
  }
}
if ($mem0Json) {
  try {
    $mems = $mem0Json | ConvertFrom-Json
    # Sized to clear the longest real entry (the killed-projects list, ~1300 chars).
    # At 700 this silently cut ShipSafe and Hataray off the end of that list -- the
    # exact projects that must never be suggested again. Truncating identity data to
    # save a few hundred tokens is a bad trade; this cap only exists to stop a
    # runaway entry from eating the context window.
    $EntryCap = 1500
    $sb = @()
    foreach ($m in ($mems | Sort-Object { $_.updated_at } -Descending)) {
      $t = $m.memory
      if (-not $t) { continue }
      if ($t.Length -gt $EntryCap) { $t = $t.Substring(0, $EntryCap) + " [...kisaltildi - tamami icin mem0 search_memories]" }
      $line = "- " + ($t -replace "`r?`n", " ")
      # Guard, not routine: project status belongs in the vault, so Mem0 should hold
      # none of it. The 2026-08-03 dumps were removed from the context card on
      # 2026-08-13 after one of them kept calling Codex "opencode" six days past the
      # switch. If a '### Project -- status' block ever reappears here, stamp it with
      # its date so the live source wins instead of two versions of the truth
      # sitting side by side.
      if ($m.memory -match '(?m)^###\s') {
        $d = ''
        if ($m.updated_at -and ($m.updated_at -match '^(\d{4}-\d{2}-\d{2})')) { $d = $Matches[1] }
        $line = "- [DONMUS FOTOGRAF $d - proje durumu icin Threads gecerlidir, bu kayit degil] " +
                ($t -replace "`r?`n", " ")
      }
      $sb += $line
    }
    if ($sb.Count -gt 0) {
      $hdr = "[Memory - Mem0 Identity] $($sb.Count) kayit, user_id=<kullanici>"
      if ($stale) { $hdr += " (cache $([math]::Round($cacheAge))sa eski - arka planda yenileniyor, sonraki oturum guncel)" }
      $parts += $hdr + "`n" + ($sb -join "`n")
    }
  } catch { }
}

$parts += "[Memory] Identity: Echo, the user's thinking partner. Continuity is your job."

$ctx = ($parts -join "`n`n")
$out = @{ hookSpecificOutput = @{ hookEventName = "SessionStart"; additionalContext = $ctx } }
Emit-Utf8 ($out | ConvertTo-Json -Compress -Depth 5)
exit 0
