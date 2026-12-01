param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300,
    [switch]$Review,
    [switch]$SmokeTest,
    [ValidateSet('all','management-recovery','text','preflight','reconstruction','native-consumers')][string]$Focus='all',
    [switch]$Development
)
$ErrorActionPreference='Stop'
if($Review -and $Focus -ne 'all') {throw 'Choose review or a focused owner course.'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run="$project/tests/.runs/save-slots-$Mode-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $run | Out-Null
. "$PSScriptRoot/assertion_values.ps1"
. "$PSScriptRoot/actor_fixture.ps1"
. "$PSScriptRoot/item_construction_fixture.ps1"
. "$PSScriptRoot/run_artifacts.ps1"
$guards=[Collections.Generic.List[object]]::new()
$report=[ordered]@{schema='save-slots-report-v1';status='incomplete';mode=$Mode;head=(& git -C $project rev-parse HEAD);source=@{};classic_before=@{};limits='Focused Increment-3 workflow only. Controlled native participants/preflight; simulated UI input; no native reconstruction, physical-device, comprehensive or export qualification.'}
if ($Focus -eq 'preflight') {$report.limits='IMP-023 Increment 1 only: real SAVE/CORE/ITEM/TIME/DATA native preflight; controlled CHAR/MOVE/WORLD/RULE/MOD validators and simulated controls. No reconstruction, physical-device, comprehensive or export qualification.'}
if ($Focus -eq 'reconstruction') {$report.limits='IMP-023 phase orchestration course: real SAVE/CORE/ITEM/TIME/DATA; controlled CHAR/MOVE/WORLD/RULE/MOD, geometry and placement. No full Increment-2, native room, playable entry, physical-device, comprehensive or export qualification.'}
function Source-Hashes {
    $values=[ordered]@{}
    foreach($area in @('scripts','content','tests')) {
        foreach($sourcePath in @(& rg --files "$project/$area" -g '*.gd' -g '*.json' -g '*.csv' -g '*.tscn' -g '!.runs/**') | Sort-Object) {
            $file=Get-Item -LiteralPath $sourcePath
            $values[[IO.Path]::GetRelativePath($project,$file.FullName)]=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
        }
    }
    foreach($file in @('project.godot','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll','tools/verify_save_slots.ps1','tools/review_save_slots.ps1','tools/run_artifacts.ps1','tools/verify.ps1')) {
        if(Test-Path -LiteralPath "$project/$file") {$values[$file]=(Get-FileHash -LiteralPath "$project/$file" -Algorithm SHA256).Hash}
    }
    return $values
}
try {
    $names=@(Get-ActorSourceNames)+@(Get-ItemConstructionSourceNames)+@('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','TEXT.RSC')
    $names+=@((Get-Content "$project/content/layouts/dungeon_context.json" -Raw | ConvertFrom-Json).resource_sources.file)
    $names+=@((Get-Content "$project/tests/location_source_observation.json" -Raw | ConvertFrom-Json).resource_sources.file)
    foreach($name in ($names | Sort-Object -Unique)) {
        $path=Join-Path $ClassicSource $name
        $guards.Add([IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read))
        $report.classic_before[$name]=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    }
    $report.source=Source-Hashes
    $report | ConvertTo-Json -Depth 10 | Set-Content "$run/report.json"
    @{sandbox=$run.Replace('\','/');mode='save-publication';fixture=$(if($Focus -eq 'reconstruction'){'save-reconstruction-v1'}elseif($Focus -eq 'preflight'){'save-preflight-v1'}elseif($Focus -eq 'native-consumers'){'save-slots-native-consumers-v1'}elseif($Focus -eq 'text'){'save-text-v1'}elseif($Review){'save-slots-review-v1'}elseif($Focus -ne 'all'){'save-slots-recovery-v1'}else{'save-slots-v1'});classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{};popup_preview=[bool]$Review;slot_review=[bool]$Review;review_smoke=[bool]$SmokeTest;slot_focus=$Focus} | ConvertTo-Json -Depth 8 | Set-Content "$run/fixture.json"
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot
    if($Mode -eq 'rendered' -and $Godot.EndsWith('_console.exe')) {
        $paired=$Godot.Replace('_console.exe','.exe')
        if(Test-Path -LiteralPath $paired) {$start.FileName=$paired}
    }
    if($Mode -eq 'rendered' -and $Godot.EndsWith('_console.exe')) {
        $pairedGodot=$Godot.Replace('_console.exe','.exe')
        if(Test-Path -LiteralPath $pairedGodot) {$start.FileName=$pairedGodot}
    }
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    if($Review -and !$SmokeTest) {$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Normal}
    $start.RedirectStandardOutput=$true
    $start.RedirectStandardError=$true
    $arguments=@('--path',$project,'--max-fps','60','--',"--startup-fixture=$run/fixture.json")
    if($Mode -eq 'headless') {$arguments=@('--headless')+$arguments}
    foreach($argument in $arguments) {$start.ArgumentList.Add($argument)}
    $start.Environment['APPDATA']="$run/roaming"
    $start.Environment['LOCALAPPDATA']="$run/local"
    $child=[Diagnostics.Process]::new()
    $child.StartInfo=$start
    if(!$child.Start()) {throw 'Could not start owned slot workflow child'}
    $stdout=$child.StandardOutput.ReadToEndAsync()
    $stderr=$child.StandardError.ReadToEndAsync()
    Write-Output "Slot workflow $Mode : $run"
    if($Review -and !$SmokeTest) {$child.WaitForExit()}
    elseif(!$child.WaitForExit($TimeoutSeconds*1000)) {$child.Kill($true);$child.WaitForExit();throw 'Owned slot workflow timed out'}
    $stdout.GetAwaiter().GetResult() | Set-Content "$run/stdout.log"
    $stderr.GetAwaiter().GetResult() | Set-Content "$run/stderr.log"
    if($Review -and !$SmokeTest) {
        if($child.ExitCode -ne 0 -or !(Test-ScriptDiagnostics @("$run/stdout.log","$run/stderr.log") 'save-slots' $null)) {throw "Review failed; see $run"}
        $report.source_after=Source-Hashes
        if($report.source.Count -ne $report.source_after.Count) {throw 'Review source inventory changed'}
        foreach($sourceKey in $report.source.Keys) {if($report.source[$sourceKey] -cne $report.source_after[$sourceKey]) {throw 'Review source changed'}}
        foreach($name in $report.classic_before.Keys) {if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $name) -Algorithm SHA256).Hash -cne $report.classic_before[$name]) {throw 'Review input changed'}}
        $report.status='review_closed'
        Complete-DirectReviewArtifacts -Root $run -OwnedChild $child
        return
    }
    if($child.ExitCode -ne 0 -or !(Test-Path "$run/result.json")) {throw "Slot workflow failed; see $run"}
    $result=Get-Content "$run/result.json" -Raw | ConvertFrom-Json
    if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or ($Mode -eq 'headless' -and $result.display -cne 'headless') -or ($Mode -eq 'rendered' -and $result.display -ceq 'headless')) {throw 'Wrong slot workflow engine or display'}
    $report.result=$result
    $report.source_after=Source-Hashes
    if ($report.source.Count -ne $report.source_after.Count) {throw 'Source inventory changed during slot verification'}
    foreach ($sourceKey in $report.source.Keys) {if ($report.source[$sourceKey] -cne $report.source_after[$sourceKey]) {throw ("Source changed during slot verification: "+$sourceKey)}}
    foreach($name in $report.classic_before.Keys) {if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $name) -Algorithm SHA256).Hash -cne $report.classic_before[$name]) {throw 'Read-only input changed'}}
    if(!$result.ok -or !(Test-ScriptDiagnostics @("$run/stdout.log","$run/stderr.log") 'save-slots' $result)) {throw "Slot assertions/diagnostics failed; see $run"}
    if(!$Development) {
        $inventory=Get-Content "$project/tests/$(if($Focus -eq 'reconstruction'){'save_reconstruction_inventory.json'}elseif($Focus -eq 'preflight'){'save_preflight_inventory.json'}elseif($Focus -eq 'text'){'save_text_inventory.json'}else{'save_slot_inventory.json'})" -Raw | ConvertFrom-Json
        if($Focus -eq 'reconstruction' -and ($inventory.schema -cne 'save-reconstruction-inventory-v1' -or $inventory.fixture -cne 'save-reconstruction-v1')) {throw 'Wrong native reconstruction inventory version'}
        $expected=if($Focus -in @('text','preflight','reconstruction')){@($inventory.$Mode)}elseif($Focus -eq 'native-consumers'){@($inventory.native_consumers.$Mode)}elseif($Review){@($inventory.review)}elseif($Focus -ne 'all'){@($inventory.recovery)}else{@($inventory.$Mode)}
        $actual=@($result.checks.scenario)
        if($expected.Count -ne $actual.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count) {throw 'Incomplete slot workflow inventory'}
    }
    $report.status='pass'
    Write-Output "PASS $($result.count) focused $Mode assertions"
    if(!$Development) {Complete-DirectReviewArtifacts -Root $run -OwnedChild $child}
} finally {
    foreach($guard in $guards) {$guard.Dispose()}
    $report | ConvertTo-Json -Depth 30 | Set-Content "$run/report.json"
}
