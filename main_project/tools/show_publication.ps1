param(
    [Parameter(Mandatory,Position=0)][string]$Result,
    [switch]$AsObject
)
# Offline inspection of raw launch observations. No catalog values or file paths in output.
$ErrorActionPreference='Stop'
if(!(Test-Path -LiteralPath $Result -PathType Leaf)){throw 'INCOMPLETE missing launch result'}
try {$report=Get-Content -LiteralPath $Result -Raw | ConvertFrom-Json -AsHashtable}
catch {throw 'INVALID malformed launch result'}
if($report.fixture -cne 'launch-audit-v1'){throw 'INVALID expected a raw launch audit result'}
if($report.ok -isnot [bool]){throw 'INCOMPLETE missing launch status'}
if(!$report.ok){throw 'FAILED launch checks'}
if(!$report.count -or $report.checks.Count -ne $report.count){throw 'INCOMPLETE launch assertions'}
if($report.display -isnot [string] -or !$report.display -or $report.engine -isnot [Collections.IDictionary]){throw 'INCOMPLETE engine identity'}
if($report.stage -cnotin @('stock','fresh','saved','saved-miss','setup-hit')){throw 'INVALID expected a stock preparation or published stock launch'}
function Assert-PublicationNumber($Value){
    if(($Value -isnot [long] -and $Value -isnot [int]) -or $Value -lt 0){throw 'INCOMPLETE invalid or absent validator measurement'}
}
$o=$report.observations
if($report.stage -eq 'stock'){
    $costs=$o.setup_preparation
    $totals=$o.stock.actual
}else{
    $costs=$o.menu_preparation
    $totals=@($o.domains,$o.resources,$o.records)
}
if($totals.Count -ne 3){throw 'INCOMPLETE stock identity'}
foreach($n in $totals){Assert-PublicationNumber $n}
Assert-PublicationNumber $costs.prepare_usec
if(!$totals[0] -or $costs.validators -isnot [Collections.IDictionary] -or $costs.validators.Count -ne $totals[0]){
    throw 'INCOMPLETE validator set'
}
if($costs.cache -isnot [Collections.IDictionary]){throw 'INCOMPLETE cache observations'}
$hits=foreach($domain in 'geography.inputs','layout.inputs'){
    $hit=$costs.cache[$domain].hit
    if($hit -isnot [bool]){throw 'INCOMPLETE cache observation'}
    $hit
}
$rows=foreach($name in $costs.validators.Keys){
    if($name -cnotmatch '^[a-z0-9][a-z0-9._-]*$'){throw 'INVALID domain'}
    $v=$costs.validators[$name]
    if($v -isnot [Collections.IDictionary]){throw 'INCOMPLETE validator measurements'}
    foreach($field in 'copy_usec','validate_usec','release_usec'){Assert-PublicationNumber $v[$field]}
    $inputCounts=$v.supplied
    if($v.Contains('supplied') -or $v.Contains('count_usec')){
        if($inputCounts -isnot [Collections.IDictionary]){throw 'INCOMPLETE input counts'}
        Assert-PublicationNumber $v.count_usec
        foreach($field in 'resources','records','requested_targets'){Assert-PublicationNumber $inputCounts[$field]}
        if(!$inputCounts.Contains('declared_domains')){throw 'INCOMPLETE declaration'}
        if($null -ne $inputCounts.declared_domains){Assert-PublicationNumber $inputCounts.declared_domains}
    }
    [pscustomobject]@{
        Validator=$name
        Project_us=$v.copy_usec
        Validate_us=$v.validate_usec
        Release_us=$v.release_usec
        Domains=if($null -eq $inputCounts){'n/a'}else{$inputCounts.declared_domains ?? 'all'}
        Targets=$inputCounts.requested_targets ?? 'n/a'
        Resources=$inputCounts.resources ?? 'n/a'
        Records=$inputCounts.records ?? 'n/a'
        Count_us=$v.count_usec ?? 'n/a'
    }
}
$rows=@($rows | Sort-Object Project_us -Descending)
$mode=if($report.display -ceq 'headless'){'headless'}else{'rendered'}
$version=$report.engine
foreach($field in 'major','minor','patch'){Assert-PublicationNumber $version[$field]}
$summary=[pscustomobject]@{
    Stage=$report.stage; Mode=$mode; Engine="$($version.major).$($version.minor).$($version.patch)"
    Stock=$totals; GeographyHit=$hits[0]; LayoutHit=$hits[1]; Prepare_us=$costs.prepare_usec; Rows=$rows
}
if($AsObject){return $summary}
"Godot $($summary.Engine) $mode stage=$($report.stage) domains/resources/records $($totals -join '/')"
"Geography/layout hits $($hits -join '/')   DATA prepare $($costs.prepare_usec) us"
"Domains declared, targets requested (including duplicates and missing), resources/records supplied. Reads unmeasured. n/a = unavailable."
$rows | Format-Table -AutoSize | Out-String -Width 180
