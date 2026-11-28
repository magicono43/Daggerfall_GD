# IMP-018 hand priority, paper-doll overlap and scrollbar polish

Started **2026-11-28 15:56:38 EST (UTC−05:00)**, baseline
`2f30b180dffc4c6b404f6313109d147e0eb70857`, preserving all uncommitted inventory
action work from the immediately preceding pass. User clarified off-hand should
render above main hand and empty accessory clicks should only play UI click.
No Use action, later increment, commit, push or branch operation was started.

## Changes

The normal review was publishing a deliberately reversed dagger placement list
from the mod qualification fixture. Stock one-handed weapon mappings already
prefer right-hand/main-hand, then left-hand/off-hand. The existing owner chooses
the first fully open placement, or the first declared placement when both are
occupied and displacement is permitted. Normal review now keeps stock dagger
ordering. Dedicated non-review tests retain the reversed mod and prove placement
order remains replaceable. No authoritative equip-selection algorithm changed.

Paper-doll ordering previously came solely from each template's draw order, which
can put the main-hand image over the off-hand image. The shipped presentation
record now explicitly declares optional `hand_order:[right-hand,left-hand]`.
The compositor reorders only occupied hand layers within their existing sorted
positions; unrelated layers retain their source order. Later hand pixels also
own hit testing. This is the user's requested presentation baseline, not a new
hand-role or combat rule. Legacy complete 14-field paper-doll replacements omit
the field and retain their original source ordering. Duplicate/extra hand entries
and references to non-hand slots reject through DATA. Ordinary patch precedence
remains unchanged.

Native scrollbar texture minimums can widen the bar beyond the requested five
source pixels. Both grids now center its actual width within the classic
nine-pixel arrow channel. Scroll, drag/value synchronization and focus behavior
are retained.

Empty accessory buttons use a no-op callback in both classic and native views.
The shared button handler still submits its UI click. No selection, equipment,
popup or quantity action is performed, even with an existing selection or in
Info/Equip/Remove/Use modes. Occupied accessories retain the existing action
routing. Empty body targets retain explicit slot selection for keyboard/controller
equipment placement.

## Verification and review

Focused review exercises real stock buttons with both hands empty, one free
hand and both occupied. It checks dagger/mace main-hand preference, main-hand
replacement, preserved off-hand identity and displaced item's return. It verifies
actual opaque overlapping pixels from the mace/dagger images belong to the
off-hand item, along with draw order. Empty accessory controls are exercised in
all four modes with click counts and unchanged owners/feedback. Both scrollbar
centers, visibility and actual value-to-scroll synchronization are asserted.

Owner-suite coverage retains the real reversed mod preference test and adds
legacy/invalid presentation schema and native empty-accessory handler checks.
Final run identities, source hashes, counts, reviewed captures and cleanup are
recorded below and in the companion audit. Automated input is not physical-device
or human visual/audible acceptance. Previous action/equip/Info coverage remains
in the focused and owner suites.

A superseded preview passed its behavior checks but captured a transient black
frame immediately after a category refresh. The final review waits three frames
and independently checks the saved image contains the rendered Equip control.
That review-only final function is not executed by the headless fixture; its
otherwise identical executed test source is retained, with scoped equality
checked through that function boundary. Runtime and applicable assertion-inventory
inputs remain byte-identical across the final headless/rendered runs.

Original classic/reference assets remain external and read-only; no dependency,
library, licensing or native toolchain change is introduced. Existing DFU MIT
notice and prior source provenance remain applicable. Use/Change style remains
IMP-064. Broad combined regressions, full rendered owner suite and Windows
exports remain deferred to the agreed presentation/final IMP-018 checkpoint;
later combat/MAGIC/WORLD/starting/equipment restore integrations remain open.

Run the audible interactive preview from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

In Equip mode, remove both held items and try dagger/mace placement and a third
weapon. Inspect overlapping held art, scroll Clothing & Misc, and click an empty
ring/amulet slot. Normal preview is audible; smoke mutes only its own process.
Changes remain uncommitted for the user's review.

Final verification: **143 headless equipment + 149 focused rendered assertions =
292 passing**; `git diff --check` passes. The final hand image has **17 opaque
hand-overlap pixels**, all owned by the off-hand layer. Current runtime and
assertion-inventory bytes match both final runs; the headless case-source prefix
matches through the review-only final function, whose later capture stabilization
and image-content assertion passed in the final rendered review. Exact identities,
hashes, scoped freshness and captures are in the
[companion audit](IMP-018-INVENTORY-HANDS-2026-11-28.audit.json).

Compacted **four exact owned roots**, removing **7,210 copied/cache files /
862,301,740 logical bytes**, with **6,856 archived source entries** verified.
Reports, inputs, logs, executed source ZIPs and reviewed captures remain; no full
owned build remains. The superseded blank capture remains distinct from the final
reviewed capture. Containment, non-elevated activity, no-reparse and authoritative
binary-hash checks protected prior user work, external classic/reference sources
and other roots. No global artifact scan or allocated-storage claim was made.

Completed **16:06:47 EST**, elapsed **10 minutes 9 seconds**. User visual/audible acceptance remains open.
