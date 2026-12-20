# Katana inventory image · 2026-12-20

The subsequent [equipment icon comparison](PH-EQUIPMENT-ICONS-2026-12-20.md)
updates the fit inside each cell, expands image overrides and adds two
items to the controlled Katana fixture. The measurements below describe
the earlier orientation change.

The [weapon display contract](../WEAPON_MATERIAL_PRESENTATION_CONTRACT.md#inventory-images)
now covers the user's requested DFU orientation and mod overrides.
See [archive measurements and a copyable patch](../../../main_project/content/items/LOOT_PROVENANCE.md#katana-inventory-image).

## Source and presentation

In pinned DFU 1.1.1 (MIT), both inventory lists use
`Game/UserInterface/ItemListScroller.cs` lines 354–357 and 429–443.
`Game/Items/ItemHelper.cs` lines 385–396 and 410–435 select the right-hand
image for Katana in inventory. `Game/Utility/PaperDollRenderer.cs` lines
421–433 request the separate equipped path. The stock mapping selects
record 10 only for profile 121 in archives 233 and 234 at base record 9.
This guard preserves edited coordinates. A mod reusing exactly those
coordinates can replace or clear the mapping. Validation checks weapon
references and bounded coordinates. An unavailable image still uses
the existing inventory text fallback.

AV makes one detached display query on the first weapon thumbnail per
DATA ticket. Rebuilds check the ticket and look up the profile. Only
matching sources need the bounded archive comparison. The existing
texture cache shares identical effective images. The compositor supplies
its own hand or interior image. No idle work, item mutation, new receipt,
random draw or SAVE field. Provider disposal releases both caches.

## Focused evidence

Windows Godot 4.7.2 `ed1daf0bf`, working tree based on `80b8568`, original
classic files, isolated storage, controlled clock, 32 zero seed bytes,
60 FPS ceiling. Run names below are relative to `main_project/tests/.runs/`.
The launchers record input identities. The UI fixture forces one Katana
through the normal loot pool at Privateer's Hold record 218. Only the
icon policy is stock in the default comparison.

| Check | Result | Run |
| --- | --- | --- |
| Rendered baseline before AV change, empty map | 24 passed | `dungeon-treasure-rendered-2335a205bb5e4b90bc78607c236d741d` |
| Headless weapon samples, initial numeric mismatch | Failed, superseded | `loot-assignment-7e1876e9bd4a48a6ab21fc7d0e0055f5` |
| `review_loot_assignment.ps1 -Headless -Weapons` | 280 passed | `loot-assignment-a3313ccb63554120a866d6bc4ba32b73` |
| `review_dungeon_treasure.ps1 -Mode rendered -Focus katana` | 23 passed | `dungeon-treasure-rendered-62bf3283bcfd46ea9152de074e2921b5` |
| Same launcher, headless `katana-installed` | 23 passed | `dungeon-treasure-headless-d8c8cbf65a3648c1affc20fe2c946fd4` |
| Same launcher, rendered `katana-mod` | 24 passed | `dungeon-treasure-rendered-1ccbba0a50594af99ddd8e27faad0262` |
| `profile_launch.ps1 -Mode headless -Stage stock` | 11 passed | `launch-audit-headless-dea443c3c9bd425bb70b2ba9e57060af` |

The initial archive membership check missed integral JSON floats.
Explicit integer comparison passed independent RGBA, mask and offset
checks for iron and elven Katanas, both hand placements, cache insertion
orders, a different profile, custom archive and custom source record.
The fixture also covers malformed mappings and old replacements lacking
the optional field. The later installed-only selector added no production
change. Its shared fit assertion caps enlargement at 1, which leaves
both earlier 37 × 30 and 93 × 7 expectations unchanged.

The Katana now slopes down to the right and fits both 25 × 19 cells.
The 37 × 30 image stays centered on pickup. Stock Remove, focus,
Equip and close worked. An installed mod selected record 5 (56 × 17).
A loose empty map took precedence and reproduced both original horizontal
captures byte for byte. All three rendered equipped PNGs have identical
SHA-256. The comparison used DFU source and classic pixels, without a
live DFU screenshot. No input, text, sound or timing handlers changed.

The three rendered runs measured 11.401 ms before, 9.791 ms with the
stock correction and 8.502 ms with the loose override for 1,000 warm
lookups each, with zero cache growth. First Katana image calls in the
weapon samples took 932 and 816 µs. The stock inventory remains
70 domains, 88 resources and 40,062 records. Compared with the prior
weapon stock run `launch-audit-headless-d8286f3f96854dbf89ed6bb80d3dbda4`,
equipment validation measured 3.030 then 2.948 ms and folder selection
12.088 then 11.269 s. These single observations do not establish a speedup.

All new links resolve, nine provenance JSON examples parse and
`git diff --check` passed. Five historical IMP-018 handoff links were
already missing in HEAD and remain outside this change.

Six successful runs retained compact reports, verified input archives and
applicable captures. The failed diagnostic retains 50,344 bytes of logs,
settings and evidence with no cache or copied build. Comprehensive
qualification and Windows debug/release exports remain deferred, awaiting
explicit user instruction and authorization. No parent status change.
