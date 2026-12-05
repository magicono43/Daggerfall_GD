# PH-15 C2 — mod-support review and authorized repairs

Review and focused repairs complete; user acceptance remains open.
Completed **2026-12-05 17:54:18 EST (UTC−05:00)**.
Started **2026-12-05 17:23:03 EST (UTC−05:00)** from clean
`98cc621db2682cc79f1fb170c3e9fd8567f3564e`.
The user requested the review and explicitly authorized fixes. Applied repository
`review-mod-support`; no additional approval was needed. Changes remain uncommitted.
This reviews the [C2 delivery](PH-15-C2-2026-12-05.md) and
[material contract](../WEAPON_MATERIAL_PRESENTATION_CONTRACT.md), not all ITEM,
COMBAT, presentation or MOD implementations. No parent/PH row/milestone is accepted.

## Findings — all six repaired

| ID / severity | Reproduced gap and consequence | Repair / responsible boundary |
| --- | --- | --- |
| F1 / P2 | Complete equipment replacements without `weapon-display`, or with a layout stored at that ID, prepared successfully. The weapon-name consumer requires that service and its fields; missing names or a wrong-shaped UI input could therefore survive DATA validation. | [`item_equipment.gd`](../../../main_project/scripts/data/item_equipment.gd) requires the correct service kind when construction contains weapon templates. An equipment-only composition without weapon construction retains its valid reduced-layout contract. Both malformed real package candidates now reject before publication. |
| F2 / P2 | Stock Info/hover rebuilt `%mat %wep` independently of the authored long-name format. Repeated replacements also expanded `%qua` inside a mod material name and compact mode changed the name's literal `kilograms` to `kg`. Labels and information disagreed. | [`inventory_info.gd`](../../../main_project/scripts/ui/inventory_info.gd) scans authored text once. The combined weapon-name slot uses the resolved long name; inserted strings stay literal. Compact unit changes apply only to authored literal runs. Unknown authored macros, including recognized-prefix lookalikes, still omit their entire line. |
| F3 / P2 | A valid single-record `text-author-v1` label passed publication, including its required terminal `record_end`, but `phrase()` rejected that token at consumption. “Argent édité” became `<Missing material text>`. | [`text_presentation.gd`](../../../main_project/scripts/session/text_presentation.gd) accepts that no-ink terminal boundary. Other structured controls remain unsupported for these literal labels; a real installed font-control label still rejects, followed by valid recovery. |
| F4 / P2 | Required custom remaps were checked only on direct classic mappings of exact template IDs. An optional sprite with a classic fallback, or an enchanted classic source for a custom material, could prepare without the remap its reachable classic renderer needed. | [`data/first_person_visuals.gd`](../../../main_project/scripts/data/first_person_visuals.gd) checks terminal classic fallbacks and explicit `-enchanted` source forms using the actual base template. Exact template IDs take precedence. A media-only source without reachable classic art remains valid without a classic palette. |
| F5 / P2 | `weapon_materials.csv` lacked the raw-text import sidecar used by its peer catalogs. A single-asset Godot editor import selected `csv_translation` and generated eleven translation resources from schema column names. | Added [`weapon_materials.csv.import`](../../../main_project/content/text/weapon_materials.csv.import) with `importer="keep"`. The identical isolated source now retains `keep` and creates zero translations. No export result is inferred. |
| F6 / P2 | The first rendered repair course passed string assertions, but visual review showed missing-glyph boxes for accented material names in the classic hover font. Info popups already had font recovery, and hover did not. | [`inventory_classic.gd`](../../../main_project/scripts/ui/inventory_classic.gd) uses the text owner's `small-ui` literal/font projection when the classic font lacks a glyph, then restores the classic font for ASCII text. [`inventory_feedback.gd`](../../../main_project/scripts/ui/inventory_feedback.gd) binds the same presentation owner for locale/popup font selection. Tests now inspect actual hover font coverage, not only strings. |

No known unrepaired finding remains within this reviewed C2 scope. F1/F4 baseline
probes exercised real installed-package candidate preparation; their runtime
consequences were traced in the consumers rather than forcing invalid gameplay.
F2/F3/F6 also exercised actual stock controls/rendered output. F5 used two small
single-asset import fixtures; it was not a full-project import or export checkpoint.

## Trace and supported customization

Installed folder content and captured loose files use the existing MOD library →
plan → DATA adapters → reference validation → candidate ticket → main-menu lock.
Actual consumer fixtures publish `materials.review`, then enter normal Explore PH.
The unrelated `moon-alloy` ID retains explicit construction coefficients,
equipment/protection, combat rank/accuracy/damage, default dye and first-person map.
No material enum, name switch, parallel registry, shader tint or new script provider
was introduced. Trusted/restricted execution and package capabilities are unchanged.

