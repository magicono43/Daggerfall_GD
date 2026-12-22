# IMP-057 Increment 3 — Terrain publication

Implement [Increment 3](../tasks/IMP-057.md#approved-terrain-increments)
in `C:\Godot\Projects\Daggerfall_GD` for Windows, Godot **4.7.2**. Follow
[AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. This assignment covers physical publication,
its real consumers, focused verification and a final mod support review
with in-scope repairs. Leave changes uncommitted.

## What must work in the game

On the normal **New Game → created character → Privateer's Hold → exit**
path, walk from the authored clearing onto visible generated ground,
cross a ready pixel edge and a four-cell corner, turn back and use the
arch again. A player who saves on supported ground beyond the clearing
can use **Load Game** and resume there safely. The ground underfoot,
what the player sees, what stops an arrow and what WORLD reports must
agree in the current frame. A late neighbor leaves ready ground usable.

**This must ship through ordinary play.** The normal exterior uses the
same installation, physics, streaming and recovery path with all test
hooks off. A terrain viewer, debug start, scripted coordinate change,
detached mesh or green readiness flag cannot establish delivery.

**Take the short route for tests.** Start outside, beside the arch, at
the clearing boundary or a few steps from the edge or corner under test.
Use the real owners to place the player and ordinary input for the actual
crossing. No complete PH walkthrough, `journey`, `corridor`, routine creator
replay or new player-facing test controls. Prove the connections in short,
overlapping sections. No need to walk hundreds of metres between assertions.

## Starting point and authority

The user accepted [IMP-025](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#parent-acceptance-coverage),
the [sole direct prerequisite](../DEPENDENCY_GRAPH.md#direct-task-prerequisites),
[terrain data](../evidence/IMP-057-1-TERRAIN-2026-12-22.md) at `b674266`
and [jobs and residency](../evidence/IMP-057-2-RESIDENCY-2026-12-22.md)
at `1230f1f`. Check the current tree and preserve user changes.
[PH](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md) and
[M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) stay closed, including the
M2 runner decision.

- Read [IMP-057](../tasks/IMP-057.md) and its five approved specifications.
  Apply [WORLD-009 D01–03](../../design/systems/WORLD/WORLD-009.md)
  with [WORLD-004](../../design/systems/WORLD/WORLD-004.md),
  [WORLD-005](../../design/systems/WORLD/WORLD-005.md) and
  [WORLD-002](../../design/systems/WORLD/WORLD-002.md). Preserve
  WORLD-001/003/006/007/017, DATA-006 and MOVE-007/014/027.
  Use the [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md) and
  [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–06 and 10–12.
- Read [terrain and scheduling](../../../main_project/scripts/world/TERRAIN.md),
  [frame and arrivals](../../../main_project/scripts/world/ARRIVALS.md#current-frame),
  [residency](../../../main_project/scripts/world/ARRIVALS.md#bounded-exterior-residency)
  and [bounded exteriors](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#bounded-exterior-areas).
  Trace the callers below and compare designs and costs before editing.
- Compare pinned DFU [StreamingWorld.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/StreamingWorld.cs)
  (`CompleteUpdateTerrainDataJobs`, `UpdateNeighbours`),
  [DaggerfallTerrain.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/DaggerfallTerrain.cs)
  (`PromoteTerrainData`), [texturing](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/TerrainTexturing.cs)
  and [nature](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/TerrainNature.cs).
  Project rules govern readiness and supported transitions. Record sources,
  licenses and differences. Keep reference, base and external classic data
  read-only. Preserve existing localized feedback. If changing UI or text,
  follow **Default UI fidelity** for tracing, interaction and stock render.

## Implementation

Paths below are relative to `main_project/scripts/`.

### 1. Publish real terrain in the current frame

- Start at `world/terrain_window.gd::complete`. A ready slot currently
  contains generated data. Keep this stage independently testable.
  WORLD must separately own the installed coverage, active bindings and
  compatible links. Extend the existing window. Stage matching visible
  ground and collision from one resolved cell. At a safe simulation
  boundary verify actual registration and usability in the intended Jolt
  space before exposing coverage. Prevent even a one-step hole, duplicate
  support or mixed revision during activation, replacement and removal.
- Revalidate after every wait, including delayed failures. Match the
  session, ticket, host and layout, operation where applicable, signed
  pixel, slot assignment, request and effective inputs including edits
  and relevant season. A recycled A → B → A slot needs fresh authority.
  A cache hit needs a fresh binding. Obsolete work releases only its own
  resources and cannot notify, open a gate or overwrite current coverage.
- Use [WORLD-008](../../design/systems/WORLD/WORLD-008.md) and the
  [coordinate contract](../../../main_project/scripts/world/TERRAIN.md#coordinates-scale-and-dependencies).
  Use integer shared addresses, 819.2 m pixels and the 33 × 33 lattice
  plus halo. Bind against the current coherent frame at installation.
  In `world/spatial_frame.gd` trace `_shift`, `_publish` and
  `world/exterior_residency.gd::commit_frame`. Move installed ground,
  physics, water and visuals exactly once with LOC and MOVE. Invalidate
  stale handles, preserve valid samples and publish before callbacks.
  Handle rollback without a synthetic crossing, impact or fall.
- Replace the provisional-only answers in `world/terrain_cell.gd::summary`,
  `world/spatial_frame.gd::resolve` and `world/exterior_residency.gd::terrain`
  through validated owner reads. Distinguish the original host fit from
  installed terrain at the actual point or contact. A generated cell
  alone conveys no support. Reject stale reads and report unavailable
  coverage explicitly, including indoors. Keep reads narrow and detached.

### 2. Join the clearing and its consumers

- Stock PH is a 102.4 m dry RMB. Inspect
  `loc/dungeon_traversal.gd::_bound_exterior` (four walls and a cap),
  `nature` (the artificial perimeter), `loc/location_assembly.gd::_ground`
  (the textured floor and `@ground` sit 0.025 m below authored zero)
  and `loc/dungeon_assembly.gd::registered` (registered bodies and layers).
  Provide a supported, walkable join for the mapped exterior. Resolve the
  datum and footprint precisely, including edges between lattice points.
  Avoid buried entrances, overlapping faces, lips, invisible barriers and
  gaps. Preserve authored approaches, doors, exclusions and validated
  protection for bounded hosts without coverage. Reconcile the old border
  with real scenery and existing mod choices.
- Follow the extent checks in `world/arrival_routes.gd` (`geography`,
  `local_position`), `world/spatial_frame.gd`, `world/local_session.gd`,
  `move/placement_authority.gd` and `move/native_persistence.gd`
  (`outside_saved_area`). Separate the qualified host, entrance and
  area bounds from supported travel and restoration on installed ground.
  Require valid geographic, political, content, safety and collision
  coverage. Keep isolated routes bounded. Preserve real site, visit,
  town and door identities as the player leaves and returns. Never
  stretch the dry box, clamp travel or give a remote pixel the host's facts.
- Trace `_ground_support`, `_ground_pile_support`, capsule clearance,
  `geometry_ray` and `attack_surface` through MOVE and LOC. Agree on the
  actual triangles, winding, normals, slopes and nearest valid contact.
  The bilinear fit helper `world/terrain_cell.gd::_point` cannot prove
  physical support. Let LOS, attacks, arrows, spells, placement and
  supported outdoor piles resolve real terrain without inventing LOC
  records or interactions. Preserve existing custody and expiry.
- Implement [WORLD-010](../../design/systems/WORLD/WORLD-010.md) through
  MOVE and [AV](../../../main_project/scripts/av/WORLD_PRESENTATION.md).
  Trace `av/world_materials.gd`, `av/world_billboards.gd` and
  `av/exterior_lighting.gd` for resource lifetime and lighting.
  Draw the resolved terrain with aligned materials, rotations and
  deterministic transitions across seams, including water directly beside
  grass or stone. Keep gameplay surface IDs independent of visuals.
  Check `loc/dungeon_assembly.gd::movement_water` and
  `move/placement_authority.gd::traversal_water_context` for dry shortcuts.
  Use actual water geometry and actor contact. Honor surface-only stock
  water, supported depth overrides and dry bridges. Tiles confer no
  swimming, breathing, fall protection or movement permissions.
- Present [WORLD-011](../../design/systems/WORLD/WORLD-011.md) placements
  against the installed surface. Keep stable world identities, clearances,
  season rules and [RNG isolation](../RANDOMNESS_CONTRACT.md). Avoid
  double plants or shifting them on rebase, reuse and representation
  changes. Optional decoration can finish later. Keep it out of collision,
  interaction and readiness. Preserve required authored gameplay content.

### 3. Admit safe movement and replace coverage coherently

- Follow `startup/startup_shell.gd::_physics_process` into
  `world/exterior_residency.gd` (`before_step`, `_step_terrain`,
  `destination`, `ready`), including stock's empty LOC area grid.
  Use `move/ground_coordinator.gd::exterior_reach` and the actor, arrow
  and spell sweeps in `move/actor_placement.gd`, `combat/archery.gd`
  and `magic/casting.gd`. Keep all required consumers covered for their
  actual lifetimes. Prefetch alone cannot stall play.
- Retain WORLD-005 pressure order. Reclaim inactive slots first, then
  shed distant optional coverage. Revisit the permanent `host` claim
  as the player travels. Retaining the original fit must not pin
  unneeded distant bodies. Clear obsolete links and collision before
  reuse. Recheck the actual required set even beyond the nominal square.
- `world/arrival_routes.gd::add_sweep` identifies pixels. Qualify the
  actual swept footprint, including closed tangencies, both sides of
  every touched edge and all participants at touched corners. An interior
  may be ready independently. Check shared samples exactly where specified,
  plus compatible active collision and dependencies. Pin and justify
  physical tolerances against real movement and projectile probes.
  Invalidate both directions and affected corners on any binding change.
- On mismatch identify the seam and conflicting revisions, then rebuild
  from current resolved inputs including adjacent edit margins. Limit
  retries. Isolate a persistent mismatch and invoke recovery when
  required. During rebuild
  or failure keep usable old ground while it remains compatible.
  Commit the affected group together and retire old bindings after the
  last reader. Incompatible old ground grants no readiness. Distinguish
  appearance or season changes from support changes in `refresh_season`.
- Before any unsafe step, use WORLD-004's existing `world-stream` hold
  on simulation, input and saving with brief localized `play.streaming`
  feedback. Preserve the last safe pose, momentum, fall state, TIME and
  pending actions. Progress required work while held. Recheck the current
  path and frame before resuming. Release only this requester's hold.
  Preserve independent gates. Bound waits and use CORE recovery for lost
  required coverage. No fabricated impact, award or duplicate event.

### 4. Cover entry, return and native restore

- Trace `world/arrival_crossing.gd::complete`, `_advance_local`,
  `world/exterior_residency.gd::prepare_terrain`, spatial preparation
  and `world/local_session.gd::finish_boundary`. Today the fit follows
  MOVE placement and the window binds at frame commitment. Stage required
  private coverage early enough for real placement and registration,
  without waiting on the public commit it must authorize. Keep the source
  readable until the join. Recheck the operation and deadline after waits.
  Refusal or cancellation retires the candidate. Success retires the old
  assignment. Keep existing local teleport and Recall scope and claims.
- Follow `session/m2_entry_provider.gd`, `world/local_session.gd`
  (`_validate_spatial`, `_build_geometry`),
  `save/reconstruction.gd::exterior_demand` and
  `session/native_local_provider.gd::save_complete`. Reconstruct the
  original host fit and the actual saved position, even in different
  pixels. Cover required flight and pile support. Check current context,
  inverse pose, capsule and contacts before reveal. Preserve compatible
  cosmetic changes. Refuse incompatible required coverage under the
  existing restore policy without silent relocation or replaying entry.
- Follow [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md) and
  [state lifetime](../STATE_LIFETIME_POLICY.md). Keep current owner
  facts and genuinely unfinished supported work. Rebuild derived terrain.
  No saved jobs, grids, handles, links, physics resources or receipt logs.
  A settled save can coexist with optional work. Specify each record's
  purpose, consumers and release point. Bound active, staged, inactive and
  retiring resources, including old/new overlap. Release scene, physics,
  AV and observer references on eviction, cancellation, return and teardown.

## Cost and focused verification

Use [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling)
at architectural depth. Before coding compare whole-cell promotion with
smaller staged builds and a coherent final switch. Include main-thread
mesh upload, Jolt synchronization, visibility, memory and cancellation.
Keep work proportional to changing demand. Once settled, preserve cheap
per-step safety checks without rescanning the square or rebuilding links.

Use [Increment 2 run 16](../evidence/IMP-057-2-RESIDENCY-2026-12-22.md#matched-stock-exit)
or capture a matched baseline before editing. The headless report is
`main_project/tests/.checks/ph-crossing-headless-84e6bfd31b814d5fb11b033c1004474e/origin-stock-result.json`
over `b674266`, delivered at `1230f1f`. Match Windows Godot 4.7.2
`ed1daf0bf`, project import cache, isolated storage, full DATA composition,
opening clock, 32 zero seed bytes, 60 Hz physics, 60 FPS cap and the same
bounded probes. Compare raw reports offline. No `-BaselineRun` switch here.

- Compare first play (1,756.756 ms), worst crossing frame (124.835 ms),
  prefetch idle, walking and settled means (3.338, 3.751 and 2.393 ms).
  Preserve ordinary displacement and targeting of `pile-1`. Its cosmetic
  hit coordinates can vary. Record frame spikes and work shifted past
  reveal or into first movement. These observations set no timing budget.
- Separately compare one installed cell with the stock 3 × 3 window,
  a reversal and a replacement. Check peak staging, bodies, draw work,
  pending and released resources and idle behavior. [Run 13](../evidence/IMP-057-2-RESIDENCY-2026-12-22.md#schedule-and-retention)
  measured 2,262,388 encoded bytes for nine cells before art and physics.
  Reassess [stock limits](../../../main_project/content/geography/terrain.json)
  (radius one, 12 slots, three inactive, four plant rows per tick) against
  sightlines and actual installed costs. Keep measurements
  isolated. If shipped DATA domains, resources or counts change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
  reconcile the [inventory](../../../main_project/tests/stock_composition.gd)
  and repeat after corrections.

### Short checks in dependency order

Use [the crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1)
from the repository root. These are existing entry points to select as
needed. Add small, independently selectable DEV-014 publication cases.

```powershell
$cross = './main_project/tools/verify_ph_crossing.ps1'
& $cross -Mode headless -Focus terrain-smoke
& $cross -Mode headless -Focus terrain-jobs
& $cross -Mode headless -Focus origin-stock
$headlessWriter = 'main_project/tests/.checks/ph-crossing-headless-376a6c23e956439caef2b569037093a3'
$renderedWriter = 'main_project/tests/.checks/ph-crossing-rendered-e901ed7927514ebeb714da7a8d39417e'
& $cross -Mode headless -Focus area-terrain -ReadRun $headlessWriter
& $cross -Mode rendered -Focus area-terrain -ReadRun $renderedWriter
```

1. Smoke test inputs, placement, one real collider and the first physics
   query. Stop dependent assertions on setup failure. Update provisional
   assumptions in [terrain](../../../main_project/tests/terrain_cases.gd),
   [origin](../../../main_project/tests/world_origin_cases.gd),
   [area](../../../main_project/tests/exterior_area_cases.gd) and
   [crossing](../../../main_project/tests/ph_crossing_cases.gd) cases.
   Keep negative checks for generated-only, unregistered, retired and
   stale coverage. Preserve existing owner assertions.
2. Build adjacent cells in reverse order with an edit spanning the seam.
   Compare border and four-way samples, live support, surface IDs and
   contact heights on both sides. Delay registration on one participant.
   Show interior play, a gated tangent or diagonal, release and actual
   crossing. Inject a sample mismatch and a collision defect separately.
   Show controlled rebuild, persistent failure, required recovery and
   preservation of an independent hold.
3. Recycle a pending slot, deliver late and duplicate results, rebase
   during a valid install, then check current physics and callback order.
   Exercise compatible replacement under movement, failed replacement,
   incompatible old coverage, cancellation and teardown. Check stale
   scene and body release. Controlled failures prove these boundaries.
4. Use the stock arch and ordinary outside movement. Cross the authored
   join, a ready edge both ways and a diagonal corner with the production
   motor. Check smooth support, no phantom wall or fall, coherent pixel
   events and a real fast projectile sweep across the join. Include a
   delayed edge and resume. The old `origin-areas-edge` changes the anchor
   after release. Its coordinate checks cannot prove this crossing.
   Run independent headless and rendered checks of affected behavior.
   Inspect comparable stock views of the approach, a seam at a low
   angle, the corner, shore and recovery. Check contact, visual gaps and hold timing
   separately. Verify ordinary arch return and source retirement.
5. Save on generated ground beyond the original footprint and restore in
   a fresh process. Assert actual pose, surface, required support, movement
   and interaction from first play. Cover an incompatible restore.
   Use new writers for new save-time and off-host claims in affected modes.
   [Writers 10 and 18](../evidence/IMP-057-2-RESIDENCY-2026-12-22.md#commands-and-run-identities)
   above retain earlier outside saves and witnesses. Check compatibility
   first. `area-terrain` and `area-recolor` read copies. Use
   `-Focus origin-areas-terrain` for a replacement of that fixture.
   Never run `-Focus outside` against old roots.

Reuse unchanged [created-exit wiring](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md#focused-checks),
sampler and scheduling evidence after checking dependencies. Prior
provisional checks cannot establish installation, crossing or current
restore. Isolate failures, batch fixes and rerun only affected observations.

## Delivery and gates

Update the task, affected contracts and compact evidence. Map all eight
[IMP-057 criteria](../tasks/IMP-057.md#acceptance) and linked outcomes
to actual consumers, results, reused evidence and pending integrations.
Record build, inputs, mode, run roots, expected and observed results,
tradeoffs, skipped checks and a short human route starting outside.
[Clean](../RUN_ARTIFACT_CLEANUP.md) only understood, inactive outputs
owned by this task. Preserve earlier roots and user work. No commit or push.

Leave Increment 3 and parent acceptance to the user. M3 stays open.
Keep [IMP-026](../tasks/IMP-026.md) discovery and broader persistence,
[IMP-055](../tasks/IMP-055.md) authoring checks and unrelated travel,
weather, advanced movement and interactive vegetation outside this assignment.
PH-25, comprehensive qualification, broad regression, corpus, stress or
performance sweeps and Windows debug and release exports are **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Fix in-scope defects and repeat affected checks before delivery.

- Trace [terrain-v1](../../../main_project/content/geography/TERRAIN.md)
  through real installed packages, loose winners, [DATA publication](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md),
  locking, WORLD, LOC, MOVE and the stock renderer in disposable profiles.
  Retain stable IDs, provenance, existing v1 packages and independent
  [window limits](../../../main_project/content/geography/TERRAIN.md#provisional-terrain-window).
  Changing scheduler limits alone cannot alter the landscape.
- Reuse garden, grower and loose examples. Compare the 312 m stock and
  318 m edited approach through the actual doorway, ground and save.
  Show an authored surface or cross-edge edit affecting real contact
  and a separate `winter` → `amber` appearance override reaching a render
  with rotation, gameplay surface and pose preserved. Document how
  symbolic slots and materials resolve and how optional art falls back.
  Check plant clearance, a seasonal change with delayed work and the cost
  of a supported addition at publication and consumption.
- Reject conflicting edits, invalid references and unsafe fits at the
  responsible boundary. Attribute the bad contributor, preserve unrelated
  later winners and the last usable state, and prove correction and retry.
  Reject stale tickets. Keep restart after lock and existing script
  permissions. Document working examples, units, extension limits,
  findings by impact, fixes, rechecks and remaining risks.
