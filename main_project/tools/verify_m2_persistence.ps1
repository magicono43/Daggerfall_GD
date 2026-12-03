param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$ExteriorCompatibility,
    [switch]$BoundaryFailures,
    [switch]$SaveRegression,
    [switch]$EncounterEntry,
    [switch]$Encounter,
    [switch]$EncounterReader,
    [switch]$EncounterDeaths,
    [switch]$Activity,
    [switch]$Consequences,
    [switch]$Stealth,
    [switch]$LocalPresentation,
    [switch]$InvalidLocalAudio,
    [switch]$LocalAudioDefeat,
    [switch]$VerboseEngine,
    [switch]$Custody,
    [switch]$CustodyReader,
    [switch]$EncounterBoundaries,
    [switch]$LegacyWalking,
    [switch]$InvalidEncounterReferences,
    [string]$SourceRun='',
    [int]$TimeoutSeconds=300
)
# Independent writer -> normal exit -> cold reader, same isolated leased root.
throw 'PH-01 replaced the ordinary M2 room/rat composition. Use verify_ph_geometry.ps1 -Mode headless|rendered for current geometry persistence. Historical P1-P5 integration selections are retired; their evidence and generic owner fixtures remain intact.'
$ErrorActionPreference='Stop'
if($ExteriorCompatibility -or $LegacyWalking -or $Encounter -or $EncounterReader -or $EncounterDeaths -or $EncounterBoundaries -or $EncounterEntry){
    throw 'This selection asserts superseded compatibility/history behavior. Use -Activity or -Consequences with fresh saves. Historical courses must be rebuilt when needed; do not restore old receipts, checkpoints or save formats to satisfy them.'
}
if(@($Activity,$Consequences,$Stealth,$Custody,$CustodyReader,$LocalPresentation,$InvalidLocalAudio,$LocalAudioDefeat).Where({$_}).Count -gt 1){throw 'Select one current lifetime scope.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$artifactBase='tests/.checks'
$run=Join-Path $project ($artifactBase+'/m2-persistence-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
if($CustodyReader){
    $sourceRoot=[IO.Path]::GetFullPath($SourceRun)
    $allowedRoot=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$sourceRoot.StartsWith($allowedRoot,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath "$sourceRoot/custody-expected.json")){throw 'An actual P4 writer root inside .checks is required.'}
    Copy-Item -LiteralPath "$sourceRoot/user" -Destination "$run/user" -Recurse
    Copy-Item -LiteralPath "$sourceRoot/custody-expected.json" -Destination "$run/custody-expected.json"
    @{source=$sourceRoot;expected_sha256=(Get-FileHash -LiteralPath "$sourceRoot/custody-expected.json").Hash;purpose='Diagnostic cold reader of actual P4 generations; no payload edits; source freshness must be recorded separately'} | ConvertTo-Json | Set-Content -LiteralPath "$run/input-source.json"
}
if($EncounterReader -or $LegacyWalking){
    $sourceRoot=[IO.Path]::GetFullPath($SourceRun)
    $allowedRoot=[IO.Path]::GetFullPath((Join-Path $project 'tests/.runs'))+[IO.Path]::DirectorySeparatorChar
    $expectedFile=if($LegacyWalking){'legacy-expected.json'}else{'p3-expected.json'}
    if(!$sourceRoot.StartsWith($allowedRoot,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath "$sourceRoot/$expectedFile")){throw 'A known task-owned actual writer root is required.'}
    Copy-Item -LiteralPath "$sourceRoot/user" -Destination "$run/user" -Recurse
    Copy-Item -LiteralPath "$sourceRoot/$expectedFile" -Destination "$run/$expectedFile"
    if($LegacyWalking){Copy-Item -LiteralPath "$sourceRoot/input-source.json" -Destination "$run/legacy-input-source.json"}
    @{source=$sourceRoot;expected_sha256=(Get-FileHash -LiteralPath "$sourceRoot/$expectedFile").Hash;purpose='Cold reader of an actual earlier play-produced generation; no native payload edits'} | ConvertTo-Json | Set-Content -LiteralPath "$run/input-source.json"
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @(Get-ChildItem "$project/tests" -File -Filter '*.gd') + @(Get-Item "$project/tools/verify_m2_persistence.ps1"))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
foreach($relative in @('project.godot','scenes/startup.tscn','native/storage/storage.gdextension','native/media/media.gdextension','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll','native/media/bin/media-runtime.sha256','content/media/native/clicks.wav.bytes')){
    $identity.files[$relative]=(Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/m2_resources.json" | ConvertFrom-Json
$guards=@()
try {
    $soundSource=Join-Path $ClassicSource 'DAGGER.SND'
    $guards+=,[IO.File]::Open($soundSource,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    @{file='DAGGER.SND';sha256=(Get-FileHash -LiteralPath $soundSource).Hash} | ConvertTo-Json | Set-Content -LiteralPath "$run/audio-source-identity.json"
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "M2 source changed: $($entry.Name)"}
    }
    $stages=if($InvalidEncounterReferences){@('encounter-invalid-slot','encounter-invalid-archetype','encounter-invalid-policy')}elseif($LegacyWalking){@('encounter-legacy')}elseif($EncounterBoundaries){@('encounter-boundaries')}elseif($EncounterDeaths){@('encounter-deaths')}elseif($EncounterReader){@('encounter-reader')}elseif($EncounterEntry){@('encounter-entry')}elseif($Encounter){@('encounter-writer','encounter-reader')}elseif($SaveRegression){@('save-regression','save-regression-reader')}elseif($ExteriorCompatibility){@('exterior')}elseif($BoundaryFailures){@('boundaries')}else{@('writer','reader')}
    if($Activity){$stages=@('activity-writer','activity-reader')}
    if($Consequences){$stages=@('consequences-writer','consequences-reader')}
    if($Stealth){$stages=@('stealth-writer','stealth-reader')}
    if($Custody){$stages=@('custody-writer','custody-reader')}
    if($LocalPresentation){$stages=@('presentation-writer','presentation-reader')}
    if($InvalidLocalAudio){$stages=@('audio-invalid-routing','audio-invalid-resource','audio-invalid-reference')}
    if($LocalAudioDefeat){$stages=@('audio-defeat')}
    if($CustodyReader){$stages=@('custody-reader')}
    foreach($stage in $stages){
        $stageSandbox=if($stage.StartsWith('audio-invalid-')){Join-Path $run $stage}else{$run}
        if($stageSandbox -ne $run){New-Item -ItemType Directory -Path $stageSandbox | Out-Null}
        if($stage -eq 'encounter-reader'){
            New-Item -ItemType Directory -Path "$run/user/Overrides" -Force | Out-Null
            @{domain='av.enemy-visuals';path='catalog';operation='patch';entries=@(@{id='rat';value=@{scale=1.15}})} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$run/user/Overrides/p3-appearance.json"
        }
        if($stage -eq 'reader'){
            # Allowed presentation change is made before cold startup locks DATA.
            $presentation=@{domain='session.scenarios';path='catalog';operation='patch';entries=@(@{id='m2-walking-room';value=@{description='P2 walking persistence presentation override.';lighting=@{ambient=0.6;energy=1.1;range=14}}})}
            $presentation | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$run/user/Overrides/p2-presentation.json"
        }
        $fixture=@{sandbox=$stageSandbox.Replace('\','/');mode='m2-persistence';fixture='m2-persistence-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='stock M2, walking/look, Save, process exit, Load, walking, save again'}}
        $fixturePath=Join-Path $run "$stage-fixture.json"
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        if($VerboseEngine){$start.ArgumentList.Add('--verbose')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $stageSandbox 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $stageSandbox 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw "Could not start M2 $stage check."}
        Write-Output "M2 $Mode $stage process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "M2 $stage timed out: $run"}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        if($stageSandbox -ne $run -and (Test-Path -LiteralPath "$stageSandbox/$stage-result.json")){Copy-Item -LiteralPath "$stageSandbox/$stage-result.json" -Destination "$run/$stage-result.json"}
        if(!(Test-Path -LiteralPath "$run/$stage-result.json")){throw "Missing M2 $stage result: $run"}
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $minimumCount=if($stage.StartsWith('encounter-invalid-') -or $stage.StartsWith('audio-invalid-')){2}else{15}
        if(!$result.ok -or $process.ExitCode -ne 0 -or $result.count -lt $minimumCount -or $result.fixture -ne 'm2-persistence-v1' -or $result.stage -ne $stage -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "M2 $stage failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        $process.Dispose()
    }
    Write-Output "PASS: selected M2 persistence scope ($($stages -join ', ')). Reports: $run"
} finally {foreach($guard in $guards){$guard.Dispose()}}
