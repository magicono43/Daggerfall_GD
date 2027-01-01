# Loot baseline

[loot.json](loot.json) contains all 22 `DefaultLootTables` matrices
(`dfu-none`, `dfu-a` through `dfu-u`), 19 dungeon mappings
(`dungeon-0` through `dungeon-18`) and six supplemental definitions
(`supplement-j` through `supplement-o`). These are the first 47 records.
To compare against the read-only snapshot, import
[`tools.extract_loot_baseline.extract`](../../../tools/extract_loot_baseline.py)
and compare its returned entries with that prefix. Preserve all subsequent
project declarations when updating the baseline.

## Additional dungeon enemies, 2026-12-23

The [new loadouts](../npc/classic_dungeons.json) use the same DFU
`EnemyBasics` mobile loot key and MapChance. Keyed enemies receive the
`EnemyEntity` 3% potion and 2% recipe stages after the map check.
Fourteen additional profiles cover A1, B0, D0, E0, E1, F1, G1, J0,
O0, Q1, R0, S0, S4 and U2, where the number is the map percentage.
Other matching pairs reuse existing profiles. No-key monsters keep
their empty loadouts. Patch the winning ITEM profile, table, pool or
the actor's loadout reference to vary them independently. Matrix rates
are separate from carried equipment. The new human classes currently
use the existing shared warrior outfits and ammunition.
See [action and enemy evidence](../../../design_docs/development/evidence/M3-DUNGEON-MECHANICS-2026-12-23.md).

## Ordinary loot in Privateer’s Hold · 2026-12-20

The table compares pinned DFU 1.1.1 with stock at `80b8568` and the
current live profiles. Nine enemy profiles share seven keyed tables.
`ph-ordinary-treasure` uses N. Initial weapon (WP), armor
(AM) and clothing (CL) chances below are independent percentages.
Gold is the inclusive base interval before multiplication by player level.
Every active WP pool changes from 18 weapons to the source’s 19 choices
including arrows. Gold, WP and AM rates already matched throughout.

| Source and DFU mobile ID | Key | Gold | WP / AM | CL before → now (DFU) | Other active matrix chances in % | Map % |
| --- | --- | --- | --- | --- | --- | --- |
| Human Stronghold piles, type 2 | N | 1–80 | 5 / 5 | 0 → 20 | C1–3, P1–2, M1, BK and RL each 5, M2 2, MI 1 | 2 |
| Thief 138 / Rogue 136 | O | 5–20 | 15 / 10 | 0 → 0 | C1–3, P1–2 and M1 each 1, MI 2 | 2 / 1 |
| Archer 141 | C | 2–20 | 25 / 5 | 0 → 0 | C1–3 and M1 each 5, P1–2 each 10, M2, BK and RL each 2, MI 3 | 0 |
| Warrior 144 | T | 20–80 | 100 / 100 | 0 → 0 | MI 1 | 0 |
| Nightblade 133 / Orc Shaman 21 | U | 7–30 | 10 / 10 | 0 → 0 | C1–3 and P1–2 each 5, M1 and RL each 10, M2, MI and BK each 2 | 1 / 3 |
| Orc 7 | A | 1–10 | 5 / 5 | 0 → 4 | M2 and MI each 2 | 0 |
| Skeletal Warrior 15 | H | 2–10 | 100 / 0 | 0 → 2 | MI 1 | 1 |
| Imp 1 | D | 1–4 | 0 / 0 | 0 → 0 | C1–3, P1–2 and M1 each 6, RL 4 | 1 |
| Rat 0 / Giant Bat 3 / Grizzly Bear 4 | No key | 0 | 0 / 0 | 0 → 0 | None | 0 |

C, P and M identify creature, plant and miscellaneous ingredient groups.
Only C1, C2, P1 and P2 scale their initial chances by level. Each enabled
matrix category repeats after success, halving its **raw** chance.
`Game/Utility/Dice100.cs` tests a 0–99 draw below the integer chance.
ITEM-020 truncates and caps only the test at 100. A zero test stops
without a draw. For example 5% permits tests at 5, 2 and 1. A 100% first
roll always awards that category and still allows repeats. These are
source and policy comparisons. Classic executable parity is unverified.

### Enemy assignments

`Utility/EnemyBasics.cs` supplies each key and map chance.
`Game/Entities/EnemyEntity.cs::SetEnemyCareer` calls `DaggerfallLoot.GenerateItems`,
then assigns eligible equipment and spells. Its separate additions are
a map at the mobile-specific chance above, plus **3% potion and 2% recipe**
when the mobile has a key. A Thief’s O key never invokes dungeon O’s
15% map stage. `Game/EnemyDeath.cs::CompleteDeath` creates the corpse,
unequips and transfers the existing collection once.

The [dungeon](../npc/dungeon_enemies.json), [caster](../npc/casters.json),
[archer](../npc/archers.json) and [stronghold](../npc/stronghold.json)
loadouts use the matching profiles. Rogue and Nightblade have distinct profiles
`dungeon-rogue-loot` and `dungeon-nightblade-loot` sharing the Thief and
Orc Shaman **tables** respectively. Both stock and alternate
selection use the resolved archetype. [Rest](../time/rest.json) reuses
the Warrior T, Rogue O, Archer, Nightblade U and Orc Shaman U bindings,
including their own mobile-specific chances and player-aware outfits where
applicable. Rat, Giant Bat and Grizzly Bear have no key. A repeated encounter
slot changes selection weight only. Each arrival makes its own assignment
once, and its remains receive the surviving possessions. The M2 scavenged
rat is a separate authored encounter.

