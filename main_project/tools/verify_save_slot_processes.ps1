param(
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64.exe',
    [int]$TimeoutSeconds=60
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run="$project/tests/.runs/save-slot-process-$([Guid]::NewGuid().ToString('N'))"
New-Item -ItemType Directory -Force $run | Out-Null
. "$PSScriptRoot/assertion_values.ps1"
$inventory=Get-Content "$project/tests/save_slot_boundaries.json" -Raw | ConvertFrom-Json
if($inventory.schema -cne 'save-slot-boundaries-v1') {throw 'Unknown protocol inventory'}
$checks=[Collections.Generic.List[object]]::new()
$children=[Collections.Generic.List[object]]::new()
$report=[ordered]@{schema='save-slot-process-report-v1';status='incomplete';checks=$checks;source=@{};limits='Real Windows local-process interruption/reopen and sharing locks. Controlled transport, no gameplay reconstruction, physical power-cut/network/removable-drive/export qualification.'}
foreach($path in @('scripts/save/publication_catalog.gd','scripts/save/generation_bundle.gd','scripts/save/bounded_json.gd','scripts/save/stored_zip.gd','scripts/item/identity_allocator.gd','scripts/startup/storage_adapter.gd','native/storage/bin/storage_windows.dll','tests/save_slot_process.gd','tests/save_slot_boundaries.json','tools/verify_save_slot_processes.ps1')) {$report.source[$path]=(Get-FileHash -LiteralPath "$project/$path" -Algorithm SHA256).Hash}
function Start-Child([string]$Name,[string]$Sandbox,[string]$Action,[string]$Boundary='', $Expected=$null,[bool]$Commit=$true,[bool]$Cleanup=$true) {
    New-Item -ItemType Directory -Force $Sandbox | Out-Null
    $fixture=@{sandbox=$Sandbox.Replace('\','/');action=$Action;boundary=$Boundary;commit=$Commit;cleanup=$Cleanup}
    if($null -ne $Expected) {$fixture.expected=$Expected}
    $file="$run/$Name.fixture.json"
    $fixture | ConvertTo-Json -Depth 50 | Set-Content -LiteralPath $file
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Godot
    $start.UseShellExecute=$false
    $start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true
    $start.RedirectStandardError=$true
    foreach($argument in @('--headless','--path',$project,'--script','res://tests/save_slot_process.gd','--',"--slot-process=$file")) {$start.ArgumentList.Add($argument)}
    $start.Environment['APPDATA']="$Sandbox/roaming"
    $start.Environment['LOCALAPPDATA']="$Sandbox/local"
    $child=[Diagnostics.Process]::new()
    $child.StartInfo=$start
    if(!$child.Start()) {throw 'Could not start owned protocol child'}
    $entry=@{process=$child;stdout=$child.StandardOutput.ReadToEndAsync();stderr=$child.StandardError.ReadToEndAsync();name=$Name;root=$Sandbox;action=$Action}
    $children.Add($entry)
    return $entry
}
function Join-Child($Entry,[switch]$Interrupted) {
    $child=$Entry.process
    if(!$child.WaitForExit($TimeoutSeconds*1000)) {$child.Kill($true);$child.WaitForExit();throw "Owned child timeout $($Entry.name)"}
    $Entry.stdout.GetAwaiter().GetResult() | Set-Content "$run/$($Entry.name).stdout.log"
    $Entry.stderr.GetAwaiter().GetResult() | Set-Content "$run/$($Entry.name).stderr.log"
    if($Interrupted) {return}
    if($child.ExitCode -ne 0 -or !(Test-Path "$($Entry.root)/result.json")) {throw "Child failed $($Entry.name); see $run"}
    $result=Get-Content "$($Entry.root)/result.json" -Raw | ConvertFrom-Json
    if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or $result.display -cne 'headless') {throw 'Wrong protocol engine or display'}
    $expected=if($Entry.action -eq 'reopen') {@('Windows lease acquired','authority recovers','fresh reopen exact authority','fresh reopen selected payloads complete','fresh reopen no pending mutation','unrelated bytes preserved')} else {@('Windows lease acquired','authority recovers','mutation commitment','cleanup outcome')}
    if($Entry.action -eq 'sequence') {$expected+=@('sequence publications commit','three permanent append slots','durable sequence after earlier deletion')}
    if(!$result.ok -or $result.count -ne $expected.Count -or @(Compare-Object $expected @($result.checks.scenario) -CaseSensitive).Count -or !(Test-ScriptDiagnostics @("$run/$($Entry.name).stdout.log","$run/$($Entry.name).stderr.log") 'save-slot-process' $result)) {throw "Incomplete/failed protocol child $($Entry.name); see $run"}
    Copy-Item -LiteralPath "$($Entry.root)/result.json" -Destination "$run/$($Entry.name).result.json"
    return $result
}
function Seed-Copy([string]$Sandbox) {
    New-Item -ItemType Directory -Force "$Sandbox/user" | Out-Null
    Copy-Item -LiteralPath "$run/seed/user/saves" -Destination "$Sandbox/user/saves" -Recurse
}
try {
    $seed=Start-Child 'seed' "$run/seed" 'seed'
    $baseline=Join-Child $seed
    $checks.Add(@{scenario='seed';assertions=$baseline.count})
    foreach($action in @('rename','delete','append')) {
        foreach($boundary in $inventory.$action) {
            $name="$action-$boundary"
            $sandbox="$run/$name"
            Seed-Copy $sandbox
            $writer=Start-Child "write-$name" $sandbox $action $boundary
            $deadline=[DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
            while(!(Test-Path "$sandbox/ready.json")) {
                if($writer.process.HasExited -or [DateTime]::UtcNow -gt $deadline) {Join-Child $writer;throw "Missing boundary $name"}
                Start-Sleep -Milliseconds 40
            }
            $ready=Get-Content "$sandbox/ready.json" -Raw | ConvertFrom-Json
            if($ready.boundary -cne $boundary -or (Test-Path "$sandbox/outcome.json")) {throw 'Wrong boundary or false pre-acknowledgement outcome'}
            $writer.process.Kill($true)
            Join-Child $writer -Interrupted
            $expected=if($boundary -in $inventory.new_authority) {$ready.next} else {$ready.old}
            $reopen=Start-Child "reopen-$name" $sandbox 'reopen' '' $expected
            $result=Join-Child $reopen
            $checks.Add(@{scenario=$name;assertions=$result.count;revision=$expected.revision})
            Write-Output "PASS $name"
        }
    }
    foreach($action in @('rename','delete','append')) {
        $sandbox="$run/locked-$action"
        Seed-Copy $sandbox
        $lock=[IO.File]::Open("$sandbox/user/saves/catalog.json",[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        try {$result=Join-Child (Start-Child "locked-$action" $sandbox $action '' $null $false $true)} finally {$lock.Dispose()}
        $reopened=Join-Child (Start-Child "locked-$action-reopen" $sandbox 'reopen' '' $baseline.catalog)
        $checks.Add(@{scenario="Windows catalog sharing lock $action";assertions=$result.count+$reopened.count})
    }
    $sandbox="$run/locked-delete-cleanup"
    Seed-Copy $sandbox
    $oldFile=@($baseline.catalog.slots.PSObject.Properties)[0].Value.file
    $lock=[IO.File]::Open("$sandbox/user/saves/$oldFile",[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {$result=Join-Child (Start-Child 'locked-delete-cleanup' $sandbox 'delete' '' $null $true $false)} finally {$lock.Dispose()}
    if(!(Test-Path "$sandbox/user/saves/$oldFile")) {throw 'Locked bytes disappeared'}
    $reopened=Join-Child (Start-Child 'locked-delete-retry' $sandbox 'reopen' '' $result.catalog)
    if(Test-Path "$sandbox/user/saves/$oldFile") {throw 'Reopen did not retry cleanup'}
    $checks.Add(@{scenario='Windows delete cleanup failure and reopen retry';assertions=$result.count+$reopened.count})
    $sandbox="$run/numbering-restart"
    Seed-Copy $sandbox
    $sequence=Join-Child (Start-Child 'three-success-sequence' $sandbox 'sequence')
    $reopened=Join-Child (Start-Child 'three-success-reopen' $sandbox 'reopen' '' $sequence.catalog)
    $checks.Add(@{scenario='three-success append and earlier deletion reopen';assertions=$sequence.count+$reopened.count})
    $continued=Join-Child (Start-Child 'restart-append' $sandbox 'append')
    if($continued.catalog.quick.'1'.number -cne '4' -or @($continued.catalog.slots.PSObject.Properties).Count -ne 3) {throw 'Restart reused append number or lost retained slots'}
    $reopened=Join-Child (Start-Child 'restart-append-reopen' $sandbox 'reopen' '' $continued.catalog)
    $checks.Add(@{scenario='fresh-process append advances to four';assertions=$continued.count+$reopened.count})
    $sandbox="$run/legacy-v1"
    Seed-Copy $sandbox
    $legacy=Get-Content "$sandbox/user/saves/catalog.json" -Raw | ConvertFrom-Json
    $legacy.schema='save-catalog-v1'
    $legacy.PSObject.Properties.Remove('sequence')
    $legacy | ConvertTo-Json -Depth 45 | Set-Content "$sandbox/user/saves/catalog.json"
    $legacyWitness=Get-Content "$sandbox/user/saves/intent.json" -Raw | ConvertFrom-Json
    $legacyWitness.next=$legacy
    $legacyWitness | ConvertTo-Json -Depth 50 | Set-Content "$sandbox/user/saves/intent.json"
    $legacyResult=Join-Child (Start-Child 'legacy-v1-reopen' $sandbox 'reopen' '' $legacy)
    $checks.Add(@{scenario='legacy v1 catalog and witness compatibility';assertions=$legacyResult.count})
    foreach($path in $report.source.Keys) {if((Get-FileHash -LiteralPath "$project/$path" -Algorithm SHA256).Hash -cne $report.source[$path]) {throw 'Protocol source changed during execution'}}
    $expectedCourses=@($inventory.courses)
    foreach($action in @('rename','delete','append')) {foreach($boundary in $inventory.$action) {$expectedCourses+="$action-$boundary"}}
    if($checks.Count -ne $expectedCourses.Count -or @($checks.scenario | Select-Object -Unique).Count -ne $checks.Count -or @(Compare-Object $expectedCourses @($checks.scenario) -CaseSensitive).Count) {throw 'Incomplete protocol course inventory'}
    $report.status='passed'
    Write-Output "PASS $($checks.Count) exact protocol courses; $run"
} finally {
    foreach($entry in $children) {if(!$entry.process.HasExited) {$entry.process.Kill($true);$entry.process.WaitForExit()}}
    $report | ConvertTo-Json -Depth 55 | Set-Content "$run/report.json"
}