The package supplies `{weapon} en {material}`; captured loose text wins with
`{weapon} / {material}`. A name containing literal `%qua`, braces and `kilograms`
survives labels, hover and Info unchanged. An editable non-English Silver label
works; a profile hiding the mace's material stays “Mace,” without teaching item or
template identification. Current ITEM state is compared across information queries.
Names cache by existing session/content/locale epochs; publication and retirement
rules are unchanged. Font projection uses declared locale coverage and preserves
missing-glyph diagnostics; arbitrary Unicode without a supporting font is not promised.

The custom material's exported 4×4 test sprite remains byte-exact
with default and changed dye. A stock down gesture uses its declared classic
fallback, including all five source frames and exact Daedric dye indices, while
its gameplay material remains `moon-alloy`. Default classic dye support remains
the existing bounded `classic-dye-v1` code set; arbitrary dye/RGB providers are
unsupported. Body/doll masks, anchors, source-index ramps and stock unmirrored
hand behavior are preserved. Real media-only mappings are not forced to add a
palette they never consume.

Construction, ITEM source projections and physical settlement remain their prior
owners. Source inspection confirms COMBAT reads the actual material's declared
rank/accuracy/damage maps independently of appearance. This review changes no
numeric formula or material combat binding and claims no new populated-NPC combat
qualification. The fixture's custom value coefficient still resolves to the
captured loose 777. Supported cosmetic modification preserves identity, value,
weight, quantity, custody, ordinary metadata and worn condition; recalculation
does not repair it. Actual ITEM/COMBAT presentation and cold load keep the selected
left hand and current dye without grants or action replay.

## Focused verification and freshness

Godot **4.7.2 stable**, direct production launcher with isolated storage and
read-only classic input guards. Rendered runs: **D3D12 Forward+ / Intel UHD 630**.
Maintained cases are [`ph_material_review_cases.gd`](../../../main_project/tests/ph_material_review_cases.gd),
selected by `verify_ph_combat.ps1 -Mode headless|rendered -Focus
material-review|material-review-consumers`. No full project regression/export matrix.

| Check / exact `.checks` root | Result |
| --- | --- |
| Baseline consumer: `ph-combat-headless-a3d2aa0a0ddd456eb4526b1b4e59c5ce` | Original failing name/Info assertions retained; no passing qualification claim. |
| Baseline DATA: `ph-combat-headless-206b5a49bfb140eaae535b513cf985b3` | Reproduced all four accepted-invalid candidates: missing service, wrong kind, classic fallback remap, enchanted remap. |
| Repaired headless definitions: `ph-combat-headless-7dd10003e30a4e67a30f2370f7d8ed39` | **39 passed**, [report](../../../main_project/tests/.checks/ph-combat-headless-7dd10003e30a4e67a30f2370f7d8ed39/materials-review-definitions-result.json). Includes exact responsible diagnostics, recovery, media-only validity and the maintained reduced-equipment publication checks. |
| Final headless consumers / independent reader: `ph-combat-headless-e52f791c05e243bc8635a25141abf6cc` | **113 +24 passed**, [consumer](../../../main_project/tests/.checks/ph-combat-headless-e52f791c05e243bc8635a25141abf6cc/materials-review-consumers-result.json), [reader](../../../main_project/tests/.checks/ph-combat-headless-e52f791c05e243bc8635a25141abf6cc/materials-review-reader-result.json). |
| Final rendered consumers / independent reader: `ph-combat-rendered-13133c6495ed4d77b877ad83879703e7` | **121 +26 passed**, [consumer](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/materials-review-consumers-result.json), [reader](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/materials-review-reader-result.json). |
| Stock rendered Info/focus/reopen: `ph-combat-rendered-ce72ca3668344ce2bb9b12951c86658b` | **109 passed**, [report](../../../main_project/tests/.checks/ph-combat-rendered-ce72ca3668344ce2bb9b12951c86658b/materials-info-result.json). All 13 ordinary weapons, hover/Info, accessible controls and rejection/state preservation. |
| Isolated raw CSV imports | Same source hash, engine and minimal project; before `csv_translation` /11 translations, after `keep` /0. [Result](../../../main_project/tests/.checks/ph-material-review-audit-20261205/import-result.json). |

**432 focused assertions passed** across the six cited final reports. The 39-check
DATA result predates only the later hover/feedback glyph repair and additional
consumer glyph assertions; its responsible validation inputs still match. Final
headless and both final rendered input identities match **1,338 current hashes**.
The direct runner also hashes the raw import sidecar and affected maintained cases.
All source/build/fixture identities and original failures remain at their paths.

