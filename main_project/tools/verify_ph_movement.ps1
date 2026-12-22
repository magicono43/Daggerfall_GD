param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('movement')][string]$Focus='movement',
    [ValidateSet('all','cave','bookcase','walls','falls','replay','contact','kernel','border-slopes','border-copies','border-unlisted')][string]$Route='all',
    [string]$ReplayFrom='',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [ValidateRange(0,600)][int]$PlaySeconds=0
)
# Focused ordinary PH movement writer and independent cold reader. No copy/export.
$ErrorActionPreference='Stop'
if($PlaySeconds -gt 0){
    if($Mode -ne 'rendered' -or $Route -ne 'border-slopes'){throw 'Use -PlaySeconds with -Mode rendered -Route border-slopes.'}
    $TimeoutSeconds+=$PlaySeconds
}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-'+$Focus+'-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$replayIdentity=@{}
$replayAxis=@(0,0,1)
$sideRamp=$false
if($Route -eq 'replay'){
    $checksRoot=[IO.Path]::GetFullPath("$project/tests/.checks")
    $prior=[IO.Path]::GetFullPath($ReplayFrom)
    if(!$prior.StartsWith($checksRoot+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($prior) -notmatch '^ph-movement-(headless|rendered)-[a-f0-9]{32}$'){throw 'Replay requires an exact task-owned PH movement check root.'}
    $report=Get-Content -Raw -LiteralPath "$prior/movement-review-result.json" | ConvertFrom-Json -AsHashtable
    $published=$report.observations['save-Movement fatal ledge']
    if(!$published){
        $published=$report.observations['save-Movement side-ramp contact']
        if(!$report.ok -or $report.stage -ne 'movement-review' -or $report.fixture -ne 'ph-movement-v1' -or !$published.committed -or !$published.ok){
            throw 'Replay requires a successful side-ramp writer and committed native input.'
        }
        $contact=Get-Content -Raw -LiteralPath "$prior/contact-native.json" | ConvertFrom-Json -AsHashtable
        if($contact.source -ne 'placement-00001/record-00335' -or ($contact.axis -join ',') -ne '0,0,1'){throw 'Unexpected source contact or axis.'}
        foreach($key in 'character','slot','generation'){
            if(!$contact.identity[$key] -or $contact.identity[$key] -cne $published.identity[$key]){throw 'Contact identity mismatch.'}
        }
        $sideRamp=$true
    }
    $replayIdentity=$published.identity
    if(!$replayIdentity -or !(Test-Path -LiteralPath "$prior/user")){throw 'Replay requires a published native ledge input.'}
    if(@(Get-ChildItem -LiteralPath "$prior/user" -Force -Recurse | Where-Object {$_.Attributes -band [IO.FileAttributes]::ReparsePoint}).Count){throw 'Replay input contains a reparse point.'}
    Copy-Item -LiteralPath "$prior/user" -Destination "$run/user" -Recurse
    @{source=$prior;report_sha256=(Get-FileHash -LiteralPath "$prior/movement-review-result.json").Hash;files=@(Get-ChildItem -LiteralPath "$run/user" -File -Recurse | ForEach-Object {@{path=$_.FullName.Substring($run.Length+1);sha256=(Get-FileHash -LiteralPath $_.FullName).Hash}})} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$run/replay-input-identity.json"
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/ph_geometry_cases.gd','tests/ph_movement_cases.gd','tests/ph_lift_physics_cases.gd','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/dungeon_opening_geometry_observation.json','tools/verify_ph_movement.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
$extra += 'tests/ph_border_slopes.gd'
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH movement source changed: $($entry.Name)"}
    }
    $fixtureId='ph-movement-v1'
    $stages=@('movement-review')
    if($Route -in @('all','contact')){$stages+=,'movement-contact-reader'}
    foreach($stage in $stages){
        $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture=$fixtureId;stage=$stage;movement_focus=$Route;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='ordinary title; checked PH fixture; full capsule; stock WALK/Activate; selected source stair routes'}}
        if($Route -like 'border-*'){$fixture.inputs.input_sequence="Checked local arrival, stock Walk on PH $Route"}
        if($PlaySeconds -gt 0){
            $fixture.play_seconds=$PlaySeconds
            $fixture.inputs.input_sequence='Manual review at the south ramp. Only arrival is automated.'
        }
        if($Route -eq 'replay'){$fixture.replay_identity=$replayIdentity;$fixture.replay_axis=$replayAxis;$fixture.side_ramp=$sideRamp}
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
    if($PlaySeconds -gt 0){Write-Output "PASS: checked arrival only. Manual play is unscored. Reports: $run"}
    else{Write-Output "PASS: focused PH $Focus source-route course. Reports: $run"}
} finally {foreach($guard in $guards){$guard.Dispose()}}

