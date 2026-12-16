param(
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$Headless,
    [switch]$Check,
    [switch]$Feedback,
    [switch]$RangeMod,
    [switch]$SmokeTest,
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
if($RangeMod){$Feedback=$true}
if($Feedback -and $SmokeTest){throw 'Feedback selects a separate noninteractive course.'}
if($Feedback){$Check=$true}
if($SmokeTest -and $Headless){throw 'SmokeTest exercises the rendered human-review route. Use Headless -Check for the independent headless course.'}
. "$PSScriptRoot/run_artifacts.ps1"
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/world-retrieval-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$repository=[IO.Path]::GetFullPath("$project/..")
function Get-RetrievalIdentity {
    $paths=@(& git -c core.safecrlf=false -C $repository diff --name-only -- main_project tools)+@(& git -C $repository ls-files --others --exclude-standard -- main_project tools)
    $hashes=[ordered]@{}
    foreach($path in @($paths | Where-Object { [IO.Path]::GetExtension($_) -in @('.gd','.json','.ps1','.py') } | Sort-Object -Unique)) {
        $absolute=Join-Path $repository $path
        if(Test-Path -LiteralPath $absolute -PathType Leaf){$hashes[$path]=(Get-FileHash -LiteralPath $absolute -Algorithm SHA256).Hash}
    }
    return @{head=(& git -C $repository rev-parse HEAD);inputs=$hashes}
}
$identity=Get-RetrievalIdentity
$identity | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity.json')
$fixture=@{sandbox=$run.Replace('\','/');mode='world-retrieval';fixture='world-retrieval-v1';inputs=@{seed='32 zero bytes';clock=0;input_sequence='maintained owner requests'};classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');unreadable_root='';interactive_review=($SmokeTest -or (!$Check -and !$Headless));review_smoke=[bool]$SmokeTest}
$fixturePath=Join-Path $run 'fixture.json'
if($Feedback){$fixture.feedback_only=$true;$fixture.range_mod=[bool]$RangeMod}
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
if(!$process.Start()){throw 'Could not start world retrieval review.'}
Write-Output "World retrieval: $run"
$stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
if($Check -or $Headless -or $SmokeTest){
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Retrieval check timed out: $run"}
}else{$process.WaitForExit()}
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$errors=$stderr.GetAwaiter().GetResult()
$errors | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
$after=Get-RetrievalIdentity
$after | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath (Join-Path $run 'source-identity-after.json')
if(($identity | ConvertTo-Json -Depth 8 -Compress) -cne ($after | ConvertTo-Json -Depth 8 -Compress)){throw "Source changed during check: $run"}
if($process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Engine failure: $run"}
$result=Get-Content -Raw -LiteralPath (Join-Path $run 'result.json') | ConvertFrom-Json
if($Feedback){
    if(!$result.ok -or $result.fixture -cne 'world-retrieval-v1'){throw "Failed feedback check: $run"}
    $expected=@('living Info only','remains Info only','arrow notice','empty notice','retrieval shortcut retry never rerolls','npc inside description edge','corpse inside description edge','npc beyond description edge','corpse beyond description edge','no remote loot or quest attempts')
    if($RangeMod){$expected+=@('loose sight winner','shorter corpse policy wins inside longer ray')}
    foreach($name in $expected){
        if($name -cnotin $result.checks.scenario){throw "Missing $name in $run"}
    }
    Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
    Write-Output "PASS $($result.count) feedback assertions; $run"
    return
}
if(!$result.ok -or $result.count -lt 40){throw "Incomplete or failed retrieval check: $run"}
$inventory=Get-Content -Raw -LiteralPath "$PSScriptRoot/../tests/world_retrieval_inventory.json" | ConvertFrom-Json
$selection=if($SmokeTest){'review_rendered'}elseif($Headless){'headless'}else{'rendered'}
$expected=@($inventory.$selection);$actual=@($result.checks.scenario)
if($inventory.schema -cne 'world-retrieval-inventory-v1' -or $result.fixture -cne $inventory.fixture -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count){throw "Scenario inventory mismatch: $run"}
Complete-DirectReviewArtifacts -Root $run -OwnedChild $process | Out-Null
Write-Output "PASS $($result.count) focused assertions; $run"


