param(
	[ValidateSet('debug','release')][string]$Configuration = 'debug',
    [string]$Godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [string]$Templates = "$env:APPDATA/Godot/export_templates/4.7.2.stable",
    [string]$ClassicSource = '',
    [switch]$M1Composition,
    [switch]$EnemyCheckpoint,
    [switch]$LootCheckpoint,
    [switch]$SaveCheckpoint,
    [switch]$NativeRestoreCheckpoint,
    [switch]$DungeonAssembly,
    [switch]$DungeonContext,
    [switch]$DungeonMarkers,
    [switch]$LocationAssembly,
    [switch]$ModDiscovery,
    [switch]$DependencyPlanning,
    [switch]$DefinitionPublication,
    [switch]$TextCatalog,
    [switch]$StructuredText,
    [switch]$LocaleFonts,
    [switch]$TranslationPreferences,
    [switch]$ActorInputs,
    [switch]$ActorState,
    [switch]$ItemPersistence,
    [switch]$ItemEquipment,
    [switch]$GroundMovement,
    [switch]$CalendarClock,
    [switch]$CreationDraft,
    [switch]$ItemSpellInputs,
    [switch]$FactionQuestInputs,
    [switch]$GeographyInputs,
    [switch]$LayoutInputs,
    [switch]$VariantInputs,
    [switch]$ClassicMedia,
    [switch]$MediaReplacements,
    [switch]$NativeMedia,
    [switch]$Randomness,
    [switch]$RandomnessSession,
    [switch]$Formula,
    [switch]$FormulaFault,
    [switch]$FormulaExtraError
)
$ErrorActionPreference = 'Stop'
if (($CreationDraft -or $CalendarClock) -and !$ClassicSource) { throw 'Calendar clock requires complete composition classic input.' }
if ($ItemPersistence) { $ActorState = $true }
if ($GroundMovement) { $ActorState = $true }
if ($LocationAssembly) { $DungeonAssembly = $true; $Fixture = 'location-assembly-v1' }
elseif ($DungeonMarkers) { $DungeonContext = $true; $DungeonAssembly = $true; $Fixture = 'dungeon-markers-v1' }
elseif ($DungeonContext) { $DungeonAssembly = $true; $Fixture = 'dungeon-context-v1' }
if ($DungeonAssembly) {
    foreach ($selection in @('LootCheckpoint','EnemyCheckpoint','M1Composition','ModDiscovery','DependencyPlanning','DefinitionPublication','TextCatalog','StructuredText','LocaleFonts','TranslationPreferences','ActorInputs','ItemSpellInputs','FactionQuestInputs','GeographyInputs','LayoutInputs','VariantInputs','ClassicMedia','MediaReplacements','NativeMedia','Randomness','RandomnessSession','Formula','FormulaFault','FormulaExtraError')) {
        if ((Get-Variable -Name $selection -ValueOnly)) { throw 'DungeonAssembly requires its independent export selection.' }
    }
}
if (($M1Composition -or $DungeonAssembly) -and !$ClassicSource) { throw 'Complete composition requires an explicit classic source' }
if ($VariantInputs) { $LayoutInputs = $true }
. "$PSScriptRoot/mod_fixture.ps1"
. "$PSScriptRoot/assertion_values.ps1"
. "$PSScriptRoot/actor_state_fixture.ps1"
. "$PSScriptRoot/ground_fixture.ps1"
. "$PSScriptRoot/calendar_fixture.ps1"
. "$PSScriptRoot/creation_fixture.ps1"
. "$PSScriptRoot/actor_fixture.ps1"
. "$PSScriptRoot/item_spell_fixture.ps1"
. "$PSScriptRoot/item_construction_fixture.ps1"
. "$PSScriptRoot/item_persistence_fixture.ps1"
. "$PSScriptRoot/item_equipment_fixture.ps1"
. "$PSScriptRoot/faction_quest_fixture.ps1"
. "$PSScriptRoot/geography_fixture.ps1"
. "$PSScriptRoot/layout_fixture.ps1"
. "$PSScriptRoot/variant_fixture.ps1"
. "$PSScriptRoot/dungeon_fixture.ps1"
function Invoke-IsolatedExport([string]$Executable,[string[]]$EngineArguments,[string]$Log) {
    $priorPath = $env:PATH
    try {
        $env:PATH = "$env:SystemRoot/System32;$env:SystemRoot"
        & $Executable @EngineArguments *> $Log
        return $LASTEXITCODE
    } finally { $env:PATH = $priorPath }
}
$project = [IO.Path]::GetFullPath("$PSScriptRoot/..")
$run = "$project/tests/.runs/export-$([Guid]::NewGuid().ToString('N'))"
$build = "$run/build"
$runtimeProject = "$run/project"
New-Item -ItemType Directory -Force $build | Out-Null
$priorRoaming = $env:APPDATA
$priorLocal = $env:LOCALAPPDATA
$report = @{ ok = $false; status = 'incomplete'; configuration = $Configuration; classic_source = $ClassicSource
    fixture = $(if ($FormulaExtraError) {'formula-extra-error-v1'} elseif ($Formula -or $FormulaFault) {'formula-v1'} elseif ($RandomnessSession) {'randomness-session-v1'} elseif ($Randomness) {'randomness-v1'} elseif ($DefinitionPublication) {'publication-v1'} elseif ($DependencyPlanning) {'planning-v1'} elseif ($ModDiscovery) {'mods-v1'} elseif ($ClassicSource) {'classic-v1'} else {'IMP-001-Windows-export-v1'}); checks = @()
    reproduction = @{ command = './main_project/tools/verify_startup_export.ps1'; arguments = @{
        DungeonMarkers = [bool]$DungeonMarkers; DungeonContext = [bool]$DungeonContext; DungeonAssembly = [bool]$DungeonAssembly; GroundMovement = [bool]$GroundMovement; CreationDraft = [bool]$CreationDraft; CalendarClock = [bool]$CalendarClock; ActorState = [bool]$ActorState; M1Composition = [bool]$M1Composition; VariantInputs = [bool]$VariantInputs; LayoutInputs = [bool]$LayoutInputs; Configuration = $Configuration; ClassicSource = $ClassicSource; ModDiscovery = [bool]$ModDiscovery; DependencyPlanning = [bool]$DependencyPlanning; DefinitionPublication = [bool]$DefinitionPublication; Randomness = [bool]$Randomness; RandomnessSession = [bool]$RandomnessSession; Formula = [bool]$Formula; FormulaFault = [bool]$FormulaFault; FormulaExtraError = [bool]$FormulaExtraError; Godot = $Godot; Templates = $Templates } } }
