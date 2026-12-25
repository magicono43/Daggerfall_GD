# Offline checks using one saved -Case report and small, isolated counterexamples.
param([Parameter(Mandatory)][string]$Report)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/run_artifacts.ps1"
. "$PSScriptRoot/verification_output.ps1"
. "$PSScriptRoot/performance_report.ps1"
$root = Assert-RunArtifactPath (Join-Path $script:RunArtifactBase "output-$([guid]::NewGuid().ToString('N'))")
New-Item -ItemType Directory -Path $root | Out-Null
$viewer = "$PSScriptRoot/show_verification.ps1"
$compare = "$PSScriptRoot/compare_performance.ps1"
$script:tested = 0

function Test-View([scriptblock]$Command, [string]$Expected, [string]$Rejected='', [string]$Absent='') {
    $lines = [Collections.Generic.List[string]]::new()
    $reason = ''
    try { & $Command | ForEach-Object { $lines.Add([string]$_) } }
    catch { $reason = $_.Exception.Message }
    $text = ($lines -join ' ') + ' ' + $reason
    if (($Rejected -and $reason -cnotmatch $Rejected) -or (!$Rejected -and $reason) -or
        $text -cnotmatch $Expected -or ($Absent -and $text -cmatch $Absent)) {
        throw "Check $($script:tested+1) expected /$Expected/ and error /$Rejected/ in $root. Got $($text.Substring(0,[math]::Min(500,$text.Length)))"
    }
    $script:tested++
}

# A green-looking terminal line cannot override a crash, timeout or script fault.
$header = "Godot Engine v4.7.2.stable`n"
$terminal = 'PERFORMANCE {"case":"report","checks":1,"failures":[]}'
$valid = $header+$terminal
function Read-TestTerminal($Log=$valid,$ExitCode=0,$Errors='',$TimedOut=$false,$Level='Summary') {
    (Read-PerformanceTerminal report performance_cases $Log $Errors $ExitCode $TimedOut $root $Level).checks
}
Test-View { Read-TestTerminal } '^1 '
Test-View { Read-TestTerminal -ExitCode 2 } 'unavailable' '^INCOMPLETE'
Test-View { Read-TestTerminal -TimedOut $true } 'timeout' '^INCOMPLETE'
Test-View { Read-TestTerminal -ExitCode -1 } 'exit=-1' '^FAILED'
Test-View { Read-TestTerminal -Errors 'SCRIPT ERROR: invalid call' } 'exit=0' '^FAILED'
Test-View { Read-TestTerminal "$valid`nERROR: failed" -Level Full } 'exit=0' '^FAILED'
Test-View { Read-TestTerminal $header } 'terminal' '^INCOMPLETE'
Test-View { Read-TestTerminal "$valid`n$terminal" } 'unique' '^INCOMPLETE'
Test-View { Read-TestTerminal ($header+'PERFORMANCE {') } 'malformed' '^INCOMPLETE'
Test-View { Read-TestTerminal ($valid.Replace('"checks":1','"checks":0')) } 'unexpected' '^INCOMPLETE'
Test-View { Read-TestTerminal ($valid.Replace('[]','[{"check":"join","expected":2,"actual":1}]')) } 'join expected=2 actual=1' '^FAILED'
Test-View { (Read-PerformanceTerminal idle source_mechanism_idle_cases ($header+'{"suite":"source-mechanism-idle","ok":true,"checks":2,"failures":[]}') '' 0 $false $root Summary).checks } '^2 '
Test-View { (Read-PerformanceTerminal refine source_mechanism_cases ($header+'MECHANISMS {"checks":3,"failures":[],"out":{}}') '' 0 $false $root Summary).checks } '^3 '

$file = "$root/console.log"
$warning = "WARNING: repeated`n   at: a.gd:10`n"
$raw = "opening`n"+($warning*50)+$warning.Replace('a.gd','b.gd')+((1..7 | ForEach-Object { "WARNING: extra $_`n" }) -join '')+"SCRIPT ERROR: fault`n   at: c.gd:2"
Set-Content -LiteralPath $file -Value $raw -NoNewline
Test-View { & $viewer $file } '(?s)error=1 warning=58.*50x L2\.\.100.*b.gd.*fault.*More occurrences: error=0 warning=4' -Absent 'extra 7'
Test-View { & $viewer $file Detailed } '(?s)extra 7.*c.gd:2'
Test-View { (& $viewer $file Full) -ceq $raw } '^True '
Test-View { & $viewer "$root/absent.json" } 'missing' '^INCOMPLETE'

