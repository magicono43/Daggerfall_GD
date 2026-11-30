param(
    [string]$ClassicSource = 'C:/Games/Daggerfall/arena2',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$SmokeTest
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'Use PowerShell 7.' }
. "$PSScriptRoot/assertion_values.ps1"
. "$PSScriptRoot/run_artifacts.ps1"
$source = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$run = [IO.Path]::GetFullPath("$source/tests/.runs/verification-rendered-$([Guid]::NewGuid().ToString('N'))")
$project = Join-Path $run 'project'
$case = Join-Path $project 'tests/.runs/review'
function Copy-EnemyVisualReview([string]$From,[string]$To) {
    New-Item -ItemType Directory -Force $To | Out-Null
    foreach ($entry in Get-ChildItem -LiteralPath $From) {
        if ($entry.Name -in @('.godot','.runs','tools','.zig-cache','zig-out','.toolchain')) { continue }
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Review refuses reparse input: $($entry.FullName)" }
        if ($entry.PSIsContainer) { Copy-EnemyVisualReview $entry.FullName (Join-Path $To $entry.Name) }
        elseif ($entry.Extension -notin @('.pdb','.lib')) { Copy-Item -LiteralPath $entry.FullName -Destination (Join-Path $To $entry.Name) }
    }
}
Copy-EnemyVisualReview $source $project
New-Item -ItemType Directory -Force $case | Out-Null
$fixture = @{sandbox=$case.Replace('\','/');mode='enemy-visuals';fixture='enemy-visuals-v1';inputs=@{};classic_source=$ClassicSource;interactive_review=$true;preview_only=$true;review_smoke=[bool]$SmokeTest}
$fixture | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$case/fixture.json"
$report = @{schema='enemy-visual-preview-v1';root=$run;runtime_project=$project;suite='enemy-visuals';mode='rendered';fixture='enemy-visuals-v1';status='incomplete';scenarios=@(@{root=$case});build=@{source_revision=(& git -C $source rev-parse HEAD)};qualification='Direct focused preview preparation; no full suite or human acceptance claim.'}
$report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$run/report.json"
@{owner='IMP-020 enemy visual preview';expiry=[DateTime]::UtcNow.AddHours(24).ToString('o');reason='Active synchronous preview. Close window and let this launcher compact the reproducible build.'} | ConvertTo-Json | Set-Content -LiteralPath "$run/ACTIVE-HUMAN-REVIEW.json"
$engine = $Godot.Replace('_console.exe','.exe')
if (!(Test-Path -LiteralPath $engine)) { $engine = $Godot }
$priorRoaming = $env:APPDATA; $priorLocal = $env:LOCALAPPDATA
try {
    $env:APPDATA = "$run/engine-roaming"; $env:LOCALAPPDATA = "$run/engine-local"
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    $version = Start-Process -FilePath $engine -ArgumentList @('--headless','--version') -WindowStyle Hidden -PassThru -RedirectStandardOutput "$run/version.stdout.log" -RedirectStandardError "$run/version.stderr.log"
    if (!$version.WaitForExit(30000)) { $version.Kill($true); $version.WaitForExit(); throw 'Owned engine version query timed out.' }
    $version.WaitForExit()
    if ($version.ExitCode -ne 0 -or (Get-Content -LiteralPath "$run/version.stdout.log" -Raw).Trim() -notmatch '^4\.7\.2\.stable') { throw 'Godot 4.7.2 stable is required.' }
    $arguments = @('--headless','--path',$project,'--import','--quit-after','60') | ForEach-Object { '"'+$_.Replace('"','\"')+'"' }
    $child = Start-Process -FilePath $engine -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardOutput "$run/import.stdout.log" -RedirectStandardError "$run/import.stderr.log"
    if (!$child.WaitForExit(60000)) { $child.Kill($true); $child.WaitForExit(); throw 'Owned preview import timed out.' }
    $child.WaitForExit()
    if ($child.ExitCode -ne 0 -or !(Test-ScriptDiagnostics @("$run/import.stdout.log","$run/import.stderr.log") '' $null)) { throw "Preview import failed: $run" }
    $arguments = @('--path',$project,'--max-fps','60','--',"--startup-fixture=$case/fixture.json") | ForEach-Object { '"'+$_.Replace('"','\"')+'"' }
    $launch = @{FilePath=$engine;ArgumentList=$arguments;PassThru=$true;RedirectStandardOutput="$case/engine.stdout.log";RedirectStandardError="$case/engine.stderr.log"}
    if ($SmokeTest) { $launch.WindowStyle = 'Hidden' }
    $child = Start-Process @launch
    Write-Host "Enemy preview preparing real owners and classic art (no verification suite). Evidence: $case"
    Write-Host 'Keep this terminal open until the window closes and compaction finishes.'
    if ($SmokeTest -and !$child.WaitForExit(180000)) { $child.Kill($true); $child.WaitForExit(); throw 'Owned preview smoke timed out.' }
    $child.WaitForExit()
    if ($child.ExitCode -ne 0) { throw "Preview failed: $case" }
    if ($SmokeTest) {
        $result = Get-Content -LiteralPath "$case/result.json" -Raw | ConvertFrom-Json
        if (!$result.ok -or !(Test-ScriptDiagnostics @("$case/engine.stdout.log","$case/engine.stderr.log") '' $result)) { throw "Preview smoke failed: $case" }
    }
    $report.status = 'passed'
    $report | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath "$run/report.json"
    Move-Item -LiteralPath "$run/ACTIVE-HUMAN-REVIEW.json" -Destination "$run/CLOSED-HUMAN-REVIEW.json"
    Complete-ReviewArtifacts -Root $run -OwnedChild $child
    Write-Output "Preview closed. Human appearance approval remains open. Evidence: $case"
} finally { $env:APPDATA=$priorRoaming; $env:LOCALAPPDATA=$priorLocal }
