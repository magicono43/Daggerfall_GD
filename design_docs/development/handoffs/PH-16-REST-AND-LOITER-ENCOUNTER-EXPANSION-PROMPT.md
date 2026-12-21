# PH-16 — Expand rest and loiter encounters in Privateer's Hold

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement and verify Warrior, Rogue, Grizzly Bear and Nightblade encounters
through ordinary Explore Privateer's Hold. Finish with a focused mod support
review, repair in-scope defects and retest.** Deliver working changes and
evidence in this assignment. Leave changes uncommitted.

A player who alerts an enemy, escapes immediate danger and rests or loiters
can be interrupted by one of these four foes. After dismissing the warning
the player can fight that same enemy, save and reload, or defeat it and
inspect its remains. Keep the existing encounter gate odds and ordinary controls.

## Authority and scope

* Follow [AGENTS.md](../../../AGENTS.md), including timing, verification,
  Default UI fidelity and read-only sources. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared against `ae1d4b4` on 2026-12-20. Recheck HEAD, local edits,
  actual callers and delivered evidence. Preserve user work and saves.
* Start with [IMP-049](../tasks/IMP-049.md) and its approved dungeon subset,
  [IMP-039](../tasks/IMP-039.md) for rest, [IMP-020](../tasks/IMP-020.md)
  for real residents, [PH-16](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery)
  and the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  This contributes to PH-07/08, PH-14, PH-20 and PH-24 within the changed path.
  The existing [encounter delivery](../evidence/PH-REST-ENCOUNTERS-2026-12-15.md)
  and [shared alert amendment](../evidence/PH-SHARED-ALERT-2026-12-15.md)
  supply the real dungeon integration. Full IMP-049 remains outside this assignment.
* Apply [approved decisions](../../design/GAMEPLAY_DECISIONS.md), including
  PROJECT-DATA-D01, CORE-019-D10, NPC-007-D04 and NPC-011-D05. Follow
  [NPC-006](../../design/systems/NPC/NPC-006.md), [RULE-020](../../design/systems/RULE/RULE-020.md),
  [CORE-020](../../design/systems/CORE/CORE-020.md), TIME-009–011 and
  [GAD-01–07 and 09–12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions)
  at the affected boundaries. Use the [current rest contract](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters)
  where older reports describe contributor alerts or a default cap of three.