[Outfits](../npc/outfits.json) follow `Game/Items/ItemHelper.cs`
(`AssignEnemyStartingEquipment`). Orc and Shaman use variant 0.
The eight human classes choose 0 or 1 equally. Variant 0 has a main hand
118–120, 50% shield 109–110 or, on shield failure, 50% off-hand
113–116. A conflicting two-handed staff stays carried. Variant 1 has
122–127. Roll independently for a helm, each pauldron, a cuirass, greaves and
boots at 50% each for variant 0 and 75% for variant 1. Gauntlets occur
only in random AM. Centaur always uses variant 1. Orc Warlord uses
variant 2 with the same weapon pool and six independent 90% armor rolls.
The project adds a carried iron long bow and 12 arrows for Archer,
an iron short bow and eight arrows for the other bow users, including the
[Thief patch](../npc/archer_capabilities.json). These extra ranged
supplies are fixed `male-human` entries. Changing the WP pool has no
effect on them. To change them, edit the relevant loadout's `entries`.
Random WP arrows are ordinary ammunition too. Only remaining possessions transfer.
Spellsword has no bow. The [starting coating map](../npc/outfits.json)
selects these eight classes, Orc and Centaur. DFU ItemHelper.cs 1471–1489
gives 5% above player level 1 on the actual right-hand melee weapon.
Shaman shares a variant with Orc and remains excluded. The two draws
(chance, then type only on success) use npc-generation independently
of the loot tables. An unused dose stays on the possession through death
and retrieval. See [the delivery and source notes](../../../design_docs/development/evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).

