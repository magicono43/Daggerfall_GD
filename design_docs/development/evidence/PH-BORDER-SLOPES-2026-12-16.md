# PH playtest note 13 · Border corridor walking

[PH-23 / PH-28](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) · [IMP-012](../tasks/IMP-012.md) · [IMP-040 C1](../tasks/IMP-040.md) · 2026-12-16

## Find and retest the passage

The confirmed reproduction is **B0000006.RDB, placement-00003/record-00055**,
source address 11846, model 67027 plane 6. From the lower south door
(`placement-00001/record-00183`, near X35.2, Z0), the passage bends right
through south record 00058. Face west toward the steep brown stone corridor.
A dark rectangle is visible above the ramp. The reddish floor at the top
joins south record 00029. The [door and seam register](PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md#explicit-intended-seam-register)
and placed bounds identify this approach. The measured course starts after
the bend and makes no claim about walking from the entrance.

From repository root in PowerShell 7, this gives 90 seconds of isolated play.

```powershell
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route border-slopes -PlaySeconds 90
```

The sole marker is (32.6, 12.8, 3.2) and the standing centre is
(32.6, 13.71, 3.2), yaw −90°. Hold W to the level floor, turn east and
walk back. Try stopping halfway and facing a side wall. Only setup is
scored in manual mode. Relaunch to use edited scripts. Existing saves,
the opening and shipped survey entries are unchanged.

[View from the foot](../../../main_project/tests/.checks/ph-movement-rendered-4941347134544ca6a12c7f716b8852e1/border-foot.png)
and [view from the crest](../../../main_project/tests/.checks/ph-movement-rendered-4941347134544ca6a12c7f716b8852e1/border-crest.png)
are retained locally. The automated course tilts the view for these stills
and levels it before measuring each direction.

## Why Walk became Climb

The fixed 60 Hz input path resolves Forward to standing Walk in
`ground_gait.gd`. Before committing that velocity, `ground_coordinator.gd`
asks `climbing.gd` to plan entry. The lower sphere in `climb_surface.gd`
(offset −0.6 m) found the **floor itself**. At (28, 19.2, 3.2) its
geometric normal was (0.936329, 0.351123, 0), within the published
0.5 wall limit. The centre ray, capsule contact and LOC ground permission
agreed on the incline. The wall search independently accepted the same
face. Westward intent satisfied the 15° approach test. Eastward intent did
not, explaining the asymmetry.

On the original build the entry timer first advanced at zero-based tick 27.
At tick 73 the 0.77 s delay elapsed, a real check succeeded and the coordinator
selected `advance_climb` in place of `advance_ground`. Climbing uses standing
Walk divided by three. The ascent included 421 climbing or top-out ticks,
nine checks with changed RNG and Climbing practice 0 → 9. Two ticks made
no forward progress during grip or top-out. The original uphill middle
average includes both walking and climbing. The lower seam had already
been crossed at full speed. The [November checks](IMP-012-steep-connectors-2026-11-25.md)
predate [C1](IMP-040-C1-FEEDBACK-2026-12-04.md). The exact first bad commit
was not bisected.

The static comparison used local DFU 1.1.1 (MIT) under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`.
`PlayerMotor.FixedUpdate` calls `Player/FrictionMotor.GroundedMovement`
for a horizontal speed request, applies gravity and sends the result to
`Player/PlayerGroundMotor.MoveWithMovingPlatform` and Unity's controller.
`Player/ClimbingMotor.cs` tests side contact and horizontal progress and
resets entry on `nonOrthogonalStart`. The user observed ordinary walking
in DFU. The source alone gives no measured post-collision speed. Under
[MOVE-007 D08](../../design/systems/MOVE/MOVE-007.md) the speed budget
is along the surface. On this 69.444° grade 4.430 m/s gives 1.556 m/s
horizontally. Maintaining 4.430 horizontally would take 12.62 m/s along
the plane. No speed increase is needed to fix the observed grip.

## Repair and limits

For a fresh probe MOVE marks the shape hit for LOC. The stock immutable
mesh search passes the placed collision to the existing
`steep_connector_policy.permits` check only where a grant exists. It
excludes a permitted triangle **before** ranking wall candidates. The
triangle index, world point and geometric normal come from the same
triangle order used for collision. The radial capsule normal varies at
the lip, so it cannot identify the source face. A fallback ray checks
the current LOC ground surface with the probe ticket. Full sweeps,
footprint support, source hashes, pose/shape checks, other faces,
mod publication, thresholds, climbing chance and gait are unchanged.

No per-frame catalog scan, persistent result, new SAVE field, data edit
or geometry rebuild was added. A probe borrows the live binding for one
query. Existing grip continuation and reconstruction still revalidate
their witness. A previously attached character must release the grip.
There was no native restore run or save migration.

## Matched observations

The [fixture](../../../main_project/tests/ph_border_slopes.gd) publishes a
temporary, marker-only review block alongside the five original placements.
It uses the normal scenario entry, exact MOVE placement, stock collision and
held W. No measured position writes. Before each course it checks the
actual marker, support, forward vector, midpoint ray, source and permission.
The fixed seed is 32 zero bytes. The opening clock, PH review lighting,
Walk and climb policies are unchanged between paired runs. Windows Godot
4.7.2 official ed1daf0bf, head `b5364d96aa1d77b3a5f61896984cf2b08193d8a4`.
Rendered checks used D3D12 Forward+ on Intel UHD 630.

| South 00055 | Ticks / seconds | Foot m/s | Middle m/s | Middle horizontal m/s | Lip m/s | No forward progress | Checks |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Before up | 506 / 8.433 | 4.430 | 1.644 | 0.576 | 2.330 | 2 | 9 |
| Before down | 217 / 3.617 | 4.416 | 4.430 | 1.556 | 4.429 | 0 | 0 |
| Fixed up | 231 / 3.850 | 4.430 | 4.430 | 1.556 | 4.365 | 0 | 0 |
| Fixed down | 216 / 3.600 | 4.402 | 4.430 | 1.556 | 4.429 | 0 | 0 |

Flat approach measured 4.430 m/s. Distances sum the actual 3D capsule
displacements, including the chord across each direction change. The foot
window spans −0.5 to +0.4 m along the horizontal approach, the lip −0.5
to +0.35 m relative to the crest. The middle excludes both. Fixed uphill
foot/middle/lip took 27/150/19 ticks, downhill lip/middle/foot 18/151/27.
Full crossing times include the approach and landing. The turn occurs
after reaching 1.2 m beyond the lip, so different final tick lengths also
shift the return start slightly. The fixed whole walks covered 17.036 m
up and 15.936 m down. Ground reported 17.037 and 15.942 m consumed.
There was no loss of support, unsolicited entry time, roll, practice,
stall or idle drift on the corrected route.

| Placed record | Foot → crest in world metres | Uphill | Up / down ticks | Middle surface / horizontal m/s |
| --- | --- | --- | ---: | ---: |
| 00003 / 00055 | (30.4,12.8,3.2) → (25.6,25.6,3.2) | West | 231 / 216 | 4.430 / 1.556 |
| 00003 / 00002 | (3.2,19.2,27.2) → (3.2,32,32) | South | 218 / 217 | 4.430 / 1.556 |
| 00002 / 00007 | (−48,19.2,−24) → (−48,32,−19.2) | South | 218 / 217 | 4.430 / 1.556 |
| 00002 / 00028 | (−20.8,12.8,−48) → (−25.6,25.6,−48) | West | 202 / 201 | 4.430 / 1.556 |
| 00005 / 00002 | (17.6,12.8,−67.2) → (6.4,32,−67.2) | West | 334 / 333 | 4.430 / 2.232 |

The first four use 67027/6. North 61030/1 has normal Y 0.503871,
outside the stock wall cutoff. It serves as a comparison. Only the lead
was measured before repair. Each other start is 1.2 m from its foot.
West 00028 meets staircase 00019 immediately. The test confirms the
first tread under the centre before turning at X−25.65844. A separate
longer approach continued 0.47 m beyond the connector. On that extra
stair segment the real vertical riser at X−26 started two ticks of entry
without a roll, grip, practice or stall. The stair remained collidable.
Ordinary risers were left alone.

At the lead grade the player stayed motionless for 60 ticks, then
deliberately turned toward the same record's vertical side wall at
Z4.8. One check produced a secure grip. Omitting only the lead source
row via loose override kept the underlying steep face solid, blocked
ordinary uphill progress for 46 ticks and allowed a real wall check.

For recurring cost the same warm, read-only lower-contact probe ran 128
times at (28.28464,19.90674,3.2) in each complete PH scene. Original
headless median/p95 was 214/232 µs with 128 false wall hits. The matched
repair was 150/158 µs with zero. A later headless run was 218/242 µs,
rendered 156/164 µs. The skipped positive fingerprint trades against a
face test and, when no wall remains, the existing fallback ray. These
samples establish the changed result and local cost, with no general
speedup claim. Frame rate and wider performance were not measured.

## Focused verification and retention

Repeat each selector separately with `-Mode headless` or `-Mode rendered`.

```powershell
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route border-slopes
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route border-copies
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route border-unlisted
```

Each process has isolated storage under `main_project/tests/.checks/`.
The launcher guards the classic inputs and checks 645 source inputs per run.
The matched before/after pair differs only in the three runtime scripts.
The expanded assertions, other route selectors, wall and idle controls
followed that pair. The ten directional observation records matched exactly
between headless and rendered. Following the first rendered negative, the
user confirmed mouse motion diverted its approach. The `unlisted()`
control now reserves look through the view owner, checks
heading and cross-track distance each tick and releases the reservation.
Both modes repeated that control. The measured connector walks and manual
play use ordinary mouse input. The later manual timeout change only
retires the review session. These fixture edits do not change the ten
automated crossing paths, production scripts, inputs or controls.

| Check | Result | Exact local root |
| --- | --- | --- |
| Geometry, approaches and floor permissions | 12 passed. Also holds focused single-script logs | `ph-movement-headless-925593cb1eab41b4a614e6a69ab0d1a2` |
| Rejected setup | Recall rejected by bound mechanisms | `ph-movement-headless-7c510b2761eb4f919472622a125ad224` |
| Rejected setup | Marker block lacked layout compatibility declaration. Fixed with DATA constructor | `ph-movement-headless-9bcd9d05c61145cf99fbce3cf7f23d9e` |
| Original lead | Reproduced uphill failure, return passed | `ph-movement-headless-464bd75b02ca4c9987fc3652accc630b` |
| Matched repair | 15 passed | `ph-movement-headless-6ad70d0e3b2a4e9bbd50ad012d26f745` |
| Extended copies | Failed no-entry assertion on the next riser, outside the ramp | `ph-movement-headless-31c20290e583404283f62384f9f2e200` |
| Original unlisted control | 13 headless passed | `ph-movement-headless-e142cd337f1d45deb36a6d819c5a3538` |
| Lead and wall | 26 headless passed | `ph-movement-headless-6d2666665054422daf9d22877c427c05` |
| Lead and wall | 28 rendered passed, two reviewed captures | `ph-movement-rendered-4941347134544ca6a12c7f716b8852e1` |
| Four copies | 77 headless passed | `ph-movement-headless-2ee08798fb8344c0a67ae98d17193dbe` |
| Four copies | 77 rendered passed | `ph-movement-rendered-8251046591604e2bb8a5a502150ec877` |
| Unlisted, external mouse movement | Failed, Z4.498 instead of Z3.2 | `ph-movement-rendered-4b4c587e919746009e0012c6fa581ad1` |
| Fixed-heading unlisted | 17 headless passed | `ph-movement-headless-8337478e5b3a45278f01ed28f24fff6c` |
| Fixed-heading unlisted | 17 rendered passed | `ph-movement-rendered-bbb7b11f5d6c4a43ab5ad7e442d09fd4` |
| Initial manual arrival smoke | Reached marker but failed shutdown with live resources | `ph-movement-rendered-26c3891a5ad5452baf7e755a7800b008` |
| Manual timeout and return to title | 13 rendered setup and release checks passed at two seconds. Play is unscored | `ph-movement-rendered-a2717afeeebf40959892274617a27cf6` |

The headless `climb_preparation_cases.gd` and `climb_surface_cases.gd`
scripts passed 18 and 43 checks on the repaired runtime. These cover
positive and negative binding, retired tickets, alternate provider dispatch,
corners, collars and blocked clearance. Headless startup logged the known
Windows root certificate store diagnostic allowed by the launcher. It
did not occur in the rendered windows. No other engine errors in passing
runs.

After child exit and activity, containment and reparse checks, all 16
roots above retain 134 files (2,285,802 logical bytes), including reports,
source identities, logs and the two reviewed PNGs. The per-root
`fixture-inputs.zip` archives were verified against 171 isolated inputs
and logs before removing runtime directories and caches. No full builds
or exports were created. Older outputs were excluded.

Human feel review is pending. No starting-cave hitch, PH-21, full IMP-040,
PH-25 or M2 acceptance work. Comprehensive regression, integration,
stress/performance/platform and corpus sweeps and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
