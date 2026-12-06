# PH-15 A1 — focused armor mod-support review and repairs

Status: **review complete; four findings repaired and focused-verified**. No
unresolved finding remains within this reviewed contract. This is the user's explicit
follow-up review of A1 names, disclosure, palettes, cosmetics and custom materials.
It does not accept A1/PH-15/PH-22, a parent or milestone, or authorize a comprehensive
checkpoint/platform matrix/export. Start **2026-12-05 19:11:46 EST (UTC−05:00)**;
initial estimate 45–90 minutes. Starting HEAD
`40593768ddbea5f4c0d061e4493b5db2f3229a00`, clean working tree.
Completed **2026-12-05 19:37:01 EST (UTC−05:00)**; actual elapsed
**25 minutes 15 seconds**, including review, reproduction, repairs,
focused verification and cleanup.

Authority/workflow: `review-mod-support`, the user's explicit repair permission,
[A1 contract](../ARMOR_PRESENTATION_OUTFITS_CONTRACT.md), ITEM-001/003/019 and
existing DATA/MOD publication, ITEM/equipment/CHAR, UI/AV and native SAVE boundaries.
Existing [A1 delivery](PH-15-A1-2026-12-05.md) and its acceptance limits remain.

## Confirmed findings

### F1 — construction-profile identity used as base-name identity (P2)

`inventory_names.gd` queries `item-spell.inputs` with `record.profile`. Construction
explicitly permits a profile to reference another base template, retained as
`record.definition`. An installed `review-cuirass` profile referencing
`dfu-item-102` publishes, constructs, equips, draws and saves successfully, but
stock inventory/hover/Info show `<Missing item name>`. Two categories of that
profile also collapse to the same missing-name display despite separate cache keys.
The baseline consumer course records seven failed name/Info/category assertions.

### F2 — compatible default dyes not validated at the consuming template (P2)

`item_construction.gd` checks dye existence globally and template dye IDs globally,
but misses the relation between a material/category default and the template's
allowed dyes. Real installed patches that remove a compatible material's default
or the chain category's default from one template publish successfully. Ordinary
construction then rejects that declared default at runtime. A1's whole-kit
previews prevent partial grants, but content incorrectly appears ready. The
baseline definition course reproduced both accepted-invalid candidates.

### F3 — hidden armor requires unused naming dependencies (P2)

An installed all-`hidden-material` armor policy is rejected when its unused
category labels are empty or its unused long-name text is absent. The consumer
returns the generic base name before reading these fields. The baseline actual
publication case reproduced rejection of this valid reduced disclosure policy.
Required dependencies must remain required when an ordinary disclosed consumer
exists; hidden policies do not identify or reveal new properties.

### F4 — structurally nonempty text can render an empty required label (P2)

A `text-author-v1` label containing only `record_end` is structurally valid and
its serialized source is nonempty. `weapon_display.text_reason` checked those
properties without requiring any visible literal text. The actual installed
`review-hide` category label therefore published despite producing a missing
material-name fallback in the phrase consumer. The expanded baseline definition
course reproduced this accepted-invalid label. A normal literal label with its
terminal record end must remain supported.

## Implemented repairs

- Names use ITEM's resolved `record.definition.record` base identity, retaining
  the existing profile fallback for minimal legacy presentation inputs. This is
  still one DATA point lookup; construction-profile IDs are not renamed, replaced
  or inferred from spelling. All display consumers retain literal, knowledge-safe
  formatting and the existing content/session/locale cache epoch.
- DATA validates each compatible material default against template dye support
  when a material-bearing category consumes it, and each nonmaterial armor
  category default against that template. Required unsupported defaults reject
  before publication; unused material defaults in a nonmaterial-only composition
  do not create a new dependency. No dye codes, palettes or mechanics changed.
- Hidden/unlisted armor policies may leave category/profile maps empty and do not
  resolve unused format text. A disclosed armor consumer still requires all of
  its format/category/material dependencies. Explicitly declared text references
  continue to validate; missing service/wrong kind does not silently hide armor.
- Required display labels must contain nonblank literal text in their decoded
  token stream. Normal authored literals plus `record_end` remain valid. This
  consumer check does not change general text-catalog optional/suppression rules.

These repairs add no persistent state, receipts or new content registry. Existing
ITEM identities/condition/custody, equipment/CHAR protection, saved origins and
content-lock/candidate ticket boundaries remain. No native schema or source data
value change and no migration.

