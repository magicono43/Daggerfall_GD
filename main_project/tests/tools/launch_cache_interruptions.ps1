# Fast process-boundary tests. Only a disposable copy can enter the worker branch.
param([ValidateSet('before','after','restored','closed')][string]$Worker)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/../../tools/launch_cache_inputs.ps1"
if ($Worker) {
    if ($script:RunArtifactProject -notmatch '[\\/]tests[\\/]\.runs[\\/]lcq-stop-[0-9a-f]{32}[\\/]project$') {
        throw 'Expected a disposable interruption test.'
    }
    $lock = Open-LaunchCacheLock
    $fp = Get-LaunchFingerprint $script:RunArtifactProject
    $run = Join-Path $script:RunArtifactBase ('lcq-'+[guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $run | Out-Null
    $marker = Write-LaunchPending $run $fp
    function Wait-ForTermination {
        [IO.File]::WriteAllText("$script:RunArtifactBase/ready",$run)
        Start-Sleep -Seconds 60
        throw 'Controller did not terminate the test worker.'
    }
    if ($Worker -eq 'before') { Wait-ForTermination }
    try {
        Invoke-LaunchPinUpdate $fp $run @{} {
            if ($Worker -eq 'after') { Wait-ForTermination }
            if ($Worker -eq 'restored') { throw 'fixture failure' }
        }
    } catch { if ($_.Exception.Message -ne 'fixture failure') { throw } }
    if ($Worker -eq 'closed') { [IO.File]::Move("$script:RunArtifactBase/launch-cache.pending","$run/closed.json") }
    Wait-ForTermination
}

$root = Assert-RunArtifactPath "$script:RunArtifactBase/lcq-stop-$([guid]::NewGuid().ToString('N'))"
"Launch interruption checks: $root"
$fixture = Join-Path $root 'project'
$base = "$fixture/tests/.runs"
$pending = "$base/launch-cache.pending"
$pin = "$fixture/$cacheScript"
$tool = "$fixture/tools/requalify_launch_cache.ps1"
New-Item -ItemType Directory -Path "$fixture/scripts/data","$fixture/tools","$fixture/tests/tools",$base | Out-Null
foreach ($name in 'launch_cache_inputs.ps1','requalify_launch_cache.ps1','run_artifacts.ps1') {
    Copy-Item -LiteralPath "$script:RunArtifactProject/tools/$name" -Destination "$fixture/tools"
}
Copy-Item -LiteralPath $PSCommandPath -Destination "$fixture/tests/tools"
[IO.File]::WriteAllText("$fixture/scripts/data/one.gd","one")
$source = 'const GENERATORS := ["one"]'+[Environment]::NewLine+'const GENERATOR_HASH := "'+('0'*64)+'"'
[IO.File]::WriteAllText($pin,$source)
$fp = Get-LaunchFingerprint $fixture
$checks = @()
function Assert-Interruption([string]$Name,[bool]$OK) {
    if (!$OK) { throw "Failed: $Name" }
    $script:checks += $Name
}
function Assert-Blocked([string]$Pattern) {
    $before = (Get-FileHash -LiteralPath $pin).Hash
    $message = ''
    try { & $tool -RecoverOnly | Out-Null } catch { $message = $_.Exception.Message }
    Assert-Interruption "Blocked $Pattern" ($message -match $Pattern -and
        (Test-Path -LiteralPath $pending) -and (Get-FileHash -LiteralPath $pin).Hash -ceq $before)
}
foreach ($case in 'before','after','restored','closed') {
    $start = [Diagnostics.ProcessStartInfo]::new((Get-Process -Id $PID).Path)
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WindowStyle = 'Hidden'
    $start.RedirectStandardError = $true
    foreach ($arg in '-NoProfile','-File',"$fixture/tests/tools/launch_cache_interruptions.ps1",'-Worker',$case) {
        $start.ArgumentList.Add($arg)
    }
    $child = [Diagnostics.Process]::Start($start)
    try {
        $timer = [Diagnostics.Stopwatch]::StartNew()
        while (!(Test-Path -LiteralPath "$base/ready")) {
            if ($child.WaitForExit(25)) { throw $child.StandardError.ReadToEnd() }
            if ($timer.Elapsed.TotalSeconds -gt 20) { throw "Timed out: $case" }
        }
        $run = Assert-RunArtifactPath ([IO.File]::ReadAllText("$base/ready"))
        if ($case -ne 'closed') { Assert-Blocked 'Cannot acquire' }
    } finally {
        if (!$child.HasExited) { $child.Kill() }
        $child.WaitForExit()
        $child.Dispose()
    }
    [IO.File]::Move("$base/ready","$run/$case.txt")
    $updated = $case -in 'after','closed'
    Assert-Interruption "$case pin at kill" ([IO.File]::ReadAllText($pin) -ceq $(if ($updated) {$fp.candidate} else {$source}))
    if ($case -eq 'before') {
        $json = [IO.File]::ReadAllText($pending)
        [IO.File]::WriteAllText($pending,$json.Replace($fp.digest,('f'*64)))
        Assert-Blocked 'Invalid pin pair'
        [IO.File]::WriteAllText($pending,$json)
    }
    if ($case -eq 'after') {
        $json = [IO.File]::ReadAllText($pending)
        [IO.File]::WriteAllText($pending,'{')
        Assert-Blocked 'Unrecognized'
        [IO.File]::WriteAllText($pending,$json.Replace('lcq-','wrong-'))
        Assert-Blocked 'Invalid run binding'
        [IO.File]::WriteAllText($pending,$json)
        [IO.File]::AppendAllText($pin,'later work')
        Assert-Blocked 'Pin source changed'
        [IO.File]::WriteAllText($pin,$fp.candidate)
        [IO.File]::AppendAllText("$run/publish.before",'damage')
        Assert-Blocked 'Unverified pin backup'
        [IO.File]::WriteAllText("$run/publish.before",$source)
        # Recovery needs only the exact pin pair, even after a generator edit.
        [IO.File]::AppendAllText("$fixture/scripts/data/one.gd",'changed')
    }
    & $tool -RecoverOnly
    $expected = if ($case -eq 'closed') { $fp.candidate } else { $source }
    Assert-Interruption "$case recovery" ([IO.File]::ReadAllText($pin) -ceq $expected -and
        !(Test-Path -LiteralPath $pending) -and !(Test-Path -LiteralPath "$base/launch-cache.lock") -and
        ((Test-Path -LiteralPath "$run/interrupted.json") -eq ($case -ne 'closed')))
    & $tool -RecoverOnly | Out-Null
    Assert-Interruption "$case repeated recovery" ([IO.File]::ReadAllText($pin) -ceq $expected)
    if ($case -eq 'closed') {
        [IO.File]::Copy("$run/closed.json",$pending)
        Assert-Blocked 'already closed'
        [IO.File]::Move($pending,"$run/rejected-replay.json")
    }
    [IO.File]::WriteAllText("$fixture/scripts/data/one.gd","one")
}
@{ok=$true; count=$checks.Count; checks=$checks} | ConvertTo-Json | Set-Content -LiteralPath "$root/result.json"
"PASS hard interruption checks=$($checks.Count)"
