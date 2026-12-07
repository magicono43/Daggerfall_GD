# NPC engine motor and timed decision preparation — 2026-12-07

## Authorized scope and identity

User authorized replacing the NPC motor as the new implementation, without a
public old/new implementation option, and DFU-inspired slower prediction and
tactical/route preparation. Behavior is awaiting user playtest. Focused checks and
before/after measurements only; comprehensive qualification and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
No parent task, PH row or milestone acceptance changes. Changes remain uncommitted.

Started 09:06:23 EST. Baseline HEAD
`cd6ba0254eba994fff571fcb711fedc8989a067e`, initially clean. Godot
4.7.2 stable `ed1daf0bf`, Windows, D3D12 Forward+, Intel UHD 630. Complete current
adapter composition and real five-block Privateer's Hold inputs are used in the
rendered comparisons, with disposable user/mod storage. Source identities and
classic/engine hashes are retained per run. Reference/classic/base inputs are
read-only. No exports, native toolchain or dependencies changed.

## Implementation and intended behavior differences

MOVE uses `npc_kinematic_motor.gd` through the existing actor binding. Native
`PhysicsServer3D.body_test_motion` supplies bounded full-capsule movements;
MOVE atomically applies the checked native path without solving it again.
Bounded slide, step-up,
down-follow and centre-floor safety checks replace the full player support solver
at every 5 cm. Pure probes cannot move actors. The actual performed path and
partial travel feed existing media/hazard delivery and retry state. Current
same-frame player/NPC occupancy, loaded/media bounds, speed, shapes, combat and
custody remain owner-controlled. Ground NPCs do not fall off unsupported ledges.
This is not a Unity CharacterController port, Godot navigation rewrite, or player
motor replacement. Step/wall/crowd footwork can differ and needs playtest.

Native queries include contact recovery. Planning matches Godot's small-recovery
slide cancellation used by actual movement, rather than equating raw `test_move`
travel with `move_and_collide`. Motion keeps its native margin; actual settled
capsules are checked for physical overlap without expanding them into a touching
wall. Continued placement uses that same physical volume and real short capsule
support. A rounded capsule may contact the next tread before its centre crosses
the riser; the centre ray can reach the preceding tread within the declared step
height. A bounded second settlement handles near-vertical tread-edge separation.
Repeated physical stair execution, pure planning and restore support have focused
coverage. No detached query shape is installed on a live body.

The actual stair mesh exposed a 35-micrometre capsule/triangle penetration at a
native safe endpoint. Continued volume accepts only unsaturated contact pairs
within min(1 mm, movement margin), retaining rejection of deep embedding. A
detached SAVE support witness is inset by this bounded precision with zero query
expansion: `cast_motion` otherwise skips the initially touching concave collider,
including its floor. Full saved capsule volume is validated independently; saved
position stays exact. Continued registry occupancy uses true rounded capsules
rather than fresh-source cylinder padding. Independent tests cover the shared
concave floor/riser, support, air, deep embedding and query purity.

The native motor can return safe partial travel and wall sliding. Such a deflected
path cannot certify a complete tactical detour, and floor settling alone cannot
count as forward progress through a door. The real door course caught both
distinctions and passed after repair.

Continuous movement observes the starting floor with a ray and requires actual
full-capsule support at the endpoint. A stationary actor retains an actual capsule
support check. Intermediate centre-floor samples protect longer proposals; the
endpoint ray belongs to final support. A flat separation within the already swept
vertical corridor needs no second native sweep; angled cap/ceiling cases retain
their checks.

The source-room run reproduced a stale-NPC query hit causing a player placement
recovery hold. Player posture and committed ground routes check current registry
capsules. A capsule volume query resolves exact owned NPC hits against their
current physical capsules, excluding a stale hit only when it is no longer an
overlap. Unknown bodies and actual walls remain solid. Only actual query hits
need this resolution; the complete registry is not rescanned for every floor
subquery. Maintained checks cover vacated/current capsule positions and walls.

The old `ground_motor` DATA selector and comparison launcher switch are removed.
Temporary source snapshots under `tests/.runs/ph-engine-pursuit-dev/comparison`
permit isolated A/B runs and are restored after each comparison. They are not a
runtime choice or committed alternative implementation.

Sensing still accepts current sight every eligible physics packet. Visual
velocity samples and a held bounded prediction are prepared on a default
62,500,000 ns interval. Consumer reads do no prediction math or new pose queries.
Sight loss ends the velocity sequence; an existing prediction may remain briefly
within its configured age/distance bounds. Newer hearing takes precedence and
reacquisition cannot infer velocity across an unseen gap.