## Review fixture and baseline evidence

Maintained `tests/ph_armor_review_cases.gd` extends only the affected ordinary
interfaces; runner selectors are `armor-review` and `armor-review-consumers`.
The real `armor.review` package adds a construction profile with an independent
stable ID, category `review-hide` using the existing leather adapter, and dye IDs
`review-pearl`/`review-azure` mapped explicitly to supported classic codes 18/21.
It reuses A1's unrelated `moon-alloy` material with explicit coefficients,
equipment/protection mappings and captured loose value/text precedence.
The aliased profile references a renamed base template containing literal `%qua`,
braces and `kilograms`; armor/category text also contains those literals. One
ordinary fresh outfit contains both profile categories. Helm/shield material
disclosure is explicitly hidden. Cosmetic dye/style changes use owned equipped
worn armor; the independent reader restores the actual saved state.

Baseline roots under `main_project/tests/.checks/`:

- `ph-combat-headless-9c15fb6d592d4ea09a6d094c128a3fc6`: ten-check actual installed
  definition course reproduces both accepted-invalid dye candidates and blocked
  hidden disclosure. No product repair was present.
- `ph-combat-headless-67821db598024f73add5ff7c1c07d2c9`: 95-check actual consumer
  course has seven name/Info failures. Other palette, equipment/protection,
  cosmetics and save assertions passed, but the course is a failing baseline.
- `ph-combat-headless-ee60ce91175046e496b329ae40585076`: expanded definition
  reproduction confirms F2/F3/F4 through actual installed publication; the
  required-label-only-terminator candidate is incorrectly accepted before repair.
- Earlier `7d35bffa...` was an initial test type-inference parse error and was
  stopped; `8abd35a5...` correctly rejected a fixture's missing required base-data
  extension container. Both harness errors were corrected before reproduction;
  neither is evidence of a product defect or a passing check.

No normal player Mods/Overrides/storage, classic bytes or pinned reference source
was modified. All runs use explicit disposable storage and the existing no-copy
PH runner with source/classic/engine hashes. Synthetic controls/captures are not
physical-device acceptance.

## Verification and remaining gates

Maintained runner: `tools/verify_ph_combat.ps1`; Godot **4.7.2 stable**, rendered
**D3D12 Forward+ / Intel UHD Graphics 630**. All commands use isolated storage,
classic-source read guards, engine/runtime/fixture hashes and ordinary title,
inventory, equipment, DATA publication and native SAVE interfaces. No copied
project or exports. Exact reports under `main_project/tests/.checks/`:

| Check | Result and report |
| --- | --- |
| Repaired installed publication, defaults, hidden dependency reduction and required visible labels | **15 passed**; `ph-combat-headless-65334cc8409c4d9085387afd9bd3eeb9/armor-review-definitions-result.json` |
| Final headless consumer / separate cold reader | **106 +21 passed**; `ph-combat-headless-4f508c67740a4dfe8f00496b76ae8c7b/{armor-review-consumers,armor-review-reader}-result.json` |
| Final independent rendered consumer / separate cold reader | **113 +25 passed**; `ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/{armor-review-consumers,armor-review-reader}-result.json` |
| Directly affected stock weapon Info/hover/focus/reopen | **109 passed**; `ph-combat-rendered-b348df7797aa432b82ca86f5f981e3c4/materials-info-result.json` |

**389 focused assertions passed** across these six final reports. Earlier repaired
105/21 consumer results in `65334cc8...` are superseded by the final positive
authored-label and rendered-capture additions. The 15-check definition result
matches all current production inputs; only those later consumer fixture additions
differ. Exact scoped reuse is in
[reuse inventory](../../../main_project/tests/.checks/ph-armor-mod-review-audit-20261205/reused-evidence.json).

Exact commands, from repository root with the runner's explicit default engine
and `C:/Games/Daggerfall/arena2` classic source:

```powershell
& ./main_project/tools/verify_ph_combat.ps1 -Mode headless -Focus armor-review -TimeoutSeconds 300
& ./main_project/tools/verify_ph_combat.ps1 -Mode headless -Focus armor-review-consumers -TimeoutSeconds 240
& ./main_project/tools/verify_ph_combat.ps1 -Mode rendered -Focus armor-review-consumers -TimeoutSeconds 240
& ./main_project/tools/verify_ph_combat.ps1 -Mode rendered -Focus material-info -TimeoutSeconds 240
```

