param(
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [ValidateRange(1,60)][int]$TimeoutSeconds = 30
)
# Foundation-only unit check, not the settlement/encounter qualification suite.
$ErrorActionPreference = 'Stop'
$project = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$run = Join-Path $project ('tests/.runs/physical-numeric-' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $run | Out-Null
$executable = $Godot
if ($Godot.EndsWith('_console.exe')) {
    $paired = $Godot.Substring(0, $Godot.Length - '_console.exe'.Length) + '.exe'
    if (Test-Path -LiteralPath $paired) { $executable = $paired }
}
$start = [Diagnostics.ProcessStartInfo]::new()
$start.FileName = $executable
$start.UseShellExecute = $false
$start.CreateNoWindow = $true
$start.RedirectStandardOutput = $true
$start.RedirectStandardError = $true
foreach ($argument in @('--headless','--path',$project,'--script','res://tests/physical_numeric_cases.gd','--',('--report=' + (Join-Path $run 'result.json')))) { $start.ArgumentList.Add($argument) }
$start.Environment['APPDATA'] = Join-Path $run 'roaming'
$start.Environment['LOCALAPPDATA'] = Join-Path $run 'local'
$process = [Diagnostics.Process]::new()
$process.StartInfo = $start
if (!$process.Start()) { throw 'Could not start the focused numeric check.' }
$stdout = $process.StandardOutput.ReadToEndAsync()
$stderr = $process.StandardError.ReadToEndAsync()
if (!$process.WaitForExit($TimeoutSeconds * 1000)) {
    $process.Kill($true)
    $process.WaitForExit()
    throw "Numeric check timed out; evidence: $run"
}
$stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stdout.log')
$stderr.GetAwaiter().GetResult() | Set-Content -LiteralPath (Join-Path $run 'stderr.log')
if ($process.ExitCode -ne 0) { throw "Numeric check failed with exit $($process.ExitCode); evidence: $run" }
$result = Get-Content -LiteralPath (Join-Path $run 'result.json') -Raw | ConvertFrom-Json
$inventory = Get-Content -LiteralPath (Join-Path $project 'tests/physical_numeric_inventory.json') -Raw | ConvertFrom-Json
$actual = @($result.checks.scenario)
$expected = @($inventory.scenarios)
if ($result.schema -cne 'physical-numeric-checks-v1' -or !$result.ok -or $inventory.schema -cne 'physical-numeric-inventory-v1' -or @($result.checks | Where-Object { !$_.ok }).Count -gt 0 -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count -ne 0) { throw "Numeric assertion inventory mismatch; evidence: $run" }
$inputs = @('scripts/rule/physical_hit.gd','scripts/combat/physical_numeric.gd','scripts/data/physical_combat.gd','content/combat/physical.json','content/items/construction.json','tests/physical_numeric_cases.gd','tests/physical_numeric_inventory.json','tools/verify_physical_numeric.ps1')
$hashes = [ordered]@{}
foreach ($inputPath in $inputs) { $hashes[$inputPath] = (Get-FileHash -LiteralPath (Join-Path $project $inputPath) -Algorithm SHA256).Hash.ToLowerInvariant() }
[ordered]@{schema='physical-numeric-run-v1';scope='numeric foundation only';assertions=$actual.Count;ok=$true;engine=$executable;source_sha256=$hashes;result=(Join-Path $run 'result.json')} | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath (Join-Path $run 'report.json')
Write-Output "PASS $($actual.Count) numeric foundation assertions. Evidence: $run"
