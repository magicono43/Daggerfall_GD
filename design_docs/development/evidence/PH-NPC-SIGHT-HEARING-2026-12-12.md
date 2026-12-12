# PH NPC sight and hearing at 60 Hz · 2026-12-12

[Assignment](../handoffs/PH-POLISH-NPC-SIGHT-HEARING-PROMPT.md) on
`63e331fad6853ab9f2b5a07255b17fb89d95904e` with its task note and prompt
already present. [LOC query lifetime](../NPC_SENSING_CONTRACT.md#combined-visual-and-acoustic-paths-2026-12-12).
Only LOC production code changed. No scheduling, gameplay policy, SAVE,
movement, mod API, tuning, native or data changes.

## Measured effect

Two independent natural 20-second courses with Godot 4.7.2 stable ed1daf0bf
(console SHA-256 c8f0a6bc45a19b33), D3D12 Forward+ Intel UHD 630, 1152 × 648,
VSync 1, max FPS 0, 60 Hz. Flat ground, all AI, 45 bodies and sprites,
five pursuing rats every tick. Same scripted running and look input,
DATA opening, zero seed and cosmetic seed 241216. Classic manifest
cc94fd2116ccd2c6, effective sources d56d9665c2ba8088 and original block
a60f8307660bc6d0 matched across all four measured courses.

Times are ms, mean / median / nearest-rank p95. Over counts ticks >16.67 ms.
Physics stops before the fixture observer (mean 95 → 94 µs). Quiet ticks
had zero band checks, due ticks had 44. Natural runs had 12,141 → 12,103
opportunity probes.

| Run | Ticks / over | Sensing | Movement | Physics |
| --- | ---: | --- | --- | --- |
| Before | 1201 / 81 | 3.397 / 3.011 / 4.765 | 3.309 / 3.191 / 4.477 | 13.318 / 12.522 / 17.290 |
| After | 1200 / 72 | 3.033 / 2.631 / 4.323 | 3.336 / 3.195 / 4.769 | 12.994 / 12.153 / 16.888 |
| Before quiet | 880 / 21 | 2.972 / 2.925 / 3.368 | 3.301 / 3.198 / 4.335 | 12.480 / 12.128 / 15.398 |
| After quiet | 880 / 21 | 2.607 / 2.562 / 3.006 | 3.318 / 3.195 / 4.662 | 12.171 / 11.748 / 15.771 |
| Before due | 321 / 60 | 4.562 / 4.480 / 5.034 | 3.330 / 3.184 / 5.014 | 15.616 / 15.104 / 19.416 |
| After due | 320 / 51 | 4.204 / 4.149 / 4.586 | 3.386 / 3.199 / 5.097 | 15.257 / 14.758 / 18.978 |

Frame intervals use the recorded draw-to-draw physics step counts from the
first collected tick. Any due tick makes a frame due. The last 1 / 2 ticks
fell beyond the last complete frame. FPS uses actual mean draw interval.
Adjusted times subtract recorded observer µs only. Unmeasured fixture and
render scheduling overhead cannot be separated from wall time.

| Run | Frames / FPS | Frame | Adjusted frame |
| --- | ---: | --- | --- |
| Before | 725 / 36.25 | 27.587 / 29.995 / 37.284 | 27.430 / 29.811 / 37.053 |
| After | 804 / 40.26 | 24.838 / 21.975 / 36.247 | 24.698 / 21.874 / 36.036 |
| Before quiet | 405 / 39.75 | 25.160 / 28.765 / 33.421 | 25.011 / 28.595 / 33.223 |
| After quiet | 485 / 44.64 | 22.403 / 17.952 / 32.817 | 22.274 / 17.842 / 32.682 |
| Before due | 320 / 32.62 | 30.659 / 32.306 / 40.731 | 30.492 / 32.113 / 40.553 |
| After due | 319 / 35.04 | 28.541 / 30.842 / 39.338 | 28.383 / 30.678 / 39.071 |

Mean sensing fell 0.364 ms (10.7%) and physics fell 0.324 ms. Movement rose
0.027 ms with a higher p95. Other means in ms were player motion 2.837 →
2.840, melee 1.064 → 1.069, presentation 0.930 → 0.939, spells 0.400 →
0.396 and script process/frame 3.244 → 3.241. No work moved into these
owners. Physics p95 still exceeded one step. Due ticks accounted for 51
of 72 overruns. Frame pacing affects input sampling, positions and query
mix. Separate instrumented runs saw 42.79 and 43.12 FPS, illustrating why
one natural pair cannot establish a repeatable FPS gain.

## Separate cast attribution

Temporary counters at the actual sensory intersect_ray, combined decision
branches and probe entry ran only for attribution. Reset after warmup,
read at collection end. No counters remain in production. The course
has no separate MAGIC ray activity. The probe count matches the independent
relevance diagnostics. Each row gives its own sample population.

| 1,201 ticks each | Before | LOC reuse |
| --- | ---: | ---: |
| Combined requests | 8,630 | 8,619 |
| Actual visual / acoustic casts | 8,620 / 4,371 | 8,613 / 0 |
| No hearing request / sight suppressed | 90 / 4,169 | 76 / 4,104 |
| Clear / blocked visual followed by acoustic cast | 60 / 4,311 | 0 / 0 |
| Reused clear / solid blocker | 0 / 0 | 37 / 4,402 |
| Skipped visual requiring hearing | 0 | 0 |
| Door / inconclusive hit fallback | no classification | 0 / 0 |
| Relevance probes | 12,101 | 12,104 |
| Actual probe visual / acoustic casts | 4,155 / 0 | 4,152 / 0 |

No residual acoustic cast could be removed by a prior-contact/noise filter
or probe sharing here. Retained conservative requests and existing callback
order, without another track lookup, probe API or cached door list. Other
layouts and mod ranges can still require a second cast. Independent real
physics tests below exercise those branches.

## Runs and coverage

Run IDs expand under `main_project/tests/.runs/ph-population-<mode>-<id>`.
Use the [handoff commands](../handoffs/PH-POLISH-NPC-SIGHT-HEARING-PROMPT.md#checks-and-measurements)
from the repository root with `main_project/tools/verify_ph_population.ps1`.
Rendered frames-crowd used `-CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360`.

| Rendered course | ID | Checks / natural-frames SHA-256 prefix |
| --- | --- | --- |
| -SetupOnly | eedd20606b7d48c5b136e7ad80eb492a | 75 |
| Before | 4c94285e6895401ab550fd614150c7a7 | 85 / 3516edd121eb2db1 |
| Before counters | 14faed1d36b14354965a9948b1922b3f | 85 / 711d567e89c34c92 |
| LOC counters | 791ffa18b5b145238d3ec584f8effb33 | 85 / f3fae8abdb7fbb26 |
| After | 1090cd45a4374921917a59ebc8354a74 | 85 / 6ada38cb05eb471e |

`-Mode headless -Focus performance-active -ProjectionOnly` passed 303 before
(9126840afb5f4d78b7e77b01299db776) and after (d0225e7412f44ba89767a3b056b24c2a).
The active walk reached enemy-2 at 1.06020486 inside range 25 with clear
in-cone sight both times. Raw geometry requests hearing and reports true.
Observation suppresses it on sight and reports false. The original full
writer 086272573f2544388551681a4cc12e79 compares these different requests
for equality. Its original assertions and three failures remain, including
two unrelated opening-count expectations. No reader used that failed writer.
The separate full-reader motion profile-cache mismatch remains unresolved.

| Headless -Focus with -SchedulingOnly | Run ID | Result |
| --- | --- | --- |
| performance-active | 8a13509dd3e843c8847a6a4dadcf926d | 335 passed, exact 819647c0ebb8d9d0 |
| relevance-mod | ad7e20f56c1a4548b0ce3b334242e7d0 | 336 passed, exact 17ae849fdf06eda3 |
| relevance-reader | 58f6373f84704e12ba1b3d74782409ad | 59 passed |

Both 32-tick traces matched the handoff's retained SHA-256 baselines byte
for byte, including ordered selections, wake delivery, memory, movement,
poses, combat, spells, vitals and RNG. The installed interval and loose
always-mode override reached DATA. The retained traces differ from the
pre-edit source manifest only in the crowd setup sprite assertion. Same
engine and classic manifest. The successful 332-check mixed writer
5e390d3796744e57bf9fce9ebfb0a832 predates movement preparation. It uses
the same durable format and content. The current separate process checked
exact sensing and cooldown, movement and heading, pause, first eligible
tick, wake, sleeper deadlines, retry, no replay and retirement.

Headless `-Focus doors` initially matched both real combined projections
against independent channels in acb4cf4140c74d2295b24e44a0d4225e.
One of 305 checks failed. The test lock on 00003/00026 covered neither
eligible pair. Seed 0x14 yielded enemy-34 at 00004/00007 and enemy-40 at
00005/00052. A read-only three-record check verified the pinned blocks
and original model 55000, raw lock 0. Moved the fixture's guarded lock
to 00005/00052 (block-0920, 467608670d4188fd), leaving the first route
unlocked. e3d2cff8dee246998de343338bece996 passed 316 with both channel
comparisons, actual opening, bash and retry. This fixture change affects
only the doors stage. Other courses never install that override.

Short runs used isolated APPDATA/LOCALAPPDATA and logs below
`main_project/tests/.runs/ph-senses-01a26a71/`. Use Godot
`--path main_project -s res://tests/npc_<name>_cases.gd` with
`--headless` for headless only. Subdirectories use stage-mode-name.

| Stage | Modes | Passed checks |
| --- | --- | --- |
| before | headless and rendered | sensory_geometry 7, prepared_query 53 apiece |
| loc | headless | prepared_query 114, vertical_occlusion 22 |
| final | headless and rendered | prepared_query 115, vertical_occlusion 25, sensory_geometry 7 apiece |
| final | headless | pair_sensing 40, sensing_preparation 17, relevance 133 |

Real physics covers open space, walls, actors, participant exclusions,
one and two doors, wall behind a door, motion, removal, replacement,
ticket mismatch, stale weak binding, missing hit RID, omitted rays and
invalid requests. Separate single-channel casts remain the reference.
The vertical fixture compares point and combined reads and uses controlled
pair facts for prior contact, noise opt-in, invisibility, counters and
Stealth at strict boundaries. Existing custom dispatch and fresh-read tests
remain intact. Headless reported the known certificate-store warning.

## Files and retention

Changed files under `main_project/` with SHA-256 prefixes are
`scripts/loc/dungeon_assembly.gd` 61884fb5e447420e,
`tests/npc_prepared_query_cases.gd` 77b023803069fa72,
`tests/npc_vertical_occlusion_cases.gd` 8fe3b530a01980cc,
`tests/ph_population_door_cases.gd` 26cfb90b455f84af,
`tests/ph_population_performance_cases.gd` 2e1a6a048509b474 and
`tools/verify_ph_population.ps1` d205f3ba440b7e01.
Stock sensing JSON 1373a0ffb3636f50. Documentation updates include this
ledger, the sensing contract, [IMP-020](../tasks/IMP-020.md) and
[PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

Each successful launcher root used direct compaction. The failed door
root retains its reports and seven hash-verified inputs in
`failed-door-inputs.zip`. The short root retains logs, drivers, the
door-source check, timing analysis and temporary attribution patches.
No copied builds, global inventory or historical cleanup.

## Player review and remaining gates

Enter Privateer's Hold, attract a rat and break sight at a corner.
Compare pursuit near a closed ordinary door with pursuit behind solid
cover. Reappear, pause and resume, then save when settled and load from
title. Check for extra movement, attacks or a duplicated spawn.

Human review remains open. Prior IMP-020 acceptance stands. Full entry,
broader native owners, PH, IMP-024/M2 joint checks and milestone acceptance
remain open. Comprehensive verification, broad sweeps and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
