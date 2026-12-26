# Documentation indexes

[Documentation home](../README.md) · [Tasks by milestone](TASKS.md) · [Architecture and contracts](CONTRACTS.md) · [Planning and verification](DELIVERY.md)

If you have an IMP number, open its [task](../development/tasks/) directly.
For a feature, use the prefix to pick one system below. For example,
find `ITEM-011` in [ITEM](ITEM.md) to open its specification, decisions and
owning task. Features without a task link to their recorded exclusion.
If you only know a topic, search the index titles from the repository root.

```powershell
Get-ChildItem -Path design_docs/indexes/*.md -Exclude README.md |
    Select-String -SimpleMatch 'equip restrictions'
```

These pages locate sources. Read the applicable requirements and check changes
outside the linked section, including opening notes, later clarifications and
the [standing data policy](../design/GAMEPLAY_DECISIONS.md#standing-project-data-policy).
An index entry establishes neither delivery nor authorization. If a lookup
misses, check the [source documents](../README.md#authority-and-purpose).

## Systems

| Feature index | Area | Related reading |
| --- | --- | --- |
| [AV](AV.md) | Rendering, audio and presentation | [Media and feedback](CONTRACTS.md#media-and-presentation) |
| [CHAR](CHAR.md) | Character and progression | [Activity and advancement](CONTRACTS.md#character-and-activity) |
| [COMBAT](COMBAT.md) | Combat and damage | [Physical attacks](CONTRACTS.md#physical-combat) |
| [CORE](CORE.md) | Runtime coordination | [Identity and session gates](CONTRACTS.md#architecture) |
| [DATA](DATA.md) | Content and localization | [Publication and overrides](CONTRACTS.md#shared-policies) |
| [DEV](DEV.md) | Diagnostics, authoring and tests | [Verification and profiling](DELIVERY.md#verification-and-profiling) |
| [ECON](ECON.md) | Economy and services | [Payments and transfers](../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards) |
| [FACT](FACT.md) | Factions, guilds and reputation | [Standing and membership](../development/tasks/IMP-032.md) |
| [ITEM](ITEM.md) | Items and equipment | [Inventory and equipment](CONTRACTS.md#inventory-and-equipment) |
| [LAW](LAW.md) | Crime and legal response | [Detection and charges](../development/tasks/IMP-043.md) |
| [LOC](LOC.md) | Locations, interiors and dungeons | [Dungeon content and loot](CONTRACTS.md#dungeons-and-loot) |
| [MAGIC](MAGIC.md) | Magic and effects | [Casting and effects](CONTRACTS.md#magic) |
| [MOD](MOD.md) | Modding and extensibility | [Publication and runtime](CONTRACTS.md#shared-policies) |
| [MOVE](MOVE.md) | Player movement and interaction | [Walking and restoration](CONTRACTS.md#native-save-and-restore) |
| [NPC](NPC.md) | Population, AI and dialogue | [Movement, sensing and attacks](CONTRACTS.md#npcs-and-enemies) |
| [QUEST](QUEST.md) | Quest execution and selection | [Parsing and execution](../development/tasks/IMP-028.md) |
| [RULE](RULE.md) | Shared formulas and randomness | [Randomness](../development/RANDOMNESS_CONTRACT.md) |
| [SAVE](SAVE.md) | Saving, loading and persistence | [Publication and reconstruction](CONTRACTS.md#native-save-and-restore) |
| [TIME](TIME.md) | Time, environment and travel | [World and travel](DELIVERY.md#world-and-travel) |
| [UI](UI.md) | Interface and player-facing flows | [UI fidelity](../../AGENTS.md#default-ui-fidelity) |
| [WORLD](WORLD.md) | Overworld streaming and exploration | [World and travel](DELIVERY.md#world-and-travel) |

The [master catalog](../analysis/01_MASTER_SYSTEMS_CATALOG.md) and
[DFU dependency ledger](../analysis/04_DETAILED_DEPENDENCIES.md#existing-dependency-ledger)
give the source context. System pages link the corresponding DFU analysis
and architecture review. Check proposal status against the [approved GADs](CONTRACTS.md#architecture).

## Keeping links current

When a feature, task, heading or assignment changes, update the affected rows
from the feature title, decision headings, task specification list and
[backlog](../development/TASK_BACKLOG.md). Check both directions and the
[exclusions](../development/TASK_BACKLOG.md#recorded-exclusions). Keep progress,
acceptance and changing evidence in the linked records.

From the repository root, run the [read-only validator](../../tools/validate_documentation_indexes.ps1)
in PowerShell 7 after changes that could affect navigation.

```powershell
& ./tools/validate_documentation_indexes.ps1
```

It checks the working tree, including untracked files. It compares system,
feature and task rows with their source titles, decisions, owners, exclusions
and backlog milestones. It checks approved GADs, top-level development guide
and contract coverage, local index links and links into the indexes from the
two entry points. It reads the current Markdown table, inline link and heading
formats. Review curated descriptions and the meaning of policy changes separately.

Exit `0` means the checks passed, `1` lists discrepancies and `2` means the
check could not finish. Use `-All` to see more than ten discrepancies.
