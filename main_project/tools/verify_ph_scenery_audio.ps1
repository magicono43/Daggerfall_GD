param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('stock','mod','restore','references','ambience','ambience-mod','costs','media-small','media-large')][string]$Stage='stock',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# One focused stock, mod or native restore course. No project copy or export.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-scenery-audio-'+$Mode+'-'+$Stage+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$sourceNames=@('MAPS.BSA','BLOCKS.BSA','DAGGER.SND','TEXTURE.210')
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json -AsHashtable
$identity=[ordered]@{
    head=(& git -C "$project/.." rev-parse HEAD)
    engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash
    sources=[ordered]@{}
    files=[ordered]@{}
}
$inputs=@(
    'scripts/av/dungeon_ambience.gd','scripts/av/ambience_requests.gd','content/av/dungeon_ambience.json','tests/dungeon_ambience_cases.gd',
    'scripts/av/audio_clip.gd','scripts/av/dungeon_scenery_audio.gd','scripts/av/local_audio.gd',
    'scripts/data/local_audio_policy.gd','scripts/loc/dungeon_assembly.gd','scripts/session/session_shell.gd',
    'scripts/startup/startup_shell.gd','content/av/dungeon_scenery_audio.json','content/av/local_audio.json',
    'content/scenarios/ph_geometry_resources.json','tests/ph_scenery_audio_cases.gd','tests/ph_geometry_cases.gd',
    'tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/replacement_fixture.gd',
    'scripts/data/definition_registry.gd','tests/scenery_reference_cases.gd','scripts/data/media_replacements.gd',
    'tests/scenery_cost_cases.gd','scripts/data/classic_sound.gd','scripts/data/replacement_codec.gd',
    'content/media/verification/tone.ogg.bytes','scripts/session/session_lifecycle.gd',
    'content/media/native/clicks.wav.bytes','project.godot','tools/verify_ph_scenery_audio.ps1'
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
        if($identity.sources[$name] -ine $manifest.sources[$name]){throw "PH audio source changed: $name"}
    }
    $identity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$run/source-identity.json"
    $courses=if($Stage -eq 'restore'){@('writer','reader')}else{@($Stage)}
    foreach($course in $courses){
        $fixture=@{
            sandbox=$run.Replace('\','/'); mode='m2-entry'; fixture='ph-scenery-audio-v1'; stage=$course
            classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/')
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
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new(); $process.StartInfo=$start
        try {
            if(!$process.Start()){throw 'Could not start PH scenery audio check.'}
            Write-Output "PH scenery audio $Mode $course process $($process.Id): $run"
            $stdout=$process.StandardOutput.ReadToEndAsync(); $stderr=$process.StandardError.ReadToEndAsync()
            if(!$process.WaitForExit($TimeoutSeconds*1000)){
                $process.Kill($true); $process.WaitForExit()
                throw "PH scenery audio check timed out: $run"
            }
            $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
            $errors=$stderr.GetAwaiter().GetResult()
            $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
            [ordered]@{pid=$process.Id; exited=$process.HasExited; exit_code=$process.ExitCode} |
                ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
            if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH scenery audio result: $run"}
            $result=Get-Content -LiteralPath "$run/result.json" -Raw | ConvertFrom-Json -AsHashtable
            Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
            if(!$result.ok -or $result.fixture -ne 'ph-scenery-audio-v1' -or $result.stage -ne $course -or
                $result.count -lt 1 -or $result.count -ne $result.checks.Count -or
                $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){
                throw "PH scenery audio check failed: $run"
            }
            if(($Mode -eq 'headless') -ne ($result.display -eq 'headless')){throw "Wrong display mode: $run"}
            foreach($relative in $inputs){
                if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){
                    throw "Runtime input changed: $relative"
                }
            }
            Write-Output "PASS: $($result.count) focused PH scenery audio $course assertions."
        } finally {$process.Dispose()}
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
