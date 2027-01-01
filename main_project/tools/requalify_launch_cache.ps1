#requires -Version 7.2
# Explicit development command. A matching fingerprint needs no installation,
# engine launch, temporary project, report or source write.
[CmdletBinding()]
param([string]$Godot, [string]$ClassicSource, [switch]$RecoverOnly)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/launch_cache_inputs.ps1"
$project = $script:RunArtifactProject
$launchOptions = @{}
if ($Godot) { $launchOptions.Godot = $Godot }
if ($ClassicSource) { $launchOptions.ClassicSource = $ClassicSource }
$pending = Assert-RunArtifactPath "$script:RunArtifactBase/launch-cache.pending"

function Invoke-QualificationStage([string]$Base, [string]$Mode, [string]$Stage, [hashtable]$Expected) {
    $info = @{mode=$Mode; stage=$Stage}
    $report.stages += $info
    & "$Base/tools/profile_launch.ps1" @launchOptions -Mode $Mode -Stage $Stage -RunInfo $info
    $courses = if ($Stage -eq 'cache') {
        @('cache-seed','cache-hit','cache-fault','cache-recover','cache-layout-fault','cache-reopen')
    } else { $Stage }
    if (($info.passed -join ',') -cne ($courses -join ',') -or $info.running) { throw "Incomplete $Mode $Stage" }

    $identity = Get-Content -LiteralPath "$($info.root)/source-identity.json" -Raw | ConvertFrom-Json -AsHashtable
    if (!$report.engine) { $report.engine = $identity.engine_sha256 }
    if (!$report.engine -or $identity.engine_sha256 -cne $report.engine) { throw 'Engine changed during requalification.' }
    foreach ($key in $identity.files.Keys) {
        if ($identity.files[$key] -cne $Expected[$key.Replace('\','/')]) { throw "Unexpected launch source: $key" }
    }
    $info.checks = 0
    foreach ($course in $courses) {
        $result = Get-Content -LiteralPath "$($info.root)/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $observed = $result.observations
        $info.checks += $result.count
        if ($Stage -eq 'baselines') {
            # The baseline fixture disables the disk cache for both readers.
            if (!$observed.canonical -or !$observed.baselines) { throw 'Missing fresh/canonical comparison.' }
            foreach ($domain in 'geography.inputs','layout.inputs') {
                $packet = $observed.cache_probe[$domain+':packs/classic']
                if (!$packet.equal -or !$packet.original -or !$packet.sha256 -or !$packet.bytes) {
                    throw "Missing packet qualification for $domain"
                }
                $report.packets[$domain] = $packet
            }
            continue
        }
        if ($Stage -eq 'stock') { $observed = $observed.setup_preparation }
        elseif (!$observed.cache_complete) { throw "Incomplete cache assertions for $course" }
        if ($observed.cache_generator -cne $fingerprint.digest) { throw "Unexpected generator in $course" }
        if ($course -in 'cache-seed','cache-reopen') {
            foreach ($domain in $report.packets.Keys) {
                $fresh = $report.packets[$domain]
                $disk = $observed.packets[$domain]
                if ($disk.bytes -ne $fresh.bytes -or $disk.sha256 -cne $fresh.sha256) {
                    throw "Committed $domain differs from fresh output in $course"
                }
            }
        }
    }
}

function Invoke-LaunchQualification {
    $run = Assert-RunArtifactPath (Join-Path $script:RunArtifactBase ('lcq-'+[guid]::NewGuid().ToString('N')))
    $copy = Join-Path $run 'project'
    New-Item -ItemType Directory -Path $run | Out-Null
    "Launch cache requalification: $run"
    $report = [ordered]@{previous=$fingerprint.previous; measured=$fingerprint.digest; pin='unchanged'
        started=[DateTime]::UtcNow.ToString('o'); packets=@{}; stages=@(); ok=$false}
    $marker = Write-LaunchPending $run $fingerprint
    try {
        $original = Get-LaunchInputs $project
        if ($original[$cacheScript] -ne (Get-LaunchTextHash $fingerprint.original)) { throw 'Pin changed during setup.' }
        $candidate = $original.Clone()
        $candidate[$cacheScript] = (Get-LaunchTextHash $fingerprint.candidate).ToUpperInvariant()
        $report.inputs = $original.Count
        Invoke-QualificationStage $project headless baselines $original

        New-LaunchCopy $project $copy $original
        [IO.File]::WriteAllText("$copy/$cacheScript",$fingerprint.candidate,$cacheEncoding)
        Assert-LaunchInputs $copy $candidate
        Invoke-QualificationStage $copy headless cache $candidate
        Assert-LaunchInputs $copy $candidate
        Remove-LaunchCopy $copy
        $copy = $null
        Assert-LaunchInputs $project $original

        Invoke-LaunchPinUpdate $fingerprint $run $report {
            Invoke-QualificationStage $project headless stock $candidate
            Invoke-QualificationStage $project rendered cache $candidate
            Assert-LaunchInputs $project $candidate
        }
        $report.ok = $true
    } catch {
        $report.error = $_.Exception.Message
        throw
    } finally {
        try {
            if ($report.stages.running -contains $true) { throw 'Child exit unconfirmed. Copy cleanup deferred.' }
            if ($copy) { Remove-LaunchCopy $copy }
        } catch {
            $report.cleanup = $_.Exception.Message
            Write-Warning "Keep $run for inspection. $($report.cleanup)"
        }
        $report.finished = [DateTime]::UtcNow.ToString('o')
        $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$run/qualification.json"
        if ($report.pin -in 'unchanged','confirmed','restored') {
            if (![IO.File]::ReadAllText($pending).Equals($marker,[StringComparison]::Ordinal)) { throw "Changed marker: $pending" }
            # Commit only after confirmation and its report. A hard kill before
            # this rename still leaves an interrupted, uncredited qualification.
            [IO.File]::Move($pending,"$run/closed.json")
        }
    }
    "PASS launch cache $($fingerprint.previous) -> $($fingerprint.digest)"
}

# Preserve the read-only fast path. A pending update must be reconciled
# before testing for equality, even when the new pin already matches.
if (!(Test-Path -LiteralPath $pending)) {
    if ($RecoverOnly) { 'No pending launch cache qualification.'; return }
    $current = Get-LaunchFingerprint $project
    if ($current.digest -ceq $current.previous -and !(Test-Path -LiteralPath $pending)) {
        "SKIP launch cache current ($($current.count) generators): $($current.digest)"
        return
    }
}
$lock = Open-LaunchCacheLock
try {
    Repair-LaunchInterruption
    if ($RecoverOnly) { return }
    $fingerprint = Get-LaunchFingerprint $project
    if ($fingerprint.digest -ceq $fingerprint.previous) {
        "SKIP launch cache current ($($fingerprint.count) generators): $($fingerprint.digest)"
        return
    }
    Invoke-LaunchQualification
} finally { $lock.Dispose() }
