param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=180
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run="$project/tests/.runs/view-composition-$Mode-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $run | Out-Null
. "$PSScriptRoot/run_artifacts.ps1"
$report=[ordered]@{schema='view-composition-report-v1';status='incomplete';mode=$Mode;sources=@{};scope='Focused IMP-024 Increment 2 development. No comprehensive checkpoint or export.'}
$report.head=(& git -C $project rev-parse HEAD)
$report.classic_inputs=@{}
foreach($name in @('TEXTURE.201','TEXTURE.210','PAL.PAL','ART_PAL.COL')) {$report.classic_inputs[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash}
foreach($name in @('native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll','native/media/bin/media-runtime.sha256','project.godot')) {$report.sources[$name]=(Get-FileHash -LiteralPath (Join-Path $project $name)).Hash}
foreach($area in @('scripts','content','tests','tools')) {
    foreach($path in @(& rg --files "$project/$area" -g '*.gd' -g '*.gdshader' -g '*.json' -g '*.bytes' -g '*.ps1' -g '*.csv' -g '*.ini' -g '*.tscn' -g '*.ttf' -g '*.png' -g '*.wav' -g '*.svg' -g '!**/.runs/**') | Sort-Object) {
        $report.sources[[IO.Path]::GetRelativePath($project,$path)]=(Get-FileHash -LiteralPath $path).Hash
    }
}
foreach($path in @(& rg --files "$project/native" -g '*.gdextension')) {$report.sources[[IO.Path]::GetRelativePath($project,$path)]=(Get-FileHash -LiteralPath $path).Hash}
@{sandbox=$run.Replace('\','/');mode='view-composition';fixture='view-composition-v1';classic_source=$ClassicSource;controlled_focus=$true;inputs=@{input='simulated stock signals and viewport events';focus='explicit production focus_changed requests; OS focus notifications excluded only in this fixture';clock='controlled frame boundaries';placement='bounded controlled'}} | ConvertTo-Json -Depth 8 | Set-Content "$run/fixture.json"
try {
    $start=[Diagnostics.ProcessStartInfo]::new()
    $paired=$Godot.Replace('_console.exe','.exe')
    $start.FileName=if(Test-Path -LiteralPath $paired){$paired}else{$Godot}
    $report.engine_sha256=(Get-FileHash -LiteralPath $start.FileName).Hash
    $start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    $arguments=@('--path',$project,'--max-fps','60','--',"--startup-fixture=$run/fixture.json")
    if($Mode -eq 'headless'){$arguments=@('--headless')+$arguments}
    foreach($argument in $arguments){$start.ArgumentList.Add($argument)}
    $start.Environment['APPDATA']="$run/roaming";$start.Environment['LOCALAPPDATA']="$run/local"
    $child=[Diagnostics.Process]::new();$child.StartInfo=$start
    if(!$child.Start()){throw 'Could not start owned view child'}
    $report.main_pid=$child.Id
    $stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
    Write-Output "View composition $Mode : $run"
    $timedOut = !$child.WaitForExit($TimeoutSeconds*1000)
    if($timedOut){$child.Kill($true);$child.WaitForExit()}
    $stdout.GetAwaiter().GetResult() | Set-Content "$run/stdout.log"
    $stderr.GetAwaiter().GetResult() | Set-Content "$run/stderr.log"
    if($timedOut -or $child.ExitCode -ne 0 -or !(Test-Path "$run/result.json")){throw "View check failed; see $run"}
    $result=Get-Content "$run/result.json" -Raw | ConvertFrom-Json
    $report.result=$result
    if(!$result.ok -or $result.count -lt 45 -or ($Mode -eq 'rendered' -and $result.display -eq 'headless') -or ($Mode -eq 'headless' -and $result.display -ne 'headless')){throw 'Incomplete assertions or wrong display'}
    if((Get-Content "$run/stderr.log" -Raw) -match 'SCRIPT ERROR|Shader compilation failed|Parse Error'){throw 'Script/shader diagnostics rejected'}
    @{sandbox=$run.Replace('\','/');mode='view-composition';fixture='view-composition-v1';classic_source=$ClassicSource;relaunch=$true} | ConvertTo-Json -Depth 8 | Set-Content "$run/relaunch-fixture.json"
    $probeStart=[Diagnostics.ProcessStartInfo]::new();$probeStart.FileName=$start.FileName
    $probeStart.UseShellExecute=$false;$probeStart.CreateNoWindow=$true;$probeStart.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $probeStart.RedirectStandardOutput=$true;$probeStart.RedirectStandardError=$true
    foreach($argument in $arguments){$probeStart.ArgumentList.Add($argument.Replace("$run/fixture.json","$run/relaunch-fixture.json"))}
    $probeStart.Environment['APPDATA']="$run/roaming";$probeStart.Environment['LOCALAPPDATA']="$run/local"
    $probe=[Diagnostics.Process]::new();$probe.StartInfo=$probeStart
    if(!$probe.Start()){throw 'Could not start fresh view process'}
    $report.relaunch_pid=$probe.Id
    $probeOut=$probe.StandardOutput.ReadToEndAsync();$probeErr=$probe.StandardError.ReadToEndAsync()
    $probeTimeout= !$probe.WaitForExit($TimeoutSeconds*1000)
    if($probeTimeout){$probe.Kill($true);$probe.WaitForExit()}
    $probeOut.GetAwaiter().GetResult() | Set-Content "$run/relaunch.stdout.log"
    $probeErr.GetAwaiter().GetResult() | Set-Content "$run/relaunch.stderr.log"
    if($probeTimeout -or $probe.ExitCode -ne 0 -or !(Test-Path "$run/relaunch-result.json")){throw 'Fresh view process failed'}
    $report.relaunch=Get-Content "$run/relaunch-result.json" -Raw | ConvertFrom-Json
    if(!$report.relaunch.ok -or $report.relaunch.count -ne 7 -or (Get-Content "$run/relaunch.stderr.log" -Raw) -match 'SCRIPT ERROR|Shader compilation failed|Parse Error'){throw 'Fresh process assertions failed'}
    foreach($key in $report.sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $key)).Hash -cne $report.sources[$key]){throw "Source changed during verification: $key"}}
    foreach($name in $report.classic_inputs.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash -cne $report.classic_inputs[$name]){throw "Classic source changed: $name"}}
    $report.status='pass'
    Complete-DirectReviewArtifacts -Root $run -OwnedChild $probe
    Write-Output "PASS $($result.count) focused $Mode assertions + $($report.relaunch.count) fresh-process assertions"
} catch {
    $report.status='fail';$report.failure=$_.Exception.Message
    throw
} finally {
    $report | ConvertTo-Json -Depth 35 | Set-Content "$run/report.json"
}