The stock encounter fact provider opts into timed observed decision preparation.
Target level/facing/weapon facts are held for 62.5 ms, with their honest original
sample time. Own paralysis, knockback, attack movement permission, media and
collision checks remain continuous. Other providers retain the existing fresh
contract unless they explicitly opt into `npc_decision_preparation:true`.
Existing tactical choice windows remain 1–2 seconds. A usable detour is followed
for up to 0.75 seconds without first retrying the direct target route each frame
or drawing a new maneuver during the detour. Arrival, obstruction, expiry,
target/mode/layout/settings changes invalidate the applicable route/facts.

Useful DATA tuning remains optional and validated: `prediction_interval_ns` on
`npc.sensing`, `preparation_ns` and `route_ns` on `npc.movement`, each 1 ms–10 s.
Defaults resolve outside raw profiles, preserving legacy stock definition
identities. This does not add an implementation-selection setting.

## State lifetime and SAVE

NPC owns one current `track.prediction` (`position`, `sample_ns`, `method`), one
movement `preparation` (`next_ns`, `observed`) and a current `route_until` deadline.
Sensing/movement/aim consumers use the prediction; tactical movement uses the
preparation and route. Prediction releases on replacement, expiry, superseding
clue, eligibility/geometry retirement or pursuit expiry; preparation/route facts
release at their decision boundary, invalidation or actor/session retirement.
There is no history, per-frame cache, completed receipt list or offline catch-up.

Current native schemas accept these optional, strictly validated facts and retain
them through the existing owner codec. Earlier supported current-state payloads
without the additive facts remain valid and prepare fresh facts on a real tick.
Unsupported historic action-history saves gain no migration. Native definitions,
full-height/unfinished-contact boundaries and aggregate reconstruction gates
remain. SAVE does not gain flying, swimming, magical or full-navigation readiness.

## Source evidence and licensing

Pinned DFU 1.1.1 CVE snapshot (read-only), MIT: `EnemySenses.cs` prediction interval
and `FixedUpdate` consecutive-sample gating (lines 34, 249–256, 479 onward);
`EnemyMotor.cs` `GetDestination` retained detour (530 onward), continuous action
path (452–481), `FindDetour` timer (1135–1136). This separates continuous checks
from timed prediction/choices; it does not put all AI on a 16 Hz clock.

