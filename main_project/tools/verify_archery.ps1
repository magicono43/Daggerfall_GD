param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('basic','origin','casting','spellbook','casting-native','settings-reader','ammo','ammo-text','summoned','collision','impact','npc','npc-native','source-loss','native','native-reader','mod-review')][string]$Stage='basic',
    [switch]$Interactive,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/physical-archery-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$identity['classic_sources']=[ordered]@{}
foreach($source in @('CLASS13.CFG','CLASS10.CFG','ARCH3D.BSA','BLOCKS.BSA','WEAPON09.CIF','TEXTURE.482','TEXTURE.484','MONSTER.BSA','TEXTURE.256','TEXTURE.276','TEXTURE.406','TEXTURE.096','TEXTURE.375','TEXTURE.376','TEXTURE.377','TEXTURE.378','TEXTURE.379','SPOP.RCI','ART_PAL.COL','FONT0003.FNT','SPBK00I0.IMG','ICON00I0.IMG','MASK04I0.IMG','SPELLS.STD','MAGIC.DEF','DAGGER.SND','FIRE00C6.CIF','FRST00C6.CIF','POIS00C6.CIF','SHOK00C6.CIF','MJIC00C6.CIF')){
    $sourcePath=Join-Path $ClassicSource $source
    if(Test-Path -LiteralPath $sourcePath){$identity.classic_sources[$source]=(Get-FileHash -LiteralPath $sourcePath).Hash}
}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.csv')})+@(Get-Item "$project/tests/archery_cases.gd","$project/tests/bow_casting_cases.gd","$project/tests/swing_casting_cases.gd","$project/tests/enemy_spellcasting_cases.gd","$project/tests/spell_presentation_cases.gd","$project/tests/spell_presentation_mod_cases.gd","$project/tests/magic_mod_support_cases.gd","$project/tests/magic_health_cases.gd","$project/tests/magic_casting_cases.gd","$project/tests/magic_selection_cases.gd","$project/tests/ph_character_sheet_cases.gd","$project/tests/replacement_fixture.gd","$project/tests/ph_status_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/m2_persistence_cases.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/mod_cases.gd",$PSCommandPath,"$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$courses=if($Stage -eq 'casting-native'){@('casting-writer','casting-reader')}elseif($Stage -in @('native','npc-native')){@($Stage,'native-reader')}elseif($Stage -eq 'basic'){@('basic','settings-reader')}else{@($Stage)}
foreach($course in $courses){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='physical-archery-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='checked PH fixture / stock bow input and inventory / affected settings and owner boundaries'}}
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start Physical archery check.'}
    Write-Output "Physical archery $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($(if($Interactive){86400000}else{$TimeoutSeconds*1000}))){$process.Kill($true);$process.WaitForExit();throw "Physical archery timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing Physical archery result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'physical-archery-v1' -or $result.stage -ne $course -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Physical archery failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
        Write-Output "PASS: $($result.count) focused physical archery $course assertions. Reports: $run"
    }
    $process.Dispose()
}



