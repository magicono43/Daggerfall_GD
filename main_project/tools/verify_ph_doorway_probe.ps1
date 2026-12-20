param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('dungeon','exterior','both')][string]$Side='both',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=120
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-doorway-probe-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$inputs=@('tests/ph_doorway_probe.gd','tools/verify_ph_doorway_probe.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @($inputs | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-doorway-probe-v1';stage=$Side;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='no simulation';input_sequence='publish stock, probe scoped geometry and MOVE handoffs'}}
$fixturePath=Join-Path $run 'fixture.json'
$fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/engine.log")){$start.ArgumentList.Add($argument)}
if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA']=Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
$process=[Diagnostics.Process]::new();$process.StartInfo=$start
if(!$process.Start()){throw 'Could not start PH doorway probe.'}
Write-Output "PH doorway probe $Mode $Side process $($process.Id): $run"
try {
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "PH doorway probe timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/stderr.log"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH doorway probe result: $run"}
    $result=Get-Content -LiteralPath "$run/result.json" -Raw | ConvertFrom-Json -AsHashtable
    if(!$result.ok -or $result.stage -ne $Side -or $result.fixture -ne $fixture.fixture -or $process.ExitCode -ne 0 -or $result.count -lt 5 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH doorway probe failed: $run"}
    foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
    Write-Output "PASS: $($result.count) $Mode $Side assertions. Reports: $run"
} finally { $process.Dispose() }
