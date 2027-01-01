param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('preview','logic','mod','invalid','native','review','polish','polish-mod','polish-small','appearance','appearance-mod','appearance-invalid','appearance-native','appearance-reader','packs','packs-invalid','packs-native','packs-reader','packs-missing','packs-scale','item-use','item-use-opening','item-use-empty','item-use-one','item-use-message','item-use-refusal','item-use-mod','item-use-replacement','item-use-native','item-use-reader')][string]$Stage='preview',
    [switch]$Interactive,
    [switch]$CheckFocus,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=300
)
$ErrorActionPreference='Stop'
if($CheckFocus -and ($Interactive -or $Stage -notin 'item-use-opening','item-use-refusal')){
    throw 'Use -CheckFocus with automated item-use-opening or item-use-refusal only.'
}
# A second process must actually own focus. Minimizing alone can leave the
# game focused. Only this opt-in check creates a short-lived native peer.
function Invoke-InventoryFocusPeer([Diagnostics.Process]$Child,[string]$Root,[datetime]$Deadline){
    while(!(Test-Path -LiteralPath "$Root/focus-ready")){
        if($Child.WaitForExit(25) -or [datetime]::UtcNow -ge $Deadline){return $false}
    }
    $peer=[Windows.Forms.Form]::new()
    try{
        $peer.Text='Inventory focus check'
        $peer.StartPosition='Manual'
        $peer.Location=[Drawing.Point]::new(-32000,-32000)
        $peer.Size=[Drawing.Size]::new(64,64)
        $peer.ShowInTaskbar=$false
        $peer.Show()
        $peer.Activate()
        $focused=$false
        $until=[datetime]::UtcNow.AddSeconds(8)
        while(!$Child.HasExited -and [datetime]::UtcNow -lt $until -and [datetime]::UtcNow -lt $Deadline){
            [Windows.Forms.Application]::DoEvents()
            $focused=$focused -or $peer.ContainsFocus
            if(Test-Path -LiteralPath "$Root/focus-return"){return $focused}
            Start-Sleep -Milliseconds 20
        }
        return $false
    }finally{$peer.Dispose()}
}
$nativeFocus=$CheckFocus -and $Mode -eq 'rendered'
if($nativeFocus){Add-Type -AssemblyName System.Windows.Forms}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.runs/magic-selection-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $run | Out-Null
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$identity['classic_sources']=[ordered]@{}
foreach($source in @('SPOP.RCI','ART_PAL.COL','FONT0003.FNT','SPBK00I0.IMG','ICON00I0.IMG','MASK04I0.IMG','SPELLS.STD','MAGIC.DEF','DAGGER.SND')){
    $sourcePath=Join-Path $ClassicSource $source
    if(Test-Path -LiteralPath $sourcePath){$identity.classic_sources[$source]=(Get-FileHash -LiteralPath $sourcePath).Hash}
}
foreach($entry in @(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json','.png','.csv')})+@(Get-Item "$project/tests/magic_selection_cases.gd","$project/tests/spellbook_polish_cases.gd","$project/tests/spellbook_appearance_cases.gd","$project/tests/spell_icon_pack_cases.gd","$project/tests/ph_character_sheet_cases.gd","$project/tests/replacement_fixture.gd","$project/tests/ph_status_cases.gd","$project/tests/ph_geometry_cases.gd","$project/tests/m2_persistence_cases.gd","$project/tests/m2_entry_cases.gd","$project/tests/text_cases.gd","$project/tests/mod_cases.gd",$PSCommandPath,"$project/project.godot","$project/native/storage/bin/storage_windows.dll","$project/native/media/bin/media_windows.dll")){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity.files['tests/physical_spellbook_cases.gd']=(Get-FileHash -LiteralPath "$project/tests/physical_spellbook_cases.gd").Hash
foreach($name in 'status_illness','magic_conditions_cases','effect_gear','disease_profile_cases'){
    $identity.files["tests/$name.gd"]=(Get-FileHash -LiteralPath "$project/tests/$name.gd").Hash
}
if($Stage.StartsWith('item-use')){$identity.files['tests/inventory_input.gd']=(Get-FileHash -LiteralPath "$project/tests/inventory_input.gd").Hash}
if($Stage -in 'item-use-empty','item-use-one','item-use-message'){
    foreach($name in 'created_entry_cases','title_cases','creation_identity_ui_cases','opening_cases'){
        $identity.files["tests/$name.gd"]=(Get-FileHash -LiteralPath "$project/tests/$name.gd").Hash
    }
}
if($Stage -eq 'item-use-refusal'){
    foreach($name in 'item_equipment_cases','item_construction_cases','actor_state_cases','controlled_session_provider','controlled_actor_source','controlled_equipment_powers'){
        $identity.files["tests/$name.gd"]=(Get-FileHash -LiteralPath "$project/tests/$name.gd").Hash
    }
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$run/source-identity.json"
$fixtureId=if($Stage -eq 'item-use-refusal'){'inventory-use-v1'}elseif($Stage.StartsWith('item-use')){'physical-spellbook-v1'}else{'magic-selection-v1'}
$courses=if($Stage -eq 'item-use-empty'){@('item-use-empty','item-use-empty-reader')}elseif($Stage -eq 'native'){@('native','native-reader')}elseif($Stage -eq 'appearance-native'){@('appearance-native','appearance-reader')}elseif($Stage -eq 'packs-native'){@('packs-native','packs-reader','packs-missing')}elseif($Stage -eq 'item-use-native'){@('item-use-native','item-use-reader')}else{@($Stage)}
foreach($course in $courses){
    $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture=$fixtureId;stage=$course;interactive=[bool]$Interactive;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='checked PH fixture / stock spellbook / affected controls'}}
    if($CheckFocus){
        $fixture.check_focus=$true
        $fixture.inputs.focus=if($nativeFocus){'Windows focus peer, then overlapping menu notifications'}else{'application notifications'}
    }
    if($course -eq 'item-use-refusal'){
        $fixture.mode='item-equipment'
        $fixture.inputs.input_sequence='controlled player / customized Inventory / unsupported Use'
    }
    $fixturePath=Join-Path $run ($course+'-fixture.json')
    $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
    $start=[Diagnostics.ProcessStartInfo]::new(); $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true; $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
    $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
    foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$course-engine.log")){$start.ArgumentList.Add($argument)}
    if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
    $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
    $start.Environment['APPDATA']=Join-Path $run 'roaming'; $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
    $process=[Diagnostics.Process]::new();$process.StartInfo=$start
    if(!$process.Start()){throw 'Could not start Magic selection check.'}
    Write-Output "Magic selection $Mode $course process $($process.Id): $run"
    $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
    $timeout=if($Interactive){86400000}else{$TimeoutSeconds*1000}
    if($nativeFocus){
        $deadline=[datetime]::UtcNow.AddMilliseconds($timeout)
        $switched=Invoke-InventoryFocusPeer $process $run $deadline
        $timeout=[math]::Max(0,[int]($deadline-[datetime]::UtcNow).TotalMilliseconds)
        @{peer_received_focus=$switched}|ConvertTo-Json|Set-Content "$run/desktop-focus.json"
    }
    if(!$process.WaitForExit($timeout)){$process.Kill($true);$process.WaitForExit();throw "Magic selection timed out: $run"}
    $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$course-stdout.log"
    $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$course-stderr.log"
    if(!$Interactive){
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing Magic selection result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$course-result.json"
        $result=Get-Content -LiteralPath "$run/$course-result.json" -Raw | ConvertFrom-Json -AsHashtable
        if($nativeFocus -and !$switched){throw "The Windows test peer did not complete the focus transfer: $run"}
        if(!$result.ok -or $result.fixture -ne $fixtureId -or $result.stage -ne $course -or $process.ExitCode -ne 0 -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "Magic selection failed: $run"}
        foreach($relative in $identity.files.Keys){if((Get-FileHash -LiteralPath (Join-Path $project $relative)).Hash -cne $identity.files[$relative]){throw "Runtime input changed: $relative"}}
        foreach($source in $identity.classic_sources.Keys){if((Get-FileHash -LiteralPath (Join-Path $ClassicSource $source)).Hash -cne $identity.classic_sources[$source]){throw "Classic input changed: $source"}}
        Write-Output "PASS: $($result.count) focused spellbook $course assertions. Reports: $run"
    }
    $process.Dispose()
}


