# PH-21 actor construction across frames

Requested on 2026-12-21. Started 06:20:27 EST from clean
`6876537e868045e2db8f1a9537bfaba8b22f5548`. This follows the
[return cost investigation](PH-07-21-RETURN-SELECTION-2026-12-21.md#return-performance-follow-up).
The level-16 doorway now yields between complete actor requests. The
longest measured frame fell by **67.2% headless** and **61.0% rendered**.
The first playable frame arrived 275 ms and 140 ms later respectively.

## Matched stock measurements

Run `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus high-classic`
or use the independent `-Mode rendered` command. Windows, Godot 4.7.2
stable ed1daf0bf, 60 FPS cap, disposable storage, 32 zero seed bytes,
DATA opening clock, normal observer and no competing job. Rendered uses
Forward+ D3D12 on Intel UHD 630. Stock Explore opened L1 alternate,
earned L16, changed to classic, took one ambient gate, approached the
arch with the controlled fixture, exited and returned through the
actual doorway. All runs had 25 fixed and 17 random sources, 15 eligible
types per random source and eight piles. Qualification covered both
settings at the captured level, reusing 760 textures and decoding 380.

Milliseconds in `high-classic-result.json`. Qualification measures
`qualified − owners`. Population measures wall time from `population`
to `treasure`, including the new gaps between batches. Worst measures
the longest process-frame interval across the entire return. First
playable starts at acceptance and includes the full reveal. P11 is the
[earlier rendered run](PH-07-21-RETURN-SELECTION-2026-12-21.md#performance-run-ledger).
Its engine and all 719 tracked inputs match B0. It was not rerun here.

| Run | Mode | Initial entry | Qualification | Population | Worst | First playable |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| B0 before | Headless | 2862.080 | 401.546 | 1079.835 | 1280.408 | 2815.051 |
| B9 after | Headless | 2990.931 | 416.183 | 1280.435 | 419.606 | 3090.237 |
| P11 before | Rendered | 4950.557 | 512.219 | 1069.392 | 1303.340 | 3226.813 |
| B10 after | Rendered | 4784.124 | 505.377 | 1238.348 | 508.726 | 3367.283 |

The observer now aggregates step durations and source counts in
`samples[].slices`. Actor work sums the calls to population, including
final registration. The busiest batch frame includes surrounding frame
work. Publication is the separate frame containing registration, spell
preparation, treasure, final checks and release.

| Run | Pauses | Actor work ms | Longest step ms | Busiest batch frame ms | Publication frame ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| B9 | 20 | 1143.475 | 80.176 | 110.269 | 201.992 |
| B10 | 20 | 1094.094 | 76.729 | 108.192 | 231.031 |

The extra population wall time was 200.600 ms headless and 168.956 ms
rendered. Of that, 136.960 ms and 144.254 ms fell outside the timed
steps, including other frame work, validation and exchanging branches.
Qualification now dominates the longest interval. Folder preparation
took 13.883 s in B0 and 14.004 s in B9. The earlier B5 implementation
reached the first playable frame in 2905.246 ms with a 397.243 ms worst
frame. These are individual observations. There is no new startup
preparation, periodic construction job or deferred first-use art.
Hardware variance, peak memory and the cost of unusually expensive
individual mod callbacks remain unmeasured.

## Scheduling and lifetime

The previous synchronous join kept all 42 requests on one frame. A
worker cannot directly perform live scene, physics, ITEM and mod
callbacks. One actor per frame would force 42 pauses even for cheap
sources. [WORLD](../../../main_project/scripts/world/arrival_crossing.gd)
instead advances [ordered sources](../../../main_project/scripts/world/dungeon_population.gd)
on the main thread until six sources or 40 ms have elapsed, then waits
for the next process frame. The time target is soft. An actor always
finishes its work before a pause. The last batch yields once more so
the final join starts on a fresh frame. Scheduling never selects a
type, changes source order or consumes a draw.

* [The visit](../../../main_project/scripts/world/dungeon_visit.gd) holds
  one cursor, its policies and the outstanding branch under the crossing
  ticket. The previous WORLD view, MOVE snapshot, ITEM tables and CORE
  requester grant are in place between steps. Switching ITEM tables
  exchanges references independent of inventory size. The three RNG
  branches stay private. Simulation, input, music and SAVE holds span
  the operation. Provisional collision stays under cover.
* [NPC](../NPC_CONSTRUCTION_CONTRACT.md) settles each actor's ITEM
  deliveries before pausing. Private CHAR candidates and MOVE receipts
  await the registration check. Availability and activation
  follow full registration. AI waits for the crossing hold to end. The final join registers
  actors and prepares spell books and cadence in order before treasure,
  final validation and publication.
* Resume checks the original ticket, frame, residency, holds, source,
  content, player, providers, policy, mechanisms and landing. Escape,
  invalidation and failure roll back the provisional owners. Stale
  continuations cannot touch another crossing. Success, refusal or
  retirement releases the cursor and temporary grants. After partial
  assignment the [existing reservation](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
  still prevents saving and conflicting draws until resolution, changed
  level or policy, or retirement. Failed identities never rewind.
  No new SAVE data, DATA domains, public mod interfaces or dependencies.

## Behavior and failure evidence

* B2 and the diagnostic `outside` reader of B0 refused registration.
  The reader log identified a Skeleton and `missing_static_support`.
  B3 reproduced it on a real isolated static floor after the physics
  server indexed the candidate. The detached contact sweep could hit
  the actor itself. [MOVE](../../../main_project/scripts/move/actor_placement.gd)
  now excludes precisely that body from the support witness and ray,
  as it already did for clearance. B4 passed. B7 checks the registered
  body, disabled collider, new obstacle and missing floor. Fresh
  clearance, neighboring occupants, support tolerances and live
  movement rules remain in force.
* B8 exercised real Escape handling, lease invalidation and changing
  the actual player pose after 11 completed sources in each case. It verified
  the outside read view, denied save, policy change and nested entry,
  withdrawn requester handle, unchanged live RNG, release of bodies,
  receipts, candidates, map work and spell books, and identical retry
  prefixes. It also exercised cancellation before any selection, first
  random refusal, complete refusal, preference supersession and exact
  alternate retry. Each successful return checked distinct frames,
  six-source bound, cover, gates, unchanged calendar and branch cleanup.
* Catalog-verified generation 6 in B0 and B9 matched byte for byte in
  18 of 19 base files. Only the eight separately randomized treasure
  appearance IDs differed in WORLD. The complete expected returned state
  matched, including actor IDs, type, levels, gear, books and cadence.
  ITEM had 372 possessions and 37 containers, SHA-256
  `0505e720dcb1b6f16fa0bdd664bf6a8875166cad90c6947b260c8deb164cbf88`.
  The final `returned` reader of B0 passed 305 checks in a new process.
  It restored the old generation without replay, fought the Spellsword,
  recovered its weapon and retained it through another reset. The B9
  `outside` reader resumed the dormant visit and returned successfully.
  With no existing textures, qualification of all 1,140 images took
  994.183 ms of a 996.852 ms worst frame. This separate cold cost remains.
* B10 passed 368 checks. Reviewed `returned.png`,
  `marker-dungeon-spellsword.png` and `marker-dungeon-vampire.png`
  at 1152 × 648. The room and sprites rendered with intact transparency.
  The marker camera and light are fixture-only. No UI or art edits.
* With 42 sources, the B12 level-one installed and loose loot case
  finished in 11 batches with 250 possessions. B9 level 16 used 20
  with 372. B11 added a sixteenth eligible type and finished in 22
  with 383, checking the Nightblade's placement, grants and bow.
  Both mod cases refused after assignment then retried. The different
  inputs limit this comparison to how work grows.
  B13 retained the blocked required Spellsword and optional Archer
  absence at L16. L17 released that attempt and admitted 41 residents,
  including a flying Wraith, with one optional Warrior absence and no
  reroll to fit.

## Focused run ledger

Use `main_project/tools/verify_ph_crossing.ps1`, the listed `-Focus`
and `-Mode headless` except B10 (`rendered`). Use `-ReadRun` on the
writer root for each cold reader. Append the suffix to
`main_project/tests/.checks/ph-crossing-headless-` or
`main_project/tests/.checks/ph-crossing-rendered-`. The B0 directory
also holds the failed diagnostic `outside` reader (58 attempted) and
the passing final `returned` reader (305). Readers have separate
fixture, source identity, result, process and log files. The final
build passed 2,835 checks across B7–B13 and the B0 `returned` reader.

| ID | Scope | Focus | Checks | Result | Directory suffix |
| --- | --- | --- | ---: | --- | --- |
| B0 | Stock writer | `high-classic` | 359 | Baseline | `0b88928e36044932b0cd23bf5702882a` |
| B1 | Original owner fixture | `high-inputs` | 62 | Baseline | `29e9eb3e52154f85ab71f7317a0d6c14` |
| B2 | First deferred registration | `high-classic` | 146 attempted | Failed support | `1d3c7d9a4fff492e9b567099d1598c63` |
| B3 | After a real physics step | `high-inputs` | 19 attempted | Reproduced failure | `9be9dfaf9c314083ab1f12517ea375a5` |
| B4 | Self-exclusion correction | `high-inputs` | 66 | Pass | `f87aad74630944aa94617e3301384b11` |
| B5 | First complete return | `high-classic` | 362 | Pass | `2617542034fd40399fd2ac590b8c6994` |
| B6 | Initial interruption cases | `high-retry` | 558 | Pass | `fb8a659984c04666be8dabe8e73bbedb` |
| B7 | Final owner and physics fixture | `high-inputs` | 67 | Pass | `5fc035874ab0417f866dc00280b4502c` |
| B8 | Interruption and alternate retry | `high-retry` | 564 | Pass | `69d7ca8e65074430af08f8e60be4e6bb` |
| B9 | Final stock and cold exterior | `high-classic`, `outside` | 362 + 254 | Pass | `cd830b10dd1644a081d523edc12662fd` |
| B10 | Rendered stock | `high-classic` | 368 | Pass | `1288167bebba444181eacb68c488e780` |
| B11 | Installed candidate | `high-installed` | 345 | Pass | `9513b056c92d49faa3680b8fef051f2d` |
| B12 | Special loot and loose edits | `special-mod` | 416 | Pass | `702daa82d2f34497a2a891667e75ebba` |
| B13 | Placement exhaustion | `high-blocked` | 154 | Pass | `98ea5c02b9ff4e638cb460e8f3a50499` |

SHA-256 of `source-identity.json` for B0 is
`ea3d8c20751ffdd3b15c42ef099e4e06e114412eec07914d215c27ec89ee19ed`.
For B8, B9, B10, B11 and B13 it is
`b8d207fbfbe2d59612f9594a84642cba1c0462c657d07fe218546f8f0da4703c`.
B7 adds three test dependencies. B12 and the final readers add the
enchanted inventory fixture. All shared final inputs agree. All 176
content inputs and the engine agree with B0.

Checked only these 14 inactive roots for containment, reparse points,
child exits and exclusive access. Archived and verified 113 entries in
14 `retained-inputs.zip` files. Removed 138 disposable files in 28
directories and rechecked 169 retained files totaling 7,093,681 logical
bytes. For reader reuse, restore the archived `user/` tree under a
disposable copy of the matching writer root with its `crossing.json`
and reports inside `main_project/tests/.checks/`. Keep the original
evidence intact.

No parent readiness change. PH-25, comprehensive feature or project
qualification, broad regression, performance and platform sweeps, and
Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**.
