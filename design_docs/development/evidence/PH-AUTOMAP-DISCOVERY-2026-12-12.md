# PH point 9 · Dungeon automap discovery at 60 Hz · 2026-12-12

**Keep the new scan and 60 Hz.** In two five-rat chases, average map
work fell 20% and the 99th percentile fell 79%. The highest map cost was
1.30 ms across 2,400 updates. Total physics overruns fell from 84 to 38.
Average FPS improved modestly and frame p99 remained around 35 ms.
NPC movement exceeded 5 ms in 27 of the remaining 38 overruns, making
it the next place to investigate. This is an association in one course.

The user requested investigation and optimization up to a redesign of
dungeon map processing. Started at 12:33:25 p.m. EST on clean
`5d6b12362b1e4c6c121f121a6c0b4f35f4caa2b4`. The initial 20–35 minute
estimate was extended for final evidence checks. This is targeted work on
[IMP-026](../tasks/IMP-026.md) within the [PH delivery](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).
The [LOC contract](../../../main_project/scripts/loc/AUTOMAP.md) records
timing, lifetime, mod and SAVE boundaries. [LOC-018](../../design/systems/LOC/LOC-018.md)
requires closed-map discovery and leaves scan scheduling open.

## What runs while closed

Static trace of the pinned read-only DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`
(MIT, Daggerfall Workshop, automap by Michael Rauter and contributors).
No source or assets imported. No DFU timing or original executable claim.

- `Automap.cs` lines 172, 978–1015 and 1280–1290 start a coroutine with
  a 5 Hz scaled wait and check for discoveries while the UI is closed.
  Initial setup can also trigger a scan. `CheckForNewlyDiscoveredMeshes`
  and `ScanWithRaycastInDirectionAndUpdateMeshesAndMaterials` temporarily
  enable map geometry, cast down and forward, sample floors in metre steps
  toward the hit, and use offset protection and true-level occlusion.
- `DaggerfallAutomapWindow.cs` OnPush/OnPop and `Automap.cs`
  UpdateAutomapStateOnWindowPush/Pop manage the camera and presentation.
  DFU uses different disclosure granularity and geometry. Source inspection
  alone cannot tell which implementation runs faster.
- Here [Startup](../../../main_project/scripts/startup/startup_shell.gd)
  calls [LOC](../../../main_project/scripts/loc/automap.gd) after movement.
  The [view](../../../main_project/scripts/ui/automap_view.gd) creates
  its separate viewport at open, returns early while closed and releases
  the viewport on close. Deferring discovery to open would lose places
  seen en route, including views through doors that later closed.

## Changes and tradeoffs

The published 0.25 s interval, 18 m range, 4 m downward range and
0.04 m protection spacing remain editable. The stock scan checks down
and forward first, then four side bearings over the next four eligible
updates (up to 66.7 ms later at 60 Hz). The sixth update selects the
follow-up survey. The scan clock advances during those steps and waits
during unfinished survey work as before. New hits require current
position, facing, geometry and both witnesses. A fast turn, brief glimpse
or pause can change which peripheral surfaces are learned. The survey
may also pick a different last candidate among chains of nearly equal
distances. A held view matched the synchronous reference in both door states.

An already highlighted segment whose source is a current survey hint
cannot add knowledge. Skip its repeat witnesses. Keep the full checks for
a remembered segment missing this visit's highlight. Source hints clear on
view or mechanism invalidation. The pending directions never replay a hit.
Interrupted scheduling releases the fan and survey. Only current knowledge
is durable. No gameplay pose, physics, RNG, DATA, input, UI or format change.

The [index](../../../main_project/scripts/loc/automap_index.gd) compiles
immutable collision and subdivision bounds into local two-metre cells
shared by prototype. The exact segment and lexical seam tests remain.
Custom collision trees stay live. Native distance ordering with explicit
near-tie resolution replaces per-comparison dictionary lookups. Unknown
occluders and mismatched targets cannot authorize a discovery.

In the headless PH smoke before the grid, lookup preparation took 23.65 ms
of a 2,474 ms index build. Final headless cave took 64.58 ms of 2,516 ms
and rendered cave 65.05 ms of 2,708 ms. The extra preparation and cell
storage are the main costs. These are single builds, not a startup timing
study. PH had 365 sources and 43,675 segments. No new dependencies.

## Measurements

Reused the [point 8](PH-PHYSICS-RATE-2026-12-12.md) 60 Hz A1 and A2 raw
captures after checking both SHA prefixes and source identities. The
tracked input differences against A1 were the two LOC scripts and point
8's walk/diagnostic harness changes in `ph_population_cases.gd`,
`verify_ph_population.ps1` and `npc_relevance_cases.gd`. The crowd driver
and other runtime inputs match. Both new runs used the unchanged default.
Earlier samples are historical controls. No 50 Hz retest.

Windows Godot 4.7.2 stable ed1daf0bf, console SHA prefix
`c8f0a6bc45a19b33`, Intel UHD 630 D3D12 Forward+, 1152 × 648,
VSync 1, no FPS cap. Same guarded classic source and full adapters, DATA
opening, fixed zero gameplay seed, flat course, 45 residents, five pursuing
rats every tick and about 70.886 m traveled in each final run. Independent
processes sequentially, three seconds warmup then 20 s collection,
no profiler or competing benchmark. Inputs steer per draw. Paths can vary.
Each crowd command passed 85 assertions. Captures show the room, HUD and
pursuit. All root names below are relative to `main_project/tests/.runs/`.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Each pair pools 2,400 updates. Times in ms, percentiles by nearest rank.
FPS divides complete intervals by summed wall seconds. Overruns compare
integer microseconds × 60 with one million. All outliers retained.

| Measure | Point 8 pooled | Final 1 | Final 2 | Final pooled |
| --- | ---: | ---: | ---: | ---: |
| Map mean | 0.575 | 0.459 | 0.459 | 0.459 |
| Map median | 0.079 | 0.606 | 0.600 | 0.604 |
| Map p95 | 1.323 | 0.936 | 0.926 | 0.933 |
| Map p99 | 4.943 | 1.053 | 1.045 | 1.053 |
| Map maximum | 6.752 | 1.301 | 1.237 | 1.301 |
| Map over 2 ms | 101 | 0 | 0 | 0 |
| Physics mean | 12.762 | 12.685 | 12.715 | 12.700 |
| Physics p95 | 16.132 | 15.035 | 14.855 | 14.956 |
| Physics p99 | 18.223 | 18.223 | 17.064 | 17.387 |
| Physics over 1/60 s | 84 | 21 | 17 | 38 |
| Draw intervals | 2,069 | 1,056 | 1,050 | 2,106 |
| FPS | 51.77 | 52.85 | 52.51 | 52.68 |
| Frame p95 | 30.368 | 30.270 | 30.389 | 30.286 |
| Frame p99 | 34.709 | 41.298 | 32.549 | 34.826 |
| Frames over 20 ms | 437 | 159 | 174 | 333 |
| Frames over 1/30 s | 34 | 18 | 6 | 24 |

Spreading the work raised median map cost. Mean savings are about 7 ms
per second. The highest map costs disappeared in this sample. Two repeats
on one PC do not establish a general FPS gain. Physics and frame times
include other work. Reproducing the remaining movement spikes is separate.

| Rendered population ID after `ph-population-rendered-` | natural-frames SHA prefix | Purpose |
| --- | --- | --- |
| `ccbf45ea807642c99da95e7ff6ba6af4` | a414cd84dbc3ae | Temporary scan timers. 58 scans including setup and warmup, 13.84 of 15.71 unique hit IDs already highlighted on average. Matching plus first witnesses averaged 1.66 ms, finalization including survey selection 1.33 ms. |
| `4816851c159a4c5d89374e95b79564a0` | d451c04dc5f712 | Staged trial before grid and skip. Map p99 1.377 ms but mean 0.606 ms prompted more work. |
| `46eea48f6c194fec86e326a6a8f42bd0` | b6c232f3d49d2b | Temporary survey timers. At cursor multiples of 32, 6.53 of eight candidates on average passed exact lookup. |
| `f24d1bb361174690a0f88e71adeeabe7` | 26a28946dcd8d791 | Final 1 |
| `0f58e3e5b28f4934b7b70704b839dca2` | 43d46baedf551a21 | Final 2 |

Temporary timers were removed before natural measurement. Final working
tree SHA prefixes for `automap.gd` and `automap_index.gd` were
`a90ad6e92a168cc4` and `68aaf4948d4484c1`. The cave selector and new
standalone boundary cases do not participate in the crowd path.

## Focused checks

From the repository root, use separate processes with disposable APPDATA,
LOCALAPPDATA and per-run logs. H is headless and R rendered. Use the engine
path from the [point 8 ledger](PH-PHYSICS-RATE-2026-12-12.md#verification-ledger).
For the standalone scripts below, run
`& $godot --headless --path main_project --script res://tests/<script>.gd`
and independently omit `--headless` for rendered. Root names are
`map9-<headless or rendered>-<script>-<ID>`.

