# PH performance 2 — NPC movement pipeline at 60 Hz

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md` and use the repository's implement-increment workflow. Give the
required EST times and estimate. When the user issues this assignment,
**redesign, implement and measure NPC movement preparation** in Privateer's
Hold. The user is open to substantial internal changes. Keep production and
diagnostic physics at **60 Hz**. Preserve gameplay, mod support, the new
scheduler and native continuation. Deliver working changes for review.

## Starting point and evidence

Preparation observed clean HEAD `f7bced8`, the delivered point 1 scheduler.
Recheck status, history and current interfaces. Preserve later user work.
This is a focused [IMP-020](../tasks/IMP-020.md) performance follow-up.
Read its linked NPC-011/013/014/015 and COMBAT-015/016 rules as applicable,
[approved GAD-01/02/07/09/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and these current boundaries.

- [Point 1 delivery, traces and limitations](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
  and [ordered selection](../NPC_RELEVANCE_CONTRACT.md#ordered-selection-and-eligible-deadlines).
- [NPC movement](../NPC_MOVEMENT_CONTRACT.md), [sensing](../NPC_SENSING_CONTRACT.md),
  [runtime reads](../evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md)
  and the earlier [design investigation](../evidence/PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md).
- [State lifetime](../STATE_LIFETIME_POLICY.md), [combat and impact](../COMBAT_IMPACT_STATE_CONTRACT.md)
  and [encounter persistence](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md).
  Use current owner code and evidence where historical stages describe older limits.

Point 1 reduced mean sensing from 3.580 to 3.363 ms/tick in its matched
five-rat runs. Movement went from 3.562 to **3.614 ms/tick**. Delivered physics
averaged 13.521 ms and 34.24 FPS was observed in one run. These are comparison
points with substantial run variance. Establish a current paired baseline.

The delivered `natural-frames.json` under
`main_project/tests/.runs/ph-population-rendered-c21bc01442534f828095fc4ef0605727/`
contains 1,202 ticks with seven or eight scheduled actors. Summing
`physics[].ai.movement` by result and dividing by **all** physics ticks gives
these costs inside the movement phase.

| Result | Actor updates | Mean contribution per tick |
| --- | ---: | ---: |
| moved | 5,676 | 2.967 ms |
| pursuit_stopped | 2,619 | 0.427 ms |
| wait / blocked_wait / search_area | 334 | 0.104 ms |

Prioritize active movement. Measure stationary work separately. These totals
include necessary work. Older function profiles predate the scheduler change.

## Preserve point 1

Paths below start at `main_project/`. Inspect `scripts/npc/relevance.gd`
(`scheduled`, `_forced`), `scripts/npc/movement.gd` (`advance`,
`updates_covered_by`, `required_updates`) and the actual callers before editing.

- Keep the ordered selection at movement's own turn after sensing, spells
  and melee. Preserve any applicable activity guard. The interval base stays
  selected. Later obligations are reconciled at each consumer and disappear
  when their last reason clears. Never freeze the sensing list for movement
  or substitute the pursuers, visible sprites or entire roster.
- Stock movement can skip detailed obligation checks only when the base covers
  every live key in `_states` and `_impulses`. If storage changes, account for
  every possible source in both methods, or fall back to exact enumeration.
  Include incomplete steps, retained choices, routes, pending media/contact
  and late impulses. Preserve custom dispatch and same-interval retirement.
- Keep sorted candidate reuse, fresh admission, binding invalidation, band
  periods, deadlines, wake behavior and sleeping clocks. No change to cadence,
  population, collision participation, policy data or RNG order.

## Redesign the work for a selected actor

**A. Active movement.** Trace `_advance_actor` from
`scripts/npc/sensing.gd::runtime_movement_read` through `_fragment_context`,
`_decision_context`, `_checked_media`, `_try_direct` and the fallback route.
Measure repeated work before choosing an implementation.

- Inspect `scripts/session/m2_encounter_facts.gd` (`_pair`, `_movement_facts`,
  `_media_facts`, `movement_plan_context`), `scripts/move/actor_placement.gd`
  (`sensory_pose`, `_motion_context`, `try_advance_actor`, `release_motion`)
  and `scripts/loc/dungeon_assembly.gd` (`_view`, `actor_environment_facts`,
  `actor_motion_context`). Count full pose reads before the first fragment
  and inside it, owner/level queries, request copying, provider calls and
  repeated space/environment checks. In particular, the plan obtains dry
  facts, validation consults LOC even for an empty path, and MOVE checks
  the actual path. Distinguish duplicate preparation from independent proofs.
- Prefer narrow typed GDScript reads for qualified stock owners. Prepare
  stable profile/body facts at real binding changes. Share live facts only
  inside a proven uninterrupted operation. Keep a single movement algorithm.
  A callback, changed scope, geometry, clearance, physical commitment or
  later fragment can invalidate reads. Each actor must see earlier actors'
  committed positions. Never use AV stamps or a frame-wide pose cache.
- Retain the editable public `movement_read(scope, actor)`, immutable borrowed
  setup, current CHAR level/vitals, MAGIC restrictions, COMBAT/spell permissions,
  actual WORLD/ITEM and LOC checks and observed-target qualification. Keep
  custom/derived services, detached requests, callback order, error monitoring,
  malformed result rejection and fallback unless the complete pure contract
  is explicitly supported. Preserve resolved DATA and installed/loose overrides.

**B. Stationary work.** The existing `prepared_idle_movement_queries` path
already skips unused media for clean stopped pursuit and pending retries.
Reduce remaining unnecessary pose construction and broad context reads.
Preserve current body/ticket validity, initial heading, exact result and state
transitions, pause, retry deadlines, target/mode/settings changes and technical
failures. An early return must never bypass contact recovery, physical impulses,
current restrictions or due movement. Keep the actors scheduled.

**Physical and persistence boundaries.** NPC owns intent, tactics and route
choice. MOVE owns pose, motion admission, capsule tests, support, occupancy
and commitment. Preserve the existing motor, turning, decision windows, spacing,
detours, ground/air motion, clearance and door priority including deflected steps.
Keep both loaded and media bounds, hazard contact on actual travel, immediate
occupancy/presentation invalidation and exact sequence retry without repeated
motion, draws or delivery. Release MOVE results after handoff. Document each
new binding's owner, consumers, invalidation and release. Rebuild derived state
after load. No new SAVE fields, history, persisted runtime handles or changes
to supported full-height/settled capture and rejection rules.

Leave sight/hearing ray reuse, general validation and regex work, HUD, billboards,
staggering and physics-rate decisions for later assignments. Movement-specific
validation and data flow are in scope. Keep the approved GDScript/native split
and reference/classic data read-only.

## Small checks, integration and measurement

1. **Before production changes**, smoke-test `tests/npc_fragment_context_cases.gd`
   and add `-SetupOnly` to the crowd command below. Check the retained trace
   inputs before relying on them. Capture a fresh unprofiled crowd baseline
   without the smoke switch. Keep storage, APPDATA/LOCALAPPDATA and logs
   disposable and isolated. Stop dependent checks if setup fails.
2. Extend short maintained tests through the selected actor's actual movement
   entry point. Count avoided work and compare results for direct travel,
   multiple fragments, stationary and waiting actors, first due retry, late
   impulse, held/changed permissions, callback invalidation, malformed providers,
   blocked fallback and interrupted contact delivery. Prove the next actor
   sees current occupancy and an exact retry cannot move twice. Reuse relevant
   cases from `tests/npc_runtime_read_cases.gd`, `tests/npc_relevance_cases.gd`,
   `tests/npc_direct_motion_cases.gd` and `tests/npc_motion_admission_cases.gd`.
   Select only directly affected checks, independently headless and rendered.
3. **Check fixed behavior** using point 1's stock and installed/loose mod
   traces. The commands below run from repository root. At preparation the
   two trace SHA-256 prefixes were `819647c0ebb8d9d0` and `17ae849fdf06eda3`.
   The relevant movement, scheduler, content and fixture files matched their
   manifests. If missing or invalidated by intervening edits, generate matching
   pre-change controls without `-BaselineRun`. Never write to earlier roots.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-d8d0f7aa21274772983f9de0e1f687f4
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-mod -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-e3bfbd254f0f41109fe4b447801adfdb
```

   The 32-step traces include actual selections, wakes, poses, targets, tracks,
   motion state, spells, combat, vitals and gameplay RNG. Keep these comparisons
   exact. Treat a difference as something to investigate. If a representation
   change requires a test adapter, compare the same complete facts on both
   versions and preserve the original result. Include a short real obstacle,
   door or flight case if the changed path reaches beyond flat pursuit.

