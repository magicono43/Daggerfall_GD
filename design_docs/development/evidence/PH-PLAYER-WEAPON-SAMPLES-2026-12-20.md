# Privateer’s Hold player weapon samples, 2026-12-20

An Archer in the alternate visit carried two iron bows at once. The
random Short Bow (129) used `female-human`, archive 233, record 16 for
the female Breton Explorer. The authored Long Bow (130) kept `male-human`,
archive 234, record 11. All 28 random weapons across both fresh visits
used the player’s body and archive 233. The first alternate pile held a
silver Mace (124). Neither visit rolled random arrows.

| Visit | Random weapons by source | Humans with fixed bows | Fixed arrows |
| --- | --- | ---: | ---: |
| Default | 8 Skeleton, 2 Archer, 1 Rogue | 13 | 128 |
| Alternate | 8 Skeleton, 2 Archer, 6 Warrior, 1 pile | 16 | 144 |

[The fixture](../../../main_project/tests/ph_loot_samples.gd) records
assignment IDs before NPC equipment is added, then checks actual custody
at readiness. All 100 source summaries matched the [armor baseline](PH-PLAYER-ARMOR-SAMPLES-2026-12-20.md)
after excluding timings and the added weapon details. Comparisons include
class, coins, arrows, gear and random category counts, equipped counts,
armor and clothing details. Live template reads remained one per enemy
assignment, 20 default and 23 alternate.

## Selection, construction and inventory

All eight stock profiles reference [the player weapon pool](../../../main_project/content/items/LOOT_PROVENANCE.md#player-weapons-and-ammunition).
Imp D keeps zero WP chance. Isolated level-one PCG32 stream 54 checks
covered eight races and both genders on each seed and source below.
They checked the selected body, child pool and record identity, template
and order. Missing appearance, unknown race and unknown gender each
returned `invalid_loot_appearance` on these selections.

| Seed | Source | Result |
| ---: | --- | --- |
| 78 | All seven profiles with WP chance | Claymore 122, plus Gauntlets 103 on Warrior T |
| 233 | Archer C | Short Bow 129 |
| 313 | Pile N and Skeleton H | Arrow 131 on both, then War Axe 128 on Skeleton |
| 7089 | Pile N | Long Bow 130, Cuirass 102, clothing 202 female or 177 male |

The arrow used `male-human` for all 16 players. The next weapon in the
same assignment used the player's body. The earlier armor and clothing
cases still passed. The aggregate distributions from 16,000 samples over
eight profiles, seeds 0–999 and levels 1 and 10 matched the earlier run. Each
level yielded 3,985 WP selections including 201 arrows. Diagnostics left
live randomness, item counters, assignment facts and pending work unchanged.

The separate weapon selector checked all body mappings. As in DFU
`ItemBuilder.ApplyWeaponMaterial`, gender chooses archive 233 or 234 and
race adds no weapon offset. Singleton grants exercised generation, collection
insertion and visible inventory icons for all 18 weapons in both archives
and one neutral stack of nine arrows in archive 207, record 16. Arrows
kept the project’s condition 1. Equipment bindings covered both bows and
all 16 melee weapons. The original run used Katana base record 9 in
inventory. The [icon follow-up](PH-KATANA-ICON-2026-12-20.md) verifies
DFU record 10 in inventory and both equipped hand orientations separately.

## Matched cost

Windows Godot 4.7.2 `ed1daf0bf`, headless, 60 FPS ceiling, classic source,
clock 0, 32 zero seed bytes, default then alternate. Times in milliseconds
compare the first run of each build. Assignment times cover the real ITEM call,
excluding fixture reads and later NPC equipment. The WP column includes the
entire assignment for each source with a weapon.

| Visit | Calls / records | Entry | Preparation within entry | Assignment | With WP | Peak call |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Default | 28 / 41 | 3262.842 → 3176.104 | 1781.452 → 1786.428 | 66.430 → 62.866 | 25.024 → 24.998 | 6.404 → 6.492 |
| Alternate | 31 / 56 | 3419.324 → 3403.602 | 1794.073 → 1809.553 | 79.454 → 83.774 | 39.779 → 44.861 | 7.310 → 9.962 |

Total assignment rose 0.756 ms across 59 calls. The 14 calls with WP
together rose 5.056 ms. One Warrior with three shields and one weapon
accounted for 3.504 ms of that change. This same assignment varied from
6.458 to 12.269 ms during the earlier armor work. ITEM now checks the
chosen template type on each WP hit to identify ammunition. This comparison
cannot isolate that cost from run variance.

An isolated repeat with identical source hashes and fixtures measured
6.520 ms for the same Warrior, close to the prior 6.458 ms. The 14 calls
with WP took 63.103 ms combined against 64.803 ms before this change.
All 100 source summaries excluding times and all diagnostic aggregates
matched the first weapon run. The spike did not recur. These few runs
do not establish a sustained timing difference.

| Repeat visit | Entry | Preparation | Assignment | With WP | Peak call |
| --- | ---: | ---: | ---: | ---: | ---: |
| Default | 3063.565 | 1755.423 | 59.405 | 22.767 | 6.402 |
| Alternate | 3252.492 | 1737.627 | 78.167 | 40.336 | 7.394 |

## Reproduction and retention

[The launcher](../../../main_project/tools/review_loot_assignment.ps1)
recorded HEAD `80b8568` with working edits and stock `loot.json` SHA-256
`6df816ce1949bd8c703a8d24274429d936aa81795a7849e9afed9c97aa8c233d`.
Exact roots under `main_project/tests/.runs/` retain reports, logs, fixture
and input identities.

| Selector | Passed | Root |
| --- | ---: | --- |
| Earlier `-Headless -Samples` | 513 | `loot-assignment-67bade6e461440709dfba5b86dc4f108` |
| `-Headless -Weapons` | 245 | `loot-assignment-5cc9d3a851004caeb96a557d4b11bb76` |
| `-Headless -Samples` | 753 | `loot-assignment-9015085c670e41d39c5343b4a576031c` |
| Repeat `-Headless -Samples` | 753 | `loot-assignment-13e3d2edd53c48ff90f5b263424b9e60` |

All three new children exited 0 with only the existing Windows root certificate
store diagnostic on stderr. The launcher compacted isolated storage and
all three archive hashes checked out. Override, rendered equip and restore
checks are separate. Comprehensive qualification and exports remain deferred.
