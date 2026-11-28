# IMP-018 classic hover detail panel polish

Started **2026-11-28 16:19:37 EST (UTC−05:00)** from clean committed baseline
`01835b82f1ca350ed54094c299c517e42f7f8d71`. User requested removal of the stock
MOVE/QTY buttons and closer hover detail text/font matching two DFU screenshots.
Changes remain uncommitted; no next increment or parent acceptance is claimed.

## Presentation and interaction

- Removed supplemental MOVE/QTY buttons from the classic skin. Remove already
  performs transfers. The native customized view retains its declared action
  buttons and quantity controls. Classic item right-click and Ctrl-click in
  Remove mode retain quantity; Shift+F10/Menu and spare controller X provide
  keyboard/controller access. Configured controller Confirm/Back takes precedence
  over spare X. Shortcuts are inventory-local, preserve owner validation and do
  not alter InputMap or preferences.
- Hover details use the same external TEXT.RSC physical disclosure path as Info,
  with compact `kg`, labeled condition and stack-total weight. The compact mode
  changes presentation only; the Info popup's existing percentage/unit-weight
  behavior remains unchanged. Arrow text omits condition as its authored record
  does. Unsupported combat/protection macros remain omitted rather than invented.
- Replaced the narrow FONT0002 use in this panel with DFU's default FONT0003 at
  0.43 scale, seven-pixel native size, white ink and small shadow. The full 37×32
  classic panel is available (two-pixel left inset); line spacing and vertical
  centering follow the reference's small detail-label layout. Other small labels
  retain their existing font. Display resolution affects final pixel sampling;
  no screenshot is claimed as exact parity or user visual acceptance.
- Last-hovered identity/context is separate from selection. Refresh resolves
  the current record and validates actual access before restoring text; changed
  or unavailable access clears the display. Bind/open/retire clear hover state.
  Grid, equipped/accessory and paper-doll hover use the same read-only formatter.

## Source and replaceability

Pinned `DaggerfallInventoryWindow.SetupItemInfoPanel` selects default FONT0003,
0.43 text scale, 37-pixel max width and three-pixel extra leading.
`UpdateItemInfoPanel` reuses ItemHelper.GetItemInfo and abbreviates kilograms.
`DaggerfallUnityItemMCP` supplies condition names/bands and total-stack weight.
MCP SHA-256: `3751ABF29F91FEB23EE0C4A658E0139A7D62C1E8537B42C1E0CC0270BF4FC71D`.
Inventory-window SHA-256 remains
`1B805ED4588762B303C7A2A0F63B4ADD55E4FB4F7BEFE190CD05DA8AC8399746`.
DFU is MIT, copyright Daggerfall Workshop 2009–2023; existing full notice remains
`main_project/content/ui/classic/DFU_LICENSE.txt`. Classic/reference inputs stay
external and read-only; no assets or new dependencies are redistributed.

The published `item-info` record adds optional `condition_labels`, ordered bands
covering full condition with bounded display labels. Stock uses DFU's eight
bands. Duplicate/unordered/incomplete bands reject DATA preparation. Complete
legacy five-field records remain valid and retain percentage fallback. Mods use
ordinary replace/patch precedence; no mechanical condition, repair, protection,
value or capacity rule changes.

## Verification and review

Focused review retains all prior inventory action/hand/scroll checks and exercises
actual hover signals for armor and arrows, condition/weight wording, font identity
and geometry, refresh persistence and owner purity. It verifies removed controls,
actual item right-click quantity, keyboard/controller quantity access and legacy/
invalid display-policy validation through the production composition. Simulated
input is not physical-device or human visual/audible acceptance. Final counts,
source/capture hashes and cleanup receipts are recorded below and in the audit.

Full owner suites, combined regressions and Windows exports remain deferred to
the agreed presentation/final IMP-018 checkpoint. Damage/protection labels,
specialized item providers, IMP-064 Use/style changes and real gameplay/restore
integrations remain separate obligations. This pass changes presentation and
scoped UI input, not authoritative item state.

Audible interactive review from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

Hover armor and an arrow stack; compare the detail panel, then right-click an item
or focus one and use Shift+F10/Menu or spare controller X for quantity. Normal
review stays audible; automated smoke mutes only its own process.

Final verification: **165 focused rendered assertions passed**; `git diff --check`
passes. All eight scoped runtime/font/test inputs byte-match the archived executed
source. The [companion audit](IMP-018-INVENTORY-HOVER-2026-11-28.audit.json)
records exact root, report/source/capture hashes and cleanup. A superseded import
failed on two inferred dynamic boolean types in the quantity shortcut; explicit
boolean declarations repaired it before the final passing run. Development
outcomes remain separate from final evidence.

Compacted **three exact owned roots**, removing **5,391 copied/cache files /
646,288,431 logical bytes** and verifying **5,142 archived source entries**.
Reports, logs, inputs, executed source ZIPs and reviewed armor/arrow captures
remain; no full owned build remains. Non-elevated activity, containment,
no-reparse and authoritative binary-hash checks protected external inputs, user
work and other roots. No global artifact scan or allocated-storage claim.

Completed **16:27:56 EST**, elapsed **8 minutes 19 seconds**. User visual/audible acceptance remains open.
