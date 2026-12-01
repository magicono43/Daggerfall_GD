param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=180,
    [switch]$Development
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run="$project/tests/.runs/world-presentation-$Mode-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $run | Out-Null
. "$PSScriptRoot/run_artifacts.ps1"
$report=[ordered]@{schema='world-presentation-report-v1';status='incomplete';mode=$Mode;head=(& git -C $project rev-parse HEAD);sources=@{};limits='Focused IMP-024 Increment 1. Controlled placements and elapsed time, real complete DATA composition and media. No comprehensive checkpoint, export, full native restore or physical device qualification.'}
$report.classic_inputs=@{}
$inputGuards=[Collections.Generic.List[object]]::new()
foreach($area in @('scripts','content','tests','tools')) {
    foreach($path in @(& rg --files "$project/$area" -g '*.gd' -g '*.json' -g '*.bytes' -g '*.ps1' -g '!.runs/**') | Sort-Object) {
        $report.sources[[IO.Path]::GetRelativePath($project,$path)]=(Get-FileHash -LiteralPath $path).Hash
    }
}
try {
    foreach($name in @('TEXTURE.201','TEXTURE.210','PAL.PAL')) {
        $path=Join-Path $ClassicSource $name
        $inputGuards.Add([IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read))
        $report.classic_inputs[$name]=(Get-FileHash -LiteralPath $path).Hash
    }
    foreach($name in @('native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll','native/media/bin/media-runtime.sha256','project.godot')) {$report.sources[$name]=(Get-FileHash -LiteralPath (Join-Path $project $name)).Hash}
    @{sandbox=$run.Replace('\','/');mode='world-presentation';fixture='world-presentation-v1';classic_source=$ClassicSource.Replace('\','/');inputs=@{clock='controlled elapsed seconds';seed='none; stable SHA256 phase';input='simulated stock control signal'}} | ConvertTo-Json -Depth 10 | Set-Content "$run/fixture.json"
    $start=[Diagnostics.ProcessStartInfo]::new()
    $paired=$Godot.Replace('_console.exe','.exe')
    $start.FileName=if(Test-Path -LiteralPath $paired){$paired}else{$Godot}
    $start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    $arguments=@('--path',$project,'--max-fps','60','--',"--startup-fixture=$run/fixture.json")
    if($Mode -eq 'headless'){$arguments=@('--headless')+$arguments}
    foreach($argument in $arguments){$start.ArgumentList.Add($argument)}
    $start.Environment['APPDATA']="$run/roaming";$start.Environment['LOCALAPPDATA']="$run/local"
    $child=[Diagnostics.Process]::new();$child.StartInfo=$start
    if(!$child.Start()){throw 'Could not start owned world presentation child'}
    $stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
    Write-Output "World presentation $Mode : $run"
    $timedOut = !$child.WaitForExit($TimeoutSeconds*1000)
    if($timedOut){$child.Kill($true);$child.WaitForExit()}
    $stdout.GetAwaiter().GetResult() | Set-Content "$run/stdout.log"
    $stderr.GetAwaiter().GetResult() | Set-Content "$run/stderr.log"
    if($timedOut){throw 'Owned world presentation child timed out; preserved stdout/stderr'}
    if($child.ExitCode -ne 0 -or !(Test-Path "$run/result.json")){throw "World presentation failed; see $run"}
    $result=Get-Content "$run/result.json" -Raw | ConvertFrom-Json
    $report.result=$result
    if(!$result.ok -or $result.count -lt 45 -or ($Mode -eq 'rendered' -and $result.display -eq 'headless') -or ($Mode -eq 'headless' -and $result.display -ne 'headless')){throw 'Incomplete assertions or wrong display'}
    if((Get-Content "$run/stderr.log" -Raw) -match 'SCRIPT ERROR|Shader compilation failed|Parse Error'){throw 'Script/shader diagnostics rejected'}
    $faulting=Assert-RunArtifactPath $result.observations.invalid_contribution
    if(!$faulting.StartsWith(([IO.Path]::GetFullPath($run)+[IO.Path]::DirectorySeparatorChar),[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($faulting) -cne 'invalid-selected.json'){throw 'Unexpected relaunch repair target'}
    $report.relaunch_repair=@{source=$faulting;sha256=(Get-FileHash -LiteralPath $faulting).Hash;reason='Explicit fixture contribution recovery for a new process; original bytes retained at run root'}
    Move-Item -LiteralPath $faulting -Destination "$run/invalid-selected.json"
    @{sandbox=$run.Replace('\','/');mode='world-presentation';fixture='world-preference-relaunch-v1';classic_source=$ClassicSource.Replace('\','/');relaunch=$true;expected_preset=$result.observations.saved_preset_before_exit} | ConvertTo-Json -Depth 10 | Set-Content "$run/relaunch-fixture.json"
    $probeStart=[Diagnostics.ProcessStartInfo]::new();$probeStart.FileName=$start.FileName
    $probeStart.UseShellExecute=$false;$probeStart.CreateNoWindow=$true;$probeStart.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $probeStart.RedirectStandardOutput=$true;$probeStart.RedirectStandardError=$true
    foreach($argument in $arguments){$probeStart.ArgumentList.Add($argument.Replace("$run/fixture.json","$run/relaunch-fixture.json"))}
    $probeStart.Environment['APPDATA']="$run/roaming";$probeStart.Environment['LOCALAPPDATA']="$run/local"
    $probe=[Diagnostics.Process]::new();$probe.StartInfo=$probeStart
    if(!$probe.Start()){throw 'Could not start owned fresh preference process'}
    $probeOut=$probe.StandardOutput.ReadToEndAsync();$probeErr=$probe.StandardError.ReadToEndAsync()
    $probeTimeout= !$probe.WaitForExit($TimeoutSeconds*1000)
    if($probeTimeout){$probe.Kill($true);$probe.WaitForExit()}
    $probeOut.GetAwaiter().GetResult() | Set-Content "$run/relaunch.stdout.log"
    $probeErr.GetAwaiter().GetResult() | Set-Content "$run/relaunch.stderr.log"
    if($probeTimeout -or $probe.ExitCode -ne 0 -or !(Test-Path "$run/relaunch-result.json")){throw 'Fresh preference process failed'}
    $probeResult=Get-Content "$run/relaunch-result.json" -Raw | ConvertFrom-Json
    $report.relaunch=$probeResult
    if(!$probeResult.ok -or $probeResult.count -ne 6 -or (Get-Content "$run/relaunch.stderr.log" -Raw) -match 'SCRIPT ERROR|Shader compilation failed|Parse Error'){throw 'Fresh process preference assertions/diagnostics failed'}
    foreach($key in $report.sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $key)).Hash -cne $report.sources[$key]){throw "Source changed during verification: $key"}}
    foreach($name in $report.classic_inputs.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash -cne $report.classic_inputs[$name]){throw 'Read-only classic input changed'}}
    $report.status='pass'
    Write-Output "PASS $($result.count) focused $Mode assertions + $($probeResult.count) fresh-process preference assertions"
    if(!$Development){Complete-DirectReviewArtifacts -Root $run -OwnedChild $probe}
} finally {
    foreach($guard in $inputGuards){$guard.Dispose()}
    $report | ConvertTo-Json -Depth 35 | Set-Content "$run/report.json"
}
