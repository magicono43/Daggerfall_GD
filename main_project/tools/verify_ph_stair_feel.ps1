param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('stairs','seams','surfaces','jumps','probes','descent','descent-probe','descent-save','descent-mod','descent-loose')][string]$Route='stairs',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
# Focused continuous PH stair/atlas courses. No copy/export.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-feel-'+$Route+'-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/ph_stair_descent.gd','tests/ph_border_slopes.gd','tests/mod_cases.gd','tests/text_cases.gd','tests/ph_geometry_cases.gd','tests/ph_movement_cases.gd','tests/ph_stair_feel_cases.gd','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/dungeon_opening_geometry_observation.json','tools/verify_ph_stair_feel.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.gdshader')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    $syntax=@(& $Godot --headless --path $project --check-only --script res://tests/ph_stair_feel_cases.gd --log-file "$run/syntax-engine.log" 2>&1) -join "`n"
    $syntax | Set-Content -LiteralPath "$run/syntax-output.log"
    if($LASTEXITCODE -ne 0 -or $syntax -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Stair-feel syntax check failed: $run"}
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH movement source changed: $($entry.Name)"}
    }
    $fixtureId='ph-stair-feel-v1'
    $stages=@('movement-review')
    if($Route -in @('descent-save','descent-mod','descent-loose')){$stages+=,'movement-contact-reader'}
    foreach($stage in $stages){
        $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture=$fixtureId;stage=$stage;movement_focus=$Route;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title; checked PH fixture; full capsule; viewport W/left Shift/S; selected source stair routes'}}
        $fixturePath=Join-Path $run ($stage+'-fixture.json')
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){
            $start.ArgumentList.Add('--headless')
            $start.ArgumentList.Add('--fixed-fps');$start.ArgumentList.Add('60')
        }
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start PH movement check.'}
        Write-Output "PH movement $Mode $stage process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "PH movement $stage timed out: $run"}
        @{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;finished_utc=[DateTimeOffset]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$stage-exit.json"
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH movement result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$stage-result.json"
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $minimum=4
        if(!$result.ok -or $result.stage -ne $stage -or $result.fixture -ne $fixtureId -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH movement $stage failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        $process.Dispose()
    }
    Write-Output "PASS: focused PH $Route source-route course. Reports: $run"
} finally {foreach($guard in $guards){$guard.Dispose()}}


