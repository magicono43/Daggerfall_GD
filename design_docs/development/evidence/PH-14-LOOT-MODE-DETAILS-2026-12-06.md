# Loot entry mode and extra-info polish

The [2026-12-20 equipment follow-up](PH-EQUIP-ACTIONS-2026-12-20.md)
changes the standalone default to Equip. Loot still opens in Remove.

User request: select/highlight Remove when entering inventory from loot, and
stop gold/ordinary-item transfers replacing extra-info text with status messages.
Started **2026-12-06 09:50:39 EST**, clean HEAD
`8cfcdf7283ec43aa47508907c6ee55314128fd77`; changes remain uncommitted.
Completed **2026-12-06 09:54:12 EST**, elapsed **3 minutes 33 seconds**.

The actual WORLD interaction entry now requests `set_mode("remove")` instead of
the internal Transfer mode, which has no classic action button. Both use the
existing checked transfer route for grid items. Standalone B inventory retains
its Info default. Corpse and ordinary-container entry share this owner path.

`inventory_view.gd::_world_notice` still resolves status/error text from the
original interaction policy for the normal notice/modal route. It no longer
publishes that status into the classic extra-info override. Hover/Info continues
to present current item facts; after a partial take it reflects the remaining
stack. This applies to gold, ordinary items and deposits. Rejected transfers and
required follow-up keep their existing feedback/recovery routes. No custody,
access, persistence identity or processing-record lifetime changed.

The fast UI polish workflow used actual stock pointer controls and a real
mixed ground pile: drop four starting coins and an ordinary steel dagger, close,
step back and Grab the pile through physics/interaction, take one coin, take the
dagger and then take the remaining three coins. Maintained coverage asserts
Remove mode and its actual selected texture, current three-coin details after
pickup, no status override for either item kind, restored 150 carried coins and
normal empty-pile release. The existing world-retrieval fixture's default-mode
expectation is updated from Transfer to Remove.

Godot 4.7.2 focused results (roots under `main_project/tests/.runs/`):

| Command | Result / root |
| --- | --- |
| `review_ph_gold.ps1 -Mode rendered -Focus loot-polish -TimeoutSeconds 120` | **23 passed**, `ph-gold-stock-rendered-77bd14d0e7e4486c93617a875dc4f5fd` |
| `review_ph_gold.ps1 -Mode headless -Focus loot-polish -TimeoutSeconds 120` | **20 passed**, `ph-gold-stock-headless-f4171acea3c640bfa8f5c978fd335f5f` |

Reviewed all three rendered captures: `loot-remove-default.png`,
`loot-gold-info-after-take.png` and `loot-item-info-after-take.png`. Their source,
engine and external-input identities are retained with the reports. Simulated
pointer events are not physical-device testing. Neither command is a broad
regression/checkpoint or export run. Those broader gates remain **deferred,
awaiting explicit user instruction and authorization**; parent and user acceptance
remain unchanged.

Cleanup: both exact owned runs compacted after their launchers returned. Removed
19 isolated files /1,071,455 logical bytes; independently verified 12 recovery
entries, 19 retained evidence hashes and 681 unchanged runtime hashes. Retained
23 compact files /505,146 logical bytes, including reviewed captures and reports.
Both runs' source identities match current runtime. No full build/export was
created or retained. Exact descendant/no-reparse and activity/archive checks
guarded cleanup; no older roots, external data or production player storage were
modified. Allocated storage was not measured. Diff whitespace and new relative
documentation-link checks passed. Audit:
`main_project/tests/.runs/ph-loot-polish-20261206/{deletion-plan,cleanup-verification,independent-verification}.json`.

Reproduce from PowerShell in any directory:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_ph_gold.ps1' -Mode rendered -Focus loot-polish -TimeoutSeconds 120
```
