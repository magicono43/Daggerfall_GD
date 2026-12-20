# Privateer’s Hold loot samples and assignment cost, 2026-12-20

All 13 humans in the default level-one visit already had coins and equipment
at entry. Their 86 starting gear records included 60 equipped items and
13 ammunition stacks containing 128 arrows. These totals held after the
[generation changes](../../../main_project/content/items/LOOT_PROVENANCE.md).
The assignment measurements end at living inventory or placed treasure.
The [separate play checks](../../../main_project/tests/ph_population_loot_cases.gd) cover death,
targeting and taking items.

## Random contents apart from starting equipment

[The fixture](../../../main_project/tests/ph_loot_samples.gd) queries each
published NPC archetype and loadout and the eight actual pile profiles.
It calls ITEM `loot.diagnose` once per seed 0–999 at levels 1 and 10,
plus a repeatability check, using the isolated PCG32 stream 54. Each
distinct profile therefore has 1,000 observations per level per build.
Shared profiles reuse the same observation set. The sample checks live
RNG, allocation counters, assignment facts and unfinished work for changes.
No sample creates a possession. The two levels yielded identical category
counts and incidence. Gold scaled tenfold, including both observed endpoints.

These are sample estimates. Zero random inventories were empty in every row.
The gold column gives the observed level-one interval and mean on both builds.
WP and AM give total selections including repeats, unchanged for these seeds.
The arrows column counts the subset of corrected WP selections yielding
ammunition. Previously only piles had a separate stage, with 49 arrow-stack
selections. Previously there were zero clothing selections. CL gives the
corrected total.

| Source and DFU key | Gold only, before → after | Any non-gold, before → after | Gold range, mean | WP | Arrows within WP | AM | CL |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pile N | 86.4% → 72.2% | 13.6% → 27.8% | 1–80, 40.891 | 42 | 3 | 52 | 231 |
| Orc A | 90.9% → 87.6% | 9.1% → 12.4% | 1–10, 5.491 | 42 | 3 | 52 | 36 |
| Skeleton H | 0% → 0% | 100% → 100% | 2–10, 6.002 | 1,675 | 84 | 0 | 19 |
| Imp D | 100% → 100% | 0% → 0% | 1–4, 2.495 | 0 | 0 | 0 | 0 |
| Thief and Rogue O | 74.4% → 74.4% | 25.6% → 25.6% | 5–20, 12.491 | 160 | 7 | 128 | 0 |
| Archer C | 70.9% → 70.9% | 29.1% → 29.1% | 2–20, 10.858 | 290 | 15 | 47 | 0 |
| Warrior T | 0% → 0% | 100% → 100% | 20–80, 49.115 | 1,675 | 84 | 1,634 | 0 |
| Nightblade and Orc Shaman U | 79.4% → 79.4% | 20.6% → 20.6% | 7–30, 18.331 | 101 | 5 | 123 | 0 |

Independent of those estimates, the corrected selector checks profile gold
and WP, AM and CL against the preserved matrices, the explicit zeroes for
unavailable categories, pool membership, absent extra stages and level mode.
It checks 0% and 100%, a 2.5% cutoff and the tested sequence for a raw 200%
chance halved repeatedly. With independent first rolls the exact probability
of any non-gold in N changes from 1 − 0.95³ = 14.2625% to
1 − 0.95² × 0.80 = 27.8%. A changes from 9.75% to 13.36%.

## Production construction at level one

Each process used 32 zero bytes for the fresh session seed, stock Explore
Privateer's Hold, then a separate fresh entry with Alternate Random Enemy
Selection enabled through Settings. Each visit had 42 residents and eight
piles. A test subclass timed the unchanged ITEM assignment call and recorded
the resulting IDs before starting equipment was inserted. The fixture then
read actual custody at readiness, separating gear by those IDs. Gear includes
unequipped possessions. Random record totals include one money stack per
loot-bearing source. Each cell sums across the indicated residents or piles.
Using the same seed does not pin subsequent choices when eligibility changes
the number of draws.

