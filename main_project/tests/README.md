# Title and PH fixtures

Run either focused check from the repository root. Use `-Mode rendered`
separately for actual frames. The two stages have independent roots.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage title
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage title-mod
```

`title` runs a setup and Controls writer followed by a direct-launch reader
in another process. It checks the four actions, creation exit, native
selection, return, input, Pause and shutdown. For one side use
`-Stage title-write` or `-Stage title-read -TitleSeed <writer-root>`
with that writer's title-save.json, user/settings and user/saves intact.
The reader copies those inputs into a new root. `title-mod` checks package
recovery, live text, a preference editor, large labels, a modded PH start
and compatible native restore. See [PH-22](../../design_docs/development/evidence/PH-22-MAIN-MENU-2026-12-21.md).

For the [player-created PH start](../../design_docs/development/evidence/PH-22-CREATED-ENTRY-2026-12-21.md),
use `profile_launch.ps1` with a single relevant stage. `created-smoke` checks
the real owner handoff, stock spell conversion without changing ITEM
source data, and History key and sound timing. `created-write` runs a
custom character writer and a
separate `created-read` process. `created-mod` uses package and loose edits
with its own writer and reader. For reader-only work use `-Stage created-read
-TitleSeed <root>` with the writer's `created-save.json`, settings and saves,
plus matching Mods and Overrides for a modded generation. For compacted
evidence, expand `disposable-inputs.zip` into a fresh disposable directory,
copy the sibling expectation and preserve the modded writer result marker.
`created-clips` covers intro release, `created-recovery` injects a required
failure, `created-exit` uses a controlled source approach after the real spawn,
and `created-repeat` compares three entries with no image captures. Use
rendered mode for actual frames and headless mode for focused owner checks.

For [provisional terrain](../scripts/world/TERRAIN.md), select one
`-Focus` with `verify_ph_crossing.ps1`. Start with `terrain-smoke` for
source pins and the stock cell. Use `terrain-cells` for borders and water,
`terrain-growth` for the extra seasonal rule, `terrain-review` for
publication failures or `origin-areas-fit` for uneven support. The short
actual exit is `origin-stock`. A modded `origin-areas-terrain` writer
records an outdoor generation for separate `area-terrain` or
`area-recolor` readers. Pass the matching writer directory via
`-ReadRun`. See the [commands and retained generations](../../design_docs/development/evidence/IMP-057-1-TERRAIN-2026-12-22.md#commands-and-run-identities).

For world setup, inherit [m2_entry_cases.gd](m2_entry_cases.gd) after
real menu commitment. Use `start_scenario()` for the cave or e.g.
`start_scenario("survey-1","ph-archer-kit","live-ranked-v1")` and
`await wait_entry()`. Assert the actual readiness and result. Use
`request_scenario` for a test expecting refusal. The helpers take stable
IDs and retain provider and CORE gates. Never treat this as the player
New Game path. See the [player route](../scripts/startup/README.md#after-continue).
The P1–P4 instructions below record earlier deliveries.

**IMP-003 local profiling, December 2026.** See
[Local profiling](../../design_docs/development/PERFORMANCE_ENGINEERING.md#local-profiling)
for opt-in ordinary play, matched combat and startup reports, growth checks
and small work guards. The [evidence ledger](../../design_docs/development/evidence/PERFORMANCE-TOOLING-2026-12-12.md)
records tested modes, controls and limitations. The existing commands keep
their normal owner assertions and trace checks.

For a stock DATA change run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
The short course stops at a validated, unpublished candidate. The launch
pair checks the same [reviewed counts](stock_composition.gd) after menu
publication. Check every domain and resource delta against the intended
source or adapter changes, including domains with zero resources. Edit
only the affected entries in EXPECTED, record the reason and repeat the
short check. A composition change also changes the comparison workload.
See the [PH-19 example](../../design_docs/development/evidence/PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md).

For the M2 entry and MAGIC fixture boundary use
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage compatibility`.
It compiles the four laboratory fixtures before the same stock check and
tests detection of a renamed resource with unchanged totals. Check the
printed directory's `compatibility-result.json`. Exercise the affected
consumer separately. See [PH lighting measurements](../../design_docs/development/PERFORMANCE_ENGINEERING.md#check-rendering-and-bounded-pools)
for the held, walk and costs commands.

**IMP-041 physical archery, 2026-12-10:** Maintained `verify_archery.ps1` uses the
real normal PH composition, actual player input/ITEM/physical/SAVE owners and
scoped controlled contact/observation branches. Run only the needed focused scope,
e.g. `& ./main_project/tools/verify_archery.ps1 -Mode headless -Stage basic`,
`-Stage collision`, `-Stage impact`, `-Stage source-loss`, `-Stage summoned`,
`-Stage mod-review`, `-Stage native` or `-Stage npc-native`. Basic also starts a
separate preference reader; native stages also start a separate native reader.
Use an independent `-Mode rendered` command for the affected presentation scope.
See the [execution/review/deferred ledger](../../design_docs/development/evidence/IMP-041-ARCHERY-2026-12-10.md).
These commands do not authorize a comprehensive matrix or exports.

# Historical P4 ordinary encounter and focused checks

The P4 fixture exercised rat loot, Grab, Save and a cold load. See the
[P4 contract](../../design_docs/development/M2_CUSTODY_PERSISTENCE_CONTRACT.md),
[execution ledger](../../design_docs/development/evidence/M2-PLAYABLE-P4-2026-12-02.md)
and [human review](../../design_docs/development/evidence/M2-PLAYABLE-P4-REVIEW-2026-12-02.md).

Current narrow commands (isolated `.checks`; no comprehensive/export scope):

```powershell
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -Custody
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -Custody
```

Each runs a stock writer → normal exit → separate cold reader, testing living/untouched/partial/empty branches, ordinary continuation and labelled boundary failures. `-CustodyReader -SourceRun <actual .checks writer>` is diagnostic source reuse requiring recorded freshness; native payloads are not edited. `custody_delivery_cases.gd` separately checks actual delivery/capacity/source code against explicitly controlled inputs. Historical `-Encounter`, `-EncounterDeaths`, `-EncounterEntry`, `-EncounterBoundaries`, `-EncounterReader`, `-LegacyWalking` and exterior compatibility selections remain rejected; old commands below are dated evidence, not current recommendations. Old save formats/history-based courses are unsupported.

P4 physical-device review/user acceptance, P5, formal M2/IMP-024 gates, broad matrices/corpus sweeps and Windows exports remain separate. Comprehensive checks/exports are deferred awaiting explicit user instruction and scope authorization.

# Historical M2 play and focused P1/P2 verification

P2 extends the same normal path with stock Save/Quicksave and native dungeon
Load Game. CHAR allocates durable characters; ITEM starts with a real empty
inventory; saved pose/actor/pools/custody/visit/calendar/activity clocks continue
through actual owners. See the [P2 contract](../../design_docs/development/M2_WALKING_PERSISTENCE_CONTRACT.md),
[delivery ledger](../../design_docs/development/evidence/M2-PLAYABLE-P2-2026-12-02.md)
and [ordinary-play checklist](../../design_docs/development/evidence/M2-PLAYABLE-P2-REVIEW-2026-12-02.md).
No `.runs` content or fixture flag is required for ordinary play. Historical P1
save-unavailable wording below describes its earlier accepted delivery.

Focused, independently callable P2 commands (no export/comprehensive scope):

```powershell
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -BoundaryFailures
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -BoundaryFailures
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -ExteriorCompatibility
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -SaveRegression
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -SaveRegression
```

The normal course uses separate writer/normal-exit/cold-reader processes, stock
controls/providers/views, isolated roots and fixed gameplay inputs. The failure
selection labels its controlled factory and integrity-valid invalid source;
the exterior selection uses one historical controlled source setup and actual
production native restoration/walking/re-save, skipping the historical matrices.
The focused save-regression selection uses ordinary fresh entry, jumps/crouch,
wall/obstacle traversal and an actual retained walk-off, then stock Save/Load,
normal process exit, a cold reader and continuation. It checks bounded inherited-velocity transport and the performed
pose's real motion clearance; no live pose/history is fabricated to make it pass.
Its cold reader also tests the first standing Jump with a low new-process input
serial, unique charged jump identity, another standing jump and held-Space
quarantine across replacement followed by a fresh press.

The P1 entry launcher is retired. For the earlier scope see the
[production contract](../scripts/session/M2_ENTRY.md), [delivery ledger](../../design_docs/development/evidence/M2-PLAYABLE-P1-2026-12-02.md)
and [human checklist](../../design_docs/development/evidence/M2-PLAYABLE-P1-REVIEW-2026-12-02.md).
Comprehensive checks/exports require their own explicit scope authorization.

# IMP-023 — scoped Windows native restore export

`verify_startup_export.ps1 -Configuration debug -NativeRestoreCheckpoint
-ClassicSource C:/Games/Daggerfall/arena2` exports the normal application and runs
only the maintained native completion course in independent headless/rendered
exported processes. The owner selector is mutually exclusive with other suites.
It checks actual debug/non-editor/process identity, frozen scenario inventories,
immutable binaries/libraries and guarded classic inputs. See the
[scoped debug result](../../design_docs/development/evidence/IMP-023-WINDOWS-DEBUG-EXPORT-2026-12-01.md).
Running it requires explicit user authorization for that configuration/scope;
its existence does not authorize release exports or broader matrices.

# IMP-019 Increment 2 — focused contact qualification

The maintained `-Suite player-attacks -Fixture player-attacks-v1` selectors
include native capsule/sphere/box contacts, real MOVE/resolved aim, gaps/walls,
explicit controlled door/civilian policies, dedup/order/overflow, retained target
revalidation/retry, source break, DATA precedence and discrete sweep/wall-stop
scheduling. One target uses real NPC construction/CHAR/MOVE collider binding;
later effect acknowledgements remain controlled. These selectors are independent
headless/rendered commands and do not establish parent/M2 or comprehensive/export
readiness. Content schema is now `player-attacks-v2`; fixture identity is separate.

`review_player_attacks.ps1` supplies stock contact profiles, the existing polished
inventory and arrangement buttons for cleave, reach, bars, walls, door states
and a deliberate civilian. It waits for its owned window to close and then
compacts successful review builds. Leave the terminal open. No first-person
weapon/fist art, damage, fatigue/practice/wear, door mutation or LAW is claimed.

# Shared verification — IMP-003 / DEV-014

IMP-019 Increment 1 adds independent `-Suite player-attacks -Fixture
player-attacks-v1 -ClassicSource C:/Games/Daggerfall/arena2` selections to both
normal launchers. `player_attack_inventory.json` pins exact headless/rendered and
fresh-process preference assertions. Real CORE/DATA/TIME/MOVE/CHAR/ITEM are
composed; missing WORLD/MAGIC/marker settlement are explicitly controlled. The
rendered course captures wind-up, crossed marker, recovery and cancellation.
`tools/review_player_attacks.ps1` rebuilds the focused rendered selection and opens
isolated real stock input/Controls/inventory with a timing readout. It establishes
no damage/cost/practice/native SAVE or physical-device acceptance. Comprehensive
checks and exports require separate explicit authorization. See the
[player contract](../../design_docs/development/PLAYER_ATTACK_TIMING_CONTRACT.md).

IMP-012 increment 3 extends the maintained ground selection with real Jump,
gravity, peak-based landings, CHAR health/death and callback-retirement coverage.
Current fixed inventories are 928 headless / 929 rendered, plus 10 fresh-process
checks each. Add `-InputSequence air-cap-2` to the same ground selection for the
independently published 2 m/s downward-cap fixture. This one named selection is
allowed explicitly; arbitrary input strings, seed overrides and clock overrides
remain rejected. Windows debug/release `-GroundMovement` exports run the baseline
inventory in both modes. See [AIR.md](../scripts/move/AIR.md) and the
[human review](../../design_docs/development/evidence/IMP-012-INCREMENT-3-REVIEW-2026-11-25.md).
In-memory MOVE checkpoints do not establish native SAVE readiness.
The human-found 0.58 m passage jump is covered by `air_contact_cases.gd`:
real course input, repeated 30/60/120 Hz pinch contacts, clear capsule positions,
landing/walking away and stock recovery Quit through teardown. Rendered review
smoke also verifies that diagnostics hide for menus and Quit consent.

IMP-012 increment 1 has independent `-Suite ground-movement -Fixture
ground-movement-v1 -ClassicSource C:/Games/Daggerfall/arena2` headless/rendered
commands, an exact `ground_inventory.json` inventory and fresh-process stock
preference verification. Windows exports use `verify_startup_export.ps1
-GroundMovement` for debug/release in both modes. `verify_ground_matrix.ps1`
serializes the focused matrix. `review_ground.ps1` rebuilds and opens the actual
controlled rendered review with real input/view/body/CHAR/Controls. See
[GROUND.md](../scripts/move/GROUND.md) and the
[manual review](../../design_docs/development/evidence/IMP-012-INCREMENT-1-REVIEW-2026-11-24.md).
Controlled entry/LOC readiness/TIME/traits/restrictions are named explicitly;
automated checks do not create human/device PASS or native SAVE readiness.

IMP-061 increment 1 uses independent `-Suite dungeon-assembly -Fixture
dungeon-assembly-v1` headless/rendered selections with `-ClassicSource
C:/Games/Daggerfall/arena2`. `dungeon_inventory.json` freezes 1,609/1,615 unique
primary assertions and 15/21 fresh-process assertions. The ten-adapter fixture
exercises real source geometry, synthetic GLB stairs, rotated/native poses,
structural doors/references, original CORE tickets and 64-block scaling. Fresh
processes rebuild the shipped annotation, not SAVE or actor state. Windows debug
and release use `verify_startup_export.ps1 -Configuration debug` (or `release`)
with `-DungeonAssembly -ClassicSource C:/Games/Daggerfall/arena2`. All four exported
processes per configuration require their full frozen inventory. See the LOC
owner contract and IMP-061 assembly review checklist for scope and human status.

IMP-011 increment 3 uses independent `-Suite view-cursor -Fixture view-cursor-v1`
headless/rendered selections. `view_cursor_inventory.json` freezes unique main and
fresh-process assertion IDs. Production view/camera, source arbitration, smoothing,
cursor, scoped placement/gesture/rays and stock preference handlers are exercised.
Rendered-only checks qualify backend capture, actual HUD click refusal and camera
geometry pixels. A fresh process independently opens the preserved pre-retry disk
snapshot and the final saved response. Human view review uses `view_review.gd` and
`prepare_view_review.ps1`; smoke entry is never a human PASS. See the
[view contract](../scripts/input/VIEW_CURSOR.md) and
[review checklist](../../design_docs/development/evidence/IMP-011-VIEW-REVIEW-2026-11-23.md).

IMP-010 increment 3 uses `variant-inputs` / `variant-inputs-v1`:

```powershell
./main_project/tools/verify_headless.ps1 -Suite variant-inputs -Fixture variant-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_rendered.ps1 -Suite variant-inputs -Fixture variant-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_startup_export.ps1 -Configuration debug -VariantInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -VariantInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/qualify_variant_inventory.ps1
```

The independent frozen inventory contains 497 headless / 503 rendered / 21
fresh-process IDs, including the accepted 369/372 and 15 layout assertions.
The new selections reuse the same production CORE/MOD/DATA pipeline, explicit
classic source, READ-sharing guards and per-child before/after hashes. The
fixture's declarations/alternates are project-authored; accepted real RMB exterior,
interior, RDB and containing-location observations remain the structural baseline.
Rendered diagnostics show scoped DATA proposals; real live reconstruction,
transitions, geometry, quest binding and SAVE are unavailable. See the versioned
[contract](../scripts/data/VARIANT_INPUTS.md). Windows imports/exports run sequentially.
The variant inventory validator separately rejects missing, duplicate, unknown
and wrong-fixture IDs in all three modes. Cleanup uses exact known run names and
retains compact reports/captures with verified hashes.

IMP-010 increment 1 uses `geography-inputs` / `geography-inputs-v1`:

```powershell
./main_project/tools/verify_headless.ps1 -Suite geography-inputs -Fixture geography-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_rendered.ps1 -Suite geography-inputs -Fixture geography-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_startup_export.ps1 -Configuration debug -GeographyInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -GeographyInputs -ClassicSource C:/Games/Daggerfall/arena2
```

The complete production baseline has 62 regions, 15,251 locations, ten climates,
one extent context and one classic sample tile. Independent observation pins
source locations, raw/detail samples and shifted climate alignment. Checked MOD
folder/ZIP/loose transactions exercise expansion, rollback, omission with remaining
required references, repair, stale/interrupted publication and locking. All 50
required external files (including accepted actor/item sources) are READ guarded
and hashed before/after each child. Import/export execution is sequential on
Windows. The [contract](../scripts/data/GEOGRAPHY_INPUTS.md) keeps later
WORLD/LOC/MOVE/discovery/SAVE/M1 gates explicitly unavailable.

`geography_inventory.json` freezes 200 headless / 202 rendered assertion IDs,
also required in both Windows export configurations. Public-candidate isolation
and fractional sample rejection are included. Internal contribution preparation
copies only its changed resource; public views/results remain detached. The
accepted actor, item/spell and faction/quest inventories are unchanged.

IMP-009 increment 3 uses `faction-quest-inputs` / `faction-quest-inputs-v1`:

```powershell
./main_project/tools/verify_headless.ps1 -Suite faction-quest-inputs -Fixture faction-quest-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
./main_project/tools/verify_rendered.ps1 -Suite faction-quest-inputs -Fixture faction-quest-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
./main_project/tools/verify_startup_export.ps1 -Configuration debug -FactionQuestInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -FactionQuestInputs -ClassicSource C:/Games/Daggerfall/arena2
```

The fixed inventory is 132 headless / 134 rendered assertions. Complete production
composition includes accepted actors/items/spells; all 47 required external files
are guarded READ-only and hashed before/after each child. The selected shipped
profile has 366 factions, 265 text quests, two lists / 188 entries, ten shared
tables / 1,270 rows. Profile/source/license hashes validate PCK intake. Controlled
semantic providers remain interface-only; real FACT/QUEST/SAVE/CORE-012 gates are
open. See [the contract](../scripts/data/FACTION_QUEST_INPUTS.md) and
[provenance](../content/faction_quest/PROVENANCE.md). Source vectors, production
folder/ZIP/loose recovery and CORE publication share the existing entry points.
The shared UTF-8 precheck was extracted from `text_csv.parse` without changing
CSV behavior; affected `text` regressions retain their established inventories.

IMP-009 increment 2 uses `item-spell-inputs` / `item-spell-inputs-v1`:

```powershell
./main_project/tools/verify_headless.ps1 -Suite item-spell-inputs -Fixture item-spell-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Suite item-spell-inputs -Fixture item-spell-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ItemSpellInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -ItemSpellInputs -ClassicSource C:/Games/Daggerfall/arena2
```

The frozen inventory is 160 headless / 162 rendered assertions. All four foundation
sources plus SPELLS.STD and MAGIC.DEF are guarded read-only and hashed before/after.
Actual publication uses all 288 explicitly authorized DFU packaged item templates,
59 selected magic sources and 89 selected spells. Item JSON, mapping and license
hashes verify PCK intake in both Windows exports. Synthetic vectors only test
negative/interface behavior; they do not replace actual source qualification.
See [the versioned contract](../scripts/data/ITEM_SPELL_INPUTS.md) and
[source/license provenance](../content/items/PROVENANCE.md). Semantic ITEM/MAGIC
and SAVE gates stay unavailable; controlled probes cannot authorize gameplay.

IMP-009 increment 1 uses `actor-inputs` / `actor-inputs-v1`:

```powershell
./main_project/tools/verify_headless.ps1 -Suite actor-inputs -Fixture actor-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Suite actor-inputs -Fixture actor-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ActorInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -ActorInputs -ClassicSource C:/Games/Daggerfall/arena2
```

`actor_input_inventory.json` freezes 236 headless / 238 rendered assertion IDs.
The 41 selected actor inputs and four foundation sources are guarded READ-only
and hashed before/after each child. `actor_input_source_observation.json` records
the observed input inventory without classic payloads. Successful publication now
uses the complete actual selected installation, with the explicitly approved
ampersand correction and retained source-only career/flat conflict diagnostics.
Missing-source and malformed-input probes remain independently rejected.
No real CHAR/NPC/effect semantics or M1 readiness is certified.
See [ACTOR_INPUTS.md](../scripts/data/ACTOR_INPUTS.md) and the
[current BIOG/source evidence](../../design_docs/development/evidence/IMP-009-increment-1-biog-2026-11-21.md).

For safe cleanup of accumulated disposable runs, follow
[RUN_ARTIFACT_CLEANUP.md](../../design_docs/development/RUN_ARTIFACT_CLEANUP.md).
Preserve compact reports/logs and necessary captures, not entire copied projects
or exports just because an evidence document references the run. Remove disposable
builds/caches after verification; review total retention above 2 GiB. Runners
currently retain their outputs on exit, so agents must perform this maintenance.

IMP-008 increment 1 adds independent `media` / `media-v1` selection:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario media -Fixture media-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario media -Fixture media-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ClassicSource C:/Games/Daggerfall/arena2 -ClassicMedia
./main_project/tools/verify_startup_export.ps1 -Configuration release -ClassicSource C:/Games/Daggerfall/arena2 -ClassicMedia
```

Pass the actual available source explicitly; the path above records the verified
installation, not a production default. `media_inventory.json` freezes the exact
119 headless / 136 rendered terminal IDs under `classic-media-inventory-v1`, with
duplicate/missing/changed inventories rejected in independent and export wrappers.
Every required source is hashed and held with read-only Windows sharing throughout
the child run, then rehashed. The bounded real AV consumer saves model/contact-sheet/
VID PNGs and a decoded WAV and checks independent material/nested-texture/cursor
state. All synthetic files live in the normal leased disposable root. Required
missing sources/results and unexpected script/native diagnostics cannot pass.

See [MEDIA_DECODERS.md](../scripts/data/MEDIA_DECODERS.md) for supported/rejected
format inventory, source/engine conversion and HMI timing provenance. No classic
payload is shipped as a fixture; tiny golden vectors are hand-authored. Required
real gates use ARCH3D model44005 (physical0), SND classic3 (physical0), MIDI.BSA
D1.HMI, TEXTURE.002/024/321, INVE00I0.IMG, APAINT.CIF, BUTTONS.RCI, ART_PAL.COL and
ANIM0011.VID. Normal source composition is unchanged. This selection certifies
structural/inspection adapters, not replacement/cache/native playback, original
HMI driver-clock equivalence or later room/music/cinematic providers.

Use PowerShell 7 (verified host 7.6.9). Build the pinned native adapter first
(`../native/storage/README.md`). From the
repository root, independently invoke:

```powershell
./main_project/tools/verify_headless.ps1 -Suite m1 -Fixture m1-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_rendered.ps1 -Suite m1 -Fixture m1-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
```

`m1` selects `qualification`, `startup`, `session`, and `m1-composition`.
The combined scenario requires the explicit classic source. Select one with
`-Scenario session` or `-Suite session`; PowerShell also accepts an array such as
`-Scenario @('startup','session')`. Each scenario gets its own process, fresh
startup storage seam and engine APPDATA/LOCALAPPDATA roots. The process retains
the production native lease until normal shell disposal/process exit. Environment
values are restored in `finally`; reports are retained, never cleaned on exit.
The runner copies current game resources and the built native adapter into the
run's disposable `project/`, excluding prior evidence, toolchains and caches.
Import and launch use that copy's existing normal scene, isolating `.godot` as
well as engine user state. Scenario roots live inside that copy's `tests/.runs/`
to preserve the production fixture-path guard. Source code remains authoritative
in `main_project/`; compact completed copies under RUN_ARTIFACT_CLEANUP.md after
preserving reports/logs/captures and build identity. The copy is reproducible
verification output, not a second source project.
When `-Godot` names the Windows console launcher, its paired engine executable
is used directly when available; the report records the actual executable. This
keeps process/stream lifetime and timeout ownership with the engine itself.
Import has a 60-iteration bound in addition to the wall-time bound; scenario
result inventories and script-error checks still decide whether checks finished.
Invoke these commands sequentially. Concurrent Windows editor imports were not
reliable in qualification and are unsupported; timeouts remain incomplete.
Isolated caches/roots preserve evidence even for rejected overlapping attempts.

Qualification and deliberately unavailable scenarios:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario qualification -Fixture m1-v1
./main_project/tools/verify_rendered.ps1 -Scenario qualification -Fixture m1-v1
./main_project/tools/verify_headless.ps1 -Scenario qualification -Fixture assert-fail-v1
./main_project/tools/verify_rendered.ps1 -Scenario qualification -Fixture assert-fail-v1
./main_project/tools/verify_headless.ps1 -Scenario native-failed-restore -Fixture m1-v1
./main_project/tools/verify_rendered.ps1 -Scenario native-failed-restore -Fixture m1-v1
./main_project/tools/qualify_verification.ps1
```

Exit codes are 0 passed, 1 assertion failure, 2 incomplete. `assert-fail-v1`
asserts expected integer 1 against actual 0. Its scenario result is **failed**;
only the separate qualification check expects that failure. The qualification
command checks both process exit codes and report contents for all six cases.
Unknown suites/scenarios/fixtures are required and incomplete, never skipped to
green. The [December 22 M2 decision](../../design_docs/development/evidence/M2-ACCEPTANCE-2026-12-22.md)
excludes legacy runner registration for `native-failed-restore` and
`enemy-placement-combat`. Both remain unavailable here. The qualification
fixture still uses the former to check incomplete reporting. M3 quest fault
and retry coverage remains required. Rule and conversion vectors retain
their owner-specific requirements. Controlled session preparation alone
cannot establish native restore behavior.

The commands accept `-Godot`, `-TimeoutSeconds` (default 120 per child), and
`-Seed`, `-Clock`, `-InputSequence`. Current M1 scenarios use bounded fixed
vectors, explicit eligible-time deltas and deliberate input batches inside the
adopted owner fixtures, and consume no RNG/game clock. Explicit overrides return
incomplete until a scenario implements those controls; they are never silently
accepted or applied as production defaults. Owner scenarios must document units,
input schema and supported overrides when registered. The harness qualification
does not implement a replacement RNG, time owner or gameplay dispatcher.

`tests/.runs/verification-<mode>-<guid>/report.json` identifies selected scenarios,
fixture, inputs, unique roots, engine version, native/project/source SHA-256s,
Git revision/dirty status, per-scenario engine exit and aggregate status. Its
`reproduction.command` and structured `arguments` reproduce the selection with
fresh storage. Nested owner results retain stable owner fixture identities and
all assertions; PNGs and logs are beside each scenario's fixture/result files.
The fixed v1 assertion inventories are checked to reject truncated results.
Missing/malformed reports, script errors, timeouts, crashes and wrong renderer
cannot pass. Timeout termination targets only the runner's child process tree.
Version/import/native prerequisites fail incomplete and retain their diagnostics.
No particular CI service is required; launch either entry script with `pwsh -File`
and consume its process exit and printed report path.

Existing `verify_startup.ps1` and `verify_session.ps1` remain compatible local
invocations. The shared runner adopts their underlying GDScript fixtures through
the same normal startup scene, without calling their wrappers or duplicating
owner behavior. Prefer the shared entry points for routine gates. The separate
`verify_storage_processes.ps1` and `verify_startup_export.ps1` remain required for
native process/alias/interruption or exported startup changes respectively; they
cover different boundaries and are not full shared-suite exports.

## Inspect saved verification output

From the repository root, set `$run` to the exact directory the runner printed.
Choose one existing file. These PowerShell 7 commands only read evidence.

```powershell
& ./main_project/tools/show_verification.ps1 "$run/report.json"
& ./main_project/tools/show_verification.ps1 "$run/result.json" -OutputLevel Detailed
& ./main_project/tools/show_verification.ps1 "$run/console.log"
& ./main_project/tools/show_verification.ps1 "$run/stderr.log" -OutputLevel Full
```

- **Summary** reads the shared v1 suite, an owner result (including
  `<stage>-result.json`), a `performance-v1` profile or a `.log`. It counts all
  assertions and shows up to five mismatches per result with expected and actual
  values. Logs group identical Godot messages with identical indented stacks,
  showing first and last lines, counts and up to five groups per severity.
  A log with no recognized diagnostics shows its tail. Check omitted counts.
- **Detailed** expands assertions and values, lists observation names, shows
  all diagnostic groups or prints every profile metric.
- **Full** reads the original file directly, including unrecognized formats,
  raw observations, context and malformed output. Reading raw text or a log
  assigns no verdict. Summary and Detailed reject missing, malformed,
  inconsistent and failed reports. A standalone fixture lacks the launcher
  gates. Use the original exit and report for the actual verdict.

The shared runner retains its single status line and exit codes. The local
startup and session wrappers accept `-OutputLevel` for console dumps on failure.
See [performance output](../../design_docs/development/PERFORMANCE_ENGINEERING.md#compare-a-fixed-course)
for standalone cases, launch and population profiles and comparisons.

## Retained owner fixture documentation

## IMP-005 increment 1 — discovery and selection

Build the unchanged pinned toolchain with `./main_project/tools/build_storage.ps1`
first. Sequential Windows commands from the repository root:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario mods -Fixture mods-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario mods -Fixture mods-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ClassicSource C:/Games/Daggerfall/arena2 -ModDiscovery
./main_project/tools/verify_startup_export.ps1 -Configuration release -ClassicSource C:/Games/Daggerfall/arena2 -ModDiscovery
```

`-Suite mods` also selects the scenario. The original `m1` selection/inventories
are preserved. The explicit available classic source is required; omission is
incomplete/exit 2. It uses the existing source READ guards and before/after hashes.
The new native `inspect` operation requires rebuilding the existing DLL; no new
library/runtime or compiler pin is introduced. Import script errors now stop the
shared runner before attempting scenarios.

Fixed first-process inventories: **119 headless / 136 rendered**, plus **8**
fresh-launch assertions in a separate engine process using the same disposable
storage. Reports retain both terminal results and process exits. Restore verifies
saved selection, fresh editable configuration, persisted duplicate decisions,
discarded unsaved drafts/run omissions and a newly installed disabled ID.
No player storage or installed classic data is a writable fixture.

`mods-v1` generates `fixture.a` folder 1.0.0; `fixture.b` ZIP 1.0.0 with declared
dependency on A and data/executable capability metadata; and A-copy versions
1.0.0/1.1.0/1.2.0 for duplicate-set transitions. `fixture.fresh` is installed just
before the fresh process. Malformed, wrapped, escaping, normalized-collision,
symlink, linked-folder/hard-link, invalid-field, invalid-UTF-8/BOM/oversize and
Windows exclusively locked ZIP vectors are generated independently. Root-is-file,
missing-root, standard/portable/explicit fallback, damaged/unfinished stores and
failed stage/replacement tests use real CORE-selected disposable storage leases.

Rendered cases focus and scroll stock buttons, inject Enter press/release across
frames, and exercise rescan, profile create/rename/duplicate/enable/save, canceled
and confirmed deletion, duplicate skip and root Retry/run-empty recovery.
Text entry and dialog response signals are controlled. Root recovery presents
the stock view bound to a separately CORE-selected leased fixture root. PNGs
`mods-selection`, `mods-profile`, `mods-duplicate`, `mods-skip` and
`mods-root-recovery` are retained for visual inspection. This is scripted rendered
verification, not a human keyboard/folder-navigation playtest or ACL experiment.

Real classic DATA readers now pass through the delivered dependency planner to
the stock unavailable definition-publication gate; no controlled downstream
success provider is installed in this scenario. No sort preview or actual
main-menu publication/lock is asserted by this increment-1 scenario: planning
checks have their own increment-2 selection below, and publication remains gated.
SAVE compatibility, executable activation
and exported asset-reference semantics retain their later real-owner gates.
See the [package/profile contract](../scripts/mod/README.md).

## IMP-005 increment 2 — dependency planning

User accepted increment 1 and authorized increment 2 on 2026-11-20. Run these
commands sequentially; retain the existing Godot/native build pins:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario planning -Fixture planning-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario planning -Fixture planning-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ClassicSource C:/Games/Daggerfall/arena2 -DependencyPlanning
./main_project/tools/verify_startup_export.ps1 -Configuration release -ClassicSource C:/Games/Daggerfall/arena2 -DependencyPlanning
```

`-Suite planning` is also supported. Original M1/classic/mods selections and
fixed inventories remain registered. `-DependencyPlanning` and `-ModDiscovery`
are separate export selections; do not combine them. Explicit real source input
is required. Each invocation uses disposable CORE storage, process-held leases,
engine/project isolation and retained structured reports. Classic READ guards
and before/after hashes cover both first and fresh engine processes. Seed/clock/
input overrides remain unsupported/incomplete; this fixture uses fixed vectors.

Fixed inventories: **87 headless / 101 rendered**, plus **8** checks in an
independent fresh engine process on the same disposable storage. The fixture
generates A (`plan.a`) and C (`plan.c`) folders and B (`plan.b`) ZIP, rewrites
manifest declarations/versions and explicitly rescans. Profiles are created through
MOD requests. Covers provider-first chains, missing/disabled/incompatible required
providers, explicit enablement and newly exposed prerequisites, inclusive lower/
exclusive upper bounds, prereleases/build metadata/large decimal versions,
inactive optional relationships and warnings, presence-only constraints, stable
sort/dismissal/acceptance and stale/repeated tickets, required/self/multiple cycles,
optional cycle suppression, changed source-declaration bindings and revision-bound
contribution/hook admission. No package code or future domain schema is executed.

The first process leaves a saved cycle with an explicitly suppressed optional
edge, then makes unsaved selection/run-skip changes. The second process restores
saved enablement, discards run choices, revalidates the cycle and remains editable
in real dependency recovery. Neither process claims actual menu publication.

Rendered tests focus/scroll stock buttons, inject Enter press/release across
frames and retain `planning-preview.png`, `planning-cycle.png` and
`planning-suppressed.png` for visual inspection. Preview dismissal and acceptance,
explicit provider enablement, optional suppression and Validate and Continue use
the normal pre-menu UI. A valid real plan still stops at the unavailable DATA
publication provider while classic reader identity is retained. No controlled
downstream success is installed. Hook/contribution tests exercise admission
interfaces only; actual DATA/executable integrations remain with later owners.

## IMP-005 increment 3 — real definition publication

The user accepted increment 2 and authorized this increment on 2026-11-20.
From the repository root, run the independent commands sequentially:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario publication -Fixture publication-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario publication -Fixture publication-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ClassicSource C:/Games/Daggerfall/arena2 -DefinitionPublication
./main_project/tools/verify_startup_export.ps1 -Configuration release -ClassicSource C:/Games/Daggerfall/arena2 -DefinitionPublication
```

`-Suite publication` also selects it. Each export invocation selects one of
`-ModDiscovery`, `-DependencyPlanning`, `-DefinitionPublication`. No engine/native
pin, compiler or runtime changed. Existing scenario selections/inventories remain.
Required source/fixture/control unavailability remains incomplete, never skipped.

Fixed inventories: **111 headless / 117 rendered**, plus **8** fresh-process
assertions per mode. Fixtures register trusted `fixture.records` and add-only
`fixture.limited` schemas before classic preparation. A real required ARCH3D BSA
declaration participates in the composed classic manifest. These schemas are
bounded verification content, not IMP-007–010 production domains. Real CORE,
MOD discovery/planning, DATA definition publication and classic readers use the
normal startup/menu route; no successful DATA/menu result is replaced by a mock.
CHAR/WORLD preparation and CORE load-entry preparation are controlled only for
the named post-publication session-lifetime checks, not real SAVE compatibility.

Generated `pub.a` folder and `pub.b` ZIP declare real contribution paths, versions,
capabilities and dependency order. Adapter-declared shipped fixtures, mod add/
replace/patch files and active-root Overrides verify deterministic precedence,
same-basename and same-local-ID separation, GAD-01 origin retention, field winners,
list/nested/null rules, whole-contribution late rejection, explicit omission and
remaining reference validation. Missing/unreadable/invalid/ambiguous paths,
unsupported operations/executable capabilities, stale candidates/omissions,
clean repeated builds and suppressed integration DATA admission are covered.
All writable fixtures live in fresh leased disposable CORE storage, with isolated
engine/project copies and retained reports. Source READ guards/hashes cover
both engine processes; no player Mods/profile or classic data is changed.

Publication/menu/profile failure injections preserve committed profiles, pending
edits and unpublished DATA, and cannot lock the run. Reentrant mutation/preparation/
Continue reject during the reserved menu transaction. Separate CORE contexts
verify Save and Continue versus Continue for This Run. The actual menu publishes
the exact validated state, advances profile history only in that transaction and
locks configuration. Two controlled characters plus a controlled CORE load entry
retain plan/definition/reader identities through title return. Locked Setup does
not unlock. Fresh-process checks restore saved state, drop run-only enablement,
remain editable, and adopt a previously edited loose override only after restart.

Rendered stock buttons receive focused Enter press/release across frames. Retained
PNGs show `publication-rejection`, `publication-unsaved` and the actual
`publication-main-menu`; agent visual inspection checks readable paths, recovery
choices and title entry. This is scripted rendered verification, not a human
playtest or real character/save restore. No executable mod runs. Normal builds
without real domain adapters still report unavailable instead of successful empty
definitions. SAVE-017 and later schemas/executable providers remain open, and
bounded publication success does not mark all of M1 complete.

See the [publication contract](../scripts/data/DEFINITION_PUBLICATION.md).

## IMP-004 classic-source registration

Run sequentially from the repository root, with the real source supplied locally:

```powershell
pwsh -NoProfile -File ./main_project/tools/verify_headless.ps1 -Scenario classic -Fixture classic-v1 -ClassicSource C:/Games/Daggerfall
pwsh -NoProfile -File ./main_project/tools/verify_rendered.ps1 -Scenario classic -Fixture classic-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite classic` also selects this scenario. `m1` uses `m1-v1` for its four
separate inventories, including complete startup composition; run the deeper
`classic-v1` reader inventory explicitly.
There is no machine-specific source default. ARENA2 and its immediate parent are
accepted; the runner records the invocation and actual selected root separately.
A missing/unavailable real fixture produces incomplete/exit 2, never a skipped
pass. Seed/clock/input overrides remain unsupported/incomplete: this fixture uses
fixed filesystem/owner inputs and no game RNG or clock.

The fixed terminal inventory is **97 headless / 100 rendered** assertions. Reports
retain source-file hashes before/after, raw record ordinal and stored identity,
payload SHA-256/offset/length, supported directory types, counts as observations,
validation timing, source build hashes and production storage/process identity.
Counts, hashes and original payload values are evidence, not validation rules.
Windows parent-process READ handles sharing only READ deny source write opens
during the engine check. Required-source access succeeds under that restriction;
the production reader opens exclusively `FileAccess.READ`. A separate disposable
valid BSA is locked with `FileShare.None` to exercise an actual unreadable file.
Source guards and the unreadable lock are disposed in `finally`.

Fixtures are generated only inside the isolated run: numeric/named and duplicate
indexes; zero/changed populations; extra unrelated files; missing/empty/truncated/
unsupported sources; out-of-bounds extents; validation-to-initialization mutation;
repeated cleanup/retry; post-initialization disappearance/length changes. They
exercise unpublished access, differentiated failures, stale publication tickets,
undeclared enabled capabilities, canceled/invalid selections, initial and later
settings-write failure, and pending-until-restart reader retention. CORE's delivered
lifecycle checks two controlled character/menu transitions against real DATA
reader identity. CHAR/WORLD preparation remains explicitly controlled.

Rendered checks use the real setup FileDialog's `dir_selected` signal for invalid
and supported sources across frame boundaries, and capture combined mandatory
setup failures and valid-DATA/stock-package recovery. This is scripted UI and
agent visual inspection, not a human Windows folder-navigation playtest.
Stock IMP-005 rejection is asserted before an explicitly test-only package-success
provider is installed for settings/lifetime interface cases. No controlled result
counts as a real MOD/DATA M1 publication pass. See the
[manifest/access contract](../scripts/data/README.md) and
[execution evidence](../../design_docs/development/evidence/IMP-004-2026-11-19.md).

The export wrapper retains its existing startup smoke mode without `-ClassicSource`.
With that argument it runs the same complete classic scenario independently in
headless and rendered exported processes, checks terminal inventories/script
errors/source hashes, and retains results. Export/import now use a disposable
project copy as well as isolated game/engine roots. Windows native storage code
and build pins remain unchanged; process qualification is still separate.

## IMP-002 session and input gates

After building the existing native storage adapter, independently run from the
repository root:

```powershell
./main_project/tools/verify_session.ps1 -Mode headless
./main_project/tools/verify_session.ps1 -Mode rendered
```

These use the normal startup scene and explicitly selected controlled providers.
Each run creates fresh game and engine roots under `tests/.runs/session-*`, with
JSON assertion/build/input evidence and separate rendered PNGs. The runner fails
on a missing report or any failed assertion. It restores APPDATA/LOCALAPPDATA.
The suite covers busy/cancel/replacement/unsafe-cleanup, obsolete callbacks,
independent holds, modal/response identity, notification reentrancy, cadence
interruption and normal title/pause/settings/prompt/exit-recovery controls.

Rendered buttons receive deliberate Enter press/release through Godot input;
headless buttons emit their production pressed signal. Text drafts and simulation
deltas are controlled directly. This is not real character/restore/playback/input
provider qualification or physical IME/controller testing. IMP-003 adopts these
fixtures through the shared commands above.
The fixture's 0.1-second cadence and two-consumer work allowance are not defaults.
The final shutdown write-failure case intentionally retains its injection until
report publication/test exit; it does not claim a successful orderly save exit.
See [IMP-002 evidence](../../design_docs/development/evidence/IMP-002-2026-11-19.md).

## IMP-001 startup

These fixtures exercise the normal `startup.tscn` entry and its production owner
requests and are now adopted by the IMP-003 shared runner. Build the native
adapter first; see `../native/storage/README.md`.

From the repository root, on Windows with Godot 4.7.2:

```powershell
./main_project/tools/verify_startup.ps1 -Mode headless
./main_project/tools/verify_startup.ps1 -Mode rendered
./main_project/tools/verify_storage_processes.ps1
./main_project/tools/verify_startup_export.ps1 -Configuration debug
./main_project/tools/verify_startup_export.ps1 -Configuration release
```

`-Godot` overrides the executable location. Export verification accepts
`-Templates` for an installed 4.7.2 template directory. Commands import the project
as needed, preserve the invoking shell's environment, allocate fresh roots under
`tests/.runs/`, redirect engine per-user state there, retain JSON/console evidence,
and return failure when the result is absent or failed. Do not run import/export
commands concurrently against one project cache. Outputs and exports are ignored.

The main scene accepts `-- --startup-fixture=<absolute JSON file>`. Its `sandbox`
must be a child of `res://tests/.runs/` (the executable's `tests/.runs/` in exports).
Fixtures use separate `executable/` and `user/` directories. The ordinary player
directory is never used. Process fixtures terminate only their own child handles.
In regular editor runs, storage defaults to the separate provisional
`Daggerfall GD Development` per-user directory. `--use-player-storage` is the
explicit development opt-in to player storage, still requiring the same lease.

`controlled_startup_provider.gd` returns bounded success/failure results for
classic source, package publication and menu creation. It is not a classic-data
validator or package implementation. The default production boundary now supplies
real IMP-004 DATA validation/readers; IMP-005 publication remains unavailable and
cannot reach menu readiness without its real provider. These retained controlled
startup fixtures do not read classic assets; the separate classic scenario does.

Rendered checks save recovery PNGs and drive mouse events through Retry, explicit
fallback, Settings/Setup, staged editing, Apply and Cancel. Inspect PNGs for layout;
passing owner assertions alone do not establish visual quality. Required directory
I/O failure uses a file at the directory path, avoiding ACL changes on any player
profile. Additional I/O seams inject named failures and process interruption at
specific publication boundaries. Logger cap fixtures use a reduced byte budget
through the same production algorithm and separately assert the 200 MiB constant.

INI uses Godot's UTF-8 ConfigFile dialect, with quoted strings, booleans and integer
format version 1. Unknown defined entries are retained but never applied; comments
and whitespace need not be retained. As in ConfigFile, `null` denotes an omitted
entry. There is no prior format to migrate yet: unsupported integer versions
require explicit preservation/reset. Malformed/missing version metadata follows
damaged-input recovery. Owner declarations in this slice support live, next-launch
and restart timing; future session/location/display consumers require their own
contracts and integration rather than silently acquiring guessed behavior.

The synthetic corrupt INIs intentionally produce parser diagnostics in the engine
console. The game logger redacts their input contents. The sandbox may also report
an unavailable Windows root-certificate store before game startup; this task does
not use networking. Neither diagnostic is counted as a failed fixture assertion.

Still required at M1: run the same startup routes with real IMP-004 DATA and
IMP-005 MOD/DATA results. IMP-003 adoption is delivered. Later owners must
exercise actual SAVE/MOD writable consumers, session lifetimes, preference
application/rollback and display confirmation. No real-provider milestone gate is
closed by these controlled fixtures.

## IMP-006 increment 1 — numeric sources

```powershell
./main_project/tools/verify_headless.ps1 -Scenario randomness -Fixture randomness-v1
```

`-Suite randomness` selects the same scenario. `IMP-006-numeric-v1` has a fixed
108-assertion terminal inventory, identical in headless/rendered mode; no UI or
frame behavior is added. Pure numeric vectors require no separate rendered UI.
The source interface and exact fixed material/seed inputs are documented in
`../scripts/rule/README.md`; additional unsigned/material vectors are pinned in
`randomness_vectors.json`. Structured arrays/dictionaries use recursive value comparison, retaining numeric
equality for 9 and 9.0 and preserving the expected/actual evidence.
Build manifests now also hash JSON vectors and license text inputs.

The fixture uses explicit material (zero, bytes 00..1f and all ff), PCG 42/54 and
unsigned seed endpoints, classic seeds 0/1/4294967295, controlled rejection raw
0/95/96/199, and exhaustive percentile boundary checks. No clock or input is used.
Scalar `-Seed`, `-Clock` and `-InputSequence` overrides remain incomplete rather
than replacing these fixed multi-seed vectors. OS entropy is checked for successful
32-byte delivery, never for uniqueness; missing/short material follows the same
explicit failure validator with no fallback. No player/session source is touched.
Classic RNG is separate from scenario `classic`, which still verifies DATA readers.
Session/load retention and formula hooks remain unavailable until increments 2/3.

Windows numeric exports use the existing wrapper with an explicit owner selection:

```powershell
./main_project/tools/verify_startup_export.ps1 -Configuration debug -Randomness
./main_project/tools/verify_startup_export.ps1 -Configuration release -Randomness
```

Each independently exports the copied project and runs the fixed 108 assertions
in headless and rendered executables, preserving export/storage/native pins.
The export includes both attribution licenses and pinned JSON numeric vectors.

## IMP-006 increment 2 — session isolation and retained outcomes

```powershell
./main_project/tools/verify_headless.ps1 -Scenario randomness-session -Fixture randomness-session-v1
./main_project/tools/verify_rendered.ps1 -Scenario randomness-session -Fixture randomness-session-v1
./main_project/tools/verify_startup_export.ps1 -Configuration debug -RandomnessSession
./main_project/tools/verify_startup_export.ps1 -Configuration release -RandomnessSession
```

`-Suite randomness-session` is equivalent. Fixed inventories are 115 headless /
116 rendered plus **15** assertions in a second engine process, using the same
disposable leased storage. Missing/truncated second-process results cannot pass.
No real classic source is required. The original `classic` scenario remains DATA
reader verification; `randomness` retains its accepted 108 numeric assertions.

Owner fixtures are `IMP-006-session-v1`, `IMP-006-session-restore-v1` and controlled
`retained-owner-v1`. New/load requests use actual CORE lifecycle/ticket/readiness
interfaces and accepted production RNGs. Explicit material is 32 zero bytes or
32 ff bytes, including deliberate repeated identical load material. Interleaving
27 combat raw requests with six raw requests each for progression/loot/quest
matches pinned purpose vectors. The queued entropy seam also forces missing
material and reentrant cancellation without touching a surviving source.

The stock New Game/Pause/Settings/Apply/Resume/Return to Title paths use CORE's
normal OS entropy acquisition. Reports retain both stock initialization materials,
exact operation/session contexts, every draw count and expected/actual check.
Rendered mode uses deliberate Enter press/release across real frames and retains
`rng-session.png`. Inspection, local preview sources, ordinary preference changes,
pause frames and controlled scene-object replacement leave live state intact.
Owners still authorize draws and obey simulation/approved UI activity eligibility.

A controlled owner snapshots assigned text, pending results and separate applied/
acknowledged flags into `retained-owner.json`, exclusively inside the disposable
fixture root. The second process restores those facts through a controlled mode
provider and real CORE successful-load handoff. This is fixture transport, **not**
a production save format, real CHAR/WORLD restore or SAVE-017 compatibility.
Actual native restore remains an unavailable required scenario when selected.

Scalar seed/clock/input overrides remain explicitly incomplete for this fixed
multi-material suite. It uses no game clock. The established M1 session fixtures
now exercise default CORE entropy initialization but consume no gameplay draws;
deterministic numeric/session assertions use the dedicated fixed-material suites.
The shared `assertion_values.ps1` handles empty JSON objects as well as nested
arrays and numeric equality, and is reused by shared/export runners. Existing
pass/fail/incomplete qualification and inventories remain unchanged.

## IMP-006 increment 3 — formula selection and invocation

```powershell
./main_project/tools/verify_headless.ps1 -Scenario formula -Fixture formula-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario formula -Fixture formula-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_headless.ps1 -Scenario formula-fault -Fixture formula-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario formula-fault -Fixture formula-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/qualify_formula_errors.ps1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -Formula -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -Formula -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -FormulaFault -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -FormulaFault -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite formula` / `-Suite formula-fault` select the same scenarios. Owner fixtures
are `IMP-006-formula-v1` (**82 headless / 84 rendered**) and
`IMP-006-formula-fault-v1` (**18** in each mode/build). The original inventories
and qualification pass/fail/missing scenarios remain unchanged. Source guards and
before/after hashes retain read-only classic data access. No executable package
code is activated: selected MOD IDs/order/version/integration eligibility and DATA
publication are real, while the hook, methods and session consumers are controlled.

[FORMULA_DISPATCH.md](../scripts/rule/FORMULA_DISPATCH.md) declares exact hook bounds,
known outputs, metadata checks, whole-provider omission, actual menu locking,
captured owner-operation binding, runtime recovery and engine limitations.
Pure hooks consume no gameplay RNG; CORE fixture sessions explicitly use 32 zero
material bytes. Hook input 7 gives built-in 14 and replacement B 207; replacement
A's declared calculation is 107 and selection after explicit B omission is checked.
Invalid input 1001 is rejected before invocation. An explicit returned 1000001
produces `invalid_result` without engine errors; an execution error returning a
valid-looking 0 produces `callback_error` and applies no value. Scalar seed/clock/
input overrides remain incomplete for these fixed multi-case fixtures.

There is no GDScript try/catch mechanism here. A scoped Logger checks actual engine
errors around one invocation and never suppresses console diagnostics. Some VM
access checks compile out of release templates. The fault fixture therefore uses
an always-observable native JSON parse failure; editor/debug additionally abort
on access to the failed result. The original Dictionary-only release test remained
incomplete and is not proof of release VM error detection. Silent within-domain
semantic mistakes cannot be detected by this mechanism and are not claimed covered.

The fault gate verifies the exact parser diagnostic/source/line in every build,
and its paired script abort in debug builds. All other script errors, import
errors, unmatched/missing/additional diagnostics, crashes and truncated inventories
remain incomplete. `formula-extra-error-v1`, selected only with `formula-fault`,
adds an error outside invocation and must return incomplete/exit 2 even though the
owner assertions finish. The qualification command launches both modes with
normal/extra-error fixtures and checks actual exits and error/report inventories.
For the release native-only path, the deliberate negative export selection is:

```powershell
./main_project/tools/verify_startup_export.ps1 -Configuration release -FormulaFault -FormulaExtraError -ClassicSource C:/Games/Daggerfall/arena2
```

It is expected **incomplete/exit 2**, never a passing export. Its nested owner
result still has 18 successful assertions; the extra unscoped native error is why
it cannot qualify. Final evidence records a direct PowerShell child exit and
observed diagnostic counts. No generic allow-errors flag exists.

Rendered setup drives the real omission button with focus, scrolling and Enter
press/release and retains `formula-recovery.png` and `formula-menu.png`. Formula
lock/selection survives actual CORE controlled return, new character and load;
these are not native CHAR/WORLD/SAVE restore or executable-mod acceptance.

## IMP-007 increment 1 — catalog lookup and CSV patches

From the repository root, invoke sequentially with Godot 4.7.2 and the existing
built Windows storage adapter:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario text -Fixture text-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario text -Fixture text-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -TextCatalog -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -TextCatalog -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite text` is equivalent. `IMP-007-catalog-v1` freezes `text-catalog-v1`,
`text-csv-v1`, `text-token-v1`, with **121 headless / 127 rendered** assertions.
Explicit available classic source is required for actual production startup/menu
integration; no TEXT.RSC bytes are read in this increment. Unsupported seed/clock/
input overrides, missing input/results, script errors and unfinished inventories
remain incomplete. Existing diagnostic qualification is unchanged.

The fixture uses leased disposable roots and real MOD discovery/order, CSV DATA
candidates, source omission/rebuild and CORE actual menu entry. It tests English,
synthetic exact `zz-Test`, non-English base retention, reordered/missing/blank/
malformed references, optional/essential fallback, complete UTF-8/CSV parsing,
whole-file rejection, source/row provenance, two ordered packages and final loose
override, read projection copies and run locks. Live CORE/RULE sources use 32 zero
material bytes and a controlled owner with one retained quest result: lookup
leaves its nonzero counts and unapplied facts unchanged. This is not real QUEST,
CHAR, reward delivery, SAVE or macro integration.

Rendered output captures asset-independent recovery, scrolled Quit, and the actual
committed menu. Inspect those images in addition to assertions. Export runs test
the bundled raw CSV through PCK FileAccess and the matching terminal inventories.
Font roles, Unicode shaping, pending-choice locale switching, TEXT.RSC decoding and
authoring codec/import/mod preferences retain later increment gates. Synthetic
catalog presence does not advertise a supported language.

See [the concrete contract](../scripts/data/TEXT_CATALOGS.md) and
[execution evidence](../../design_docs/development/evidence/IMP-007-increment-1-2026-11-20.md).

## IMP-007 increment 2 — structured classic text

Invoke independently and sequentially from the repository root:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario structured-text -Fixture structured-text-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario structured-text -Fixture structured-text-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -StructuredText -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -StructuredText -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite structured-text` is equivalent. `IMP-007-structured-v1` freezes reader
`text-rsc-v1` and binary profile `classic-controls-v1`, retaining `text-token-v1`.
Fixed terminal inventories: **284 headless / 294 rendered**. They include all
121/127 original catalog assertions through the actual five-source production
composition. The original `text` / `text-v1` scenario and `-TextCatalog` exports
retain exactly **121/127**, with their original four-source scope.

Explicit available classic input is required. Only this enabled text scenario
adds TEXT.RSC to the wrapper's Windows READ-only sharing guards and before/after
hashes. Missing input, seed/clock/input overrides, missing/truncated reports,
unexpected engine/script diagnostics and unsupported explicit controls do not
count as passing records. Existing narrow formula-error qualification is unchanged.

Checks cover real records 25/11/1200/1201, explicit key mappings and required
control signatures, source byte/token positions, meaningful spaces/literal escapes,
line/page/input/font/position/layout controls, exact binary structural codec bytes,
empty authored variants, malformed/unsupported records and directory extents,
source loss before initialization and after publication, cleanup/retry/interruption,
stale tickets, active-source retention and restart-only replacement. Separate
controlled gameplay owners use real CORE/RULE handles: text inspection/refresh and
isolated literal sample expansion consume zero draws or mutations. MOD dependency
order, CSV omission/rebuild and actual CORE menu locking remain real integrations.

Rendered fixtures retain recovery, scrolled Quit, committed menu and
`structured-sample.png`. Inspect saved PNGs. The sample is a fixture inspector
showing a one-pass explicit literal `%gii` substitution and an input-position
marker. It neither submits an answer nor implements a general gameplay renderer.
Fonts/live switching, production macro expansion (IMP-030), editable translation
codec/import (increment 4/IMP-056), book edition anchors and real gameplay/SAVE
providers retain their named gates. See [the concrete contract](../scripts/data/STRUCTURED_TEXT.md)
and [execution evidence](../../design_docs/development/evidence/IMP-007-increment-2-2026-11-20.md).

## IMP-007 increment 3 — fonts and live language switching

Run independently and sequentially from the repository root:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario locale-fonts -Fixture locale-fonts-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario locale-fonts -Fixture locale-fonts-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -LocaleFonts -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -LocaleFonts -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite locale-fonts` is equivalent. Fixed primary inventories are **419 headless /
441 rendered**, fixture `IMP-007-locale-fonts-v1`; each mode/build also launches a
fresh process with **10** `IMP-007-locale-fonts-relaunch-v1` assertions. Schemas:
`locale-fonts-v1`, `text-presentation-v1`, `text-layout-v1`. All accepted 284/294
structured checks are included; original `text` 121/127 and `structured-text`
284/294 scenarios and their export selections remain independent and unchanged.

The suite uses the real CORE settings ConfigFile clone/value/apply/persistence
interfaces, MOD plans, definition candidates/menu commitment, font compilation,
window gates, prompt and LineEdit. A separately leased controller verifies cycle
rejection, whole-file explicit omission/rebuild, real profile commitment and
nondefault locale persistence. A genuinely new process reloads that root, adopts
the repaired pack at restart and restores matching catalogs/fonts/effective locale.
The live prompt checks fixed zero seed material, retained nonzero RNG counts and
controlled gameplay facts; it does not qualify real QUEST/CHAR/WORLD/SAVE owners.

Inspect retained `text-independent-recovery.png`, `text-independent-quit.png`,
`locale-pending-choice.png`, `locale-shaping.png` and `locale-book-reflow.png`.
Rendered assertions separately verify focus, matching font/size and real Label
line counts against TextParagraph metrics, wrapping without clipping, combining
clusters, Hebrew visual order and Arabic contextual ligatures. The exact strings,
font hashes, shaped glyph arrays and actual metrics are in `result.json` and
[the contract](../scripts/data/LOCALE_FONTS.md). No second supported language,
production books/bookmarks or Windows IME qualification is claimed.

The harness now rejects unrelated native `ERROR:` diagnostics as well as script
errors. Only the existing exact Windows certificate-store environmental diagnostic
and the narrowly qualified formula parser error are permitted. The existing
startup corruption fixture separately qualifies exactly three damaged-active and
one damaged-backup parse diagnostics by path, wording and parser source/line; no
other ConfigFile errors are permitted. Formula source,
line, count and script checks remain in place. Missing inputs/reports, crashes,
unfinished inventories, unexpected errors and unsupported seed/clock/input overrides
remain incomplete. Original classic sources are guarded READ-only and hashed before
and after each run, including TEXT.RSC for this explicitly composed scenario.

See [increment-3 evidence](../../design_docs/development/evidence/IMP-007-increment-3-2026-11-20.md).

## IMP-007 increment 4 — translation codec and mod preferences

Invoke independently and sequentially from the repository root:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario translation-preferences -Fixture translation-preferences-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_rendered.ps1 -Scenario translation-preferences -Fixture translation-preferences-v1 -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration debug -TranslationPreferences -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -TranslationPreferences -ClassicSource C:/Games/Daggerfall/arena2
```

`-Suite translation-preferences` is equivalent. Fixed complete primary inventories
are **149 headless / 164 rendered**, fixture `IMP-007-translation-preferences-v1`.
Each mode/build also starts a genuinely fresh process with **10** assertions,
`IMP-007-translation-preferences-relaunch-v1`. Versioned contracts are
[text-author-v1 / translation-import-v1](../scripts/data/TRANSLATION_AUTHORING.md)
and [mod-preferences-v1](../scripts/mod/PREFERENCES.md). The existing text 121/127,
structured-text 284/294, locale-fonts 419/441 plus 10 fresh-process inventories and
`-TextCatalog`, `-StructuredText`, `-LocaleFonts` Windows selections remain separate.

The fixture uses disposable leased application roots, guarded read-only explicit
classic input, real MOD discovery/profile selection, DATA/menu publication, CORE
ConfigFile validation/application/publication and actual window/font/layout UI.
Source record 25 round-trips through binary/authoring codecs without losing bytes;
Unicode/whitespace/escaping/operands/variant identities/editorial wrapping and
explicit multiline sample values have separate structural assertions. No percent,
brace or inserted markup is recursively expanded. Unsupported renderer controls
reject; essential literal controls retain complete independent recovery labels.

Import checks exercise actual preview/selection/commit/reopen, no-write unchanged
reimport, source reorder, selected/unselected replacements, retained changed source
and placeholders/structure, orphan work, ambiguous mapping/rename, invalid selected
operations, obsolete previews, pointer publication failure/retry and fresh-process
recovery that ignores flushed but unpublished generations and `.staged` pointers.
Fault injection is controlled at the native publication boundary; it is not a claim
to have simulated arbitrary hardware/power failures. One generation pointer governs
the complete CSV/mapping/review operation; no partial selected success is reported.

Preferences cover two real profiles sharing a mod store, independently leased root
separation, two-mod reset isolation, partial presets, confirmation/cancel/reset,
whole-group constraints, rejecting consumers, live success with failed save/retry,
restart-dominant mixed groups, real CORE next-session readiness with a controlled
provider, controlled next-location scope/generation, repeated/stale callbacks,
consumer recreation, unknown compatible data, incompatible version preservation,
controlled load, real fresh-process persistence and retained unapplied owner facts.
Controlled CORE/RULE sources use 32 zero bytes and one retained gameplay result;
authoring leaves RNG counts and that owner's facts unchanged.

Rendered fixtures open the normal production editors, apply the real locale setting
with a staged LineEdit and pending reset confirmation, preserve caret/focus/draft,
exercise export/preview/select/durable commit/pure sample, and capture actual fonts
and wrapped labels. Inspect `translation-preferences-editor.png`,
`translation-preferences-reset.png`, and `translation-import-preview.png` in each
rendered run and Windows build. Frames settle before readback/scroll capture.

English remains the only offered locale; `zz-Test` is synthetic verification content.
The location authority, mod consumers and gameplay/load owners are controlled;
real QUEST/CHAR/WORLD/SAVE/executable mods, real location integration, full IMP-056
authoring, IMP-030 production macros, production books/IME/languages and M1 acceptance
remain separate gates. Source access, original diagnostic qualification, unsupported
overrides, missing/truncated results, crashes and unrelated engine errors retain
existing pass/fail/incomplete behavior.
## IMP-008 increment 2 — media replacement scenario

`-Suite replacements -Fixture replacements-v1 -ClassicSource <explicit ARENA2>`
selects the independent scenario in either `verify_headless.ps1` or
`verify_rendered.ps1`. `verify_startup_export.ps1 -MediaReplacements` selects the
same scenario in a Windows debug/release PCK export; pass the explicit classic
source. One export scenario per invocation is enforced. The selected shipped
transport is raw JSON/`.bytes` under `res://content/media/verification/`, explicitly
included in the PCK. Actual folder/ZIP replacement payloads use direct PNG/WAV
files through MOD reads; loose media is retained under `Overrides/media/`.

`replacement_inventory.json` freezes **168 headless / 173 rendered** primary IDs
and **10 fresh-process** IDs. `qualify_replacement_inventory.ps1` verifies 15
complete/missing/duplicate/unknown/wrong-fixture vectors across all three lists.
The wrappers additionally reject missing reports/inputs, mismatched counts,
crashes, unmatched engine/script errors and unavailable renderers. Existing media
119/136, text 121/127, structured text 284/294, locale/fonts 419/441 + 10 reload,
and translation/preferences 149/164 + 10 reload remain independent selections.

Production requests cover known PNG palette/alpha/corners; PCM unsigned8/signed16,
mono/stereo, exact channel/sample values and 22050/44100/48000 Hz; GLB source and
engine geometry, transforms, material dependencies and nested mutation; Vorbis
codec/rate/granule/duration, actual engine mix amplitude/end and independent audio
instances; folder/ZIP/shipped/loose precedence, canonical aliases, direct-provider
isolation, invalid earlier/selected contributions, late reads, duplicate exports,
unsupported/wrong/truncated profiles, current/stale omission and required references.
Order/profile changes rebuild winner/cache/diagnostics; retained resources survive
rejection. Actual CORE menu persistence failure/interruption/retry and locks plus
fresh-process saved-profile and loose-byte adoption run in isolated leased roots.

Inspect `replacement-model.png`, `replacement-preview.png`,
`content-diagnostics.png` and `replacement-recovery.png` in each rendered run/build.
The diagnostics button is exercised with actual setup input. The visual camera is
inspection-only, never a WORLD/MOVE conversion. The dummy headless renderer does
not qualify node presentation; headless audio finite end uses explicit real
AudioStreamPlayback mixing rather than assuming dummy audio-driver progress.
Record an actual human listening observation for the half-second Vorbis tone;
the user confirmed a clean brief tone in the increment-2 execution chat.

See [the concrete supported/rejected resource contract](../scripts/data/MEDIA_REPLACEMENTS.md)
and [execution evidence](../../design_docs/development/evidence/IMP-008-increment-2-2026-11-20.md).
MIDI/SF2/general WebM/MP4 explicitly report backend-unavailable here. Real room,
spatial audio, music/cinematic, WORLD/SAVE/native and M1 integrations stay open.

### IMP-010 increment 2: layout records

Run independent selections with the explicit classic installation:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario layout-inputs -Fixture layout-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_rendered.ps1 -Scenario layout-inputs -Fixture layout-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_startup_export.ps1 -Configuration debug -LayoutInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -LayoutInputs -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/qualify_layout_inventory.ps1
```

`layout_inventory.json` freezes 369 headless / 372 rendered / 15 fresh-process
reload IDs. Source guards and before/after hashes cover every declared external
dependency for each child. Independent observations pin real exterior/interior
RMB, dungeon RDB, MAPS placements and all 83 TEXTURE.210 frames. Inspect the
rendered layout inspector and two grayscale source-frame previews; these are
structural diagnostics, with no LOC assembly, physics or animation timing claim.
Folder, ZIP, loose and shipped publication, rejection/retry, CORE commitment,
locking and restart use the actual production owners. Controlled occurrence and
resource-failure probes certify interfaces only. The optional offline
`layout_corpus.gd`, `layout_probe.gd` and profile authoring tool require an explicit
source/output; they are not startup scans. See
[the layout contract](../scripts/data/LAYOUT_INPUTS.md) and
[execution evidence](../../design_docs/development/evidence/IMP-010-increment-2-2026-11-22.md).

### IMP-008 increment 3: native media

Build the pinned native dependencies with `tools/fetch_media_dependencies.ps1`
and `tools/build_media.ps1` before clean-checkout import/export. Run independently:

```powershell
./main_project/tools/verify_headless.ps1 -Scenario native -Fixture native-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
./main_project/tools/verify_rendered.ps1 -Scenario native -Fixture native-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
./main_project/tools/verify_startup_export.ps1 -Configuration debug -NativeMedia -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -NativeMedia -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/qualify_native_inventory.ps1
```

`native_inventory.json` freezes 344 headless / 374 rendered / 11 reload IDs.
The ten supported clips use project-authored colors, bitmap timestamps and PCM
click formulas. The 1280×720 anamorphic clip verifies SAR 3:4 and AAC 44100 Hz;
the full-range clip verifies BT.709 range conversion. Two valid unsupported files
remain negative fixtures. `tools/create_native_fixtures.gd` regenerates source
formulas, encoded assets, hashes and shipped export/target declarations; the
pinned FFmpeg CLI is authoring-only. Decoding tests compare against independent
events, sample positions, colors, timestamps and click formulas.

Run `-Scenario native-libraries -Fixture native-libraries-v1` and
`-Scenario native-banks -Fixture native-banks-v1` separately in both wrappers,
with the same explicit classic source. Their frozen fault inventories contain
48 DLL/ABI/manifest checks and 16 physical default-bank checks. The native export
selection also exercises the six DLL faults and two physical PCK-bank faults in
fresh copies of each actual debug/release layout in headless and rendered modes.
The PCK fixture verifies the original bank SHA-256 before renaming its directory
entry or corrupting its payload and updating the container checksum. The original
qualified export is unchanged; only the disposable copies are mutated.

Captures and decoded listening WAVs live in the disposable scenario root. Inspect
the timestamp, color regions and fitted aspect, and listen to `stock-d1-default.wav`.
Reports retain actual capabilities/build hashes, Windows process memory, native
queue bytes/decode time, engine underruns, source guards and before/after hashes.
Unavailable outputs/renderers, missing/duplicate/unknown IDs, worker/mixer leaks
and unexpected script/native diagnostics fail qualification. The earlier
replacement inventory remains unchanged and explicitly tests an unavailable
native provider in its former unsupported-backend assertions.

### Maintained complete M1 composition

`m1 / m1-v1` now includes `m1-composition` alongside the separate qualification,
startup and session inventories. Supply an explicit installation; absence leaves
the combined required scenario incomplete. The standalone selection is:

```powershell
./main_project/tools/verify_headless.ps1 -Suite m1-composition -Fixture m1-composition-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_rendered.ps1 -Suite m1-composition -Fixture m1-composition-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 600
./main_project/tools/verify_startup_export.ps1 -Configuration debug -M1Composition -ClassicSource C:/Games/Daggerfall/arena2
./main_project/tools/verify_startup_export.ps1 -Configuration release -M1Composition -ClassicSource C:/Games/Daggerfall/arena2
```

The combined fixture retains every ordinary startup adapter registration without
adapter/source-contribution overrides. Disposable launch roots and controlled
setup routing remain test inputs. It covers clean/cancel/invalid/unreadable source
recovery, complete candidate validation, pre-publication invisibility, publication
rejection/retry, detached public views, retained menu result and run locking. Its
stock cinematic skip button checks applied/accepted/disk state, rejection and
unsaved messages, reverse application and fresh-process remembered automatic
startup. Automatic startup must prepare only once. The fixed named inventory
(`m1_composition_inventory.json`) is checked in editor and exported runs; a missing
assertion, relaunch or renderer cannot pass. Phase/query/memory measurements are
diagnostics, not new timing assertions. Existing adapter-specific inventories
and native sync tolerances are unchanged.

`./main_project/tools/qualify_m1_composition_inventory.ps1` qualifies all four
mode inventories under both accepted fixture IDs against complete, missing,
duplicate, unknown and wrong-fixture terminal IDs (40 vectors).


## IMP-011 binding configuration

Run independently:

```powershell
./main_project/tools/verify_headless.ps1 -Suite binding-config -Fixture binding-config-v1
./main_project/tools/verify_rendered.ps1 -Suite binding-config -Fixture binding-config-v1
```

The 72 headless / 73 rendered main assertions exercise actual stock editor handlers,
production settings/input owners and injected engine events. Each selection also
launches a fresh process for eight reload assertions. Both inventories require
all unique named checks in binding_config_inventory.json. Unknown fixtures remain
unavailable. Physical controller and IME qualification are deferred, never counted
as passing. The independent action-input/session/startup/M1 composition selections
remain regression gates. Human review preparation uses prepare_binding_review.ps1
with a passing binding-config run; the protected package has its own checklist
and expiry. Smoke entry/shutdown does not establish human acceptance.
## IMP-061 increment-2 context qualification

Use independent commands (each includes a fresh-process child):

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite dungeon-context -Fixture dungeon-context-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_rendered.ps1 -Suite dungeon-context -Fixture dungeon-context-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_startup_export.ps1 -Configuration debug -DungeonContext -ClassicSource C:/Games/Daggerfall/arena2
& ./main_project/tools/verify_startup_export.ps1 -Configuration release -DungeonContext -ClassicSource C:/Games/Daggerfall/arena2
```

`dungeon_context_inventory.json` freezes complete unique scenario IDs before
qualification, separately for headless/rendered and reconstruction. The original
assembly inventory and source fixture remain unchanged. The independent GDScript
observer takes read-only source root and a NEW absolute output path:

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe' --headless --path main_project --script res://tests/observe_dungeon_context.gd -- C:/Games/Daggerfall/arena2 C:/absolute/new-observation.json
```

The observer imports no production decoder and records raw UV/texture/marker
observations plus independently transformed geometry and wet floor probes.
Source water/castle/treasury cases are isolated supported real blocks; they do
not qualify full original dungeon layouts. PNG/bridge/volume fixtures are project
authored. The selected-image failure proxy is a controlled read-failure seam,
not real media withdrawal. CORE lifecycle seams and fresh-process reconstruction
are not real MOVE contact, breath, action/QUEST state or native SAVE. See
[supported context contract](../scripts/loc/DUNGEON_CONTEXT.md) and increment-2
execution evidence for exact passing commands, rendered review and open gates.
Supplementary policy checks (10 complete unique IDs) use the actual shipped
context declaration and pure production resolver/environment interfaces. They
cover changed configuration, destination identity/climate, explicit missing
selection/configuration failures, reconstructability and rejection of fallback
from an unproved higher-priority water volume. They do not qualify a session:

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe' --headless --path main_project --script res://tests/dungeon_context_policy.gd -- C:/absolute/new-policy-report.json
```

The supplementary AV raster boundary uses real rendering with controlled authored
pixels, original64x64 logical UV dimensions and an adjacent differently sized
atlas region. Eight unique checks require real GPU update/isolation, opaque/cutout/blended pixel counts
and captures. This supplements the real DATA-image/LOC tests; it does not claim a
DATA session or gameplay integration:

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe' --path main_project --script res://tests/dungeon_surface_render.gd -- C:/absolute/new-raster-report.json
```


## Dungeon arrival markers — IMP-061 increment 3

The normal ten-adapter composition runs complete strict independent marker/context/
assembly inventories, real DATA/MOD/loose publication, CORE lifetime checks and
controlled access/MOVE handoffs. Full actor placement, exterior traversal, native
SAVE and original-executable opening/facing are not claimed.

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite dungeon-markers -Fixture dungeon-markers-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_rendered.ps1 -Suite dungeon-markers -Fixture dungeon-markers-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_startup_export.ps1 -Configuration debug -DungeonMarkers -ClassicSource C:/Games/Daggerfall/arena2
& ./main_project/tools/verify_startup_export.ps1 -Configuration release -DungeonMarkers -ClassicSource C:/Games/Daggerfall/arena2
```

`dungeon_marker_inventory.json` pins all unique primary and fresh-process IDs,
source inventories, annotations, opening model bounds and floor witnesses. The
rendered source-opening inspection preserves all five original placements and
labels its cave marker/facing. Empty source-inspection connections do not qualify
full story traversal; the original unqualified story layout still fails closed.

Independent read-only observations use `tools/observe_dungeon_markers.py` with an
explicit source root and NEW absolute output: default mode inventories all source
editor markers in the two pinned locations; `--unknown-actions` inventories the
entire original RDB corpus; `--opening-floor` supplies the cave triangle witness.
`tests/classic_unknown_action_audit.gd` checks the production decoder against the
independent full corpus and all unknown-byte values (473 unique checks after all
187 RDBs qualify; the earlier 478 included nine rejection checks). The
supplementary nine-check `dungeon_marker_source_audit.gd` verifies the now-supported
central block and retained metadata, not real entry readiness. Both audit scripts
take an explicit source root and NEW absolute JSON report path after `--`.

See [marker owner contract](../scripts/loc/DUNGEON_MARKERS.md) for schemas,
source guards, ordered general candidates and remaining real-provider gates.

`tools/observe_dungeon_action_axes.py` independently inventories all 187 RDB
record counts and all 11 exceptional motion-axis records. It takes an absolute
classic source root and NEW absolute JSON output. `tests/classic_action_axes_audit.gd`
takes the same arguments after `--` and checks all source hashes/counts, complete
stable IDs, original action parameters/model tags, retained known links and pending
DFU interpretation and missing required-link rejection (808 unique checks). The normal marker suites additionally
exercise DATA decoding for all nine formerly rejected blocks and real LOC geometry
preparation for N0000007; this does not qualify action execution or story traversal.
# IMP-014 increment 1

Independent DEV-014 selections are `-Suite calendar-clock -Fixture
calendar-clock-v1 -ClassicSource C:/Games/Daggerfall/arena2` in
`verify_headless.ps1` and `verify_rendered.ps1`. `calendar_inventory.json` freezes
complete unique headless/rendered identities; missing/duplicate checks fail.
`verify_startup_export.ps1 -CalendarClock` selects the same owner checks in
Windows debug/release PCKs. Inputs use explicit zero-filled 32-byte session seed
material and integer elapsed nanoseconds, not wall-clock catch-up.

The complete stock adapter composition qualifies the primary calendar path;
additional isolated real DATA/MOD applications qualify corrections, precedence,
locking and compatible/incompatible restore. Only entry and activity authorization
are controlled. No real due-work owner may be enabled without scheduler support.
The ground regression also accepts the fixed `-InputSequence calendar-rate-3`
selection and retains all previous movement checks plus native-calendar separation
assertions. Its MOVE/CHAR proof provider remains controlled and independent.

`review_calendar.ps1` rebuilds the rendered selection, then opens the controlled
review overlay. `-SmokeTest` checks those handlers and captures an image without
claiming human success. See the [numbered review](../../design_docs/development/evidence/IMP-014-INCREMENT-1-REVIEW-2026-11-25.md)
and [TIME contract](../scripts/time/README.md) for precision and open joint gates.

# IMP-014 increment 2 scheduler selection

`calendar-clock-v1` preserves the accepted calendar inventory and requires the
additive versioned `scheduler_inventory.json` through `calendar_fixture.ps1`.
`scheduler_cases.gd` uses controlled owner Objects and real stock CORE/DATA/TIME,
including actual rendered continuation before physical handoff. Independent
headless/rendered runners retain their existing `-Suite calendar-clock -Fixture
calendar-clock-v1 -ClassicSource C:/Games/Daggerfall/arena2` selection. Windows
debug/release exports use `-CalendarClock` and the complete combined inventory.
`review_scheduler.ps1` rebuilds the review; `-SmokeTest` never asserts human pass.
See [the owner contract](../scripts/time/SCHEDULER.md) for counted work, scope,
precision and deliberately unqualified real-owner/SAVE/physical integrations.

# IMP-017 persistence participant selection

`item-persistence` / `item-persistence-v1` is independently callable through
`verify_headless.ps1` and `verify_rendered.ps1`, with an explicit classic source.
`item_persistence_inventory.json` declares exact primary and fresh-process
inventories. The runner starts a separate process using the disposable typed
checkpoint; full record comparisons retain canonical SHA-256 values in compact
reports. Actual ITEM/CORE/CHAR/DATA/RULE run with controlled transport, reference,
ECON and spatial/source providers. The rendered diagnostic uses simulated
activation and owner queries, not physical-device or playable-room testing.
Windows debug/release exports select `-ItemPersistence` and run both display
modes plus separate-process reconstruction. See the
[participant contract](../../design_docs/development/ITEM_PERSISTENCE_CONTRACT.md).
## IMP-018 Increment 1 — equipment and stock inventory

The registered DEV-014 selection is `item-equipment` / `item-equipment-v1`.
Run the independent commands from the repository root:

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite item-equipment -Fixture item-equipment-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_rendered.ps1 -Suite item-equipment -Fixture item-equipment-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
```

`item_equipment_inventory.json` freezes exact assertion names for each mode.
The fixture publishes through the complete normal adapter composition and tests
actual CORE/CHAR/ITEM requests: ordered automatic/explicit placement, complete
hand and multi-slot displacement, singleton separation, broken/career rejection,
mod material/layout mappings, removal-provider vetoes, recovery, request conflicts,
actor changes, reentry and stale retirement. It adds 250 real carried entries and
measures 1,000 bounded equipment point queries without inventing a time budget.

The stock window is reached through the actual inventory input/window route.
Its owner-backed controls exercise whole/Exact/fitting movement, quantity rejection
and cancellation, local split, stale controls, UI data edits, controlled factory
replacement, pause/live input, focus return, scrolling and viewport fit. Rendered
controller/input checks are simulated, not physical-device or human acceptance.
Timing, removal policy and entry providers are controlled; real combat/MAGIC,
actor-specific paper-doll composition, equipment restore and M2 remain open.

For a focused disposable human review, run
`& ./main_project/tools/review_inventory.ps1` (PowerShell 7). It uses the same stock
view/handlers and one valid normal publication, rather than first running the
full suite. `-SmokeTest` activates the actual equip/remove controls and records a
non-human result. Closing the owned engine preserves compact evidence and removes
the reproducible copied build. See the [contract](../../design_docs/development/ITEM_EQUIPMENT_CONTRACT.md)
and [increment evidence](../../design_docs/development/evidence/IMP-018-increment-1-2026-11-28.md).

The first classic window polish expands that focused smoke to 36 checks: stock
25×19 two-column cells and real icon bounds, click submissions, arrow/focus
scrolling, quantity cancellation, parchment owner feedback with Back dismissal,
and 960×600 fitting. The review uses stock view labels/order; the full equipment
fixture keeps its deliberate mod edits and qualifies the native fallback.
See [window-polish evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-WINDOW-POLISH-2026-11-28.md).

The affected `item-persistence` inventory adds four assertions for live equipment
and equipment-context preflight rejection. Those failures preserve the original
input and cannot claim successful empty-equipment restoration. Earlier IMP-017
typed-reference fixtures retain their accepted controlled scope.

The paper-doll pass expands `review_inventory.ps1 -SmokeTest` to **70 focused
checks**. It uses a real initialized Dark Elf actor and owner-backed outfit,
validates all sixteen body/head source mappings, layering/masks/alpha and cache
purity, and sends a simulated GUI pixel click to remove an entire equipped item.
Helmet, both cloak layers, stale callbacks, controller slot confirmation and
restoration of unobscured pixels are covered. Normal review carries helmet and
both cloaks for interaction; actual gameplay starting grants remain separate.
See [paper-doll evidence](../../design_docs/development/evidence/IMP-018-PAPERDOLL-POLISH-2026-11-28.md).

Inventory refinements extend the focused smoke to **117 checks**, covering all 13 equip clips, post-commit deduplication/rejections, stock non-stack and grid visibility, legacy view options, and mouse/keyboard focus. The owner suite additionally covers real leather/chain admission, career restrictions and upfront no-material mapping validation. See [refinement evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-REFINEMENTS-2026-11-28.md).

The inventory action correction qualifies **138 headless / 155 rendered** equipment
assertions, including remote atomic pickup/equip, actual CHAR-backed carry capacity,
source-context checks and native Info modal purity/dismissal. The focused stock
review adds Remove/grid transfer and TEXT.RSC Info parchment checks. Its former
paper-doll Remove assertions now use Equip, matching the corrected action semantics.
See [action evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-ACTIONS-2026-11-28.md).

Hand/scroll refinement adds stock-preview checks for main-hand-first equip and
replacement, off-hand draw/hit precedence, centered native scrollbar geometry and
empty-accessory click-only behavior. The focused smoke now has **149 assertions**;
**143 headless equipment assertions** qualify the updated schema and native empty
accessory handlers while retaining deliberate reversed mod hand ordering. The full
rendered owner inventory is extended but deferred to the combined checkpoint.
See [hand/scroll evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-HANDS-2026-11-28.md).

The compact hover-panel pass has **165 focused rendered checks**. It omits classic
MOVE/QTY controls, exercises item right-click and keyboard/controller quantity
shortcuts, and verifies armor/arrow detail wording, FONT0003 scale, stack weight,
last-hover persistence, owner purity and display-policy compatibility/rejection.
Full owner suites and exports remain deferred to the combined checkpoint.
See [hover-panel evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-HOVER-2026-11-28.md).

Capacity/quantity presentation now has **196 focused rendered checks**, alongside
**143 headless equipment assertions**. It validates resolved white Current / Max,
compact bottom-right stack labels, parchment numeric entry, keyboard/controller
confirmation, raw paste/range rejection, cancellation, stale callbacks and editable
owner rejection. The reusable number field shares the existing raw-paste approach;
all item mutations remain owner requests. Full rendered owner suites and exports
remain deferred to the combined checkpoint. See
[quantity evidence](../../design_docs/development/evidence/IMP-018-INVENTORY-QUANTITY-2026-11-28.md).
