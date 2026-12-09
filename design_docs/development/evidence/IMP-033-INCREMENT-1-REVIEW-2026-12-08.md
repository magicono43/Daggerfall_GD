# IMP-033 Increment 1 — focused selector review

Run from the repository root in PowerShell 7:

```powershell
& ./main_project/tools/verify_magic_selection.ps1 -Mode rendered -Stage review -Interactive
```

This runs directly from the project with Godot 4.7.2 and disposable storage under
`main_project/tests/.runs/magic-selection-rendered-*`. It reads the default classic
installation at `C:/Games/Daggerfall/arena2`; use `-ClassicSource` if different.
It creates an installed **controlled review package**, staged conversion/view
providers and captured loose overrides. It grants nothing to real player storage
or the ordinary PH profile. Close the game window to finish the interactive review.

The automated warmup checks the assigned paths and confirms forgetting one
ordinary fixture entry. The book left open for review therefore contains 23 of
the 24 initial entries, including a protected entry with four repeated components.
The visible disposable-review notice identifies the non-casting boundary.

1. Highlight several rows with mouse and keyboard. Inspect names, target/element
   icons and complete scrollable effect settings. The list scrolls to later rows;
   the protected four-component entry needs detail scrolling. No selection casts.
2. Select **Ready intent**. Expect a readiness-unavailable reason and the same
   selector/selection. Current cost remains unavailable. There is no zero-cost
   quote, magicka payment, practice or fake ready flag.
3. Cycle Sort: Name, unavailable Current Cost, then Manual. Move a selected entry
   Up/Down; selection stays attached to that entry. Delete asks confirmation;
   Back keeps knowledge, and the protected entry cannot be forgotten.
4. Close to gameplay. Press remappable **F** to reopen. Open Character Sheet
   (**N**), choose Spellbook, then Exit: return to the sheet with usable focus.
   Back/Exit also work with the selected controller; automated controller checks
   use simulated input and do not establish physical-device acceptance.
5. Observe open/edit/close sounds and effects-volume/mute behavior. The stock
   ordinary book uses `SPBK00I0.IMG`; no purchase mode or Status click change is
   included. Long captions expose complete accessible labels/tooltips.
6. In an ordinary project launch, use **Explore Privateer's Hold → F**. Expect
   an honestly empty book and the default required-spellbook-item reason.
   The stock actor is not granted the controlled catalog. Q/Recast, C/Abort and
   G/Magic Item have no newly delivered readiness/casting/item-use owner.

Native automated courses separately exercise manual order/protection/settings,
same-process and fresh-process load, and required-provider failure while preserving
the live session. UI highlight/prompts/held input and Ready intents are not saved.
The new required knowledge participant intentionally rejects unsupported older
native generations that lack it; no migration is supplied.

Report any observed issue against the selected row/action and entry origin.
Human review and acceptance are separate from targeted machine verification.
The [execution ledger](IMP-033-INCREMENT-1-2026-12-08.md) records the actual checks;
comprehensive qualification, full catalog conversion and Windows exports remain
deferred awaiting explicit user instruction and authorization.
