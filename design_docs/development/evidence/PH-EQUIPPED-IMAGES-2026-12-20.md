# Equipped images · 2026-12-20

The [equipment icon comparison](PH-EQUIPMENT-ICONS-2026-12-20.md) left
worn cosmetics separate. The follow-up corrects the shared Inventory
and Character Sheet paper doll. See the [layout contract](../ITEM_PAPERDOLL_CONTRACT.md),
[Character Sheet contract](../CHARACTER_SHEET_CONTRACT.md) and
[mod examples](../../../main_project/content/items/LOOT_PROVENANCE.md#equipped-images).

## What differed

The pinned DFU 1.1.1 source is under `Assets/Scripts/` (MIT,
`main_project/content/ui/classic/DFU_LICENSE.txt`). The reference and
classic inputs stayed read-only. Source and native pixel comparisons
covered the currently constructible 18 weapons, 11 armor and 76 clothing
profiles. This includes both weapon archives and all eight armor and
clothing body types. Arrows have no ordinary equipped layer.

- `Game/Utility/PaperDollRenderer.cs` draws the outer cloak interior,
  body, uncovered halves, head and sorted item layers. Its `BlitItem`
  calls `Game/Items/ItemHelper.GetItemImage(item,true,true)`. For
  clothing, this and `GetCloakInteriorImage` use the clothing target.
  `Utility/ImageProcessing.cs` lines 424–526 default non-clothing codes
  to the unchanged 96–111 ramp. The previous equipped decoder treated
  them as metal. Twenty-eight clothing sources contain pixels in
  112–127, the range it could tint. Supported explicit codes such as
  Unchanged (18) and Daedric (25) now preserve the original trim.
  Standard random clothing uses codes 0–9 and already matched.
- `Game/UserInterface/PaperDoll.cs` uses 110 × 184, origin (200,8)
  in the renderer and background crop (8,7,110,184).
  `DaggerfallInventoryWindow.cs` places it at (49,13).
  `DaggerfallCharacterSheetWindow.cs` places it at (200,8) without
  armor labels. The default sheet profile widened the shared texture
  to 112 pixels. Its corrected rectangle uses 110, matching Inventory.
- No additional stock weapon or armor image swap was indicated.
  `ItemEquipTable.GetItemHands` has ten either-hand weapons, six
  two-handed melee weapons and two bows. Only the ten get +1 on the
  right. Shields keep their base records. The Tower Shield extends
  past the right edge of the native canvas in both renderers.
  Helmet masks use index 255. Short shirt 237:52/54 already have
  offset (237,43). The four cloak profiles reserve 21 or 30 for the
  interior. The two equal-order pauldrons have disjoint pixels for
  all supported body and style combinations.

## Intentional boundaries

[ITEM-003-D10](../../design/systems/ITEM/ITEM-003.md) adapts appearance
to the wearer where supported. The [approved off-hand rule](IMP-018-INVENTORY-HANDS-2026-11-28.md)
keeps the shield or second weapon above the main hand. Masked pixels
clear both the surface and click ownership per the existing contract.
Source alpha, wearer, selected portrait, waist split and cloak logic remain
unchanged. The upper cover checks shirt or cuirass. The lower checks pants.

The later [cloak and footwear follow-up](PH-CLOAK-FOOTWEAR-2026-12-20.md)
addresses both equipment differences below. At the time of this visual
comparison, two differences involved which items were actually equipped. DFU's
`GetFirstSlot(Cloak2,Cloak1)` prefers the outer cloak slot. This
project's automatic placements prefer `cloak-first`. The same two
cloaks equipped in sequence may therefore have different outer layers.
For identical committed slots the second supplies the interior and
draws last in both. DFU shares Feet between clothing footwear and armor
boots. The current separate `shoes` and `feet` slots allow both images.
Changing these rules would alter displacement or
[foot protection](../ITEM_PROTECTION_POWERS_CONTRACT.md).
This visual change preserves [ITEM-010](../../design/systems/ITEM/ITEM-010.md)
bindings and does not hide equipped possessions.

## Delivery and lifetime

The existing layout supplies optional `equipped_records`. Each override
matches the construction profile, effective archive and expected record
after hand, morphology or cloak selection. It is separate from the
thumbnail map and shares its structural and reference validators.
The effective image, mask, offset and hit map stay together. Existing
offset corrections now compare numeric record IDs directly, including
integral JSON floats. A missing optional image still leaves the item
reachable through its slot. The existing media targets and mod trust
boundaries remain in force.

The map is part of the detached layout already read during composition.
There is one bounded lookup per drawn layer. Images use the same
effective archive, record, dye target and adapter cache key. Both views
reuse the current pose until identity, content, layout, binding or visual
facts change. Inventory art disposal releases cached images and the
compositor. No idle polling, gameplay writes, retained actions or new
SAVE fields. The installed fixture changes images, coordinate, tint
and sheet geometry. A loose override clears the map and restores the
native rectangle.

## Focused evidence

Windows Godot 4.7.2 `ed1daf0bf`, working tree based on `80b8568`,
isolated storage, zero seed, controlled clock and 60 FPS cap.
Rendered checks use `review_dungeon_treasure.ps1 -Mode rendered`
with the listed focus and the record 218 item fixture. Headless
samples use `review_loot_assignment.ps1 -Headless`. Roots below are
relative to `main_project/tests/.runs/` and contain input identities.

| Check | Result | Run |
| --- | --- | --- |
| Rendered `katana` before image changes | 61 baseline | `dungeon-treasure-rendered-fe7dde3fdec344c8bc92e3b3a59c3b5f` |
| Headless `-Clothing` | 1,078 passed | `loot-assignment-5f259086798c4071828e936173bf9405` |
| Rendered `katana-installed` | 67 passed | `dungeon-treasure-rendered-a0ae733d14e24627a2b0f470e343a42c` |
| Rendered `katana` | 62 passed | `dungeon-treasure-rendered-95fd624207824cb192ccd585ccc975ee` |
| Rendered `katana-mod` | 64 passed | `dungeon-treasure-rendered-75183f44f8c0495b9096fee74ce73842` |
| Headless `-Weapons` | 303 passed | `loot-assignment-7056e088b6e14372926f9a718bc0e7d8` |
| `profile_launch.ps1 -Mode headless -Stage stock` | 11 passed | `launch-audit-headless-7c9bc4df388b41d49156f8ba2e4eeaa9` |

The 1,585 post-change assertions include the normal Grab, Remove
and equip paths. The Day gown (237:39) pixel at (54,14) lands at
(79,59) on the pose. Its previous silver tint (122,122,137) became
the source gray (67,67,67). The Tower Shield owns the shared pixel
at (60,119) over the Katana. The stock sheet now measures 110 × 184.
The installed package uses 233:6 and 247:33 on the doll independently
of 5 and 35 in the list. Its shield moves from (271,66) to (271,70)
and retains the expected hit at (89,83). It also restores metal trim
and width 112. The loose override restores 233:10, 247:36, source
trim and width 110. Its `equipped-inventory.png` and `equipped-sheet.png`
each matched the corresponding stock capture byte for byte.

Headless samples include male and female sources, Unchanged, Daedric,
ordinary Light Brown, alias handling, malformed and unrelated entries,
both cache orders and Katana hand selection in archives 233 and 234.
The rendered comparison used the pinned source measurements and
classic pixels. No live DFU screenshot was available. This does not
qualify every outfit visually. No input, cue or dismissal timing changed.

## Cost and retention

For the same three-layer pose, the last build took 17.222 ms before
and 14.603 ms after. The corresponding 32 warm reads took 3.561 and
3.747 ms. Installed and loose builds took 13.092 and 14.387 ms,
with 3.695 and 3.464 ms for their warm reads. None rebuilt the pose
during those reads. The full stock composition retained 70 domains,
88 resources and 40,062 records. Compared with the preceding
[equipment icon audit](PH-EQUIPMENT-ICONS-2026-12-20.md#cost-and-retention),
equipment validation took 3.178 then 3.064 ms, copy 24.734 then
25.108 ms, release 10.871 then 11.061 ms and folder selection
11.736 then 11.703 s. These single observations cannot establish a
trend or predict costs for a heavily modded layout.

All seven roots retained verified input archives, reports and applicable
captures. No project or cache copies remain in them. The headless sample
inputs and relevant rendered code, fixtures and data still matched their
recorded identities. Comprehensive qualification and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
Existing acceptance decisions are unchanged.
