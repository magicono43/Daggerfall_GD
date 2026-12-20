param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('stock','neighbors','growth','installed','loose','invalid','delayed')][string]$Stage='stock',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=180
)
# PH-21 authoring and locked-menu route checks. Only 'delayed' enters gameplay.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-arrival-data-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$inputs=@('scripts/startup/provider_boundary.gd','scripts/world/arrival_routes.gd','tests/ph_arrival_data.gd','tests/ph_crossing_mods.gd','tests/m2_entry_cases.gd','tests/text_cases.gd','tests/mod_cases.gd','tools/verify_ph_arrival_data.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
if($Stage -eq 'delayed'){
    $inputs+=@('tests/ph_neighbor_crossing.gd','tests/ph_crossing_cases.gd','tests/ph_lift_cases.gd','tests/ph_movement_cases.gd','tests/m2_persistence_cases.gd','scripts/session/session_lifecycle.gd','scripts/world/local_session.gd','scripts/world/local_arrival.gd','scripts/world/arrival_crossing.gd','scripts/world/dungeon_visit.gd','scripts/move/world_interaction.gd','scripts/move/placement_authority.gd','scripts/loc/location_assembly.gd','scripts/loc/dungeon_assembly.gd','scripts/loc/dungeon_traversal.gd','content/loc/mechanism_layouts.json')
}
foreach($entry in (@(Get-ChildItem "$project/scripts/data","$project/scripts/mod","$project/content/scenarios" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @($inputs | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-arrival-data-v1';stage=$Stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='no simulation';input_sequence='real DATA menu lock and WORLD arrival point queries'}}
if($Stage -eq 'delayed'){
    $fixture.inputs.clock='DATA opening'
    $fixture.inputs.input_sequence='alternate authored same-pixel site, controlled MOVE approach, two door activations, delayed preparation'
}
$fixturePath=Join-Path $run 'fixture.json'
$fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=$Godot
$start.UseShellExecute=$false
$start.CreateNoWindow=$true
$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$start.RedirectStandardOutput=$true
$start.RedirectStandardError=$true
foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/engine.log")){$start.ArgumentList.Add($argument)}
if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--')
$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA']=Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
$process=[Diagnostics.Process]::new()
$process.StartInfo=$start
if(!$process.Start()){throw 'Could not start arrival DATA fixture.'}
Write-Output "Arrival DATA $Mode $Stage process $($process.Id): $run"
try {
    $stdout=$process.StandardOutput.ReadToEndAsync()
    $stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Arrival DATA timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/stdout.log"
    $errors=$stderr.GetAwaiter().GetResult()
    $errors | Set-Content -LiteralPath "$run/stderr.log"
    $result=Get-Content -LiteralPath "$run/result.json" -Raw | ConvertFrom-Json -AsHashtable
    if(!$result.ok -or $result.stage -ne $Stage -or $result.fixture -ne $fixture.fixture -or $process.ExitCode -ne 0 -or $result.count -lt 5 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Arrival DATA failed: $run"}
    foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
    Write-Output "PASS: $($result.count) $Mode $Stage assertions. Reports: $run"
    if($result.observations.lookup){$result.observations.lookup | ConvertTo-Json -Compress}
} finally {
    $process.Dispose()
}
