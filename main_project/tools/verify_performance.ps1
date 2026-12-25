param(
    [Parameter(Mandatory)][string]$Case,
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [ValidateSet('Summary','Detailed','Full')][string]$OutputLevel='Summary'
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
. "$PSScriptRoot/performance_report.ps1"
. "$PSScriptRoot/verification_output.ps1"
$project=$script:RunArtifactProject
$run=Assert-RunArtifactPath (Join-Path $project "tests/.runs/performance-$Mode-$([guid]::NewGuid().ToString('N'))")
New-Item -ItemType Directory -Path $run | Out-Null
Write-Output "Performance $Mode $Case at $run"
$scriptName='performance_cases'
if($Case -in @('scale','wait_revision','refine','enemy_policy')){$scriptName='source_mechanism_cases'}
if($Case -eq 'idle'){$scriptName='source_mechanism_idle_cases'}
New-Item -ItemType Directory -Path "$run/user" | Out-Null
@{case=$Case;mode=$Mode;script=$scriptName;fps=60;engine=(Get-FileHash -LiteralPath $Godot).Hash;
  fixture=(Get-FileHash -LiteralPath "$project/tests/$scriptName.gd").Hash;
  collector=(Get-FileHash -LiteralPath "$project/scripts/performance/collector.gd").Hash} |
    ConvertTo-Json | Set-Content -LiteralPath "$run/user/fixture.json"
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=$Godot
$start.UseShellExecute=$false
$start.CreateNoWindow=$true
$start.RedirectStandardOutput=$true
$start.RedirectStandardError=$true
$start.Environment['APPDATA']=Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
foreach($arg in @('--path',$project,'--log-file',"$run/engine.log",'--max-fps','60')){$start.ArgumentList.Add($arg)}
if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
foreach($arg in @('--script',"res://tests/$scriptName.gd",'--',$Case)){$start.ArgumentList.Add($arg)}
$process=[Diagnostics.Process]::Start($start)
try {
    $out=$process.StandardOutput.ReadToEndAsync()
    $err=$process.StandardError.ReadToEndAsync()
    $timedOut = !$process.WaitForExit(60000)
    if ($timedOut) { $process.Kill($true); $process.WaitForExit() }
    $log=$out.GetAwaiter().GetResult()
    $errors=$err.GetAwaiter().GetResult()
    $log | Set-Content -LiteralPath "$run/stdout.log"
    $errors | Set-Content -LiteralPath "$run/stderr.log"
    $exitCode = $process.ExitCode
    @{exit_code=$exitCode; timed_out=$timedOut; case=$Case; mode=$Mode} |
        ConvertTo-Json | Set-Content -LiteralPath "$run/process.json"
    if ($OutputLevel -eq 'Full') { $log; $errors }
    else {
        if ($OutputLevel -eq 'Detailed') { $log -replace '(?m)^(?:REPORT|LEVEL) .+\r?\n?','' }
        else { Write-VerificationLog "$run/stdout.log" -DiagnosticsOnly }
        if ($errors.Trim()) { Write-VerificationLog "$run/stderr.log" $OutputLevel }
    }
    $result = Read-PerformanceTerminal $Case $scriptName $log $errors $exitCode $timedOut $run $OutputLevel
    $detail = ''
    if($Case -eq 'report'){
        $reports = [regex]::Matches($log,'(?m)^REPORT (.+)$')
        if ($reports.Count -ne 1) { throw "INCOMPLETE expected one report: $run" }
        $reports[0].Groups[1].Value | Set-Content -LiteralPath "$run/report.json"
        $profile = Read-ProfileReport "$run/report.json"
        if ($profile.environment.mode -ne $Mode -or $profile.checks -ne $result.checks) {
            throw "INCOMPLETE profile mode or check count mismatch: $run"
        }
        $detail = " $($profile.metrics.Count) metrics in report.json"
    }
    if($Case -eq 'scale'){
        $levels=@{}
        foreach($match in [regex]::Matches($log,'(?m)^LEVEL (.+)$')){
            $json=$match.Groups[1].Value
            $r=$json | ConvertFrom-Json -AsHashtable
            $id="$($r.workload.scenario)-$($r.workload.population)"
            if($r.outcome -cne 'passed' -or $id -cnotmatch '^(remote|near|active)-(3|12)$' -or $levels.Contains($id)){throw 'INCOMPLETE scale level'}
            $levels[$id]=$true
            $json | Set-Content -LiteralPath "$run/$id.json"
            $level = Read-ProfileReport "$run/$id.json"
            if ($level.environment.mode -ne $Mode) { throw "INCOMPLETE scale mode: $id" }
        }
        if($levels.Count -ne 6){throw 'INCOMPLETE missing scale levels'}
        $detail = " levels=$(($levels.Keys | Sort-Object) -join ',')"
    }
    Complete-DirectReviewArtifacts -Root $run -OwnedChild $process -Brief:($OutputLevel -eq 'Summary')
    Write-Output "PASS $Case $Mode checks=$($result.checks)$detail"
} finally {$process.Dispose()}
