param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('lift','source','reader','mods','speed','incompatible')][string]$Focus='lift',
    [string]$ReadRun='',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# Focused ordinary PH lift writer and independent cold reader. No copy/export.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-lift-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
if($Focus -eq 'reader'){
    $run=[IO.Path]::GetFullPath($ReadRun)
    $allowed=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$run.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath (Join-Path $run 'lift-native-expected.json'))){throw 'Reader requires an existing owned PH lift run with committed expected facts.'}
}
if(!(Test-Path -LiteralPath $run)){New-Item -ItemType Directory -Path $run | Out-Null}
if($Focus -eq 'incompatible'){
    $sourceRun=[IO.Path]::GetFullPath($ReadRun)
    $allowed=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$sourceRun.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath (Join-Path $sourceRun 'lift-native-expected.json'))){throw 'Incompatible course requires a prior owned lift generation.'}
    New-Item -ItemType Directory -Path (Join-Path $run 'user') | Out-Null
    Copy-Item -LiteralPath (Join-Path $sourceRun 'user/saves') -Destination (Join-Path $run 'user/saves') -Recurse
    Copy-Item -LiteralPath (Join-Path $sourceRun 'lift-native-expected.json') -Destination (Join-Path $run 'lift-native-expected.json')
    @{source=$sourceRun;purpose='Read-only generation input copied for incompatible effective-motion preflight';expected_sha256=(Get-FileHash -LiteralPath (Join-Path $run 'lift-native-expected.json')).Hash} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'inherited-input.json')
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/ph_geometry_cases.gd','tests/ph_movement_cases.gd','tests/ph_door_cases.gd','tests/ph_lift_cases.gd','tests/ph_lift_mod_cases.gd','tests/ph_lift_physics_cases.gd','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/dungeon_opening_geometry_observation.json','tools/verify_ph_geometry.ps1','tools/verify_ph_lift.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $run $(if($Focus -eq 'reader'){'reader-source-identity.json'}else{'source-identity.json'}))
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH lift source changed: $($entry.Name)"}
    }
    $stages=if($Focus -eq 'source'){@('source','reader')}elseif($Focus -eq 'reader'){@('reader')}elseif($Focus -eq 'mods'){@('mod-review','reader')}elseif($Focus -eq 'speed'){@('mod-speed','reader')}elseif($Focus -eq 'incompatible'){@('incompatible')}else{@('writer','reader')}
    foreach($stage in $stages){
        $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-lift-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title; capsule checks; source geometry; WALK/look/settings; save; survey entries; separate process load'}}
        $fixturePath=Join-Path $run ($stage+'-fixture.json')
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start PH lift check.'}
        Write-Output "PH lift $Mode $stage process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        $timedOut=!$process.WaitForExit($TimeoutSeconds*1000)
        if($timedOut){$process.Kill($true);$process.WaitForExit()}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        @{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;timed_out=$timedOut;finished_utc=[DateTimeOffset]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$stage-process.json"
        if($timedOut){throw "PH lift $stage timed out: $run"}
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH lift result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$stage-result.json"
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $minimum=if($stage -eq 'reader'){10}else{15}
        if(!$result.ok -or $result.stage -ne $stage -or $result.fixture -ne 'ph-lift-v1' -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH lift $stage failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        $process.Dispose()
    }
    if($Focus -eq 'lift'){Write-Output "PASS: focused PH lift and native cold reader. Reports: $run"}
    else{Write-Output "PASS: focused PH mechanism probe. Reports: $run"}
} finally {foreach($guard in $guards){$guard.Dispose()}}