The earlier repaired rendered root `bb132238...` passed its old string assertions,
but capture review revealed F6; its UI evidence is superseded by `13133c64...`.
An initial new launcher selector mistakenly selected the old writer; that process
was stopped before producing a result (`c1075666...`), and the selector was fixed.
The first tiny import probes reached import but attempted default editor-settings
storage and could not save it. They are not passing evidence. The primary import
results reran with separate APPDATA/LOCALAPPDATA inside each disposable fixture;
their logs contain no settings-storage error. Passing game logs contain only the
existing Windows root-certificate-store diagnostic.

Prior C2 ten-material source-index/mask/anchor/mechanical-property evidence is
reused within its unchanged scope. Six relevant runtime/data hashes match that
rendered qualification exactly: inventory art, first-person AV, shared dye table,
first-person content, construction content and physical content. See
[reuse inventory](../../../main_project/tests/.checks/ph-material-review-audit-20261205/reused-palette-evidence.json).
No repeated ten-material screenshot sweep or unrelated combat suite was needed.

Complete-composition DATA preparation measured 17.305 s before repair and
17.249 s in the final headless consumer, with 17.314 s in the final rendered
consumer. These sequential samples are observations, not budgets, a claimed
speedup or a broad performance qualification. The new validation traverses the
existing bounded construction/profile maps; no whole-catalog query/copy or
repeated startup preparation was added to a presentation point query.

## Captures, lifetime, compatibility and limits

Reviewed final rendered
[literal custom Info/hover](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/review-info-moon-alloy-dfu-item-113.png),
[editable Silver label](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/review-info-silver-dfu-item-113.png),
[hidden material](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/review-info-steel-dfu-item-124.png),
[unrecolored mod sprite](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/review-custom-sprite.png),
[dyed classic fallback attack](../../../main_project/tests/.checks/ph-combat-rendered-13133c6495ed4d77b877ad83879703e7/combat-review-custom-classic-fallback-dyed-strike.png)
and stock Info captures. These are synthetic-input checks, not human appearance
acceptance. All packages, loose files and generated sprites remained isolated;
no mod was installed in normal player storage.

DATA owns current definitions; ITEM owns material/dye/current condition/custody;
COMBAT owns captured source/timing; UI owns literal strings, selected fonts and
control-local diagnostics until control retirement. No gameplay knowledge update,
new receipt history or SAVE journal. No native schema, stock scenario or baseline
mechanics changed. Existing C2 native compatibility policy and its rejection of
older four-item PH saves remain; incomplete overrides now fail early at DATA.
Both cold custom readers restored current state without grants or completed-action
replay. Normal manual C2 review remains fresh Explore PH → B Info/Equip → X ready /
right-mouse drag → save after recovery → fresh-process load.

Arbitrary dye providers/RGB systems, artifact/enchantment owners, new identification
services and script APIs remain outside C2. Prior C1 human feel/listening review,
PH-15/19/22 and named real-owner/joint/SAVE/milestone obligations keep their status.
Full equipment/persistence/combat regressions, comprehensive project/mod/platform
or performance sweeps and Windows debug/release exports are **deferred, awaiting
explicit user instruction and scope authorization**. The older complete-replacement
equipment fixture was updated to supply the new display service and explicit Bronze
text; its full suite was not rerun under this bounded review.

## Files and cleanup

Changed production inputs: `scripts/data/{item_equipment,first_person_visuals}.gd`,
`scripts/session/text_presentation.gd`, `scripts/ui/{inventory_info,inventory_classic,
inventory_feedback}.gd`, and `content/text/weapon_materials.csv.import` under
`main_project/`. Verification: new `tests/ph_material_review_cases.gd`, maintained
equipment replacement fixture, startup fixture selector and direct PH runner.
Documentation: this report, C2 delivery follow-up, material contract, PH indexes
and cleanup record. No commit, push, branch change, dependency or native change.

After all owned launchers/import processes returned and ordinary engine/decoder
inventory was empty, compacted eight exact engine roots and the audit root's four
single-asset import areas. Archived/verified **277** recovery entries, then removed
**277 files /9,663,913 logical bytes**. Independent verification checked all recovery
entries, **128** retained evidence hashes and the **1,338** current runtime hashes.
Reports, original failures, source identities, reviewed captures and import
observations remain. No full game copy/export/build is retained. Exact descendant,
no-reparse, recovery/evidence hashes and repeated activity checks guarded native
PowerShell deletion. Earlier C2 roots, external/reference data and unrelated user
storage were excluded; no history sweep or allocated-space claim. See
[cleanup plan](../../../main_project/tests/.checks/ph-material-review-audit-20261205/deletion-plan.json),
[cleanup receipt](../../../main_project/tests/.checks/ph-material-review-audit-20261205/cleanup.json)
and [independent verification](../../../main_project/tests/.checks/ph-material-review-audit-20261205/verification.json).
