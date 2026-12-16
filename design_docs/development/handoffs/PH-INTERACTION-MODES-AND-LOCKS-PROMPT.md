# Privateer's Hold playtest follow-up — interaction modes and locks

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot 4.7.2 on Windows.
**Investigate, implement and verify applicable fixes for all three reports
below, then perform a mod support review.** Begin when issued. The numbers
are playtest note references. They do not assign the PH-08 or PH-21 work packages.

Follow [AGENTS.md](../../../AGENTS.md) and the
[human playtest workflow](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md).
Inspect the current worktree, preserve user changes and protect any live game,
settings, saves and mods. Use disposable storage. Use the repository's
`trace-dfu-behavior`, `implement-increment` and then `review-mod-support` skills.

## 1. Mode behavior (8)

Several modes, especially **Info**, seem to produce the wrong action or no
feedback. **Check DFU's code for what happens to each kind of object in each
mode.** Deliver a compact table with one row per target or materially different
state and columns for Grab, Talk, Info and Steal. Include the action, visible
feedback or intentional silence, reach, prerequisites, side effects and source
method. Compare with our observed behavior, explain intentional differences
and identify fixes or missing providers. Distinguish code findings from live tests.

Use the read-only [DFU 1.1.1 snapshot](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerActivate.cs).
Trace `PlayerActivate.Update` through its hit checks **and callees**. One hit
can reach several checks. Here is the initial static DFU trace for in-range
targets without a prepared spell. Verify conditions before applying it.

| DFU target and PlayerActivate lines | Grab | Talk | Info | Steal |
| --- | --- | --- | --- | --- |
| Closed locked action door, 682–702 | Lock feedback | Lock feedback | Lock feedback | Attempt pick |
| Unlocked stationary action door, 682–702 | Toggle | Toggle | Toggle | Toggle |
| Direct action record, 378–383 | Send trigger | Send trigger | Send trigger | Send trigger |
| Ladder or readable shelf, 843–863 | Climb or read | Climb or read | Climb or read | Climb or read |
| Random treasure or dropped loot, 865–960 | Open loot | Open loot | Open loot | Open loot |
| Corpse, 925–960 | Loot path | Loot path | Describe if named | Loot path |
| Living enemy, 799–841 | Describe | Describe | Describe | Eligible human class only, once |
| Static NPC, 741–768 | NPC click | NPC click | NPC info | NPC click |
| Mobile civilian, 770–797 | Talk | Talk | Talk | Conditional pickpocket |

Check direct trigger acceptance, linked-only targets, secret bookshelf controls,
empty and arrows-only remains, class versus creature descriptions and bespoke
NPC actions. Contrast the non-person quest click guard at 323–338 with direct
actions. Note building discovery, static doors, shop shelves, private property,
bulletin boards and custom activations separately. DFU checks Lock then Open
before its door mode branch. Our prepared choice and Info rules differ.

Fix supported interactions in **Explore Privateer's Hold**. Try real fresh
presses, direct mode keys, cycling both ways, switching during a held activation,
then releasing once. Verify the selected mode, aimed target, resolved operation
and actual HUD or window. Check representative out-of-range, obstructed,
unsupported, stale and repeated inputs. Preserve release-time capture, modal
ownership, no retargeting and one delivery. No through-wall inspection.

**Our approved Info rule takes precedence.** Info may describe permitted
facts and make explicitly approved discoveries. It cannot implicitly operate
a door, spend a prepared power, loot, talk, steal or fire an activation quest.
Preserve intended quiet outcomes such as unlocked door inspection. Avoid
globally enabling suppressed notices. Leave unimplemented dialogue, theft,
quest, exterior and other unrelated systems for their own assignments.

## 2. Locked-door messages (21)

Grab showed no locked message. Info wording may differ from DFU. Reproduce both
on the same closed, still-locked door before attempting a pick or preparing Open.
Check Talk and Steal as controls. Trace the actual DFU locked toggle through
[`DaggerfallActionDoor.ToggleDoor` and `Open`](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallActionDoor.cs)
to `PlayerActivate.LookAtInteriorLock` and
[the localized strings](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv).
Compare the difficulty bands, `lockpickChance` list, numbered keys, `magicLock`
and display channel. Verify which message actually appears for the tested skill.

Investigate this concrete lead. In `main_project/scripts/loc/mechanisms.gd`,
locked toggle can return `inspect()` with kind `described`. In
`move/world_interaction.gd`, `_mechanism()` assigns `lock_info` only for Info.
In `main_project/content/ui/hud.json`, `interaction.mechanism.described` is off
while `interaction.mechanism.locked` and `interaction.mechanism.lock_info` use
announcements. Follow the notice through the live HUD, including timing and
replacement by a mode announcement. Prove the failure before fixing it.

Ensure Grab visibly explains the lock. Match DFU wording and presentation
where consistent with approved rules. Preserve qualitative difficulty from the
same resolved pick chance, optional exact percentage, retry restrictions and
modded text. Test threshold boundaries and repeated inspection without a draw,
practice, motion or charge. Check the rendered text, including a longer override.

## 3. Opening locks (21)

Picking appeared to work. One bash opened the door on the first swing and
felt too easy. Also **test the Open spell on an already locked door**.
Use independent fresh locked states for each method. Record the target,
lock before and after, player level, live skill, relevant modifiers, outcome
and motion. Distinguish unlocking, requesting motion and actual passage.

