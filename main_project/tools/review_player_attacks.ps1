param(
    [string]$ClassicSource = 'C:/Games/Daggerfall/arena2',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [string]$VerifiedReport = '',
    [switch]$SmokeTest,
    [switch]$UiPreview
)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'Use PowerShell 7 (pwsh.exe).' }
$project = [IO.Path]::GetFullPath("$PSScriptRoot/..")
. "$PSScriptRoot/run_artifacts.ps1"
if (!$VerifiedReport) {
    if ($UiPreview) { throw 'UI preview requires -VerifiedReport from an existing passed rendered player build.' }
    $started = Get-Date
    & "$PSScriptRoot/verify_rendered.ps1" -Suite player-attacks -Fixture player-attacks-v1 -ClassicSource $ClassicSource -Godot $Godot -TimeoutSeconds 300
    if ($LASTEXITCODE -ne 0) { throw 'Attack verification failed; inspect the printed report.' }
    $reports = @(Get-ChildItem "$project/tests/.runs" -Directory -Filter 'verification-rendered-*' | Where-Object CreationTime -ge $started | Sort-Object CreationTime -Descending)
    foreach ($candidate in $reports) {
        $path = Join-Path $candidate.FullName 'report.json'
        if (!(Test-Path -LiteralPath $path)) { continue }
        $data = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
        if ($data.suite -eq 'player-attacks' -and $data.status -eq 'passed') { $VerifiedReport = $path; break }
    }
}
if (!$VerifiedReport) { throw 'No freshly verified attack build found.' }
$VerifiedReport = Assert-RunArtifactPath $VerifiedReport
$report = Get-Content -LiteralPath $VerifiedReport -Raw | ConvertFrom-Json
if ($report.suite -cne 'player-attacks' -or $report.mode -cne 'rendered' -or $report.status -cne 'passed') { throw 'A passed independent rendered attack report is required.' }
$root = Assert-RunArtifactPath $report.root
$runtimeProject = Assert-RunArtifactPath $report.runtime_project
if ($runtimeProject -cne (Join-Path $root 'project') -or !(Test-Path -LiteralPath "$runtimeProject/project.godot")) { throw 'Build was compacted or its binding changed; omit -VerifiedReport to rebuild.' }
$previewChanges = @()
foreach ($entry in $report.build.sources.psobject.Properties) {
    $source = Join-Path $project $entry.Name
    if (!(Test-Path -LiteralPath $source)) { throw "Source disappeared: $($entry.Name)." }
    if ((Get-FileHash -LiteralPath $source).Hash -cne $entry.Value) {
        if ($UiPreview -and $entry.Name.Replace('\','/') -ceq 'tools/review_player_attacks.ps1') {
            $previewChanges += @{path=$entry.Name;before=$entry.Value;after=(Get-FileHash -LiteralPath $source).Hash;scope='Current preview launcher; not loaded by Godot. Parent report retains the original tool hash.'}
            continue
        }
        if (!$UiPreview -or $entry.Name.Replace('\','/') -cne 'tests/player_attack_cases.gd') { throw "Source changed since verification: $($entry.Name). Rebuild by omitting -VerifiedReport." }
        $runtimeSource = Join-Path $runtimeProject $entry.Name
        $currentText = [IO.File]::ReadAllText($source).Replace("`r`n","`n")
        $priorText = [IO.File]::ReadAllText($runtimeSource).Replace("`r`n","`n")
        $boundary = 'func review_player('
        if (!$currentText.Contains($boundary) -or !$priorText.Contains($boundary) -or $currentText.Substring(0,$currentText.IndexOf($boundary,[StringComparison]::Ordinal)) -cne $priorText.Substring(0,$priorText.IndexOf($boundary,[StringComparison]::Ordinal))) { throw 'UI preview permits only the review_player presentation tail; gameplay/qualification changes require fresh verification.' }
        $baseDirectory = Assert-RunArtifactPath (Join-Path $runtimeProject 'tests/.runs/ui-preview-base')
        New-Item -ItemType Directory -Force -Path $baseDirectory | Out-Null
        $baseSource = Join-Path $baseDirectory 'player_attack_cases.original.txt'
        if (!(Test-Path -LiteralPath $baseSource)) { Copy-Item -LiteralPath $runtimeSource -Destination $baseSource }
        if ((Get-FileHash -LiteralPath $baseSource).Hash -cne $entry.Value) { throw 'Original qualified UI source was not preserved.' }
        Copy-Item -LiteralPath $source -Destination $runtimeSource
        $previewChanges += @{path=$entry.Name;before=$entry.Value;after=(Get-FileHash -LiteralPath $source).Hash;preserved_original=$baseSource;scope='review_player presentation tail only; main fixture/owner prefix byte-equivalent after newline normalization'}
    }
}
foreach ($relative in @('project.godot','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll','native/media/bin/media-runtime.sha256','content/media/banks/generaluser-gs-2.0.3.sf2')) {
    $expected = $report.build.$relative
    foreach ($base in @($project,$runtimeProject)) {
        $path = Join-Path $base $relative
        if (!$expected -or !(Test-Path -LiteralPath $path) -or (Get-FileHash -LiteralPath $path).Hash -cne $expected) { throw "Build input changed: $path. Rebuild by omitting -VerifiedReport." }
    }
}
if ($UiPreview) {
    @{schema='player-contact-ui-preparation-v1';qualification='Reused passed main fixture and unchanged assets; this is not a new gameplay-suite pass.';parent_report=$VerifiedReport;parent_sha256=(Get-FileHash -LiteralPath $VerifiedReport).Hash;changes=$previewChanges;utc=[DateTime]::UtcNow.ToString('o')} | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $root 'UI-PREVIEW-PREPARATION.json')
}
$case = Assert-RunArtifactPath $report.scenarios[0].root
$fixture = Get-Content -LiteralPath "$case/fixture.json" -Raw | ConvertFrom-Json
$fixture.sandbox = (Join-Path $case ('human-' + [Guid]::NewGuid().ToString('N'))).Replace('\','/')
$fixture | Add-Member -NotePropertyName interactive_review -NotePropertyValue $true
$fixture | Add-Member -NotePropertyName review_smoke -NotePropertyValue ([bool]$SmokeTest)
New-Item -ItemType Directory -Force $fixture.sandbox | Out-Null
$fixturePath = Join-Path $fixture.sandbox 'fixture.json'
$fixture | ConvertTo-Json -Depth 12 | Set-Content -LiteralPath $fixturePath
$engine = $Godot
if ($Godot.EndsWith('_console.exe')) { $engine = $Godot.Substring(0,$Godot.Length-'_console.exe'.Length)+'.exe' }
$priorRoaming = $env:APPDATA
$priorLocal = $env:LOCALAPPDATA
try {
    $env:APPDATA = Join-Path $fixture.sandbox 'engine-roaming'
    $env:LOCALAPPDATA = Join-Path $fixture.sandbox 'engine-local'
    New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
    if ($UiPreview) {
        & $Godot --headless --path $runtimeProject --check-only --script res://tests/player_attack_cases.gd *> "$($fixture.sandbox)/ui-check.log"
        if ($LASTEXITCODE -ne 0) { throw 'UI preview script did not compile.' }
    }
    $arguments = @('--path',$runtimeProject,'--max-fps','60','--',"--startup-fixture=$fixturePath") | ForEach-Object { '"'+$_.Replace('"','\"')+'"' }
    # This launcher implements the explicitly requested visible human review.
    $child = Start-Process -FilePath $engine -ArgumentList $arguments -PassThru -RedirectStandardOutput "$($fixture.sandbox)/engine.stdout.log" -RedirectStandardError "$($fixture.sandbox)/engine.stderr.log"
} finally { $env:APPDATA=$priorRoaming; $env:LOCALAPPDATA=$priorLocal }
$visible = $false
for ($index=0; $index -lt 40; $index++) {
    $child.Refresh()
    if ($child.HasExited) { throw "Review exited before opening: $($fixture.sandbox)" }
    if ($child.MainWindowHandle -ne [IntPtr]::Zero) { $visible=$true; break }
    Start-Sleep -Milliseconds 250
}
if (!$visible) { throw "Review did not expose a native window: $($fixture.sandbox)" }
$receipt = @{owner='IMP-019 Increment 2 contact review';root=$root;pid=$child.Id;window_handle=$child.MainWindowHandle.ToInt64();visible=$visible;fixture=$fixturePath;expiry=[DateTime]::UtcNow.AddHours(24).ToString('o');reason='Active visible attack review; close it before compaction. Rebuild with review_player_attacks.ps1.'}
$receipt | ConvertTo-Json | Set-Content -LiteralPath "$root/ACTIVE-HUMAN-REVIEW.json"
Write-Output "Visible review opened (PID $($child.Id)). Course preparation uses the complete current composition. Root: $root"
Write-Host 'Keep this terminal open. Closing the review will preserve its evidence and compact the copied build.'
if ($SmokeTest) {
    if (!$child.WaitForExit(300000)) { throw "Review smoke still active; preserve its build: $root" }
    $child.WaitForExit()
    $resultPath = Join-Path $fixture.sandbox 'result.json'
    if ($child.ExitCode -ne 0 -or !(Test-Path -LiteralPath $resultPath)) { throw "Visible review smoke failed: $($fixture.sandbox)" }
    $result = Get-Content -LiteralPath $resultPath -Raw | ConvertFrom-Json
    if (!$result.ok -or $result.observations.player_course.markers -lt 1) { throw 'Review did not return successful attack lifecycle.' }
    Write-Output "Visible review smoke passed: $resultPath. Human acceptance remains open."
} else {
    $child.WaitForExit()
}
$child.WaitForExit()
if ($child.ExitCode -ne 0) { throw "Review failed; preserve its build for diagnosis: $root" }
Move-Item -LiteralPath "$root/ACTIVE-HUMAN-REVIEW.json" -Destination "$root/HUMAN-REVIEW-CLOSED-player-attacks.json"
Complete-ReviewArtifacts -Root $root -OwnedChild $child
Write-Output "Attack review closed. Evidence: $($fixture.sandbox)"
