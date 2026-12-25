# PowerShell 7. Never use shortened text as input to a verification check.
function Format-VerificationValue($Value, [string]$OutputLevel) {
    $text = ConvertTo-Json -InputObject $Value -Depth 100 -Compress
    return Format-VerificationText $text $OutputLevel
}

function Format-VerificationText([string]$Text, [string]$OutputLevel, [int]$Start=0) {
    if ($OutputLevel -eq 'Summary' -and $Text.Length -gt 240) {
        $prefix = if ($Start) { '...' } else { '' }
        $part = $Text.Substring($Start,[math]::Min(240,$Text.Length-$Start))
        return "$prefix$part... ($($Text.Length) chars, see Full)"
    }
    return $Text
}

# Keep a late difference visible even when two large arrays share a prefix.
function Format-VerificationMismatch($Expected, $Actual, [string]$OutputLevel) {
    $left = ConvertTo-Json -InputObject $Expected -Depth 100 -Compress
    $right = ConvertTo-Json -InputObject $Actual -Depth 100 -Compress
    $start = 0
    $offset = ''
    if ($OutputLevel -eq 'Summary' -and $left.Length -gt 240 -and $right.Length -gt 240) {
        $i = 0
        while ($i -lt $left.Length -and $i -lt $right.Length -and $left[$i] -ceq $right[$i]) { $i++ }
        if ($i -ge 240) {
            $start = $i - 60
            $offset = "JSON offset $i "
        }
    }
    "$($offset)expected=$(Format-VerificationText $left $OutputLevel $start) actual=$(Format-VerificationText $right $OutputLevel $start)"
}

# Check original streams and the child outcome independently of the display level.
function Read-PerformanceTerminal {
    param([string]$Case, [string]$ScriptName, [string]$Log, [string]$Errors,
          [int]$ExitCode, [bool]$TimedOut, [string]$Run, [string]$OutputLevel)
    if ($timedOut) { throw "INCOMPLETE timeout: $run" }
    if ($exitCode -eq 2) { throw "INCOMPLETE required check unavailable: $run" }
    $pattern = switch ($scriptName) {
        'source_mechanism_idle_cases' { '(?m)^(\{.+\})\s*$' }
        'source_mechanism_cases' { '(?m)^MECHANISMS (.+)$' }
        default { '(?m)^PERFORMANCE (.+)$' }
    }
    $records = [regex]::Matches($log,$pattern)
    if ($log -notmatch 'Godot Engine v4\.7\.2\.stable' -or $records.Count -ne 1) {
        throw "INCOMPLETE missing engine or unique terminal result (exit=$exitCode): $run"
    }
    try { $result = $records[0].Groups[1].Value | ConvertFrom-Json -AsHashtable -NoEnumerate }
    catch { throw "INCOMPLETE malformed terminal result (exit=$exitCode): $run" }
    if ($result -isnot [Collections.IDictionary] -or $result.failures -isnot [array] -or
        $result.checks -isnot [long] -or $result.checks -lt 1 -or
        ($scriptName -eq 'performance_cases' -and $result.case -cne $Case) -or
        ($Case -eq 'idle' -and ($result.suite -cne 'source-mechanism-idle' -or $result.ok -isnot [bool]))) {
        throw "INCOMPLETE unexpected result (exit=$exitCode): $run"
    }
    $examples = if ($OutputLevel -eq 'Summary' -and $result.failures.Count) {
        foreach ($failure in $result.failures | Select-Object -First 5) {
            if ($failure -is [Collections.IDictionary] -and $failure.Contains('expected') -and $failure.Contains('actual')) {
                "$($failure.check)$($failure.case) $(Format-VerificationMismatch $failure.expected $failure.actual $OutputLevel)"
            } else { Format-VerificationValue $failure $OutputLevel }
        }
        if ($result.failures.Count -gt 5) { "See stdout.log for $($result.failures.Count - 5) further failures." }
    }
    if ($exitCode -ne 0 -or $result.failures.Count -or ($Case -eq 'idle' -and !$result.ok) -or
        $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)' -or
        $log -match '(?m)^\s*(?:SCRIPT )?ERROR:') {
        $reason = "FAILED $Case (exit=$exitCode checks=$($result.checks) failures=$($result.failures.Count)): $run"
        throw (@($reason) + @($examples) -join [Environment]::NewLine)
    }
    return $result
}

# Keep an indented Godot backtrace with its message. Two locations or stacks
# with the same headline are different diagnostics. Line numbers refer to the raw file.
function Write-VerificationLog {
    param([string]$Path, [string]$OutputLevel='Summary', [switch]$DiagnosticsOnly)
    $file = Get-Item -LiteralPath $Path -ErrorAction Stop
    if ($OutputLevel -eq 'Full') {
        Get-Content -LiteralPath $file.FullName -Raw
        return
    }
    $limit = if ($OutputLevel -eq 'Summary') { 5 } else { [int]::MaxValue }
    $events = [Collections.Specialized.OrderedDictionary]::new([StringComparer]::Ordinal)
    $counts = @{error=0; warning=0}
    $omitted = @{error=0; warning=0}
    $shown = @{error=0; warning=0}
    $lineNumber = 0
    $diagnostic = '^\s*(?:SCRIPT |USER |SHADER |FATAL )?(ERROR|WARNING):'
    $reader = [IO.File]::OpenText($file.FullName)
    try {
        $line = $reader.ReadLine()
        while ($null -ne $line) {
            $lineNumber++
            if ($line -notmatch $diagnostic) {
                $line = $reader.ReadLine()
                continue
            }
            $kind = $Matches[1]
            $counts[$kind]++
            $first = $lineNumber
            $block = [Text.StringBuilder]::new($line)
            $line = $reader.ReadLine()
            while ($line -match '^\s+\S' -and $line -notmatch $diagnostic) {
                $lineNumber++
                [void]$block.AppendLine().Append($line)
                $line = $reader.ReadLine()
            }
            $key = $block.ToString()
            if ($events.Contains($key)) {
                $events[$key].last = $first
                $events[$key].times++
            } elseif ($shown[$kind] -lt $limit) {
                $events[$key] = @{first=$first; last=$first; times=1}
                $shown[$kind]++
            } else { $omitted[$kind]++ }
        }
    } finally { $reader.Dispose() }

    if ($DiagnosticsOnly -and !$events.Count) { return }
    "$($file.Name): $lineNumber lines, error=$($counts.error) warning=$($counts.warning)"
    foreach ($key in $events.Keys) {
        $item = $events[$key]
        $at = if ($item.times -eq 1) { "L$($item.first)" } else { "$($item.times)x L$($item.first)..$($item.last)" }
        $message = if ($OutputLevel -eq 'Summary' -and $key.Length -gt 380) { $key.Substring(0,380)+'... [see Full]' } else { $key }
        "$at $message"
    }
    if ($omitted.error -or $omitted.warning) {
        "More occurrences: error=$($omitted.error) warning=$($omitted.warning). Use -OutputLevel Detailed."
    }
    if (!$DiagnosticsOnly -and !$events.Count -and $lineNumber) {
        Get-Content -LiteralPath $file.FullName -Tail 3 | ForEach-Object {
            if ($_.Length -gt 240) { $_.Substring(0,240)+'... [see Full]' } else { $_ }
        }
    }
}
