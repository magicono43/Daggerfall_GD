# M3 — Playable world locations

Implement the [second M3 world assignment](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#playable-world-locations)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript under `main_project/`. Deliver the connected feature, data,
focused evidence, documentation and a final mod support review with
in-scope repairs. Leave changes uncommitted.

## What the player must be able to do

On the ordinary **New Game → created character → Privateer's Hold** route,
leave by the real exit arch. Walk across generated terrain into a stock
settlement in another map cell. Walk along its actual streets, inspect a
building with Info, activate a permitted entrance, explore the interior,
leave by a matched exit and find the same street outside. Return to PH
and use its dungeon entrance again. **Save Game** and **Load Game** must
work in the settlement and inside the building, including a usable exit
after a fresh process load.

Ship this path with all test hooks off. Carry the same character, clock,
items, active effects and knowledge across it. Use the same published
location content for walking, sight, collision, interaction, discovery,
native restore and later travel. A model viewer, scenario-only town,
debug warp, detached door check or successful fixture alone cannot prove
delivery. Split the implementation into the passes below as useful.
Continue through the live route and review in this assignment.

**Test from the nearest useful position.** Start outside, a few steps from
a seam or doorway, or inside the building through a compatible generation
or DEV-014 setup with real owner placement. Use real input for the behavior
under test. Do not replay character creation or walk the full dungeon to
reach a validator. No `journey`, `corridor`, PH walkthrough or new player
test menu. Prove continuity on the short stock exterior route as described
below.

## Current state and authority

Recheck the tree and preserve user changes. The user accepted
[IMP-026 Increment 1](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md) at
`2ac8d03`. Read [what still needs a provider](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md#what-still-needs-a-provider).
The [scoped prerequisites](../DEPENDENCY_GRAPH.md#m3-delivery-order)
are met. The [PH](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md)
and [M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) closures and legacy runner
decision stand. This is the joint integration between IMP-026 Increments
1 and 2. Keep earlier acceptance and remaining gates distinct.

- Start with [IMP-013](../tasks/IMP-013.md) and [its acceptance](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md).
  Apply LOC-001 through LOC-006, MOVE-026/027, [MOVE-020 access](../../design/systems/MOVE/MOVE-020.md)
  and MOVE-019 interaction. Use [IMP-010](../tasks/IMP-010.md) DATA-004/005/006,
  [IMP-061](../tasks/IMP-061.md), [IMP-023](../tasks/IMP-023.md),
  [IMP-025](../tasks/IMP-025.md), [IMP-057](../tasks/IMP-057.md) and
  [IMP-026](../tasks/IMP-026.md). Follow their approved specifications
  for affected providers, particularly WORLD-001–006, WORLD-008/009,
  WORLD-012–015, WORLD-017/018 and LOC-018.
- Apply the [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md)
  including PROJECT-DATA-D01 and the [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  including GAD-01–07, 10 and 11. Keep reference material, base and
  external classic data read-only. Record provenance, edition guards,
  licenses, correction conditions and differences. Preserve unknown
  classic actions and exceptional axes under AGENTS.md.
- Before changing presentation, trace pinned DFU from
  [StreamingWorld.UpdateLocation](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/StreamingWorld.cs),
  [TerrainHelper](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/TerrainHelper.cs),
  [RMBLayout](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RMBLayout.cs)
  and [BuildingDirectory](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/BuildingDirectory.cs)
  through [PlayerActivate](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerActivate.cs),
  [PlayerEnterExit](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerEnterExit.cs)
  and [DaggerfallInterior](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallInterior.cs).
  Check actual materials, orientation, doors, cues, localized responses,
  fade, timing, focus and dismissal. Apply **Default UI fidelity** in
  AGENTS.md. Preserve the project's explicit selection, authorization
  and placement rules where DFU uses nearest matches or shortcuts.

## Pick and prove a real route

Use **Gothway Garden** as the first candidate. The selected `MAPS.BSA`
and `BLOCKS.BSA` match the SHA-256 values in the
[layout profile](../../../main_project/content/layouts/profile.json).
The table uses [geography IDs](../../../main_project/content/geography/profile.json),
region 17 and the named block headers. Recheck the current DATA winners
and transforms. These are source observations. Live access, collision,
visual fit and traversal still need proof.

| Site under `packs/classic` | Map pixel | Location ordinal in region 17 | Exterior |
| --- | --- | --- | --- |
| Privateer's Hold · `place-04310` | [109,158] | 179 | 1 × 1, `CUSTAA30.RMB`, retain the [stock pairing](../../../main_project/content/scenarios/ph_crossing.json) |
| Gothway Garden · `place-04328` | [109,159] | 197 | 4 × 3, all 12 named blocks present, initially known |
| Burgley · `place-04329` | [111,159] | 198 | 1 × 2, both named blocks present, initially known |

Gothway lies one pixel south. Its MAPS exterior has 117 building records
and 143 door records. The 12 RMB headers total 175 building subrecords.
These counts describe different inputs. Never zip them by index or treat
them as proof of traversable doors. Verify source associations, transforms,
collision, exterior surfaces, interior returns and access. Use the smaller
Burgley as a comparison or fallback if a demonstrated issue prevents
Gothway qualifying. Record the evidence for any different stock choice.
The route must cross a real cell boundary and reach an authentic settlement.
PH can supply the dungeon endpoint. Never relocate a site to the PH floor.

Treat the pair as minimum proof. Resolve supported sites through one
data-driven path. A new compatible placement or modded settlement must
work without a new code branch. Identify exactly which content is
supported, unavailable or still unverified. Keep names and coordinates
out of gameplay decisions. Both example towns start known. Prove new
entry discovery separately with an eligible unknown site and test entry
into an uninspected building before Info can mask a missing grant.

## Implementation passes

Paths below start at `main_project/scripts/`. Trace the current callers and
establish the cost baseline before editing.

### 1. Resolve locations from published content

Use [geography](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md)
and [layout inputs](../../../main_project/scripts/data/LAYOUT_INPUTS.md).
Follow `data/geography_inputs.gd` point query `sites`,
`data/layout_inputs.gd::location_inputs`, `data/layout_placements.gd::exterior`
and `data/layout_formats.gd::rmb`. Resolve the winning effective records,
[variants](../../../main_project/scripts/data/VARIANT_INPUTS.md), source
guards, block occurrences, resources, ground, marker roles and door links
through DATA. Check [current annotations](../../../main_project/content/layouts/location_assembly.json).
Only `place-00001` has that classic assembly declaration today. Its desert
ground and tavern evidence do not qualify a Daggerfall settlement.

Extend the supported publication and lookup paths in
`data/location_assembly_schema.gd`, `data/location_doorway_schema.gd`,
`data/exterior_areas.gd` and `data/dungeon_crossings.gd` as needed.
Current town validation requires authored blocks on one bounded dry
RMB host. Add production support for classic multi-block geography while
preserving the [bounded area format](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#bounded-exterior-areas).
Keep indexed per-pixel candidates separate from actual footprint
membership. Validate overlapping selection, same-pixel independent sites,
duplicate keys, incompatible resources, stale versions and missing required
links with actionable source diagnostics. Retain stable site, layout,
placement, building, entrance, interior and marker identities. Respect
source locks and override order. No second catalog or direct classic file
reads from gameplay.

### 2. Stream streets and collision with the terrain

Use [WORLD arrivals](../../../main_project/scripts/world/ARRIVALS.md),
[physical terrain publication](../../../main_project/scripts/world/TERRAIN.md#physical-publication)
and [LOC assembly](../../../main_project/scripts/loc/LOCATION_ASSEMBLY.md).
Trace `world/exterior_residency.gd::configure`, `world/spatial_frame.gd`,
`world/arrival_routes.gd`, `world/terrain_window.gd`,
`world/terrain_cell.gd::fit`, `world/terrain_coverage.gd`,
`world/terrain_surface.gd` and `loc/exterior_occurrence.gd`.

- Use the actual cell and required footprints as the player approaches,
  leaves, returns, rebases or loads away from PH. The home floor, active
  location and current political region can differ. Respect signed pixels,
  east/south axes, southwest tile origin, 819.2 m cells, 102.4 m RMB
  blocks, local limits and MOVE's authoritative pose. Compare DFU
  `GetLocationTerrainTileOrigin` against resolved data. Check adjoining
  block edges and footprint corners. Avoid a growing PH-relative scene.
- Build recognizable streets and exteriors from the resolved block grid,
  ground textures and UVs, models, flats, climate materials and lighting.
  Fit the actual terrain bed and approaches to the resolved floor, avoid
  duplicated collision, visual overlap, cracks, steep lips, water and
  obstructing vegetation. Check support with the real motor and Jolt
  contacts at terrain/street boundaries, block joins and both door sides.
  Keep PH's cutout, arch and supported outdoor piles working.
- Stage required geometry, collision, interactions, access, triggers,
  owners and markers privately. Publish usable content only after current
  checks. Keep nearby resident areas usable during unrelated preparation.
  Apply WORLD-004 holds, cancellation, retry and release. Revalidate
  ownership after yields, stale callbacks and replacement. Retire old
  targets, physics bodies and presentation on unload. Keep unresolved
  required records explicit. Never drop actors, action doors or bindings
  from readiness merely to light up the street. An unavailable optional
  service must not masquerade as a usable entrance.

### 3. Commit real building entry and matched exit

Follow the [doorway contract](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md),
[MOVE placement](../../../main_project/scripts/move/PLACEMENT.md),
`loc/location_assembly.gd::_prepare_doorways`, `marker_candidate` and
`check_marker_candidate`. Reconcile LOC's scoped `interior` request with
WORLD's committed `building` context. Keep multiple entrances to one
interior consistent and distinct instances of one template independent.

1. `move/world_interaction.gd` currently handles Info and returns unavailable
   for entrance traversal. Wire ordinary activation via the nearest current
   hit, validated surface, mode, reach, occlusion, live assignment and
   `world/exterior_residency.gd::door`. Info stays informational. Distinguish
   physical lock, opening schedule and permission under MOVE-020. Recheck
   actual site, time and applicable owner decisions at commit. Keep a
   locked or refused attempt separate from successful entry and preserve
   independent lock history. Do not invent public access or services.
2. Extend the real `session/session_lifecycle.gd::admit_crossing` and
   `world/arrival_crossing.gd` flow through `world/local_arrival.gd`,
   `move/placement_authority.gd::stage_crossing` and
   `session/session_shell.gd::present_arrival`. Hold this operation's
   input, simulation and SAVE gates through checked readiness. Consume
   activation, prevent repeat and carry no click into the next space.
   Validate the full capsule, support, intended side and facing at the
   exact bound marker before allowed local correction. Preserve the chosen
   doorway. Exiting through a different door uses that exit's exterior
   link. Never pick another building or the nearest unrelated marker.
3. `world/local_session.gd::stage_boundary` currently toggles dungeon and
   exterior. Handle the actual parent site and interior explicitly.
   Isolate `world/dungeon_visit.gd` visit/reset logic from building trips.
   Preserve time, effects, custody and applicable state. Apply approved
   entry posture and motion rules, reset camera interpolation and rebind
   interactions, view, HUD and audio. The fade adds no game time.
4. Bind the successful endpoint to the real crossing owner before releasing
   its operation. Implement the live `committed_building` attestation
   consumed by `world/discovery.gd::building_arrived`. Check session,
   operation, effective host, exact LOC child, link and actual committed
   endpoint. Validate `_binding` against the winning classic or authored
   definition even when geometry is unloaded. Honor independent entry and
   inspection policies. Preserve [discovery precision](../../../main_project/content/geography/DISCOVERY.md#entry-and-inspection)
   and ordered membership changes. Loading, inspection and a failed
   crossing never count as committed entry.
5. Exercise real cancellation, changed access, blocked landing and late
   failure. Restore the still-valid source and its gates before resuming.
   After irreversible loss remain covered and enter explicit owner recovery.
   Keep suspension reasons independent and diagnose the failing site,
   placement and phase. A valid player route must not reach the
   “Location unavailable” recovery screen.

### 4. Continue the same character

Extend `world/local_session.gd::automap_context`, `loc/automap.gd::ensure`
and [existing LOC memory](../../../main_project/scripts/loc/AUTOMAP.md#ownership-disclosure-and-lifetime)
to the actual placed interior and active gameplay geometry. Record exploration
with the map closed. Preserve occlusion, correct visit highlights, scoped
notes and dungeon retention. A building visit must not evict a dungeon.
Keep Status, indoor/outdoor context, current support and discovery coherent
from the first playable callback.

Use `world/local_session.gd::_validate_spatial`, `session/native_local_provider.gd`,
the [native owner contract](../SAVE_NATIVE_OWNER_CONTRACT.md#discovery-facts-imp-026-increment-1)
and [state lifetime policy](../STATE_LIFETIME_POLICY.md). Capture settled
state through existing versioned owner projections. Validate the character,
site, content, effective layout and variant, placement, door pairing,
inside/outside context, pose, terrain support, discovery, visit and
applicable owner joins. Restore the correct location, live services and
usable return route before release. Preserve earned knowledge independently
of spatial compatibility. Reject missing required identities before
replacement where detectable. No entry replay, reset, new grants, stale
tokens, duplicate items or repeated time effects. For each added record
specify owner, purpose, consumers, release and SAVE boundary. Retire
temporary work after its last consumer. Keep no completed action history.

## Cost and focused verification

Treat this as architectural work under [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Before editing compare viable streaming units and reuse strategies, including
whole-town preparation versus staged nearby blocks with shared immutable
inputs. Choose using readiness, consistency, cancellation, memory and frame
cost. Check per-step and idle work, first approach, collision publication,
door activation, load, departure and revisit. Keep streaming proportional
to current demand. Avoid scanning or copying the full catalog, hashing
archives or building every interior per movement or interaction query.
Respect content freshness and release old resources. Bound optional work
without hiding late required collision.

Use [IMP-026 measurements](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md#measurements),
headless `origin-stock` result
`main_project/tests/.checks/ph-crossing-headless-120501d399ac4a4c830ea692ce346759/origin-stock-result.json`
(62 checks, discovery work over `762c429`). Windows Godot 4.7.2
`ed1daf0bf`, normal import cache, full DATA/adapters, disposable storage,
selected classic data, DATA opening clock, 32 zero seed bytes, 60 Hz and
60 FPS cap, standard probes. Compare matching JSON reports offline for
first play, idle × 32, walk × 29, settled × 16, movement delta and
`pile-1` hit. This launcher has no `-BaselineRun`. Capture a fresh baseline
before changing incompatible inputs. The prior run covers the PH exit
only. Separately measure an empty approach versus real town, smaller
versus larger block demand and a representative mod addition. Record peaks,
active jobs, live bodies and release after return. Check first-use and
startup costs without competing workloads or new timing thresholds.

Use these existing selectors from the repository root as applicable.
The last two commands show the installed discovery writer and its copied
reader. Use a compatible archived generation in an isolated copy when
valid, or generate a fresh matching pair. Keep independent roots per mode.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus origin-areas-smoke
& $tool -Mode headless -Focus origin-stock
$writer = & $tool -Mode headless -Focus origin-areas-discovery
$writer
$edgeRoot = $writer | ForEach-Object {
    if ($_ -match '^PH crossing headless origin-areas-discovery process [0-9]+: (.+)$') { $Matches[1] }
}
if (-not $edgeRoot) { throw 'Missing discovery writer directory.' }
& $tool -Mode headless -Focus area-discovery -ReadRun $edgeRoot
```

1. Start with the chosen DATA records, transforms, terrain fit, resources,
   real LOC door/landing and setup checks. Extend [doorway cases](../../../main_project/tests/location_doorway_cases.gd),
   [placement](../../../main_project/tests/placement_cases.gd) and
   [discovery checks](../../../main_project/tests/discovery_cases.gd) where
   useful. Stop dependent work on failed setup, distinguish a fixture error
   from a product defect and isolate failures in focused selectors. If
   shipped DATA domains, resources or counts change, run
   `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
   reconcile every delta and repeat after corrections.
2. Add short selectable stock stages to [the crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1)
   and [crossing cases](../../../main_project/tests/ph_crossing_cases.gd).
   Reuse [terrain movement](../../../main_project/tests/terrain_play_cases.gd)
   and [installed interaction](../../../main_project/tests/exterior_area_cases.gd)
   helpers. The current `_inspect` expects a blocked activation. Preserve
   this negative with a genuinely unavailable entrance and add real successful
   entry, exit and re-entry. Cover a second exit where present, an obstructed
   landing, an invalid or ambiguous link, stale hit after unload and
   cancellation or replacement during preparation. Prove fail-closed behavior,
   release and a clean retry. Focus separately on the short live PH arch
   in both directions. Keep existing reset, corpse, loot and drop ownership.
3. After small checks, prove the stock walk from the PH exterior across
   the actual cell boundary to town under MOVE. Demonstrate the connected
   return path. Start at the arch or outdoors. Use an already positioned
   player for repeated door, seam, reverse approach, recovery and save checks.
   Record the continuous walk once for the relevant build. Independent
   **headless and rendered** checks may use shorter approaches for their
   respective claims. No artificial relocation within a claimed walk.
   Capture stock street, threshold, room, return and blocked feedback.
   Compare with DFU at like scale and check inputs, sounds and timing
   separately. Check visual and collision agreement by walking and aiming.
4. Load actual town and occupied building saves in separate fresh processes,
   interact immediately and exit. Include a changed required binding and
   verify rejection without losing the current session. Check location
   unload and return across a frame shift. Preserve the
   [terrain seam evidence](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence)
   and [discovery results](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md#exact-task-outputs)
   only for unaffected dependencies. The discovery writers beginning
   `ccb16` and `b2760` are installed examples. Copy `crossing.json` into
   a fresh disposable writer directory under `main_project/tests/.checks/`
   and extract the matching `fixture-user.zip` into its `user/` directory.
   Pass the new directory containing `crossing.json` to `-ReadRun`. Leave
   the old roots untouched. Revalidate changed schemas, terrain, content locks
   and route bindings before reuse.
   Batch fixes and repeat affected coverage only.

## Delivery and limits

Record supported stock coverage, changes to owner contracts, new selectors
and exact commands, input/version identities, run roots, measured costs,
expected and actual outcomes, invalidated evidence, failures, recovery,
unverified details and remaining providers. Include a short human route
with directions and a specific entrance, safe access conditions and a
nearby starting point. Link the evidence from the M3 plan and affected
cards. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) for this task's exact
inactive disposable roots, retaining compact evidence and unique inputs.
No historical storage inventory.

Keep [maps and World Map selection](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#local-maps-and-world-map),
[Fast Travel](../tasks/IMP-059.md#m3-fast-travel), [general population](../tasks/IMP-027.md),
services, broader quest and campaign integration, IMP-026 Increments 2–4
and [IMP-038](../tasks/IMP-038.md) with their later assignments. Give them
stable location, marker and layout inputs.

PH-25, comprehensive qualification, broad regression, performance,
platform and corpus sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**. Leave acceptance of
the assignment, parent tasks and M3 to the user.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace replaceable defaults from DATA through validation, publication,
terrain, LOC, movement, discovery, feedback and SAVE. Document a working
author example with stable identities, units, transforms, source guards,
door selection, return links, markers and unsupported cases.

In disposable roots activate a real installed addition or replacement and
a competing loose override. Show the winning change through walking,
inspection, actual transfer and cold continuation. Check compatible reuse
and changed-content rejection separately. Exercise a malformed or ambiguous
link, invalid terrain fit and stale candidate. Require precise diagnostics,
no leaked grants or interactions, and a usable prior valid publication.
Verify affected localized UI and the stock rendering independently.
Compare publication and live consumer growth. Keep content locks, trust
boundaries and existing modded hosts working.

Repair in-scope gaps, add maintained regression checks, rerun affected
consumers, presentation and restore cases, then finish the ledger and
cleanup. Report findings, fixes, remaining limitations and risks.
