# IMP-018 inventory window — first classic presentation pass

Status: **implemented; user visual review open**. Started 2026-11-28
**08:38:01 EST (UTC−05:00)** from committed baseline
`91fe56e` (initial working tree clean). The user requested a DFU-style window,
the enhanced compact inventory setting, and existing UI click sounds. The paper
doll and its contained artwork are explicitly a separate pass. No later equipment
increment, commerce, gameplay grant, SAVE integration or art generation is claimed.

Completed **2026-11-28 09:05:50 EST**, elapsed **27m 49s**. Changes remain
uncommitted; visual acceptance belongs to the user.

## Presentation delivered

`inventory_classic.gd` presents the stock 320×200 frame with a 1.2 vertical aspect
correction, nearest sampling and centered 4:3 fitting. Tabs, selected modes,
accessory pairs, container images, red/green arrows and Exit use local classic
assets. Supplemental small Move/Qty controls preserve the existing explicit
transfer/quantity handlers; right-clicking an item also opens Quantity. Clicking
the backpack selects All. The weight display sums current carried quantities and
weights; no capacity or currency value is invented. Wagon/Gold report that their
inventory applications are unavailable rather than performing a new transaction.

DFU's enhanced mode replaces four 50×38 cells with **sixteen 25×19 cells**, arranged
in two columns and eight rows. It crops sixteen stone patches from the accessory
area of `INVE00I0.IMG`, rather than simply shrinking the four old backgrounds.
This pass uses those same crop coordinates, row scrolling and the existing
replacement-aware IMP-015 scrollbar-thumb slices. The item thumbnails consume
committed ITEM appearance projections and already published DATA texture records.
Palette index swaps follow DFU clothing/material tables; inventory thumbnails
remove the 0xff paper-doll occlusion mask and retain transparent index zero.
Artwork is cached by appearance, never by inventory or equipment mutation.

All actual inventory button handlers use the established replacement-aware
`creation.dialog.click` sound (DAGGER.SND ButtonClick ordinal 360). This qualifies
playback submission, not human listening. Owner rejection feedback uses the
existing IMP-015 parchment notice surface through a small adapter. Underlying
controls are disabled while the notice is up; Back dismisses the notice while
retaining the inventory window and owner state.

The neutral mannequin and textual body-slot controls are retained inside the
reserved body area solely for existing equipment interaction. Actor-specific
body/head/background composition and equipped paper-doll layers remain open.
Item icons here are inventory thumbnails, not a paper-doll compositor.

The fixed skin applies to the stock view definition/layout. Customized labels,
pane order, row metrics or accent retain the prior data-driven native rendering;
trusted registered alternative view factories remain supported. Missing optional
frame art also falls back to native controls. No owner state, source definitions,
admission rules, custody or persistence format was changed.

## Source evidence and licensing

Read-only pinned DFU 1.1.1 files:

| File under `Assets/Scripts/` | SHA-256 |
| --- | --- |
| `Game/UserInterface/ItemListScroller.cs` | `5FDA5CF4C79CED1993A73ECB36295831DB08D71E7DE42C74A84118AF3FA539EF` |
| `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` | `1B805ED4588762B303C7A2A0F63B4ADD55E4FB4F7BEFE190CD05DA8AC8399746` |
| `Utility/ImageProcessing.cs` | `6E7E431EFA284A32DE103204F2A7AE14B3ADE9B4323BC948CBD39110096F2E20` |

DFU is MIT, copyright Daggerfall Workshop 2009–2023. The existing scrollbar
resources retain [their attribution and license](../../../main_project/content/ui/classic/README.md).
Original `INVE00I0.IMG`, `INVE01I0.IMG`, `INVE06I0.IMG`, `INVE07I0.IMG`,
`INVE16I0.CIF`, fonts, palette and item textures remain external and read-only.
No classic image or sound has been copied into repository content. DATA's bounded
optional interface reader now admits the named inventory images/CIF records;
item reads still require already published archive readers. No wildcard or
arbitrary-path media access was introduced.

## Verification and review

The focused launcher still performs one controlled normal publication and opens
the actual stock view without running the full qualification suite first. Its
stock review definition now leaves the baseline layout/labels intact; the main
equipment regression deliberately retains its customized labels/order, qualifying
the native fallback and mod presentation path independently.

Final focused smoke: **36 assertions passed**, including actual equip/remove,
four click submissions, two-column 25×19 cells, real bounded icon rendering,
arrow scrolling, keyboard focus scrolling, right-click quantity/cancel purity,
missing-selection feedback, owner rejection popup/input blocking/Back dismissal,
explicit fitting quantity commitment/moved-and-remainder feedback, category selection and
normal/resized viewport fitting. Current normal, 960×600 and parchment-message
captures were visually inspected. These are controlled previews, not physical
mouse/keyboard/controller acceptance, audible acceptance or completed gameplay.

The targeted equipment regressions also passed **119 headless** and **131 rendered**
assertions (**286 total** with the focused preview). The rendered fixture keeps
its original 120-pixel native action-column and complete-page fitting assertions;
the classic preview separately checks its scaled source-space hit targets.
Those owner/native reports preceded four additional classic-only feedback calls;
an independent executed-source comparison proves that production difference.
The native reports also precede the one-line classic-popup wording mapping;
that adapter is not instantiated by their native skin. The current final preview
shows player-facing unavailable-action messages and exactly matches all six
production sources plus the maintained fixture.
Their customized definition selects native rendering, so those branches are
inactive there. Current classic behavior is qualified by the focused preview.
Review-only fixture additions do not execute in the ordinary regression modes.
The companion audit records exact hashes and scope of this evidence reuse.

Final report/cleanup identities and current production hashes are retained in the
companion `.audit.json`. Development captures caught and corrected icon minimum
size overflow, inherited button hit-target minimums and shell spacing at the
bottom edge. Superseded failing development runs are not counted as passing.

Broader owner regressions, Windows debug/release exports and combined acceptance
remain deferred to the approved presentation/final IMP-018 checkpoints. Subsequent
increments and the paper-doll art pass are unstarted.

## Artifact cleanup

After every owned tool/engine session returned, compacted **10 exact owned roots**
(including superseded development runs without changing their failure status).
Preserved reports, logs, typed inputs, the reviewed captures and independently
verified executed-source ZIPs. Removed **17,898 reproducible files /
2,155,809,245 logical bytes**, with **16,980 archived source entries** verified.
No full owned build remains. Non-elevated activity, absolute containment and
no-reparse checks guarded cleanup; existing native/bank bytes were discarded only
against matching authoritative hashes. No external data, installed tool, user
work or older uncertain run was removed. No global artifact scan or physical
allocated-space claim is made. The companion audit lists every exact root and
receipt. The ignored `.runs/imp018-window-polish/finalize.ps1` is the small
reproducible audit/cleanup utility, not a retained build.

Run the human preview from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

Review the overall frame/proportions, tab and button art, compact grid, hover/focus,
scrolling, Move/Qty discoverability, quantity cancellation and the click sound.
Closing the preview automatically compacts its disposable build. Changes remain
uncommitted for the user's review.
