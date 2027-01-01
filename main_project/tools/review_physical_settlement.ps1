param(
    [string]$ClassicSource = 'C:/Games/Daggerfall/arena2',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Check,
    [switch]$Headless,
    [switch]$SmokeTest,
    [switch]$VerboseEngine,
    [switch]$Feedback,
    [switch]$ModSupport,
    [switch]$DefeatSmokeTest,
    [switch]$NativeRoom,
    [switch]$NativeCompletion,
    [switch]$WalkingRoom,
    [switch]$Transient,
    [switch]$ImpactTransient,
    [switch]$ImpactDeath,
    [switch]$PoolsOnly,
    [switch]$FeedbackOnly,
    [switch]$CleaveOnly,
    [switch]$ArmedOnly,
    [ValidateRange(30,600)][int]$TimeoutSeconds = 300
)
# Direct focused entry: does not run verification before opening the review.
$ErrorActionPreference = 'Stop'
# Lifetime qualification is explicit. The original review/feedback/native-room
# courses assert retired histories and are not current acceptance templates.
if (!$Transient -and !$ImpactTransient) {
    throw 'Choose -Transient (optionally -PoolsOnly) or -ImpactTransient (optionally -ImpactDeath). Original review/feedback/native-room courses require rebuilding for current lifetimes; do not restore completed histories to make them pass. Use Load Game with a compatible native save.'
}
if ($Feedback -or $ModSupport -or $NativeRoom -or $NativeCompletion -or $WalkingRoom -or $SmokeTest -or $DefeatSmokeTest) { throw 'Historical course switches cannot be combined with current lifetime qualification.' }
if ($Transient -and $ImpactTransient) { throw 'Select one focused owner course.' }
if ($PoolsOnly -and !$Transient) { throw '-PoolsOnly requires -Transient.' }
if ($ArmedOnly -and (!$Transient -or $PoolsOnly -or $CleaveOnly -or $FeedbackOnly)) { throw '-ArmedOnly requires -Transient alone.' }
if ($CleaveOnly -and (!$Transient -or $PoolsOnly -or $FeedbackOnly)) { throw '-CleaveOnly requires -Transient alone.' }
if ($FeedbackOnly -and (!$Transient -or $PoolsOnly)) { throw '-FeedbackOnly requires -Transient without -PoolsOnly.' }
if ($ImpactDeath -and !$ImpactTransient) { throw '-ImpactDeath requires -ImpactTransient.' }
$Check = $true
. "$PSScriptRoot/run_artifacts.ps1"
if($DefeatSmokeTest){$SmokeTest=$true}
if($ModSupport){$Check=$true;$Feedback=$true}
if($NativeCompletion){$NativeRoom=$true}
if($NativeRoom){$Check=$true}
function Get-CombatReviewIdentity {
    $repository=[IO.Path]::GetFullPath("$PSScriptRoot/../..")
    $paths=@(& git -C $repository diff --name-only -- main_project)+@(& git -C $repository ls-files --others --exclude-standard -- main_project)
    $hashes=[ordered]@{}
    foreach($relative in @($paths | Where-Object { [IO.Path]::GetExtension($_) -in @('.gd','.json','.ps1','.uid') } | Sort-Object -Unique)) {
        $absolute=Join-Path $repository $relative
        if(Test-Path -LiteralPath $absolute -PathType Leaf){$hashes[$relative]=(Get-FileHash -LiteralPath $absolute -Algorithm SHA256).Hash}
    }
    return @{head=(& git -C $repository rev-parse HEAD);inputs=$hashes}
}
$project = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$run = Join-Path $project ('tests/.runs/physical-review-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $run | Out-Null
$identity=Get-CombatReviewIdentity
$identity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity.json')
$fixture = [ordered]@{sandbox=$run.Replace('\','/');mode=$(if ($Feedback) {'combat-feedback'} else {'physical-settlement'});fixture=$(if ($Feedback) {'combat-feedback-v1'} else {'physical-settlement-v1'});inputs=@{seed=$null;clock=$null;input_sequence=''};classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');unreadable_root='';interactive_review=(!$Check);review_smoke=[bool]$SmokeTest}
$fixturePath = Join-Path $run 'fixture.json'
if($Transient){$fixture.fixture='combat-transient-v1';$fixture.interactive_review=$false}
$fixture.transient_pools=[bool]$PoolsOnly
$fixture.combat_feedback_only=[bool]$FeedbackOnly
$fixture.cleave_only=[bool]$CleaveOnly
$fixture.armed_only=[bool]$ArmedOnly
if($ImpactTransient){$fixture.mode='ground-review';$fixture.fixture='impact-transient-v1';$fixture.interactive_review=$false;$fixture.prevent_crush=(!$ImpactDeath)}
if($ModSupport){$fixture.fixture='combat-mod-support-v1'}
if($NativeRoom){$fixture.mode='physical-settlement';$fixture.fixture='native-room-v1'}
if($NativeCompletion){$fixture.fixture='native-completion-v1'}
if($WalkingRoom){
    $fixture.fixture='room-review-v1'
    $fixture.classic_pins=(Get-Content -LiteralPath "$PSScriptRoot/../tests/room_review_resources.json" -Raw|ConvertFrom-Json).sources
}
$fixture.review_defeat=[bool]$DefeatSmokeTest
$fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
$executable = $Godot
if ($Godot.EndsWith('_console.exe')) {
    $paired = $Godot.Substring(0,$Godot.Length-'_console.exe'.Length)+'.exe'
    if (Test-Path -LiteralPath $paired) { $executable = $paired }
}
$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = $executable
$start.UseShellExecute = $false
$start.CreateNoWindow = [bool]$Headless
$start.WindowStyle = if ($Headless) { [Diagnostics.ProcessWindowStyle]::Hidden } else { [Diagnostics.ProcessWindowStyle]::Normal }
$start.RedirectStandardOutput = $true; $start.RedirectStandardError = $true
foreach ($argument in @('--path',$project,'--max-fps','60')) { $start.ArgumentList.Add($argument) }
if($WalkingRoom){$start.ArgumentList.Add('--log-file');$start.ArgumentList.Add((Join-Path $run 'engine.log'))}
if ($Headless) { $start.ArgumentList.Add('--headless') }
if ($VerboseEngine) { $start.ArgumentList.Add('--verbose') }
if ($Check -or $SmokeTest) { $start.ArgumentList.Add('--quit-after'); $start.ArgumentList.Add('18000') }
$start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA'] = Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA'] = Join-Path $run 'local'
$process = [Diagnostics.Process]::new(); $process.StartInfo = $start
$nativeGuards=@();$nativeSources=[ordered]@{}
if($NativeRoom){
    . "$PSScriptRoot/actor_fixture.ps1"
    . "$PSScriptRoot/item_construction_fixture.ps1"
    $nativeNames=@(Get-ActorSourceNames)+@(Get-ItemConstructionSourceNames)+@('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','TEXT.RSC','TEXTURE.002')
    foreach($nativeName in ($nativeNames|Sort-Object -Unique)){
        $nativePath=Join-Path $ClassicSource $nativeName
        $nativeGuards+=,[IO.File]::Open($nativePath,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        $nativeSources[$nativeName]=(Get-FileHash -LiteralPath $nativePath).Hash
    }
    $nativeSources|ConvertTo-Json|Set-Content -LiteralPath "$run/classic-before.json"
}
if (!$process.Start()) { throw 'Could not start physical encounter review.' }
Write-Output "Physical encounter: $run"
$stdout = $process.StandardOutput.ReadToEndAsync(); $stderr = $process.StandardError.ReadToEndAsync()
if ($Check -or $SmokeTest) {
    if (!$process.WaitForExit($TimeoutSeconds*1000)) { $process.Kill($true); $process.WaitForExit(); throw "Physical encounter timed out: $run" }
} else { $process.WaitForExit() }
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$stderrText = $stderr.GetAwaiter().GetResult()
$stderrText | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
if($NativeRoom){
    foreach($nativeName in $nativeSources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $nativeName)).Hash -cne $nativeSources[$nativeName]){throw 'Native room classic input changed'}}
    foreach($nativeGuard in $nativeGuards){$nativeGuard.Dispose()}
    $nativeSources|ConvertTo-Json|Set-Content -LiteralPath "$run/classic-after.json"
}
$afterIdentity=Get-CombatReviewIdentity
$afterIdentity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity-after.json')
if(($identity | ConvertTo-Json -Depth 8 -Compress) -cne ($afterIdentity | ConvertTo-Json -Depth 8 -Compress)){throw "Review source changed while running: $run"}
if ($process.ExitCode -ne 0) { throw "Physical encounter exited $($process.ExitCode): $run" }
$checkedErrors=$stderrText
if($NativeCompletion){
    $expectedObserverErrors=[regex]::Matches($stderrText,'(?m)^ERROR: Injected optional observer failure\r?$').Count
    $expectedObserverFrames=[regex]::Matches($stderrText,'(?m)^\s+\[0\] failing_observer \(res://tests/native_completion_cases.gd:\d+\)\r?$').Count
    if($expectedObserverErrors -ne 5 -or $expectedObserverFrames -ne 5){throw "Incomplete controlled observer-failure evidence: $run"}
    $checkedErrors=$checkedErrors.Replace('ERROR: Injected optional observer failure','EXPECTED: Injected optional observer failure')
}
if ($checkedErrors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)') { throw "Physical encounter reported an engine error: $run" }
$resultPath = Join-Path $run 'result.json'
if (Test-Path -LiteralPath $resultPath) {
    $result = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json
    if($ArmedOnly -and (!$result.observations.armed_completed -or ($Headless -ne ($result.display -eq 'headless')))){throw "Incomplete armed enemy review: $run"}
    if($CleaveOnly -and (!$result.observations.cleave_completed -or ($Headless -ne ($result.display -eq 'headless')))){throw "Incomplete cleave review: $run"}
    if (!$result.ok) { throw "Physical encounter checks failed: $run" }
    if($NativeCompletion -and $result.observations.optional_observer_failures -ne 5){throw "Observer errors were not independently diagnosed: $run"}
    if($NativeCompletion){
        $inventory=Get-Content -Raw -LiteralPath "$project/tests/native_completion_inventory.json" | ConvertFrom-Json
        $selection=if($Headless){'headless'}else{'rendered'}
        $expected=@($inventory.$selection);$actual=@($result.checks.scenario)
        if($inventory.schema -cne 'native-completion-inventory-v1' -or $result.fixture -cne $inventory.fixture -or $actual.Count -ne $expected.Count -or @($actual|Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Incomplete native completion inventory: $run"}
        if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or ($Headless -and $result.display -cne 'headless') -or (!$Headless -and $result.display -ceq 'headless')){throw "Wrong native completion engine/display: $run"}
    }
    if($NativeRoom -and !$NativeCompletion){
        $inventory=Get-Content -Raw -LiteralPath "$project/tests/native_room_inventory.json" | ConvertFrom-Json
        $selection=if($Headless){'headless'}else{'rendered'}
        $expected=@($inventory.$selection);$actual=@($result.checks.scenario)
        if($inventory.schema -cne 'native-room-inventory-v1' -or $result.fixture -cne $inventory.fixture -or $actual.Count -ne $expected.Count -or @($actual|Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Incomplete native room inventory: $run"}
        if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or ($Headless -and $result.display -cne 'headless') -or (!$Headless -and $result.display -ceq 'headless')){throw "Wrong native room engine/display: $run"}
    }
    if($Feedback -and $Check -and (Test-Path -LiteralPath "$PSScriptRoot/../tests/combat_feedback_inventory.json")) {
        $inventoryName=if($ModSupport){'combat_mod_support_inventory.json'}else{'combat_feedback_inventory.json'}
        $inventory=Get-Content -Raw -LiteralPath "$PSScriptRoot/../tests/$inventoryName" | ConvertFrom-Json
        $selection=if($Headless){'headless'}else{'rendered'}
        $expected=@($inventory.$selection); $actual=@($result.checks.scenario)
        $expectedFixture=if($ModSupport){'combat-mod-support-v1'}else{'combat-feedback-v1'}
        $expectedSchema=if($ModSupport){'combat-mod-support-inventory-v1'}else{'combat-feedback-inventory-v1'}
        if($result.fixture -cne $expectedFixture -or $inventory.schema -cne $expectedSchema -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count -ne 0){throw "Incomplete combat feedback inventory: $run"}
    }
    Write-Output "PASS $($result.count) focused assertions. No comprehensive check or export was run."
} elseif ($Check -or $SmokeTest) { throw "Physical encounter produced no terminal result: $run" }
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process