Godot API references: [motion result](https://docs.godotengine.org/en/stable/classes/class_physicstestmotionresult3d.html),
[PhysicsBody3D](https://docs.godotengine.org/en/stable/classes/class_physicsbody3d.html).
Small-recovery cancellation was adapted from upstream
[`PhysicsBody3D::move_and_collide`](https://github.com/godotengine/godot/blob/master/scene/3d/physics/physics_body_3d.cpp),
consulted 2026-12-07; target-engine focused tests qualify the adaptation rather than
assuming upstream master is the target binary. The Godot MIT copyright/permission
notice is retained in `main_project/scripts/move/GODOT_LICENSE.txt`. DFU attribution
remains in the existing NPC/rule notices. Remaining motor/owner code is authored
for this project; no source assets or reference files were changed.

## Measurements and verification ledger

Final matched flat-room runs use ordinary engine scheduling at 60 physics ticks
per second, VSync, Enhanced AI, the complete composition and 34/35 resident NPCs.
Four/five declared rats pursue the real player. The 20-second measured running
orbit follows three seconds of warmup; actual player travel is about 70.9 metres.
FPS is 1,000,000 divided by mean rendered inter-frame microseconds. Milliseconds
below are arithmetic means per physics update, for the entire scene/crowd phase,
not each rat and not the duration of one rendered frame.

| Controlled course | Before FPS | After FPS | Before MOVE ms | After MOVE ms | Before whole physics ms | After whole physics ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Four rats, flat running orbit | 39.03 | 48.61 | 4.472 | 3.610 | 12.799 | 12.294 |
| Five rats, flat running orbit | 27.86 | 32.93 | 5.491 | 4.598 | 14.314 | 13.545 |

MOVE work falls about 19%/16%; rendered FPS improves about 25%/18% in these
matched runs. Sensing remains about 3.07/3.38 ms, versus 3.14/3.48 ms before.
These are scoped development measurements, not confidence intervals, a guaranteed
player FPS or a satisfactory steady 60 FPS crowd result. The earlier final-ish
flat runs produced 45.11/31.59 FPS; variation and changed physical trajectories
matter. Most sensing remains continuous by design. The native motor is only part
of total movement-owner work; live owner/context/media/occupancy validation and
other physics/render work remain. Catch-up ticks can amplify per-update costs.

Exact roots under `main_project/tests/.runs/`:

| Evidence | Root |
| --- | --- |
| Before four, 76 assertions | `ph-population-rendered-e6deca434bc64a528d752bceae86fbaf` |
| Before five, 76 assertions | `ph-population-rendered-efe6471f4f22447f988841595e90b636` |
| Final four, 76 assertions | `ph-population-rendered-5ec953872083432f98367e17ebd287df` |
| Final five, 76 assertions | `ph-population-rendered-58e1c54cb5e74bccbaf0101ce1a72995` |
| Final rendered doors, 280 assertions | `ph-population-rendered-80d4ed61af7843bc8aa3e9d317c0b381` |
| Skeleton/empty remains writer, 318 assertions | `ph-population-rendered-b38226aa0a264ade8d5f857379dad234` |
| Final independent cold reader, 230 assertions | `ph-population-headless-2c8c04acd0184ffbb24de08dc8f8391d` |

The writer predates final contact precision tightening; corpse/loot owners are
unchanged. The final cold reader reconstructs its saved current state through the
new motor boundary. It does not certify every possible stair SAVE pose; independent
concave-contact/native placement tests cover the newly repaired boundary.

Nine final headless suites pass 161 checks: kinematic 19, direct MOVE 26,
projection/prediction 37, fragment/provider/media 24, decision timing 14, decision
native codec 13, independent native kernel 15, native placement 4 and concave
contact precision 9. A separate D3D12 rendered motor command passes 19. Checks
include real native execution vs pure planning, repeated 40 cm stairs with
support at each pose, slope, ledge, ceiling, wall/partial travel, doors, current
occupancy vs stale query hits, retries, forced states, generic vs opted-in
providers, modded interval consumption and valid/rejected current SAVE facts.
Logs have no script errors or leaks; the known machine certificate-store warning
is recorded and excluded from product failures.

The first combined course boxed in the player sooner; its FPS is excluded from
the matched comparison. The maintained flat fixture starts on the established
running orbit, avoiding a radial warmup escape through incoming enemies. Source
meshes, marker identities/stats, resident population and physics frequency remain.
The explicit authored landing is identical in the accepted before/after pairs.
No exact behavior/RNG-trace equivalence is claimed for this replacement motor.

The real six-second giant-stair diagnostic does **not** establish a clean final
sustained five-enemy improvement. Its final sprint run
`ph-population-rendered-d08c1727d77b43a88374a05c5b0d685e` passes 75/76 assertions:
all five retain pursuit, all final forward probes are physically legal, and every
rat climbs, but two climb about 2 m rather than the asserted >3 m after losing
sight and facing the last clue. The walking investigation
`ph-population-rendered-1ce0c706400c4c6d96f46d989786fa06` also fails that gate,
mixing crowd occupancy, strafe choices and lost-sight stops. Their FPS values are
excluded; neither failed course is presented as a speedup. The original sprint
fixture/strict climb assertion remain, and this focused benchmark limitation stays
open for follow-up. Earlier runs that froze at microscopic triangle contacts are
also retained as failures; the regression has independent maintained coverage.
No assertion was weakened to make the stair course pass. The short stair sample
frame gate was calibrated to its six-second length (30 frames vs 100 for the
20-second flat course), independently of the unchanged climb/pursuit gates.

An intermediate profiler was diagnostic only; its heavy profiling overhead makes
its FPS unsuitable for comparison. DEV source snapshots, comparison hashes, unit
results and final measurement/identity audit live in
`tests/.runs/ph-engine-pursuit-dev/`. No comparison selector remains in production.

All 493 input hashes in each final flat/door/reader run match the delivered
sources. Baseline nine replaced runtime files match the original HEAD snapshots;
engine, original block bytes, classic source inventory and effective source
records match. Original failures remain. Cleanup verified 43 owned inactive roots,
removed 749 disposable files /52,943,305 logical bytes and checked 464 recovery
members plus 894 retained evidence hashes. Seventy-eight large JSON files retain
identical bytes/paths under transparent NTFS compression (133,297,228 logical
bytes; allocated savings unmeasured). No copied builds/exports were created or
retained. Scope, activity, containment/no-reparse and archive checks guarded
cleanup; unrelated roots and real player/source data were excluded. Final source,
log, measurement and recovery audit is `ph-engine-pursuit-dev/final-verification.json`.

Outstanding broad gates remain comprehensive NPC/PH integration and regression
qualification, broader geometry/locomotion/platform coverage, Windows debug/release
exports and user acceptance. None is implied by focused measurements or this
implementation.

Completed implementation/focused execution at **11:04:10 EST**, 2026-12-07
(elapsed 1 h 57 m 47 s). Changes remain uncommitted. User footwork acceptance and
the sustained stair benchmark limitation remain open; no parent readiness change.
