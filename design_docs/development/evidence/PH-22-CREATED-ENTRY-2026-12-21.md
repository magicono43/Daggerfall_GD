# PH-22 / IMP-036 — Start in Privateer's Hold with the created character

**2026-12-21, ready for player review.** The [assignment](../handoffs/PH-22-BEGIN-GAME-PRIVATEERS-HOLD-PROMPT.md)
brings forward only the indoor start. From the [four-action title](PH-22-MAIN-MENU-2026-12-21.md),
New Game opens the race page. Overview → OK starts this character after
any enabled introduction. Pause → Save, Quit and a fresh process's
Load Game continue the current visit. The standard cave exit and return
remain available. The authored Explorer, outfits and review approaches
stay on checked test routes.

The user authorized control before the main quest, tutorial, politics,
accounts, property and wider weather for this PH increment. Those owners
remain uninitialized. No substitute popups, campaign flags, entitlements
or quest timers are emitted. Local dungeon and exterior behavior remains
in force. The approved [opening queue](../STARTUP_CONTENT_REVIEW.md#opening-trace),
QUEST-004, outside-start option and alternate origins remain separate.
[IMP-015](IMP-015-ACCEPTANCE-2026-11-27.md) and [IMP-023](IMP-023-ACCEPTANCE-2026-12-01.md)
are accepted within their scopes. IMP-033/058 are partial. IMP-029/030/032/
035/037/038/062 still gate [full IMP-036](../tasks/IMP-036.md).

## Short human check

1. In Settings / Setup leave both new-character options off or choose
   advancement during play and the five torches and two candles. Return
   to New Game. Pick a distinctive face, name and biography reward.
2. Spend the points, move one attribute point on Overview and edit the
   name. Press **OK**. If videos are on, release the skip key between clips.
   Expect control at the cave marker, without a quest prompt.
3. Move. Press **N** and compare the name, class, face, stats and History.
   Dismiss the class and racial abilities, page forward and back, then exit. Check **B**, the clothing, reward,
   gold and spellbook. Equip a usable weapon. Pause and save in a named slot.
4. Return to the title, quit, relaunch and choose Load Game. Select the
   same character and save. Check the location, gear, history, skills and
   spells. Expect no replay or extra supplies. Start a different character
   from the title to check that the first character stays separate.

## Ownership and lifetime

* The creator samples the accepted application options when opened.
  `creation/live_advancement` defaults to the vanilla rest checks and opts
  into `live-ranked-v1`. `creation/item_lights` controls initial supplies
  only. DFU `Assets/Resources/defaults.ini.txt` sets PlayerTorchFromItems
  false. These checkboxes follow the existing Settings / Setup pattern.
  The local light controls and saved advancement remain independent.
* CHAR owns the active draft and assigned outcomes. The stock OK handler
  commits the name before validating the completed route. Each required
  real provider must agree on the selected and retained values. The route,
  current draft ID/revision, provider bindings, exact immutable request
  and locked publication ticket are checked before using the capture.
  Starting shirt dye and pants style use the existing independent creation
  RNG once per draft and gender, including across cancellation. The old
  revision and inactive biography rewards cannot enter the game.
* CORE admits one pending operation. Repeated identical calls join it.
  An altered request fails. AV owns only the current optional clip.
  Its scope and generation gate one continuation after release of the
  video, audio and window. The disabled path may resume synchronously.
  Optional absence, failure and skip continue. The observer receives a
  signal, with no movie receipt list in the session. Cancellation or Quit
  invalidates the continuation. CORE retains the old scope until commitment.
* CHAR stores final permanent values, full identity and frozen history.
  An actor-local custom class keeps name, attributes, HP, tiers, reputation
  and traits. CHAR reuses the creator's validation and magery calculation
  and converts the rational advancement factor once per interpretation to
  the same nearest Q16 units as the class files. Movement, rest, equipment,
  health defenses, physical combat, practice and rewards use the same
  character. The grant planner skips already represented skill effects.
  Only active rewards enter ITEM. Signed changes floor the balance after
  each step, before base gold. Avoid-hit and the supported resistance
  modifiers reach combat and MAGIC. The FT modifier is
  retained as in DFU's PlayerEntity, with no new fatigue formula.
  Reaction remains available for the future dialogue consumer
  (DFU TalkManager). Social and faction
  totals keep their targets. AE/AF remain inert metadata.
* The provider prepares the real PH site and grants, then reuses the
  existing LOC assembly, collision, placement, population, visit and
  retirement path. `new-game-opening` → `opening` →
  `placement-00001/record-00216` resolves the floor and capsule near
  (12.75, 0.91, −41.8). North is the approved DFU baseline and unverified
  against the original executable. No doorway or exterior fallback.
  The opening clock and level-one rank use final skills with zero practice.
  During covered initialization MAGIC learns the ordered definitions.
  ITEM previews all equipment, lights, spellbook and money together
  against capacity and custody before allocating. The clothing goes
  through equipment transitions before hand combat is bound. Enemies,
  doors, loot, HUD, map, view, lighting, input and audio use the existing
  local readiness join. Entry holds block simulation, play input and SAVE.
* On delivery the provider drops its plan, ITEM releases the constructor
  pool and temporary inventory, and CORE clears the creation receipt and
  last intent. CHAR needs no completed fresh receipt. A failed operation
  leaves only the current retryable submission in CHAR and the view.
  After cleanup Retry revalidates that same input under a distinct attempt
  ID. Restart, Exit and success release draft state. Cancellation releases
  the submission but allows another confirmation. No draft is saved.
* The durable character ID, ordinary save target, complete publication
  and native restore joins are unchanged. See [owner payloads](../SAVE_NATIVE_OWNER_CONTRACT.md)
  and [completion](../SAVE_COMPLETION_CONTRACT.md). CHAR validates custom
  career and policy fingerprints, portrait membership, skill baseline,
  ranked sum and progression clock. WORLD pairs the PH-only
  `ph-created-interior-v1` origin with that player and the site's
  requirements and source identity. ITEM requires the delivered empty
  construction pool. MAGIC restores current knowledge. Existing fixture
  saves retain their own actor, outfit and native definition checks.
  No migration or content bypass.

## DATA and mod review

The [grant table](../../../main_project/content/scenarios/ph_grants.json)
is an independently patchable catalog record. See the [approved rows and field contract](../STARTUP_CONTENT_REVIEW.md#baseline-grants).
DFU 1.1.1 source and packaged starting spell selections inform the game
data under the existing [MIT notice](../../../main_project/content/items/DFU_LICENSE.txt).
Original installation files, including voices, videos, art, books,
BIOG and SPELLS.STD, remain external Bethesda data. No reference file
was changed or copied into the game. The stock content count changed
only in `session.scenarios:catalog`, from three to four records.
The final stock check observed 73 domains, 94 resources, 40,652 records.

The first Mage attempt exposed Cold on Buoyancy's Magic-only water-walking
effect (DFU `MagicAndEffects/Effects/Thaumaturgy/WaterWalking.cs`).
The baseline correction checks raw record SHA-256
`befd06a393144949169256f8b07fad7cf4d11eb4bf952b6140e1acc6c0b47831`,
shipped data field, legacy 2, original element 1 and effect 31/−1.
MAGIC uses element 4 in the converted settings and records the correction
in spell provenance. The source record and raw element remain unchanged.
A foreign digest or authored data field does not match. The previous
implementation amended the shared ITEM catalog, which invalidated even
an older PH character without Buoyancy. The archived reader below caught
this. No compatibility comparison was weakened. DFU `Items/ItemBuilder.cs` also fixes non-leather
gauntlets to variant 1. The shipped biography policy now assigns that
variant directly, without an extra random draw.

The installed package `ph.creation` targets `class-00`. The invalid
spell `unknown-beginner-spell` was attributed to
`ph.creation/starting.json` despite a later loose gold patch.
No menu or ticket was published. Retry after correction published the
silver shortsword, 163 gold from `Overrides/later.json` and the
`Lake Walker` edit from `Overrides/spell.json` on
`item-spell.inputs:catalog#classic-spell-001`. Publication was locked
through play. The named character and grants were checked again after
native load with the matching profile. The recovery controls and
preferences use the existing translation lookup and literal fallback.
No extra mod runtime, library or platform adapter is required.

## Presentation and player checks

Compared the captures below with the pinned 1.1.1 source, localized
strings, control rectangles, classic art and font measures. Paths in
this section start at DFU `Assets/Scripts/Game/`.

* `UserInterfaceWindows/CreateCharSummary.cs` uses CHAR04I0.IMG.
  The classic 320×200 Overview renders at 640×400 here. Restart
  (263,147,39,22) and OK (263,172,39,22) retain their native targets.
  OK commits the name after composition, refuses unspent points
  (DFU text 14), and closes into the start request without a separate
  success click. After spending the last point, focus goes to OK.
  A required failure moves focus to Retry, with Restart and Exit visible.
  The surrounding navigation, review tabs, video toggle, focused retry
  and the two stock Setup options are project differences.
* `UserInterfaceWindows/DaggerfallStartNewGameWizard.cs` lines 559–610
  connect the accepted summary through StartNewGame and TriggerGame.
  The three local targets use ANIM0000.VID, ANIM0011.VID and DAG2.VID.
  Compared the order of setup, equipment, knowledge and control with
  `Utility/StartGameBehaviour.cs` lines 349–425, `Items/ItemHelper.cs`
  lines 1288–1374 and `PlayerEnterExit.cs` lines 968–1008 and 1122.
  The interim boundary above omits the campaign portion. The actual
  opening looks toward the nearby rock and fallen timber. Turn to explore.
* `UserInterfaceWindows/DaggerfallCharacterSheetWindow.cs` lines 458–761
  and 897–922 and `Internal_Strings.csv` determine the sheet's History
  sequence. ButtonClick on the button or T press, class specials and
  distinct racial tolerances on activation, then the biography on
  dismissal. The stock Mage shows its prohibitions and 2× INT.
  The custom character shows Resistance To Fire, Forbidden Weaponry Axe,
  1.5× INT, Athleticism and the Breton resistance. Text keys and behavior
  are in the [sheet contract](../CHARACTER_SHEET_CONTRACT.md).
* `UserInterfaceWindows/DaggerfallPlayerHistoryWindow.cs` uses
  LGBK00I0.IMG including the baked lettering, FONT0003, yellow ink and
  dark shadow at (20,25). Observed 147 native pixels for 21 lines,
  four pages for the named manual biography. The renderer preserves
  stored breaks and wraps overlong lines inside 280 pixels, which can
  shift page boundaries relative to DFU. It limits the previous-page
  target to the visible 14×8 button at (181,188). Next is at (208,188)
  and Exit is at (277,187,32,10). OpenBook (384) on open and successful
  page presses, silent wheel, ButtonClick (360) on Exit. Up/Down page.
  E clicks on press and closes on release. Existing alternate navigation
  and Escape remain. Early review caught a missing ability page, a focus
  jump to Exit creation, and early E dismissal. The corrected key edges
  and cue requests have a short maintained check.
* No simultaneous live DFU capture, pixel-equivalence claim, hardware
  IME or controller pass, full-duration viewing or human audio judgement.
  Compared timing at input, cue dispatch and release boundaries. The
  fixture operates the stock controls and owner methods, including
  keyboard events, real button signals, final text edit and visible OK.
  It supplies some intermediate choices and point allocations through
  the creator action interface. It is not a manual playthrough.

### Captures

Under `main_project/tests/.runs/launch-audit-rendered-01b26fdc8f3b452d9ed97663d315dde7/`,
reviewed `new-character-settings.png`, `overview.png`, `opening.png`,
`sheet.png`, `specials.png`, `history.png`, `inventory.png` and `spells.png`.
The load case also records its covered frame in
`m2-created-read-covered-load-1.png`. The first seven reviewed captures
matched the corresponding earlier writer `32e1946f8f64472696417abf0c3809a2` byte
for byte. The spell list was rechecked with the live cave behind it. Under
`launch-audit-rendered-30be04e891b340779f07790c20ac9fd5/`, `overview.png` and `retry.png`
show OK and Retry focus. The stock Mage capture is
`launch-audit-rendered-4dec35ccdfee42fba2d7410c67385768/specials.png`.

## Focused verification

Windows Godot 4.7.2.stable.official.ed1daf0bf, engine SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`,
Intel UHD 630, D3D12 12_0 Forward+, 1152×648 rendered. The repository
base is `main` at `21f3ecc5f3053b17512a9fe6148e5000f0b64f39` plus
the working changes. Each launcher root carries `source-identity.json`
with exact engine and file digests, stage fixtures, logs and reports.
Classic source `C:/Games/Daggerfall/arena2` with PH manifest checks.
SPELLS.STD SHA-256 `d8b34e983a9c646c7e145f862f3c410a046ea889b429f84740c9ff3d3ec3dd47`,
BIOG00T0.TXT `870c8ffd350b18a2944bd6b79bcb6d2e6f97843a5604503e0d145797fb62b397`.
The launch fixture uses the DATA opening clock and 32 zero seed bytes.
Creator test material uses 32 bytes of 0x29 per generation and questionnaire.
Normal creation retains its own entropy.

* With clips off, the manual custom route changed Mirielle to Mirielle Ash
  on Overview. Breton female, face `classic-02`, High reflexes, Stone Reader
  with 11 HP per level, STR 59, END 56, 36 HP and 87 spell points.
  The exact ranked baseline was 174. Initial practice was zero. A run
  from the marker earned practice. The active answers supplied book 81,
  two cuirasses, greaves, pauldrons, poison modifier −10, addressed
  standing and inert AE/AF. Confirmed 100 gold, the worn shirt and pants,
  five torches, two candles, the spellbook, iron longsword and exactly
  Shock, Chameleon and Slowfalling. Selected Info mode, inspected the
  sheet and paper doll, equipped the sword and attacked. Native payload
  checks rejected a forged portrait set and mismatched custom HP.
* Pause → Save, return, Quit, then a new process used the stock picker.
  Under an observation hold the current CHAR, WORLD, MOVE, time and ITEM
  payloads matched, including history, equipment, earned practice, visit
  and position. Character identity and ordered spells matched. No creation
  or movie replay. A questionnaire run created Orin separately. Both
  stock options were rejected under a controlled validator, applied
  despite a forced persistence failure, saved on retry and read back after
  relaunch. The modded list route exercised the same joins. A separate
  title writer and reader preserved the authored PH save route.
* Recovery used the shared begin action, a forged submission, a stale
  callback, cancellation and an injected one-time refusal at the required
  ITEM boundary after commitment. No surviving actor, save character,
  reservation or old attempt. Retrying the same nonmagic custom class
  with class-16 tiers succeeded without spells. Enabled movie tests
  skipped all three real clips, exercised Quit while playing, and used
  controlled playback for synchronous completion, missing and failed
  media, held input, cancellation and stale or duplicate delivery.
* The exit check first proved the actual new-game landing. It then used
  the existing controlled same-layout approach to the door. Actual door
  activation, exterior movement and re-entry kept the character and
  possessions. This does not cover walking the full route to the door.


### Pre-change save

For the reader-only check the archived Explore writer
`main_project/tests/.runs/launch-audit-rendered-fc9c62cf531248aca0abcfc4ce464f05/`
was read without modification. Checked its receipt, ZIP and member
SHA-256 values and copied only settings, saves and `title-save.json`
to a disposable seed. The expectation SHA-256 was
`371FABCF052C65683B3FFC97A990180D0AFBCD789C0C1EEED6613A7448807305`.
Character 1, slot 1, generation 2 initially refused preflight.
In both the generation manifest and ITEM payload the only changed
compatibility field was `item-spell.inputs:catalog`, from
`f15d5890353ecc1183a9ea877035b244ebb15cea7b6bf2d0b86654cc3bc90f75`
to `1116c35c9ca606d0151596a8a448c625b01b43f5d6bf29e274d82fbb2aad51e8`.
Moving the interpretation into MAGIC preserved the original resource.
The unchanged generation reached a live session on the second run,
including character, mode and ITEM checks. The smoke selector now asserts
the original ITEM field and converted MAGIC element, raw value and
correction. An authored field with the same source coordinates has its
own semantics. Older development generations from before this fix are
not the current writer evidence.

## Cost and release

The pre-edit alternatives were a second created-character preparation
path and sharing the current PH provider. A second path would duplicate
layout generation, floor and capsule checks, placement, covered readiness
and rollback. Shared preparation keeps the new work to submission
validation, a detached player and an ordered list of grants. Only the
chosen class, active biography and requested supplies reach inventory
assembly. The shipped rows are checked once per publication candidate.
There is no new periodic work to discover a creator, grant supplies,
or scan a catalog. The History sheet resolves traits on demand. Normal
custom career reads reuse the current owner rules and reevaluate the
small custom definition when required. Those reads and the existing
per-item custody checks can grow with more callers or larger kits.
The latter need not be linear. This work does not establish large mod
or sustained combat performance.

Local measurements from `created-repeat`, with fixed creator and session
seeds, identical Argonian male Archer, default advancement and
videos off. All times below are microseconds. Ready ends on CORE
terminal delivery. Frame ends on the next observed playable draw.
Plan is the provider's cumulative mark. Inventory is the interval
between the character and inventory marks.

| Case | Possession records | Submit to ready | Submit to frame | Plan | Inventory | Through appearance | Enemies |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| First | 10 | 4,612,239 | 4,866,346 | 863 | 38,806 | 3,060,505 | 991,301 |
| After retirement | 10 | 3,151,454 | 3,230,974 | 735 | 39,432 | 1,640,910 | 993,947 |
| After retirement with item lights | 17 | 3,222,432 | 3,296,441 | 1,190 | 65,135 | 1,636,274 | 1,031,348 |

The arrows formed one stack of 24. The third pass added seven lights.
The inventory interval increased by 25,703 µs. The first-use difference
was concentrated before appearance. Both returns released the actor,
binding and entry services, creator captures and pending work. All three
passes had distinct character allocations, the intended gear and zero
learned spells. The separate enabled course reached ready / drawn at
5,607,848 / 5,883,472 µs including 447,737 µs from planning to AV
release for the three skips. This measures the skip path only.

These samples predate later submission checks, sheet fixes and the
Buoyancy correction move. The extra proof checks can add work proportional
to the captured selection before assembly. The comparison isolates the
unchanged Archer grants, location workload and retirement behavior.
No Archer spells or per-item custody behavior changed. Timing for a
different fresh character below is separate from that comparison.


The final rendered custom writer with 18 records measured 4,881,901 µs
to ready and 5,119,587 µs to first playable draw, including real Overview
confirmation and its last name edit. Plan was 1,429 µs. The inventory
interval was 69,239 µs. This first pass includes different gear, class
and input work from the Archer. These samples do not set a budget.

### Matched title startup

Compared `fresh-result.json`, `saved-result.json`, wall reports and fixtures
offline from `main_project/tests/.runs/launch-audit-rendered-a05fc67ff8b14759a40136fe127f60ad/`
(base `57f76ac`, existing evidence only) and
`launch-audit-rendered-27b82dce6d944687880b4117c83f4e11/` (final).
Same executable digest, warm imports, 60 fps, same classic source,
seed, clock and controls, no extra performance capture. Both runs missed
geography and layout together on fresh and hit together on saved.
The fresh files were 23,931,464 and 39,703,376 bytes in both. The
title assertion passed each time with New Game visible, enabled and
focused. Dispatch and draw here concern the subsequent PH preset only.

| State | Menu tick µs | Process to menu ms | Worst gap µs | Dispatch µs | Scenario to draw µs |
| --- | ---: | ---: | ---: | ---: | ---: |
| Earlier fresh | 28,221,654 | 28,381.5 | 379,406 | 8,276 | 6,153,091 |
| Final fresh | 24,645,922 | 24,754.6 | 216,749 | 7,899 | 4,806,496 |
| Earlier saved | 15,097,836 | 15,241.0 | 244,354 | 9,212 | 4,452,253 |
| Final saved | 12,697,365 | 12,764.3 | 119,413 | 8,672 | 3,261,678 |

Provider/session script counts went from 250/505 to 251/508. No increase
in these observed menu or frame-gap times. First draw itself changed from
5.26/4.96 s to 2.81/2.83 s, and the older pair logged a certificate-store
error absent from the final pair. Single samples under different process
conditions cannot establish a speedup. The intermediate pair
`48a5b043df134b4e9e20fc65c364dcf8` preceded the content compatibility repair.
The repeated pair above replaces its timings.

## Run ledger

From the repository root use
`& ./main_project/tools/profile_launch.ps1 -Mode <mode> -Stage <stage>`.
The result counts below separate processes. The pair runs fresh then
saved. Both created writers automatically run a separate created-read.
Title runs title-write then title-read. For the archived reader only add
`-TitleSeed ./main_project/tests/.runs/ph22-created-dev-21f3ecc/old-seed` after making the disposable seed as described above.
The primary focused invocations used the following arguments.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-smoke -TimeoutSeconds 105
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-smoke -TimeoutSeconds 105
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write -TimeoutSeconds 120
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-write -TimeoutSeconds 145
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-mod -TimeoutSeconds 135
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-clips -TimeoutSeconds 125
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-recovery -TimeoutSeconds 105
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-recovery -TimeoutSeconds 105
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-exit -TimeoutSeconds 110
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-repeat -TimeoutSeconds 150
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage title
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage title-read -TitleSeed ./main_project/tests/.runs/ph22-created-dev-21f3ecc/old-seed
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair
```

Prefix each suffix below with `main_project/tests/.runs/launch-audit-`.
The final rows for stock, modified and rendered writers, archived reader,
stock smoke and pair include the compatibility repair. Earlier passes
retain their stated local observations only. The late ability page and
focus changes affected the visible creator and sheet. The final writer
and dedicated keyboard checks cover them. The correction moved between
owners and invalidated earlier writer generations and publication evidence.
Rechecked those joins. The physical door, clip release, failure injection
and controlled growth observations do not depend on the ITEM fingerprint
or the sheet controls.

| Mode | Stage | Passed | Root suffix |
| --- | --- | ---: | --- |
| headless | stock | 11 | `headless-c23927d35c054ba0b9f4318b23b920e8` |
| headless | created-smoke | 50 | `headless-3a5de4932805435898cfb07ceed17068` |
| headless | created-write | 117 + 79 | `headless-cbe856976a1c45e0a312b09a9a451396` |
| headless | created-mod | 124 + 82 | `headless-27f854d2b68449b1879671a9592b4718` |
| headless | created-recovery | 81 | `headless-209b09c66fee4961970373db55c9f8e5` |
| headless | created-exit | 74 | `headless-40804aa1050e4d63b93b683a85737f72` |
| headless | created-write | 125 + 80 | `headless-8d744aa6cf1345f1bb90069e47948132` |
| rendered | created-clips | 99 | `rendered-56851fb3886e4f8da6b95733aeb11392` |
| rendered | created-write | 122 + 81 | `rendered-7ca94cfb3d6740bfb8cbdbab024f4549` |
| rendered | created-repeat | 183 | `rendered-0fde459b02894e5bb5d7df0480ab1562` |
| rendered | created-recovery | 86 | `rendered-0e7ea3c0ad07418a841fca1e68e07b77` |
| headless | stock | 11 | `headless-35597bd1eeff43e68f6b905239759ac8` |
| headless | title | 119 + 49 | `headless-31f3710f81a342388a9abbeeb937842b` |
| rendered | created-clips | 142 | `rendered-0bea9aaf68674045bfd531b388a382e5` |
| rendered | created-write | 133 + 84 | `rendered-e1d817f42a5845be9b8766660dffcd19` |
| rendered | created-recovery | 92 | `rendered-30be04e891b340779f07790c20ac9fd5` |
| headless | created-mod | 140 + 86 | `headless-e934c6de2fb64c34be88a6615c780ea7` |
| rendered | created-write | 137 + 84 | `rendered-32e1946f8f64472696417abf0c3809a2` |
| rendered | created-smoke | 74 | `rendered-4dec35ccdfee42fba2d7410c67385768` |
| headless | created-smoke | 74 | `headless-dad6ee0333f94f6497dd9bcc2f9e10d5` |
| headless | created-smoke | 76 | `headless-8cc75a69c5c2477b9aaa495cb1024266` |
| headless | title-read | 48 | `headless-05d523bc25594d21a95a2c8671de4e13` |
| headless | stock | 11 | `headless-48e65b02adc34c5cba5475efabcd9a31` |
| headless | created-mod | 142 + 87 | `headless-dafb0aa6d92a4ee9bf4419ae13daff94` |
| rendered | pair | 22 + 19 | `rendered-48a5b043df134b4e9e20fc65c364dcf8` |
| rendered | created-write | 137 + 84 | `rendered-01b26fdc8f3b452d9ed97663d315dde7` |
| rendered | pair | 22 + 19 | `rendered-27b82dce6d944687880b4117c83f4e11` |

### Earlier failures and interrupted runs

Under the same prefix, none of these count as passes.

| Stage | Root suffix | Finding and disposition |
| --- | --- | --- |
| stock | `headless-b9e51b69b12c4270b2ece7a5fa2e0ba1` | Reviewed the single added grant record and corrected the expected inventory. |
| created-smoke | `headless-d9cf1af0c82d423ba19c05db94586e06` | Required Mage spell unsupported. Corrected the stock Buoyancy interpretation. |
| created-write | `headless-c1bc4431c4164c3589d8fb5b2cb110ce`, `headless-a7e7069173b44c97a28eedfac22eac12` | Space was Jump, then the swing was too early. Waited for weapon readiness and sent a real right-button drag. |
| created-recovery | `headless-07e8fa6faf3b41fc9f4159f02527a43d` | Test used an unprepared defense policy. Queried the published policy before asking CHAR. |
| created-clips | `rendered-1b378e09a8c444ec93ebf96d9de231aa`, `rendered-309cb785c77f45799fe9561cceaeb5be` | Quit ended the process before reporting. Early teardown leaked test resources. The repaired check uses an actual failed preference write to observe shutdown, checks release and retries. |
| title-read | `headless-5a90b6a7304b48e8a4bc94779a7412ac` | Older generation refused on source mismatch. Repaired MAGIC interpretation and replayed the same generation successfully. |

The headless sandbox logs the Windows root certificate store diagnostic.
The launcher explicitly allows that diagnostic. The one ObjectDB instance
reported on stderr at shutdown also appears in the prior matched title
runs. Its origin remains unverified. No successful course is counted on
the strength of an interrupted or failed result.


### Retention

Also owned `main_project/tests/.runs/ph22-created-dev-21f3ecc/` for
isolated Godot parse checks, logs and two local compaction helpers.
The parse script loaded the changed shell and creator dependencies,
launch cases, creation cases and review entry point with the specified
engine in headless mode, redirected local and roaming paths and an
isolated log. The initial sheet closure referenced an out-of-scope
constant. Moving the constant to class scope cleared the compile error.
The focused player runs subsequently loaded the revised runtime.
The broader creator launcher and journey suites were not executed.

All owned processes returned. Only the exact 35 launch roots listed
above and the development root were examined for cleanup. Guarded
paths, no reparse points, inactive output checks and per-file SHA-256
verification covered the ZIP inputs. Removed disposable trees and
reproducible engine and launch caches. For automatic compaction the
initial receipt is preserved in `prior-direct.json` when the two launch
cache members were removed from the verified ZIP. The updated receipt
records their hashes. The archived reader seed copies were verified
against the older unchanged archive before removal. Final check across
these 36 roots found 554 files, 17,794,803 logical bytes and 271 verified
archived members. Retained reports, small fixtures, logs, captures and
source and save evidence. No build or project copy. Global storage was
not measured.

## Changed files

The final runtime and fixture hashes were checked against the stock
writer, modded writer, archived reader and final matched pair. All inputs
in each launcher manifest matched. JSON parsing, the PowerShell runner
parse, added local links, new-file whitespace and `git diff --check`
passed. Git reported checkout line-ending normalization warnings.

The existing edits in IMP-036 and the two PH review documents are
preserved. The supplied untracked handoff is unchanged and excluded.
Names below are relative to the directory in the first column.

| Directory | Files |
| --- | --- |
| `design_docs/development` | `CHARACTER_SHEET_CONTRACT.md`, `PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `SAVE_COMPLETION_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`, `SKILL_ADVANCEMENT_CONTRACT.md`, `STARTUP_CONTENT_REVIEW.md` |
| `design_docs/development/evidence` | `PH-22-CREATED-ENTRY-2026-12-21.md` |
| `design_docs/development/tasks` | `IMP-036.md` |
| `main_project/content/char` | `biography.json` |
| `main_project/content/scenarios` | `ph_grants.json` |
| `main_project/scripts/char` | `CREATION.md`, `CREATION_CAREER.md`, `CREATION_IDENTITY.md`, `CREATION_STARTING.md`, `README.md`, `actor_state.gd`, `created_player.gd`, `creation_draft.gd`, `creation_navigation.gd`, `creation_view.gd`, `level_rewards.gd`, `magic_modifiers.gd`, `native_persistence.gd`, `rest_recovery.gd`, `skill_advancement.gd` |
| `main_project/scripts/combat` | `physical_settlement.gd` |
| `main_project/scripts/data` | `creation_grants.gd`, `m2_scenarios.gd`, `slice_item_kit.gd` |
| `main_project/scripts/item` | `construction_owner.gd`, `equipment.gd`, `starting_inventory.gd` |
| `main_project/scripts/magic` | `definitions.gd` |
| `main_project/scripts/rule` | `effect_health_math.gd` |
| `main_project/scripts/session` | `M2_ENTRY.md`, `creation_cinematics.gd`, `m2_entry_provider.gd`, `native_local_provider.gd`, `session_lifecycle.gd` |
| `main_project/scripts/startup` | `README.md`, `startup_controller.gd`, `startup_shell.gd` |
| `main_project/scripts/ui` | `character_sheet_model.gd`, `character_sheet_view.gd`, `creation_native_summary.gd`, `creation_traits.gd`, `reading_view.gd` |
| `main_project/scripts/world` | `local_session.gd`, `readables.gd` |
| `main_project/tests` | `README.md`, `created_entry_cases.gd`, `creation_cases.gd`, `creation_cinematic_cases.gd`, `creation_identity_ui_cases.gd`, `creation_review.gd`, `launch_audit.gd`, `stock_composition.gd`, `title_cases.gd` |
| `main_project/tools` | `profile_launch.ps1` |

## Remaining gates

Player review, hardware feel, live DFU comparison and full-duration
playback remain open. Full IMP-036 needs the accepted providers and
the campaign opening, including QUEST-004, the tutorial, region,
bank/property and wider weather initialization. Outside-start options,
alternate origins and later travel remain outside this delivery.
PH-25, comprehensive qualification, broad regression, performance and
platform sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**. No human,
parent task or milestone acceptance is implied.
