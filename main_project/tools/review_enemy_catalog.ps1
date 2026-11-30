param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Check,[switch]$Headless,[switch]$SmokeTest,
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$root=Join-Path $project ('tests/.runs/enemy-catalog-review-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $root|Out-Null
function SourceIdentity {
    $inputs=[ordered]@{}
    foreach($path in @('content/npc/visuals.json','content/npc/classic_visuals.json','content/npc/classic_visual_inventory.json','scripts/data/enemy_visuals.gd','scripts/av/enemy_visuals.gd','scripts/av/enemy_visual_resources.gd','scripts/data/classic_access.gd','scripts/data/classic_image.gd','scripts/startup/startup_shell.gd','tests/enemy_visual_catalog_cases.gd','tests/enemy_visual_catalog_inventory.json','tools/review_enemy_catalog.ps1','tools/run_artifacts.ps1')){$inputs[$path]=(Get-FileHash -LiteralPath (Join-Path $project $path)).Hash}
    @{head=(& git -C $project rev-parse HEAD);inputs=$inputs}
}
$before=SourceIdentity
$before|ConvertTo-Json -Depth 5|Set-Content -LiteralPath "$root/source-identity.json"
@{sandbox=$root.Replace([char]92,[char]47);mode='enemy-catalog';fixture='enemy-visual-catalog-v1';inputs=@{};classic_source=[IO.Path]::GetFullPath($ClassicSource);check_catalog=[bool]$Check;interactive_review=(!$Check);review_smoke=[bool]$SmokeTest}|ConvertTo-Json|Set-Content -LiteralPath "$root/fixture.json"
$start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Godot;$start.UseShellExecute=$false;$start.CreateNoWindow=[bool]$Headless
$start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
if(!$Headless -and (Test-Path -LiteralPath $Godot.Replace('_console.exe','.exe'))){$start.FileName=$Godot.Replace('_console.exe','.exe')}
foreach($argument in @('--path',$project,'--max-fps','60')){$start.ArgumentList.Add($argument)}
if($Headless){$start.ArgumentList.Add('--headless')}
$start.ArgumentList.Add('--');$start.ArgumentList.Add("--startup-fixture=$root/fixture.json")
$start.Environment['APPDATA']="$root/roaming";$start.Environment['LOCALAPPDATA']="$root/local"
$child=[Diagnostics.Process]::new();$child.StartInfo=$start
if(!$child.Start()){throw 'Catalog review launch failed'}
Write-Output "Enemy art catalog: $root. Close the gallery and keep this terminal open for storage compaction."
$output=$child.StandardOutput.ReadToEndAsync();$errors=$child.StandardError.ReadToEndAsync()
if($Check -or $SmokeTest){if(!$child.WaitForExit($TimeoutSeconds*1000)){$child.Kill($true);$child.WaitForExit();$output.GetAwaiter().GetResult()|Set-Content -LiteralPath "$root/stdout.log";$errors.GetAwaiter().GetResult()|Set-Content -LiteralPath "$root/stderr.log";throw "Catalog review timed out: $root"}}else{$child.WaitForExit()}
$stdout=$output.GetAwaiter().GetResult();$stderr=$errors.GetAwaiter().GetResult()
$stdout|Set-Content -LiteralPath "$root/stdout.log";$stderr|Set-Content -LiteralPath "$root/stderr.log"
$after=SourceIdentity;$after|ConvertTo-Json -Depth 5|Set-Content -LiteralPath "$root/source-identity-after.json"
if(($before|ConvertTo-Json -Depth 5 -Compress) -cne ($after|ConvertTo-Json -Depth 5 -Compress)){throw 'Catalog inputs changed while running'}
if($child.ExitCode -ne 0 -or $stderr -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Catalog engine failed: $root"}
$result=Get-Content -Raw -LiteralPath "$root/result.json"|ConvertFrom-Json
if(!$result.ok -or $result.fixture -cne 'enemy-visual-catalog-v1'){throw "Catalog checks failed: $root"}
if($Check){
    $inventory=Get-Content -Raw -LiteralPath "$project/tests/enemy_visual_catalog_inventory.json"|ConvertFrom-Json
    $expected=@($inventory.$(if($Headless){'headless'}else{'rendered'}));$actual=@($result.checks.scenario)
    if($actual.Count -ne $expected.Count -or @($actual|Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Incomplete catalog assertion inventory: $root"}
}
Write-Output "PASS $($result.count) focused catalog assertions. No gameplay or comprehensive qualification claimed."
Complete-DirectReviewArtifacts -Root $root -OwnedChild $child
