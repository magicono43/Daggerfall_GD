# PH sleeping NPC scheduling at 60 Hz · 2026-12-12

**Keep staggering.** Two runs per schedule reduced pooled physics overruns
from 98/2400 to 67/2401 and physics p99 from 19.132 to 18.112 ms. Frame
p99 improved in both repeats, pooled 35.338 → 32.309 ms. I weighted fewer
long stalls above a 0.408 ms increase in median draw time. Pooled FPS
was slightly lower (52.96 → 52.59). This is a smoothing decision.
Short glimpses and sounds can be gained or lost. The fixed PH walk
retained first contacts and all recorded gameplay apart from deadlines.

## Scope and reproducibility

[Assignment](../handoffs/PH-POLISH-NPC-STAGGERING-PERFORMANCE-PROMPT.md) on
`c8748c4` with points 1–6. The only runtime edit is
`main_project/scripts/npc/relevance.gd`. SHA-256 prefixes are
`9fa2bfaf218e43e5` (A, aligned) and `4b6bf1f504468243` (B, staggered).
The [contract](../NPC_RELEVANCE_CONTRACT.md#phase-and-continuation) specifies
the actor key and integer deadline rule. No bundled values or schemas changed.
The stock relevance JSON is `0d8262fa2c221252`. Godot 4.7.2 stable
`ed1daf0bf`, Windows console SHA `c8f0a6bc45a19b33`. The guarded classic
manifest is `cc94fd2116ccd2c6`. Each population root has full source and
fixture identities. Reference and classic inputs stayed read-only.

Commands below use `& ./main_project/tools/verify_ph_population.ps1`.
Root IDs in this ledger append to `main_project/tests/.runs/ph-population-`
plus `rendered-` or `headless-` as indicated. Each process used isolated
storage. The headless sandbox logged its known root certificate store
warning. The launcher checks engine, display, exit, result, source stability
and other stderr errors.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Setup first with `-SetupOnly` passed 75 checks at
`9ca8c223f0e2441995e120b4136b2f6a`, including 45 residents, bodies and
sprites. The timing runs used all AI, full adapters, actual PH geometry
and the authored flat crowd fixture, five pursuing rats, DATA opening,
32 zero seed bytes, cosmetic seed 241216, running and mouse-look driver,
20 s after warmup, D3D12 Forward+ UHD 630, 1152 × 648, 60 Hz, VSync 1,
max FPS 0. No profiler, competing test job, new timing hooks or extra
scheduler call. The existing observer reads selection after physics.
B reports the request dictionary size in the existing latest diagnostics.
A's pose requests follow from 44 bound actors, all 44 due together,
and zero scans or probes between those packets.

## Measurements

All four rendered runs passed 85 checks. Times in ms are mean / median /
nearest-rank p95 / p99 / maximum. Over means strictly longer than 1/60 s.
Frame intervals are draw-to-draw. Counts of draws with two / three physics
steps are separate from elapsed-time thresholds.

| Run | Physics | Over / ticks | Frames | Over / intervals | 2 / 3 steps | FPS |
| --- | --- | ---: | --- | ---: | ---: | ---: |
| A1 | 12.758 / 11.947 / 16.521 / 19.444 / 26.133 | 55 / 1200 | 19.283 / 16.753 / 31.335 / 36.851 / 47.012 | 536 / 1037 | 156 / 3 | 51.86 |
| A2 | 12.629 / 11.879 / 16.168 / 19.084 / 24.343 | 43 / 1200 | 18.500 / 16.602 / 29.117 / 33.292 / 45.338 | 528 / 1081 | 116 / 1 | 54.06 |
| B1 | 12.679 / 12.326 / 15.953 / 18.038 / 24.744 | 30 / 1201 | 18.889 / 17.092 / 29.754 / 31.599 / 37.506 | 670 / 1058 | 142 / 0 | 52.94 |
| B2 | 12.728 / 12.358 / 15.938 / 18.212 / 23.194 | 37 / 1200 | 19.146 / 17.073 / 30.242 / 32.973 / 39.393 | 651 / 1044 | 155 / 0 | 52.23 |

| Run | Rendered root ID | natural-frames.json SHA prefix | Travel m | Sensing / melee mean ms |
| --- | --- | --- | ---: | ---: |
| A1 | `f638a3c6e9b34afdb24e05fc076cd3d5` | `ff87840ae2ba1ff5` | 70.886 | 2.978 / 1.077 |
| A2 | `a73486662d38430b9c79784359034027` | `6b7017806f200a73` | 70.886 | 2.957 / 1.056 |
| B1 | `36c0a1025ab44d75815a0dd1cdaffb72` | `bf19b3183fa47773` | 70.945 | 3.061 / 1.045 |
| B2 | `19ed429821d145aeb13da790f5ff5444` | `5b1cbf23403cbad4` | 70.886 | 3.067 / 1.051 |

All five pursued every sampled tick. Natural runs varied by one sampled
tick and had 21/21/21/22 player activity commits. They establish comparable
workload. Determinism uses the fixed courses below. Reanalysis of point 6's
`f70847104be54628b66b3026c93b03de`, SHA `cd854bf69d630eda`, reproduced
881 quiet and 320 due ticks, mean 11.772 / 14.916 ms and 5 / 35 overruns.
It is excluded from the fresh comparison.

Pooled counts below show work per tick × number of ticks. A1+A2 cover
40 eligible seconds, B1+B2 cover 40.017. Rates use ticks / 60.

| Work | A distribution | B distribution | Totals A / B | Per eligible second A / B |
| --- | --- | --- | ---: | ---: |
| Band checks, also enemy pose requests | 0×1760, 44×640 | 8×320, 9×480, 10×160, 11×160, 12×480, 14×320, 15×161, 16×160, 17×160 | 28160 / 28175 | 704.000 / 704.082 |
| Probes | 0×1760, 37×115, 38×525 | 8×480, 9×640, 10×188, 11×511, 12×450, 13×132 | 24205 / 24217 | 605.125 / 605.173 |
| Pose request scans | 0×1760, 1×640 | 1×2401 | 640 / 2401 | 16 / 60 |
| Scheduled | 7×1965, 8×435 | 7×1969, 8×432 | 17235 / 17239 | 430.875 / 430.796 |

The stock 62.5 ms melee cycle remains visible. Group by zero-based physics
index modulo 15 and take the four classes with highest mean melee cost
(A1 3/7/10/14, A2 1/5/8/12, both B 2/5/9/13). This is timing attribution,
not an attack counter. On these 320 ticks per run, A had 44 checks and
B had 9 or 12. Sensing means fell from 4.128/4.085 to 3.042/3.039 ms.
Melee remained 2.100/2.078 and 1.987/2.029 ms. Physics p95 fell from
18.762/18.688 to 17.290/17.426 ms, still over a step. The other ticks
cost 2.559/2.547 then 3.068/3.077 ms in sensing and 0.705/0.685 then
0.702/0.695 ms in melee. Overruns on those other ticks were 16/6 then
6/15. The 17-check group still had 2 and 6 overruns across 80 ticks each.

The extra scans and smaller batches raised all-tick sensing mean 2.968 →
3.064 ms while its p99 fell 4.614 → 3.696. Pooled mean melee 1.066 →
1.048, movement 3.288 → 3.260 and spells 0.390 → 0.379. Physics mean
12.694 → 12.704, median 11.909 → 12.339, SD 2.019 → 1.522. Pooled frame
mean 18.883 → 19.017, median 16.678 → 17.086. More draw intervals
exceeded 16.667 ms (1064/2118 → 1321/2102) and more contained multiple
steps (276 → 297). Intervals above 33.333 ms fell from 38 to 15. These observations apply to
this machine and short course.

## Response and gameplay

`Godot_v4.7.2-stable_win64_console.exe --path main_project --script res://tests/npc_relevance_cases.gd`
in separate processes with and without `--headless`. The new tests first
failed against aligned production as expected. Final independent runs passed
1,981 assertions each, owner fixture SHA `d16b8f355b255f6b`. The integer
reference reduces the SHA bytes independently and compares window quotients.
For 180 packets it checks actual ordered pose requests, counts and every
far deadline with 62.5/62.5 and 90/130 ms periods, roster reversal, churn,
rehydration, geometry replacement, ±1 ns boundaries and a 59,000,000,001 ns
packet. Each eligible boundary is paid at most once per packet. Since the
next absolute boundary is at most one period ahead, a continuous opportunity
waits at most its own period plus the quantization of the receiving packet.
No guarantee is made for intermittent opportunities or failed providers.

Controlled actor `enemy` starts asleep after first classification on tick 1.
Its offset is 34,448,106 ns. At 16,666,667 ns per eligible packet, subsequent
routine samples are ticks 4, 8 aligned and 2, 6 staggered. The production
sensing owner processes controlled poses, a closed visual channel with
passing door acoustics, eligibility, clock and optional illusion roll.

| Exposure (first eligible tick) | First routine sample A / B | First observation A / B |
| --- | --- | --- |
| Persistent approach to 9.6 m (2) | 4 / 2 | Sight 4 / 2 |
| Persistent approach to 9.6 m (3) | 4 / 6 | Sight 4 / 6 |
| One-tick far glimpse (2) | 4 / 2 | Missed / sight 2 |
| One-tick far glimpse (4) | 4 / 6 | Sight 4 / missed |
| Closed door, 20 m (2) | 4 / 2 | Neither acquires |
| Same door with prior contact (2) | 4 / 2 | Hearing 4 / 2 |
| Forced observation with clear sight (3) | 4 / 6 | Sight 3 / 3 |

Each accepted contact selects the player and starts 12.5 s of useful
pursuit immediately. Only a sampled glimpse requested the controlled
passing Chameleon percentile. Missing it avoided the roll and subsequent
pursuit. In other encounters this can change later random draws, movement
and combat. No probe alone issued a roll or observation. The same test
covers pause, exact retry, near retention, exit and reentry, unpaid probes,
failure, removal, late owner obligations, live restrictions, unbound and
always behavior, zero band timing and native v2/v3 and peace validation.

## Fixed PH controls and repeats

Use `-Mode headless -SchedulingOnly -Focus performance-active` or
`-Focus relevance-mod`. For independent periods add `-IndependentCadence`
to the latter. The test subclass with `-AlignedChecks` returns a zero phase
key before binding. For each strict comparison use `-BaselineRun` plus
the successful root named on the left. The launcher still requires the
full 32-tick JSON SHA-256 to match. Sampling notes in the result cover
opening and approach separately from that trace.

| Headless case | Baseline → exact comparison | Checks each | Trace SHA prefix |
| --- | --- | ---: | --- |
| Stock before → aligned | `aca8613d613340ccb75b479e6aa305d4` → `61976149475c4f95b79ad7f9d203b9a1` | 335 | `819647c0ebb8d9d0` |
| Stock staggered → repeat | `c551d66556a944bb914dd07456b8a9b3` → `3f687811dea64a5fac5cc309b47aa8fc` | 335 | `2ebeddc40b281b99` |
| Loose always before → candidate | `a87f9dce0a6741d7ba1630b6b66de327` → `91e7ec1eb0044a1597e112e021f6332a` | 336 | `17ae849fdf06eda3` |
| Independent before → aligned | `b87db75a107e4727b1541cf0e7a554a9` → `f4a2178e45bd46be9dcaeca8bb5f24de` | 336 | `ef34c105419da9b9` |
| Independent staggered → repeat | `a197287743894c3ea7e021cd7a449cc0` → `24b15ad4532e496fb562091a566ebbdf` | 336 | `3d48dd66050e2517` |

Stock survey walk, 42 residents. Both first packets at 50 ms ran 41 bands
and 40 probes. Enemy-14's next probe moved from 62.5 to 102.205566 ms.
At 100 ms, 41/40 became 30/29. The same actors joined selection at
0.05, 9.75, 25.60 and 37.65 s. On both schedules enemy-19
first received a Stealth clue at 0.05 s. Enemy-3 and enemy-2 first saw the
player at 13.45 and 31.3 s.
During the 32 fixed steps starting at 37.716666667 s, enemy-1's next
check was 37.721065675 instead of 37.75 s, first sampled on step 2
instead of 3. NPC tactics advanced 282 → 285 logical draws, 283 → 286 raw.
Perception held at one draw, combat 269 and magic 15.

The installed mod supplies 125 ms probes. Loose `always` activates all
residents. With loose `band_ns` 37 ms instead, the first check at 50 ms
ran 41 bands and 41 probes on both schedules. At 100 ms both checked
41 bands, while 0 probes became 13. Only unbound enemy-5 ran throughout.
No contacts or draws during the fixed interval. The first independent
control `84d85401a26e4c8683a5b3829c437262` failed on stringified JSON
float versus integer inside a combined assertion. Separate numeric and
mode checks passed before production edits.

A separate recursive comparison of aligned and staggered traces in
both timed policies found differences only under `relevance.probes` in
all 32 steps. The ordered sensing, spell, melee and movement selections,
wake, claims, targets, memory, NPC and player poses, vitals, movement,
spells, decisions, combat and RNG matched exactly. The physical activity
guard remained conditional. The owner tests cover late additions and
release. No claim that all possible routes share the same outcomes.

## Separate-process native continuation

Use `-Mode headless -Focus relevance-writer -SchedulingOnly`, then
`-Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun <writer-root>`.
Each reader uses the exact successful writer archive, checked member by
member. No failed writer supplied input.

| Input or reader | Root ID | Checks |
| --- | --- | ---: |
| New mixed writer | `30ea4a48237c45d088274022ab628ffe` | 336 |
| New cold reader | `4fc91202e84941efbfca7690d6facc3c` | 258 |
| Historical mixed writer, reused | `5e390d3796744e57bf9fce9ebfb0a832` | 332 historical |
| Older save with staggered reader | `95d656ec6eb04e4eb25537458b26dbb7` | 98 |
| Same save with `-AlignedChecks` | `e6eefbab514b42cf816f8ebab5874407` | 98 |

The new writer checks NPC native links, including rejecting double and
missing COMBAT phases. The reader verifies exact restored sensing, policy
origins, near membership and combat, physical bindings and motion states,
42 current sprites and 138 scenery bindings. Pause preserves the clock.
On the first step enemy-2's cooldown advances once, enemy-1's pending wake
settles once and enemy-10 retains its origin. Duplicate delivery has no
second effect. Across 16 steps the live and loaded branches agree on
elapsed time, relevance state, scheduled base, band and probe counts,
targets, contact times, remaining memory, tactical motion sequences,
melee phases and cooldowns and raw/logical draw counts since save.
Three NPC tactical draws on step 9, none otherwise. No spawn, activation
or defeat replay. This compares consumption, not future random values.

The earlier 336-check writer `9c14d10810514d698b7da4eb881219b0` and
failed reader `67ce8f6c89b6419584268f2773a7e1b1` exposed a fixture mistake.
Absolute stream counters include the original entry. The [SAVE contract](../SAVE_COMPLETION_CONTRACT.md)
starts fresh sources on load. The new writer captured the previously
missing pre-step baseline. The corrected reader independently requires
zero draws at restore and checks all subsequent deltas. No production
change or invalidation of the earlier walk/timing evidence followed.

Historical writer inputs match the engine, classic hashes and complete
content files. Scripts have since changed. The writer exited successfully,
archive SHA starts `8aba34a633b30164`. Both readers kept enemy-10's
39,062,500,000 ns deadline through three ticks. On tick 4 the staggered
reader advanced to 39,095,847,966 and the aligned reader to 39,125,000,000.
The old generation has no uninterrupted side trace. Its checks cover
restored equality, delivery, retry and 16 steps against expected deadlines.

## Files and retention

Alongside the single runtime file, maintained checks changed in
`tests/npc_relevance_cases.gd`, `tests/ph_population_performance_cases.gd`,
`tests/ph_population_relevance_cases.gd` and `tools/verify_ph_population.ps1`
under `main_project/`. Final fixed trace, reader and launcher SHA prefixes
are `a22b2f8a13e63ab5`, `4bde58597e2ec75c` and `64721f5f26b29649`.
The frame observer remained `1fb1a95626f385f2`. Later changes to the
controlled roll, reentry and reader counter checks affect only their
own tests. Both final owner processes and the corrected writer and reader
ran independently. B2 matched all current launcher-tracked input hashes.

Exact roots, including intermediate owner runs, are in
`phase-retention.json` under B2. Final owner logs are in
`npc-phase-finalH-511f03b1236e4c0a8e69655ec4ca6183` and
`npc-phase-ownerR-bfdd1ec30f044cdd9335c030dca0cdb8` under the same
`.runs` parent. After owned child exit, verified 22 recovery archives,
removed disposable storage and shader caches and deduplicated 41 identical
inspection captures. Retained 307 files / 117,864,945 logical bytes plus
the manifest. No copied project, export, older-root cleanup or global scan.

## Review and limits

Use Explore Privateer's Hold. Walk toward the first rats, cross a doorway
briefly and then hold the opening. Break sight after contact, listen for
pursuit, pause and resume. Save on a settled cooldown and load from title.
Check for continued pursuit without a repeated attack or spawn. The
five-rat stress point uses authored test markers. Inputs here were simulated.
Human review remains open.

Prior IMP-020 acceptance stands. The separate full writer’s opening/acoustic
assertions and full reader’s motion profile-cache comparison remain unresolved.
PH, real-provider and native joint gates, formal settled SAVE-preview
agreement, environmental presentation, IMP-024 and M2 remain open.
Comprehensive verification, broad regression, performance and platform
sweeps and Windows debug/release exports remain **deferred, awaiting
explicit user instruction and authorization**.
