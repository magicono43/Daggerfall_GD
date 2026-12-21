# PH-14 and PH-18 portable lights and partial refuelling

**2026-12-21 · Windows · ready for focused human review.** This implements
the [issued assignment](../handoffs/PH-14-PH-18-PORTABLE-LIGHTS-AND-REFUELLING-PROMPT.md)
under [IMP-064](../tasks/IMP-064.md), [ITEM-018](../../design/systems/ITEM/ITEM-018.md),
[ITEM-015](../../design/systems/ITEM/ITEM-015.md) and PROJECT-DATA-D01.
Scope is the physical item action and its immediate providers in Explore.
The [PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md)
and [open rows](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery)
remain the delivery boundaries.

## Try it in the game

1. From **Fresh-entry outfit**, choose **Portable lights** and start
   **Explore Privateer's Hold**. Press **B**. Choose **Clothing & Misc** and
   **Use**. Select a full lantern. Dismiss the message. Its square is gold.
   Equip on a carried light also toggles the flame. No hand changes.
2. Exit Inventory and play for just over **20 unpaused seconds**. The light
   now has **99 / 100**. Reopen B. Info on the lamp shows remaining fuel.
   Use on the stack of two Oil bottles opens the list. Match the number,
   fuel and Lit indicator. Confirm that lamp with **Refuel** or Enter.
   Expect **100 / 100**, one full bottle and one holding **24 / 25**.
   The lit lantern continues its own unfinished interval.
3. Check both bottles with Info. Remove the partial bottle to the ground
   with no remote container open. Use Grab on the pile, then take the bottle back.
   Save normally, leave the process and load that save. Check the two
   volumes, lit source, remaining fuel and next debit. Only active time
   since the last debit counts. The loadout does not repeat.
