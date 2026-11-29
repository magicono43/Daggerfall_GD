# Dot-sourced by verify_startup_export.ps1 after one actual Windows export.
# Each course and mode gets independent storage; no gameplay implementation here.
function Test-EnemyExportInventory($Result,[string]$Suite,[string]$Mode) {
    $name = @{'enemy-construction'='enemy_construction';'npc-sensing'='sensing';'npc-movement'='movement';'enemy-attacks'='attack'}[$Suite]
    $inventory = Get-Content -LiteralPath "$PSScriptRoot/../tests/${name}_inventory.json" -Raw | ConvertFrom-Json
    $key = if ($Mode -eq 'reload' -and $Suite -eq 'npc-movement') { 'reload-headless' } else { $Mode }
    if ($Mode -like 'reload-*' -and $Suite -eq 'npc-sensing') { $key='reload' }
    $expected = @($inventory.$key)
    $actual = @($Result.checks.scenario)
    return $inventory.schema -ceq "$Suite-inventory-v1" -and $Result.fixture -ceq "$Suite-v1" -and $expected.Count -gt 0 -and $Result.count -eq $expected.Count -and $actual.Count -eq $expected.Count -and @($actual | Select-Object -Unique).Count -eq $actual.Count -and @(Compare-Object -ReferenceObject $expected -DifferenceObject $actual -CaseSensitive).Count -eq 0
}

function Invoke-EnemyExportChild([string]$Executable,[string[]]$EngineArguments,[string]$Log) {
    $quoted = @($EngineArguments | ForEach-Object { '"' + $_.Replace('"','\"') + '"' })
    $priorPath = $env:PATH
    try {
        $env:PATH = "$env:SystemRoot/System32;$env:SystemRoot"
        $child = Start-Process -FilePath $Executable -ArgumentList $quoted -WindowStyle Hidden -PassThru -RedirectStandardOutput "$Log.stdout.log" -RedirectStandardError "$Log.stderr.log"
    } finally { $env:PATH = $priorPath }
    $deadline = [DateTime]::UtcNow.AddSeconds(360)
    while (!$child.WaitForExit(5000)) {
        if ([DateTime]::UtcNow -gt $deadline) { $child.Kill($true); $child.WaitForExit(); throw "Exported enemy course timed out: $Log" }
    }
    $child.WaitForExit()
    return $child.ExitCode
}

function Assert-EnemyExportResult($Result,[string]$Suite,[string]$InventoryMode,[string]$DisplayMode,[int]$Exit,[string]$Log) {
    if (!(Test-EnemyExportInventory $Result $Suite $InventoryMode)) { throw "Incomplete exported $Suite $InventoryMode inventory" }
    if (!$Result.ok -or !$Result.engine -or $Result.engine.major -ne 4 -or $Result.engine.minor -ne 7 -or $Result.engine.patch -ne 2 -or $Exit -ne 0 -or ($DisplayMode -eq 'headless' -and $Result.display -ne 'headless') -or ($DisplayMode -eq 'rendered' -and $Result.display -eq 'headless')) { throw "Exported $Suite $InventoryMode failed" }
    if (@($Result.checks | Where-Object { !(Test-AssertionValue $_.expected $_.actual) }).Count -or !(Test-ScriptDiagnostics @("$Log.stdout.log","$Log.stderr.log") '' $Result)) { throw "Exported $Suite $InventoryMode assertion/diagnostic failure" }
}

