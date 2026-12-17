param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('stock','restore','invalid','survey','selectors','references','sampler','held','walk','costs','range','gpu')][string]$Stage='stock',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe'
)
$ErrorActionPreference='Stop'
if($Stage -in @('held','walk','gpu') -and $Mode -ne 'rendered'){throw "INCOMPLETE $Stage requires -Mode rendered."}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-lighting-'+$Mode+'-'+$Stage+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json -AsHashtable
$identity=[ordered]@{
    head=(& git -C "$project/.." rev-parse HEAD)
    godot=(Get-FileHash -LiteralPath $Godot).Hash
    classic=[ordered]@{}
    files=[ordered]@{}
}
$files=@(
    'project.godot','scripts/av/dungeon_lighting.gd','scripts/av/utility_magic.gd',
    'scripts/data/dungeon_lighting.gd','scripts/data/m2_scenarios.gd','scripts/input/view_cursor.gd','scripts/loc/dungeon_assembly.gd',
    'scripts/session/m2_entry_provider.gd','scripts/startup/provider_boundary.gd','scripts/startup/startup_shell.gd',
    'content/av/dungeon_lighting.json','content/scenarios/ph_geometry.json','content/scenarios/ph_geometry_layout.json',
    'tests/ph_lighting_cases.gd','tests/lighting_reference_cases.gd','tests/ph_geometry_cases.gd','tests/m2_persistence_cases.gd',
    'tests/held_view_sampler.gd','tests/world_render_probe.gd','scripts/performance/collector.gd','scripts/av/view_composition.gd',
    'tests/lighting_view_cases.gd','tests/lighting_range_cases.gd','tests/ph_border_slopes.gd','content/scenarios/ph_geometry_resources.json',
    'tests/lighting_gpu_cases.gd','tests/world_atlas_reference.gd','scripts/av/world_materials.gd','scripts/av/replacement_instances.gd',
    'tests/world_shader_specialization_cases.gd','tests/fixtures/world_atlas_before_specialization.gd',
    'tests/lighting_walk_cases.gd','tests/ph_movement_cases.gd','tests/lighting_cost_cases.gd',
    'scripts/data/definition_registry.gd','scripts/data/layout_formats.gd','scripts/data/layout_inputs.gd','tools/verify_ph_lighting.ps1'
)
foreach($file in $files){
    $identity.files[$file]=(Get-FileHash -LiteralPath (Join-Path $project $file)).Hash
}
$guards=@()
try {
    foreach($name in @('BLOCKS.BSA','MAPS.BSA','TEXTURE.210')){
        $source=Join-Path $ClassicSource $name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        $identity.classic[$name]=(Get-FileHash -LiteralPath $source).Hash
        if($identity.classic[$name] -ine $manifest.sources[$name]){throw "PH lighting source changed: $name"}
    }
    $identity | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath "$run/source-identity.json"
    $courses=if($Stage -eq 'restore'){@('writer','reader')}else{@($Stage)}
    foreach($course in $courses){
        $fixture=@{
            mode='m2-entry'; fixture='ph-lighting-v1'; stage=$course
            sandbox=$run.Replace('\','/')
            classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/')
        }
        $fixturePath=Join-Path $run "$course-fixture.json"
        $fixture | ConvertTo-Json | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){
            $start.ArgumentList.Add($argument)
        }
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new()
        $process.StartInfo=$start
        try {
            if(!$process.Start()){throw 'Could not start PH lighting fixture.'}
            Write-Output "PH lighting $Mode $course process $($process.Id): $run"
            $out=$process.StandardOutput.ReadToEndAsync()
            $err=$process.StandardError.ReadToEndAsync()
            if(!$process.WaitForExit(180000)){
                $process.Kill($true)
                $process.WaitForExit()
                throw "PH lighting fixture timed out: $run"
            }
            $out.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
            $errors=$err.GetAwaiter().GetResult()
            $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
            [ordered]@{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode} |
                ConvertTo-Json | Set-Content -LiteralPath "$run/$course-process.json"
            if(!(Test-Path -LiteralPath "$run/result.json")){throw "No PH lighting report: $run"}
            Move-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
            $report=Get-Content -Raw -LiteralPath "$run/$course-result.json" | ConvertFrom-Json -AsHashtable
            if(!$report.ok -or $report.fixture -ne 'ph-lighting-v1' -or $report.stage -ne $course -or
                !$report.count -or $report.count -ne $report.checks.Count -or $process.ExitCode -ne 0 -or
                (($Mode -eq 'headless') -ne ($report.display -eq 'headless')) -or
                $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){
                throw "PH lighting fixture failed: $run"
            }
            foreach($file in $files){
                if((Get-FileHash -LiteralPath (Join-Path $project $file)).Hash -cne $identity.files[$file]){
                    throw "PH lighting input changed during the run: $file"
                }
            }
            Write-Output "PASS: $($report.count) PH lighting $Mode $course assertions."
        } finally {$process.Dispose()}
    }
} finally {foreach($guard in $guards){$guard.Dispose()}}
