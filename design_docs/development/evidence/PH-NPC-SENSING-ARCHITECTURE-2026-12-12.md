# Privateer's Hold NPC sensing at 60 Hz · 2026-12-12

[Point 11 assignment](../handoffs/PH-POLISH-NPC-SENSING-ARCHITECTURE-PROMPT.md)
on `7926164`. Existing IMP-020 note and handoff preserved. Ready for review
in the delivered [IMP-020](../tasks/IMP-020.md) scope.

## Decision

Keep one monitored M2 read of NPC setup per selected observer and one
detached sample per accepted observation. The [sensing contract](../NPC_SENSING_CONTRACT.md#ph-observer-preparation-2026-12-12)
covers lifetime and fallback. The [roster](../NPC_CONSTRUCTION_CONTRACT.md#current-runtime-reads--2026-12-11)
and [relevance](../NPC_RELEVANCE_CONTRACT.md#ordered-selection-and-eligible-deadlines)
changes remove repeated request and published policy lookups. All 45
residents stay present. No detection, DATA, SAVE or physics-rate change.

## Natural frames

Two fresh controls A and two final runs B. Use the [handoff commands](../handoffs/PH-POLISH-NPC-SENSING-ARCHITECTURE-PROMPT.md#verification)
from the repository root. Each rendered flat five-rat chase used 3 s warm-up,
20 s measured, full AI and adapters, production pacing, AI details,
60 Hz physics, 1152 × 648, VSync 1, no FPS cap, D3D12 Forward+ Intel UHD
630, fixed zero gameplay seed and DATA opening clock. Each tick had all 45
residents and the same five pursuing rats (14, 15, 43, 44, 45). No timing
wrappers in these comparisons.

Times in ms are mean / median / nearest-rank p95 / p99 / worst. Pools
concatenate samples. FPS uses total measured draw intervals and wall time.
Multi counts draws with more than one physics step. Over counts physics
callbacks / draw intervals longer than 1/60 s.

| Run | Ticks / draws | Metres | FPS | Multi | Over |
| --- | ---: | ---: | ---: | ---: | ---: |
| A1 | 1201 / 1040 | 70.945 | 51.98 | 160 | 20 / 729 |
| A2 | 1200 / 1057 | 70.886 | 52.85 | 135 | 21 / 645 |
| B1 | 1200 / 1164 | 70.886 | 58.21 | 36 | 6 / 554 |
| B2 | 1201 / 1162 | 70.945 | 58.14 | 38 | 9 / 523 |
| A | 2401 / 2097 | 141.831 | 52.42 | 295 | 41 / 1374 |
| B | 2401 / 2326 | 141.831 | 58.17 | 74 | 15 / 1077 |

| Run | Sensing | Physics callback | Frame |
| --- | --- | --- | --- |
| A1 | 3.140 / 3.076 / 3.753 / 4.475 / 5.661 | 12.635 / 12.351 / 14.974 / 17.574 / 20.561 | 19.239 / 17.292 / 30.736 / 35.541 / 40.849 |
| A2 | 3.129 / 3.086 / 3.514 / 4.621 / 5.989 | 12.637 / 12.315 / 14.835 / 18.987 / 27.379 | 18.920 / 16.937 / 30.705 / 42.966 / 52.722 |
| B1 | 2.834 / 2.800 / 3.171 / 3.398 / 4.135 | 12.212 / 12.001 / 14.044 / 15.709 / 20.211 | 17.180 / 16.620 / 19.434 / 29.324 / 41.171 |
| B2 | 2.832 / 2.801 / 3.140 / 3.629 / 5.447 | 12.246 / 11.997 / 14.132 / 15.828 / 24.956 | 17.200 / 16.550 / 19.309 / 29.940 / 40.337 |
| A | 3.135 / 3.079 / 3.599 / 4.526 / 5.989 | 12.636 / 12.336 / 14.937 / 18.101 / 27.379 | 19.078 / 17.111 / 30.721 / 37.778 / 52.722 |
| B | 2.833 / 2.801 / 3.159 / 3.554 / 5.447 | 12.229 / 11.998 / 14.085 / 15.828 / 24.956 | 17.190 / 16.587 / 19.378 / 29.787 / 41.171 |

Mean sensing fell **9.6%** and p99 fell **21.5%**. Both final runs beat
both controls on those measures. There were 286 → 73 two-step draws and
9 → 1 three-step draws. B's 24.956 ms peak included 10.644 in enemy
combat, 3.879 presentation, 3.295 movement and 2.845 sensing. The two
[point 10 chases](PH-NPC-MOVEMENT-COLLISION-2026-12-12.md#natural-frames)
reproduced the supplied analysis from 2,400 ticks, including 3.103 ms mean
sensing, 3.966 p99, 12.547 mean physics, 54.91 FPS, 204 two-step draws
and 12 overruns. Their worst callback included 9.731 ms combat. Fresh
controls had slower tails across several phases. The sensing reduction
holds against both baselines. The full FPS change and reduction in spikes
cannot be attributed to sensing alone. Sustained 60 FPS remains open.

| Group | Ticks A → B | Mean sensing, ms | p95, ms |
| --- | --- | --- | --- |
| 8 band checks | 320 → 320 | 2.994 → 2.698 | 3.404 → 3.011 |
| 17 band checks | 160 → 160 | 3.237 → 2.949 | 3.655 → 3.236 |
| 7 scheduled | 1969 → 1973 | 3.113 → 2.816 | 3.578 → 3.135 |
| 8 scheduled | 432 → 428 | 3.233 → 2.910 | 3.670 → 3.215 |

These groups overlap. Each side had 28,175 band checks, no selection
sorts and 24,217 → 24,218 probes. Draw-driven steering changes actual
paths. Moved / stopped / wait / search / blocked wait counts went from
11,386 / 5,234 / 490 / 94 / 35 to 11,353 / 5,230 / 534 / 82 / 36.
The fixed comparison below isolates gameplay.

No phase moved. Mean ms per tick for movement went 3.128 → 3.067, player
motion 2.678 → 2.652, enemy combat 1.063 → 1.053, presentation 0.942 →
0.935, map 0.466 → 0.471, spells 0.395 → 0.386, player combat 0.188 →
0.187 and calendar 0.136 → 0.134. Arrows and MAGIC stayed at 0.020
and 0.011. Observer time was 0.105 → 0.108 and script process per draw
2.514 → 2.502. An intermediate chase with pair and sample changes alone
averaged 2.911 ms sensing. Excluded it from both pools.

## Where the time went

In `session_shell._after_calendar_interval`, sensing follows committed TIME
and precedes spells, melee and movement. The separate rendered profiles
used the same chase and measured only that sensing call in the 20 s window.
The temporary wrappers counted calls, failed returns and elapsed µs. Each
row gives counts and **inclusive µs per physics tick**. Children overlap
their parents. The extra bookkeeping raised mean sensing to 3.903 / 3.587 ms.
Use the uninstrumented runs above for the adoption decision.

| Operation | Calls before / after | µs before / after |
| --- | ---: | ---: |
| Admitted roster, 45 residents | 1,201 / 1,200 | 295 / 269 |
| Relevance prepare | 1,201 / 1,200 | 10 / 10 |
| Age tracks, observer groups | 9,608 / 9,600 | 24 / 24 |
| Relevance advance | 1,201 / 1,200 | 1,328 / 1,277 |
| Initial forced work | 1,201 / 1,200 | 54 / 54 |
| Live CHAR status | 46,839 / 46,800 | 284 / 281 |
| Due MOVE poses, batches | 1,201 / 1,200 | 203 / 204 |
| Due observer poses | 14,094 / 14,080 | 121 / 122 |
| Opportunity probes | 12,114 / 12,104 | 213 / 213 |
| Scheduled at sensing | 1,201 / 1,200 | 62 / 63 |
| Reconcile forced work | 1,201 / 1,200 | 52 / 53 |
| Pair domain checks, all three sites | 25,863 / 25,830 | 60 / 29 |
| Pair samples | 1,201 / 1,200 | 709 / 619 |
| NPC observer preparation after M2 | 1,201 / 1,200 | 182 / 82 |
| Runtime NPC acquisitions across M2 and NPC | 17,242 / 8,610 | 155 / 84 |
| CHAR encounter | 9,822 / 9,810 | 78 / 77 |
| CHAR perception | 9,822 / 9,810 | 54 / 51 |
| Per-observer policy preparation | 8,621 / 8,610 | 39 / 38 |
| Observe pair | 8,621 / 8,610 | 1,178 / 1,051 |
| Validate relationship / context | 8,621 / 8,610 each | 43 / 32 and 59 / 45 |
| Eligibility | 8,621 / 8,610 | 62 / 61 |
| Full geometry | 8,621 / 8,610 | 493 / 488 |
| Full MOVE poses, batches | 1,201 / 1,200 | 114 / 114 |
| Apply observation | 8,621 / 8,610 | 362 / 274 |
| Illusion gate | 4,526 / 4,264 | 9 / 8 |
| Accept | 4,526 / 4,264 | 140 / 82 |
| Predict | 1,134 / 1,082 | 9 / 9 |
| Practice recovery, empty | 2,402 / 2,400 | 3 / 3 |

The monitored relevance call averaged 82 / 81 µs including 48 / 48
inside provider dispatch, about 10 / 9 for logger setup and removal and
1 / 1 for the detached request. The monitored pair call took 503 / 503
including 465 / 466 in dispatch, 10 / 10 for monitoring and 2 / 2 for
request copying. The balance includes scope and result checks and timer
overhead. Relevance and pair calls ran once per tick each. No provider
monitoring was removed.

The provider now supplies 8,610 detached header copies and 1,200 shared
unconcealed contexts. It previously copied one context per observer.
The new work pays for itself in NPC preparation. CHAR checks remain
separate. Both verify actor identity and life. Encounter also checks
effect sources, obligations and restrictions. Perception checks publication
and live Stealth. The player still has one read of each kind per batch.
Successful current actor ports needed no point fallback. Every selected
observer reached geometry. There were zero monitored failures, status
fallbacks, positive far probes, discarded batches, ordinary pair retries,
Stealth rolls or practice deliveries here. The short tests exercise the
exception paths. Sight / hearing accepts were 4,435 / 91 before and
4,244 / 20 after. Draw timing changes the opportunity mix. The old ticket,
current sample, destination and timed visual copy sites made 14,712 deep
copies, excluding previous-visual rotation. Now 4,264 accepted samples
needed 4,264 copies including their ticket. Rotation just replaces a reference.
Public reads and the native codec still detach.

| Physical work | Calls before / after | µs before / after |
| --- | ---: | ---: |
| Probe LOC paths | 4,158 / 4,149 | 129 / 129 |
| Probe space checks, including poses | 6,560 / 6,549 | 52 / 53 |
| Probe ray construction | 4,158 / 4,149 | 8 / 8 |
| Probe intersections | 4,158 / 4,149 | 33 / 33 |
| Full LOC channel queries | 8,621 / 8,610 | 220 / 219 |
| Full space checks, including poses | 11,023 / 11,010 | 75 / 74 |
| Full ray construction | 8,611 / 8,604 | 10 / 10 |
| Full intersections | 8,611 / 8,604 | 37 / 37 |

These casts were visual. No separate acoustic ray was needed in either
profile. LOC's existing shared-ray logic still supplied hearing. A probe
can select an observer but cannot create a track. Physics intersections
cost about 70 µs per tick. The larger recurring costs were admission,
validation, preparing poses and consuming facts. No MOVE or LOC query,
ray filter, geometry rule or spell authorization changed. The conditional
door and projection reruns for a geometry change did not apply.

The 45-actor controlled comparison alternated old, new, new, old for
1,000 calls each. Fresh roster checks averaged 157.1, 131.3, 131.1,
164.2 µs. Published native scope averaged 99.0, 81.3, 81.2, 97.5.
A scheduler with six forced actors, controlled CHAR and geometry averaged
353.6, 316.9, 317.7, 354.1 µs, with 10,400 probes and equal native state
in each block. See `bench-final.log`. The earlier typed binding alone
saved about 13 µs in that scheduler. Resolving the published fields at
binding brought that to 37 µs. Only live chases measure actual production
composition.

## Exact course and restore evidence

Both 32-tick traces matched their controls byte for byte. The independent
mod sets different band and probe periods. For fixed kiting, all 720 ticks
of player and resident poses, sensing, motion, combat and RNG matched.
Detailed state hash `57a0ab379e94741a`. Settled pools, activity, practice
and RNG matched. Independently compared every
`observations.kiting.samples[].results` dictionary, including all 5,253
actor results. Zero differences. Both travelled 41.421 m. Mean sensing
with fixed inputs was 2.694 → 2.386 ms against the retained point 10 run.
This older timing is supporting evidence only.

A separate rendered process loaded the successful point 7 mixed writer.
The launcher verified the archive and each member. Exact cold sensing
and combat payloads, body and motion associations, fresh runtime bindings,
no replay, pause, wake delivery, cooldown, one first eligible step,
same-packet retry and retirement passed. Sixteen windows matched the
writer's targets, memory, clocks, selection, deadlines, movement sequence
and per-purpose raw and logical RNG consumption. No capture contract or
payload change required another writer.

### Inputs and reuse

Godot 4.7.2 stable `ed1daf0bf`, console SHA-256 prefix
`c8f0a6bc45a19b33`, classic manifest `cc94fd2116ccd2c6`, effective
sources `d56d9665c2ba8088` for crowd and `b173ef3676d13280` for the two
32-tick runs. Sensing JSON `1373a0ffb3636f50` and relevance JSON
`0d8262fa2c221252`. The old and new natural fixtures differ only in
sandbox path. All retained controls passed. Before editing, both point 10
chases and all three fixed controls matched the engine and all 706
pre-edit source entries. The writer matched 698. The remaining eight
were map discovery (2), ground movement (3), test dispatch, launcher and
a standalone relevance test. They leave the portable facts, content and
mixed branch inputs compatible. Reuse is as input only. No failed full
writer or reader is a control.

IDs append to `main_project/tests/.runs/ph-population-<mode>-`.
The last column gives assertion counts and selected SHA-256 prefixes.

| Check | Mode | Run ID | Result |
| --- | --- | --- | --- |
| Point 10 chases | rendered | `65ab788e30ba43f599a21db725fa4015` / `fca08088740343f4840978fdbc374362` | 85 each, `49b7d86d4337ed01` / `1b665de7b57b5c54` |
| Stock input | headless | `6b14664f62be4cc080713935fa6e2f67` | 335, `2ebeddc40b281b99` |
| Mod input | headless | `0937e06d10c94de4b507b6a8db6d4997` | 336, `3d48dd66050e2517` |
| Kiting input | headless | `ae3c2217f3ea4d3ca2e34956fc2b7599` | 65, `7bd2221932963c62`, activity `5fe6109c225e2916` |
| Mixed writer input | headless | `30ea4a48237c45d088274022ab628ffe` | 336, archive `c68ed28d27a5b84a` |
| Setup only | rendered | `b32158868e0644c885c085a7c8b50617` | 75 |
| A1 / A2 | rendered | `c0f8c9ec24584935b525d574b567b67d` / `5dfda7c18b62420b86890c0c1c6a5912` | 85 each, `40ac20f0b51a0e4d` / `60b9c60219887b69` |
| Profile before / after | rendered | `3651aa53efb34a30bf410e5cf8c99485` / `8702fd193db149d38aa398a44163cc67` | 85 each, `timers.json` |
| Intermediate | rendered | `fa207316911d41aaad182f39d5594db6` | 85, `b1abb3df5481c891` |
| B1 / B2 | rendered | `abc2297f8f704efeb6da3de86d3b2e0a` / `a1f49063d78f484bbbeaf2fad9bb0033` | 85 each, `7597bd2d4bb70356` / `9c332d4dab2b8775` |
| Stock / independent mod | headless | `85cf59cebf7e4c6eb87bc705865ad5c0` / `d568d8ccda744510b8cd28b9a9fbd2d0` | 335 / 336, exact |
| Fixed chase | headless | `33c80c154132418eb58f469c8aa6a459` | 65, exact |
| Cold reader | rendered | `507a7864950e47eebdd6576c4c6941d2` | 258 |

### Focused checks and changed files

Study root `main_project/tests/.runs/ph11-6d0ad65717c344219c3176b134de2903/` contains
`short-roots.json`, `short.ps1`, logs, local comparison scripts,
`frames.py`, `fixed.py`, `summary.py` and `retention.json`. The driver
isolates APPDATA, LOCALAPPDATA and logs, with the Godot console
`--path main_project --quit-after 120 -s res://tests/<name>_cases.gd`
and `--headless` only in that mode. Counts below passed independently
in **each** mode.

| Test under `main_project/tests/` | Checks | SHA-256 prefix |
| --- | ---: | --- |
| npc_crowd_read | 104 | `e14f755c3fe14af3` |
| npc_pair_sensing | 40 | `fee7c017ffc7e37a` |
| npc_sensing_preparation (extended) | 63 | `0aa69e1abf058b39` |
| npc_stock_crowd_facts (fixture repaired) | 16 | `3001885e1c143a64` |
| npc_runtime_read | 67 | `e9e689875473b383` |
| npc_relevance | 2,708 | `bff7ce009c0fbd52` |
| stealth_lifetime | 81 | `066442c94f827e28` |

The pre-edit crowd check passed 104. The stock facts fixture initially
failed on missing controlled peace and concealment services. Supplied
both and retained all assertions. The extended preparation case uses
actual CORE/NPC/CHAR/M2 with controlled receipts, poses and geometry.
It checks internal sharing against public and inherited dispatch,
independent MAGIC counters, invalid grants, missing Stealth, malformed
output, contact loss, expiry, reacquisition, detached edits and retry.
An intervening provider moves the target from 5 to 7 m. The second
observer discards its prepared pose and reads the new one. The Stealth
case covers formula invalidation, failed acknowledgements, practice
release and RNG. Headless runtime-read evidence preceded final relevance
field preparation and M2 dispatch cleanup. Its construction, port and
public movement checks do not call those paths. The affected checks
ran again. The sandbox certificate-store warning is allowed by the launcher.

Changed scripts under `main_project/scripts/` are
`npc/enemy_construction.gd` (`10e5579113255066`),
`npc/relevance.gd` (`a9871a82f6cd19f5`),
`npc/sensing.gd` (`b7f7648902176107`) and
`session/m2_encounter_facts.gd` (`1e52c80aa43d61c2`). The two changed
tests are identified above. Documentation changes cover the three linked
contracts, IMP-020, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md)
and this ledger. Both B runs and all four final comparisons matched all
706 final manifest entries. Timing hooks were removed before those runs.

All owned children exited. The 12 fresh population roots compacted
disposable storage and retained verified archives, logs, reports,
comparisons and captures. The study retained the small controlled
benchmark inputs and short logs. Removed 25 empty storage trees after
activity, containment, contents and reparse checks. Together these
roots retain about 165.5 MB logical. No copied build, exports, runtime
caches or older-root cleanup. Reviewed B2's room capture with HUD.

## Player check and limits

Enter Privateer's Hold through Explore. Approach a rat from cover and
check its first notice. Break sight behind a closed door. An alerted
enemy may still investigate sound. Move behind a solid wall, stay out
of contact through the pursuit timeout, then return to view and check
reacquisition. Save at a settled, full-height boundary. Return to title
and load. Check for continuity of pursuit and no extra turn or step
before play resumes.

Automated input only. Prior IMP-020 acceptance stands. Human review, PH
acceptance, full entry, real-provider and native owner integrations,
IMP-024 and M2 joint gates remain open. The separate full writer opening
and acoustic failures and full reader motion profile-cache mismatch
remain unresolved. Comprehensive verification, broad sweeps and Windows
debug and release exports remain **deferred, awaiting explicit user
instruction and authorization**.
