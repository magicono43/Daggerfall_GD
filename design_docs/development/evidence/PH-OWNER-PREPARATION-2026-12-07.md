# Operation-local owner preparation — 2026-12-07

## Scope and identity

User-authorized deeper consolidation of repeated owner validation/data preparation
without gameplay or mod-support changes, with focused checks and four/five-rat
large-stair comparisons. Started **18:31:45 EST**, clean HEAD
`37f1d2584d0b65b42f8e59d1e9789b7cdae1ccf4`. Applied implement-increment.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630; full current
adapter composition and actual five-block Privateer's Hold. Classic/reference/
base inputs remain read-only. Changes remain uncommitted.
Focused pass completed **2026-12-07 19:01 EST**, approximately thirty minutes.

## Implemented boundaries

MOVE prepares one validated current context for a synchronous movement attempt.
Stock LOC resolves activation, borrowed physics space and compact environmental
bounds in one `_view` call. MOVE consumes those bounds and reads the actual stock
player capsule in the same space, checking its scope/ticket/native world again.
The same native solver, swept capsules, current occupancy, full-path bounds,
sequence/retry rules and commitment remain. Independent probes and retries admit
afresh; nothing is kept as a frame-wide authorization or saved record.

The pure perception batch now supplies each observer's current CHAR/NPC read to
both policy preparation and eligibility. The existing provider/formula epoch and
geometry fences discard preparation before later consumers after a callback.
Broader domains and ordinary independent pairs keep fresh reads. The shared map
is owned only by that invocation; it has no native continuation representation.

LOC also validates layout, space and endpoints once for the visual/acoustic
channels of a single observation. Required rays still run against actual physics.
Ranges, cone, occlusion, closed-door acoustic exclusion, Stealth opportunities,
hearing precedence, raw diagnostic rays, RNG and decision clocks are unchanged.

`prepared_actor_queries()` is a pure implementation capability, not a preference.
The stock dungeon/location scripts qualify; existing derived LOC implementations
keep their individual override dispatch by default. A replacement may explicitly
implement the combined contract. Custom player pose providers retain their old
method dispatch. Existing DATA profiles/ranges/bounds/override precedence remain
authoritative. Legacy environment handoffs still refresh admission before motion.
No collision geometry, pursuit/attack behavior, frequency, visual quality or SAVE
schema changes are introduced. Contexts release on success, rejection or retry
return; no processing history, cross-callback grant or permanent receipt is added.

Production changes are in `main_project/scripts/loc/dungeon_assembly.gd`,
`scripts/move/actor_placement.gd`, `scripts/move/placement_authority.gd` and
`scripts/npc/sensing.gd` (the latter three also under `main_project/`). Maintained
test changes are `tests/npc_prepared_query_cases.gd` (new),
`tests/npc_crowd_read_cases.gd`, `tests/npc_direct_motion_cases.gd` and
`tests/npc_motion_admission_cases.gd`. NPC movement/sensing contracts, IMP-020/024
progress and the cleanup ledger link this evidence. No task/parent status changed.

## Focused evidence

Working evidence is under `main_project/tests/.runs/ph-owner-preparation-dev/`.
`focused-results.json` records 822 passing assertions across eleven directly
affected suites in independent headless/rendered commands. The new maintained
`npc_prepared_query_cases.gd` uses real MOVE/native geometry with controlled
CORE grants and LOC generation. It checks three ordinary LOC resolutions versus
one prepared resolution, identical movement results, fresh retry/gate/grant/
activation/bounds rejection, custom-player and inherited-LOC dispatch, and sixteen
exact channel combinations including a registered closed acoustic door.

The maintained crowd-read check now exercises preparation plus eligibility and
asserts one observer validation instead of two while preserving complete sensory
state. Existing callback invalidation, changed physical target pose, malformed
provider results, legacy environment retirement, native placement, exact retries,
stair settling and relevance cases remain passing. These are bounded controlled
boundary checks, not a broad gameplay/mod/SAVE qualification.

The actual fixed 720-tick five-rat gameplay/RNG/activity witness passed against
the fresh before baseline, including 25,200 independent native sprite-property
comparisons. A final source-identity audit and natural-frame stair measurements
are recorded with the finished measurement ledger below.

## Large-stair measurements

Matched forty-second Debug courses retain the existing 60 FPS CLI cap, VSync,
60 Hz physics, complete adapter/resident composition, stock armour and source
stairs. No competing demanding job ran during each measurement. The established
gates require sustained pursuit, all rats climbing over 3 m, at least 300 moving
ticks per rat, a completed route, legal final capsules and no recovery hold.

| Latest qualified course | Four before | Four after | Five before | Five after |
| --- | ---: | ---: | ---: | ---: |
| Average FPS | 41.30 | 44.69 | 28.52 | 32.55 |
| Average frame, ms | 24.21 | 22.38 | 35.06 | 30.72 |
| 95th percentile frame, ms | 37.45 | 34.48 | 65.91 | 51.47 |
| Whole measured physics update, ms | 13.59 | 13.41 | 14.65 | 14.31 |
| NPC movement phase, ms | 3.44 | 3.40 | 4.15 | 3.81 |
| Sensing/scheduling phase, ms | 3.30 | 3.15 | 3.50 | 3.52 |
| Enemy combat phase, ms | 1.55 | 1.52 | 1.77 | 1.77 |
| World viewport GPU, ms | 11.85 | 11.55 | 11.53 | 12.11 |
| Rendered intervals / physics updates | 1,648 / 2,400 | 1,784 / 2,401 | 1,138 / 2,400 | 1,300 / 2,402 |

