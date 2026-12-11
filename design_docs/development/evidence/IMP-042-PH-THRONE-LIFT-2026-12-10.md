# IMP-042 — PH throne and lift execution

Issued [assignment](../handoffs/IMP-042-PH-THRONE-LIFT-PROMPT.md). Started
**2026-12-10 17:47:22 EST (UTC−05:00)** at HEAD
`521a54b5e2e9c456018bf2a5629be12a4c252a34`. Initial estimate 3–6 hours.
The existing task, PH review/dependency notes and untracked handoff were preserved.
The bounded assignment is implemented and targeted-verified, with changes left
uncommitted. This record does not establish user or parent acceptance.

**Completed 2026-12-10 at 21:44 EST (UTC−05:00)**, about 3 hours 57 minutes elapsed.
The assigned implementation, focused mod review/repairs, targeted checks,
documentation and owned artifact cleanup are complete. Human/parent acceptance
and separately authorized comprehensive/export gates remain open.

## Source trace and baseline

Read-only DFU 1.1.1, MIT, `Assets/Scripts/Utility/RDBLayout.cs`:
`AddActionModelHelper`, `GetRotationActionVector`, `GetTranslationActionVector`,
`LinkActionNodes`; `Internal/DaggerfallAction.cs`: `Receive`, `Play`, `IsPlaying`,
`Move`, `Duration`, `TweenToEnd/Start`. Ordinary successors dispatch at activation,
before the source effect. Linked triggers bypass external trigger flags. Busy
checks include successors; this implementation validates bounded paths rather
than copying DFU's recursive unguarded traversal. A later activation reverses
settled motion. Source inspection does not verify the original executable.

Actual current source bindings, inspected through the five-placement production
assembler, retain original identities, bytes, transforms and targets:

| Source node | Meaning and frame | Baseline motion |
| --- | --- | --- |
| 301 /32273 /61027 /C0Z | Lever, Direct2; pivot (43.975,25.6,-27.4), existing 72-unit tilt and 1024-unit yaw | Local negative Z, 144/2048 turns, 18/20 =0.9 seconds |
| 304 /32083 /72019 /LXG | Exact 3×0.8×3 m slab; lower top26.5, bounds X41.525..44.525 /Z−27.125..−24.125 | Placement-up 224×0.025 =5.6 m, 104/20 =5.2 seconds; upper top32.1 |
| 303 /32131 /41123 /XXX | Actual throne with seat, arms and back; original local yaw retained | Same source translation, terminal raw target−2 |

`layout_geometry_frame.gd` remains the geometry conversion boundary. Resolved
motion definitions explicitly declare converted axes, units, timing, link and
repeat policy, sound/label and exact full-record/model-resource guards. Raw source
inputs remain unchanged. The throne retains its actual concave mesh, including
its gaps; an enclosing box does not replace that collision. Obstruction queries
use proved exact boxes for rectangular source meshes and narrow triangle-surface
prisms for other meshes. These query primitives never become scene collision.

DFU `PlayerGroundMotor.MoveWithMovingPlatform` provides relative attachment and
upright-facing evidence. Its commented velocity field does not establish takeoff
inheritance; the approved project MOVE-009 owner supplies that. `PlayerCrush`
uses an overhead probe and excludes BOX; neither proves a universal lift exception.
The selected ordinary source-mesh policy supports carry/push and safe obstruction
waiting, with no lethal mode. Existing qualified box hazards remain separate.

An early source probe passed activation and all-source endpoint travel. A signed
axis was initially applied twice in the authored lever definition; the resulting
real wall335 obstruction exposed it. Correcting the declaration restored the
source swing without excluding that wall or altering its collision.

## Focused verification ledger

