# IMP-023's bounded native restore course only. One immutable EXE/PCK, two
# independent child processes/storage roots; no project regression matrix.
function Invoke-NativeRestoreExportCheckpoint([string]$Build,[string]$Run,[string]$RuntimeProject,[string]$ClassicSource,[hashtable]$Report) {
    $executable=Join-Path $Build 'Startup.exe'
    $binary=@{exe=(Get-FileHash $executable).Hash;pck=(Get-FileHash "$Build/Startup.pck").Hash}
    $libraries=@{}
    foreach($library in Get-ChildItem -LiteralPath $Build -Recurse -File -Filter '*.dll') {$libraries[[IO.Path]::GetRelativePath($Build,$library.FullName)]=(Get-FileHash -LiteralPath $library.FullName).Hash}
    $names=@(Get-ActorSourceNames)+@(Get-ItemConstructionSourceNames)+@('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','TEXT.RSC','TEXTURE.002')
    foreach($catalog in @('content/layouts/dungeon_context.json','tests/location_source_observation.json')) {$names+=@((Get-Content "$RuntimeProject/$catalog" -Raw|ConvertFrom-Json).resource_sources.file)}
    $guards=@();$before=@{};$checks=@()
    try {
        foreach($name in ($names|Sort-Object -Unique)) {
            $path=Join-Path $ClassicSource $name
            $guards+=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
            $before[$name]=(Get-FileHash -LiteralPath $path).Hash
        }
        $Report.classic_before=$before;$Report.binary_hashes=$binary;$Report.library_hashes=$libraries
        foreach($mode in @('headless','rendered')) {
            $id="native-completion-$mode"
            $sandbox=Join-Path $Build "tests/.runs/$id"
            New-Item -ItemType Directory -Force $sandbox | Out-Null
            $fixture=@{sandbox=$sandbox.Replace('\','/');mode='physical-settlement';fixture='native-completion-v1';classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{scope='IMP-023 bounded native restore and MSR-023 regressions; controlled source stimuli; simulated input'};imp023_export=$true;interactive_review=$false;unreadable_root=''}
            $fixturePath=Join-Path $sandbox 'fixture.json'
            $fixture|ConvertTo-Json -Depth 6|Set-Content -LiteralPath $fixturePath
            $start=[Diagnostics.ProcessStartInfo]::new()
            $start.FileName=$executable;$start.UseShellExecute=$false;$start.CreateNoWindow=$true
            $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
            $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
            $start.Environment['PATH']="$env:SystemRoot/System32;$env:SystemRoot"
            $start.Environment['APPDATA']="$sandbox/engine-roaming";$start.Environment['LOCALAPPDATA']="$sandbox/engine-local"
            $arguments=@('--max-fps','60','--quit-after','18000','--',"--startup-fixture=$fixturePath")
            if($mode -eq 'headless') {$arguments=@('--headless')+$arguments}
            foreach($argument in $arguments) {$start.ArgumentList.Add($argument)}
            $child=[Diagnostics.Process]::new();$child.StartInfo=$start
            Write-Host "IMP-023 $($Report.configuration) $id"
            if(!$child.Start()) {throw 'Native restore export child failed to start'}
            $stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
            $timedOut=!$child.WaitForExit(360000)
            if($timedOut) {$child.Kill($true);$child.WaitForExit()}
            $stdoutText=$stdout.GetAwaiter().GetResult();$stderrText=$stderr.GetAwaiter().GetResult()
            $stdoutText|Set-Content "$Run/$id.stdout.log";$stderrText|Set-Content "$Run/$id.stderr.log"
            if($timedOut -or !(Test-Path "$sandbox/result.json")) {throw "Missing/timeout IMP-023 exported result: $id"}
            $result=Get-Content "$sandbox/result.json" -Raw|ConvertFrom-Json
            $inventory=Get-Content "$RuntimeProject/tests/native_completion_inventory.json" -Raw|ConvertFrom-Json
            $expected=@($inventory.$mode);$actual=@($result.checks.scenario)
            if($child.ExitCode -ne 0 -or !$result.ok -or $inventory.schema -cne 'native-completion-inventory-v1' -or $result.fixture -cne $inventory.fixture -or
                !$expected.Count -or $result.count -ne $expected.Count -or $actual.Count -ne $expected.Count -or
                @($actual|Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count -or
                @($result.checks|Where-Object {!(Test-AssertionValue $_.expected $_.actual)}).Count -or
                $result.export_context.editor -ne $false -or $result.export_context.debug -ne ($Report.configuration -eq 'debug') -or
                [IO.Path]::GetFullPath($result.export_context.executable) -ine [IO.Path]::GetFullPath($executable) -or
                $result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or
                ($mode -eq 'headless' -and $result.display -cne 'headless') -or ($mode -eq 'rendered' -and $result.display -ceq 'headless')) {throw "Exported IMP-023 course failed: $id"}
            # Same narrow observer classification as the maintained source course.
            # Diagnostics are still independently asserted; no general exclusion.
            $errors=[regex]::Matches($stderrText,'(?m)^ERROR: Injected optional observer failure\r?$').Count
            $frames=[regex]::Matches($stderrText,'(?m)^\s+\[0\] failing_observer \(res://tests/native_completion_cases.gd:\d+\)\r?$').Count
            if($errors -ne 5 -or $frames -ne 5 -or $result.observations.optional_observer_failures -ne 5) {throw "Incomplete exported observer evidence: $id"}
            $checkedErrors=$stderrText.Replace('ERROR: Injected optional observer failure','EXPECTED: Injected optional observer failure')
            if($checkedErrors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)' -or $stdoutText -match 'SCRIPT ERROR:|(?m)^ERROR:') {throw "Unexpected exported engine diagnostic: $id"}
            $checks+=@{scenario=$id;actual='pass';assertions=$result.count;process_exit=$child.ExitCode;result="$sandbox/result.json";result_sha256=(Get-FileHash "$sandbox/result.json").Hash;fixture_sha256=(Get-FileHash $fixturePath).Hash;export_context=$result.export_context}
            $Report.checks=$checks;$Report.engine=$result.engine
            $Report|ConvertTo-Json -Depth 15|Set-Content "$Run/checkpoint-progress.json"
        }
        $Report.classic_after=@{}
        foreach($name in $before.Keys) {
            $Report.classic_after[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash
            if($Report.classic_after[$name] -cne $before[$name]) {throw 'Classic source changed during native restore export'}
        }
        if((Get-FileHash $executable).Hash -cne $binary.exe -or (Get-FileHash "$Build/Startup.pck").Hash -cne $binary.pck) {throw 'Export changed between IMP-023 courses'}
        foreach($relative in $libraries.Keys) {if((Get-FileHash -LiteralPath (Join-Path $Build $relative)).Hash -cne $libraries[$relative]) {throw "Exported library changed: $relative"}}
        if($checks.Count -ne 2) {throw 'Incomplete IMP-023 export course set'}
        $Report.course_count=2
        # Check the exact copied source identities remain current at completion.
        $project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
        $Report.import_generated_sources=@{}
        foreach($relative in $Report.source_hashes.Keys) {
            $source=Join-Path $project $relative
            if(!(Test-Path -LiteralPath $source) -and [IO.Path]::GetExtension($relative) -eq '.uid') {
                $Report.import_generated_sources[$relative]=$Report.source_hashes[$relative]
                continue # Isolated editor import output, not an authoritative input.
            }
            if(!(Test-Path -LiteralPath $source) -or (Get-FileHash -LiteralPath $source).Hash -cne $Report.source_hashes[$relative]) {throw "Export source changed or import altered source: $relative"}
        }
    } finally {foreach($guard in $guards) {$guard.Dispose()}}
    return $checks
}
