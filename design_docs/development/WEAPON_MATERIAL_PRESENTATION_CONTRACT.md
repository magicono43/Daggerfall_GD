# PH-15 C2 weapon material presentation

**A1 focused mod-review repairs, 2026-12-05:** Names now follow ITEM's resolved
base-definition identity rather than assuming the construction-profile ID is the
base-template ID. Required labels must decode to visible literal text; a bare
authored record terminator rejects while normal terminated literals remain valid.
Armor may omit unused naming dependencies when all profiles are hidden. See the
[focused review](evidence/PH-15-A1-MOD-SUPPORT-REVIEW-2026-12-05.md).

**PH-15 A1 armor extension, 2026-12-05:** The same stable `weapon-display`
service now supplies armor category labels, shared material labels, explicit
helm/shield disclosure and a typed armor long-name format. The cache includes
category and `%mat %arm` uses that long name. See the [armor contract](ARMOR_PRESENTATION_OUTFITS_CONTRACT.md)
and [focused execution ledger](evidence/PH-15-A1-2026-12-05.md). C2 weapon behavior,
one-pass literal handling and prior acceptance remain intact; historical
nonweapon-scope statements below describe C2's original boundary.

**Mod-support review and repairs, 2026-12-05:** The authorized review repaired
missing/wrong-kind display service validation, literal/format consistency in Info,
editable text record-end handling, reachable classic fallback/enchanted material
validation, raw CSV import metadata and hover font coverage. See the
[review and focused evidence](evidence/PH-15-C2-MOD-SUPPORT-REVIEW-2026-12-05.md).
Existing C2/parent acceptance remains unchanged.

Authority: the issued [bounded assignment](handoffs/PH-15-C2-WEAPON-MATERIALS-PROMPT.md),
ITEM-003/019, AV-007 and current DATA/ITEM/COMBAT ownership. This contributes to
PH-15/22; it accepts no parent or milestone. Focused execution evidence belongs in
[the C2 ledger](evidence/PH-15-C2-2026-12-05.md).

## Inventory images

