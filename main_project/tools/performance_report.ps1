# Shared performance-v1 checks for live and offline reporting. No work on import.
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

function Write-ProfileView($Report, [string]$Path, [string]$OutputLevel) {
    $work = $Report.workload
    Write-Output "Profile $($work.scenario) $($Report.environment.mode): $($Report.checks) checks, $($work.operations) operations, $($work.cache), $($Report.metrics.Count) metrics  $Path"
    if ($OutputLevel -eq 'Summary') { return }
    foreach ($key in $Report.metrics.Keys) {
        $m = $Report.metrics[$key]
        $total = if ($m.kind -ne 'gauge') { " total=$($m.total)" } else { '' }
        Write-Output "  $key n=$($m.n) $($m.unit) mean=$($m.mean) median=$($m.median) p95=$($m.p95) p99=$($m.p99) max=$($m.maximum)$total"
    }
    if ($OutputLevel -eq 'Full') { Get-Content -LiteralPath $Path -Raw }
}

# Publish only after the launcher's normal gates.
function Publish-PerformanceReport([string]$Root,[string]$Stage,$Result,$Wall=$null,[string]$OutputLevel='Summary'){
    $r=$Result.profile_draft
    if(!$Result.ok -or $r.outcome -cne 'pending' -or $r.checks -ne $Result.count -or $r.workload.scenario -cne $Stage -or !$r.metrics.Count){
        throw "INCOMPLETE missing or truncated profile for $Stage"
    }
    if($Wall){
        foreach($phase in $Wall.process_to_marker_ms.Keys){
            $value=$Wall.process_to_marker_ms[$phase]
            $r.metrics["process/launch/offset/$phase/elapsed"]=@{
                n=1;seen=1;kind='elapsed';unit='ms';total=$value;mean=$value;median=$value;p95=$value;p99=$value;maximum=$value
            }
        }
        foreach($key in $r.metrics.Keys){
            if($key -match '^engine/launch/offset/([^/]+)/elapsed$' -and !$Wall.process_to_marker_ms.Contains($Matches[1])){
                throw "INCOMPLETE missing polled marker $key"
            }
        }
        $r.environment.poll_ms=$Wall.poll_resolution_ms
    }
    $r.environment.engine_sha256=(Get-Content -LiteralPath "$Root/source-identity.json" -Raw | ConvertFrom-Json -AsHashtable).engine_sha256
    $r.outcome='passed'
    $path=Join-Path $Root "$Stage-profile.json"
    $r | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $path -ErrorAction Stop
    $published = Read-ProfileReport $path
    $displayPath = if ($OutputLevel -eq 'Summary') { [IO.Path]::GetFileName($path) } else { $path }
    Write-ProfileView $published $displayPath $OutputLevel
}