| Scope | Current evidence | Obligation |
| --- | --- | --- |
| Ordinary Explore approach and upper exit | Rendered ordinary writer 148 / independent reader 277, root `ph-lift-rendered-2b28e3a085e14e97a3ff7303fe156292` | Normal entry, original control/mesh carriage and four saves passed; later collision/lifetime repairs are independently exercised below |
| Source physics, modes, return and five native states | Headless source 209 / reader 331, root `ph-lift-headless-962af0c508bb40d4aca723d3e9f7bf59`; rendered source 218 / reader 346, root `ph-lift-rendered-61a00db5bc0b4dbe82a57ed3e0ab88ec` | Passed including current empty-attachment rejection and detached cache in the final headless pair |
| Installed/captured-loose mod review | Rendered 81 / reader 73, root `ph-lift-rendered-872bb9e52f1144df8fb0e6dc1efa945a` | Passed with the final audio/native repairs |
| Exact-limit2 m/s override | Headless 78 / reader 70, root `ph-lift-headless-31e88e80421d4a258df86b0719f1665c` | Passed, including absent classic sound rejection; float32 endpoint quantization remains inside the existing1 mm frame precision |
| NPC physical delivery and current projection | Independent headless 34 / rendered 34, `ph-lift-audit/npc-unit-{headless,rendered}` | Passed: exact outstanding retry, scoped release, completed duplicate rejection, thin-wall/current-actor collision and narrow current projection |
| Incompatible effective native policy | Headless 20, root `ph-lift-headless-306830c8303b4c34b3ca2ae7266a1771` | Actual8-second loose winner rejects stock load before outgoing teardown; pose/source/independent pause preserved |
| Existing231→230 bookshelf | Headless 9, root `ph-doors-headless-f93e19f6f49345aa8b0bee6df4df3a8a`; rendered 10, root `ph-doors-rendered-e76de298dd78405ea98bfb9d41394b6d` | Stock source activation, endpoint, real capsule route and walking the passage passed |
| Actual Open/Lock ordinary-door callers | Headless 52, root `magic-objects-headless-4deef59c932e414fb0908704b5f97e50`; rendered 53, root `magic-objects-rendered-e59a7916c2454371aca01d7c2dc8a1ae` | Paid preparations, authoritative LOC lock/motion, endpoint and actual stock coexistence choice/cancel/stale tokens passed |
| Comprehensive/project checkpoint and Windows debug/release exports | Not run | Deferred, awaiting explicit user instruction and authorization |

Lift roots are beneath `main_project/tests/.checks/`. Each contains exact
`source-identity.json`, stage fixtures, results, engine/stdout/stderr logs and
closed-process records. They pin HEAD, engine, all current production GDScript/
JSON, maintained fixture/launcher, native DLLs and classic resource manifest.
Final commands, reviewed captures and cleanup are recorded below. No whole
IMP-042, PH row, milestone or user acceptance is implied.

Bookshelf roots also use `.checks/`; the two magic-caller roots use `.runs/`.
The final cache-projection writer and independent reader passed. All named
targeted obligations above passed. Only one demanding job ran at a time.

## Current owner records and SAVE boundary

DATA owns validated admission, guarded graph and effective motion/collision/media
policy for the locked content incarnation. LOC owns current source pose,
direction, progress and ordinary blocked waiting until a new current state or
visit retirement replaces them. Its active chain contains only members, one
pending linear completion cursor and the current dispatch clock; completed chains
are erased. MOVE owns current relative source support and point velocity until
detach/revalidation, plus ordinary useful airborne/fall facts. One current pending
motion acknowledgement survives only until delivery succeeds. Runtime shape,
collider, target and weak audio-anchor bindings end with their incarnation/voice.
No completed action collection, travel log or durable Node/RID is introduced.

`mechanisms-native-v2` and `movement-native-v6` capture exact current source facts
and supported relative rider/air state. Bound idle sources do not disable saves;
ordinary active or blocked travel is distinct from uncertain commit/crush work.
The latter still gates capture. Preflight checks the effective graph/policy and
source/resource guards, current direction/clock and stable support contact before
replacement. LOC hydrates before MOVE checks the full capsule at the exact saved
rider pose. Restore rebuilds runtime providers under CORE holds and advances only
on new eligible simulation; it emits no activation/audio/time/practice/cost replay.
The NPC native physical component stores current pose/shape and a scalar motion
cursor; completed body move requests/results are not reconstructed. NPC MOVE
releases its physical result as soon as its consuming cursor advances; copied
unfinished media/contact work stays with that consumer. An unacknowledged body
delivery still gates capture, and later duplicate delivery cannot repeat travel.
Existing
unsupported gameplay/technical SAVE phases remain gated. No old-save migration
is supplied.

