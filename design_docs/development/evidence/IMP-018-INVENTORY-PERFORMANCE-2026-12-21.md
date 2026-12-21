# Inventory refresh performance · 2026-12-21

[IMP-018](../tasks/IMP-018.md) follow-up for [UI-013](../../design/systems/UI/UI-013.md)
and the [equipment contract](../ITEM_EQUIPMENT_CONTRACT.md). The user requested
batching classic button styles, eliminating discarded labels, switching modes
in place and measuring the result. Existing acceptance and milestone scope
are unchanged.

## Results

On a stock Privateer's Hold start, switching modes took one frame at the
60 fps cap in the measured run. Each press previously recreated the screen.
The [focused case](../../../main_project/tests/inventory_refresh_cases.gd)
opens with B, closes and reopens, waits 30 process frames, then presses Info,
Use, Use, Equip, Remove, Info, Remove and Use. It measures five separate
explicit session renders after the mode sequence.

| Stock rendered, 54 buttons | Before | After |
| --- | ---: | ---: |
| Full rebuilds for eight mode presses | 8 | 0 |
| Median press to Godot post-draw | 63.67 ms | 15.52 ms |
| Range across eight presses | 61.56–69.67 ms | 15.40–15.69 ms |
| Median synchronous mode callback | 51.5 µs | 81 µs |
| Median explicit full rebuild | 47.68 ms | 18.86 ms |
| Range across five rebuilds | 47.24–49.37 ms | 18.41–19.64 ms |

Median time to the draw fell **75.6%**. The synchronous callback now checks
freshness and changes the art itself. The previous callback queued the
expensive work for later. Full rebuilds took **60.4% less time**. These are
local observations on Windows, Godot 4.7.2 stable, D3D12 Forward+, Intel
UHD Graphics 630. The draw interval starts at the stock button signal and
ends at `RenderingServer.frame_post_draw`. It excludes physical input and
monitor latency. Explicit rebuilds only time `shell.render()`. The two
timers measure different work.

| Additional check | Buttons | Mode rebuilds | Median to draw | Median full rebuild |
| --- | ---: | ---: | ---: | ---: |
| Stock headless | 54 | 0/8 | unavailable | 17.36 ms |
| SpecialLoot, 25 carried, headless | 56 | 0/8 | unavailable | 19.19 ms |
| SpecialLoot, 25 carried, rendered | 56 | 0/8 | 11.58 ms | 20.58 ms |

The stock headless samples ranged from 17.09 to 32.92 ms. The larger
headless set ranged from 18.37 to 19.49 ms. Scheduling and frame phase
vary between runs. The earlier isolated investigation at the same base
revision (`tests/.runs/inv-a0ab26b640/Inventory-review.md`) recorded
49.51 ms headless and 50.93 ms rendered for five warm explicit redraws
with 25 entries. That run used additional nested timers and a different
mode sequence. The percentage comparison above uses the matched stock
case, without those probes.

The updated stock case reached a visible Inventory in 87.55 ms on first B
and 39.34 ms on reopening. The preliminary test could record a gameplay
frame before the menu opened. Its opening values are excluded. The earlier
investigation measured about 122 ms on a first stock opening with different
instrumentation. Cold artwork and paper-doll composition remain on demand.
Full refreshes can still exceed a 16.7 ms frame. No startup preload, per-frame
poll, gameplay FPS claim or timing threshold was added.

## Behavior and ownership

- [Classic buttons](../../../main_project/scripts/ui/inventory_classic.gd)
  apply grouped theme overrides before entering the tree and share styles
  per render. Compact controls retain accessible names, tooltips and focus.
  Only the fallback body list draws slot labels. The pixel hit surface has
  separate keyboard targets without redundant equipment thumbnails.
- [Inventory](../../../main_project/scripts/ui/inventory_view.gd) compares the
  painted generation, host, window stack, category, ITEM revision, content
  ticket and text generation/locale on a mode press. The four action crops
  retain their regions and change atlas sheets in place. Repeated selections
  still play one click. Current hover, selection, focus, scroll and both panes
  survive. The previous layer or a retired control cannot replay the click.
- [ITEM](../../../main_project/scripts/item/construction_owner.gd) exposes
  its existing operation serial as a conservative invalidation hint.
  Condition, fuel and unrelated operations can require a fresh projection.
  Admission still uses the original identity, item and equipment revisions,
  window generation and custody checks. The UI drops the comparison on
  refresh, close, retirement or disposal. No new gameplay, callback history,
  SAVE payload, published definitions, assets or dependencies.