function Copy-ExportResources([string]$Source, [string]$Destination) {
    New-Item -ItemType Directory -Force $Destination | Out-Null
    foreach ($entry in Get-ChildItem -LiteralPath $Source) {
        if ($entry.PSIsContainer) {
            if ($entry.Name -in @('.godot','.runs','tools','.zig-cache','zig-out')) { continue }
            Copy-ExportResources $entry.FullName "$Destination/$($entry.Name)"
        } elseif ($entry.Extension -notin @('.pdb','.lib')) {
            Copy-Item -LiteralPath $entry.FullName -Destination "$Destination/$($entry.Name)"
        }
    }
}
try {
if ($NativeRestoreCheckpoint) {
    if (!$ClassicSource) { throw 'IMP-023 native restore requires an explicit classic source' }
    foreach ($selection in @('SaveCheckpoint','LootCheckpoint','EnemyCheckpoint','M1Composition','DungeonAssembly','ItemEquipment','ItemPersistence','CreationDraft','CalendarClock','ActorState','LayoutInputs','GeographyInputs','FactionQuestInputs','ItemSpellInputs','ActorInputs','NativeMedia','MediaReplacements','ClassicMedia','TranslationPreferences','LocaleFonts','StructuredText','TextCatalog','ModDiscovery','DependencyPlanning','DefinitionPublication','Randomness','RandomnessSession','Formula','FormulaFault','FormulaExtraError')) {
        if (Get-Variable -Name $selection -ValueOnly) { throw 'NativeRestoreCheckpoint requires its independent export selection.' }
    }
    $report.fixture='imp023-export-v1';$report.reproduction.arguments.NativeRestoreCheckpoint=$true
}
if ($SaveCheckpoint) {
    if (!$ClassicSource) { throw 'IMP-022 requires an explicit classic source' }
    foreach ($selection in @('LootCheckpoint','EnemyCheckpoint','M1Composition','DungeonAssembly','ItemEquipment','CreationDraft','CalendarClock','ActorState','LayoutInputs','GeographyInputs','FactionQuestInputs','ItemSpellInputs','ActorInputs','NativeMedia','MediaReplacements','ClassicMedia','TranslationPreferences','LocaleFonts','StructuredText','TextCatalog','ModDiscovery','DependencyPlanning','DefinitionPublication','Randomness','RandomnessSession','Formula','FormulaFault')) {
        if (Get-Variable -Name $selection -ValueOnly) { throw 'SaveCheckpoint requires its independent export selection.' }
    }
    $report.fixture='imp022-export-v1';$report.reproduction.arguments.SaveCheckpoint=$true
}
if ($LootCheckpoint) { if (!$ClassicSource) { throw 'IMP-021 checkpoint requires an explicit classic source' }; $report.fixture = 'imp021-export-v1'; $report.reproduction.arguments.LootCheckpoint = $true }
if ($EnemyCheckpoint) { if (!$ClassicSource) { throw 'Enemy checkpoint requires an explicit classic source' }; $report.fixture = 'enemy-checkpoint-v1'; $report.reproduction.arguments.EnemyCheckpoint = $true }
if ($M1Composition) { $report.fixture = 'm1-composition-v1' }
if ($LayoutInputs) { $report.fixture = 'layout-inputs-v1'; $report.reproduction.arguments.LayoutInputs = $true }
if ($GeographyInputs) { $report.fixture = 'geography-inputs-v1'; $report.reproduction.arguments.GeographyInputs = $true }
if ($FactionQuestInputs) { $report.fixture = 'faction-quest-inputs-v1'; $report.reproduction.arguments.FactionQuestInputs = $true }
if ($ItemSpellInputs) { $report.fixture = 'item-spell-inputs-v1'; $report.reproduction.arguments.ItemSpellInputs = $true }
if ($CalendarClock) { $report.fixture = 'calendar-clock-v1' }
if ($CreationDraft) { $report.fixture = 'creation-draft-v1' }
if ($ActorState) { $report.fixture = if ($GroundMovement) { 'ground-movement-v1' } else { 'actor-state-v1' } }
if ($ItemEquipment) { $report.fixture = 'item-equipment-v1'; $report.reproduction.arguments.ItemEquipment = $true }
if ($ItemPersistence) { $report.fixture = 'item-persistence-v1'; $report.reproduction.arguments.ItemPersistence = $true }
if ($ActorInputs) { $report.fixture = 'actor-inputs-v1'; $report.reproduction.arguments.ActorInputs = $true }
if ($NativeMedia) { $report.fixture = 'native-v1'; $report.reproduction.arguments.NativeMedia = $true }
if ($MediaReplacements) { $report.fixture = 'replacements-v1'; $report.reproduction.arguments.MediaReplacements = $true }
if ($ClassicMedia) { $report.fixture = 'media-v1'; $report.reproduction.arguments.ClassicMedia = $true }
if ($ClassicMedia -and !$ClassicSource) { throw 'Classic media checks require an explicit real -ClassicSource' }
if ($TranslationPreferences) { $report.fixture = 'translation-preferences-v1'; $report.reproduction.arguments.TranslationPreferences = $true }
if ($LocaleFonts) { $report.fixture = 'locale-fonts-v1'; $report.reproduction.arguments.LocaleFonts = $true }
if ($StructuredText) { $report.fixture = 'structured-text-v1'; $report.reproduction.arguments.StructuredText = $true }
if ($TextCatalog) { $report.fixture = 'text-v1'; $report.reproduction.arguments.TextCatalog = $true }
if ($FormulaExtraError -and !$FormulaFault) { throw 'Additional formula errors require the explicit fault scenario' }
if (($ItemEquipment -or $LayoutInputs -or $GeographyInputs -or $FactionQuestInputs -or $ItemSpellInputs -or $ActorState -or $ActorInputs -or $NativeMedia -or $MediaReplacements -or $TranslationPreferences -or $LocaleFonts -or $StructuredText -or $TextCatalog -or $ModDiscovery -or $DependencyPlanning -or $DefinitionPublication -or $Formula -or $FormulaFault) -and !$ClassicSource) { throw 'Mod checks require an explicit real -ClassicSource' }
if (@($LootCheckpoint,$EnemyCheckpoint,$ItemEquipment,$CreationDraft,$CalendarClock,$ActorState,$M1Composition,$LayoutInputs,$GeographyInputs,$FactionQuestInputs,$ItemSpellInputs,$ActorInputs,$NativeMedia,$MediaReplacements,$ClassicMedia,$TranslationPreferences,$LocaleFonts,$StructuredText,$TextCatalog,$ModDiscovery,$DependencyPlanning,$DefinitionPublication,$Randomness,$RandomnessSession,$Formula,$FormulaFault | Where-Object { $_ }).Count -gt 1) { throw 'Select one owner scenario per export invocation' }
$env:APPDATA = "$run/engine-roaming"
$env:LOCALAPPDATA = "$run/engine-local"
New-Item -ItemType Directory -Force "$env:APPDATA/Godot/export_templates",$env:LOCALAPPDATA | Out-Null
# Installed templates are read-only build inputs; editor state goes to the run.
New-Item -ItemType Junction -Path "$env:APPDATA/Godot/export_templates/4.7.2.stable" -Target $Templates | Out-Null
$exportOption = "--export-$Configuration"
Copy-ExportResources $project $runtimeProject
& $Godot --headless --path $runtimeProject --import --quit-after 60 *> "$run/import.log"
if ($LASTEXITCODE -ne 0) { throw 'Export project import failed' }
if (!(Test-ScriptDiagnostics @("$run/import.log") '' $null)) { throw 'Export import unexpected engine error' }
& $Godot --headless --path $runtimeProject $exportOption 'Windows Desktop' "$build/Startup.exe" *> "$run/export.log"
if ($LASTEXITCODE -ne 0 -or !(Test-Path "$build/Startup.exe") -or !(Test-ScriptDiagnostics @("$run/export.log") '' $null)) {
    Get-Content "$run/export.log" -Tail 30
    throw "Windows export failed: $run"
}
if ($NativeRestoreCheckpoint -or $SaveCheckpoint -or $LootCheckpoint -or $EnemyCheckpoint -or $CreationDraft -or $CalendarClock) {
    $report.source_revision = (& git -C $project rev-parse HEAD)
    $report.working_tree = @(& git -C $project status --short)
    $report.source_hashes = @{}
    foreach ($source in Get-ChildItem -LiteralPath $runtimeProject -Recurse -File | Where-Object { $_.FullName.Substring($runtimeProject.Length) -notmatch '[\\/](\.godot|\.runs|bin|\.toolchain)[\\/]' -and $_.Extension -in @('.gd','.gdshader','.uid','.json','.csv','.txt','.ini','.gdextension') }) {
        $report.source_hashes[[IO.Path]::GetRelativePath($runtimeProject,$source.FullName)] = (Get-FileHash -LiteralPath $source.FullName).Hash
    }
    foreach ($tool in @('verify_startup_export.ps1','calendar_fixture.ps1')) { $report.source_hashes['tools/'+$tool] = (Get-FileHash -LiteralPath "$PSScriptRoot/$tool").Hash }
    if ($LootCheckpoint) { $report.source_hashes['tools/loot_export_checkpoint.ps1'] = (Get-FileHash -LiteralPath "$PSScriptRoot/loot_export_checkpoint.ps1").Hash; $report.source_hashes['export_presets.cfg'] = (Get-FileHash -LiteralPath "$runtimeProject/export_presets.cfg").Hash }
    if ($SaveCheckpoint) { $report.source_hashes['tools/save_export_checkpoint.ps1'] = (Get-FileHash -LiteralPath "$PSScriptRoot/save_export_checkpoint.ps1").Hash; $report.source_hashes['export_presets.cfg'] = (Get-FileHash -LiteralPath "$runtimeProject/export_presets.cfg").Hash }
    if ($NativeRestoreCheckpoint) { $report.source_hashes['tools/native_restore_export_checkpoint.ps1'] = (Get-FileHash -LiteralPath "$PSScriptRoot/native_restore_export_checkpoint.ps1").Hash; $report.source_hashes['export_presets.cfg'] = (Get-FileHash -LiteralPath "$runtimeProject/export_presets.cfg").Hash; $report.source_hashes['project.godot'] = (Get-FileHash -LiteralPath "$runtimeProject/project.godot").Hash }
}
$report.pck_sha256 = (Get-FileHash -LiteralPath "$build/Startup.pck" -Algorithm SHA256).Hash
if ($LayoutInputs) {
    $report.source_hashes = @{}
    foreach ($relative in @('scripts/data/layout_formats.gd','scripts/data/layout_placements.gd','scripts/data/layout_inputs.gd','scripts/data/classic_image.gd','scripts/data/classic_media_source.gd','scripts/data/classic_access.gd','scripts/data/definition_registry.gd','scripts/data/media_replacements.gd','scripts/data/geography_inputs.gd','scripts/startup/provider_boundary.gd','scripts/startup/startup_shell.gd','tests/layout_cases.gd','tests/layout_reload_cases.gd','tests/layout_inventory.json','tests/layout_source_observation.json','content/layouts/profile.json','content/layouts/DFU_LICENSE.txt','export_presets.cfg')) {
        $report.source_hashes[$relative] = (Get-FileHash -LiteralPath (Join-Path $runtimeProject $relative) -Algorithm SHA256).Hash
    }
    $report.child_source_samples = @()
}
if ($VariantInputs) {
    foreach ($relative in @('scripts/data/variant_inputs.gd','scripts/data/variant_resolution.gd','tests/variant_cases.gd','tests/variant_reload_cases.gd','tests/variant_inventory.json','content/variants/baseline.json','content/variants/LICENSE.txt')) {
        $report.source_hashes[$relative] = (Get-FileHash -LiteralPath (Join-Path $runtimeProject $relative) -Algorithm SHA256).Hash
    }
}
if ($GeographyInputs) {
    $report.source_hashes = @{}
    foreach ($relative in @('scripts/data/geography_formats.gd','scripts/data/geography_inputs.gd','scripts/data/geography_source_reader.gd','scripts/data/classic_access.gd','scripts/data/definition_registry.gd','scripts/startup/provider_boundary.gd','scripts/startup/startup_shell.gd','tests/geography_cases.gd','tests/geography_source_observation.json','content/geography/profile.json','content/geography/DFU_LICENSE.txt','export_presets.cfg')) {
        $report.source_hashes[$relative] = (Get-FileHash -LiteralPath (Join-Path $runtimeProject $relative) -Algorithm SHA256).Hash
    }
}
if ($FactionQuestInputs) {
    $report.source_hashes = @{}
    foreach ($relative in @('scripts/data/faction_quest_formats.gd','scripts/data/faction_quest_inputs.gd','scripts/data/faction_quest_source_reader.gd','scripts/data/definition_registry.gd','scripts/data/text_csv.gd','scripts/startup/provider_boundary.gd','scripts/startup/startup_shell.gd','tests/faction_quest_cases.gd','tests/faction_quest_inventory.json','content/faction_quest/profile.json','content/faction_quest/DFU_LICENSE.txt','export_presets.cfg')) {
        $report.source_hashes[$relative] = (Get-FileHash -LiteralPath (Join-Path $runtimeProject $relative) -Algorithm SHA256).Hash
    }
}
$checks = @()
if ($EnemyCheckpoint -or $ItemEquipment -or $DungeonAssembly -or $ActorState) {
    if (!$EnemyCheckpoint) { $report.source_hashes = @{} }
    foreach ($folder in @('scripts','tests','content')) {
        foreach ($file in Get-ChildItem -LiteralPath "$runtimeProject/$folder" -Recurse -File) {
            if ($file.Extension -in @('.gd','.json','.bytes')) {
                $report.source_hashes[[IO.Path]::GetRelativePath($runtimeProject,$file.FullName)] = (Get-FileHash -LiteralPath $file.FullName).Hash
            }
        }
    }
    $report.child_source_samples = @()
}
$licenseRoot = "$build/licenses/native-media"
New-Item -ItemType Directory -Force $licenseRoot | Out-Null
Copy-Item -LiteralPath "$project/native/media/notices" -Destination "$licenseRoot/notices" -Recurse
Copy-Item -LiteralPath "$project/native/media/provenance" -Destination "$licenseRoot/provenance" -Recurse
Copy-Item -LiteralPath "$project/native/media/dependencies.lock.json","$project/native/media/README.md" -Destination $licenseRoot
Copy-Item -LiteralPath "$project/content/media/banks/GENERALUSER_LICENSE.txt" -Destination $licenseRoot
$report.native_media_sha256 = (Get-FileHash "$project/native/media/bin/media_windows.dll").Hash
if ($NativeRestoreCheckpoint) {
    . "$PSScriptRoot/native_restore_export_checkpoint.ps1"
    $checks = @(Invoke-NativeRestoreExportCheckpoint -Build $build -Run $run -RuntimeProject $runtimeProject -ClassicSource $ClassicSource -Report $report)
} elseif ($SaveCheckpoint) {
    . "$PSScriptRoot/save_export_checkpoint.ps1"
    $checks = @(Invoke-SaveExportCheckpoint -Build $build -Run $run -RuntimeProject $runtimeProject -ClassicSource $ClassicSource -Report $report)
} elseif ($LootCheckpoint) {
    . "$PSScriptRoot/loot_export_checkpoint.ps1"
    $checks = @(Invoke-LootExportCheckpoint -Build $build -Run $run -RuntimeProject $runtimeProject -ClassicSource $ClassicSource -Report $report)
} elseif ($EnemyCheckpoint) {
    . "$PSScriptRoot/enemy_export_checkpoint.ps1"
    $checks = @(Invoke-EnemyExportCheckpoint -Build $build -Run $run -RuntimeProject $runtimeProject -ClassicSource $ClassicSource -Report $report)
} else {
foreach ($mode in @('headless','rendered')) {
    $sandbox = "$build/tests/.runs/$mode"
    New-Item -ItemType Directory -Force $sandbox | Out-Null
    $fixture = @{ sandbox = $sandbox.Replace('\', '/'); mode = 'route_only'; expected_route = 'mandatory_setup' }
    $guards = @()
    $before = @{}
    $classicLock = $null
    $modLock = $null
    if ($ClassicSource) {
        $selectedRoot = [IO.Path]::GetFullPath($ClassicSource)
        if ((Split-Path $selectedRoot -Leaf) -ine 'ARENA2') { $selectedRoot = Join-Path $selectedRoot 'ARENA2' }
        $lockedRoot = "$sandbox/locked/ARENA2"
        New-Item -ItemType Directory -Force $lockedRoot | Out-Null
        foreach ($name in ($(if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState) { @(Get-ItemConstructionSourceNames) } else { @() }) + $(if ($CreationDraft) { @('CHAR00I0.IMG','CHAR01I0.IMG','CHAR02I0.IMG','CHAR03I0.IMG','CHAR04I0.IMG','CHAR05I0.IMG','TMAP00I0.IMG','CHGN00I0.IMG','BIOG00I0.IMG','CUST00I0.IMG','CUST08I0.IMG','ART_PAL.COL','MAP.PAL','TAMRIEL2.IMG','CLASSES.DAT') + @(Get-CreationAppearanceNames) + @(Get-CreationBookNames) + @(Get-CreationOptionalMediaNames $selectedRoot) } else { @() }) + $(if ($DungeonAssembly -or $LayoutInputs) { @('TEXTURE.199','TEXTURE.210') } else { @() }) + $(if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState -or $LayoutInputs -or $GeographyInputs) { @('WOODS.WLD','CLIMATE.PAK','POLITIC.PAK') } else { @() }) + $(if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState -or $LayoutInputs -or $GeographyInputs -or $ItemSpellInputs -or $FactionQuestInputs) { @('SPELLS.STD','MAGIC.DEF') } else { @() }) + $(if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState -or $LayoutInputs -or $GeographyInputs -or $ActorInputs -or $ItemSpellInputs -or $FactionQuestInputs) { Get-ActorSourceNames } else { @() }) + @('ARCH3D.BSA','BLOCKS.BSA','MAPS.BSA','DAGGER.SND') + $(if ($ClassicMedia -or $NativeMedia) { @('MIDI.BSA','TEXTURE.321','TEXTURE.024','TEXTURE.002','INVE00I0.IMG','APAINT.CIF','BUTTONS.RCI','ART_PAL.COL','ANIM0011.VID') } else { @() }) + $(if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState -or $TranslationPreferences -or $StructuredText -or $LocaleFonts) { @('TEXT.RSC') } else { @() }))) {
            $before[$name] = (Get-FileHash -LiteralPath (Join-Path $selectedRoot $name) -Algorithm SHA256).Hash
            $guards += [IO.File]::Open((Join-Path $selectedRoot $name), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            New-Item -ItemType Directory -Force (Split-Path -Parent "$lockedRoot/$name") | Out-Null
            [IO.File]::WriteAllBytes("$lockedRoot/$name", [byte[]]@(1,0,0,2,42,232,3,0,0,1,0,0,0))
        }
        if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState) {
            $contextSources = Get-Content -LiteralPath "$runtimeProject/content/layouts/dungeon_context.json" -Raw | ConvertFrom-Json
            if ($DungeonContext) {
                $observation = Get-Content -LiteralPath "$runtimeProject/tests/dungeon_context_observation.json" -Raw | ConvertFrom-Json
                foreach ($block in $observation.fixture_blocks.PSObject.Properties.Value) {
                    foreach ($archive in $block.texture_archives) { $contextSources.resource_sources += @{file=('TEXTURE.{0:000}' -f $archive);format='classic-texture-v1'} }
                }
            }
            if ($ItemEquipment -or $CreationDraft -or $CalendarClock -or $DungeonAssembly -or $M1Composition -or $ActorState) { $contextSources.resource_sources += (Get-Content -LiteralPath "$project/tests/location_source_observation.json" -Raw | ConvertFrom-Json).resource_sources }
            foreach ($source in $contextSources.resource_sources) {
                $name = $source.file
                if ($before.ContainsKey($name)) { continue }
                $before[$name] = (Get-FileHash -LiteralPath (Join-Path $selectedRoot $name)).Hash
                $guards += [IO.File]::Open((Join-Path $selectedRoot $name), [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
            }
        }
        $classicLock = [IO.File]::Open("$lockedRoot/ARCH3D.BSA", [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::None)
        $fixture = @{ sandbox = $sandbox.Replace('\','/'); mode = 'classic'; fixture = 'classic-v1'; inputs = @{}
            classic_source = $selectedRoot.Replace('\','/'); unreadable_root = $lockedRoot.Replace('\','/') }
    }
    if ($ModDiscovery) {
        $fixture.mode = 'mods'
        $fixture.fixture = 'mods-v1'
        $modLock = New-ModFixture $sandbox
    }
    if ($DependencyPlanning) {
        $fixture.mode = 'planning'
        $fixture.fixture = 'planning-v1'
    }
    if ($DefinitionPublication) {
        $fixture.mode = 'publication'
        $fixture.fixture = 'publication-v1'
    }
    if ($GeographyInputs) { $fixture.mode = 'geography-inputs'; $fixture.fixture = 'geography-inputs-v1' }
    if ($LayoutInputs) { $fixture.mode = 'layout-inputs'; $fixture.fixture = 'layout-inputs-v1' }
    if ($VariantInputs) { $fixture.mode = 'variant-inputs'; $fixture.fixture = 'variant-inputs-v1'; $report.fixture = 'variant-inputs-v1' }
    if ($FactionQuestInputs) { $fixture.mode = 'faction-quest-inputs'; $fixture.fixture = 'faction-quest-inputs-v1' }
    if ($ItemSpellInputs) { $fixture.mode = 'item-spell-inputs'; $fixture.fixture = 'item-spell-inputs-v1' }
    if ($ActorInputs) { $fixture.mode = 'actor-inputs'; $fixture.fixture = 'actor-inputs-v1' }
    if ($StructuredText) { $fixture.mode = 'structured-text'; $fixture.fixture = 'structured-text-v1' }
    if ($LocaleFonts) { $fixture.mode = 'locale-fonts'; $fixture.fixture = 'locale-fonts-v1' }
    if ($TranslationPreferences) { $fixture.mode = 'translation-preferences'; $fixture.fixture = 'translation-preferences-v1' }
    if ($NativeMedia) { $fixture.mode = 'native'; $fixture.fixture = 'native-v1' }
    if ($MediaReplacements) { $fixture.mode = 'replacements'; $fixture.fixture = 'replacements-v1' }
    if ($ClassicMedia) { $fixture.mode = 'media'; $fixture.fixture = 'media-v1' }
    if ($TextCatalog) {
        $fixture.mode = 'text'
        $fixture.fixture = 'text-v1'
    }
    if ($Randomness) {
        if ($ClassicSource) { throw 'Numeric randomness does not use a classic content source' }
        $fixture = @{ sandbox = $sandbox.Replace('\','/'); mode = 'randomness'; fixture = 'randomness-v1'; inputs = @{} }
    }
    if ($RandomnessSession) {
        if ($ClassicSource) { throw 'Session randomness does not use a classic content source' }
        $fixture = @{ sandbox = $sandbox.Replace('\','/'); mode = 'randomness-session'; fixture = 'randomness-session-v1'; inputs = @{} }
    }
    if ($Formula -or $FormulaFault) {
        $fixture.mode = if ($FormulaFault) { 'formula-fault' } else { 'formula' }
        $fixture.fixture = if ($FormulaExtraError) { 'formula-extra-error-v1' } else { 'formula-v1' }
    }
    if ($ActorState) { $fixture.mode = if ($ItemPersistence) { 'item-persistence_reload' } elseif ($CreationDraft) { 'creation-draft_reload' } elseif ($GroundMovement) { 'ground-movement' } else { 'actor-state' }; $fixture.fixture = if ($GroundMovement) { 'ground-movement-v1' } else { 'actor-state-v1' } }
    if ($ItemEquipment) { $fixture.mode = 'item-equipment'; $fixture.fixture = 'item-equipment-v1' }
    if ($ItemPersistence) { $fixture.mode = 'item-persistence'; $fixture.fixture = 'item-persistence-v1' }
    if ($CalendarClock) { $fixture.mode = 'calendar-clock'; $fixture.fixture = 'calendar-clock-v1' }
    if ($CreationDraft) { $fixture.mode = 'creation-draft'; $fixture.fixture = 'creation-draft-v1' }
    if ($M1Composition) { $fixture.mode = 'm1-composition'; $fixture.fixture = 'm1-composition-v1' }
    if ($DungeonAssembly) { $fixture.mode = 'dungeon-assembly'; $fixture.fixture = $(if ($LocationAssembly) { 'location-assembly-v1' } elseif ($DungeonMarkers) { 'dungeon-markers-v1' } elseif ($DungeonContext) { 'dungeon-context-v1' } else { 'dungeon-assembly-v1' }); $report.fixture = $fixture.fixture }
    $fixture |
        ConvertTo-Json | Set-Content "$sandbox/fixture.json"
    $arguments = @('--max-fps','60','--quit-after','900','--',"--startup-fixture=$sandbox/fixture.json")
    # Ground now includes a separate source-block entry and all stair gaits.
    # Match DEV-014's maintained ground frame allowance; keep full inventories.
    if ($GroundMovement) { $arguments[3] = '1800' }
    # Creation's stock interaction coverage needs the same frame allowance as DEV-014.
    if ($CreationDraft) { $arguments[3] = '1800' }
    if ($NativeMedia) { $arguments[3] = '12000' }
    if ($mode -eq 'headless') { $arguments = @('--headless') + $arguments }
    $engineExit = Invoke-IsolatedExport "$build/Startup.console.exe" $arguments "$run/$mode.log"
    if ($GroundMovement) { $report.child_source_samples += @{ child="$mode-process"; process_exit=$engineExit; frame_limit=1800; result_present=(Test-Path -LiteralPath "$sandbox/result.json") } }
    if ($DungeonAssembly -or $LayoutInputs) { $report.child_source_samples += @{ child="$mode-primary"; before=$before; after=(Get-LayoutSourceHashes $before $selectedRoot) } }
    if (($ItemPersistence -or $CreationDraft -or $GroundMovement -or $DungeonAssembly -or $M1Composition -or $LayoutInputs -or $NativeMedia -or $MediaReplacements -or $TranslationPreferences -or $LocaleFonts -or $ModDiscovery -or $DependencyPlanning -or $DefinitionPublication -or $RandomnessSession) -and $engineExit -eq 0) {
        $fixture.mode = if ($ItemPersistence) { 'item-persistence_reload' } elseif ($CreationDraft) { 'creation-draft_reload' } elseif ($GroundMovement) { 'ground-movement_reload' } elseif ($DungeonAssembly) { 'dungeon-assembly_reload' } elseif ($M1Composition) { 'm1-composition_reload' } elseif ($VariantInputs) { 'variant-inputs_reload' } elseif ($LayoutInputs) { 'layout-inputs_reload' } elseif ($NativeMedia) { 'native_reload' } elseif ($MediaReplacements) { 'replacements_reload' } elseif ($TranslationPreferences) { 'translation-preferences_reload' } elseif ($LocaleFonts) { 'locale-fonts_reload' } elseif ($RandomnessSession) { 'randomness-session_reload' } elseif ($DefinitionPublication) { 'publication_reload' } elseif ($DependencyPlanning) { 'planning_reload' } else { 'mods_reload' }
        if ($ItemPersistence) { $fixture.sandbox = "$sandbox/relaunch".Replace('\','/'); $fixture.restore_from = "$sandbox/item-checkpoint.json".Replace('\','/'); New-Item -ItemType Directory -Force $fixture.sandbox | Out-Null }
        if ($LocaleFonts) { $fixture.sandbox = "$sandbox/relaunch".Replace('\','/') }
        $fixture | ConvertTo-Json -Depth 10 | Set-Content "$sandbox/reload-fixture.json"
        $reloadArguments = @('--max-fps','60','--quit-after','900','--',"--startup-fixture=$sandbox/reload-fixture.json")
        if ($mode -eq 'headless') { $reloadArguments = @('--headless') + $reloadArguments }
        if ($DungeonAssembly -or $LayoutInputs) { $reloadSourceBefore = Get-LayoutSourceHashes $before $selectedRoot }
        $reloadExit = Invoke-IsolatedExport "$build/Startup.console.exe" $reloadArguments "$run/$mode-reload.log"
        if ($DungeonAssembly -or $LayoutInputs) { $report.child_source_samples += @{ child="$mode-reload"; before=$reloadSourceBefore; after=(Get-LayoutSourceHashes $before $selectedRoot) } }
        $reloadReport = if ($ItemPersistence -or $LocaleFonts) { "$sandbox/relaunch/reload-result.json" } else { "$sandbox/reload-result.json" }
        if (!(Test-Path $reloadReport)) { throw 'Missing exported fresh-process result' }
        $reloadResult = Get-Content $reloadReport -Raw | ConvertFrom-Json
		if ($CreationDraft -and !(Test-CreationInventory $reloadResult 'reload')) { throw 'Incomplete exported creation preference fresh-process inventory' }
        if ($GroundMovement -and !(Test-GroundInventory $reloadResult 'reload')) { throw 'Incomplete exported ground reload inventory' }
        if ($DungeonAssembly -and !(Test-DungeonInventory $reloadResult ('reload-' + $mode))) { throw 'Incomplete exported dungeon restart inventory' }
        if ($VariantInputs -and !(Test-VariantInventory $reloadResult 'reload')) { throw 'Incomplete exported variant reload inventory' }
        if ($LayoutInputs -and !$VariantInputs -and !(Test-LayoutInventory $reloadResult 'reload')) { throw 'Incomplete exported layout reload inventory' }
        if ($MediaReplacements -and !(Test-ReplacementInventory $reloadResult 'reload')) { throw 'Incomplete exported replacement reload terminal inventory' }
        if ($NativeMedia -and !(Test-NativeInventory $reloadResult 'reload')) { throw 'Incomplete exported native reload inventory' }
        if ($M1Composition -and !(Test-CompositionInventory $reloadResult ('reload-' + $mode))) { throw 'Incomplete exported M1 relaunch inventory' }
        if ($ItemPersistence -and !(Test-ItemPersistenceInventory $reloadResult ('reload-' + $mode))) { throw 'Incomplete exported ITEM persistence reload inventory' }
        $reloadExpected = if ($ItemPersistence) { @((Get-Content "$PSScriptRoot/../tests/item_persistence_inventory.json" -Raw | ConvertFrom-Json).('reload-' + $mode)).Count } elseif ($GroundMovement) { Get-GroundExpectedCount 'reload' } elseif ($DungeonAssembly) { Get-DungeonExpectedCount ('reload-' + $mode) } elseif ($M1Composition) { Get-CompositionExpectedCount ('reload-' + $mode) } elseif ($VariantInputs) { Get-VariantExpectedCount 'reload' } elseif ($LayoutInputs) { 15 } elseif ($NativeMedia) { Get-NativeExpectedCount 'reload' } elseif ($MediaReplacements -or $TranslationPreferences -or $LocaleFonts) { 10 } elseif ($RandomnessSession) { 15 } else { 8 }
        if ($null -eq $reloadResult.ok -or $reloadResult.count -ne $reloadExpected -or $reloadResult.checks.Count -ne $reloadExpected -or !$reloadResult.engine -or
            ($mode -eq 'rendered' -and $reloadResult.display -eq 'headless') -or
            !(Test-ScriptDiagnostics @("$run/$mode-reload.log") '' $reloadResult)) { throw 'Exported fresh-process restore incomplete' }
        if (!$reloadResult.ok -or @($reloadResult.checks | Where-Object { !(Test-AssertionValue $_.expected $_.actual) }).Count -gt 0) {
            $report.status = 'failed'; throw 'Exported fresh-process assertion failure'
        }
        if ($reloadExit -ne 0) { throw 'Exported fresh process exited unsuccessfully' }
    }
    foreach ($guard in $guards) { $guard.Dispose() }
    $guards = @()
    if ($null -ne $classicLock) { $classicLock.Dispose() }
    if ($null -ne $modLock) { $modLock.Dispose() }
    if (!(Test-Path "$sandbox/result.json")) {
        Get-Content "$run/$mode.log" -Tail 30
        throw "Exported startup failed: $mode; $run"
    }
    $result = Get-Content "$sandbox/result.json" -Raw | ConvertFrom-Json
    if (!$EnemyCheckpoint) { $report.engine = $result.engine }
    if ($DungeonAssembly -and !(Test-DungeonInventory $result $mode)) { throw 'Incomplete exported dungeon inventory' }
    if ($VariantInputs -and !(Test-VariantInventory $result $mode)) { throw 'Incomplete exported variant inventory' }
    if ($LayoutInputs -and !$VariantInputs -and !(Test-LayoutInventory $result $mode)) { throw 'Incomplete exported layout inventory' }
    if ($GeographyInputs -and !(Test-GeographyInventory $result $mode)) { throw 'Incomplete exported geographic assertion inventory' }
    if ($FactionQuestInputs -and !(Test-FactionQuestInventory $result $mode)) { throw 'Incomplete exported faction/quest assertion inventory' }
    if ($ItemSpellInputs -and !(Test-ItemSpellInventory $result $mode)) { throw 'Incomplete exported item/spell assertion inventory' }
    if ($CreationDraft -and !(Test-CreationInventory $result $mode)) { throw 'Incomplete exported creation inventory' }
    if ($CalendarClock -and !(Test-CalendarInventory $result $mode)) { throw 'Incomplete exported calendar inventory' }
    if ($GroundMovement -and !(Test-GroundInventory $result $mode)) { throw 'Incomplete exported ground inventory' }
    if ($ItemPersistence -and !(Test-ItemPersistenceInventory $result $mode)) { throw 'Incomplete exported ITEM persistence inventory' }
    if ($ItemEquipment -and !(Test-ItemEquipmentInventory $result $mode)) { throw 'Incomplete exported equipment and condition inventory' }
    if ($ActorState -and !$ItemPersistence -and !$GroundMovement -and !(Test-ActorStateInventory $result $mode)) { throw 'Incomplete exported actor state inventory' }
    if ($ActorInputs -and !(Test-ActorInventory $result $mode)) { throw 'Incomplete exported actor input assertion inventory' }
    if ($NativeMedia -and !(Test-NativeInventory $result $mode)) { throw 'Incomplete exported native terminal inventory' }
    if ($MediaReplacements -and !(Test-ReplacementInventory $result $mode)) { throw 'Incomplete exported replacement terminal inventory' }
    if ($ClassicMedia -and !(Test-MediaInventory $result $mode)) { throw 'Incomplete or changed exported media terminal inventory' }
    $report.native_sha256 = (Get-FileHash "$project/native/storage/bin/storage_windows.dll" ).Hash
    $report.executable_sha256 = (Get-FileHash "$build/Startup.exe" ).Hash
    if ($null -eq $result.ok -or !$result.engine -or $result.checks.Count -ne $result.count -or
        ($mode -eq 'rendered' -and $result.display -eq 'headless')) { throw 'Incomplete exported terminal report' }
    $diagnosticScenario = if ($ItemPersistence) { '' } elseif ($GroundMovement) { 'ground-movement' } elseif ($ActorState) { 'actor-state' } elseif ($NativeMedia) { 'native' } elseif ($FormulaFault) { 'formula-fault' } else { '' }
    if (!(Test-ScriptDiagnostics @("$run/$mode.log") $diagnosticScenario $result)) { throw 'Exported unexpected or unmatched script error' }
    if (!$result.ok -or @($result.checks | Where-Object { !(Test-AssertionValue $_.expected $_.actual) }).Count -gt 0) { $report.status = 'failed'; throw "Exported startup assertions failed: $mode; $run" }
    if ($engineExit -ne 0) { throw 'Export process exited unsuccessfully' }
    $after = @{}
    foreach ($name in $before.Keys) {
        $after[$name] = (Get-FileHash -LiteralPath (Join-Path $selectedRoot $name) -Algorithm SHA256).Hash
        if ($after[$name] -ne $before[$name]) { throw 'Classic source changed' }
    }
    if ($M1Composition -and !(Test-CompositionInventory $result $mode)) { throw 'Incomplete exported M1 inventory' }
    $expected = if ($ItemEquipment) { @((Get-Content "$PSScriptRoot/../tests/item_equipment_inventory.json" -Raw | ConvertFrom-Json).$mode).Count } elseif ($EnemyCheckpoint -or $CreationDraft -or $CalendarClock) { $result.count } elseif ($ActorState) { $result.count } elseif ($DungeonAssembly) { Get-DungeonExpectedCount $mode } elseif ($M1Composition) { Get-CompositionExpectedCount $mode } elseif ($VariantInputs) { Get-VariantExpectedCount $mode } elseif ($LayoutInputs) { if ($mode -eq 'headless') {369} else {372} } elseif ($GeographyInputs) { if ($mode -eq 'headless') {200} else {202} } elseif ($FactionQuestInputs) { if ($mode -eq 'headless') {132} else {134} } elseif ($ItemSpellInputs) { if ($mode -eq 'headless') {160} else {162} } elseif ($ActorInputs) { if ($mode -eq 'headless') {236} else {238} } elseif ($NativeMedia) { Get-NativeExpectedCount $mode } elseif ($MediaReplacements) { if ($mode -eq 'headless') {168} else {173} } elseif ($ClassicMedia) { if ($mode -eq 'headless') {119} else {136} } elseif ($TranslationPreferences) { if ($mode -eq 'headless') {149} else {164} } elseif ($LocaleFonts) { if ($mode -eq 'headless') {419} else {441} } elseif ($StructuredText) { if ($mode -eq 'headless') {284} else {294} } elseif ($TextCatalog) { if ($mode -eq 'headless') {121} else {127} } elseif ($DefinitionPublication) { if ($mode -eq 'headless') {111} else {117} } elseif ($DependencyPlanning) { if ($mode -eq 'headless') {87} else {101} } elseif ($ModDiscovery) { if ($mode -eq 'headless') {119} else {136} } else { if ($mode -eq 'headless') {97} else {100} }
    $formulaExpected = if ($FormulaFault) { 18 } elseif ($mode -eq 'headless') { 82 } else { 84 }
    if (($Formula -or $FormulaFault) -and $result.count -ne $formulaExpected) { throw 'Incomplete formula export inventory' }
    $sessionExpected = if ($mode -eq 'headless') { 115 } else { 116 }
    if ($RandomnessSession -and $result.count -ne $sessionExpected) { throw 'Incomplete session random export inventory' }
    if ($Randomness -and $result.count -ne 108) { throw 'Incomplete numeric export inventory' }
    if ($ClassicSource -and !$Formula -and !$FormulaFault -and $result.count -ne $expected) { throw 'Incomplete owner export result' }
    $checks += @{ scenario = "exported-$mode"; actual = 'pass'; assertions = $result.count; process_exit = $engineExit
        source_before = $before; source_after = $after; result = "$sandbox/result.json" }
    if ($ItemPersistence -or $CreationDraft -or $GroundMovement -or $DungeonAssembly -or $M1Composition -or $LayoutInputs -or $NativeMedia -or $MediaReplacements -or $TranslationPreferences -or $LocaleFonts -or $ModDiscovery -or $DependencyPlanning -or $DefinitionPublication -or $RandomnessSession) { $checks[-1].reload = @{ assertions = $reloadExpected; process_exit = $reloadExit; result = $reloadReport } }
    if ($NativeMedia) {
        if (!$result.native_cleanup.ok) { throw 'Exported native consumer cleanup failed.' }
        $checks[-1].capabilities = $result.observations.capabilities
        $pwsh = (Get-Process -Id $PID).Path
        & $pwsh -NoProfile -File "$PSScriptRoot/verify_native_libraries.ps1" -Mode $mode -ClassicSource $ClassicSource -ExportDirectory $build
        if ($LASTEXITCODE -ne 0) { throw 'Exported isolated dependency fault matrix failed.' }
        & $pwsh -NoProfile -File "$PSScriptRoot/verify_native_libraries.ps1" -Mode $mode -ClassicSource $ClassicSource -ExportDirectory $build -BankRecovery
        if ($LASTEXITCODE -ne 0) { throw 'Exported PCK default-bank fault matrix failed.' }
    }
    $report.checks = $checks
}
}
$report.ok = $true
$report.status = 'passed'
$report.native_sha256 = (Get-FileHash "$project/native/storage/bin/storage_windows.dll").Hash
$report.executable_sha256 = (Get-FileHash "$build/Startup.exe").Hash
if (!$NativeRestoreCheckpoint -and !$SaveCheckpoint -and !$EnemyCheckpoint -and !$LootCheckpoint) { $report.engine = $result.engine }
Write-Output "Windows $Configuration export PASS: headless and rendered startup; evidence: $run"
} catch {
    $report.error = $_.Exception.Message
    Write-Output "Windows $Configuration export $($report.status): $run/result.json"
} finally {
    if ($null -ne $modLock) { $modLock.Dispose() }
    foreach ($guard in $guards) { $guard.Dispose() }
    if ($null -ne $classicLock) { $classicLock.Dispose() }
    $env:APPDATA = $priorRoaming
    $env:LOCALAPPDATA = $priorLocal
    $report | ConvertTo-Json -Depth 12 | Set-Content "$run/result.json"
}
if ($report.status -eq 'passed') { exit 0 }
if ($report.status -eq 'failed') { exit 1 }
exit 2
