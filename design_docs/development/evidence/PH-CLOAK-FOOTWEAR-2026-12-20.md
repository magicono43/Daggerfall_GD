# Cloak order and footwear · 2026-12-20

The user requested DFU behavior for both equipment differences found in
the [equipped image comparison](PH-EQUIPPED-IMAGES-2026-12-20.md).
This revises the stock choices in [IMP-018](../tasks/IMP-018.md) within
[ITEM-010](../../design/systems/ITEM/ITEM-010.md) D01–04 and D07–09.

## Source and gameplay

The pinned MIT-licensed DFU 1.1.1 source under `Assets/Scripts/Game/`
and the external classic inputs remained read-only. See
`main_project/content/ui/classic/DFU_LICENSE.txt`.

- `UserInterfaceWindows/DaggerfallInventoryWindow.cs` hides equipped
  entries, sends a carried click in Equip mode through `EquipItem`,
  updates armor for outgoing and incoming items and refreshes the window.
  An equipped click removes the item. `Items/ItemEquipTable.cs` lines
  294–304, 508–510 and 561–563 choose Cloak2, then Cloak1, falling back
  to Cloak2 when both are occupied. `Utility/PaperDollRenderer.cs`
  checks Cloak2 first for the interior. Stock automatic selection now
  uses that order for casual and formal cloaks in both clothing groups.