The [ambient additions](../../../design_docs/development/evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
reuse C for Centaur and T for Knight, Barbarian and Orc Warlord. Their
map percentages are respectively 1, 1, 0 and 2. Spellsword uses P with
10% books and 1% map. Wraith uses I with zero gold, 2% MI, 5% RL and
1% map. Vampire uses Q with 35% clothing and 3% map. All seven profiles
retain separate 3% potion and 2% recipe checks. An empty I roll is valid.
The first 47 source rows retain their original order and contents.

### Dungeon sources

`Utility/RDBLayout.cs::AddRandomTreasure` chooses the pile image,
grounds the marker and passes the dungeon type to
`Game/Items/LootTables.cs::GenerateLoot`. Type 2 maps to N.
`Internal/DaggerfallLoot.cs::GenerateItems` resolves the key and calls
`GenerateRandomLoot`. Dungeon J–O then receive independent map chances
of 2, 1, 1, 2, 2 and 15% respectively, **4% potion and 2% recipe**.

A read-only traversal of the five [PH layout](../scenarios/ph_geometry_layout.json)
blocks in BLOCKS.BSA found all eight archive 199, record 19 markers in
`S0000999.RDB`, ordinal 1094. All matched the declared position and
payload guard under `placement-00001`. The record suffixes are
00007, 00105, 00119, 00215, 00218, 00228, 00229 and 00294.
None appear in the four border blocks. LOC derives identity from layout,
placement, record and role. WORLD captures the level from CHAR for that
visit and keeps the selected appearance independent of ITEM randomness.
Player drops and demonstration sources use separate policies.

### Eligible pools and state

`Game/Items/ItemBuilder.cs` uses `ItemHelper.GetEnumArray` with
`ItemEnums.cs` plus registered custom entries. The project uses explicit,
replaceable finite pools and uniform selection. Mods opt in new candidates.

* WP selects 113–131. Arrow is group index 18, one chance in 19 per
  successful WP draw, quantity 1–20. The former independent 5% pile
  ammunition stage is removed. `ph-ordinary-ammo` stays available for
  explicit mod stages. The neutral stack starts at condition 1 per
  [ITEM-003](PROVENANCE.md), differing from DFU’s zero.
* AM uses the player's gender and race at assignment. It selects 102–112.
  `FormulaHelper.RandomArmorMaterial` uses 69%
  leather, 20% chain and 11% plate. Only plate draws a metal. Weapons
  and plate use RULE-026 at the captured player level. DFU
  `RandomMaterial` adds the level offset to 0–255, clamps to 0–256 and
  advances while the current entry is strictly below the remainder.
  Random loot armor in DFU passes default variant 0 through material
  clamping. ITEM uses uniform supported styles by category. Outfits
  and ordinary rolls create full-condition items without a wear roll.
* CL uses the player's gender and race at assignment. The chances above
  are unchanged by the choice of clothing pool.

### Special loot and Use · 2026-12-20

Matrix order is gold → WP → AM → C1 → C2 → C3 → P1 → P2 → M1 →
M2 → MI → CL → BK → RL. Every keyed profile then names map, potion
and recipe in that order. Disabled chances consume no draw. Neither a
failed admission nor a second look rerolls the source. Once chosen,
a missing provider blocks publication of the **whole** award. Nothing
is silently substituted. The published source prefix is unchanged.

Each success creates one unit, initially at full condition. The seven
ingredient lists overlap intentionally. Companions to the original
[loot definitions](loot.json) supply [alchemy](alchemy_loot.json),
[reading](readable_loot.json) and [powers](magic_loot.json).

| Selection | Eligible source identities | ITEM result, knowledge and value | Required owner |
| --- | --- | --- | --- |
| C1, C2, C3 | 33, 35, 38–45, 50, 51, 53, 54, 61 · 46–49, 52 · 34, 36, 37 | Known ingredient, template price, stack by exact substance | ITEM, recipe bindings |
| P1, P2 | 8–20, 23, 25 · 8–13, 15–17, 21, 22, 24, 26–32 | Same, separate pools with shared identities | ITEM |
| M1, M2 | 55–60, 62–64 · 76, 77 | Same, enum gaps preserved | ITEM |
| MI | Regular 10–45 of 59 MAGIC.DEF rows, 23 artifacts excluded | Unidentified, resolved value and full source uses, condition cost 10 for Used and Strikes | ITEM, MAGIC, CHAR, COMBAT |
| BK | 90 works, IDs 0–9, 20–22, 25–89, 100–111 on 277 | Named, selected cover and header price, bookmark keyed by work | WORLD and reader |
| RL | 258–265, 267–271, skipping 266 | Named, template price, 269 has independent 20 fuel and range 10 | ITEM, MOVE water and AV |
| Map | 287 including aliases | Physical 0.25 kg, explicit effective zero, value 0, outcome unknown until Use | WORLD discovery, notebook |
| Potion | 20 selected effect recipes | Known by default under [report 21a](../../../design_docs/development/evidence/M3-PLAYTEST-02-T-2026-12-31.md), exact per-dose payload, priced 25–500, capture declared potency when drinking | MAGIC and CHAR |
| Recipe | 278, Misc index 4, 20 classic keys | Named paper, matching recipe price and real ingredient quantities | ITEM, MAGIC |

Stock religious items have no invented devotional effects. The Holy Candle
uses one fuel every 20 active seconds. It can be lit with both hands in use.
A normal Use lights or douses a dual-purpose candle. Right-click in Inventory
Use mode or select it in G to request its Used power. Refusal never changes
the light. The map requires a deliberate Use and one new authorized mark with
a note. Reading a recipe is repeatable and never consumes it or teaches
a permanent recipe. These choices follow the approved ITEM rules.

**2026-12-21 user clarification.** The pinned DFU player list and Inventory
admit an unidentified Cast When Used unit under its base label. This
supersedes the PH Identify prerequisite, including the Holy Candle.
All 22 Used profiles declare `require_identification: false` on the
`item.loot` magic-power record. Omission also allows the attempt. Only
the boolean true requires prior identification. The field is project
policy, independent of the original MAGIC.DEF bytes. Its resolved value
participates in source compatibility. Use and wear leave knowledge intact.
Potions keep their separate eligibility. For a tested installed example,
loose precedence and source notes see [Identify first](../../tests/fixtures/IdentifyFirst/mod.json)
and the [quick-use review](../../../design_docs/development/evidence/PH-27-QUICK-USE-2026-12-21.md).

Regular magic bases are weighted lists. Group 0 normally selects armor,
weapon, clothing, religious, clothing, gem or jewelry. Group 1 selects
armor, weapon, clothing twice or jewelry. Group 2 selects a weapon.
Arrows are excluded. Equipped powers have a separate explicit wearable
list, omitting the wand and religious items that could never supply
the required equipment slot. Clothing retains both entries. The current
player body selects armor, weapon and clothing images as in the ordinary
pools. See the [power reconciliation](../../../design_docs/development/evidence/PH-REGULAR-MAGIC-2026-12-20.md)
and [reading evidence](../../../design_docs/development/evidence/PH-SPECIAL-READING-2026-12-20.md).

ITEM uses owned randomness, complete additive publication and current
custody. Inspection, reopening and death cannot roll a new reward.
See the [assignment](../../../design_docs/development/LOOT_ASSIGNMENT_CONTRACT.md)
and [treasure](../../../design_docs/development/DUNGEON_TREASURE_CONTRACT.md)
contracts for lifetime and SAVE compatibility.

### Change the special pools

Installed packages declare `data.loot-v1`. A loose file such as
`Overrides/field-kit.json` applies after enabled packages. For example,
change P1 to two existing ingredients, disable only the Rogue's map
supplement and set the Shining item's activation cost to seven. The
Thief keeps its own chances. A patch replaces a whole named field.
Reproduce the intended potion and recipe stages when editing the array.

```json
{"domain":"item.loot","path":"catalog","operation":"patch","entries":[
  {"id":"special-p1","value":{"candidates":["dfu-item-008","dfu-item-009"]}},
  {"id":"dungeon-rogue-loot","value":{"stages":[
    {"id":"potion","pool":"special-potion","mode":"chance","count":1,"chance":3,"provenance":{"source":"Field kit"}},
    {"id":"recipe","pool":"special-recipe","mode":"chance","count":1,"chance":2,"provenance":{"source":"Field kit"}}
  ]}},
  {"id":"regular-014","value":{"powers":[{"trigger":"used","spell":"classic-spell-004","cost":7}]}}
]}
```

A separate `data.item-construction-v1` contribution can replace the Holy
Candle's entire fuel and appearance policy. In `Overrides/candle.json`
this example uses 24 fuel, 25 active seconds per unit and waterproof
operation. Color is HTML RGB. The warning threshold controls presentation.

```json
{"domain":"item.construction","path":"profiles","operation":"patch","entries":[
  {"id":"dfu-item-269","value":{"special":{
    "fuel":24,"interval_ms":25000,"range":8,"energy":1.2,"color":"ffc084",
    "waterproof":true,"warning":4,"depleted":"The candle goes out."
  }}}
]}
```

To opt a source out of **all** random gifts, provide its own all-zero
matrix, including gold, and set the profile's stages to an empty array.
Changing a shared table affects every profile pointing at it. Existing
equipped or authored possessions remain. Omitting a required candidate
or provider is a validation or delivery failure, never an opt-out. The
[controlled package and loose course](../../tests/special_loot_visit.gd)
shows additions, replacement, opt-out and ordinary pickup. See the
[alchemy](../../../design_docs/development/evidence/PH-SPECIAL-ALCHEMY.md)
and [book and map](../../../design_docs/development/evidence/PH-SPECIAL-READING-2026-12-20.md)
examples for independent changes. Keep the same effective gameplay
definitions installed when loading collected items.

### Player weapons and ammunition

`Game/Items/LootTables.cs::GenerateRandomLoot` passes just the player level
to `ItemBuilder.CreateRandomWeapon`. For templates 113–130, including both
bows, `ApplyWeaponMaterial` reads the player's gender and reduces the
template archive from 234 to 233 for female players. Race adds no offset.
Stock `pools.WP` references `ph-player-weapons` in the PH pile and all nine
dungeon enemy profiles. Its `item.player-weapon-v1` provider uses the same
16 race and gender pairs as armor. All pairs select `ph-ordinary-weapons`.
The [construction profiles](construction.json) map every female weapon
body to TEXTURE.233 and every male weapon body to TEXTURE.234. The body
IDs allow mods to distinguish races even though stock art uses gender alone.

Arrows (131) skip `ApplyWeaponMaterial`. DFU rolls a material before this
branch and discards it for arrows. ITEM skips that draw. Its separate
`ammo_body` field on `ph-player-weapons` fixes the stack's body to
`male-human` for every player. All eight body mappings use world texture
207, record 16, as in `DaggerfallUnityItem.UseWorldTexture`. Arrows have
no equipment slot. This mirrors `ItemEquipTable.EquipItem`.

DFU's `ItemHelper.GetItemImage` reads the stored archive for inventory
and paper doll. The [Godot inventory](../../scripts/av/inventory_art.gd)
also reads the stored archive. The [paper doll](../../scripts/av/paperdoll_compositor.gd)
uses the wearer's archive on a detached copy. Both games add one to the
record when a one-handed weapon is in the right hand. Short and long bows
keep records 16 and 11 respectively.

A read-only comparison with DFU `Assets/Resources/ItemTemplates.txt`
matched all 19 [packaged templates](dfu-item-templates.json) exactly.
Each classic weapon archive has visible pixels in all 28 records covering
the 18 base images and ten right-hand variants. TEXTURE.207 record 16
also contains visible arrow pixels. These checks cover source data.

#### Katana inventory image

In DFU, both lists in `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`
use `Game/UserInterface/ItemListScroller.cs`. Its call to
`ItemHelper.GetInventoryImage` reaches the inventory branch of
`GetItemImage`. For Katana (121) that branch adds one to base record 9.
`Game/Utility/PaperDollRenderer.cs::BlitItem` takes the separate paper-doll
branch. The left hand uses record 9 and the right hand uses record 10.

The [weapon display policy](weapon_display.json) now selects record 10
for Katana inventory icons in both panes. The item keeps record 9, its
original archive and its material dye. The following source measurements
use frame zero. Both record 10 images contain the same 190 visible
pixels, including 157 on the equipment dye ramp.

| Archive | Record 9 size / offset | Record 10 size / offset |
| --- | --- | --- |
| TEXTURE.233 | 93 × 7 / (199, 99) | 37 × 30 / (229, 103) |
| TEXTURE.234 | 95 × 7 / (199, 100) | 37 × 30 / (229, 105) |

The optional `inventory_records` field maps weapon, ammo, armor and clothing
construction profile IDs to image selections. Each selection requires a nonempty list of
distinct `archives` (0–511), an `expected` source record and a replacement
`record` (both 0–127). Only the matching source archive and record use
the replacement. Mods changing the Katana's source art retain their own
selection when those coordinates differ. Use records available in the
specified classic archives. The optional `dye_target` chooses the
`clothing` or `metal` palette range for the icon only.

For example, save this as `Overrides/katana-icon.json` to use the original
record 9 in the lists too. An installed mod can declare the same patch
with `data.item-equipment-v1`. A later loose patch replaces the complete
map. Omitting the field on a full replacement also clears the selections.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch","entries":[
  {"id":"weapon-display","value":{"inventory_records":{}}}
]}
```

#### Equipment icon sizing and colors

DFU 1.1.1's enhanced `ItemListScroller` puts a one-pixel margin on each
edge of a 25 × 19 cell. `BaseScreenComponent.ScaleToFit` centers the
image and never enlarges it here. The classic inventory applies that
23 × 17 fit to weapons, ammunition, armor and clothing in both panes.
Set `stock-view.equipment_icon_margin` in native pixels per edge, from
0 through 9. A complete view replacement omitting this field retains
the previous 1.5-pixel margin.

DFU's `ImageProcessing.GetDyeColorTable` selects the palette range from
the item group. Clothing dyes 0–9 act on indices 96–111. Other supported
codes, including Unchanged (18), leave the clothing image alone. They
can reach clothing through explicit cosmetics or modded generation.
Stock random clothing uses only the ten clothing dyes. The metal range
112–127 still applies to weapons, ammunition and armor.

For example, this patch restores the previous margin, selects a different
Tower Shield image and enables metal dye on one Day gown style. It keeps
the Katana entry because a patch replaces the entire map. The same
`data.item-equipment-v1` package and loose override rules apply. The
selections leave equipped artwork and stored item properties alone.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch","entries":[
  {"id":"stock-view","value":{"equipment_icon_margin":1.5}},
  {"id":"weapon-display","value":{"inventory_records":{
    "dfu-item-121":{"archives":[233,234],"expected":9,"record":10},
    "dfu-item-112":{"archives":[247],"expected":36,"record":35},
    "dfu-item-196":{"archives":[237],"expected":39,"record":39,"dye_target":"metal"}
  }}}
]}
```