| Script and SHA prefix | H ID | R ID | Passed each |
| --- | --- | --- | ---: |
| automap_hit_query_cases b8958760ffedd868 | 51684d0af695446da187beea3aa5b590 | 4d27098589d243189795e13e17aa41d4 | 625 |
| automap_prepared_queries_cases cf597ef99ab1b23c | f48aa5acf00a4936ac937e55f61e264d | dfa4aae9e9964c1cb07e7ac572586b55 | 421 |
| automap_disclosure_cases b447e6c75984787b | 18d1e67022454ce7b14c03e2d577cac9 | 4251ec3c0bde4f74a4afd0c973bc1d0f | 19 |
| automap_owner_cases c10ea3d1da0c99a3 | e498373aaf7247d2b6ece6fdf30b4b03 | 2a3bc669a8064dd5b4761f29f2b5bc06 | 157 |

Independent exact and layered references cover seams, negative cells,
placed copies, custom changes and face hints. The tests exercise the
256 cutoff, stale visits, blocked floors, doors, turn between bearings,
changed mechanisms, pause, capture, rejected queries, modded interval and
retirement. The controlled 896-query grid comparison took 7.99 / 8.16 ms
H/R. An earlier H trial with the previous traversal and triangle bounds
took 26.25 ms. These are lookup observations only.

