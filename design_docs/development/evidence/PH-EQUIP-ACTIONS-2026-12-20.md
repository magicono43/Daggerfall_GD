# Inventory equipment actions · 2026-12-20

[IMP-018](../tasks/IMP-018.md) follow-up to [cloak order and footwear](PH-CLOAK-FOOTWEAR-2026-12-20.md).
This check concerns equipping stock weapons, armor and clothing, including
what Inventory does when an attempt succeeds or fails.

## Placement and restrictions

Compared all 105 stock profiles against the read-only DFU 1.1.1 checkout.
Under `Assets/Scripts/Game`, see `Items/ItemEquipTable.cs` lines 94–149,
297, 406–568 and 598–649, `ItemEnums.cs` and
`Items/DaggerfallUnityItem.cs` methods `GetWeaponSkillUsed` and
`GetEquipSound`. Checked the corresponding DFCareer prohibition masks.
See the [DFU MIT notice](../../../main_project/content/ui/classic/DFU_LICENSE.txt).

| Stock records | Comparison |
| --- | --- |
| 18 weapons | Ten either-hand weapons, six two-handed weapons and two bows. Right before left for free hands, then right for replacement. Both hands conflict with a two-handed weapon. Bows can instead use the optional left-only layout. |
| 11 armor | Seven body pieces with separate pauldrons. Four left-hand shields use shield restrictions in place of body armor type. Plate material restrictions include shields. |
| 76 clothing | Men have 28 tops, seven bottoms, four footwear and two cloaks. Women have 23, six, four and two respectively. Robes and gowns take the shirt slot, Khajiit suits take pants. Appearance does not introduce an equip restriction. |

Weapon restriction groups by template number are short blade (113, 114,
116, 117), long blade (118–123), blunt (115, 124–126), axe (127–128)
and missile (129–130). Arrows (131) are ammunition. No additional stock
placement or class restriction edits were needed.

[ITEM-010](../../design/systems/ITEM/ITEM-010.md) and
[ITEM-011](../../design/systems/ITEM/ITEM-011.md) retain authority over
validation, explicit targets, displacement and unchanged requests.
[COMBAT-002](../../design/systems/COMBAT/COMBAT-002.md) deliberately
selects the opposite hand once on shield equip, allows selecting the
shield hand for unarmed attacks and omits DFU's extra bow switch penalty.
Grid quantity shortcuts and Take before equipping world loot applied to
this check. The later [direct loot follow-up](PH-LOOT-EQUIP-2026-12-20.md)
changes both for eligible remote gear.
Cosmetic variant cycling is separate from equipping.

## Inventory and timing

* `UserInterfaceWindows/DaggerfallInventoryWindow.cs` lines 324 and
  647–652 select Equip on ordinary entry and Remove for loot. Lines
  1870–1970 swap those actions for a single paper-doll right click.
  Right-click in Remove takes the item off. In Equip it leaves the item
  worn. The selected mode stays put.
* Lines 1322–1393 ignore arrows, report breakage before class restrictions
  and equip only after validation. ITEM still makes the decision. Only
  unmapped ammunition gets the silent fallback. Records 29 and 1068 from
  external TEXT.RSC (offsets 11229 and 62652) give “%it is broken.” and
  “Your class prohibits” / “you from equipping this.” Checked against
  Internal_RSC.csv. The short item name replaces %it. Strip centered line
  padding and the trailing format break for the parchment dialog.
  Dismissing it preserves mode. Only a committed equip submits an equip cue.
* Lines 729–756 report occupied hands still preparing on inventory close.
  `WeaponManager.cs` lines 673–691 report each positive countdown reaching
  zero. See also `DaggerfallUI.cs` lines 820–824 and Internal_Strings.csv
  lines 11–12 and 831 under `Assets/StreamingAssets/Text/Master Localization CSV Files`.
  The new English HUD catalog carries the three defaults.
