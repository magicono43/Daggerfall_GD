# Equipping directly from loot · 2026-12-20

[IMP-018](../tasks/IMP-018.md) and [IMP-021](../tasks/IMP-021.md)
follow-up to [PH loot](PH-LOOT-2026-12-20.md) and
[inventory actions](PH-EQUIP-ACTIONS-2026-12-20.md). This supersedes
Take first for eligible items while retaining existing acceptance limits.
The later [refusal pickup change](PH-LOOT-REFUSALS-2026-12-20.md)
supersedes the original failed-custody behavior below for broken and
class-prohibited gear.

## Source comparison and use

Pinned read-only DFU 1.1.1, `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`
lines 608–652, 1322–1426, 1490–1583, 1870–1881 and 2025–2074.
See the [DFU MIT notice](../../../main_project/content/ui/classic/DFU_LICENSE.txt).
DFU selects Remove for loot. Remote left-click follows the selected mode.
Right-click exchanges Equip and Remove for one click. Equip calls
`CanCarryAmount`, `TransferItem` and `DoTransferItem`, which transfers
before calling `EquipItem`. It refreshes the lists and doll and keeps
ordinary loot open. Internal_Strings.csv line 828 supplies
`cannotCarryAnymore`. TEXT.RSC 29 and 1068 cover breakage and career
restrictions. Existing equip sounds and hand preparation still follow
the original equipment and inventory owners.

* In the stock view, open loot and right-click one eligible weapon,
  armor piece or garment, or choose Equip and click its grid cell.
  Right-click in Equip just takes a single eligible item. The mode
  stays selected. Stacks, other items and Ctrl-right-click keep
  Quantity. Controls outside the world loot grid keep their bindings.
* [ITEM-010](../../design/systems/ITEM/ITEM-010.md) D01/D05 and the
  [remote equipment contract](../ITEM_EQUIPMENT_CONTRACT.md) require
  checked one-unit pickup and equipment together. A refusal leaves
  custody, quantities, other gear, cues and preparation unchanged.
  This deliberately differs from DFU placing broken or prohibited
  gear in the backpack. Use Remove to take it separately.