## Mod support review and repairs

The bounded extension path is `loc.mechanisms` admission/motion declarations →
shared schema/reference validation → shipped/package/captured-loose DATA → locked
LOC graph and actual source bodies → MOVE carriage/collision → positioned AV and
native compatibility. No PH name, list index or stock record number selects the
production provider. Qualified source families and their finite geometry/motion
limits remain explicit; arbitrary new executable actions are not enabled.

The maintained review installs `lift.review` with a 6.5-second translation,
different labels/sound and a lever completion edge, then a later loose timing
winner. It reverses declaration order, adds an unrelated layout record and builds
two controlled placed graphs with new stable keys, preserving separate components.
Real source gameplay exercises the resolved timing, wait milestone, carriage and
positioned sound. A controlled completed-prefix checkpoint tests a missing required
successor and retry without losing the prefix or restarting downstream motion.

Repairs made during implementation/review:

- Linked translating source meshes now validate coherent travel, duration and
  dispatch phase. Unsupported serial translation or split travel fails instead
  of tearing the throne/slab relationship apart.
- Runtime traversal is bounded again at dispatch, and activation rechecks the
  prepared path before initial mutation. Required-path failures preserve pending
  completion work until a successful retry.
- Cached mesh queries and native capture attest the exact admitted resource
  incarnation and current physics pose. Replacing a mesh cannot silently reuse
  old collision query primitives.
- LOC's cached native geometry is returned as a detached MOVE projection.
  Mutating a caller's dictionary cannot poison a later validated cache hit.
  Packed geometry stays copy-on-write; this copies neither scenes nor a catalog.
- Valid exact-limit 2 m/s motion accounts for float32 transform quantization
  within the established local-frame 1 mm tolerance. Point-velocity inheritance
  stays within the declared nominal speed envelope.
- Native preflight checks unfinished-chain directions, settled-prefix facts and
  undispatched successors, in addition to progress/clock/resource/policy joins.
- Native support cannot be omitted from a grounded source rider. The shared
  geometric support check now rejects an empty attachment in that case; actual
  capture gates ambiguous contacts instead of publishing a state that would
  need support rediscovery during load.
- Specialist traversal releases prior grounded relative support; real levitation
  and Slow Fall source interaction passed the scoped source course.
- RDB numeric SND identities are explicitly distinguished from archive ordinals,
  and source audio follows a weak current mesh anchor. Existing ordinal/media
  references remain supported.
- Required numeric classic sound IDs/ordinals resolve against the active archive
  during DATA reference validation. A nonexistent ID previously passed syntax
  validation and could fail only when AV tried to play it. It now rejects the
  candidate atomically; maintained review covers both absent media targets and
  an absent numeric ID. No stock sound substitutes for a failed required cue.
- Same-interval NPC obstruction now uses the actual owner capsule projection in
  addition to native space queries. A committed NPC pose can precede its physics
  proxy update; bounded prospective queries against the original source mesh
  close that gap. Coverage supplies a current capsule without moving any actor
  and independently observes all committed flying-body volumes during play.

Loose inputs intentionally capture on first intake and require restart. Early
fixture iterations attempted to edit that capture in process; the maintained
review now uses fresh bounded DATA instances for invalid candidates, then starts
the complete production composition with the valid package/loose inputs already
present. It does not weaken live content locking. A controlled clone's automatic
physics callback was also disabled in the fixture. These were test errors, not
reasons to change the publication contract.

Final headless and rendered mod writers/readers passed as recorded above,
including a stock save with a pending completion link. An earlier reader's
destination expectation used the not-yet-started child's closed state; it now
follows the active chain's assigned direction. The exact-limit motion variant
also passed independently. This review found and repaired the admission,
dispatch/recovery, cache, compatibility, traversal and media boundaries listed
above. No unresolved finding remains within the qualified extension families;
unprovided families and human acceptance remain explicit below.

## Additional integration repairs and observations

