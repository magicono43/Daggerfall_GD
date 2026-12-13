# Offline, PowerShell 7. No project or engine startup. Exceptions are non-green.
param(
    [Parameter(Mandatory)][string]$Baseline,
    [Parameter(Mandatory)][string]$Candidate,
    [switch]$Growth
)
$ErrorActionPreference='Stop'

function Assert-ProfileNumber($Value,[string]$Field,[switch]$Whole){
    if($Value -isnot [long] -and $Value -isnot [double] -and $Value -isnot [int]){throw "INVALID number $Field"}
    if(![double]::IsFinite($Value) -or ($Whole -and ($Value -lt 0 -or [math]::Truncate([double]$Value) -ne $Value))){throw "INVALID range $Field"}
}

function Assert-ProfileFields($Map,[string[]]$Names){
    if($Map -isnot [Collections.IDictionary]){throw 'INVALID expected object'}
    foreach($field in $Names){
        if(!$Map.Contains($field) -or $null -eq $Map[$field] -or [string]::IsNullOrWhiteSpace($Map[$field])){throw "INCOMPLETE missing $field"}
    }
}

function Read-ProfileReport([string]$Path){
    if(!(Test-Path -LiteralPath $Path -PathType Leaf)){throw "INCOMPLETE missing report $Path"}
    try {$r=Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable -Depth 32 -NoEnumerate}
    catch {throw "INVALID malformed report $Path"}
    Assert-ProfileFields $r @('schema','outcome')
    if($r.schema -cne 'performance-v1'){throw "INVALID schema $($r.schema)"}
    if($r.outcome -ceq 'failed'){throw "FAILED behavioral assertions in $Path"}
    if($r.outcome -cne 'passed'){throw "INCOMPLETE outcome $($r.outcome)"}
    Assert-ProfileFields $r @('environment','workload','code','useful','checks','metrics','errors','evicted')
    Assert-ProfileFields $r.environment @('engine','mode','renderer','driver','size','vsync','fps_cap','tick_hz')
    Assert-ProfileFields $r.workload @('scenario','fixture','input','seed','data','mods','population','cache','pacing','capture','warmup','operations')
    foreach($value in @($r.code,$r.useful,$r.environment.engine,$r.environment.renderer,$r.environment.driver,$r.environment.size,
        $r.workload.scenario,$r.workload.fixture,$r.workload.input,$r.workload.seed,$r.workload.data,$r.workload.mods,$r.workload.cache,$r.workload.pacing,$r.workload.capture)){
        if($value -isnot [string]){throw 'INVALID identity'}
    }
    Assert-ProfileNumber $r.environment.vsync 'vsync'
    foreach($field in 'checks','errors','evicted'){Assert-ProfileNumber $r[$field] $field -Whole}
    foreach($field in 'population','operations','warmup'){Assert-ProfileNumber $r.workload[$field] $field -Whole}
    foreach($field in 'fps_cap','tick_hz'){Assert-ProfileNumber $r.environment[$field] $field -Whole}
    if($r.environment.mode -cnotin @('headless','rendered') -or !$r.environment.tick_hz){throw 'INVALID mode or tick rate'}
    if(!$r.checks -or !$r.workload.operations -or $r.errors -or $r.evicted){throw 'INCOMPLETE empty, invalid or truncated window'}
    if($r.metrics -isnot [Collections.IDictionary] -or !$r.metrics.Count){throw 'INCOMPLETE missing metrics'}
    foreach($name in $r.metrics.Keys){
        $m=$r.metrics[$name]
        Assert-ProfileFields $m @('unit','kind','seen','n','mean','median','p95','p99','maximum')
        if($m.unit -isnot [string] -or $m.kind -cnotin @('elapsed','inclusive','exclusive','work','gauge') -or !$name.EndsWith('/'+$m.kind)){throw "INVALID metric $name"}
        foreach($field in 'seen','n'){Assert-ProfileNumber $m[$field] $field -Whole}
        if(!$m.n -or $m.seen -ne $m.n){throw "INCOMPLETE truncated metric $name"}
        foreach($field in 'mean','median','p95','p99','maximum'){Assert-ProfileNumber $m[$field] $field}
        if($m.mean -gt $m.maximum+0.000001 -or $m.median -gt $m.p95 -or $m.p95 -gt $m.p99 -or $m.p99 -gt $m.maximum){throw "INVALID distribution $name"}
        if($m.kind -ne 'gauge'){
            Assert-ProfileNumber $m.total 'total'
            if($m.median -lt 0 -or $m.total -lt 0 -or [math]::Abs($m.total/$m.n-$m.mean) -gt 0.000001){throw "INVALID total $name"}
        }
    }
    return $r
}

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
$lines=@()
foreach($name in @($a.metrics.Keys)+@($b.metrics.Keys) | Sort-Object -CaseSensitive -Unique){
    $x=$a.metrics[$name]
    $y=$b.metrics[$name]
    if(!$x -or !$y){throw "INCOMPLETE missing metric $name"}
    if($x.kind -cne $y.kind -or $x.unit -cne $y.unit -or $x.n -ne $y.n){throw "INVALID metric units, kind or sample counts $name"}
    $stats=if($x.kind -eq 'work'){@('total','mean','maximum')}else{@('mean','median','p95','p99','maximum')}
    if($x.kind -notin @('gauge','work')){$stats+=@('total')}
    $cells=foreach($field in $stats){
        $delta=$y[$field]-$x[$field]
        $relative=if($x[$field] -eq 0){'n/a (zero baseline)'}else{'{0:+0.00;-0.00;0}%' -f (100*$delta/[math]::Abs([double]$x[$field]))}
        '{0} {1:0.###}->{2:0.###} ({3:+0.###;-0.###;0}, {4})' -f $field,$x[$field],$y[$field],$delta,$relative
    }
    $lines+="$name n=$($x.n) $($x.unit)  "+($cells -join '  ')
}
$kind=if($Growth){'GROWTH (population only)'}else{'MATCHED'}
"$kind $($a.workload.scenario) $($a.environment.mode) $($a.workload.population)->$($b.workload.population)  $($a.code) -> $($b.code)"
'Timing advisory only. One pair cannot establish significance. Below 100 samples p99 is the maximum.'
$lines
