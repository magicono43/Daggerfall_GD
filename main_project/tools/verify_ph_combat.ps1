param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('probe','kit','definitions','hands','materials','materials-mod','material-info','material-definitions','material-review','material-review-consumers','armor','armor-mod','armor-definitions','armor-save','armor-review','armor-review-consumers')][string]$Focus='probe',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# Focused ordinary PH combat writer and independent cold reader. No copy/export.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-combat-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/ph_geometry_cases.gd','tests/ph_door_cases.gd','tests/ph_combat_cases.gd','tests/ph_material_cases.gd','tests/ph_material_review_cases.gd','tests/ph_armor_cases.gd','tests/item_equipment_cases.gd','tests/item_equipment_mod_cases.gd','content/text/weapon_materials.csv.import','tests/weapon_material_observation.json','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/dungeon_opening_geometry_observation.json','tools/verify_ph_geometry.ps1','tools/verify_ph_combat.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
$extra+=@('tests/ph_armor_review_cases.gd')
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.csv')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    $classicHashes=[ordered]@{}
    foreach($entry in $manifest.sources.psobject.Properties){$classicHashes[$entry.Name]=$entry.Value}
    foreach($name in @('WEAPON02.CIF','WEAPON04.CIF','WEAPON05.CIF','WEAPON08.CIF','WEAPON10.CIF','ART_PAL.COL','DAGGER.SND')){
        if(!$classicHashes.Contains($name)){$classicHashes[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash}
    }
    foreach($name in $classicHashes.Keys){
        $source=Join-Path $ClassicSource $name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $classicHashes[$name]){throw "PH combat source changed: $name"}
    }
    $classicHashes | ConvertTo-Json | Set-Content -LiteralPath "$run/classic-sources.json"
    $stages=if($Focus -eq 'probe'){@('probe')}elseif($Focus -eq 'definitions'){@('definitions')}elseif($Focus -eq 'hands'){@('hands','hands-mod')}elseif($Focus -eq 'material-info'){@('materials-info')}elseif($Focus -eq 'materials-mod'){@('materials-mod')}elseif($Focus -eq 'materials'){@('materials-writer','materials-reader','materials-mod')}elseif($Focus -eq 'material-review'){@('materials-review-definitions','materials-review-consumers','materials-review-reader')}elseif($Focus -eq 'material-review-consumers'){@('materials-review-consumers','materials-review-reader')}elseif($Focus -eq 'material-definitions'){@('materials-definitions')}else{@('writer','reader')}
    if($Focus -eq 'armor'){$stages=@('armor-writer','armor-reader')}
    if($Focus -eq 'armor-mod'){$stages=@('armor-mod-writer','armor-mod-reader')}
    if($Focus -eq 'armor-definitions'){$stages=@('armor-definitions')}
    if($Focus -eq 'armor-save'){$stages=@('armor-save-writer','armor-save-reader')}
    if($Focus -eq 'armor-review'){$stages=@('armor-review-definitions','armor-review-consumers','armor-review-reader')}
    if($Focus -eq 'armor-review-consumers'){$stages=@('armor-review-consumers','armor-review-reader')}
    foreach($stage in $stages){
        $stageRoot=$run
        # Hand-policy variants need independent startup storage: the second
        # package must be selected before content locks, not installed into a
        # process that automatically reopened the first variant's saved menu.
        if($Focus -eq 'hands' -or $stage -eq 'materials-mod' -or $stage -eq 'materials-review-definitions' -or $stage -eq 'armor-review-definitions'){$stageRoot=Join-Path $run $stage;New-Item -ItemType Directory -Path $stageRoot | Out-Null}
        $fixture=@{sandbox=$stageRoot.Replace('\','/');mode='m2-entry';fixture='ph-combat-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title; capsule checks; source geometry; WALK/look/settings; save; survey entries; separate process load'}}
        $fixturePath=Join-Path $run ($stage+'-fixture.json')
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $stageRoot 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $stageRoot 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start PH combat check.'}
        Write-Output "PH combat $Mode $stage process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "PH combat $stage timed out: $run"}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        if(!(Test-Path -LiteralPath "$stageRoot/result.json")){throw "Missing PH combat result: $stageRoot"}
        Copy-Item -LiteralPath "$stageRoot/result.json" -Destination "$run/$stage-result.json"
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $minimum=10
        if(!$result.ok -or $result.stage -ne $stage -or $result.fixture -ne 'ph-combat-v1' -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH combat $stage failed: $run"}
        if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or ($Mode -eq 'headless' -and $result.display -cne 'headless') -or ($Mode -eq 'rendered' -and $result.display -ceq 'headless')){throw "Unexpected PH combat engine/display: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        $process.Dispose()
    }
    if($Focus -eq 'kit'){Write-Output "PASS: focused PH combat and native cold reader. Reports: $run"}
    else{Write-Output "PASS: focused PH combat $Focus. Reports: $run"}
} finally {foreach($guard in $guards){$guard.Dispose()}}
