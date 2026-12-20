# Privateer’s Hold player armor samples, 2026-12-20

[The fixture](../../../main_project/tests/ph_loot_samples.gd) compares
the [previous clothing run](PH-PLAYER-CLOTHING-SAMPLES-2026-12-20.md)
with the new [stock armor mapping](../../../main_project/content/items/LOOT_PROVENANCE.md#player-armor-and-clothing).
The same female Breton Explorer enters first under default settings and
then with Alternate Random Enemy Selection enabled. The meter separates
ITEM random awards from gear added by NPC before the visit becomes ready.

All eight live random armor items used `female-human` and archive 247.
The default Rogue carried leather boots. The alternate visit yielded a
leather left pauldron in the third pile. Three Warriors carried an iron
kite shield, a chain round shield, a leather kite shield, a leather round
shield, a chain tower shield and a leather right pauldron. Existing NPC
outfit armor also retained the Explorer’s form. Random weapons and fixed
bow supplies retained their authored body.

All three sample runs matched all 100 earlier source summaries across 42 residents
and eight piles per visit. The comparison excludes elapsed times and the
new armor details. It covers source class, gold, arrows, counts of initial
gear and random awards by category, equipped counts and clothing details.

## Isolated stock selections

The test checks every published profile against the preserved DFU table.
All eight profiles link AM to `ph-player-armor`. Skeleton H and Imp D
keep zero AM chance. The six positive profiles use PCG32 stream 54 and
level 1. Each case checks all eight races and both genders against
independent body, child pool, record identity and template expectations.

| Profile | Seed | Expected armor | Expected clothing |
| --- | ---: | --- | --- |
| Pile N, Orc A, Archer C, Thief and Rogue O, Nightblade and Orc Shaman U | 15 | Left Pauldron 105 | None |
| Warrior T | 15 | Round Shield 110 then Helm 107 | None |
| Pile N | 462 | Tower Shield 112 | Female 187 or male 152 |

The same probes repeat the three clothing cases from the previous run.
Missing appearance, unknown race and unknown gender are checked separately
on each positive seed. The diagnostic batch still covers seeds 0–999 at
levels 1 and 10 on eight profiles and checks that live randomness, item
counters, assignment facts and unfinished work are unchanged. All 16,000
sample outcomes produced the same aggregate distributions as before.

## Construction

The separate armor selector grants each of the eleven templates in turn
to the real ITEM generator under a controlled requester. It checks matching
bodies and archives, material and style consistency, full condition, stock
equipment placements including four left-hand shields, collection admission
and visible AV inventory icons for all 88 generated items across eight
bodies. The preview checks use leather, chain and iron plate with every declared
style. All 480 combinations had visible icons across 37 distinct source
records per archive. The project keeps uniform legal style selection.
DFU passes variant zero through material
clamping for random loot.

## Matched cost

Windows Godot 4.7.2 `ed1daf0bf`, headless, 60 FPS ceiling, stock classic
data, clock 0 and 32 zero seed bytes. Times are milliseconds. Assignment
measures the real ITEM call before ID inspection and equipment construction.
The AM column sums entire calls with at least one armor award. Default
visits had 28 assignments and 41 random records. Alternate visits had
31 assignments and 56 random records.

| Visit | Build | Entry | Preparation within entry | Assignment | With AM | Peak call |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Default | Earlier clothing | 3153.446 | 1770.845 | 62.395 | 3.322 | 6.813 |
| Default | Player armor | 3388.795 | 1950.584 | 64.718 | 3.034 | 6.395 |
| Default | Isolated repeat | 3222.442 | 1837.589 | 64.867 | 2.938 | 6.166 |
| Default | Final | 3262.842 | 1781.452 | 66.430 | 3.052 | 6.404 |
| Alternate | Earlier clothing | 3368.518 | 1782.255 | 76.472 | 20.718 | 7.128 |
| Alternate | Player armor | 3632.074 | 1922.953 | 90.284 | 27.951 | 12.269 |
| Alternate | Isolated repeat | 3460.008 | 1779.569 | 79.963 | 21.973 | 7.199 |
| Alternate | Final | 3419.324 | 1794.073 | 79.454 | 21.286 | 7.310 |

The Warrior with three shields took 6.230 / 12.269 / 6.554 / 6.458 ms. The
spike prompted a repeat with identical source hashes and did not recur.
From the earlier to the final build, the five calls with armor together
took 0.298 ms more and the 41 gold-only calls took 3.821 ms more. Total
assignment rose 7.017 ms across both visits. These limited observations
cannot separate appearance resolution cost from run variance.

Grant preparation precedes the measured assignment and resolves player
pools even if AM never succeeds. NPC and ITEM initially both requested
the templates. The final build consolidated those reads in ITEM. A
test-only counter confirmed one live `required_templates` call per enemy
assignment, 20 default and 23 alternate, excluding layout preflight and
piles. This changed the grant path and required a fresh sample. The
controlled armor selector bypasses NPC grant preparation, so its generator
and AV evidence still applies.

## Reproduction and retention

Use [the launcher](../../../main_project/tools/review_loot_assignment.ps1)
with the switches below. Exact roots under `main_project/tests/.runs/`
retain reports, logs and source identities at HEAD `80b8568` with working
edits. Both selectors used `loot.json` SHA-256
`d0a26402913337eb3fd70fde5290054b0722d3193e1fb4f4f7e2ad28294cf139`.

| Selector | Passed | Root |
| --- | ---: | --- |
| Earlier `-Headless -Samples` | 376 | `loot-assignment-aae51154a380434c9684da4b3d76b65a` |
| `-Headless -Armor` | 887 | `loot-assignment-ccbdd94d5f4a4e3c87d4666ad65bc63b` |
| `-Headless -Samples` | 511 | `loot-assignment-0112cfff1b004eba9332c10df5ab9497` |
| Repeat `-Headless -Samples` | 511 | `loot-assignment-7dafe623b9114933b6b1251378c601f2` |
| Final `-Headless -Samples` | 513 | `loot-assignment-67bade6e461440709dfba5b86dc4f108` |

All four new children exited 0 with only the existing Windows root
certificate store diagnostic on stderr. The launcher compacted isolated
storage and all four archive hashes checked out. This evidence covers
stock generation and inventory icons. Override, rendered equip and restore
checks are separate. Comprehensive qualification and exports remain deferred.