The long ordinary approach exposed a current flying bat capsule at
`(46.7982177734375,7.350543022155762,-18.55430793762207)` against source wall170
(model61211). Independent actual collision queries reproduce **0.0017814636 m**
penetration, exceeding the unchanged **0.001 m** current-contact precision. The
native flight sweep's free-motion result was not sufficient endpoint admission.
The flying kernel now certifies its complete endpoint before commitment; native
capture also gates an invalid current NPC capsule rather than publishing an
unloadable generation. Native NPC reconstruction always qualifies a saved current
pose, independent of a completed movement receipt/nonzero cursor. The fresh
rendered ordinary course passed with 67,572 independent flying-body samples and
maximum contact depth0.000934601 m; all four saved states subsequently cold-loaded.
The failed development generation remains rejected; no old-save correction or
placement relaxation was added.

The source commitment's air-state publication previously overwrote climbing mode
during ordinary boarding. MOVE now preserves the climb owner's mode and asks it
to revalidate actual external displacement, releasing an invalid grip/positioning
route through the existing owner. A saved stationary grip on moving support gates
capture/preflight. The scoped course now requires the real climb/rappel mode while
boarding, plus hover pushing and protected Slow Fall walk-off.

The approach fixture replans at most twice when its fixed path rounds a finite
stair corner poorly or becomes occupied. It never teleports, moves an NPC or
suppresses collision. When the ordinary approach takes damage it uses the actual
starter lesser-healing spell and pays its normal cost; performed movement settles
before that coordinated cast. All native comparisons use the resulting actual
pools and practice, not reset values.

The rendered ordinary writer passed 148 checks and its independent reader 277 at
`main_project/tests/.checks/ph-lift-rendered-2b28e3a085e14e97a3ff7303fe156292/`.
The complete five-placement composition contains 622 bound records,63 mechanism
states (58 ordinary doors, the bookshelf pair, three new source nodes) and 42 NPC
bodies. Its 1,000 pure mechanism projections took 92,192 microseconds; startup
preparation took 18,103,182 microseconds. The engine's coarsely cached whole-app
physics telemetry included all NPC work and fixture observers; it does not isolate
lift overhead. The per-call provider/coordinator comparisons below isolate that
scope. No performance budget or broad sweep is inferred.

The isolated per-call sample in the complete PH composition measured20 idle and
35 active calls. Source provider: idle2,128 µs total /132 µs maximum, active15,270 µs
total /499 µs maximum (means106.4 /436.3 µs). Whole player coordinator: idle77,359 µs
total /4,532 µs maximum, active151,840 µs total /4,995 µs maximum (means3,867.95 /
4,338.29 µs). Thus the observed mean active increment was329.9 µs in the source
provider and 470.3 µs across the coordinator. These include normal spatial queries
in this scene and are observations on this machine; there was no competing
verification job. The opt-in aggregates clear after sampling/retirement and are
not native or gameplay history. This sample's source course had two failed save
assertions at the returned endpoint: the actual COMBAT owner correctly refused
an unfinished enemy attack. All measured physical/geometry checks passed. The
fixture now waits at most180 eligible frames for that owner boundary before
using the same stock Save controls; it never cancels the attack.

## Ordinary player route and bounded behavior

Start the normal project and choose **Explore Privateer's Hold**. Follow the
existing stairs through the upper central hall to the stone throne and its
adjacent floor plate. Approach the near edge of the plate just left of the
throne, face across it and hold the normal Forward control to climb the short
boarding lip. The plate is 0.9 m above the lower hall; the unchanged jump peak is
slightly too short. This ordinary lip climb only boards the platform and does
not replace its 5.6 m travel. From the plate, aim at the small control beside the
throne, select Activate (stock2) and left-click within ordinary reach.

The control turns in 0.9 seconds while the plate and throne rise together over
5.2 seconds. Repeated input while any required member is moving reports busy;
it does not reverse or queue. At the top, walk along the front of the throne to
the right/east opening and onto the upper floor. The 12.5 cm gap and 10 cm downward
step are traversable by the normal capsule; no upper climb or levitation is
needed. The lower control permits a later genuine reversal after settlement.
There is no invented upper call button or automatic return. Full exit/reset and
autonomous NPC elevator routes are outside this assignment.

