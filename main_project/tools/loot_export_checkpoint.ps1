# IMP-021: ten independent courses and two fresh preference readers per export.
# One immutable EXE/PCK is reused; children never launch the source editor/project.
function Assert-LootInventoryCapture([string]$Path) {
    # These stock inventory captures must contain the static frame/title band.
    # Node visibility and a nonempty readback also pass for an all-black GPU frame.
    Add-Type -AssemblyName System.Drawing
    $bitmap=[Drawing.Bitmap]::new($Path)
    try {
        $colors=[Collections.Generic.HashSet[int]]::new();$lit=0
        for($x=25;$x -lt 75;$x+=2){for($y=1;$y -le 4;$y++){
            $pixel=$bitmap.GetPixel([int]($bitmap.Width*$x/100),[int]($bitmap.Height*$y/100))
            if($pixel.R+$pixel.G+$pixel.B -gt 60){$lit++;[void]$colors.Add($pixel.ToArgb())}
        }}
        if($lit -lt 40 -or $colors.Count -lt 8){throw "Incomplete stock inventory capture: $Path"}
        return @{path=$Path;sha256=(Get-FileHash -LiteralPath $Path).Hash;lit_samples=$lit;colors=$colors.Count}
    } finally {$bitmap.Dispose()}
}
function Invoke-LootExportChild([string]$Executable,[string[]]$EngineArguments,[string]$Log) {
    $start=[Diagnostics.ProcessStartInfo]::new()
    $start.FileName=$Executable;$start.UseShellExecute=$false;$start.CreateNoWindow=$true
    $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    foreach($argument in $EngineArguments){$start.ArgumentList.Add($argument)}
    $start.Environment['PATH']="$env:SystemRoot/System32;$env:SystemRoot"
    $child=[Diagnostics.Process]::new();$child.StartInfo=$start
    if(!$child.Start()){throw 'Export child could not start.'}
    $stdout=$child.StandardOutput.ReadToEndAsync();$stderr=$child.StandardError.ReadToEndAsync()
    if(!$child.WaitForExit(360000)){$child.Kill($true);$child.WaitForExit();throw "Export child timed out: $Log"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$Log.stdout.log"
    $stderr.GetAwaiter().GetResult() | Set-Content -LiteralPath "$Log.stderr.log"
    return $child.ExitCode
}

function Assert-LootExportProcess($Result,[string]$Executable,[int]$Exit,[string]$Log) {
    if($Exit -ne 0 -or !$Result.ok -or $Result.export_context.editor -ne $false -or
       [IO.Path]::GetFullPath($Result.export_context.executable) -ine [IO.Path]::GetFullPath($Executable) -or
       !(Test-ScriptDiagnostics @("$Log.stdout.log","$Log.stderr.log") '' $Result)) {throw "Export process/result/diagnostic failure: $Log"}
}

function Invoke-LootExportCheckpoint([string]$Build,[string]$Run,[string]$RuntimeProject,[string]$ClassicSource,[hashtable]$Report) {
    $selectedRoot=[IO.Path]::GetFullPath($ClassicSource)
    if((Split-Path $selectedRoot -Leaf) -ine 'ARENA2'){$selectedRoot=Join-Path $selectedRoot 'ARENA2'}
    $names=@(Get-ItemConstructionSourceNames)+@(Get-ActorSourceNames)+@(Get-CreationAppearanceNames)+@('WOODS.WLD','CLIMATE.PAK','POLITIC.PAK','SPELLS.STD','MAGIC.DEF','ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND','TEXT.RSC','ART_PAL.COL')
    foreach($catalog in @('content/layouts/dungeon_context.json','tests/location_source_observation.json')){
        $names+=@((Get-Content -LiteralPath (Join-Path $RuntimeProject $catalog) -Raw | ConvertFrom-Json).resource_sources.file)
    }
    foreach($catalog in @('content/npc/visuals.json','content/npc/classic_visuals.json','content/combat/corpse_images.json')){
        $values=(Get-Content -LiteralPath (Join-Path $RuntimeProject $catalog) -Raw | ConvertFrom-Json).entries.value
        $names+=@($values | Where-Object {$_.kind -eq 'image' -and $_.source.kind -eq 'classic'} | ForEach-Object {'TEXTURE.{0:000}' -f [int]$_.source.archive})
    }
    $jobs=@()
    foreach($suite in @('loot-assignment','corpse-preparation','world-retrieval')){
        foreach($mode in @('headless','rendered')){
            $jobs+=@{id="$suite-$mode";suite=$suite;mode=$mode;fixture="$suite-v1";inventory='tests/'+$suite.Replace('-','_')+'_inventory.json';key=$mode}
        }
    }
    $jobs+=@{id='world-retrieval-human-route';suite='world-retrieval';mode='rendered';fixture='world-retrieval-v1';inventory='tests/world_retrieval_inventory.json';key='review_rendered';smoke=$true}
    foreach($mode in @('headless','rendered')){
        $jobs+=@{id="mod-repair-$mode";suite='world-retrieval';mode=$mode;fixture='imp021-mod-support-review-v1';inventory='tests/reviews/imp021_mod_support/inventory.json';key=$mode;review=$true}
    }
    $jobs+=@{id='npc-mapping-regression';suite='world-retrieval';mode='headless';fixture='imp021-mod-support-npc-probe-v1';inventory='tests/reviews/imp021_mod_support/inventory.json';key='npc';review=$true;npc=$true}
    $priorRoaming=$env:APPDATA;$priorLocal=$env:LOCALAPPDATA
    $guards=@();$before=@{};$checks=@();$probeCount=0
    $executable=Join-Path $Build 'Startup.exe'
    $binaryHashes=@{exe=(Get-FileHash -LiteralPath $executable).Hash;pck=(Get-FileHash -LiteralPath "$Build/Startup.pck").Hash}
    try{
        foreach($name in @($names | Sort-Object -Unique)){
            $path=Join-Path $selectedRoot $name
            $guards+=[IO.File]::Open($path,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
            $before[$name]=(Get-FileHash -LiteralPath $path).Hash
        }
        $Report.source_before=$before
        $Report.source_access_guard='Read-only Windows handles with READ sharing across all twelve children; before/after hashes once within this locked scope.'
        $Report.binary_hashes=$binaryHashes
        foreach($job in $jobs){
            $sandbox=Join-Path $Build ('tests/.runs/'+$job.id)
            $env:APPDATA=Join-Path $sandbox 'engine-roaming';$env:LOCALAPPDATA=Join-Path $sandbox 'engine-local'
            New-Item -ItemType Directory -Force $sandbox,$env:APPDATA,$env:LOCALAPPDATA | Out-Null
            $fixture=@{sandbox=$sandbox.Replace('\','/');mode=$job.suite;fixture=$job.fixture;inputs=@{seed='32 zero bytes';clock=0;input_sequence='maintained IMP-021 courses and stock handlers'};classic_source=$selectedRoot.Replace('\','/');unreadable_root="$sandbox/missing";interactive_review=[bool]$job.smoke;review_smoke=[bool]$job.smoke;imp021_review=[bool]$job.review;npc_probe=[bool]$job.npc;imp021_export=$true}
            $fixturePath=Join-Path $sandbox 'fixture.json'
            $fixture | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $fixturePath
            $arguments=@('--max-fps','60','--quit-after','12000','--',"--startup-fixture=$fixturePath")
            if($job.mode -eq 'headless'){$arguments=@('--headless')+$arguments}
            $log=Join-Path $Run $job.id
            Write-Host "IMP-021 exported course: $($Report.configuration) $($job.id)"
            $exit=Invoke-LootExportChild $executable $arguments $log
            $resultPath=Join-Path $sandbox 'result.json'
            if(!(Test-Path -LiteralPath $resultPath)){throw "Missing exported course result: $($job.id)"}
            $result=Get-Content -Raw -LiteralPath $resultPath | ConvertFrom-Json
            Assert-LootExportProcess $result $executable $exit $log
            $inventory=Get-Content -Raw -LiteralPath (Join-Path $RuntimeProject $job.inventory) | ConvertFrom-Json
            $expected=@($inventory.($job.key));$actual=@($result.checks.scenario)
            $schema=if($job.review){'imp021-mod-support-inventory-v1'}else{$job.suite+'-inventory-v1'}
            if($inventory.schema -cne $schema -or $result.fixture -cne $job.fixture -or !$expected.Count -or $result.count -ne $expected.Count -or $actual.Count -ne $expected.Count -or
               @($actual | Select-Object -Unique).Count -ne $actual.Count -or @(Compare-Object $expected $actual -CaseSensitive).Count -or
               @($result.checks | Where-Object {!(Test-AssertionValue $_.expected $_.actual)}).Count -or
               $result.engine.major -ne 4 -or $result.engine.minor -ne 7 -or $result.engine.patch -ne 2 -or
               ($job.mode -eq 'headless' -and $result.display -ne 'headless') -or ($job.mode -eq 'rendered' -and $result.display -eq 'headless')){throw "Exported inventory/assertion/engine mismatch: $($job.id)"}
            $entry=@{scenario=$job.id;actual='pass';assertions=$result.count;result=$resultPath;result_sha256=(Get-FileHash -LiteralPath $resultPath).Hash;process_exit=$exit;fixture_sha256=(Get-FileHash -LiteralPath $fixturePath).Hash;binary_hashes=$binaryHashes}
            if($job.id -eq 'mod-repair-rendered'){$entry.capture=Assert-LootInventoryCapture (Join-Path $sandbox 'review-mod-support.png')}
            if($job.id -eq 'world-retrieval-rendered'){$entry.capture=Assert-LootInventoryCapture (Join-Path $sandbox 'retrieval-stock.png')}
            if($job.suite -eq 'corpse-preparation'){
                $probeRoot=Join-Path $sandbox 'preference-probe'
                New-Item -ItemType Directory -Force $probeRoot | Out-Null
                $probeFixture=@{sandbox=$probeRoot.Replace('\','/');mode='corpse-preference-relaunch';settings_root=(Join-Path $sandbox 'user/settings').Replace('\','/')}
                $probePath=Join-Path $probeRoot 'fixture.json'
                $probeFixture | ConvertTo-Json | Set-Content -LiteralPath $probePath
                $probeLog=Join-Path $Run ($job.id+'-preference-relaunch')
                $probeExit=Invoke-LootExportChild $executable @('--headless','--',"--startup-fixture=$probePath") $probeLog
                $probeResultPath=Join-Path $probeRoot 'preference-relaunch.json'
                if(!(Test-Path -LiteralPath $probeResultPath)){throw 'Missing exported preference relaunch result.'}
                $probe=Get-Content -Raw -LiteralPath $probeResultPath | ConvertFrom-Json
                Assert-LootExportProcess $probe $executable $probeExit $probeLog
                if($probe.death_text -ne $false -or $probe.fresh_process -ne $true){throw 'Exported saved preference was not retained.'}
                $entry.preference_relaunch=@{ok=$true;result=$probeResultPath;sha256=(Get-FileHash -LiteralPath $probeResultPath).Hash;process_exit=$probeExit}
                $probeCount++
            }
            $checks+=$entry;$Report.checks=$checks;$Report.engine=$result.engine
            $Report | ConvertTo-Json -Depth 15 | Set-Content -LiteralPath (Join-Path $Run 'checkpoint-progress.json')
        }
        $Report.source_after=@{}
        foreach($name in $before.Keys){
            $Report.source_after[$name]=(Get-FileHash -LiteralPath (Join-Path $selectedRoot $name)).Hash
            if($Report.source_after[$name] -cne $before[$name]){throw 'Classic input changed during export checkpoint.'}
        }
        if((Get-FileHash -LiteralPath $executable).Hash -cne $binaryHashes.exe -or (Get-FileHash -LiteralPath "$Build/Startup.pck").Hash -cne $binaryHashes.pck){throw 'Export artifact changed between courses.'}
        if($checks.Count -ne 10 -or $probeCount -ne 2){throw 'Incomplete IMP-021 export course/probe count.'}
        $Report.course_count=$checks.Count;$Report.preference_probe_count=$probeCount
    }finally{
        foreach($guard in $guards){$guard.Dispose()}
        $env:APPDATA=$priorRoaming;$env:LOCALAPPDATA=$priorLocal
    }
    return $checks
}