#### Equipped images

Inventory's paper doll and the Character Sheet share the same equipped
texture. The lists have their own image selections. The stock layout
uses the item's clothing dye range even for explicit Unchanged or metal
codes, as in DFU's `ItemHelper.GetItemImage` and `GetCloakInteriorImage`.
This leaves clothing trim intact.

An installed package with `data.item-equipment-v1` or a loose file in
`Overrides/` can patch `paperdoll-stock.equipped_records` independently
of `weapon-display.inventory_records`. Use the same source guards as
for list images. Here `expected` is the actual record after choosing the
wearer's archive and hand, or the cloak interior. A Katana in the
right hand uses 10, while the left hand uses 9. The following example
changes only the right-hand image, substitutes a shield and opts one
Day gown style into metal trim. It preserves ITEM identities and effects.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch","entries":[
  {"id":"paperdoll-stock","value":{"equipped_records":{
    "dfu-item-121":{"archives":[233],"expected":10,"record":6},
    "dfu-item-112":{"archives":[247],"expected":36,"record":33},
    "dfu-item-196":{"archives":[237],"expected":39,"record":39,"dye_target":"metal"}
  }}}
]}
```

Use `"equipped_records":{}` to clear this entire map in a later patch.
The optional `dye_target` can be `clothing` or `metal`. An override that
only changes color sets `record` equal to `expected`. Choose records
present in the selected classic archives. A cloak front and its interior
each check the source guard independently. Only one mapping is available
per construction profile in a layout.

DFU's `PaperDoll` uses a 110 × 184 canvas on both screens. The Character
Sheet displays it at (200, 8). This separate `ui.character` patch restores
the wider 112-pixel display on that screen. An installed package declares
`data.character-sheet-profile-v1`.

```json
{"domain":"ui.character","path":"profiles","operation":"patch","entries":[
  {"id":"default","value":{"doll":[200,8,112,184]}}
]}
```

#### Cloak order and footwear conflicts

Stock automatic Equip follows DFU 1.1.1 `Game/Items/ItemEquipTable.cs`
(`GetFirstSlot`, the two clothing mappings and the armor mapping).
`cloak-second` is the outer slot. It fills first and is replaced when
both slots are occupied. `cloak-first` holds the inner cloak. Clothing
footwear and armor boots compete for the same space. Swapping them
returns the displaced item to the backpack and updates foot protection.

An installed package declaring `data.item-equipment-v1` or a loose file
under `Overrides/` can patch either behavior independently. Each entry
replaces one profile's complete ordered `placements` array. For example,
this gives one cloak inner-first preference and lets one footwear type
coexist with armor boots.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch","entries":[
  {"id":"stock-dfu-item-191","value":{"placements":[
    {"slot":"cloak-first","reserves":["cloak-first"],"conflicts":[]},
    {"slot":"cloak-second","reserves":["cloak-second"],"conflicts":[]}
  ]}},
  {"id":"stock-dfu-item-186","value":{"placements":[
    {"slot":"shoes","reserves":["shoes"],"conflicts":[]}
  ]}}
]}
```