The automated normal approach uses only actual WALK/look/climb/interaction and
the ordinary session entry. Survey entry supplements obstruction, mode and return
checks. It never substitutes a debug lift or moves the actor/NPC directly.

## Pinned source inputs

Raw record SHA-256 / original model-resource SHA-256:

| Node | Full decoded source record | Original resource |
| --- | --- | --- |
|301|`f341e8f9e64ea116af1dc2d9a0486c1f1d27695be63bdc0795f94ceec2cfa1da`|`ccbbdd7d6ab1ea83db5fbfac3d0cb06a4b7d126a7f4bccbba1062aa2e05def5a`|
|304|`639c62d66194ec5bb89970b5da9ace7010170c23aef9739f8189f3102878be04`|`3698370d287a3856d813c81cf56c17a9a02c8231df8264acb978dd4638fb8235a`|
|303|`45b3188b02e9a7fc483e88ace1c31ba8a1c34333b9d7c95d9260d9a056e13c44`|`322f64520599ce05b1c2a31c56a7eeab552f0002b871232a6738bebc8700b744`|

The control/plate resources each have12 actual triangles; the throne has36.
RDB numeric sound72 resolves to DAGGER.SND archive ordinal328 (ratchet), numeric42
to ordinal40 (grinding); throne0 is silent. These are numeric archive IDs, not
DFU SoundClips enum members. `DAGGER.SND` SHA-256:
`fbb6195ba72f9b2787b659e38afd9ed92d95ca185916d8bdd28ba947b986f3e2`.
The complete classic manifest remains pinned/read-guarded by the launcher.

DFU source hashes (SHA-256), retained MIT source evidence:

- `Utility/RDBLayout.cs`: `fee3f44076acee9e62fb64546351b060b9ec67d4cbbda67e31214795b9eecd76`.
- `Internal/DaggerfallAction.cs`: `e3474715209a78338ff8c2dd196443dfaff126504478ba392ce944f0b301ae0d`.
- `Game/Player/PlayerGroundMotor.cs`: `639ef5a4d6edce925d4ea6480bb0179b982ea0e75dd291c4a1964cef1930103d`.
- `Game/PlayerMotor.cs`: `60ba5df2a7dc3b0f3eac604be012076e0b0f2c0d808fd5c1f675c6c42c59d391`.
- `Game/PlayerCrush.cs`: `3bbe5fc40e0ee433d723826a8573213be493d6bea3652563dd395c4fc994eafd`.

The north-facing opening remains the previously authorized DFU baseline, without
an original-executable fidelity claim. Unknown actions/exceptional axes outside
the admitted motion declarations remain retained and non-executing as before.

## Supported SAVE inventory and outstanding integration gates

The maintained writer publishes real stock generations for mid-travel attached
riding, ordinary blocked/waiting riding, detached jump/fall, settled lower riding
and the settled upper landing. A separate process compares all three LOC poses,
remaining timing/chain cursor, exact relative support, player air history,
performed clock, actual pools/practice and all 42 current NPC poses/cursors before
releasing the load fence. Moving saves then resume through eligible simulation;
settled saves need only one eligible interval to prove they stay settled. A
separate mod save retains a genuinely pending completion link. A controlled
ceiling is a fixture supplier recreated behind holds for the blocked reader;
this does not add persistence for arbitrary unowned rigid/static scene nodes.

Uncertain source acknowledgement, unsupported lethal source compression,
moving climb grip, active rappel/top-out and existing unsupported owner phases
continue to gate capture. Old mechanisms-v1/movement-v5 formats are intentionally
unsupported; no migration, receipt reconstruction or nearby-support fallback is
provided. The captured source/resource/policy/graph/relative-support joins must
match before outgoing-session teardown. A mechanically incompatible effective
override has a dedicated stock-load rejection course.

Ordinary fresh Explore creates a fresh visit with all three nodes at their
authored lower/start pose and no outstanding chain. Retiring that visit releases
its graph/provider/runtime handles. Native load restores that saved current visit
instead. This declares the fresh-state behavior consumed by a future reset owner;
it does not deliver PH-21 exit/re-entry/reset persistence.

