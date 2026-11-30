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
    [ValidateRange(30,600)][int]$TimeoutSeconds = 300
)
# Direct focused entry: does not run verification before opening the review.
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/run_artifacts.ps1"
if($DefeatSmokeTest){$SmokeTest=$true}
if($ModSupport){$Check=$true;$Feedback=$true}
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
if($ModSupport){$fixture.fixture='combat-mod-support-v1'}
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
if ($Headless) { $start.ArgumentList.Add('--headless') }
if ($VerboseEngine) { $start.ArgumentList.Add('--verbose') }
if ($Check -or $SmokeTest) { $start.ArgumentList.Add('--quit-after'); $start.ArgumentList.Add('18000') }
$start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
$start.Environment['APPDATA'] = Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA'] = Join-Path $run 'local'
$process = [Diagnostics.Process]::new(); $process.StartInfo = $start
if (!$process.Start()) { throw 'Could not start physical encounter review.' }
Write-Output "Physical encounter: $run"
$stdout = $process.StandardOutput.ReadToEndAsync(); $stderr = $process.StandardError.ReadToEndAsync()
if ($Check -or $SmokeTest) {
    if (!$process.WaitForExit($TimeoutSeconds*1000)) { $process.Kill($true); $process.WaitForExit(); throw "Physical encounter timed out: $run" }
} else { $process.WaitForExit() }
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$stderrText = $stderr.GetAwaiter().GetResult()
$stderrText | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
$afterIdentity=Get-CombatReviewIdentity
$afterIdentity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity-after.json')
if(($identity | ConvertTo-Json -Depth 8 -Compress) -cne ($afterIdentity | ConvertTo-Json -Depth 8 -Compress)){throw "Review source changed while running: $run"}
if ($process.ExitCode -ne 0) { throw "Physical encounter exited $($process.ExitCode): $run" }
if ($stderrText -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)') { throw "Physical encounter reported an engine error: $run" }
$resultPath = Join-Path $run 'result.json'
if (Test-Path -LiteralPath $resultPath) {
    $result = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json
    if (!$result.ok) { throw "Physical encounter checks failed: $run" }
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
