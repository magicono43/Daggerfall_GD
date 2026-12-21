# Inventory optimizations · Mod support review · 2026-12-21

Reviewed [mode and refresh changes](IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md),
[large scrolling panes](IMP-018-INVENTORY-STRESS-2026-12-21.md) and
[individual grants](IMP-017-INVENTORY-GRANTS-2026-12-21.md) from
`34d5d2be2e2c60c35f974990cc10e7561872ab40`. This is a focused follow-up
for [IMP-017](../tasks/IMP-017.md) and [IMP-018](../tasks/IMP-018.md).
It changes no acceptance or export status.

## Findings and repairs

| Finding | Reproduction and consequence | Repair |
| --- | --- | --- |
| Live capacity | Raising a provider's allowance by 7 kg left the old number on screen after a mode change. No item had moved. | [Inventory](../../../main_project/scripts/ui/inventory_view.gd) compares the collection revision, capacity provider revision and live limit alongside existing ITEM, text, host and window generations. It uses the paint-time projection, rechecks on a press and resumes in-place switching after a refresh. |
| Reused cells | Calling saved hover and focus handlers for item 1 after scrolling to item 65 replaced the current details and selection. | The [classic grid](../../../main_project/scripts/ui/inventory_classic.gd) checks the current binding on hover, focus, press and secondary input. Replaying an old right click also leaves the click count and quantity dialog unchanged. |
| Replacement art | A valid 320×100 PNG could be published for the selection sheet. It omitted the Use and Gold crops. | [AV](../../../main_project/scripts/av/inventory_art.gd) declares minimum crop extents. [DATA](../../../main_project/scripts/data/media_replacements.gd) checks the selected export's already decoded dimensions, before commitment. A corrected 320×200 file gets a fresh valid ticket. No extra stock decode or required asset. |
| Stack eligibility | The [collection owner](../../../main_project/scripts/item/collections.gd) used the winning template's eligibility and cap but always returned the type's provenance. | Report the selected policy provenance. The original type remains inspectable through its contract, as required by [RULE-025](../../design/systems/RULE/RULE-025.md). |
| Reference recovery | A broken type patch followed by a valid loose cap patch failed safely but had no contribution token or recovery choice. | The [policy validator](../../../main_project/scripts/data/item_collections.gd) identifies the offending reference field. Explicit omission of that file preserved the original template and later cap of two. The failed ticket could not commit. |
| Carry precision | A positive 43 mg load appeared as 0.00. Two decimals can also conceal a small difference from the limit. | Use [ITEM's exact display](../ITEM_CAPACITY_TENDER_CONTRACT.md) at these boundaries. The actual label showed 0.000043 kg without a unit suffix. Detached projections also checked each side of the limit by 1 mg. The classic header still fits. |

## Review boundaries

The [equipment harness](../../../main_project/tests/item_equipment_cases.gd)
stages a trusted factory, loads an installed folder package and captured
loose patches, prepares the full adapter composition and enters through
the main menu. The [mod cases](../../../main_project/tests/inventory_mod_cases.gd)
use the same published definitions and the real ITEM and Inventory calls
with controlled actors and a 100,000 kg carry bonus. They exercise the
following paths.

- A package supplies a 2 kg weight. A loose edit changes only the amount.
  The 32-item case uses 2.5 kg. Above 64 items the package and loose
  contributions exercise a finer accounting profile with a 1 mg unit.
  A separate profile is exempt. The load from the commit cache agrees
  with a full sum and the expected count of charged units. Item hover
  and Info still describe physical weight. Exemptions affect encumbrance.
- The source policy can enable automatic stacking for a weapon. The
  first eligible ID survived the merge. The ineligible weapon stayed
  separate. A mismatched acknowledgment preserved retry state. A
  matching handoff released both deliveries. The 32-item checks cover
  split, consumption, admission refusal, lost capacity, retry, explicit
  target rejection and numeric reinsertion after a transfer.
- The exact stock and M2 requesters opt into header-only admission.
  A derived requester that defines its own admission kept the full-row
  default. The controlled player received one decision per insert.
  Remote admission received complete detached before and after lists
  and enforced its limit. New IDs append in numeric order. Multiple
  changed identities retain the full sort.
- The installed selection sheet uses a solid violet test color to make
  incorrect atlas reuse visible. Its selected crops deliberately have
  no lettering. The loose view selects Use on opening, enables All and
  requests a six-pixel icon margin. The captured first and last cells,
  click routes, selected sheet, keyboard traversal, modal return, stale
  callback rejection, custom rune slots and native text mode selection
  were checked. The registered factory delegates to the stock view.
- The code review covered the locked DATA ticket and locale in the
  view, per-session policy and weight caches, invalidation at owner
  retirement and capacity reset on restore. No new persisted state,
  executable mod loader, trust grant, live reload or gameplay rule.
  Existing formula and type contracts still govern eligibility. This
  review introduces no shipped DATA or asset change.

For stock presentation, the pinned DFU 1.1.1
`Assets/Scripts/Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`
lines 493–516, 824–863, 1245–1267 and 2080–2096 cover selection, the
local carry label, click and dismissal. The same four 31×14 controls
still switch sheets, with one cue per press. The game keeps its existing
two-place carry display except at the precision boundaries above. The
stock PH Use screenshot and both original 1,000-item screenshots matched
their respective earlier PNG hashes. This comparison used pinned source
measurements and reviewed Godot renders, without a live DFU capture.

## Cost and remaining limits

Windows, Godot 4.7.2 stable ed1daf0bf, D3D12 Forward+, Intel UHD Graphics
630, 1152×648, 60 fps cap. One independent rendered run per column with
the same seed, input sequence and 1,000 quantity-one steel weapons across
two profiles. The earlier stress harness is the comparison fixture. Even
without the extra overrides it includes the controlled equipment package.
The separate PH check uses the stock player.

| Measured result | Original fixture | Extra overrides |
| --- | ---: | ---: |
| DATA preparation | 13.330 s | 13.336 s |
| Published resources / records | 93 / 40,631 | 95 / 40,636 |
| Construct, insert, accept and inspect 1,000 items with progress yields | 2.112 s | 2.115 s |
| Admission calls / rows copied for admission | 1,000 / 0 | 1,000 / 0 |
| Live carried buttons | 26 | 26 |
| First opening through draw | 99.42 ms | 100.24 ms |
| Reopen through draw | 42.10 ms | 63.04 ms |
| Synchronous full rebuild, median of three | 38.46 ms | 38.83 ms |
| Mode through draw, median of five | 1.57 ms | 7.23 ms |
| Full rebuilds on five mode presses | 0 | 0 |

The two new resources hold the media export and target. The other three
records are two weights and a template override. Preparation comes from
the registry timer, since source selection can finish before the menu
call. There were 667 charged units and 333 exempt weapons in the mod run.
Matched source manifests share 712 inputs and the engine. The mod
manifest adds the review case and the media fixture.

Short timings varied with frame phase. The first mod rebuild took 53.39 ms,
followed by 38.83 and 38.78 ms. An earlier mod run with ordinary precision
reopened in 43.82 ms. The final stock PH check retained all 54 buttons
through eight mode presses with zero rebuilds, 5.00 ms median to draw
and 18.49 ms median explicit rebuild. Live provider checks have a cost.
The median synchronous PH callback took 354 µs versus 81 µs in the
[earlier review](IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md).
The work happens on input, with no extra idle loop. Full projections,
eligible stack searches and providers that inspect all entries still
scale with collection size. These observations give no frame guarantee
or timing claim for arbitrary packages.

## Focused checks and evidence

```powershell
& ./main_project/tools/verify_inventory_stress.ps1 -Mode headless -Items 32 -ModReview
& ./main_project/tools/verify_inventory_stress.ps1 -Mode headless -Items 65 -ModReview
& ./main_project/tools/verify_inventory_stress.ps1 -Mode rendered -Items 1000
& ./main_project/tools/verify_inventory_stress.ps1 -Mode rendered -Items 1000 -ModReview
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus inventory
```

The 32-item recovery evidence predates the carry-label precision change,
registry timing observation and additional large-list cases. Those edits
do not affect reference recovery, the 2.5 kg input or owner checks. The
65-item pass used the final runtime before adding the two detached limit
checks. The final rendered passes include the later changes. The first
invalid-policy fixture ran its patch before the add. Renaming the patch
to sort last exposed the actual attribution failure. Interrupted or failed
checks count only as diagnostics.

| Observation | Run under `main_project/tests/.checks/` |
| --- | --- |
| Reproduced stale capacity, 32 | `inventory-stress-headless-3b12e70d5e1446d191cd95bf857fa1c4` |
| Reproduced stale capacity, 65 | `inventory-stress-headless-2e41b92167994ff6868742124dc1467d` |
| Reproduced retired hover and focus, 65 | `inventory-stress-headless-9cca33ba4c47413194a7e85451b0d455` |
| Reproduced invalid sheet acceptance | `inventory-stress-headless-3cf525ce9a464b8892f90b5c9ed454e8` |
| First repairs, 73 passed | `inventory-stress-headless-c76b676fff724455b8e260d75ebc7357` |
| Recycled controls, 60 passed | `inventory-stress-headless-94beca88d0104fb88a1cd27754dd35ac` |
| Invalid fixture order, excluded | `inventory-stress-headless-4b0fc002e8304cfa9452f9c469d75d43` |
| Reproduced missing reference token | `inventory-stress-headless-4e8def7806294ab6a3eb098a6b9cb310` |
| Omission, provenance and owner checks, 79 passed | `inventory-stress-headless-fa54ad9a75d24cd18f0b0c0d7d113eba` |
| PH before precision fix, 15 passed | `ph-crossing-rendered-e59bf5d9565e4c988b33868a38fda926` |
| Published companion layout, 64 passed | `inventory-stress-headless-99af645b48634287a28ca1b3d644523e` |
| Initial comparison, 42 passed | `inventory-stress-rendered-9ae31d1204b84f4ca3502b8cadb3cdf0` |
| Ordinary precision overrides, 67 passed | `inventory-stress-rendered-f62a1ab024714d509a770faa462d2be5` |
| Reproduced 43 mg shown as zero | `inventory-stress-headless-b45b57ef2cb64aa3b366f04ea0f5a955` |
| 43 mg visible, 66 passed | `inventory-stress-headless-ec88d48f1a5c4b2285fde8e42192cb99` |
| Final comparison, 42 passed | `inventory-stress-rendered-e1e5e44409a74ad7935937d98d287404` |
| Final modded 1,000, 71 passed | `inventory-stress-rendered-b83cb079c4554794ba923bf3807a4c2c` |
| Final PH Inventory, 15 passed | `ph-crossing-rendered-7de78333d249473ba08fa835f0b042c4` |

All 18 children exited. Cleanup verified containment and hashes, removed
36 generated cache files and rechecked 553 retained files. The manifest
is `main_project/tests/.runs/inventory-mod-review-7c77a677c6/retained.json`.
These 19 owned roots retain 554 files totaling 6,112,889 logical bytes.
No older output was cleaned.

The checks cover real publication, the specified controlled providers and
the stock PH Inventory. Independent third-party view implementations,
fresh-process restore qualification, broad mod or performance matrices
and Windows exports were outside these checks. Comprehensive verification
and exports remain deferred awaiting explicit user authorization.
