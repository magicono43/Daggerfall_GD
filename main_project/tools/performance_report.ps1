# Dot-source only from isolated runners, after their normal gates.
function Publish-PerformanceReport([string]$Root,[string]$Stage,$Result,$Wall=$null){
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
    Write-Output "Profile $Stage, $($r.workload.operations) operations, $($r.workload.cache)  $path"
    foreach($key in $r.metrics.Keys){
        $m=$r.metrics[$key]
        Write-Output ('  {0} n={1} {2} mean={3:0.##} median={4:0.##} p95={5:0.##} max={6:0.##}' -f $key,$m.n,$m.unit,$m.mean,$m.median,$m.p95,$m.maximum)
    }
}
