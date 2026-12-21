# PH-16 • Privateer's Hold rest and loiter • 2026-12-20

[Assignment](../handoffs/PH-16-REST-AND-LOITER-ENCOUNTER-EXPANSION-PROMPT.md)
over `ae1d4b47bc718975b40cba3260b9ce0c6420d79d`. Focused implementation
and verification for review. Existing prompt planning edits and untracked
handoffs left in place. No change to readiness, exports or acceptance.

## Changed files

* [Stock table](../../../main_project/content/time/rest.json) and
  [loot provenance](../../../main_project/content/items/LOOT_PROVENANCE.md).
* [DATA attribution](../../../main_project/scripts/data/rest_policy.gd),
  [NPC encounter settlement](../../../main_project/scripts/npc/rest_encounters.gd)
  and [spell setup](../../../main_project/scripts/npc/spellcasting.gd).
* [Maintained cases](../../../main_project/tests/ph_rest_cases.gd) and
  [launcher](../../../main_project/tools/verify_ph_rest.ps1).
* [Rest](../REST_ACTIVITY_CONTRACT.md) and
  [spellcasting](../ENEMY_SPELLCASTING_CONTRACT.md) contracts,
  [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
  [dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md),
  [IMP-020](../tasks/IMP-020.md), [IMP-039](../tasks/IMP-039.md),
  [IMP-049](../tasks/IMP-049.md) and this record.

## Stock change and sources

Only seven empty values changed in [time.rest](../../../main_project/content/time/rest.json).
The [table and patch contract](../REST_ACTIVITY_CONTRACT.md#modding-encounters)
lists all 20 positions. The remaining eight unavailable positions in order
are Spellsword, Centaur, Knight, Barbarian, Orc Warlord, Wraith, Spellsword
and Vampire. Twelve positions represent eight distinct types. Neither
opening preference controls this pool. No domain, resource or record was
added or removed. The launch inventory trigger did not apply.

Read-only DFU 1.1.1 (`daggerfall-unity-1.1.1-cve-2025`, MIT), relative
to `Assets/Scripts`. PROJECT-DATA-D01 permits combining these rules with
the current [archetypes](../../../main_project/content/npc/stronghold.json)
and external Bethesda data. No classic bytes or DFU assets were added.

* `Utility/RandomEncounters.cs` 88–115, 1334–1346 and 1471–1526 give
  HumanStronghold 2, the dry dungeon choice and inclusive zero-based
  level bands. Filter holes after selecting a window. Keep duplicate
  weights. Short lists use the project's bounded deterministic clipping,
  without DFU's extra random low bound or a substitute actor.
* `Game/Entities/PlayerEntity.cs` 381–384, 479–494, 547–561 and 602–615
  and `Game/Formulas/FormulaHelper.cs` 1804–1813 give the eight-hour
  deadline, elapsed minute loop, offsets 0–11 of 144, active alert and
  1/36 gate. Loiter participates. No hourly probability is implied.
  `Game/Utility/FoeSpawner.cs` 119–206 informs the directional wall,
  separation and floor probes. PH uses MOVE's supported dry capsule,
  clearance and occupants, 8–20 horizontal metres and at most 48
  directions. No DFU camera avoidance or asynchronous spawner is required.
* [Warrior](PH-RANDOM-SPAWNS-2026-12-19.md#warrior) and
  [the other three](PH-LEVEL-ONE-POPULATION-2026-12-19.md#new-playable-definitions)
  retain their class or monster vitals, team, sensing, visuals, attacks
  and remains. Humans use current player level, equipped outfits and finite
  bows. [Loot](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
  uses Warrior T, Rogue O and Nightblade U, their respective mobile map
  chances 0%, 1% and 1%, player-aware gear and the existing
  [special drops](PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries).
  Bear is level 4 with three natural components, no equipment or key.
  The one Nightblade tier stays clamped to Ice Bolt and Ice Storm.

## Integration and lifetime

RestView submits to TIME. A targeted sighting or an actual nearby denial
refreshes the shared alert through age 480 inclusive. Pure permission
queries never do. Admission still checks current sight and proximity
separately. TIME sends only committed segments, splitting at deadlines.
NPC uses the actual WORLD visit/type and CHAR level. RULE uses the
`npc-population` gate, percentile and optional pick. Only a selected
request starts placement. Exhaustion consumes the opportunity. One
activation wins before coincident hourly recovery, including outside
12 metres. Earlier credited hours stand. Idle frames, passive eligibility
and the uncapped capacity shortcut acquire no new work.

TIME holds settlement and blocks SAVE through required delivery. NPC
retains one request through construction and the activated actor ID
through relevance and spell setup. Completion, cancellation or retirement
releases that work. The resident, current alert, CHAR pools, ITEM custody,
learned book and fractional cadence remain with their owners. Death
transfers surviving possessions to remains. Existing defeat and visit
retirement rules still apply. NPC validates the slot and operation per
actor. WORLD validates independent membership in the locked table and
layout alongside the visit's 42 marker associations. No SAVE schema,
migration, action history or replay was introduced.

## Stock verification

Godot 4.7.2 stable ed1daf0bf on Windows, PowerShell 7.6.9.
[Launcher](../../../main_project/tools/verify_ph_rest.ps1) with
`-Mode headless` or `-Mode rendered`, `-Stage` as listed below, 60 FPS,
noninteractive, no extra capture options. The ordinary entry is Explore
Privateer's Hold. Fresh processes and disposable user roots, classic
`C:/Games/Daggerfall/arena2`, existing project import cache, no OS cache
flush. A reader reuses only its own writer's storage. The fixture controls
initialization bytes, one real blocking Archer's pose for denial and escape,
and focus return where needed. Default opening, 25 fixed and 17 random
residents, no prior population draws. The alternative opening uses 17
draws in the [setting evidence](PH-ENEMY-SELECTION-SETTING-2026-12-19.md).
Its actual marker assignments and PH-21 return logic are unchanged.

`encounter-rules` stops after actual DATA publication. The 77 checks include
the resolved array, counts and every pick for the specified vectors.
At level 1, percentiles 80/81/95/96 respectively give slots 0–5, 0–2,
0–2, 0–3. At 96, levels 5 and 6 reach 0–7 (7 enabled) and 0–19
(12 enabled). Level 10/80 leaves 10 and 11. Level 25/1 leaves 14,
17 and 18. An all-hole window with a valid foe outside consumes only
the percentile. The short-list case preserves both Rogue weights.

Each seed below is a hexadecimal byte followed by 31 zero bytes. A
detached labelled stream, independent of the live selector, walks forward
from DATA 13:30 (offset 90). The first eligible minute is +54. For
`0c` the gates are 2, 14, 23, 16, 30, 6, 17, 25, 6, 0. Percentile
12 selects the six-position band. Index 4 of six gives Archer, where
the same raw draw used to give index 0 of two and Rat. All five stock
cases kept 1/36 odds. Each interrupted once as enemy-43 with all 42
original assignments equal before and after. Times below are game minutes.

| Stage | Seed | Gate | Percentile / slot | Expected and observed | End | Metres | Population draws (placement) |
| --- | --- | ---: | --- | --- | ---: | ---: | ---: |
| encounter-writer | 0c | 63 | 12 / 4 | Timed Archer | 70 | 8.039 | 19 (7) |
| encounter-warrior | 25 | 58 | 4 / 0 | Loiter Warrior | 60 | 8.027 | 24 (17) |
| encounter-rogue | 03 | 57 | 70 / 1 | Heal-until Rogue | 60 | 10.466 | 11 (5) |
| encounter-bear | 19 | 54 | 73 / 3 | Timed Grizzly Bear | 60 | 8.690 | 27 (24) |
| encounter-writer -Nightblade | 46 | 58 | 50 / 5 | Timed Nightblade | 60 | 14.276 | 18 (11) |

TIME retained one recovered hour in the Archer case. The other sleep
arrivals preempted recovery at minute 60. The Rogue left a real one-point
health deficit unchanged. Loiter granted no recovery or Medical. The
Nightblade interrupted beyond the ordinary 12 m radius. Each new foe's
checked collision body, level, assigned health, team, art, sensing,
physical model and remains came from its selected definition.

Combat uses the same residents, moved only for a controlled clear lane
after validating original placement. The Bear settled first, second
and third components in one attack, with 2 HP lost on the third. The
restored Nightblade released a bow before either cold spell. Eight
arrows became seven. The fixture supplies lethal damage through CHAR
to isolate death and custody. It checks the original item identities,
quantities, condition, material and appearance on two owner inspections,
equipment removal, no extra loot draws and an empty Bear. This covers
actual ITEM access, without a human playthrough of pickup or a claim
that every possible random drop appeared.

## Presentation comparison

The pinned `Game/UserInterfaceWindows/DaggerfallRestWindow.cs` uses
REST00I0, REST01I0 and REST02I0, selection at logical y=50, 105×41
counter at y=50, its 16×8 readout inset by (4,12), and ten-minute ticks.
The sleep/loiter waits divide 0.75/1.25 s by ten. Selection submits the
input dialog or starts heal-until. OnPush subscribes to
`GameManager_OnEncounter`, which sets the abort flag. TickRest sets
`enemyBrokeRest` and EndRest chooses 354. `Game/DaggerfallUI.cs`
1346–1352 enables click-anywhere. OnClose returns to the HUD.
Read-only TEXT.RSC entry 354 at byte 24967 matches the English policy
and `rest.csv` key `reason.threat`, “There are enemies nearby.”

The Warrior course opened the stock view with R, then reopened it through
the same view's `open()` after the controlled denial and escape. It sent
L, typed 2 and pressed Enter. Checks covered numeric focus, Stop focus,
the counter changing from 2 to 1, the menu playback gate closing during
loiter and reopening on settlement, dismiss focus, disabled Stop and the
sole visible warning.
The selection and fresh R dismissal each submitted one dialog click
(DAGGER.SND ordinal 360). R neither reopened rest nor attacked. The
fixture turned to face the same live Warrior after dismissal. This
checks cue dispatch and focus, without physical device or acoustic timing
qualification. The other seeded gameplay courses use TIME directly
after the stock Rest window opens.

Reviewed the 1152×648 rendered viewport against the DFU measurements and
[earlier screenshot comparison](PH-16-R1-UI-POLISH-2026-12-08.md). At
2.7× horizontal and 3.24× vertical scale the centered counter starts at
about (434,162), with the yellow readout above the parchment. The vitals
remain visible. The popup discloses no identity or position. The HUD and
Warrior return without a lingering panel. Existing approved popup
differences remain. Godot sizes the parchment to the text (about 150×36
logical here) and quarantines held input. DFU rounds borders to multiples
of 22 with minimum height 44 and filters early mouse clicks for 0.0833 s.
No matching original DFU ambush image was available in the workspace.
No live DFU, pixel-exact or original executable comparison is claimed.

## Save and mod review

Two repairs were needed.

1. **Spell grants at the immediate save boundary.** In the first Nightblade
   writer NPC assigned both spells, but MAGIC had no learned entries.
   `npc/spellcasting.gd` previously initialized knowledge only on the
   first scheduled AI update. The [ambient dispatcher](../../../main_project/scripts/npc/rest_encounters.gd)
   now asks the spellcasting owner to prepare the activated resident after
   relevance. Its existing binding path grants the assigned book and zero
   phase before settlement. Empty assignments return without book work.
   The held request records which actor already activated. A blocked
   setup resumes that same actor. The repaired headless writer saved
   `learned-46` / `classic-spell-015` and `learned-47` / `classic-spell-019`.
   The cold reader saw those IDs before and after live AI resumed.
2. **Bad table attribution.** The installed reference to `missing-monster`
   and then the body `dungeon-rogue-body` both failed atomically, but
   diagnostics omitted the provider and file. A loose odds patch was
   the last contributor to the whole encounters group. The
   [rest adapter](../../../main_project/scripts/data/rest_policy.gd)
   now reports the registry's existing field paths for each patched
   encounter field and individual table, preserving group attribution.
   Reference validation uses the table winner, falling back to its complete
   replacement or initial contribution. Both failures now report
   `rest.encounters`, `rest.json`, `time.rest:policies#dungeon/encounters/tables/2`
   and the offending ID. Unknown alert mode also blocked publication.
   Correction retained the loose odds and installed cap. Full and projected
   reference checks gave identical outcomes and diagnostics.

Writers save immediately after settlement through the stock picker. On
detached native inputs a different slot, unlisted Thief or wrong ambient
layout failed before mutation. The original session stayed usable and
saved. Each reader starts with a fresh zeroed fixture stream, holds simulation
for comparison and checks operation, visit, level, health assignment, pools,
pose and facing, inventory and item IDs, equipment, ammo, loot identity,
spell grants, clock, alert and deadline. One restoration availability,
zero fresh activations and zero population, generation or loot draws.
After release the same actor enters sensing, combat and presentation.

The `encounter-package` course uses installed `data.rest-policy-v1`
with [Nightblade, hole, Rogue, Nightblade] in table 2, a Rat in table 3
and period/window 1. `Overrides/rest.json` supplies 1/1 odds only. A
quiet hour spent no draws. After denial the first ten minutes of loiter
produced a Nightblade at 9.148 m, 11 population draws. The course holds
after physics, loses an equipment acknowledgement twice and marks the
tactics owner busy after activation. SAVE stayed blocked, partial gear
and RNG remained stable, and retries preserved the same body, actor,
possession IDs and calendar. No second gate, placement, grant or activation.
Menu publication locked both configuration and definitions. A fresh
`encounter-loose` process replaced only table 2 with [Warrior, Rogue].
Removing this leaf before the reader restored the exact installed policy
and attribution with the original loose odds. That reader resumed the
compatible modded save and verified one arrow spent.

`encounter-mod` kept the installed Thief, contributor mode and cap one
through a loose odds patch. The full cap suppressed draws and defeat
freed capacity. `encounter-uncapped` inherited the entire expanded array
and produced four living arrivals, 9.15–17.38 m. A real sight refresh,
targeting death and surviving observer exercised the shared alert.
`encounter-edges` covered six exhausted two-direction batches without
activation, the 480-minute boundary, skipped loiter and partial-hour
heal interruption by a flying Bat. The RULE checks preserve old complete
encounter blocks without `alert_mode`. The existing optional omission
of the whole encounters block is unchanged.

## Cost and evidence boundaries

Single observations on the same host, no timing threshold. The ordinary
nine-hour `0c` path compares `encounter` with the matching portion of
`encounter-writer` before SAVE. No competing test or build. The fixture
measures folder preparation separately from the synchronous TIME drive.
Both use empty user storage. Reader timings after automatic startup are
not comparable.

| Headless measurement | Before | After |
| --- | ---: | ---: |
| Folder preparation (µs) | 14,324,001 | 13,770,379 |
| Seven segments including placement (µs) | 244,178 | 286,805 |
| Gates + window + pick + placement draws | 10 + 1 + 1 + 7 | 10 + 1 + 1 + 7 |
| Enemy centre (m) | (10.99308, 0.435, −33.95499) | (10.99308, 0.91, −33.95499) |

The observed +42.627 ms includes a taller human body, keyed loot,
eight carried records and three equipped items in place of a Rat.
Horizontal distance stayed 8.039 m. Seven placement draws include
directions and distances. Physics query counts were not measured
separately. The earlier expanded-table writer before the spell repair
measured 284,872 µs.
These measurements cannot isolate each owner's share or establish a
timing budget. The new production work is one assignment read for an
activated actor and earlier book setup only where assigned. No new
per-frame polling or resident scan was added. Two independent controls
measured 198,217 µs (short installed table) and 199,565 µs (20-slot
uncapped table) for an unalerted hour with zero draws. The four
uncapped active arrivals used 11, 12, 20 and 22 draws. Their individual
ten-minute drives took 33,342, 82,581, 96,845 and 35,493 µs. Different
bodies and probes limit comparisons. No dense-population sweep.

## Verification ledger

Paths below are exact children of `main_project/tests/.runs/`.
The PH roots retain `source-identity.json`, the stage's `-fixture.json`,
`-result.json`, engine and process logs, and the native comparison
file where written. Setup uses `fixture.json` and `result.json`.
The parse-only root has its own log. Counts are assertions per process.
For PH runs the fixture column abbreviates the SHA-256 of `tests/ph_rest_cases.gd`.
The PowerShell launcher records engine and content inputs and rechecks
the runtime file hashes. Only the known headless Windows root certificate
store diagnostic was excluded. The rendered checks used D3D12 Forward+
on Intel UHD Graphics 630.

Final writer hashes start with `c8f0a6bc45a1` (engine), `c08b1930194f`
(launcher), `644735ecb327` (fixture), `9dd8820f91e4` (rest.json),
`75c73682560e` (rest_policy), `0ac4486a4062` (rest_encounters)
and `0e2baf0d2f18` (spellcasting). The pre-change rest.json starts
with `037efbd5b3`. All common classic hashes and engine matched.
The final launcher additionally records CLASS05, CLASS08, MONSTER.BSA
(including ENEMY004) and TEXT.RSC.

| Exact root | Fixture | Stage, result and assertions |
| --- | --- | --- |
| `ph-rest-headless-5d1dc177db5e4231b9579c016e26e3cc` | `dd159fbff` | `encounter` pass 60 |
| `ph-rest-headless-7a4e87d3ea79410a8bc477a66e9dab92` | `38b7db338` | `encounter-rules` pass 77 |
| `ph-rest-parse-9dfa9c51a35b471ea196fa7bbfb22aa4` | — | Godot `--check-only` pass |
| `setup-preparation-headless-1448d43f6bf24746b2dae66e5605b142` | — | `rest-projection` pass 5 |
| `ph-rest-headless-57ecaced7dac4918a9e7537924ba2d84` | `bdfb42ed0` | `encounter-writer` pass 60 → `encounter-reader` pass 20 |
| `ph-rest-rendered-d5dc3b24706749a98cf564ba29c0ade5` | `bdfb42ed0` | `encounter-warrior` fail 75 |
| `ph-rest-headless-14abfb51290640f58e9d17244affc624` | `963ea3774` | `encounter-rogue` fail 69 |
| `ph-rest-headless-b58f1d5c15594ecc9f67a5cdb6eb0f84` | `9cdea0982` | `encounter-rogue` pass 77 |
| `ph-rest-headless-81491dc34f9d4153b1bc22df752f77d9` | `9cdea0982` | `encounter-bear` pass 75 |
| `ph-rest-rendered-3f508e6281ac411cb26a332bfe9a17b4` | `9cdea0982` | `encounter-warrior` pass 83 |
| `ph-rest-headless-908d58056adf4bd4b587a19719175730` | `9cdea0982` | `encounter-writer -Nightblade` fail 70 |
| `ph-rest-headless-50fe8fdbdf5e4cc0812a19c2bd88341e` | `49aaeaa25` | `encounter-writer -Nightblade` pass 71 → `encounter-reader` pass 32 |
| `ph-rest-headless-fc5cd0eeed034768baddb2701e0e16c7` | `2cf870668` | `encounter-invalid` fail 13 |
| `ph-rest-headless-979abc77763e4cbc90ae548251142743` | `acfebf766` | `encounter-invalid` pass 14 |
| `ph-rest-headless-417b45c2610a4e42b884274a737eb30e` | `acfebf766` | `encounter-package` fail 12 |
| `ph-rest-headless-35fe2fe597064d18a9ec03cb5aed1e06` | `6a4c010ea` | `encounter-package` pass 93 → `encounter-loose` fail 7 |
| `ph-rest-headless-5835b6be34de467cae4a8e2a6ef0210e` | `724348251` | `encounter-package` pass 93 → `encounter-loose` pass 6 → `encounter-reader` pass 38 |
| `ph-rest-headless-67d525f5197a4ee5a2b8e87477ac2a1f` | `724348251` | `encounter-mod` pass 67 |
| `ph-rest-headless-5fc11250d76f4fd48a5a54edb6a1c4b1` | `724348251` | `encounter-edges` pass 56 |
| `ph-rest-headless-10204186f17c4e85abc75d731fc1db9f` | `724348251` | `encounter-uncapped` pass 71 |
| `ph-rest-headless-6cf4110aadc54561bc104cc51f47d317` | `644735ecb` | `encounter-writer` pass 61 → `encounter-reader` pass 20 |
| `ph-rest-rendered-8d32a817382b48d2bcd14b8b6d0ebd6a` | `644735ecb` | `encounter-writer` pass 64 → `encounter-reader` pass 21 |
| `ph-rest-rendered-35e502c1b367492eb5c10487c3be6b14` | `644735ecb` | `encounter-writer -Nightblade` pass 75 → `encounter-reader` pass 34 |
| `ph-rest-rendered-a557b7430b244532bc4280c2018d1e11` | `644735ecb` | `encounter-warrior` pass 84 |
| `ph-rest-headless-59f4d784ad914d50ac47524ee0cc579d` | `644735ecb` | `encounter-rogue` pass 78 |
| `ph-rest-headless-7f5b0b2f6c544fa8a356639927cfdb71` | `644735ecb` | `encounter-bear` pass 76 |

Reviewed `rest-selection-early.png` and `rest-duration-early.png` in
the final rendered Archer root, and `rest-ambient-encounter.png` and
`rest-ambient-visible.png` in the final rendered Warrior root.
The setup command was
`& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage rest-projection`.
Run PH selectors from the repository root, for example
`& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage encounter-writer -Nightblade`.
The writer starts the reader automatically. The package stage starts
both the loose replacement check and the compatible reader.

After all children exited, checked the 26 listed roots for activity,
fixture ownership, path containment and reparse points. Kept 176 settings,
profile, mod, override, save and player log files in 25 `retained-inputs.zip`
archives. Verified entry hashes and all retained file hashes before and
after removing 51 disposable storage and cache directories. The roots
retain 272 files / 5,109,497 logical bytes. No full build was created.
Unrelated runs and actual player storage were excluded.

### Corrections and reuse

* Initial Warrior fixture counted the empty transparent dismiss caption.
  The test now checks all nonempty warning labels. The first Rogue test
  expected zero hours on a coincident interruption. The contract uses
  elapsed hours, so the display is 1 and recovered hours are 0.
* The missing learned book invalidated the original Nightblade writer.
  All stock activation paths were checked after adding settlement setup,
  including the original Archer writer and both new casting and
  noncasting arrivals. The final stock fixture also compares the pending
  gate minute observed on activation with the independently derived minute.
* Missing diagnostic attribution invalidated the earlier negative and
  precedence evidence. The first fixture also compared JSON floats as
  serialized integers. It now checks integer fields after DATA validation.
  The first loose test tried to rescan external edits in one process.
  The second staged them after restart intake, with a run-only package.
  DATA-003-D11 requires restart. The passing course saved the disposable
  profile and staged each edit before the next process started.
* The final stock-only observation and additional classic hashes do
  not change the prior mod assertions, catalog checks, or resolved RULE
  vectors. Later edits retained those results at the identities shown.
  The detached reader checks did not require any old save migration.
  Earlier [rest](PH-REST-ENCOUNTERS-2026-12-15.md) and
  [alert](PH-SHARED-ALERT-2026-12-15.md) reports supply historical
  context only. No old Rat pick or three-resident default is assumed.
  Current entry still uses the same WORLD source assignments and
  [visit lifetime](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return).

## Human review and limits

1. Choose **Explore Privateer's Hold**. Let a hostile see you, or press
   **R** near one and dismiss the denial. Break sight and move well
   beyond 12 metres until rest is allowed. Keep the alert within eight
   game hours.
2. Press **R**, then **F**, enter 9 and press **Enter**. Alternatively
   try **L** and 2 hours, or **U** while hurt. An ordinary game may
   finish quietly. The listed seeds control reproduction only.
3. Dismiss the generic nearby-enemies warning and look around. Fight,
   save and reload the living foe, or defeat it and inspect its remains.
   Humans carry their surviving equipment. A Bear starts without loot.

Human acceptance stays open. This covers the dry PH rest subset only.
Eight missing slots, full higher-level selection and caster parity,
water, other contexts, combined PH-20 continuation and wider PH, parent
and milestone gates remain open. PH-25, comprehensive qualification,
broad regression, performance and platform sweeps and Windows debug
and release exports are deferred, awaiting explicit user instruction
and authorization. No commit, push or user save changes.
