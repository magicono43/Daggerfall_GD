# Inventory with 1,000 individual items · 2026-12-21

[IMP-018](../tasks/IMP-018.md) follow-up for
[UI-013](../../design/systems/UI/UI-013.md) and the
[equipment contract](../ITEM_EQUIPMENT_CONTRACT.md).
This was the user-requested 1,000-item test and directly affected Inventory
behavior. The [earlier mode and refresh changes](IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md)
are already present in this baseline.

The [later ITEM measurements](IMP-017-INVENTORY-GRANTS-2026-12-21.md)
trace the 37.93 s population cost recorded below and reduce it to 2.11 s
in the same rendered test. The original UI timings remain here for comparison.

## Matched measurements

Windows, Godot 4.7.2 stable ed1daf0bf, D3D12 Forward+ on Intel UHD Graphics
630, 1152×648, 60 fps limit. Each column is one independent rendered
process with the same controlled population and input sequence. Durations
are in milliseconds. Percentages use the unrounded samples.

| Work | Samples | Before | After | Reduction |
| --- | ---: | ---: | ---: | ---: |
| First opening through draw | 1 | 506.69 | 106.11 | 79.1% |
| Reopen through draw | 1 | 414.15 | 43.52 | 89.5% |
| Synchronous full rebuild, median | 3 | 376.40 | 39.44 | 89.5% |
| Mode button through draw, median | 5 | 16.28 | 2.39 | 85.3% |
| One-row arrow through draw, median | 8 | 3.91 | 2.95 | 24.4% |
| Scrollbar jump through draw, median | 3 | 5.78 | 4.18 | 27.7% |
| Last item Info through draw | 1 | 481.63 | 56.64 | 88.2% |
| Live carried item buttons | 1 | 1,000 | 26 | 97.4% |
| Inventory host panel descendants | 1 | 4,127 | 231 | 94.4% |

The first implementation replaced every departing control. Rebuilds fell
to 38.66 ms, but jumps rose to 12.20 ms. Reusing buttons and frames
reduced that median to 7.46 ms with a 21.29 ms high. The final version
also keeps icon nodes, skips unchanged arrow art and combines thumb
positions before layout. The three final jumps took 3.97, 4.18 and 4.32 ms.
The slowest single-row step took 6.69 ms versus 5.38 ms originally.
Full rebuilds ranged from 38.30 to 40.07 ms, down from 375.74–379.72 ms.
Frame phase and engine scheduling affect short samples, especially modes
and scrolling. These observations do not establish an FPS or latency guarantee.

The [fixture](../../../main_project/tests/inventory_stress_cases.gd)
builds a carried inventory via the equipment harness's real ITEM construction,
quantity-one `no_stack` insertion and inspection. It verifies stable order,
distinct identities and membership before opening. Two steel weapon
profiles, `dfu-item-113` and `dfu-item-115`, repeat in a 2:1 pattern.
All 1,000 entries match Weapons & Armor. This stresses list size with
repeated artwork. The test uses the controlled actor's 100,000 kg bonus,
zero seed, controlled clock, menu pause and disposable session. Gameplay
capacity and content are unchanged.

Constructing and admitting 1,000 items **one at a time** took 38.24 s
before and 37.93 s after, including yields after each 50. This setup
precedes the timers. It exercises repeated owner mutations and validation
on a growing collection. Bulk admission speed remains an open cost.
The UI changes leave that path alone. They also leave the detached ordered
projection and category filtering proportional to collection size on
full refresh. Any full rebuild at this size can still exceed one frame
at 60 fps. No eager preload or idle update loop was introduced.

## Behavior and implementation

- The [classic layout](../../../main_project/scripts/ui/inventory_classic.gd)
  retains the small grid up to four 16-item pages. Each larger carried or
  remote pane has a [bounded grid](../../../main_project/scripts/ui/inventory_grid_window.gd)
  with a full two-column scroll extent. It keeps eight visible rows, two
  rows on either side and one partial row. The nominal 25×19 cells, crop
  sequence, 19-pixel step and 152-pixel viewport stay fixed. The final
  1,000-item scroll offset is 9,348 pixels.
