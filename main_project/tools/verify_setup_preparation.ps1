param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('boundaries','publication','projections','music-projection','rest-projection')][string]$Stage='boundaries',
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=360
)
$ErrorActionPreference='Stop'
if($Stage -eq 'boundaries' -and $Mode -ne 'headless'){throw 'Boundary course is an independent headless entry'}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/setup-preparation-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
foreach($file in @(Get-ChildItem "$project/scripts","$project/content","$project/scenes","$project/config" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.csv','.png','.ttf','.sf2','.tscn','.gdshader','.ini','.txt','.bytes')})+@(Get-Item "$project/tests/setup_preparation_checks.gd","$project/tests/catalog_projection_cases.gd","$project/tests/catalog_projection_faults.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/publication_cases.gd","$project/tests/publication_fixture.gd","$project/tests/fixture_definition_adapter.gd","$project/tests/mod_cases.gd","$PSCommandPath","$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$file.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $file.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$guards=@()
try{
    foreach($name in @('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND')){$guards+=,[IO.File]::Open((Join-Path $ClassicSource $name),[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)}
    $start=[Diagnostics.ProcessStartInfo]::new();$start.FileName=$Godot;$start.UseShellExecute=$false;$start.CreateNoWindow=$true;$start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true;$start.RedirectStandardError=$true
    foreach($arg in @('--path',$project,'--max-fps','60','--log-file',"$run/engine.log")){$start.ArgumentList.Add($arg)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    if($Stage -eq 'boundaries'){
        foreach($arg in @('--script','res://tests/setup_preparation_checks.gd','--',"--result=$run/result.json","--classic-source=$ClassicSource")){$start.ArgumentList.Add($arg)}
    }elseif($Stage -in 'projections','music-projection','rest-projection'){
        @{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='catalog-projections-v1';stage=$Stage;classic_source=$ClassicSource;inputs=@{seed='controlled';clock='not used';input_sequence='full composition / projection parity'}} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/fixture.json"
        foreach($arg in @('--',"--startup-fixture=$run/fixture.json")){$start.ArgumentList.Add($arg)}
    }else{
        $unreadable=Join-Path $run 'locked/ARENA2'
        New-Item -ItemType Directory -Path $unreadable -Force | Out-Null
        [IO.File]::WriteAllBytes((Join-Path $unreadable 'ARCH3D.BSA'),[byte[]]@(1,0,0,2,42,232,3,0,0,1,0,0,0))
        $guards+=,[IO.File]::Open((Join-Path $unreadable 'ARCH3D.BSA'),[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::None)
        @{sandbox=$run.Replace('\','/');mode='publication';fixture='publication-v1';classic_source=$ClassicSource;unreadable_root=$unreadable.Replace('\','/');inputs=@{seed='controlled';clock='not used';input_sequence='maintained publication course'}} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/fixture.json"
        foreach($arg in @('--',"--startup-fixture=$run/fixture.json")){$start.ArgumentList.Add($arg)}
    }
    $start.Environment['APPDATA']=Join-Path $run 'roaming';$start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start setup preparation check'}
    Write-Output "Setup preparation $Mode $Stage process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    if(!$process.WaitForExit($TimeoutSeconds*1000)){$process.Kill($true);$process.WaitForExit();throw "Setup course timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/stdout.log"
    $errors=$stderr.GetAwaiter().GetResult();$errors | Set-Content -LiteralPath "$run/stderr.log"
    if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing setup result: $run"}
    $result=Get-Content "$run/result.json" -Raw | ConvertFrom-Json
    $expected=if($Stage -eq 'boundaries'){53}elseif($Stage -eq 'music-projection'){11}elseif($Stage -eq 'rest-projection'){5}elseif($Stage -eq 'projections'){103}elseif($Mode -eq 'headless'){111}else{117}
    $fixtureId=if($Stage -eq 'boundaries'){'setup-preparation-v1'}elseif($Stage -in 'music-projection','projections','rest-projection'){'catalog-projections-v1'}else{'publication-v1'}
    if(!$result.ok -or $result.fixture -cne $fixtureId -or $result.count -ne $expected -or $result.checks.Count -ne $expected -or @($result.checks | Where-Object {$_.expected -cne $_.actual}).Count -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)' -or ($Mode -eq 'rendered' -and $result.display -eq 'headless')){throw "Setup preparation failed: $run"}
    foreach($path in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $path)).Hash -ne $identity.files[$path]){throw "Runtime input changed: $path"}}
    Write-Output "PASS: $($result.count) focused $Stage assertions: $run"
    $process.Dispose()
}finally{foreach($guard in $guards){$guard.Dispose()}}
