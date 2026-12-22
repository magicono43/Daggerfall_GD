# IMP-057 Increment 1 — Terrain data

Implement [Terrain data](../tasks/IMP-057.md#approved-terrain-increments) in
`C:\Godot\Projects\Daggerfall_GD` for Windows, Godot **4.7.2**. Follow
[AGENTS.md](../../../AGENTS.md) and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. When issued, this assignment covers Increment 1,
focused verification and the closing mod support review with in-scope repairs.
Leave changes uncommitted.

## What must work in the game

**Connect terrain generation to the ordinary exterior.** When the character
leaves Privateer's Hold, WORLD uses the actual destination, published geography
and authored approach to prepare the surrounding terrain data. Loading outside
reconstructs the same result. A validated change to that geography, an approach
or a vegetation rule reaches the same WORLD consumer. No special launch flag,
test listener, debug command or second game loop should be needed.

The playable clearing, landing, arch and return still work on their existing
LOC collision. This increment supplies **provisional data**. The player gains
no new walkable ground yet. Keep actual terrain classification unavailable
until its matching surface and collision are installed. Do not build an
isolated generator and defer its first ordinary caller to Increment 2.

**Use the shortest meaningful route.** Start already outdoors for repeat
checks, at the arch for a crossing and directly at the relevant cells for
sampling. No complete PH walkthrough, `journey`, `corridor` or routine creator
replay. Fixtures may arrange a pose, inputs and timing. Exercise the real
owners for each claim. Keep shortcuts out of player menus.

## Baseline and authority

Reviewed `main` at `add2588` on 2026-12-22 with the user's IMP-025 acceptance
recorded in the working tree. Recheck HEAD, local changes and callers before
editing. Preserve existing work. [IMP-025](../tasks/IMP-025.md) is the sole
[direct prerequisite](../DEPENDENCY_GRAPH.md#direct-task-prerequisites).
The user accepted all three increments and the parent. See the
[actual coverage and limits](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#parent-acceptance-coverage).
[PH](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md) and
[M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) remain closed. Preserve the M2 runner decision.

- Read [WORLD-008](../../design/systems/WORLD/WORLD-008.md),
  [WORLD-010](../../design/systems/WORLD/WORLD-010.md) and
  [WORLD-011](../../design/systems/WORLD/WORLD-011.md), including D01–03
  for each and the [approval log](../../design/GAMEPLAY_DECISIONS.md).
  Follow [DATA-006](../../design/systems/DATA/DATA-006.md),
  [WORLD-006 D04](../../design/systems/WORLD/WORLD-006.md) and
  [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–06 and 10–12.
- Read [WORLD-001](../../design/systems/WORLD/WORLD-001.md),
  [004](../../design/systems/WORLD/WORLD-004.md),
  [005](../../design/systems/WORLD/WORLD-005.md) and
  [009](../../design/systems/WORLD/WORLD-009.md) for the boundaries between
  geographic position, generated samples, residency and playable coverage.
- Keep classic files, `base_data_files/` and `reference_material/` read-only.
  For baseline choices inspect the pinned DFU
  [WoodsFile](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/API/WoodsFile.cs)
  and [Terrain](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/)
  files `DefaultTerrainSampler.cs`, `TerrainHelper.cs`, `TerrainTexturing.cs`,
  `TerrainNature.cs` and `StreamingWorld.cs`. Trace sample orientation,
  interpolation, blends, shoreline and nature rules. Preserve recognizable
  stock geography. Exact DFU noise, thresholds and lookup limitations are
  optional reference details. Record provenance, licensing, measured choices
  and intentional differences under PROJECT-DATA-D01. No UI work is expected.
  Apply **Default UI fidelity** if touching player-facing feedback.

## Build one production path

Paths below start at [main_project/scripts/](../../../main_project/scripts/).
Trace these callers and plan the performance comparison below before editing.

### 1. Resolve the generation inputs once per relevant change

- Follow `startup/startup_shell.gd` and `startup/provider_boundary.gd` through
  `enable_geography_inputs`, normal layout/arrival registration and
  `data/definition_registry.gd`. Use [published DATA](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md)
  and [MOD](../../../main_project/scripts/mod/README.md) for replaceable stock
  profiles, surface and appearance mappings, nature rules and explicit edits.
  Validate units, finite ranges, referenced types, conflicts and required
  inputs before publication. Preserve the locked content ticket, stable IDs,
  field provenance and shipped cache correctness.
- Use [geographic samples](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md#coordinate-and-sampling-handoff)
  through `data/geography_inputs.gd::sample` or a matching narrow, validated
  neighborhood read. Keep WOODS coarse bytes, raw 5×5 detail and the classic
  reversed-Y inner 3×3 distinct from generated metres. The classic reader
  already samples `CLIMATE.PAK` at `[x+1,y]`. Authored grids use `[x,y]`.
  Resolve climate identity independently of politics, location and weather.
  Respect the declared extent, including complete extensions. Only explicit
  interpolation neighbors may clamp beyond its outer edge. Reject holes,
  unsupported inputs and invalid destinations. Custom height tiles currently
  lack political coverage. Generating their data grants no travel rights.
- Reuse `world/arrival_routes.gd` and the [current frame](../../../main_project/scripts/world/ARRIVALS.md#current-frame).
  Keep signed map pixels and east/south offsets separate. The 819.2 m pixel
  uses half-open offsets and the authored tile origin is southwest-relative.
  Define the vertical datum and its relationship to LOC floors and water.
  Never treat a capsule's local height as terrain elevation.
- Specify a reproducible generation context with world sample coordinates,
  spacing, relevant source and profile versions, seed, edits and declared
  seasonal inputs. Separate stable generation inputs from ephemeral request,
  assignment, session and content tickets. Identical resolved inputs must
  reproduce the landscape across build order, rebases and fresh loads.
  Preserve [RNG isolation](../RANDOMNESS_CONTRACT.md).

### 2. Generate coherent heights, surfaces, water and nature

Define one versioned WORLD result per requested cell. Identify the covered
extent, sample spacing and units, shared borders, input provenance and
generation revision common to all outputs. Distinguish a valid empty set
from missing, conflicting or obsolete inputs. Document who consumes each
record and when it is released.

- **Heights.** Interpolate coarse and local inputs in world coordinates.
  Choose and document stock scale, resolution, deterministic detail,
  constraints, blend functions and measurable tolerances. Compute shared
  samples from the same neighborhood and full set of influencing edits,
  including margins extending in from neighboring pixels. Preserve stock
  shoreline connectivity, entrances and approaches. Support keeping existing
  ground or editing it for several settlements and independent features in
  one pixel. Require explicit composition or priority for conflicting edits
  in each affected channel. Revalidate affected route and placement inputs
  for intentional overrides. Identify any check still requiring live geometry.
- **Surfaces and water.** Derive stable gameplay surface IDs separately from
  visual tile, orientation, material and transition data. Support independent
  footprint overrides and deterministic beaches, direct water-to-grass and
  water-to-stone edges. Carry water extent, level, reference and explicit
  surface-only or depth-enabled semantics where supplied. Preserve vanilla
  exterior surface swimming semantics. A tile cannot imply submerged depth,
  make a dry bridge wet or change traction. Actual support, gait, contact,
  swimming and breathing stay with [MOVE-007](../../design/systems/MOVE/MOVE-007.md)
  and [MOVE-014](../../design/systems/MOVE/MOVE-014.md).
- **Nature.** Derive stable candidates from world coordinates, profile and
  eligible climate, height, slope, water and surface. Resolve weights, density,
  variation and placement rules deterministically. Anchor plants to the right
  surface and assign each boundary placement once. Apply all relevant road,
  approach, entrance, town and standalone exclusions. Stock land plants avoid
  water. Support declared shoreline, aquatic and seasonal mod rules. Use
  `time/calendar_clock.gd::query` for relevant season context. Stock seasons
  and visual quality preserve positions. Decorative placements confer no
  interaction, collision or rewards. Require stable identity and explicit
  dependencies for gameplay-bearing definitions. Reject unsupported required
  behavior instead of silently downgrading it.

### 3. Have WORLD use the result

- Trace `session/m2_entry_provider.gd` and `session/native_local_provider.gd`
  into `world/spatial_frame.gd::initialize`. Follow the real arch through
  [destination preparation](../../../main_project/scripts/world/ARRIVALS.md#destination-readiness),
  `world/arrival_crossing.gd::complete`, `world/exterior_residency.gd`,
  `spatial_frame.prepare` and `world/local_session.gd::finish_boundary`.
  Share exterior preparation between the created character's exit, mapped
  exterior assignments and native reconstruction. Preserve indoor anchors.
- Have WORLD use generated samples in its actual exterior preparation, for
  example to resolve the terrain fit, water boundary and nature clearances
  around the destination's authored floor and entrance. Use the effective
  [crossing](../../../main_project/content/scenarios/ph_crossing.json),
  [area definitions](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#bounded-exterior-areas),
  `data/dungeon_crossings.gd`, `data/exterior_areas.gd` and LOC bindings.
  A town's presence rectangle, the 8 m demand index and an edit footprint
  have distinct purposes. Keep the existing dry, single-pixel host guards.
  Resolve independent features without fabricating a site. Avoid PH-specific
  coordinates or first-site selection in production.
- Demonstrate which normal caller uses each output and how a changed input
  changes its preparation. A logged checksum or unused accessor alone fails
  this requirement. Provide narrow detached reads for the next increment.
  Preserve `world.geography(scope).terrain.available == false` for uninstalled
  terrain. Do not put cell buffers into the frequently copied spatial view.
  Keep a valid geographic position when optional classification is unavailable.
  Required failures use the existing phase-appropriate refusal or recovery.
  No provisional result may move the actor, change membership, release a CORE
  hold or replace live geometry.
- Bind provisional work to its actual consumer. Release scratch inputs after
  generation and discard obsolete results on cancellation, replacement or
  retirement. Retain only currently needed data. Preserve the source during a
  pending crossing. Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and
  [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md). Rebuild derived data from
  compatible inputs. No serialized generated grids, placement lists, runtime
  handles or histories. Respect required compatibility checks without making
  cosmetic changes invalidate an otherwise compatible save.

## Focused checks and cost

Use [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling)
at architectural depth. Before coding, compare per-sample registry reads
against gathering one bounded neighborhood per request. Account for copied
tile arrays, decode cost, overlapping edits, allocation and release. Avoid
world-wide generation at startup and regeneration on idle ticks, unchanged
walks, rebases or ordinary queries. Measure first preparation, repeated use
and retained work. Compare one cell with a 2×2 group separately from the
matched live course. Check real DATA composition and the same sample values,
approach, movement and interaction. Investigate shifted costs or spikes.

[IMP-025 cost record](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#cost-and-scale)
and retained headless baseline
`main_project/tests/.checks/ph-crossing-headless-3335054988864a868d9ab0c0031103b9/origin-stock-result.json`
cover the controlled arch approach and real exit before terrain generation.
Godot 4.7.2 `ed1daf0bf`, project import cache, isolated storage, DATA opening
clock, zero seed, 60 Hz physics, 60 FPS cap and bounded physics/coverage
observers. The 52 checks include 32 idle and 29 walking samples, means
2.554 and 3.098 ms, and a hit on `pile-1`. Compare arch coverage and first
playable time separately. Recheck dependencies or capture a matching baseline
before editing. Use the raw reports offline. The crossing launcher has no
`-BaselineRun` switch.

1. **Smoke test first.** Check publication, references, source orientation,
   units, fixture availability and one known sample. Reuse
   [geography cases](../../../main_project/tests/geography_cases.gd) and
   [independent pins](../../../main_project/tests/geography_source_observation.json).
   Add short selectable DEV-014 stages for terrain assertions. Stop dependent
   work on setup failure, isolate a small reproducer and batch related fixes.
2. **Check the data.** Pin real inland, coastal and entrance samples with
   expected values or justified bounds independent of the generator. Build
   adjacent cells and their four-way corner in different orders. Compare all
   shared heights, visual transitions, surface and water assignments, plus
   unique plant ownership. Include both direct shoreline types, a cross-edge
   blend, two settlements and a standalone edit in the same pixel, a
   world edge, complete extension, missing interior sample, invalid overlap
   and corrected retry. Rebase, rebuild and change seasons. Check unchanged
   gameplay RNG and refusal of stale work.
3. **Check the real route.** Extend the shortest applicable stage in
   [crossing](../../../main_project/tests/ph_crossing_cases.gd),
   [origin](../../../main_project/tests/world_origin_cases.gd) or
   [exterior cases](../../../main_project/tests/exterior_area_cases.gd).
   Confirm the actual PH exit in pixel `[109,158]`, preparation at the
   accepted landing, ordinary movement, safe return and a cancelled or
   failed preparation followed by success. Compare generated values before
   saving and after a fresh-process exterior load. Verify preserved pose
   and no replayed entry. A historical save alone proves only the reader.
   Reuse [created-exit](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md#focused-checks)
   for unchanged creator wiring only. The previous dry-host and controlled
   seam results cannot prove generation, collision or live seam crossing.

Use separate headless and rendered commands with disposable roots. These
[existing selectors](../../../main_project/tools/verify_ph_crossing.ps1)
are starting points from the repository root. Add the new assertions before
claiming terrain coverage. Use only the relevant checks.

```powershell
$cross = './main_project/tools/verify_ph_crossing.ps1'
& $cross -Mode headless -Focus origin-stock
$headlessWriter = 'main_project/tests/.checks/ph-crossing-headless-4da0a93654c94997af0e7091b0a4c181'
$renderedWriter = 'main_project/tests/.checks/ph-crossing-rendered-e515f8ab11624c83892c04c7616d8520'
& $cross -Mode headless -Focus area-presence -ReadRun $headlessWriter
& $cross -Mode rendered -Focus area-presence -ReadRun $renderedWriter
```

The [two retained writers](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#run-identities-and-retention)
use `origin-areas-presence` with multiple towns and a standalone feature.
`area-presence` reads a copy. Confirm compatibility first. If a writer is
missing, incompatible or you need a new before-save observation, make a
task-owned writer with `-Focus origin-areas-presence` in the affected mode.
Never run `-Focus outside` on historical roots as it writes into them.
Check the rendered clearing, arch and movement for regressions. Keep evidence
of generated data distinct from what is visible.

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile every delta before updating [the stock inventory](../../../main_project/tests/stock_composition.gd)
and repeat after corrections. Reuse unaffected evidence with original
identities and limits. Repeat only invalidated checks.

## Delivery and open gates

Update the task, owner contracts, author examples and compact evidence.
Include the actual consumer path, source and build identities, commands,
results, cost comparisons, failures, skipped checks, remaining risks and a
short human review starting outside. Record exact output roots and follow
[cleanup policy](../RUN_ARTIFACT_CLEANUP.md) for this task's inactive outputs
only. Leave acceptance of Increment 1 to the user. No commit or push.

Leave terrain window scheduling, slot reuse and delayed jobs to **Increment 2**.
**Increment 3** installs surface and collision together, validates traversable
edges and corners, and proves replacement, hold and recovery with MOVE.
Leave wider discovery and persistence to [IMP-026](../tasks/IMP-026.md)
and editor workflows to [IMP-055](../tasks/IMP-055.md). No new travel,
swimming motor, harvesting, weather system or map UI. IMP-057 and M3 remain
open. PH-25, comprehensive verification, broad sweeps and Windows debug and
release exports remain **deferred, awaiting explicit user instruction and
authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Repair in-scope defects and recheck affected boundaries before reporting.

- Trace shipped defaults through ordered installed packages and later captured
  loose overrides to validation, atomic publication, locked reads and actual
  WORLD exterior preparation. Show one changed height or blend at the approach,
  a cosmetic-only change preserving surface identity, an explicit surface or
  transition edit and a new eligible plant with a seasonal rule. Check stable
  identity after reordering, a neighboring unaffected sample and the real
  clearance. Use disposable mod roots and document minimal working examples.
- Reject an incomplete extension, unresolved edit conflict, bad reference
  or unsupported required dependency without partial publication or silent
  fallback. If A breaks a reference and B edits an unrelated field, attribute
  the defect to A and preserve B on clean recovery. Check ticket invalidation,
  restart locking, compatible regeneration, changed winners and cost of one
  representative addition. Preserve existing trust boundaries.
- End with findings by impact, evidence from the consumer, fixes and rechecks,
  supported customization limits and remaining real-provider gaps.
