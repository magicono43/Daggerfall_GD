# IMP-025 Increment 1 — World coordinates and floating origin

Implement the first [approved IMP-025 increment](../tasks/IMP-025.md#approved-exterior-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**. Use GDScript
in `main_project/`, [AGENTS.md](../../../AGENTS.md) and the
[implementation skill](../../../.agents/skills/implement-increment/SKILL.md).
Finish with the mod support review below. This assignment authorizes Increment 1
and its targeted checks when issued. Leave changes uncommitted.

## What counts as done after Privateer's Hold

**The user has changed the delivery standard for M3.** Finish the connections to
the systems players already use within this increment. A coordinate library,
standalone demonstration or passing fixture alone leaves the assignment unfinished.
The stock New Game → created character → PH and Load Game paths must both acquire
a working WORLD frame automatically. Regular movement must update geography.
When a shift is due, the player should keep moving, see the same scene, interact
with the same objects, save outside, load and use the arch to return.

**Keep testing short. Do not walk through all of PH.** Start outside for repeated
checks. Use a prepared exterior save or a small fixture with actual session,
collision, movement and interaction providers. Start beside the arch for the
crossing check. Shortcuts are for setup. Exercise the behavior under test through
the same code, inputs, gates and consumers as ordinary play. No player-facing test
menu, dedicated demo world as the only integration, or requirement to repeat the
creator for every case.

## Read first

Planning baseline `main` at `e754132`, 2026-12-22. Check HEAD, status, local
changes and the current callers before editing. Preserve concurrent work. The
[PH acceptance](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md) lifted the
hold. [M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md) closes IMP-024 and
satisfies the last [listed prerequisite](../DEPENDENCY_GRAPH.md#direct-task-prerequisites).
Keep the old M2 runner decision intact. See accepted
[IMP-010](../tasks/IMP-010.md), [012](../evidence/IMP-012-ACCEPTANCE-2026-11-25.md),
[013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md) and
[020](../evidence/IMP-020-ACCEPTANCE-2026-11-29.md) for the delivered boundaries.

- Read [WORLD-001](../../design/systems/WORLD/WORLD-001.md) and
  [WORLD-002](../../design/systems/WORLD/WORLD-002.md) including their linked
  decisions D01–02 and D01–03, [DATA-004](../../design/systems/DATA/DATA-004.md),
  MOVE-010/026/027, CORE-013 and approved
  [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–04 and 11. Follow approved decisions over review proposals.
- Check the [PH-21 delivery](../evidence/PH-21-CROSSING.md#delivered-boundary),
  [arrival contract](../../../main_project/scripts/world/ARRIVALS.md) and
  [route data](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md).
  For comparison only, under `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`
  see `Terrain/StreamingWorld.cs`, `Internal/PlayerGPS.cs`, `API/MapsFile.cs`,
  `Utility/FloatingOrigin.cs` and `Game/Serialization/SerializablePlayer.cs`.
  Our approved distance triggers and support preservation supersede DFU's pixel
  trigger, vertical constant and platform reset. Keep reference material,
  `base_data_files/` and external classic files read-only.

## Wire the live owners

Paths below start at [main_project/scripts/](../../../main_project/scripts/).

1. **Trace and compose the frame.** Follow [current entry](../../../main_project/scripts/session/M2_ENTRY.md),
   `session/m2_entry_provider.gd` and
   `session/native_local_provider.gd` through `world/local_session.gd`, placement
   and reveal. Trace `startup/startup_shell.gd::_physics_process` through
   `session/session_shell.gd::advance_calendar`, actor and projectile work,
   `ground.physics_step`, automap and presentation. Choose an explicit safe
   synchronization point. Cover committed movement and existing non-walking
   placement paths, including Recall where supported. Respect pause, simulation
   holds, replacement and teardown. WORLD owns origin and geography, MOVE owns
   accepted local pose and motion, LOC owns layouts, DATA supplies validated
   definitions and CORE owns scoped gates. Keep their identities coherent.

2. **Resolve real geography.** Extend `world/arrival_routes.gd` and its consumers.
   The forward/inverse helpers take a shift but live geography and crossing use
   zero today. Reuse [DATA's coordinate contract](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md#coordinate-and-sampling-handoff)
   and `data/layout_geometry_frame.gd`. Pin the version, axes, signs, precision,
   tolerances and inverse. Preserve `world-rmb-pixel-metres-v1` (6.4 m per tile,
   819.2 m per pixel, southwest tile origin, east/south offsets from northwest),
   classic latitude reversal, remainders and half-open bounds. Keep PH extent
   checks in authored space. Separate the general conversion from bounded routes.
   Recompute from the committed pose and matching origin with subpixel precision.
   Avoid accumulating per-frame deltas or storing a world-sized float vector.

   Derive pixel and political region from that same point through validated
   coverage. Distinguish a valid no-region cell, an authored site's region and
   invalid data. Resolve same-pixel sites by stable ID. Missing optional terrain
   yields unavailable classification. Reject stale, unsupported, nonfinite,
   out-of-domain or ambiguous required inputs explicitly.

3. **Publish at commit.** Indoor movement retains the site's anchor, including
   before the first crossing. Keep the return door separate. In
   `world/arrival_crossing.gd` preserve the previous committed view during
   provisional placement. Its existing `_frame` guards asynchronous preparation.
   Check spatial freshness as well. Publish the actual accepted landing, including a
   different pixel or region, only on success. Cancellation, failure, stale or
   duplicate completion must leave no false destination effects. Notify pixel
   and region changes once each only when changed, with complete context readable
   in callbacks. Keep `boundary_changed` for membership, distinct from shifts,
   initialization and restoration. Feed the real crossing, interaction and SAVE
   consumers. Expose the committed context for later streaming.

4. **Shift the active simulation together.** WORLD evaluates separate configurable
   horizontal and vertical distances at a safe physics boundary. Calibrate stock
   values, metric, safe deferral limits and recenter target against measured Godot
   precision, representative extents, supported speeds and collision. Leave
   margin and prevent oscillation. A pixel change alone never requests a shift.
   Identify which spaces can need shifting, including large interiors.

   Preflight all participants. Combine both axes into one translation. Apply
   `new_local = old_local + delta` once per point and compensate the origin so
   geography is invariant. Account for nested and independent roots. Scope by
   session, layout, frame and pose revision. Revalidate late work. Convert,
   recompute or reject stale queries. Ensure physics queries and interpolation
   see a consistent frame. Publish one shift with old/new frame identities and
   delta after commit. Preserve any real movement and crossings on that step.
   A pure shift spends no time, RNG, practice or movement effects.

   Resolve the bound-mechanism refusal and support reset in
   `move/ground_coordinator.gd::origin_shift` together with
   `move/placement_authority.gd::rebase_air`, which expects translated collision.
   Keep gate checks, authority and full capsule validation. Trace
   [air history](../../../main_project/scripts/move/AIR.md#pause-placement-origin-and-restore),
   [platforms](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md),
   `move/climbing.gd`, `move/npc_falls.gd` and `loc/mechanisms.gd`. Preserve
   rider contacts, climb attachments, velocities, orientation and absolute fall
   measurements for player and NPCs.

   Check LOC assembly, doors, actors and sensing, ground piles and targeting,
   [arrows](../PHYSICAL_ARCHERY_CONTRACT.md), active spells,
   [Recall](../MAGIC_TRAVERSAL_RECALL_CONTRACT.md), automap, camera, lights and
   audio. For each affected owner distinguish live points, vectors and durable
   layout-local facts. Adapt reads where appropriate. Preserve pending hits,
   object identity, relative positions and dormant records. Record actual
   participants and why any unaffected systems need no changes.

   Defer missing readiness only while the intact frame is demonstrably safe.
   Retry at a safe boundary. Retire superseded work. On exhausted margin or
   uncertain partial application, suspend affected simulation and enter CORE
   recovery. Never expose mixed frames to gameplay, rendering or capture.

5. **Carry it through native SAVE.** Review `world/local_session.gd` revision,
   capture, link checks and reconstruction. Geography currently depends on
   traversal for capture and the inverse assumes zero shift. Join
   `move/native_persistence.gd` and `save/capture_coordinator.gd` under the
   [owner](../SAVE_NATIVE_OWNER_CONTRACT.md), [capture](../SAVE_CAPTURE_FORMAT_CONTRACT.md),
   [preflight](../SAVE_PREFLIGHT_CONTRACT.md), [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md)
   and [completion](../SAVE_COMPLETION_CONTRACT.md) contracts. Capture a coherent
   settled pose, origin or reconstructible equivalent, conversion, anchor,
   return references and supported owner state. Validate agreement before
   replacement. Preserve the running session on preflight refusal. Restore into
   a fresh coherent frame before reveal without replaying events or impacts.
   Retain existing save restrictions. Document compatibility with current
   unshifted saves. Follow [state lifetime](../STATE_LIFETIME_POLICY.md) for
   each record's owner, purpose, consumers and release. Keep current facts and
   essential pending work only. No shift ledger or saved runtime callbacks.

## Cost check before editing and after integration

Use [architectural performance guidance](../PERFORMANCE_ENGINEERING.md).
Compare viable approaches such as shared transformed roots with explicit
independent participants versus owner-managed translations. Measure idle and
moving physics ticks, shift cost and visible hitch risk. Keep ordinary reads
narrow. Avoid per-tick file sampling, whole geography/index copies, actor scans
and repeated projection rebuilds. Bind caches to the right content and frame
lifetimes. Compare one larger active population or object count separately.
Protect collision, event counts and relative geometry.

For the shared physics path use a compatible retained baseline or this short
[fixed comparison](../PERFORMANCE_ENGINEERING.md#compare-a-fixed-course) from
the repository root. Match engine, stock inputs, import cache state, isolated
storage, pacing and capture. These 256 scripted ticks after setup have zero
extra warmup. They check gameplay and RNG. Measure the new exterior path
directly with the short fixture as well.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -CapturePerformance
# Set $before to the exact printed main_project/tests/.runs/ph-population-headless-<id> directory.
# After implementation use the same settings.
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -CapturePerformance -BaselineRun $before
# Set $after to the second printed directory. Offline comparison takes two files.
& ./main_project/tools/compare_performance.ps1 -Baseline "$before/performance-combat-profile.json" -Candidate "$after/performance-combat-profile.json"
```

If shipped DATA domains, resources or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile the inventory and repeat after corrections as required.

## Focused evidence, shortest useful setup

Use disposable storage, controlled input, seed and clock. Add small selectable
stages to maintained tests. Smoke-check setup first. Stop dependent assertions
on a bad fixture, isolate failures and batch repairs before repeating affected
integration checks. **Skip the `journey` and `corridor` routes.** Do not use
longer navigation to reach a state that can be staged directly.

- **Coordinate and failure cases.** Extend [arrival data](../../../main_project/tests/ph_arrival_data.gd)
  and [air cases](../../../main_project/tests/air_boundary_cases.gd) where useful.
  Use a small known exterior with real collision, anchors, stable identities and
  cell edges. Check fractional slow/fast movement, exact edges both ways, inverse
  and repeated shifts, same-pixel sites, no region and missing terrain. Separate
  a crossing without shift, stationary shift, same-pixel shift and simultaneous
  horizontal/vertical shift with a real crossing. Assert event counts, payloads
  and readable state. Cover duplicate identity, safe retry, stale frame,
  cancellation, excessive displacement and partial failure. Use controlled
  destinations for cross-region exits beyond PH's actual footprint.
- **Ordinary movement outdoors.** Prefer loading a compatible exterior generation
  directly. Otherwise prepare one beside the arch using the validated source
  approach in [ph_crossing_cases.gd](../../../main_project/tests/ph_crossing_cases.gd)
  and the actual exit. In [verify_ph_crossing.ps1](../../../main_project/tools/verify_ph_crossing.ps1),
  `-Mode headless -Focus smoke` stops after aiming at the arch. For the outdoor
  fixture, adapt the `-Focus writer` and `-Focus outside -ReadRun $writerRoot`
  stages to save just the required state and start the reader there. The existing
  reader re-enters the dungeon, so exercise the exterior **before** that step.
  Reuse compatible setup across retries. Check stock wiring. Use a disposable validated
  low-distance override to make walking trigger a nonzero shift in the small
  clearing. A direct shift call cannot establish automatic activation. Compare
  world displacement against real movement and verify a live interaction, such
  as targeting the same dropped item across the shift.
- **Save and return.** Save the shifted exterior through normal controls, load
  in a fresh process, move, interact and enter the actual doorway. Verify the
  character, gear, visit rules, anchor, support and return mapping. Exercise
  inconsistent pose/geography rejection and stale pre-load callbacks. Test a
  short delayed or rejected exit with no destination events. Confirm the fresh
  interior before the first exit through the normal composition, using a prepared
  character at the creation handoff if convenient. Reuse unaffected
  [created-entry evidence](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md#focused-verification)
  (base `21f3ecc`) and [career checks](../evidence/PH-22-CAREER-TRAITS-2026-12-21.md#focused-verification)
  (`7ddd002`). If the creator join changes, the [created-exit case](../../../main_project/tests/created_entry_cases.gd)
  uses a controlled final approach. Run it with
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-exit`.
  Earlier [arrival checks](../evidence/PH-21-ARRIVAL-DATA-2026-12-20.md#focused-headless-checks)
  (`1f88ccbd`) cover conversion and overrides. Live rebase and shifted restore
  need new evidence.
- **Physical continuity.** Place small fixtures directly at a working lift,
  ledge or climb surface and in a projectile's path as needed. Use the actual
  providers. Compare shifted and unshifted support, falling, climbing, collision
  and in-flight delivery. Check for a lost or doubled hit, arrow, cue or award.
  Run independent focused headless and rendered checks. Inspect frames around
  the shift for camera jumps, jitter, blank frames and interpolation trails.
  Include a short human check starting outdoors, with an opt-in bounded trace
  showing frame, delta, pose, geography and events. No permanent HUD changes.
  Follow AGENTS.md Default UI fidelity for any affected presentation.

## Scope and delivery

Keep general residency, activation and teleport orchestration for Increment 2,
bounds, membership rules and nearby queries for Increment 3. Preserve the
existing PH crossing now. Leave discovery and loose world persistence to
IMP-026, real terrain windows and seam readiness to IMP-057, and broader
campaign work to its owners. Record unavailable future integrations separately.
A missing connection to a shipped participant remains an open Increment 1 issue.

Update the task, affected contracts and compact evidence with commands, actual
build and input identities, tested limits, results, retained evidence and its
limits, costs, exact run roots, player check and remaining issues. Follow
[cleanup policy](../RUN_ARTIFACT_CLEANUP.md) for this task's outputs only.
Report implementation and verification separately from user acceptance.
Leave IMP-025 and M3 open. PH-25, comprehensive checkpoints, broad sweeps
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**. No commit, push or branch change.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
This assignment includes repairing in-scope findings and repeating affected
checks before reporting. Make the supported thresholds and tuning replaceable
through the approved DATA/mod pipeline while retaining owner safety limits.

1. Trace stock → ordered installed packages → captured loose override through
   validation, atomic publication, content lock, WORLD lookup and actual
   automatic shift. Demonstrate earlier or later activation for the same short
   walk with invariant geography. Verify an overridden site or anchor through
   placement, region resolution and the SAVE compatibility decision.
2. Check stable IDs, units, provenance, cache invalidation, conflicting edits
   and invalid references or unsafe/nonfinite settings. Reject invalid data
   atomically. Verify recovery identifies the responsible edit and preserves
   a later unrelated valid change. Prevent overrides bypassing MOVE, CORE or
   physics safety. Avoid new unrestricted scripting interfaces.
3. Document the supported fields, units, limits and a minimal working override.
   End the report with findings by impact, evidence from real consumers, fixes,
   affected rechecks, limitations and remaining mod support risks.
