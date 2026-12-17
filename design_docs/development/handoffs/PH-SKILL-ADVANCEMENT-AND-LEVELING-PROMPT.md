# PH-29 — Skill advancement and leveling

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Implement and verify the player skill advancement and leveling systems.
Then perform a focused mod-support review, repair defects in this work and
verify the repairs.** Start now and work through both phases. I want to earn
skill increases in normal play, see progress, claim levels, allocate points
and continue the same character after saving and loading.

## Assignment and boundaries

Bring forward **PH-29** from the [Privateer's Hold review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).
Implement [IMP-039](../tasks/IMP-039.md) increments 1 and 2 and the relevant
rest, interruption and restore integration from 3 and 4. Follow [AGENTS.md](../../../AGENTS.md),
the [playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Recheck current history, user changes and delivered providers. Preparation
saw `bd0424e`. Paths under `res://` start in `main_project/`.

Read the approved [skill use](../../design/systems/CHAR/CHAR-012.md),
[increases and mastery](../../design/systems/CHAR/CHAR-013.md),
[level eligibility](../../design/systems/CHAR/CHAR-014.md),
[rewards](../../design/systems/CHAR/CHAR-015.md),
[formulas](../../design/systems/RULE/RULE-007.md) and
[Character Sheet](../../design/systems/UI/UI-012.md) specifications, their
decisions and applicable GADs in IMP-039. Use the pinned DFU source for
factors, behavior and presentation guidance. Record provenance and deliberate
differences. The approved project rules govern.

Build shared progression through the real Explore Privateer's Hold entry and
other supported player entry paths. Keep future travel checkpoints and
distinct artifact rewards compatible with the approved interfaces. Leave
unavailable travel, artifact sources, paid training, economy and unrelated
creation or rest features to their owners. Full IMP-039 remains separately
gated. Identify concrete missing dependencies and continue independent work.

## 1. Convert committed practice into permanent skill increases

- Trace `res://scripts/char/actor_state.gd` including initialization,
  `_skill_sum`, `_progression` and practice writers. Follow actual activity,
  combat, spellcasting, climbing, stealth, lockpicking and rest consumers.
  Preserve [existing practice and batching](../ORDINARY_ACTIVITY_STATE_CONTRACT.md).
  Credit each qualifying action once, respecting caps and multi-skill actions.
  Rejected actions, previews and repeated delivery cannot manufacture practice.
- Use shared RULE-007 calculations with permanent skill, resolved skill and
  career factors, actual claimed level and the character's fixed reflex
  multiplier. Reuse `res://scripts/char/reflex_parameters.gd`. Apply reflex
  scaling at comparison only. Validate boundaries and rounding independently.
- **Default mode** evaluates at qualifying checkpoints only after **strictly
  more than 360 game minutes** since the last eligible check. Even a valid
  no-gain check advances that timestamp. Connect CHAR to the existing
  [rest checkpoint](../REST_ACTIVITY_CONTRACT.md) in
  `res://scripts/time/rest_activity.gd` and `rest_participants.gd`. Handle
  living, positive-elapsed sleep completion, Stop and interruption at the
  actual endpoint. Exclude loiter, refusal, death and zero elapsed time.
  Reconcile the relative starting clock with absolute calendar time and
  restore. Popup dismissal cannot trigger advancement.
- Support the approved optional **live mode**, selected before character
  start and fixed for that character. Evaluate a committed practice change
  once through the same rules. Avoid a second award route at rest. Check
  the currently fixed policy in actor, scenario and creation validation.
- Stage the whole check against one snapshot. Stock grants at most +1 per
  qualifying skill and resets qualifying raw counters even if capped or
  mastery-blocked. Preserve subthreshold practice. Apply the 100 cap and
  95 restriction from check-start Primary mastery. Allow simultaneous
  mastery where eligible. Honor supported alternate carryover and gain
  policies. Publish concise gain and mastery feedback after commitment.

## 2. Earn, display and claim levels

- Capture the starting sum after all permanent starting changes. Re-rank
  permanent skills using all three Primary, the best two Major and best
  Minor by default. Use the shared floor formula with offset 28 and step
  15. Keep actual level, highest earned level and pending count distinct.
  Retain earned levels through reductions without awarding them again.
  Temporary modifiers never qualify. Preserve this visit's assigned enemies
  when the player's level changes.
- Replace the placeholder Level dialog in `res://scripts/ui/character_sheet_view.gd`.
  Show actual level, pending count, progress toward the next unearned level
  and an inspectable breakdown consistent with the resolved rules. Keep
  current raw practice out of the ordinary sheet. Follow the
  [sheet contract](../CHARACTER_SHEET_CONTRACT.md) and existing visual style.
- On deliberate sheet opening, check safety through real owners before
  treating any UI pause as safe. Revalidate on admission. If unsafe, keep
  the sheet usable with a reason and Claim Reward retry. Never interrupt a
  fight, trigger a new claim on refresh or silently postpone an active stock
  allocation. Keep input, focus and suspension consistent through recovery.
- Prepare one reward at a time in acquisition order. Draw the stock 4–6
  points and class HP roll once from the progression RNG. Apply CHAR-015's
  maximum-health formula using permanent Endurance before this allocation.
  Show the proposed level, health gain, starting and working attributes and
  remaining points. Allow spending and refunding within permanent bounds.
  Require explicit confirmation of unusable points when all attributes cap.
- Commit level, permanent attributes, maximum-health gain and claim together.
  **Leave current health unchanged.** Recompute affected derived state and
  refresh consumers. Return to the sheet after each reward. Let the player
  deliberately claim the next one, using the newly committed Endurance.
  Failures, retries and reopening must never reroll or duplicate benefits.

## 3. Persistence, performance and proof

`res://scripts/char/native_persistence.gd` currently rejects nonempty pending
progression. Replace that limitation with validated owner state. Preserve
practice, policy, baseline, clock, earned backlog, RNG continuity and any
supported prepared or deferred allocation. Respect active-window capture
gates. Reject inconsistent state before replacement. Follow
[state lifetime](../STATE_LIFETIME_POLICY.md). Record each retained fact's
owner, consumers and release condition. Keep no completed award history.

Use a short selectable fixture near a threshold. Pin starting inputs and
seed in disposable storage, then use real gameplay to earn the last practice,
rest, open the sheet and confirm. Avoid hours of grinding and direct test
awards. Keep stock tuning unchanged. Add focused coverage for below/at/above
threshold, exactly 360 minutes versus just beyond, interrupted rest, live
mode, mastery ties, multiple pending levels, unsafe entry, capped attributes,
failed confirmation and exact retry. Prove supported pending and claimed
states in separate-process save/load checks, including no reward replay.

Start small, then verify the affected ordinary route independently headlessly
and rendered. Reuse `main_project/tools/verify_ph_rest.ps1` (behavior, writer,
reader) and `verify_ph_character_sheet.ps1` (logic, preview, mod) where useful.
Provide exact commands, a rendered allocation view and a quick human retest.
Follow [performance guidance](../PERFORMANCE_ENGINEERING.md). Measure practice
and live checks against comparable movement or combat before and after.
Avoid idle polling, full-character rebuilds per tick and unnecessary loss of
batching. Preserve gameplay timing, action order and 60 Hz physics.

## 4. Review mod support after implementation

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on the completed systems. Trace supported package and loose overrides through
validation, precedence, real outcomes, UI explanations and restore. Cover
skill and career factors, reflexes, mastery and caps, carryover and blocked
consumption, level contributions and thresholds, reward parameters, manual
claim, optional deferral and replacement views. Verify deferred edits grant
nothing early and revalidate conflicts without rerolling. Check malformed
inputs, unsafe arithmetic, invalid references and failed publication.
**Fix in-scope defects and rerun affected checks.** Document the supported
interfaces with working examples and identify any genuine limitations.

Update PH-29, IMP-039, affected contracts and execution evidence. Report
changed files, verification, mod findings and repairs, remaining integration
gates and any need for a fresh character. Leave changes uncommitted. Clean
only current-task outputs per AGENTS.md. Comprehensive checks, broad sweeps
and exports remain deferred pending explicit authorization.