* Keep this a stock DATA change plus the required coverage, documentation
  and bounded repairs. Exclude new enemy types, new spell tiers, poison
  coatings, higher-level **entry or return** rosters, water, other encounter
  contexts, UI redesign and new mod APIs. Preserve the 25 fixed and 17
  random markers, both [opening policies](../DUNGEON_POPULATION_CONTRACT.md#opening-assignments-2026-12-19)
  and [PH-21 visit retirement and reset](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return).

## 1. Establish the baseline and exact stock table

Before editing, inspect the [launcher](../../../main_project/tools/verify_ph_rest.ps1)
and [rest fixture](../../../main_project/tests/ph_rest_cases.gd). Check fixture
inputs and classic resources, then take this short pre-change baseline from
the repository root in PowerShell 7.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter
```

Record the printed `main_project/tests/.runs/ph-rest-headless-<guid>`,
`source-identity.json`, fixture and `encounter-result.json`. Use a fresh
process and empty disposable user storage each time, same classic source,
60 FPS cap, default opening, DATA clock, nine-hour request, no interactive
mode or extra capture. Record cache conditions. Compare the same stage
afterward, or the identical timed portion of `encounter-writer` before saving.
Compare `observations.encounter.duration_usec`, population draws, placement
and committed result. Separate preparation time and explain any changed
body, gear or probe work. Use the quiet loiter control for zero draws.
Keep runs uncontended. These are observations, with no timing threshold.

Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
The stock path serves ten-minute batches in a five-block visit starting
with 42 residents. Only eligible minutes need gates, successful gates need
selection, and selected foes need placement. Keep idle frames and passive
queries free of encounter work. Preserve the uncapped shortcut that skips
the capacity scan. Check a stock-sized and a short overridden table. If
shipped domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile deltas. Seven replacements inside one array should add none.

Trace pinned DFU 1.1.1 [HumanStronghold and ChooseRandomEnemy](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RandomEncounters.cs)
(lines 88–115, 1334–1346, 1471–1526). Under the same `Assets/Scripts/`,
check `Game/Entities/PlayerEntity.cs` minute loop and dungeon branch,
`Game/Formulas/FormulaHelper.cs` (`RollRandomSpawn_Dungeon`) and
`Game/Utility/FoeSpawner.cs`. Record provenance, licensing and partial-roster
differences. Leave DFU and classic data read-only.

In [rest.json](../../../main_project/content/time/rest.json), change only
`time.rest` → `policies` → `dungeon` → `encounters.tables["2"]` for stock.
Use [existing archetypes](../../../main_project/content/npc/stronghold.json).
The following is the complete **zero-based** target.

| Positions | Stock value | Change |
| --- | --- | --- |
| 0, 10, 18 | `dungeon-warrior` | Enable all three |
| 1, 11 | `dungeon-rogue` | Enable both |
| 3 | `dungeon-grizzly-bear` | Enable |
| 5 | `dungeon-nightblade` | Enable |
| 2 | `dungeon-rat` | Keep |
| 4, 14 | `dungeon-archer` | Keep both |
| 6 | `dungeon-bat` | Keep |
| 17 | `dungeon-orc-shaman` | Keep |
| 7, 8, 9, 12, 13, 15, 16, 19 | `""` | Leave Spellsword, Centaur, Knight, Barbarian, Orc Warlord, Wraith, Spellsword and Vampire unavailable in that order |

Expect **12 populated positions, eight distinct types, eight holes**.
Choose the inclusive level window first, then skip holes and keep duplicate
weights in order. No global compaction, substitution, reroll or fallback.
The opening preference must never gate ambient Warrior or Nightblade.

## 2. Follow one encounter through its owners

Trace these callers under [main_project/scripts](../../../main_project/scripts/)
before changing behavior. Reuse each existing owner.

1. `ui/rest_view.gd` → `time/rest_activity.gd` → `npc/rest_encounters.gd`.
   Keep timed sleep, heal-until and loiter. Distinguish [admission](../REST_ACTIVITY_CONTRACT.md#current-threat-policy)
   from alert. A hostile seeing its player target or a real nearby-enemy
   denial refreshes the shared alert. It remains eligible through age 480
   minutes unless cleared. Permission checks cannot raise it. Preserve
   offsets 0–11 of 144, 1/36 per eligible crossed minute, zero draws when
   ineligible, the actual WORLD visit/type and **current CHAR level**.
2. `rule/dungeon_encounter.gd` uses `npc-population`. Distinguish gate,
   window roll, optional pick and placement draws. Stop the batch at one
   selected request. `move/actor_placement.gd` and `npc/enemy_construction.gd`
   check real dry support, capsule, walls and occupants at 8–20 horizontal
   metres, up to 48 directions. Exhaustion consumes the opportunity and
   permits rest to continue. Only committed activation interrupts for this
   spawn, even beyond 12 m. Settle once at the committed segment endpoint
   before coincident recovery. Keep earlier credited hours, discard partial
   recovery and grant no sleep recovery or Medical practice for loiter.
3. Compare [Warrior](../evidence/PH-RANDOM-SPAWNS-2026-12-19.md#warrior),
   [the other three definitions](../evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md#new-playable-definitions)
   and [current tactics](../../../main_project/content/npc/README.md).
   Check level, vitals, team, art, attacks, sensing and remains against the
   selected definition. Humans use player-level construction, real outfits,
   equipped gear and finite bow supply. Nightblade retains bow priority and
   the current single Ice Bolt / Ice Storm tier, including its documented
   higher-level clamp. Grizzly Bear is level 4 with natural attacks and no
   equipment or keyed treasure. Preserve [current enemy loot](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
   and [special drops](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries)
   for Warrior T, Rogue O and Nightblade U, including distinct mobile chances,
   player-aware gear and ITEM custody. The older ordinary-only limits have changed.
4. Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and the
   [rest records](../REST_ACTIVITY_CONTRACT.md#record-purpose-and-release).
   TIME retains only unsettled delivery. NPC holds the selected request and
   completed setup needed by construction, MOVE and relevance until settlement
   or cancellation. Preserve the same decisions on technical retry. Release
   stale work on retirement. Keep current residents, alert, equipment, spells,
   deaths and remains for their owner-defined lifetimes. No new history,
   schema or migration. Block SAVE during settlement. Check
   `npc/native_persistence.gd` and `world/dungeon_population.gd::validate_links`
   for independent ambient identity, visit and locked table membership.

## 3. Demonstrate the changed behavior

Extend the maintained fixture and launcher where needed. Record any new
selector and its inputs in the run identity. Keep checks small, stop on
invalid setup and distinguish controlled inputs from real integrations.

* Start with a fast DATA/RULE check of the **resolved** array and each
  reachable pick, including counts and order. Update `encounter_rules()`
  against independent DFU-derived expectations. At level 1, rolls 80, 81,
  95 and 96 yield slots 0–5, 0–2, 0–2 and 0–3 respectively. At roll 96
  compare levels 5 and 6 (0–7 versus all 20 before filtering). Level 10
  roll 80 leaves only 10 and 11. Level 25 roll 1 leaves 14, 17 and 18.
  An empty window spends no pick draw. Keep short mod lists valid.
* The current `encounter` and `encounter-writer` use `0c` plus 31 zero
  bytes. The [classic opening](../evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md)
  uses zero prior population draws. Alternate uses 17. Preserve the classic
  gate at elapsed minute 63, interruption at 70 minutes and one recovered
  hour. Independently derive the new exact pick for this seed, following
  [the independent stream example](../../../main_project/tests/ph_stronghold_cases.gd).
  Replace any stale Rat expectation with the proven result. A membership
  assertion alone loses coverage. Explain any changed draws or distance.
* Exercise **all four** as actual spawned residents across timed rest and
  loiter, plus a focused heal-until interruption with a real deficit. Cover
  both sleep and loiter with the expanded stock table. Use reproducible
  seeds or controlled opportunities through the same owners. Keep one
  unmodified stock chance route. Avoid a mode-by-foe matrix. Verify exactly
  one added actor per activation, all 42 original assignments intact, correct
  placement, usable combat and presentation. Check representative human
  combat, Nightblade grants and bow priority, bear melee, keyed corpse loot
  and empty bear remains. Inspection, defeat and retry cannot reroll gear.
* Use `encounter-writer` for an immediate settled native save and its
  automatic separate-process `encounter-reader`. Include a newly enabled
  equipped human, preferably Nightblade, using a second controlled seed if
  needed. Check identity, assignment, pose, pools, spell grants, item IDs,
  equipment, ammo, clock, deadline and resumed play. Expect restoration
  availability once for the foe, with no activation, reroll or grant. Reject a mismatched
  ambient association before mutation. Preserve the playable session.

Use independent headless and rendered evidence for the affected play path.
These existing commands include the cold reader without `-Interactive`.
Reuse their shared timed portion for the baseline comparison above.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-writer
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage encounter-writer
```

The fixture opens Rest with R, then `start_owned()` calls TIME directly.
Also submit a real choice through the stock controls, observe interruption, dismiss the
message and resume play without input leakage. Before editing, trace
[DaggerfallRestWindow.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallRestWindow.cs)
from selection through `GameManager_OnEncounter`, abort and message 354.
Compare a focused stock render at matching scale with available DFU images
and source measurements, including the visible foe after dismissal. Follow
[approved popup behavior](../REST_ACTIVITY_CONTRACT.md#data-presentation-and-save).
Check localized threat feedback, focus, counters, cues and timing separately.
Keep enemy details hidden in the warning. Document differences and visual
limits. No new player-facing controls are expected.

## 4. Finish with mod support review, repairs and delivery

**Run [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after the implementation. Fix defects within this scope, add regression
coverage and repeat affected checks before reporting.** Use disposable
packages, overrides and saves. Follow [the patch contract](../REST_ACTIVITY_CONTRACT.md#modding-encounters)
and [rest_policy.gd](../../../main_project/scripts/data/rest_policy.gd)
from discovery through DATA validation, publication, live selection and restore.

* Install a `data.rest-policy-v1` package changing table `"2"` to a short
  ordered list with a repeated new type and a hole. Patch odds separately in
  `Overrides/rest.json`. Verify attribution, unchanged table/order and a
  real selected spawn. Then override the same table loosely, prove the
  winning list replaces that key and preserves unrelated fields, and recover
  the installed winner on removal and fresh publication. Check locked content
  and a compatible modded save. Preserve old complete replacements, optional
  contributor mode, explicit caps and the zero-cap stock shortcut.
* Reject a missing or unsuitable archetype and malformed values atomically.
  With a later unrelated patch, check the diagnostic identifies the offending
  contribution. Correct it and verify recovery retains valid changes. No
  silent stock fallback, partial publication or stale selection.
* Use the smallest applicable stages of the same headless rest launcher.
  `encounter-invalid` covers publication recovery.
  `encounter-mod` covers the installed Thief, loose odds, cap and retry
  after physics. Preserve those controls when adding the new case. Prove
  no second gate, pick, placement, grant, time advance or activation on
  retry. `encounter-uncapped` inherits the changed table and exercises four
  living arrivals. `encounter-edges` isolates exhaustion and mode rules.
  Use `& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage rest-projection`
  if changing reference validation.

The December 15 runs over `740bd61` and `60effe3` establish earlier rest
and shared-alert behavior. The December 19 setting checks over `4cd4d65`
establish the opening draw counts. Recheck stock picks, affected placement,
equipment, restore and inherited tables. Reuse unchanged marker, alert and
explicit replacement cases only after checking their inputs and consumers.
Record which evidence each repair invalidates and why.

Update the rest contract, loot provenance's rest list, relevant PH and IMP
execution notes and a focused evidence record. Report changed files,
source/fixture identities, expected and actual results, exact roots,
performance observations, mod findings and repairs, remaining limits and
a short human route. Distinguish reproduction with a controlled seed from
ordinary encounter frequency. Keep compact evidence and reviewed captures.
[Clean up](../RUN_ARTIFACT_CLEANUP.md) only this task's known inactive
outputs. Leave Git and human acceptance to the user.

The eight missing positions, full higher-level selection and caster parity,
combined PH-20 continuation and wider parent and milestone gates remain open.
**PH-25, comprehensive qualification, broad regression, performance and
platform sweeps and Windows debug/release exports are deferred, awaiting
explicit user instruction and authorization.** This assignment and its mod
review grant no such authorization.
