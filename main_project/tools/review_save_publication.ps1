param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$SmokeTest,
    [ValidateRange(30,600)][int]$TimeoutSeconds=240
)
# Direct current-source review; no functional suite, copied build or export.
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
. "$PSScriptRoot/assertion_values.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$repository=[IO.Path]::GetFullPath("$project/..")
$run=Join-Path $project ('tests/.runs/save-publication-review-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $run | Out-Null
function Source-Identity {
    $hashes=[ordered]@{}
    $paths=@(& git -C $repository diff --name-only -- main_project)+@(& git -C $repository ls-files --others --exclude-standard -- main_project)
    foreach($path in ($paths | Sort-Object -Unique)) {
        if([IO.Path]::GetExtension($path) -notin @('.gd','.json','.csv','.import','.ps1')) {continue}
        $file=Join-Path $repository $path
        if(Test-Path -LiteralPath $file -PathType Leaf) {$hashes[$path]=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash}
    }
    $hashes['native/storage/bin/storage_windows.dll']=(Get-FileHash -LiteralPath "$project/native/storage/bin/storage_windows.dll" -Algorithm SHA256).Hash
    return @{head=(& git -C $repository rev-parse HEAD);inputs=$hashes}
}
$identity=Source-Identity
$identity | ConvertTo-Json -Depth 8 | Set-Content "$run/source-identity.json"
@{sandbox=$run.Replace('\','/');mode='save-publication';fixture='save-publication-review-v1';process_action='review';classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{};popup_preview=$true;review_smoke=[bool]$SmokeTest} | ConvertTo-Json -Depth 6 | Set-Content "$run/fixture.json"
$executable=$Godot
if($Godot.EndsWith('_console.exe')) {
    $paired=$Godot.Substring(0,$Godot.Length-'_console.exe'.Length)+'.exe'
    if(Test-Path -LiteralPath $paired) {$executable=$paired}
}
$start=[Diagnostics.ProcessStartInfo]::new()
$start.FileName=$executable
$start.UseShellExecute=$false
$start.CreateNoWindow=[bool]$SmokeTest
$start.WindowStyle=if($SmokeTest){[Diagnostics.ProcessWindowStyle]::Hidden}else{[Diagnostics.ProcessWindowStyle]::Normal}
$start.RedirectStandardOutput=$true
$start.RedirectStandardError=$true
foreach($arg in @('--path',$project,'--max-fps','60','--',"--startup-fixture=$run/fixture.json")) {$start.ArgumentList.Add($arg)}
$start.Environment['APPDATA']="$run/roaming"
$start.Environment['LOCALAPPDATA']="$run/local"
$child=[Diagnostics.Process]::new()
$child.StartInfo=$start
if(!$child.Start()) {throw 'Could not start save review'}
$out=$child.StandardOutput.ReadToEndAsync()
$err=$child.StandardError.ReadToEndAsync()
Write-Output "Controlled publication review: $run"
if($SmokeTest) {
    if(!$child.WaitForExit($TimeoutSeconds*1000)) {$child.Kill();$child.WaitForExit();throw 'Owned save review timed out'}
} else {$child.WaitForExit()}
$out.GetAwaiter().GetResult() | Set-Content "$run/stdout.log"
$err.GetAwaiter().GetResult() | Set-Content "$run/stderr.log"
$after=Source-Identity
$after | ConvertTo-Json -Depth 8 | Set-Content "$run/source-identity-after.json"
if(($identity | ConvertTo-Json -Depth 8 -Compress) -cne ($after | ConvertTo-Json -Depth 8 -Compress)) {throw 'Review source changed during execution'}
if($child.ExitCode -ne 0 -or !(Test-ScriptDiagnostics @("$run/stdout.log","$run/stderr.log") '' $null)) {throw "Review failed; see $run"}
if($SmokeTest) {
    $result=Get-Content "$run/result.json" -Raw | ConvertFrom-Json
    $expected=@('normal full composition publishes','recovery precedes consumers','real CORE enters controlled mode','real ITEM captured possession','controlled review baseline commits','controlled review actual panel ready','review simulated button commits','review simulated cleanup warning','review simulated cleanup retry','review reveals normal quit controls','review returns after quit cancellation','review current capture')
    if(!$result.ok -or $result.count -ne $expected.Count -or @(Compare-Object $expected @($result.checks.scenario) -CaseSensitive).Count) {throw 'Incomplete review smoke inventory'}
    Write-Output "PASS $($result.count) focused simulated review assertions. No physical-device, comprehensive or export check."
}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $child