* The [interaction policy](../WORLD_RETRIEVAL_CONTRACT.md#direct-equipment-from-loot-2026-12-20)
  controls the allowed kinds, right-click shortcut and messages.
  See the [mod examples](../../../main_project/content/items/LOOT_PROVENANCE.md#equipping-directly-from-loot).
  Legacy complete replacements omit both options safely. A package can
  opt in any subset and loose content can replace individual fields.

## Operation and lifetime

Inventory submits stable IDs and revisions. MOVE checks the original
lease, session, approved player and both inventories, the current item kind
and interaction policy. It scopes the permit and original record to the
synchronous mutation. The pure final guard checks the lease is still
the same after admission. ITEM validates the whole plan and updates
custody, displaced pieces and bindings together. Existing CHAR protection
and COMBAT timing consume the committed arrangement. No new polling.

Once ownership changes, ITEM delivers remaining work under the actor
context. A retry requires the exact outstanding delivery. MOVE refreshes
corpse emptiness, supplies any required acquisition consumer with the
moved unit and its changes, then releases the ITEM receipt and outstanding
handoff. A delayed final release also lets WORLD remove an empty disposable
pile after the pane has closed. Reusable treasure keeps its assigned
source. SAVE still requires settled work and closed leases. No new save
fields, logs of prior clicks or migrations.

### Files for review

Under `main_project/`, the defaults and validation live in
`content/move/interactions.json` and `scripts/data/interactions.gd`.
The request goes from `scripts/ui/inventory_classic.gd` and
`scripts/ui/inventory_view.gd` through `scripts/move/world_interaction.gd`
to `scripts/item/equipment.gd`. The focused cases are in
`tests/dungeon_treasure_cases.gd`, `tests/dungeon_treasure_equip.gd`,
`tests/ph_population_loot_cases.gd` and `tests/ph_gold_stock_cases.gd`.
The dungeon treasure and population launchers below expose the new cases.
The linked owner contracts, tasks, mod guide and earlier evidence record
the new behavior.

## Targeted verification

Godot 4.7.2 stable ed1daf0bf on Windows, uncommitted tree based on
`80b8568`. Fixed zero seed, controlled fixtures and simulated input.
Commands use `main_project/tools/` with `-Mode` and `-Focus` as shown.
The writer runs its own separate reader. The launch audit takes `-Stage stock`.
Roots below are relative to `main_project/tests/.runs/`.

| Script and selector | Mode | Pass | Root |
| --- | --- | ---: | --- |
| verify_ph_population.ps1 loot-equip | Headless | 359 | `ph-population-headless-28f056de1a8c431ab0a94c3a3e8ac199` |
| verify_ph_population.ps1 loot-equip | Rendered | 362 | `ph-population-rendered-9fc89d143b864debab4e08e4da079317` |
| review_dungeon_treasure.ps1 direct-writer and direct-reader | Rendered | 55 + 27 | `dungeon-treasure-rendered-071da44b25724f199c82eedff3106283` |
| review_dungeon_treasure.ps1 direct-mod | Headless | 40 | `dungeon-treasure-headless-fe9171ed7a2840cf94a98b3aab47136e` |
| review_dungeon_treasure.ps1 direct-loose | Rendered | 39 | `dungeon-treasure-rendered-c4c89f80591c409ba034c7e06384232e` |
| review_dungeon_treasure.ps1 direct-recovery | Headless | 39 | `dungeon-treasure-headless-0425b7d3468c41da991f08096c8d68f1` |
| review_ph_gold.ps1 loot-polish | Rendered | 26 | `ph-gold-stock-rendered-16c3035ee7344a01ada0f4f241d982e3` |
| profile_launch.ps1 stock stage | Headless | 11 | `launch-audit-headless-64caad65389f4834b1e741d2421133ae` |

* The Thief case uses Explore Privateer's Hold and a controlled starting
  lane with a real melee kill, corpse preparation, Grab and pointer
  activation. It checks the original weapon ID, single revision and
  equip cue, remaining possessions, gold, depletion, closure and stale
  controls. The render shows the sword in the free hand, six remaining
  entries and a load increase from 29.38 to 34.38. No reroll or
  outstanding transfer.
* The treasure fixture reuses the Katana, tower shield and day gown
  source. Stock controls reject a direct ITEM bypass, wrong lease,
  stale item and equipment revisions. A temporary zero condition and
  excessive weight during synchronous callbacks exercise the real
  refusal order, capacity and UI. Repeated stale clicks have no effect.
  The separate native reader checks the three worn identities, no
  replayed cue, exact ITEM/WORLD/NPC/corpse checkpoint facts and pile
  visibility. The dropped-pile route retains ordinary gold and item
  handling and equips the final item before closing.
* Installed `direct.loot` enables only armor and disables the shortcut.
  A loose override selects weapons and clothing and re-enables the shortcut.
  Ineligible pieces stay in the pile until taken normally. Both paths
  result in the same three doll layers. Invalid kinds, duplicates,
  non-boolean right-click, empty and legacy lists are checked separately.
* Controlled recovery withholds ITEM delivery and then the QUEST
  acknowledgement. Closing does not prevent retry. Observed one
  acquisition, matching unit, quantity and destination, no repeat
  commitment and no retained delivery. Also checked malformed request
  IDs, distinct rejection messages, right-click in Equip, and delayed
  cleanup of the last dropped item. Real LAW/QUEST providers remain
  separate integration gates.
* Reviewed rendered Godot captures against the source interaction and
  wording. The stock parchment shows “Katana is broken.” and
  “You cannot carry anymore stuff.” without clipping. The loot pane
  remains open with just four gold, the gown under both hand layers,
  and Equip selected. The loose policy leaves the blocked shield visible
  behind its Take first notice. No live DFU run, physical-device input
  or audible comparison. Cue checks count submissions.

## Cost and retained evidence

On the same generated gear the ITEM collection serial advances once per
direct equip and twice for separate Take and Equip. Refusals advance it
zero times. Three direct pieces cost three commits. The installed and
loose cases used five and four respectively. Only the selected request
uses world access, source membership and admission checks. The shortcut
looks up one policy on click. Existing affected-container capacity checks,
redraws and equipment conflicts still scale with current contents.
No frame-time or worst-case mod stress measurement.

Compared with the [previous stock launch](PH-EQUIP-ACTIONS-2026-12-20.md#cost-corrections-and-retention),
the full composition stayed at 70 domains, 89 resources and 40,065
records. The existing ordinary interaction definition gained fields.
Validation, copy and release of move.interactions took 3/103/16 µs
previously and 3/107/17 µs here. Folder selection took 11.437 s and
11.553 s respectively. Single samples do not establish a trend.

All 958 assertions in the table passed. The first headless Thief run
established the left-click Equip path before adding the alternate
gesture and custom refusal fields. Rendered Thief, ground pickup and
the final interrupted case used the final gameplay code. The stock
treasure writer, reader and two policy runs preceded the last MOVE
changes for invalid request IDs, explicit participant refusal reasons
and delayed release. These cases used valid IDs, no participant
refusal text and immediate equipment delivery under an open lease.
The final recovery test directly checks the changed cases. No changes
to the successful writer's save inputs or the reader's restore logic.

Two earlier headless direct-recovery runs passed 27 and 29 checks in
`dungeon-treasure-headless-488779f15b2a45fb99c28a106a474f79` and
`dungeon-treasure-headless-4154ce7cfee947db9763f92ce8ff6fe4`. Superseded by
the 39-check case and excluded from the total. Compared 12 relevant
source and fixture hashes per Thief run, 16 for dungeon runs, 13
for dropped loot and 10 for startup, with the differences above.
Checked all ten compact input archives and kept reports, logs, required
captures and recoverable save inputs. No copied projects or caches
remain in these roots. The Windows certificate-store diagnostic
was present. The launch audit also reported the same single ObjectDB
instance at exit seen in the previous stock sample.

Comprehensive equipment and project qualification and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
Prior acceptance and milestone gates are unchanged.
