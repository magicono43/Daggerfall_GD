param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Headless,
    [switch]$Samples,
    [switch]$Special,
    [switch]$Clothing,
    [switch]$Armor,
    [switch]$Weapons,
    [switch]$Check,
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
$selectors=@(@($Samples,$Special,$Clothing,$Armor,$Weapons) | Where-Object {$_})
if($selectors.Count -gt 1){throw 'Select one loot check.'}
$focused=$selectors.Count -eq 1
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/loot-assignment-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$repository=[IO.Path]::GetFullPath("$project/..")
function Get-LootIdentity {
    $paths=@(& git -c core.safecrlf=false -C $repository diff --name-only -- main_project tools)+@(& git -C $repository ls-files --others --exclude-standard -- main_project tools)
    $hashes=[ordered]@{}
    foreach($path in @($paths | Where-Object { [IO.Path]::GetExtension($_) -in @('.gd','.json','.ps1','.py') } | Sort-Object -Unique)) {
        if($focused -and $path -match '^main_project/(tests|tools)/' -and $path -notmatch '(ph_loot_samples|special_loot_recovery|ph_crossing_mods|special_loot_expectations|ph_population_setting_cases|m2_persistence_cases|m2_entry_cases|text_cases|mod_cases|controlled_session_provider|loot_assignment_cases|review_loot_assignment)\.') {continue}
        $absolute=Join-Path $repository $path
        if(Test-Path -LiteralPath $absolute -PathType Leaf){$hashes[$path]=(Get-FileHash -LiteralPath $absolute -Algorithm SHA256).Hash}
    }
    if($Weapons){$hashes['main_project/tests/weapon_material_observation.json']=(Get-FileHash -LiteralPath "$project/tests/weapon_material_observation.json" -Algorithm SHA256).Hash}
    return @{head=(& git -C $repository rev-parse HEAD);inputs=$hashes}
}
$identity=Get-LootIdentity
$identity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity.json')
$fixture=@{sandbox=$run.Replace('\','/');mode='loot-assignment';fixture='loot-assignment-v1';inputs=@{seed='32 zero bytes';clock=0;input_sequence='maintained owner requests'};classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');unreadable_root='';interactive_review=(!$Check -and !$Headless)}
if($focused){
    $selector=if($Samples){'samples'}elseif($Special){'special'}elseif($Armor){'armor'}elseif($Weapons){'weapons'}else{'clothing'}
    $fixture.stage="ph-$selector"
    $fixture.interactive_review=$false
    $fixture.inputs.input_sequence=if($Samples){'checked PH fixture, alternate population and controlled isolated loot diagnostics'}elseif($Special){"Assigned special items, late rejection and recovery"}else{"Controlled $selector constructors and stock inventory icons"}
}
$fixturePath=Join-Path $run 'fixture.json'
$fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=$Godot
$start.UseShellExecute=$false
$start.CreateNoWindow=$true
$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$start.RedirectStandardOutput=$true
$start.RedirectStandardError=$true
foreach($argument in @('--path',$project,'--max-fps','60')){$start.ArgumentList.Add($argument)}
if($Headless){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--');$start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA']=Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
$process=[Diagnostics.Process]::new();$process.StartInfo=$start
if(!$process.Start()){throw 'Could not start assigned-loot review.'}
Write-Output "Loot assignment: $run"
$stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
if($Check -or $Headless -or $focused){
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Loot check timed out: $run"}
}else{$process.WaitForExit()}
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$errors=$stderr.GetAwaiter().GetResult()
$errors | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
$after=Get-LootIdentity
$after | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity-after.json')
if(($identity | ConvertTo-Json -Depth 8 -Compress) -cne ($after | ConvertTo-Json -Depth 8 -Compress)){throw "Source changed during check: $run"}
if($process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Engine failure: $run"}
$result=Get-Content -Raw -LiteralPath (Join-Path $run 'result.json') | ConvertFrom-Json
if($focused){
    if(!$result.ok -or $result.stage -ne $fixture.stage -or !$result.observations.samples_complete){throw "Incomplete loot samples: $run"}
    Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
    Write-Output "PASS $($result.count) focused sample assertions; $run"
    return
}
if(!$result.ok -or $result.count -lt 40){throw "Incomplete or failed loot check: $run"}
$inventory=Get-Content -Raw -LiteralPath "$PSScriptRoot/../tests/loot_assignment_inventory.json" | ConvertFrom-Json
$selection=if($Headless){'headless'}else{'rendered'}
$expected=@($inventory.$selection);$actual=@($result.checks.scenario)
if($inventory.schema -cne 'loot-assignment-inventory-v1' -or $result.fixture -cne $inventory.fixture -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Scenario inventory mismatch: $run"}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
Write-Output "PASS $($result.count) focused assertions; $run"
