# Privateer's Hold — Enemy knockback over ledges and landing damage

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Investigate, implement and verify playtest note 18. Then perform a focused
mod-support review, fix the issues it finds and verify the repairs.** Both
phases are authorized. I tried to knock a skeleton off a ledge and it stayed
on the edge. A sufficiently strong hit should send an enemy over an open
edge, followed by a physical fall and appropriate damage on landing.

Follow [AGENTS.md](../../../AGENTS.md) and the
[human playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). Use the
repository's implementation and DFU tracing workflows. Recheck the current
tree and recent changes. Preparation saw `5a960b8`. Paths below beginning
with `res://` refer to `main_project/`.

## Start with a real hit near a real ledge

- Pick a recognizable PH ledge with clear space behind the skeleton and a
  verified lower floor. The exact reported ledge is unknown. **Spawn the
  fixture beside it**, player lined up to strike toward the drop and skeleton
  supported near the rim. Use checked, test-only placement, real assembled
  collision and ordinary gameplay input. Skip the dungeon walk. A local
  arrival example is `res://tests/ph_border_slopes.gd`.
- **Equip an effective weapon, preferably the stock Daedric dagger**
  (`dfu-item-113`, material `daedric`). See `equip()` in
  `res://tests/ph_imp_performance_cases.gd`. Verify it is equipped and drawn.
  Control seed, health, facing and starting distance so a real hit deals
  positive physical damage, leaves the skeleton alive and produces enough
  outward impulse to clear the rim. Check the actual damage, accepted force,
  expected unobstructed travel and observed displacement before judging
  the edge. A miss, resisted hit, lethal strike or insufficient push proves
  nothing about the ledge. Adjust fixture conditions or gear as needed.
- Compare the same strike on level ground. Capture the pre-fix failure and
  isolate it in a short maintained case. A controlled force can isolate the
  motor, but keep the real weapon-to-landing route as the integration check.

## Trace the boundary and implement the fix

Read [IMP-019](../tasks/IMP-019.md), [IMP-020](../tasks/IMP-020.md),
[IMP-012](../tasks/IMP-012.md), [COMBAT-012](../../design/systems/COMBAT/COMBAT-012.md)
and [MOVE-010](../../design/systems/MOVE/MOVE-010.md). Check
[knockback](../FIRST_PERSON_FEEDBACK_CONTRACT.md),
[NPC movement and flight](../NPC_MOVEMENT_CONTRACT.md) and current
[encounter persistence](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md).

Trace `res://scripts/combat/physical_settlement.gd` through
`scripts/rule/knockback.gd`, `scripts/npc/movement.gd` (`physical_impulse`,
`_advance_impulse`), `scripts/move/actor_placement.gd` (`advance_actor`) and
`scripts/move/npc_kinematic_motor.gd`. Check whether the ground route's
`unsafe_drop` checks are stopping forced displacement. Identify the actual
cause. Keep voluntary AI ledge avoidance intact.

- Allow a valid horizontal impulse to carry a grounded enemy beyond support.
  Preserve collision, capsule clearance, occupancy, ordinary steps, stairs
  and slopes. No upward launch, teleport, forced shove through another actor
  or damage just for hitting a wall. A weak hit can leave the enemy on top.
- Keep falling under MOVE authority after the impulse expires, even if AI
  stops pursuing or the actor leaves view. Sweep to the actual landing,
  respecting intervening platforms. Preserve attack and interruption rules.
  Resume eligible behavior from the new pose. Avoid competing motors.
- Use the existing validated landing policy and `move.landing-damage` hook
  in `res://scripts/rule/air_formulas.gd` where applicable. Check world units
  and the threshold. Apply the landing consequence once through CHAR, separate
  from the strike. Route lethal landings through normal defeat, remains and
  loot handling at the landing site. Keep feedback separate from health.

## Flying enemies

Trace [DFU EnemyMotor.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs)
through `HandleParalysis`, `KnockbackMovement`, `ApplyGravity` and
`ApplyFallDamage`. DFU sets `flyerFalls` during both paralysis and knockback.
My preferred baseline is that **a flyer still able to fly can be displaced
without falling just because it crossed an edge**. A paralyzed flyer that
loses flight control should fall and be eligible for landing damage. Use
actual locomotion and active effect state, including any applicable Levitation
or Slow Fall protection. Check recovery of flight before impact and ensure
controlled descent never accumulates stale damage. Document the difference
from DFU and flag any material conflict with approved rules. Avoid hardcoded
species exceptions. Leave unrelated swimming and player movement unchanged.

## Focused verification and performance

Add selectable cases to an appropriate current harness such as
`main_project/tools/verify_ph_population.ps1`. Existing `flight` and
`flight-mod` cases can supply controls. Give exact commands for repeatable
headless and rendered checks, plus a short human retest at the ledge.

- Verify a push over the edge, harmless short drop, damaging and lethal
  landings, blocked push, ordinary AI stopping safely and an active flyer
  versus a paralyzed one. Use small fixtures for threshold and recovery
  cases. Check pause, repeated delivery and a subsequent independent fall.
- Follow [state lifetime](../STATE_LIFETIME_POLICY.md). Retain only current
  motion and required unfinished work. Confirm current SAVE behavior during
  motion and after landing. Respect existing unsupported capture gates.
  Check affected restore behavior without replaying damage or creating loot twice.
- Keep 60 Hz physics. Follow [performance guidance](../PERFORMANCE_ENGINEERING.md).
  Compare normal grounded movement before and after and measure actual falling
  work. Keep extra checks proportional to affected actors. Avoid unconditional
  per-enemy floor queries or broad scans on idle frames.

## Finish with the mod-support review and repairs

After functional verification, use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on the completed feature. **Repair every in-scope defect found**, then recheck
the affected paths. Trace supported changes to force, resistance, flight
eligibility, safe distance and damage through validation, publication and
actual movement or health results. Exercise package and loose override
precedence, a custom actor or profile, invalid input rejection and failure
recovery. Preserve stable identities and existing mod contracts. Avoid
duplicating vanilla constants or granting unvalidated behavior.

Update affected contracts and evidence. Report the cause, changed files,
gameplay decisions, measurements, verification results, mod findings and
repairs, any remaining limits and the shortest retest. Leave changes
uncommitted. Clean only current-task outputs per AGENTS.md. Comprehensive
verification, broad sweeps and exports await explicit authorization.
