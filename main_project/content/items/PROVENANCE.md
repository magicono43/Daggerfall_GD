# Item baseline provenance — v1

## Portable supplies, 2026-12-21

[Portable lights](portable_lights.json) and the **Portable lights** choice in
[Explore](../scenarios/ph_geometry.json) use the five matching entries in
[the published templates](dfu-item-templates.json). Compared against pinned
DFU 1.1.1 `Assets/Resources/ItemTemplates.txt`, `ItemEnums.cs` and
`DaggerfallUnityItem.cs`. The data and six short stock messages in
[portable-lights](../text/portable_lights.csv) follow that distribution's
[MIT notice](DFU_LICENSE.txt). The messages come from `Internal_Strings.csv`
rows 832–837. The external player's TEXTURE archives, PICK00I0.IMG, fonts
and click sound remain read-only. No art is bundled by this change.

| Template | Name | kg per unit | Base price | Initial fuel or oil | Range | World archive / record |
| --- | --- | ---: | ---: | ---: | ---: | --- |
| 247 | Torch | 0.5 | 10 | 50 | 14 | 210 / 6 |
| 248 | Lantern | 1 | 40 | 100 | 16 | 200 / 10 |
| 252 | Oil | 0.25 | 5 | 25 | — | 205 / 3 |
| 253 | Candle | 0.1 | 1 | 16 | 8 | 210 / 3 |
| 269 | [Holy Candle](religious.json) | 0.25 | 5 | 20 | 10 | 210 / 4 |

No numeric correction was necessary. Copy `hitPoints` once into the profile's
fuel capacity or bottle volume and `capacityOrTarget` into OmniLight range
in project world units. Neutral style 0 uses the base record, including the
two-variant ordinary candle. ITEM still calculates physical condition, price
and exact nanokilograms through the selected formulas. A surviving bottle
keeps its complete unit weight and value regardless of liquid level. This
also applies to retained empty mod bottles. No separate liquid or tare mass
is defined in these inputs. Consumption removes exactly one unit of load.

The authored PH review kit and two separate lanterns are opt-in. DFU's
optional starter supply quantities and gold grant would change existing
outfits. The project retains those outfits and their default selection.
Individual lights and stackable full oil follow the DFU distinction.
[ITEM-018](../../../design_docs/design/systems/ITEM/ITEM-018.md) governs
separate per-unit progress, 1:1 partial pours, deliberate target choice
and exhaustion. The profiles use the existing Holy Candle's warm
`ffdc98`, 1.25 energy, warning below three and 20,000 active milliseconds.
These are replaceable inputs. See the
[implementation, sources and mod review](../../../design_docs/development/evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md).

## Special possessions, 2026-12-20

