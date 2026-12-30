**2026-12-05 PH-15 A1:** Ordinary [armor outfits](ARMOR_PRESENTATION_OUTFITS_CONTRACT.md)
exercise existing category geometry, body archives, full-suit layering, exact
source palettes and independent transparency/erase hits. No armor/shield
right-record increment, invented helm/shield art or new bitmap replacement
protocol is introduced. Settled equipped visual edits invalidate the existing
visual-signature cache while preserving mechanics and equipment.

**2026-12-05 PH-15 C2:** PH-15 C2 shares existing classic dye ramps with first-person override presentation and preserves the doll record/mask/hand mappings. See [weapon material presentation](WEAPON_MATERIAL_PRESENTATION_CONTRACT.md).

# Stock inventory paper doll — native presentation v1

The [equipped image comparison](evidence/PH-EQUIPPED-IMAGES-2026-12-20.md)
covers shared inventory and Character Sheet art, clothing trim, guarded
image selection, native sizing and mod precedence.

**2026-11-28 IMP-018 Increment 3:** Increment 3 breaks publish whole-source binding removal through ITEM/CHAR coordination; the doll continues to render authoritative bindings and qualified protection only. Stock condition disclosure and once-only notices are read-only UI observers. No layering, hit precedence, slot artwork or accepted presentation layout was redesigned. See [condition lifecycle](ITEM_CONDITION_CONTRACT.md).

**2026-11-28 hand layer extension:** Optional `hand_order` lists up to two unique
declared hand slots. Stock uses `[right-hand,left-hand]`, so off-hand pixels and
hits win overlaps. Only occupied hand layers exchange their existing draw
positions; other layers retain source ordering. Legacy 14-field records without
the optional field keep their original ordering. See
[hand/scroll evidence](evidence/IMP-018-INVENTORY-HANDS-2026-11-28.md).

This IMP-018 presentation extension consumes committed ITEM equipment and CHAR
identity. It does not equip items, derive protection, grant powers or establish
fresh-start/SAVE readiness. See [execution evidence](evidence/IMP-018-PAPERDOLL-POLISH-2026-11-28.md).

## Ownership and definitions

`CHAR.appearance_projection(session, actor)` returns live scope/content,
actor, birth race, gender, selected portrait identity and any active form art. Unknown/retired scopes
reject through the existing vital projection check. AV resolves appearance files
from published `char.career:policy#stock` and the selected portrait's explicit
classic record from `char.identity:policy#stock`. Unknown identities never default
to another race, gender or face.

`item.equipment:profiles#paperdoll-<layout>` is an optional presentation record in
the ordinary DATA/MOD domain. `content/items/paperdoll.json` provides the stock
record. The schema retains `item-equipment-v1`, kind `paperdoll`, provenance and:

