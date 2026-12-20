# Player clothing drops in Privateer's Hold · 2026-12-20

**Stock clothing now follows the player at generation.** A female Breton
finds women's clothing with the human artwork. A male Khajiit gets men's
clothing with the Khajiit artwork. Pile, Orc and Skeleton CL chances stay
at 20%, 4% and 2%. No extra clothing roll was added to human enemies.
Outfits, random weapons, armor and ammunition keep their existing rules.
This updates the [earlier loot delivery](PH-LOOT-2026-12-20.md).
The [subsequent armor change](PH-PLAYER-ARMOR-2026-12-20.md) supersedes
the fixed armor behavior described in this clothing check.

## DFU and project behavior

In the pinned DFU 1.1.1 source, `LootTables.GenerateRandomLoot` passes
player gender and race to `ItemBuilder.CreateRandomClothing`. Gender
selects the template group and race determines the body artwork. The
[source mapping, licensing and mod example](../../../main_project/content/items/LOOT_PROVENANCE.md#player-armor-and-clothing)
cover all eight races, 41 male templates and 35 female templates. ITEM
retains its own uniform style then dye order. DFU draws dye first. Exact
random sequences are outside the comparison.

Stock `ph-player-clothing` maps the player's current race and gender
to an explicit body and a finite ordinary pool. CHAR owns player identity.
DATA checks every mapping before publication, including undrawn forms.
Layout preflight can check the full closure before player creation. When
an actual source receives construction permission, ITEM narrows clothing
to the applicable child pool. The first mapped pick captures CHAR's race
and gender before drawing its template. Other categories still use the
source's declared body. A missing mapping cannot substitute another item.

Only the active assignment needs the selected form for retries. ITEM
releases that work after publication and delivery. It keeps the constructed
item and current custody. WORLD keeps its original source, NPC its loadout
and each owner its existing assignment facts. Transfer, equipping and
native load never choose a replacement garment. Existing content locks
can reject saves written with earlier definitions. No migration or new
save field is introduced. See the [assignment contract](../LOOT_ASSIGNMENT_CONTRACT.md#player-armor-and-clothing-selection-2026-12-20).

## Mod support

* To change a gender's options, patch the corresponding direct pool's
  complete `candidates` list.
* For one race and gender, patch the full `forms` field on the mapped
  pool. Other pairs can retain the stock values.
* For a fixed choice independent of the player, bind a direct generated
  pool as CL on the source profile. Its candidates must support the
  source body. This also preserves fixed profiles authored before this change.

Installed definitions and later loose overrides use `item.loot:catalog`
with the existing capability. A fresh visit is required to test new choices.

## Focused checks

Windows Godot 4.7.2 stable `ed1daf0bf`, base `80b8568` plus working
edits, disposable profiles, the external classic data and the existing
32-zero-byte visit seed. Runs below are relative to `main_project/tests/.runs/`.
See [clothing samples and costs](PH-PLAYER-CLOTHING-SAMPLES-2026-12-20.md)
for the independent diagnostics, production assignments and AV checks.

* `launch-audit-headless-6646f0ec7cc7413bbfec267a0b1f274b` passed 11
  stock launch assertions. The two new pools change `item.loot` from
  71 to 73 records and total stock from 40,058 to 40,060. Domains and
  resources remain 70 and 88. Against the earlier stock observation
  `launch-audit-headless-da9c447361c5487cb551f6ffa79029dd`, loot
  reference validation took 792 → 1,527 µs, NPC 3,289 → 3,297 µs and
  layout 176,863 → 176,823 µs. The additional checks visit each distinct
  mapped body and pool once per mapping at publication. Folder selection
  took 11.537 → 12.329 s. Single pairs cannot isolate other startup work
  or noise. No per-frame appearance polling was added.
* `ph-population-headless-259ca9e743c54bb2b917ff3115999694` passed
  365 `loot-clothing` checks. A modified Thief declared male-human and
  fixed level two. A loose override routed the female Breton's clothing
  to female-elf, archive 236, with one `dfu-item-202`. The six coins still
  reflect the declared level. Real combat, corpse retrieval and Equip
  preserved the item. The construction grant and decision work cleared.
* `dungeon-treasure-headless-ddeb1cabe8ab46f3a5bd7883c32df33a` passed
  84 `retry` checks. Two refusals before publication and two missing
  acknowledgements retained the same player clothing choice. All eight
  sources kept the declared male-human context for other generated items.
* `dungeon-treasure-rendered-2a30a065fc9c429cad2ae3c99ed438f7` passed
  227 `clothing-writer` checks and 46 in its cold reader. The controlled
  loose table supplies four gold and one CL success on each marker.
  Stock player mapping, template, style and dye selection remain active.
  The `survey-lock` route uses record 218, Grab and actual inventory
  controls. Inspected `dungeon-treasure-partial-loot.png` and
  `dungeon-treasure-player-clothing.png`. The brown dress is visible
  in the right pane under Weapons & Armor and equipped on the female
  Breton under Clothing & Misc. The selected Strapless Dress is
  `dfu-item-198`, female-human, style 1, dark-brown, archive 237,
  record 43, condition 220. The separate process compared exact custody
  and item state for partial and depleted branches, including the equipped
  dress and remaining source visibility. No new inventory UI was needed.
* `dungeon-treasure-headless-d7ce73b09e184e13a03b29c0e812b0c7` passed
  44 `pool-definitions` checks. An installed map directed female Khajiit
  to incompatible male templates. DATA rejected it before publication and
  identified the mod's mapping field. Detached validator cases rejected
  missing races, genders and links, self-reference, non-clothing items and
  wrong-kind targets. A corrected composition published normally.
* `dungeon-treasure-rendered-880af79e582e4e148ed5cd9302a02532` passed
  250 `mod-writer` checks and 44 in its cold reader. Selecting a direct
  shirt pool on an authored male-elf source preserved that fixed appearance
  for the same female Breton. Inspected `dungeon-treasure-worn-shirt.png`.
  Cross-body artwork has the same fit difference shown in the earlier run.

## Review and limits

The later test edits add malformed inputs and retry assertions. They
do not change the content, runtime or earlier sample inputs. The two
unforced stock visits rolled clothing on piles only. Positive Orc and
Skeleton cases use the same published selectors with controlled seeds.
The modified Thief proves NPC construction and corpse transfer. Full
journeys with all character combinations remain untested.

Review paths under `main_project/` include `content/items/loot.json`
and `LOOT_PROVENANCE.md`, `scripts/data/{loot,enemy_archetypes}.gd`,
`scripts/item/{loot_assignment,construction_owner}.gd`,
`scripts/npc/enemy_construction.gd` and `scripts/world/dungeon_treasure.gd`.
The new coverage is in `tests/ph_loot_samples.gd`,
`tests/ph_population_loot_cases.gd`, the dungeon treasure cases, mods,
retry and definition fixtures, `tests/stock_composition.gd` and the
`verify_ph_population.ps1` and `review_dungeon_treasure.ps1` selectors.
Use `-Focus loot-clothing` with the former and `-Focus clothing-writer`
with the latter.

All eight new run roots retain reports, logs, fixture and source identities
and verified recovery archives. Rendered evidence is retained with its run.
No copied projects, exports or shader caches remain in those roots. The
earlier runs were read as evidence only. Prior IMP-021 acceptance stands.
Comprehensive verification and Windows debug and release exports remain
deferred awaiting explicit user instruction and authorization.
