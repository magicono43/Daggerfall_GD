param(
    [ValidateSet('headless','rendered')][string]$Mode='rendered',
    [ValidateSet('smoke','markers','controls','reopen','modes','styles','child-reopen','cave','live-door','room','panel','exploration','bookshelf','writer','reader','mod','mod-preview','invalid','invalid-assets','incompatible','preview')][string]$Stage='preview',
    [switch]$Interactive,
    [switch]$CapturePerformance,
    [switch]$ThroughCave,
    [string]$RunRoot='',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# Direct ordinary PH entry, selectable automap boundary checks. No export/copy.
$ErrorActionPreference='Stop'
if($ThroughCave -and $Stage -ne 'exploration'){throw 'ThroughCave selects the first exploration boundary.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
if($RunRoot){$run=[IO.Path]::GetFullPath($RunRoot)}else{$run=Join-Path $project ('tests/.runs/ph-automap-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))}
if(!$run.StartsWith((Join-Path $project 'tests/.runs/') ,[StringComparison]::OrdinalIgnoreCase)){throw 'Run root must be beneath this project tests/.runs.'}
New-Item -ItemType Directory -Force -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png')})+@(Get-Item "$project/tests/ph_automap_cases.gd","$project/tests/automap_owner_cases.gd","$project/tests/automap_ph_route.gd","$project/tests/automap_disclosure_cases.gd","$project/tests/ph_hud_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/m2_persistence_cases.gd","$project/tests/ph_lift_cases.gd","$project/tests/ph_border_slopes.gd","$project/tests/ph_movement_cases.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
foreach($entry in Get-ChildItem "$project/tests/automap_*.gd","$project/tests/pointer_focus_cases.gd"){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
if($CapturePerformance -and ($Stage -ne 'cave' -or $Mode -ne 'rendered' -or $Interactive)){throw 'Automap timings require the rendered cave course.'}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/$Stage-source-identity.json"
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/$Mode-$Stage-source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH automap source changed: $($entry.Name)"}
    }
    $stages=if($Stage -eq 'writer' -and !$Interactive){@('writer','reader')}else{@($Stage)}
    foreach($course in $stages){
        $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-automap-v1';stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title / checked PH fixture / focused automap'}}
        if($Stage -eq 'room'){$fixture.inputs.input_sequence='PH fixture border-0 / lower pillar room / V'}
        if($Stage -eq 'panel'){$fixture.inputs.input_sequence='PH survey-1 / bookshelf control / V'}
        $fixture.capture_performance=[bool]$CapturePerformance
        if($ThroughCave){$fixture.through_cave=$true}
        $fixturePath=Join-Path $run ($course+'-fixture.json')
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new(); $process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start dungeon automap review.'}
        Write-Output "PH automap $Mode $course process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync(); $stderr=$process.StandardError.ReadToEndAsync()
        $limit=if($Interactive){86400000}else{$TimeoutSeconds*1000}
        if(!$process.WaitForExit($limit)){$process.Kill($true);$process.WaitForExit();throw "PH automap timed out: $run"}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
        [ordered]@{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;utc=[DateTime]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
        if(!$Interactive){
            if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing automap result: $run"}
            Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
            foreach($suffix in @('result.json','engine.log','stdout.log','stderr.log','process.json','fixture.json')){
                Copy-Item -LiteralPath "$run/$course-$suffix" -Destination "$run/$Mode-$course-$suffix"
            }
            $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
            if(!$result.ok -or $result.fixture -ne 'ph-automap-v1' -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH automap failed: $run"}
            foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
            Write-Output "PASS: $($result.count) focused automap $course assertions. Reports: $run"
        }
        $process.Dispose()
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
