# Inspect one retained artifact. Never launch a runner or qualify a run from a file.
param(
    [Parameter(Mandatory)][string]$Path,
    [ValidateSet('Summary','Detailed','Full')][string]$OutputLevel='Summary'
)
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $Path -PathType Leaf)) { throw "INCOMPLETE missing evidence: $Path" }
if ($OutputLevel -eq 'Full') { Get-Content -LiteralPath $Path -Raw; return }
. "$PSScriptRoot/verification_output.ps1"
if ($Path -like '*.log') {
    Write-VerificationLog $Path $OutputLevel
    return
}
. "$PSScriptRoot/assertion_values.ps1"

function Write-CheckView($Result, [string]$Label) {
    if ($Result.ok -isnot [bool] -or $Result.checks -isnot [array] -or
        $Result.count -isnot [long] -or $Result.count -lt 1 -or $Result.count -ne $Result.checks.Count) {
        throw "INCOMPLETE invalid assertion inventory: $Label"
    }
    $mismatches = 0
    foreach ($row in $Result.checks) {
        if (!$row.scenario -or !$row.PSObject.Properties['expected'] -or !$row.PSObject.Properties['actual']) {
            throw "INCOMPLETE missing assertion fields: $Label"
        }
        if (!(Test-AssertionValue $row.expected $row.actual)) {
            $mismatches++
            if ($mismatches -le 5 -or $OutputLevel -eq 'Detailed') {
                "$Label / $($row.scenario) $(Format-VerificationMismatch $row.expected $row.actual $OutputLevel)"
                if ($row.detail) { "  detail=$(Format-VerificationValue $row.detail $OutputLevel)" }
            }
        } elseif ($OutputLevel -eq 'Detailed') {
            "$Label / $($row.scenario) matched=$(Format-VerificationValue $row.actual $OutputLevel)"
        }
    }
    if ($mismatches -gt 5 -and $OutputLevel -eq 'Summary') { "$($mismatches-5) further mismatches. Use -OutputLevel Detailed." }
    "$Label checks=$($Result.count) mismatches=$mismatches recorded_ok=$($Result.ok)"
    if ($Result.observations.failure) { "  failure=$(Format-VerificationValue $Result.observations.failure $OutputLevel)" }
    if ($OutputLevel -eq 'Detailed' -and $Result.observations) {
        "  observations: $($Result.observations.PSObject.Properties.Name -join ', ')"
    }
    if ($mismatches -and $Result.ok) { throw "INCOMPLETE contradictory check results: $Label" }
}

try {
    $report = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -NoEnumerate -Depth 100
} catch { throw "INVALID malformed report: $Path. Use -OutputLevel Full to inspect the original." }
if ($report.schema -ceq 'performance-v1') {
    . "$PSScriptRoot/performance_report.ps1"
    Write-ProfileView (Read-ProfileReport $Path) $Path $OutputLevel
} elseif ($report.schema -eq 1 -and $report.PSObject.Properties['scenarios']) {
    "Recorded suite $($report.suite) $($report.mode) status=$($report.status) fixture=$($report.fixture) engine=$($report.engine) revision=$($report.build.source_revision)"
    if ($report.inputs) { "Inputs: $(Format-VerificationValue $report.inputs $OutputLevel)" }
    if ($report.error) { "Runner error: $($report.error)" }
    $incomplete = $report.scenarios -isnot [array] -or !$report.scenarios.Count -or $report.error
    foreach ($case in $report.scenarios) {
        "$($case.scenario) status=$($case.status) exit=$($case.process_exit) expected_checks=$($case.expected_assertions) $($case.reason)"
        if ($case.reload_result -or $case.PSObject.Properties['reload_process_exit']) {
            "  reload exit=$($case.reload_process_exit)"
            if (!$case.reload_result -or $null -eq $case.reload_process_exit -or $case.reload_process_exit -ne 0) {
                $incomplete = $true
            }
        }
        foreach ($field in 'result','reload_result') {
            if ($null -ne $case.$field) {
                Write-CheckView $case.$field "$($case.scenario)/$field"
                if (!$case.$field.ok) { $incomplete = $true }
            }
        }
        if ($case.status -cne 'passed' -or $null -eq $case.process_exit -or $case.process_exit -ne 0 -or
            !$case.result -or $case.expected_assertions -ne $case.result.count) { $incomplete = $true }
    }
    if ($report.status -ceq 'failed') { throw "FAILED suite: $Path" }
    if ($report.status -cne 'passed' -or $incomplete) { throw "INCOMPLETE suite: $Path" }
} elseif ($report.PSObject.Properties['ok']) {
    # An owner result alone has no final launcher exit, source guard or diagnostic verdict.
    "Fixture only: $($report.fixture) $($report.stage) $($report.engine.string) $($report.display)"
    Write-CheckView $report 'result'
    if (!$report.ok) { throw "FAILED fixture: $Path" }
} else { throw "INCOMPLETE unrecognized report: $Path. Use -OutputLevel Full." }