function Invoke-EnemyExportCheckpoint([string]$Build,[string]$Run,[string]$RuntimeProject,[string]$ClassicSource,[hashtable]$Report) {
    $selectedRoot = [IO.Path]::GetFullPath($ClassicSource)
    if ((Split-Path $selectedRoot -Leaf) -ine 'ARENA2') { $selectedRoot = Join-Path $selectedRoot 'ARENA2' }
    $names = @(Get-ItemConstructionSourceNames) + @(Get-ActorSourceNames) + @('WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','TEXT.RSC')
    foreach ($catalog in @('content/layouts/dungeon_context.json','tests/location_source_observation.json')) {
        $names += @((Get-Content -LiteralPath (Join-Path $RuntimeProject $catalog) -Raw | ConvertFrom-Json).resource_sources.file)
    }
    $guards = @(); $before = @{}; $checks = @()
    $priorRoaming = $env:APPDATA; $priorLocal = $env:LOCALAPPDATA
    try {
        foreach ($name in @($names | Sort-Object -Unique)) {
            $path = Join-Path $selectedRoot $name
            $guards += [IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
            $before[$name] = (Get-FileHash -LiteralPath $path).Hash
        }
        $Report.source_access_guard = 'Windows read handles sharing READ only held across all enemy export children'
        foreach ($tool in @('verify_startup_export.ps1','enemy_export_checkpoint.ps1')) { $Report.source_hashes['tools/'+$tool] = (Get-FileHash -LiteralPath "$PSScriptRoot/$tool").Hash }
        $Report.source_hashes['export_presets.cfg'] = (Get-FileHash -LiteralPath "$RuntimeProject/export_presets.cfg").Hash
        foreach ($suite in @('enemy-construction','npc-sensing','npc-movement','enemy-attacks')) {
            foreach ($mode in @('headless','rendered')) {
                $sandbox = "$Build/tests/.runs/$suite/$mode"
                $env:APPDATA = "$sandbox/engine-roaming"; $env:LOCALAPPDATA = "$sandbox/engine-local"
                New-Item -ItemType Directory -Force $sandbox,$env:APPDATA,$env:LOCALAPPDATA | Out-Null
                $fixture = @{sandbox=$sandbox.Replace('\','/');mode=$suite;fixture="$suite-v1";inputs=@{};classic_source=$selectedRoot.Replace('\','/');unreadable_root="$sandbox/missing"}
                $fixturePath = "$sandbox/fixture.json"
                $fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixturePath
                $arguments = @('--max-fps','60','--quit-after','1800','--',"--startup-fixture=$fixturePath")
                if ($mode -eq 'headless') { $arguments = @('--headless') + $arguments }
                $log = "$Run/$suite-$mode"
                Write-Host "Exported enemy checkpoint: $suite $mode"
                $exitCode = Invoke-EnemyExportChild "$Build/Startup.exe" $arguments $log
                if (!(Test-Path -LiteralPath "$sandbox/result.json")) { throw "Missing exported $suite $mode result" }
                $result = Get-Content -LiteralPath "$sandbox/result.json" -Raw | ConvertFrom-Json
                Assert-EnemyExportResult $result $suite $mode $mode $exitCode $log
                $Report.engine = $result.engine
                $entry = @{scenario="exported-$suite-$mode";actual='pass';assertions=$result.count;process_exit=$exitCode;result="$sandbox/result.json";source_before=$before;source_after=(Get-LayoutSourceHashes $before $selectedRoot)}
                if ($suite -in @('npc-sensing','npc-movement')) {
                    $fixture.mode = $suite + '_reload'
                    $fixturePath = "$sandbox/reload-fixture.json"
                    $fixture | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $fixturePath
                    $arguments = @('--max-fps','60','--quit-after','900','--',"--startup-fixture=$fixturePath")
                    if ($mode -eq 'headless') { $arguments = @('--headless') + $arguments }
                    $reloadLog = "$log-reload"
                    $exitCode = Invoke-EnemyExportChild "$Build/Startup.exe" $arguments $reloadLog
                    if (!(Test-Path -LiteralPath "$sandbox/reload-result.json")) { throw 'Missing enemy exported relaunch result' }
                    $reload = Get-Content -LiteralPath "$sandbox/reload-result.json" -Raw | ConvertFrom-Json
                    Assert-EnemyExportResult $reload $suite ("reload-$mode") $mode $exitCode $reloadLog
                    $entry.reload = @{assertions=$reload.count;process_exit=$exitCode;result="$sandbox/reload-result.json"}
                    $entry.source_after = Get-LayoutSourceHashes $before $selectedRoot
                }
                foreach ($name in $before.Keys) { if ($before[$name] -ne $entry.source_after[$name]) { throw 'Classic source changed during exported course' } }
                $checks += $entry; $Report.checks = $checks
            }
        }
    } finally {
        foreach ($guard in $guards) { $guard.Dispose() }
        $env:APPDATA = $priorRoaming; $env:LOCALAPPDATA = $priorLocal
    }
    return $checks
}