Earlier H roots in the same naming scheme for `automap_hit_query_cases`
were `82556bb820504c11bcb167ac28a104ff` and `a247a710c8d243509a7dd833c21d81f5`.
For `automap_prepared_queries_cases` they were
`35b78b014bc74ce798ca51ffb53d5b0f`,
`8558ef1720b3441e9262d46c171a8c8f`,
`12fa6c83fc38455383c296a254d5c044`,
`c2fac36691614a12a0f170596d93b1b5`,
`b273f58a491e4eb7a092917c549314e2`,
`5b0e5025b610415da4b4405b29e1eaab`.
The last of those failed a new expectation that repeated highlights would
still cast 113 rays. The optimized result used 95. An independent replay now
checks exactly which witnesses are required and their origins, and checks
that the opened case retains all rays. Original synchronous equivalence
assertions still pass. Only final runs enter the pass table.

```powershell
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage cave -TimeoutSeconds 310
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage cave -TimeoutSeconds 310
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage writer -TimeoutSeconds 310
# Fresh rendered root with hash-checked copies of the writer's user directory and automap-native.json.
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage reader -RunRoot $run -TimeoutSeconds 240
```

The short cave selector shares the full exploration route through the
first actual door. Launcher SHA prefix 8d37f57589f98797, PH cases
238c037cb10f7918, route 80399afb0d1efe30. Roots start with
`ph-automap-<headless or rendered>-`.

| Mode and stage | ID | Result |
| --- | --- | --- |
| H smoke, staged trial before grid | 834ed739127e4ec7932f41e6ea9705f5 | 16 passed |
| H cave | b6339a2dc0da4330a2bd51835a8b2739 | 32 passed, 50 → 415 → 464 segments |
| R cave | 6a5bf60aaf30411d89e0d9575fe4dc18 | 35 passed, 59 → 424 → 473 segments |
| H writer and separate reader | 61616372e5184007b034cebe0c1a04c4 | 32 and 14 passed |
| R separate reader | 7553000f24144391b262a26b0f8d81f6 | 16 passed |

Both walks earned discovery at entry, on foot and after the door opened.
Draw-based waits can sample different numbers of updates. Opening the map
never added knowledge and closing released its viewport. Inspected opening,
closed/open cave and cold reader captures. The corridor extended beyond the
door only after opening. The same saved generation restored discovery,
highlights, recency and notes before further exploration. No native change
or migration. Known certificate store diagnostic in standalone and map
processes. No script errors in passing runs.

All 26 exact task roots were inactive at cleanup. The population launcher
compacted storage. Verified ZIP entries against original hashes for map
inputs, including the save. Removed disposable storage, shader caches,
empty standalone runtime folders and unrelated population previews.
Retained 216 files, 72,991,000 logical bytes including logs, traces,
captures and recoverable inputs. No copied project or export, no historical
root cleanup or global inventory.

## Review and scope

In Explore Privateer's Hold, walk to the first closed cave door with the map
closed. Compare the map before and after opening the door. Look quickly
to either side, pause and reopen to judge how promptly the edges fill.
Physical input and subjective review remain open. Only the focused cave
course ran here. Longer lift, bookshelf and other routes were not rerun.
Real PH-21 departure/reset, authored teleporters, full PH-17, parent, joint
and milestone acceptance remain open. Comprehensive verification and Windows
debug/release exports are **deferred, awaiting explicit user instruction and authorization**.
