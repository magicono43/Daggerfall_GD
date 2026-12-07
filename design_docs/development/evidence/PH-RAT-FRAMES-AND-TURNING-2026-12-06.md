# Rat frame cost and target-facing follow-up — 2026-12-06

Started **22:12:47 EST (UTC−05:00)** from clean user-committed HEAD
`bb0e4a89b0aacc3ffc2282720a922bc9f8566635`. The user measured 59–60 FPS with one
enemy, 31–35 with the room's two rats and recovery after killing one. They also
observed the drop while looking away and while the rats were separated. During
this investigation they requested closer DFU target-facing behavior. Applied
`diagnose-regression`, `implement-increment`, `trace-dfu-behavior` and a focused
turning mod-support review. No commits, exports or comprehensive checks authorized.

Godot 4.7.2 stable official `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630,
complete current adapter composition. Classic/reference data stayed read-only;
all tests used disposable storage. Roots below are in `main_project/tests/.runs/`.

## Frame-drop investigation

`ph_rat_frame_cases.gd` reuses the user-confirmed source room, two original rats,
guarded player-only landing and four-metre running circles. It enables normal
engine physics/process scheduling: no forced one-update-per-draw pacing or
per-tick state serialization during timing. Three seconds warm up, then twelve
seconds record draw intervals, engine FPS, physics steps per draw, script phases,
current pursuit/separation and renderer timing. One-rat isolation disables only
the second source through DATA, preserving other residents. Each case confirms
actual travel, active pursuit, readiness and no technical recovery hold. Jobs
ran without competing engines/decoders; the built-in function profiler was a
separate diagnostic, excluded from performance claims.

| Same source-room course | Mean drawn FPS | Physics steps per draw | Root |
| --- | ---: | --- | --- |
| Original one rat | 60.015 | all sampled draws one | `ph-population-rendered-8505bcf38142477388b613cacba4c75b` |
| Original two rats | 32.852 | 73 draws one, 315 two, 5 three | `ph-population-rendered-d1bbab8e00c746daae7f07e319bbf0f5` |
| Two rats, all enemy sprites hidden | 32.816 | 67 one, 326 two | `ph-population-rendered-b9036a2ce77440a68a8f107b137b6c63` |
| Performance changes, previous instant facing | 48.500 | 443 one, 138 two | `ph-population-rendered-6b50f61872c1449f86d88ca86c3214fa` |
| Performance changes plus requested stepped facing | 53.416 | 561 one, 79 two | `ph-population-rendered-cc46f1830d01452d866d0b6eb4bc82c0` |
| Final-source stepped-facing repeat | 52.912 | 549 one, 85 two | `ph-population-rendered-e8dd4a6ca0c7402e865aeb621ccb99b0` |
| Final-source one rat | 59.765 | 713 one, 3 two | `ph-population-rendered-985375b64f0141d08335deb9f6bced2c` |

FPS is drawn-frame count divided by the measured real draw interval. Engine FPS
readings have their own sample window; do not interchange their mean with that
calculation. Final repeat engine samples span 48–60 FPS. These are bounded room
measurements, **not established steady 60 FPS** or a project performance budget.
Natural input/render timing varies between runs. Separate fixed-tick witnesses
below establish unchanged gameplay for the performance-only path.

The baseline's script physics update averages 12.96 ms, while idle/process work
averages another 3.19 ms per draw, before the remaining engine/render work.
Most draws consequently contain two physics updates to keep the 60 Hz simulation
current. That amplifies a few additional milliseconds into the observed large
FPS drop. The former [fixed-tick cost course](PH-RAT-KITING-2026-12-06.md) deliberately
forced one update per draw and could not measure this effect. This is a normal
catch-up mechanism exposed by excessive combined frame cost, not evidence of
an engine bug or a quadratic same-target loop. One/two schedules remain exactly
one/two active actors, rather than waking the entire dungeon.

Hiding the sprites changes almost nothing, ruling out drawing the rats as the
main cause in this reproduction. Disabling all world drawing in a separate
diagnostic raises the repaired course to about 50.6 FPS while leaving simulation
active (`ph-population-rendered-e0056833aa394c56ab95630b0e3f512f`); scene rendering
still shares the frame budget. That artificial blank-world case is not an adopted
setting or evidence of playable 60 FPS. Lowering the physics rate, dropping
updates, changing collision stride and freezing pursuit were not used.

## Bounded performance repairs

- CORE retains one detached read-only view of its eight scalar state fields until
  `_commit` invalidates it before publication callbacks. Old views stay immutable.
  CHAR's hot actor check uses equivalent `session_matches` without copying state.
- LOC exposes fresh activation-only queries for passive loot/corpse targets.
  Player ground checks use existing narrow geometry context. Legacy provider
  fallbacks and current session/content/geometry fences remain.
- The first NPC traversal fragment reuses the context just read across local
  bookkeeping/pure pose access. Subsequent fragments and pre-commit checks refresh
  after handoffs. Full-height NPCs no longer request a redundant full-height resize.
- Decorative billboard bindings prepare cumulative Float64 timing and stable phase
  once, using the unchanged presentation clock. Frame data/independent geometry
  submit on frame changes; camera/up bases share the current render invocation.
- Enemy presentation avoids unchanged texture/size/pivot/mirror submissions and
  unchanged sole assignments. Debug capsule geometry updates when its overlay is
  visible. Current poses, animation clocks, direction selection and cues remain.

These are current projections/derived binding caches, not histories. They release
at CORE publication, content/binding replacement or retirement as documented in
the [session interface](../../../main_project/scripts/session/README.md),
[world presentation](../../../main_project/scripts/av/WORLD_PRESENTATION.md) and
[enemy presentation contract](../ENEMY_PRESENTATION_CONTRACT.md).

## Target-facing source trace and requested change

Pinned read-only DFU 1.1.1 CVE reference, MIT attribution retained:

- `Assets/Scripts/Game/EnemyMotor.cs:155`: motor logic runs in `FixedUpdate`.
  `AttemptMove:881` tests a 5.625° yaw tolerance; stationary target-looking branches
  use 22.5°. `TurnToTarget:1348` uses `Vector3.RotateTowards`, at most 20° when
  `GameManager.ClassicUpdate` is true. It is not an instantaneous aim assignment.
- `Assets/Scripts/Game/GameManager.cs:42,489`: classic timer threshold is 0.0625 s,
  advanced in physics and reset to zero. Pinned `ProjectSettings/TimeManager.asset`
  uses a 0.02 s fixed timestep, so that threshold is normally reached every four
  ticks (0.08 s). No script override of `fixedDeltaTime` was found in the scoped trace.
- `Assets/Scripts/Internal/DaggerfallMobileUnit.cs:143,315`: billboard orientation
  is selected every rendered `Update`, using parent forward versus camera position
  and eight 45° sectors. Physical turning lag exposes the non-front views.

Our previous `_tactic` recalculated desired target direction per physics fragment,
then MOVE immediately assigned that basis. The new RULE step limits horizontal
physical turning using DATA's optional `turning` policy: 62.5 ms eligible windows,
20° maximum per crossed window, 5.625° moving /22.5° idle tolerance. Our existing
60 Hz eligible clock retains absolute phase rather than reproducing DFU's timer
reset/50 Hz quantization. Existing translation, blocked-wait, attack-hold and
classic/enhanced movement decisions remain; this is not a complete DFU motor port.

AV continues selecting directions every draw. The real room records bounded
20° turns and non-front direction selections during strafing (the initial stock
run includes sectors 1, 2 and 3). Turning math was not identified as the primary
performance cost; do not attribute the complete FPS gain to that mechanic.

## Modding and native continuation

`npc.movement:profiles` / `npc-movement-v1` accepts optional `turning` fields:
`mode`, `interval_ns`, `step_degrees`, `moving_tolerance_degrees`,
`idle_tolerance_degrees`. DATA supplies explicit documented defaults when absent;
MOVE never contains duplicate stock turn values. Nested patches preserve prior
authored fields. Strict ranges/types/unknown-field checks reject malformed policy.
An explicit instant opt-out restores the prior heading behavior:

```json
{"domain":"npc.movement","path":"profiles","operation":"patch","entries":[
  {"id":"stock","value":{"turning":{"mode":"instant"}}},
  {"id":"door-capable","value":{"turning":{"mode":"instant"}}}
]}
```

The real package/loose course `ph-population-rendered-6247b317c37c4933b00e56383d25eda2`
passes **78 assertions**: invalid zero step rejects atomic publication; repaired
managed 10° step publishes; loose 50 ms interval overrides managed 125 ms without
discarding its step; actual MOVE turns are nonzero and bounded by 10°. This is
focused turning support, not an arbitrary mod-runtime qualification.

Existing saved physical heading, `s.forward` and movement `elapsed` determine turn
continuation. Only windows crossed by the current fragment apply; no sleep/pause/
offline turns replay. No new native state field/schema/history or migration is
introduced. Raw legacy profiles remain unchanged when the optional block is absent,
so normal definition comparison remains exact. Authored blocks are fingerprinted
normally. The native vector/plain codec preserves heading/clock and next-turn phase.

## Focused verification and evidence limits

`ph-population-rendered-f59c4e4400b74912921ac0eb13ded750` passes **76 assertions**
with the explicit instant opt-out. Its complete 720-tick movement/sensing/COMBAT/
RNG trace and settled pools/activity/practice/RNG equal the pre-turn reference
`ph-population-rendered-cc43e95736774c2cad427a88a90a522d`, itself exact to the
original [rat-course baseline](PH-RAT-KITING-2026-12-06.md). Additionally, actual
native Sprite3D fields agree with the former unconditional renderer calculations
in 23,040 same-frame comparisons. This verifies the performance changes separately from
the newly authorized heading difference.

New `frame_pipeline_cases.gd`: **16 checks /594 timing comparisons** for immutable
CORE view publication, old-view detachment, retirement identity, decorative
static/variable timing and current activation/fallback. New `npc_turning_cases.gd`:
**32 checks** for validation, partial precedence, opt-out, bounded steps/deadbands,
fast-strafe non-front selection, no repeated/missed turns and native codec phase.
Current adjacent units pass: query lifetime/geometry 24, feedback/contact 57,
relevance/pursuit 74, visual invalidation 17 and attack/activity boundaries 16.

The prototype cross-process visual hash failed in
`ph-population-rendered-e4099a977a364ac5a33f7fdeb653f48e` and an identical-production
repeat `ph-population-rendered-a32f302035464b3da630beb828e7649d`. Their gameplay and
activity comparisons pass. Pre-draw sampling did not control real-time camera/
render interpolation; it was replaced by a same-frame comparison against the
former native-property calculations. Original failures remain, not counted green.
Likewise the profiled diagnostic `ph-population-rendered-14727354372649bdae9fe80385510527`
fails the >100-rendered-sample criterion under observer overhead; its function
capture is diagnostic only. No performance assertion was relaxed for profiling.
The initial CORE unit's incomplete fixture disposal was corrected through the
normal `dispose` interface; final logs have no leak/resource errors.

The final stock-facing real skeleton/death/corpse/depletion/save course passes
**316 rendered assertions** in `ph-population-rendered-564aab4aa11e4efebdee774495487c5a`.
Independent cold native readers pass **230 assertions each**:
`ph-population-headless-463fcbd02e5b419a86df0626108d53b6` reads the pre-turn supported
writer `ph-population-rendered-b9235a7d12284c3daf9f885c257140da`, and
`ph-population-headless-8265130f4a2344f2a0b773ad23553be5` reads the new writer above.
These establish the checked native boundaries, including legacy raw-profile
compatibility; they do not certify unsupported historic save schemas.

The final one-rat natural course passes 71 assertions at 59.765 drawn FPS, with
engine samples 58–60. Final-source two-rat checks also pass 71 assertions; its
52.912 FPS is an improvement, with a remaining performance gap. This delivery is
implemented and targeted-verified, pending the user's physical playtest/review.

`ph-rat-frames-dev/final-verification.json` checks all seven final integration
identities against 478 current runtime inputs, all 236 unit assertions, 58 classic
source hashes and four pinned DFU files. The two failed visual negative controls
have identical hashes for all 354 production scripts. See `measurements.json`
for the exact natural timing ledger and `owned-roots.json` for the 21 new roots;
the reused older writer/reference roots were protected from cleanup.

After all launchers returned and ordinary engine/decoder inventory was empty,
verified archives and containment/no-reparse checks guarded removal of 320
disposable files /23,591,686 logical bytes. Independently checked 185 recovery
members and retained 445 evidence hashes. Reports, original failures, unique
inputs and captures remain; no copied project/export, external data or player
storage changed. Allocated disk savings are unmeasured.

The earlier unidentified skeletal-warrior message remains open. Comprehensive
feature/project checks, broad regressions/stress/platform matrices and Windows
debug/release exports remain **deferred, awaiting explicit user instruction and
authorization**. No parent/PH/milestone or human acceptance changes.

Completed this bounded implementation/check session **23:25:36 EST
(UTC−05:00), 2026-12-06**, elapsed **1 h 12 min 49 s**. Changes remain
uncommitted. `git diff --check` passes; the remaining FPS gap and deferred gates
above remain open.

## Remaining-cost / enhanced-AI comparison — follow-up analysis

Read-only runtime/source investigation, **23:40:56–23:42:49 EST, 2026-12-06**.
No further gameplay implementation, benchmark rerun, comprehensive checks or
exports. Reused the final identified natural-course observations above.

| Mean measured script phase, ms per physics update | One rat | Two rats |
| --- | ---: | ---: |
| Entire physics callback interval | 9.254 | 12.051 |
| NPC movement | 1.989 | 4.045 |
| Sensing including relevance scheduling | 2.406 | 3.190 |
| Enemy combat | 0.285 | 0.723 |

The named phases are contained in the whole callback figure, not additional
costs. The process callback interval is about 2.78 ms per draw in both cases.
The two-rat course has 85 of 634 draws with two physics updates. Its draw mean is
18.899 ms and p95 29.337 ms. WorldTarget GPU timing averages 10.346 ms (one rat
9.011 ms); CPU/GPU measurements overlap and must not simply be added together.
Neither the older heavily instrumented function capture nor its call counts
establish a current per-function cost. They guide investigation only.

Concrete behavior-preserving candidates from current source:

- `npc/movement.gd:396,442` plans a full route, then
  `move/actor_placement.gd:461` probes it again for commitment. A MOVE-owned,
  short-lived checked result could avoid duplicate kernel work only when pose,
  occupancy, geometry, shape, policy and scope remain valid after every intervening
  provider handoff. Any possible mutation requires fresh checking. This is a
  candidate, not a measured saving or permission to remove commitment fences.
- Sensing repeatedly reads current actor/target/relationship and encounter
  context, including WORLD/ITEM proofs. Narrow detached scalar projections and
  sharing inside callback-free validated scopes could reduce dictionary copying
  and repeated owner reads. Different observers still need different sight rays;
  a common target does not make their visibility interchangeable.
- Query-local support results currently return recursive dictionary copies.
  Internal immutable/scalar representation and fewer temporary physics-query
  objects merit measurement while preserving the same full-capsule, centre,
  footprint, stair/edge and live-occupancy decisions. No broad cross-frame floor
  cache or relaxed collision stride is justified by this analysis.

DFU's pinned enhanced motor remains a per-physics-tick motor (`EnemyMotor:155`).
It calls obstacle capsule casts/fall rays and Unity's CharacterController.Move
(`AttemptMove:882`, `ObstacleCheck:1140`, `FallCheck:1204`). It does not perform
our complete player-grade support route twice in GDScript. Senses' current LOS/
detection branch runs under ClassicUpdate (`EnemySenses:312`), with target
prediction threshold 62.5 ms; target selection has an additional timer. This
supports separating perception cadence from continuous movement. DFU's retreat
evaluation and strafing retain decisions on roughly one-to-two-second timers
(`EnemyMotor:639,1225`); state-change padding is 0.2–0.8 seconds (`:1316`). These
timers do not suspend an already continuing pursuit. Enhanced pursuit can move
while turning when the target is visible (`AttemptMove:899`).

Our current candidate reassessment timer is 62.5 ms, but current-target geometry
and observations still run every eligible physics update (`sensing.gd:387–404`).
Our maneuver choices already persist for one-to-two seconds (`movement.gd:246`).
Thus another broad tactical delay alone would not remove the main running-circle
cost. The closest modest behavioral change is DFU-cadenced sight/prediction while
keeping ordinary movement/collision/attack clocks continuous. This changes
occlusion/reacquisition latency and requires explicit sample age/freshness,
prediction, pursuit expiry and death/relationship invalidation semantics. Held
samples must not masquerade as new detections or grant hidden live target facts.

A larger behavioral alternative is a lean NPC-specific traversal policy based on
engine collision motion plus bounded obstacle/fall/step checks, retaining
enhanced retreat/strafe, doors and solid actor collision. It could reduce the
largest movement workload, but alters ledge/stair/narrow-passage outcomes and
requires focused qualification there. Exact DFU character-controller parity or
any FPS gain is unproven. Recommended order: duplicate-work/current-read repairs,
then DFU-like perception cadence if authorized, then assess a leaner NPC motor if
still needed. Keep all gameplay policy replaceable through DATA/mod interfaces.
