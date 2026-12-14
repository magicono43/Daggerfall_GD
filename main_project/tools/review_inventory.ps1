param(
    [string]$ClassicSource = 'C:/Games/Daggerfall/arena2',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$SmokeTest,
    [switch]$ConditionReview
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'Run with installed PowerShell 7.' }
. "$PSScriptRoot/assertion_values.ps1"
. "$PSScriptRoot/run_artifacts.ps1"
$source = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$run = [IO.Path]::GetFullPath("$source/tests/.runs/verification-rendered-$([Guid]::NewGuid().ToString('N'))")
$project = "$run/project"
$case = "$project/tests/.runs/review"
function Copy-InventoryReview([string]$From,[string]$To) {
    New-Item -ItemType Directory -Force $To | Out-Null
    foreach ($entry in Get-ChildItem -LiteralPath $From) {
        if ($entry.Name -in @('.godot','.runs','.checks','tools','.zig-cache','zig-out','.toolchain')) { continue }
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Review refuses reparse input: $($entry.FullName)" }
        if ($entry.PSIsContainer) { Copy-InventoryReview $entry.FullName "$To/$($entry.Name)" }
        elseif ($entry.Extension -notin @('.pdb','.lib')) { Copy-Item -LiteralPath $entry.FullName -Destination "$To/$($entry.Name)" }
    }
}
Write-Output "Inventory review root: $run"
Copy-InventoryReview $source $project
New-Item -ItemType Directory -Force $case | Out-Null
$fixture = @{sandbox=$case.Replace('\','/');mode='item-equipment';fixture='inventory-review-v1';inputs=@{};classic_source=$ClassicSource;inventory_review=$true;popup_preview=$true;review_smoke=[bool]$SmokeTest;condition_review=[bool]$ConditionReview}
$fixture | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$case/fixture.json"
$report = @{schema='inventory-review-preparation-v1';root=$run;runtime_project=$project;suite='item-equipment';mode='rendered';fixture='inventory-review-v1';status='incomplete';scenarios=@(@{root=$case});build=@{source_revision=(& git -C "$source/.." rev-parse HEAD)};qualification='Focused review setup only; no full-suite or human-acceptance claim.'}
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$run/report.json"
@{owner='IMP-018 inventory review';expiry='Until this synchronous review child closes; preserve compact evidence and remove the reproducible build immediately afterward.'} | ConvertTo-Json | Set-Content -LiteralPath "$run/ACTIVE-HUMAN-REVIEW.json"
$engine = $Godot.Replace('_console.exe','.exe')
if (!(Test-Path -LiteralPath $engine)) { $engine = $Godot }
$priorRoaming = $env:APPDATA
$priorLocal = $env:LOCALAPPDATA
$child = $null
try {
    $env:APPDATA = "$run/engine-roaming"
    $env:LOCALAPPDATA = "$run/engine-local"
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $importArgs = @('--headless','--path',$project,'--import','--quit-after','60') | ForEach-Object { '"'+$_.Replace('"','\"')+'"' }
    $child = Start-Process -FilePath $engine -ArgumentList $importArgs -WindowStyle Hidden -PassThru -RedirectStandardOutput "$run/import.stdout.log" -RedirectStandardError "$run/import.stderr.log"
    if (!$child.WaitForExit(60000)) { $child.Kill($true); $child.WaitForExit(); throw 'Owned review import timed out.' }
    $child.WaitForExit()
    if ($child.ExitCode -ne 0 -or !(Test-ScriptDiagnostics @("$run/import.stdout.log","$run/import.stderr.log") '' $null)) { throw 'Review import failed.' }
    $engineArgs = @('--path',$project,'--',"--startup-fixture=$case/fixture.json") | ForEach-Object { '"'+$_.Replace('"','\"')+'"' }
    $launch = @{FilePath=$engine;ArgumentList=$engineArgs;PassThru=$true;RedirectStandardOutput="$case/engine.stdout.log";RedirectStandardError="$case/engine.stderr.log"}
    if ($SmokeTest) { $launch.WindowStyle = 'Hidden' }
    $child = Start-Process @launch
    if ($SmokeTest -and !$child.WaitForExit(120000)) { $child.Kill($true); $child.WaitForExit(); throw 'Owned inventory smoke timed out.' }
    $child.WaitForExit()
    if ($child.ExitCode -ne 0) { throw "Inventory review failed: $case" }
    if ($SmokeTest) {
        $result = Get-Content -LiteralPath "$case/result.json" -Raw | ConvertFrom-Json
        if (!$result.ok -or !$result.review_smoke -or $result.human_pass -or !(Test-ScriptDiagnostics @("$case/engine.stdout.log","$case/engine.stderr.log") '' $result)) { throw 'Inventory review smoke failed.' }
    }
    $report.status = 'passed'
    $report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath "$run/report.json"
    Move-Item -LiteralPath "$run/ACTIVE-HUMAN-REVIEW.json" -Destination "$run/CLOSED-HUMAN-REVIEW.json"
    Complete-ReviewArtifacts -Root $run -OwnedChild $child
    Write-Output "Inventory review closed. Compact evidence: $case"
} finally {
    $env:APPDATA = $priorRoaming
    $env:LOCALAPPDATA = $priorLocal
}
