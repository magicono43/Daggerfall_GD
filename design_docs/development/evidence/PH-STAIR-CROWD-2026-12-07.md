# Large-stair crowd investigation — 2026-12-07

## Scope and identity

The user requested four and five rats pursuing the real player on Privateer's
Hold's large stairs, investigation and behavior-preserving performance repairs,
with focused checks. Started **16:07:51 EST** on clean HEAD
`72f937f09d99344d811acad1a703263507a00cbf`. Applied implement-increment.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, complete
current adapters and the actual five-block dungeon. Changes remain uncommitted.
Classic, DFU reference and base inputs remained read-only.
Focused pass finished **2026-12-07 17:47:44 EST**. Sustained five-rat 60 FPS remains
unresolved; implementation/measurement limits below are retained for review.

## Investigation and implementation

The inherited six-second ascent was not a reliable sustained crowd benchmark.
Rats could lose sight beyond the crest and face their previous clue; parking the
player to wait also let front actors screen rear actors. Those failed courses are
diagnostics, not valid FPS comparisons. A close initial landing also allowed the
real enemies to kill the player; it was discarded. No readiness/climb assertion
was weakened to turn those runs into passes.

The maintained stair course now uses stock review armour through the ordinary
outfit/equipment handlers and repeated up/down flights on the real source stairs.
Inputs run before the normal physics update at physics cadence, so a slow draw
does not itself slow the test driver. Enemy stats, population, physics frequency,
AI settings, sight, decision clocks and collision geometry remain unchanged.
The forty-second course requires four route waypoints, every rat gaining over
3 m at its peak, at least 300 actually moving physics ticks per rat, pursuit in
at least 90% of updates, legal final capsule volumes and no recovery hold.
Peak height is appropriate for a course that also descends; final positions,
total travel/moving ticks and a 1,200-tick physical trace are retained separately.
This is an authored density/route fixture, not a claim to reproduce the user's
exact mouse inputs or vanilla spawn distribution.

NPC MOVE exposed a real stair-contact defect. A downward native motion test can
include a tiny sideways recovery at a finite tread. Generic slide cancellation
removed that component, sometimes leaving a committed pose that the unchanged
full-volume admission rejected on the following tick. This caused repeated
blocked/detour work or a stuck pursuer. The motor now retains the native vector
only when cancelling a downward recovery would fail that same volume check.
No collision tolerance, step/slope limit, AI choice or speed was widened. This
corrects erroneous stuck cases, so exact old/new stair-pose equality is not a
claimed property of this repair. Ordinary native movement agreement and deep
overlap rejection remain independently checked.

Each synchronous NPC segment also allocates one native motion-parameter/result
pair and reuses it for its sweeps. Native calls overwrite the result. Both objects
are released at the segment's end, including rejection, with an outer pair restored
for reentrant controlled compositions. Independent standalone queries still
allocate their own pair. Returned plans contain detached vectors/results, not a
reference to scratch state. No contact, authorization, velocity or floor cache
survives between movement operations; nothing new enters native SAVE.

An isolated interleaved ABBA micro-measurement of 8,000 identical mixed
flat/step/stationary queries per implementation recorded 631,828 us without
scratch reuse and 596,338 us with reuse (5.6% less query time, identical plans).
That is a small saving, not a claim of a corresponding whole-frame speedup.

The return descent exposed a second correctness gap: player airborne sweeps
used the native snapshot while grounded MOVE already checked current registered
NPC capsules. A held failure contained actual player/NPC overlap (rather than
static stair contact). MOVE now finds the earliest obstruction in its current
capsule registry for an air corridor, refines only blocked corridors with a
bounded search, derives the physical capsule contact normal, and combines it
with the existing native static sweep/backoff. Both static geometry and current
occupancy qualify a shortened committed prefix. Initial embedding still fails;
there is no overlap escape, teleport or enlarged tolerance. The current-contact
result is released immediately. Existing native-only controlled/legacy providers
without this optional projection retain their old path. The real composition
uses the complete MOVE registry. No air/ground speed, gravity, input, tactical
or decision-frequency policy changes.

