param(
    [ValidateSet('headless','rendered')][string]$Mode='headless',
    [ValidateSet('night','still','warm','day','visual','plain','installed','loose','invalid','retry','fallback','street','street-fallback','restore','inn','inn-title','inn-visual','inn-day','inn-plain','inn-loose','inn-invalid','inn-failure','inn-room','inn-air')][string]$PaceCase='night',
    [ValidateSet('town-pace-writer','town-pace','town-night-writer','town-night','town-world','town-world-away','town-world-read','town-world-grab','town-world-guard','town-world-many','town-world-picked','area-reactivate','area-scopes','area-timer','origin-areas-world','area-policy','town-world-expire','rdb-gate','town-notes','rdb-inputs','rdb-geometry','rdb-mod-play','rdb-play','rdb-markers','rdb-markers-read','rdb-markers-mod','rdb-markers-repair','town-notes-read','rdb-read','rdb-actions','rdb-strike','rdb-continue','rdb-outside','rdb-changed','rdb-mod','town-fast-route','town-fast-setup','town-fast-live','town-fast-arch','town-fast-writer','town-fast-reader','town-fast-interrupt','town-fast-quest','town-fast-quest-stop','town-fast-payment','town-fast-retry','town-fast-mod','town-fast-mod-read','town-fast-invalid','town-fast-quote','town-map-inputs','town-map','town-map-read','town-map-mod','town-map-mod-read','town-map-invalid','town-auto-inputs','town-market','town-auto-geometry','town-auto-mod','town-auto','town-auto-read','town-inputs','town-writer','town-door','town-placed-inputs','town-placed-property','town-placed-mod','town-placed-recovery','town-placed-drain','town-placed-empty','town-placed-read','town-placed-invalid','town-placed-hours','town-placed-block','town-placed-inn','town-keeper','town-keeper-mod','town-keeper-shop','town-placed-quest','town-placed-quest-read','town-crowd-inputs','town-crowd-edge','town-crowd-walk','town-crowd-writer','town-crowd-reader','town-crowd-inside','town-crowd-mod','town-crowd-mod-read','town-crowd-invalid','town-crowd-growth','town-fast-day','town-crowd-cost','town-edge','town-walk','town-return','town-failure','town-effect','town-loss','town-mod','town-loose','town-street','town-room','town-changed','town-invalid','town-growth','discovery-stock','area-map','origin-areas-discovery','origin-areas-catalog','origin-areas-known','origin-areas-invalid','area-discovery','area-knowledge','area-discovery-loose','area-moved','area-removed','remains-unsafe','remains-motion','remains-control','remains-open','remains-closed','remains-settled','remains-loss','remains-ride','remains-read','remains-block','remains-loose','remains-review','water-inputs','area-water-coast','area-water-town','area-water-lake','area-water-loose','area-water-town-mod','area-water-repair','area-water-contact','area-water-seam','area-water-read','area-water-invalid','terrain-smoke','terrain-physical','terrain-seams','origin-ground','area-ground','area-ground-slopes','area-ground-slopes-read','area-ground-slopes-ramps','area-ground-climb','area-ground-climb-read','area-ground-texture','origin-slopes-mod','origin-slopes-loose','area-ground-invalid','area-ground-loss','area-ground-mod','terrain-jobs','terrain-cells','terrain-review','terrain-growth','origin-areas-fit','origin-areas-terrain','area-terrain','area-winter','area-recolor','area-capacity','smoke','origin','origin-installed','origin-stock','origin-areas','origin-areas-presence','origin-areas-review','origin-areas-smoke','origin-areas-growth','origin-areas-live','origin-areas-edge','area-presence','area-seam','area-play','area-routes','area-failure','area-loss','area-local-loss','area-flight','origin-review','origin-edge','origin-physical','origin-failure','origin-view','origin-reload','origin-changed','expiry-smoke','expiry-stock','expiry-boundary','expiry-owner','expiry-cost','expiry-play','expiry-writer','expiry-mod','expiry-loose','expiry-changed','expiry-review','lights-smoke','lights-owner','lights-play','lights-writer','lights-mod','lights-changed','lights-review','inventory','special','special-mod','special-items','book-info','book-info-mod','book-info-entry','book-reader-cost','book-reader-stock','book-reader-installed','book-reader-loose','book-reader-load','book-reader-switch','town-placed-book','town-placed-book-read','special-stock','special-powers','quick-smoke','quick-play','quick-bolt','quick-views','quick-window','quick-actions','quick-writer','quick-strict','quick-loose','quick-changed','quick-review','quick-potion-review','trip','room','journey','bend','upper','corridor','writer','reader','outside','returned','incompatible','missing-items','delay','disposition','installed','loose','growth','high-inputs','poison-inputs','poison-play','poison-immediate','poison-review','high-poison','high-poison-loose','high-setup','high-classic','high-alternate','high-retry','high-blocked','high-validation','high-installed','high-loose','high-mapped','high-weighted','high-changed','poison-changed')][string]$Focus='smoke',
    [string]$ReadRun='',
    [ValidateRange(0,10000)][int]$EdgeDelayMilliseconds=1300,
    [string]$ClassicSource='C:/Games/Daggerfall/arena2',
    [string]$Godot='C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe',
    [int]$TimeoutSeconds=400,
    [ValidateSet('stock','mod','guild','invalid','empty','many','fault','seller','potion')][string]$Commerce,
    [switch]$QuestPayload,
    [switch]$PlayQuest,
    [switch]$GuidePrompt,
    [switch]$Cutoffs,
    [ValidateSet('committed','blue','released','mixed','claimed','prompt','answer','road','signal','gate','tower','deferred','expired','waiting','interrupted','completed','retry','knowledge','handin','cleanup','inactive','item','many')][string]$ResumeQuest='',
    [string[]]$PayloadRun=@(),
    [switch]$GatedQuest,
    [switch]$QueueAtGate,
    [switch]$InactiveMark,
    [switch]$ItemWatch,
    [switch]$GuideReview,
    [switch]$PayloadAudit,
    [switch]$PayloadNegatives,
    [switch]$PayloadRelabel,
    [switch]$PreJobOnly,
    [switch]$QuestReview,
    [switch]$QuestSites,
    [switch]$QuestResources,
    [ValidateSet('probe','shop','applicant','sorcerer','order','write','read','mod','reload','mismatch','visit','claim','blocked','retry','used','inactive','return','services','offers','rewards','inspection','sky','sky-road','sky-stop','sky-check','sky-cancel','sky-late','sky-ready','sky-block','sky-revoke','sky-retry','sky-retire','picker','guild-mod','sky-mod')][string]$Membership,
    [switch]$Work,
    [ValidateSet('visit','policy','issuer','notes','empty')][string]$WorkCase,
    [switch]$Talk,
    [switch]$TalkMod,
    [switch]$KeeperCosts,
    [switch]$Standing,
    [switch]$Politics,
    [ValidateSet('stock','mod','ongoing','mod-ongoing')][string]$PoliticalUpdates,
    [switch]$Regional,
    [switch]$StandingMismatch,
    [ValidateSet('clean','recovery','group')][string]$QuestDeaths='',
    [switch]$QuestKnowledge,
    [ValidateSet('installed','loose')][string]$IndoorMap,
    [switch]$QuestRecovery,
    [ValidateSet('summer','edge','desert','shift','snow','art','room','return','incompatible','repair','fault','mixed','invalid','boundary')][string]$Seasonal,
    [ValidateSet('stock','plain','capture','installed','loose','invalid','refusal','snapshot','snapshot-edge','snapshot-ground','snapshot-far','snapshot-tint','snapshot-invalid','snapshot-boards','snapshot-boards-invalid')][string]$NightCase='stock',
    [switch]$SlopeProbe,
    [switch]$AutomapArch,
    [ValidateSet('cost','play','installed','loose','tiles','tile-cost','legacy','disabled')][string]$MapReview,
    [ValidateSet('cost','play','installed','loose','forecast')][string]$TravelReview,
    [switch]$VerboseEngine
)
if($TravelReview -and ($Seasonal -or $Focus -ne $(if($TravelReview -eq 'forecast'){'town-fast-retry'}else{'town-fast-writer'}))){throw 'Use forecast with town-fast-retry and other TravelReview modes with town-fast-writer.'}
if($MapReview -and $Focus -ne 'town-map'){throw 'Use -MapReview with town-map.'}
if($Commerce -eq 'guild'){
    if(!(($Focus -eq 'town-placed-quest' -and $Membership -eq 'sorcerer') -or
         ($Focus -eq 'town-placed-quest-read' -and $Membership -eq 'visit'))){throw 'Use the sorcerer writer or visit reader.'}
}elseif($Commerce -eq 'invalid'){
    if($Focus -ne 'town-placed-inputs'){throw 'Select the placed input course.'}
}elseif($Commerce -and $Focus -notin 'town-door','town-street'){throw 'Select the store writer or reader.'}
if($PoliticalUpdates){
    if($Politics -or $Focus -notin 'town-placed-quest','town-placed-quest-read' -or ($PoliticalUpdates -like '*ongoing' -and $Focus -ne 'town-placed-quest-read')){throw 'Choose stock or mod in the occupied writer and the matching live or ongoing reader.'}
    $Standing=$true
}
if($Politics){
    if($Focus -notin 'town-placed-quest','town-placed-quest-read'){throw 'Use -Politics with the occupied quest writer or reader.'}
    $Standing=$true
}
if($Membership){
    $course=if($Membership -in 'read','reload','mismatch','visit','claim','blocked','retry','used','inactive','return','services','offers','rewards','inspection','sky','sky-road','sky-stop','sky-check','sky-cancel','sky-late','sky-ready','sky-block','sky-revoke','sky-retry','sky-retire','picker'){'town-placed-quest-read'}else{'town-placed-quest'}
    if($Focus -ne $course -or $Standing -or $StandingMismatch -or $QuestSites -or $QuestReview -or $QuestRecovery -or $QuestResources -or $QuestKnowledge -or $QuestDeaths){throw "Use -Membership $Membership with -Focus $course alone."}
}
if($PSBoundParameters.ContainsKey('NightCase') -and $Focus -ne 'town-night'){throw 'Select town-night and a compatible disposable save for -NightCase.'}
if($SlopeProbe -and $Focus -notlike '*-slopes*'){throw 'Select a slope course for -SlopeProbe.'}
if($Focus -eq 'origin-view' -and $Mode -ne 'rendered'){throw 'Use rendered mode for the hands-on check.'}
if($Standing -and ($Focus -notin @('town-placed-quest','town-placed-quest-read','town-fast-quest','town-fast-quest-stop') -or $QuestReview -or $QuestRecovery -or $QuestResources -or $QuestKnowledge)){throw 'Choose standing in the occupied writer/reader or short travel course.'}
if($QuestDeaths){
    if($Focus -ne 'rdb-gate'){throw 'Use Castle gate for quest deaths.'}
    $QuestResources=$true
}
if($QuestResources){
    if($QuestKnowledge -or ($Focus -notin @('town-placed-quest-read','rdb-gate') -and !($PlayQuest -and $Focus -eq 'town-placed-quest'))){throw 'Choose the occupied reader or gate for quest resources.'}
    $QuestSites=$true
}
if($QuestKnowledge -and (!$QuestSites -or ($Focus -ne 'town-placed-quest-read' -and !($PlayQuest -and $Focus -eq 'town-placed-quest')))){throw 'Quest knowledge requires the occupied reader with -QuestSites.'}
if($QuestSites -and ($QuestReview -or $QuestRecovery)){throw 'Select only one quest course.'}
if($QuestRecovery -and $Focus -notin @('town-placed-quest','town-placed-quest-read')){throw 'Use the occupied quest writer or reader for fault recovery.'}
# Targeted crossing only. Cold readers reuse the exact writer storage.
if($IndoorMap -and $Focus -ne 'area-map' -and !($Focus -eq 'town-placed-quest-read' -and $QuestKnowledge)){
    throw 'Select the saved notebook or occupied Clue reader for indoor browsing overrides.'
}
$ErrorActionPreference='Stop'
if($GuidePrompt){
    $applicant=$Focus -eq 'town-placed-quest' -and $Membership -eq 'applicant' -and !$PlayQuest
    $guideWriter=$Focus -eq 'town-placed-quest-read' -and $Membership -eq 'sky-road' -and $PlayQuest
    if($ResumeQuest -or !($applicant -or $guideWriter)){throw 'Use GuidePrompt for an isolated applicant or the sky-road PlayQuest writer.'}
}
$project=[IO.Path]::GetFullPath("$PSScriptRoot/..")
$run=Join-Path $project ('tests/.checks/ph-crossing-'+$Mode+'-'+[Guid]::NewGuid().ToString('N'))
if($Focus -in @('reader','outside','returned','remains-read')){
    $run=[IO.Path]::GetFullPath($ReadRun)
    $allowed=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$run.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath (Join-Path $run 'crossing.json'))){throw 'Reader requires an existing owned PH crossing run with committed expected facts.'}
}
if(!(Test-Path -LiteralPath $run)){New-Item -ItemType Directory -Path $run | Out-Null}
if($AutomapArch){
    if($Focus -ne 'smoke'){throw 'Select smoke for the PH automap arch return.'}
    New-Item -ItemType File -Path "$run/automap-arch" | Out-Null
}
if($GuidePrompt){New-Item -ItemType File -Path "$run/guide-prompt" | Out-Null}
if($Focus -in 'town-pace','town-night','book-reader-load','book-reader-switch','town-placed-book-read' -or $Focus -like 'area-*' -or $Focus -in @('town-world-expire','town-world-away','town-world-read','town-world-grab','town-world-guard','town-world-many','town-world-picked','rdb-markers','rdb-markers-read','rdb-markers-mod','rdb-markers-repair','town-notes-read','rdb-read','rdb-actions','rdb-strike','rdb-continue','rdb-outside','rdb-changed','town-auto-read','town-map-read','town-map-mod-read','town-fast-reader','town-fast-mod-read','town-crowd-reader','town-crowd-inside','town-placed-recovery','town-placed-drain','town-placed-empty','town-placed-read','town-placed-quest-read','town-crowd-mod-read','town-street','town-room','town-changed','town-failure','town-effect','town-loss','incompatible','missing-items','high-changed','poison-changed','quick-changed','lights-changed','expiry-changed','origin-changed','origin-view','origin-reload')){
    $sourceRun=[IO.Path]::GetFullPath($ReadRun)
    $allowed=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$sourceRun.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath (Join-Path $sourceRun 'crossing.json'))){throw 'This course requires a prior owned crossing generation.'}
    New-Item -ItemType Directory -Path (Join-Path $run 'user') | Out-Null
    Copy-Item -LiteralPath (Join-Path $sourceRun 'user/saves') -Destination (Join-Path $run 'user/saves') -Recurse
    if(($Work -or $Membership -eq 'picker') -and $Focus -eq 'town-placed-quest-read'){
        New-Item -ItemType Directory -Path (Join-Path $run 'user/settings') | Out-Null
        # Preserve the quest preference verbatim. As for the other fixtures,
        # select the classic folder only after installing this run's packages.
        $ini=Get-Content -LiteralPath (Join-Path $sourceRun 'user/settings/settings.ini') -Raw
        ($ini -replace '(?m)^classic_path=.*$', 'classic_path=""').Replace('show_setup=false','show_setup=true') | Set-Content -LiteralPath (Join-Path $run 'user/settings/settings.ini') -Encoding utf8NoBOM -NoNewline
    }
    Copy-Item -LiteralPath (Join-Path $sourceRun 'crossing.json') -Destination (Join-Path $run 'crossing.json')
    if($Focus -like 'area-ground-slopes*'){
        $writer=Get-Content -Raw -LiteralPath (Join-Path $sourceRun 'result.json') | ConvertFrom-Json
        $stage=if($Focus -eq 'area-ground-slopes-read'){'area-ground-slopes'}else{'origin-ground'}
        if(!$writer.ok -or $writer.stage -ne $stage -or ($writer.display -eq 'headless') -ne ($Mode -eq 'headless')){throw "Use a passing $Mode $stage writer."}
    }
    $purpose=if($Focus -eq 'origin-view'){'Hands-on check from copied exterior save'}elseif($Focus -eq 'origin-reload'){'Replacement with stale callback from previous exterior session'}elseif($Focus -like 'rdb-*'){'Generated dungeon crossing and restore'}elseif($Focus -like 'area-*'){'Focused exterior residency reader'}else{'Incompatible content load against copied generation'}
    if($Focus -eq 'town-pace'){$purpose="Arkhope from copied exterior save, $PaceCase"}
    if($Focus -eq 'town-night'){$purpose="Town street from copied native save, $NightCase"}
    if($Focus -in 'town-placed-book-read','book-reader-load','book-reader-switch'){$purpose='Reopen a saved passage through the authorized reader'}
    if($Focus -eq 'town-placed-quest-read'){$purpose='Occupied quest session from copied shop generation'}
    @{source=$sourceRun;purpose=$purpose;expected_sha256=(Get-FileHash -LiteralPath (Join-Path $run 'crossing.json')).Hash} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $run 'inherited-input.json')
}
if($Cutoffs){
    if($ResumeQuest -ne 'prompt'){throw 'Use the guide question for the cutoff checks.'}
    New-Item -ItemType File -Path (Join-Path $run 'cutoffs') | Out-Null
}
if($PlayQuest -or $ResumeQuest){
    if($QuestPayload -or $PayloadRun -or $GatedQuest -or (!$Membership -and !$QuestDeaths -and !$QuestKnowledge -and !$QuestResources -and !$Talk)){throw 'Choose a supported player course without private payloads.'}
    New-Item -ItemType File -Path (Join-Path $run 'play-quest') | Out-Null
    if($ResumeQuest){
        $from=[IO.Path]::GetFullPath($ReadRun)
        $checks=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))
        if((Split-Path $from) -ne $checks -or !(Test-Path -LiteralPath "$from/quest-$ResumeQuest.json")){throw 'Use a player writer with the requested generation.'}
        if(!(Test-Path "$run/user/saves")){
            New-Item -ItemType Directory -Path "$run/user" -Force | Out-Null
            Copy-Item -LiteralPath "$from/user/saves" -Destination "$run/user/saves" -Recurse
        }
        Copy-Item -LiteralPath "$from/quest-$ResumeQuest.json" -Destination "$run/resume-quest.json"
        if($ResumeQuest -eq 'prompt' -and (Test-Path -LiteralPath "$from/guide-prompt")){Copy-Item -LiteralPath "$from/guide-prompt" -Destination "$run/guide-prompt"}
    }
}
if($QuestPayload -or $PayloadRun){
    if(!$Membership -and !$QuestDeaths){throw 'Select the matching occupied quest or Castle gate content.'}
    New-Item -ItemType File -Path (Join-Path $run 'quest-payload') | Out-Null
}
if($QueueAtGate){
    if((!$QuestPayload -and !$PlayQuest) -or $PayloadRun -or $QuestDeaths -ne 'clean'){throw 'QueueAtGate needs the clean Castle writer.'}
    New-Item -ItemType File -Path (Join-Path $run 'queue-at-gate') | Out-Null
}
if($GuideReview){
    if($Mode -ne 'rendered' -or $ResumeQuest -ne 'prompt' -or $Cutoffs){throw 'Guide review needs the rendered guide reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'guide-review') | Out-Null
}
if($ItemWatch -or $ResumeQuest -eq 'item'){
    if($Membership -ne 'sky-mod' -or $ResumeQuest -notin @('waiting','item')){throw 'Select a Guild Signal reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'item-watch') | Out-Null
}
if($InactiveMark){
    if(!$GatedQuest -and !($Membership -eq 'guild-mod' -and ($PlayQuest -or $ResumeQuest -eq 'mixed'))){throw 'Use the gated control or public mixed course.'}
    if($PlayQuest){New-Item -ItemType File -Path (Join-Path $run 'haven') | Out-Null}
    New-Item -ItemType File -Path (Join-Path $run 'inactive-mark') | Out-Null
}
if($GatedQuest -and !$PayloadRun){throw 'GatedQuest requires a private payload reader.'}
if($PayloadNegatives){
    if(!$PayloadRun -or $Membership -ne 'sorcerer'){throw 'Negatives require a stock reader with Blue Chalk.'}
    New-Item -ItemType File -Path (Join-Path $run 'payload-negatives') | Out-Null
}
if($ResumeQuest -eq 'inactive'){New-Item -ItemType File -Path (Join-Path $run 'haven') | Out-Null}
if($PayloadRelabel){
    if((!$PayloadRun -and $ResumeQuest -ne 'mixed') -or $Membership -ne 'guild-mod' -or $PayloadAudit){throw 'Relabel requires a Charter reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'payload-relabel') | Out-Null
}
if($PayloadAudit){
    if((!$PayloadRun -and $ResumeQuest -ne 'mixed') -or $Membership -ne 'guild-mod'){throw 'Audit requires a Charter reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'payload-audit') | Out-Null
}
if($PreJobOnly){
    if(!$ReadRun -or $Membership -ne 'rewards'){throw 'Pre-job check requires a rewards reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'pre-job') | Out-Null
}
foreach($writerRun in $PayloadRun){
    $inputRoot=(Resolve-Path -LiteralPath $writerRun).Path
    $parent=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))
    if(($Focus -ne 'town-placed-quest' -and !$QuestDeaths) -or (Split-Path $inputRoot) -ne $parent -or !(Test-Path -LiteralPath "$inputRoot/payloads")){throw 'Select an exact payload writer root and matching content.'}
    New-Item -ItemType Directory -Force -Path "$run/payloads" | Out-Null
    foreach($file in (Get-ChildItem -LiteralPath "$inputRoot/payloads" -File -Filter '*.zip')){
        if($file.Name -cnotmatch '^[a-z]+-[0-9]+-[0-9]+-[0-9]+-[a-f0-9]{64}\.zip$' -or $file.Length -gt 64MB){throw 'Invalid payload fixture.'}
        Copy-Item -LiteralPath $file.FullName -Destination "$run/payloads"
    }
}
if($QuestDeaths -and $ReadRun -and !$ResumeQuest){
    $sourceRun=[IO.Path]::GetFullPath($ReadRun)
    $allowed=[IO.Path]::GetFullPath((Join-Path $project 'tests/.checks'))+[IO.Path]::DirectorySeparatorChar
    if(!$sourceRun.StartsWith($allowed,[StringComparison]::OrdinalIgnoreCase) -or !(Test-Path -LiteralPath (Join-Path $sourceRun 'quest-generation.json'))){throw 'Missing pre-quest generation.'}
    New-Item -ItemType Directory -Path (Join-Path $run 'user') | Out-Null
    Copy-Item -LiteralPath (Join-Path $sourceRun 'user/saves') -Destination (Join-Path $run 'user/saves') -Recurse
    Copy-Item -LiteralPath (Join-Path $sourceRun 'quest-generation.json') -Destination $run
}
if($Commerce){Set-Content -LiteralPath (Join-Path $run 'commerce') -Value $Commerce -Encoding ascii}
if($QuestDeaths){Set-Content -LiteralPath (Join-Path $run 'quest-deaths') -Value $QuestDeaths -Encoding ascii}
if($Politics){
    New-Item -ItemType File -Path (Join-Path $run 'politics') | Out-Null
}
if($Regional){
    if(!$PoliticalUpdates -and $Focus -ne 'town-placed-inn'){throw 'Regional needs a political writer, reader or the inn.'}
    New-Item -ItemType File -Path (Join-Path $run 'regional') | Out-Null
}
if($PoliticalUpdates){Set-Content -LiteralPath "$run/updates" -Value $PoliticalUpdates}
if($StandingMismatch){
    if(!$Standing -or $Focus -ne 'town-placed-quest-read'){throw 'Use -StandingMismatch only with -Standing in a fresh occupied reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'standing-mismatch') | Out-Null
}
if($WorkCase){
    if(($WorkCase -in 'visit','notes','empty' -and $Focus -ne 'town-crowd-reader') -or
       ($WorkCase -in 'policy','issuer' -and $Focus -ne 'town-placed-quest')){throw 'Use visit, notes or empty with the street reader, or policy or issuer with the occupied writer.'}
    $Work=$true
    New-Item -ItemType File -Path (Join-Path $run "work-$WorkCase") | Out-Null
}
if($Work){
    if($Focus -notin @('town-crowd-writer','town-crowd-reader','town-placed-quest','town-placed-quest-read')){throw 'Use -Work with a street or shop writer/reader.'}
    $Talk=$true
    if($Focus -like 'town-placed-*'){$Standing=$true}
    New-Item -ItemType File -Path (Join-Path $run 'work') | Out-Null
}
if($TalkMod){
    if($Focus -notin @('town-crowd-writer','town-crowd-reader')){throw 'Use -TalkMod with a street writer or reader.'}
    $Talk=$true
    New-Item -ItemType File -Path (Join-Path $run 'talk-mod') | Out-Null
}
if($Talk){New-Item -ItemType File -Path (Join-Path $run 'talk') | Out-Null}
if($Standing){New-Item -ItemType File -Path (Join-Path $run 'standing') | Out-Null}
if($Focus -like 'book-reader-*'){$extra+='tests/book_reader_cases.gd'}
if($Focus -in 'book-info-entry','book-reader-stock'){$extra+=@('tests/created_entry_cases.gd','tests/creation_identity_ui_cases.gd','tests/creation_biography_ui_cases.gd','tests/title_cases.gd')}
if($QuestResources){New-Item -ItemType File -Path (Join-Path $run 'quest-resources') | Out-Null}
if($QuestSites){
    if($Focus -notin @('town-placed-quest-read','town-fast-quest','town-fast-quest-stop','rdb-gate') -and !($PlayQuest -and $Focus -eq 'town-placed-quest')){throw 'Choose the occupied reader, short travel or gate for sites.'}
    New-Item -ItemType File -Path (Join-Path $run 'quest-sites') | Out-Null
}
if($QuestKnowledge){New-Item -ItemType File -Path (Join-Path $run 'quest-knowledge') | Out-Null}
if($TravelReview){Set-Content -LiteralPath "$run/travel-review" -Value $TravelReview}
if($MapReview){Set-Content -LiteralPath "$run/map-review" -Value $MapReview}
if($IndoorMap){Set-Content -LiteralPath "$run/indoor-map" -Value $IndoorMap}
if($QuestRecovery){
    New-Item -ItemType File -Path (Join-Path $run 'quest-recovery') | Out-Null
}
if($QuestReview){
    if($Mode -ne 'rendered' -or $Focus -ne 'town-placed-quest-read'){throw 'Manual quest review uses the rendered occupied reader.'}
    New-Item -ItemType File -Path (Join-Path $run 'review-quest') | Out-Null
}
$identity=[ordered]@{head=(& git -C "$project/.." rev-parse HEAD);engine_sha256=(Get-FileHash -LiteralPath $Godot).Hash;files=[ordered]@{}}
$extra=@('tests/discovery_cases.gd','tests/world_origin_cases.gd','tests/ph_geometry_cases.gd','tests/ph_movement_cases.gd','tests/ph_door_cases.gd','tests/ph_lift_cases.gd','tests/ph_crossing_cases.gd','tests/ph_crossing_mods.gd','tests/ph_lift_physics_cases.gd','tests/m2_persistence_cases.gd','tests/m2_entry_cases.gd','tests/dungeon_opening_geometry_observation.json','tools/verify_ph_geometry.ps1','tools/verify_ph_crossing.ps1','project.godot','scenes/startup.tscn','native/storage/bin/storage_windows.dll','native/media/bin/media_windows.dll')
$extra+=@('tests/ph_return_cases.gd','tests/ph_return_inputs.gd','tests/ph_weapon_poison.gd','tests/ph_weapon_duels.gd','tests/ph_weapon_review.gd','tests/ph_return_mods.gd','tests/fixtures/StrongholdNightblade/mod.json','tests/fixtures/StrongholdNightblade/population.json','tests/ph_stronghold_cases.gd','tests/ph_marker_placement.gd','tests/ph_population_setting_cases.gd','tests/ph_ambient_roster_cases.gd','tests/ph_rest_cases.gd','tests/ph_ambient_effect_cases.gd','tests/magic_casting_cases.gd','tools/build_enemy_visual_catalog.gd')
$extra+=@('tests/outdoor_drop_cases.gd','tests/map_mod_cases.gd','content/text/save_slots.csv','tests/automap_crossing.gd','tests/ph_automap_cases.gd','tests/automap_marker_input.gd','tests/map_cases.gd','tests/special_loot_visit.gd','tests/reading_inventory_cases.gd','tests/ph_visit_checks.gd','tests/ph_moving_remains.gd','tests/ph_lift_mod_cases.gd','tests/automap_ph_route.gd','scripts/ui/place_tiles.gdshader','scripts/av/view_color.gdshader','scripts/av/view_color_passthrough.gdshader')
if($Focus -in @('special','special-mod','special-powers','outside','returned','reader') -and (Test-Path "$project/tests/enchanted_inventory_cases.gd")){$extra+='tests/enchanted_inventory_cases.gd'}
if($Focus -like 'rdb-*'){$extra+=@('tests/classic_dungeon_cases.gd','tests/dungeon_action_cases.gd','tests/terrain_play_cases.gd','tests/exterior_area_cases.gd')}
if($Focus -in @('town-crowd-mod','town-crowd-mod-read','town-crowd-invalid')){$extra+=@('tests/civilian_mod_cases.gd','tests/fixtures/NightStreets/mod.json','tests/fixtures/NightStreets/people.json','tests/fixtures/night_streets_loose.json')}
if($QuestDeaths){$extra+=@('tests/ph_visit_checks.gd','tests/magic_casting_cases.gd')}
if($Membership){
    Set-Content -LiteralPath "$run/membership" -Value $Membership
    $extra+=@('tests/quest_action_cases.gd','tests/quest_owner_cases.gd','tests/guild_offer_cases.gd','content/faction_quest/BlueChalk.txt','content/faction_quest/ColdDraft.txt','content/faction_quest/HallWork.txt','content/faction_quest/WardRound.txt','content/faction_quest/SkyLedger.txt')
    $extra+=@('tests/membership_cases.gd','tests/benefit_cases.gd','tests/guild_service_cases.gd','tests/fast_travel_cases.gd','tests/guild_overlay.gd','tests/quest_fact_cases.gd','tests/created_entry_cases.gd','tests/creation_identity_ui_cases.gd','tests/title_cases.gd')
}
if($Standing){$extra+=@('tests/quest_fact_cases.gd','tests/created_entry_cases.gd','tests/creation_identity_ui_cases.gd','tests/title_cases.gd','tests/fixtures/quest/standing.txt')}
if($Standing -or $Membership){$extra+=@('tests/quest_politics_cases.gd','tests/observed_market.gd')}
if($Focus -in 'area-map','discovery-stock'){$extra+=@('tests/fast_travel_cases.gd','tests/exterior_area_cases.gd')}
if($Regional){$extra+='tests/controlled_regional_market.gd'}
if($Work -or $QuestSites -or $Focus -like 'town-placed-quest*' -or $Focus -like 'town-fast-quest*'){
    $extra+=@('tests/quest_time_cases.gd','tests/quest_link_cases.gd')
    $extra+=@('tests/quest_execution_cases.gd','tests/quest_play_cases.gd','tests/quest_pack_cases.gd','tests/mod_cases.gd')
    $extra+=@(Get-ChildItem "$project/tests/fixtures/quest" -File -Recurse | ForEach-Object {$_.FullName.Substring($project.Length+1)})
}
if($Commerce){
    $extra+=@('tests/merchant_cases.gd','tests/trade_cases.gd')
    if($Commerce -in 'mod','invalid','fault','seller'){
        $extra+='tests/mod_cases.gd'
        $extra+=@('mod.json','sources.json','store.json','market.json','words.csv','z-seller.json' | ForEach-Object {"tests/fixtures/MerchantExchange/$_"})
    }
}
if($Focus -like 'town-keeper*'){$extra+=@('tests/keeper_cases.gd','tests/pointer_focus_cases.gd','tests/replacement_fixture.gd')}
if($KeeperCosts){
    if($Focus -ne 'town-keeper'){throw 'Use KeeperCosts only with town-keeper.'}
    New-Item -ItemType File -Path (Join-Path $run 'keeper-costs') | Out-Null
}
if($Focus -like 'town-placed*' -or $Focus -eq 'town-keeper-mod'){$extra+=@('tests/fixtures/InnStaff/mod.json','tests/fixtures/InnStaff/staff.json','tests/fixtures/inn_staff_loose.json')}
if($Focus -like 'town-pace*'){
    $extra+=@('tests/town_pace_cases.gd','tests/town_pace_probe.gd','tests/town_night_cases.gd','tests/town_night_probe.gd','tests/town_foliage_probe.gd','tests/held_view_sampler.gd','tests/terrain_climb_cases.gd')
    $identity.pace_case=$PaceCase
    if($PaceCase -like 'inn*'){
        $extra+=@('tests/inn_exit_cases.gd','tests/inn_exit_probe.gd','tests/ph_lift_cases.gd','tests/exterior_atmosphere_probe.gd')
        $identity.route='Load settled Arkhope, Resume, paired street, Info, Grab, inn and current exit twice'
        if($Mode -eq 'rendered' -and $PaceCase -eq 'inn-title'){$identity.route='120 title physics ticks, then '+$identity.route}
        if($PaceCase -eq 'inn-air'){
            $identity.route='Load settled Arkhope, Resume, weather publication and next day'
        }
        if($PaceCase -eq 'inn-failure'){
            $identity.route='Load settled Arkhope, Resume, Info, Grab, enter inn, save inside, cancel, refuse live registration and exit'
        }
        if($PaceCase -eq 'inn-room'){
            Copy-Item -LiteralPath "$sourceRun/room.json" -Destination $run
            $identity.room=(Get-FileHash -LiteralPath "$run/room.json").Hash
            $identity.route='Load occupied Arkhope inn, Resume and take current exit'
        }
    }
    if($PaceCase -eq 'restore' -or $PaceCase -like 'inn*'){
        Copy-Item -LiteralPath (Join-Path $sourceRun 'settled.json') -Destination (Join-Path $run 'settled.json')
        $identity.settled=(Get-FileHash -LiteralPath "$run/settled.json").Hash
    }
    $PaceCase | Set-Content -LiteralPath "$run/night-case" -Encoding ascii
    if($Focus -eq 'town-pace'){
        $identity.inputs=[ordered]@{}
        foreach($inputFile in @(Get-Item "$run/crossing.json")+@(Get-ChildItem "$run/user/saves" -File -Recurse)){
            $identity.inputs[$inputFile.FullName.Substring($run.Length+1)]=(Get-FileHash -LiteralPath $inputFile.FullName).Hash
        }
    }
}
if($Focus -like 'town-night*'){
    $extra+=@('tests/town_night_cases.gd','tests/town_night_probe.gd','tests/town_foliage_probe.gd','tests/held_view_sampler.gd','tests/terrain_climb_cases.gd')
    $NightCase | Set-Content -LiteralPath "$run/night-case" -Encoding ascii
    $identity.night_case=$NightCase
}
if($TravelReview){$extra+=@('tests/travel_review.gd','tests/created_entry_cases.gd','tests/creation_identity_ui_cases.gd','tests/creation_biography_ui_cases.gd','tests/title_cases.gd')}
if($MapReview){$extra+=@('tests/map_review.gd','tests/pointer_focus_cases.gd','tests/created_entry_cases.gd','tests/creation_identity_ui_cases.gd','tests/creation_biography_ui_cases.gd','tests/title_cases.gd')}
if($Focus -like 'town-*'){$extra+=@('tests/talk_mod_cases.gd','tests/talk_cases.gd','tests/placed_cases.gd','tests/civilian_cases.gd','tests/settlement_cases.gd','tests/map_name_cases.gd','tests/map_cases.gd','tests/fast_travel_cases.gd','tests/map_mod_cases.gd','tests/terrain_play_cases.gd','tests/exterior_area_cases.gd')}
if($Focus -like 'area-water-*' -or $Focus -eq 'water-inputs'){$extra+=@('tests/outdoor_water_cases.gd','tests/terrain_cases.gd','tests/ph_crossing_mods.gd','tests/terrain_play_cases.gd','tests/terrain_climb_cases.gd','tools/verify_ph_crossing.ps1')}
$extra+=@('tests/terrain_cases.gd','tests/geography_source_observation.json','tests/startup_media_fixture.gd','tests/climate_cases.gd')
if($Seasonal -or $Focus -in @('town-fast-route','area-ground-texture')){$extra+=@('tests/seasonal_cases.gd','tests/mod_cases.gd')}
if($Focus -like 'area-ground-climb*' -or $Focus -eq 'area-ground-texture'){$extra+='tests/terrain_climb_cases.gd'}
if($Focus -like '*-slopes*'){
    $extra+='tests/terrain_slope_cases.gd'
    $identity.slope_probe=[bool]$SlopeProbe
    if($SlopeProbe){New-Item -ItemType File -Path (Join-Path $run 'slope-probe') | Out-Null}
}
if($Focus -eq 'origin-ground' -or $Focus -like 'area-ground*' -or $Focus -like 'origin-slopes-*'){$extra+='tests/terrain_play_cases.gd'}
$extra+=@('content/text/hud.csv','content/text/portable_lights.csv','content/text/quick_use.csv','content/text/recovery.csv')
if($Focus -like 'area-*' -or $Focus -like 'origin-areas*' -or $Focus -in @('outside','origin-changed','origin-view','origin-reload')){
    $extra+=@('tests/exterior_area_cases.gd','tests/location_doorway_cases.gd','tests/location_doorway_observation.json')
}
if($Focus -like 'lights-*' -or $Focus -like 'expiry-*' -or $Focus -in @('reader','outside','returned','remains-read')){$extra+=@('tests/portable_light_cases.gd','tests/portable_light_mods.gd','tests/outdoor_drop_cases.gd')}
if($Focus -like 'quick-*' -or $Focus -eq 'reader'){
    $extra+=@('tools/verify_ph_crossing.ps1','tests/quick_use_cases.gd','tests/quick_use_mods.gd','tests/replacement_fixture.gd')
    $extra+=@('tests/fixtures/IdentifyFirst/mod.json','tests/fixtures/IdentifyFirst/powers.json')
    if($Focus -ne 'reader'){$extra+='tests/enchanted_inventory_cases.gd'}
}
if($PlayQuest -or $ResumeQuest){$extra+=@('tests/quest_entry_cases.gd','tests/quest_payload_cases.gd','tests/quest_reference_cases.gd','tests/pointer_focus_cases.gd')}
if($GatedQuest){$extra+=@('tests/quest_reference_cases.gd','tests/quest_reference_units.gd')}
if($Focus -eq 'high-inputs'){$extra+=@('tests/layout_cases.gd','tests/text_cases.gd','tests/mod_cases.gd')}
if($Focus -in @('inventory','special-items')){$extra+='tests/inventory_refresh_cases.gd'}
if($Focus -in @('trip','growth','installed','loose')){$extra+='tests/ph_arrival_data.gd'}
foreach($entry in (@(Get-ChildItem "$project/scripts","$project/content" -File -Recurse | Where-Object {$_.Extension -in @('.gd','.json')}) + @($extra | ForEach-Object {Get-Item -LiteralPath (Join-Path $project $_)}))){
    $identity.files[$entry.FullName.Substring($project.Length+1)]=(Get-FileHash -LiteralPath $entry.FullName).Hash
}
$identity | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $run $(if($Focus -in @('reader','outside','returned','remains-read')){''+$Focus+'-source-identity.json'}else{'source-identity.json'}))
if($Seasonal){
    if($Focus -notin 'town-fast-writer','town-fast-reader'){throw 'Use a Fast Travel writer or copied reader for seasonal play.'}
    $Seasonal | Set-Content -LiteralPath (Join-Path $run 'seasonal')
}
$manifest=Get-Content -Raw -LiteralPath "$project/content/scenarios/ph_geometry_resources.json" | ConvertFrom-Json
$guards=@()
try {
    foreach($entry in $manifest.sources.psobject.Properties){
        $source=Join-Path $ClassicSource $entry.Name
        $guards+=,[IO.File]::Open($source,[IO.FileMode]::Open,[IO.FileAccess]::Read,[IO.FileShare]::Read)
        if((Get-FileHash -LiteralPath $source).Hash -ine $entry.Value){throw "PH crossing source changed: $($entry.Name)"}
    }
    $stages=@($Focus)
    foreach($stage in $stages){
        $fixture=@{sandbox=$run.Replace('\','/');mode='m2-entry';fixture='ph-crossing-v1';stage=$stage;classic_source=[IO.Path]::GetFullPath($ClassicSource).Replace('\','/');inputs=@{seed='fixed-32-zero-bytes';clock='DATA opening';input_sequence='checked PH fixture, selected crossing and native owner assertions'}}
        if($Focus -like 'town-pace*'){
            $fixture.inputs.input_sequence="$Focus $PaceCase, Arkhope via World Map, Find and Begin"
            $fixture.inputs.clock='Checked departure from PH exterior'
            if($Focus -eq 'town-pace'){$fixture.inputs.seed='native restore'}
            if($identity.route){
                $fixture.inputs.input_sequence="$PaceCase, $($identity.route)"
                $fixture.inputs.clock='native Arkhope restore'
            }
        }
        if($Focus -like 'town-night*'){
            $fixture.inputs.input_sequence="$Focus town street, $NightCase"
            if($Focus -eq 'town-night'){
                $fixture.inputs.clock='native restore'
                if($NightCase -like 'snapshot*'){$fixture.inputs.seed='native restore'}
            }
        }
        if($Focus -eq 'area-ground-texture'){$fixture.inputs.input_sequence="$Focus saved shoreline and terrain material views"}
        if($Focus -like 'area-ground-climb*'){$fixture.inputs.input_sequence="$Focus saved approach and uphill viewport controls"}
        if($Focus -like '*-slopes*'){$fixture.inputs.input_sequence="$Focus viewport controls, SlopeProbe=$SlopeProbe"}
        if($GatedQuest){$fixture.quest_review=$true}
        if($stage -in @('origin-view','area-play')){$fixture.edge_delay_ms=$EdgeDelayMilliseconds}
        if($stage -eq 'reader'){
            $saved=Get-Content -LiteralPath (Join-Path $run 'crossing.json') -Raw | ConvertFrom-Json -AsHashtable
            if($saved.mode -eq 'lights-mod'){$fixture.portable_views=$true}
        }
        $fixturePath=Join-Path $run ($stage+'-fixture.json')
        $fixture | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $fixturePath
        $start=[Diagnostics.ProcessStartInfo]::new()
        $start.FileName=$Godot; $start.UseShellExecute=$false; $start.CreateNoWindow=$true
        $start.WindowStyle=[Diagnostics.ProcessWindowStyle]::Hidden
        $start.RedirectStandardOutput=$true; $start.RedirectStandardError=$true
        foreach($argument in @('--path',$project,'--max-fps','60','--log-file',"$run/$stage-engine.log")){$start.ArgumentList.Add($argument)}
        if($Mode -eq 'headless'){$start.ArgumentList.Add('--headless')}
        if($VerboseEngine){$start.ArgumentList.Add('--verbose')}
        $start.ArgumentList.Add('--'); $start.ArgumentList.Add('--startup-fixture='+$fixturePath)
        $start.Environment['APPDATA']=Join-Path $run 'roaming'
        $start.Environment['LOCALAPPDATA']=Join-Path $run 'local'
        $process=[Diagnostics.Process]::new();$process.StartInfo=$start
        if(!$process.Start()){throw 'Could not start PH crossing check.'}
        Write-Output "PH crossing $Mode $stage process $($process.Id): $run"
        $stdout=$process.StandardOutput.ReadToEndAsync();$stderr=$process.StandardError.ReadToEndAsync()
        $timedOut=!$process.WaitForExit($TimeoutSeconds*1000)
        if($timedOut){$process.Kill($true);$process.WaitForExit()}
        $stdout.GetAwaiter().GetResult() | Set-Content -LiteralPath "$run/$stage-stdout.log"
        $errors=$stderr.GetAwaiter().GetResult(); $errors | Set-Content -LiteralPath "$run/$stage-stderr.log"
        @{pid=$process.Id;exited=$process.HasExited;exit_code=$process.ExitCode;timed_out=$timedOut;finished_utc=[DateTimeOffset]::UtcNow.ToString('o')} | ConvertTo-Json | Set-Content -LiteralPath "$run/$stage-process.json"
        if($timedOut){throw "PH crossing $stage timed out: $run"}
        if(!(Test-Path -LiteralPath "$run/result.json")){throw "Missing PH crossing result: $run"}
        Copy-Item -LiteralPath "$run/result.json" -Destination "$run/$stage-result.json"
        $result=Get-Content -LiteralPath "$run/$stage-result.json" -Raw | ConvertFrom-Json -AsHashtable
        $minimum=4
        if(!$result.ok -or $result.stage -ne $stage -or $result.fixture -ne 'ph-crossing-v1' -or $process.ExitCode -ne 0 -or $result.count -lt $minimum -or $errors -match 'SCRIPT ERROR:|ERROR: (?!Failed to read the root certificate store)'){throw "PH crossing $stage failed: $run"}
        $changed=@($identity.files.Keys | Where-Object {(Get-FileHash -LiteralPath (Join-Path $project $_)).Hash -cne $identity.files[$_]})
        if($changed.Count){Write-Warning "Reconcile edits after process start against exercised dependencies: $changed"}
        Write-Output "PASS: $($result.count) $Mode $stage assertions."
        $process.Dispose()
    }
    Write-Output "PASS: targeted PH crossing. Reports: $run"
} finally {foreach($guard in $guards){$guard.Dispose()}}
