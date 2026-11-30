param([string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe')
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$root=Join-Path $project ('tests/.runs/combat-mod-units-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $root|Out-Null
$start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Godot;$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
foreach($arg in @('--headless','--path',$project,'--script','res://tests/combat_mod_support_unit_cases.gd')){$start.ArgumentList.Add($arg)}
$start.Environment['APPDATA']="$root/roaming";$start.Environment['LOCALAPPDATA']="$root/local"
$child=[Diagnostics.Process]::new();$child.StartInfo=$start;if(!$child.Start()){throw 'Unit process failed to start'}
$out=$child.StandardOutput.ReadToEndAsync();$err=$child.StandardError.ReadToEndAsync()
if(!$child.WaitForExit(60000)){$child.Kill($true);$child.WaitForExit();throw "Unit process timed out: $root"}
$stdout=$out.GetAwaiter().GetResult();$stderr=$err.GetAwaiter().GetResult();$stdout|Set-Content "$root/stdout.log";$stderr|Set-Content "$root/stderr.log"
if($child.ExitCode -ne 0 -or $stderr -match 'SCRIPT ERROR:' -or @($stderr -split "`r?`n"|Where-Object {$_ -match '^ERROR:' -and $_ -notmatch '^ERROR: (Failed to read the root certificate store\.|CONTROLLED_MOD_(RECORD|REFERENCE)_VALIDATOR_FAILURE)$'}).Count){throw "Unit process failed: $root"}
$result=@($stdout -split "`r?`n"|Where-Object {$_.StartsWith('{')})[-1]|ConvertFrom-Json
if(!$result.ok -or $result.count -ne 40 -or @($result.checks.name|Select-Object -Unique).Count -ne 40 -or ([regex]::Matches($stderr,'(?m)^ERROR: CONTROLLED_MOD_(RECORD|REFERENCE)_VALIDATOR_FAILURE\r?$')).Count -ne 2){throw "Unit assertion inventory incomplete: $root"}
$result|ConvertTo-Json -Depth 12|Set-Content "$root/report.json"
Write-Output "PASS $($result.count) focused schema/registry/preference assertions: $root"


