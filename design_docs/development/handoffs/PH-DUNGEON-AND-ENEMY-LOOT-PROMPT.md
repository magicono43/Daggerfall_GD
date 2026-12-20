# Privateer’s Hold — Human corpses, enemy loot and dungeon treasure

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
**Reproduce and repair missing human corpse loot first. Audit and correct
enemy and dungeon-pile generation against the pinned DFU reference using
existing items. Verify in play, then review mod support and fix the issues
you find.** Deliver the repairs and evidence in this assignment.

## Player report and scope · 2026-12-20

> I haven't seen any loot on human enemy corpses through my testing atleast.

Treat this as a player-visible failure. The point of loss is unknown.
The player also suspects inaccurate random dungeon piles and enemy drops,
and wants more enemies, especially humans, to yield appropriate loot.
Check both **what gets generated** and **what the player can see and take**.
Do not assume a particular kill method, save, mod, selection preference,
inventory filter or on-screen message. Investigate through the normal game
before asking for any missing reproduction detail.

Use currently implemented items and their real constructors. You may add or
correct tables, pools, bindings and generation rules for existing items.
Leave missing item templates, families and special-item systems for later.
Document the deferred DFU categories, their probabilities and what would
enable them. No placeholder items, blanket guaranteed rewards, second loot
roll on death or arbitrary compensation for unsupported categories.

Follow [AGENTS.md](../../../AGENTS.md) including timing, targeted verification,
read-only sources and user-controlled Git. Use [diagnose-regression](../../../.agents/skills/diagnose-regression/SKILL.md),
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
where applicable. Prepared against `80b8568`. Check HEAD, status and current
interfaces before starting. Use isolated profiles and leave user saves intact.

## Authority and delivered work

