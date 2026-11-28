# IMP-018 capacity, stack labels and parchment quantity entry

Started **2026-11-28 16:40:36 EST (UTC−05:00)** from clean committed baseline
`b470850999c8fca68f4aa11571c5a0c59b70532d`. User requested white Current / Max
carry text, bottom-right stack counts and a DFU-like quantity text-entry prompt.
Changes remain uncommitted; no later increment or parent acceptance is claimed.

## Presentation and owner boundaries

The carry readout now formats ITEM's actual `capacity.projection` load and maximum,
converted from its published accounting quantum to kilograms, in white without a
KG suffix. It includes equipped possessions and active resolved capacity modifiers
independently of the selected item filter. It never guesses a maximum from raw
attributes. Missing capacity support shows `-- / --`. Long modded values scale
within the existing backpack header. The normal review drops its controlled
100,000 kg test headroom, showing actual CHAR capacity; dedicated owner tests keep
their controlled modifier scenarios. No stock capacity or weight formula changed.

Stack counts use white FONT0003, aligned to the bottom-right with an inset and no
shadow. Compact scale is 0.75, matching DFU's enhanced item list; very long numbers
shrink within their cell rather than spilling into another item.

Quantity uses a reusable parchment entry surface and real LineEdit subclass.
The inventory remains visible behind a blocking modal overlay. The maximum is the
captured stack quantity. Enter/controller Confirm submits the typed number;
Back/Cancel closes without mutation. Compact OK/All/Fit/Cancel actions retain
explicit exact and fitting semantics instead of silently choosing take-what-fits.
The normal split prompt omits Fit. This intentionally preserves the existing
project actions while adopting the reference's parchment/inline-entry appearance.

Parsing accepts a trimmed ASCII whole number in `1..captured maximum`, with a
ten-digit technical bound before integer conversion. Empty, zero, negative,
decimal, exponent, embedded-space and oversized values reject without closing
or committing. Raw clipboard candidates are validated before native insertion,
preventing embedded newlines from becoming another number. Copy/cut/paste/select
all and native editing are retained; invalid paste keeps existing text. This
follows the existing character-name field's raw-paste boundary without changing
the creator.

Draft raw text and public validation feedback survive resize/rejection. Rejected
owner actions retain the original item/container revisions, identities, chosen
action and request nonce and reopen with a new prompt token. Covered-parent
repainting advances only UI generation; it does not refresh owner revisions.
Old field callbacks cannot answer a replacement prompt or retired view. All
splits/transfers still use existing ITEM operations and admission/capacity checks.
No parser branch allocates possessions or modifies custody.

Controller Confirm delegates to the optional stock quantity handler only in the
quantity window when the entry owns focus. Button dispatch and other views retain
their existing paths. No global InputMap, settings, owner schema, library or
native toolchain changes were made.

## Reference and provenance

Pinned DFU `DaggerfallInventoryWindow` formats carried weight / MaxEncumbrance and
opens a numeric DaggerfallInputMessageBox for stack amount. `ItemListScroller`
aligns stack labels right/bottom, clears their shadow and selects Font4 with
compact text scaling; DaggerfallUI.Font4 resolves to FONT0003.FNT.

- ItemListScroller.cs SHA-256:
  `5FDA5CF4C79CED1993A73ECB36295831DB08D71E7DE42C74A84118AF3FA539EF`.
- DaggerfallInventoryWindow.cs SHA-256:
  `1B805ED4588762B303C7A2A0F63B4ADD55E4FB4F7BEFE190CD05DA8AC8399746`.

Classic/reference inputs remain external and read-only. Existing DFU MIT notice
(Daggerfall Workshop 2009–2023) remains in
`main_project/content/ui/classic/DFU_LICENSE.txt`. Existing classic bitmap font,
parchment and click-audio paths are reused; no assets are redistributed here.
Intentional differences include preserved All/Fit actions, safe ten-digit parsing
for the existing stack bound and explicit rejection rather than truncation.

## Verification and review

The focused review exercises resolved carry values/color/fit, stack font/geometry,
the actual text field and visible blocked inventory, invalid entry and raw paste,
cancel, stale prompt callbacks, admission rejection with editable draft and
typed split through controller Confirm and keyboard Enter. Existing action,
hover, paper-doll, hand priority and scrolling checks remain in the smoke.
The headless equipment suite checks affected native UI, owner quantity/retry and
rejection paths. Final counts, exact source freshness, captures and cleanup are
recorded below and in the audit. Automated input is not physical-device or human
visual/audible/OS-clipboard acceptance.

Full rendered owner suites, broad regressions and Windows exports remain deferred
to the agreed combined presentation/final IMP-018 checkpoint. Later equipment,
combat/MAGIC/WORLD, starting/restore and IMP-064 Use/style integrations stay open.

Audible review from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

Right-click an arrow stack, enter a number, and use Enter or Cancel. Info/Equip
opens a local split; Remove uses the bound remote transfer. Compare the white
carry readout and count placement. Normal review stays audible; smoke mutes only
its disposable process.

Final verification: **143 headless equipment + 196 focused rendered assertions =
339 passing**, with `git diff --check` passing. All nine scoped runtime/owner/test
inputs byte-match the final rendered archive. Headless source freshness was
verified exactly except the later stack-label display block and its assertion in
the final review-only function: the native customized headless fixture does not
execute those branches, and the final rendered run covers them. The unchanged
source outside those exact blocks was independently compared. Exact run/report,
executed/current source hashes, scopes and reviewed captures are in the
[companion audit](IMP-018-INVENTORY-QUANTITY-2026-11-28.audit.json).

Superseded development results remain separate: the first review found an invalid
metadata identifier, and an import caught a match-expression lambda parse error.
Both were fixed before final qualification. An intermediate passing capture
exposed a retained native minimum height; reapplying field geometry corrected its
baseline and the final suite checks inline height. No superseded capture is counted
as final visual evidence.

Compacted **five exact owned roots**, removing **8,981 copied/cache files /
1,076,617,248 logical bytes**, verifying **8,588 archived source entries**. Reports,
inputs, logs, executed source ZIPs and reviewed captures remain; no full owned
build remains. Non-elevated activity, containment, no-reparse and authoritative
binary-hash checks protected external data, user work and other roots. No global
artifact scan or allocated-storage claim was made.

Completed **16:59:01 EST**, elapsed **18 minutes 25 seconds**. User visual/audible acceptance remains open.

## Scrollbar optical alignment follow-up

Shifted both scrollbar controls another **0.5 native UI pixel left**, approximately 1–2 display pixels at normal scale, following the user's close-up. Updated the two geometry expectations; scrolling/value synchronization remains unchanged. Preserved the prior uncommitted quantity pass. **196 focused rendered checks pass** in verification-rendered-5d1f491b3e6c422087b1950801c86c68; both edited source files match the executed archive, and the current scrollbar capture was inspected. The companion audit records this follow-up separately. Automatic compaction removed 1823 files / 216058771 logical bytes, verifying 1718 source entries; reports, inputs, logs, sources and captures remain, with no full build. Broad/export checkpoint checks remain deferred; visual acceptance stays open.

Second scrollbar follow-up: shifted both controls another 0.375 native pixel left (approximately one display pixel at the normal review scale), total optical offset -0.875. Updated both geometry checks. All **196 focused rendered assertions pass** in verification-rendered-15e4fddef69044eb852579fd2b36fb61; executed offset and current reviewed capture verified. A later source-comment wording update changes no runtime behavior. Auto-compaction removed 1823 files / 216058775 logical bytes and verified 1718 source entries. Compact evidence remains; no full build. Changes remain uncommitted and visual review open.
