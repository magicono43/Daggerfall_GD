# M3 playtest 02 · Assignment AA · Stomach Rot

## Assignment

Handle [report 25d only](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#aa-stomach-rot). The player saw current HP fall while maximum HP stayed unchanged. Verify Stomach Rot against pinned DFU 1.1.1 in actual play. **That observation is consistent with DFU.** Demonstrate the timing, amount and affected pool. If they match, add the missing focused coverage and evidence and leave gameplay alone. Repair only demonstrated discrepancies within the approved contracts.

**January 1, 2027 user clarification.** Leave 25e and services for M4. Skip finding, granting, using, testing or implementing cures for disease or poison. This supersedes older assignments referencing AA. Keep [M3](../MILESTONES.md#m3) open for human testing and M4 on hold.

Follow [AGENTS.md](../../../AGENTS.md), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md) and the [shared rules](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#shared-rules-for-every-assignment). Check status, diffs and history against `07c251fb`. Preserve [Y’s Status and Vitals](../evidence/M3-PLAYTEST-02-Y-2027-01-01.md#user-acceptance) and [Z’s accepted visibility and icons](../evidence/M3-PLAYTEST-02-Z-2027-01-01.md#user-acceptance). Use [IMP-034](../tasks/IMP-034.md), [MAGIC-021](../../design/systems/MAGIC/MAGIC-021.md), [D01–D12](../../design/GAMEPLAY_DECISIONS.md#magic-021-interview-decisions) and the [ordinary condition contract](../MAGIC_CONDITIONS_CONTRACT.md) for ownership and approved differences.

## Establish the expected result

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) in the read-only [pinned Game source](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/).

- Follow `FormulaHelper.OnMonsterHit` and `InflictDisease` through `StomachRot.SetProperties` into `DiseaseEffect.GetClassicDiseaseData` (line 222). Ordinary Stomach Rot has HEA 1, every other coefficient zero, an inclusive 1–5 roll and permanent duration. The **illness persists**. Each loss is ordinary, recoverable current health damage.
- `DiseaseEffect.Start`, `AddState`, `MagicRound` and `UpdateDisease` give a susceptible player at level 2 or above a hidden incubation on the infection date. At the first update after the calendar day changes, process each crossed day once. Infection just before midnight can cause symptoms minutes later. Repeated exposure leaves the existing course intact.
- `IncrementDailyDiseaseEffects` calls `DaggerfallEntity.DecreaseHealth`, then `PlayerEntity.SetHealth`. Shield may absorb damage. Maximum HP bounds current HP and never takes this loss. No attribute, fatigue or magicka penalty comes from this illness. Distinguish DFU’s polling and batched HUD notice from this project’s chronological TIME dispatch. Compare outcomes without copying Unity’s polling.

## Trace the live path

Paths below start under `main_project/`. Follow one positive rat or giant bat strike from `content/combat/physical.json` through `scripts/magic/condition_contacts.gd`, the disease saving throw and the weighted candidates in `content/magic/condition_models.json`. Separate the attack’s own HP loss from later disease damage. The [stock profile](../../../main_project/content/magic/condition_profiles.json) is `disease-stomach-rot`. Its zero onset is relative to the **next shared day boundary**. `until_cured` keeps it active beyond the first application despite `ticks: [1,1]`.

Trace [conditions.gd](../../../main_project/scripts/magic/conditions.gd) through `_susceptible`, `_apply`, [timed_calendar.gd](../../../main_project/scripts/magic/timed_calendar.gd), `apply_due`, `_advance` and `release_due`. The one daily `tick_roll` multiplies a constant unit payload. Follow `magic-condition` through [CHAR intake](../../../main_project/scripts/char/actor_state.gd), protection, consequence settlement and release. Inspect detached `vital_committed` outcomes filtered by actor, cause and profile alongside `current.health` and `maximum.health` from `vital_projection(scope, actor)`. UI reads must never drive progression. Keep current illness and source, knowledge, next due time and only unfinished work under [state lifetime](../STATE_LIFETIME_POLICY.md). Preserve exact retry, release and native SAVE boundaries.

## Prove it with a short course

Use disposable storage and a created character. Stage the player at a safe indoor location shortly before midnight. **No full PH walkthrough, levelling grind, random encounter hunt or long travel route.** A controlled clock, eligible level, accepted exposure or selected draws are valid setup. Identify each shortcut. Never apply HP loss by hand, fake a displayed result or treat an injected exposure as proof of a natural infection.

1. **Start small.** [The existing illness case](../../../main_project/tests/status_illness.gd) uses a level-two created player, supplies an accepted source at selection and advances a controlled calendar. Extend it or make a narrow sibling. Check level-one rejection, eligible waiting state, no immediate disease loss or same-day reroll, and no stacked or restarted course on redundant exposure. Use a healthy, unshielded player with enough HP to avoid clamping. Exclude unrelated damage, healing and level changes.
2. **Cross midnight in play.** Use the normal Rest control and a short Loiter spanning midnight. [Loiter](../../../main_project/scripts/time/rest_activity.gd) avoids hourly sleep recovery. Check the interruption at actual HP loss, the settled time, return to play and the next due day. Record before and after current/max HP, requested and applied damage, time and condition draw count. For example, a roll of 3 at 20/25 gives 17/25. Verify a second day and a small multi-day TIME advance with one roll per crossed day, no duplicate, missed or early applications and no new exposure save. Use deterministic endpoint checks for 1 and 5 where practical.
3. **Check the player view.** Compare I’s exact pools with CHAR before and after. Expect hidden incubation, the generic “You feel somewhat bad.” notice on first progression, and the named TEXT.RSC 103 paragraph through H’s second message and Character Sheet Health. Keep stock compact disease and poison icons hidden. Reopening views and pausing spend no draws. Check settled stock renders and input return under [UI fidelity](../../../AGENTS.md#default-ui-fidelity). Reuse unchanged [Z observations](../evidence/M3-PLAYTEST-02-Z-2027-01-01.md#25b-condition-visibility).
4. **Resume safely.** Save the settled symptomatic player just before another boundary. Load in a fresh process through [native reconstruction](../../../main_project/scripts/magic/conditions_native.gd). Verify both HP values, attribution, knowledge and due time, zero replay on load and exactly one new loss when ordinary simulation crosses the boundary. Check one interrupted delivery using the existing `after_intake` fault and the proper TIME retry. Capture stays blocked until settlement. No repeated loss, draw or notification and no retained receipt afterward.

Use independent headless and rendered runs of the affected case. These commands target the existing illness stage from the repository root in PowerShell 7.

```powershell
& ./main_project/tools/verify_ph_status.ps1 -Mode headless -Stage illness
& ./main_project/tools/verify_ph_status.ps1 -Mode rendered -Stage illness
```

The [earlier comparison](../evidence/DISEASE-STATUS-2026-12-19.md#targeted-evidence) checks all profile definitions. [Its native case](../../../main_project/tests/condition_disease_cases.gd) covers Witches’ Pox and Consumption with modified eligibility. Borrow the separate writer and reader pattern from [verify_magic_conditions.ps1](../../../main_project/tools/verify_magic_conditions.ps1) stage `disease-native` for Stomach Rot. Add a focused selector if needed and include new fixture files in run identity. [Contact and retry examples](../../../main_project/tests/magic_conditions_cases.gd) use controlled inputs. If admission needs repair, exercise one real creature strike with controlled draws. Keep the everyday damage check on the unmodified profile.

## Evidence and limits

Record the verdict, a compact day-by-day HP comparison, actual commands, run identities, setup limits, failures, fixes and a short player retest in a linked AA evidence note. Update the queue and affected contracts. Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10). For tests and documentation alone skip benchmarks. Before any recurring code change compare matched idle deadline reads and due-event work, including rolls, commits, spikes and release. Preserve indexed deadlines. Apply [launch cache requalification](../TARGETED_VERIFICATION.md#launch-cache-requalification) for generator edits or a pin mismatch and run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock` for shipped DATA domain, resource or count changes.

Check links, run `& ./tools/validate_documentation_indexes.ps1` and `git diff --check`, and [clean only this task’s eligible output](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy). Leave changes uncommitted and acceptance to the user. PH-25, comprehensive qualification, broad regression, integration, stress, performance and platform sweeps and Windows debug/release exports remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md). Trace [ordinary disease overrides](../../../main_project/content/magic/README.md#ordinary-poison-and-disease) through [validation and publication](../../../main_project/scripts/data/condition_rules.gd), MAGIC, TIME and actual CHAR results. Use a disposable installed package changing `tick_roll` to `[6,6]`, then a loose winner with `[7,7]` in a separate preparation. Keep the same stable ID and supply the complete nested lifecycle for the shallow patch. Verify the winning provider and distinct current HP losses at the same boundary with maximum HP intact. Constant ranges need no random draw.

Reject a reversed range with accurate attribution and no partial publication. Repair and republish, respect play locks and check compatible restore plus rejection of a changed active profile before mutation. Preserve existing localization and independent visibility switches. Fix in-scope defects and repeat affected checks. End the report with mod findings, evidence and any remaining limits.
