# PH NPC scheduling at 60 Hz · 2026-12-12

[Assignment](../handoffs/PH-POLISH-NPC-SCHEDULING-PERFORMANCE-PROMPT.md)
on clean Work 87 `8a7191e`. Work 86 → 87 added only the assignment and task
link. [Lifetime and native boundaries](../NPC_RELEVANCE_CONTRACT.md#ordered-selection-and-eligible-deadlines)
remain within accepted IMP-020. No DATA edits, new dependencies, external data
changes, migration, physics/cadence changes or acceptance decision.

## Measurements

Independent 20-second natural runs, D3D12 Forward+ on Intel UHD 630,
1152 × 648 capture, VSync 1, max FPS 0, flat terrain, all AI, 45 residents
and sprites, five pursuing rats, cosmetic seed 241216. Both endpoints
have the same effective source SHA-256 `d56d9665c2ba8088`… and original block
`a60f8307660bc6d0`…. Times are ms, mean / median / nearest-rank p95.
FPS is reciprocal mean frame duration. Over counts ticks > 16.67 ms.

| Run | Frames / ticks | FPS | Frame | Physics | Over |
| --- | ---: | ---: | --- | --- | ---: |
| Before | 662 / 1200 | 33.15 | 30.170 / 31.426 / 43.199 | 13.593 / 12.890 / 17.089 | 78 |
| First pass | 635 / 1201 | 31.74 | 31.508 / 32.471 / 37.802 | 13.735 / 12.987 / 17.209 | 108 |
| Delivered | 685 / 1202 | 34.24 | 29.209 / 31.443 / 36.461 | 13.521 / 12.855 / 16.935 | 75 |

| Run and band checks | Ticks / over | Physics mean / median / p95 | Sensing mean | Movement | Spells | Melee |
| --- | ---: | --- | ---: | ---: | ---: | ---: |
| Before all | 1200 / 78 | 13.593 / 12.890 / 17.089 | 3.580 | 3.562 | 0.395 | 1.057 |
| Delivered all | 1202 / 75 | 13.521 / 12.855 / 16.935 | 3.363 | 3.614 | 0.395 | 1.053 |
| Before quiet (0) | 880 / 28 | 12.824 / 12.450 / 16.032 | 3.199 | 3.565 | 0.385 | 0.700 |
| Delivered quiet (0) | 882 / 19 | 12.747 / 12.376 / 15.900 | 2.953 | 3.606 | 0.389 | 0.730 |
| Before due (44) | 320 / 50 | 15.709 / 15.303 / 19.279 | 4.628 | 3.554 | 0.422 | 2.037 |
| Delivered due (44) | 320 / 56 | 15.653 / 15.332 / 18.625 | 4.492 | 3.637 | 0.411 | 1.945 |

The delivered course recorded one preparation pass, zero selection sorts
and 320 due traversals. All 882 quiet ticks avoided the second roster-wide
pose request scan. Previously both scans ran every tick and each scheduled
read sorted its result. Both endpoints ran 12,103 probes. Live eligibility
and residency still cost work every tick. The observer's extra scheduled
read is after physics timing (observer mean 96.8 → 94.6 µs).

Sensing time fell 0.217 ms (6.1%). Movement rose 0.052 ms and player motion rose
2.745 → 2.809 ms. Spells stayed level, melee changed little overall. Owner
coverage checks now run within each selection. No later gameplay work was
deferred. Physics improved just 0.072 ms and due ticks over budget increased.
The intermediate version reduced quiet sensing but still ran slower overall.
These single samples do not establish a repeatable FPS gain. Movement is
the largest mean phase and remains the next target, particularly stationary
processing and repeated context reads. Due peaks include both sensing and
melee. No staggering or frequency change was tried.

### Isolated cost and attribution

Paired headless probe `sched-bench-9d009d1b8af4468b839d2a65b98a074c` retains
the exact driver, log and old relevance script from HEAD. Current controlled
NPC test doubles, 45 sorted actors, eight near, five useful tracks, stock
movement/attack/spell obligation providers, controlled CHAR and geometry.
Order old/new/new/old/old/new in one process. Each sample warmed 60 packets
then timed 440 quiet and 160 due packets of 16,666,667 ns. Timing covers
prepare, advance and four selections. Every list matched the same eight
ordered IDs and final native relevance facts matched. Mean µs across repeats
fell **427 → 191 quiet** and **852 → 679 due**. This isolates the scheduling
change. It excludes real roster construction, physics, live CHAR ports, active
AI and rendering. Both variants use the current owner scripts. The old script
always calls the unfiltered required-update methods.

## Reproduction and coverage

Run from the repository root with `& ./main_project/tools/verify_ph_population.ps1`.
Use `-Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360`
for the natural sample, plus `-SetupOnly` for smoke. Use `-Mode headless -Focus`
and the stage below for fixed checks. Add `-SchedulingOnly` except for the
original failing writer. Supply `-BaselineRun main_project/tests/.runs/<baseline>`
for each fixed comparison and `-SourceRun main_project/tests/.runs/<writer>`
for the reader. All IDs below are exact suffixes under
`main_project/tests/.runs/ph-population-<mode>-`.

| Stage | Root suffix | Result |
| --- | --- | --- |
| Rendered setup | d097f8ce3f894fb0a7e17354b1dc9df4 | 74 passed before edits |
| Rendered baseline | 86701b7e362e46738259aef735bad397 | 85 passed |
| Rendered first pass | 2389eb9e8b864a21b52cfec150b38360 | 85 passed before shared band periods and requester lookup refinement |
| Rendered delivered | c21bc01442534f828095fc4ef0605727 | 85 passed |
| performance-active | f52b45dd551b472dadc967cdd0454163 → d8d0f7aa21274772983f9de0e1f687f4 | 335 each, identical SHA-256 `819647c0ebb8d9d0`… |
| relevance-mod | aaf76955616d42578561ed5017c62698 → e3bfbd254f0f41109fe4b447801adfdb | 336 each, identical SHA-256 `17ae849fdf06eda3`… |
| relevance-writer, full pre-edit control | 086272573f2544388551681a4cc12e79 | 3 failures of 839. No dependent reader. |
| relevance-writer, mixed | 5e390d3796744e57bf9fce9ebfb0a832 | 332 passed |
| relevance-reader, independent process | b14e52857f4b4662befb25fcbc0f8645 | 30 passed using that successful mixed writer |

The test subclass observes actual calls to `scheduled` without making
additional selections. Each 32-tick comparison checks sensing → spells →
melee → movement, base selection, claims, current wakes, deadlines, origins,
tracks, targets, poses, vitals, movement, combat, spell state and gameplay
RNG. The stock physical coordinator owns actual intake, so no extra activity
guard read occurs. The real installed patch sets 125 ms probes and the loose
override selects always. All 42 residents get full cadence. These fixed runs
include trace overhead and are used for behavior only.

The original upper hall control observed two scheduled actors and two combat
states where zero were expected. Raw acoustic true versus pruned false for
enemy-2 also failed. The original assertions remain in the default course.
Scheduling isolation omits the separate projection comparisons. The mixed
writer uses one actual save after the ordinary approach. The reader compares
sensing and enemy COMBAT exactly on load, checks no replay, pause, first
eligible tick, binding reconstruction, cooldown (enemy-2, 2,183,673,443 ns
before advancement), sleeping origin and deadline (enemy-10, 39,062,500,000 ns),
controlled pending wake (enemy-1), exact retry and title retirement.
The [earlier movement profile-cache mismatch](PH-RUNTIME-READS-WAITING-2026-12-11.md)
remains outside this comparison. Neither the original writer nor full
whole-owner round trip is claimed passing.

Godot 4.7.2 stable ed1daf0bf, console SHA-256 `c8f0a6bc45a19b33`…,
opening clock, zero seed, classic manifest `cc94fd2116ccd2c6`…,
relevance JSON `0d8262fa2c221252`…. Each population root retains full
source-identity, classic and effective sources, fixture, logs and results.
Delivered script SHA-256 prefixes under `main_project/scripts/` are
`npc/enemy_construction.gd` 0a36cd1e, `npc/relevance.gd` 9fa2bfaf,
`npc/sensing.gd` 16aae362, `npc/movement.gd` c161d79a,
`npc/spellcasting.gd` 3e04abc1 and `combat/enemy_attacks.gd` ab3df903.
Fixture changes are in `tests/ph_population_{performance,relevance}_cases.gd`,
`tests/npc_{runtime_read,relevance}_cases.gd` and `tools/verify_ph_population.ps1`.

Short checks use disposable APPDATA/LOCALAPPDATA and log per root, Godot
`--path main_project -s res://tests/<name>_cases.gd`, with `--headless`
for headless. Exact `sched-` suffixes follow.

- npc_relevance baseline 84 (ee7739d3c1cf4a26902474c751fd9313), first 84
  (8f13d2b29ce44c22aa3ef4ddee272a2a), extended 126
  (7d775cb2035c4fc3b58ddba199cf9c96), refined 126
  (e9298acc1ead4a58a4539416584e0991). Additional simultaneous mod periods,
  suppressed probes and custom order changed this short fixture only.
  Final 133 headless (2f9755fcbce8495b989df5bf2538ea00) and 133 rendered
  (4c2a079dfaa64f1c905ec6daa309d10c). Includes live multiple obligations,
  late settlement, callback removal, rejection, retries, restrictions and
  replacement. The standalone additions do not affect population inputs.
- npc_runtime_read 67 before and after requester refinement
  (269dcb5345e34b1d89e31dd93bea5629, b6a68088bd754d25b0251a93d40a9946).
  npc_owner_read 19 (11dfd35da0f94d2abc9e5fdf24412cb7) covers unchanged
  point reads. The later stock roster refinement is covered by the new
  runtime and population runs.

Successful launcher roots have verified direct-compaction archives.
The failed control retains its failed comparisons and ten input files in
`failed-writer-inputs.zip` with verified hashes in `failed-control-storage.json`.
Short roots contain logs and the paired driver inputs only. No copied builds,
historical inventory or global size measurement.

## Review and limits

Explore Privateer's Hold, approach the first rats, break sight around a corner,
then return. Check ordinary pursuit, sound and contact. Pause with an enemy
nearby and resume. Save at a settled cooldown and load from title to check
continued pursuit without a repeated attack or spawn. These checks remain
for human review. No physical-device review was performed. Joint, PH and
milestone acceptance remain open. Comprehensive verification, broad sweeps
and Windows exports remain **deferred, awaiting explicit user instruction
and authorization**.
