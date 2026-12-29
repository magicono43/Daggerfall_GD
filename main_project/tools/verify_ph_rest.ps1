param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('progress-stock','progress-stealth','progress-skills','progress-interrupt','progress-stop','progress-safe','progress-live-interrupt','progress-sheet','progress-cost','progress-live','progress-rules','progress-writer','progress-reader','progress-mod','progress-hook','progress-deferred','progress-invalid','quest','preview','polish','followup','ui','behavior','threat','encounter-rules','encounter-sources','encounter-effects','encounter-roster-invalid','encounter-roster-package','encounter-knight','encounter-barbarian','encounter-centaur','encounter-poison','encounter-warlord','encounter-spellsword','encounter-wraith','encounter-vampire','encounter-warrior','encounter-bear','encounter-rogue','encounter-package','encounter','encounter-mod','encounter-writer','encounter-reader','encounter-invalid','encounter-edges','encounter-uncapped','threat-writer','writer','reader','mod','invalid')][string]$Stage='behavior',
    [switch]$Interactive,
    [switch]$Nightblade,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
if($Nightblade -and $Stage -ne 'encounter-writer'){throw '-Nightblade requires encounter-writer.'}
$seeds=@{'encounter'='0c'; 'encounter-writer'='0c'; 'encounter-warrior'='25'; 'encounter-rogue'='03'; 'encounter-bear'='19'}
$levels=@{'encounter-effects'=18; 'encounter-knight'=9; 'encounter-barbarian'=12; 'encounter-centaur'=8; 'encounter-poison'=8; 'encounter-warlord'=13; 'encounter-spellsword'=6; 'encounter-wraith'=15; 'encounter-vampire'=16}
$seeds+=@{'encounter-effects'='10'; 'encounter-knight'='19'; 'encounter-barbarian'='b7'; 'encounter-centaur'='ba'; 'encounter-poison'='ba'; 'encounter-warlord'='19'; 'encounter-spellsword'='25'; 'encounter-wraith'='70'; 'encounter-vampire'='1a'}
if($Nightblade){$seeds['encounter-writer']='46'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-rest-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$identity['classic_sources']=[ordered]@{}
$identity['selection']=@{stage=$Stage;mode=$Mode;nightblade=[bool]$Nightblade;seed_byte=$seeds[$Stage];level=$levels[$Stage];max_fps=60}
foreach($source in @('REST00I0.IMG','REST01I0.IMG','REST02I0.IMG','CHAR02I1.IMG','ART_PAL.COL','FONT0003.FNT','CLASS01.CFG','CLASS15.CFG','CLASS17.CFG','SPELLS.STD','TEXTURE.096','TEXTURE.306','TEXTURE.406','TEXTURE.375','TEXTURE.376','TEXTURE.377','TEXTURE.378','TEXTURE.379','TEXTURE.380','TEXTURE.263','TEXTURE.278','TEXTURE.279','TEXTURE.283','TEXTURE.476','TEXTURE.488','CLASS05.CFG','CLASS08.CFG','CLASS16.CFG','MONSTER.BSA','DAGGER.SND','TEXT.RSC')){
    $sourcePath=Join-Path $ClassicSource $source
    if(Test-Path -LiteralPath $sourcePath){$identity.classic_sources[$source]=(Get-FileHash -LiteralPath $sourcePath).Hash}
}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.csv')})+@(Get-Item "$project/tests/ph_rest_cases.gd","$project/tests/ph_ambient_roster_cases.gd","$project/tests/ph_ambient_effect_cases.gd","$project/tests/magic_casting_cases.gd","$project/tests/ph_visit_checks.gd","$project/tools/build_enemy_visual_catalog.gd","$project/tests/ph_stronghold_cases.gd","$project/tests/ph_progression_cases.gd","$project/tests/replacement_fixture.gd","$project/content/media/verification/pcm-16-1-22050.wav.bytes","$project/tests/ph_character_sheet_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/m2_persistence_cases.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/mod_cases.gd",$PSCommandPath,"$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
if($Stage -eq 'quest'){
    foreach($entry in @((Get-ChildItem "$project/tests/fixtures/quest" -File -Recurse)+(Get-ChildItem "$project/tests/quest_*cases.gd")+(Get-Item "$project/tests/ph_crossing_mods.gd"))){
        $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
    }
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$courses=@($Stage)
if(!$Interactive){
    if($Stage -in @('progress-writer','progress-live')){ $courses+='progress-reader' }
    elseif($Stage -eq 'progress-mod'){ $courses+='progress-deferred' }
    elseif($Stage -in @('encounter-writer','encounter-spellsword','encounter-wraith')){ $courses+='encounter-reader' }
    elseif($Stage -in @('encounter-package','encounter-roster-package')){ $courses+=@('encounter-loose','encounter-reader') }
    elseif($Stage -in @('writer','threat-writer')){ $courses+='reader' }
}
foreach($course in $courses){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-rest-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='checked PH fixture / stock Rest / focused rest'}}
    # Default 0c reaches minute 63 with zero opening draws. Other stock
    # vectors are checked independently in ph_rest_cases. Readers start fresh.
    if($seeds.ContainsKey($course)){ $fixture.inputs.seed=$seeds[$course]+('00'*31) }
    if($levels.ContainsKey($Stage)){ $fixture.inputs.player_level=$levels[$Stage]; $fixture.inputs.route=$Stage }
    if($Nightblade){ $fixture.inputs.nightblade=$true }
    if($Stage -in @('encounter-package','encounter-roster-package')){ $fixture.inputs.package='rest.encounters' }
    if($Stage -eq 'encounter-roster-package'){ $fixture.inputs.roster=$true }
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start PH rest check.'}
    Write-Output "PH rest $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($(if($Interactive){86400000}else{$TimeoutSeconds*1000}))){$process.Kill($true);$process.WaitForExit();throw "PH rest timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH rest result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'ph-rest-v1' -or $result.stage -ne $course -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH rest failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
        Write-Output "PASS: $($result.count) focused rest $course assertions. Reports: $run"
    }
    $process.Dispose()
}