This is a bounded PH follow-up to accepted [IMP-021](../tasks/IMP-021.md).
Read [ITEM-020](../../design/systems/ITEM/ITEM-020.md),
[ITEM-022](../../design/systems/ITEM/ITEM-022.md),
[COMBAT-021](../../design/systems/COMBAT/COMBAT-021.md),
[LOC-014](../../design/systems/LOC/LOC-014.md) and
[MOVE-022](../../design/systems/MOVE/MOVE-022.md). Apply their
[decisions](../../design/GAMEPLAY_DECISIONS.md), RULE-026 and approved
[GAD-01/02/04/06/07/08/09](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
as relevant. Use the current [lifetime](../STATE_LIFETIME_POLICY.md) and
[native custody](../M2_CUSTODY_PERSISTENCE_CONTRACT.md) rules over historical
receipt-based examples.

- [Enemy comparison](../evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md),
  [level-one roster](../evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md) and
  [later selection setting](../evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md)
  cover equipment, ordinary tables and population. Their setup checks leave
  the reported human retrieval failure open. In particular, the December 19
  `ph-population-rendered-bbc3009cbf5c4e8394365d14065fbdb6` inventory run
  passed 568 checks. It does not establish visible corpse contents.
- [Dungeon treasure delivery](../evidence/PH-14-G2-2026-12-06.md) established
  eight random sources, physical placement and native retrieval. The G2
  ordinary subset was intentionally limited. Recheck its accuracy. The earlier
  `dungeon-treasure-rendered-9d8f0ecc1ed143bbbaa45355f3383536` passed 141
  writer and 29 reader checks on its recorded build. Both historical roots
  are relative to `main_project/tests/.runs/`. Leave them intact.
- Use the [assignment](../LOOT_ASSIGNMENT_CONTRACT.md),
  [treasure](../DUNGEON_TREASURE_CONTRACT.md),
  [population](../DUNGEON_POPULATION_CONTRACT.md),
  [corpse](../CORPSE_PREPARATION_CONTRACT.md) and
  [retrieval](../WORLD_RETRIEVAL_CONTRACT.md) contracts at the affected joins.

## 1. Trace an actual human from spawn to pickup

First make a small maintained reproducer. Paths below start at `main_project/`.
Use **Explore Privateer's Hold** with stock settings, known seed and ordinary
combat. The default level-one roster in `tests/ph_stronghold_cases.gd` includes
3 Thieves, 6 Archers and 4 Rogues among 42 residents. Verify the live assignments.
Good starting candidates are `placement-00001` records `record-00002` (Thief)
and `record-00005` (Archer). Match the actual source, actor and body.
Check a flag-selected Rogue too. The optional Alternate Random Enemy Selection
can also produce Warriors and Nightblades. Leave the population policy intact.

Track the **same actor** through each step with a bounded test trace. Compare
before and after using the same placement and inputs. Find the first divergence
and fix it at the responsible owner.

1. Follow `scripts/world/dungeon_population.gd` into `scripts/npc/enemy_construction.gd`.
   Resolve the actual archetype, loadout, rolled loot profile, level, body,
   inventory ID and item IDs/quantities. Distinguish random loot from equipped
   gear, unequipped possessions, remaining ammunition and coins. Recheck
   immediately before death to account for consumption, condition and breakage.
2. Follow `confirm_defeat` → `scripts/combat/corpse_preparation.gd` capture,
   unequip, transfer and readiness. Check the exact source collection,
   destination, failures and outstanding work. Reconcile eligible possessions
   once. Verify the correct body, placement and target even after the actor
   retires. Keep pending work recoverable and distinct from genuine emptiness.
3. Use a real approach, aim and Grab activation. Trace
   `scripts/move/world_interaction.gd` (`target`, `_access`, `_activate`,
   `_open`), the remote lease, `scripts/session/session_shell.gd` and
   `scripts/ui/inventory_view.gd`. Distinguish a missed target, blocked access,
   empty feedback, arrow shortcut, stale binding, hidden or filtered rows,
   and failed transfer. Check the **first visible pane** before forcing any
   mode or filter. Take a visible item through the stock control, verify the
   player's resulting custody and reopen for the remainder. Check gold
   separately. Capture rendered evidence of targeting, the loot and pickup.
4. `tests/ph_population_play_cases.gd::retrieve_population` currently branches
   on the corpse already being empty and can accept the empty message.
   It also selects Remove explicitly. Add an independent expectation from the
   living human's real possessions. The test must fail for lost or inaccessible
   gear even if empty feedback is correct. Keep a separate legitimate empty
   control. If the symptom resists reproduction, isolate stock versus alternate
   selection, fresh versus restored play, or kill route as evidence suggests.
   Report what remains unconfirmed and continue the generation work.

## 2. Correct generation for both source kinds

Trace the pinned read-only DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Record a compact table comparing DFU, current stock, corrected behavior and
deferred items. Verify actual call paths, matrix keys, probability boundaries,
repeat rules, level/quality, body context, condition, quantities, weightings
and separate additions. Record provenance, licensing and intentional differences.

- **Enemies.** Follow `Utility/EnemyBasics.cs`, `Game/Entities/EnemyEntity.cs`,
  `Game/Items/ItemHelper.cs::AssignEnemyStartingEquipment` and `Game/EnemyDeath.cs`.
  DFU creates random inventory and starting gear before death. Check individual
  map/potion/recipe additions separately from dungeon supplements. Audit every
  currently supported dungeon enemy binding in `content/npc/`, including
  shared loadouts used by alternate or rest encounters. Current leads are
  Thief/Rogue O, Archer C, Warrior T, Nightblade U, Orc A, Imp D, Skeleton H
  and Shaman U. Verify each through live definitions. Correct omissions and
  misbindings. Retain appropriate empty creatures. Avoid making humans' equipped
  weapons and armor into duplicate rewards or changing combat to enrich loot.
- **Piles.** Follow `Utility/RDBLayout.cs::AddRandomTreasure`,
  `Internal/DaggerfallLoot.cs::GenerateItems` and `Game/Items/LootTables.cs`
  (`GenerateLoot` and `GenerateRandomLoot`). Check `Game/Items/ItemBuilder.cs`
  for actual eligible item selections. Trace `content/scenarios/ph_geometry_layout.json`
  through `dungeon_treasure.gd` in `scripts/data/`, `scripts/loc/` and
  `scripts/world/`. Verify all eight archive 199, record 19 markers in PH,
  their independent stable sources,
  type mapping and player-level capture. Human Stronghold maps to N. Compare
  `dfu-n` to `ph-ordinary-table` and `ph-ordinary-treasure`. Check the 1–80
  base gold interval, 5% each weapon and armor, omitted 20% clothing and
  the project's separate 5% ammunition stage. Resolve discrepancies for the
  supported subset. Keep player drops and static demonstration piles out.
- **Existing items.** Inspect [loot provenance](../../../main_project/content/items/LOOT_PROVENANCE.md),
  `content/items/loot.json` and `content/items/construction.json`. The latter
  already declares 76 clothing templates, including 41 listing `male-human`.
  Audit clothing eligibility carefully. Enable supported DFU clothing rolls
  where valid, checking body, style, dye, icon, inventory, equip and restore
  through real consumers. A raw template index alone does not prove support.
  Define finite eligible pools **before** rolling. Preserve the extracted
  matrices and supplemental metadata. Explicitly name any partial profiles.
  Never silently discard, reroll or substitute a selected unsupported result.
- **Shared rules.** Reuse `scripts/data/loot.gd`, `scripts/rule/loot_formulas.gd`,
  `scripts/item/loot_assignment.gd` and `scripts/item/construction_owner.gd`.
  Preserve declared level inputs, independent halving, tested chance truncation,
  0/100 boundaries, inclusive gold, owned RNG and complete additive publication.
  Keep exact retained choices only while unfinished. Reopening, failure, death
  and load cannot authorize fresh loot. Preserve assigned source identity,
  current contents, empty/depleted state and native compatibility checks.

## 3. Demonstrate the result

Use focused, independent headless and rendered checks. These existing PowerShell 7
commands from the repository root establish pile and roster setup. They do
not establish human retrieval.

```powershell
& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus entry
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus inventory
```

- Smoke-test the inputs and smallest owner checks first. Add a short selectable
  human kill and retrieval case to the population fixture. Reuse real encounter
  and pickup helpers. Keep it reachable without replaying the full dungeon.
  Run the reproducer before and after. Include a real fixed and a flag-selected
  human, a loot-bearing monster and a genuinely empty source. Check ordinary
  pile Grab/Remove in rendered play. Inspect the result visually. Follow
  Default UI fidelity if UI corrections are needed.
- Use `loot_assignment.gd::diagnose` where applicable for isolated repeatable
  samples and check actual production construction independently. Compare
  before/after empty, gold-only and non-gold rates, coin quantities, categories
  and equipment per source/class with seeds, levels and sample sizes. Separate
  statistical estimates from exact chance tests and actual corpse pickups.
  Diagnostics must leave gameplay RNG and inventories unchanged.
- Check interrupted transfer/retry, partial removal, depletion, reopening
  and a fresh-process restore at the affected boundary. Verify identities,
  quantities and remaining custody across live NPC, corpse, pile and player.
  Check rejection of stale access and no duplicate grants. Treasure `writer`
  and `mod-writer` launch matching readers. Population `native` runs writer
  and reader. A standalone `retrieve` needs a compatible `-SourceRun` with
  `population-expected.json` and the corresponding saved state.
  Use relevant selectors and maintain coverage for the new human case.
- Follow [Performance engineering](../PERFORMANCE_ENGINEERING.md). Before
  editing, capture actual PH entry and affected assignment/transfer cost,
  source counts and generated item counts. Compare matched inputs afterwards,
  separating costs of additional real items from avoidable work. If shipped
  DATA domains, resources or record counts change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
  and reconcile every delta.

## 4. Review mod support, repair and retest

After implementation use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace installed and later loose overrides from `item.loot:catalog`, NPC
archetype/loadout and layout treasure declarations through to actual contents
and retrieval. Check table, pool, chance, body, level, quantity and empty
overrides, stable IDs, validation in `scripts/data/enemy_archetypes.gd` and
`scripts/data/dungeon_treasure.gd`, missing candidates, invalid combinations,
required-provider recovery, atomic rejection, precedence and content locks.
Use relevant treasure `pool-definitions`, `retry` or `mod-writer` cases and
a real modified human source. Fix in-scope issues, add maintained regression
checks and repeat affected stock and mod observations.

Update IMP-021 execution evidence, affected contracts and mod examples.
Report the first proven failure, changes, DFU comparisons, deferred items,
mod findings and fixes, exact run identities, timing and a short player
reproduction route. Reuse unaffected evidence with explicit limits. Preserve
compact evidence and [clean only new task-owned roots](../RUN_ARTIFACT_CLEANUP.md).
Keep changes uncommitted. Existing acceptance stands. Comprehensive verification,
broad sweeps and Windows exports remain deferred pending explicit authorization.