The unsupported ground-to-air departure prefix now checks the same current
registry before committing or declaring a walk-off. A blocked fragment remains
an ordinary actor collision rather than creating an embedded departure pose.

LOC `ground_surface` rejects a collision shape without connector metadata before
resolving the full layout. A positive grant still validates the live ticket,
binding, physical shape/root, source face and transform. Ordinary floors gain no
new permission. The regression checks both the skipped negative read and retained
positive/stale/moved-shape checks.

The rendering investigation retains an explicit world-drawing isolation switch
in the **test launcher only**. Disabling world drawing is diagnostic evidence,
not a shipping performance setting or visual-quality reduction. A prototype
moved triangle-constant source dimensions/regions into the vertex stage. All
eight multi-binding controlled images and a real 365-material, 746,496-pixel
dungeon image remained identical, but the measured four-rat run worsened rather
than demonstrating a speed gain. The prototype was discarded and the original
production shaders restored. Stronger multi-binding image coverage is retained.

## Focused measurements and checks

Final measurements, exact source identities and verification results are recorded
in `main_project/tests/.runs/ph-stair-pursuit-dev/verification.json`. The matched
Debug comparison deliberately retains its existing **60 FPS CLI cap and VSync**.
The actual project default was independently observed as max_fps=0, physics=60 Hz,
low_processor_usage=false. `-ProductionFramePacing` is a test-only diagnostic
switch that omits the extra CLI cap; it changes no game/project preference.
Uncapped-route trials did not qualify consistently: some overshot the finite stair
edge or lost pursuit, while an uncapped five-rat run passed at 40.7 FPS. Neither
the alternate steering experiment nor those failures are presented as a matched
production-pacing qualification. The reproducible capped course is retained.

| Latest matched forty-second Debug course | Four rats | Five rats |
| --- | ---: | ---: |
| Average FPS | 57.49 | 41.89 |
| Average frame, ms | 17.39 | 23.87 |
| 95th percentile frame, ms | 24.27 | 35.66 |
| Whole measured physics update, ms | 12.74 | 13.64 |
| NPC movement phase, ms | 3.23 | 3.57 |
| Sensing/scheduling phase, ms | 3.06 | 3.42 |
| Enemy combat phase, ms | 1.44 | 1.67 |
| World viewport GPU, ms | 10.01 | 12.07 |
| Rendered intervals / physics updates | 2,295 / 2,400 | 1,672 / 2,401 |

These are scene/phase totals, not per-rat costs. GPU timing is separate and can
overlap CPU work; it cannot simply be added to physics time. Both courses pass
88 assertions, including actual sustained movement/pursuit, peak climbing,
current full capsule clearance, original resident population and no recovery
hold. Four rats are close on average but miss a consistent 16.7 ms/60 FPS budget;
five remain clearly unsatisfactory. Earlier valid capped runs varied (including
47.8 FPS for four and 37.8 FPS for five). There is **no demonstrated large
whole-scene FPS improvement** to claim from these repairs. The clean before/after
performance result is the small query microbenchmark above; invalid early courses
do not establish a whole-course original baseline.

Shipping changes are in `main_project/scripts/move/npc_kinematic_motor.gd`,
`actor_placement.gd`, `placement_authority.gd`, and
`main_project/scripts/loc/dungeon_assembly.gd`. Maintained checks/diagnostics are
in `tests/npc_stair_settlement_cases.gd`, `air_current_occupancy_cases.gd`,
`ph_pursuit_crowd_cases.gd`, `ph_rat_frame_cases.gd`,
`world_shader_specialization_cases.gd`, and `tools/verify_ph_population.ps1`
(all under `main_project/`). The movement contract, IMP-020/024 progress notes
and cleanup ledger link this evidence. No production shader or project-setting
change remains.

