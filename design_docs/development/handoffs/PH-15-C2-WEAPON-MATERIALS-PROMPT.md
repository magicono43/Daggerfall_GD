# PH-15 C2 — playable weapon materials, names and appearance

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md` first. Follow the
repository's `implement-increment` workflow and timing/reporting instructions.

## Assignment and authorization

Implement the ten classic weapon materials through normal Explore Privateer's
Hold play: recognizable material names, correct default colors in inventory,
paper-doll and first-person views, and the already approved mechanical properties.
Preserve validation and mod support. Finish implementation and focused checks;
an investigation, debug-only selector or isolated screenshot is insufficient.

This is a bounded follow-up to PH-15 C1, touching PH-22 presentation and the
delivered ITEM/COMBAT boundaries. It does not reopen their whole implementations
or accept a PH row, parent Implementation or milestone. Preparing this prompt
started no implementation, tests or other chat. Issuing it authorizes the bounded
work below, not comprehensive verification or exports.

## Current delivery, prerequisites and concrete gaps

Preparation inspected clean HEAD `fc261d9368cb3ce97f84ddb07ea2127fba9f2519`
on 2026-12-05. Inspect current HEAD/working tree and preserve later user work.

- [IMP-017](../tasks/IMP-017.md) records completed/accepted construction,
  collections, material properties, persistence and mod-review repairs in their
  named scopes. All ten material definitions already exist; do not rebuild them.
- [IMP-018](../tasks/IMP-018.md) supplies equipment, inventory and paper-doll
  consumers. [IMP-019 acceptance](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md)
  supplies real player combat/presentation. Preserve their current interfaces.
- [P4 acceptance](../evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md) and
  [ordinary custody contract](../M2_CUSTODY_PERSISTENCE_CONTRACT.md) describe
  current native possession/custody support and its limits.
- [PH-15 C1 delivery](../evidence/PH-15-C1-2026-12-04.md) already gives fresh PH
  characters four **steel** weapons: dagger `dfu-item-113`, mace `dfu-item-124`,
  battle axe `dfu-item-127`, claymore `dfu-item-122`. It uses real ITEM construction,
  capacity, collections and equipment. Native load restores possessions, not kits.
- `content/items/construction.json` already defines all ten materials, compatible
  weapon templates, coefficients and material-default dyes. `content/combat/physical.json`
  already defines ranks and per-weapon material damage/accuracy maps.
- `content/combat/first_person.json` already has all ten 16-index material remaps.
  Preparation compared every entry with DFU `GetMetalColorTable`; all ten match.
  `av/first_person_visuals.gd` keys classic textures by file/record/frame/material.
  `av/inventory_art.gd` already recolors inventory icons; the doll uses those icons.
  Source availability is **not** runtime qualification of every material/view.
- Concrete source-observed gaps: `ui/inventory_view.gd::_name` caches only the
  template name by `record.profile`; `ui/inventory_info.gd` derives `%mat` by
  capitalizing the raw material ID. The ordinary PH kit exposes only steel.
  There is no newly delivered general identification service to assume here.

## Authority to read

Read the relevant sections, expanding only for an actual dependency:

- `design_docs/design/systems/ITEM/ITEM-003.md`: construction, approved property
  table/rounding, mechanical material versus appearance, supported overrides.
- `ITEM-001.md` and `ITEM-019.md` in the same directory: stable possessions and
  knowledge-aware disclosure. Material visibility is profile-defined; displaying
  a material does not identify enchantments/curses or all copies of a template.
- `design_docs/design/systems/RULE/RULE-026.md`: retained random material selection.
  This assignment does not change loot probabilities or generation level policy.
- Relevant approved COMBAT-002/003/004/010 and AV-007/008 decisions, current
  `GAMEPLAY_DECISIONS.md`, and applicable approved GAD-02/06/09/10/11 decisions in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- Contracts under `design_docs/development/`: `ITEM_CONSTRUCTION_CONTRACT.md`,
  `ITEM_EQUIPMENT_CONTRACT.md`, `ITEM_PAPERDOLL_CONTRACT.md`,
  `ITEM_PERSISTENCE_CONTRACT.md`, `PHYSICAL_NUMERIC_FOUNDATION.md`,
  `PHYSICAL_SETTLEMENT_CONTRACT.md`, `FIRST_PERSON_FEEDBACK_CONTRACT.md`,
  `COMBAT_IMPACT_STATE_CONTRACT.md` and `STATE_LIFETIME_POLICY.md`.
  Current lifetime/custody refinements supersede older receipt-history wording.
- [Hand presentation clarification](../evidence/PH-15-C1-HAND-PRESENTATION-2026-12-05.md):
  stock art stays unmirrored when switching hands; mods retain explicit mirroring.
- Preserve the recent startup optimizations documented in
  [catalog projection evidence](../evidence/CATALOG-PROJECTION-OPTIMIZATION-2026-12-05.md).
  A material/name query must not copy a complete catalog or repeat startup preparation.

## DFU source trace — evidence for implementation

Pinned read-only root:
`reference_material/daggerfall-unity-1.1.1-cve-2025/`.
The following is **static source inspection**, not a DFU runtime comparison or
original-executable parity claim. Recheck the relevant functions when implementing.
Source-derived code/tables use the existing DFU MIT attribution; external classic
art remains external and read-only. Check `LICENSE` and `content/items/DFU_LICENSE.txt`.

Paths below start at the pinned root's `Assets/Scripts/` unless otherwise stated.

| Concern | Exact source and observed behavior |
| --- | --- |
| Identity | `Game/Items/ItemEnums.cs::WeaponMaterialTypes`: None=-1, Iron..Daedric=0..9. `DaggerfallUnityEnums.cs::MetalTypes` instead starts None=0, Iron=1. These enums and dye codes are different spaces; do not cast between them blindly. Native project IDs remain stable strings. |
| Construction | `Game/Items/ItemBuilder.cs::CreateWeapon`, `ApplyWeaponMaterial`, `SetItemPropertiesByMaterial`, `CalculateWeightForMaterial`, plus tables near lines 45–51. Material sets native value, base property adjustments and default dye; a newly constructed weapon starts full. DFU's mutating helper is not suitable for repeated inspection/rebuild because it multiplies existing properties and refills condition. Retain the project's pure base-derived construction. |
| Inventory/doll | `Game/Items/ItemHelper.cs::GetItemImage` reads `item.dyeColor`, checks replacement images/masks, otherwise calls `ChangeDye` for ordinary weapons/armor. Right-hand one-handed doll art uses record+1; keep existing body/hand mappings and masks. Artifact handling is special, outside this assignment. |
| First-person | `Game/WeaponManager.cs::ApplyWeapon`, `SetWeapon` → `ItemHelper.ConvertItemMaterialToAPIMetalType` → `Game/FPSWeapon.cs::LoadWeaponAtlas`, `GetWeaponTextureAtlas`, `GetWeaponTexture2D`. Atlas/cache identity includes file and metal; indexed source frames receive dye swaps before RGBA conversion. Steel/None keep the source colors. Material-specific replacements are considered by `GetWeaponTextureAtlas`/`TextureReplacement.TryImportCifRci`. |
| Palette | `Utility/ImageProcessing.cs::ChangeDye`, `GetDyeColorTable`, `GetMetalColorTable`, `GetMetalDyeColor`. Swap **only palette indices 0x70..0x7f (112..127)** using a 16-entry table; other pixels stay unchanged. This is not an RGB multiply over the whole weapon/hand. `API/CifRciFile.cs::PaletteName` and `API/TextureFile.cs::PaletteName` select `ART_PAL.COL`. First-person converts with transparent index 0; inventory additionally handles the 0xff doll mask. |
| Names | `Utility/TextProvider.cs::GetWeaponMaterialName` resolves localized keys. `Game/Items/ItemHelper.cs::ResolveItemLongName` prefixes material for identified ordinary non-arrow weapons; unidentified/artifact names return early. `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` consumes `item.LongName` for tooltips and other labels. The project has per-property knowledge, so do not import DFU's single identified flag as a replacement design. |
| English text | `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`: keys `iron`, `steel`, `silver`, `elven`, `dwarven`, `mithril`, `adamantium`, `ebony`, `orcish`, `daedric`; `longWeaponNameFormatString` is `{0} {1}`. Use the project's text-catalog formatting/placeholder contract when adapting it. |
| Combat | `Game/Items/DaggerfallUnityItem.cs::GetWeaponMaterialModifier`; `Game/Formulas/FormulaHelper.cs::CalculateWeaponToHit`, `CalculateWeaponAttackDamage` and minimum-metal check in attack resolution. These affect eligibility/accuracy/damage separately from color. The project's existing physical definitions already express the baseline; preserve owner ordering and overrides. |

Source/approved construction baseline, already present in project content:

| Material / native value | Dye code | Value factor | Weight coefficient q | Condition coefficient c | DFU damage modifier |
| --- | ---: | ---: | ---: | ---: | ---: |
| Iron / 0 | 15 | 3 | 4 | 4 | -1 |
| Steel / 1 | 16 | 6 | 5 | 6 | 0 |
| Silver / 2 | 18 | 12 | 4 | 6 | 0 |
| Elven / 3 | 19 | 24 | 4 | 8 | 1 |
| Dwarven / 4 | 20 | 48 | 3 | 12 | 2 |
| Mithril / 5 | 21 | 96 | 4 | 16 | 3 |
| Adamantium / 6 | 22 | 192 | 4 | 20 | 3 |
| Ebony / 7 | 23 | 384 | 2 | 24 | 4 |
| Orcish / 8 | 24 | 768 | 4 | 28 | 5 |
| Daedric / 9 | 25 | 1536 | 5 | 32 | 6 |

Use ITEM-003/current RULE implementations for exact quarter-kg rounding and integer
condition calculation; q and c are coefficients, not direct multipliers. DFU
accuracy adds damage-modifier×10; minimum-material rank is a separate mapping.
Silver and Elven have different remap tables despite older alias enum names.
Do not replace the 16-color shading ramps with guessed single RGB colors.

DFU ordinary arrows bypass material application and randomize quantity. Preserve
the project's approved **explicit, material-neutral** ordinary ammo construction;
do not copy that implicit quantity/material behavior. Artifact palette exceptions,
enchantment capacity, silver-versus-specific-enemy factors and random loot selection
are reference context, not permission to add unrelated mechanics.

## Implementation deliverables

1. **Establish the actual gaps, then reuse the existing pipeline.** Exercise
   one template with different materials through ITEM → equipment/COMBAT source
   projection → AV, and inventory → doll. Repair concrete missing bindings or
   validation at their owner; do not replace working construction/material tables.
   Required missing mappings fail truthfully; optional visual fallback follows
   the current declared policy. No silent conversion to steel/iron.

2. **Readable names.** Ordinary review weapons show names such as “Iron Dagger”,
   “Silver Dagger” and “Daedric Dagger” consistently in carried/equipped labels,
   hover/tooltips and information text. Keep base template name and long display
   name separate so `%mat`+`%wep` does not become “Steel Steel Dagger”. Use a small
   validated, replaceable display/text mapping and the existing text owner
   (`scripts/data/text_catalog.gd`, `scripts/session/text_presentation.gd`);
   import only needed text, not another whole DFU catalog. Raw-ID capitalization
   must not be the sole mod-name interface. Cache by the facts that affect display,
   including material/disclosure and locale/content generation, rather than only
   template ID. Adopt explicit ordinary-material disclosure for this review scope;
   do not expose hidden magical names/effects or mark items globally identified.
   Document any narrow display-policy extension and keep it authorable.

3. **Correct default appearance across views.** Qualify all ten palettes using
   the same weapon template; retain shading, non-metal pixels, hands, transparency,
   masks, anchors and existing unmirrored hand behavior. Material and appearance
   remain separate: a supported dye override must not change mechanics. Trace
   existing explicit override behavior and repair missing weapon presentation
   propagation through narrow ITEM art facts where needed; do not silently erase
   stored overrides. Reuse current palette/media/replacement interfaces. Do not
   apply classic palette operations blindly to arbitrary mod sprite/model assets.

4. **Make materials available in ordinary PH play.** Recommended bounded stock
   review roster: retain the four steel C1 weapons and add the other nine material
   variants of `dfu-item-113` (13 possessions total). Keep entry IDs stable and
   provenance explicit, and use the existing scenario `requirements.possessions`
   and normal fresh-grant path. `slice_item_kit.gd` currently caps entries at eight;
   a narrow, documented cap increase to 16 and corresponding validation/tests is
   authorized for this roster. No unbounded pool/all-registration auto-grants.
   Check real career restrictions, capacity and actual UI scrolling/accessibility.
   Adjust roster only if a concrete compatibility constraint demands it, retaining
   access to all ten materials without a debug-only feature. Load must never grant
   new variants or change the material of saved possessions. Existing incompatible
   scenario saves may reject under the current contract; do not introduce migration
   or silently reinterpret them. Report the exact compatibility consequence.

5. **Preserve mod support and current mechanics.** Keep stable IDs, add/replace/
   patch and captured loose precedence, provenance, atomic reference validation,
   candidate tickets/content locks and session ownership. A custom material may
   have a non-English name/unrelated ID, declared coefficients/rank/combat mapping,
   supported existing dye and first-person remap; it must not require editing a
   built-in enum/switch just to display its name or use declared mappings. Existing
   `classic-dye-v1` supports a bounded code set; arbitrary new dye providers/RGB
   systems are not promised by this task. Missing applicable mappings reject or
   remain explicitly unsupported at the responsible boundary. Do not widen a
   validation whitelist into unconditional acceptance.

## Current files and callers

All paths in this table start at `main_project/`:

| Boundary | Entry points |
| --- | --- |
| DATA/material construction | `content/items/construction.json`, `scripts/data/item_construction.gd`, `scripts/item/construction_owner.gd` (`preview`, `construct`, `modify`, `recalculate`, `initialize_fresh_inventory`) |
| Playable kit | `content/scenarios/ph_geometry.json`, `scripts/data/slice_item_kit.gd`, `scripts/data/m2_scenarios.gd`; `scripts/session/native_local_provider.gd` checks the restored construction pool |
| Real ITEM art/combat facts | `scripts/item/equipment.gd` (`player_hand_source`, `presentation_source`), `scripts/combat/player_attacks.gd` (`presentation`, captured `visual_source`) |
| Names/info | `scripts/ui/inventory_view.gd::_name`, `inventory_classic.gd`, `inventory_info.gd`, `content/items/inventory_info.json`; text owner above and startup `provider_boundary.gd` bundled catalog registration |
| Inventory/doll art | `scripts/av/inventory_art.gd::item_icon`, `scripts/av/paperdoll_compositor.gd`, `scripts/data/classic_access.gd::inventory_icon_source` |
| First-person | `content/combat/first_person.json`, `scripts/data/first_person_visuals.gd`, `scripts/av/first_person_visuals.gd`, `scripts/data/classic_access.gd::weapon_image` |
| Existing mechanics | `content/combat/physical.json`, `scripts/combat/physical_settlement.gd`, `physical_numeric.gd`; existing equipment restrictions and ITEM condition owner |
| Maintained checks | `tests/item_construction_cases.gd`, `item_persistence_cases.gd`, `ph_combat_cases.gd`, `combat_feedback_cases.gd`; `tools/verify_ph_combat.ps1`, `verify.ps1`, `review_inventory.ps1` |

Do not add a parallel renderer, material registry, inventory authority or generic
framework. DATA owns definitions; ITEM owns per-item material/dye/state; RULE/COMBAT
own mechanics; UI/AV only present results. New presentation inputs are detached,
narrow read-only projections. Keep current facts for their useful lifetime;
release preparation/delivery records after their consumer finishes, and caches
on content/locale/session retirement. No receipt history or new SAVE journal.

## Targeted verification and observable acceptance

Use isolated storage and read-only classic inputs. Add maintained cases at the
boundary that missed the behavior; reuse fresh evidence for unaffected owners.

- All ten material names/default palettes work for one common weapon, including
  Silver versus Elven and Steel's unchanged ramp. Test transparent/nonmetal pixels
  against source/index expectations, not merely “images differ”. Inspect authentic
  rendered idle and attack captures plus inventory/doll; verify selected-hand and
  same-template/different-material cache isolation. Switching/closing/reopening
  cannot recolor another item or change gameplay state.
- Default properties match existing authoritative construction and physical
  mappings; inspection/rendering/recalculation and native load preserve identity,
  condition, quantity, custody and mechanics without repair/rerolls/compounding.
  Exercise an owned worn item and supported cosmetic override. Include a focused
  real material eligibility/accuracy/damage path if those bindings change.
- The ordinary PH roster is usable through stock inventory/equipment and retains
  the four C1 weapon families. Validate count bounds, career/capacity rejection and
  one-time fresh grants. A separate native reader restores the saved roster,
  material/dye/condition and selected-hand source without replaying grants.
- A focused installed package and captured loose override change a material name
  and supported visual/property mapping; a custom material with an unrelated ID
  works through declared interfaces. Verify missing material/text/required mapping
  and malformed palette input fail at their actual contract, preserving published
  content. Confirm hidden magical disclosure is not broadened by the name helper.
- Run independent headless and rendered checks for changed boundaries. Current
  maintained examples, under PowerShell 7, are:

  ```powershell
  & ./main_project/tools/verify_ph_combat.ps1 -Mode headless -Focus definitions
  & ./main_project/tools/verify_ph_combat.ps1 -Mode rendered -Focus kit
  & ./main_project/tools/verify_ph_combat.ps1 -Mode rendered -Focus hands
  ```

  These are entry points, not an instruction to run every existing suite. `kit`
  already runs writer/reader stages; `hands` has separate stock/mod stages.
  Inspect current contracts before reuse: `ph_combat_cases.gd` currently asserts
  the four-item/all-steel roster and must change intentionally with new fixtures.
  Add a bounded material-specific focus if necessary rather than broadening all
  suites. Existing general `verify.ps1` suites include `item-construction-v1`,
  `item-equipment-v1`, `item-persistence-v1` fixtures under their same-named suites;
  select only directly affected cases. No copied-project import is needed for
  the direct PH runner. Do not run tests just because this prompt mentions them.

Broad project/mod/platform/performance matrices, comprehensive checkpoints and
Windows debug/release exports are **deferred, awaiting explicit user instruction
and authorization**. The old C1 human feel/listening review and remaining
PH-15/19/22, real-owner/joint/SAVE/milestone obligations retain their recorded
status; this assignment cannot close them by inference.

Do not add crafting/transmutation/repair services, new weapon families, ranged
combat, enchantments/artifact behavior, loot distribution changes, armor material
expansion, arbitrary shader tint systems or unrelated startup work.

## Completion evidence and user review

Record a concise evidence file under `design_docs/development/evidence/` with
before/after findings, exact source/provenance and intentional differences,
changed contracts, source/build/fixture identities, focused assertion results,
reviewed captures, mod paths, persistence compatibility and remaining gates.
Update relevant current PH index/contract links without rewriting acceptance history.
Report material availability and an ordinary manual route: Explore PH → inventory
→ select/equip variants → ready/attack → save → fresh-process load.

Follow `RUN_ARTIFACT_CLEANUP.md`: keep compact reports/necessary captures, remove
understood inactive reproducible outputs with the prescribed safety checks, and
protect unique inputs/active runs. Leave all changes uncommitted for the user's
GitHub Desktop review. Report completion time in EST, files changed, what passed,
what remains deferred and any concrete limitation; do not claim human acceptance.

Prepared 2026-12-05, 16:26:16–16:32 EST. Preparation checked local source,
all ten remap tables, handoff links, current launcher options and documentation
whitespace. No runtime test, build, export or production-code edit was performed.
