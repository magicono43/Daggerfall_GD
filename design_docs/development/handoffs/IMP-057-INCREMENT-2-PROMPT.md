# IMP-057 Increment 2 — Terrain jobs and residency

Implement [Increment 2](../tasks/IMP-057.md#approved-terrain-increments) in
`C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**. Use GDScript
in `main_project/`. Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
When issued, this assignment covers jobs and residency, focused verification
and the closing mod support review with in-scope repairs. Leave changes
uncommitted.

## What must work in the game

**Replace the single-cell preparation path with real WORLD-managed work.**
On the ordinary New Game → created character → PH exit and on Load Game
outside, the accepted landing uses the required cell from that system.
Surrounding cells build under a bounded schedule while the player can
move and interact on the ready clearing. Turning back, returning through
the arch or loading again must leave no obsolete work in control.

The stock exterior must exercise the scheduler without a fixture, observer
or debug switch. Show which real owner requests, consumes and releases
each result. A queue used only in tests, a second scene or an unused
neighbor cache beside the old independent generator cannot qualify.

**Keep the boundary clear.** All generated terrain remains provisional.
The existing LOC floor and MOVE contacts still bound play. Keep
`world.geography(scope).terrain.available == false` and cell
`installed == false`. A completed job grants no crossing, support, water
contact or readiness. Increment 3 owns physical publication.

**Use short tests.** Start outside from a compatible save for repeat work,
beside the arch for a doorway and at the changed cell for scheduling.
No full PH walkthrough, `journey`, `corridor` or routine creator replay.
Fixtures may control inputs, demand and timing. Use production owners and
ordinary controls for the behavior being proved. Keep shortcuts out of menus.

## Baseline and authority

Reviewed clean `main` at `b674266` on 2026-12-22. Recheck HEAD, local edits,
callers and evidence before changing code. Preserve concurrent work.
The user accepted [IMP-025](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#parent-acceptance-coverage),
the [sole direct prerequisite](../DEPENDENCY_GRAPH.md#direct-task-prerequisites),
and [IMP-057 Increment 1](../evidence/IMP-057-1-TERRAIN-2026-12-22.md).
[PH](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md) and
[M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) remain closed. Preserve the M2 runner decision.

- Apply [WORLD-005 D01–03](../../design/systems/WORLD/WORLD-005.md) and
  [WORLD-009 D01–03](../../design/systems/WORLD/WORLD-009.md) through
  **provisional completion**. Follow [WORLD-004](../../design/systems/WORLD/WORLD-004.md),
  [WORLD-002](../../design/systems/WORLD/WORLD-002.md), the linked
  [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md) and
  [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–06 and 10–12. Preserve WORLD-001/003/006–008/010/011,
  DATA-006 and MOVE-027.
- Read [terrain generation and fit](../../../main_project/scripts/world/TERRAIN.md),
  [current frame and arrivals](../../../main_project/scripts/world/ARRIVALS.md#current-frame),
  [bounded exterior residency](../../../main_project/scripts/world/ARRIVALS.md#bounded-exterior-residency)
  and [terrain authoring](../../../main_project/content/geography/TERRAIN.md).
  Keep reference, base and external classic files read-only.
- For comparison, pinned DFU [StreamingWorld.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/StreamingWorld.cs)
  covers `UpdateWorld`, `PlaceTerrain`, `CollectTerrains`, `FindNextAvailableTerrain`,
  `UpdateTerrainDataCoroutine` and `UpdateNeighbours`.
  [DaggerfallTerrain.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/DaggerfallTerrain.cs)
  separates building from promotion. Project ownership, recovery and
  configurable limits govern here. No new settings screen or HUD is needed.
  Apply **Default UI fidelity** if touching player-facing feedback.

## Implementation

Paths below start at [main_project/scripts/](../../../main_project/scripts/).
Trace the affected callers and plan the cost comparison below before editing.

### 1. Drive demand from the actual exterior

- In `world/exterior_residency.gd`, `prepare_terrain` currently creates one
  `world/terrain_cell.gd`, calls `generate` synchronously and checks `fit`.
  Keep the production checks for a level dry support stencil, exclusions,
  the actual corrected landing, every bound entrance and a mapped standalone
  floor without a door. Store fit per assignment. A neighboring cell can
  have no host. Reusing samples never transfers a landing or door approval.
- Center a configurable square of map pixels on committed WORLD geography.
  Radius `r` requests `(2r + 1)²` cells before clipping to the published
  [geographic extent](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md).
  Keep signed coordinates, half-open edges and the 819.2 m pixel conversion
  in `world/arrival_routes.gd`. The 8 m area grid serves a different purpose.
  Never clamp an invalid destination or assume one site per pixel.
- Combine current demand with admitted destinations and still-needed
  movement and flight coverage. Trace `startup/startup_shell.gd::_physics_process`
  into `before_step`, `move/ground_coordinator.gd::exterior_reach` and
  `exterior_sweeps` in `move/actor_placement.gd`, `combat/archery.gd` and
  `magic/casting.gd`. Keep swept dependencies through their actual release,
  including across a corner or outside the nominal square. Distinguish
  speculation from dependencies of an admitted action. Preserve existing
  LOC checks and the single-pixel host guard.
- Update demand on relevant changes. Prioritize required cells, coalesce
  overlapping requests, promote an existing prefetch when needed and release
  only the departing consumer's claim. Keep the public source and private
  destination distinct. Avoid losing work on a shared cell when one request
  is cancelled. A speculative neighbor failure cannot stall a usable host.
- Check the empty-grid returns in `before_step`, `destination` and `ready`.
  Stock PH needs scheduling even without optional area records. A read
  cannot trigger generation. Keep required work progressing during covered
  entry, load or a hold even when ordinary simulation is blocked.

### 2. Schedule, validate and recycle cells

- Choose bounded scheduling after comparing approaches. Support genuine
  deferred completion in the ordinary game. A measured immediate path for
  required work must share the same identity, validation and release logic.
  Never build the entire square synchronously on exit, first step or load.
  The existing `area_scheduler` delays LOC occurrences. It cannot certify
  a generated cell.
- Separate acquisition of locked inputs from pure generation as needed.
  `terrain_cell.generate` currently queries `data/geography_inputs.gd` for
  nine taps, including classic reads, then `data/terrain_inputs.gd` for
  selected rules and edits. Retain one sampler. Keep registry, file and
  scene access with their owners. If using workers, pass detached inputs,
  isolate mutable outputs, validate on the owner thread and account for
  cancellation, join and disposal. A staged main-thread design is also
  valid if it bounds work and handles real delays.
- Tie every completion to the current session, consumer or operation,
  host/layout where relevant, signed pixel, slot assignment generation,
  request identity, content ticket and effective generation inputs.
  Preserve sampler, geography, edit, profile and applicable season revisions.
  Check again after yields and at acceptance, including failure callbacks.
  A matching pixel alone is insufficient even on A → B → A reuse.
- Cancel obsolete work where practical. Invalidate the previous mapping,
  handles and neighbor references before slot reuse. A late, duplicate or
  superseded result cannot replace the next occupant, disturb its error or
  deadline, release a gate, fire readiness or revive a retired session.
  Dispose of remaining resources when their last user finishes. Cache an
  obsolete result only if independently compatible and useful.
- Keep a bounded inactive cache for quick reversals. Validate identity,
  revision and season before reuse. Protect required work. Under pressure
  evict eligible inactive cells first, then shed optional distant demand.
  Restore optional coverage when capacity returns without constant churn.
  Bound queued, running, completed and retiring work, including scratch
  buffers and overlapping assignments. Document eviction, retry and capacity
  accounting. No permanent completion receipts or per-visited-pixel history.

### 3. Join the right frame and operation

- Trace `world/arrival_crossing.gd::complete` through `destination`, MOVE
  validation, `world/spatial_frame.gd::prepare` and
  `world/local_session.gd::finish_boundary`. Keep the source readable
  until commit. Rollback releases the candidate. Success releases the source.
  Same-layout teleport and Recall use `_advance_local` and `end_arrival`.
  Keep the live host and release only the temporary arrival demand there.
  The arch currently stops its initial deadline before checking coverage.
  Ensure every new required wait has a bounded failure path and rechecks
  the exact operation.
- Check `session/m2_entry_provider.gd`, `world/local_session.gd::_build_geometry`,
  `save/reconstruction.gd::exterior_demand` and
  `session/native_local_provider.gd::save_complete`. Geometry reconstruction
  already waits on restored flight and pile support. Spatial initialization
  and the final fit currently return synchronously. Stage pending work where
  callers can actually wait. Respect restore order, actual placement and
  current TIME context. A pending result cannot pass a boolean success check.
  Have the required fit at first ready. Keep indoor and unmapped sessions
  free of exterior work.
- For actual required shortages, preserve the existing WORLD-004/CORE
  ownership of simulation, input and save holds, feedback, deadlines and
  recovery. Keep unrelated holds intact. Preserve the last safe pose,
  momentum, fall history, clock and pending actions. Distinguish reversible
  destination refusal from failure after replacement. No speculative hold
  or fabricated seam crossing on the current dry floor.
- Follow `spatial_frame.synchronize`, `_shift`, `residency.rebase` and
  `_publish`. The generation can change before the public view updates.
  Bind accepted and reactivated cells using one coherent **current** frame.
  Preserve compatible world samples through a shift. Discard obsolete local
  transforms and refuse stale frame reads. A pure shift issues no geographic
  event. Keep detached `residency.terrain(scope, frame, sample)` reads,
  assignment fit and the distinction between terrain and LOC activation.
- Extend `_calendar_committed` and `refresh_season` to relevant active,
  pending and cached cells, including a seasonal neighbor with a stock
  center. Never surface an obsolete season. Avoid needless stock rebuilds
  and disconnect listeners on retirement. Preserve [RNG isolation](../RANDOMNESS_CONTRACT.md)
  and [state lifetime](../STATE_LIFETIME_POLICY.md). Under [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md)
  restore current facts and reconstruct the window. No persisted slots,
  jobs, caches, neighbor links, buffers or retry logs. Optional prefetch
  alone must not invalidate a settled save or replay entry on load.

## Focused checks and performance

Use [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling)
at architectural depth. Before coding compare bounded incremental builds
with detached worker generation. Include main-thread input acquisition,
completion bursts, cancellation, memory and teardown. Choose replaceable
defaults for radius, inactive and total budgets and scheduling limits
from observed costs. Label them provisional until visibility and installed
resource costs can be measured. No invented frame target.

Use [Increment 1 measurements](../evidence/IMP-057-1-TERRAIN-2026-12-22.md#cost-and-scale)
or capture a matching baseline before editing. Run 20 is
`main_project/tests/.checks/ph-crossing-headless-37f194be7dae4ff0abfea10f4cc53826/origin-stock-result.json`.
It ran over `add2588`, delivered at `b674266`. Match Windows Godot 4.7.2
`ed1daf0bf`, project import cache, isolated storage, DATA opening clock,
32 zero seed bytes, 60 Hz physics, 60 FPS cap and the same bounded probes.
Compare raw reports offline. This launcher has no `-BaselineRun` switch.

- Coverage to placement took 12.814 ms, first playable 1,746.805 ms from
  acceptance. Idle and walking means were 2.322 and 3.396 ms over 32 and
  29 samples. The 13.032 ms walking spike was unattributed. Preserve actual
  displacement and the `pile-1` hit. Measure where work moves after release.
- Separately compare one cell with a populated square and a short reversal.
  Record peak jobs, retained cells and bytes or a labeled proxy, builds,
  cancellations, cache hits, frame spikes and release. Account for work
  remaining after a hold or retirement. Idle after settling should avoid
  scans, regeneration and polling with no outstanding work. Check realistic
  DATA composition. If shipped domains, resources or counts change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
  reconcile deltas with [stock inventory](../../../main_project/tests/stock_composition.gd)
  and repeat after corrections.

### Demonstrate the result

1. Smoke test publication, known samples and one scheduled cell. Extend
   [terrain cases](../../../main_project/tests/terrain_cases.gd) with short
   DEV-014 selectors. Compare the scheduled result to the accepted generator
   for identical revisions, heights, borders, shared corner, unique plants
   and unchanged gameplay RNG. Stop dependent assertions on setup failure.
2. Drive the production demand calculation across an edge, a diagonal,
   reversal and clipped world corner. Use a controlled **geographic input**
   at the scheduler boundary where the dry host cannot go. The older
   [origin edge setup](../../../main_project/tests/world_origin_cases.gd)
   changes the route anchor to pixel `[65,158]` with a landing in `[66,158]`.
   That setup predates the same-pixel fit check. Preserve its movement
   assertions where affected. Never weaken production guards or claim
   that simulated demand proves traversal.
3. Delay a real build, recycle its slot twice, then deliver stale success,
   failure and duplicate callbacks out of order. Rebase during a valid job
   and while cached. Check numeric current-frame placement, unchanged world
   samples and stale handle refusal. Exercise overlapping arrival and flight
   demand. Show a reversal reuses a compatible cell without regenerating it.
   Force pressure through inactive eviction, optional shedding and required
   shortage. Show recovery, retry and restoration of optional demand.
   Verify exact release on cancellation, return, replacement load and teardown.
4. On the actual stock exit observe the fitted center and scheduled
   neighbors even with an empty area grid. Walk, rebase on the modded
   course, interact and return with optional work pending. Verify the old
   source survives a refused destination. Save during optional prefetch.
   In a fresh process load outside,
   check regenerated fit before reveal, placement and no duplicate event.
   Use independent headless and rendered runs with isolated outputs.
   Inspect the visible clearing, arch and motion. Record scheduling evidence
   separately from visible behavior.

Use these [existing selectors](../../../main_project/tools/verify_ph_crossing.ps1)
from the repository root as needed. Extend the relevant assertions to
observe new work. The previous runs cover a single synchronous cell.

```powershell
$cross = './main_project/tools/verify_ph_crossing.ps1'
& $cross -Mode headless -Focus terrain-smoke
& $cross -Mode headless -Focus origin-stock
$headlessWriter = 'main_project/tests/.checks/ph-crossing-headless-ee0ec18c78064fa897a8b852c1196eb7'
$renderedWriter = 'main_project/tests/.checks/ph-crossing-rendered-7bb7a3ec46604f30ab09e4a8bebb362f'
& $cross -Mode headless -Focus area-terrain -ReadRun $headlessWriter
& $cross -Mode rendered -Focus area-terrain -ReadRun $renderedWriter
```

[Writers 11 and 18](../evidence/IMP-057-1-TERRAIN-2026-12-22.md#commands-and-run-identities)
retain native saves and terrain witnesses. Check compatibility first.
`area-terrain` and `area-recolor` read copies. Use `-Focus origin-areas-terrain`
in the affected mode for a missing or incompatible writer or new save-time
assertions. Never use `-Focus outside` on prior roots. Check
[exterior](../../../main_project/tests/exterior_area_cases.gd) and
[crossing](../../../main_project/tests/ph_crossing_cases.gd) assertions that
inspect `_terrain` and weak references. Preserve their lifetime guarantees
when storage changes. Isolate failures, batch fixes and repeat affected
checks only. Reuse [created-exit](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md#focused-checks)
for unchanged creator wiring only.

## Delivery and gates

Update the task, affected contracts and compact evidence with the normal
caller path, build and fixture identities, measured tradeoffs, results,
reused evidence and limits, skipped checks and a human route starting
outside. Track and [clean](../RUN_ARTIFACT_CLEANUP.md) exact task-owned,
inactive outputs only. Leave acceptance to the user. No commit or push.

Increment 3 still needs matching surface and collision installation,
physical edge and corner validation, mismatch rebuild, retention of
compatible old ground and actual MOVE crossing, hold and recovery.
Keep [IMP-026](../tasks/IMP-026.md) and [IMP-055](../tasks/IMP-055.md)
integrations open. No new travel, gameplay vegetation or broader world
systems. IMP-057 and M3 remain open. PH-25, comprehensive checkpoints,
broad sweeps and Windows debug and release exports remain **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Repair in-scope defects and repeat affected checks before reporting.

- Expose the supported window and cache policy through validated,
  replaceable defaults. Trace shipped values, ordered installed packages
  and later loose overrides through [DATA publication](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md),
  locking and actual WORLD scheduling. Show changed demand, eviction and
  reuse with required coverage protected. Keep valid v1 packages working.
  Inspect `data/terrain_schema.gd` for exact profile fields and
  `data/terrain_inputs.gd::point_query` for the selected profile digest.
  Keep scheduling policy separate from landscape identity. Changing
  capacity alone cannot reroll plants or heights.
- Reuse the garden, grower and loose overrides. Check the 312 m stock floor
  and 318 m modded approach. Delay a seasonal result across a TIME season
  boundary using a fixture just before it. Check active and cached cells. Prove a
  cosmetic replacement rebuilds the correct revision with unchanged
  heights, gameplay surface, stable placements and saved pose. Compare
  the cost of a supported addition at publication and consumption.
- Reject invalid limits and dependencies without partial publication.
  Attribute a broken field to its contributor, preserve later unrelated
  edits on recovery, reject old tickets and require restart after lock.
  Keep script permissions unchanged. Document minimal examples, units
  and limits. End with findings by impact, fixes, consumer evidence,
  rechecks and remaining risks.
