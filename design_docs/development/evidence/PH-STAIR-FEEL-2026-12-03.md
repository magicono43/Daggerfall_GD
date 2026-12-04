# Privateer's Hold seams and stair feel — 2026-12-03

User-directed second polish pass following the accepted visual texture correction
and first movement repair. Started **19:35:50 EST (UTC−05:00)** at repository HEAD
`096d58315add46c586f975e2580b96646ac65366`. Implementation and focused checks
finished **21:19 EST**, about 103 minutes elapsed. User feel review remains open;
this document does not accept a parent task or milestone.

## Reported boundaries and evidence

The six reports concern white moving surface-seam speckles, bottom-of-stair hops,
large stair camera steps, long uphill jumping stalls, top-of-stair false falls,
and sliding/falling on narrow stair-side ramps. User screenshots are preserved
unchanged in `main_project/tests/.checks/ph-feel-user-evidence/`.

`ph_stair_feel_cases.gd` extends the ordinary PH movement fixture. It uses the
production title/Explore entry, full adapter composition, source geometry, stock
movement/Activate controls and disposable storage. The cave-to-dead-end approach
is continuous walking; the bookcase/giant routes begin separately at the stock
upper-hall survey entry. Read-only route planning never relocates the player.
Continuous held-input courses measure every committed physical/view pose, flight
handoff, damage and blocked interval. A planner's ability to find a path alone is
not accepted as proof of grounded stair traversal.

## Established causes and repairs

* The production nearest atlas shader can round `fract(-epsilon)` to 1.0 in
  float32 and sample a neighbouring white, transparent padding texel. The opaque
  material displays its RGB. A rendered production-material probe reproduces
  white at negative UV boundaries in
  `ph-feel-seams-rendered-7b89501e7a4c4b4592b5a7b1c512f790`.
  Sampling clamped physical texel centres fixes that boundary without reducing
  higher-resolution replacement detail. The dungeon void is already dark;
  changing its colour is not this repair. Source meshes/textures remain unchanged.
* A centre ray can see a lower tread while the actual capsule still rests on a
  higher finite edge. Its infinite-plane distance was incorrectly rejecting
  nearby physical support. Actual capsule descent now bounds the finite contact,
  with centre ground, opposing footprint samples and terrain-height consistency
  still required. A narrow continuous ramp can supply an opposing footprint
  pair without filling the capsule's whole horizontal bounding box. Tiny posts
  and gaps beneath the centre remain rejected.
* Exact-limit packed 45-degree normals require a numerical tolerance, not a
  larger gameplay slope setting. Surface movement preserves input azimuth on
  the measured plane and consumes the existing surface-distance gait budget.
  Rounded-cap response normals are not automatically treated as wall geometry.
  Fully qualified up/across/down routes remain usable at zero lift or bounded
  descent; discarding those routes caused needless sideways wall redirection.
* View smoothing now includes grounded cap arcs and finite-tread following.
  The actual eye remains physical; only the temporary view origin is smoothed.
  Its enclosing sphere shortens to a clear prefix at ceilings, with bounded
  lookahead to reduce abrupt clearance corrections. No camera state affects
  collision, gait, support, fall height or damage.
* A rising jump can contact higher walkable ground relative to its normal.
  Landing considers motion into that measured surface, then requires full
  existing support qualification. This does not pull a jump down onto stairs.

## Air-steering question and approved choice

The pinned DFU 1.1.1 source has optional steering: `AcrobatMotor.CheckAirControl`
uses input when `airControl`, enhanced jumping or rappelling applies. The field
defaults false, and `Assets/Prefabs/Player/PlayerAdvanced.prefab:627` and
`PlayerStandalone.prefab:549` both serialize zero. This establishes the pinned
stock setup, not every DFU mod or user's configuration.

Separately, `PlayerGroundMotor.MoveWithMovingPlatform` passes its displacement
command by value to Unity's controller. A blocked move does not erase the
parent's original command. Our air solver instead removes a blocked horizontal
component from retained velocity for the rest of the flight. A walking stair
jump at the later tested phase reproduces 27 stalled frames in 28 air frames.
After clarification of the consequences, the user explicitly selected resuming
original motion. Ordinary jumps now retain their horizontal command through
temporary blockage while every fragment/residual remains swept and clipped.
The existing current velocity supplies this command; no extra persistence state
is needed. Vertical contact response still cannot add upward speed. Enhanced
steering and walk-off response are unchanged. Looking, gait changes and releasing
Forward cannot brake or steer an ordinary jump. The focused jump verification
below passes; no assertion of zero physical obstruction time is implied.

MOVE-009's ordinary non-steering model, DATA tuning/override precedence, explicit
steep connector grants, capsule dimensions and step/angle limits are preserved.
Reference code/assets and classic data remain read-only. No library, imported
resource, native adapter or source-data correction is introduced.

