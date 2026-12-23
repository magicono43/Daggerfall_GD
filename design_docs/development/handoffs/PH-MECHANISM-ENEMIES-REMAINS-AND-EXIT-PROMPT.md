# Moving mechanisms, enemy remains and the Privateer's Hold exit

Implement this focused repair on Windows in `C:\Godot\Projects\Daggerfall_GD`,
Godot **4.7.2**, GDScript in `main_project/`. Follow
[AGENTS.md](../../../AGENTS.md), [diagnose-regression](../../../.agents/skills/diagnose-regression/SKILL.md)
and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Recheck HEAD and preserve user work. Include short verification and the
closing mod support review with repairs. Leave changes uncommitted.

## Player outcome

**User direction, December 22, 2026.** Lifts, moving platforms and other
moving mechanisms pass through enemies by default. Keep ordinary doors'
existing closing and clearance rules. Preserve player and wall collision.
When an enemy dies over a lift, its body rides the lift and stays lootable,
including after saving and loading. Keep the earlier enemy-blocking
behavior selectable by mods. Record this scoped change with the affected
decisions and contracts, preserving earlier decisions and evidence.

The real New Game → created character → PH route and Load Game must use
the fix. A player can ride the throne up past a bat, kill one over the
lift, loot its remains, leave ordinary doors open and use the exit arch
to reach the generated exterior. A recoverable refusal keeps the current
dungeon playable. The discard-to-title screen is for a genuinely lost
source or unsafe partial commitment.

## Why this needs three checks

At `2c7054d` the player reported killing a bat blocking the rising throne,
then getting “Location unavailable” with only the discard option at the
exit arch. The December 22, 2026 Windows log (Godot 4.7.2, no enabled mods)
recorded these warnings in UTC.

```text
23:21:37 Remains preparation for enemy-23: corpse_moving_support_unavailable
23:21:52 Finish actor and corpse work before crossing.
```

1. **Living enemy.** The [existing lift contract](../../../main_project/scripts/loc/MECHANISMS.md)
   deliberately treats NPCs as obstructions, including poses newer than the
   physics snapshot. Changing that behavior alone cannot repair pending loot.
2. **Death.** The static support restriction predates IMP-025
   (`71ff46a` and `0e0c44c`). A mechanism can use a StaticBody3D and
   still be rejected. The warning also covers other contacts. The log
   identifies neither the exact collider nor the actor's species. Capture
   the actual support and rejection branch in a short reproduction.
3. **Departure.** `world/dungeon_visit.gd::preflight` calls
   `npc/enemy_construction.gd::visit_actors` before the destination provider
   starts. Unfinished remains can refuse departure here since `120e11d`.
   [IMP-025 Increment 2](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md)
   (`7042318`) added `_source_current()`, `world.playable()` and a strict
   LOC registration check to rollback. An open ordinary door is a concrete
   conflict. The original warning alone does not tell us which rollback
   check failed in that session. Isolate it before attributing the regression.
   [IMP-057 publication](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md)
   is downstream of this refusal.

