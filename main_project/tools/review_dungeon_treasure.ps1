param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('entry','writer','reader','alchemy','alchemy-writer','alchemy-reader','mod-writer','mod-reader','clothing-writer','clothing-reader','armor-writer','armor-reader','weapon-writer','weapon-reader','katana','katana-installed','katana-mod','outfit','outfit-installed','outfit-loose','outfit-writer','outfit-reader','direct-writer','direct-reader','direct-mod','direct-loose','direct-recovery','direct-refusal-writer','direct-refusal-reader','direct-refusal-mod','direct-refusal-loose','direct-refusal-retry','definitions','pool-definitions','empty','gold-only','pending','bounded','authored','retry','incompatible','native-provider','native-source','optional','blocked')][string]$Focus='writer',
    [string]$SourceRun='',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/dungeon-treasure-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
if($Focus.EndsWith('reader') -or $Focus -in @('incompatible','native-provider','native-source')){
    $source=[IO.Path]::GetFullPath($SourceRun)
    $base=[IO.Path]::GetFullPath("$project/tests/.runs")+[IO.Path]::DirectorySeparatorChar
    if(!$source.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($source) -notmatch '^dungeon-treasure-(headless|rendered)-[a-f0-9]{32}$' -or !(Test-Path -LiteralPath "$source/treasure-expected.json")){throw 'Exact retained treasure writer required.'}
    if(Test-Path -LiteralPath "$source/user"){Copy-Item -LiteralPath "$source/user" -Destination "$run/user" -Recurse}else{
        $receipt=Get-Content -Raw -LiteralPath "$source/direct-compaction.json" | ConvertFrom-Json
        $archive=Join-Path $source $receipt.archive
        if($receipt.status -ne 'compacted' -or (Get-FileHash -LiteralPath $archive).Hash -cne $receipt.archive_sha256){throw 'Verified native input archive required.'}
        Test-RunSourceArchive $archive $receipt.source
        foreach($entry in $receipt.source){if(![IO.Path]::GetFullPath((Join-Path $run $entry.path)).StartsWith($run+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Recovery escaped run.'}}
        [IO.Compression.ZipFile]::ExtractToDirectory($archive,$run)
    }
    Copy-Item -LiteralPath "$source/treasure-expected.json" -Destination "$run/treasure-expected.json"
    @{source=$source;expected_sha256=(Get-FileHash -LiteralPath "$source/treasure-expected.json").Hash}|ConvertTo-Json|Set-Content -LiteralPath "$run/input-source.json"
}
if($Focus -eq 'incompatible'){
    $override=Join-Path $run 'user/Overrides'
    New-Item -ItemType Directory -Path $override -Force|Out-Null
    if(Test-Path -LiteralPath "$source/alchemy-writer-result.json"){
        $entries=(Get-Content -Raw -LiteralPath "$project/content/items/alchemy.json" | ConvertFrom-Json).entries
        $special=($entries | Where-Object id -eq 'potion-4975678').value.special
        $special.potency=2
        $change=@{domain='item.construction';path='profiles';operation='patch';entries=@(@{id='potion-4975678';value=@{special=$special}})}
    }else{
        $table=if(Test-Path -LiteralPath "$run/user/Mods/TreasureReview"){'review-ordinary-table'}else{'ph-ordinary-table'}
        $change=@{domain='item.loot';path='catalog';operation='patch';entries=@(@{id=$table;value=@{gold=@(23,23)}})}
    }
    $change | ConvertTo-Json -Depth 24 | Set-Content -LiteralPath "$override/zz-treasure-incompatible.json"
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$files=@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.csv')})+@(Get-ChildItem "$project/tests" -File -Filter '*.gd')+@(Get-Item -LiteralPath $PSCommandPath)
if($Focus.StartsWith('alchemy')){
    # The selector enters dungeon_treasure_cases.gd directly. Record every
    # script hash for context, but only require the chosen fixture and its
    # transitive helpers/data to remain unchanged. All game inputs stay pinned.
    $fixtureFiles=@{}
    $queue=[Collections.Generic.Queue[string]]::new()
    $queue.Enqueue('dungeon_treasure_cases.gd')
    while($queue.Count){
        $name=$queue.Dequeue()
        if($fixtureFiles.ContainsKey($name)){continue}
        $fixtureFiles[$name]=$true
        $path=Join-Path "$project/tests" $name
        if($name.EndsWith('.gd')){
            $source=Get-Content -LiteralPath $path -Raw
            foreach($link in [regex]::Matches($source,'res://tests/([A-Za-z0-9_-]+\.(?:gd|json))')){
                $queue.Enqueue($link.Groups[1].Value)
            }
        }else{$files+=Get-Item -LiteralPath $path}
    }
    $identity.required_fixture_files=@($fixtureFiles.Keys | Sort-Object)
    $files+=Get-Item -LiteralPath "$project/project.godot","$PSScriptRoot/run_artifacts.ps1"
}
foreach($entry in $files){$identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash}
$identity|ConvertTo-Json -Depth 6|Set-Content -LiteralPath "$run/source-identity.json"
$stages=@($Focus)
if($Focus -eq 'writer' -or $Focus.EndsWith('-writer')){$stages+=$Focus.Replace('writer','reader')}
if($Focus -in @('empty','gold-only','authored','optional')){$stages+='reader'}
foreach($stage in $stages){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='dungeon-treasure-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='controlled fixture';input_sequence='actual source placement and stock Grab/Remove/native continuation'}}
    if($stage.StartsWith('direct-')){$fixture.inputs.input_sequence='Dungeon treasure, Grab, Equip from remote grid, policy, recovery or native continuation'}
    if($stage.StartsWith('alchemy')){$fixture.inputs.input_sequence='Controlled pile additions, Grab, split, drink, interrupted delivery and native continuation'}
    $fixturePath=Join-Path $run ($stage+'-fixture.json');$fixture|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Godot;$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--');$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming';$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start treasure check.'}
    Write-Output "Dungeon treasure $Mode $stage process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Treasure check timed out: $run"}
    $stdout.GetAwaiter().GetResult()|Set-Content -LiteralPath "$run/$stage-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult();$errors|Set-Content -LiteralPath "$run/$stage-stderr.log"
    $process.ExitCode | Set-Content -LiteralPath "$run/$stage-exit.txt"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing treasure result: $run"}
    Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$stage-result.json"
    $result=Get-Content -Raw -LiteralPath "$run/$stage-result.json"|ConvertFrom-Json
    if(!$result.ok -or $result.fixture -ne 'dungeon-treasure-v1' -or $result.stage -ne $stage -or $result.count -lt 3 -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Treasure $stage failed (exit $($process.ExitCode)): $run"}
    if($stage -eq 'entry' -and $Mode -eq 'rendered'){
        $captures=@(Get-ChildItem -LiteralPath $run -Filter 'treasure-preview-record-*.png')
        if($captures.Count -ne 8 -or @($captures|ForEach-Object {(Get-FileHash -LiteralPath $_.FullName).Hash}|Select-Object -Unique).Count -ne 8){throw 'Each pinned source requires its own distinct rendered capture.'}
    }
    foreach($relative in $identity.files.Keys){
        if($Focus.StartsWith('alchemy') -and $relative -match '^tests[\\/]([^\\/]+\.gd)$' -and !$fixtureFiles.ContainsKey($Matches[1])){continue}
        if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}
    }
    Write-Output "PASS $($result.count) $Mode $stage assertions."
}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
Write-Output "PASS focused dungeon treasure: $run"
