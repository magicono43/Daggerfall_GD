# Offline, PowerShell 7. No project or engine startup. Exceptions are non-green.
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [switch]$Growth,
    [ValidateSet('Summary','Detailed','Full')][string]$OutputLevel='Summary'
)
$ErrorActionPreference='Stop'

. "$PSScriptRoot/performance_report.ps1"

$a=Read-ProfileReport $Baseline
$b=Read-ProfileReport $Candidate
$differences=@()
foreach($group in 'environment','workload'){
    foreach($field in @($a[$group].Keys)+@($b[$group].Keys) | Sort-Object -CaseSensitive -Unique){
        if($Growth -and $group -eq 'workload' -and $field -eq 'population'){continue}
        $left=$a[$group][$field] | ConvertTo-Json -Compress
        $right=$b[$group][$field] | ConvertTo-Json -Compress
        if($left -cne $right){$differences+="$group.$field $left -> $right"}
    }
}
if($Growth -and ($a.workload.population -eq $b.workload.population -or $a.code -cne $b.code)){throw 'INVALID growth needs different populations and the same code'}
if($differences.Count){throw ('INVALID mismatch '+($differences -join ', '))}
if($a.useful -cne $b.useful -or $a.checks -ne $b.checks){throw 'INVALID useful outcome or check count differs'}
$lines=[Collections.Generic.List[string]]::new()
$unchanged=0
$zeroBaseline=0
foreach($name in @($a.metrics.Keys)+@($b.metrics.Keys) | Sort-Object -CaseSensitive -Unique){
    $x=$a.metrics[$name]
    $y=$b.metrics[$name]
    if(!$x -or !$y){throw "INCOMPLETE missing metric $name"}
    if($x.kind -cne $y.kind -or $x.unit -cne $y.unit -or $x.n -ne $y.n){throw "INVALID metric units, kind or sample counts $name"}
    $stats=@('mean','median','p95','p99','maximum')
    if($x.kind -ne 'gauge'){$stats+=@('total')}
    # Validate every metric before emitting anything. Only fold exact matches.
    $changed = @($stats | Where-Object { $x[$_] -ne $y[$_] -or $y[$_] -ne $x[$_] })
    if ($x.mean -eq 0) { $zeroBaseline++ }
    if (!$changed.Count) {
        $unchanged++
        if ($OutputLevel -ne 'Full') { continue }
    }
    if ($OutputLevel -eq 'Summary') { $stats=$changed }
    $cells=foreach($field in $stats){
        $delta=$y[$field]-$x[$field]
        $relative=if($x[$field] -eq 0){'n/a (zero baseline)'}else{'{0:+0.00;-0.00;0}%' -f (100*$delta/[math]::Abs([double]$x[$field]))}
        if ($OutputLevel -eq 'Summary') {
            '{0} {1}->{2} ({3})' -f $field,$x[$field],$y[$field],$relative
        } else {
            '{0} {1}->{2} ({3}, {4})' -f $field,$x[$field],$y[$field],$delta,$relative
        }
    }
    $lines.Add("$name n=$($x.n) $($x.unit)  "+($cells -join '  '))
}
$kind=if($Growth){'GROWTH (population only)'}else{'MATCHED'}
$codes = if ($OutputLevel -eq 'Summary' -and $a.code -ceq $b.code) { "same code $($a.code)" } else { "$($a.code) -> $($b.code)" }
"$kind $($a.workload.scenario) $($a.environment.mode) $($a.workload.population)->$($b.workload.population)  $codes"
'Timing advisory only. One pair cannot establish significance. Below 100 samples p99 is the maximum.'
if ($OutputLevel -ne 'Full') {
    $note = if ($zeroBaseline) { ", $zeroBaseline with zero baseline mean" } else { '' }
    "$($a.checks) checks, $($a.metrics.Count) metrics, $unchanged unchanged$note. Use -OutputLevel Full for all fields."
}
$lines