4. Try a torch or candle and switch back. The former source goes out and
   keeps its fraction. A spent torch or candle disappears. An empty lantern
   stays available for oil. See [controls](../INPUT_DEFAULTS.md) and the
   [fast depletion override](#fast-depletion-override) below.

## Sources and deliberate choices

The [item provenance and mapping](../../../main_project/content/items/PROVENANCE.md#portable-supplies-2026-12-21)
records inputs, units and licensing. Compared the read-only DFU 1.1.1 pin
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/` with the actual
published inputs. Paths in the following table start at `Scripts/Game/`
unless otherwise specified.

| Source | Consequence for this implementation |
| --- | --- |
| `Items/ItemEnums.cs` 354–358, `Items/DaggerfallUnityItem.cs` 316, 566–567 and 694, `Formulas/FormulaHelper.cs` 2096 | Use the matching ordinary template IDs and art. DFU uses condition. Here physical wear, Cast When Used cost and fuel are separate. Oil can stack by exact state. |
| `Items/ItemHelper.cs` 1363–1374 | DFU can supply five torches, two candles and 100 gold. The project uses a selectable review outfit with the normal PH money and supplies. No chance table, resident or other kit was edited. |
| `UserInterface/ItemListScroller.cs` 337–345, 535–566, `UserInterfaceWindows/DaggerfallInventoryWindow.cs` 155, 406, 1507, 1661, 1771–1818, 1978–2050 | Follow local Equip → Use and post-action refresh, active background and separate remote pickup. Douse within successful checked transfer. DFU can clear earlier, select the first nonquest lantern and spend a whole fitting bottle. Here both endpoints are explicit and the remainder survives. |
| `DaggerfallUI.cs` 981–998 and 1328, `UserInterfaceWindows/DaggerfallMessageBox.cs` 29, 264–266, 304–338 and 645–662 | The item button has no extra click. Use a localized parchment notice. Pointer dismissal has an 83.3 ms guard and accepts left, middle or right. Confirm works through the focused button. No synthesized fire or depletion sound. |
| `UserInterfaceWindows/DaggerfallListPickerWindow.cs` 31, 69, 82–98 | No DFU partial-pour screen exists. Reuse the classic nine-row selector and scrollbar. Add ordinals, current/max, active label, detail strip, explicit Refuel and Back. The confirmation submits the existing dialog click (archive ordinal 360) once. |
| `Entities/PlayerEntity.cs` 157 and `EnablePlayerTorch.cs` Update | One active reference. DFU resets a shared float after more than 20 seconds, multiplies intensity by 1.25 and gutters below three. The project charges at the exact whole interval, keeps the excess per unit and uses wall time only for cosmetic cosine modulation. The low band is 0.65–1.05 at stock energy. No gameplay RNG or automatic torch. |

The six matching DFU strings are `lightDouse`, `lightLight`, `lightDies`,
`lightEmpty`, `lightRefuel` and `lightFull`. The [catalog](../../../main_project/content/text/portable_lights.csv)
replaces %it with a typed plain insertion. Only a whole stock bottle uses
the whole-bottle line. Partial, retained-empty, missing, inaccessible and
incompatible cases have distinct text. The Holy Candle's existing eight-field
profile and custom depletion text remain supported. Its primary action is
physical. Right-click in Use mode and G can select a separate eligible
power including unknown powers by default. Preserve the
[December 21 identification policy](PH-27-QUICK-USE-2026-12-21.md#binding-commitment-and-release).

## Implementation and lifetime

- [Construction](../ITEM_CONSTRUCTION_CONTRACT.md) and
  [outfits](../ARMOR_PRESENTATION_OUTFITS_CONTRACT.md#authored-definitions-and-fresh-selection)
  use the original scenario selector, kit validator and pool. The default
  stays unchanged. The authored kit has seven entries, a spellbook and soul
  container and 150 gold. The usual entry provider checks references,
  appearance, selected formula eligibility and combined capacity before
  allocation. The regular grant and automatic insertion accept their
  completed deliveries once. The typed construction definition and selected
  kit establish origin. Equipment-only slice keys would both split identical
  oil and invalidate plain contents. Fresh grants draw no random choice.
- [Inventory](../ITEM_EQUIPMENT_CONTRACT.md#stock-ui-and-supported-customization)
  owns its active grid, button bindings, focus, scroll and feedback. A
  short-lived child on the existing Inventory layer retains the bottle and
  numbered targets for inspection and a single confirmation. The selected
  surface sees at most nine disclosed rows and localized labels. It cannot
  submit IDs. The shell fences layer, window, render and assignment
  generations. Cancel, coverage, focus loss, repaint, scope retirement and
  settlement release the assignment. No provisional split or fee exists
  during selection. No hidden window owns an independent pause.
- [ITEM](../../../main_project/scripts/item/light_actions.gd) resolves current
  source and target under the same requester, session, player binding,
  inventory, content, identity, item revision and access restrictions.
  Only intervening burn ticks of the same uninterrupted active unit may
  advance its captured revision. The non-burn revision changes even for
  a switch away and back. The live list updates the lit row when its
  displayed whole fuel changes. There is no lookup of a replacement lamp.
- [Collections](../ITEM_COLLECTIONS_CONTRACT.md#requests-planning-and-commitment)
  stages the prior light, exact target, source remainder and any new unit
  in one plan. Recompute free capacity on confirmation. Transfer the smaller
  of current volume and available capacity. Zero space leaves both states
  alone. Keep a single bottle's ID. A split retains the original ID on the
  homogeneous remainder and allocates a new typed ID only for a surviving
  separated unit. A fully consumed unit requires no new ID. Check all
  states, restrictions, provider admission, [capacity](../ITEM_CAPACITY_TENDER_CONTRACT.md),
  guards and allocation before publishing. Numeric order and load follow the
  container revision. A surviving bottle weighs 0.25 kg even with 23 units.
  Changed volume or fractional progress participates in exact compatibility.
- [ITEM burn](../../../main_project/scripts/item/portable_light.gd) retains
  a unit's fuel, elapsed milliseconds and sub-millisecond nanoseconds for that
  possession's lifetime. The active key, locked profile and current CORE
  interval cursor serve only the current flame. The ordinary interval is
  bounded by remaining life before addition. Even 1,000,000 units at
  3,600,000 ms with carry fit signed 64-bit nanoseconds. Reject a foreign,
  ineligible or repeated packet. Account for every whole interval in one
  step. A successful transfer, ordinary immersion or switch douses without
  resetting progress. Fuel zero retires a disposable unit or leaves a
  retained empty with zero progress. MAGIC follows the exact dual-use
  source revision via `light_burned`. Exhaustion cancels unpaid aim and
  leaves released effects intact. No generic Breaks event is manufactured.
- MOVE supplies the breathing-point water observation. The shell projects
  the admitted flame into one camera-local OmniLight3D, frees it when
  inactive, and localizes an exhaustion result once for the HUD. No
  persistent notice, player illumination flag on a pile, simulation
  from rendering, automatic relight, ambient change or spell-light override.
  The controlled wet point leaves the real geometry and capacity admission
  in place. Dry entry and the exit/return course use actual PH geometry.
- [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md#preflight-and-publication)
  and [native completion](../SAVE_NATIVE_OWNER_CONTRACT.md) keep the
  current bits, fractions, bottle contents, identities, revisions, compatible
  definitions, membership and clock. Reject bad state before replacement.
  Rebuild only the validated carried source, then check MOVE after pose
  installation. Transient request, mutation and admission state lasts
  through synchronous settlement. Existing operation/capture gates exclude
  re-entry. SAVE has no pending pour, completed-action receipts, selection,
  UI callbacks, offline elapsed time or new migration.

## Presentation review

[DFU and project measurements for the shared selector](PH-27-QUICK-USE-2026-12-21.md)
and the named scripts above supply the reference. The pinned source and
available project reference material did not provide a live matching DFU
frame for these controls. No pixel-identity, photometric match or human
audition claim. The item lighting setting in DFU is the comparison case.

At 1152×648 the 320×200 Inventory uses 2.7×3.24 aspect-corrected classic
pixels. The 200×128 PICK00I0.IMG panel occupies approximately 540×415 at
(306,116). The list starts at logical (26,27) and spans 138×72. Arrow
rectangles are 9×9 at (179,10) and (179,108), with a 5×82 track at
(181,23). The gold item tint is RGBA (0.6, 0.5, 0, 0.5). Verify the normal
stock lettering, warning, scrollbar, highlighted row and two-line detail,
including first and last choices in the translated panel. The French
accented text uses the installed fallback face, visibly different from
the classic ASCII glyphs. The extension strip and confirmation labels are
project choices for explicit selection. Arbitrary custom label lengths,
other DPI/scales and physical controllers have not been qualified.

Reviewed same-facing cave captures `cave-unlit.png`, `cave-lit.png`,
`cave-low.png` and `cave-out.png`. Compare the wall and floor with the
same fixed sources, and the HUD notice after the final ordinary interval.
Inventory evidence includes `inventory-lit.png`, `lantern-info.png`,
`low-info.png`, `choose-lantern.png`, `full-lantern.png`, `partial-pour.png`
and `oil-info.png`. The mod run adds `loose-light.png`,
`translated-lanterns.png`, `last-lantern.png` and `translated-pour.png`.
Cue evidence counts real AV submissions separately from pixels. It does
not measure sound pressure, hardware latency or the exact DFU light phase.

## Findings and repairs

1. The initial picker was active but behind the opaque Inventory. Place
   it above that window. The rendered case samples the actual viewport
   against the corresponding panel pixels and checks input separately.
   The initial passing interaction run does not qualify visibility.
2. A whole-dictionary `special` edit could erase installed values or
   misattribute a bad fuel reference to a later color override. Merge
   the changed leaves and preserve the registry's per-field suppliers.
   The installed invalid capacity, missing semantic provider, zero rate
   and wrong-type reference were rejected atomically. Each diagnostic
   named its own file and supplied an omission token. Omit only that
   input, rebuild, reject stale tickets and keep the later loose blue.
   Real entry then burned one unit and successfully poured one.
3. The selected stacking policy applies to unlit eligible units only.
   Prevent merging an active source, enforce individual refillable
   identities and check the effective cap of a saved portable stack.
   Verify custom two-unit torches, a retained spent unit, a reusable
   empty oil bottle, another substance, waterproof ignition and timing.
4. Protect the click on an unlit unit across source changes, as well as
   clicks on a burning light. Clear callbacks on coverage or retirement.
   Test source selection after a page recycle. Keep the mod view's page
   detached. Early reader registration is necessary when a saved classic
   folder triggers automatic preparation. Instance factories are
   attested by the normal package and version checks.
5. The DFU message trace exposed an extra click and missing pointer delay.
   Keep physical grid and background dismissal silent. Test early and
   normal dismissal, one confirmation click, stacked quantity separate
   from volume, focus, controller navigation and held input. The earlier
   candle fixtures now dismiss the new messages before continuing.
6. Initial test defects included integer/float report formatting, a held
   fixture reference, controller selection before redraw, a water double
   missing WORLD geometry, and an old physics-frame wait for a Control
   repaint. The maintained live assertion now waits for actual page
   generation change with a bounded process-frame limit. It still checks
   99/100, unchanged grid generation, old callback rejection and one
   committed refill. No failed run counts as a pass.

## Working mod examples

Use a disposable profile. Paths below are relative to its storage root.
Apply changes before starting the game and select a fresh outfit. Keep
the exact plan for any saves made under it. A changed plan can invalidate
a save, including one created before this DATA expansion.

### Fast depletion override

Put the following in `Overrides/short-torch.json`. Start a new Explore
session with the portable outfit, light the torch and close Inventory.
It expires after one active second. Remove this file when finished.

```json
{
  "domain": "item.construction",
  "path": "profiles",
  "operation": "patch",
  "entries": [
    {"id":"dfu-item-247","value":{"special":{"fuel":1,"interval_ms":1000,"warning":1}}}
  ]
}
```

### Installed lamp and loose color

Create `Mods/PortableTrial/mod.json` as follows, enable the package and
keep the default collection rules for this small example.

```json
{
  "manifest_version": 1,
  "id": "portable.trial",
  "name": "Portable trial",
  "version": "1.0.0",
  "capabilities": ["data.item-construction-v1"],
  "content": ["lights.json"]
}
```

Use this for `Mods/PortableTrial/lights.json`.

```json
{
  "domain": "item.construction",
  "path": "profiles",
  "operation": "patch",
  "entries": [
    {"id":"dfu-item-248","value":{"special":{"fuel":12,"interval_ms":5000,"waterproof":true,"range":11,"energy":1.6,"color":"ff0000","warning":4}}},
    {"id":"dfu-item-252","value":{"special":{"volume":7,"empty":"retain"}}}
  ]
}
```

Use this for `Overrides/later.json`. Expect blue light, a five-second
interval and the same seven-unit retained bottles. Let two units burn,
then refill. One bottle remains full and another holds five.

```json
{
  "domain": "item.construction",
  "path": "profiles",
  "operation": "patch",
  "entries": [{"id":"dfu-item-248","value":{"special":{"color":"47c5ff"}}}]
}
```

The [maintained mod fixture](../../../main_project/tests/portable_light_mods.gd)
exercises these fields with additional records. It allows unlit torches
to stack by changing their identity to `stack` and enabling the light
type with cap two via `data.item-collections-v1`. It retains the spent
torch, supplies a second oil definition and an incompatible tenth lamp,
and extends the outfit through `data.m2-scenario-v1`. Exact oil profile
ID and substance matter. A refillable light always needs an individual ID.
The fixture also supplies French text and locale fonts. For trusted
replacements, stage the Inventory and quick-use view factories against
the selected package ID/version before the first DATA preparation, including
on cold startup. Select `item.equipment:profiles#stock-view.provider` and
`ui.quick-use:profiles#default.view`. The host keeps ownership of the
assignment. Native Inventory needs its existing `bind_native` contract.
Do not install the fixture's view-selection files without those host factories.

Rates are whole active milliseconds 1–3,600,000, fuel and per-bottle
volume are whole units 1–1,000,000, warning is 0 through capacity and
positive finite range and energy are at most 100. Color uses Godot HTML
color syntax. The `refuel` field names the oil profile or is empty.
`exhaustion` and `empty` each take `consume` or `retain`. An empty retained
bottle is inert here. Separate time bases, hand requirements, multiple
or placed lights, alternative conversions and unbound providers have
no executable semantics in this slice. Unknown profile options fail
validation. No world flame, weather, crafting, vendor or loot rebalance.

## Focused reproduction

For the stock preview on the review machine use the following PowerShell
command. It runs the controlled `lights-play` case, simulates pointer,
keyboard and controller inputs, advances selected eligible intervals and
writes the reviewed states to the new disposable directory it prints.
For normal play use the manual route above.

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_crossing.ps1' -Mode rendered -Focus lights-play
```

PowerShell 7.6.9 from the repository root on Windows, Godot 4.7.2 stable
`ed1daf0bf`, default classic source, warmed project imports, 60 fps cap,
32 zero seed bytes, DATA opening clock and isolated APPDATA, LOCALAPPDATA
and profile. Each standalone launcher allocates its own GUID. For each
reader, substitute the exact directory printed by that writer. The
incompatible check copies a committed generation to a fresh root.

```powershell
$course = './main_project/tools/verify_ph_crossing.ps1'
& $course -Mode headless -Focus lights-smoke
& $course -Mode headless -Focus lights-owner
& $course -Mode headless -Focus lights-play
& $course -Mode rendered -Focus lights-play
& $course -Mode headless -Focus lights-writer
& $course -Mode headless -Focus reader -ReadRun $stockWriter
& $course -Mode headless -Focus lights-changed -ReadRun $stockWriter
& $course -Mode headless -Focus special-items
& $course -Mode rendered -Focus special-items
& $course -Mode headless -Focus special-powers
& $course -Mode headless -Focus quick-strict
& $course -Mode rendered -Focus quick-writer
& $course -Mode rendered -Focus reader -ReadRun $quickWriter
& $course -Mode headless -Focus lights-review
& $course -Mode rendered -Focus lights-mod
& $course -Mode rendered -Focus reader -ReadRun $modWriter
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

The [launcher](../../../main_project/tools/verify_ph_crossing.ps1) guards
the classic manifest and records the selected scripts, fixture, content,
native libraries, engine, process exit and result. Working tree based on
`e680b2fd3584d0ad0bf6c341d48f298eaa8b6342`. Console SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Headless runs can report the existing Windows root certificate store
diagnostic. The launcher checks script errors and other engine errors
separately. Rendered evidence is D3D12 Forward+ on Intel UHD Graphics 630.

### Protected observations

- The [portable cases](../../../main_project/tests/portable_light_cases.gd)
  select a real title control and inspect all four real icons. The default
  retains ten dagger materials and three other weapons. The prior bow
  outfit retains bow and 30 arrows. The selected kit is delivered unlit
  without a hand assignment or a quick-use row.
- Two full 25-unit bottles, the first lamp at 98/100 with 19 seconds
  accumulated, the second empty. Pour two, keep 25 and 23 on distinct
  units and retain the active ID. Another eligible second gives 99.
  Transfer the same 23 to the other lamp and retire only that bottle.
  Compare projected and recomputed load and numeric membership after
  split, emptying and exhaustion. Test allocator denial, no space,
  wrong requester/content/actor, invalid target, switch and switch back,
  empty replacement, repeated confirm and no lantern after movement.
- One nanosecond before and exactly on the boundary, duplicate and long
  packets, independent fractions, submersion, dry relighting, torch and
  candle consumption, retained lantern and its reuse. Paused and live
  Inventory, one physical click or press, keyboard, pointer and simulated
  selected controller. A covered or recycled callback cannot spend.
  Only an uninterrupted active source may advance in a live picker.
- Real PH custody and remote refusal, failed moves, drop and take back
  of the active light and the partial bottle, an hour each of timed rest
  and loiter without debit. The crossing course uses a controlled same-layout
  Recall approach and the actual exit, outside walk and return. The carried
  lamp persists. The abandoned candle stays through departure and is
  retired on successful visit reset.
- Cold readers compare the first ready snapshot, clock, active identity,
  quantity, revisions, custody, value, weight, condition and contents.
  No duplicate grant, prompt, activation or pour. Check next debit and
  the saved remainder. Corrupt copies cover duplicate identity, overfill,
  volume, fraction, missing container, identity class, false provenance,
  a second lit light and out-of-bounds condition. The incompatible course
  changes the lamp rate and observes `unavailable_content` with outgoing
  world, pause, items and RNG intact. Wet restore is a controlled invocation
  of the derived environment check after a real dry cold restore.
- Adjacent cases use the prior SpecialLoot and IdentifyFirst inputs.
  Check the Holy Candle's ordinary flame, visible and concealed powers,
  separate right-click and G actions, unpaid cancellation, released
  effects, selected policy, real persistence and no duplicate fee.

## Cost and publication

The same independent PowerShell selector was run before editing and after
integration. Each used the five-block entry, the same eight controlled
SpecialLoot piles, ordinary observers and no extra capture or competing
measurement. The fixture inputs agree apart from disposable paths.
The protected results include exact boundary, actual active identity, no
occupied hand, custody, movement, immersion and exhaustion. The additional
assertions include the new notice and explicit dismissal.

| Headless special-items | Assertions | 100 × 1 ms off (µs) | 100 × 1 ms on (µs) | Content preparation (µs) |
| --- | ---: | ---: | ---: | ---: |
| Before | 158 | 1,140 | 4,416 | 15,950,177 |
| After | 170 | 688 | 4,271 | 16,570,383 |

The observed changes are −452 and −145 µs respectively. This single pair
does not establish a speedup. Preparation was 620,206 µs higher on the
second full gameplay launch. The separate stock audit below accounts for
the content changes. Machine noise, cache realization and scheduling remain
uncontrolled. No timing thresholds are inferred.

Exact roots and SHA-256 values in the order `source-identity.json`,
`special-items-fixture.json`, `special-items-result.json` follow.

```text
main_project/tests/.checks/ph-crossing-headless-2ace64935f954a7083af710c09bd4d58/
c7511685d42f0cd238cfdbdbdd7af250ea887d810dca232f7c5372d7ab34a11d
b32b3e01f178b2d678b962fa39dc629410579c4078d5b9e65f404395a0853339
0df9e73ca47d9b402a86bf57792ba4cb798300ea3732b26239f410b953dc2003
main_project/tests/.checks/ph-crossing-headless-7c0ead96c1714598ad2adcfd1a8f9bd0/
d63eb6e19a5c33db591889ce894faf10689dbb51e78f754729c3a726bb4a1971
c9b79f897a713ad03231097e5236ebef1734fea11e56d452db71df5d326c6eb9
3e90107eb561657b5f801f0b3f356eb2103b39e812ed8e67b2b8943fbde01a66
```

The shell skips inactive burn. ITEM keeps one index and one locked policy.
An active interval uses one water read at most, none for waterproof sources.
Constant-time debit handles arbitrarily many elapsed whole units. An unchanged
encounter proof and expiry cache advance with pure progress only. No pack
scan, sort, new owner query for definitions, or grid refresh on each tick.
Exhaustion is a one-time removal or douse plus disclosure and HUD delivery.
New actions validate all touched records and the projected load. The
selector walks the carried index once when opened. Only refillable units
need row detail. Visible page text and selection renew independently of
the grid. Reporting uses the existing texture counter and bounded fixture
samples. No new always-on profiler or receipt history.

| Rendered picker | First open µs | Subsequent opens µs | Each standalone visible-page refresh µs |
| --- | ---: | --- | --- |
| Stock two lanterns | 31,423 | 7,720 / 7,561 / 8,511 / 10,393 | 579 / 543 / 580 / 653 / 657 |
| Mod ten lanterns | 30,430 | 11,827 | 1,196 / 1,386 |

The first click in each fresh process includes two new texture realizations
through the shared art cache. Later opens and page refreshes realized zero.
The first opening spike remains measurable. No media work was moved to
startup. Both use nine controls. The larger set includes translated font
fallback and replacement pages, so the difference cannot be attributed to
row count alone. Open measures synchronous oil button dispatch through
surface presentation. Refresh calls the visible-page presenter separately.
Neither measures total frame latency. In both final live checks the page
generation advanced 22 → 23, Inventory stayed at 33, and the selection
remained on row two at 99/100. Rendered panel matches were 160/160 samples.

The initial [stock audit](../../../main_project/tests/stock_composition.gd)
reported 73/93/40,615 → 73/94/40,649 domains/resources/records. Reconciled
all changes before updating the guard. Construction 349 → 353, collection
policies 15 → 16 and one new portable-lights catalog with 29 entries.
The outfit extends an existing scenario record. The first reviewed and
final stock audits both had no remaining delta. Their setup DATA
preparation measured 9,270,614 and 9,165,632 µs, with first draw
2,621,352 and 2,656,249 µs. Keep the launch-route observations separate from
the matched gameplay measurements.

## Evidence ledger

Rows expand to `main_project/tests/.checks/ph-crossing-headless-<id>/`
for H, `main_project/tests/.checks/ph-crossing-rendered-<id>/` for R,
and `main_project/tests/.runs/launch-audit-headless-<id>/` for S.
Each row retains `source-identity.json`, `<stage>-fixture.json`,
`<stage>-result.json` and logs. Readers use `reader-source-identity.json`
and `reader-*` files beside the corresponding writer. Counts are passed
assertions unless a diagnostic is explicitly identified.

| Mode | Stage | ID | Result | Scope |
| --- | --- | --- | --- | --- |
| H | special-items | `2ace64935f954a7083af710c09bd4d58` | 158 | Matched baseline |
| H | lights-smoke | `cfa2d390a75941dda8f02c3e0a7a2945` | Diagnostic | Failed numeric fixture comparison |
| H | lights-smoke | `1503b883d4604fc58ee95c5b93ec0fa2` | Diagnostic | Rejected by launcher after reference leak |
| H | lights-smoke | `1d38c4acbdfd43268b7f528327df4785` | 42 | Early smoke |
| S | stock | `4438ccc405734d3fa46e15f72f7e7b51` | Diagnostic | Expected review mismatch, reconciled |
| H | lights-owner | `4ac14f3500ba460fa41d3ece92329c04` | 93 | Early transactions |
| S | stock | `ded9ada0d30b460a8262cb31ce15896e` | 11 | First reviewed inventory |
| H | lights-play | `e60e1209e6814330b2264da2e4de9225` | Diagnostic | Failed controller setup |
| H | lights-play | `ccbdec8a88c8414381bc9d10bf471a28` | Diagnostic | Failed controller redraw wait |
| R | lights-play | `1b092440ccbb47c9a5079d94ae5ebf2f` | Diagnostic | Visibility defect found on review |
| H | lights-writer + reader | `72237fc9d8924cfeb177a669f8cbd5c7` | 137 + 21 | Initial generation for changed-content test |
| R | lights-play | `cd8accd604504ca194cc9e0bc786a026` | 106 | First panel pixel check |
| H | lights-review | `2fa395e7a04a4c0aab47c03b9f87a88f` | 58 | Publication, omission and recovery |
| R | lights-mod | `7280398c88334378ab3eba224e4c6e38` | Diagnostic | Wet fixture lacked geometry |
| R | lights-mod + reader | `01c83d53d2084d06bde8f84b571196ba` | 70 + 17 | First mod continuation after fixing registration |
| H | lights-play | `1da78e6436cf4d45b77afd6fb7b787ff` | 100 | Intermediate controls |
| H | lights-owner | `af7203e2b4ba4bb5bc05110e9e9aaa7f` | 100 | Additional stale access checks |
| H | lights-changed | `fc243c9c3a804769807db0154fe1f5f4` | 19 | Changed lamp interval rejected |
| H | lights-play | `0b6fd3d0c2b84b4ab11a55eb2e4355ba` | 105 | Feedback timing |
| R | lights-play | `88383714ebe54057b39ef580028fbe24` | 117 | Feedback timing |
| H | special-powers | `d1aee506e551401e89d8e05d6bce8b34` | 288 | Earlier power check |
| H | quick-strict | `1c943bb336df401c86c47c6c2b641144` | Diagnostic | Failed to dismiss final notice |
| H | lights-owner | `62e57c868517485e992ec14ef5b71926` | 105 | Final transactions and movement |
| H | quick-strict | `796ee99bdbe041458438717db556ed0f` | 90 | Identification requirement |
| H | lights-smoke | `2b26c511ba4d4c4598b1117b84616899` | 50 | Three real kits |
| H | special-powers | `6bf69707ac594e01bcbeef733eb0c30b` | 288 | Power and exhausted aim |
| H | lights-writer + reader | `573b42be4dfa48fbb6cfe80f1625e586` | 141 + 23 | Visit retirement and cold load |
| H | special-items | `7c0ead96c1714598ad2adcfd1a8f9bd0` | 170 | Matched after |
| R | special-items | `9d5fe80b2e55458ba60b4440fcbbfeab` | 178 | Candle and physical Inventory |
| R | quick-writer + reader | `257b120a51ad412a81e3d42babe06b45` | 186 + 16 | Quick use and cold aim |
| R | lights-play | `8d1d4ffce1cf41e2994b63c9812461ed` | Diagnostic | Failed refresh wait |
| H | lights-play | `79232bda9f6f4d15ba490f27baad90b5` | 110 | Final controls |
| R | lights-play | `6e0e7e706c6145b487192a4395325eed` | 122 | Final stock captures |
| R | lights-mod + reader | `baf112dbab404ddba75cfcf95572fa85` | 74 + 17 | Final mod, cap and cold reader |
| S | stock | `9e491330c551478091cb0c540c9a682b` | 11 | Final reviewed inventory |

## Changed files

- `design_docs/development/` contains `ARMOR_PRESENTATION_OUTFITS_CONTRACT.md`, `INPUT_DEFAULTS.md`, `ITEM_CAPACITY_TENDER_CONTRACT.md`, `ITEM_COLLECTIONS_CONTRACT.md`, `ITEM_CONSTRUCTION_CONTRACT.md`, `ITEM_EQUIPMENT_CONTRACT.md`, `ITEM_PERSISTENCE_CONTRACT.md`, `PERFORMANCE_ENGINEERING.md`, `PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`.
- `design_docs/development/evidence/` contains `PH-14-18-PORTABLE-LIGHTS-2026-12-21.md`.
- `design_docs/development/tasks/` contains `IMP-012.md`, `IMP-014.md`, `IMP-017.md`, `IMP-018.md`, `IMP-023.md`, `IMP-024.md`, `IMP-064.md`.
- `main_project/content/items/` contains `PROVENANCE.md`, `collections.json`, `portable_lights.json`.
- `main_project/content/scenarios/` contains `ph_geometry.json`.
- `main_project/content/text/` contains `portable_lights.csv`.
- `main_project/scripts/data/` contains `item_collections.gd`, `item_construction.gd`, `slice_item_kit.gd`.
- `main_project/scripts/item/` contains `capacity.gd`, `collections.gd`, `construction_owner.gd`, `light_actions.gd`, `magic_utility.gd`, `persistence.gd`, `portable_light.gd`.
- `main_project/scripts/session/` contains `native_local_provider.gd`, `session_shell.gd`.
- `main_project/scripts/startup/` contains `provider_boundary.gd`, `startup_shell.gd`.
- `main_project/scripts/ui/` contains `inventory_classic.gd`, `inventory_feedback.gd`, `inventory_info.gd`, `inventory_input.gd`, `inventory_view.gd`, `lantern_picker.gd`, `portable_light_text.gd`, `quick_use_picker.gd`.
- `main_project/tests/` contains `enchanted_inventory_cases.gd`, `ph_crossing_cases.gd`, `portable_light_cases.gd`, `portable_light_mods.gd`, `quick_use_cases.gd`, `special_loot_visit.gd`, `stock_composition.gd`.
- `main_project/tools/` contains `verify_ph_crossing.ps1`.

### Coverage and retention

The first mod reader's two unsuccessful registration attempts are retained
under `before-registration/` and `before-factory/` in its writer root.
The corrected reader passed against that same generation. The two mod
writers had byte-identical installed and loose contributions. The final
reader additionally exercised the typed depletion-result interface.
The later owner and shell changes affected the depletion and interaction
paths. Those paths were repeated in the latest owner, stock UI, adjacent
candle and power, writer and reader checks. Earlier atomic publication
and incompatible-content results are retained for those specific checks.
The selected DATA fields, omission logic, lamp compatibility, cold preflight
and prior saved generation for the rejection test did not change.
Subsequent test-only artwork counters and the wait for a real Control
repaint apply to picker measurements and live input. They do not invalidate
the clock, visit reset, grant, power or native results. The pre/post
special-items fixture paths and identities above are distinct.

After every owned child exited, an ordinary activity check found no live
Godot process. The exact plan, containment and no-reparse checks, paths
and result are in `main_project/tests/.checks/portable-light-audit-20261221/`
(`owned.json`, `audit.ps1`, `cache-plan.json`, `retention.json`).
The two successful stock launchers compacted their own temporary input
trees. The final cleanup removed 102 reproducible shader cache files
and two stock baseline caches, 76,603,352 logical bytes. It verified
716 retained files, 32,322,589 logical bytes across 35 owned run roots,
excluding the small audit folder. Logs, input identities, saves, localized
mod files, failed diagnostics and captures remain. No copied project,
full build or export is retained. No global storage inventory or allocated
size measurement was performed. The original untracked handoff was preserved.
The final file check covered 54 changed paths, 51 new or changed
document links and four JSON examples. All changed runtime, content and
test files matched the combined final reader and stock source identities.
Git whitespace checks passed with Windows line-ending normalization warnings.
Changes are uncommitted.

### Limits

Physical immersion in an actual wet level, direct DFU screenshot and
audio comparison, broader mod combinations and human acceptance remain
unverified. PH-25, comprehensive qualification, broad regression,
performance and platform sweeps and Windows debug/release exports are
**deferred, awaiting explicit user instruction and authorization**.
This contribution does not close all of IMP-064, ITEM-018, any PH row
or milestone.