- **Source and picking.** Start with `placement-00001/record-00284`. Verify
  the installed source, guarded overrides, high nibble and lookup. The current
  fixture expects raw 16 → lock 2. Compare DFU `Utility/RDBLayout.cs`,
  `AttemptLockpicking` and `Game/Formulas/FormulaHelper.cs`. Check success,
  failure, same-skill retry rejection, improved skill, one roll and practice
  per genuine attempt. Preserve failed-skill state for its approved lifetime.
- **Bashing.** Trace a real committed strike through COMBAT and LOC. Compare
  DFU [WeaponManager](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/WeaponManager.cs) and `DaggerfallActionDoor.AttemptBash` with
  COMBAT-006. Stock interior chance is `clamp(20 − lock, 0, 100)`, **18%**
  if the live lock is 2. Check controlled rolls 18 and 19 for that lock,
  a harder lock, actual armed and unarmed delivery, costs, duplicate impacts,
  target changes and further swings. Require one draw per eligible strike,
  no cumulative weakening and no success draw on moving, unlocked, magically
  held or ineligible doors. One first-swing success is plausible. Fix defects
  found in eligibility, source interpretation, math or delivery. Report any
  balance proposal separately if the approved rule already works.
- **Open.** Trace DFU [Open.TriggerOpenEffect](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/Mysticism/Open.cs) and
  compare with our [object utility contract](../MAGIC_OBJECT_UTILITY_CONTRACT.md).
  Verify normal selection, paid preparation and activation within stock reach
  on the source lock. Cover power below and equal to difficulty, consumption
  on genuine failure and success, no duplicate payment or fallback toggle,
  preservation on stale, moving or invalid targets, and cancellation when both
  Open and Lock are prepared. Verify Info remains safe. Label controlled
  level, spell access or setup separately from ordinary play.

## Authority, implementation and evidence

Read the relevant portions of [IMP-021](../tasks/IMP-021.md),
[IMP-042](../tasks/IMP-042.md), [IMP-064](../tasks/IMP-064.md) and the
[approved decisions](../../design/GAMEPLAY_DECISIONS.md). Follow MOVE-018,
[MOVE-019](../../design/systems/MOVE/MOVE-019.md), MOVE-021/022, LOC-017,
[RULE-009](../../design/systems/RULE/RULE-009.md),
[COMBAT-006](../../design/systems/COMBAT/COMBAT-006.md) and MAGIC-027.
Use [retrieval](../WORLD_RETRIEVAL_CONTRACT.md) and
[mechanism ownership](../../../main_project/scripts/loc/MECHANISMS.md).
DFU supplies evidence. Flag material design conflicts and continue independent work.

Under `main_project/scripts/`, follow `session/session_shell.gd` through
`move/world_interaction.gd` and `move/interaction_targets.gd` to the actual
target owner. Check `ui/hud_notices.gd` and `ui/gameplay_hud.gd`. Keep lock
state and motion in LOC, pick math in `rule/lockpicking.gd`, settlement in
`combat/physical_settlement.gd` and prepared powers in `magic/object_spells.gd`.
Preserve scoped state, current SAVE boundaries and noncrushing behavior.

Start with small maintained reproducers. Reuse these focused selectors as
applicable from the repository root, running independent headless and rendered
checks for affected behavior. Add a short selectable case if the existing
course doesn't reach the issue.

```powershell
& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage interaction
& ./main_project/tools/verify_ph_doors.ps1 -Mode headless -Focus doors
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage doors
```

The [HUD evidence](../evidence/PH-HUD-UPDATES-2026-12-12.md) and
`tests/ph_hud_cases.gd` cover a quiet unlocked inspection.
[D1](../evidence/IMP-042-D1-2026-12-03.md) and `tests/ph_door_cases.gd`
provide the survey-lock landing and source route. Check the fixture's
package and loose lock overrides. The [magic ledger](../evidence/MAGIC-OBJECTS-2026-12-10.md)
and `tests/magic_object_cases.gd` use extended reach and a previously unlocked
door locked by a spell. Preserve those assertions and add the missing natural
lock case. Survey starts and direct owner calls alone cannot prove player input
or visible feedback. Reuse unaffected evidence with identities and limits.
Run a separate-process restore for changed persistent behavior.

Keep activation work event-driven. If target scanning, HUD refresh or door
updates change, follow [performance engineering](../PERFORMANCE_ENGINEERING.md).
Compare idle versus repeated activation before and after on the same PH view.
Record targets queried or notice redraws and confirm no new idle scans,
duplicate actions or growing history.

## After the fixes — mod support review and delivery

Review the working changes with `review-mod-support`. Follow
`main_project/content/move/interactions.json`, `loc/mechanism_profiles.json`,
`loc/mechanism_layouts.json`, `ui/hud.json` and `magic/object_models.json` through
DATA to the real consumers. Check applicable mode mappings, permitted descriptions,
reach, routing, wording, thresholds, lock corrections, pick and bash tuning and
Open policy. Preserve stable IDs, validated field ownership and source guards.
Exercise an installed override, a later loose winner and invalid contributions
with useful attribution and safe rejection. Verify the visible or mechanical
effect in PH. Keep Info safe and permissions intact. Fix in-scope gaps, rerun
affected checks and record remaining limits.

Return the mode comparison, findings and changes by report, actual lock values
and bash odds, Open results, mod review, focused test evidence and a short human
retest route. Update the applicable evidence and contracts. Clean only this
task's exact inactive outputs. Leave changes uncommitted for user review.
Comprehensive checkpoints, broad matrices, exports and formal acceptance remain
deferred pending separate explicit authorization.
