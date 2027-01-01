param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('inventory','loot','loot-native','loot-archer','loot-odds-archer','loot-odds-imp','loot-odds-miss','loot-odds-plants','loot-odds-installed','loot-odds-loose','loot-potion','loot-bottles','loot-levitation','loot-cast','loot-rogue','loot-orc','loot-rat','loot-mod','loot-mod-reader','loot-clothing','loot-armor','loot-weapon','loot-equip','stronghold','nightblade','nightblade-spell','validation','validation-rule','writer','reader','native','motion','mod','boundaries','retry','definitions','reuse','required','optional','cancel','play-writer','retrieve','doors','types','opening','flight','flight-doors','flight-writer','flight-mod','flight-mod-reader','flight-definitions','flight-play','flight-play-loot','flight-death','flight-large','flight-required','flight-ground','fall-ledge','fall-origin','fall-origin-base','fall-player','fall-run','fall-gallery','fall-gallery-player','fall-rappel','fall-death-bat','fall-death','fall-death-mod','fall-death-unknown','fall-effects','fall-changed','fall-airborne','fall-air-push','fall-level','fall-force','fall-lethal','fall-controls','fall-flight','fall-reader','fall-mod','fall-definitions','corner','corner-ready','recovery','human','rear-hit','shots','moving-shots','archer-pursuit','strafe','voices','combo','shaman','shaman-quiet','shaman-mod','shaman-independent','shaman-ranged','shaman-expanded','shaman-uniform','shaman-wounded','shaman-melee','shaman-cost','shaman-pair','shaman-pair-cost','shaman-pair-blocked','shaman-pair-custom','shaman-pair-stock','shaman-pair-classic','shaman-pair-imp','bear-stairs','first-aggro','prop-pedestal','prop-center','prop-impact','prop-impact-clear','prop-melee','prop-lethal','prop-cleave','prop-stock','prop-miss','prop-swing','prop-swing-hit','prop-swing-installed','prop-swing-loose','prop-cap','prop-loose','prop-melee-reader','prop-return','prop-tables','prop-gap','prop-mod','prop-table-mod','prop-reader','stairs-diagnose','stairs','feedback-mod','orc-damage','orc-retry','orc-cost','orc-dual','orc-installed','orc-loose','orc-loose-weak','orc-reset','orc-doors','door-crowd','back-rooms','back-rooms-writer','back-rooms-reader','back-rooms-stealth','back-rooms-lure','stealth-pace','stealth-sleep','stealth-reader','stealth-managed','stealth-loose','stealth-invalid','stealth-mod-reader','back-rooms-close','back-rooms-south','back-rooms-invalid','back-rooms-mod','back-rooms-refusal','flight-mixed','performance','performance-active','performance-mod','performance-combat','performance-combat-hidden','kiting-one','kiting-two','kiting-crowd','frames-one','frames-two','frames-crowd','rate-walk-60','rate-walk-50','turning-mod','relevance-writer','relevance-reader','relevance-mod','relevance-definitions')][string]$Focus='inventory',
    [string]$SourceRun='',
    [string]$BaselineRun='',
    [switch]$RenderPaced,
    [switch]$HideEnemySprites,
    [switch]$SkipWorldDraw,
    [switch]$InstantTurning,
    [switch]$CrowdSkeleton,
    [switch]$ContinuousBands,
    [switch]$EmptySkeleton,
    [switch]$CompareWorldRendering,
    [switch]$ProductionFramePacing,
    [switch]$AIDetails,
    [switch]$PropView,
    [switch]$PlayerDoor,
    [switch]$Interactive,
    [ValidateSet('all','pursuers')][string]$CrowdAIControl='all',
    [switch]$SetupOnly,
    [switch]$SchedulingOnly,
    [switch]$IndependentCadence,
    [switch]$AlignedChecks,
    [switch]$ProjectionOnly,
    [ValidateSet(0,50,60)][int]$DiagnosticPhysicsHz=0,
    [ValidateRange(4,5)][int]$CrowdCount=4,
    [ValidateSet('flat','stairs')][string]$CrowdTerrain='flat',
    [ValidateRange(0,65535)][int]$ProfilePort=0,
    [ValidateRange(0,0.25)][double]$MotionStride=0,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [switch]$CapturePerformance,
    [ValidateSet('Summary','Detailed','Full')][string]$OutputLevel='Summary'
)
# Focused ordinary PH population writer and independent cold reader. No copy/export.
$ErrorActionPreference='Stop'
if($PlayerDoor -and ($Focus -ne 'bear-stairs' -or $Mode -ne 'rendered')){throw 'Player activation requires rendered bear-stairs.'}
if($CapturePerformance -and $Focus -ne 'performance-combat'){throw 'Capture requires the fixed performance-combat course.'}
if($Interactive -and ($Mode -ne 'rendered' -or $Focus -ne 'shaman')){throw 'Interactive room review requires rendered shaman.'}
if($PropView -and ($Mode -ne 'rendered' -or $Focus -notin @('prop-tables','prop-pedestal') -or $BaselineRun)){throw 'Use -PropView for a separate rendered prop snapshot without a full baseline comparison.'}
if($Focus -in @('shaman-cost','shaman-pair-cost') -and ($Mode -ne 'headless' -or !$AIDetails)){throw 'Paired choices require headless mode with -AIDetails.'}
if($Focus.StartsWith('shaman-pair') -and !$AIDetails){throw 'Synchronized Shaman checks require -AIDetails.'}
if($IndependentCadence -and ($Focus -ne 'relevance-mod' -or !$SchedulingOnly)){throw 'Independent cadence requires the scheduling mod trace.'}
if($AlignedChecks -and (!$SchedulingOnly -or $Focus -notin @('performance-active','relevance-mod','relevance-reader'))){throw 'Alignment is a fixed scheduling control only.'}
if($ProjectionOnly -and ($Focus -ne 'performance-active' -or $SchedulingOnly -or $BaselineRun)){throw 'Projection isolation requires the active walk without a trace comparison.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
. "$PSScriptRoot/run_artifacts.ps1"
if($CapturePerformance){. "$PSScriptRoot/performance_report.ps1"}
$baselineHash=''
$activityHash=''
$playerStepsHash=''
if($SchedulingOnly -and $Focus -notin @('performance-active','relevance-mod','relevance-writer','relevance-reader')){throw 'Scheduling isolation requires a fixed-step or relevance course.'}
$traceName=if($Focus -eq 'bear-stairs'){'stairs-trace.json'}elseif($Focus.StartsWith('prop-')){'encounter-trace.json'}elseif($Focus.StartsWith('kiting-')){'kiting-behavior-trace.json'}elseif($Focus -in @('performance-combat','performance-combat-hidden')){'combat-behavior-trace.json'}else{'behavior-trace.json'}
if($RenderPaced -and ($Mode -ne 'rendered' -or $Focus -notin @('performance-combat','performance-combat-hidden'))){throw 'Render pacing is only for the focused rendered combat comparison.'}
if($HideEnemySprites -and $Focus -notin @('frames-one','frames-two')){throw 'Sprite isolation is only for the natural-frame rat course.'}
if($SkipWorldDraw -and $Focus -notin @('frames-one','frames-two','frames-crowd')){throw 'World drawing isolation is only for the natural-frame rat course.'}
if($ProductionFramePacing -and ($Mode -ne 'rendered' -or !$Focus.StartsWith('frames-'))){throw 'Production frame pacing is only for rendered natural-frame diagnostics.'}
if(($CrowdAIControl -ne 'all' -or $SetupOnly) -and ($Focus -ne 'frames-crowd' -or $CrowdTerrain -ne 'flat')){throw 'AI attribution and setup-only controls require the flat natural crowd fixture.'}
if($DiagnosticPhysicsHz -ne 0 -and ($Focus -ne 'frames-crowd' -or $CrowdTerrain -ne 'flat' -or $CrowdAIControl -ne 'all')){throw 'Physics-rate attribution requires the ordinary flat natural crowd fixture.'}
if($InstantTurning -and $Focus -notin @('kiting-one','kiting-two','kiting-crowd','frames-one','frames-two')){throw 'Instant turning comparison is only for the focused rat courses.'}
if($BaselineRun){
    if($Focus -notin @('bear-stairs','first-aggro','prop-pedestal','prop-center','prop-return','prop-tables','prop-gap','flight-ground','performance','performance-active','performance-mod','performance-combat','performance-combat-hidden','kiting-one','kiting-two','kiting-crowd','relevance-mod')){throw 'A behavior baseline requires a focused performance course.'}
    $baseline=Assert-RunArtifactPath ([IO.Path]::GetFullPath($BaselineRun))
    if([IO.Path]::GetDirectoryName($baseline) -cne [IO.Path]::GetFullPath("$project/tests/.runs") -or [IO.Path]::GetFileName($baseline) -notmatch '^ph-population-(headless|rendered)-[a-f0-9]{32}$'){throw 'Exact retained population baseline root required.'}
    $baselineTrace=Assert-RunArtifactPath (Join-Path $baseline $traceName)
    $baselineHash=(Get-FileHash -LiteralPath $baselineTrace).Hash
    if($Focus.StartsWith('kiting-') -and (Test-Path -LiteralPath "$baseline/kiting-activity-state.json")){
        $activityBaseline=Assert-RunArtifactPath "$baseline/kiting-activity-state.json"
        $activityHash=(Get-FileHash -LiteralPath $activityBaseline).Hash
    }
    # Earlier fixed baselines carry the behavior digest without the player supplement.
    if($Focus.StartsWith('kiting-') -and (Test-Path -LiteralPath "$baseline/kiting-player-steps.json")){
        $playerStepsBaseline=Assert-RunArtifactPath "$baseline/kiting-player-steps.json"
        $playerStepsHash=(Get-FileHash -LiteralPath $playerStepsBaseline).Hash
    }
}
$run=Join-Path $project ('tests/.runs/ph-population-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
if($Focus -in @('reader','prop-reader','prop-melee-reader','retrieve','loot-mod-reader','back-rooms-reader','stealth-reader','stealth-mod-reader','relevance-reader','flight-mod-reader','fall-reader','fall-changed')){
    $source=[IO.Path]::GetFullPath($SourceRun)
    $parents=@([IO.Path]::GetFullPath("$project/tests/.checks"),[IO.Path]::GetFullPath("$project/tests/.runs"))
    if([IO.Path]::GetDirectoryName($source) -notin $parents -or [IO.Path]::GetFileName($source) -notmatch '^ph-population-(headless|rendered)-[a-f0-9]{32}$' -or !(Test-Path -LiteralPath "$source/population-expected.json")){throw 'Exact inactive population writer root required.'}
    $cursor=$source
    while($cursor){if((Get-Item -LiteralPath $cursor -Force).Attributes -band [IO.FileAttributes]::ReparsePoint){throw 'Source reparse path rejected.'}; $cursor=[IO.Path]::GetDirectoryName($cursor)}
    if(@(Get-ChildItem -LiteralPath $source -Recurse -Force | Where-Object {$_.Attributes -band [IO.FileAttributes]::ReparsePoint}).Count){throw 'Source reparse subtree rejected.'}
    $stealthWriters=@{'stealth-reader'='stealth-sleep';'stealth-mod-reader'='stealth-managed';'back-rooms-reader'='back-rooms-writer'}
    if($stealthWriters.ContainsKey($Focus)){
        $writer=Get-Content -LiteralPath "$source/result.json" -Raw | ConvertFrom-Json
        if(!$writer.ok -or $writer.stage -ne $stealthWriters[$Focus] -or [IO.Path]::GetFileName($source) -notlike "ph-population-$Mode-*"){throw 'Matching successful same-mode Stealth writer required.'}
    }
    if(Test-Path -LiteralPath "$source/user"){Copy-Item -LiteralPath "$source/user" -Destination "$run/user" -Recurse}
    else{
        $receipt=Get-Content -LiteralPath "$source/direct-compaction.json" -Raw | ConvertFrom-Json
        $archive=Join-Path $source 'disposable-inputs.zip'
        if($receipt.status -ne 'compacted' -or $receipt.archive_sha256 -cne (Get-FileHash -LiteralPath $archive).Hash){throw 'Verified writer recovery archive required.'}
        $zip=[IO.Compression.ZipFile]::OpenRead($archive)
        try{
            # Read-only recovery also accepts this task's earlier .checks roots.
            # The shared cleanup helper deliberately permits .runs only.
            if($zip.Entries.Count -ne @($receipt.source).Count){throw 'Recovery archive count differs.'}
            foreach($record in $receipt.source){
                $member=$zip.GetEntry($record.path)
                if($null -eq $member){throw 'Recovery archive member missing.'}
                $stream=$member.Open()
                try{$hash=(Get-FileHash -InputStream $stream -Algorithm SHA256).Hash}finally{$stream.Dispose()}
                if($hash -cne $record.sha256){throw 'Recovery archive member hash differs.'}
            }
            foreach($entry in $zip.Entries){
            if(!$entry.FullName.StartsWith('user/',[StringComparison]::Ordinal)){continue}
            $target=[IO.Path]::GetFullPath((Join-Path $run $entry.FullName))
            if(!$target.StartsWith((Join-Path $run 'user')+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Recovery entry escaped isolated user storage.'}
            New-Item -ItemType Directory -Path ([IO.Path]::GetDirectoryName($target)) -Force | Out-Null
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$target,$false)
        }}finally{$zip.Dispose()}
    }
    Copy-Item -LiteralPath "$source/population-expected.json" -Destination "$run/population-expected.json"
    if($Focus -eq 'fall-changed'){
        # The recovered user already has a classic path. Change only the isolated
        # copy before launching Godot, ahead of the startup content lock.
        $airPath=Join-Path $run 'user/Overrides/fall-air.json'
        $magicPath=Join-Path $run 'user/Overrides/fall-magic.json'
        $air=Get-Content -LiteralPath $airPath -Raw | ConvertFrom-Json
        $magic=Get-Content -LiteralPath $magicPath -Raw | ConvertFrom-Json
        $slow=@($magic.entries | Where-Object { $_.id -eq 'slow-fall' })
        if($air.entries[0].value.gravity -ne 18 -or $slow.Count -ne 1 -or $slow[0].value.value.traversal.speed -ne 1.375){throw 'Expected an unmodified fall-effects writer.'}
        $air.entries[0].value.gravity=19.0
        $slow[0].value.value.traversal.speed=1.5
        [IO.File]::WriteAllText($airPath,($air | ConvertTo-Json -Depth 20 -Compress))
        [IO.File]::WriteAllText($magicPath,($magic | ConvertTo-Json -Depth 20 -Compress))
    }
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/ph_stronghold_cases.gd','tests/ph_marker_placement.gd','tests/ph_population_setting_cases.gd','tests/fixtures/StrongholdNightblade/mod.json','tests/fixtures/StrongholdNightblade/population.json','tests/ph_population_cases.gd','tests/magic_casting_cases.gd','tests/ph_population_retry_cases.gd','tests/ph_population_mod_cases.gd','tests/ph_population_failure_cases.gd','tests/ph_population_play_cases.gd','tests/ph_population_door_cases.gd','tests/ph_population_type_cases.gd','tests/ph_population_opening_cases.gd','tests/state_lifetime_audit_cases.gd','tests/fixtures/population_two_blocks.json','tests/m2_custody_cases.gd','tests/m2_encounter_cases.gd','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tools/verify_ph_population.ps1','tools/run_artifacts.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
$extra += @('tests/ph_population_performance_cases.gd','tests/ph_combat_performance_cases.gd','tests/ph_feedback_boundary_cases.gd')
if($CapturePerformance){$extra+=@('tests/performance_profiles.gd','tools/performance_report.ps1')}
if($Focus -in @('shaman','shaman-quiet','shaman-mod','shaman-independent','shaman-ranged','shaman-expanded','shaman-uniform','shaman-wounded','shaman-melee','shaman-cost','shaman-pair','shaman-pair-cost','shaman-pair-blocked','shaman-pair-custom','shaman-pair-stock','shaman-pair-classic','shaman-pair-imp')){$extra+=@('tests/ph_shaman_cases.gd','tests/ph_shaman_mod.gd','tests/ph_border_slopes.gd','tests/ph_concealment_performance.gd')}
if($Focus.StartsWith('fall-')){$extra+=@('tests/ph_enemy_fall_cases.gd','tests/ph_border_slopes.gd','tests/npc_fall_controls.gd','tests/ph_enemy_fall_mod.gd','tests/ph_fall_effect_saves.gd','tests/ph_death_notice.gd')}
$extra += @('tests/ph_rat_kiting_cases.gd')
$extra += @('tests/ph_rat_frame_cases.gd','tests/ph_pursuit_crowd_cases.gd')
if($Focus -in @('rate-walk-60','rate-walk-50')){$extra+='tests/ph_rate_walk_cases.gd'}
$extra += @('tests/frame_pipeline_cases.gd')
$extra += @('tests/npc_turning_cases.gd')
$extra += @('tests/enemy_visual_reference.gd')
$extra += @('tests/enemy_pose_snapshot_cases.gd','tests/view_sky_gating_cases.gd','tests/fixtures/view_color_before_sky_gating.gdshader')
$extra += @('tests/enemy_pose_incremental_cases.gd','tests/scenery_submission_cases.gd','tests/hud_style_submission_cases.gd')
$extra += @('tests/world_render_probe.gd')
$extra += @('tests/scenery_cpu_reference.gd','tests/ph_billboard_probe.gd')
$extra += @('tests/world_atlas_reference.gd','tests/fixtures/world_atlas_before_specialization.gd','tests/npc_motion_admission_cases.gd')
$extra += @('tests/world_shader_specialization_cases.gd')
$extra += @('tests/npc_stair_settlement_cases.gd')
$extra += @('tests/air_current_occupancy_cases.gd','tests/enemy_slice_feedback_cases.gd','tests/ph_stairs_death_cases.gd','tests/ph_corner_cases.gd','tests/enemy_slice_feedback_mod_cases.gd','tests/ph_orc_door_cases.gd','tests/enemy_audio_schedule_cases.gd')
if($Focus -in @('prop-mod','prop-table-mod','prop-reader')){$extra+='tests/ph_prop_mod.gd'}
$melee = $Focus -in @('prop-melee','prop-lethal','prop-cleave','prop-stock','prop-miss','prop-swing','prop-swing-hit','prop-swing-installed','prop-swing-loose','prop-cap','prop-loose','prop-melee-reader')
if($melee){$extra+='tests/ph_melee.gd'}
if($Focus.StartsWith('prop-swing')){$extra+='tests/ph_swing_audio.gd'}
if($Focus -in @('prop-cap','prop-loose','prop-melee-reader')){$extra+='tests/ph_melee_mod.gd'}
if($melee -or $Focus.StartsWith('prop-impact')){$extra+='tests/ph_prop_impact.gd'}
if($Focus -eq 'prop-return'){$extra+='tests/ph_prop_return.gd'}elseif($Focus.StartsWith('prop-')){$extra+='tests/ph_prop_pursuit.gd'}
if($Focus -in @('first-aggro','prop-return') -or ($Focus -eq 'relevance-mod' -and $AIDetails)){$extra+=@('tests/ph_first_aggro.gd')}
if($Focus -eq 'bear-stairs'){$extra+=@('tests/ph_bear_stairs.gd')}
if($Focus.StartsWith('prop-') -or $Focus -in @('bear-stairs','first-aggro') -or ($Focus -eq 'relevance-mod' -and $AIDetails)){$extra+=@('tests/ph_enemy_course.gd','tests/ph_back_room_cases.gd','tests/ph_border_slopes.gd','tests/ph_concealment_performance.gd')}
if($Focus.StartsWith('back-rooms')){$extra+=@('tests/ph_back_room_cases.gd','tests/ph_back_room_mod.gd','tests/ph_border_slopes.gd')}
if($Focus.StartsWith('stealth-')){
    $extra+=@('tests/ph_back_room_cases.gd','tests/ph_border_slopes.gd')
    if($Focus -in @('stealth-pace','stealth-sleep','stealth-reader')){
        $extra+=@('tests/ph_stealth_practice.gd','tests/ph_enemy_course.gd','tests/ph_concealment_performance.gd')
    }else{$extra+=@('tests/ph_stealth_mod.gd','tests/ph_back_room_mod.gd')}
}
if($Focus -eq 'recovery'){$extra+=@('tests/ph_recovery_cases.gd','tests/custody_delivery_cases.gd')}
if($Focus -in @('human','rear-hit','shots','moving-shots','archer-pursuit','strafe','voices','combo')){$extra+='tests/ph_human_combat_cases.gd'}
if($Focus.StartsWith('loot')){$extra+='tests/ph_population_loot_cases.gd'}
if($Focus.StartsWith('loot-odds-')){$extra+=@('tests/created_entry_cases.gd','tests/ph_potion_cases.gd','tests/ph_potion_odds.gd','tests/ph_crossing_mods.gd')}
if($Focus -in @('loot-levitation','loot-cast')){$extra+='tests/ph_levitation_cases.gd'}
if($Focus -in @('loot-potion','loot-bottles','loot-levitation','loot-cast')){$extra+=@('tests/created_entry_cases.gd','tests/ph_potion_cases.gd')}
if($Focus -eq 'loot-bottles'){$extra+='tests/ph_crossing_mods.gd'}
if($Focus -eq 'voices'){$extra+='tests/ph_enemy_voice_cases.gd'}
if($Focus -eq 'combo'){$extra+='tests/ph_combo_cases.gd'}
$orcDamage=$Focus.StartsWith('orc-') -and $Focus -ne 'orc-doors'
if($orcDamage){$extra+=@('tests/ph_orc_damage.gd','tests/created_entry_cases.gd','tests/ph_potion_cases.gd','tests/ph_crossing_mods.gd')}
$extra += @('tests/ph_turning_mod_cases.gd')
$extra += @('tests/ph_population_flight_cases.gd','tests/ph_stairs_feedback_cases.gd','tests/ph_population_flight_mod_cases.gd','tests/ph_population_flight_play_cases.gd','tests/npc_flight_cases.gd','tests/ph_population_flight_large_cases.gd','tests/npc_flight_placement_cases.gd','tests/npc_flight_contact_cases.gd','tests/population_profile_guard_cases.gd','tests/ph_population_flight_mixed_cases.gd','tests/ph_population_flight_ground_cases.gd')
$extra += @('tests/npc_motion_query_cases.gd','tests/npc_direct_motion_cases.gd','tests/npc_projection_cases.gd','tests/npc_fragment_context_cases.gd')
$extra += @('tests/npc_flat_motion_cases.gd')
$extra += @('tests/npc_kinematic_cases.gd','tests/npc_decision_timing_cases.gd')
$extra += @('tests/npc_decision_native_cases.gd')
$extra += @('tests/npc_native_kernel_cases.gd')
$extra += @('tests/npc_native_placement_cases.gd')
$extra += @('tests/npc_contact_precision_cases.gd')
$extra += @('tests/npc_pair_sensing_cases.gd')
$extra += @('tests/npc_crowd_read_cases.gd','tests/npc_stock_crowd_facts_cases.gd','tests/npc_owner_read_cases.gd','tests/npc_occupancy_index_cases.gd','tests/stealth_lifetime_cases.gd')
$extra += @('tests/npc_melee_bound_cases.gd','tests/npc_sensory_geometry_cases.gd')
$extra += @('tests/enemy_visual_revision_cases.gd','tests/enemy_activity_boundary_cases.gd')
$extra += @('tests/ph_population_relevance_cases.gd','tests/npc_relevance_cases.gd')
if($Focus -in @('validation','validation-rule')){
    $extra += @('tests/ph_validation_cases.gd','tests/ordinary_activity_cases.gd','tests/mod_cases.gd','tests/publication_cases.gd','tests/publication_fixture.gd','tests/controlled_ground_provider.gd','tests/controlled_activity_provider.gd')
}
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.gdshader','.json','.csv')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    $classicHashes=[ordered]@{}
    foreach($entry in $manifest.sources.psobject.Properties){$classicHashes[$entry.Name]=$entry.Value}
    foreach($name in @('WEAPON02.CIF','WEAPON04.CIF','WEAPON05.CIF','WEAPON08.CIF','WEAPON10.CIF','ART_PAL.COL','DAGGER.SND','MONSTER.BSA','CLASS05.CFG','CLASS08.CFG','CLASS10.CFG','CLASS13.CFG','CLASS16.CFG','TEXTURE.255','TEXTURE.259','TEXTURE.262','TEXTURE.270','TEXTURE.480','TEXTURE.484','TEXTURE.488','TEXTURE.490','TEXTURE.096','TEXTURE.306','TEXTURE.380','TEXTURE.401')){
        if(!$classicHashes.Contains($name)){$classicHashes[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash}
    }
    foreach($name in $classicHashes.Keys){
        $source=Join-Path $ClassicSource $name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $classicHashes[$name]){throw "PH population source changed: $name"}
    }
    $classicHashes | ConvertTo-Json | Set-Content -LiteralPath "$run/classic-sources.json"
    $stages=@(if($Focus -eq 'native'){'writer';'reader'}elseif($Focus -eq 'loot-native'){'loot-writer';'loot-reader'}elseif($Focus -eq 'loot-mod'){'loot-mod';'loot-mod-reader'}elseif($Focus -eq 'motion'){'motion-writer';'motion-reader'}elseif($Focus -eq 'stairs'){'stairs-writer';'stairs-reader'}else{$Focus})
    if($Focus -in @('loot-odds-imp','loot-odds-loose')){$stages+=($Focus+'-reader')}
    if($Focus -in @('orc-damage','orc-loose')){$stages+=($Focus+'-reader')}
    foreach($stage in $stages){
        $stageRoot=$run
        $fixture=@{sandbox=$stageRoot.Replace('\','/');mode='m2-entry';fixture='ph-population-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed=$(if($stage.StartsWith('fall-')){'0c hex followed by 31 zero bytes'}elseif($stage -eq 'doors'){'14 hex followed by 31 zero bytes'}elseif($stage -in @('types','stronghold')){'01 hex followed by 31 zero bytes'}else{'fixed-32-zero-bytes'});clock='DATA opening';input_sequence="checked PH fixture / resident population and owner boundaries / $stage"}}
        $fixturePath=Join-Path $run ($stage+'-fixture.json')
        if($stage -in @('shaman','shaman-quiet','shaman-mod','shaman-independent','shaman-ranged','shaman-expanded','shaman-uniform','shaman-wounded','shaman-melee','shaman-cost','shaman-pair','shaman-pair-cost','shaman-pair-blocked','shaman-pair-custom','shaman-pair-stock','shaman-pair-classic','shaman-pair-imp')){
            $fixture.inputs.seed=('00'*31)+'83'
            $fixture.inputs.input_sequence=if($stage -eq 'shaman-pair-imp'){'Fixed Imp at 50 magicka beside weighted Shaman at zero'}elseif($stage.StartsWith('shaman-pair')){'Checked arrival, both resident Shamans placed in close combat'}else{'Checked room arrival, stationary facing Shaman'}
            $fixture.interactive=[bool]$Interactive
        }
        if($stage.StartsWith('loot')){$fixture.inputs.input_sequence='checked PH fixture; controlled lane; walk; stock dagger gesture; Grab; Remove; reopen; optional separate native continuation'}
        if($orcDamage){
            $fixture.inputs.seed='00'*32
            $fixture.inputs.input_sequence="New Game or cold Load / $stage / fixed Orc, 60 Hz contact and HP trace"
        }
        if($stage.StartsWith('loot-odds-')){
            $fixture.inputs.seed=if($stage -eq 'loot-odds-miss' -or $stage.EndsWith('-reader')){'00'*32}else{'69'+('00'*31)}
            $fixture.inputs.input_sequence="New Game or cold Load Game / $stage / corpse, Grab, inspect, check custody and reopen"
        }
        if($stage -in @('loot-levitation','loot-cast')){$fixture.inputs.input_sequence="created player / archer remains / $stage / hover, flight, expiry"}
        if($stage -eq 'loot-bottles'){$fixture.inputs.input_sequence='Controlled Archer with every potion, Grab, take ten distinct bottles, reopen Clothing and Misc'}
        if($stage -eq 'loot-potion'){$fixture.inputs.input_sequence='created player, guaranteed Healing supplement, actual archer death, Grab, Info, Use, reopen'}
        if($stage -eq 'loot-equip'){$fixture.inputs.input_sequence='checked PH fixture; controlled lane; walk; stock dagger gesture; Grab Thief remains; Equip remote weapon; Remove remaining loot; close'}
        if($stage -eq 'rear-hit'){$fixture.inputs.input_sequence='Stationary rear weapon contact on an unaware Skeletal Warrior in the upper hall'}
        if($stage -eq 'door-crowd'){$fixture.inputs.input_sequence='Three orcs pursue one historical point through placement 1 door 199 at 60 Hz'}
        if($stage -in @('prop-pedestal','prop-center','prop-impact','prop-impact-clear','prop-return','prop-tables','prop-gap')){$fixture.inputs.input_sequence='Checked S0000999 '+$stage+' approach, hold and move clear at 60 Hz'}
        if($stage -in @('prop-mod','prop-table-mod','prop-reader')){$fixture.inputs.input_sequence='Checked S0000999 '+$stage+' managed and loose retry at 60 Hz'}
        if($stage.StartsWith('prop-impact')){$fixture.inputs.input_sequence='Controlled table pose, steel weapon swing and withdrawal at 60 Hz'}
        if($stage -eq 'prop-return'){$fixture.inputs.input_sequence='Cave to imp door as first-aggro, then return to loot pedestal at 60 Hz'}
        if($PropView){$fixture.prop_view=$true; $fixture.inputs.input_sequence='Checked S0000999 '+$stage+' hold for 142 ticks then photograph pursuit'}
        if($stage -eq 'first-aggro'){$fixture.inputs.input_sequence='Checked S0000999 cave, living rat, approach bat and imp at 60 Hz'}
        if($stage.StartsWith('stealth-')){
            $fixture.inputs.input_sequence="Stealth practice / $stage / checked PH arrival or same-mode native save"
        }
        if($stage -eq 'bear-stairs'){$fixture.inputs.input_sequence='Checked B0000006 arrival, walk up the slope and stairs toward door 51'}
        if($PlayerDoor){$fixture.player_door=$true; $fixture.inputs.input_sequence+=' / walk, Grab, click, recovery'}
        $fixture.render_paced=[bool]$RenderPaced
        if($CapturePerformance){$fixture.capture_performance=$true}
        $fixture.hide_enemy_sprites=[bool]$HideEnemySprites
        $fixture.skip_world_draw=[bool]$SkipWorldDraw
        $fixture.instant_turning=[bool]$InstantTurning
        $fixture.crowd_skeleton=[bool]$CrowdSkeleton
        $fixture.continuous_bands=[bool]$ContinuousBands
        $fixture.empty_skeleton=[bool]$EmptySkeleton
        $fixture.compare_world_rendering=[bool]$CompareWorldRendering
        $fixture.crowd_count=$CrowdCount
        $fixture.crowd_ai_control=$CrowdAIControl
        $fixture.crowd_setup_only=[bool]$SetupOnly
        $fixture.projection_only=[bool]$ProjectionOnly
        $fixture.scheduling_only=[bool]$SchedulingOnly
        $fixture.independent_cadence=[bool]$IndependentCadence
        $fixture.aligned_checks=[bool]$AlignedChecks
        $fixture.diagnostic_physics_hz=$DiagnosticPhysicsHz
        $fixture.crowd_terrain=$CrowdTerrain
        $fixture.profile_functions=($ProfilePort -ne 0)
        $fixture.production_frame_pacing=([bool]$ProductionFramePacing -and $Mode -eq 'rendered' -and $stage.StartsWith('frames-'))
        if($stage.StartsWith('stealth-')){$fixture.production_frame_pacing=($Mode -eq 'rendered')}
        if($melee){$fixture.inputs.input_sequence='Checked rat lane, steel weapon, viewport gesture and recovery at 60 Hz'}
        if($melee -or $stage -in @('bear-stairs','first-aggro','prop-pedestal','prop-center','prop-impact','prop-impact-clear','prop-return','prop-tables','prop-gap','prop-mod','prop-table-mod','prop-reader','rate-walk-60','rate-walk-50')){$fixture.production_frame_pacing=($Mode -eq 'rendered')}
		$fixture.ai_details=[bool]$AIDetails
        $fixture.motion_stride=$MotionStride
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        # Default comparisons retain their explicit 60 FPS cap. The diagnostic
        # switch measures project pacing instead; results record the actual cap.
        if(!$fixture.production_frame_pacing){$start.ArgumentList.Add('--max-fps');$start.ArgumentList.Add('60')}
        if($ProfilePort){foreach($argument in @('--remote-debug',"tcp://127.0.0.1:$ProfilePort",'--ignore-error-breaks')){$start.ArgumentList.Add($argument)}}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        if($Mode -eq 'rendered' -and $stage -eq 'loot-bottles'){
            $start.ArgumentList.Add('--resolution')
            $start.ArgumentList.Add('1280x960')
        }
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $stageRoot 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $stageRoot 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start PH population check.'}
        $location=if($OutputLevel -ne 'Summary' -or $stage -eq $stages[0]){": $run"}else{''}
        Write-Output "PH population $Mode $stage process $($process.Id)$location"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        if($Interactive){$process.WaitForExit()}
        elseif(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "PH population $stage timed out: $run"}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        if($Interactive -and !(Test-Path -LiteralPath "$stageRoot/result.json")){
            if($process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Interactive room failed: $run"}
            Complete-DirectReviewArtifacts -Root $run -OwnedChild $process -Brief:($OutputLevel -eq 'Summary')
            $process.Dispose()
            Write-Output "Interactive room closed: $run"
            return
        }
        if(!(Test-Path -LiteralPath "$stageRoot/result.json")){throw "Missing PH population result: $stageRoot"}
        Copy-Item -LiteralPath "$stageRoot/result.json" -Destination "$run/$stage-result.json"
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if($melee -and !$result.observations.melee_complete){throw "Incomplete melee course: $run"}
        if($orcDamage -and !$result.observations.orc_complete){throw "Incomplete Orc damage course: $run"}
        $minimum=4
        if($stage -eq 'loot-bottles' -and $result.observations.bottles.Count -ne 10){throw "Incomplete bottle review: $run"}
        if($stage.StartsWith('loot-odds-') -and !$result.observations.odds_complete){throw "Incomplete potion check: $run"}
        if(!$result.ok -or $result.stage -ne $stage -or $result.fixture -ne 'ph-population-v1' -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH population $stage failed (exit $($process.ExitCode)): $run"}
        if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or ($Mode -eq 'headless' -and $result.display -cne 'headless') -or ($Mode -eq 'rendered' -and $result.display -ceq 'headless')){throw "Unexpected PH population engine/display: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        if($baselineHash){
            if((Get-FileHash -LiteralPath $baselineTrace).Hash -cne $baselineHash){throw 'Behavior baseline changed during the run.'}
            $traceHash=(Get-FileHash -LiteralPath (Join-Path $run $traceName)).Hash
            $traceScope=if($Focus -eq 'first-aggro' -or $Focus.StartsWith('prop-')){'First contact, movement, attacks, casts, settlement and RNG'}elseif($Focus -eq 'bear-stairs'){'Per tick leg, player position, pursuit, scheduled actors, targets, movement results and positions'}elseif($Focus.StartsWith('kiting-')){'720 normal fixed ticks: source-room running circles, pursuit, all poses, movement, combat and RNG'}elseif($Focus -in @('performance-combat','performance-combat-hidden')){'256 normal fixed ticks: running, sensing, movement, combat contacts, actual poses/vitals and RNG'}else{'32 fixed eligible ticks: sensing, movement, combat cadence, actual poses/vitals and RNG'}
            $comparison=[ordered]@{baseline=$baseline;baseline_sha256=$baselineHash;actual_sha256=$traceHash;equal=($traceHash -ceq $baselineHash);scope=$traceScope}
            $comparison | ConvertTo-Json | Set-Content -LiteralPath "$run/trace-comparison.json"
            if(!$comparison.equal){throw "Gameplay trace differs from retained baseline: $run"}
        }
        if($activityHash){
            if((Get-FileHash -LiteralPath $activityBaseline).Hash -cne $activityHash){throw 'Activity baseline changed during the run.'}
            $actual=(Get-FileHash -LiteralPath "$run/kiting-activity-state.json").Hash
            $comparison=[ordered]@{baseline=$baseline;baseline_sha256=$activityHash;actual_sha256=$actual;equal=($actual -ceq $activityHash);scope='Settled final player pools, activity clocks/remainders, breath, practice and RNG; technical revisions excluded'}
            $comparison | ConvertTo-Json | Set-Content -LiteralPath "$run/activity-comparison.json"
            if(!$comparison.equal){throw "Final activity state differs from retained baseline: $run"}
        }
        if($playerStepsHash){
            if((Get-FileHash -LiteralPath $playerStepsBaseline).Hash -cne $playerStepsHash){throw 'Player baseline changed during the run.'}
            $actual=(Get-FileHash -LiteralPath "$run/kiting-player-steps.json").Hash
            if($actual -cne $playerStepsHash){throw "Player motion, view or feedback differs from retained baseline: $run"}
        }
        if($CapturePerformance){Publish-PerformanceReport $run $stage $result -OutputLevel $OutputLevel}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        if($stage -eq $stages[-1]){Complete-DirectReviewArtifacts -Root $run -OwnedChild $process -Brief:($OutputLevel -eq 'Summary')}
        $process.Dispose()
    }
    if($Focus -eq 'kit'){Write-Output "PASS: focused PH population and native cold reader. Reports: $run"}
    elseif($OutputLevel -eq 'Summary'){"PASS PH population $Focus stages=$($stages.Count)"}
    else{Write-Output "PASS: focused PH population $Focus. Reports: $run"}
} finally {foreach($guard in $guards){$guard.Dispose()}}
