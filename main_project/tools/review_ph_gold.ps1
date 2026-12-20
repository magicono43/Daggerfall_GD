param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('entry','writer','reader','mod-writer','rows-reader','preview','native-preview','definitions','kit-focus','loot-polish','equip-stock','equip-mod')][string]$Focus='writer',
    [string]$SourceRun='',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/ph-gold-stock-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
if($Focus -in @('reader','rows-reader','preview','native-preview')){
    $source=[IO.Path]::GetFullPath($SourceRun)
    $base=[IO.Path]::GetFullPath("$project/tests/.runs")+[IO.Path]::DirectorySeparatorChar
    if(!$source.StartsWith($base,[StringComparison]::OrdinalIgnoreCase) -or [IO.Path]::GetFileName($source) -notmatch '^ph-gold-stock-(headless|rendered)-[a-f0-9]{32}$' -or !(Test-Path -LiteralPath "$source/gold-expected.json")){throw 'An inactive exact physical-gold writer root with retained native inputs is required.'}
    if(Test-Path -LiteralPath "$source/user"){Copy-Item -LiteralPath "$source/user" -Destination "$run/user" -Recurse}else{
        $receipt=Get-Content -Raw -LiteralPath "$source/direct-compaction.json" | ConvertFrom-Json
        $archive=Join-Path $source $receipt.archive
        if($receipt.status -ne 'compacted' -or (Get-FileHash -LiteralPath $archive).Hash -cne $receipt.archive_sha256){throw 'Verified native input recovery archive required.'}
        Test-RunSourceArchive $archive $receipt.source
        foreach($entry in $receipt.source){
            $target=[IO.Path]::GetFullPath((Join-Path $run $entry.path))
            if(!$target.StartsWith($run+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)){throw 'Native recovery input escaped its isolated run.'}
        }
        [IO.Compression.ZipFile]::ExtractToDirectory($archive,$run)
    }
    Copy-Item -LiteralPath "$source/gold-expected.json" -Destination "$run/gold-expected.json"
    @{source=$source;expected_sha256=(Get-FileHash -LiteralPath "$source/gold-expected.json").Hash;purpose='Cold reader of the exact earlier writer generations; compare runtime source identities before reusing evidence'}|ConvertTo-Json|Set-Content -LiteralPath "$run/input-source.json"
}
# Restored settings can prepare DATA during startup. Supply changed loose bytes
# before the process starts; the registry deliberately captures loose input once.
if($Focus -eq 'rows-reader'){
    $override=Join-Path $run 'user/Overrides'
    New-Item -ItemType Directory -Path $override -Force | Out-Null
    @{domain='item.capacity-tender';path='profiles';operation='patch';entries=@(@{id='inventory-currency';value=@{mode='stacks'}})} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $override 'stock-rows.json')
}
if($Focus -eq 'native-preview'){
    $override=Join-Path $run 'user/Overrides'
    New-Item -ItemType Directory -Path $override -Force | Out-Null
    @{domain='item.equipment';path='profiles';operation='patch';entries=@(@{id='stock-view';value=@{accent='e0cf80'}})} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $override 'native-view.json')
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$files=@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.csv')})+@(Get-ChildItem "$project/tests" -File -Filter '*.gd')+@(Get-Item -LiteralPath $PSCommandPath)
foreach($entry in $files){$identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash}
$identity | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$run/source-identity.json"
@{coin_texture=(Get-FileHash -LiteralPath (Join-Path $ClassicSource 'TEXTURE.216')).Hash;palette=(Get-FileHash -LiteralPath (Join-Path $ClassicSource 'ART_PAL.COL')).Hash}|ConvertTo-Json|Set-Content -LiteralPath "$run/coin-classic-sources.json"
$stages=@($Focus)
if($Focus -in @('writer','mod-writer')){$stages+= $Focus.Replace('writer','reader')}
foreach($stage in $stages){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-gold-stock-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='controlled fixture';input_sequence='stock currency controls and mixed dropped inventory route'}}
    $fixturePath=Join-Path $run ($stage+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--');$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming';$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start physical gold qualification.'}
    Write-Output "PH gold $Mode $stage process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Gold check timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult();$errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing gold result: $run"}
    Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$stage-result.json"
    $result=Get-Content -Raw -LiteralPath "$run/$stage-result.json" | ConvertFrom-Json
    if(!$result.ok -or $result.fixture -ne 'ph-gold-stock-v1' -or $result.stage -ne $stage -or $result.count -lt 5 -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Gold $stage failed: $run"}
    $required=if($stage -in @('writer','mod-writer')){@('Stock Gold preserves mode and category','Stock first drop binds its live remote pile','Stock one session has one mixed pile','Stock final hidden carried quantity conserved','Stock old Gold prompt cannot mutate restored session')}elseif($stage.EndsWith('reader')){@('G1 cold exact dropped world','G1 cold exact recovered item','Stock optional denomination mode survives cold publication')}elseif($stage -eq 'kit-focus'){@('Kit fresh primary coins','Mouse Enter retains no focus border','Keyboard zero confirmation retains focus border','Native load restores spent purse without regrant','Kit armor outfit also starts with purse','Kit armor equipment retained')}else{@()}
    foreach($scenario in $required){if(!($result.checks | Where-Object {$_.scenario -ceq $scenario -and $_.actual -ceq $_.expected})){throw "Gold route omitted required outcome: $scenario"}}
    foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Gold runtime input changed: $relative"}}
    Write-Output "PASS $($result.count) $Mode $stage assertions."
}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
Write-Output "PASS focused physical gold: $run"
