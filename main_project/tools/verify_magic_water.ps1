param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('basic','native','phase-native','phase-reader','lethal','invalid-breath','recall','expiry')][string]$Stage='basic',
    [string]$ReadRun,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/magic-water-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
if($Stage -eq 'phase-reader'){
    if(!$ReadRun){throw 'Supply the phase-native root with -ReadRun.'}
    $writer=Get-Content -LiteralPath "$ReadRun/phase-native-result.json" -Raw | ConvertFrom-Json
    if(!$writer.ok -or $writer.stage -ne 'phase-native'){throw 'Expected a successful water writer.'}
    New-Item -ItemType Directory -Path "$run/user" | Out-Null
    Copy-Item -Recurse -LiteralPath "$ReadRun/user/saves" -Destination "$run/user/saves"
    Copy-Item -LiteralPath "$ReadRun/water-native.json" -Destination "$run/water-native.json"
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{};classic_sources=[ordered]@{}}
foreach($source in @('SPOP.RCI','ART_PAL.COL','FONT0003.FNT','SPBK00I0.IMG','ICON00I0.IMG','MASK04I0.IMG','SPELLS.STD','MAGIC.DEF','DAGGER.SND','FIRE00C6.CIF','FRST00C6.CIF','POIS00C6.CIF','SHOK00C6.CIF','MJIC00C6.CIF')){
    $sourcePath=Join-Path $ClassicSource $source
    if(Test-Path -LiteralPath $sourcePath){$identity.classic_sources[$source]=(Get-FileHash -LiteralPath $sourcePath).Hash}
}
$cases=@('magic_water','magic_traversal','magic_timed','magic_health','magic_casting','magic_selection','ph_character_sheet','replacement_fixture','ph_status','ph_geometry','m2_persistence','m2_entry','text','mod')
$inputs=@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.csv')})
foreach($case in $cases){$casePath=Join-Path $project ('tests/'+$case+$(if($case -eq 'replacement_fixture'){'.gd'}else{'_cases.gd'}));$inputs+=Get-Item -LiteralPath $casePath}
$inputs+=@(Get-Item $PSCommandPath,"$project/project.godot","$project/tests/startup_media_fixture.gd","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")
foreach($entry in $inputs){$identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$courses=@($Stage)
foreach($course in $courses){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='magic-water-v1';stage=$course;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary PH / real paid casts and impacts / explicit scoped COMBAT and MOVE consumers'}}
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Godot;$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--');$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming';$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start traversal check.'}
    Write-Output "Traversal $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Traversal check timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult();$errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    @{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;utc=[DateTime]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing defense result: $run"}
    Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
    $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
    if(!$result.ok -or $result.fixture -ne 'magic-water-v1' -or $result.stage -ne $course -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Traversal check failed: $run"}
    foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
    foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
    Write-Output "PASS: $($result.count) focused defense $course assertions. Reports: $run"
    $process.Dispose()
}