Use [IMP-042](../tasks/IMP-042.md), [IMP-021](../tasks/IMP-021.md),
[IMP-025](../tasks/IMP-025.md) and the [PH crossing](../evidence/PH-21-CROSSING.md#delivered-boundary)
for their affected boundaries. Apply
[LOC-016](../../design/systems/LOC/LOC-016.md),
[MOVE-008](../../design/systems/MOVE/MOVE-008.md),
[MOVE-021](../../design/systems/MOVE/MOVE-021.md),
[COMBAT-021](../../design/systems/COMBAT/COMBAT-021.md#local-placement-and-support),
[ITEM-022](../../design/systems/ITEM/ITEM-022.md), WORLD-004 and MOVE-027.
Preserve [approved decisions](../../design/GAMEPLAY_DECISIONS.md),
[GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement),
[state lifetime](../STATE_LIFETIME_POLICY.md) and [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md).
Keep classic, reference and base data read-only. Paths below start in
`main_project/scripts/`.

## 1. Protect a valid source on refusal and allow a clean exit

- Start with this independent defect. Compare a closed and a fully open
  ordinary door with otherwise settled actors. Then repeat refusal with
  a deliberately pending corpse. Record the first failing predicate in
  `world/arrival_crossing.gd::_fail` and the real source and destination
  states. Distinguish the original reason from failed rollback. Keep
  diagnostics bounded and out of the HUD.
- `loc/dungeon_assembly.gd` includes individual door bodies in
  `_stage.body_nodes` and `map_runtime.collision`. Its `registered`
  currently rejects every layer zero. `loc/mechanisms.gd` deliberately
  clears that layer on opening and restores the valid open or pending
  nonblocking state in `hydrate`. Validate expected collision against the
  exact current mechanism, ticket, body, state, shape and physics space.
  Keep genuinely missing or disabled required solids fatal. Check both
  staged and active layouts, including after native load.
- Trace `world/local_session.gd::playable`, the frame, MOVE pose and
  residency checks, visit preflight, actual join and rollback. Preserve
  source pose, inventory, actors, doors, time and visit through a refusal.
  Release only this operation's cover, temporary work and holds. Keep
  the normal pause-menu **Retry remains preparation** reachable. A retry
  after successful settlement crosses once. No reset on refused exit.
  Keep true source loss and irreversible failure covered. Never bypass
  the pending-work, registration or SAVE checks to make the exit succeed.

## 2. Let mechanisms travel through living enemies

- Trace the [actual lever, slab and throne](../evidence/IMP-042-PH-THRONE-LIFT-2026-12-10.md#source-trace-and-baseline)
  through the [resolved layout](../../../main_project/content/loc/mechanism_layouts.json),
  `data/mechanism_plan.gd`, `loc/mechanisms.gd`, `move/source_mechanisms.gd`
  and the [MOVE coordinator](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md).
  The lever and both translating parts share a chain. Preserve timing,
  trigger order, reversals, simultaneous peers, support continuity,
  exact acknowledgements and real solid obstruction. No crush, death,
  damage, pacification, forced enemy move or activation caused by clipping.
- Identify eligible enemy bodies through the current enemy/MOVE binding
  for this session and layout. Cover ground and flying enemies, including
  a pacified member of that population. Keep normal AI, targeting,
  projectiles, player collision and unrelated occupants intact.
  Never infer the exception from a model, name, actor number or all
  CharacterBody3D instances. Avoid global collision mask changes.
- In `move/source_mechanisms.gd::_obstructed` handle **both** the current
  MOVE capsules (`source_occupants`, `_npc_at`) and Jolt bodies, including
  lagging proxies, broad checks, continuous casts and overlap queries.
  An ignored enemy cannot hide a real wall behind it. Trace the rider's
  carried path in `move/source_mechanism_collision.gd` and applicable
  box providers in `move/mechanism_collision.gd`. Test with a rider.
  A nearby enemy cannot veto a clear ride. Keep full player clearance,
  actual constraints, other mechanisms and rigid bodies authoritative.
- Cover non-door rotating and sliding mechanisms too. In
  `loc/mechanisms.gd::_occupied` distinguish non-door motion from ordinary
  door closure in both `current_box_occupied` and physics queries. An
  occupied ordinary doorway must still wait to become blocking. Keep the
  rules for secret panels, linked actions and authored contacts except
  for the specified enemy obstruction change.
- Qualify overlap, reversal and separation through the NPC motor. An
  enemy must be able to leave an overlap without walking through unrelated
  solids, getting stuck or permanently ignoring the stationary platform.
  Check `move/npc_kinematic_motor.gd`, `move/actor_placement.gd` and
  `move/native_persistence.gd` together. Preserve supported mid-ride
  saves and exact restore. Distinguish a legitimate mechanism overlap
  from penetration of unrelated geometry. Keep genuine failures explicit.

## 3. Keep the body and its loot on the lift

- Follow `combat/corpse_preparation.gd` from `capture` through both calls
  to `move/actor_placement.gd::place_corpse`. The living collider retires
  after capture. The first sweep and final check can straddle movement
  or a retry. Use the actual death context and the current qualified
  support. Extend `loc/dungeon_assembly.gd::corpse_support` with an
  explicit attachment contract for real supporting lift surfaces.
  Keep the static path intact. Do not authorize every action or moving
  collider merely because it is a StaticBody3D.
- Use a bounded full-volume placement from the death position, including
  a flying bat above or intersecting the moving deck. Validate the actual
  upward support, slope, clearance, same room and target access. Account
  for an initial overlap and movement before deferred completion. No
  loot through walls, under the slab or relocated to an unrelated floor.
  An unavailable support preserves the original work for local recovery.
- Bind the one corpse to its stable layout, visit, mechanism member and
  support-relative pose. Derive its current position from committed LOC
  transforms, including travel, stops, reversal and origin shift. Never
  accumulate frame deltas. Keep it nonblocking and targetable. Preserve
  one COMBAT death, one ITEM destination and all item identities, including
  recovered arrows, equipment and pending obligations. No repeated rolls,
  notices or transfers. Clear attachment and scene bindings on proper
  retirement, including successful departure and session replacement.
- Follow `presentation_roster`, `target_status`, `utility_subjects`,
  `av/corpse_visuals.gd`, `move/interaction_targets.gd` and
  `move/world_interaction.gd`. Existing instances and registered target
  positions can outlive their initial pose. Keep the visible body,
  interaction area, reach, LOS, detector and actual looting in agreement.
  Revalidate stale hits. Preserve inspection, empty feedback and custody.
- In `combat/corpse_persistence.gd` separate the bounded initial drop
  from later travel. Rebuild from stable identities after
  `loc/mechanism_persistence.gd` restores the current support. Validate the
  actual pose in `move/actor_placement.gd::native_validate_corpse` before
  reveal. Reject stale, forged or incompatible bindings without losing
  custody. Preserve ordinary static saves and existing visit reset rules.
  Store current facts only. No scene pointers, physics IDs, completed
  request histories or per-frame tracks. Specify owners, consumers and
  release points for every new record.

## Prove the repair with short fixtures

Preserve the first failing observations before changing product code.
Start in disposable storage near the actual lift or arch. Control only
setup, motion timing and the death prerequisite where needed. Use real
owners, original geometry, production collision and ordinary controls for
the behavior being proved. No full PH walkthrough, `journey`, `corridor`,
routine creator replay or new menu shortcuts. Never alter the player's
save, settings or active mods.

1. Smoke test the actual mechanism bindings, a known enemy, open-door
   state and targetable arch. Stop dependent assertions if setup fails.
   Add small selectable DEV-014 cases to the relevant launchers. The
   [crossing fixture](../../../main_project/tests/ph_crossing_cases.gd)
   has `_approach` and `_aim_door`. Extract just the ordinary door activation
   and controlled death patterns from [visit checks](../../../main_project/tests/ph_visit_checks.gd).
   Keep all outcomes in the same live visit for the combined repro.
2. Check refusal with recoverable remains, pause retry, successful exit
   with an open ordinary door and genuine source loss as separate cases.
   Assert which predicate failed, whether destination work began, actual
   control release, one committed boundary on success and working
   exterior movement. Check return and absence of duplicate loot or visits.
3. Extend [lift physics](../../../main_project/tests/ph_lift_physics_cases.gd)
   and [source motion](../../../main_project/tests/source_mechanism_cases.gd).
   Preserve the old NPC obstruction checks for blocking policy. Prove
   pass-through with a live bat in the sweep, a ground enemy, real and
   lagging proxies, rider aboard, reversal and separation. Include a
   non-door panel and an occupied ordinary door. A solid behind an enemy
   must still stop motion. Check no false blocked cue or damage.
4. Kill the bat over the actual lift during travel, including overlap.
   Verify the body moves with it and does not impede travel. Save with
   known contents mid-ride and restore in a separate process. Check a
   second position, target the body by ray, take the same item exactly
   once and use the arch. Cover an invalid support and an unchanged
   static corpse. Test a supported live overlap across load. Run affected
   headless and independent rendered checks. Inspect the ride, moving
   target, pause retry, loot and return of control. Apply AGENTS.md
   **Default UI fidelity** if touching feedback or interface text.

Use these current entries selectively from the repository root.

```powershell
& ./main_project/tools/verify_performance.ps1 -Mode headless -Case wait_revision
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus disposition
```

`wait_revision` checks a real solid clearing. `origin-stock` is a
short clean arch comparison. `disposition` combines an open door and
settled remains with an intentional `visit.faults.exit` refusal and retry.
That refusal happens later than the player's preflight failure. Exercise
both and use the short reproducer for iteration.
[verify_ph_lift.ps1](../../../main_project/tools/verify_ph_lift.ps1)
`-Focus source` already includes its reader. Reuse its
[near-lift setup](../../../main_project/tests/ph_lift_cases.gd) for focused
stages. Avoid its full course when only one boundary changed.

## Performance, evidence and delivery

Use [architectural performance review](../PERFORMANCE_ENGINEERING.md#local-profiling)
before coding. Compare scoped owner-indexed exclusions with per-query
filtering, including stale proxies, casts that stop at the first hit and
registration changes. Capture a short matched baseline on the current
tree before editing. Run `& ./main_project/tools/verify_performance.ps1 -Mode headless -Case scale`.
Retain the exact printed run root. Compare `active-3.json` before and
after offline, then compare `active-3.json` and `active-12.json` from the
same build with [compare_performance.ps1](../../../main_project/tools/compare_performance.ps1)
and `-Growth`. Keep the same import cache, isolated storage, 60 FPS cap
and built-in probes. Measure actual lift travel separately with the DATA
opening clock and fixed zero seed. Track queries per physics step and
motion progress with one versus several nearby enemies and attached bodies.
Keep idle work bounded and avoid scanning all enemies or rebuilding all
targets each frame. If shipped DATA domains, resources or counts change,
run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile the reviewed inventory and repeat after corrections.

Update affected contracts, decisions, task evidence and a short human
review route. Record exact fixtures, modes, versions, outcomes, costs,
diagnostic limits, remaining issues and reuse. Prior
[lift](../evidence/IMP-042-PH-THRONE-LIFT-2026-12-10.md#focused-verification-ledger),
[retrieval](../evidence/PH-HUMAN-RETRIEVAL-2026-12-20.md) and
[terrain](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence)
runs cover their original conditions only. Reuse unaffected evidence
after checking dependencies. Batch fixes and repeat affected observations.
[Clean](../RUN_ARTIFACT_CLEANUP.md) only understood inactive outputs of
this task. No commit or push. Keep PH and M2 closed. Leave IMP-057 and
M3 acceptance to the user. PH-25, comprehensive checkpoints, broad sweeps
and Windows debug and release exports remain **deferred, awaiting explicit
user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Fix in-scope defects and repeat affected checks before delivery.

- Expose the stock enemy rule and earlier blocking behavior through
  validated replaceable policy. Trace [motion defaults](../../../main_project/content/move/mechanisms.json)
  and applicable [LOC profiles](../../../main_project/content/loc/mechanism_profiles.json)
  through [DATA](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md),
  effective definitions and real movement. `data/mechanism_policy.gd`
  currently requires exactly nine fields. Preserve compatible v1 content
  and explicit inheritance, including modded supports and
  [corpse profiles](../../../main_project/scripts/data/corpses.gd).
  Match live and restore fingerprints. Keep ordinary door safety intact.
- With disposable profiles show stock passage, an installed package
  restoring enemy blocking, and a later loose winner restoring passage.
  Exercise a supported changed lift definition with real remains and
  fresh restore. Reject malformed policy, mismatched support and stale
  tickets at the appropriate boundaries. Check provenance, recovery,
  unrelated edits, lock and restart. No new script authority.
- Deliver minimal working examples, findings by impact, consumer
  evidence, repairs, focused rechecks and any unverified limitations.
