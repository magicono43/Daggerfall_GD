# IMP-018 inventory refinements — sounds, stock lists and focus

Status: **implemented; user visual/audible review open**. Started **2026-11-28
12:28:48 EST (UTC−05:00)** from committed baseline `20957ce`, working tree clean.
The user requested five specific changes under fast-ui-polish: equipment sounds,
equipped items leaving the grid, non-stacking gear, mouse-only focus suppression,
and Weapons & Armor as the default without All. No later equipment increment,
commit, push, branch operation or subagent was started.

## Requested behavior

1. **Equip sounds.** Thirteen replacement-aware targets
   `inventory.equip.<family>` resolve through the existing audio path. The
   DATA/MOD record `item.equipment:profiles#equip-sounds` supplies archive ordinals
   and explicit weapon/category/type mappings. Families cover short/long/two-hand
   blades, staff, clothing, jewellery, mace/hammer, flail, axe, bow, leather, chain
   and plate. Shields and helms retain DFU's plate-sound exception. Audio follows a
   completed ITEM equip result; rejected operations, unequip, unchanged arrangements
   and repeated retained outcomes do not replay it. Existing UI click sounds remain.
   Playback counters and a per-actor revision watermark are bounded presentation
   state, not saved owner facts or a new equipment participant.
2. **Equipped grid visibility.** The shipped stock view hides committed equipped
   records in both grid renderers. Items retain ITEM custody and still contribute
   to carried weight. Paper-doll/accessory/keyboard slot targets identify the whole
   item; removal makes it reappear and displacement restores the outgoing item.
   No collection transfer or deletion is performed to hide an item.
3. **Stacking.** Existing stock `item.collections` defaults already disallow weapon,
   armor and clothing stacks. The review package was explicitly enabling weapon
   stacks for quantity tests. Normal review no longer loads that override; quantity
   tests use ordinary arrows. Dedicated mod fixtures still enable weapon stacking
   through the real publication path, preserving the approved moddable policy.
4. **Focus.** Inventory-local input observation switches focus ink for actual
   pointer versus keyboard/controller use. Mouse movement/clicks suppress the
   border while retaining usable focus; navigation restores it. Stock, native
   fallback and notice buttons share this behavior. InputMap, preferences and
   gameplay ownership are unchanged. Alternative views need not implement the
   optional modality callback.
5. **Default category.** Stock opens Weapons & Armor. Its backpack is a context
   image rather than an All action. Ammunition belongs to Weapons & Armor.

The additive stock-view `inventory` field contains the complete object
`{"hide_equipped":true,"show_all":false,"default_category":"equipment"}`.
Mods may explicitly change these presentation choices; hidden All cannot be the
default. Older complete nine-field v1 view replacements without this field retain
their prior All/equipped-grid defaults. Ordinary patches to the new stock record
inherit its explicit options. Quantity's **All** amount action is unrelated to the
removed category and remains available.

## Admission defect found and repaired

Actual leather/chain equip checks failed with `unsupported_equipment_mapping`:
construction correctly produces an empty metal material for these categories,
but the eleven bundled armor mappings lacked the explicit `materials.none` entry.
Added that entry only to the bundled mappings which declare nonmaterial categories,
with correction provenance. Existing category, shield and career restrictions are
unchanged; unknown materials still require explicit mappings.

The DATA reference validator now derives the requirement from the actual
construction category policy and rejects a declared nonmaterial category lacking
its no-material binding before publication. Mods can intentionally omit a category
to leave it unsupported, or provide a complete mapping; there is no broad runtime
fallback or overwrite of later mod values. Maintained owner checks construct and
equip real leather/chain armor, verify its empty material, reject a chain-restricted
CHAR actor unchanged, and reject the incomplete DATA mapping at the missed boundary.
This repair is necessary to perform the requested material-specific equips and is
within the standing routine correction authorization; it changes no approved mechanic.

## Sound provenance

Pinned DFU `DaggerfallUnityItem.GetEquipSound` and `SoundClips.cs` supply the sound
families/ordinals. `SoundClips.cs` SHA-256:
`FBA0CC8CC19B9186D3F455F1660BE81051D8A4C48F6B8B7EDB46BFE81B4CE5BF`.
`DaggerfallUnityItem.cs` remains the read-only pinned source. DFU is MIT, copyright
Daggerfall Workshop 2009–2023; the existing full notice is retained in
`main_project/content/ui/classic/DFU_LICENSE.txt`. Original DAGGER.SND stays external,
read-only and is not redistributed. Selectors are physical archive **ordinals**,
not numeric record IDs. No library, native adapter or toolchain change was made.

## Verification and review

The focused rendered smoke exercises actual owner-backed equip/remove/displacement,
all thirteen decoded sound families and distinct material/blade/mace samples,
repeated/no-op/rejected sound behavior, hidden equipped records and their return,
stock non-stack eligibility/quantity rejection, automatic insertion of identical
weapons, arrow stacking, default category/All omission, legacy view compatibility,
keyboard focus restoration and simulated native mouse focus suppression. The
smoke's disposable process mutes its own master bus to avoid overlapping test
audio; normal interactive review stays audible. Submission/decoded PCM evidence
does not establish human listening or physical-device acceptance.

The main equipment fixture publishes explicit mod options through DATA, proving
that All and equipped grid items can still be restored by a mod. Targeted
headless equipment and collection results, exact source hashes, reviewed captures
and cleanup receipts are recorded in the companion audit. Superseded development
failures (including the discovered nonmaterial mapping defect and an incorrect
controlled rejection injection) are separate from final passing results.

Broader combined regressions and Windows exports remain deferred to the approved
presentation/final IMP-018 checkpoint. Protection/powers/condition increments,
native equipment restore and playable-start integrations remain open. No parent
task or visual/audible acceptance is claimed here.

Run the audible human preview from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

The controlled wardrobe now includes leather, chain and plate cuirasses as well as
the earlier helmet/cloaks. Compare their equip sounds, verify worn items leave the
grid, and switch between clicking and Tab/controller navigation. Closing the owned
preview compacts its disposable build. Changes remain uncommitted for review.

Final targeted verification: **117 focused rendered + 127 headless equipment +
200 headless collection assertions = 444 passing**. All twelve changed runtime/test
inputs match the archived executed bytes in each final run; the companion
[audit](IMP-018-INVENTORY-REFINEMENTS-2026-11-28.audit.json) records hashes,
exact roots and capture identities. `git diff --check` passes.

Cleanup compacted nine exact owned roots, removing **16,145 copied/cache files /
1,938,468,277 logical bytes**, with **15,399 archived source entries** verified.
Reports, logs, inputs, source ZIPs and reviewed captures remain; no full owned build
is retained. Superseded failures stay recorded. No global artifact scan or
allocated-storage claim was made.

Completed **13:03:51 EST**, elapsed **35 minutes 3 seconds**; visual/audible user acceptance remains open.