4. **Check cold movement continuation** with a separate reader process.
   `tests/ph_population_relevance_cases.gd` with `-Focus relevance-reader
   -SchedulingOnly -SourceRun` accepts the compatible point 1 mixed writer
   `main_project/tests/.runs/ph-population-headless-5e390d3796744e57bf9fce9ebfb0a832`.
   Reuse it for reader-only changes when valid. Use a fresh successful
   `-Focus relevance-writer -SchedulingOnly` if capture inputs changed.
   The existing isolated reader compares sensing and enemy COMBAT. Add
   focused movement assertions for restored current state, pose/heading,
   rebuilt bindings, first eligible update, retry without duplicate travel
   and retirement. Compare with an unchanged control where needed. Do not
   equate `-Focus motion` (player traits/audio) with NPC movement coverage.
   Preserve the separate known failures in the full writer's opening and
   acoustic assertions and the full reader's `/payload/owners/motion/profiles`
   cache equality. Check assumptions on the original build if encountered.
   Do not weaken checks or expand this task into persistence redesign.
5. **Compare natural frames** before and after, alone under the same engine,
   renderer, resolution, VSync, input, seeds and instrumentation. Use the
   20-second flat course, all AI, 45 bodies/sprites and five pursuing rats.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Report actor counts and costs by result, mean/median/p95 movement, physics
and frame times, ticks over 16.67 ms, FPS and changes in other phases.
Distinguish quiet and due ticks. Attribute active and stationary savings
with matched counters or separate function captures. Exclude the observer's
extra schedule read and keep profiling separate from natural FPS. Check for
work merely shifted to other owners. Keep the simplest changes with measured
benefit and unchanged behavior. Remove unsuccessful prototypes. State variance
and remaining costs without promising a frame rate.

## Delivery and limits

Update the movement contract, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
IMP-020 and a compact evidence ledger with changed files, exact identities,
commands, measurements, coverage, reuse limits, blockers and an ordinary
player review route. Preserve earlier acceptance. Clean only exact new
task-owned inactive roots under AGENTS.md, retaining compact evidence and
unique inputs. No historical inventory. Leave changes uncommitted for GitHub
Desktop. No delegation, push or branch changes. Preparing this handoff starts
no implementation or tests. Human review and joint/PH/milestone gates stay
open. Comprehensive verification, broad sweeps and Windows exports remain
**deferred, awaiting explicit user instruction and authorization**.