Final run roots:

- Four: `ph-population-rendered-f056e948b23f4161b9bd132dc2730491`.
- Five: `ph-population-rendered-8c3ed709f3c64989a3921dcb783bf3e7`.
- Final fixed-tick witness: `ph-population-rendered-ebc8547dc2b84681abaeda56f87a868d`.
- Original fixed-tick baseline: `ph-population-rendered-dfb649c4f84c4700a5ac2f11da91b5dc`.

The earlier matched world-drawing isolation (before the final collision repairs)
recorded 43.1 FPS with drawing and 50.6 without it. This is diagnostic evidence
that world rendering contributes, while CPU work also prevents an easy 60 FPS
result; it is not a shipping quality reduction. Remaining measured CPU cost is
spread across NPC movement/perception, combat and player terrain movement rather
than one newly demonstrated runaway solver. Larger owner-query/motor work and
further native/graphics profiling remain follow-up work; this pass does not
establish satisfactory stair-crowd performance.

| Focused check | Result / freshness |
| --- | --- |
| Native motion agreement, repeated stairs, deep-contact rejection, scoped scratch, connector grants and current occupancy | 302 assertions across seven independent headless/rendered maintained suites; logs and hashes in `focused-results.json`. |
| Same-packet airborne/departure occupancy, standing and crouched bodies, relocation and retirement | 16 assertions per mode, including a deliberately absent native NPC snapshot; clean disposal and no leaked resources. |
| Real four/five-rat courses | 88 assertions each; final runtime/data/engine input hashes audited against the current files. |
| Fixed-tick gameplay/activity/sprites | 720 ticks, identical gameplay/RNG trace and settled activity state, 25,200 independent native sprite-property comparisons. |
| Shader experiment | Eight exact multi-binding images plus the exact 365-material dungeon image; prototype discarded and original shader bytes restored. |
| Source review | `git diff --check` clean; changes remain uncommitted. |

The final witness's production inputs remain current. Later changes are confined
to inactive natural-frame driving/error-reporting and the launcher's natural-frame
pacing branch; the fixed kiting path still delegates immediately and retains its
60 FPS cap. That scoped reuse is explicit in the identity audit. Gameplay trace
SHA-256 remains `83CD464B81205CD032E1F814F458B5A738B28E8B70D381FFAFC052735EC4D68E`;
activity remains `F7E366CA6726BCEB5585B7AFC22371665E45A1323995DF78E8DCBD19B6A317EA`.
Failed/interrupted and alternate-route runs remain explicit failures in the ledger
and are excluded from passing performance comparisons.

All 37 exact owned inactive roots were compacted/verified after their jobs exited
and ordinary engine/decoder inventory was empty: 628 disposable files /
38,878,429 logical bytes removed, 406 archived input members and 901 retained
evidence hashes verified. Transparent compression preserves exact bytes/paths
for 333,534,040 logical bytes of JSON evidence. Original failure reports, source
snapshots, unique recovery/mod inputs and necessary captures remain. Earlier and
final development-cache receipts are both retained. No copied project/export,
external data, player storage or unrelated run root was removed.

## Limits and deferred gates

The fixed-tick flat five-rat witness separately checks gameplay/RNG/activity and
native sprite properties. Natural scheduling and the deliberate stair-contact
repair do not establish exact old/new stair trajectory equivalence. The source
stair course also exposed the player airborne/current-occupancy gap described
above; affected runs are failures, with contact/margin/occupancy diagnostics
retained. Final repair results are recorded below rather than hidden by an FPS
average taken while simulation is paused.

Comprehensive project/feature verification, the broader population/native SAVE
writer/cold-reader and cross-owner matrices, Windows debug/release exports and
release-build comparisons remain **deferred, awaiting explicit user instruction
and authorization**. No IMP, PH, joint gate or milestone acceptance changes.