| Visit and class | Sources | Starting gear / equipped | Starting arrows | Random records before → after | Coins before → after |
| --- | ---: | ---: | ---: | ---: | ---: |
| Default Thief | 3 | 20 / 14 | 24 | 4 → 3 | 32 → 52 |
| Default Rogue | 4 | 28 / 20 | 32 | 4 → 6 | 44 → 47 |
| Default Archer | 6 | 38 / 26 | 72 | 12 → 8 | 64 → 38 |
| Default piles | 8 | 0 / 0 | 0 | 10 → 9 | 332 → 264 |
| Alternate Thief | 3 | 20 / 14 | 24 | 4 → 3 | 32 → 52 |
| Alternate Rogue | 1 | 5 / 3 | 8 | 1 → 1 | 9 → 8 |
| Alternate Archer | 4 | 31 / 23 | 48 | 5 → 6 | 59 → 47 |
| Alternate Warrior | 3 | 23 / 17 | 24 | 11 → 15 | 163 → 122 |
| Alternate Nightblade | 5 | 37 / 27 | 40 | 6 → 5 | 102 → 96 |
| Alternate piles | 8 | 0 / 0 | 0 | 12 → 11 | 276 → 225 |
| Each visit, Orc | 1 | 4 / 4 | 0 | 1 → 1 | 8 → 6 |
| Each visit, Skeleton | 3 | 0 / 0 | 0 | 10 → 11 | 22 → 22 |
| Each visit, Imp | 3 | 0 / 0 | 0 | 3 → 3 | 9 → 10 |

Every human, Orc and Skeleton had non-gold possessions on both builds.
All three Imps held only coins. All rats (14 default, 11 alternate),
bats (6) and grizzly bears (2) had no loot policy or possessions. No
Orc Shaman spawned in these visits, so U has a live Nightblade sample
and a resolved Shaman binding only. All piles had gold. Six piles per
visit held only coins before, compared with seven default and five
alternate afterwards. The old default piles included 17 arrows. The
corrected piles included one default and two alternate clothing pieces.
These individual visits are too small for drop-rate inference.

The focused clothing check grants one template at a time to the real ITEM
generator in a controlled requester session. All 41 candidates generated
one full-condition male-human item with declared style and dye, a stock
equipment placement, successful collection admission and a decoded inventory
icon. Explicit ITEM previews and stock AV reads gave nonblank icons for
99 styles across 97 source records. All ten clothing dyes produced distinct
image bytes on `dfu-item-165` style 0. This checks mappings and artwork.
The separate modified-pile play case covers the actual equip and native
restore boundary for a representative garment.

## Matched headless cost

One run per build, same Windows Godot 4.7.2, classic source, entry order,
default composition, fixed seed, 60 FPS ceiling and observation points.
Times are milliseconds. Entry is the provider's elapsed time from preparation
through initialization. Assignment covers the generator, real constructors
and additive publication. It excludes the test's post-call inventory read,
separate equipment operations, and presentation.

| Visit | Entry before → after | Calls | Random records | Total assignment | Per random record | Peak call |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Default | 3,059.448 → 3,107.431 | 28 | 44 → 41 | 62.691 → 58.530 | 1.425 → 1.428 | 5.982 → 6.094 |
| Alternate | 3,403.302 → 3,450.406 | 31 | 53 → 56 | 73.031 → 80.456 | 1.378 → 1.437 | 6.189 → 7.425 |

Default assignment cost fell with three fewer records. The alternate peak
changed from a five-record Skeleton to a six-record Warrior. The latter
published three weapons, two armor pieces and coins. The three Warriors
accounted for 13.820 → 19.501 ms with 11 → 15 records. Default entry
preparation alone took 1,736.666 → 1,777.828 ms and alternate preparation
1,801.441 → 1,824.866 ms. The added 41-candidate pool increases the work
of validating grants on fresh entry, including when CL fails. These single
pairs cannot distinguish timing noise from changes outside assignment.
No recurring frame work or production instrumentation was added by this probe.

## Reproduction and retention

Run [the focused launcher](../../../main_project/tools/review_loot_assignment.ps1)
with `-Headless -Clothing` or `-Headless -Samples`. Exact roots under
`main_project/tests/.runs/` follow. HEAD was `80b8568`. The reports contain
source identities for the working edits. The baseline used the same entry
meter and diagnostic sequence before the stock pool change. New assertions
on bindings and custody and the WP ammunition counter were added after that
observation. The corrected DATA was `loot.json` SHA-256
`eb25fe2e46b43c9c07019f90eecf2f9e0c7df93174593cafd218fcd1603e82c1`.

| Selector | Passed | Exact run |
| --- | ---: | --- |
| Samples before | 103 | `loot-assignment-2b7a9d6e92c04d89bf7567e575ae6e37` |
| Clothing | 359 | `loot-assignment-c4db1ace2645499d8da5d9c1fe2d2ced` |
| Samples after | 255 | `loot-assignment-e9b7e37baee6422696b263b5c5dca84e` |

All children exited 0. Only the existing root certificate store diagnostic
appeared on stderr. The launcher compacted each isolated profile into its
verified inputs archive and retained reports, logs and identities. No copied
project or export remains. These selectors make no claim for the historical
receipt-based default course, player retrieval, frame timing, comprehensive
qualification or Windows exports.