For all cloaks, apply the first entry to IDs ending in 154, 155, 191
and 192. For all clothing footwear, apply the second to 147–150 and
186–189. The stock footwear setting is `"conflicts":["feet"]`. ITEM
checks both directions, so the boots profile (108) needs no matching
edit. When stacking is enabled the boots still supply protection.
Changing the paper doll's `cloaks` list controls interior art separately.
Native saves check equipped definitions. Removing or changing a patch
while an affected item is equipped can make that save incompatible.

#### Inventory actions and equipment feedback

Stock standalone Inventory starts in Equip. World loot still opens in
Remove. Right-clicking a worn item on the paper doll swaps Equip and
Remove for that click. In Remove it takes the item off. The selected
mode stays put. For the separate loot shortcut see
[equipping directly from loot](#equipping-directly-from-loot).

The optional `stock-view` fields below belong to `item.equipment`
(`data.item-equipment-v1`). This example restores Info on backpack
entry, disables the doll shortcut and supplies custom refusal text.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch","entries":[
  {"id":"stock-view","value":{
    "carried_mode":"info",
    "doll_right_click":false,
    "equip_messages":{
      "broken":"Repair %it.",
      "career_restriction":"Unavailable to this class.",
      "unmapped_ammo":"Keep arrows in your pack."
    }
  }}
]}
```

`carried_mode` accepts `equip`, `info`, `use` or `remove`. Supply all three
message fields together. Each accepts a TEXT.RSC record ID (0–65534) or
up to 512 characters of literal text. `%it` inserts the disclosed short
item name. Stock uses records 29 and 1068. Only `unmapped_ammo` accepts
an empty string, the stock behavior when ammo has no equipment profile.
An explicit ammo mapping still reaches normal ITEM validation.

The HUD reads the `hud` text catalog. An installed mod declaring
`text-catalog-v1` or a loose CSV can replace the three English messages.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,hud,en,combat.equipping,replace,en,false,false,item:string:plain,false,Preparing {item:string:plain}
text-catalog-v1,text-token-v1,hud,en,combat.equipped.right,replace,en,false,false,,false,Right hand ready.
text-catalog-v1,text-token-v1,hud,en,combat.equipped.left,replace,en,false,false,,false,Left hand ready.
```

To change delivery, edit `notices.routes` on the `ui.hud` profile
`minimal`. Keep the other notice settings when patching `notices`.
The keys `combat.equipping` and `combat.equipped` each support `routine`
(default), `announcement` or `off`. The second controls both hands.
None of these presentation fields changes actual eligibility or preparation.

#### Equipping directly from loot

Select Equip and click a weapon, armor piece, garment or wearable
accessory in the loot grid. In the classic view you can also right-click a single eligible item
while Remove is selected. Right-click in Equip takes that item without
wearing it. Both shortcuts keep the current mode. Stacks, Ctrl-right-click
and other items keep Quantity. Broken or class-prohibited gear that
fits in your backpack goes there with the usual refusal message.
Your worn equipment stays in place.

The stock `ordinary` interaction covers treasure, dropped piles and
corpses. Its `equip_from_loot` list contains `weapon`, `armor`,
`clothing` and `accessory`. A package declaring `data.world-interaction-v1` can patch
`move.interactions` as below to allow just armor and keep right-click
for Quantity. A later loose override can replace either field separately.

```json
{"domain":"move.interactions","path":"profiles","operation":"patch","entries":[
  {"id":"ordinary","value":{
    "equip_from_loot":["armor"],
    "loot_right_click":false
  }}
]}
```

Use an empty gear list to require taking equipment first. Each kind may
appear once. Shields count as armor. Stock `take_in_equip` separately
enables ordinary whole-stack pickup for `coin`, `ammo`, `potion`,
`ingredient`, `drug`, `book`, `recipe`, `map`, `light`, `oil`, `religious`,
`goods`, `spellbook`, `soul-container` and `slotless_accessory`.
Coin means a physical denomination. Letters never qualify. The wand's
`item.construction` profile declares `"special":{"slotless":true}`.
Only an accessory with that declaration and no mapping for the active
layout qualifies. A mapped ring always follows gear rules.

For example, patch `ordinary` with `{"take_in_equip":[]}` to keep Take
first for non-wearables, then use `{"take_in_equip":["coin"]}` in a
higher-priority loose patch to allow just coins. Each patch replaces
that list. Omission from a patch preserves the previous value. Omission
from a complete profile enables no contextual pickups. Ordinary Remove
still works. The list grants no right-click swap, refusal pickup,
drinking or other Use permissions. For currency audio patch
`item.capacity-tender` → `inventory-currency.pickup_sound` or replace
the stock `inventory.coin.pickup` audio target.
Complete older profiles without the gear fields retain Take first and Quantity.
Patch the actual interaction profile if a source selects a custom one.
The optional `feedback.take_first` and `feedback.equip_full` strings
control the blocked action and capacity messages. Supply the entire
`feedback` group when changing it. Without `equip_full` the existing
`full` message applies. Equipment profile, capacity, access and
required acquisition checks still apply.

