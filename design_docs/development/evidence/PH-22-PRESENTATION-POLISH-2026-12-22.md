# Creator, inventory and notebook follow-up • 2026-12-22

Player review after [PH-22 entry](PH-22-CREATED-ENTRY-2026-12-21.md).
See [IMP-015](../tasks/IMP-015.md), [IMP-018](../tasks/IMP-018.md),
[the equipment contract](../ITEM_EQUIPMENT_CONTRACT.md) and
[PH-14 reading](PH-SPECIAL-READING-2026-12-20.md).
The player withdrew the sound request during the review. No audio change.

## Findings and changes

The pinned reference is `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
DFU code and mappings are MIT licensed as recorded in the
[inventory provenance](../../../main_project/content/items/PROVENANCE.md).
Classic art, palette, fonts, books and text stay in the external installation.
I compared stock Godot renders at 1152 × 648 with the original art and DFU
source dimensions and strings. A matching live DFU capture was unavailable.

* In `Game/UserInterfaceWindows`, compare `CreateCharRaceSelect.cs` lines
  92–131 and `CreateCharGenderSelect.cs` lines 49–56. Returning to the map
  after No had left the action ID selected. Clear transient choices before
  dispatch. Keep the existing centered [creator layout](IMP-015-CREATOR-FIT-2026-12-21.md)
  and click cues. Mouse movement or press hides the focus style on the
  current button. Tab, directional navigation and controller actions restore
  the original style. The input mode belongs to the open creator. The page
  owns button styles and the viewport callback until page disposal.
  One focus change affects a single button. No idle scan. Preserve logical
  focus and accessible captions. Keep useful tooltips such as the F1 menu,
  abbreviated attributes, empty skill slots and clipped list entries.
* `Game/Items/DaggerfallUnityItem.cs` lines 1728–1854 use world art for
  miscellaneous items. The starter Spellbook has a template identity and
  lacks wearable appearance fields. It used to fall through to wrapped
  text. Use its resolved template (stock `dfu-item-132`, TEXTURE.209 record
  4) only in the absence of explicit art. A template lookup populates the
  content-ticket cache. Disposal clears it. Sixteen further lookups used
  the same texture and added zero visual or icon entries.
* `DaggerfallInventoryWindow.cs` lines 1132–1149 and 1597 onward share
  `ItemHelper.GetItemInfo` (759–845) and the fields in
  `DaggerfallUnityItemMCP.cs` (110–177). Unsupported macros previously
  removed entire damage and protection lines. Use the resolved weapon
  endpoints plus the material adjustment, with no target or actor rolls.
  For armor use the single piece's signed accuracy contribution and the
  paper doll's divisor. Compare `DaggerfallUnityItem.cs` lines 969–1072.
  These are one weapon or two armor point reads at disclosure, independent
  of bag size. No catalog scan or work on idle frames.
* Both views use stack weight and worth where requested by TEXT.RSC.
  The book header supplies the selected edition's title and author when
  available. Without credits retain the existing localized reading summary.
  Keep the project's exact wear counts alongside the DFU adjective in Info.
  Hover shortens authored unit, damage and armor labels and keeps the
  original seven-pixel font at 0.43 scale. The panel reduces line spacing
  only as needed for wrapping. Preserve literal inserted names and keep
  revealing values off unidentified equipment. No change to combat, item
  state, knowledge, shipped DATA inventories or SAVE.
* `DaggerfallQuestJournalWindow.cs` lines 95–108 loads LGBK00I0.IMG.
  The classic conversion in `DaggerfallUI.cs` around line 1236 keys on
  palette index zero. The old opaque decode painted black around tears.
  Use that index for this IMG, preserving dark ink and replacement alpha.
  The baseline hash for the existing bottom-tab repair now matches the
  corrected pixels. No color guessing or per-frame mask. At (14,137)
  and (315,113) alpha changed from 1 to 0. At (130,97) it remained 1.

## Reproduce the focused check

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\profile_launch.ps1' -Mode rendered -Stage created-polish -TimeoutSeconds 160
```

Use `-Mode headless` for the independent nonvisual check. The launcher
reports its isolated output directory under `main_project/tests/.runs/`.
This is an automated preview with simulated input and no player save.
The [fixture](../../../main_project/tests/presentation_polish_cases.gd)
enters through New Game. It clicks High Rock, declines and reopens, switches
Tab to mouse, chooses Female, opens the class list, scrolls to Custom and
dismisses a skill picker. It exercises D-pad input and the corner menu.
After exit a controlled Breton Mage draft uses the existing creator and
Begin Game path to open Privateer's Hold. B shows the carried Spellbook.
The actual steel shortsword shows 1–8 damage and Info shows 450 / 450.
J opens the empty notebook and Escape closes it.

Extra description cases use detached item projections with stock DATA.
These include iron dagger 0–5, Daedric broadsword 7–18, steel bows 4–16
and 4–18, cuirasses +3/+6/+9/+21, shields +1/+4, broken and hidden equipment,
an arrow stack, whole and fractional kilograms, book credits and selector
validation. The shield wrapping example supplies text to the stock panel
without granting the item. Its six lines now fit at spacing 5. A four-line
weapon retains spacing 7. Item use, combat and persistence were unchanged.

## Evidence and limits

Godot 4.7.2 stable ed1daf0bf on Windows, D3D12 Intel UHD 630 for rendering.
Base `30d2bb8c8161cabb13f556d3c3e66295e4ec7c40` with local changes.
The final processes recorded identical sets of 1,081 file identities,
including the selector and fixture, in `source-identity.json`. The fixture
was `launch-audit-v1`, stage `created-polish`. See `created-polish-result.json`
for the individual results. Exact owned directories follow.

| Directory in tests/.runs | Observation |
| --- | --- |
| `presentation-30d2bb8` | Isolated compile checks and cleanup helpers |
| `launch-audit-rendered-202731399e6f42cf8d51df8a9b026e0a` | Fixture error using optional All filter. Corrected to stock Misc |
| `launch-audit-rendered-bdedef418cc84135be56ae9cb16bc37c` | Pre-edit baseline. 82 setup checks, confirmed reported defects |
| `launch-audit-headless-bb5c00a0305543e28a6e3252a0310f16` | Initial headless run passed 97 checks |
| `launch-audit-rendered-905378f68ff042d1933f38c6d88b4aa4` | Initial rendered run passed 111 checks |
| `launch-audit-headless-05ec774d738744359703c371798644f6` | Expanded check reproduced five of six visible lines |
| `launch-audit-headless-b87f50382bcf480caf3464100a551bd4` | Final headless, 128 passed |
| `launch-audit-rendered-f2829eec7747412591a520c27679e3ad` | Final rendered, 128 passed |

Inspected `fit-reopened.png`, `fit-gender.png`, `fit-bag.png`,
`fit-weapon-hover.png`, `fit-weapon.png` and `fit-notes.png`. All six were
byte-identical on the final rerun. Also reviewed the final `fit-custom.png`
and controlled `fit-armor-text.png`. Verified inactive roots and recoverable
archives and removed disposable profiles and reproducible caches. The eight
roots retain 104 files, 42 archived members and 3,213,751 logical bytes.

The single ObjectDB warning on shutdown was present on the baseline.
Its cause remains unresolved. Headless also logs the allowed Windows
certificate-store diagnostic. No hardware controller, alternate language
pack, live DFU, exhaustive item catalog or saved-character replay check.
Comprehensive creator, inventory and project regression, joint milestone
checks and Windows debug and release exports remain deferred, awaiting
explicit user instruction and authorization. No acceptance change.