- A pane holds one filtered, detached projection for the life of its
  painted surface. Overlapping cells stay in place. Reusable cells lose
  their old handlers, labels, highlights and captures before rebinding.
  Hovered, focused and pressed buttons are excluded from reuse. The
  [view](../../../main_project/scripts/ui/inventory_view.gd) checks the
  current capture request as well as window and generation on a press.
  Currency and equipped visibility policies are read once per pane.
  The native text layout retains all its controls. There is no new ITEM
  authority, mod schema, history, SAVE field, asset or library.
- Idle and mode presses preserve the surface. Arrow steps, half/top/end
  jumps, first-draw row visibility, returning from Info on the exact
  item, a retired press after remount, releasing a held pointer across
  pages, equipping the last weapon and keyboard navigation across rows
  were checked. One burst of 24 thumb changes made 26 captures. The
  65-item case also crosses to the small grid after equipping an item.
- Pinned read-only DFU 1.1.1 `Assets/Scripts/Game/UserInterface/ItemListScroller.cs`
  lines 190–221, 315–347, 401–430 and 536–559, and
  `UserInterfaceWindows/DaggerfallInventoryWindow.cs` lines 366–394
  supply the visible slot and scroll reference. See the
  [MIT notice](../../../main_project/content/ui/classic/DFU_LICENSE.txt).
  Godot keeps extra offscreen controls for keyboard and controller focus.
  Existing stock art, localized names, sounds and dismissal are reused.
  No live DFU executable or physical audio timing was compared.
  Both final stock page captures were inspected. Their PNG hashes match
  the original rendered 1,000-item pages byte for byte. First page
  `3AD47C7B48519E391636524CCC5FEBD6E93DB9D8E1031D84FB952FB7F81C2BE7`,
  last page `F74047BAED4B01B5B08167BD890915831296460531ED2567EF24EFCE39BF328C`.

## Verification and reproduction

From the repository root the [focused launcher](../../../main_project/tools/verify_inventory_stress.ps1)
accepts `-Items 32` through `-Items 1000`. The 1,000-item scope was
expressly requested for this investigation.

```powershell
& ./main_project/tools/verify_inventory_stress.ps1 -Mode rendered -Items 1000
& ./main_project/tools/verify_inventory_stress.ps1 -Mode headless -Items 1000
```

Read `result.json` under each printed root, especially `observations.stress`.
Keep processes separate. Open and interaction measurements use
`RenderingServer.frame_post_draw` in rendered mode. Headless interaction
times stop on callback return, before deferred work. Headless opening
samples wait for the next process frame. Full rebuild times measure
`ui.render()` synchronously in either mode. The independent headless run
also retained 26 item buttons and 231 panel descendants, and had a
35.79 ms median full rebuild. Its first rebuild took 61.67 ms and the
next two took 35.75 and 35.79 ms.

Source base `475aaf86ef00e94c6ce58cec68e7c6eab72f15c8` plus the uncommitted
refresh work. Each run has an isolated fixture, inputs, process status,
engine logs and `source-identity.json`. Comparing the 711-file baseline
manifest against both final 712-file manifests found only
`inventory_classic.gd`, `inventory_view.gd`, the new
`inventory_grid_window.gd` and the test case changed. Both final manifests
match the files they track. The additional assertions inspect control
counts, first-draw readiness, callback safety and interaction after timing.
The original population, timed operations and sample counts were preserved.

## Short lists and normal play

The 32-item headless control changed from a median 23.93 to 25.24 ms.
Assembling the grid outside the tree measured 27.95 ms, so that change
was discarded. The retained code prepares labels before attachment and
keeps recycling metadata and handler lists off fixed rows. The final
32-item median was 23.15 ms. The individual samples were 48.32, 23.09
and 23.15 ms, with the same 32 buttons and 255 panel descendants.