##### Taking broken or forbidden gear

On the same interaction profile, `take_on_equip_refusal` lists which
equipment refusals should still pick up one unit. Stock enables both
`broken` and `career_restriction`. This patch takes broken gear but
leaves class-prohibited gear in the container.

```json
{"domain":"move.interactions","path":"profiles","operation":"patch","entries":[
  {"id":"ordinary","value":{"take_on_equip_refusal":["broken"]}}
]}
```

Use `["career_restriction"]` for the reverse or `[]` to leave both in
the container. Each reason may appear once. If both apply, breakage
wins. A complete profile omitting this field keeps the earlier behavior.
The rule only applies to items eligible for direct Equip. Capacity,
lost access, a stale selection and other errors never trigger another
pickup. Customize the messages through
[inventory actions and equipment feedback](#inventory-actions-and-equipment-feedback).

### Player armor and clothing

`Game/Items/LootTables.cs::GenerateRandomLoot` passes the player's level,
gender and race to `ItemBuilder.CreateRandomArmor`. After a uniform choice
from the armor group, `ApplyArmorSettings` starts with archive 245 for
women or 249 for men, adds the race offset with `SetRace`, then applies
material and variant. The same eleven templates are eligible for every
body. Stock `pools.AM` references `ph-player-armor` in the pile and all
nine dungeon enemy profiles. Skeleton and Imp still have zero AM chance.

DFU passes gender and race to `ItemBuilder.CreateRandomClothing`.
Gender selects the
`ItemEnums.MensClothing` or `WomensClothing` group. After the uniform
template choice, `SetRace` adds the `GetBodyMorphology` offset to its
player texture archive. DFU then draws a dye and variant. ITEM draws a
sorted style key before a dye. Both use uniform choices over the legal
styles and ten clothing dyes. Zero variants mean one base style.

In `ph-ordinary-treasure`, `dungeon-orc-loot` and `dungeon-skeleton-loot`,
`pools.CL` references `ph-player-clothing`. The `item.player-armor-v1`
and `item.player-clothing-v1` providers map `forms[race][gender]` to
a body and a finite generated pool. Both stock mappings agree with
[NPC outfits](../npc/outfits.json) and the [paper doll](paperdoll.json).
Outfits retain their own rules. For example,
the [female Breton Explorer](../scenarios/ph_geometry.json) receives
`female-human` armor and clothing even when a pile or enemy declares
`male-human`.
The existing item keeps its body and appearance through death, transfer
and restore.

| Player race ID | Offset | Body suffix | Armor TEXTURE female / male | Clothing TEXTURE female / male |
| --- | --- | --- | --- | --- |
| `argonian` | 0 | `argonian` | 245 / 249 | 235 / 239 |
| `dark-elf`, `high-elf`, `wood-elf` | 1 | `elf` | 246 / 250 | 236 / 240 |
| `breton`, `nord`, `redguard` | 2 | `human` | 247 / 251 | 237 / 241 |
| `khajiit` | 3 | `khajiit` | 248 / 252 | 238 / 242 |

The [equipment mappings](equipment.json) cover all candidates.
`ph-ordinary-armor` includes cuirass, gauntlets, greaves, left and right
pauldrons, helm, boots and four shields. A bounded read of TEXTURE.245–252
found visible pixels in all 480 body, category and style combinations.
Each archive has 60 mappings across 37 records. Eleven mappings per
archive lack pixels in the 112–127 equipment dye range. Inventory icons
use the item's stored archive. The equipped paper doll draws a copy from
the wearer's archive where supported. This can differ for a fixed override.

`ph-ordinary-clothing-female` has templates 182–216 (23 shirts, six pants,
four shoes and two cloaks). The existing `ph-ordinary-clothing` has
141–181 (28 shirts, seven pants, four shoes and two cloaks).
A bounded read of TEXTURE.235–242 found visible pixels in
all 792 body and style combinations. Each archive has 99 style mappings
across 99 distinct female or 97 distinct male records (151 and 152
share two). Cloak fronts start one record beyond the interior, as in
`DaggerfallUnityItem.GetInventoryTextureRecord`. The 96–111 clothing
dye ramp is absent in 20 mappings in archive 235, 21 each in 236–238
and 26 each in 239–242. DFU's `ImageProcessing.ChangeDye` leaves those
pixels unchanged. This checks the source data only.

### Modifying a player mapping

Mods can patch a child pool's entire `candidates` list. To change one race
or gender independently, copy the complete `forms` field from
`ph-player-weapons`, `ph-player-armor` or `ph-player-clothing` and edit
the desired `body` and `pool` pair. Each child must be a direct
`item.generated-v1` pool of the expected item type. Each candidate must
support the mapped body. Weapon pools may also include ammunition,
which must support the weapon provider's `ammo_body`. Mods can patch
`ammo_body` separately, leaving the 16 pairs intact. A change to
`ph-ordinary-weapons` or `ph-ordinary-armor` affects all stock forms using
that pool. To restrict a choice to one form, add a separate child pool
and point only that form at it.

For example, the [Thief armor check](../../tests/ph_population_loot_cases.gd)
adds `wardrobe-gauntlets` and uses a loose override to set its candidates
to `["dfu-item-103"]`. Within a copy of the complete `ph-player-armor`
`forms` field, it changes just `breton.female` to
`{"body":"female-elf","pool":"wardrobe-gauntlets"}`. The other pairs
keep their stock values. Omitting an entire race or gender rejects the
replacement. A nested patch does not merge missing pairs from stock.

### Fixed overrides

To use a source's fixed body instead, patch the profile's complete
`pools` map. Each example changes one category on fresh assignment.
Use one example or combine the desired links in one map. Later patches
replace the entire field.

Save this example as `Overrides/fixed-pile-weapons.json` to use the stock
PH piles' authored `male-human` context for weapons and arrows while
keeping player-matched armor and clothing.

```json
{"domain":"item.loot","path":"catalog","operation":"patch","entries":[
  {"id":"ph-ordinary-treasure","value":{"pools":{
    "WP":"ph-ordinary-weapons","AM":"ph-player-armor","CL":"ph-player-clothing","C1":"special-c1","C2":"special-c2","C3":"special-c3",
    "P1":"special-p1","P2":"special-p2","M1":"special-m1","M2":"special-m2",
    "MI":"special-mi","BK":"special-bk","RL":"special-rl"}}}
]}
```

For fixed armor, use `Overrides/fixed-pile-armor.json`.

```json
{"domain":"item.loot","path":"catalog","operation":"patch","entries":[
  {"id":"ph-ordinary-treasure","value":{"pools":{
    "WP":"ph-player-weapons","AM":"ph-ordinary-armor","CL":"ph-player-clothing","C1":"special-c1","C2":"special-c2","C3":"special-c3",
    "P1":"special-p1","P2":"special-p2","M1":"special-m1","M2":"special-m2",
    "MI":"special-mi","BK":"special-bk","RL":"special-rl"}}}
]}
```

For fixed clothing with player-matched armor, use this alternative as
`Overrides/fixed-pile-clothing.json`.

```json
{"domain":"item.loot","path":"catalog","operation":"patch","entries":[
  {"id":"ph-ordinary-treasure","value":{"pools":{
    "WP":"ph-player-weapons","AM":"ph-player-armor","CL":"ph-ordinary-clothing","C1":"special-c1","C2":"special-c2","C3":"special-c3",
    "P1":"special-p1","P2":"special-p2","M1":"special-m1","M2":"special-m2",
    "MI":"special-mi","BK":"special-bk","RL":"special-rl"}}}
]}
```

This selects the stock piles' authored `male-human` context for clothing
on fresh assignment. To use a fixed female pool, also declare a matching
female body on the source. ITEM-003-D06 allows a garment's appearance to
differ from its wearer. The paper doll uses the item's source archive
when the template lacks a wearer mapping, so cross-body fit can differ.

### Mod example · a separate Thief profile

These files illustrate the [human retrieval fixture](../../tests/ph_population_loot_cases.gd).
Use a disposable profile. Under `Mods/Wardrobe`, save these three files as
UTF-8 without BOM and enable the package for a fresh visit. Patching just
the Thief loadout leaves Rogue on the shared stock O profile.

`mod.json`

```json
{"manifest_version":1,"id":"loot.wardrobe","name":"Wardrobe","version":"1.0.0",
 "capabilities":["data.loot-v1","data.npc-archetypes-v1"],"content":["loot.json","npc.json"]}
```

`loot.json`

```json
{"domain":"item.loot","path":"catalog","operation":"add","entries":[
  {"id":"wardrobe-table","value":{"schema":"loot-v1","kind":"table","classic_key":"wardrobe",
    "gold":[2,2],"chances":{"WP":0,"AM":0,"C1":0,"C2":0,"C3":0,"P1":0,"P2":0,"M1":0,"M2":0,"MI":0,"CL":0,"BK":0,"RL":0},
    "provenance":{"source":"Wardrobe example"}}},
  {"id":"wardrobe-shirt","value":{"schema":"loot-v1","kind":"pool","provider":"item.generated-v1",
    "candidates":["dfu-item-165"],"provenance":{"source":"Wardrobe example"}}},
  {"id":"wardrobe-loot","value":{"schema":"loot-v1","kind":"profile","table":"wardrobe-table",
    "level_mode":"fixed","scaling":"baseline-level","probability":"count-v1","gold":"gold",
    "pools":{"CL":"wardrobe-shirt"},"limit":128,"stages":[],"provenance":{"source":"Wardrobe example"}}}
]}
```

`npc.json`

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"dungeon-thief-loadout","value":{"loot":{"profile":"wardrobe-loot","body":"male-human","level":2}}}
]}
```

The installed package gives four coins (2 × 2) alongside the existing gear.
To change that result, add both loose files below. Each patch replaces
the entire named field, including the complete chance map or loot binding.

`Overrides/wardrobe-loot.json`

```json
{"domain":"item.loot","path":"catalog","operation":"patch","entries":[
  {"id":"wardrobe-table","value":{"gold":[3,3],
    "chances":{"WP":0,"AM":0,"C1":0,"C2":0,"C3":0,"P1":0,"P2":0,"M1":0,"M2":0,"MI":0,"CL":1,"BK":0,"RL":0}}},
  {"id":"wardrobe-shirt","value":{"candidates":["dfu-item-202"]}}
]}
```

`Overrides/wardrobe-npc.json`

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"dungeon-thief-loadout","value":{"loot":{"profile":"wardrobe-loot","body":"female-human","level":3}}}
]}
```

