# UserPromptSubmit hook: token-saving guards based on a log analysis of this machine (2026-11-17).
#
# 1. Stale-cache guard (blocks once).
#    Resuming a large session after the cache TTL rewrites the whole context. These rebuilds
#    were 18.3% of all main-session cache writes, ~148k tokens each. A fresh session with a
#    short reminder starts at ~35k tokens.
#    Rule: time since last assistant reply > $TtlMinutes AND last context > $MinContextTokens.
#
# 2. Stale-compact guard (blocks once).
#    51 of 101 compactions ran after a break longer than the TTL, so each first re-read the
#    whole (median 225k) context uncached. /clear plus a reminder is cheaper.
#    Rule: same as 1, applied to /compact. Other slash commands always pass.
#
# 3. Large-context nudge (never blocks, shows a note).
#    Requests of 300k+ tokens were 10% of calls but 20% of all prompt tokens.
#    Rule: note once per session when context crosses each of $NudgeTiers. The tier resets
#    when context drops back below it (after /compact), so it can fire again later.
#
# Block override: send again within $OverrideMinutes and the prompt goes through.
# Reads only timestamps and token counts from the transcript, never message text.
# Any error -> allow the prompt (fail open).

$TtlMinutes       = 60       # 1-hour cache TTL (Claude subscription default)
$MinContextTokens = 50000    # below this a stale resume costs about the same as a fresh start
$OverrideMinutes  = 10       # resend window after a block
$NudgeTiers       = @(250000, 400000)

function Find-LastAssistant($lines) {
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $line = $lines[$i]
        if ($line -notmatch '"type":\s*"assistant"' -or $line -notmatch '"usage"') { continue }
        try { $rec = $line | ConvertFrom-Json } catch { continue }   # first line of a chunk may be cut
        if ($rec.isSidechain -eq $true) { continue }
        if ($rec.isApiErrorMessage -eq $true) { continue }
        if (-not $rec.message.usage -or -not $rec.timestamp) { continue }
        return $rec
    }
    return $null
}

try {
    $raw = [Console]::In.ReadToEnd()
    $hook = $raw | ConvertFrom-Json

    $prompt    = ([string]$hook.prompt).TrimStart()
    $isSlash   = $prompt.StartsWith('/')
    $isCompact = $prompt -match '^/compact(\s|$)'
    if ($isSlash -and -not $isCompact) { exit 0 }

    $transcript = [string]$hook.transcript_path
    if (-not $transcript -or -not (Test-Path -LiteralPath $transcript)) { exit 0 }

    # Find the last main-thread assistant record that carries usage.
    # Read the file's tail directly: Get-Content -Tail takes ~20 s on a 1.6 MB transcript.
    $last = $null
    foreach ($chunk in @(524288, 4194304)) {
        $fs = [IO.File]::Open($transcript, 'Open', 'Read', 'ReadWrite')
        try {
            $n = [int][Math]::Min([int64]$chunk, $fs.Length)
            $fs.Seek(-$n, 'End') | Out-Null
            $buf = New-Object byte[] $n
            $read = $fs.Read($buf, 0, $n)
        } finally { $fs.Close() }
        $lines = [Text.Encoding]::UTF8.GetString($buf, 0, $read) -split "`n"
        $last = Find-LastAssistant $lines
        if ($last -or $n -lt $chunk) { break }
    }
    if (-not $last) { exit 0 }

    $u = $last.message.usage
    $context = [int64]$u.input_tokens + [int64]$u.cache_read_input_tokens + [int64]$u.cache_creation_input_tokens
    $lastTime = [DateTimeOffset]::Parse([string]$last.timestamp)
    $gapMin = ([DateTimeOffset]::UtcNow - $lastTime).TotalMinutes
    $k = [int][Math]::Round($context / 1000)

    $stateDir = Join-Path $env:USERPROFILE '.claude\hooks\state'
    if (-not (Test-Path -LiteralPath $stateDir)) { New-Item -ItemType Directory -Path $stateDir | Out-Null }
    $sid = ([string]$hook.session_id) -replace '[^A-Za-z0-9-]', ''

    # --- 1 and 2: stale cache ---
    if ($gapMin -gt $TtlMinutes -and $context -gt $MinContextTokens) {
        $marker = Join-Path $stateDir "stale-$sid.txt"
        if (Test-Path -LiteralPath $marker) {
            $age = ((Get-Date) - (Get-Item -LiteralPath $marker).LastWriteTime).TotalMinutes
            Remove-Item -LiteralPath $marker -Force
            if ($age -le $OverrideMinutes) { exit 0 }
        }
        Set-Content -LiteralPath $marker -Value (Get-Date -Format o) -Encoding UTF8

        $h = [int][Math]::Floor($gapMin / 60)
        $m = [int]($gapMin % 60)
        if ($isCompact) {
            $reason = "Cache expired: ${h}h ${m}m since the last reply. Compacting now first re-reads all " +
                      "~${k}k tokens uncached, then summarises. /clear plus a 3-line reminder starts at ~35k. " +
                      "To compact anyway, send /compact again within $OverrideMinutes minutes."
        } else {
            $reason = "Cache expired: ${h}h ${m}m since the last reply, ~${k}k tokens of context. " +
                      "Continuing here re-writes the whole context. Start a new session with a 3-line reminder " +
                      "(or /clear). To continue here anyway, send your message again within $OverrideMinutes minutes."
        }
        @{ decision = 'block'; reason = $reason } | ConvertTo-Json -Compress
        exit 0
    }

    if ($isSlash) { exit 0 }

    # --- 3: large-context nudge ---
    $tierFile = Join-Path $stateDir "ctx-$sid.txt"
    $warned = 0
    if (Test-Path -LiteralPath $tierFile) { $warned = [int64](Get-Content -LiteralPath $tierFile -TotalCount 1) }
    $tier = 0
    foreach ($t in $NudgeTiers) { if ($context -ge $t) { $tier = $t } }

    if ($tier -eq 0) {
        if ($warned -ne 0) { Remove-Item -LiteralPath $tierFile -Force }
        exit 0
    }
    if ($tier -lt $warned) { Set-Content -LiteralPath $tierFile -Value $tier -Encoding ASCII; exit 0 }
    if ($tier -eq $warned) { exit 0 }

    Set-Content -LiteralPath $tierFile -Value $tier -Encoding ASCII
    $msg = "Context is ~${k}k tokens. Each message now re-sends all of it. " +
           "Consider /compact, or a fresh session with a 3-line reminder."
    @{ systemMessage = $msg } | ConvertTo-Json -Compress
    exit 0
}
catch {
    exit 0
}
