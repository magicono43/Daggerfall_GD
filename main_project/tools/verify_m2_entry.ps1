param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [switch]$InvalidReference,
    [int]$TimeoutSeconds=360
)
# Focused production selection: no historical course, copied project or export.
throw 'PH-01 replaced the ordinary room composition. Use verify_ph_geometry.ps1 -Mode headless|rendered for the maintained successor. This historical entry course is retired; owner-level fixtures remain available.'
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/m2-entry-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='m2-entry-v1';classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='stock menu, WASD, Escape, settings, resume, title, reentry'}}
$fixturePath=Join-Path $run 'fixture.json'
$fixture.invalid_reference=[bool]$InvalidReference
$fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);files=[ordered]@{}}
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @(Get-Item "$project/tests/m2_entry_cases.gd","$project/tools/verify_m2_entry.ps1"))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/m2_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "M2 source changed: $($entry.Name)"}
    }
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'
    $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start M2 entry check.'}
    Write-Output "M2 $Mode check: $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "M2 check timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/stderr.log"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing M2 result: $run"}
    $result=Get-Content -LiteralPath "$run/result.json" -Raw | ConvertFrom-Json -AsHashtable
    $minimum=if($InvalidReference){2}else{50}
    if(!$result.ok -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "M2 check failed: $run"}
    foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
    Write-Output "PASS: $($result.count) $Mode assertions. Reports: $run"
} finally {foreach($guard in $guards){$guard.Dispose()}}
