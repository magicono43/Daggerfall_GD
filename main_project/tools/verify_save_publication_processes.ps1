param(
    [string]$ClassicSource,
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=240
)
$ErrorActionPreference='Stop'
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run="$project/tests/.runs/save-publication-process-$([Guid]::NewGuid().ToString('N'))"
$runtime="$run/project"
New-Item -ItemType Directory -Force $runtime | Out-Null
$children=[Collections.Generic.List[object]]::new()
$childActions=@{}
$checks=[Collections.Generic.List[object]]::new()
$report=[ordered]@{schema='save-publication-process-report-v1';status='incomplete';checks=$checks;source=@{};limits='Owned Windows local-process termination only; no physical power cut, removable/network filesystem or export qualification.'}
$priorRoaming=$env:APPDATA
$priorLocal=$env:LOCALAPPDATA
$sourceGuards=[Collections.Generic.List[object]]::new()
. "$PSScriptRoot/actor_fixture.ps1"
. "$PSScriptRoot/item_construction_fixture.ps1"
. "$PSScriptRoot/assertion_values.ps1"
$env:APPDATA="$run/roaming"
$env:LOCALAPPDATA="$run/local"
New-Item -ItemType Directory -Force $env:APPDATA,$env:LOCALAPPDATA | Out-Null
function Copy-Resources([string]$Source,[string]$Destination) {
    New-Item -ItemType Directory -Force $Destination | Out-Null
    foreach($entry in Get-ChildItem -LiteralPath $Source) {
        if($entry.PSIsContainer) {
            if($entry.Name -in @('.runs','.godot','.toolchain','.zig-cache','zig-out','tools')) { continue }
            Copy-Resources $entry.FullName "$Destination/$($entry.Name)"
        } elseif($entry.Extension -notin @('.pdb','.lib')) { Copy-Item -LiteralPath $entry.FullName -Destination "$Destination/$($entry.Name)" }
    }
}
function Start-Case([string]$Name,[string]$Sandbox,[string]$Action,[string]$Boundary='', $Expected=$null) {
    New-Item -ItemType Directory -Force $Sandbox | Out-Null
    $fixture=@{sandbox=$Sandbox.Replace('\','/');mode='save-publication';fixture='save-publication-process-v1';classic_source=$ClassicSource;inputs=@{};process_action=$Action;checkpoint=$Boundary}
    if($null -ne $Expected) { $fixture.expected_catalog=$Expected }
    $file="$run/$Name.fixture.json"
    $fixture | ConvertTo-Json -Depth 40 | Set-Content -LiteralPath $file
    $args=@('--headless','--path',$runtime,'--max-fps','60','--quit-after','18000','--',"--startup-fixture=$file") | ForEach-Object { '"'+$_+'"' }
    $child=Start-Process -FilePath $Godot -ArgumentList $args -WindowStyle Hidden -PassThru -RedirectStandardOutput "$run/$Name.stdout.log" -RedirectStandardError "$run/$Name.stderr.log"
    $children.Add($child)
    $childActions[$child.Id]=$Action
    return $child
}
function Wait-Case($Child,[string]$Name,[string]$Sandbox) {
    if(!$Child.WaitForExit($TimeoutSeconds*1000)) { $Child.Kill(); $Child.WaitForExit(); throw "Owned child timed out: $Name" }
    if($Child.ExitCode -ne 0 -or !(Test-Path -LiteralPath "$Sandbox/result.json")) { throw "Child failed: $Name; see $run" }
    $result=Get-Content -LiteralPath "$Sandbox/result.json" -Raw | ConvertFrom-Json
    $common=@('normal full composition publishes','recovery precedes consumers','real CORE enters controlled mode','real ITEM captured possession')
    $expected=switch($childActions[$Child.Id]) {
        'seed' {$common+@('process publication commits')}
        'reopen' {$common+@('fresh process exact authority','fresh process no staged slot','fresh process no pending write')}
        'blocked_replace' {$common+@('Windows sharing lock rejects actual replacement','Windows sharing lock preserves authority','Windows sharing lock outcome settled')}
        'locked_cleanup' {$common+@('Windows locked cleanup still commits','Windows locked cleanup warns')}
        'blocked_startup' {@('startup storage recovery blocks consumers','startup recovery reason classified')}
        default {throw "Uninventoried child mode: $Name"}
    }
    $actual=@($result.checks.scenario)
    if(!$result.ok -or $result.fixture -cne 'save-publication-process-v1' -or $result.count -ne $expected.Count -or $actual.Count -ne $expected.Count -or @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count) {throw "Incomplete/failed child inventory: $Name"}
    if($result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or $result.display -cne 'headless') {throw "Wrong engine/entry point: $Name"}
    if(!(Test-ScriptDiagnostics @("$run/$Name.stdout.log","$run/$Name.stderr.log") 'save-publication' $result)) { throw "Child script/lifetime diagnostics: $Name" }
    Copy-Item -LiteralPath "$Sandbox/result.json" -Destination "$run/$Name.result.json"
    return $result
}
try {
    if(!$ClassicSource -or !(Test-Path -LiteralPath $ClassicSource -PathType Container)) { throw 'An explicit read-only classic source is required.' }
    $report.classic_before=@{}
    $names=@(Get-ActorSourceNames)+@(Get-ItemConstructionSourceNames)+@('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','TEXT.RSC')
    $context=Get-Content "$project/content/layouts/dungeon_context.json" -Raw | ConvertFrom-Json
    $locations=Get-Content "$project/tests/location_source_observation.json" -Raw | ConvertFrom-Json
    $names+=@($context.resource_sources.file)+@($locations.resource_sources.file)
    foreach($name in ($names | Sort-Object -Unique)) {
        $path=Join-Path $ClassicSource $name
        $sourceGuards.Add([IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read))
        $report.classic_before[$name]=(Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    }
    $inventory=Get-Content "$project/tests/save_publication_boundaries.json" -Raw | ConvertFrom-Json
    if($inventory.schema -cne 'save-publication-boundaries-v1') { throw 'Unknown boundary inventory' }
    $report.head=(& git -C $project rev-parse HEAD)
    $report.working_tree=@(& git -C $project status --short)
    foreach($path in @('scripts/save','scripts/startup','scripts/session','content/text/save_publication.csv','content/text/save_publication.csv.import','tests/save_publication_cases.gd','tests/save_publication_boundaries.json','tests/save_publication_inventory.json','project.godot','native/storage/storage_windows.cpp','native/storage/bin/storage_windows.dll','tools/verify_save_publication_processes.ps1')) {
        $source=Join-Path $project $path
        $files=if(Test-Path -LiteralPath $source -PathType Container) { Get-ChildItem -LiteralPath $source -File -Recurse } else { Get-Item -LiteralPath $source }
        foreach($file in $files) { $report.source[[IO.Path]::GetRelativePath($project,$file.FullName)]=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash }
    }
    Copy-Resources $project $runtime
    foreach($path in $report.source.Keys) {
        if($path -match '^tools[\\/]') {continue}
        if((Get-FileHash -LiteralPath (Join-Path $runtime $path) -Algorithm SHA256).Hash -cne $report.source[$path]) {throw 'Source changed during runtime copy'}
    }
    & $Godot --headless --path $runtime --import --quit-after 60 *> "$run/import.log"
    if($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath "$run/import.log" -Pattern 'SCRIPT ERROR:|Parse Error:')) { throw 'Isolated import failed' }
    $seedRoot="$runtime/tests/.runs/seed"
    $seed=Start-Case 'seed' $seedRoot 'seed'
    $seedResult=Wait-Case $seed 'seed' $seedRoot
    $checks.Add(@{scenario='seed committed generation';expected='pass';actual='pass';assertions=$seedResult.count})
    foreach($kind in @('first','overwrite')) {
        foreach($boundary in $inventory.$kind) {
            $name="$kind-$boundary"
            $sandbox="$runtime/tests/.runs/$name"
            New-Item -ItemType Directory -Force "$sandbox/user/saves" | Out-Null
            if($kind -eq 'overwrite') { Copy-Item -LiteralPath "$seedRoot/user/saves" -Destination "$sandbox/user" -Recurse -Force }
            $writer=Start-Case "writer-$name" $sandbox 'overwrite' $boundary
            $deadline=[DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
            while(!(Test-Path -LiteralPath "$sandbox/ready.json")) {
                if($writer.HasExited -or [DateTime]::UtcNow -gt $deadline) { throw "Missing required boundary $name" }
                Start-Sleep -Milliseconds 100
            }
            $ready=Get-Content -LiteralPath "$sandbox/ready.json" -Raw | ConvertFrom-Json
            if($ready.checkpoint -cne $boundary) { throw 'Wrong interruption boundary' }
            $writer.Kill()
            $writer.WaitForExit()
            $expected=if($boundary -in $inventory.new_authority) { $ready.next } else { $ready.old }
            $reopen=Start-Case "reopen-$name" $sandbox 'reopen' '' $expected
            $result=Wait-Case $reopen "reopen-$name" $sandbox
            $checks.Add(@{scenario=$name;expected='pass';actual='pass';assertions=$result.count;authority=$expected.revision})
            Write-Output "Publication interruption PASS: $name (revision $($expected.revision))"
        }
    }
    $sandbox="$runtime/tests/.runs/sharing-lock"
    New-Item -ItemType Directory -Force "$sandbox/user" | Out-Null
    Copy-Item -LiteralPath "$seedRoot/user/saves" -Destination "$sandbox/user" -Recurse
    $lock=[IO.File]::Open("$sandbox/user/saves/catalog.json",[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {
        $writer=Start-Case 'sharing-lock' $sandbox 'blocked_replace'
        $result=Wait-Case $writer 'sharing-lock' $sandbox
        $checks.Add(@{scenario='actual Windows sharing lock';expected='pass';actual='pass';assertions=$result.count})
    } finally { $lock.Dispose() }
    $sandbox="$runtime/tests/.runs/locked-cleanup"
    New-Item -ItemType Directory -Force "$sandbox/user" | Out-Null
    Copy-Item -LiteralPath "$seedRoot/user/saves" -Destination "$sandbox/user" -Recurse
    $oldFile=$seedResult.observations.catalog.slots.'1/2'.file
    $lock=[IO.File]::Open("$sandbox/user/saves/$oldFile",[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
    try {
        $writer=Start-Case 'locked-cleanup' $sandbox 'locked_cleanup'
        $result=Wait-Case $writer 'locked-cleanup' $sandbox
        if(!(Test-Path -LiteralPath "$sandbox/user/saves/$oldFile")) { throw 'Locked old generation disappeared' }
    } finally { $lock.Dispose() }
    $reopen=Start-Case 'locked-cleanup-reopen' $sandbox 'reopen' '' $result.observations.catalog
    $reopened=Wait-Case $reopen 'locked-cleanup-reopen' $sandbox
    if(Test-Path -LiteralPath "$sandbox/user/saves/$oldFile") { throw 'Reopen did not retry old generation cleanup' }
    $checks.Add(@{scenario='actual locked cleanup and reopen retry';expected='pass';actual='pass';assertions=$result.count+$reopened.count})
    foreach($damage in @('malformed','unsupported','missing','unwitnessed-revision')) {
        $sandbox="$runtime/tests/.runs/damage-$damage"
        New-Item -ItemType Directory -Force "$sandbox/user" | Out-Null
        Copy-Item -LiteralPath "$seedRoot/user/saves" -Destination "$sandbox/user" -Recurse
        $path="$sandbox/user/saves/catalog.json"
        if($damage -eq 'missing') { Remove-Item -LiteralPath $path }
        elseif($damage -eq 'malformed') { [IO.File]::WriteAllText($path,'{broken') }
        else {
            $value=Get-Content -LiteralPath $path -Raw | ConvertFrom-Json
            if($damage -eq 'unsupported') { $value.schema='save-catalog-v99' } else { $value.revision='999' }
            $value | ConvertTo-Json -Depth 40 | Set-Content -LiteralPath $path
        }
        $before=@{}
        foreach($file in Get-ChildItem "$sandbox/user/saves" -File) { $before[$file.Name]=(Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash }
        $reopen=Start-Case "damage-$damage" $sandbox 'blocked_startup' $damage
        $result=Wait-Case $reopen "damage-$damage" $sandbox
        if($result.count -ne 2 -or $result.checks[0].scenario -cne 'startup storage recovery blocks consumers') { throw 'Damaged authority reached consumers' }
        foreach($name in $before.Keys) { if((Get-FileHash -LiteralPath "$sandbox/user/saves/$name" -Algorithm SHA256).Hash -cne $before[$name]) { throw 'Recovery altered damaged evidence' } }
        $checks.Add(@{scenario="damage-$damage";expected='pass';actual='pass';assertions=$result.count})
    }
    $expectedNames=@('seed committed generation')+@($inventory.first | ForEach-Object {"first-$_"})+@($inventory.overwrite | ForEach-Object {"overwrite-$_"})+@('actual Windows sharing lock','actual locked cleanup and reopen retry','damage-malformed','damage-unsupported','damage-missing','damage-unwitnessed-revision')
    if($checks.Count -ne $expectedNames.Count -or @(Compare-Object $expectedNames @($checks.scenario) -CaseSensitive).Count) { throw 'Incomplete exact process boundary inventory' }
    $report.status='passed'
} catch { $report.error=$_.Exception.Message; Write-Output $_.Exception.Message }
finally {
    foreach($child in $children) { if(!$child.HasExited) { $child.Kill(); $child.WaitForExit() } }
    $report.classic_after=@{}
    foreach($name in $report.classic_before.Keys) {
        $report.classic_after[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name) -Algorithm SHA256).Hash
        if($report.classic_after[$name] -cne $report.classic_before[$name]) { $report.status='failed'; $report.error='Classic source changed' }
    }
    foreach($guard in $sourceGuards) { $guard.Dispose() }
    $env:APPDATA=$priorRoaming
    $env:LOCALAPPDATA=$priorLocal
    $report | ConvertTo-Json -Depth 40 | Set-Content "$run/report.json"
    Write-Output "Save publication process $($report.status): $run/report.json"
}
if($report.status -eq 'passed') { exit 0 }; exit 1
