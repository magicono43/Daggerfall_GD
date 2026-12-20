# Equipment inventory icons · 2026-12-20

The user's follow-up to the [Katana correction](PH-KATANA-ICON-2026-12-20.md)
covers the ordinary equipment images available in the current project.
The [view contract](../ITEM_EQUIPMENT_CONTRACT.md) and
[display contract](../WEAPON_MATERIAL_PRESENTATION_CONTRACT.md#inventory-images)
describe the two independent settings.
[Override examples](../../../main_project/content/items/LOOT_PROVENANCE.md#equipment-icon-sizing-and-colors)
use existing DATA packages and loose files.

## Reference comparison

Pinned DFU 1.1.1 (MIT, `DFU_LICENSE.txt`) uses
`DaggerfallInventoryWindow.SetupItemListScrollers` for local and remote lists.
`ItemListScroller.cs` lines 62–73, 200–208, 338–357 and 429–443 give each
25 × 19 enhanced cell a one-pixel margin, center the texture and cap scale
at 1. `BaseScreenComponent.cs` lines 1246–1255 and 1281–1309 fit the
interior. The earlier Godot fit subtracted three pixels from each dimension.
Both equipment grids now use the DFU interior of 23 × 17. Cell borders,
hit areas, quantity labels, hover, tabs, cues and dismissal are unchanged.

`DaggerfallUnityItem.cs` lines 1728–1785 and 1830–1855 select the player
archive and variant, skip the cloak interior and use world art for arrows.
`ItemHelper.cs` lines 385–496 handle the Katana, mask, dye and two
Short shirt offsets. Both local 237 records 52 and 54 already have
offset (237,43). No additional orientation or stock source correction
was found. In particular the Dai-Katana keeps its own base image.
Cloaks 154/191 and 155/192 use fronts 22–27 and 31–32.
Armor fits its current style, including shared helmet and shield shapes.
Selection probabilities and approved construction styles are unchanged.

The source comparison expanded the current construction profile, archive
and style assignments against pinned item templates. Weapon rows collapse
the four body shapes sharing each gender archive, with the Katana adjustment.
Ammunition uses one world image. Shared records count once in the last column.

| Group | Profiles | Body and style rows | Distinct archive and record pairs |
| --- | ---: | ---: | ---: |
| Weapons | 18 | 36 | 36 |
| Arrows | 1 | 1 | 1 |
| Armor | 11 | 480 | 296 |
| Clothing | 76 | 792 | 784 |
| Total | 106 | 1,309 | 1,117 |

Read-only classic TEXTURE directory entries supplied frame counts and
dimensions. All 1,117 sources are single frame and change calculated
scale under `min(1,23/width,17/height)` compared with the old 22 × 16
fit. This count concerns source geometry. It does not assert that every
rasterized thumbnail visibly changes at every display resolution.
The indexed images contain 255 masks on 44 clothing and 49 armor
records. The decoder keeps the mask separate, renders 255 and 0
transparent in inventory and uses the original ART_PAL.COL palette.

`ImageProcessing.cs` lines 424–606 select a target palette range before
interpreting the dye code. Standard dyes and all ten metal ramps match.
Unchanged and Silver both have code 18. Clothing with an explicit
non-clothing code previously tinted indices 112–127 as metal. There are
28 clothing images containing that range. Inventory now leaves those
pixels intact and applies the identity clothing ramp on 96–111 for
such codes. The ten ordinary random clothing dyes are unaffected.
The female human Day gown 237:39 has 2,099 metal-range pixels and the
male human Short shirt with belt 241:58 has two. At (54,14) in the gown,
Unchanged now gives RGB (67,67,67). The explicit metal override gives
(122,122,137). At this stage the paper doll still tinted the trim.
The later [equipped image follow-up](PH-EQUIPPED-IMAGES-2026-12-20.md)
corrects that default and keeps the overrides independent.

## Scope and lifetime

The view reads the effective per-edge margin once per grid rebuild from
the existing bound presentation. Other item kinds and accessory slots
keep their previous inset. AV reads a detached inventory map once per
content ticket. Lookup uses the profile, exact source record and bounded
archive list. The effective dye target participates in the texture key so
an inventory override cannot contaminate a later equipped image. Disposal
releases the map and cached images. No idle updates, new SAVE fields, item
writes or random draws arise from rendering. DATA validates template type,
ranges and dye target. As before, authors must select available image
records. A missing source falls back to the existing text label.

## Focused checks

Windows Godot 4.7.2 `ed1daf0bf`, working tree at `80b8568`, local classic
source, zero seed, controlled clock and 60 FPS ceiling. Run names are
relative to `main_project/tests/.runs/` with isolated storage and source
identities. Weapon, clothing and armor checks use
`review_loot_assignment.ps1 -Headless`. The three rendered focuses use
`review_dungeon_treasure.ps1 -Mode rendered`. The disposable fixture at
record 218 selects the Katana, Tower Shield and a Day gown with explicit
Unchanged dye. The player still uses the normal Grab, Remove and Equip
controls. The stock display uses ordinary published defaults.

| Check | Result | Run |
| --- | --- | --- |
| Clothing | 1,026 passed | `loot-assignment-3d8ec8af31ee491fbbbe89d8763f8bd1` |
| Weapons and settings validation | 303 passed | `loot-assignment-1ecc2a4b38aa4bc18b9fcc561ae16b0e` |
| First render, numeric comparison in fixture | Failed, superseded | `dungeon-treasure-rendered-b701b57269dc4d61b6831314d6e40fae` |
| Rendered `katana` | 43 passed | `dungeon-treasure-rendered-e48c9b6f8a4c44068d8fb59a433a4fc3` |
| Rendered `katana-installed` | 46 passed | `dungeon-treasure-rendered-228b0e28f56348108a23e8d01b1c4153` |
| Rendered `katana-mod` | 44 passed | `dungeon-treasure-rendered-fabe850065d447058fbaa247104ba80c` |
| Armor | 887 passed | `loot-assignment-5e81de1384cf414199eb9c737b2a2381` |
| `profile_launch.ps1 -Mode headless -Stage stock` | 11 passed | `launch-audit-headless-9ff549526fdb4a90aa77959b74179f92` |

The original rendered fixture compared an array serialized with 18.0
against one containing 18. It now checks dye identity and numeric equality
directly. Only this assertion changed, so the earlier headless observations
stand. The repeated render passed. All three sets of images were checked
against DFU source dimensions and classic pixels. The installed package
uses margin 3, Katana record 5, shield record 35 and metal trim. A loose
patch clears those mappings and sets margin 1.5. Stock images were
37 × 30, 58 × 112 and 76 × 121 respectively. Equipped hand selection
remained correct. The headless cases include legacy view replacements,
invalid margins and targets, unrelated templates, mask, dye and cache
checks. No live DFU screenshot, arbitrary external texture import,
artifacts or animated item support is claimed.

## Cost and retention

The earlier [Katana headless run](PH-KATANA-ICON-2026-12-20.md#focused-evidence)
and this run used the same two generated weapon appearances. The female
iron source took 932 then 840 µs on first lookup, and 294 then 291 µs
for 32 warm reads. Male elven took 816 then 880 µs and 298 then 299 µs.
The rendered stock, installed and loose cases took 10.837, 9.622 and
8.430 ms per 1,000 warm lookups, all with zero cache growth.
The stock composition stayed at 70 domains, 88 resources, 40,062
records. Compared with the previous Katana stock audit, equipment
validation took 2.948 then 3.178 ms and folder selection 11.269 then
11.736 s. A bounded optional field and reference checks add no new
catalog walk. These single runs cannot attribute startup variance or
establish a performance trend.

Seven passing roots retained verified input archives, reports and
applicable captures. The initial failed fixture retains 502,107 bytes of
diagnostics, screenshots and inputs after removal of ten shader cache
files. No build copies remain. Comprehensive qualification and Windows
debug/release exports remain deferred, awaiting explicit user instruction
and authorization. Existing acceptance decisions are unchanged.
