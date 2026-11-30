param(
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2'
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$root=Join-Path $project ('tests/.runs/combat-feedback-units-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $root | Out-Null
$report=[ordered]@{schema='combat-feedback-units-v1';status='incomplete';root=$root;results=@();sources=@{}}
foreach($selection in @(
    @{name='units';script='combat_feedback_unit_cases.gd';arguments=@();count=35},
    @{name='weapons';script='weapon_cif_probe.gd';arguments=@("--classic-source=$ClassicSource");count=503},
    @{name='failed-write';script='combat_preference_probe.gd';arguments=@("--root=$root/preferences",'--phase=failed-write');count=5},
    @{name='relaunch';script='combat_preference_probe.gd';arguments=@("--root=$root/preferences",'--phase=relaunch');count=3},
    @{name='final';script='combat_preference_probe.gd';arguments=@("--root=$root/preferences",'--phase=final');count=1}
)) {
    $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle='Hidden'
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--headless','--path',$project,'--quit-after','600','--script',('res://tests/'+$selection.script),'--')+$selection.arguments) {$start.ArgumentList.Add($argument)}
    $start.Environment['APPDATA']=Join-Path $root 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $root 'local'
    $child=[Diagnostics.Process]::new(); $child.StartInfo=$start
    if(!$child.Start()){throw 'Could not launch focused unit process.'}
    $output=$child.StandardOutput.ReadToEndAsync(); $errors=$child.StandardError.ReadToEndAsync()
    if(!$child.WaitForExit(60000)) {$child.Kill($true); $child.WaitForExit(); throw "Focused $($selection.name) timed out."}
    $stdout=$output.GetAwaiter().GetResult(); $stderr=$errors.GetAwaiter().GetResult()
    $stdout | Set-Content -LiteralPath (Join-Path $root ($selection.name+'.stdout.log'))
    $stderr | Set-Content -LiteralPath (Join-Path $root ($selection.name+'.stderr.log'))
    if($child.ExitCode -ne 0 -or $stderr -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Focused $($selection.name) failed: $root"}
    $result=@($stdout -split "`r?`n" | Where-Object { $_.StartsWith('{') })[-1] | ConvertFrom-Json
    $count=if($selection.name -eq 'weapons'){$result.decoded_frames}elseif($selection.name -eq 'units'){$result.count}else{@($result.checks.PSObject.Properties).Count}
    if($count -ne $selection.count -or ($selection.name -eq 'weapons' -and @($result.failures).Count -ne 0) -or ($selection.name -ne 'weapons' -and !$result.ok)){throw "Incomplete $($selection.name) inventory: $root"}
    $report.results+=@{selection=$selection.name;count=$count;result=$result}
    (Get-FileHash -LiteralPath (Join-Path $project ('tests/'+$selection.script)) -Algorithm SHA256) | ForEach-Object {$report.sources[$_.Path]=$_.Hash}
}
$report.status='passed'
$report | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath (Join-Path $root 'report.json')
Write-Output "PASS 35 focused unit assertions, 503 selected weapon frames, 9 independent preference assertions: $root"
