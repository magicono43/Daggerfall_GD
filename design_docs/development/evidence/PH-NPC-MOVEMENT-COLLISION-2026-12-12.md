# Privateer's Hold movement and collision at 60 Hz · 2026-12-12

[Assignment](../handoffs/PH-POLISH-NPC-MOVEMENT-COLLISION-PERFORMANCE-PROMPT.md)
on `d635cf9b8bebbe83eae23cb1899ed0db28682b44`, with the existing task
note and handoff preserved. [IMP-020](../tasks/IMP-020.md) follow-up for
review. The [movement contract](../NPC_MOVEMENT_CONTRACT.md#ph-ground-detours-and-collision--2026-12-12)
defines the ownership and lifetime of the search.

## Natural frames

Keep the change. Mean movement fell 8.2%, p99 fell 34.1% and callbacks
over 1/60 s fell from 44 to 12. Ordinary approaches cost 6.8% less per
actor. Both final runs improved on both controls for movement mean and
p99, frame p99 and FPS. The worst callback rose slightly. This course
does not establish sustained 60 FPS.

Two fresh controls (A), then two final runs (B). Each warmed for 3 s
and measured 20 s with draw-driven steering, production pacing, AI
details and no profiler or extra counters. Same D3D12 Forward+ Intel UHD
630, 1152 × 648, VSync 1, max FPS 0, 60 Hz, zero gameplay seed,
cosmetic seed 241216 and DATA opening clock. The launcher fixtures
match apart from storage. Exactly three runtime scripts changed in
the population manifests. Points 1–9 stayed active, including automap,
staggering, full AI, HUD and sprites. All ticks had 45 residents and
the same five pursuing rats (14, 15, 43, 44, 45) in the flat room.

Times in ms are mean / median / nearest-rank p95 / p99 / worst.
FPS divides draw intervals by their total wall time. Pools concatenate
samples. Multi counts draws with two physics steps. The last column
counts movement over 5 ms / callbacks over 1/60 s / both.

| Run | Ticks / draws | Metres | FPS | Multi | Over |
| --- | ---: | ---: | ---: | ---: | ---: |
| A1 | 1200 / 1024 | 70.886 | 51.26 | 175 | 41 / 15 / 5 |
| A2 | 1201 / 1009 | 70.945 | 50.47 | 191 | 41 / 29 / 16 |
| B1 | 1200 / 1070 | 70.886 | 53.54 | 130 | 7 / 8 / 1 |
| B2 | 1200 / 1125 | 70.886 | 56.27 | 74 | 0 / 4 / 0 |
| A | 2401 / 2033 | 141.83 | 50.86 | 366 | 82 / 44 / 21 |
| B | 2400 / 2195 | 141.77 | 54.91 | 204 | 7 / 12 / 1 |

| Run | Movement | Callback | Frame |
| --- | --- | --- | --- |
| A1 | 3.315 / 3.197 / 4.660 / 6.187 / 11.639 | 12.782 / 12.498 / 15.085 / 16.898 / 20.606 | 19.510 / 17.328 / 30.380 / 32.874 / 37.168 |
| A2 | 3.317 / 3.198 / 4.651 / 6.623 / 9.458 | 12.816 / 12.477 / 15.425 / 17.811 / 20.811 | 19.814 / 17.437 / 30.971 / 33.631 / 40.353 |
| B1 | 3.063 / 3.022 / 3.730 / 4.529 / 6.342 | 12.617 / 12.381 / 14.595 / 16.286 / 20.305 | 18.678 / 17.151 / 29.417 / 31.582 / 35.623 |
| B2 | 3.024 / 3.013 / 3.455 / 4.060 / 4.998 | 12.477 / 12.310 / 14.231 / 15.482 / 21.307 | 17.771 / 16.858 / 28.172 / 30.154 / 33.352 |
| A | 3.316 / 3.197 / 4.660 / 6.472 / 11.639 | 12.799 / 12.490 / 15.295 / 17.535 / 20.811 | 19.661 / 17.382 / 30.776 / 33.142 / 40.353 |
| B | 3.043 / 3.017 / 3.631 / 4.266 / 6.342 | 12.547 / 12.336 / 14.420 / 15.910 / 21.307 | 18.213 / 16.963 / 29.017 / 30.922 / 35.623 |

Join each actor timing to the tactic in the same tick. Compare labels
within each run, excluding each first tick from transitions. One B
detour had no predecessor. The two indented groups overlap the total.

| Result or tactic | Updates A → B | µs/update A → B | ms/all ticks A → B |
| --- | ---: | ---: | ---: |
| Approach | 7611 → 7900 | 562 → 524 | 1.782 → 1.725 |
| Detour | 2694 → 2378 | 625 → 536 | 0.702 → 0.531 |
| ↳ After another label | 96 → 88 | 2360 → 1070 | 0.094 → 0.039 |
| ↳ After detour | 2598 → 2289 | 561 → 515 | 0.607 → 0.491 |
| Blocked wait | 35 → 44 | 2619 → 1365 | 0.038 → 0.025 |
| Wait | 504 → 607 | 203 → 203 | 0.043 → 0.051 |
| Pursuit stopped | 5229 → 5228 | 184 → 182 | 0.401 → 0.395 |
| Face | 870 → 795 | 483 → 454 | 0.175 → 0.151 |
| Strafe | 206 → 188 | 581 → 521 | 0.050 → 0.041 |
| Area search | 85 → 88 | 216 → 219 | 0.008 → 0.008 |

Detours over 2 ms dropped from 75 to one (65 → 1 after another label,
10 → 0 when continuing). Seven/eight actors ran on 1974/427 ticks
before and 1972/428 after. Steering responds to draw timing, so actual
paths and work mix differ. Applying B means to A's result counts saves
0.261 ms/tick versus 0.273 observed. This estimate cannot control for
differences within a tactic. The fixed course isolates gameplay.

Timing outside actor updates within movement averaged 118 → 117 µs.
The post-callback observer timer was 102 → 103 µs and excludes the
subsequent AI detail copy. Script process was 2.462 → 2.451 ms/draw.
Mean player motion went 2.700 → 2.734, map 0.461 → 0.467,
sensing 3.115 → 3.103, presentation 0.941 → 0.933 and calendar
0.134 → 0.133 ms. Enemy combat 1.057, spells 0.389, player combat
0.186, arrows 0.020 and MAGIC 0.011 stayed equal to this precision.
B's worst callback included 9.731 ms in enemy combat and 3.216 ms
in movement. No phase was rescheduled. The small sample and draw
variance limit the FPS estimate.

## Fixed course

The headless course supplies one steering input per fixed interval. The
baseline and final runs each passed 65 checks and travelled 41.421 m.
The 720 pose, track, motion, combat and RNG digests match exactly
(`7bd2221932963c62`), as do the detailed states (`57a0ab379e94741a`)
and settled pools, activity, practice and RNG (`5fe6109c225e2916`).
Separately, all 720 `observations.kiting.samples[].results` dictionaries
match, including 5,253 actor results, paths, tactics and rejections.
With MOVE counters enabled, movement fell from 3.106 to 2.888 ms/tick.
Ticks over 5 ms fell from 28 to 1. Actor updates with physical tests
remained 3,147. Total segments fell from 3,407 to 3,377.

### Branch evidence

Two additional fixed runs used temporary call counters and inclusive
microsecond timers. Both passed the same gameplay, activity and result
comparisons. Times below measure the entire actor update with instrumentation.
The after column precedes the final cell, bounds, commitment and helper
edits. Those edits affect timings, so use the final runs for adoption.
They preserve the observed branch order and segment counts, independently
confirmed by the final counters. Wrappers add overhead, particularly to
frequent inner calls. Nested costs do not sum.

| Actual branch | Updates | Long proposals | MOVE admissions before → after | Actor ms before → after |
| --- | ---: | ---: | ---: | ---: |
| Direct approach | 1,862 | 0 | 1,862 → 1,862 | 0.637 → 0.621 |
| Follow existing route successfully | 848 | 0 | 848 → 848 | 0.629 → 0.614 |
| Choose route and move | 30 | 101 | 191 → 90 | 3.159 → 1.498 |
| Choose route but reject short step | 9 | 34 | 52 → 27 | 2.944 → 1.844 |
| Exhaust search | 7 | 56 | 63 → 14 | 4.259 → 1.672 |

All 46 searches began with an occupied direct attempt. Seven successes
and seven short-step rejections followed a blocked retained route. Of
878 successful detour updates, seven with a preceding detour searched
again, while eight after another label simply followed a retained route.
All 30 successful searches exceeded 2 ms in the instrumented control.
Two additional blocked strafes made no search. There were 256 waits.
Twenty physical attempts immediately followed a wait, including eight
approaches, eight retained steps, two blocked short steps and two strafe
attempts. The small exact-deadline case verifies when the first retry runs.

Successful searches used 1–8 proposals, with respective frequencies
6, 9, 2, 4, 3, 3, 2, 1. Across all outcomes the same 191 proposals
produced 39 viable waypoints. Formerly 124 were rejected for occupancy
and 28 for deflection. A blocked native sweep that cannot step now proves
a clear-only route unusable before resolving its slide. This rejected 150
for deflection and two for occupancy. Previously many deflected routes
also hit actors. This internal short circuit changes no reported actor
reason. Each of the 39 short steps still ran. Only the 30 identical
re-solves after successful short checks disappeared.

For the 30 successes, LOC views fell from 718 to 156, player reads
from 191 to 90, native sweeps from 774 to 516, centre-floor checks from
382 to 181, step attempts from 126 to 105, slide iterations from 118
to 27 and floor follows from 223 to 118. There were 30 commits each
time. The old 90 route and contact media queries averaged a combined
324 µs per success. The new search checks both bounds and uses the
qualified dry plan. Clearance, door-capable actors, other media, callback
paths, later fragments and flight retain independent handling.

An instrumented control approach spent about 48 µs on the initial
runtime read, 18 qualifying owners, 27 reading MOVE pose, 111 in stock
planning including 71 in M2, 46 on admission, 13 reading the player,
151 in the motor, 38 committing and 6 releasing. The 151 includes 13
checking contact volume, 44 on centre floors, 40 on sweeps and 62 on
floor following, with overlap between those categories. Occupancy and
related work after subtracting motor and player took about 44 µs.
All 1,862 approaches retained 3,988 native sweeps, 3,724 centre rays,
66 slide iterations, 66 step attempts and 1,928 floor follows. Ordinary
walkable rays avoid irrelevant connector lookups. Short paths allocate
no intermediate ray when they have no intermediate samples.

A separate 45-body controlled comparison paired the old and new placement
code with the same revised motor and player. Two clear starts and an
occupied start gave equal results. In before/after/after/before order,
1,000 probes per batch averaged 103.2 → 98.8, 100.5 → 94.8 and
99.3 → 97.2 µs. Unchanged cell indexing averaged 3.58 → 2.58 µs at
the first start (5,000 calls per batch). Current poses still determine
occupancy. See `compare3.log` in the study root.

## Verification and reproduction

Use the [handoff commands](../handoffs/PH-POLISH-NPC-MOVEMENT-COLLISION-PERFORMANCE-PROMPT.md#prove-the-result)
from the repository root. IDs below append to `main_project/tests/.runs/ph-population-`
and the indicated mode. All used Godot 4.7.2 stable `ed1daf0bf`,
console SHA-256 prefix `c8f0a6bc45a19b33`. Each population launcher
checked its input manifest before exit and compacted its isolated storage.
Classic manifest `cc94fd2116ccd2c6`, crowd effective sources
`d56d9665c2ba8088`, movement JSON `9e342cb7a691780a`, relevance JSON
`0d8262fa2c221252`. No reference material or source data changed.

| Course | Mode | Run ID | Checks and SHA-256 prefix where relevant |
| --- | --- | --- | --- |
| Setup only | rendered | `e80477ee0f9f48afbb6287f6a606f510` | 75, 45 bodies and sprites |
| A1 | rendered | `6aa710a3543a407ca35c5e882074ab56` | 85, `ea02b5e1710d9b75` |
| A2 | rendered | `b808a5a379af4bb1bb04270cc01d8b64` | 85, `9813854e70296087` |
| B1 | rendered | `65ab788e30ba43f599a21db725fa4015` | 85, `49b7d86d4337ed01` |
| B2 | rendered | `fca08088740343f4840978fdbc374362` | 85, `1b665de7b57b5c54` |
| Fixed before / final | headless | `88cf94a0f22947978f7b6567f69270e6` / `ae3c2217f3ea4d3ca2e34956fc2b7599` | 65 each, exact |
| Temporary counters before / after | headless | `0762c1b954c34ba991816d75d45356a0` / `4f1b66a42a5b48408f867f0e02bcf354` | 65 each, exact |
| Stock staggered | headless | `6b14664f62be4cc080713935fa6e2f67` | 335, exact `2ebeddc40b281b99` |
| Independent mod cadence | headless | `0937e06d10c94de4b507b6a8db6d4997` | 336, exact `3d48dd66050e2517` |
| Cold mixed reader | rendered | `745d37260f05488d9f6dc77ccc563313` | 258 |
| `-Focus orc-doors -TimeoutSeconds 360` | rendered | `96fea0a7aed34711a60ccafc90abc4b8` | 333 |

Before editing, verified the three retained point 7 inputs named in
the handoff. Each matched 701 of 706 entries and the engine. The five
differences were the point 9 map scanner and index, the rate-walk launcher
and dispatch additions and a standalone relevance test. None changes
these movement traces, saved content or generation format. The two
trace hashes matched, and the reader verified archive `c68ed28d27a5b84a`
and every member. Reused only as input. The independent reader checked
current movement, clocks, pose, heading, bindings, pause, first eligible
step (sequence 192 → 193), exact retry, 16 continuation windows and
retirement. The real door
course gave the original actors a historical clue. They opened and
crossed the doorways with valid capsules. Reviewed the two open-door
captures in placements 5 and 2 and the B2 room capture with HUD.

Study and short roots are under `main_project/tests/.runs/ph10-cc8d8263cd6044f8a1c1c70961caa6b1/`.
See `short-roots.json` for exact child directories and results.
`short.ps1` ran the console with isolated APPDATA, LOCALAPPDATA and log,
`--path main_project --quit-after 120 -s res://tests/npc_<case>_cases.gd`,
adding `--headless` for that mode only. The pre-edit pipeline passed
30. The following independent runs passed in **each** mode.

| Case | Checks | Case | Checks |
| --- | ---: | --- | ---: |
| movement_pipeline | 61 | direct_motion | 34 |
| motion_admission | 21 | occupancy_index | 17 |
| native_kernel | 15 | contact_precision | 9 |
| stair_settlement | 31 | kinematic | 19 |
| fragment_context | 33 | flight | 21 |

The extended pipeline uses real native capsules with controlled owners.
A second mover closes a clear lane in the same packet. Six proposals
fail, the seventh succeeds, and movement takes nine physical segments
including the direct attempt and short step. Also checks following,
exhaustion, first due retry, detached and invalidating route callbacks,
interrupted contact, wall slide versus route rejection, stair priority,
player occupancy, media extents, stale start and stale ticket.

Two temporary timing wrappers failed to parse during development and
were corrected before use. An initial 1 ns retry fixture produced a
stationary step. The corrected input ends on the same deadline with
a full 60 Hz interval. The first two isolated occupancy comparisons
had startup overlaps and were excluded. The final fixture registers
bodies before the physics frames and checks the intended branches.
The sandbox headless certificate-store warning is allowed by the launcher.
No comparator or physical assertion was weakened.

Runtime files under `main_project/scripts/` are `npc/movement.gd`
(`034a7c623114cc5c`), `move/actor_placement.gd` (`e7c2f7c09adaa5db`)
and `move/npc_kinematic_motor.gd` (`fd462f3fbedb77d7`). Maintained test
`main_project/tests/npc_movement_pipeline_cases.gd` (`2371351d9e3230e2`).
Documentation changes are this ledger, the movement contract, IMP-020
and [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

The study root retains `frames.py`, `counts.py`, `fixed.py`, local driver
inputs, short logs and `retention.json`. No temporary timing hooks remain
in the game. All owned children exited. Removed 33 empty storage trees
after checking paths, activity and contents. The 13 population roots
and study retain about 238.5 MB of logical data, including detailed
comparisons, logs, captures and verified disposable input archives.
No copied builds, exports, runtime caches or older-root cleanup.

## Player check and limits

Enter Privateer's Hold through Explore. Circle the rats in the open
room, then double back through a narrow doorway. Block the lane briefly,
pause, resume and make room. Check turns, spacing, waiting and renewed
pursuit. Let a door-capable pursuer reach a closed unlocked door. Save
at a settled full-height boundary, return to title and load. Look for
an extra step or turn before movement resumes.

Automated input only. Human review, PH acceptance, full entry, native
owner, IMP-024 and M2 joint checks remain open. Prior IMP-020 acceptance
stands. The separate full writer's opening and acoustic assertions and
the full reader's motion profile-cache comparison remain unresolved.
Comprehensive verification, broad sweeps and Windows debug and release
exports remain **deferred, awaiting explicit user instruction and authorization**.