$file = "$root/result.json"
'{"partial":' | Set-Content -LiteralPath $file
Test-View { & $viewer $file } 'malformed' '^INVALID'
Test-View { & $viewer $file Full } 'partial'
$rows = @(1..100 | ForEach-Object { @{scenario="row-$_";expected=@(1,'x');actual=@(1,'x')} })
$fixture = @{fixture='sample';ok=$true;count=$rows.Count;checks=$rows;observations=@{note='keep'}}
$fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file
Test-View { & $viewer $file } 'checks=100 mismatches=0' -Absent 'row-|PASS'
Test-View { & $viewer $file Detailed } 'row-100 matched=.*observations: note'
$item = @{scenario='saved';status='passed';process_exit=0;expected_assertions=100;result=$fixture;reload_result=$fixture;reload_process_exit=0}
$suite = @{schema=1;mode='headless';suite='sample';status='passed';scenarios=@($item)}
$suite | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath "$root/report.json"
Test-View { & $viewer "$root/report.json" } 'result checks=100.*reload_result checks=100'
$item.reload_process_exit = 1
$suite | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath "$root/report.json"
Test-View { & $viewer "$root/report.json" } 'reload exit=1' '^INCOMPLETE'
$rows[-1].actual = @(1,'X')
$fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file
Test-View { & $viewer $file } 'row-100 expected=\[1,"x"\] actual=\[1,"X"\]' '^INCOMPLETE contradictory'
$fixture.ok = $false
foreach ($row in $rows[0..5]) { $row.actual = 'long'*250 }
$fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file
Test-View { & $viewer $file } '1002 chars.*2 further mismatches.*mismatches=7' '^FAILED' 'row-100'
Test-View { & $viewer $file Detailed } 'row-100 expected=' '^FAILED'
$rows[0].expected = ('a'*800)+'left-end'
$rows[0].actual = ('a'*800)+'right-end'
$fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file
Test-View { & $viewer $file } 'JSON offset 801 expected=.*left-end.*actual=.*right-end' '^FAILED'
$fixture.count++
$fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $file
Test-View { & $viewer $file } 'inventory' '^INCOMPLETE'

# Live publication and offline display must preserve the same report across levels.
$sourceHash = (Get-FileHash -LiteralPath $Report).Hash
$draft = Read-ProfileReport $Report
$draft.outcome = 'pending'
$result = @{profile_draft=$draft;ok=$true;count=$draft.checks}
$wall = @{process_to_marker_ms=@{draw=50};poll_resolution_ms=50}
'{"engine_sha256":"controlled"}' | Set-Content -LiteralPath "$root/source-identity.json"
Test-View { Publish-PerformanceReport $root collector $result } '3 metrics' -Absent 'median='
Test-View { & $viewer "$root/collector-profile.json" Detailed } 'median=.*zero/work'
$draft.outcome = 'pending'
Test-View { Publish-PerformanceReport $root collector $result $wall Full } '(?s)4 metrics.*process/launch/offset/draw/elapsed.*controlled'
Test-View { & $compare $Report $Report } '3 unchanged' -Absent 'zero/work'
Test-View { & $compare $Report $Report -OutputLevel Full } 'zero/work.*zero baseline'
$work = $draft.metrics['test/iteration/stats/zero/work']
$work.n=10; $work.seen=10; $work.maximum=2; $work.p95=2; $work.p99=2; $work.total=10; $work.mean=1
$draft | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath "$root/before.json"
$work.median=1
$draft | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath "$root/after.json"
Test-View { & $compare "$root/before.json" "$root/after.json" } '3 unchanged.*zero/work.*median 0->1' -Absent 'draw/elapsed'
Test-View { & $compare "$root/before.json" "$root/after.json" -OutputLevel Detailed } 'zero/work.*mean 1->1.*median 0->1' -Absent 'draw/elapsed'
$work.seen++
$draft | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath "$root/partial.json"
Test-View { & $viewer "$root/partial.json" } 'truncated metric' '^INCOMPLETE'
Test-View { & $compare "$root/before.json" "$root/partial.json" } 'truncated metric' '^INCOMPLETE' 'MATCHED'
if ($sourceHash -cne (Get-FileHash -LiteralPath $Report).Hash) { throw 'Source report changed' }
"PASS $script:tested offline output checks $root"