On a new visit with both overrides the Thief receives nine coins (3 × 3)
and one Short Shirt in addition to the existing gear. Here `count-v1`
makes CL a count. Under `repeat-truncate-v1` a value of 1 means a 1% roll.
The body is the shirt's construction context. It does not select a
different enemy or corpse. Applying just the pool override mismatches
the declared body. Keep these definitions compatible when loading a save.

For piles, patch `ph-ordinary-table` and `ph-ordinary-treasure` to affect
all eight sources. To specialize a single marker, add a dedicated profile
then patch `layout.inputs:packs/ph` record `privateers-hold` with the
complete `data` field and change just that source's profile. Preserve its
guard and identity and supply a matching body and level mode. The
[treasure mod](../../tests/dungeon_treasure_mods.gd) also demonstrates a
disabled source and a guaranteed stage. A zero gold interval, all-zero
chances and no stages give a genuine empty assignment. Any separately
authored NPC possessions still belong to the actor.

### Provenance

DFU paths start at `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
DFU 1.1.1 metadata is MIT licensed. See [the notice](DFU_LICENSE.txt).
Project compositions and approved differences follow PROJECT-DATA-D01.
Classic data and pixels stay external. SHA-256 values checked on 2026-12-20
are listed below.

| Input | SHA-256 |
| --- | --- |
| `Game/Items/LootTables.cs` | `7cccef934cc5b7802ceebc71c8f1dcdfa7745bb01da22f4a72e6477569f32904` |
| `Game/Items/ItemBuilder.cs` | `3da8f4278b2b278f2c285546300833b2278a7533f1abbdddf31a23e9e7ba4712` |
| `Game/Items/ItemEnums.cs` | `312b1c1d9f34e5e3dc9c6666597fc57360c1eaf93ad29ece1b9b878453daefd8` |
| `Game/Items/ItemHelper.cs` | `5045637f39e15027e0bbc35e8e47bb60e0f32bce55c76f89e82d0c102a36275d` |
| `Game/Items/DaggerfallUnityItem.cs` | `94ee4fc8b00847ae626d3c64c42736407f7e860f2a8ed64bd689e3c50dfff027` |
| `Assets/Resources/ItemTemplates.txt` | `33f4d2703447f4eb8eeabc7b103d8d946115cffaf6490be78578f97db35693a9` |
| `Utility/EnemyBasics.cs` | `743e92a606dccd7d32a491d5d93a3962cae8d7072c6d87e6763cc4bf145a967c` |
| `S0000999.RDB` | `761f5118289b237842045f110bca2d0b9384af55339e3a89950b3c1cae75818d` |
| `TEXTURE.207` | `c70500ca419af434cde9a5ed88993c3b01fe6d7c371bd83095a9d9456c29c29c` |
| `TEXTURE.233` | `09ffce4bd589a4adb4cbca0531ba9a401bee4da6731051b5dff403750d13cbd0` |
| `TEXTURE.234` | `1a09989588c486b7b5348832a331520421c7d3ab47b6765aa3f1bf921a9812d3` |
| `TEXTURE.237` | `c3117c2d36c94dd4fbc5aa8b4d7dccd4f38b3423eec53cc0adaed074d2ea907e` |
| `TEXTURE.241` | `5f238ddd8a24aa6e8946bca1336f7733f5a90cbb9603da21a0051436c3abb9e5` |
| `TEXTURE.247` | `3b5849ffa3e4726f3cfb7eadeef8f88f353961e2e61b54f4098a2ff522e5b4b6` |
| `TEXTURE.251` | `1efde9ff5b0ce949d0c571b756a4234f0454e9772248bb355d0060d893ef6b2f` |

## Merchants and occupied furniture

[IMP-037 Increment 2](../../../design_docs/development/tasks/IMP-037.md)
uses [merchants.json](merchants.json) and [goods.json](goods.json).
These are PROJECT-DATA-D01 defaults derived from the pinned DFU 1.1.1
MIT source under `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
See the project’s [DFU license](DFU_LICENSE.txt). Classic art is decoded
from the user's installation. No original-executable parity is claimed.

