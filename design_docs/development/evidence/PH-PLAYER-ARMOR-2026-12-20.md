# Privateer’s Hold armor drops · 2026-12-20

The [later weapon change](PH-PLAYER-WEAPONS-2026-12-20.md) updates
the WP mapping and retry fixture. The observations below describe the
armor change before that update.

Random armor and shields now use the player's gender and race at first
assignment. A female Breton gets the human artwork in archive 247. A male
Khajiit gets archive 252. Both draw from the same eleven templates.
The stock pile and seven enemy profiles keep their previous chances,
including zero for the Imp and Skeleton. Starting gear is independent.
No new roll occurs on death, opening a pile, pickup or equip.

To try it, start **Explore Privateer's Hold** and use **Grab** on a pile
or a fallen enemy. Take a piece of armor from the right pane with **Remove**.
Select **Equip** and click that item under **Weapons & Armor**. Piles roll
5% for the first piece, so a single visit can have none.

## Reference and override behavior

Pinned DFU 1.1.1 `LootTables.GenerateRandomLoot` passes the player's
level, gender and race into `ItemBuilder.CreateRandomArmor`. It picks
the template uniformly, then `ApplyArmorSettings` and `SetRace` choose
the body artwork before applying material and variant. This change matches
the body selection. The project keeps its existing level, material and
supported style rules, including uniform styles where DFU clamps a
default variant. Exact RNG parity is outside this comparison.

* The stock `ph-player-armor` pool maps every playable race and gender
  to a body and a direct pool. Mods may replace the complete `forms`
  field to redirect one or more pairs, or edit `ph-ordinary-armor` to
  change the shared choices.
