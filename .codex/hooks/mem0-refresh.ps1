# Fetches the Mem0 identity layer into the session-start cache.
# Called two ways by session-start.ps1: blocking on first ever run (no cache yet),
# and detached in the background when the cache ages past its TTL. The Mem0 API
# takes ~14s, which is why session start never waits on it once a cache exists.
# ASCII-only source on purpose (Windows PowerShell 5.1 mangles non-ASCII .ps1).
param(
  [Parameter(Mandatory = $true)][string]$Dest,
  [string]$UserId = 'ozan'
)
$ErrorActionPreference = 'SilentlyContinue'
if (-not $env:MEM0_API_KEY) { exit 0 }
try {
  $resp = Invoke-WebRequest -Uri "https://api.mem0.ai/v1/memories/?user_id=$UserId" `
    -Headers @{ Authorization = "Token $env:MEM0_API_KEY" } `
    -Method Get -TimeoutSec 45 -UseBasicParsing -ErrorAction Stop
  # PS 5.1 decodes the body as latin1 and mangles every non-ASCII char, so read the
  # raw bytes and decode UTF-8 by hand -- otherwise Turkish text arrives corrupted.
  $txt = [System.Text.Encoding]::UTF8.GetString($resp.RawContentStream.ToArray())
  if (-not $txt.Trim().StartsWith('[')) { exit 0 }   # error payload, keep the old cache
  # Write through a temp file so a session starting mid-refresh never reads a partial one.
  $tmp = "$Dest.tmp"
  [System.IO.File]::WriteAllText($tmp, $txt, (New-Object System.Text.UTF8Encoding($false)))
  Move-Item -LiteralPath $tmp -Destination $Dest -Force
} catch { }
exit 0
