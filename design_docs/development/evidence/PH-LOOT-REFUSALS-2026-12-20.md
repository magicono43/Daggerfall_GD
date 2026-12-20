# Picking up rejected loot equipment · 2026-12-20

This user-requested [IMP-018](../tasks/IMP-018.md) and
[IMP-021](../tasks/IMP-021.md) follow-up supersedes the broken and
class-restricted cases in [direct loot equipment](PH-LOOT-EQUIP-2026-12-20.md).
Other equipment requests retain the same rules.

## Behavior and evidence from DFU

Read-only DFU 1.1.1, `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`,
lines 1322–1393, 1414–1422, 1511–1583 and 2025–2074.
The remote Equip action checks carry space, transfers to the local
collection and tries EquipItem. Zero capacity reports
`cannotCarryAnymore` from Internal_Strings.csv (828). A broken item
wins over class restrictions. TEXT.RSC records 29 and 1068 supply the
click-to-dismiss dialogs. Neither refusal reaches slot replacement
or hand preparation. See the [DFU MIT notice](../../../main_project/content/ui/classic/DFU_LICENSE.txt).

The project keeps [ITEM-010](../../design/systems/ITEM/ITEM-010.md)
admission atomic. MOVE asks ITEM to equip first. Only an uncommitted
`broken` or `career_restriction` result listed in the target policy can
trigger one ordinary one-unit Take. Inventory presents the outcome
after capacity is known. A failed Take supplies its own error. Stale
controls, permission failures, other equipment conflicts and disabled
gear kinds cannot trigger a pickup. The [mod guide](../../../main_project/content/items/LOOT_PROVENANCE.md#taking-broken-or-forbidden-gear)
shows how to change either reason or disable both.

## Ownership and review files

* `main_project/content/move/interactions.json` opts the ordinary
  interaction into both reasons. `scripts/data/interactions.gd`
  validates the optional list. Complete older policies retain the
  previous empty default. Installed and loose patches can replace it.
* `scripts/move/world_interaction.gd` retains the same actor, target,
  original possession and lease guard. A successful pickup returns
  the transfer outcome with `equip_refusal`. The original click is
  used for retry matching and the actual Take for collection delivery
  release. No equipment transition is created for a refused item.
  The existing handoff owns only outstanding delivery and disappears
  on settlement. See [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md)
  and the [equipment contract](../ITEM_EQUIPMENT_CONTRACT.md).
* `scripts/ui/inventory_view.gd` refreshes both lists and shows the
  existing replaceable refusal message. The paper doll, selected mode,
  existing gear and preparation remain intact. Pending handoffs use
  existing recovery feedback first. Ordinary button audio retains
  the project's input-time placement. DFU plays its transfer button
  click after refreshing. There is no equip cue on refusal.
* `tests/dungeon_treasure_equip.gd`, `tests/dungeon_treasure_cases.gd`
  and `tools/review_dungeon_treasure.ps1` add focused checks. Settled
  possession and equipment state use existing native snapshots. No new
  SAVE fields, migration or completed operation records.

## Focused verification

Windows, Godot 4.7.2 stable ed1daf0bf, working tree based on `80b8568`.
Controlled zero-seed, 60 FPS cap and simulated input. Use
`main_project/tools/review_dungeon_treasure.ps1 -Mode <mode> -Focus <focus>`.
The writer automatically starts a separate reader. All roots are under
`main_project/tests/.runs/`.

| Selector | Mode | Passed | Root |
| --- | --- | ---: | --- |
| direct-refusal-retry | Headless | 38 | `dungeon-treasure-headless-9d3f5daf82b54d06a00e29e19d8b1366` |
| direct-refusal-mod | Headless | 51 | `dungeon-treasure-headless-e3a2d0e6636043e6b9b1a8b1b6be251a` |
| direct-refusal-writer and direct-refusal-reader | Rendered | 73 + 29 | `dungeon-treasure-rendered-b4e2e64c5a8a464fbe730f33cc1d6cd4` |
| direct-refusal-loose | Rendered | 54 | `dungeon-treasure-rendered-b55004679dc04f538d04c7f32c0e841b` |
| verify_ph_population.ps1 -Focus loot-equip | Headless | 359 | `ph-population-headless-79b866c9ffec43b1bdb83d76d6eb6132` |
| profile_launch.ps1 -Stage stock | Headless | 11 | `launch-audit-headless-eb1fbc90c93a436eb20cfcc37992e4e3` |

The existing fixed treasure source produces a Katana, tower shield,
Day Gown and coins. Equip a steel dagger first. The fixture selects the
stock Mage career only for the inventory actions and checks the real
long-blade and tower shield restrictions. It sets zero condition on
the Katana and gown, then restores the original career before saving.
These are controlled inputs to real inventory, MOVE, CHAR and ITEM code.

* Stock Equip and the Remove-mode right-click shortcut put all three
  items into carried inventory, unequipped. The Katana is both broken
  and forbidden. Its breakage message wins. The shield gets the two-line
  class refusal and the gown the short-name breakage message. Dismissing
  each leaves the grids current. Overweight healthy and broken Katanas
  both get the capacity message and remain remote.
* The independent reader checks exact native ITEM, WORLD, NPC and
  corpse state, all three identities in the backpack, both broken
  conditions, absence of replayed equip cues and no pending handoff.
* Installed `direct.loot` allows only broken items to transfer. The
  loose override allows only class-restricted items. Both check the
  effective provider, intact items, revisions, no extra preparation,
  no displacement or cue, stale clicks, and released delivery. Negative
  inputs include non-list, unsupported, repeated and non-string reasons.
* Simulated lost QUEST acknowledgement retains the committed pickup.
  Retry after closing the pane completes the acquisition once and
  releases both collection receipt and requester. Real LAW/QUEST
  integration remains a separate gate.
* In the Thief encounter the player equipped a usable weapon from
  the corpse. Taking the remaining loot marked the corpse empty
  and left that weapon equipped.

Reviewed the rendered stock `direct-full-broken.png`, `refused-weapon.png`,
`refused-armor.png` and `refused-clothing.png` against the DFU source
and classic text. The capacity dialog leaves the Katana on the right.
The three centered refusal messages fit without clipping. The carried
weight advances to 31.13, 43.63 and 46.13 respectively. The last stock
capture leaves only four gold on the right. The same loose capture
shows the Katana and Day Gown still there beside the gold. These
checks used the game controls with simulated input and counted sound
submissions. No live DFU client, physical input or audible comparison.

## Cost and retention

The extra work runs on the two listed refusals only, under the original
world access checks. Ordinary collection planning and capacity checks
scale with the affected containers. The collection serial advanced once
for each successful pickup and zero for a disabled reason or a blocked
transfer. The [prior stock behavior](PH-LOOT-EQUIP-2026-12-20.md#cost-and-retained-evidence)
had zero commits on refusal. No additional idle work or separate UI pass.

Compared with the [preceding stock launch](PH-LOOT-EQUIP-2026-12-20.md#cost-and-retained-evidence),
there are still 70 domains, 89 resources and 40,065 records. One existing
profile gained a field. Validation, copy and release of `move.interactions`
went from 3/107/17 µs to 2/112/19 µs. Folder selection took 11.553 s
and 11.572 s respectively. Single observations do not establish a trend.
No worst-case timing or stress measurement.

All 615 assertions in the table passed. The first installed-mod run at
`dungeon-treasure-headless-c2a6855612cb451ca568f3c267a916fe` failed
on the test's “Day gown” spelling. Corrected the expectation to
“Day Gown” from template 196. This did not affect the earlier retry
test, which stops at the Katana. Its test script is the sole difference
in the checked runtime, data, launcher and fixture hashes.

Verified all six successful runs' compacted archives and preserved the
reports, logs, input identities and captures. The earlier failed run
retains 17 small input and diagnostic files. No copied project or cache
remains in these roots. Godot still logged the Windows certificate store
diagnostic and the stock launch reported the pre-existing single
ObjectDB instance warning at exit.

Comprehensive equipment and project qualification and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
Prior acceptance and milestone gates are unchanged.
