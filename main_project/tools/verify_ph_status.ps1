param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('preview','logic','mod','invalid','factory','pause','illness','rot','rot-mod','weapon-icons','item-icons','icons-package','icons-loose','loose')][string]$Stage='preview',
    [switch]$Interactive,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-status-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$identity['classic_sources']=[ordered]@{}
foreach($source in @('TEXT.RSC','SPOP.RCI','ART_PAL.COL','FONT0003.FNT','ICON00I0.IMG','SPBK00I0.IMG','SPELLS.STD','MAGIC.DEF')){
    $sourcePath=Join-Path $ClassicSource $source
    if(Test-Path -LiteralPath $sourcePath){$identity.classic_sources[$source]=(Get-FileHash -LiteralPath $sourcePath).Hash}
}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.csv')})+@(Get-Item "$project/tests/ph_status_cases.gd","$project/tests/status_illness.gd","$project/tests/effect_gear.gd","$project/tests/ph_potion_cases.gd","$project/tests/created_entry_cases.gd","$project/tests/magic_conditions_cases.gd","$project/tests/disease_profile_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/m2_persistence_cases.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/mod_cases.gd",$PSCommandPath,"$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
foreach($name in 'title_cases','stomach_rot_cases','ph_weapon_poison','ph_weapon_duels','ph_return_mods','ph_rest_cases','ph_stronghold_cases','ph_ambient_roster_cases','ph_visit_checks'){
    $identity.files["tests/$name.gd"]=(Get-FileHash -LiteralPath "$project/tests/$name.gd").Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$courses=@($Stage)
if($Stage -eq 'rot'){$courses=@('rot-writer','rot-reader')}
if($Stage -eq 'rot-mod'){$courses=@('rot-package','rot-compatible','rot-loose')}
foreach($course in $courses){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-status-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='checked PH fixture / stock Status / focused two-popup chain'}}
    if($course.StartsWith('rot-')){
        $fixture.inputs.clock='Near midnight / native calendar'
        $fixture.inputs.input_sequence='Created PH player / controlled eligibility and accepted source / Stomach Rot'
    }
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start PH Status check.'}
    Write-Output "PH Status $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($(if($Interactive){86400000}else{$TimeoutSeconds*1000}))){$process.Kill($true);$process.WaitForExit();throw "PH Status timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH Status result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'ph-status-v1' -or $result.stage -ne $course -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH Status failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
        Write-Output "PASS: $($result.count) focused Status $course assertions. Reports: $run"
    }
    $process.Dispose()
}