* [Inventory](../ITEM_EQUIPMENT_CONTRACT.md) and
  [timing](../PLAYER_ATTACK_TIMING_CONTRACT.md) retain existing identity,
  pause, preparation and SAVE boundaries. Combat advances both timers
  before signaling their transitions. HUD notices expire in the existing
  scoped queue. No new clocks, processing history or snapshot fields.
  [Override examples](../../../main_project/content/items/LOOT_PROVENANCE.md#inventory-actions-and-equipment-feedback)
  cover presentation, messages and routing.

## Focused checks

Windows Godot 4.7.2 (ed1daf0bf), working tree based on `80b8568`.
Used `main_project/tools/review_ph_gold.ps1 -Mode <mode> -Focus <focus>`
and `profile_launch.ps1 -Mode headless -Stage stock`. The gameplay
fixture uses a fixed zero seed, controlled clock and 60 FPS cap.
Run roots are under `main_project/tests/.runs/`.

| Mode and selector | Passed | Root |
| --- | ---: | --- |
| Headless equip-stock | 36 | `ph-gold-stock-headless-b6a82582dbc24820b1bb8ec56412dbc0` |
| Rendered equip-mod | 43 | `ph-gold-stock-rendered-74e935cc32cf4527adf61c02521ead91` |
| Rendered equip-stock | 40 | `ph-gold-stock-rendered-d154b40d3071428b84785d3638ef1a4b` |
| Rendered loot-polish | 23 | `ph-gold-stock-rendered-a83a13273b3b4c759873834f0940e154` |
| Headless stock launch | 11 | `launch-audit-headless-2c09ffe408544ece9a9957ec94210a18` |

* Explore Privateer's Hold used the ordinary kit plus the archer arrow
  stack through an isolated scenario override. Opened with B, used the
  actual grid, clicked a weapon pixel on the doll, closed via Exit and
  waited for both hands. For two refusal callbacks only, set live dagger
  condition to zero for the first and a forbidden short blade trait for
  both. Restored both inputs synchronously. Verified refusal order, no
  gear or cue changes, dismissal, legacy options and invalid definitions.
* Stock Dagger and Mace showed 1,530,612,246 ns right (including removal
  and re-equip) and 2,040,816,327 ns left on close. Both runs reported
  one completion per hand. Installed `equipment.feedback` selected Info,
  disabled the alternate click, replaced all three responses and showed
  “Preparing”. With no dagger removal the right timer was 510,204,082 ns.
  A loose HUD route muted both readiness notices without losing either
  completion. The separate loot case retained Remove, ordinary pickup,
  quantity handling and release of the empty pile.
* Reviewed the rendered stock and modified dialogs and HUD captures.
  Stock refusal text is centered on one and two lines respectively.
  Both current hand names and subsequent readiness lines fit the HUD.
  Comparison used pinned source controls and strings. No live DFU run,
  physical-device or audible playback test, or new native round trip.
  Cue checks cover submissions.

## Cost, corrections and retention

The existing combat step checks two scalars and skips timer writes when
both are idle. No presentation polling. Inventory close only projects
current equipment for pending preparation with the route enabled.
At most two occupied hand names are needed. No frame-time benchmark.

The preceding full composition had 70 domains, 88 resources and 40,062
records. The first stock audit `launch-audit-headless-37a2fe1d4e924a16b1bfe31db53a00c6`
detected exactly one new HUD catalog resource and three messages. After
updating the inventory, 70/89/40,065 matched. Single samples from the
[preceding launch](PH-CLOAK-FOOTWEAR-2026-12-20.md#cost-and-retained-evidence)
and this check follow. They do not establish a timing trend.

| Cost | Previous | Current |
| --- | ---: | ---: |
| Folder selection | 11.602 s | 11.437 s |
| Equipment validation / copy / release (ms) | 2.960 / 24.284 / 10.359 | 2.876 / 23.432 / 10.821 |
| Text validation / copy / release (ms) | 0.037 / 14.505 / 5.689 | 0.036 / 14.387 / 6.241 |

The initial `ph-gold-stock-headless-8cd1034607f94ae7a2d0e352b9db318c`
caught the padded lines and timed out during shutdown after recording
the failed result. Both corrected stock runs exited successfully.
Only the five successful runs above count toward the 153 assertions.
The Windows certificate-store diagnostic appeared in all five. Both
the preceding and current stock launch also reported one ObjectDB
instance at exit. No such leak warning in the four inventory runs.

Verified the five compacted input archives and matched 16 relevant input
hashes per inventory run and 13 for launch. Preserved reports, logs and
captures. The two unsuccessful runs retain 251,299 and 147,934 bytes of
inputs and diagnostics respectively. No copied builds or caches remain
in these seven roots.

Comprehensive equipment and project qualification and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
Prior acceptance and milestone gates are unchanged.
