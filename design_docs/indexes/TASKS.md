# Implementation tasks by milestone

[Systems](README.md#systems) · [Contracts](CONTRACTS.md) · [Delivery records](DELIVERY.md)

Use the **ID** for the entire task, including opening updates. The **title**
jumps to its specification list. System links cover the features listed there.
A shared feature can still require other tasks or providers.

Groups follow the [backlog](../development/TASK_BACKLOG.md). Check the
[dependency graph](../development/DEPENDENCY_GRAPH.md#direct-task-prerequisites),
[handoff rules](../development/TASK_BACKLOG.md#scope-and-task-handoff) and
[execution gates](../development/IMPLEMENTATION_READINESS.md#acceptance-and-execution-gates)
before inferring order or readiness. See also [recorded exclusions](../development/TASK_BACKLOG.md#recorded-exclusions).

[M1](#m1) · [M2](#m2) · [M3](#m3) · [M4](#m4) · [M5](#m5)

## M1

[M1 milestone and gates](../development/MILESTONES.md#m1)

| ID | Title and specifications | Systems |
| --- | --- | --- |
| [IMP-001](../development/tasks/IMP-001.md) | [Storage, settings and startup recovery](../development/tasks/IMP-001.md#approved-specifications-and-expected-functionality) | [CORE](CORE.md) · [DEV](DEV.md) |
| [IMP-002](../development/tasks/IMP-002.md) | [Session lifecycle and input gates](../development/tasks/IMP-002.md#approved-specifications-and-expected-functionality) | [CORE](CORE.md) · [UI](UI.md) |
| [IMP-003](../development/tasks/IMP-003.md) | [Headless and rendered verification entry points](../development/tasks/IMP-003.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) |
| [IMP-004](../development/tasks/IMP-004.md) | [Classic installation and reader access](../development/tasks/IMP-004.md#approved-specifications-and-expected-functionality) | [DATA](DATA.md) |
| [IMP-005](../development/tasks/IMP-005.md) | [Package discovery, order and data publication](../development/tasks/IMP-005.md#approved-specifications-and-expected-functionality) | [MOD](MOD.md) · [DATA](DATA.md) |
| [IMP-006](../development/tasks/IMP-006.md) | [Randomness and formula dispatch](../development/tasks/IMP-006.md#approved-specifications-and-expected-functionality) | [RULE](RULE.md) |
| [IMP-007](../development/tasks/IMP-007.md) | [Text, localization and display tokens](../development/tasks/IMP-007.md#approved-specifications-and-expected-functionality) | [DATA](DATA.md) · [MOD](MOD.md) |
| [IMP-008](../development/tasks/IMP-008.md) | [Media decoders and replacement sources](../development/tasks/IMP-008.md#approved-specifications-and-expected-functionality) | [DATA](DATA.md) · [MOD](MOD.md) |
| [IMP-009](../development/tasks/IMP-009.md) | [Authored definition readers](../development/tasks/IMP-009.md#approved-specifications-and-expected-functionality) | [DATA](DATA.md) |
| [IMP-010](../development/tasks/IMP-010.md) | [Coordinate and layout record access](../development/tasks/IMP-010.md#approved-specifications-and-expected-functionality) | [DATA](DATA.md) |

## M2

[M2 milestone and gates](../development/MILESTONES.md#m2)

| ID | Title and specifications | Systems |
| --- | --- | --- |
| [IMP-011](../development/tasks/IMP-011.md) | [Action input, bindings and camera](../development/tasks/IMP-011.md#approved-specifications-and-expected-functionality) | [MOVE](MOVE.md) · [CORE](CORE.md) |
| [IMP-061](../development/tasks/IMP-061.md) | [Dungeon layout and arrival markers](../development/tasks/IMP-061.md#approved-specifications-and-expected-functionality) | [LOC](LOC.md) |
| [IMP-013](../development/tasks/IMP-013.md) | [Location assembly and placement](../development/tasks/IMP-013.md#approved-specifications-and-expected-functionality) | [LOC](LOC.md) · [MOVE](MOVE.md) |
| [IMP-016](../development/tasks/IMP-016.md) | [Actor baseline, vitals and activity](../development/tasks/IMP-016.md#approved-specifications-and-expected-functionality) | [CHAR](CHAR.md) · [RULE](RULE.md) · [UI](UI.md) |
| [IMP-012](../development/tasks/IMP-012.md) | [Ground movement and physical consequences](../development/tasks/IMP-012.md#approved-specifications-and-expected-functionality) | [MOVE](MOVE.md) |
| [IMP-014](../development/tasks/IMP-014.md) | [Clock and calendar progression](../development/tasks/IMP-014.md#approved-specifications-and-expected-functionality) | [TIME](TIME.md) · [RULE](RULE.md) |
| [IMP-015](../development/tasks/IMP-015.md) | [Baseline creation and onboarding views](../development/tasks/IMP-015.md#approved-specifications-and-expected-functionality) | [CHAR](CHAR.md) · [UI](UI.md) |
| [IMP-017](../development/tasks/IMP-017.md) | [Inventory identity and collection operations](../development/tasks/IMP-017.md#approved-specifications-and-expected-functionality) | [ITEM](ITEM.md) · [RULE](RULE.md) |
| [IMP-018](../development/tasks/IMP-018.md) | [Equipment and condition](../development/tasks/IMP-018.md#approved-specifications-and-expected-functionality) | [ITEM](ITEM.md) · [UI](UI.md) |
| [IMP-020](../development/tasks/IMP-020.md) | [Enemy placement, pursuit and melee intent](../development/tasks/IMP-020.md#approved-specifications-and-expected-functionality) | [NPC](NPC.md) · [LOC](LOC.md) · [COMBAT](COMBAT.md) · [RULE](RULE.md) |
| [IMP-019](../development/tasks/IMP-019.md) | [First-person combat and physical hit rules](../development/tasks/IMP-019.md#approved-specifications-and-expected-functionality) | [COMBAT](COMBAT.md) · [RULE](RULE.md) · [AV](AV.md) |
| [IMP-021](../development/tasks/IMP-021.md) | [Loot, corpses and retrieval](../development/tasks/IMP-021.md#approved-specifications-and-expected-functionality) | [ITEM](ITEM.md) · [COMBAT](COMBAT.md) · [LOC](LOC.md) · [MOVE](MOVE.md) |
| [IMP-022](../development/tasks/IMP-022.md) | [Save slots and coherent publication](../development/tasks/IMP-022.md#approved-specifications-and-expected-functionality) | [SAVE](SAVE.md) · [UI](UI.md) |
| [IMP-023](../development/tasks/IMP-023.md) | [Playable-room restore and session entry](../development/tasks/IMP-023.md#approved-specifications-and-expected-functionality) | [SAVE](SAVE.md) · [CORE](CORE.md) · [LOC](LOC.md) |
| [IMP-024](../development/tasks/IMP-024.md) | [Room visuals and local audio](../development/tasks/IMP-024.md#approved-specifications-and-expected-functionality) | [AV](AV.md) |

## M3

[M3 milestone and gates](../development/MILESTONES.md#m3)

Follow the [M3 delivery order](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#delivery-order)
for [playable locations](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#playable-world-locations),
[World Map](../development/tasks/IMP-026.md#world-map-handoff),
[Fast Travel](../development/tasks/IMP-059.md#m3-fast-travel) and population.

| ID | Title and specifications | Systems |
| --- | --- | --- |
| [IMP-025](../development/tasks/IMP-025.md) | [World coordinates, residency and exterior activation](../development/tasks/IMP-025.md#approved-specifications-and-expected-functionality) | [WORLD](WORLD.md) |
| [IMP-057](../development/tasks/IMP-057.md) | [Terrain generation and seam publication](../development/tasks/IMP-057.md#approved-specifications-and-expected-functionality) | [WORLD](WORLD.md) |
| [IMP-026](../development/tasks/IMP-026.md) | [Discovery, maps and world state](../development/tasks/IMP-026.md#approved-specifications-and-expected-functionality) | [WORLD](WORLD.md) · [LOC](LOC.md) · [UI](UI.md) · [RULE](RULE.md) |
| [IMP-059](../development/tasks/IMP-059.md) | [Travel quotation and placement settlement](../development/tasks/IMP-059.md#approved-specifications-and-expected-functionality) | [TIME](TIME.md) · [ECON](ECON.md) |
| [IMP-027](../development/tasks/IMP-027.md) | [Civilian and service population](../development/tasks/IMP-027.md#approved-specifications-and-expected-functionality) | [NPC](NPC.md) · [LOC](LOC.md) · [DATA](DATA.md) |
| [IMP-028](../development/tasks/IMP-028.md) | [Quest source parsing and ordered execution](../development/tasks/IMP-028.md#approved-specifications-and-expected-functionality) | [QUEST](QUEST.md) |
| [IMP-029](../development/tasks/IMP-029.md) | [Quest world resource binding and death handoff](../development/tasks/IMP-029.md#approved-specifications-and-expected-functionality) | [QUEST](QUEST.md) · [ITEM](ITEM.md) · [COMBAT](COMBAT.md) · [MOVE](MOVE.md) |
| [IMP-032](../development/tasks/IMP-032.md) | [Faction identity, standing and guild membership](../development/tasks/IMP-032.md#approved-specifications-and-expected-functionality) | [FACT](FACT.md) |
| [IMP-030](../development/tasks/IMP-030.md) | [Dialogue, journal and social offers](../development/tasks/IMP-030.md#approved-specifications-and-expected-functionality) | [NPC](NPC.md) · [QUEST](QUEST.md) · [DATA](DATA.md) · [UI](UI.md) |
| [IMP-062](../development/tasks/IMP-062.md) | [Regional politics and faction propagation](../development/tasks/IMP-062.md#approved-specifications-and-expected-functionality) | [FACT](FACT.md) |
| [IMP-037](../development/tasks/IMP-037.md) | [Quest-slice trade and money settlement](../development/tasks/IMP-037.md#approved-specifications-and-expected-functionality) | [ECON](ECON.md) · [ITEM](ITEM.md) · [RULE](RULE.md) · [UI](UI.md) |
| [IMP-031](../development/tasks/IMP-031.md) | [Quest rewards and cross-owner actions](../development/tasks/IMP-031.md#approved-specifications-and-expected-functionality) | [QUEST](QUEST.md) · [FACT](FACT.md) |
| [IMP-033](../development/tasks/IMP-033.md) | [Spell definitions, readying, casting and delivery](../development/tasks/IMP-033.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) · [COMBAT](COMBAT.md) · [RULE](RULE.md) · [UI](UI.md) |
| [IMP-058](../development/tasks/IMP-058.md) | [Effect defense, lifetime and restoration](../development/tasks/IMP-058.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) |
| [IMP-034](../development/tasks/IMP-034.md) | [Core effect families and held/passive sources](../development/tasks/IMP-034.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) · [CHAR](CHAR.md) · [ITEM](ITEM.md) |
| [IMP-035](../development/tasks/IMP-035.md) | [Climate, light and ambient presentation](../development/tasks/IMP-035.md#approved-specifications-and-expected-functionality) | [TIME](TIME.md) · [AV](AV.md) |
| [IMP-038](../development/tasks/IMP-038.md) | [Quest and world restore integration](../development/tasks/IMP-038.md#approved-specifications-and-expected-functionality) | [QUEST](QUEST.md) · [SAVE](SAVE.md) |
| [IMP-036](../development/tasks/IMP-036.md) | [Fresh-character start and opening content](../development/tasks/IMP-036.md#approved-specifications-and-expected-functionality) | [CORE](CORE.md) · [QUEST](QUEST.md) |

## M4

[M4 milestone and gates](../development/MILESTONES.md#m4)

See also [IMP-059 later travel integrations](../development/tasks/IMP-059.md#m4-integrations).

| ID | Title and specifications | Systems |
| --- | --- | --- |
| [IMP-039](../development/tasks/IMP-039.md) | [Progression and rest](../development/tasks/IMP-039.md#approved-specifications-and-expected-functionality) | [CHAR](CHAR.md) · [RULE](RULE.md) · [CORE](CORE.md) · [TIME](TIME.md) · [UI](UI.md) |
| [IMP-040](../development/tasks/IMP-040.md) | [Alternate locomotion and magical travel](../development/tasks/IMP-040.md#approved-specifications-and-expected-functionality) | [MOVE](MOVE.md) · [RULE](RULE.md) · [MAGIC](MAGIC.md) · [TIME](TIME.md) |
| [IMP-041](../development/tasks/IMP-041.md) | [Physical ranged delivery and enemy casting](../development/tasks/IMP-041.md#approved-specifications-and-expected-functionality) | [COMBAT](COMBAT.md) · [NPC](NPC.md) |
| [IMP-042](../development/tasks/IMP-042.md) | [World mechanisms and lock interaction](../development/tasks/IMP-042.md#approved-specifications-and-expected-functionality) | [LOC](LOC.md) · [MOVE](MOVE.md) · [COMBAT](COMBAT.md) · [RULE](RULE.md) |
| [IMP-043](../development/tasks/IMP-043.md) | [Crime detection and charge ownership](../development/tasks/IMP-043.md#approved-specifications-and-expected-functionality) | [LAW](LAW.md) · [MOVE](MOVE.md) · [COMBAT](COMBAT.md) · [ECON](ECON.md) · [RULE](RULE.md) |
| [IMP-063](../development/tasks/IMP-063.md) | [Guard dispatch, pursuit and arrest](../development/tasks/IMP-063.md#approved-specifications-and-expected-functionality) | [LAW](LAW.md) · [COMBAT](COMBAT.md) |
| [IMP-044](../development/tasks/IMP-044.md) | [Court, sentence and legal persistence](../development/tasks/IMP-044.md#approved-specifications-and-expected-functionality) | [LAW](LAW.md) · [UI](UI.md) |
| [IMP-045](../development/tasks/IMP-045.md) | [Banking, credit and loan deadlines](../development/tasks/IMP-045.md#approved-specifications-and-expected-functionality) | [ECON](ECON.md) · [RULE](RULE.md) |
| [IMP-047](../development/tasks/IMP-047.md) | [Magic crafting and on-hit enchantments](../development/tasks/IMP-047.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) · [COMBAT](COMBAT.md) · [UI](UI.md) |
| [IMP-060](../development/tasks/IMP-060.md) | [Property and lodging](../development/tasks/IMP-060.md#approved-specifications-and-expected-functionality) | [ECON](ECON.md) |
| [IMP-046](../development/tasks/IMP-046.md) | [Paid item, training and magical services](../development/tasks/IMP-046.md#approved-specifications-and-expected-functionality) | [ECON](ECON.md) · [ITEM](ITEM.md) · [CHAR](CHAR.md) · [FACT](FACT.md) · [RULE](RULE.md) |
| [IMP-048](../development/tasks/IMP-048.md) | [Vampirism and lycanthropy](../development/tasks/IMP-048.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) |
| [IMP-049](../development/tasks/IMP-049.md) | [Ambient encounters and travel threat hooks](../development/tasks/IMP-049.md#approved-specifications-and-expected-functionality) | [CORE](CORE.md) · [NPC](NPC.md) · [RULE](RULE.md) |
| [IMP-064](../development/tasks/IMP-064.md) | [Object utility, detection and item actions](../development/tasks/IMP-064.md#approved-specifications-and-expected-functionality) | [MAGIC](MAGIC.md) · [ITEM](ITEM.md) · [DATA](DATA.md) · [NPC](NPC.md) |

## M5

[M5 milestone and gates](../development/MILESTONES.md#m5)

| ID | Title and specifications | Systems |
| --- | --- | --- |
| [IMP-050](../development/tasks/IMP-050.md) | [Executable mod activation and registration](../development/tasks/IMP-050.md#approved-specifications-and-expected-functionality) | [MOD](MOD.md) |
| [IMP-051](../development/tasks/IMP-051.md) | [Mod owner extensions and persistence](../development/tasks/IMP-051.md#approved-specifications-and-expected-functionality) | [MOD](MOD.md) · [SAVE](SAVE.md) · [MOVE](MOVE.md) · [ITEM](ITEM.md) |
| [IMP-052](../development/tasks/IMP-052.md) | [Console, diagnostics and capture](../development/tasks/IMP-052.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) |
| [IMP-053](../development/tasks/IMP-053.md) | [Quest inspector and controlled debugging](../development/tasks/IMP-053.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) |
| [IMP-054](../development/tasks/IMP-054.md) | [Reference inspection and export tools](../development/tasks/IMP-054.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) |
| [IMP-055](../development/tasks/IMP-055.md) | [Block and world authoring](../development/tasks/IMP-055.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) |
| [IMP-056](../development/tasks/IMP-056.md) | [Localization and package authoring](../development/tasks/IMP-056.md#approved-specifications-and-expected-functionality) | [DEV](DEV.md) · [MOD](MOD.md) |