| Field | Meaning |
| --- | --- |
| `layout` | Existing stable equipment layout identity |
| `origin` | Classic source-coordinate origin, stock `[200,8]` |
| `size` | Native canvas dimensions, stock `[110,184]`, bounded to 65,536 pixels |
| `background_crop` | Native background crop `[x,y,width,height]`, stock `[8,7,110,184]` |
| `geographic_backgrounds` | Optional boolean. Stock enables it under [UI-013-D03](../design/GAMEPLAY_DECISIONS.md#ui-013-interview-decisions). False or absent retains race selection. |
| `backgrounds` | Required when enabled. SCBG image ordinals 0–8 for `town`, `dungeon`, `graveyard` and 62 `regions` entries indexed by classic political ordinal. Patch the complete field. |
| `waist` | Source body split in native pixels, stock 40 |
| `morphologies` | Explicit race-to-construction-body morphology mapping |
| `cloaks` | Ordered outermost-first interior selection slots |
| `upper_cover`, `lower_cover` | Bound slots suppressing baked clothes on each body half |
| `focus_regions` | Per-slot keyboard/controller focus rectangles in native canvas pixels |
| `offset_corrections` | Archive/record sets with exact expected and replacement native positions |
| `equipped_records` | Optional construction profile map for equipped images and dye targets |

Schema checks numeric bounds, complete fields, distinct slot lists, focus
containment and correction structure. Reference checks resolve layout/slots and
race identities. Add/replace/patch precedence and contributor provenance remain
the existing DATA contract. Presentation configuration cannot create equipment
slots or bypass admission. Missing optional art/mappings use the neutral fallback
and existing stable slot controls; incompatible art does not erase possessions.

**December 30, 2026.** Active form art wins, including vampire 08 and transformed
wolf or boar. Dormant infection leaves ordinary selection in effect. CHAR
still preflights base and potential form art independently. At composition,
WORLD supplies the current published political cell, area and location type
within a known footprint. Missing geography, an invalid ordinal or disabled
selection uses the mapped race background. Otherwise the first match wins
among town (types 0, 1, 2, 3, 5, 6, 8, including contained buildings), dungeon,
graveyard (type 12 in bounds) and region. An anchor or nearby site alone
does not confer footprint membership. No movement polling, exploration grant,
per-character setting or SAVE field. The [comparison](evidence/M3-PLAYTEST-01-L-2026-12-30.md)
records the pinned DFU source, geographic default difference and limits.

To restore racial art for ordinary forms, put this in a package with
`data.item-equipment-v1` or a loose JSON override and relaunch.

```json
{"domain":"item.equipment","path":"profiles","operation":"patch",
 "entries":[{"id":"paperdoll-stock","value":{"geographic_backgrounds":false}}]}
```

To change only the dungeon scene without affecting Argonian race art,
assign a different SCBG index to `backgrounds.dungeon` in the complete map.
Replacing `inventory.doll.scbg07i0.img.0` instead changes **all** uses of
that file. Use a native 125×198 PNG and an explicit media export and target.
A missing export or structurally invalid crop blocks publication. The
selected PNG must still match native dimensions at use, and the compositor
checks that the crop fits. Failure of optional art preserves the slot
fallback. Required form preflight remains independent.

## Composition and source art

`AV.paperdoll_compositor` paints a native RGBA surface and parallel item-index hit
map. It uses the encoded source offsets minus the configured origin:

1. Interior of the first occupied slot in `cloaks` (stock outer `cloak-second`,
   then inner `cloak-first`). ITEM's [automatic placement](ITEM_EQUIPMENT_CONTRACT.md#requester-and-request-contract)
   independently chooses which slot is occupied.
2. Body, clothed source halves only where uncovered, then the selected head.
3. Equipped body images sorted by resolved item-template `drawOrderOrEffect`;
   equal orders use stable slot-name ordering. Each committed item is drawn once,
   regardless of reservation count. Accessories retain their separate controls.

The clothed uncovered baseline follows DFU's non-nude composition approach; it
does not add a player preference or change equipment eligibility. Item source
archives follow the actor's morphology where the published construction mapping
supports it; otherwise the item's explicit source appearance remains available.
This is presentation adaptation, not a new race/gender fit restriction.

One-handed weapons use their right-hand record when committed to a right-hand
anchor. Cloak interiors use the template's base record; exterior appearance
references now start at base+1 in the four corrected bundled cloak profiles.
Those packaged corrections do not rewrite later mod overrides. Palette dye swaps
reuse the existing inventory art path. Index zero is transparent; index 0xff
erases underlying character pixels and hit ownership, revealing the background.
Ordinary transparency leaves lower layers intact; partial alpha blends with them.

The layout's `equipped_records` applies after wearer, hand and cloak
selection. It uses the [same guarded format](WEAPON_MATERIAL_PRESENTATION_CONTRACT.md#inventory-images)
as inventory icons. Only an exact construction profile, archive and
expected record match selects an override. The record then selects the
image, mask and offset. Existing position corrections compare the effective
record and encoded source coordinates. The item and the inventory list keep
their own source records. The default map is empty. A full replacement
without this field is valid. Each patch replaces the complete field.

Clothing uses the 96–111 palette range, including cloak interiors.
For a supported dye outside 0–9 the clothing ramp is unchanged. The
`metal` target explicitly opts into the 112–127 ramp on a matching image.
Active dye target, adapter, archive and effective record identify a cached
image. The same texture can serve both views when those inputs agree.
See the [package and loose examples](../../main_project/content/items/LOOT_PROVENANCE.md#equipped-images).

Body/head/background targets use `inventory.doll.<lowercase filename>.<record>`
through the existing replacement-aware media registry. The bounded classic
BODY/FACE/SCBG families remain external, read-only and accessed through DATA.
Replacements currently require the original native image dimensions and retain
the encoded source offset. Arbitrary-resolution/custom-rectangle replacement and
a new general item-bitmap replacement protocol are not delivered by this pass.
Item template/archive/style/dye mappings and the paper-doll layout remain DATA
replaceable; trusted alternative inventory view factories remain supported.

Only the bounded equipped set is inspected to form the cache signature. Scope,
content, identity, location classification, layout, equipment revision and equipped visual signatures
invalidate composition; unchanged focus/mode/refresh reuses it. The cache owns
only presentation resources. CORE retirement releases the composition and hit
map. Provider disposal releases decoded media. It never copies
the whole content catalog or reconstructs equipment to answer a pixel query.

## Interaction and limits

`inventory_paperdoll.gd` samples the same native-coordinate hit map as the visible
texture. Godot transforms scaled mouse coordinates back into that space. A hit
maps to stable whole-item identity and the committed anchor, then uses the stock
Info/Equip/Remove handler and its current scope/revision checks. Window generation
guards reject obsolete callbacks. Keyboard/controller slot targets remain real
Buttons; their mouse filters let pointer input reach the pixel hit surface.
Covered/custom/multi-slot items remain reachable through stable slot and carried
controls even when no visible hit pixels remain. Clicks use the IMP-015 sound.

The classic body surface fits the reserved 110×184 region, with no mannequin or
textual slot list over a qualified actor. Optional-source failure retains the
labeled fallback. Increment 2 adds optional validated `protection_labels` positions
and reads actual qualified CHAR physical protection. Pending/unqualified results
omit labels; labels ignore mouse input and cannot mutate owners. See the
[protection contract](ITEM_PROTECTION_POWERS_CONTRACT.md). MAGIC transformations/overrides, fresh-character
starting grants, equipment persistence, physical-device acceptance and full M2
integration remain with their named owners/checkpoints.
