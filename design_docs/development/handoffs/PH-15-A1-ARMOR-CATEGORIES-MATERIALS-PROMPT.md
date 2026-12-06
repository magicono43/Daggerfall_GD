# PH-15 A1 — playable armor categories, materials and appearance

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md` first. Follow the
repository's `implement-increment` workflow and timing/reporting instructions.

## Assignment and authorization

Implement ordinary playable armor through Explore Privateer's Hold, following
the delivered weapon-material work: meaningful names, deliberate disclosure,
correct inventory/paper-doll appearance, existing mechanical properties, native
possession persistence and supported mod overrides. **Daggerfall armor includes
leather and chain as distinct construction categories, plus plate in ten metal
materials. It is not eleven or twelve interchangeable plate dyes.**

Deliver the bounded implementation and focused checks, including repairs found
at these boundaries. Use `review-mod-support` for the focused armor customization
review; this assignment authorizes its scoped repairs. Investigation or a debug
preview alone is insufficient. The fresh-entry outfit selection described below
and its narrow DATA/CORE/ITEM/SAVE integration are within scope.

This is a PH-15 follow-up with PH-22 presentation contributions. It does not reopen
all of IMP-017/018/019, accept a PH row or milestone, or authorize comprehensive
verification or exports. Preparing this prompt started no implementation, tests
or other chat. Issuing it authorizes only the bounded assignment below.

## Delivered prerequisites and present gaps

Preparation inspected clean HEAD `249ecb7422db0921619beed8c828350250be4606`
on 2026-12-05. Inspect current HEAD/working tree and preserve later user work.

- [IMP-017](../tasks/IMP-017.md) and [IMP-018](../tasks/IMP-018.md) record accepted
  construction, equipment, condition and paper-doll owners in their named scopes.
  [IMP-019 acceptance](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md) supplies real
  player combat. Reuse these owners rather than creating an armor subsystem.
- [P4 acceptance](../evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md) and the
  [ordinary custody contract](../M2_CUSTODY_PERSISTENCE_CONTRACT.md) establish the
  current native possession/custody boundary and its limits.
- [C2 delivery](../evidence/PH-15-C2-2026-12-05.md) exposes thirteen ordinary
  weapons: the four C1 steel families and nine other material daggers. Native load
  restores possessions, without rerunning grants. C2 is implemented and focused
  verified; do not infer user acceptance or whole-PH completion.
- [C2 mod review and repairs](../evidence/PH-15-C2-MOD-SUPPORT-REVIEW-2026-12-05.md)
  covers required display services, long-name formatting, literal inserted text,
  text token handling, reachable palette fallbacks, raw CSV imports and glyph
  coverage. Preserve those repairs while extending armor consumers.
- Existing construction already includes all eleven armor templates, leather,
  chain, plate, ten metals, style variants and eight body presentations. Equipment,
  protection and paper-doll mappings already exist. Availability in definitions
  is not runtime qualification of a full suit or every armor appearance.
- Concrete source-observed gaps: `slice_item_kit.gd` admits only weapons;
  `initialize_fresh_inventory` hardcodes weapon construction; `inventory_names.gd`
  formats only weapons; armor Info capitalizes raw IDs/categories and forces
  helmet/shield material omission. The inventory name cache lacks category.

## Required authority

Read relevant sections and expand only for an actual dependency:

- `design_docs/design/systems/ITEM/ITEM-001.md`, `ITEM-003.md`, `ITEM-010.md`,
  `ITEM-012.md`, `ITEM-013.md`, `ITEM-019.md`: construction, possessions, equipment,
  protection, presentation and knowledge-aware disclosure. Check their actual
  linked decisions before changing behavior. `RULE/RULE-026.md` remains the
  authority for generation probabilities, which this assignment does not change.
- Applicable approved decisions in `design_docs/design/GAMEPLAY_DECISIONS.md`
  and GAD-02/06/09/10/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- [Construction](../ITEM_CONSTRUCTION_CONTRACT.md),
  [equipment](../ITEM_EQUIPMENT_CONTRACT.md),
  [protection/powers](../ITEM_PROTECTION_POWERS_CONTRACT.md),
  [paper doll](../ITEM_PAPERDOLL_CONTRACT.md),
  [condition](../ITEM_CONDITION_CONTRACT.md),
  [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md),
  [weapon material presentation](../WEAPON_MATERIAL_PRESENTATION_CONTRACT.md),
  [physical numeric foundation](../PHYSICAL_NUMERIC_FOUNDATION.md),
  [physical settlement](../PHYSICAL_SETTLEMENT_CONTRACT.md), and
  [state lifetime](../STATE_LIFETIME_POLICY.md).
- Current [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
  [PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md), and
  [startup/projection evidence](../evidence/CATALOG-PROJECTION-OPTIMIZATION-2026-12-05.md).

## 1. Categories, materials and existing mechanics

Support these ordinary templates, preserving their stable identities:

| IDs | Pieces |
| --- | --- |
| `dfu-item-102` through `dfu-item-108` | Cuirass, gauntlets, greaves, left pauldron, right pauldron, helm, boots |
| `dfu-item-109` through `dfu-item-112` | Buckler, round shield, kite shield, tower shield |

- Leather and chain use their existing category policies; their native material
  field is empty. The current construction request must **omit** `material` for
  these categories, rather than supply an empty or fabricated metal ID. Equipment
  and protection use the defined `none` material mapping where applicable.
- Plate uses `iron`, `steel`, `silver`, `elven`, `dwarven`, `mithril`, `adamantium`,
  `ebony`, `orcish`, `daedric`. Reuse the shared material definitions and exact
  approved native rounding. Leather halves base weight; chain doubles base value;
  plate uses the existing coefficients. Recalculation must remain pure.
- Keep category-specific style mappings: cuirass, greaves, pauldrons, gauntlets and
  boots have different source variants. Helm variants and shield exceptions must
  be traced rather than inventing leather/chain art that does not exist. Explicit
  invalid requests reject; do not import source silent clamping into validation.
- Preserve current protection semantics. Body armor contributions are leather
  −15, chain −30, and plate −35 through −105 according to existing tables. Buckler,
  round, kite and tower contributions are −5/−10/−15/−20 with their authored
  coverage, independent of metal. Read actual records rather than hardcode this
  summary. Do not turn signed protection into percent reduction, scale protection
  by tint or condition, or introduce shield blocking/bash mechanics.
- Equipment remains authoritative for slots, conflicts, career restrictions and
  CHAR protection sources. Removing one item removes only its contribution;
  repeated queries/equipment refreshes must not compound protection.

## 2. Ordinary fresh-entry access without an overweight grant

Add a small, visible outfit choice beside the normal Explore Privateer's Hold
entry. Keep the existing weapon-material kit available as the default choice.
Add twelve explicitly authored armor outfits: leather, chain and ten plate metals.
The choice applies only to fresh entry, not live item replacement.

Each armor outfit should contain the seven body pieces, one declared shield,
and the four C1 steel weapon families (`113`, `124`, `127`, `122`). Distribute the
four shield families across the authored outfits so all are reachable through
normal entry. Declare stable outfit/entry identities, category, body, style and
required material explicitly. Keep the existing sixteen-entry cap; these outfits
need twelve possessions each. Do not generate a Cartesian product of every mod
registration or broaden the construction pool to the whole catalog.

This bounded arrangement avoids loading every metal suit onto one actor. Static
baseline arithmetic puts even the heavy plate/tower/C1 combination below the
current 75 kg capacity; **verify actual owner calculations and career eligibility**.
Do not change capacity, actor stats, restrictions or item weights to make it fit.
Use the same ordinary construction, custody, equipment and stock inventory paths
as C2. Initial placement/equipment must be explicit and deterministic; explain
the review route so a human can equip every piece and compare styles.

Extend current scenario selection and validation narrowly. Capture the chosen
outfit against current content/definition identity, reject stale or incompatible
choices, and bind only its declared template pool. Preserve existing PH survey
routes and default weapon entry. No generic character-creation/loadout framework,
debug-only inventory, repeatable grant button or unrelated setup redesign.

## 3. Names and disclosure

Extend the existing ITEM display policy, validated DATA records and shared text
presentation. Use authorable category labels, plate material labels and armor
long-name formats. Reuse existing metal labels; do not duplicate a metal registry
or rename the published weapon display service merely for symmetry.

Ordinary review armor should visibly distinguish “Leather Cuirass”, “Chain
Cuirass” and “Steel Cuirass”, including an explicit authorable disclosure policy
for helms and shields. This review baseline may show their category/material;
document its intentional difference from classic default omission. Do not make
all armor copies globally identified or expose hidden powers, curses or artifacts.

Inventory labels, hover, equipped-item presentation and Info must use the same
disclosed facts. Adapt the classic `%mat %arm` composite to the localized long
name, as C2 did for `%mat %wep`; avoid duplicate prefixes and raw-ID capitalization.
Preserve one-pass macro handling: inserted labels containing `%qua`, braces,
percent signs or “kilograms” remain literal. Keep authored-text-only unit handling
and omission of unsupported authored gameplay macros.

Include category and any other actual display inputs in narrowly scoped cache
keys, with existing session/content/locale invalidation. Verify rendered glyphs
through the existing text owner/font recovery, not just returned strings. Keep
CSV import metadata so raw authored text survives imports and exports.

## 4. Appearance, palettes and cosmetic overrides

Trace inventory icons and paper-doll composition through actual constructed
records. Preserve category/style geometry, body archive selection, encoded source
offsets, layer order, transparency and mask behavior. Do not apply the weapon-only
right-hand record increment to shields/body armor. Check a complete outfit and a
representative second gender/morphology without inventing unsupported artwork.

Resolve dye **identity** versus classic numeric code carefully. DFU aliases
`Chain`, `Unchanged` and `Silver` to code 18; the current project has distinct dye
IDs but inventory art selects a silver ramp by that code. This is an investigation
point, not a proven visual defect: inspect the actual armor pixels/source behavior
before deciding whether a semantic distinction or adapter repair is necessary.
Do not accidentally recolor leather/chain as metal, suppress real silver, or alter
unrelated color bands. Verify source palette indices 112–127, transparency 0 and
paper-doll erase mask 255 through the existing pipeline.

Keep mechanical category/material separate from cosmetic dye/style/texture
overrides. An owned worn item's supported cosmetic change must preserve identity,
condition, weight, value, protection, custody and equipment. A genuine mechanical
reconstruction uses the existing owner authorization and pure calculation rules.
No new first-person armor system, shield animation or gauntlet-hand recoloring is
required; retain current weapon presentation and hand availability behavior.

## 5. Focused mod-support review and repairs

Trace definitions → stable identities → add/replace/patch and captured loose
overrides → validation/publication → ITEM facts → equipment/CHAR/UI/AV → SAVE.
Exercise actual installed and captured-loose paths, not only helper dictionaries.

- Cover non-English/category/material names, reversed long-name format, literal
  inserted text and glyph fallback; required missing/wrong-kind display records
  must reject atomically when armor consumers require them. Preserve valid reduced
  compositions that have no corresponding construction consumers.
- Prove a custom plate material with an unrelated stable ID, explicit coefficients,
  supported dye, text, equipment and protection mappings. Do not assume the ten
  built-ins are exhaustive, derive behavior from ID spelling or require a vanilla
  enum range. Exercise supported category/style overrides; new arbitrary gameplay
  category semantics are outside scope.
- Verify cosmetic overrides independently of mechanical values and disclosure.
  Check fallback resources actually reachable by supported custom material/dye
  paths. Invalid or missing required mappings must not silently become iron,
  plate, silver or empty protection. Optional art fallback must remain truthful.
- Preserve owner detachment, candidate publication, content tickets/locking,
  provenance and saved-origin checks. Avoid whole-catalog copying/graph rebuilding
  for point queries; assess changed startup/query cost with current complete adapter
  composition and realistic definitions, without a broad performance sweep.

## 6. Persistence and state lifetime

Native load restores current ITEM category, material, body/style/visual facts,
condition, quantity, custody and equipment through their owners. It must not
regrant an outfit, heal items or replace possessions using the current menu choice.
Check current scenario native identity and saved construction-pool validation:
they currently depend on the captured scenario requirements. Extend only the
compatibility facts needed for the selected outfit and the existing load boundary.
Report whether older PH saves remain compatible or reject, with the exact reason;
do not hide a changed fingerprint or add an unsolicited migration.

Document every added record's owner, purpose, consumers and release condition.
The selection/captured fresh-entry work lasts only until binding/commit or failure.
Retain an outfit identity in SAVE only where current compatibility genuinely needs
it; current possessions remain ITEM authority. No grant receipts, cumulative
histories, session-long dedup sets or completed construction/replay trees.

## Source evidence and implementation entry points

Use pinned DFU read-only at `reference_material/daggerfall-unity-1.1.1-cve-2025/`:
`Assets/Scripts/Game/Items/ItemBuilder.cs` (`CreateArmor`, `ApplyArmorSettings`,
`ApplyArmorMaterial`, `SetVariant`, body morphology), `ItemHelper.cs` (image/dye,
long names, `ArmorShouldShowMaterial`), `DaggerfallUnityItem.cs` (armor/shield values
and coverage), `ItemEnums.cs` (armor material encodings),
`Assets/Scripts/DaggerfallUnityEnums.cs` (dye aliases),
`Assets/Scripts/Utility/ImageProcessing.cs` and localized string resources.
Confirm current locations/callers before copying source assumptions. Legacy
`Chain2` is an alias requiring documented adapter interpretation, not a third
invented armor class. Source material enum values are not native stable IDs.
Record adopted data/corrections and differences under the standing data policy;
retain `main_project/content/items/PROVENANCE.md` and `DFU_LICENSE.txt` obligations.
Keep all reference, base and external classic data read-only.

Paths below are relative to `main_project/`:

- DATA/content: `content/items/construction.json`, `equipment.json`,
  `protection.json`, `paperdoll.json`, `inventory_info.json`, `weapon_display.json`;
  `content/text/weapon_materials.csv` and its `.import` sidecar;
  `scripts/data/item_construction.gd`, `slice_item_kit.gd`, `m2_scenarios.gd`,
  `text_catalog.gd` and existing equipment/display validators.
- ITEM/CHAR: `scripts/item/construction_owner.gd` (`initialize_fresh_inventory`,
  construction/modify/recalculate), `equipment.gd` and actual protection consumers.
- Entry/SAVE: `scripts/session/session_shell.gd`, `m2_entry_provider.gd`,
  `native_local_provider.gd`, current scenario content and owner snapshots.
- Presentation: `scripts/ui/inventory_names.gd`, `inventory_info.gd`,
  `inventory_view.gd`, `scripts/av/inventory_art.gd`, `paperdoll_compositor.gd`,
  `scripts/data/classic_dye.gd`, `scripts/session/text_presentation.gd` and current
  text/bootstrap registration. Inspect consumers before extending interfaces.

## Focused verification and completion evidence

Extend maintained focused cases and the current no-copy PH runner
`main_project/tools/verify_ph_combat.ps1`, or an equally bounded maintained armor
runner. Its existing `Focus` values do **not** include armor: add/check the actual
new interface before documenting commands. Run independent focused headless and
rendered commands with isolated disposable storage and an independent cold reader.
Do not default to whole copied-project inventory suites or rerun all C2 courses.

Demonstrate:

1. All twelve armor choices validate and are ordinary reachable fresh entries;
   real capacity/career checks apply. Missing/invalid category, material, style,
   body, service and stale selection reject without partial grants/publication.
2. Leather/chain and ten plate materials compare on a shared armor template;
   category-specific variants, seven body slots and all four shield families work
   through ordinary outfits. Check full-suit layering, masks, hover/Info targeting
   and real glyph/palette output. Scope additional body/style cases to changed
   adapters and documented source exceptions rather than a broad appearance matrix.
3. Actual equipment/CHAR protection matches authored coverage, overlapping sources
   and independent removal. Shield/one-hand/two-hand conflicts use real equipment
   requests and current timing; no stats inferred from appearance.
4. Names/disclosure, installed/loose custom material and cosmetic cases above pass,
   including same-template different-category cache entries, reverse name formats
   and literal text. Add boundary coverage for integration defects found.
5. A fresh writer and separate cold reader preserve a worn/cosmetically overridden
   armor possession plus equipped outfit/shield facts. Changing menu choice before
   load cannot change or duplicate saved items. Unsupported/missing saved content
   rejects truthfully. Repeated Info/recalculation must not heal or mutate identity.

Reuse fresh C2 evidence only for unchanged boundaries; rerun directly affected
weapon callers if shared edits warrant it. Record exact source/build/input hashes,
commands, expected/actual results, human-review route and necessary captures in
`design_docs/development/evidence/PH-15-A1-YYYY-MM-DD.md`. Update affected contracts,
provenance and the two current PH indexes; preserve existing acceptance history.

Comprehensive feature/project/mod/platform/performance matrices and all Windows
debug/release exports are **deferred, awaiting explicit user instruction and
authorization**. Existing user feel/visual review, whole PH-15/PH-22 acceptance,
joint real-provider/SAVE and milestone obligations remain open in their actual
scopes. This assignment does not authorize broad combat, climbing, dungeon corpus,
creator or unrelated owner qualification.

Follow [run-artifact cleanup](../RUN_ARTIFACT_CLEANUP.md): retain compact reports,
logs and necessary reviewed captures; remove only understood inactive reproducible
outputs after containment/activity/unique-input checks, including any new direct
`.checks` runner outputs. Do not scan or delete unrelated historical artifacts.
Leave changes uncommitted for the user's GitHub Desktop review. Finish with changed
files, behavior, focused results, exact remaining gates and actual EST end time.
