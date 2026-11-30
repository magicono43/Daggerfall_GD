param([switch]$Headless,[switch]$NpcProbe,[switch]$Check)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/../../..")
$run=Join-Path $project ('tests/.runs/imp021-mod-review-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$fixture=@{sandbox=$run.Replace('\','/');mode='world-retrieval';fixture='imp021-mod-support-review-v1';classic_source='C:/Games/Daggerfall/arena2';unreadable_root='';interactive_review=$false;npc_probe=[bool]$NpcProbe;inputs=@{seed='32 zero bytes';clock=0;input_sequence='review-only simulated events and stock handlers'}}
$fixturePath=Join-Path $run 'fixture.json'
$fixture | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $fixturePath
$source=[ordered]@{}
foreach($path in @(& git -C "$project/.." ls-files main_project/scripts main_project/content main_project/tests main_project/tools)) {
 if([IO.Path]::GetExtension($path) -in @('.gd','.json','.ps1')){$source[$path]=(Get-FileHash -LiteralPath (Join-Path "$project/.." $path)).Hash}
}
foreach($file in Get-ChildItem -LiteralPath $PSScriptRoot -File){$source[$file.FullName]=(Get-FileHash -LiteralPath $file.FullName).Hash}
@{head=(& git -C "$project/.." rev-parse HEAD);inputs=$source} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity.json')
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe'
$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
foreach($a in @('--path',$project,'--max-fps','60','--script',"$PSScriptRoot/runner.gd")){$start.ArgumentList.Add($a)}
if($Headless){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--');$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA']=Join-Path $run 'roaming';$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
$process=[Diagnostics.Process]::new();$process.StartInfo=$start
if(!$process.Start()){throw 'Review engine did not start'}
Write-Output "REVIEW ROOT $run"
$stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
if(!$process.WaitForExit(240000)){$process.Kill($true);$process.WaitForExit();throw "Review timed out: $run"}
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$stderr.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
Write-Output "Engine exit $($process.ExitCode); $run"
$changed=@()
foreach($path in $source.Keys){
 $absolute=if([IO.Path]::IsPathRooted($path)){$path}else{Join-Path "$project/.." $path}
 if(!(Test-Path -LiteralPath $absolute) -or (Get-FileHash -LiteralPath $absolute).Hash -cne $source[$path]){$changed+=$path}
}
@{unchanged=($changed.Count -eq 0);changed=$changed} | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath (Join-Path $run 'source-after.json')
if($changed.Count){throw "Review inputs changed during execution: $run"}
if(Test-Path -LiteralPath (Join-Path $run 'result.json')) {
 $result=Get-Content -Raw -LiteralPath (Join-Path $run 'result.json') | ConvertFrom-Json -AsHashtable
 Write-Output "Observed $($result.count) checks; overall=$($result.ok) (review findings may intentionally fail expectations)"
 $result.checks | Where-Object {$_.expected -cne $_.actual -and ($_.expected -is [string])} | ConvertTo-Json -Depth 10
}
if($Check -and ($process.ExitCode -ne 0 -or !$result.ok)){throw "Repair regression failed: $run"}
