param(
    [ValidateSet('headless','rendered')][string]$Mode='rendered',
    [ValidateSet('baseline','review','check','reader','mod','invalid','subjects','locks-feedback','locks-modes','locks-bash','locks-prepared','locks-open','locks-mod','locks-invalid','locks-physical','locks-edges','interaction','updates','settled','burst','boundaries','details','dfu','framerate','framerate-reader','concealment-smoke','concealment-performance','concealment-shadow','concealment-stationary','imp-smoke','imp-route','imp-combat','imp-gpu')][string]$Stage='review',
    [switch]$Interactive,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [ValidateRange(0,1000)][int]$MaxFps=60,
    [ValidateRange(0,65535)][int]$ProfilePort=0,
    [ValidateSet('functions','visual')][string]$ProfileKind='functions',
    [switch]$DetailedTimings,
    [switch]$AIDetails,
    [string]$SourceRun=''
)
# Direct ordinary PH HUD entry. No copied build, export or unrelated courses.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-hud-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$resume=@{}
if($SourceRun){
    $source=[IO.Path]::GetFullPath($SourceRun)
    if(!$Stage.StartsWith('imp-') -or [IO.Path]::GetDirectoryName($source) -ne [IO.Path]::GetFullPath("$project/tests/.runs") -or !(Test-Path -LiteralPath "$source/imp-checkpoint.json")){throw 'An exact Imp checkpoint run is required.'}
    if(@((Get-Item -LiteralPath $source))+@(Get-ChildItem -LiteralPath $source -Recurse -Force)|Where-Object {$_.Attributes -band [IO.FileAttributes]::ReparsePoint}){throw 'Checkpoint reparse path rejected.'}
    $resume=Get-Content -LiteralPath "$source/imp-checkpoint.json" -Raw|ConvertFrom-Json -AsHashtable
    Copy-Item -LiteralPath "$source/user" -Destination "$run/user" -Recurse
    Copy-Item -LiteralPath "$source/imp-checkpoint.json" -Destination "$run/imp-checkpoint.json"
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.gdshader','.glsl','.json','.png','.csv')})+@(Get-Item "$project/tests/ph_hud_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/ph_lock_cases.gd","$project/tests/ph_interaction_cases.gd","$project/tests/ph_population_opening_cases.gd","$project/tests/ph_population_play_cases.gd","$project/tests/ph_population_cases.gd","$project/tests/m2_custody_cases.gd","$project/tests/controlled_disclosed_effects.gd","$project/tests/ph_concealment_performance.gd","$project/tests/ph_imp_performance_cases.gd","$project/tests/ph_gpu_probe.gd","$project/tests/world_render_probe.gd","$project/tests/world_atlas_reference.gd","$project/tests/fixtures/world_atlas_before_specialization.gd","$project/tests/ph_door_cases.gd","$project/tests/ph_movement_cases.gd","$project/tests/hud_dfu_checks.gd","$project/tests/framerate_counter_cases.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity.classic_sources=[ordered]@{}
foreach($source in 'ICON00I0.IMG','ART_PAL.COL'){
    $identity.classic_sources[$source]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH HUD source changed: $($entry.Name)"}
    }
    $stages=if($Stage -eq 'subjects'){@('subjects','subjects-reader')}elseif($Stage -eq 'locks-feedback'){@('locks-feedback','locks-reader')}elseif($Stage -eq 'framerate' -and !$Interactive){@('framerate','framerate-reader')}elseif($Stage -eq 'check' -and !$Interactive){@('check','reader')}elseif($Stage -eq 'mod' -and !$Interactive){@('mod','invalid')}else{@($Stage)}
    foreach($course in $stages){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-hud-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title / checked PH fixture / focused HUD'}}
    $fixture.profile_functions=($ProfilePort -ne 0 -and $ProfileKind -eq 'functions')
    $fixture.detail_frames=[bool]$DetailedTimings
    $fixture.ai_details=[bool]$AIDetails
    $fixture.resume=$resume
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps',"$MaxFps",'--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    if($ProfilePort){foreach($argument in @('--remote-debug',"tcp://127.0.0.1:$ProfilePort",'--ignore-error-breaks')){$start.ArgumentList.Add($argument)}}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'
    $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start PH HUD review.'}
    Write-Output "PH HUD $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    $limit=if($Interactive){86400000}else{$TimeoutSeconds*1000}
    if(!$process.WaitForExit($limit)){$process.Kill($true);$process.WaitForExit();throw "PH HUD timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    [ordered]@{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;utc=[DateTime]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH HUD result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'ph-hud-v1' -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH HUD failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
        Write-Output "PASS: $($result.count) focused HUD $course assertions. Reports: $run"
    }
    $process.Dispose()
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