The provider qualifies bounded vertical translations and proved rectangular
local-axis controls, with the explicit geometry/speed/policy limits in
[LOC's contract](../../../main_project/scripts/loc/MECHANISMS.md). Arbitrary
rotating compound meshes, unknown actions, source crush hazards, autonomous NPC
lift routes, wet/swimming source composition, general WORLD travel/rebase,
exterior/exit/reset and every climbing/magic combination remain unqualified.
Directly exercised dry levitation/Slow Fall and ordinary boarding are separate
from those unprovided combinations. Human audible mix, physical-device feel and
whole PH-05/06/parent/joint/milestone acceptance remain open. Comprehensive
feature/project checks, broad matrices/corpus/stress/platform sweeps and Windows
debug/release exports are **deferred, awaiting explicit user instruction and
authorization**. No such run was started for this assignment.

The rendered source writer passed 220 checks with five committed generations;
its first reader restored the first two exact states, then unnecessarily idled at
the lower endpoint until ordinary enemies killed the player. Later UI failures
and a freed fixture owner were consequences of that death. The reader now waits
for remaining motion only, observes settled endpoints for one eligible interval,
and reports a lost session before accessing it. It does not change player
health, enemy behavior, saved facts or production load semantics.

With the current NPC-pose guard, the same rendered PH source writer observed
34,749 flying-body samples with zero penetration. Its provider sample averaged
112.53 µs idle (19 calls, max 166) and 774.14 µs active (35, max 1,208); the entire
coordinator averaged 4,076.84 µs idle (max 5,183) and 5,267.43 µs active (max 7,481).
Its 1,000 pure projections took 95,742 µs; preparation 18,593,556 µs. This is the
current same-process idle/travel comparison. Earlier headless numbers above are
separate configuration evidence, not a controlled optimization comparison with
this rendered run.

The final rendered source pair (`61a00…`) includes the narrowed NPC projection:
34,605 flying-body samples, zero penetration; source provider mean 123.32 µs idle
(19 calls, max 191) /544.89 µs active (35 calls, max 736). Whole coordinator:
4,391.89 µs idle (max 5,700) /4,868.00 µs active (max 6,180). Pure projections:
1,000 in 94,501 µs; complete preparation 18,787,016 µs. The earlier same-mode
provider mean 774.14 µs is before filtering the owner's fallback candidate list
to actual nearby capsule bounds. The later544.89 µs observation has the same
scene/seed/composition and modest runtime variation; this is focused before/after
evidence, not a stable benchmark or invented budget. Maintained boundary tests
prove both spatial filtering and same-interval pose freshness.

Freshness: the ordinary rendered approach predates the conservative continuous
translation sweep, current-NPC query and physical delivery release. Current
headless/rendered source and mod courses independently exercise those changed
runtime boundaries with the same real meshes and composition. The final rendered
source pair predates only the archive-reference admission check and missing-native-
attachment guard. The final headless five-state pair and rendered mod pair cover
those repairs, with unchanged effective stock geometry/motion definitions. The
exact-limit headless pair predates only the empty-attachment guard; its present
attachment branch uses the same geometric test, now shared with omission checks.
No ordinary route, source transform, admitted speed or caller mechanics changed
after the applicable successful runtime evidence. Docs/cleanup do not invalidate it.
The last native geometry detachment changes no projected values or motion; the
final headless writer additionally verifies that a caller cannot mutate its cache.

## Exact commands and immutable identities

All commands ran from the repository root, independently by mode, with one
demanding job at a time and disposable application/runtime roots:

```powershell
& ./main_project/tools/verify_ph_lift.ps1 -Mode rendered -Focus lift -TimeoutSeconds 480
& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus source -TimeoutSeconds 480
& ./main_project/tools/verify_ph_lift.ps1 -Mode rendered -Focus source -TimeoutSeconds 480
& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus speed -TimeoutSeconds 480
& ./main_project/tools/verify_ph_lift.ps1 -Mode rendered -Focus mods -TimeoutSeconds 480
& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus incompatible -ReadRun ./main_project/tests/.checks/ph-lift-headless-0ce949f9a3ef48cd9273c4e55d8675d1 -TimeoutSeconds 300
& ./main_project/tests/.checks/ph-lift-audit/npc-query.ps1 -Mode headless
& ./main_project/tests/.checks/ph-lift-audit/npc-query.ps1 -Mode rendered
& ./main_project/tools/verify_ph_doors.ps1 -Mode headless -Focus mechanism -TimeoutSeconds 300
& ./main_project/tools/verify_ph_doors.ps1 -Mode rendered -Focus mechanism -TimeoutSeconds 300
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage doors -TimeoutSeconds 240
& ./main_project/tools/verify_magic_objects.ps1 -Mode rendered -Stage doors -TimeoutSeconds 240
```

Earlier iterations remain explicitly failed when applicable, with original logs,
identities and recoverable unique inputs. They are not counted as passing. A
corrected archive lookup explicitly normalizes validated JSON integer values
before the numeric BSA query; the first development attempt omitted that cast.
Successful stages contain no script errors; the known Windows certificate-store
message is excluded by the launcher. Invalid nonfinite data deliberately produces
the parser's exponent warning while its candidate is rejected.

Engine: Godot4.7.2 stable official `ed1daf0bf`, rendered Windows D3D12 Forward+
on Intel UHD630. SHA-256:
`c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643`.
Native storage DLL:
`1eab76bb6efaa64345a7a748960d94f25a7422c1827eca61c1c3c609906a17f7`;
media DLL:
`da957edc878fff0116a3aa461ce1be62a7aeb36ef8151db1fd13303a950101d2`.
Classic resource manifest:
`ed52c9da2ff53fcffc091716dd3c5f9ca3e9390034937c000a779b8529c75910`.
Each stage holds read-only guards on the manifest's actual external files;
all named production/fixture hashes are verified unchanged after the stage.
No library, compiler, native binary or approved platform adapter was replaced.

## Reviewed captures

These are rendered observations of the real source meshes and player route;
controlled ceiling geometry is visibly marked in red:

- [Normal Explore upper arrival](../../../main_project/tests/.checks/ph-lift-rendered-2b28e3a085e14e97a3ff7303fe156292/lift-upper-east.png).
- [Actual source control beside the throne](../../../main_project/tests/.checks/ph-lift-rendered-d55d751273b04f2981def861fcf72639/lift-source.png).
- [Ordinary boarding approach](../../../main_project/tests/.checks/ph-lift-rendered-0ddfeba12da9492a85851ae3b1dc339b/lift-boarding.png).
- [Actual blocked rider and controlled ceiling](../../../main_project/tests/.checks/ph-lift-rendered-d55d751273b04f2981def861fcf72639/lift-blocked.png).
- [Raised throne and upper opening](../../../main_project/tests/.checks/ph-lift-rendered-61a00db5bc0b4dbe82a57ed3e0ab88ec/lift-upper-east.png).
- [Mechanically different package/loose lift at the upper level](../../../main_project/tests/.checks/ph-lift-rendered-872bb9e52f1144df8fb0e6dc1efa945a/lift-mod-upper.png).

The older pre-approach `lift-source` capture was taken at the survey spawn and
does not identify the throne. The maintained capture now occurs at the actual
control after boarding. Original failed/incorrectly captioned artifacts remain
as development evidence, rather than being relabeled as successful observations.

## Changed implementation and maintained coverage

The exact uncommitted path/hash inventory is retained at
`main_project/tests/.checks/ph-lift-audit/delivery-inventory.json`. It includes the
initial user documentation/handoff work; those inputs were preserved. Main groups:

| Area | Changed files and purpose |
| --- | --- |
| DATA/content | `data/mechanism_actions.gd`, `data/mechanisms.gd`, `data/mechanism_policy.gd`, `content/loc/mechanism_layouts.json`, `content/move/mechanisms.json`; guarded declarations, graph/policy/audio admission and baseline |
| LOC | `loc/mechanisms.gd`, `loc/mechanism_persistence.gd`; actual graph/current source facts, atomic hydration and detached native geometry |
| MOVE | New `move/source_mechanisms.gd`, `source_mechanism_collision.gd`, `source_support_native.gd`; existing `mechanism_motion.gd`, `mechanism_collision.gd`, `ground_coordinator.gd`, `placement_authority.gd`, `climbing.gd`, `actor_placement.gd`, `npc_kinematic_motor.gd`, `native_persistence.gd`; source clock/collision/support, exact native joins and directly exposed NPC endpoint/delivery repairs |
| Composition/consumers | `npc/movement.gd`, `av/audio_clip.gd`, `item/native_state.gd`, `session/m2_entry_provider.gd`, `native_local_provider.gd`, `session_shell.gd`, `startup/provider_boundary.gd`, `startup_shell.gd`, `time/calendar_clock.gd`; actual provider/input/audio/native/calendar integration |
| Maintained checks | `tests/ph_lift_cases.gd`, `ph_lift_mod_cases.gd`, `ph_lift_physics_cases.gd`, `npc_direct_motion_cases.gd`, `tools/verify_ph_lift.ps1` |
| Documentation | This ledger, task042 and current PH dependency/review notes, LOC/MOVE contracts and the three native SAVE contracts; no parent/backlog/milestone acceptance change |

Script paths in this table start at `main_project/scripts/` unless another prefix
is explicit. No source/reference/base/classic file, native toolchain or installed
dependency changed. No commit, push, branch switch, merge/rebase or remote change
was performed.

## Artifact cleanup and final review

After every owned engine/launcher returned, ordinary non-elevated activity checks
found no engine/decoder. The exact manifest in `ph-lift-audit/cleanup-plan.json`
qualified58 inactive roots: all owned lift iterations, two bookshelf roots, two
Open/Lock roots and two small isolated NPC query roots. Resolved strict-descendant
checks and no-reparse validation preceded native PowerShell literal-path removal.
Unique save/mod/settings inputs were ZIP-archived and every entry's SHA-256/length
verified before removing runtime directories. Reports, source/stage identities,
original failures and reviewed captures stay at their original paths.

Removed728 files /63,650,404 logical bytes. The58 compact roots retain685 files /
36,052,996 logical bytes, including recovery archives. Independent verification
checked all658 archive members,685 retained evidence hashes, absent disposable
targets and609 current production/fixture input hashes. All passed. No full
build/project copy/export was created or retained; no unrelated root, real player
storage, installed tool, authoritative source or reference/base/classic input was
removed. See `cleanup-result.json` and `cleanup-verification.json`; the small audit
directory itself is excluded from the above compact-root sizes.

To rerun a reader or incompatible course against a compacted existing `ReadRun`,
first extract that root's `native-mod-settings-inputs.zip` into the same root to
restore its isolated `user/` inputs. New writer commands create fresh disposable
roots and require no retained build. The archived failed development generation
remains an invalid generation; it is not migrated or counted as restored evidence.

The metadata-only maintenance-trigger inventory records logical and unique
allocated file bytes separately using the existing Windows helper, accounting
for NTFS compression and hardlinks. It does not inspect or delete unrelated
artifact contents. Its exact measurements/largest consumers are retained in
`ph-lift-audit/storage-after.json`; older large-root retention qualification stays
outside this assignment. Comprehensive/export and parent acceptance gates remain
open, as recorded above.

Post-compaction owned storage:36,052,996 logical /36,935,736 unique allocated file
bytes. The full `.runs` metadata inventory found23,490,332,581 logical /
19,441,477,040 unique allocated bytes, with zero deferrals. Its8-GiB review trigger
remains exceeded. Largest unrelated consumer:
`verification-headless-0cde92838c9342cd94b617fbce6a7bcd`,262,707,397 logical /
88,528,920 allocated bytes; the twelve largest appear in `storage-after.json`.
Those roots' retention/input/activity qualification is a separate maintenance
backlog. None was modified to make this assignment's retention figures smaller.

Final review: `git diff --check` passed and all457 Markdown file-link targets
in the changed documents resolve. This checks file existence, not every anchor
or a new planning/acceptance audit. HEAD remains the initial commit; the exact
uncommitted43-file delivery inventory includes the supplied user preparation
work. Runtime inputs remained unchanged after the final passing source pair.
