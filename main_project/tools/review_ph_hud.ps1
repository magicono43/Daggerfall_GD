param(
    [ValidateSet('headless','rendered')][string]$Mode='rendered',
    [ValidateSet('baseline','review','check','reader','mod','invalid','interaction','boundaries','dfu','framerate','framerate-reader','concealment-smoke','concealment-performance','concealment-stationary')][string]$Stage='review',
    [switch]$Interactive,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [ValidateRange(0,1000)][int]$MaxFps=60
)
# Direct ordinary PH HUD entry. No copied build, export or unrelated courses.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-hud-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png')})+@(Get-Item "$project/tests/ph_hud_cases.gd","$project/tests/ph_concealment_performance.gd","$project/tests/hud_dfu_checks.gd","$project/tests/framerate_counter_cases.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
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
    $stages=if($Stage -eq 'framerate' -and !$Interactive){@('framerate','framerate-reader')}elseif($Stage -eq 'check' -and !$Interactive){@('check','reader')}elseif($Stage -eq 'mod' -and !$Interactive){@('mod','invalid')}else{@($Stage)}
    foreach($course in $stages){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-hud-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title / Explore PH / focused HUD'}}
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps',"$MaxFps",'--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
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
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH HUD result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'ph-hud-v1' -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH HUD failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) focused HUD $course assertions. Reports: $run"
    }
    $process.Dispose()
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
