# Privateer's Hold — Two orcs in adjacent back rooms

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Locate the two orcs, reproduce playtest note 22, diagnose and fix the
failure, then do a focused mod-support review and repair any defects in the
change.** Both phases are authorized. I saw two orcs in closely adjacent
rooms near the back of the dungeon. They seemed aggroed on me but stayed
stuck or failed to open their doors. Check that impression for each orc.
Preserve performance and other working enemy behavior. Leave the separate
question of changing their enemy types for another assignment.

Follow [AGENTS.md](../../../AGENTS.md) and the [human playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md).
Use the repository's regression diagnosis and implementation workflows.
Recheck the working tree. Preparation saw `b1af486`. Start with
[IMP-020](../tasks/IMP-020.md), [pursuit memory](../../design/systems/NPC/NPC-011.md),
[detours](../../design/systems/NPC/NPC-013.md), [door operation](../../design/systems/NPC/NPC-014.md)
and the [sensing](../NPC_SENSING_CONTRACT.md), [relevance](../NPC_RELEVANCE_CONTRACT.md)
and [movement](../NPC_MOVEMENT_CONTRACT.md) contracts. Paths under `res://`
start in `main_project/`.

## Reproduce the actual encounter

1. **Spawn the player just outside those rooms**, close enough to approach,
   attract attention and back away without standing in either door swing.
   Use a checked test-only local arrival like `res://tests/ph_border_slopes.gd`.
   Skip the walk from the dungeon entrance. Keep the stock geometry, doors,
   locks, enemy placements, profiles and surrounding actors. Pin a reproducible
   population seed. Verify both actors are alive and present before proceeding.
2. Identify the pair by room adjacency, landmarks, source placements, marker
   records, door IDs and actual routes. Include a labeled rendered view and
   exact player pose. The [December 8 diagnosis](../evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md#3-orc-door-pursuit)
   mentions `placement-00001/record-00004`, door `record-00199`, frame
   `record-00086` and another orc in `placement-00002`. These are leads.
   It explicitly did not identify the reported rooms. Don't substitute the
   first two convenient orcs or assume each has an independent exit.
3. Add a short selectable reproduction alongside
   `res://tests/ph_orc_door_cases.gd` in `main_project/tools/verify_ph_population.ps1`.
   Exercise both orcs together using ordinary player input, real sensing,
   physics and door timing. Try approaching, making normal movement noise,
   drawing attention and retreating to give them room. Capture the untouched
   encounter before editing. If needed, isolate each orc in a diagnostic case.
   The existing `-Focus orc-doors` injects `remember()` with a destination
   beyond a door. Keep that control separate from proof of natural pursuit.

## Establish where each orc stops

- **Aggro first.** At initial contact, during the apparent stall and after
  backing away, record each actor's relevance and update eligibility, actual
  target, sight/hearing observation and age, last known or predicted destination,
  usable pursuit intent and any movement restriction. In
  `res://scripts/npc/sensing.gd`, use `projection()` and `movement_intent()`.
  Idle sounds, the [shared player alert](../evidence/PH-SHARED-ALERT-2026-12-15.md)
  and `presentation_target()` alone cannot establish pursuit. Distinguish
  never detecting me, losing the trail, arriving at a remembered point and
  genuinely failing to advance toward a valid destination.
- **Approach and clearance.** Compare requested movement, actual progress
  and the first obstruction. Check partial slides, frame corners, furniture,
  other actors, headroom, threshold support, local detours and a door already
  in motion. Establish whether each orc can reach a useful opening position.
  Compare with the same door opened normally by the player to isolate pathing.
- **Door decision.** Trace `_doors()` and its blocked and deflected callers in
  `res://scripts/npc/movement.gd`, `movement_door/open` in
  `res://scripts/session/m2_encounter_facts.gd` and `npc_route_door()` in
  `res://scripts/loc/mechanisms.gd`. Check resolved capabilities, reach,
  first solid hit, door identity, revision, lock, hold, request outcome,
  completed motion and actual capsule passage. Check for interference when
  both pursue, including repeated toggles or blocking each other.

Fix the demonstrated cause at its shared owner. If detection is the issue,
check the approved sight/hearing rules before changing it. Preserve legitimate
loss of pursuit. Don't force aggro, give omniscient player positions, refresh
memory on a door attempt, skip walls, open unrelated doors, hardcode rooms
or grant all enemies door capability. Keep deliberate bashing under COMBAT's
existing cadence. If the observed wait is legitimate, explain it with evidence
and identify any remaining discrepancy instead of forcing a door open.

## Prove the fix and protect performance

- With valid pursuit and a passable route, verify each capable orc gets
  through the correct doorway and continues toward its legitimate destination.
  A door animation alone is insufficient. Check that unaware or ineligible
  actors leave doors alone and a blocked or moving door causes safe reevaluation.
  Cover the affected ordinary approach and one previously working control.
  Reuse `-Focus orc-doors` and `-Focus doors` where relevant. Preserve existing
  locked-door, collision, ledge avoidance, attack and target-loss behavior.
- Follow [performance guidance](../PERFORMANCE_ENGINEERING.md#local-profiling)
  and the [prior movement measurements](../evidence/PH-NPC-MOVEMENT-COLLISION-2026-12-12.md).
  Before and after, compare the same seeded approach, stationary wait and
  ordinary pursuit at 60 Hz with matching workload and instrumentation.
  Pair progress and outcomes with sensing/movement time, physics queries,
  door attempts and frame spikes. Separate periods with different active
  pursuer counts. Check a representative existing chase if shared recurring
  logic changes. Investigate and correct significant regressions before delivery.
- Keep extra work local to affected pursuers and obstructions. Preserve idle
  scheduling, bounded detours, collision validation and RNG timing. Avoid
  polling every door or recalculating paths for every enemy every tick. Keep
  diagnostic traces optional and bounded. Define ownership, invalidation,
  release and SAVE behavior for any new state. No completed-attempt history.

## Finish with mod support

After the fix, use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace relevant overrides through publication and real behavior. Check a
custom actor, independent opening/bash flags, door reach, clearance and
any changed sensing or routing settings. Test precedence, invalid data and
recovery where affected. Fix in-scope findings and verify the repairs.

Use focused independent headless and rendered checks in disposable storage.
Report each orc's identity, whether it was actually pursuing, where progress
stopped, the fix, performance comparisons, mod findings and repairs. Include
changed files, exact fixture commands, shortest human retest, screenshot
and any uncertainty about the pair. Update affected contracts and evidence.
Leave changes uncommitted. Clean only this task's outputs per AGENTS.md.
Comprehensive verification, broad sweeps and exports await explicit authorization.
