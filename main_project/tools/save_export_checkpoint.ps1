# IMP-022 only: the accepted capture/publication/slot seams and repaired text.
# One immutable exported EXE/PCK per configuration, disposable child roots.
function Invoke-SaveExportCheckpoint([string]$Build,[string]$Run,[string]$RuntimeProject,[string]$ClassicSource,[hashtable]$Report) {
    $executable=Join-Path $Build 'Startup.exe'
    $binary=@{exe=(Get-FileHash $executable).Hash;pck=(Get-FileHash "$Build/Startup.pck").Hash}
    $names=@(Get-ActorSourceNames)+@(Get-ItemConstructionSourceNames)+@('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','TEXT.RSC')
    foreach($catalog in @('content/layouts/dungeon_context.json','tests/location_source_observation.json')) {$names+=@((Get-Content "$RuntimeProject/$catalog" -Raw|ConvertFrom-Json).resource_sources.file)}
    $guards=@();$before=@{};$checks=@()
    try {
        foreach($name in ($names|Sort-Object -Unique)) {
            $path=Join-Path $ClassicSource $name
            $guards+=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
            $before[$name]=(Get-FileHash -LiteralPath $path).Hash
        }
        $Report.classic_before=$before
        $Report.binary_hashes=$binary
        foreach($suite in @('save-generation','save-publication','save-slots','save-text')) {
            foreach($mode in @('headless','rendered')) {
                $id="$suite-$mode"
                $sandbox=Join-Path $Build "tests/.runs/$id"
                New-Item -ItemType Directory -Force $sandbox | Out-Null
                $fixture=@{sandbox=$sandbox.Replace('\','/');mode=$(if($suite -eq 'save-generation'){'save-generation'}else{'save-publication'});fixture="$suite-v1";classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{scope='IMP-022 exported capture/publication/slots/text; controlled missing native participants'};imp022_export=$true}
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
                Write-Host "IMP-022 $($Report.configuration) $id"
                if(!$child.Start()) {throw 'Export child failed to start'}
                $stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
                $timedOut=!$child.WaitForExit(360000)
                if($timedOut) {$child.Kill($true);$child.WaitForExit()}
                $stdout.GetAwaiter().GetResult()|Set-Content "$Run/$id.stdout.log"
                $stderr.GetAwaiter().GetResult()|Set-Content "$Run/$id.stderr.log"
                if($timedOut -or !(Test-Path "$sandbox/result.json")) {throw "Missing/timeout exported result: $id"}
                $result=Get-Content "$sandbox/result.json" -Raw|ConvertFrom-Json
                $inventoryFile=@{'save-generation'='save_generation_inventory.json';'save-publication'='save_publication_inventory.json';'save-slots'='save_slot_inventory.json';'save-text'='save_text_inventory.json'}[$suite]
                $inventory=Get-Content "$RuntimeProject/tests/$inventoryFile" -Raw|ConvertFrom-Json
                $expected=@($inventory.$mode);$actual=@($result.checks.scenario)
                if($child.ExitCode -ne 0 -or !$result.ok -or !$expected.Count -or $result.count -ne $expected.Count -or
                    $actual.Count -ne $expected.Count -or @($actual|Select-Object -Unique).Count -ne $actual.Count -or
                    @(Compare-Object $expected $actual -CaseSensitive).Count -or
                    @($result.checks|Where-Object {!(Test-AssertionValue $_.expected $_.actual)}).Count -or
                    $result.export_context.editor -ne $false -or [IO.Path]::GetFullPath($result.export_context.executable) -ine [IO.Path]::GetFullPath($executable) -or
                    $result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or $result.engine.status -cne 'stable' -or
                    ($mode -eq 'headless' -and $result.display -cne 'headless') -or ($mode -eq 'rendered' -and $result.display -ceq 'headless') -or
                    !(Test-ScriptDiagnostics @("$Run/$id.stdout.log","$Run/$id.stderr.log") 'save-slots' $result)) {throw "Exported IMP-022 course failed: $id"}
                $checks+=@{scenario=$id;actual='pass';assertions=$result.count;process_exit=$child.ExitCode;result="$sandbox/result.json";result_sha256=(Get-FileHash "$sandbox/result.json").Hash;fixture_sha256=(Get-FileHash $fixturePath).Hash}
                $Report.checks=$checks;$Report.engine=$result.engine
                $Report|ConvertTo-Json -Depth 15|Set-Content "$Run/checkpoint-progress.json"
            }
        }
        $Report.classic_after=@{}
        foreach($name in $before.Keys) {
            $Report.classic_after[$name]=(Get-FileHash -LiteralPath (Join-Path $ClassicSource $name)).Hash
            if($Report.classic_after[$name] -cne $before[$name]) {throw 'Classic source changed during exports'}
        }
        if((Get-FileHash $executable).Hash -cne $binary.exe -or (Get-FileHash "$Build/Startup.pck").Hash -cne $binary.pck) {throw 'Export changed between courses'}
        if($checks.Count -ne 8) {throw 'Incomplete IMP-022 export course set'}
        $Report.course_count=$checks.Count
    } finally {foreach($guard in $guards) {$guard.Dispose()}}
    return $checks
}