The [source and eligibility table](LOOT_PROVENANCE.md#special-loot-and-use--2026-12-20)
ties the explicit pools to the [ingredient, dose and paper records](../../../design_docs/development/evidence/PH-SPECIAL-ALCHEMY.md)
and [books and maps](../../../design_docs/development/evidence/PH-SPECIAL-READING-2026-12-20.md).
Religious profiles follow the pinned DFU ItemTemplates and enum in the same
MIT distribution. Number 266 is absent from the selection. ITEM tracks the
Holy Candle's remaining fuel separately from physical and magic condition.
All classic images and text remain in the player's external data.

## Regular magic and accessories, 2026-12-20

The [source inventory and differences](../../../design_docs/development/evidence/PH-REGULAR-MAGIC-2026-12-20.md)
record the external MAGIC.DEF versus pinned DFU comparison, exact SPELLS.STD
bindings and prices of the 36 regular outcomes. The other 23 are artifact
sources outside this pool. `magic_loot.json` publishes explicit selectors,
base weights, spell IDs and costs. `accessories.json` adds the eight gems
and eight jewelry bases from the published template inputs.
`accessory_equipment.json` supplies fifteen wearable mappings. The wand
has no equipment slot. These project-authored profiles follow the pinned
DFU 1.1.1 ItemBuilder and ItemEquipTable under the existing
[MIT notice](DFU_LICENSE.txt). External classic data remains read-only.

## Weapon material display — PH-15 C2, 2026-12-05

`weapon_display.json` and `content/text/weapon_materials.csv` adapt only the ten
English material labels and the material/weapon long-name format from pinned DFU
1.1.1 `TextProvider.GetWeaponMaterialName`, `ItemHelper.ResolveItemLongName` and
`Internal_Strings.csv`. Existing DFU MIT attribution is retained in
`DFU_LICENSE.txt`; no classic pixels are bundled. The project uses typed text
placeholders and explicit per-profile material disclosure, without importing
DFU's global identified flag. The shared classic dye table is extracted from the
existing inventory implementation and rechecked against `GetMetalColorTable`;
`tests/weapon_material_observation.json` records the independent pinned source
hash and all ten ramps. First-person cosmetic override propagation is an
intentional project extension, independent of material mechanics. See the
[contract](../../../design_docs/development/WEAPON_MATERIAL_PRESENTATION_CONTRACT.md)
and [execution ledger](../../../design_docs/development/evidence/PH-15-C2-2026-12-05.md).

## Compact condition disclosure — 2026-11-28

Optional condition-display bands in `inventory_info.json` follow pinned MIT DFU
DaggerfallUnityItemMCP; compact weight is the disclosed unit weight times quantity.
These are replaceable presentation values, with no mechanical condition change.
Exact source hashes and intentional limits are in
[hover evidence](../../../design_docs/development/evidence/IMP-018-INVENTORY-HOVER-2026-11-28.md).

## Hand layer presentation — 2026-11-28

Stock paper-doll hand ordering follows the user's explicit off-hand-over-main-hand
presentation clarification. Optional replaceable `hand_order` preserves legacy
records' source ordering when absent. Stock equipment main-hand-first mappings
are unchanged; normal review no longer applies the deliberate reversed dagger
test override. See [hand/scroll evidence](../../../design_docs/development/evidence/IMP-018-INVENTORY-HANDS-2026-11-28.md).

## Inventory action text — 2026-11-28

`inventory_info.json` provides replaceable external TEXT.RSC selectors derived
from pinned MIT DFU ItemHelper.GetItemInfo. Only disclosed physical macros expand;
unsupported gameplay lines are omitted. Original text remains external/read-only.
Exact source hashes, intentional differences and verification are in
[action evidence](../../../design_docs/development/evidence/IMP-018-INVENTORY-ACTIONS-2026-11-28.md).

## Inventory refinements — 2026-11-28

Equipment sound selectors and exceptions derive from pinned DFU GetEquipSound/SoundClips (MIT; existing full notice retained). Original audio stays external. Eleven armor mappings explicitly bind nonmaterial leather/chain categories through materials.none, preserving category/career restrictions. View options remain replaceable DATA. Exact provenance and verification: [refinement evidence](../../../design_docs/development/evidence/IMP-018-INVENTORY-REFINEMENTS-2026-11-28.md).

## Construction semantic baseline — IMP-017 increment 1, 2026-11-27

`construction.json` (SHA-256
`d07059f6a3f1db954add95cf6157fb4f9f6e43863128865fa38d9f4d7fa19e37`)
adds separate, validated semantics for 106 equipment/arrow templates. The accepted
288-template reader baseline, mappings, receipts and structural-only lookup gates
remain unchanged. ITEM owns construction through its separately scoped interface.

Property coefficients/rounding and armor styles follow ITEM-003-A01; selectors
follow RULE-026-A01. Dye codes, clothing palette and explicit body/resource mappings
are derived from this same DFU snapshot's ItemBuilder, ItemHelper and
DaggerfallUnityEnums under PROJECT-DATA-D01 and the existing MIT notice below.
ItemBuilder.cs SHA-256 is
`3da8f4278b2b278f2c285546300833b2278a7533f1abbdddf31a23e9e7ba4712`;
DaggerfallUnityEnums.cs is
`f93a8e85ec4455175f7c772cb9322e5e0451d5775d7619ceabb6e5ea08edfa9d`.

Intentional differences: explicit neutral arrows retain requested quantity and
ordinary full template condition (1), rather than DFU's hidden 1–20 draw/zero
condition. Declared random arrow bounds remain 1–20 and replaceable. Invalid
body/style/material/provider combinations fail rather than default/clamp. Weapon
gender is explicit, never a global player lookup. Chain is one native category
with approved chain properties; raw Chain2 saved-value conversion is not guessed.
Source archives/records are checked with read-only readers; classic pixels are not
redistributed here. New materials remain pending combat/equipment/SAVE consumers.
See [the construction contract](../../../design_docs/development/ITEM_CONSTRUCTION_CONTRACT.md).

## Accepted structural reader baseline

The user authorized DFU packaged-template review and adoption on 2026-11-21,
and clarified that consistency with Daggerfall is the goal, rather than exact
parity with original files. This baseline is explicitly **DFU packaged data**.
No available FALL.EXE was examined and no original-executable equivalence is claimed.

Source: read-only local `reference_material/daggerfall-unity-1.1.1-cve-2025/`,
DFU 1.1.1 Release snapshot, exact upstream commit unavailable. Repository root
`LICENSE` is MIT, copyright 2009–2023 Daggerfall Workshop. Its complete notice is
preserved as `DFU_LICENSE.txt` (SHA-256
`6e5e22fa760938ab398743150787896bd20fcf4936aad0122704700bad1e669a`).
No new dependency or executable code from DFU is activated.

| Delivered input | Source / transformation | SHA-256 |
| --- | --- | --- |
| `dfu-item-templates.json` | Exact bytes of `Assets/Resources/ItemTemplates.txt`; 288 explicit indexes | `33f4d2703447f4eb8eeabc7b103d8d946115cffaf6490be78578f97db35693a9` |
| `dfu-item-mappings.json` | Numeric values from `Assets/Scripts/Game/Items/ItemEnums.cs`, following `ItemHelper.GetEnumArray` and ascending `Enum.GetValues` order; aliases retained | `4f6f11b4fe011e2477dc951fe53935bd7db09cf791ed0df8f8a589f75e492725` |

The source enum SHA-256 is
`312b1c1d9f34e5e3dc9c6666597fc57360c1eaf93ad29ece1b9b878453daefd8`;
`ItemHelper.cs` is
`5045637f39e15027e0bbc35e8e47bb60e0f32bce55c76f89e82d0c102a36275d`.
The evidence table has 297 group/index pairs. Groups 4 and 5 are intentionally
excluded: their subtype enums are contextual magic/artifact references rather
than direct item-template indexes. Deeds group 24's implicit enum values 0/1/2
alias gem templates; those three pairs remain in this evidence table but **are
not published as deed mappings**. Other 294 pairs are explicit source mappings,
not approval of item creation, book contents, clothing/equip or distribution rules.

`ItemHelper.LoadItemTemplates` identifies the packaged data as exported from
FALL.EXE. It also merges runtime mods; no such merged/runtime output is shipped.
`isNotRepairable` and `hasNoEncumbrance` are DFU extensions. The adapter moves
present extension values into `dfu_extensions`, invents no absent defaults and
does not execute their semantics.

The selected external `MAGIC.DEF` and `SPELLS.STD` are read in place, never shipped
or copied into fixtures. DFU's packaged `MagicItemTemplates.txt` was inspected
as comparison evidence (59 records, SHA-256
`7f1c527af0c2e953aeb1a8a67a115cfc4f7f24753144ad5e1307b24d34a155d4`);
it is not used as a fallback. Every selected magic-item base group/index resolves
against this packaged item baseline. All selected cast-enchantment spell
references resolve uniquely; the separate index-58 collision remains ambiguous.
No SpellRecords.json payload exists in this snapshot; the broker's merge call
does not establish a shipped patch set. No DFU spell correction is enabled.

The export include filter explicitly carries the JSON files and license in the
PCK. Reads use Godot FileAccess on `res://`, never an absolute filesystem reader.
The versioned reader contract is `scripts/data/ITEM_SPELL_INPUTS.md`.
## Equipment admission baseline (IMP-018 Increment 1)

`equipment.json` is project-authored native policy derived from approved
ITEM-010/011, UI-013 and COMBAT-002, with static mapping evidence from the pinned
DFU 1.1.1 tree. Source files remain read-only:

- `Assets/Scripts/Game/Items/ItemEquipTable.cs`, SHA-256
  `BE69135BED71BC7B90D4EE7B9C669E5D346072602C53DCA05E0092C581F92FE9`.
- `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`, SHA-256
  `1B805ED4588762B303C7A2A0F63B4ADD55E4FB4F7BEFE190CD05DA8AC8399746`.

The 105 mappings cover the already constructible 11 armor, 18 non-arrow weapon
and 76 clothing profiles. Native slot/layout IDs are project identities, not
classic enum positions. The baseline retains paired accessories/cloaks,
one-/two-handed weapon distinctions, left-hand shields and default two-handed
bows. An explicit mapping is required for added materials/categories/profiles.
Unconstructible jewellery/gems and baseline ammunition gain no implicit equip
permission. New curse content is not included.

Intentional differences follow the approved rules: validate the whole plan
before splitting/displacing; use the actual actor inventory; retain displaced
possessions; perform whole multi-slot cleanup once; and report shield's initial
opposite-hand selection only for a genuine transition. Real combat timing,
protection and powers remain their named owners/increments. No parity against
the original executable is claimed. DFU's MIT notice remains in `DFU_LICENSE.txt`.

Stock UI optionally reads the user's local `INVE00I0.IMG`, `ART_PAL.COL` and
`FONT0003.FNT` through DATA/AV interfaces. These classic files are not redistributed.
The frame/font targets have readable native fallbacks. The neutral equipment
mannequin is project-authored vector drawing, explicitly labeled as a fallback;
it is not a fabricated portrait of the captured actor. View presentation uses
declared DATA fields and AV replacement targets, independently of slot mechanics.

## Paper-doll cloak appearance correction — 2026-11-28

IMP-018's native compositor revealed that bundled `dfu-item-154`, `155`, `191`
and `192` used the cloak interior as the first exterior appearance. Pinned DFU
`ItemHelper.GetInventoryTextureRecord` adds one before applying the variant;
`GetCloakInteriorImage` retains the template base record. Corrected only the
bundled profiles' `visual.record`: casual 21→22 and formal 30→31, with per-profile
correction provenance. Template source records, stable identities, properties,
styles and later DATA/mod override precedence are unchanged. No external classic
or reference file was modified. This uses the existing DFU MIT provenance/license
and the standing PROJECT-DATA-D01 authorization. See the
[paper-doll evidence](../../../design_docs/development/evidence/IMP-018-PAPERDOLL-POLISH-2026-11-28.md).

## Protection baseline — 2026-11-28

`protection.json` explicitly transcribes the pinned DFU 1.1.1 physical armor,
shield and eligible footwear baseline under PROJECT-DATA-D01. The source methods,
coverage, signed values, material-independent shields, physical sum policy,
footwear's native-material-zero interpretation and native integer differences
are recorded in [the protection contract](../../../design_docs/development/ITEM_PROTECTION_POWERS_CONTRACT.md).
Every equipment mapping explicitly references a protection profile. This does
not introduce general magical stacking, damage reduction, condition scaling or
original-executable parity. Profiles and policy retain normal DATA/MOD replacement
and loose override precedence. DFU MIT attribution remains `DFU_LICENSE.txt`;
external classic and pinned reference files are unchanged.

## Condition profiles — IMP-018 Increment 3, 2026-11-28

`condition.json` is project-authored from approved ITEM-013-D01–D12 and
RULE-016-D04/D05. Ordinary physical retention, explicit enchanted/artifact
destruction, separate charge depletion, repairability, resource representation,
protected participants and disabled-by-default inert warning configuration are
explicit DATA/MOD profiles. No art, texture ordinal, arbitrary power name or
controlled test power establishes enchantment/artifact status or destruction.
Existing DFU-derived construction maxima and art retain their source/license
records above. No reference/classic input was changed. See
[condition contract](../../../design_docs/development/ITEM_CONDITION_CONTRACT.md).

## Ordinary armor outfits and disclosure — PH-15 A1, 2026-12-05

The twelve `ph_geometry.json` outfits are explicit project-authored fresh-entry
selections. Existing template identities 102–112, construction/property tables,
style inventories, body archives, equipment and protection mappings remain their
published definitions. Leather and chain are construction categories with no
native metal material; plate uses the existing shared ten metal definitions.
All twelve possessions start carried, not implicitly equipped; no loot probability,
career restriction, capacity, actor attribute or item weight is changed.

The existing `weapon-display` service adds armor category text and a typed armor
long-name format in `weapon_materials.csv`, reusing metal labels. Ordinary helms
and shields explicitly disclose their construction category/material for review.
This intentionally differs from classic default omission; the pinned DFU
`ItemHelper.ArmorShouldShowMaterial` documents an equivalent all-armor display
option. Disclosure does not identify magical properties, curses or artifacts.

Read-only source trace: `ItemBuilder.CreateArmor`, `ApplyArmorSettings`,
`ApplyArmorMaterial`, `SetVariant`, `GetBodyMorphology`; `ItemHelper` inventory
image/dye dispatch, `ResolveItemLongName` and `ArmorShouldShowMaterial`;
`DaggerfallUnityItem` armor/shield contribution and coverage; `ItemEnums` armor
encodings; `DaggerfallUnityEnums.DyeColors`; `ImageProcessing.ChangeDye`,
`GetDyeColorTable`, `GetMetalColorTable`. Helm variants and shield shapes remain
shared where the source supplies no distinct leather/chain art. `Chain2` is a
legacy chain-style alias, not a third category or accepted raw native material.

DFU's Chain/Unchanged/Silver dye aliases all dispatch code 18 to the silver ramp.
Actual A1 source-index checks compare this only at indices 112–127, retaining
all other bands, transparent 0 and separate erase mask 255. No speculative
identity-based recoloring change, source clamping, first-person armor system or
original-executable parity claim is added. Native supported visual edits preserve
mechanics and current state. DFU MIT obligations remain in `DFU_LICENSE.txt`;
classic bytes and reference files stay external/read-only. See the
[armor contract](../../../design_docs/development/ARMOR_PRESENTATION_OUTFITS_CONTRACT.md)
and its linked execution evidence for source hashes, focused results and limits.

### A1 mod-support review — 2026-12-05

The [focused review/repairs](../../../design_docs/development/evidence/PH-15-A1-MOD-SUPPORT-REVIEW-2026-12-05.md)
resolves names from the actual base-template identity, validates default dyes at
their consuming templates, permits unused hidden-armor naming dependencies to be
omitted, and rejects required labels with no visible literal text. No baseline
data value, source palette, geometry, dye code, property formula or native schema
changed. Independent profile/category/material/dye fixture identities and literal
French text are project-authored disposable test inputs, not new DFU data adoption.
Existing licenses and external/read-only source obligations remain unchanged.
