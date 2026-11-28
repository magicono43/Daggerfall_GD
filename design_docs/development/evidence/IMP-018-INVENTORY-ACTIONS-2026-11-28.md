# IMP-018 inventory action corrections

Started **2026-11-28 15:19:33 EST (UTC−05:00)** from clean committed baseline
`2f30b180dffc4c6b404f6313109d147e0eb70857`. User explicitly requested the
four corrections under fast-ui-polish. Changes remain uncommitted; parent task,
later increments and real gameplay/SAVE integrations remain open.

## Behavior and ownership

- Stock button hover is transparent. Keyboard/controller focus remains available;
  pointer focus suppression from the previous pass is preserved. Native fallback
  buttons also retain their normal background on hover.
- Equip mode clicks on occupied paper-doll/accessory targets request whole-item
  unequip. Remove does nothing to worn targets; it transfers grid entries between
  the carried collection and the currently bound remote collection. Ctrl-click
  and the existing quantity action support explicit amounts. The supplied preview
  remote is controlled storage; this does not supply WORLD ground creation or a
  real wagon-access provider.
- Remote Equip is an additive ITEM request: optional `source:{context,inventory}`
  is allowed only for equip and must identify a distinct accessible collection.
  Destination actor/context/layout, source membership/revision, item admission,
  restrictions, displacement/removal participants and both affected collections
  are checked through existing owners. Exactly one unit is equipped; a modded
  homogeneous stack's remainder stays remote. Capacity and collection admission
  apply before allocation/publication. Pickup, outgoing equipped flags, incoming
  custody and slot references commit together. Rejection leaves both collections
  and equipment unchanged. Existing receipt/acknowledgment recovery applies to the
  combined result; retry cannot pick up or activate again.
- Info now opens the existing IMP-015 parchment notice through the actual stock
  handler, including paper-doll and remote targets. It validates current revision
  and access first. The popup blocks underlying controls, supports Back/click
  dismissal and preserves owners. The native fallback uses the same notice.

## Text and source provenance

DFU `ItemHelper.GetItemInfo` selects external `TEXT.RSC` records 1000 (armor),
1001 (weapon), 1003 (miscellaneous), 1011 (arrows), and 1014 (helm/shield without
material). `DaggerfallInventoryWindow` distinguishes paper-doll Equip/Info from
grid Remove and remote Equip. Original and pinned reference files stay read-only.

SHA-256 of pinned source files:

- ItemHelper.cs: `5045637F39E15027E0BBC35E8E47BB60E0F32BCE55C76F89E82D0C102A36275D`
- DaggerfallInventoryWindow.cs: `1B805ED4588762B303C7A2A0F63B4ADD55E4FB4F7BEFE190CD05DA8AC8399746`

DFU is MIT, copyright Daggerfall Workshop 2009–2023; full existing notice remains
`main_project/content/ui/classic/DFU_LICENSE.txt`. No classic text/audio is copied
into bundled content and no new library/native/toolchain dependency is introduced.

The replaceable DATA record `item.equipment:profiles#item-info` supplies explicit
record selectors and bounded fallback wording. The existing structured reader
decodes external text. Expansion is an allowlist of disclosed name/material,
physical condition percentage, unit weight and base item value. It never invokes
the general DFU macro system, exposes bindings/curse/enchantment metadata or
executes authored text. Unsupported macro lines are omitted in their entirety.
Combat damage and armor protection macros remain pending their actual owners;
no display-only invented statistics or later-increment readiness is introduced.
Condition percentages intentionally use the existing native values. Specialized
book/potion/quest/painting and magical-power pages remain their providers' work.

## Verification and review

Focused rendered checks cover the real buttons/paper-doll handlers, transparent
hover, Remove transfer, remote Equip success/capacity rejection, hidden equipped
entries and parchment Info/dismissal/purity. Owner checks additionally exercise
remote modded-stack separation, actual CHAR-backed carry capacity, preparation
rejection, source context mismatch and retained retry. The initial development
preview's two old no-op assertions incorrectly targeted an occupied paper-doll
slot; they were updated to request a carried target under the corrected semantics.
Final results, captures, executed-source hashes and cleanup are recorded below
and in the companion audit. Automated input is not physical-device or human
visual/audible acceptance.

Broad regressions, Windows exports and later equipment integration gates remain
deferred to the agreed combined presentation/final IMP-018 checkpoint.

Audible interactive review from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

Choose Remove and click a grid item to transfer it. Choose Equip and click a
remote weapon, then its worn paper-doll/slot target. Choose Info and click either
a grid item or worn piece to inspect the parchment. The review uses controlled
timing/storage providers; normal review audio is audible, smoke audio is muted.

Final verification: **138 headless + 155 rendered equipment assertions + 132
focused stock-review assertions = 425 passing**. `git diff --check` passes.
The [companion audit](IMP-018-INVENTORY-ACTIONS-2026-11-28.audit.json) records
exact reports, captures, source hashes and cleanup receipts. Eight runtime and
shared collection/capacity inputs byte-match all three final runs. Applicable
assertion inventories match. Case-source equality was checked after normalizing
two focused assertion labels and the rendered-only native Info block added after
the headless snapshot; the final rendered run independently requires its five
assertions. No owner/runtime change followed the final headless run.

Compacted **five exact owned roots**, removing **8,963 copied/cache files /
1,076,454,847 logical bytes** and verifying **8,570 archived source entries**.
Reports, logs, inputs, executed source ZIPs and reviewed captures remain. No full
owned build remains; failed development outcomes stay distinct from final passes.
Containment, non-elevated activity, no-reparse and authoritative binary-hash checks
protected external data, user work and other roots. No global artifact scan or
allocated-storage claim was made.

Completed **15:34:17 EST**, elapsed **14 minutes 44 seconds**. User visual/audible acceptance remains open.