* A profile can reference `ph-ordinary-armor` directly for AM to keep
  the source's declared body. Its CL entry can still use the player.
  Installed definitions and captured loose overrides follow the existing
  `item.loot:catalog` precedence and validation. See the [copyable
  overrides](../../../main_project/content/items/LOOT_PROVENANCE.md#fixed-overrides)
  and [source and artwork details](../../../main_project/content/items/LOOT_PROVENANCE.md#player-armor-and-clothing).
* The inventory icon uses the assigned artwork. When equipped, existing
  paper doll composition can use the wearer's supported archive on a
  detached copy. A fixed override therefore need not look identical
  on the paper doll and in inventory.

Under the [assignment contract](../LOOT_ASSIGNMENT_CONTRACT.md#player-armor-and-clothing-selection-2026-12-20),
DATA validates every distinct body and pool pair before publication.
ITEM narrows fresh grants using CHAR and pins a single race and gender
for all mapped picks in an assignment. A mapping consumes no draw.
ITEM releases unfinished decisions after delivery. Current possessions,
custody, source assignments and death facts keep their existing lifetimes.
SAVE restores the chosen items. The changed content fingerprint can
prevent loading earlier saves. No new save field or migration was added.

## Focused checks

Windows Godot 4.7.2 stable `ed1daf0bf`, base `80b8568` with working
edits, disposable profiles and external classic data. Run IDs below
are relative to `main_project/tests/.runs/`. The visits use the existing
32-zero-byte seed. Each launcher records its fixture and input identities.

* `launch-audit-headless-f16e769bc2a84f6db9d54b110678dd05` passed 11 stock
  launch checks. The only count change was one new `item.loot` pool,
  73 → 74 records. Total stock increased from 40,060 to 40,061 across
  the same 70 domains and 88 resources. Compared with the [clothing
  run](PH-PLAYER-CLOTHING-2026-12-20.md), loot reference validation
  took 1,527 → 1,747 µs, NPC 3,297 → 2,982 µs and layout
  176,823 → 188,970 µs. Folder selection took 12.329 → 12.154 s.
  Single observations include unrelated variation. No frame-time
  appearance polling was added.
* [Armor samples and timings](PH-PLAYER-ARMOR-SAMPLES-2026-12-20.md)
  cover real assignments, all 16 race and gender pairs, repeated armor
  rolls and simultaneous clothing, all 11 templates, inventory icons
  and 16,000 isolated draws across profiles and levels. The two stock
  visits yielded eight random armor pieces across five sources. All
  eight used archive 247. The two visits also verified one live template
  list resolution per enemy loot assignment, 20 and 23 respectively.
  Previously NPC and ITEM each resolved the same list. ITEM now derives
  templates and coin authority together before granting construction.
* `dungeon-treasure-headless-bd3a1b368bdb49e498e8a5b89c3de877` passed 108
  headless `retry` checks. Two admission failures and two missed
  acknowledgements retained the exact AM and CL selections. On all
  eight piles the armor and clothing matched the female Breton. Direct
  weapons and ammunition kept the male-human source body.
* `dungeon-treasure-rendered-b511b2e5c5cd4420b34ffb674fe33501` passed 236
  rendered `armor-writer` checks and 46 in its separate-process reader.
  The loose fixture forced one AM success and four gold per pile, with
  the normal candidate pool and constructor. The `survey-lock` route used
  actual Grab, Remove and Equip on record 218. Inspected
  `dungeon-treasure-partial-loot.png` and `dungeon-treasure-player-armor.png`.
  The leather buckler appears beside the remaining coins, then on the
  character's left arm with Equip selected. The item is `dfu-item-109`,
  female-human, archive 247, record 33, style 0, condition 512.
  The reader compared exact owner state for partial and depleted saves
  and found that same buckler equipped by ID. Neither branch restored
  assignment work.
* `ph-population-headless-8278d2a7442f4dc089c766a287393589` and
  `ph-population-headless-4de7f686f020432d95a890fa83e0fe57` each passed 369
  headless `loot-armor` checks before and after consolidating the NPC
  grant. An installed Thief profile kept its male-human source and
  fixed level two. The loose map changed the female Breton pair to a
  female-elf body and a single custom pool entry. The resulting leather
  gauntlets, `dfu-item-103`, archive 246, record 8, condition 2048,
  survived combat, corpse preparation, retrieval and Equip. Six gold
  still reflected the declared level. The NPC construction grant and
  decision work cleared.
* `dungeon-treasure-headless-ce5e09f0924c409e97143ce8e6695228` passed 58
  headless `pool-definitions` checks. An installed override pointing
  female Khajiit armor to clothing failed before publication. The
  diagnostic identified the mod's map and `dfu-item-182`. Narrowing
  a cuirass to male-human identified the mod's construction template.
  Detached cases also rejected missing fields, nested maps, cycles,
  absent links and wrong types. Valid content published again.
* `dungeon-treasure-rendered-6305dc1c627d4d28a2820a1445a0859f` passed 250
  rendered `mod-writer` checks and 44 in its cold reader. The installed
  profile used direct pools for AM and CL. All seven enabled sources
  produced male-elf armor, archive 250, for the female Breton. Inspected
  `dungeon-treasure-partial-loot.png`. The round shield beside the
  dagger is `dfu-item-110`, item 113. Both saved branches kept that
  item's body and artwork as custody moved from the pile to the player.

## Review scope

Files below are relative to `main_project/`.

| Purpose | Files |
| --- | --- |
| Stock defaults and mod examples | `content/items/loot.json`, `content/items/LOOT_PROVENANCE.md` |
| Publication | `scripts/data/loot.gd`, `scripts/data/enemy_archetypes.gd` |
| Selection and grant preparation | `scripts/item/loot_assignment.gd`, `scripts/item/construction_owner.gd`, `scripts/npc/enemy_construction.gd` |
| Stock and sample checks | `tests/stock_composition.gd`, `tests/loot_assignment_cases.gd`, `tests/ph_loot_samples.gd`, `tools/review_loot_assignment.ps1` |
| Human retrieval | `tests/ph_population_loot_cases.gd`, `tools/verify_ph_population.ps1` |
| Pile, validation and retry | `tests/dungeon_treasure_{cases,definition_cases,mods,retry_cases}.gd`, `tools/review_dungeon_treasure.ps1` |

The grant change affected live NPC construction. The repeat Thief run
and final stock samples cover that path. Of 663 common runtime and data
files, only the two NPC grant participants changed after the stock launch
check. Neither participates in DATA inventory validation. The standalone
constructor checks bypass that grant. See also the [population](../DUNGEON_POPULATION_CONTRACT.md),
[treasure](../DUNGEON_TREASURE_CONTRACT.md) and [IMP-021](../tasks/IMP-021.md)
updates.

The eleven named new run roots retain compact reports, identities,
verified input archives and the rendered captures. No copied projects
or shader caches remain in these roots. Older evidence was read only.
The two historical handoff links already absent from the IMP-021 checkout
remain unchanged. All added links and seven JSON examples were checked.

Live play here uses the female Breton Explorer. Other player combinations
use isolated selection and real constructor checks. This does not establish
every character's full playthrough or a pixel comparison with a running
DFU client. Prior IMP-021 acceptance stands. Comprehensive checks and
Windows debug and release exports remain deferred awaiting explicit user
instruction and authorization.
