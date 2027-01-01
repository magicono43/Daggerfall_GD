param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('stock','mod','fallback','invalid','restore','rapid','references','entry','voices','replacement','buffer',
        'timeline','timing','clock','exterior','shared','exterior-restore','mapping','stock-repeat')][string]$Stage='stock',
    [switch]$CapturePerformance,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
if($Stage -in 'entry','voices','replacement','timing','stock-repeat' -and $Mode -ne 'rendered'){throw 'Playback measurements require a rendered mixer.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-dungeon-music-'+$Mode+'-'+$Stage+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$sourceNames=@('MAPS.BSA','BLOCKS.BSA','DAGGER.SND','MIDI.BSA')
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json -AsHashtable
$expected=@{
    'MAPS.BSA'=$manifest.sources['MAPS.BSA']
    'BLOCKS.BSA'=$manifest.sources['BLOCKS.BSA']
    'DAGGER.SND'=$manifest.sources['DAGGER.SND']
    'MIDI.BSA'='BFB1366F8BC65B05AEAB06AAE8D767F6F9F534152A03102A6C090EC3777D9997'
}
$identity=[ordered]@{
    head=(& git -C "$project/.." rev-parse HEAD)
    engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash
    sources=[ordered]@{}
    files=[ordered]@{}
}
$inputs=@(
    'scripts/world/spatial_frame.gd','scripts/world/arrival_routes.gd','scripts/world/location_context.gd','scripts/world/exterior_music.gd',
    'scripts/data/classic_locations.gd','scripts/data/geography_inputs.gd','scripts/data/settlement_index.gd',
    'scripts/world/exterior_residency.gd','scripts/av/environment_audio.gd','content/scenarios/ph_crossing.json',
    'tests/created_entry_cases.gd','tests/ph_crossing_cases.gd','tests/ph_potion_cases.gd','tests/terrain_play_cases.gd',
    'tests/exterior_area_cases.gd','tests/ph_music_timing.gd','tests/ph_exterior_music.gd','tests/native_fixture.gd',
    'content/av/dungeon_music.json','content/av/setting_music.json','scripts/av/dungeon_music.gd','scripts/av/media_preferences.gd',
    'scripts/av/music_playback.gd','scripts/data/dungeon_music_policy.gd','scripts/data/classic_access.gd',
    'scripts/data/layout_inputs.gd','scripts/data/layout_placements.gd','scripts/data/media_replacements.gd',
    'scripts/data/native_media.gd','scripts/startup/provider_boundary.gd','scripts/startup/startup_shell.gd',
    'scripts/session/session_shell.gd','scripts/session/session_lifecycle.gd','scripts/session/window_stack.gd','scripts/world/local_session.gd',
    'scripts/data/definition_registry.gd','tests/ph_music_fixtures.gd','tests/ph_music_costs.gd','tests/startup_media_fixture.gd',
    'native/media/native_backends.hpp','native/media/godot_values.hpp','native/media/media_windows.cpp',
    'scripts/data/replacement_codec.gd','scripts/data/classic_hmi.gd','scripts/data/decoded_media.gd','tests/m2_entry_cases.gd','tests/mod_cases.gd',
    'tests/ph_dungeon_music_cases.gd','tests/ph_geometry_cases.gd','tests/m2_persistence_cases.gd',
    'tests/replacement_fixture.gd','content/media/verification/tone.ogg.bytes',
    'content/media/native/clicks.wav.bytes','content/media/native/sequence.mid.bytes',
    'native/media/dependencies.lock.json','native/media/bin/media_windows.dll','native/media/bin/libfluidsynth-3.dll',
    'native/storage/bin/storage_windows.dll','content/media/banks/generaluser-gs-2.0.3.sf2',
    'tools/verify_ph_dungeon_music.ps1','project.godot'
)
foreach($relative in $inputs){
    $identity.files[$relative]=(Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash
}
$guards=@()
try {
    foreach($name in $sourceNames){
        $source=Join-Path $ClassicSource $name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        $identity.sources[$name]=(Get-FileHash -LiteralPath $source).Hash
        if($identity.sources[$name] -ine $expected[$name]){throw "PH dungeon music source changed: $name"}
    }
    $identity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$run/source-identity.json"
    $courses=if($Stage -eq 'restore'){@('writer','reader')}elseif($Stage -eq 'exterior-restore'){@('exterior-write','exterior-read')}else{@($Stage)}
    foreach($course in $courses){
        $fixture=@{
            sandbox=$run.Replace('\','/'); mode='m2-entry'; fixture='ph-dungeon-music-v1'; stage=$course
            classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/')
            capture_performance=[bool]$CapturePerformance
        }
        $fixturePath=Join-Path $run "$course-fixture.json"
        $fixture | ConvertTo-Json | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){
            $start.ArgumentList.Add($argument)
        }
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        $start.ArgumentList.Add('--')
        $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new()
        $process.StartInfo=$start
        try {
            if(!$process.Start()){throw "Could not start PH dungeon music $course"}
            Write-Output "PH dungeon music $Mode $course process $($process.Id): $run"
            $stdout=$process.StandardOutput.ReadToEndAsync()
            $stderr=$process.StandardError.ReadToEndAsync()
            if(!$process.WaitForExit($TimeoutSeconds*1000)){
                $process.Kill($true)
                $process.WaitForExit()
                throw "PH dungeon music timed out: $run"
            }
            $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
            $errors=$stderr.GetAwaiter().GetResult()
            $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
            [ordered]@{pid=$process.Id; exited=$process.HasExited; exit_code=$process.ExitCode} |
                ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
            $result=Get-Content -LiteralPath "$run/result.json" -Raw | ConvertFrom-Json -AsHashtable
            Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
            if(!$result.ok -or $result.fixture -ne 'ph-dungeon-music-v1' -or $result.stage -ne $course -or
                $result.count -lt 1 -or $result.count -ne $result.checks.Count -or $process.ExitCode -ne 0 -or
                $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){
                throw "PH dungeon music check failed: $run"
            }
            if(($Mode -eq 'headless') -ne ($result.display -eq 'headless')){throw "Wrong display mode: $run"}
            foreach($relative in $inputs){
                if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){
                    throw "Runtime input changed: $relative"
                }
            }
            Write-Output "PASS: $($result.count) focused PH dungeon music $course assertions."
        } finally {$process.Dispose()}
    }
} finally {
    foreach($guard in $guards){$guard.Dispose()}
}
