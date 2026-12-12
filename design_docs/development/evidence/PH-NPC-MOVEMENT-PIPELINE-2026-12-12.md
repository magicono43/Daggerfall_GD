# PH movement preparation at 60 Hz · 2026-12-12

[Assignment](../handoffs/PH-POLISH-NPC-MOVEMENT-PIPELINE-PROMPT.md) on
`f7bced875285907b762e3e3a3e9d7620d24d37e5` with the task note and prompt
already present. [Current contract](../NPC_MOVEMENT_CONTRACT.md#ph-first-fragment-preparation--2026-12-12).
Targeted delivery for review. No scheduler, tuning, DATA, physics, native
format, dependency or acceptance changes.

## Natural frames

Independent 20-second flat runs, same D3D12 Forward+ Intel UHD 630,
1152 × 648, VSync 1, max FPS 0, 60 Hz, all AI, 45 resident bodies,
sprites enabled, five pursuing rats on every sampled tick. Same scripted
running input, DATA opening clock, zero seed, cosmetic seed 241216,
effective source hash d56d9665c2ba8088 and original block a60f8307660bc6d0.
AI details enabled, no profiling. The extra schedule observer runs after
physics timing (mean 93.0 → 96.9 µs). Times in ms are mean / median /
nearest-rank p95. FPS is reciprocal mean frame duration. Over counts
physics ticks longer than 16.67 ms.

| Run | Frames / ticks | FPS | Frame | Physics | Movement | Over |
| --- | ---: | ---: | --- | --- | --- | ---: |
| Baseline | 684 / 1202 | 34.20 | 29.243 / 30.647 / 40.085 | 13.532 / 12.741 / 17.416 | 3.646 / 3.521 / 4.929 | 93 |
| First implementation | 709 / 1200 | 35.51 | 28.164 / 30.643 / 36.170 | 13.363 / 12.662 / 17.132 | 3.364 / 3.212 / 4.894 | 80 |
| Final | 719 / 1200 | 35.98 | 27.796 / 30.121 / 37.288 | 13.334 / 12.497 / 17.440 | 3.346 / 3.185 / 4.948 | 80 |

| Band checks | Ticks / over | Physics | Movement | Sensing mean | Melee mean |
| --- | ---: | --- | --- | ---: | ---: |
| Before quiet (0) | 881 / 34 | 12.734 / 12.342 / 16.313 | 3.661 / 3.531 / 4.895 | 2.941 | 0.707 |
| Final quiet | 880 / 20 | 12.528 / 12.086 / 15.925 | 3.344 / 3.195 / 4.948 | 2.940 | 0.727 |
| Before due (44) | 321 / 59 | 15.724 / 15.235 / 19.188 | 3.604 / 3.498 / 4.929 | 4.468 | 2.025 |
| Final due | 320 / 60 | 15.550 / 15.102 / 19.343 | 3.350 / 3.172 / 4.843 | 4.559 | 1.937 |

| Result | Actors updated before → final | µs/update | ms/all physics ticks |
| --- | ---: | ---: | ---: |
| moved | 5,735 → 5,835 | 631.78 → 569.72 | 3.0143 → 2.7702 |
| pursuit_stopped | 2,618 → 2,616 | 197.45 → 184.17 | 0.4301 → 0.4015 |
| wait | 242 → 154 | 231.76 → 206.21 | 0.0467 → 0.0265 |
| blocked_wait | 16 → 11 | 2,580.88 → 3,146.18 | 0.0344 → 0.0288 |
| search_area | 17 → 0 | 262.65 → unavailable | 0.0037 → 0 |

Seven/eight scheduled actors on 988/214 ticks before and 984/216 after.
Actor timers exclude phase overhead. Mean movement fell 0.300 ms (8.2%).
Direct updates averaged 9.8% less, stopped 6.7% less. Mean physics fell
0.198 ms. Other phase means were sensing 3.349 → 3.372, player motion
2.798 → 2.838, melee 1.059 → 1.050, presentation 0.921 → 0.942,
automap 0.561 → 0.571, spells 0.395 → 0.394, player combat 0.186 → 0.187,
calendar 0.133 → 0.135, arrows 0.020 and MAGIC 0.011 unchanged at this
precision. Script process per frame went from 3.204 to 3.265 ms.
The code keeps preparation inside movement. Frame pacing changes actual
input sampling, positions and result mix. Rare blocked costs rose per
update. Overall physics and movement p95 were slightly higher and due
ticks account for 60 of the final 80 overruns. One pair cannot establish
a frame-rate guarantee or attribute every change to preparation.

Rendered population run IDs follow. Use the assignment's crowd command,
adding `-SetupOnly` for smoke. Each timed run passed 85 checks.

| Run | ID | natural-frames SHA-256 prefix |
| --- | --- | --- |
| Pre-edit smoke | c54d2305f4fe4bd3b3222d46c1a30bd8 | 74 passed |
| Baseline | f96d7442cc954af7a8d48f37c41e115d | 14530594739c6823 |
| First implementation | 1e6fc951dad9430c9dc9b2116d7dc3e2 | 9ed06a4b3244cae0 |
| Final | 1f699f2a5ddf497cbd03953f9db12221 | c37de5aacb5b88d6 |
| Sprite setup check | dcb20404b8dd4682aed83de0696e5ba4 | 75 passed, 45 matching bodies and sprites |

The first implementation used repeated script path comparisons. An isolated
controlled qualification loop (two batches of 1,000) measured 18.3 µs per
call, then 11.6 µs with direct script identities before the last LOC guard.
This identified overhead only. The final course includes the guard and
skips unused transforms for initialized stopped actors. The later
`tests/ph_pursuit_crowd_cases.gd` (7329d27464aeaea9) setup-only assertion checks exact sprite
membership separately. Its branch is inactive in all timing and trace runs.

## Attribution

Counted calls in separate headless performance-active runs. The temporary
driver surrounded each actual selected actor with counters, including
fixture approach and the 32 traced steps. Both runs passed 335 checks and
matched the same stock trace. Each had 2,473 actor calls including 958
moved, 1,008 stopped, 271 wait, 57 blocked wait, 131 area and 48 attack hold.
These runs supply counts only. Both driver versions were removed. A newline
difference after removal was repaired and all six original pre-counter
file hashes verified for each run.

| Calls | Moved before → after | Stopped | Wait |
| --- | ---: | ---: | ---: |
| NPC full sensory pose | 2,434 → 52 | 1,008 → 0 | 282 → 0 |
| Narrow initial MOVE read | 0 → 958 | 0 → 1,008 | 0 → 271 |
| LOC views including WORLD and admission | 7,244 → 3,904 | 2,016 → 2,016 | 564 → 553 |
| NPC profile | 1,424 → 958 | 1,008 → 1,008 | 282 → 271 |
| CHAR target level | 932 → 466 | 0 → 0 | 22 → 11 |
| CHAR encounter projections | 1,960 → 1,960 | 2,016 → 2,016 | 542 → 542 |
| Decision requests | 980 → 22 | 1,008 → 0 | 271 → 0 |
| Monitored provider calls | 1,046 → 88 | 1,008 → 0 | 271 → 0 |

A routine direct step originally used two full NPC poses, two individual
environment reads, WORLD geometry and MOVE admission (six LOC views).
Fresh sight added observer and target poses and repeated CHAR level and
NPC profile checks. The new first fragment takes one narrower pose with
environment, one WORLD geometry check and one independent MOVE admission.
Sight adds the current target. The stock owner reads CHAR level once.
Each avoided decision request also avoids a deep interval copy and a
second recursive copy of the whole request. Current restrictions, spell
and attack permissions remain per actor. The stopped population still had
selected targets, so both CHAR admissions remained necessary.

Moved actors retained 958 direct attempts, 1,250 physical admissions, 30
fallback probes and 958 releases in each run. The 57 blocked waits still
required 456 fallback probes and 8,892 physical admissions including
route exploration. Collision, support, blocked routing and due sensing
remain significant. No AI work moved to presentation or another tick.

## Checks and identities

All roots are under `main_project/tests/.runs/`. Population IDs below use
`ph-population-<mode>-<id>`. Use the [assignment commands](../handoffs/PH-POLISH-NPC-MOVEMENT-PIPELINE-PROMPT.md#small-checks-integration-and-measurement)
from repository root. For cold load use
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-5e390d3796744e57bf9fce9ebfb0a832`.
Before changes, 703/704 file hashes matched each retained input manifest.
The sole difference was the unrelated standalone `npc_relevance_cases.gd`.
Both trace hashes were verified. The launcher checked the mixed writer
archive and individual members. No earlier roots were changed.

| Headless check | Run ID | Result |
| --- | --- | --- |
| Stock counters before / after | e2a0e145987e46dfbbd0a5f8f6147df0 / 7287d5dfe073449d88081d91781559a3 | Both exact. The later idle transform reduction and custom read ordering do not change these owner call counts. |
| Stock fixed, final | 618f63a9faa347258f1266071b0ca306 | 335 passed, SHA-256 `819647c0ebb8d9d06897bcbc15fdc402b9aefb719ad3a1e60889406fbb38bac2` |
| Installed plus loose, final | ae767feabd4c484a8bbf2fc34fd8491a | 336 passed, SHA-256 `17ae849fdf06eda3813f8bd626f1bc98b1d7c4d380f99f330c706d2aeac45b4d` |
| Cold reader | c038c0c0d46847bcb03938fd46fd8d2b / 493eaa0de29d4491982df86173df0900 | 59 each. Rechecked because service qualification and idle pose handling changed the first eligible path. |

Fixed comparisons include selections, wakes, tracks, targets, poses,
motion, spells, combat, vitals and gameplay RNG. The installed policy
sets 125 ms probes and the loose file selects always. The independent
mixed reader compares every saved NPC motion state and clock, body
position, heading, ticket rebinding and cursor, plus pause, first update,
exact retry and retirement. Enemy-2 went from sequence 192 to 193. The
saved result was facing in place. The short direct case independently
checks a retry after nonzero travel. The prior
full writer opening counts (two scheduled and two combat states versus
zero) and enemy-2 acoustic failure (raw true versus pruned false) and separate full-reader
`/payload/owners/motion/profiles` equality failure remain open. No original
assertion was relaxed. No new full writer or whole-owner pass claimed.

Short runs used isolated APPDATA, LOCALAPPDATA and logs, console Godot
4.7.2 stable ed1daf0bf, `--path main_project -s res://tests/npc_<case>_cases.gd`
with `--headless` only for headless. Final runs also used `--quit-after 120`
and required a passing suite record. IDs follow `pipe-<case>-<mode>-`.

| Case | Each | Headless | Rendered |
| --- | ---: | --- | --- |
| movement_pipeline | 30 | c422075d177a4ebfbd243c67f03503d3 | 55356691822940608e199721b9079274 |
| fragment_context | 33 | 37117b9f406747b8b0c374432ce3ffb1 | ee7620f2b0f84dff8bec50df41953b98 |
| decision_timing | 15 | 567ed6b9c5404f418a54a0c32b8f10f9 | 7820797c43c743d795a9c045ea18c306 |
| runtime_read | 67 | 374221351e934277a638ad1eb936ec4b | d984186d871e4d42848f5e88cc75d4fd |
| relevance | 133 | 3eaabbf6695f46a6aad3a377e3fd46c9 | a38354e1ef3d4c98a4ad1a2bac2da2bd |
| direct_motion | 34 | 20744f2f1a3c4d6490e477d3b01e41e6 | a30994e7368f4099bb4e2abfba644acb |
| motion_admission | 21 | c3933419042c4cda83dc663e8e92aefe | bf5e852f5f5b41d59d472c74fc9b8f59 |

The short pipeline uses controlled current records, actual M2, CHAR, NPC,
WORLD, ITEM, LOC and MOVE code and a native floor. It compares the full
direct result with inherited provider dispatch, exercises three fragments,
current occupancy with a second actor, waiting and exact deadlines, changed
settings, target and mode, current permissions and late force, invalid body,
owner rejection, callback invalidation, malformed context and interrupted
hazard acknowledgment. The independent physical cases include a real thin
wall, safe partial travel, blocked follow-up, both bounds, pose publication
and exactly-once release. Controlled hazards are no claim of a stock hazard
provider. Automated input only.

The study root `pipe-study-f96d7442cc954af7a8d48f37c41e115d` records
all 25 exact short roots and log hashes in `short-roots.json`, drivers,
counter inputs and statistics. The qualification comparison uses just
the qualification lines in the development bench logs 596587296fa947a1afc4a373ab8ddf9c
and c95f780432b44be980c521540ebc60d7. Both loop labels in that driver
refer to the same build within a run. The earlier exploratory provider
comparison used different idle dispatch and is excluded.
The pre-edit fragment smoke passed 33.
The old timing fixture lacked the spell service, stalling
`pipe-decision_timing-headless-cfda3cd50ff94a838a5cdd8e785452a9`.
Its repaired mock adds a live spell override assertion. A duplicate local
in the new reader prevented parsing in `ph-population-headless-6cbcacafd4b1497290e8bb22b16cf554`.
Both failed processes were stopped. Syntax and subsequent checks passed.
The failed reader's ten isolated files were archived and verified before
removal. Successful population runs used direct compaction. Short roots
contain logs only. No copied projects or historical inventory. Headless
logs include the sandbox certificate-store warning allowed by the launcher.

Changed file SHA-256 prefixes under `main_project/` are
`scripts/npc/movement.gd` e0cc374e520feb86,
`scripts/session/m2_encounter_facts.gd` e5762e55ab1d8198,
`scripts/move/actor_placement.gd` 13cdce8cd3c9f5aa,
`tests/npc_movement_pipeline_cases.gd` 0f61f9d88ac5f4d6,
`tests/npc_decision_timing_cases.gd` a0d75bab5e41eb12 and
`tests/ph_population_relevance_cases.gd` 270d1d80f14e7d6d.
Each population manifest pins its source and fixture. Console c8f0a6bc45a19b33,
classic manifest cc94fd2116ccd2c6, movement JSON 9e342cb7a691780a,
relevance JSON 0d8262fa2c221252. Documentation includes this ledger, the
movement contract, [IMP-020](../tasks/IMP-020.md) and [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

## Player review and limits

Enter Privateer's Hold normally, draw the rats into a corridor, turn a
corner and listen for pursuit. Pause and resume beside a blocked doorway.
Return to sight and check turning, spacing and resumed travel. Save when
settled at full height, return to title and load. Look for any extra
step or turn on resumption.

Prior IMP-020 acceptance stands. Human review, PH, full-entry, native
owner and IMP-024/M2 joint gates remain open. Comprehensive verification,
broad sweeps and Windows exports remain **deferred, awaiting explicit user
instruction and authorization**.
