# PH performance 10 — NPC movement and collision after the automap changes

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this assignment,
**investigate, implement and measure a second pass on NPC movement and
collision in Privateer's Hold at 60 Hz**. Deliver working changes for review.

The user welcomes a substantial internal redesign if it buys meaningful gains
with similar behavior. Choose the design from measurements. Aim to reduce
both spikes during pursuit and the recurring cost of ordinary movement.
Preserve approved mechanics, mod support and native continuation. An
implementation that merely does less gameplay work misses the objective.

## Start from the current game

Preparation observed clean HEAD `d635cf9` after point 9. Recheck history,
status, inputs and actual callers. Preserve later work. This is a focused
[IMP-020](../tasks/IMP-020.md) follow-up. Read the applicable NPC-011,
[NPC-013](../../design/systems/NPC/NPC-013.md), NPC-014/015 and COMBAT-015/016
rules linked there, [approved GAD-01–07 and 09–12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
[NPC movement](../NPC_MOVEMENT_CONTRACT.md), [relevance](../NPC_RELEVANCE_CONTRACT.md#phase-and-continuation),
[state lifetime](../STATE_LIFETIME_POLICY.md) and
[encounter persistence](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md).

- [Point 2](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md) already
  narrowed first-fragment pose, profile and environment reads. Preserve the
  qualified direct path and waiting shortcuts. Its controlled counts show
  repeated physical admissions during fallback. Remeasure on today's code.
- [Point 8](../evidence/PH-PHYSICS-RATE-2026-12-12.md) explains keeping
  60 Hz. Retain points 1–7, including ordered late work, shared sensory
  rays, validation, HUD, CPU billboards and [staggered checks](../evidence/PH-NPC-STAGGERING-2026-12-12.md).
  The older synchronized 44-check traces are obsolete as stock controls.
- Keep [point 9](../evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md#measurements)
  active. It reduced map p99 from 4.943 to 1.053 ms. Its final two rendered
  chases pooled to 52.68 FPS, 12.700 ms mean physics and 34.826 ms frame
  p99. **27 of 38** callbacks over 1/60 s also spent over 5 ms in movement.

## Where to investigate first

Reanalysis of point 9's two final `natural-frames.json` files under
`main_project/tests/.runs/ph-population-rendered-<ID>/`, 1,200 ticks each.
IDs `f24d1bb361174690a0f88e71adeeabe7` and `0f58e3e5b28f4934b7b70704b839dca2`,
SHA-256 prefixes `26a28946dcd8d791` and `43d46baedf551a21`.
Movement mean / median / p95 / p99 / worst was
**3.288 / 3.175 / 4.316 / 6.290 / 9.207 ms**.

| Actor result and tactic | Updates | Mean ms per update | Contribution per physics tick (ms) |
| --- | ---: | ---: | ---: |
| moved / approach | 8,045 | 0.555 | 1.860 |
| moved / detour | 2,311 | 0.622 | 0.599 |
| pursuit_stopped | 5,232 | 0.182 | 0.397 |
| blocked_wait | 27 | 2.621 | 0.029 |

Each contribution divides the group's summed actor time by all 2,400 ticks.
The table omits other tactics and phase overhead. Join `physics[].ai.movement`
to `physics[].tactics` by actor in the same tick.
Of 74 successful actor updates over 2 ms, all were labeled `detour`.
Of 92 detours after a different tactic, 67 exceeded 2 ms, averaging
2.402 ms across the 92. Of 2,218 consecutive detour updates, seven exceeded
2 ms, averaging 0.549 ms across the group. Exclude the first tick of
each run from this transition comparison. One detour had no predecessor.

**Test whether choosing a new route accounts for the peaks.** The final
tactic cannot tell you whether the actor searched, refreshed a route,
followed it or recovered from a failed first attempt. Confirm actual
branches before changing them. Ordinary approaches consume the most total
time. Measure them separately even if the detour spikes disappear.

## Implementation

Paths below start at `main_project/`. Trace these calls and their providers.

1. In `scripts/npc/movement.gd`, follow `advance` → `_advance_actor` →
   `_try_direct`, then failed direct travel, temporary clearance, doors,
   optional provider routes, ordered local probes, chosen step and commit.
   Count candidates attempted before success/exhaustion, deflections,
   rejections by reason, retained-route following and retries. Track time
   separately for successful detours, failed searches and clear movement.
2. In `scripts/move/actor_placement.gd`, inspect `_motion_context`,
   `probe_motion`, `_probe_body_motion`, `_nearby_bodies`,
   `try_advance_actor`, `advance_actor`, `_commit_motion` and `release_motion`.
   Use existing `measure_motion` / `motion_costs` and add focused counters
   where needed. Trace `scripts/move/actor_motor.gd` into the single
   `scripts/move/npc_kinematic_motor.gd` implementation. Separate owner and player reads,
   occupancy, initial overlap, sweeps, support, stair/slide recovery, floor
   following and actual commit. Include LOC and M2 environment/media costs.
3. Consider sharing admission, initial support, query scratch or broad-phase
   candidates across **one uninterrupted stock search** when provably valid.
   Investigate whether a failed direct move or a successful fallback repeats
   work. A long candidate route and the short performed step can differ.
   Count exact probes before bypassing any. Also test cheaper steady travel
   through the existing atomic path. These are hypotheses. Keep the simplest
   measured improvement. Remove losing prototypes and intrusive timers.

Keep one authoritative MOVE motor, live full-capsule contacts and ordered
commits. Each actor must see earlier actors' current positions in the same
packet. Preserve player and NPC occupancy, actual swept paths, support and
drop limits, shape and clearance restoration, loaded and media bounds,
door priority, wall deflection, contact effects and failure classification.
A rejected plan changes no pose, heading or sequence. Invalidate borrowed
facts on callbacks, changed actor/shape, stale bindings, moving geometry,
commit or a later fragment. No cross-tick collision cache or AV pose proof.

Preserve resolved DATA, custom pathfinding and provider call order, monitored
failure, detached requests, deterministic candidate order, targeting, turns,
retry deadlines, interruptions, impulses and RNG. Check
`scripts/session/m2_encounter_facts.gd` and `scripts/loc/dungeon_assembly.gd`.
Keep the general path available outside proven stock conditions. Preserve
movement-time selection and late obligations. Keep accurate owner, consumer
and release conditions for any new scratch. Exact retry must never move or
deliver contact twice. Keep settled full-height capture, rejection of
unfinished work and reconstruction without replay. No new SAVE fields.

## Prove the result

Use isolated disposable storage and logs. Stop dependent assertions on failed
setup. Run only the focused checks implicated by the change, independently
headless and rendered. Keep timing runs free of competing work. Commands
below run from repository root.

1. Before production edits, smoke-test `tests/npc_movement_pipeline_cases.gd`
   and append `-SetupOnly` to the **rendered** command below. Capture a
   successful fixed five-rat control and an unprofiled 60 Hz baseline.
   The fixed course uses 720 ticks and records MOVE counters. Inspect
   `tests/ph_rat_kiting_cases.gd` and `tests/ph_rat_frame_cases.gd` to
   distinguish fixed simulation from draw-driven timing.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -TimeoutSeconds 360
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

2. Add a short maintained reproducer at the boundary doing excess work.
   Exercise a clear approach, first failure with a later viable candidate,
   route following, exhaustion, first due retry and same-tick obstruction
   by another actor. Assert the selected route, actual travel, heading,
   sequence, rejection, retry and exact work avoided. Retain negative cases
   for callback invalidation and unsupported paths. Select applicable cases
   from `tests/npc_direct_motion_cases.gd`, `npc_motion_admission_cases.gd`,
   `npc_occupancy_index_cases.gd`, `npc_native_kernel_cases.gd` and
   `npc_contact_precision_cases.gd`. Include a focused real door, stair or
   flight case when that path changes. Preserve existing physical assertions.
3. Repeat fixed kiting with `-BaselineRun` and the successful pre-edit root.
   Compare exact poses, tracks, combat, RNG and settled activity. Also compare
   tactics and outcomes in `observations.kiting.samples[].results` separately
   from the hashed trace. Isolate any pre-existing control failure before
   drawing conclusions from that comparison.
   Check the following staggered controls and separate-process continuation
   when their inputs are compatible. The point 7 stock and independent
   traces have SHA prefixes `2ebeddc40b281b99` and `3d48dd66050e2517`.
   The mixed writer archive prefix is `c68ed28d27a5b84a`. Verify current
   inputs before editing. If stale or unavailable, capture equivalent
   controls without `-BaselineRun` and use a fresh successful headless
   `-Focus relevance-writer -SchedulingOnly` when writer inputs change.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-3f687811dea64a5fac5cc309b47aa8fc
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-mod -SchedulingOnly -IndependentCadence -BaselineRun main_project/tests/.runs/ph-population-headless-24b15ad4532e496fb562091a566ebbdf
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-30ea4a48237c45d088274022ab628ffe
```

   Preserve `tests/ph_population_relevance_cases.gd` checks of restored
   movement, bindings, clocks, first step and release. Investigate any
   mismatch. Keep the separate full writer's opening/acoustic issues and
   full reader's motion profile-cache issue open. Never weaken a comparator.
4. Repeat the natural chase after changes with the same engine, flat room,
   45 residents, five active pursuers, full AI, HUD and sprites, input,
   seeds, resolution, VSync and instrumentation. Compare travel, actor
   counts and costs, first versus continuing detours, movement over 5 ms,
   physics over 1/60 s and their overlap. Report movement, callback and
   frame mean, median, p95, p99, worst, multi-step draws and FPS. Separate
   profiler/counter results from natural timings. Account for changed
   workload, observer overhead and cost shifted to other phases. Repeat
   matched runs if variance could change adoption. No invented FPS target.

## Handback

Keep changes with defensible cost savings and matching behavior. If a more
invasive proposal needs a gameplay or architecture decision, explain the
measured tradeoff and leave that change out pending user direction.
Update IMP-020, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
affected contracts and a compact evidence ledger with changed files, run
identities, before/after results, reuse limits and remaining issues. Include
a short player check for circling pursuers, a blocked doorway and resumed
movement. Preserve prior acceptance and open joint, human and milestone gates.

Keep GDScript and the approved native split. Leave unrelated sensing, player
movement, combat scheduling, automap and rendering changes for later. No
rate changes, thinning actors, retuning probes, altering reference/classic
data or disabling features. Clean only exact new inactive task-owned roots
under AGENTS.md. Leave changes uncommitted for GitHub Desktop. No delegation
or Git history changes. Preparing this prompt starts no tests or implementation.
Comprehensive verification, broad sweeps and Windows exports remain
**deferred, awaiting explicit user instruction and authorization**.
