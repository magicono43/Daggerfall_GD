# PH actor custody and visible corpse retrieval · 2026-12-20

## What failed

The stock Thief had seven rows at death. All seven reached the correct
ready corpse. Aiming at the middle of the visible torso and pressing and
releasing Grab returned `blocked` with no explanation and no inventory.
At the same placement, aiming just above the floor opened the stock pane
and allowed pickup. The first demonstrated failure was the MOVE hit test.
It does not establish the player's precise aim or save configuration.

The old PH box spanned 0.4 × 0.08 × 0.4 m at the floor. The 2.15 × 0.9 m
human image has a centre 0.45 m above its root. The repaired query sphere
has a 0.6 m radius and a per-profile centre. Support geometry is independent.
The centre and the original low point both select the same body. Inserting a
0.12 m solid inside the sphere between the exposed surface and centre still
lets the ray hit the surface, but invalidates access and prevents a lease.
Removing the obstruction restores eligibility.

## Reproduction and observations

In **Explore Privateer's Hold**, defeat a human in ordinary combat, stand
near the body, aim at the middle of the visible torso and use Grab. The
right grid should open in Remove with weapons, other possessions and any
coins. Click a weapon, close and reopen to check the remainder.

For the repeatable short version use
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus loot`.
The fixture uses the normal title control, DATA opening clock, zeroed
32-byte seed, default selection, player level one and the real 42 residents
(three Thieves, six Archers and four Rogues). To skip the dungeon journey,
it stages the initial poses of the player and the already assigned enemy
in the established clear upper corridor. Walking, aimed melee with the
stock Daedric dagger, death, targeting, activation, UI button signals and
custody use the composed owners. Inputs are simulated. The full walk to the
original spawn and physical mouse hardware were outside this check.

The default Thief at placement 1 record 2 is `enemy-2`, level 1,
`dungeon-thief-loadout` with `dungeon-thief-loot`. Its source is container 3.
Two 7-point attacks defeat it. The pre-preparation signal records the actual
inventory independently of the destination. Before the fix, item 18
(`dfu-item-118`) wore from 1200 to 1199, item 20 from 4096 to 4094.
Items 18–21 were equipped. Item 22 was an extra bow, stack 6 held eight
arrows and stack 5 had seven gold. No actor items were left after transfer.
With the revised generation the same inputs yield a steel weapon at 899
after use, different armor rolls, the bow, eight arrows and 18 gold.
The corpse location stayed (18.29874, 38.44623, −17.88428) m. The real
remote lease points at container 30. On the first pane all seven rows
are visible under Weapons & Armor. The first weapon click transfers the
actual unequipped item to player container 1. A callback from the closed
pane is rejected after reopening. Taking the gold raises the purse from
150 to 168. The earlier internal arrow-only notice for this weapon now
reads “Took 1.” The classic hover line remains separate.

The rendered `loot-native` run includes reviewed `thief-aim.png`,
`thief-loot.png` and `thief-pickup.png`. The centred crosshair, highlighted
Remove, seven remote rows and subsequent weapon movement are visible.
The partial save has five rows left, the second is depleted. A separate
process compares actor, world (including eight dungeon sources), movement,
time, ITEM, physical rules, NPC, corpse and interaction data, opens the
remaining rows and checks true empty feedback after loading depletion.

### Other live residents and recovery

| Source | Actor and result |
|---|---|
| Fixed Archer, 1/5 | `enemy-5`, eight rows. Item 27 moved to the player. The bow and twelve arrows remained. Five coins raised the purse to 155. |
| Classic flag Rogue, 4/16 | `enemy-36`, slot 1, Thief loot profile. Eight rows including the equipped item 77, bow, eight arrows and fourteen gold. Purse reached 164. |
| Fixed Orc, 1/4 | `enemy-4`, five rows. This monster control starts wounded via CHAR at eight health. Real melee did three then five damage. Item 23 and six coins were taken. |
| Fixed rat, 1/108 | `enemy-9`, no gear or loot before combat. The correct empty message appeared without opening inventory. |

On the Rogue, a failure immediately after the first committed transfer
left one row in the destination and the rest in the source. Their union
equalled the original ITEM inventory. The inaccessible pending corpse
blocked native capture. Pause → Retry remains preparation and a second
resume reached ready with the same container and unchanged randomness.
Completed requests and transfers were released. The control does not add
receipts to a save or change readiness for unfinished work.

### Installed and loose Thief changes

The [Wardrobe example](../../../main_project/content/items/LOOT_PROVENANCE.md)
uses installed `loot.wardrobe` table, pool and profile definitions plus
the real Thief loadout. Later loose files supply the final count, base gold,
shirt, body and fixed level. The installed profile stayed active.
The resulting level-three loot request on the level-one enemy produced
nine gold and one `dfu-item-202` in addition to gear. The first remote
grid showed all eight rows including the blue shirt under Weapons & Armor.
Taking that exact item 18 and using Clothing & Misc → Equip while the
remote remained open preserved female-human body, style 0, blue dye and
100 condition. The reviewed `thief-loot.png` and `thief-equipped.png`
show the icon and the equipped shirt (archive 237, record 50). The native
comparison includes the equipped item in both restored branches.

An initial cold launch left the disposable package disabled. Publication
correctly rejected the loose patch's missing `wardrobe-table`. The
fixture now explicitly enables the original package on both launches.
Only the reader needed repeating, using
`-Focus loot-mod-reader -SourceRun <writer-root>` with the same configuration
and original save files. The copied writer expectations and packaged
loot file matched their source SHA-256 values. The regular
`-Focus loot-mod` runs both stages.

## Focused runs

Run IDs are relative to `main_project/tests/.runs/`. Start with
`ph-population-headless-` or `ph-population-rendered-` as indicated.
Each has its own input manifests, stage logs and result. Source base
`80b8568` with working edits, Godot 4.7.2 stable `ed1daf0bf` on Windows,
rendered D3D12 Forward+ on Intel UHD Graphics 630. The Windows certificate
store warning was permitted by the existing launcher.

| Mode and focus | ID | Observation |
|---|---|---|
| Headless inventory | `ad0a9991b4b24cf18e1bacb83472edac` | 542 passed on original content, setup only |
| Headless loot | `be9afe56e9c34c09adfdbff89d3ed3cb` | Invalid fixture smoke. Money lacks body, player lost steel-weapon encounter. Corrected observer and selected existing Daedric dagger |
| Headless loot | `672075d6ddca409d91ba3a227573b08c` | Original centre ray failed, floor probe succeeded |
| Rendered loot | `bb1b8655bb444ba3bddd761b790c1954` | Original centre activation failed, floor probe succeeded |
| Headless loot | `dcbead5c37c74f33afaf5ac6453146c4` | 347 passed after repair |
| Rendered loot-native | `6922767cf44c47d6af512748f4f39127` | Writer 411 and cold reader 48 passed |
| Headless loot-archer | `4f625efcf6db473a841f451baa70e6e0` | 343 passed |
| Headless loot-rogue | `3f9746f8130a4914b390e1f13e40ccf5` | Player died fighting the Rogue at 3/0. No retrieval evidence |
| Headless loot-rogue | `26a4e84b0f4847e8bbc5a9d2406aec6b` | 350 passed at 4/16 |
| Headless loot-rat | `9cc04cc3214a433db8ff0b93ea2f727f` | 327 passed |
| Headless loot-orc | `31854c6e61204fd799397a8de21d62ec`, `14eff8e1519141448181c46dff3b458a` | Player died, then alternate plate kit exceeded the bounded attempts. No retrieval evidence |
| Headless loot-orc | `ff8a48cb96884be9958cca832e95f1d7` | 344 passed with wounded control |
| Rendered loot-mod | `cc94270abbf84a69a520b043c7375788` | Writer 424 passed. Initial cold fixture rejected before restore |
| Rendered loot-mod-reader | `c421037f78e04c28b9e1106ef3df06a4` | Corrected cold reader 49 passed on the same saves |
| Headless loot-mod-reader | `00c1d4eaa31f4f4892b30c380174e028` | 47 passed on the original modified writer's two branches with the final DATA validators |

Switching the selected Rogue record and changing the Orc setup only
affected those two selectors. The earlier Thief and Archer results retain
their original identities. The older upper-hall play fixture now saves
its independent pre-transfer observation for `retrieve`. Older expectation
files lacking that observation are insufficient. The long upper-hall path
was not replayed. Passing launchers compacted their disposable profiles.
Original failures, including the writer paired with a failed initial
reader, are covered by the assignment's separate cleanup ledger.

For the matched Thief, times below are single samples in microseconds.
The confirmation-to-ready interval includes deferred scheduling. Pickup
times the synchronous first stock weapon button signal including ITEM and
notice work, before redraw. The original run used the floor workaround for
pickup. The comparison keeps seven rows but includes the changed material
and gold. It cannot isolate timing noise or predict population scaling.

| Mode | PH entry before → after | Confirmation to ready | Pickup |
|---|---:|---:|---:|
| Headless | 3,078,530 → 3,046,358 | 29,844 → 29,349 | 17,494 → 17,543 |
| Rendered | 5,665,809 → 5,589,655 | 45,646 → 40,161 | 18,550 → 18,470 |

These focused checks do not change IMP-021 acceptance. Comprehensive checks
and Windows export qualification remain deferred pending explicit authorization.
