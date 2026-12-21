param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateRange(32,1000)][int]$Items=1000,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$ModReview
)
# The equipment fixture uses the real ITEM services with controlled carry headroom.
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/inventory-stress-'+$Mode+'-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
Write-Output "Inventory $Items individual items ($Mode): $run"
$fixture=@{sandbox=$run.Replace('\','/');fixture='inventory-stress-v1';mode='item-equipment';inventory_review=$true;stage='inventory-stress';classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{items=$Items;seed='fixed-32-zero-bytes';fps=60}}
if($ModReview){$fixture.inputs.mod_review=$true}
$fixture | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$run/fixture.json"
$identity=[ordered]@{head=(& git -C $project rev-parse HEAD);engine=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('project.godot','scenes/startup.tscn','tools/verify_inventory_stress.ps1','tests/inventory_stress_cases.gd','tests/item_equipment_cases.gd','tests/item_construction_cases.gd','tests/actor_state_cases.gd','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
if($ModReview){$extra+=@('tests/inventory_mod_cases.gd','tests/replacement_fixture.gd')}
foreach($file in (@(Get-ChildItem "$project/scripts","$project/content" -Recurse -File | Where-Object Extension -In '.gd','.json','.csv') + @($extra | ForEach-Object {Get-Item -LiteralPath "$project/$_"}))){
    $identity.files[$file.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $file.FullName).Hash
}
$identity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$run/source-identity.json"
$start=[Diagnostics.ProcessStartInfo]::new($Godot)
$start.UseShellExecute=$false
$start.CreateNoWindow=$true
$start.WindowStyle='Hidden'
$start.RedirectStandardOutput=$true
$start.RedirectStandardError=$true
$start.Environment['APPDATA']="$run/roaming"
$start.Environment['LOCALAPPDATA']="$run/local"
foreach($arg in @('--path',$project,'--max-fps','60','--log-file',"$run/engine.log")){$start.ArgumentList.Add($arg)}
if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--')
$start.ArgumentList.Add("--startup-fixture=$run/fixture.json")
$child=[Diagnostics.Process]::Start($start)
$stdout=$child.StandardOutput.ReadToEndAsync()
$stderr=$child.StandardError.ReadToEndAsync()
$timeout=!$child.WaitForExit(360000)
if($timeout){$child.Kill($true);$child.WaitForExit()}
@{pid=$child.Id;exited=$child.HasExited;exit_code=$child.ExitCode;timed_out=$timeout} | ConvertTo-Json | Set-Content -LiteralPath "$run/process.json"
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/stdout.log"
$errors=$stderr.GetAwaiter().GetResult()
$errors | Set-Content -LiteralPath "$run/stderr.log"
if($timeout -or $child.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Inventory engine failed: $run"}
$child.Dispose()
$result=Get-Content -Raw -LiteralPath "$run/result.json" | ConvertFrom-Json -AsHashtable
if(!$result.ok -or $result.fixture -ne $fixture.fixture -or $result.observations.stress.entries -ne $Items -or $result.observations.stress.finished -ne $true){throw "Inventory checks failed: $run"}
Write-Output "PASS $($result.count) checks. Measurements in $run/result.json"
