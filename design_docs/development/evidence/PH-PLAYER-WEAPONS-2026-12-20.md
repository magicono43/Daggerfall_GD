# Privateer’s Hold weapon drops · 2026-12-20

**DFU selects weapon artwork by gender. Race adds no offset.** In pinned
DFU 1.1.1, `LootTables.GenerateRandomLoot` calls `CreateRandomWeapon`
with the player's level. The gender check occurs inside
`ItemBuilder.ApplyWeaponMaterial`, which reads the player directly.
All 16 melee weapons and both bows use archive 233 for women and 234
for men. Arrows skip this step and use the same world image for everyone.
See the [DFU and asset comparison](../../../main_project/content/items/LOOT_PROVENANCE.md#player-weapons-and-ammunition)
for source files, licensing and intentional differences.

The project previously used the source body for WP. That could give the
female Explorer a dropped weapon with male inventory artwork even when
her equipped paper doll already used the female image. Fresh ordinary
dungeon drops now follow DFU's gender choice. The extra iron bow and
ammunition carried by the human classes remain explicit project supplies.
The original chances, materials, quantities, starting equipment and
eligibility rules are unchanged. The Imp still has zero WP chance.

To inspect a drop, start **Explore Privateer's Hold**, use **Grab** on a
pile or defeated enemy, then **Remove** on the right side of the inventory.
Use **Equip** on the same item under **Weapons & Armor**. The two bows
can appear both as separate supplies and as random loot.

## Ownership and mods

The [assignment contract](../LOOT_ASSIGNMENT_CONTRACT.md#player-weapon-selection-2026-12-20)
uses `ph-player-weapons` for the pile and seven enemy profiles. Its 16
player forms select the same 19 stock candidates. The full forms let mods
specialize by race or gender. Each successful mapped WP draw reads the
selected ITEM template type once. Weapons use the selected form, while
ammunition uses the map's independent `ammo_body` field. A mod can put
arrows in any position or use a compatible custom ammo template.

Mods can replace the shared candidates, redirect one player pair within
the complete `forms` field, or bind a direct pool to WP for the source's
own body. Armor and clothing stay independently configurable. See
[mapping rules](../../../main_project/content/items/LOOT_PROVENANCE.md#modifying-a-player-mapping)
and [copyable fixed overrides](../../../main_project/content/items/LOOT_PROVENANCE.md#fixed-overrides).
Existing equipped rendering can use the wearer's supported archive on a
copy even when an override changes the stored artwork. The original drop
change left Katana inventory icons on base record 9. The separate
[icon follow-up](PH-KATANA-ICON-2026-12-20.md) selects DFU record 10.

DATA validates all forms before publication. ITEM takes the player's
appearance from CHAR once at the first mapped selection. WP, AM and CL
share that pair. There is no additional draw or per-frame work. The
selected body, pool identity and template remain available for retries
until delivery finishes. The current item, custody and source facts
remain with their owners. Death, transfer, equip and native load use the
same item. No new save field or migration was added. Existing content
locks may reject saves made under earlier loot definitions.

## Focused verification

Windows Godot 4.7.2 stable `ed1daf0bf`, HEAD `80b8568` with working
edits, external classic data, isolated profiles and the existing 32-zero-byte
visit seed. IDs are relative to `main_project/tests/.runs/`.

* `launch-audit-headless-d8286f3f96854dbf89ed6bb80d3dbda4` passed 11 headless
  stock launch checks. One added pool explains the entire change, from
  74 to 75 loot records and 40,061 to 40,062 total records. The 70 domains
  and 88 resources are unchanged. Against the [armor launch](PH-PLAYER-ARMOR-2026-12-20.md),
  reference validation took 1,747 → 2,194 µs for loot, 2,982 → 2,732 µs
  for NPC and 188,970 → 173,880 µs for layout. Folder selection took
  12.154 → 12.088 s. These single observations include run variance.
* [Weapon samples, construction, icons and cost](PH-PLAYER-WEAPON-SAMPLES-2026-12-20.md)
  record all 16 player combinations, 16,000 isolated samples, both
  selection settings and 28 real random weapons. An Archer carried
  one random Short Bow in archive 233 and one authored Long Bow in 234.
  Neither visit rolled arrows. Controlled checks cover that branch.
* `dungeon-treasure-headless-aa60d8958bed45adabbbfa73062bbe1b` passed 148 headless
  `retry` checks. Two admission failures and two missed acknowledgements
  kept identical WP, AM, CL and ammunition choices. The dagger followed
  the female Breton. A second mapped pool containing only arrows used
  its male-elf override on all eight male-human sources. It kept the
  same 207/16 icon. The selected facts and exact RNG checks survived
  retries without a second award.
* `ph-population-rendered-cf991a7aa1b448d889bd458fc5acd7c1` passed 376 rendered
  `loot-weapon` checks. An installed Thief profile plus a later loose
  override selected an iron Wakazashi for the female Breton using a
  male-elf body. The original Thief outfit, bow and arrows retained
  their own contexts. The same `dfu-item-117`, item 15, condition 200,
  archive 234, record 26, reached player custody through combat and
  corpse retrieval and remained equipped. Inspected `thief-loot.png`
  and `thief-equipped.png`. The Wakazashi is visible in the remote pane
  and then in the character's left hand alongside her existing weapon.
* `dungeon-treasure-rendered-15d7174ec01e478481e6f712287ed6e3` passed 245
  rendered `weapon-writer` checks and 46 in its separate-process reader.
  The loose fixture forced four gold, one WP success and a Long Bow
  candidate on each pile. It retained the stock form map, material draw
  and constructor. On the `survey-lock` route, Grab, Remove and Equip
  transferred the iron bow from record 218 to the female Breton.
  Inspected `dungeon-treasure-partial-loot.png` and
  `dungeon-treasure-player-weapon.png`. The bow appears beside three
  coins and then across the character's hands. Item 99, `dfu-item-130`,
  female-human, archive 233, record 11, condition 100, remained equipped
  after loading the depleted branch. Both partial and depleted branches
  restored exact owner state and no unfinished assignment.
* `dungeon-treasure-headless-bee4d5d9a1ca4497b030cd20f15dc23a` passed 75 headless
  `pool-definitions` checks. The installed unknown ammo body rejected
  the whole candidate and identified the mod's `ph-player-weapons`
  field. A corrected candidate published. Detached checks rejected
  incomplete maps, wrong item types, nested providers, missing links
  and incompatible ammunition. An arrow supporting only the declared
  ammo body passed for every player form.
* `dungeon-treasure-headless-8f68b0461c93484d94242b5085cd9862` passed 245 headless
  `mod-writer` checks and 42 in its cold reader. The installed profile
  used a direct dagger pool with a fixed male-elf source body. Both
  branches kept all seven generated daggers in archive 234. The partial
  save also contained a steel dagger deposited from the player's starting
  gear. Comparing IDs separated that dagger, item 1 in archive 233, from
  the generated steel dagger, item 112 in archive 234. Both returned
  to player custody in the depleted save with their original appearances.

## Review scope

The stock launch, retry and rendered Thief reports shared all 663
runtime and content hashes with the rendered bow check. The weapon and
sample selectors matched on their 20 changed runtime and content inputs. The
treasure fixture edits do not affect the sampled selector or stock startup.

| Change | Paths under `main_project/` |
| --- | --- |
| Defaults and mod examples | `content/items/loot.json`, `content/items/LOOT_PROVENANCE.md` |
| Publication and selection | `scripts/data/loot.gd`, `scripts/item/loot_assignment.gd` |
| Launch, samples and constructors | `tests/stock_composition.gd`, `tests/loot_assignment_cases.gd`, `tests/ph_loot_samples.gd`, `tools/review_loot_assignment.ps1` |
| Human pickup | `tests/ph_population_loot_cases.gd`, `tools/verify_ph_population.ps1` |
| Pile, retry and validation | `tests/dungeon_treasure_{cases,definition_cases,mods,retry_cases}.gd`, `tools/review_dungeon_treasure.ps1` |

Also updated the [population](../DUNGEON_POPULATION_CONTRACT.md),
[treasure](../DUNGEON_TREASURE_CONTRACT.md) and [IMP-021](../tasks/IMP-021.md)
records. Earlier [loot](PH-LOOT-2026-12-20.md) and armor reports retain
their original measurements and point forward to the change.

All nine task-owned run roots retained compact results, logs, identities,
verified input archives and applicable screenshots. No copied projects
or shader caches remain in those roots. Previous results were read only.
All eight JSON examples parsed. The two missing November handoff links
in IMP-021 predate these changes.

Live checks use the female Breton Explorer. Other player forms were
checked through controlled selections and constructor mappings. The DFU
comparison uses pinned source and assets. A live DFU client comparison
and full playthroughs for every form were outside these checks. Prior
IMP-021 acceptance stands. Comprehensive qualification and Windows debug
and release exports remain deferred awaiting explicit user instruction
and authorization.
