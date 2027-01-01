param(
    [ValidateSet('headless','rendered')][string]$Mode='rendered',
    [ValidateSet('timing','pair','misses','controls','quit','interrupt','setup','smoke','baselines','cache','costs','capture','stock','compatibility','quest-messages','quest-owner','quest-rewards','quest-execute','quest-fact','quest-fact-growth','quest-membership','quest-membership-growth','quest-membership-repair','quest-time','quest-pack','quest-repair','title','title-write','title-read','title-mod','created-save','created-doll','created-outside','created-first','created-return','created-travel','created-market','created-failure','created-changed','created-smoke','created-polish','created-popup','created-fit','created-write','created-read','created-repeat','created-mod','startup-clip','startup-disabled','death-clip','media-marker','startup-missing','created-clips','created-recovery','created-exit','traits-ph','traits-write','traits-read','traits-holy')][string]$Stage='timing',
    [ValidateSet('nord','argonian','breton')][string]$DollRace='nord',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [switch]$CapturePerformance,
    [switch]$CountInputs,
    [switch]$ExtraRegions,
    [switch]$Climate,
    [switch]$VerboseEngine,
    [string]$TitleSeed,
    [ValidateSet('bear-stairs','first-aggro','prop-tables')][string]$EnemyCourse,
    [switch]$MarkHitch,
    [ValidateSet('smoke','new','overwrite','kills','illness','combined','looted','wardrobe','quick','growth')][string]$SaveCase,
    [switch]$WriterOnly,
    [ValidateSet('timeout','overdue','meeting','city','active','terminal','warning','early','decline','pack','changed','pointer')][string]$Opening,
    [ValidateSet('installed','loose')][string]$Gate,
    [ValidateSet('arkay','direct','split')][string]$Biography,
    [ValidateSet('Summary','Detailed','Full')][string]$OutputLevel='Summary',
    [hashtable]$RunInfo
)
# The first two timing launches preserve the original setup and direct-menu pair.
# Two fresh processes then isolate each route with the opposite cache state.
$ErrorActionPreference='Stop'
if(($Stage -eq 'created-save') -ne [bool]$SaveCase){throw 'Use -SaveCase with -Stage created-save.'}
if($WriterOnly -and $Stage -ne 'created-write'){throw 'Use -WriterOnly with created-write to seed a separate Load Game course.'}
if($EnemyCourse -and ($Mode -ne 'rendered' -or $Stage -ne 'created-read')){throw 'Use -EnemyCourse with rendered created-read.'}
if($MarkHitch -and !$EnemyCourse){throw 'Choose -EnemyCourse for -MarkHitch.'}
if($Gate -and $Stage -ne 'created-outside'){throw 'Use -Gate with created-outside.'}
if($Opening -eq 'pointer' -and $Stage -ne 'created-smoke'){throw 'Use pointer with created-smoke.'}
if($Biography -and $Stage -ne 'created-write'){throw 'Use -Biography with -Stage created-write.'}
if($ExtraRegions -and ($Stage -ne 'created-write' -or $Biography)){throw 'Use -ExtraRegions with the ordinary created-write course.'}
if($CountInputs -and $Stage -ne 'stock'){throw 'Use -CountInputs with -Stage stock for a separate diagnostic run.'}
if($Stage -eq 'compatibility' -and $Mode -ne 'headless'){throw 'Use -Mode headless for fixture compatibility.'}
if($Stage -eq 'capture' -and $Mode -ne 'rendered'){throw 'INCOMPLETE play capture needs rendered mode.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
. "$PSScriptRoot/run_artifacts.ps1"
if($CapturePerformance){
    if($Stage -notin @('setup','pair','timing','misses','controls')){throw 'INCOMPLETE unsupported timing route'}
    . "$PSScriptRoot/performance_report.ps1"
}
$run=Assert-RunArtifactPath (Join-Path $project ('tests/.runs/launch-audit-'+$Mode+'-'+[Guid]::NewGuid().ToString('N')))
New-Item -ItemType Directory -Path $run | Out-Null
# Let the requalification caller track this exact root and child lifetime
# without scraping console output or selecting the most recent run.
if($null -ne $RunInfo){$RunInfo.root=$run; $RunInfo.running=$false; $RunInfo.passed=@()}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($file in @('tests/startup_media_fixture.gd','tests/lethal_event_cases.gd','tests/climate_course.gd','tests/environment_media_cases.gd','tests/native_cases.gd')){
    $identity.files[$file]=(Get-FileHash -LiteralPath "$project/$file").Hash
}
$identity.files['tests/stock_composition.gd']=(Get-FileHash -LiteralPath "$project/tests/stock_composition.gd").Hash
if($EnemyCourse){
    foreach($file in @('tests/ph_created_encounter.gd','tests/ph_prop_pursuit.gd','tests/ph_enemy_course.gd','tests/ph_first_aggro.gd','tests/ph_bear_stairs.gd',
        'tests/ph_back_room_cases.gd','tests/ph_border_slopes.gd','tests/ph_concealment_performance.gd','tests/ph_population_play_cases.gd',
        'tests/ph_population_cases.gd','tests/m2_custody_cases.gd','tests/m2_encounter_cases.gd')){
        $identity.files[$file]=(Get-FileHash -LiteralPath "$project/$file").Hash
    }
}
if($SaveCase){
    foreach($entry in Get-ChildItem "$project/tests" -File -Filter '*.gd'){
        $identity.files['tests/'+$entry.Name]=(Get-FileHash -LiteralPath $entry.FullName).Hash
    }
}
if($Stage.StartsWith('created') -or $Stage.StartsWith('traits-')){
    if($Stage -eq 'created-doll'){$identity.files['tests/paperdoll_course.gd']=(Get-FileHash -LiteralPath "$project/tests/paperdoll_course.gd").Hash}
    $identity.files['tests/pointer_focus_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/pointer_focus_cases.gd").Hash
    $identity.files['tests/opening_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/opening_cases.gd").Hash
    $identity.files['tests/opening_pack.gd']=(Get-FileHash -LiteralPath "$project/tests/opening_pack.gd").Hash
    foreach($path in @('tests/ph_crossing_mods.gd','tests/ph_crossing_cases.gd','tests/ph_movement_cases.gd','tests/ph_lift_cases.gd','tests/fast_travel_cases.gd','tests/placed_cases.gd','tests/map_cases.gd','tests/settlement_cases.gd')){
        $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
    }
    if($Stage -in @('created-polish','created-popup')){
        $identity.files['tests/presentation_polish_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/presentation_polish_cases.gd").Hash
    }
    if($Stage -in @('created-fit','created-polish','created-popup')){
        $identity.files['tests/creation_fit_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/creation_fit_cases.gd").Hash
    }
    if($Stage.StartsWith('traits-')){
        foreach($path in @('tests/career_trait_cases.gd','tests/career_trait_rules.gd','tests/catalog_projection_faults.gd')){
            $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
        }
    }
    foreach($path in @('tests/created_entry_cases.gd','tests/effect_gear.gd','tests/title_cases.gd','tests/m2_persistence_cases.gd','tests/creation_identity_ui_cases.gd','tests/creation_biography_ui_cases.gd','tests/creation_cinematic_cases.gd')){
        $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
    }
}
if($Stage.StartsWith('title')){
    foreach($path in @('tests/title_cases.gd','tests/m2_persistence_cases.gd')){
        $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
    }
    if($Stage -eq 'title-mod'){
        foreach($path in @('tests/title_mod_cases.gd','tests/controlled_preference_consumer.gd')){
            $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
        }
    }
}
if($Stage -in 'title-read','created-read','traits-read','created-first','created-return','created-travel','created-market','created-changed'){
    if(!$TitleSeed){throw 'Supply the exact title writer root with -TitleSeed.'}
    $members=@('title-save.json','user/settings','user/saves')
    if(Test-Path -LiteralPath (Join-Path $TitleSeed 'title-controls.json')){ $members+='title-controls.json' }
    if($Stage -in 'created-read','traits-read','created-first','created-return','created-travel','created-market','created-changed'){
        $members=@('created-save.json','user/settings','user/saves')
        $fixtureFiles = if($Stage -eq 'created-read'){
            'Mods/Origin/mod.json','Mods/Origin/regions.json','Mods/Origin/starting.json','Mods/Bank.zip','Overrides/area.json','Overrides/bank.csv','Overrides/later.json','Overrides/spell.json'
            if($Opening -in 'pack','changed'){
                'Mods/Daybreak/mod.json','Mods/Daybreak/start.json','Mods/Coastline.zip'
                if($Opening -eq 'pack'){'Overrides/torch.json'}
            }
        }elseif($Stage -ne 'traits-read'){
            'Mods/WoodlandGate/mod.json','Mods/WoodlandGate/layout.json','Mods/WoodlandGate/arrival.json'
            'Overrides/powers.json','Overrides/climate.json','Mods/Coast/mod.json','Mods/Coast/coast.json','Mods/Harbor.zip'
            if($Stage -ne 'created-changed'){'Overrides/landing.json'}
        }
        $fixtureFiles = @($fixtureFiles | ForEach-Object { "user/$_" })
        foreach($relative in $fixtureFiles){
            if(Test-Path -LiteralPath "$TitleSeed/$relative" -PathType Leaf){ $members+=$relative }
        }
    }
    if($Stage -in 'created-read','traits-read','created-first','created-return','created-travel','created-market','created-changed' -and !(Test-Path -LiteralPath "$TitleSeed/user/saves")){
        # A completed writer keeps the disposable profile in its verified
        # archive. Restore the profile and the creator fixture's data files only.
        $seed=Assert-RunArtifactPath $TitleSeed
        $archive=Assert-RunArtifactPath (Join-Path $seed 'disposable-inputs.zip')
        $receipt=Get-Content -LiteralPath "$seed/direct-compaction.json" -Raw | ConvertFrom-Json -AsHashtable
        if($receipt.status -cne 'compacted' -or $receipt.archive_sha256 -cne (Get-FileHash -LiteralPath $archive).Hash){throw 'Incomplete creator seed archive.'}
        Test-RunSourceArchive $archive $receipt.source
        $zip=[IO.Compression.ZipFile]::OpenRead($archive)
        try{
            foreach($entry in $zip.Entries){
                $profileFile=$entry.FullName -cmatch '^user/(settings|saves)/[a-zA-Z0-9][a-zA-Z0-9_.-]*$'
                if(!$profileFile -and $entry.FullName -cnotin $fixtureFiles){continue}
                $destination=Join-Path $run $entry.FullName
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$destination)
            }
        }finally{$zip.Dispose()}
        $members=@('created-save.json')
    }
    foreach($relative in $members){
        $destination=Join-Path $run $relative
        New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
        Copy-Item -Recurse -LiteralPath (Join-Path $TitleSeed $relative) -Destination $destination
    }
}
if($Stage -eq 'startup-disabled'){
    if(!$TitleSeed){throw 'Supply the startup-clip root with -TitleSeed.'}
    New-Item -ItemType Directory -Force -Path "$run/user" | Out-Null
    Copy-Item -Recurse -LiteralPath "$TitleSeed/user/settings" -Destination "$run/user/settings"
}
if($Stage -eq 'created-market'){
    $climateFile=Join-Path $run 'user/Overrides/climate.json'
    $policy=Get-Content -LiteralPath $climateFile -Raw | ConvertFrom-Json -AsHashtable
    $travel=$policy.entries[0].value.travel
    $travel.intervals=@{ Coast=@{ Squall=@(3,4); Rain=@(6,6) } }
    $travel.weather=@{ Coast=@{ winter=@{ Rain=1 } } }
    $travel.windows=@{ 'rmb-00000-0010-record-00498-16'=@{offset=@(0,0.66,0.035);size=@(0.5,0.28);framed=$true;optional_image=@{provider='absent';key='sky'}} }
    $policy | ConvertTo-Json -Depth 14 | Set-Content -LiteralPath $climateFile
}
if($Stage -eq 'created-outside' -and !$Opening -and !$Gate){
    $powers='tests/fixtures/created_powers.json'
    $identity.files[$powers]=(Get-FileHash -LiteralPath "$project/$powers").Hash
    New-Item -ItemType Directory -Force -Path "$run/user/Overrides" | Out-Null
    Copy-Item -LiteralPath "$project/$powers" -Destination "$run/user/Overrides/powers.json"
}
foreach($name in @('BlueChalk','ColdDraft','WardRound','HallWork','SkyLedger','Brisienna','Tutorial')){
    $identity.files["content/faction_quest/$name.txt"]=(Get-FileHash -LiteralPath "$project/content/faction_quest/$name.txt").Hash
}
if($Stage -eq 'quest-rewards'){
    $identity.files['tests/quest_reward_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/quest_reward_cases.gd").Hash
}
if($Stage.StartsWith('quest-membership')){
    $identity.files['tests/guild_repair.gd']=(Get-FileHash -LiteralPath "$project/tests/guild_repair.gd").Hash
    $identity.files['tests/membership_owner_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/membership_owner_cases.gd").Hash
}
if($Stage.StartsWith('quest-fact')){
    $identity.files['tests/observed_market.gd']=(Get-FileHash -LiteralPath "$project/tests/observed_market.gd").Hash
    $identity.files['tests/controlled_regional_market.gd']=(Get-FileHash -LiteralPath "$project/tests/controlled_regional_market.gd").Hash
    $identity.files['tests/controlled_actor_source.gd']=(Get-FileHash -LiteralPath "$project/tests/controlled_actor_source.gd").Hash
}
if($Stage -eq 'quest-repair'){
    # Quest facts also load the travel and occupied-shop fixtures.
    foreach($path in @('tests/fast_travel_cases.gd','tests/placed_cases.gd')){
        $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
    }
}
if($Stage -eq 'quest-messages'){
    foreach($name in @('text_cases','structured_text_cases','locale_font_cases')){
        $identity.files["tests/$name.gd"]=(Get-FileHash -LiteralPath "$project/tests/$name.gd").Hash
    }
}
if($Stage.StartsWith('quest-')){
    foreach($file in @((Get-ChildItem "$project/tests/fixtures/quest" -Recurse -File)+(Get-ChildItem "$project/tests/quest_*cases.gd"))){
        $identity.files[$file.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $file.FullName).Hash
    }
}
if($Stage -in 'stock','compatibility'){
    $identity.files['tests/catalog_projection_faults.gd']=(Get-FileHash -LiteralPath "$project/tests/catalog_projection_faults.gd").Hash
}
if($Stage -eq 'compatibility'){
    foreach($case in @('casting','health','timed','conditions','defense','selection')){
        $file="tests/magic_${case}_cases.gd"
        $identity.files[$file]=(Get-FileHash -LiteralPath "$project/$file").Hash
    }
}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content","$project/config","$project/scenes" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.tscn','.gdshader','.csv','.txt','.ini','.ttf','.sf2','.bytes')})+@(Get-Item "$project/scripts/quest/COMMANDS.md","$project/tests/launch_audit.gd","$project/tests/launch_baseline_cases.gd","$project/tests/launch_cache_cases.gd","$project/tests/launch_cost_cases.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/mod_cases.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
if($CapturePerformance){
    foreach($path in @('tests/performance_profiles.gd','tools/performance_report.ps1')){
        $identity.files[$path]=(Get-FileHash -LiteralPath "$project/$path").Hash
    }
    $dataHashes=foreach($relative in $identity.files.Keys | Sort-Object){
        if($relative.StartsWith('content\')){$identity.files[$relative]}
    }
    $profileData=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData([Text.Encoding]::UTF8.GetBytes(($dataHashes -join ''))))
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "Launch audit source changed: $($entry.Name)"}
    }
    $stages=switch ($Stage){ 'created-save'{if($SaveCase -eq 'wardrobe'){@('created-save','created-invalid','created-read','created-empty')}elseif($SaveCase -in 'combined','growth'){@('created-save','created-read')}else{'created-save'}} 'created-doll'{@('created-doll','created-doll-read')} 'timing'{@('fresh','saved','saved-miss','setup-hit')} 'pair'{@('fresh','saved')} 'title'{@('title-write','title-read')} 'created-fit'{@('created-fit','created-fit-reopen')} 'created-write'{if($WriterOnly){'created-write'}else{@('created-write','created-read')}} 'traits-write'{@('traits-write','traits-read')} 'created-mod'{@('created-mod','created-read')} 'capture'{@('fresh','capture')} 'misses'{@('fresh','saved-miss')} 'setup'{'fresh'} 'cache'{@('cache-seed','cache-hit','cache-fault','cache-recover','cache-layout-fault','cache-reopen')} default {$Stage} }
    $scripts=@($identity.files.Keys | Where-Object {$_ -like 'scripts\*.gd'} | ForEach-Object {'res://'+$_.Replace('\','/')})
    foreach($course in $stages){
        $caseRoot=$run
        if($course -eq 'saved-miss'){
            $caseRoot=Join-Path $run $course
            New-Item -ItemType Directory -Path "$caseRoot/user/settings" | Out-Null
            foreach($name in @('settings.ini','mod_profiles.json')){
                Copy-Item -LiteralPath "$run/user/settings/$name" -Destination "$caseRoot/user/settings/$name"
            }
        }elseif($course -eq 'setup-hit'){
            $caseRoot=Join-Path $run $course
            New-Item -ItemType Directory -Path "$caseRoot/user/cache" | Out-Null
            foreach($domain in @('geography','layout')){
                $file="launch-baseline-v1-$domain.inputs.bin"
                Copy-Item -LiteralPath "$run/user/cache/$file" -Destination "$caseRoot/user/cache/$file"
            }
        }
        $sequence=switch($course){
            'title-write' {'Continue / four title actions / Controls / test PH cave / native save'}
            'title-read' {'Direct title / Load Game / native restore / Return to Title / Quit'}
            'title-mod' {'Rejected and corrected mods / language and preferences / PH fixture / native picker'}
            {$_ -in 'fresh','saved','setup-hit','saved-miss','capture'} {'ordinary title / checked PH fixture / focused HUD'}
            default {"launch audit $course"}
        }
        $fixture=@{sandbox=$caseRoot.Replace('\','/');mode='m2-entry';fixture='launch-audit-v1';stage=$course;scripts=$scripts;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence=$sequence}}
        if($SaveCase){ $fixture.save_case=$SaveCase }
        if($Stage -eq 'created-mod' -or ($Stage -eq 'created-read' -and (Test-Path -LiteralPath "$TitleSeed/created-mod-result.json"))){$fixture.created_mod=$true}
        if($EnemyCourse){$fixture.enemy_course=$EnemyCourse; $fixture.mark_hitch=[bool]$MarkHitch; $fixture.inputs=@{input_sequence="Load Game then $EnemyCourse";seed="from slot";clock="from slot"}}
        if($Stage -eq 'created-doll'){ $fixture.doll_race=$DollRace }
        $fixturePath=Join-Path $run ($course+'-fixture.json')
        if($ExtraRegions -or ($Stage -eq 'created-read' -and (Test-Path -LiteralPath "$TitleSeed/created-write-fixture.json") -and (Get-Content "$TitleSeed/created-write-fixture.json" -Raw | ConvertFrom-Json).extra_regions)){ $fixture.extra_regions=$true }
        if($Gate){$fixture.gate=$Gate}
        if($Opening){$fixture.opening=$Opening}
        if($Stage -eq 'created-read' -and (Test-Path -LiteralPath "$TitleSeed/created-read-result.json")){$fixture.reread=$true}
        if($Stage -in 'created-first','created-return','created-travel','created-market','created-changed'){
            if(Test-Path -LiteralPath "$run/user/Mods/WoodlandGate/mod.json"){
                $fixture.gate=if(Test-Path -LiteralPath "$run/user/Overrides/landing.json"){'loose'}else{'installed'}
            }
        }
        if($Climate -or $Stage -eq 'created-market' -or (Test-Path -LiteralPath "$run/user/Overrides/climate.json")){ $fixture.climate=$true }
        if($Biography){$fixture.biography_case=$Biography}
        if($Stage -eq 'capture'){$fixture.play_control=$true}
        if($Stage -eq 'setup' -and !$CapturePerformance){$fixture.quest_reads=$true}
        if($CountInputs){$fixture.count_inputs=$true}
        if($CapturePerformance){$fixture.profile_data=$profileData}
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
        if(!$EnemyCourse){$start.ArgumentList.Add('--max-fps'); $start.ArgumentList.Add('60')}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        if($VerboseEngine){$start.ArgumentList.Add('--verbose')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--profile-launch'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        if($course -eq 'capture' -or $MarkHitch){$start.ArgumentList.Add('--profile-play')}
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $clock=[Diagnostics.Stopwatch]::StartNew()
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if($null -ne $RunInfo){$RunInfo.running=$true}
        if(!$process.Start()){throw 'Could not start Launch audit review.'}
        $location=if($OutputLevel -ne 'Summary' -or $course -eq @($stages)[0]){": $run"}else{''}
        Write-Output "Launch audit $Mode $course process $($process.Id)$location"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        $markers=[ordered]@{}
        while(!$process.WaitForExit(50)){
            foreach($phase in @('draw','response','menu','ph')){
                if(!$markers.Contains($phase) -and (Test-Path -LiteralPath "$caseRoot/$course-$phase-marker.json")){$markers[$phase]=$clock.Elapsed.TotalMilliseconds}
            }
            if($clock.Elapsed.TotalSeconds -gt $TimeoutSeconds){$process.Kill($true);$process.WaitForExit();throw "Launch audit timed out: $run"}
        }
        if($null -ne $RunInfo){$RunInfo.running=$false}
        foreach($phase in @('draw','response','menu','ph')){if(!$markers.Contains($phase) -and (Test-Path -LiteralPath "$caseRoot/$course-$phase-marker.json")){$markers[$phase]=$clock.Elapsed.TotalMilliseconds}}
        @{process_to_marker_ms=$markers;process_exit_ms=$clock.Elapsed.TotalMilliseconds;poll_resolution_ms=50} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/$course-wall.json"
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
        if($errors -match 'ObjectDB instances? (were|was) leaked'){throw "Launch audit leaked objects at shutdown: $run"}
        if(!(Test-Path -LiteralPath "$caseRoot/result.json")){throw "Missing Launch audit result: $run"}
        Copy-Item -LiteralPath "$caseRoot/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if($result.observations.stock){
            $stock=$result.observations.stock
            Write-Output "Stock domains/resources/records expected $($stock.expected -join '/') observed $($stock.actual -join '/')"
            foreach($change in $stock.changes){Write-Output "  $change"}
            if($course -in 'stock','compatibility'){
                if(!$stock.guards){throw "INCOMPLETE missing stock guards for $course in $run"}
                foreach($problem in $stock.guards.problems){Write-Output "  $problem"}
            }
        }elseif($course -eq 'compatibility' -and !$result.ok){
            $result.checks | Where-Object { $_.expected -ne $_.actual } | ForEach-Object {Write-Output $_.scenario}
        }elseif($course -in @('stock','compatibility','fresh','saved','setup-hit','saved-miss')){
            throw "INCOMPLETE missing stock composition check for $course in $run"
        }
        if(!$result.ok -or $result.stage -ne $course -or $result.count -lt 1 -or $result.count -ne $result.checks.Count -or $result.fixture -ne 'launch-audit-v1' -or ($Mode -eq 'rendered' -and $result.display -eq 'headless') -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Launch audit failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        if($course -eq 'capture' -or $MarkHitch){
            $reports=@(Get-ChildItem -LiteralPath "$run/user/logs/profiles" -Filter 'play-*.json')
            if($reports.Count -ne 1){throw 'INCOMPLETE expected a single play report'}
            Copy-Item -LiteralPath $reports[0].FullName -Destination "$run/play.json"
        }
        if($CapturePerformance){
            $wall=Get-Content -LiteralPath "$run/$course-wall.json" -Raw | ConvertFrom-Json -AsHashtable
            Publish-PerformanceReport $run $course $result $wall -OutputLevel $OutputLevel
        }
        if($OutputLevel -eq 'Summary'){"PASS $course checks=$($result.count)"}
        else{Write-Output "PASS: $($result.count) launch-route $course assertions. Reports: $run"}
        if((($course.StartsWith('created') -or $course.StartsWith('traits-')) -and $course -eq @($stages)[-1]) -or $course -in @('stock','compatibility','capture','quest-pack','quest-repair','quest-messages','quest-owner','quest-rewards','quest-execute','quest-fact','quest-fact-growth','quest-membership','quest-membership-growth','quest-membership-repair','quest-time') -or ($CapturePerformance -and $Stage -in @('pair','setup','controls') -and $course -eq @($stages)[-1])){
            Complete-DirectReviewArtifacts -Root $run -OwnedChild $process -Brief:($OutputLevel -eq 'Summary')
        }
        if($null -ne $RunInfo){
            $RunInfo.passed+=$course
            if($course -in 'baselines','cache-reopen'){
                Complete-DirectReviewArtifacts -Root $run -OwnedChild $process -Brief
            }
        }
        $process.Dispose()
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
