param(
    [ValidateSet('headless','rendered')][string]$Mode='rendered',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# Opt-in launch timing audit: fresh setup then saved direct-menu startup, no export.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/launch-audit-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png')})+@(Get-Item "$project/tests/launch_audit.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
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
    $stages=@('fresh','saved')
    foreach($course in $stages){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='launch-audit-v1';stage=$course;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title / Explore PH / focused HUD'}}
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--profile-launch'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'
    $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $clock=[Diagnostics.Stopwatch]::StartNew()
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start Launch audit review.'}
    Write-Output "Launch audit $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    $markers=[ordered]@{}
    while(!$process.WaitForExit(50)){
        foreach($phase in @('menu','ph')){
            if(!$markers.Contains($phase) -and (Test-Path -LiteralPath "$run/$course-$phase-marker.json")){$markers[$phase]=$clock.Elapsed.TotalMilliseconds}
        }
        if($clock.Elapsed.TotalSeconds -gt $TimeoutSeconds){$process.Kill($true);$process.WaitForExit();throw "Launch audit timed out: $run"}
    }
    foreach($phase in @('menu','ph')){if(!$markers.Contains($phase) -and (Test-Path -LiteralPath "$run/$course-$phase-marker.json")){$markers[$phase]=$clock.Elapsed.TotalMilliseconds}}
    @{process_to_marker_ms=$markers;process_exit_ms=$clock.Elapsed.TotalMilliseconds;poll_resolution_ms=50} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/$course-wall.json"
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    if($true){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing Launch audit result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if(!$result.ok -or $result.fixture -ne 'launch-audit-v1' -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Launch audit failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) launch-route $course assertions. Reports: $run"
    }
    $process.Dispose()
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