These are scene/phase totals, not per-enemy costs. GPU and CPU work overlap;
their times must not be added as a serial frame cost. This is a modest reduction
in aggregate CPU cost, not a cure for the stair crowd. Natural-frame trajectories
and pacing vary. The FPS difference alone does not isolate the optimization:
earlier valid post-change courses measured 42.57/32.41 FPS, while the previous
session's unchanged-code results were higher still. Sensing did not improve in
every natural run. A consistent 60 FPS remains unestablished for either density.

One final five-rat repeat (`ph-population-rendered-974b092d5979456bbbbe62082c190f10`)
failed the sustained-movement gate: two actors moved for 282/294 ticks, below 300.
It passed the other checks, including peak climb/current clearance, but its FPS
is excluded. The unchanged repeat passed all 88 assertions. No movement, pursuit
or geometry assertion was weakened. This retained failure limits the course's
repeatability; it is not counted as a passing performance/behavior result.

Final qualified roots are
`ph-population-rendered-c87f26abf6834d009f237ebcb867c053` (four) and
`ph-population-rendered-93e7b39743b94bdca0e3c890cd6cc0e9` (five). Fresh baselines
are `ph-population-rendered-126796dc5180499a8605676ca9e865ac` and
`ph-population-rendered-a54de53313a84af0b92841e019649b42`. All passing/failing
owned roots, exact input identities and full phase samples remain in the ledger.

## Function profile and freshness

Both five-rat built-in debugger profile courses passed all 88 assertions. They
are diagnostic captures, excluded from headline FPS because the profiler adds
substantial overhead. Normalizing by each capture's actual physics-update count
shows fewer redundant reads: LOC `_view` about 111.2 to 100.5 calls/update,
NPC construction `operation_current` about 77.2 to 70.8, and sensing `_actor`
about 14.5 to 8.3. Observation/policy preparation still runs six scheduled actors
per interval in this real composition. Stock `actor_motion_context` is actually
used by the complete scene, rather than only the controlled fixture.

These are nested function counts, not independent additive time buckets.
The reduction verifies the intended repeated work was removed; it does not prove
that all natural-run FPS differences came from it. The function profiles, latest
source/input identities, exact witness hashes and passing/failing course results
are audited in `verification.json`.

The controlled interleaved ABBA micro-measurement uses the final owner with its
ordinary compatibility path and its prepared path over the same native body and
geometry. It is a local comparison of the consolidation, not a reconstructed
old-build benchmark. All 2,000 results are exact. Whole-scene before/after costs
above come from fresh production baseline/final runs, not this microbenchmark.
The final quiet micro-measurement recorded 187,471/181,253 us ordinary/prepared
headless and 188,918/181,711 us rendered for 1,000 operations per path: about
3.3%/3.8% less scoped operation time (roughly 6–7 us per operation). Earlier local
runs varied; this is a small saving, not a whole-frame percentage claim.

Eleven focused suites remain in scope. After final review, the new prepared-query
and legacy-admission checks were rerun for the extra-field compatibility repair;
the other nine results retain identical exercised branches (they do not supply
an extra `actor_space.environment` field). The final real courses/witness/profile
must match every guarded current runtime/input hash. No production/test course,
timing, collision or AI source was edited during an active guarded launcher.

The final witness root is
`ph-population-rendered-eb31ec10257446d9b901af03d0e4a24a`, against the fresh
`ph-population-rendered-b5a650cd2aa0467280f9a6af7d734aa7` baseline. Trace SHA-256:
`83CD464B81205CD032E1F814F458B5A738B28E8B70D381FFAFC052735EC4D68E`;
settled activity SHA-256:
`F7E366CA6726BCEB5585B7AFC22371665E45A1323995DF78E8DCBD19B6A317EA`.
All 720 ticks and 25,200 native sprite comparisons remain exact. Final four/five,
witness and profile runtime/data/engine hashes match current files; independent
baseline data identities match their corresponding final course.

All twelve exact owned inactive roots were compacted and audited after their
launchers returned and ordinary engine/decoder inventory was empty. The cleanup
verified 132 archived input members and 302 retained evidence hashes, removing
204 disposable files / 12,533,397 logical bytes. Reports, original failure, unique
inputs, source snapshots and captures remain. Large JSON evidence retains exact
bytes/paths under transparent compression (140,399,763 logical bytes; allocated
savings unmeasured). No copied project, full build or export was created. Details
are in `cleanup-verification.json`, `development-cache-cleanup.json` and
`evidence-compression.json`; source review passes `git diff --check`.

## Readiness limits

User playtest, parent/PH acceptance and joint milestone obligations remain open.
Comprehensive feature/project verification, broad mod/native SAVE integration
matrices, platform sweeps, release comparisons and Windows exports are **deferred,
awaiting explicit user instruction and authorization**. This increment establishes
only its focused checked boundaries and measured courses, not satisfactory crowd
performance or parent completion.