- Category switches, changed ITEM data, transfers, modal transitions, notice
  clearing and customized native text layouts retain their repaint paths.
  Controlled review covered a real insertion outside the UI, a long scrolled
  list with a remote pane, a quantity dialog, a disabled mode under feedback,
  keyboard focus, equipped items, rejection, wear and the native
  `Examine` action override. The PH cases additionally exercised real
  reading, loot, drops and candle use.

## Presentation comparison

Pinned read-only DFU 1.1.1, `Assets/Scripts/Game/DaggerfallUI.cs` inventory
dispatch and `UserInterfaceWindows/DaggerfallInventoryWindow.cs` lines
43–46, 491–516, 579–673, 824–851, 1023–1033, 1245–1267 and 2080–2094.
See the [MIT notice](../../../main_project/content/ui/classic/DFU_LICENSE.txt).
The four native 31×14 button images at x 226, y 36/58/80/103 use the same
regions of `INVE00I0.IMG` and `INVE01I0.IMG`. DFU changes selected art on
the existing buttons. The stock labels are in the images. No new localized
wording is needed. Existing replaceable art, shared click submission, input
bindings, classic scale and Exit handling remain in place.

Every tested mode checked all four atlas regions and textures. Both 1152×648
stock Use captures were inspected and have the same SHA-256,
`E45EEBF3B23967E439D6144E03D9B964C94A5AD42585B3064C5275AD3A80BFAF`.
The 25-entry Use capture was also reviewed. This compares the pinned source
measurements and existing stock render. No live DFU build or physical
audio latency comparison was performed.

## Reproduction and retained evidence

Base `475aaf86ef00e94c6ce58cec68e7c6eab72f15c8`, fixed zero seed,
DATA opening clock, checked classic inputs. Each PH run has a separate
fixture, process log, source manifest and result. The launcher records 729
files. All four passing post-change manifests match the final runtime and
case files they track. Only the three implementation files and the new test
differ from the stock baseline manifest. The test added the visible-opening
guard, freshness, art and stale-control checks. The measured action sequence,
draw timer, rebuild timer and sample counts are unchanged.

Run `& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus inventory`
from the repository root. Choose `headless` separately and `-Focus special-items`
for the carried loot case. Under `main_project/tests/.checks/`, read
`result.json`, especially `observations.inventory_modes` and
`observations.inventory_open`.

| Case | Root | Result |
| --- | --- | --- |
| Stock rendered baseline | `ph-crossing-rendered-d0a964a20c6f446b9f769b5937b7c261` | 12 passed, timing baseline only |
| Initial headless | `ph-crossing-headless-1039ff3ad25c4db99de4f5e6308adff9` | Invalid, retired callback captured a freed button |
| Stock headless | `ph-crossing-headless-cb68ea8b295b45fbb77c2d21f05a62df` | 14 passed |
| Stock rendered | `ph-crossing-rendered-c4b3bff9c0e84b95a7173289e2bb9c4d` | 15 passed |
| Special items headless | `ph-crossing-headless-0edbef2e45b54a288765b568e77e3371` | 158 passed |
| Special items rendered | `ph-crossing-rendered-d564f11d63fc4e269185f8c1fabc0e42` | 166 passed |

The first headless engine diagnostic led to resolving the button by key
after the generation and window checks. The retained callback test remains.
The sandbox's certificate-store warning is covered by the existing launcher
exception. No other engine error was accepted.

`& ./main_project/tools/review_inventory.ps1 -SmokeTest` passed 218 checks
in `tests/.runs/verification-rendered-a90202cdf0624fbda85fe9610d067250`. The review
helper removed its copied project and caches after child exit. Parse logs,
the hash-matched baseline test and retained file hashes are in
`tests/.runs/inventory-opt-f9d64d4542`. After all child exits, containment, activity
and reparse checks, 31 shader cache files were removed and all 102 retained
PH files verified. The eight current-task roots retain 154 files, 19,573,207
logical bytes including captures and the review source archive. Global
storage was not measured.

Comprehensive regression and integration checkpoints and Windows debug and
release exports remain **deferred, awaiting explicit user instruction and
authorization**. No additional milestone, SAVE or platform qualification
is claimed.