The review verifies actual custom profile/base-name identity, same-profile
different-category display/cache isolation, reversed formats, literal inserted
base/material/category names and unit-like words, raw authored text with a normal
terminal marker, real font coverage/hover/Info and explicit hidden helm/shield
disclosure. It verifies supported custom category mechanics (leather weight/base
value), custom material coefficients with captured loose precedence, actual
capacity and equipment/CHAR protection, cosmetic identity/mechanical/state
preservation, exact indexed-palette RGBA/transparency/255 masks and doll hits.
Both new dye identities follow their explicit codes, and an actual Silver preview
retains its own default and correct source pixels. No palette algorithm repair
was needed. Native readers preserve the custom profile/category/dye/style,
condition, identities/custody and equipped sources exactly despite a different
title outfit choice, without grants, healing or replay.

Reviewed rendered captures in `9ab9bea5...`:
[aliased plate name](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-plate-review-cuirass.png),
[authored category label](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-review-hide-review-cuirass.png),
[hidden helm](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-plate-dfu-item-107.png),
[hidden shield](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-plate-dfu-item-112.png),
[cosmetic change](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-cosmetic.png)
and [cold restoration](../../../main_project/tests/.checks/ph-combat-rendered-9ab9bea572154baa8dc377d85aae3714/armor-review-cold.png).
An initial multi-image preview displayed the last image as black; individual
reinspection and pixel/file inspection confirmed the saved cold capture was valid.
No runtime/capture timing defect or repair is inferred from that preview artifact.

Full current composition preparation measured **17.575 s** in the baseline
consumer, **18.305 s** in the final headless consumer and **17.963 s** in the final
rendered consumer. One thousand cached name queries took **8.739/9.215 ms** in
the final headless/rendered courses. These are observations, not budgets, a claimed
speedup or a comprehensive performance qualification. Names remain a single
bounded point lookup; default-dye validation extends the existing preparation
traversal without copying/rebuilding a catalog on consumer queries.

Original A1 full-suit/ten-metal/other-body evidence is reused only for unchanged
AV, dye, compositor, construction owner, equipment, persistence and baseline
construction/equipment/protection definitions. Nine exact runtime hashes match
that earlier rendered qualification. No repeated wardrobe, broad combat or full
equipment matrix is implied. The only engine diagnostic in passing courses is
the existing Windows root-certificate-store warning.

Cleanup: all owned launchers returned and ordinary non-elevated engine/decoder
activity was empty. Exact descendant/no-reparse checks, verified recovery/evidence
hashes and a second activity check guarded native PowerShell deletion in nine
task-owned roots, including isolated definition-stage roots. Archived/verified
**205** input/runtime entries; removed **215 files /2,626,497 logical bytes**, including
**10** reproducible shader-cache entries. Independent post-cleanup verification
checked all 205 recovery entries, **114** retained evidence hashes and **448**
current runtime-input hashes. Reports, original failures, source/fixture identities
and reviewed captures remain. No copied project/export/full build is retained;
no unrelated historical artifact scan, reference/classic mutation or player
storage change. Allocated storage was not measured. See
[plan](../../../main_project/tests/.checks/ph-armor-mod-review-audit-20261205/deletion-plan.json),
[cleanup](../../../main_project/tests/.checks/ph-armor-mod-review-audit-20261205/cleanup.json)
and [independent verification](../../../main_project/tests/.checks/ph-armor-mod-review-audit-20261205/verification.json).

Changed production files: `scripts/ui/inventory_names.gd`,
`scripts/data/{item_construction,weapon_display}.gd` under `main_project/`.
Verification adds `tests/ph_armor_review_cases.gd` and extends the existing startup
fixture selector and direct PH runner. Documentation updates this review, A1 and
weapon/construction contracts, provenance, A1 delivery follow-up, PH indexes and
cleanup record. Baseline content values and media remain unchanged. Changes are
uncommitted for GitHub Desktop review; no commit/push/branch operation.

Review limitations: arbitrary gameplay category semantics, new dye providers,
arbitrary-resolution item bitmap replacement, script runtimes and broad mod/platform
qualification remain outside this bounded contract. Existing supported classic
style/dye/body mappings and optional-art limitations remain as documented.
Comprehensive feature/project/mod/platform/performance matrices and all
Windows debug/release exports remain **deferred, awaiting explicit user instruction
and authorization**. Existing human appearance/feel, PH-15/PH-22 and named joint
real-provider/SAVE/milestone obligations remain open in their actual scopes.