## State, SAVE and remaining checks

MOVE owns current physical support and view presentation proposals. Per-step
queries and fixture traces are scoped to the current operation/course; no
processing history, dedup set or persistent receipt is introduced. Existing
landing delivery/release and native current-state boundaries remain in force.
Caller inspection found that the M2 perception provider previously read the
motor velocity directly. A retained jump command can point into a solid wall,
so the current MOVE result now projects actual clipped travel as
`performed_velocity` (m/s). Perception checks the MOVE result's session before
using that projection for speed fraction/noise. Placement and retirement clear
the current result; subsequent commitments replace it. Controlled admission
around the real perception consumer checks stationary, clipped horizontal and
vertical travel with deliberately different launch commands, plus stale-scope
rejection. This is consumer-boundary evidence, not populated NPC/stealth
qualification. The production PH jump course independently compares that MOVE
projection with actual committed pose differences.
Final focused headless/rendered evidence and artifact cleanup are recorded below.
Comprehensive regression,
stress/platform qualification and Windows exports remain **deferred, awaiting
explicit user instruction and authorization**. Full PH/M2 acceptance and future
owner gates are unchanged.

## Focused results

All roots below are direct children of `main_project/tests/.checks/`, use Godot
4.7.2, and retain their exact source/classic-input identities. Commands use
`main_project/tools/verify_ph_stair_feel.ps1` unless stated otherwise.

| Scope | Evidence root | Result |
| --- | --- | --- |
| Original continuous ground/jump reproduction | `ph-feel-stairs-headless-aa7bbddc2c594d5a8a0d17084957ba06` | Baseline failure: false stair flight and camera steps |
| Late walking jump before retention repair | `ph-feel-stairs-headless-805bcf77bcc94bff90184939139ab89d` | 28 air frames /27 stationary frames despite a valid forward launch |
| Original atlas boundary | `ph-feel-seams-rendered-7b89501e7a4c4b4592b5a7b1c512f790` | Reproduced white padding samples |
| Source ramp geometry query (`-Mode headless -Route probes`) | `ph-feel-probes-headless-a36a16e10a3142e18e7d27b1502b64e8` | Diagnostic: actual ramp interiors, finite edges and adjacent treads recorded |
| Ground course (`-Mode headless -Route surfaces`) | `ph-feel-surfaces-headless-44f09df680324bf6aa2345dd0682b134` | PASS, 87 assertions; continuous walk/run stairs and walking side ramps |
| Atlas/near-wall (`-Mode rendered -Route seams`) | `ph-feel-seams-rendered-cabbd361ba5f4dbbba47b39c448d27a3` | PASS, 20 assertions; tile-edge samples, higher-resolution replacement detail, near-wall background composition |
| Expanded ground course (`-Mode rendered -Route surfaces`) | `ph-feel-surfaces-rendered-cfcfb8e1668344d2bfcb7ede637125f4` | PASS, 109 assertions; adds running side ramps both ways |
| Shared NPC motor (`verify_ph_movement.ps1 -Mode headless -Route kernel`) | `ph-movement-headless-48c5b1edd31e4502904a6242b9c2af0e` | PASS, 14 assertions; real PH tread, legal step, too-tall step and low-ceiling rejection |
| Genuine falls (`verify_ph_movement.ps1 -Mode headless -Route falls`) | `ph-movement-headless-aec8620f134d457c8686c8498423a5ff` | PASS, 41 assertions; damaging and fatal source departures, prevention binding and landing release |
| Wall projection (`verify_ph_movement.ps1 -Mode headless -Route walls`) | `ph-movement-headless-c82f4eef007744a9bfd553a0d66b62bd` | PASS, 33 assertions; Walk/Run at 0,3,45 degrees preserve projected speed and wall blocking |
| Jump motion/projection (`-Mode headless -Route jumps`) | `ph-feel-jumps-headless-38d7537f132e4eb58a3711264de8bf1f` | PASS, 77 assertions; four jump phases, changed input/view/gait, native air codec and actual clipped motion |
| Final rendered jump/consumer/lifetime course (`-Mode rendered -Route jumps`) | `ph-feel-jumps-rendered-04758f3f473a421ab09c385903f26526` | PASS, 83 assertions; additionally checks the real perception consumer under controlled admission, stale-scope rejection and retirement release |
| Final independent headless jump/consumer/lifetime course (`-Mode headless -Route jumps`) | `ph-feel-jumps-headless-400a34997f65479e9581acfe46ce4b20` | PASS, 82 assertions against the same current source; final hash comparison has zero changed inputs |