- The armor and clothing mappings at lines 423–424, 493–497 and 547–551
  use Feet. `Entities/DaggerfallEntity.cs` lines 589–616 include the
  first three clothing footwear types per group in physical armor.
  [Protection](../ITEM_PROTECTION_POWERS_CONTRACT.md#stock-source-choice)
  already gives them −15. Sandals contribute zero and still exclude armor
  boots. No changes to protection values, armor materials or condition.
- The stock [equipment profiles](../../../main_project/content/items/equipment.json)
  change only twelve placement arrays. Four reverse the order. Eight
  reserve `shoes` and conflict with `feet`. Keeping the exclusion on
  clothing preserves the armor definition used by player and NPC kits
  and lets a mod enable one pair independently. The existing ITEM
  predicate checks conflicts in both directions. Explicit placements,
  worn-item no-ops and replacement permission remain authoritative.
  The stock UI uses automatic placement with replacement enabled.
  It still submits an equip cue only for a new committed change. No new
  controls, text, timing, drawing rules or sound resources.

## Mod and state boundaries

See [installed and loose examples](../../../main_project/content/items/LOOT_PROVENANCE.md#cloak-order-and-footwear-conflicts).
The ordinary `item.equipment` profiles and existing reference validation,
load order, locked definitions and request paths apply. Mods change
ordered placements per profile. They can permit simultaneous footwear
without making shoes occupy the armor slot. In that case both protective
items contribute under the existing physical sum policy.

The ITEM binding references an inventory item for as long as it is worn.
Displacement preserves the possession and releases its slot and protection
contribution. The existing transition participants finish delivery before
the inventory releases it. No additional state or work history. Native
[owner validation](../SAVE_NATIVE_OWNER_CONTRACT.md) compares selected
definition fingerprints, exact placements, references and conflicts.
An older save with a changed cloak or clothing footwear profile equipped
may fail compatibility. This change does not remap old bindings, silently
remove items or add a migration. The same caution applies when changing
mods.

## Targeted checks

Windows Godot 4.7.2 `ed1daf0bf`, working tree based on `80b8568`, 60 FPS
cap, isolated storage, fixed zero seed and controlled clock. Roots below
are relative to `main_project/tests/.runs/`. The clothing selector uses
`review_loot_assignment.ps1 -Headless -Clothing`. Outfit selectors use
`review_dungeon_treasure.ps1 -Mode <mode> -Focus <selector>`. The fixed
drops come through the real Privateer's Hold treasure record 218,
with a table and two extra guaranteed pools supplied by the test.
The stock case keeps all equipment placements as shipped.

| Check | Result | Run |
| --- | --- | --- |
| Headless clothing | 1,094 passed | `loot-assignment-07bad64022584febbcd96b0f9f381c06` |
| Initial headless `outfit-writer` | Failed fixture, superseded | `dungeon-treasure-headless-f0f00dd112ab4032910fa625f677e2a6` |
| Headless `outfit-writer` and separate `outfit-reader` | 54 and 23 passed | `dungeon-treasure-headless-345a2db664e149ffbbcb4af6ccf47b28` |
| Rendered `outfit-installed` | 36 passed | `dungeon-treasure-rendered-30f38dca45364a1dae3de2f906957af4` |
| Rendered `outfit` | 44 passed | `dungeon-treasure-rendered-bf50a890637d458bbe23b02a172b00ba` |
| Rendered `outfit-loose` | 36 passed | `dungeon-treasure-rendered-dfe71076076f451aa1dd01f32df7071f` |
| `profile_launch.ps1 -Mode headless -Stage stock` | 11 passed | `launch-audit-headless-af1497dedce144fd852edc1ceac069d4` |

The first gameplay attempt expected 100 (bare feet) after replacing
boots with shoes. The actual value 85 matched the existing eligible
footwear rule. The corrected fixture checks the shoes' −15, checks both
providers on mod runs and requires successful swaps before writing a
save. No runtime change was needed. The failed attempt is excluded
from the totals.

- The headless clothing sample checks both groups' 12 mappings,
  the unchanged armor boot mapping, valid cloak data, duplicate anchors
  and an unreserved anchor. The gameplay checks exercise Grab, Remove,
  Equip and tab changes with simulated input. Direct ITEM requests also
  check a worn cloak no-op and refusal without replacement permission
  for a third cloak and each footwear direction. Bindings, revision and
  protection remain unchanged on refusal.
- Stock assigned casual cloak 124 to the outer slot and formal cloak 126
  to the inner slot. Casual cloak 125 replaced only 124, which retained
  its condition and inventory identity. Boots 123 and shoes 127 were
  swapped both ways. A separate process loaded the final two cloaks
  and shoes with exact ITEM state and the same foot protection.
- The installed `outfit.rules` package changes the casual cloak preference
  and permits shoes 186 alongside armor boots. The loose file restores
  only cloak order. Both the effective providers and actual owner results
  are checked. The installed mod kept the formal cloak outside.
  The loose override kept the mod's simultaneous footwear. The two-cloak
  screenshot matched stock byte for byte before the third equip.
- Rendered Inventory captures use the same character, gear and 110 × 184
  paper doll. With two cloaks the stock exterior is green, the modded
  exterior turquoise. After replacement the stock blue hooded cloak is
  outermost. With shoes alone the stock foot label is 3 (85 internally).
  The installed and loose cases show 9 (55 internally) with both items.
  These match `UserInterface/PaperDoll.cs::RefreshArmourValues` for this
  unmodified actor. Comparison used pinned DFU source and rendered Godot
  output. A live DFU client, physical devices and cue timing were not
  independently verified.

## Cost and retained evidence

The change adds one slot to each affected shoe's conflict check and
leaves cloak placement counts unchanged. Comparisons still use only
the current equipment set at equip or restore. No new catalog scans,
idle work or polling. Compared with the [preceding stock launch](PH-EQUIPPED-IMAGES-2026-12-20.md#cost-and-retention),
the complete stock composition remained 70 domains, 88 resources and
40,062 records. Equipment validation took 3.064 then 2.960 ms, copy
25.108 then 24.284 ms, release 11.061 then 10.359 ms and folder
selection 11.703 then 11.602 s. These single samples cannot establish
a performance trend.

The six passing roots retained compact reports, verified input archives
and applicable screenshots. The initial failed fixture retains 1,462,395
bytes of diagnostics and inputs, including its isolated generation.
No copied builds or caches remain. Verified the 33 recorded clothing
inputs and 18 relevant source, fixture and data files for each successful
outfit run. The clothing check does not load the outfit scenario.
The corrected gameplay assertion affects only the outfit checks.

All 1,298 targeted assertions passed in the successful runs.
Comprehensive equipment and project qualification and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
Prior acceptance and milestone gates remain unchanged.
