# Mutate disposable copies of the small -Case report output. Never launch Godot.
param([Parameter(Mandatory)][string]$Report)
$ErrorActionPreference='Stop'
. "$PSScriptRoot/run_artifacts.ps1"
$root=Assert-RunArtifactPath (Join-Path $script:RunArtifactBase "compare-$([guid]::NewGuid().ToString('N'))")
New-Item -ItemType Directory -Path $root | Out-Null
$source=Get-Content -LiteralPath $Report -Raw
$compare="$PSScriptRoot/compare_performance.ps1"
$script:count=0
function Test-ReportChange([string]$Expected,[scriptblock]$Change,[switch]$Growth){
    $copy=$source | ConvertFrom-Json -AsHashtable
    & $Change $copy
    $path="$root/candidate.json"
    $copy | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $path
    try {$actual=(& $compare $Report $path -Growth:$Growth) -join ' '}
    catch {$actual=$_.Exception.Message}
    if($actual -cnotmatch $Expected){throw "Expected $Expected, observed $actual"}
    $script:count++
}
Test-ReportChange '^MATCHED.*zero baseline' {param($r) $r.code='candidate'}
Test-ReportChange '^INVALID.*mode' {param($r) $r.environment.mode='rendered'}
Test-ReportChange '^INVALID.*cache' {param($r) $r.workload.cache='cold'}
Test-ReportChange '^INVALID.*population' {param($r) $r.workload.population++}
Test-ReportChange '^GROWTH' {param($r) $r.workload.population++} -Growth
Test-ReportChange '^INVALID.*operations' {param($r) $r.workload.operations--}
Test-ReportChange '^INVALID.*useful' {param($r) $r.useful='skipped'}
Test-ReportChange '^FAILED' {param($r) $r.outcome='failed'}
Test-ReportChange '^INCOMPLETE' {param($r) $r.outcome='unavailable'}
Test-ReportChange '^INCOMPLETE' {param($r) $r.checks=0}
Test-ReportChange '^INCOMPLETE' {param($r) $r.metrics.Remove('test/iteration/stats/zero/work')}
Test-ReportChange '^INCOMPLETE' {param($r) $r.evicted=1}
Test-ReportChange '^INVALID schema' {param($r) $r.schema='v0'}
Test-ReportChange '^INVALID' {param($r) $r.metrics['test/iteration/stats/zero/work'].mean='NaN'}
Test-ReportChange '^INCOMPLETE' {param($r) $r.Remove('code')}
foreach($variant in 'missing','partial'){
    $path="$root/$variant.json"
    if($variant -eq 'partial'){'{"schema":' | Set-Content -LiteralPath $path}
    $reason=''
    try {& $compare $Report $path} catch {$reason=$_.Exception.Message}
    if($reason -notmatch '^(INCOMPLETE|INVALID)'){throw "Uncaught $variant"}
    $script:count++
}
"PASS $script:count offline checks $root"