The optional `inventory_records` field on `item.equipment:profiles#weapon-display`
maps up to 256 weapon, ammo, armor or clothing construction profiles to
source `archives`, an `expected` record and a replacement `record`.
An optional `dye_target` selects `metal` or `clothing`. Only the matching
profile, archive and base record use that selection. Omission on replacement
or an empty map restores the item images. Installed and loose patches replace
the whole field. See [source measurements and mod example](../../main_project/content/items/LOOT_PROVENANCE.md#katana-inventory-image).

AV reads the map once per active DATA ticket on demand. Both lists use
the selected record. The paper doll resolves its own hand and interior
records. The shared decoder keys images by effective archive, record, dye target
and dye adapter. Disposal releases the map and textures. ITEM appearance,
mechanics, naming and SAVE fields stay unchanged. See the
[Katana checks](evidence/PH-KATANA-ICON-2026-12-20.md) and the later
[equipment icon comparison](evidence/PH-EQUIPMENT-ICONS-2026-12-20.md).

## Definitions and disclosure

`item.equipment:profiles#weapon-display` has kind `weapon-display`, existing
`item-equipment-v1` schema, provenance, `profiles`, `materials` and `format`.
Each map is bounded to 256 entries. Profiles select `ordinary-material` or
`hidden-material` explicitly. An unlisted weapon retains its generic template
name. This is a narrow ordinary material rule, not an identification service.
It never reads or reveals magical names, effects, curses or secret payloads and
does not modify character knowledge or identify other template copies.

`materials` maps stable construction material IDs to `{collection,key}` text
references. `format` uses exactly `material:string:plain` and
`weapon:string:plain`; material labels use no placeholders. Base text must be
usable, nonoptional and literal, with no structured controls. Every disclosed
profile's compatible material must have a name. Missing material/template/text,
wrong signatures and unusable base text reject candidate publication atomically.
When weapon construction templates are present, the stable `weapon-display`
service record is required with its correct kind. Equipment-only compositions
without weapon construction keep their valid reduced-layout contract.
Translations use existing selected-locale → declared-base fallback. Typed inserted
values remain literal and cannot execute additional macros. Text catalogs retain
their existing explicit locale add/replace contract; equipment maps retain
add/replace/patch. Captured loose contributions take final precedence.
A single editable `text-author-v1` record may carry its normal terminal
`record_end`; other unsupported controls retain rejection/base-fallback behavior.
The raw bundled `weapon_materials.csv.import` uses `keep`, like other text catalogs.

`inventory_names.gd` returns detached base, long name, material label and disclosure
facts. All stock labels/tooltips use the long name; `%mat` and `%wep` use the
separate material/base facts, while `%it` uses the long name. No raw material ID
capitalization is needed for weapon mod names. Nonweapon display retains its
existing scope. The inventory cache keys profile/kind/material within a
session/content-ticket/locale/generation epoch; retirement and disposal release
it. Queries use DATA point lookups, with no full-catalog projection or startup
preparation. A content generation change also changes the effective disclosure
policy; it cannot reuse the earlier epoch.

The legacy combined `%mat %wep` name slot also uses the authored long-name format.
Expansion scans only the authored template once; inserted names are never expanded
as macros or changed by compact unit substitutions. Unknown authored macros still
omit their complete line. Classic hover text keeps its original bitmap font for
supported glyphs. Other glyphs use the text presentation owner's `small-ui` font
and literal projection, retaining missing-glyph diagnostics on that control.
The following ASCII-only hover restores the classic font. Info popups bind the
same presentation owner for configured locale/popup font selection. Font coverage
remains the declared locale/font capability, not a promise of every Unicode glyph
without a font. UI resources/diagnostics retire with the control; no knowledge or
SAVE state is added.

## Appearance and mechanics

ITEM's `presentation_source` adds detached `appearance` facts: current `dye`,
material `default_dye` and the stored validated `dye_adapter`. They are captured
with existing COMBAT art sources; they confer no gameplay or mutation authority.
Missing material definition fails explicitly. Ordinary default appearance uses
the existing authorable first-person material remap. A supported dye differing
from the current material default uses `classic-dye-v1`'s existing 16-index table.
The classic texture cache includes material and the effective remap, isolating
same-template material/dye combinations.

Shared `classic_dye.gd` extracts the existing inventory metal tables, following
DFU `ImageProcessing.GetDyeColorTable/GetMetalColorTable` (MIT;
`content/items/DFU_LICENSE.txt`). Only indices 112–127 change on weapon/armor art.
Steel uses its unchanged ramp; Silver and Elven remain distinct. DFU's supported
nonmetal dye codes retain unchanged metal pixels on weapons/armor. Unsupported
provider/codes fail; the validator's existing bounded code set is unchanged.
Inventory retains transparent index zero and the independent 255 paper-doll mask.
Clothing retains its own 96–111 ramp. No RGB multiply or classic remap is applied
to arbitrary sprite/model replacements. Existing anchors, right-hand doll record,
unmirrored stock hand policy, optional fallback and required recovery remain.

Default classic first-person source profiles now validate every compatible
construction material remap before publication. Custom materials require declared
construction/equipment/protection/combat mappings as before and an explicit name
where disclosed; no built-in material enum/switch controls their name or default
first-person remap. Arbitrary new dye providers are outside this contract.
Reachability includes declared terminal classic fallbacks of media profiles and
the explicit `-enchanted` source form using its base template's material inventory.
Exact registered template IDs take precedence over suffix interpretation. A
media-only source with no reachable classic profile does not require a classic
remap or receive classic recoloring.

## Ordinary PH and persistence

`pre-m3-melee-kit-v1` admits 1–16 entries. The stock roster retains stable C1
`dagger`, `mace`, `battle-axe`, `claymore` steel entries and adds `dagger-<material>`
for the other nine classic materials: 13 possessions. This is an explicit review
roster, not loot distribution or M3 grant policy. Actual career restrictions,
ITEM collection admission and CHAR capacity remain binding.

Fresh initialization retains work only until the entry provider binds its view;
accepted construction/insertion deliveries are released as before. Current ITEM
identity, material/dye, condition, quantity, custody and provenance survive for
their gameplay lifetime. Native SAVE restores those facts and selected equipment;
it never executes kit grants. The changed scenario declaration/provenance changes
its native identity: older PH scenario saves may reject compatibility, with no
migration or material reinterpretation. No native schema or journal is added.
Existing supported settled capture boundaries remain; unfinished attacks/deliveries
still block capture. AV caches retire with content/session and are not saved.

Broad regressions, project/mod/platform sweeps, Windows debug/release exports and
comprehensive checkpoints remain deferred, awaiting explicit user instruction
and scope authorization. Physical-device/human appearance acceptance remains open.