- `PlayerActivate.ActivateLootContainer`, `StaticNPCClick`,
  `RMBLayout.IsShop` and `DaggerfallInterior.AddFurnitureAction` /
  `MakeHouseContainer` distinguish shelf, private property and the service
  actor. The resolved room supplies the actual type, schedule, quality
  and model. `DaggerfallLootDataTables` supplies the shop pairs and
  five weighted furniture tables. `DaggerfallTradeWindow.storeBuysItemType`
  and `FilterLocalItems` independently supply the buyer groups.
- Types 0, 2, 5, 6, 7, 8, 9, 12 and 13 correspond to alchemist, armorer,
  bookseller, clothier, furniture, gem, general, pawn and weapons shops.
  DFU's `StockShopShelf` misses type 7 in its switch and can leave an
  invalid single byte. Given the explicit furniture exclusion, resolve
  an empty shelf, retain its successful generation and still accept
  classified furniture. Mods can supply valid pairs. Do not treat a
  missing definition as an empty result.
- Resolve explicit supported ITEM candidates against their structural
  records. Rarity above quality skips a candidate. Otherwise roll once
  against the clamped integer part of modifier × 5 × (21 − rarity) / 100,
  including 0 and 100. General stores guarantee Horse and Small Cart.
  Four remaining vehicle slots consume only eligible zero-chance tests.
  Stocking goods confers no movement or vehicle access. Book rows yield
  floor((quality + 3) / 5) + 2, reduced by one when the floor is at
  least four. Alchemists test recipes at 25 percent. Oil uses 5–20
  units. Shop and household clothing resolve the player's gender and
  form. Level and appearance enter the existing material, dye, style,
  readable, recipe and magic constructors. The published supported
  pools replace implicit enumeration of every registered template.
- `StockHouseContainer` indexes building types below 21, then texture
  record (model modulo 100) in 0–1, 2–3, 4–10, 11–14 or 15+.
  Preserve repeated group weights. Roll a group once and add a first
  unit. Use 50, 25, 12, 6, 3, 1 and 0 percent continuation. RULE-001
  excludes the extra endpoint allowed by DFU's raw greater-than stop.
  Only confirmed authorized private inspection can trigger this.
- `DaggerfallGuildServicePopupWindow.GetMerchantMagicItems` supplies the
  inclusive loops. Each partition has floor(quality / 2) + 2 units.
  Add one spellbook. At quality 10 this gives seven identified enchanted
  items, the book and seven traps. The 25 percent filled branch uses
  `ItemBuilder.CreateRandomlyFilledSoulTrap` candidate indices 0–42
  excluding 34 and 39 and `EnemyBasics` soul points. Store the stock
  soul key and a 5000 base value in ITEM. Capturing a living soul and
  delivering a purchased trap remain separate operations. FACT projects
  only authorized rows from one chapter source.

See [authoring](../../scripts/mod/README.md#configure-a-merchant)
for replacement and disposal rules.
