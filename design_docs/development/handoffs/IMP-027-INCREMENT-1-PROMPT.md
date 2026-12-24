# IMP-027 Increment 1 — Outdoor civilians

Implement **Increment 1 only** of [Civilian and service population](../tasks/IMP-027.md#approved-population-increments)
in `C:\Godot\Projects\Daggerfall_GD`, Windows, Godot **4.7.2**. Follow
[AGENTS.md](../../../AGENTS.md) and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. Carry the work through playable integration,
focused verification, documentation and the final mod support review with
repairs. Preserve user changes and leave the work uncommitted.

## What the player should experience

Walk into a real town by day. See people walking along its streets, turning,
avoiding obstructions and stopping when approached calmly. Approach one,
aim at them and use normal interaction. Move away and see them continue.
Save on the street, load in a fresh process and find the same people.
Go inside a building, return outdoors and travel to another settlement.
Come back by daylight Fast Travel to the town first entered on foot.
Check the same streets after dark.

**The post-PH integration policy applies.** Ship this on the ordinary
New Game → created character → PH → exterior and Load Game paths with
test hooks off. The same NPC owner must serve walking, building return,
travel and native restore on supported settlements. Keep player control,
time, effects, weather, payments, doors, maps and discovery working. A
crowd demo, detached simulation, special town script or test-only spawn
does not deliver this increment.

**Keep tests short.** Use a compatible outside save or a disposable
DEV-014 start just beyond the town boundary, at a shop or on a departure
street. Let the player cross the boundary, activate the door and confirm
the trip normally. Skip creation, the PH walkthrough, `journey`, `corridor`
and long approaches. Never bypass the operation being proved or add
setup shortcuts to the player menu.

## Start from the accepted game

Recheck HEAD, worktree, recent commits, actual callers and evidence before
editing. This handoff was prepared against `49068eb5` on 2026-12-23.

- [IMP-007](../tasks/IMP-007.md), [IMP-013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md) and
  [IMP-025](../tasks/IMP-025.md) were accepted. Use [published terrain](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence),
  [playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
  at `a061f857` and [maps and destination selection](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
  at `c24e4b0c`.
- The user accepted [Fast Travel for M3](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
  at `49068eb5`. This includes the quote and playable M3 portions of
  departure and arrival. The [next dependency](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#outdoor-civilians)
  is to repeat the route with actual pedestrians. No wider M4 provider
  is needed to begin.
- Read [NPC-001](../../design/systems/NPC/NPC-001.md),
  [NPC-002](../../design/systems/NPC/NPC-002.md),
  [NPC-003](../../design/systems/NPC/NPC-003.md) and the decisions on
  [population](../../design/GAMEPLAY_DECISIONS.md#npc-001-interview-decisions),
  [identity](../../design/GAMEPLAY_DECISIONS.md#npc-002-interview-decisions)
  and [navigation](../../design/GAMEPLAY_DECISIONS.md#npc-003-interview-decisions).
  Apply [DATA-017](../../design/systems/DATA/DATA-017.md) to the regional
  names needed now. Follow [GAD-01, 06 and 07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  plus GAD-02/03/04/05/11 for ownership, session, SAVE, time and presentation.
  [NPC-AR-01](../../analysis/architecture/NPC_ARCHITECTURE_REVIEW.md)
  is a proposal. Preserve lease safety whichever representation you choose.

### Scope limits

Leave placed interior actors, service identity and LOC-007 to Increment 2,
then broader bank support, furniture and property to Increment 3. Keep
existing interior content intact. Reserve quest binding for IMP-029,
conversation for IMP-030, commerce for IMP-037, crime, pickpocketing and
[COMBAT-018](../../design/systems/COMBAT/COMBAT-018.md) for IMP-043,
beast form for IMP-048 and guard dispatch for IMP-063. A generated watch
member is a pedestrian role. It conveys no arrest, combat or service rights.

Connect every available production owner now. Where an owner is still
absent, expose a checked boundary, exercise it with a controlled provider
through the same request and record the outstanding real integration.
No fabricated dialogue, combat outcome, quest, reward, service, theft
attempt or gameplay toggle. Keep the [IMP-038](../tasks/IMP-038.md)
quest/world restore and later populated service checks open.

## Trace before editing

Source paths below start at `main_project/scripts/`. Follow both live
entry and cold reconstruction.

- `startup/startup_shell.gd` runs residency, input, calendar and ground
  physics in `_physics_process`. Check `session/session_lifecycle.gd`,
  `session/m2_entry_provider.gd` and `session/session_shell.gd` for
  composition, gates, render readiness, restoration and teardown.
  `world/local_session.gd` already uses `world.population` for
  `world/dungeon_population.gd`. Preserve that visit and enemy pipeline.
- Follow `presence(scope)` → `world/spatial_frame.gd` → `world/location_context.gd`.
  Use the resolved outdoor town, its profile and actual boundaries.
  The host site, pixel, discovery offer and resident blocks can all differ
  from the current town. Resolve overlaps once. A building inherits the
  parent town in `contained()`. Check area, previous/current endpoints
  and committed cause even if the town ID stays the same.
- Trace `context_changed`, `scope_changed`, `origin_shifted`, initial
  activation without notification, `world/arrival_crossing.gd` door
  commitment, `spatial_frame.land()` and its rollback. Follow
  `time/fast_travel.gd` through `_present()`, the shell's `travel_arrival()`
  and reveal. `time/exterior_climate.gd` skips ordinary updates in transit.
  Use the settled clock and destination `climate.view.daylight` after
  `establish()`. City lights have separate hours. Keep candidate landings
  and rolled-back transitions from changing the source crowd.
- Check `world/exterior_residency.gd` membership, occurrence handles,
  support, coverage and sight readiness. Join `data/settlement_index.gd`,
  `data/classic_locations.gd`, `data/layout_formats.gd`,
  `loc/location_assembly.gd` and `loc/exterior_occurrence.gd`. Reuse
  transformed ground data behind `loc/settlement_map.gd` where useful.
  Check live collision independently of map colors or disclosure.

Use the read-only DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Trace `Game/Utility/PopulationManager.cs` (Start, UpdateMobiles, admission
and visibility), `Game/Utility/CityNavigation.cs`, `Game/MobilePersonMotor.cs`,
`Game/MobilePersonNPC.cs` (RandomiseNPC, SetRace, SetPerson),
`Game/Utility/NameHelper.cs`, `API/MapsFile.cs` and
`Internal/MobilePersonBillboard.cs`. Follow `Game/PlayerActivate.cs`
through `ActivateMobileNPC`, `Game/TalkManager.cs`, localized resources,
feedback and dismissal. Apply **Default UI fidelity** from the start.
Document data and art provenance, licensing, conversions and deliberate
differences. Keep reference material, `base_data_files/` and external
classic inputs read-only.

## Deliver the following behavior

### 1. Manage the outdoor visit and the crowd

- NPC owns the visit, active people, leases and vacancies. Stock cap is
  `24 × clamp(floor((width × height) / 16), 1, 4)` using the whole
  settlement in reference-equivalent blocks. Check 24 below 32 blocks,
  48 at 32, 72 at 48 and 96 at 64. Admit up to
  `max(0, configured_cap − reserved_death_vacancies)` as safe placements
  become available. Deferral is valid. Keep looking when conditions change.
- Daytime admits ordinary pedestrians. Night stops admissions and schedules
  retirement. MAGIC-029 suppression blocks fresh ordinary spawns only.
  Preserve existing people, restore obligations and separate quest rules.
  Within the configured range allow routine arrivals and departures only
  behind the player or behind solid occlusion. A screen edge, missing
  geometry or failed sight check cannot prove occlusion. Beyond it, visible
  changes are allowed. Conversation prevents routine retirement at any
  distance. Recheck queued work, including if day returns or the player turns.
- A committed civilian death immediately removes that actor and reserves one
  vacancy exactly once. Distance, stuck retirement, guard conversion, scene
  teardown and replayed notifications create none. Preserve vacancies
  through waiting, dawn, local movement, rebasing, streaming and same-visit
  loads. Default release occurs once on completed departure **and return**
  to the outdoor area, or a committed building exit back onto those streets.
  A cancelled door, failed arrival, trip preview or restore alone releases
  nothing. At night or under suppression release capacity and defer filling.
  A later admission gets a different identity. Support stricter mod rules.
- Check `combat/player_contacts.gd` and `combat/player_attacks.gd`.
  The existing civilian contact category alone cannot authorize a death.
  Accept only an authenticated, current owner outcome. Preserve the original
  actor link on guard conversion and for outstanding legal or quest facts.

### 2. Publish a whole person and expire old references

- Before availability, resolve the profile, fresh stable actor ID, role,
  regional ancestry, gender, outfit, world appearance, portrait, settled
  regional name and valid placement together. Check each required asset
  and mapping. Default watch chance is **1 in 32 per eligible creation**,
  male only, with both choices replaceable. There is no watch quota.
  DFU's even ordinary gender roll, four ordinary outfits, watch variant 0
  and 24 face choices are starting references. Check actual supported art.
- Examine `char/creation_biography_inputs.gd` and
  `data/classic_building_policy.gd` for existing bank inputs. Provide the
  required validated DATA-017 mappings and patterns for outdoor generation.
  Use stable extensible bank IDs and explicit region, ancestry and purpose
  precedence. Use explicit fallbacks or checked failure, never a silent regional
  substitution. Preserve Unicode, punctuation, declared surname omissions
  and duplicate names. Reject empty required sets and incompatible choices.
  Missing inputs or interrupted construction cannot expose half a person.
- Follow the [randomness contract](../RANDOMNESS_CONTRACT.md).
  `npc-generation` already binds the construction owner. Define the
  approved owned stream or deterministic inputs and document allocation,
  retry, restore and release. Preserve enemy generation and other streams.
  Retain a pending choice only until commitment or cancellation. Isolate
  previews. No draw on queries, rendering, relocalization, repeated delivery
  or load.
- Distinguish actor ID from town, slot, node, collider, generation, role
  and name. Bind every consumer to current session, actor and lease.
  On retirement revoke callbacks, targets, claims and presentation before
  reuse. Force reassignment of one representation in a test. Deliver the
  old interaction after reuse and after reload. Even a namesake must be
  unaffected. Keep applicable attempted state with its actor only.

### 3. Walk, idle and interact in the real scene

- NPC chooses short local steps. MOVE validates and owns physical pose.
  Compare `npc/movement.gd`, `move/npc_kinematic_motor.gd`,
  `move/actor_placement.gd` and `move/placement_authority.gd`.
  Prefer forward progress and streets, occasionally turn and allow other
  safe ground. Validate loaded support, slope, clearance, actors and
  contention. Reserve compatible steps before movement. Protect doorways,
  arrival points, player movement and solid collision. Wait or turn at
  an unready edge. Rebuild local targets from world placement on rebase.
- Approach idle requires a nearby stationary, visible, non-beast player
  with weapons sheathed, clear sight and no nearby enemy. Query the
  applicable owners for each condition. Inspect `npc/relevance.gd` and
  `npc/sensing.gd`. Give the civilian threat check its own purpose.
  CORE-019 governs rest. A watch member alone poses no threat. Re-evaluate changes.
  Independently respect dialogue, CORE simulation holds and authoritative
  immobilization. Recheck clearance before resuming.
- On obstruction try a safe detour, then wait briefly and retry. Count
  failures only during eligible movement. Persistent failure requests
  routine retirement. A visible or held civilian waits safely and can
  recover. Release stale claims on every abandonment, loss of residency,
  death and teardown. Avoid visible teleports and permanent obstructions.
  Document Godot distances, speed and cadence against DFU measurements.
- Render directional, grounded walking and idle sprites, including watch
  variants. Compare `av/enemy_visuals.gd` and `av/enemy_visual_resources.gd`.
  Decorative `av/world_billboards.gd` alone cannot deliver an actor.
  Animation follows actual locomotion. Resolve portrait references now.
- Trace `move/interaction_targets.gd` and `move/world_interaction.gd`
  through ray ordering, `_current`, `_describe_actor` and `_activate`.
  Today's `npc-visible` path queries enemies. Give pedestrians a validated
  target and settled read-only subject. Honor nearer blockers, reach,
  input mode and stale hits. DFU routes Info, Grab and Talk to the same
  mobile conversation target and uses `youAreTooFarAway` out of reach.
  Preserve that handoff. Until IMP-030, use the established unavailable
  result for an unbound action. Avoid enemy descriptions, invented
  greetings and premature Steal effects. Verify the selected identity
  from actual input and demonstrate hold/release with a controlled consumer.

### 4. Restore the people who were actually present

Follow [state lifetime](../STATE_LIFETIME_POLICY.md), [settled travel](../SAVE_NATIVE_OWNER_CONTRACT.md#settled-fast-travel)
and [occupied buildings](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).
Inspect `npc/enemy_construction.gd`, `npc/native_persistence.gd` and
`move/native_persistence.gd`. Preserve enemy-specific validation. Document
each record's owner, purpose, consumers, release and native boundary.

| Current fact | Consumers and lifetime |
| --- | --- |
| Town visit, departure/return context and vacancy count | NPC admission and SAVE. Retain through same-visit load and the qualifying return, including a save indoors. Apply the configured release once. |
| Present actor ID, settled name, appearance, portrait, role, interaction facts and identity allocation state | NPC, AV, targeting and SAVE. Restore the same people before opening new slots. After retirement retain only ownership needed for live durable references and safe ID allocation. |
| Current authoritative world placement and facing | MOVE, NPC, AV and SAVE. Validate against ready terrain and streets. Preserve identity and visit on deferred placement or checked recovery. |
| Pending assignment, hold, movement claim, lease and target | Keep only while needed by their active operation. Reconstruct supported holds through their owners. Rebuild routes, colliders and claims from current state. Never serialize scene handles or expired work. |

Validate inputs and references before exposure. Reject duplicate actors,
invalid joins and incompatible saved resources through existing recovery.
A changed bank affects future names only. Never silently reroll a missing
appearance or resurrect a dead or retired person. Restore before gameplay
resumes without replaying deaths, credits or transitions. Keep captures
settled. Avoid cumulative receipts, historical draw logs, retired-ID sets
and speculative save migrations.

## Measure and verify the increment

### Before changing the runtime

Treat crowd scheduling and residency as architectural work. Follow
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare bounded nearby occupancy queries with scanning every pair, and
scene reuse with fresh instancing. Measure a matching stock daylight town
before editing. Record first entry, idle, walking and a door return.
Compare after implementation, including a quiet exterior and one growth
case from a small town to a supported 8×8 layout. Distinguish actual
population from configured cap. Measure step and sight queries, time per
physics tick, first playable frame and retained instances after departure.
Pair costs with safe placements, correct holds and responsive controls.

Keep calendar and required lifecycle work alive when appropriate. Gate
movement on simulation and readiness. Avoid full layout scans each frame,
repeated missing-resource work, hidden render updates and simulating every
skipped travel minute. Check startup and first use with full adapters
and realistic data. Use bounded opt-in probes and isolate timings.

The [Fast Travel ledger](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#performance-observations)
has a **PH exterior only** baseline, run 33,
`main_project/tests/.checks/ph-crossing-headless-dba1ce0e98824db481e72514020e5f1f/origin-stock-result.json`.
It passed 62 checks. If the common path changes, compare compatible result
JSON files offline. Match Windows 4.7.2 `ed1daf0bf`, headless `origin-stock`,
full stock DATA and adapters, external edition, normal imports, DATA
opening, 32 zero seed bytes, disposable storage, 60 Hz, 60 FPS cap and
standard probes. Compare first play, idle × 32, walk × 29, settled × 16,
movement and the `pile-1` hit. This launcher has no `-BaselineRun`.
If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile every delta before updating the reviewed inventory and repeat
after corrections.

### Small checks first, then the affected playable route

Use [DEV-014](../../design/systems/DEV/DEV-014.md). Add selectable civilian
cases alongside [settlement_cases.gd](../../../main_project/tests/settlement_cases.gd)
and [fast_travel_cases.gd](../../../main_project/tests/fast_travel_cases.gd).
Reuse `_edge`, `outside`, `_ride` and `_shop` where useful. Check the
[launcher](../../../main_project/tools/verify_ph_crossing.ps1) before use.
Select only the existing examples that cover an affected boundary.
For the reader set `$writer` to the matching writer's printed run directory.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus origin-stock
& $tool -Mode headless -Focus town-edge
& $tool -Mode headless -Focus town-door
& $tool -Mode rendered -Focus town-fast-writer
& $tool -Mode rendered -Focus town-fast-reader -ReadRun $writer
```

1. Smoke test stock definitions, assets, actor bindings, ground, light,
   clock, input, seed and outside setup. Stop dependent assertions on a
   failed precondition. Check cap edges, deterministic watch and ordinary
   rolls, partial initialization, retries, same-name lease reuse, suppressed
   admission, occlusion, dialogue and death/refill with tiny cases. Deliver
   a duplicate death and an old return after a new vacancy. Verify one
   release per qualifying return, including night and suppression. Check
   identity through a controlled guard conversion and attempted-state reset
   on replacement.
2. Exercise real movement at a blocked passage, two competing walkers,
   a visible stuck person, a wall between player and person, changed
   weapon or threat, pause, immobilization, streaming loss and rebase.
   Check recovery and release. Inject a failed door and failed travel
   placement. Retry with no leaked actors, lost vacancies or repeated fare.
3. Use independent targeted headless and rendered evidence. In daylight
   walk across the last few metres into **Gothway Garden**
   (`packs/classic#place-04328`, [109,159], 12 blocks). Check genuine
   admission, directional movement, calm idle, targeting and departure.
   Both this town and **Burgley** (`packs/classic#place-04329`, [111,159],
   two blocks) have a stock cap of 24. Check the [Gothway markers](../../../main_project/content/scenarios/settlements.json).
   `east-approach` is outside the footprint. The stock return uses
   `east-street` inside it. Burgley uses the generated `south-approach`.
4. Follow the [accepted trip](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#try-the-trip)
   with Burgley known and at least 5 carried gold. **M → F**, choose
   Burgley, Cautious, Foot/Horse and Inns. On a normal trading day outside
   the Sun's Rest holiday, a 13:30 departure costs 5 gold and takes
   208 minutes. At about 16:58 check daylight, pedestrians and control.
   Save here and cold-load the street before continuing. Use **V**, find Lady Perane's
   Market, inspect with Info (3), enter with Grab (2) and exit normally.
   Reckless Camp Out back at 17:01 takes 121 minutes and 0 gold. Check
   the dark arrival and absence of fresh stock admissions. Use an earlier
   departure in a short return case for **daylight arrival at Gothway
   Garden**. Show real pedestrians walking on the same streets.
5. At the stock reload compare IDs, poses, names, roles and interaction
   state before new admissions. Confirm the street, calendar, payment and
   player state survived. Separately use a controlled committed death to
   check a vacancy through same-visit reload, then save indoors and load
   before exiting. Verify one release and a different replacement.
   This leaves live combat verification to IMP-043. Use fresh writers
   for new state.
6. Compare stock rendered walking, idle, watch appearance,
   visibility changes, first revealed frame and interaction feedback
   with matched DFU captures where available and source measurements.
   Check controls, focus, scale, localization, cues and timing separately.
   Correct discrepancies and record intentional and unverified differences.

The [run ledger](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#exact-run-roots-and-retention)
identifies rendered runs 39/40 (93/130 checks, stock trip and cold
return), 43 (retry and reveal) and 44/45 (package). Reuse unaffected
observations only after checking dependencies. New population, placement,
frame timing and native state need fresh evidence. Batch fixes, isolate
failures, record what each change invalidates and repeat affected checks
only. Keep exact builds, inputs, modes, expected and actual results, costs,
run roots, failure limits and outstanding providers. Update the task,
contracts, author guidance and M3 evidence. Include a short human route
starting outside. Leave acceptance to the user and IMP-027 and M3 open.

PH-25, comprehensive qualification, broad regression, integration,
performance, stress, atlas and platform sweeps and Windows debug/release
exports are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace shipped defaults, installed packages and loose overrides through
validation, deterministic publication, content locks, owner reads, actual
street behavior and compatible reload. Cover schedules, density, distances,
refill triggers, role and demographic weights, names, appearance and
portrait mappings, pace, street bias, turns, approach and retry settings.
Preserve localization, stable IDs, bounded values and script permissions.
No mod callback may bypass placement, identity or outcome authority.

In disposable storage install a package with a visible change such as
night pedestrians, a different role mix and a regional bank. Compete
with a loose cap or pace override. Show winners and unaffected package
fields on actual pedestrians. Check a stricter refill trigger, supported
appearance replacement, retained assigned names and future generation.
Reject a malformed weight, empty required bank or incompatible reference
with accurate provenance even after another contributor edits a different
field. Preserve the last valid publication, invalidate stale preparation
and prove recovery. Compare the changed population's work and release.

Provide a tested author example. **Repair in-scope gaps** and add maintained
coverage. Rerun affected owner, gameplay, rendered and restore checks.
Report findings, repairs, evidence and remaining limits. Follow
[cleanup](../RUN_ARTIFACT_CLEANUP.md) for the exact inactive outputs this
assignment created. Preserve compact evidence and unique inputs. Leave
older runs, live mods and saves alone. Skip global storage inventories.
