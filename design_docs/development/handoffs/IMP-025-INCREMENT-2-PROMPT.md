# IMP-025 Increment 2 — Residency and exterior activation

Implement **Increment 2** of [IMP-025](../tasks/IMP-025.md#approved-exterior-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**. Use GDScript in
`main_project/`. Follow [AGENTS.md](../../../AGENTS.md) and the
[implementation skill](../../../.agents/skills/implement-increment/SKILL.md).
When issued, this assignment authorizes this increment, proportionate targeted
checks and the closing mod support review with in-scope repairs. Leave changes
uncommitted.

## Player outcome and delivery standard

**Finish the integration in this increment.** The same WORLD readiness rules
must govern ordinary New Game with a created character, the actual PH exit and
return, outdoor movement, supported teleports and native Load Game. A player
can walk through ready space without a pause. If the next step needs unfinished
collision or gameplay content, the player waits safely with brief feedback,
then continues from the same place. An arrival succeeds once the player can
occupy the intended destination and its required surroundings work.

**Use the shortest meaningful tests. No full PH walkthrough.** Start outdoors
for repeat work, at the arch for a doorway, or one step from a controlled seam.
Use a prepared character or compatible native generation. Fixtures may supply
small authored areas, initial poses, delayed work and failures. Keep the real
session, DATA publication, WORLD decisions, LOC geometry, MOVE physics,
interaction, UI and SAVE paths for the behavior being proved. A test-only
provider, helper returning ready, or separate scene cannot establish delivery.
Do not reintroduce Explore, Survey, debug menus or a second game loop.

## Baseline and authority

Reviewed clean `main` at `c315944` on 2026-12-22. The user **accepted
[Increment 1](../evidence/IMP-025-1-ORIGIN-2026-12-22.md)**. Recheck HEAD,
working changes and current interfaces before editing. Preserve user work.
[M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md) closed IMP-024 and
cleared the final [dependency](../DEPENDENCY_GRAPH.md#direct-task-prerequisites).
The accepted [DATA](../tasks/IMP-010.md), [movement](../evidence/IMP-012-ACCEPTANCE-2026-11-25.md),
[layout and placement](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md) and
[actor](../evidence/IMP-020-ACCEPTANCE-2026-11-29.md) work supplies real providers.
Keep M2's runner decision intact.

- Read [WORLD-003](../../design/systems/WORLD/WORLD-003.md) D01–03,
  [WORLD-004](../../design/systems/WORLD/WORLD-004.md) D01–03 and
  [WORLD-006](../../design/systems/WORLD/WORLD-006.md) D01–04, including
  their linked decisions and acceptance criteria. Apply WORLD-001/002,
  [DATA-004](../../design/systems/DATA/DATA-004.md), CORE-005/011/013,
  [MOVE-026](../../design/systems/MOVE/MOVE-026.md),
  [MOVE-027](../../design/systems/MOVE/MOVE-027.md) and approved
  [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–05, 10 and 11. Architecture review proposals retain their status.
- Read [current frame and arrivals](../../../main_project/scripts/world/ARRIVALS.md),
  [PH doorway definitions](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md),
  [location assembly](../../../main_project/scripts/loc/LOCATION_ASSEMBLY.md),
  [building links](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md),
  [dungeon markers](../../../main_project/scripts/loc/DUNGEON_MARKERS.md) and
  [placement](../../../main_project/scripts/move/PLACEMENT.md).
  Keep `reference_material/`, `base_data_files/` and external classic data read-only.

## Implementation

Paths in this section start at [main_project/scripts/](../../../main_project/scripts/).
Trace the whole caller chain and measure the baseline below before editing.

### 1. Connect current entry, crossing and restore

- Follow `session/m2_entry_provider.gd` preflight and initialization,
  `session/native_local_provider.gd` completion and `world/local_session.gd`.
  Today WORLD has one current layout ticket and a provisional source.
  `world/spatial_frame.gd` initializes from door-linked layouts. General
  exteriors need a validated frame even without a dungeon entrance. Preserve
  the north-facing opening, independent return door, indoor anchor and exact
  exterior pose. Keep legacy local-only rooms within their documented limits.
- Extend `world/arrival_crossing.gd` and `world/local_arrival.gd` through the
  stock composition. The current factory advances one LOC request. Its
  assignment counter and delayed test provider alone cannot protect an active
  neighborhood. Reuse `session/session_lifecycle.gd` admission, layout ownership,
  `session/session_gates.gd` and `session/session_shell.gd` reveal and recovery.
  Preserve each enclosing entry/load ticket and exclusive live transition.
- Track destination resolution, required area coverage, registered collision,
  gameplay dependencies, MOVE placement, commit and control release separately.
  Carry matching session, operation, assignment, content and layout versions,
  spatial frame and source access/pose through each handoff. Validate again
  after yields and at publication. Invalidate stale, cancelled and duplicate
  results, including immediate callbacks. Retire only the matching work and
  release only its holds. Preserve unrelated pauses. Preparation and optional
  scenery cannot announce arrival or enable control.

### 2. Maintain the playable area

- WORLD derives demand from placement intent or the committed position and
  anticipated swept reach. Prepare nearby work before it is needed. Prioritize
  the latest demand, reuse compatible work and bound retained resources by
  useful lifetime. Separate required collision, doors, interactions, actors,
  triggers, volumes and paths from optional dressing. Validate registration in
  the current physics space. Keep needed geometry alive for riders, moving
  actors, projectiles and unfinished deliveries. Rebase all resident roots
  exactly once and revalidate or discard old-frame preparations.
- Trace `startup/startup_shell.gd::_physics_process`. Calendar, actors and flights
  can run before `move/ground_coordinator.gd::physics_step` and the post-step
  WORLD update. Check required coverage **before** an unsafe query or movement.
  A pixel-change listener alone is too late. Allow motion inside ready space.
  When blocked, preserve the last safe pose, support, velocity, fall history,
  traversal, pending impacts and owed movement consequences. Ensure preparation
  can progress under the hold. Resume only with current coverage. No loading-time
  ticks, invented contacts, double billing, forced landing or synthetic crossing.
- Keep WORLD-001/002 as the sole source of committed geography and origin
  changes. A rebase, activation, cancelled move or native reconstruction creates
  no travel, membership, discovery or reward. Preserve real crossings exactly
  once even when activation and an origin shift coincide.

### 3. Activate locations and independent features

- Use [validated geography](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md),
  `data/geography_inputs.gd`, `data/layout_inputs.gd` and
  `data/dungeon_crossings.gd`. Index authored placement and coverage by stable
  identity. One pixel can contain several locations, including identical names,
  and independently placed features with no location record. No fixed count
  cap, first-match fallback or fabricated town. Return candidates or explicit
  ambiguity. Use scoped location, building, occurrence, entrance and return IDs.
  Keep authored membership separate from political region.
- Extend `loc/location_assembly.gd` and `loc/dungeon_assembly.gd` deliberately.
  Today's reversible activation detaches the prior root. Retain usable space
  when loading or retiring neighbors. Support **two independently active sites
  in one pixel plus a collision-bearing feature**. A definition from
  `building_definition` can exist before the live door, actor or navigation path.
  Bind live queries to their exact activation. Missing geometry is never empty
  traversable space. Test one site remaining usable while another is unfinished.
- On unload close affected interactions, invalidate handles, settle or protect
  owner obligations, then release representations. Rebuild from effective
  content and durable state before exposing targets. Preserve `world/ground_piles.gd`,
  ITEM custody and outdoor expiry, and `world/dungeon_visit.gd` departure,
  rollback and return rules. The current doorway schema guards one paired
  disposition. Keep it scoped to the correct site. Never spend another site's
  pending reset or route ordinary residency changes through dungeon reset.
  Extend guards and SAVE together wherever new supported transitions require it.

### 4. Deliver one arrival outcome

- Use one production arrival contract for already-ready and deferred destinations.
  Allow immediate validation when possible. Keep the source view committed
  during preparation. Check route authority, access, placement intent and
  content again at commit. Handle rapid repeat input, conflicting operations,
  timeout, cancellation, reassignment and teardown. Preserve the PH arch's
  actual hit, guarded static planes, opening versus ordinary Start, doorway
  mapping and return through [LOC's linked marker](../../../main_project/scripts/loc/DUNGEON_MARKERS.md#owner-api-and-lifetime).
- Specific coordinates, a named door and a Recall anchor permit only their own
  target and allowed local corrections. General location routes use the authored
  default or explicit approach-side policy. Define the no-hint case. Only a
  general route may try its ordered authored backups after a missing or
  unplaceable candidate. Recheck access for each. Revocation ends the request.
  Never bypass a barrier or substitute pixel origin, nearest door or random spawn.
- MOVE validates exact pose first, then declared bounded corrections in order.
  Check the full current shape, correction path, support or volume, facing,
  attachments and destination movement policy. Revalidate against live collision
  after staging. Publish the actual accepted pose, context and frame together,
  then one terminal result with exact, corrected or backup provenance. Refusal
  or cancellation restores a valid source. If the source is lost or commit
  becomes uncertain, keep simulation covered and use explicit CORE recovery.
- Wire the real [Recall choice](../../../main_project/scripts/magic/recall.gd)
  and `move/placement_authority.gd::recall_arrival` into these checks for
  supported destinations. Follow the [Recall contract](../MAGIC_TRAVERSAL_RECALL_CONTRACT.md#recall-interaction-and-placement).
  MAGIC keeps payment, recovery, anchor identity and consumption policy. Consume
  only on success when configured. Failed arrival retains the anchor. Preserve
  the current explicit unsupported result where destination owners are absent.
  Also exercise successful and refused coordinate and general teleports through
  the production request with an authorized test caller where a route owner is
  still future work. WORLD adds no fare, journey time or second source effect.

### 5. Cover persistence and feedback

- Follow [owner records](../SAVE_NATIVE_OWNER_CONTRACT.md), [capture](../SAVE_CAPTURE_FORMAT_CONTRACT.md),
  [preflight](../SAVE_PREFLIGHT_CONTRACT.md), [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md)
  and [completion](../SAVE_COMPLETION_CONTRACT.md). Block ordinary saves during
  unresolved entry or arrival. For a streaming wait apply existing coherent
  capture and hold rules and explain refusal. Persist stable committed facts,
  owner state and supported unfinished work. Rebuild demand, collision, origin,
  dependencies and live bindings before reveal. Preserve saved-pose semantics,
  preflight refusal with the running session intact, and post-replacement recovery.
  No replay of entry, travel, charges, consumption or reset on load.
  Document each record's owner, purpose, consumers and release under
  [state lifetime](../STATE_LIFETIME_POLICY.md). No saved scene handles, pending
  jobs, activation histories or long-lived completion receipts.
- Follow **Default UI fidelity** for brief localized loading, failure and recovery
  feedback. Trace the pinned DFU `Assets/Scripts/Terrain/StreamingWorld.cs`
  (`ReadyCheck`, `InitWorld`, location updates, teleport and placement) and
  `Assets/Scripts/Game/PlayerEnterExit.cs` transitions under
  `reference_material/daggerfall-unity-1.1.1-cve-2025/`. Use the nearest existing
  presentation pattern where DFU differs. Keep the current crossing cover,
  fade, input consumption and supported cancellation. Check the first playable
  frame, focus, feedback timing and dismissal against stock. Ready ordinary
  movement needs no loading flash.

## Performance and focused verification

Use [architectural performance guidance](../PERFORMANCE_ENGINEERING.md). Before
editing compare viable ways to extend the single staged root, including
independently prepared areas versus rebuilding the active neighborhood. Measure
idle and moving per-tick cost, activation latency and the longest blocked frame.
Protect motion, targeting and once-only outcomes. Use narrow ticketed reads.
`GeographyInputs.search` currently copies the index. Keep catalog copies,
disk reads and whole-scene scans out of ordinary ticks. Measure growth separately
with more same-pixel definitions and then more live dependencies. Check resource
release after repeated unloading. Record tradeoffs and unmeasured risks.

Use [Increment 1's evidence](../evidence/IMP-025-1-ORIGIN-2026-12-22.md#calibration-and-cost)
where inputs and behavior still match. It used Godot 4.7.2 `ed1daf0bf` on
Windows, work over `e754132` delivered as `c315944`. The short stock baseline is
`main_project/tests/.checks/ph-crossing-headless-8c8b0459d8d14c76bd966f810b64719d/origin-stock-result.json`.
The bounded `physics_usec` observer recorded 32 idle and 29 walking ticks,
averaging 3.240 and 3.291 ms. Match stock DATA, fixed zero seed, opening clock,
60 FPS cap, project import cache state, fresh isolated storage and observer.
Compare the same movement and pile hit. Use the crossing phase observer for
arrival latency. Take a fresh pre-edit baseline if the retained one cannot
answer the question.

Pick only relevant PowerShell selectors from the repository root. Extend the
short stages where they already reach the right boundary. Each `outside`
reader writes its report in the writer directory. Use a task-owned copy for
retained saves and keep independent modes in separate roots.

```powershell
$cross = './main_project/tools/verify_ph_crossing.ps1'
& $cross -Mode headless -Focus origin-stock
& ./main_project/tools/verify_ph_arrival_data.ps1 -Mode headless -Stage neighbors
& ./main_project/tools/verify_ph_arrival_data.ps1 -Mode headless -Stage delayed
# Create a shifted exterior save once if needed. Set $writer to its exact printed .checks directory.
& $cross -Mode headless -Focus origin
& $cross -Mode headless -Focus outside -ReadRun $writer
& $cross -Mode headless -Focus origin-reload -ReadRun $writer
```

For changes affecting shared physics scheduling, use the
[fixed comparison](../PERFORMANCE_ENGINEERING.md#compare-a-fixed-course) if relevant.
The retained stock headless 256-tick, 42-actor trace with no extra warmup is
`main_project/tests/.runs/ph-population-headless-60c26e8887224c4f8ecc5596d2dbe540`.
Match `-Focus performance-combat -CapturePerformance`. Pass the compatible
**directory** to `-BaselineRun`, then the two `performance-combat-profile.json`
**files** to the offline comparison. Verify gameplay and RNG. If shipped DATA
domains, resources or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta and recheck corrections.

### Acceptance checks

1. Smoke-check fixture publication, placement and collision first. Fail fast.
   Reuse [neighbor setup](../../../main_project/tests/ph_neighbor_crossing.gd)
   and [building fixtures](../../../main_project/tests/location_doorway_cases.gd).
   The existing delayed case selects one alternate site. Add live concurrent
   areas and feature dependencies. Keep unavailable terrain providers explicit.
2. At a short seam, show ready passage, an unfinished path with feedback,
   preservation and resume, then required failure and recovery. Exercise
   reversal, a moving support or falling actor and an in-flight delivery.
   Retire A while pending, admit B, then deliver A's old result twice.
   Prove no stale geometry, placement, publication or release of B's gates.
   Include a real rebase and a coherent crossing.
3. Check ready and delayed arrivals, exact and corrected placement, blocked
   specific targets, ordered general backups, revoked access and duplicate
   completion. Use real Recall success and failure. Check the original source
   on cancellation and explicit recovery after source loss.
4. Use [the short crossing](../../../main_project/tests/ph_crossing_cases.gd)
   and [outdoor reader](../../../main_project/tests/world_origin_cases.gd).
   Confirm fresh character entry, actual door exit, usable exterior, a live
   interaction, save and fresh-process load outside, movement and actual return.
   Split at the saved generation. Check correct site, gear, visit and pile across
   retirement and reactivation, plus incompatible load refusal. Use the
   controlled arch approach for affected entry checks. Skip `journey` and
   `corridor`. Reuse unaffected creator evidence and valid saves. The previous
   shifted writer/reader passed 73/62 checks headless and 77/71 rendered.
   Those results predate multiple live areas and streaming holds.
5. Run focused independent headless and rendered checks. Inspect the waiting,
   resume and first revealed frames and controls. For a short human check,
   adapt `& $cross -Mode rendered -Focus origin-view -ReadRun $renderedWriter`
   with a disposable delay option. It already starts outdoors from a copied
   rendered save. Place the test edge a few steps away. Walk to the edge,
   wait for the path to open, aim at the pile and use the arch. Isolate failures,
   batch repairs and repeat only affected checks. Record exact build, content,
   configuration, fixture and run identities, expected/actual outcomes and
   evidence reused with limits. No automatic reruns for unrelated edits.

## Boundaries and delivery

Leave general location bounds/events and proximity queries for Increment 3.
[IMP-057](../tasks/IMP-057.md) owns terrain windows, generation jobs and real
seam qualification. Use bounded authored geometry for the contract now.
[IMP-026](../tasks/IMP-026.md) owns discovery and wider loose-world persistence,
[IMP-027](../tasks/IMP-027.md) civilian systems, and
[IMP-040](../tasks/IMP-040.md) full cross-location Recall. Do not add guild
services, campaign content or an open-world travel UI. Identify any missing
connection to a currently shipped system as unfinished work.

Update the task, affected contracts and compact evidence. Report the files,
player check, costs, outstanding real-provider gates and limitations. Follow
[cleanup policy](../RUN_ARTIFACT_CLEANUP.md) for this task's exact output roots
only. Leave user acceptance, Increment 3, IMP-025 and M3 open. PH-25, comprehensive
verification, broad sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. No commits or pushes.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Repair in-scope findings and repeat affected checks before reporting.

- Trace shipped definitions, ordered installed packages and captured loose
  overrides through validation, deterministic publication, locks, lookup,
  activation, physical interaction and native compatibility. Document supported
  fields, units, provenance, safe limits and a minimal working example.
- Install two distinct, same-named towns in one pixel and a separate feature
  with required collision. Reorder declarations. Change one arrival or backup
  with a later override. Demonstrate the selected live landing, unchanged other
  site, gated path, independent retirement and correct restored identities.
- Reject broken references, duplicate IDs, unsafe placement or stale bindings
  atomically. Confirm diagnostics identify the responsible edit and recovery
  preserves a later unrelated valid change. Check cache freshness and owner
  access guards. End the report with findings by impact, fixes, actual consumer
  evidence, focused rechecks and remaining mod support risks.