The rendered ground course records **zero air frames** on all 17 continuous
non-jump cases, no recovery, unchanged health and independently clear capsule
volumes. Largest view-height change per 60 Hz physics frame is approximately
0.136 m on dead-end running descent (baseline 0.285 m), 0.136 m on bookcase
running descent, 0.140 m on giant running descent, and 0.084 m on running side
ramps. These are focused physical/view measurements, not user feel acceptance.
The reviewed cave-wall captures have zero measured white geometry/background
leaks; they do not claim the exact original camera pose or every dungeon seam.

The source geometry query exposed two fixture mistakes: the initial bookcase
approach grazed outside its ramp at Z=-39.04, and the initial giant approach
targeted a source seam at Z=-31.4. Final courses use actual ramp interiors.
Earlier failed runs with these approaches remain failure evidence; their
setup-dependent later results are not credited as product passes. Syntax/routing
failures and the obsolete impossible cave-wall approach are similarly excluded.
The shader-only success inside the otherwise failed rendered
`ph-feel-seams-rendered-250c8037d25e4f828cf8ecf48f6cc3a4` is not counted as a
passing course. The final separate rendered command above passes in full.

Jump verification now records meaningful blockage, treating sub-millimetre cap
jitter as blocked motion rather than useful progress. An early walking jump can
still spend about 11 frames against a tread it physically cannot clear before
landing. The formerly failing later walking phase instead returns to supported
movement after 2 air frames; running phases also return after 2. This is not an
air-step teleport, forward boost or guarantee that every jump clears every riser.

The input-change probe releases Forward, requests Strafe/Run and turns the actual
view while an ordinary jump is airborne. Retained horizontal velocity is checked
through the flight, separately from collision-limited travel. A focused native
air-codec roundtrip checks this existing current command, takeoff and segment;
it does not substitute for a full native cold-load qualification. Initial codec
fixture attempts omitted the production writer's integer normalization/full
precision and therefore failed the bounded decoder. Those failures are retained;
the fixture now follows `generation_bundle.json_bytes`' writer contract. No SAVE
production repair or format migration is involved.

## Changed files and evidence freshness

Implementation files are `scripts/av/replacement_instances.gd`,
`scripts/move/{placement_authority,actor_motor,ground_coordinator}.gd`,
`scripts/session/m2_encounter_facts.gd` and the fixture dispatch in
`scripts/startup/startup_shell.gd`, all under `main_project/`.
Maintained coverage is `tests/ph_stair_feel_cases.gd` and
`tools/verify_ph_stair_feel.ps1`. The MOVE-009 clarification, IMP-012/042 task
notes, MOVE AIR/GROUND/POSTURE_SURFACES contracts and AV WORLD_PRESENTATION
contract accompany this ledger. All changes remain uncommitted.

Source hashes are captured per independent command and guarded against changes
while it runs. Earlier ground/atlas/kernel/wall/fall evidence is reused only for
its unchanged responsible paths. Later changes to `placement_authority.gd` are
the ordinary-jump retention branch and a camera comment; walk-off response and
ground/atlas kernels remain unchanged. Later coordinator additions project
already committed travel and clear current results at lifetime boundaries; the
final jump course checks those boundaries with current code. Fixture additions
and driver cleanup are recorded in `ph-feel-freshness.json`. The final paired
jump commands pin the current production/test inputs. Broad stealth/NPC
integration and full native cold-load qualification are not inferred from the
controlled perception consumer or air-codec checks.

The final independent hash audit is `ph-feel-final-freshness.json`: both final
commands still match every guarded production/test/content input. `git diff
--check` passes. The only engine diagnostic in passing runs is the existing
system certificate-store warning, separately allowed by the focused driver;
SCRIPT ERROR and other engine errors still fail the course.

## Artifact cleanup and review limits

After every owned launcher returned (or the recorded parser-failed job was
explicitly terminated), non-elevated engine/decoder inactivity and strict
absolute containment/no-reparse checks permitted cleanup of **31 exact owned
roots**. **210 isolated runtime files /1,886,309 logical bytes** were removed
after verified recovery archives were created. Reports, source identities,
failure evidence and reviewed captures remain at their original paths. An
independent check verified **599 retained/archive entries**. Zero copied full
builds/exports were created or retained; allocated-space savings are unmeasured.

Receipts are `ph-feel-cleanup-20261204-021815.json` and
`ph-feel-cleanup-verification.json` under `.checks/`. The three original user
screenshots retain their SHA-256 values in `ph-feel-user-evidence/manifest.json`.
Earlier `ph-movement` roots were excluded except the three exact kernel/fall/wall
roots created by this session; the prior unique failing native input is untouched.
No `.runs` contents were inspected or cleaned.

The remaining review is the user's movement/visual feel in the identified rooms.
Full PH traversal/acceptance, populated NPC/stealth integration, full native
cold-load qualification, future movement owners and M2 gates retain their
separate status. Comprehensive regression/stress/platform checks and Windows
exports remain deferred awaiting explicit user instruction and authorization.
