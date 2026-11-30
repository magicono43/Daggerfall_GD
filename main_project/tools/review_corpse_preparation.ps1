param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Headless,
    [switch]$Check,
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/corpse-preparation-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$repository=[IO.Path]::GetFullPath("$project/..")
function Get-LootIdentity {
    $paths=@(& git -c core.safecrlf=false -C $repository diff --name-only -- main_project tools)+@(& git -C $repository ls-files --others --exclude-standard -- main_project tools)
    $hashes=[ordered]@{}
    foreach($path in @($paths | Where-Object { [IO.Path]::GetExtension($_) -in @('.gd','.json','.ps1','.py') } | Sort-Object -Unique)) {
        $absolute=Join-Path $repository $path
        if(Test-Path -LiteralPath $absolute -PathType Leaf){$hashes[$path]=(Get-FileHash -LiteralPath $absolute -Algorithm SHA256).Hash}
    }
    return @{head=(& git -C $repository rev-parse HEAD);inputs=$hashes}
}
$identity=Get-LootIdentity
$identity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity.json')
$fixture=@{sandbox=$run.Replace('\','/');mode='corpse-preparation';fixture='corpse-preparation-v1';inputs=@{seed='32 zero bytes';clock=0;input_sequence='maintained owner requests'};classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');unreadable_root='';interactive_review=(!$Check -and !$Headless)}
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
if(!$process.Start()){throw 'Could not start corpse preparation review.'}
Write-Output "Corpse preparation: $run"
$stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
if($Check -or $Headless){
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
if(!$result.ok -or $result.count -lt 40){throw "Incomplete or failed corpse check: $run"}
$inventory=Get-Content -Raw -LiteralPath "$PSScriptRoot/../tests/corpse_preparation_inventory.json" | ConvertFrom-Json
$selection=if($Headless){'headless'}else{'rendered'}
$expected=@($inventory.$selection);$actual=@($result.checks.scenario)
if($inventory.schema -cne 'corpse-preparation-inventory-v1' -or $result.fixture -cne $inventory.fixture -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Scenario inventory mismatch: $run"}
if($Check -or $Headless){
# Independent fresh OS process reads the actual persisted stock preference.
$probeStart=[Diagnostics.ProcessStartInfo]::new()
$probeStart.FileName=$Godot;$probeStart.UseShellExecute=$false;$probeStart.CreateNoWindow=$true
$probeStart.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
$probeStart.RedirectStandardOutput=$true;$probeStart.RedirectStandardError=$true
foreach($argument in @('--headless','--path',$project,'--script','res://tests/corpse_preferences_probe.gd','--',(Join-Path $run 'user/settings'),(Join-Path $run 'preference-relaunch.json'))){$probeStart.ArgumentList.Add($argument)}
$probe=[Diagnostics.Process]::new();$probe.StartInfo=$probeStart
if(!$probe.Start()){throw 'Could not start preference probe.'}
$probeOut=$probe.StandardOutput.ReadToEndAsync();$probeErr=$probe.StandardError.ReadToEndAsync()
if(!$probe.WaitForExit(30000)){$probe.Kill($true);$probe.WaitForExit();throw 'Preference probe timed out.'}
$probeOut.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'preference-relaunch-stdout.log')
$probeErrors=$probeErr.GetAwaiter().GetResult();$probeErrors | Set-Content -LiteralPath (Join-Path $run 'preference-relaunch-stderr.log')
if($probe.ExitCode -ne 0 -or $probeErrors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Preference relaunch failed: $run"}
$probeResult=Get-Content -Raw -LiteralPath (Join-Path $run 'preference-relaunch.json')|ConvertFrom-Json
if(!$probeResult.ok){throw 'Fresh process did not retain the preference.'}
}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
Write-Output "PASS $($result.count) focused assertions; $run"
