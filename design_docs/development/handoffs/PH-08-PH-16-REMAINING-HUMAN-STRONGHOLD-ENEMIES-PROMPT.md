# PH-08 / PH-16 — Finish the Human Stronghold enemy roster

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement the seven missing enemies, qualify them in ordinary Explore
Privateer's Hold and fill the last eight dry rest and loiter positions.
Finish with a focused mod support review, repair in-scope defects and retest.**
Deliver the working changes, maintained checks and evidence in this assignment.

At the appropriate player level, an alerted rest can produce a genuine
Spellsword, Centaur, Knight, Barbarian, Orc Warlord, Wraith or Vampire.
The player can dismiss the warning, recognize and fight that foe, save and
resume the encounter, or defeat it and take its surviving possessions.
The same reusable archetypes should be available to supported DATA overrides.

## Scope and authority

* Follow [AGENTS.md](../../../AGENTS.md) including timing, read-only inputs,
  Default UI fidelity and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared at `c6edee6` on 2026-12-20. Recheck HEAD, local work, callers,
  resolver inputs and current evidence before editing. Work in GDScript
  and replaceable data. Preserve user changes, real saves and active mods.
* Start with [IMP-020](../tasks/IMP-020.md), [IMP-049](../tasks/IMP-049.md)
  and [IMP-039](../tasks/IMP-039.md). Read [PH-07/08](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#population-and-combat),
  [PH-16](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery)
  and the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  Follow the linked NPC-005–011, NPC-013–016, CORE-019/020, TIME-009–011,
  RULE-019/020 and COMBAT-015–017 specifications at these joins.
  Apply [approved gameplay decisions](../../design/GAMEPLAY_DECISIONS.md)
  including PROJECT-DATA-D01, NPC-007-D04, NPC-011-D05, COMBAT-015-D13,
  CHAR-022-D07 and [approved GADs](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
* [The preceding implementation](../evidence/PH-16-REST-ROSTER-2026-12-20.md)
  landed with focused checks, immediate spell preparation and per-table
  diagnostic attribution. It leaves human acceptance open. Reuse its eight
  existing types and 12 occupied slots. This assignment covers higher-level
  **ambient** selection and the spells needed by the new casters. Leave
  [fresh entry and return policies](../DUNGEON_POPULATION_CONTRACT.md#opening-assignments-2026-12-19),
  the 25 fixed and 17 random markers, the Nightblade's existing single tier,
  water, other locations, player creation, weapon poison coatings and full
  transformation gameplay to separate work. Preserve both opening settings.
* Work in dependency order. Establish sources and baseline, build the
  noncasters and shared equipment, resolve the spell and flight requirements,
  then qualify the complete table. Finish all seven in this assignment.
  If a real dependency fails, identify the exact gap, keep an unsupported
  position unavailable and continue independent work. No substitute actors,
  stripped spell lists, placeholder art or claims of full coverage with gaps.

## 1. Check the baseline and source roster

Take the section 4 baseline **before edits**. Trace pinned DFU 1.1.1 under
[Assets/Scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Compare `Utility/RandomEncounters.cs` (HumanStronghold index 2 and
`ChooseRandomEnemy`), `Utility/EnemyBasics.cs`, `Game/Entities/EnemyEntity.cs`,
`Game/Formulas/FormulaHelper.cs` and `Game/Items/ItemHelper.cs` against
the actual CLASS files, MONSTER.BSA careers, SPELLS.STD and media.
Record hashes, mapping, licensing, corrections and intentional differences.
Keep classic files external and reference sources read-only.

These are the **only zero-based additions** to [rest.json](../../../main_project/content/time/rest.json)
at `time.rest:policies#dungeon/encounters/tables/2`. Use stable IDs such
as those below, following [stronghold.json](../../../main_project/content/npc/stronghold.json).
HP per level feeds the class health roll. Monster columns give fixed level,
inclusive HP range and raw armor. Map chances are per mobile.

| Slot | Archetype | DFU mobile and career | Level / HP / armor | Loot / map | Distinguishing behavior |
| --- | --- | --- | --- | --- | --- |
| 7, 16 | `dungeon-spellsword` | 129 · CLASS01 | Player · 12 HP/level | P / 1% | Knights and Mages, tiered magic, melee |
| 8 | `dungeon-centaur` | 8 · ENEMY008 | 5 / 14–46 / 6 | C / 1% | Centaurs, Centaurian, 5–15 natural, outfit 1 |
| 9 | `dungeon-knight` | 145 · CLASS17 | Player · 18 HP/level | T / 1% | Knights and Mages, finite bow, ordinary class |
| 12 | `dungeon-barbarian` | 143 · CLASS15 | Player · 25 HP/level | T / 0% | Criminals, finite bow |
| 13 | `dungeon-orc-warlord` | 24 · ENEMY024 | 16 / 20–90 / 0 | T / 2% | Orcs, Orcish, 5–50 natural, outfit 2 |
| 15 | `dungeon-wraith` | 23 · ENEMY023 | 15 / 30–90 / 0 | I / 1% | Undead, spectral flight, 20–45 natural, caster |
| 19 | `dungeon-vampire` | 28 · ENEMY028 | 19 / 28–154 / −2 | Q / 3% | Undead, grounded, 20–50 natural, caster |

Expect **20 populated positions, 15 distinct types**. Repeated positions
are weights. Both Spellsword slots use one identity. Do not change encounter
odds or the level windows to make the newcomers appear at level one.

## 2. Build playable residents

Use [construction](../NPC_CONSTRUCTION_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md),
[sensing](../NPC_SENSING_CONTRACT.md) and the [prior enemy comparison](../evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md).
Paths below are relative to [main_project](../../../main_project/).

* Follow `scripts/data/enemy_archetypes.gd` through
  `scripts/npc/enemy_construction.gd`. Bind every required record through
  the existing shipped adapters. Validate career attributes, armor by part,
  skills, body dimensions, weight, allegiance, language, Speed, sight,
  doors, attacks, reactions, sound, art and remains. Respect existing public
  name and corpse disclosure. Keep Knight distinct from City Watch and
  Vampire distinct from Vampire Ancient. Shared art never determines stats.
* Under [IMP-019](../tasks/IMP-019.md), [IMP-041](../tasks/IMP-041.md)
  and [RULE-012](../../design/systems/RULE/RULE-012.md), check the actual
  weapon versus first natural component, then material eligibility. Wraith
  and Vampire see through invisibility and require Silver or better on the
  applicable weapon route. Check below/at threshold, feedback, unarmed
  bypass and no fallback hit. Keep Skeleton-specific modifiers separate.
  Exercise real [finite archery](../PHYSICAL_ARCHERY_CONTRACT.md) for
  Knight and Barbarian. `Game/EnemyMotor.cs` lines 132–137 distinguish
  Spellsword's spell animation from bow capability.
* Use [dry flight](../NPC_MOVEMENT_CONTRACT.md#p2-dry-innate-flight-2026-12-07)
  for Wraith. Check placement lift, clearance, doors, pursuit, collision,
  interruption and supported midair restore. Keep base weight zero with an
  explicit ineligible [knockback policy](../../design/systems/COMBAT/COMBAT-012.md).
  See `Game/WeaponManager.cs` and `scripts/rule/knockback.gd`. Never invent
  mass, divide by zero, grant wall passage or disable force on other flyers.
* Follow [IMP-021](../tasks/IMP-021.md), [outfits](../../../main_project/content/npc/outfits.json),
  [loot](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
  and [corpse preparation](../CORPSE_PREPARATION_CONTRACT.md). Humans draw
  variant 0/1. Centaur uses 1 (75% per armor piece). Add variant 2 for
  Warlord with the same 122–127 weapon pool and 90% armor chances.
  Retain player-aware quality, correct equipment and conflicting-hand rules.
  Preserve the first 47 source rows in `content/items/loot.json`. Reuse
  compatible C/T tables and bind P/I/Q with per-mobile profiles. Verify
  I's zero gold and MI/RL chances, Q's 35% clothing, P's 10% books, map
  rates above and independent 3% potion / 2% recipe supplements. Keep
  [special loot](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries),
  legitimate empty outcomes, carried versus equipped items and original
  possession IDs through defeat, inspection, pickup and restore.

### Animation and feedback

Reuse the [classic catalog](../../../main_project/content/npc/classic_visual_inventory.json)
and [presentation contract](../ENEMY_PRESENTATION_CONTRACT.md). Check
`Internal/DaggerfallMobileUnit.cs`, local texture frames, pivots, directions,
mirroring, spectral rendering, shadow/blood flags, cast versus bow states,
parry, attack, death and creature audio. Existing gallery art alone proves
neither combat nor in-world timing. Follow [IMP-024](../tasks/IMP-024.md).

Trace [multiple contacts](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md#multiple-contacts-in-an-animation-2026-12-15)
through `scripts/combat/enemy_attacks.gd` and `scripts/av/enemy_visuals.gd`.
Compare each source variant, weight, displayed frame, marker and recovery.
Centaur's second sequence has two contacts. **Orc Warlord's third sequence**
contains the C# expression `4 -1` (one value, 3). The current inventory
shows `41`. Check `tools/build_enemy_visual_catalog.gd::sequence`, correct
the narrowly matching extraction and affected record, and add a small
reproducer. Keep its two actual markers, with no invented extra contact.
Avoid unrelated catalog regeneration. Preserve mod-authored values.
COMBAT owns the marker cursor through skipped frames, interruption and retry.

## 3. Qualify the three casters

Read [IMP-033](../tasks/IMP-033.md), [IMP-034](../tasks/IMP-034.md),
[IMP-058](../tasks/IMP-058.md), the [spell crosswalk](../evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md#spell-crosswalk)
and [autonomous casting contract](../ENEMY_SPELLCASTING_CONTRACT.md).
Trace `EnemyEntity.cs` lines 62–76, 352–386 and `SetEnemySpells`,
`Utility/DaggerfallSpellReader.cs`, `Game/MagicAndEffects/EntityEffectBroker.cs`
and the relevant effect implementations. Reconcile the classic **index**
with the stable source record ID. The following decimal suffixes are for
`classic-spell-NNN` on the local SPELLS.STD beginning `d8b34e983a9c` (SHA-256).

| Actor | Source index or tier | Expected suffixes in order |
| --- | --- | --- |
| Wraith | 0x1C, 0x1F | 026 Far Silence, 029 Lightning |
| Vampire | 0x33 | 047 Sleep |
| Spellsword | 0 · levels 1–2 | 015, 019 |
| Spellsword | 1 · levels 3–5 | 020, 021, 029 |
| Spellsword | 2 · levels 6–8 | 005, 006, 020, 023, 029 |
| Spellsword | 3 · levels 9–11 | 007, 046 |
| Spellsword | 4 · levels 12–14 | 007, 009, 013, 057, 062 |
| Spellsword | 5 · levels 15–17 | 007, 009, 013, 032, 057 |
| Spellsword | 6 · levels 18+ | 007, 009, 013, 027, 029, 032, 057 |

* Verify `min(level / 3, 6)` with integer division, including unused low
  tiers, using the actual assigned class level. Check every component,
  purpose, target, element, cost, usefulness, legal release, defense,
  effect, art and cue. Use `scripts/data/item_spell_inputs.gd`,
  `scripts/magic/definitions.gd`, `scripts/data/npc_spellcasting.gd`,
  `content/npc/spellcasting.json` and `scripts/npc/spellcasting.gd`.
  Keep the existing input-specific Free Action correction and later overrides.
* [Resource models](../MAGIC_RESOURCE_EFFECTS_CONTRACT.md) exist, but
  `content/magic/resource_spells.json` lacks the corresponding classic
  mappings for 1/1, 4/2 and 11/9. Qualify the missing bindings and check
  other records sharing them. Sleep is projectile fatigue damage over time.
  Wizard Rend (032) combines magicka damage **and** paralysis in order.
  Energy Leech (062) transfers actual fatigue lost. Check Balyna's Antidote
  (057) against real poison state. Preserve proper units, defense, actual
  payment and [exhaustion](../MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md).
  Keep CHAR-022-D07's pre-mutation rejection of newly depleting NPC fatigue.
  Check targeting and infighting without a stuck cast or recurring failure.
* **Vampire boundary.** Implement mobile 28's combat and Sleep. Keep the
  mixed infection branch in `FormulaHelper.OnMonsterHit` explicitly deferred
  under the [ordinary condition contract](../MAGIC_CONDITIONS_CONTRACT.md),
  [IMP-048](../tasks/IMP-048.md) and [MAGIC-028](../../design/systems/MAGIC/MAGIC-028.md).
  Document the shared vampirism/Plague roll and missing downstream owners.
  Do not turn it into a standalone Plague roll, persist an inert infection
  or start player transformation. Record the poison-coating follow-up for
  the three classes and Centaur under the existing separate scope.

## 4. Baseline, integration and evidence

Use PowerShell 7 from the repository root with [the rest launcher](../../../main_project/tools/verify_ph_rest.ps1).
Check fixture files, resources and selected inputs first. The first command
stops after DATA and rule checks. The second supplies a matched control.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-rules
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-writer
```

* Use [the last passing writer](../evidence/PH-16-REST-ROSTER-2026-12-20.md#cost-and-evidence-boundaries)
  if still comparable. Otherwise measure before edits. Its root is
  `main_project/tests/.runs/ph-rest-headless-6cf4110aadc54561bc104cc51f47d317`.
  Compare `source-identity.json`, `encounter-writer-fixture.json` and
  `encounter-writer-result.json` against the new printed root. Same 4.7.2,
  60 FPS cap, project import cache, empty disposable user storage, no extra
  capture or OS cache flush. Use the default 42 residents, 13:30 opening,
  `0c` plus 31 zero bytes and nine-hour request. Expect Archer, gate +63,
  interruption +70, one hour credited and 19 population draws. Previous
  preparation and synchronous drive were 13,770,379 and 286,805 µs.
  Compare separately without competing work or a new timing threshold.
* Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
  Compare unchanged opening, quiet loiter, a new caster's activation and first
  eligible update. Account for one versus several spells, placement probes,
  preparation, sprite realization and useful results. No extra idle scans,
  per-frame catalog reads or speculative spawning. For shared scheduling or
  caching changes compare alternatives and one controlled growth case.
  New records require `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
  Reconcile every per-resource delta before editing [stock_composition.gd](../../../main_project/tests/stock_composition.gd),
  then repeat after corrections.

Extend [ph_rest_cases.gd](../../../main_project/tests/ph_rest_cases.gd)
and its launcher with small selectable stages, recording new fixture, seed,
level, classic career, spell and media inputs. Stop on failed setup.

1. Check source and resolved records, grants, contacts, media, gear and
   invalid references before entering PH. Update `STRONGHOLD`,
   `encounter_rules` and `verify_window` against independent source values.
   Preserve existing level-one rolls 80/81/95/96. Level 5/96 reaches 0–7,
   6/96 reaches 0–19, 10/80 reaches 7–13 and 25/1 reaches 14–19.
   Check every ordered pick and bound, both Spellsword slots, repeats,
   short lists and empty mod windows. No extra RNG for missing slots.
2. `predict_stock`, `STOCK_ROUTES` and `verify_resident` currently assume
   level one or the earlier four types. Extend the independent expectations.
   **No level-one seed reaches any new slot.** A level 4 player with a
   percentile of 80 or below can reach the first Spellsword. At level 6,
   percentiles 96–100 can reach every slot. Exercise each new foe through
   production rest selection, actual MOVE placement and NPC activation,
   distributed across timed sleep, heal-until and loiter. Use the new
   stock table, controlled eligible levels and deterministic draws. Include
   a real elevated CHAR level with unmodified odds and a stock R control
   submission. See [progression checks](../../../main_project/tests/ph_progression_cases.gd).
   A controlled level input as in [visit checks](../../../main_project/tests/ph_visit_checks.gd)
   can isolate selection. Never save a fabricated progression record or
   relax the level-one opening validator. Label override-only cases.
3. Follow `scripts/time/rest_activity.gd` → `scripts/npc/rest_encounters.gd`
   → `scripts/rule/dungeon_encounter.gd` → `scripts/move/actor_placement.gd`.
   Preserve [admission and alert](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters),
   current WORLD type and CHAR level, 1/36 per eligible minute, one request,
   uncapped stock, 8–20 horizontal metres and 48 attempts. Check blocked
   placement, technical retry, stale work, zero quiet draws and one
   interruption before coincident recovery. Keep previously earned hours
   and zero loiter recovery. All 42 marker assignments stay intact.
   Exercise live attacks, paid spell delivery for each caster, resisted or
   interrupted outcomes and representative keyed corpse retrieval.
4. Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and
   [caster persistence](../ENEMY_SPELLCASTING_CONTRACT.md#native-boundary).
   TIME gates SAVE until settlement. NPC holds selection and unfinished
   construction, then the activated ID through relevance and `prepare_ambient`.
   Release on completion, cancellation or retirement. Retry the same actor,
   time, rolls and gear. No journals or duplicate grants. Keep current
   residents, MOVE poses, CHAR pools, ITEM custody, MAGIC books, effects,
   timers and remains for their actual consumers. Preserve [PH-21 retirement](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
   and successful-return reset. Test immediate settled SAVE and automatic
   cold reader with a new equipped caster and a flying Wraith. Check
   `scripts/npc/native_persistence.gd` and `scripts/world/dungeon_population.gd`
   for current identity, layout and locked table membership. Verify alert,
   spells, cadence, loot and resumed combat without reactivation. Reject
   incompatible links before mutation. No migration.
5. Run focused **independent headless and rendered** checks on the new
   paths. Use `-Mode rendered` with the new selectors. Check placements,
   combat frames and sounds for all seven at comparable scale. Before
   changing UI or feedback, trace the DFU trigger through localized text,
   controls and dismissal, including `Game/UserInterfaceWindows/DaggerfallRestWindow.cs`
   message 354. Compare stock captures with available source measurements
   and screenshots. Check cue timing, focus and return to combat separately.
   Reuse [earlier evidence](../evidence/PH-16-REST-ROSTER-2026-12-20.md#verification-ledger)
   for unchanged level-one behaviors after checking dependencies. New
   table assertions, grants and consumer paths need current evidence.

## 5. Finish with mod support review, repairs and delivery

**After implementation use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Repair in-scope findings, add focused regression coverage and rerun affected
checks.** Use disposable installed packages, loose overrides and save roots.
Follow [the current table contract](../REST_ACTIVITY_CONTRACT.md#modding-encounters),
[NPC customization](../../../main_project/content/npc/README.md) and
[the preceding repairs](../evidence/PH-16-REST-ROSTER-2026-12-20.md#save-and-mod-review).

* Follow shipped → installed → loose definitions into actual play. Change a
  weighted list, override a new actor's gear or attacks and a caster tier or
  purpose. Show the actual selected foe, equipment or committed action and
  changed spell behavior. Check an unrelated odds patch, then a competing
  table replacement. Verify preserved fields, stable IDs, correct winning
  file and diagnostic path, menu lock and restart for external changes.
* Reject broken dependencies such as a missing hostile, mismatched flying
  policy, invalid frame or marker, unsupported tier component or bad loot
  reference. Distinguish a broken definition from a bad reference. If A
  breaks a reference and B patches an unrelated field, identify A and
  recover without losing B. No partial publication or silent stock fallback.
  Restore a compatible modded arrival, reject incompatible content safely
  and verify recovery when the winner changes. Preserve older supported
  replacements and caps. Compare publication and first use separately.
* The current `encounter-invalid` and `encounter-package` stages are useful
  starting points. The latter starts `encounter-loose` and `encounter-reader`
  in separate processes. Preserve the existing Nightblade fault checks.
  `encounter-uncapped` also asserts the inherited stock array. Select
  affected cases only. If changing the rest reference projection, run
  `& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage rest-projection`.

Update the rest and population contracts, relevant NPC, combat, loot and
spell provenance, PH review, task execution notes and focused evidence.
Report changed files, exact inputs and run roots, before/after costs,
expected versus actual results, reviewed captures, defects, repairs,
evidence reuse and limitations. Give a short human route with an eligible
level or a documented disposable demo override. Preserve compact reports
and unique inputs. [Clean up](../RUN_ARTIFACT_CLEANUP.md) only this task's
known inactive outputs. Leave changes uncommitted for user review.

Higher-level marker selection, mixed Vampire infection, full PH-20
continuation, human acceptance, parent tasks and milestones remain open.
**PH-25, comprehensive qualification, broad regression, performance and
platform sweeps and Windows debug/release exports remain deferred, awaiting
explicit user instruction and authorization.** This prompt and its mod
review grant no such authorization.