The ordinary rendered Privateer's Hold route
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus inventory`
passed 15 checks. In the 54-button case, the earlier refresh follow-up
recorded 18.86 ms per explicit rebuild. This investigation saw 20.67 ms
and then 19.76 ms after the short-list adjustment, still 0.90 ms above
that earlier run. Eight mode changes rebuilt neither surface, with a
median synchronous callback of 84 µs. Both new Use captures match the
earlier SHA-256 `E45EEBF3B23967E439D6144E03D9B964C94A5AD42585B3064C5275AD3A80BFAF`.
Timing varied between processes. No consistent small-list speedup is
claimed.

## Retained runs

Under `main_project/tests/.checks/` the histories below distinguish
intermediate implementations from the retained code. The first large
test with drag coalescing measured 39.24 ms per rebuild and 4.25 ms
per jump in rendered mode. Shared button initialization and binding
subsequently changed. Both 1,000-item processes were repeated, along
with smaller cases that exercised the changed path. The results above
use the final processes. The earlier 65-to-64 transition supplies the
boundary evidence for the unchanged threshold and scroll restoration.

| Case | Root | Result |
| --- | --- | --- |
| 32 headless setup | `inventory-stress-headless-7e84a6f8961147b3b0d192d933f00cbd` | Invalid, unpaused mock actor between opens |
| 32 headless baseline | `inventory-stress-headless-4d505fd21d9140c7a6933700f2a36d2f` | 23 passed |
| 1,000 rendered baseline | `inventory-stress-rendered-43470d80024a47c591e638c612192a71` | 25 passed |
| 65 headless initial | `inventory-stress-headless-f56b9d495bb34adfa0e29abe074951d5` | Failed covered scroll, 475 clamped to 0 |
| 65 headless deferred restore | `inventory-stress-headless-d2a026a27bd74874b3ab721a0c84f3df` | 30 passed |
| 1,000 rendered bounded grid | `inventory-stress-rendered-ebb063c7ee8a41e5bff98df15cba181d` | 32 passed |
| 65 headless reuse | `inventory-stress-headless-fe82b639b1ca4f4eb00e6de1892e116c` | 32 passed |
| 1,000 rendered reuse | `inventory-stress-rendered-d62863db53464aa0852b66315d86ea5c` | 34 passed |
| 65 headless thumb burst | `inventory-stress-headless-6fc75d7b5a2143998d3338a6b4ce5522` | 33 passed |
| 1,000 rendered before short-list edits | `inventory-stress-rendered-f1f2616caed6464ca63cfef41beb659f` | 36 passed |
| 1,000 headless before short-list edits | `inventory-stress-headless-7191a86790d24dd4968007949fef895b` | 33 passed |
| Ordinary rendered before short-list edits | `ph-crossing-rendered-003fc49f4d3e4b6d8d8d1ac28e0077c6` | 15 passed |
| 32 headless before short-list edits | `inventory-stress-headless-35ed82bd0f004af78c40468766ea76d4` | 27 passed |
| 32 headless detached grid trial | `inventory-stress-headless-375c34a72aa343d09888da2c0817f508` | 27 passed, slower |
| 32 headless retained | `inventory-stress-headless-d1fb75fe88234dffbfe8132e16a49b8b` | 27 passed |
| Ordinary rendered retained | `ph-crossing-rendered-b5d35f66c9234abf9d46e896fea588d3` | 15 passed |
| 1,000 rendered retained | `inventory-stress-rendered-304d319f48c34c149e6aeda9d20361fc` | 36 passed |
| 1,000 headless retained | `inventory-stress-headless-cf6be458443047daaebc1c45f52b8107` | 33 passed |

The first 32-item run exposed missing pause coverage while the controlled
actor had no live world. A scoped menu pause now covers the fixture,
including the interval between opens. A later 65-item check found that a
covered grid clamped its restored offset before the scroll extent existed.
The offset now applies after layout. Those two failed attempts are
retained and excluded from timings. The launcher tolerated only the known
certificate-store warning. No script errors were accepted.

Both `& ./main_project/tools/review_inventory.ps1 -SmokeTest` runs passed
218 checks each, covering ordinary and customized layouts, remote
equipment, feedback, quantity handling, hover and focus. The first ran
before the short-list edits, the second with the retained button code.
The helper compacted both projects. Under `main_project/tests/.runs/`,
their roots are `verification-rendered-9a62e7b87e814f038f27741cd822605a` and
`verification-rendered-e91d2bb6ad9f42668458eb9a4ddeaa2c`. Parse logs and retained
file hashes are in `inv-stress-dfadba6e8a`.

After verifying process exits, root containment, reparse status and cache
contents, 40 cache files were removed and 419 retained
check files verified. The 21 task-owned roots retain 516 files,
41,921,341 logical bytes, including both compact review archives. No global
storage scan was performed.

Comprehensive feature, integration, performance and platform qualification
and Windows debug and release exports remain **deferred, awaiting explicit
user instruction and authorization**. This comparison does not claim a
milestone, SAVE or export gate.
