param(
    [Parameter(Mandatory)][string]$Case,
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe'
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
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
    if(!$process.WaitForExit(60000)){$process.Kill($true); $process.WaitForExit(); throw 'INCOMPLETE timeout'}
    $log=$out.GetAwaiter().GetResult()
    $errors=$err.GetAwaiter().GetResult()
    $log | Set-Content -LiteralPath "$run/stdout.log"
    $errors | Set-Content -LiteralPath "$run/stderr.log"
    Write-Output ($log -replace '(?m)^LEVEL .+$','')
    if($process.ExitCode -eq 2){throw 'INCOMPLETE required check unavailable'}
    if($process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "FAILED $Case $errors"}
    $pattern=if($Case -eq 'idle'){'(?m)^(\{.+\})\s*$'}else{'(?m)^(?:PERFORMANCE|MECHANISMS) (.+)$'}
    if($log -notmatch 'Godot Engine v4\.7\.2\.stable' -or $log -notmatch $pattern){throw 'INCOMPLETE missing expected result or engine'}
    $result=$Matches[1] | ConvertFrom-Json -AsHashtable
    if($Case -eq 'idle' -and ($result.suite -cne 'source-mechanism-idle' -or !$result.ok)){throw 'INCOMPLETE missing idle case'}
    if(($scriptName -eq 'performance_cases' -and $result.case -cne $Case) -or $result.checks -lt 1 -or $result.failures.Count){throw 'INCOMPLETE unexpected result'}
    if($Case -eq 'report'){
        if($log -notmatch '(?m)^REPORT (.+)$'){throw 'INCOMPLETE missing report'}
        $Matches[1] | Set-Content -LiteralPath "$run/report.json"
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
        }
        if($levels.Count -ne 6){throw 'INCOMPLETE missing scale levels'}
    }
    Complete-DirectReviewArtifacts -Root $run -OwnedChild $process
} finally {$process.Dispose()}
