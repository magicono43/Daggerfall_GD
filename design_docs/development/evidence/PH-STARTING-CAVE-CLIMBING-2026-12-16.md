# PH playtest note 4 · Starting cave climbing

[PH-28](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) · [IMP-040 C1](../tasks/IMP-040.md) · [IMP-012](../tasks/IMP-012.md) · [MOVE-011](../../design/systems/MOVE/MOVE-011.md)

## Location and human retest

On the west side of the opening room, face slightly north of west, climb
the right-hand wall and move left around the inward bend toward the cave
passage. [Labelled view from the footing](../../../main_project/tests/.checks/ph-climb-cave-rendered-7e5d1743f77e4952b46dbc20f7ac4e8b/cave-west.png).
Both symptoms reproduced here. The playtest supplied no wall or height, so
this is a confirmed example and the exact match is uncertain.

For a short isolated review in PowerShell 7 from the repository root, run

```powershell
& ./main_project/tools/verify_ph_climbing.ps1 -Mode rendered -Route cave -PlaySeconds 90
```

Hold W until you have climbed about two metres after grabbing. Hold A
for about two seconds, then D to come back. Try W+A or hold W at the
ceiling and press S. Expect smooth passage in both directions, a firm
stop overhead and immediate descent. Only setup and retirement are scored
in this mode. Relaunch the game for edited scripts. No new save or
shipped arrival change is required.

The [opening marker](PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md) is at
(12.750, 0.625, −41.800) m. The marker-only test package reuses the
[border fixture](../../../main_project/tests/ph_border_slopes.gd) at sole
(8.400, 0, −40.900), standing centre Y 0.910, forward (−0.977802, 0, −0.209532).
The still looks toward the join, then the fixture restores the approach
heading and reserves mouse look. Real held keys, stock entry delay,
CHAR, RULE and the standing capsule drive travel. No pose writes in flight.

The solid is **placement-00001/record-00286, model 60200**. Triangle numbers
are zero-based in placed collision order. The approach grabs triangle 18
at (7.04876, 1.58199, −41.20895) on the upper sample (+0.6 m) and ascends
onto 17. Triangle 17 has normal (0.96517, −0.16024, 0.20682). Triangle 20
has normal (0.77552, −0.10718, −0.62216). They share the edge from
(6.45, 0, −39.625) to (7.475, 6.4, −39.4499). Travel continues onto 19.
The fixture checks the actual vertices and two independent ray hits because
Jolt returns face index −1 here. At the original stop the centre was
(7.36123, 2.98586, −39.59071) and contact was (7.06010, 3.63585, −39.65524).

## Diagnosis and changes

At 60 Hz the ground coordinator resolves intent and calls climbing.plan.
A secure hold probes for continuing support. Once a movement check is
due, a preview must find real travel before a roll and CHAR practice.
Placement then validates the posture and solves current motion. An
obstructed upward request also asks top_out for a supported destination.

* The nearest contacts at an inside bend are separated by the capsule.
  The old long-distance connection test discarded any appreciable Y
  component of either normal. Its horizontal intersection also tested reach
  from body centre even for a cap grip. Ray fallback could keep finding
  the old wall. Shortening could approach the bend but never turn the corner.
  MOVE now projects the active sphere centre onto the intersection of the
  two measured planes in 3D, tests local reach and verifies both inset
  faces by point, normal, record and definition. A mathematical intersection
  alone cannot connect a cut seam. The existing turn, speed accounting,
  renewed contact, volume and sweep checks govern the actual motion.
* Repeated work explained the hitch. The first blocked A tick ran seven
  fragment calls, 42 attempts, 51 probes, 337 connection checks, 452 rays
  and 42 route requests. It spent 31.885 ms inside follow of 34.221 ms
  player time. This was **sideways**, with no ledge search or height bridge.
  The due phase stays due while blocked. Preview plus placement repeated
  18 attempts, 23 probes and 184 rays a tick once due. The repaired change
  of face on tick 9 took one redirect, two fragments, three attempts,
  five probes, five rays and two routes, with 1.271 ms in follow.
* At the actual ceiling the upper tangent was obstructed and ledge
  discovery rejected the first ray. A failed planar step with negligible
  adhesion now checks the shortest prefix of the same halving sequence.
  When that too is blocked it goes directly to other height samples.
  Bends and nontrivial corrections keep their projected checks. A due
  preview can stop at its first accepted fragment. Placement still
  rechecks after callbacks, including on blocked ticks. No negative cache
  or cooldown delays release, reversal or changed geometry.
* The first working crossing still took up to 17 attempts outbound and
  21 returning. Rounding a short displacement back into single-precision
  world coordinates could put it above budget and start a fresh series
  of halvings. Only such endpoints now allow for float rounding when
  shortening, then remeasure before clearance. The same controlled
  leaning pair went from 16 attempts at peak to three. No reach, probe
  density, retry limit, tuning, speed tolerance or data change.

The [owner contract](../../../main_project/scripts/move/CLIMBING.md)
covers lifetime. Current grip, phase, RNG and native formats are unchanged.
No crossing history, persisted instrumentation, runtime dependency, source
asset import change or new provider. No first bad commit was established.

## Matched course and observed costs

Windows Godot 4.7.2 official ed1daf0bf at HEAD
`04039a0791790d091997afff5fcd078ca47e1d51`. Before includes opt-in counters
and the local test arrival, with the original solver behavior. After adds
the two MOVE edits, stronger fixture checks and a factored marker helper.
The launcher pins 651 inputs per cave run. Those two scripts and the two
fixture changes are the only differences between the rendered identities.
The five PH placements, guarded classic files, stock policies, opening clock,
32 zero seed bytes, full Windows composition, viewport, 60 Hz physics and
timers match. Headless uses fixed 60. Rendered uses D3D12 Forward+ on Intel
UHD 630 with a 60 FPS cap and no forced pacing of simulation to draws.
One engine at a time. No counts from loading or still capture enter timing.

The [case](../../../main_project/tests/ph_cave_climbing.gd) verifies support,
geometry and the first real W grip before sampling. After 12 warm W steps
it runs W 120, release 90, W 114 to the roof, W 120 against it, S 110,
A 52 to the approach, A 108 across, D 140 back, W+A 108. The ascent,
hold, ceiling and seam windows have identical opening poses across modes
and builds. The last two windows start from different positions once
the old path fails and serve as functional checks only. The old build's
last diagonal stays on the original wall. It cannot establish a second
independent failure at the seam.

Times in milliseconds are **median / nearest-rank p95 / worst**. Player
time encloses the ground coordinator's physics step. Draw intervals are
wall time between post-draw signals. One mixed eight-step 84.729 ms
interval on the original seam-to-return boundary is separate. No mixed
interval on the repair. Draws with several steps can sum many slow calls.
These local observations include fixture and observer overhead. The
windows have different useful outcomes and draw counts, so they are
compared directly from result JSON outside the performance-v1 comparator.

| Rendered window | Ticks | Player before | Player after | Draws before → after | Frame before | Frame after |
| --- | ---: | --- | --- | ---: | --- | --- |
| Ascent | 120 | 2.638 / 3.150 / 7.324 | 2.644 / 4.957 / 8.004 | 120 → 120 | 16.224 / 17.448 / 25.719 | 16.666 / 16.946 / 29.592 |
| Stationary grip | 90 | 1.967 / 2.134 / 2.771 | 1.990 / 2.839 / 6.575 | 90 → 90 | 16.696 / 17.378 / 17.453 | 16.651 / 17.277 / 27.828 |
| Ceiling | 120 | 6.537 / 6.931 / 7.491 | 2.873 / 3.117 / 5.678 | 120 → 120 | 16.631 / 17.409 / 17.579 | 16.649 / 17.262 / 18.923 |
| A through join | 108 | 14.243 / 15.537 / 34.221 | 2.654 / 4.351 / 7.603 | 49 → 108 | 16.992 / 150.833 / 152.959 | 16.667 / 16.991 / 26.852 |

| Headless player step | Before | After |
| --- | --- | --- |
| Ascent | 2.390 / 3.194 / 5.569 | 2.523 / 3.229 / 5.109 |
| Stationary grip | 1.942 / 3.076 / 4.351 | 1.828 / 2.714 / 3.287 |
| Ceiling | 6.476 / 7.173 / 7.797 | 2.738 / 3.477 / 4.628 |
| A through join | 14.523 / 15.440 / 34.529 | 2.526 / 3.590 / 5.105 |

| Work per physics step, typical | Attempts | Probes | Rays | Capsule routes | Rendered follow median |
| --- | ---: | ---: | ---: | ---: | ---: |
| Ascent | 2 → 2 | 5 → 5 | 2 → 2 | 2 → 2 | 0.601 → 0.609 ms |
| Stationary grip | 0 → 0 | 1 → 1 | 0 → 0 | 0 → 0 | 0 → 0 |
| Ceiling | 18 → 2 | 23 → 7 | 19 → 7 | 18 → 4 | 4.295 → 0.667 ms |
| A through join | 18 → 2 | 23 → 5 | 184 → 2 | 18 → 2 | 11.852 → 0.614 ms |

Rays count surface casts including ledge search. Routes count full-capsule
route **requests**, some rejected before a sweep by endpoint occupancy.
Follow time includes the preview and placement calls and is part of player
time. Idle still revalidates the grip. The due ordinary ascent peak fell
from four to three attempts and ten to eight probes. Both builds climbed
2.95359 m with two checks. The 90-tick release held still without a check.
All 120 ceiling steps were blocked with a secure grip, no displacement,
check, RNG advance or practice. S moved 0.02461 m on its first tick.

The 108-tick A window went from 0.240 m with 99 blocked steps (98 stationary)
to 2.658 m with zero blocked steps and two real checks. Each crossing,
return and diagonal changed face once, stayed secure, respected the
0.02462 m step bound and peaked at three attempts. D travelled 3.445 m,
W+A 2.658 m with 1.862 m of rise. Independent committed volumes passed.
Thirteen original seam draws had multiple physics steps, peaking at eight.
Every repaired seam draw contained one. The median whole host step fell
from 17.389 to 7.038 ms.

### Timing variability

The first repaired ascent's higher player p95 prompted an isolated repeat.
Rendered ascent player time was 2.946 / 3.912 / 6.021 ms, with follow at
0.659 / 1.058 / 1.750. Ascent follow p95 for the main pair was 0.984 →
0.993 ms. No rounding correction fired on ascent. The unchanged idle work
also varied (repeat player 2.159 / 2.802 / 3.161 ms). Headless ascent
follow p95 was 1.007 → 0.987 ms. The higher rendered player tail has no
corresponding increase in solver work. Wider host timing varied too.
These runs cannot attribute all isolated spikes or establish a normal-wall
speedup. Repeated seam frames measured 16.748 / 18.200 / 19.429 ms across
108 single-step draws. No shift into a sustained reversal or idle stall
was observed. No general FPS, GPU or stress claim.

## Focused commands and evidence

From the repository root in PowerShell 7. The same cave selector produced
the original failing and repaired runs. The two-second launch checks the
manual entry and automatic retirement only.

```powershell
& ./main_project/tools/verify_ph_climbing.ps1 -Mode headless -Route cave
& ./main_project/tools/verify_ph_climbing.ps1 -Mode rendered -Route cave
& ./main_project/tools/verify_ph_climbing.ps1 -Mode headless -Route throne-lip
& ./main_project/tools/verify_ph_movement.ps1 -Mode headless -Route border-slopes
& ./main_project/tools/verify_ph_climbing.ps1 -Mode rendered -Route cave -PlaySeconds 2
```

The [small owner check](../../../main_project/tests/climb_surface_cases.gd)
used a separate fresh directory in each child PowerShell process. To reproduce
the final command with new disposable output, run in a fresh shell.

```powershell
$run = New-Item -ItemType Directory -Path "main_project/tests/.checks/cave-ownerfinal-$([Guid]::NewGuid().ToString('N'))"
$env:APPDATA = Join-Path $run.FullName 'roaming'
$env:LOCALAPPDATA = Join-Path $run.FullName 'local'
& C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe --headless --path main_project --log-file "$($run.FullName)/engine.log" --script res://tests/climb_surface_cases.gd -- "--climb-surface-report=$($run.FullName)/report.json" 2>&1 | Tee-Object -FilePath "$($run.FullName)/output.log" | Select-String -Pattern 'FAIL|ERROR|at:|WARNING'
```

Final SHA-256 prefixes are `a9605eef083e` for the small case,
`2f423dbc259b` for climb_surface, `206d1332418c` for climbing and
`8d975a63513f` for ph_cave_climbing. Original and final headless and
rendered results agree on the gameplay endpoints within each build.
Headless logged the known Windows root certificate store diagnostic.
The rendered runs had no such error.

The same-collider negative cuts 8 cm from each face. It stops without
switching. Its first partial approach took up to 22 attempts, then one
on continued input. The controlled ceiling blocks at all three samples
and removing it restores movement on the next request. Existing square,
perpendicular, faceted, split-solid, collar, gap and diagonal cases passed.
The [throne ledge](IMP-040-C1-FEEDBACK-2026-12-04.md#third-feedback-pass--throne-ledge-regression)
ended supported at (45.00378, 32.911, −20.15037).
The [border lead](PH-BORDER-SLOPES-2026-12-16.md) retained two-way walking,
zero unintended climbs and deliberate side-wall grip. Previous border
copies, loose permission and provider checks remain scoped to their
original runs. The fresh-entry filter, LOC mesh provider dispatch and
permission list were untouched. No fresh native restore, mod suite,
or qualification of every contact or geometry was performed.

Exact local roots under `main_project/tests/.checks/` follow.

| Observation | Root |
| --- | --- |
| Opening mesh survey | `ph-climb-cave-headless-bad38e66b5154dc0b79fbd0715ceeb75` |
| Initial upper-grip reproduction | `ph-climb-cave-headless-6efa7723f6d046b79ffa9a58517935cd` |
| Setup stopped at wrong expected facet 19, corrected to measured 20 | `ph-climb-cave-headless-8fa5b759633c4f97a80386a2c11da2e0` |
| Headless original, crossing assertions failed | `ph-climb-cave-headless-dace6bbfbd90416a90694380b8057480` |
| Rendered original, crossing assertions failed | `ph-climb-cave-rendered-c7aeca9a797b4a938710a4ffd847e199` |
| Original 43 owner checks passed with first fix | `cave-control-cabe08c3d4fc4d9b8c5093c4574122a0` |
| Headless first fix, 27 passed, residual retries | `ph-climb-cave-headless-db7d0a1e7c4b4170a45180ba378d5ea7` |
| Controlled excess retries exposed | `cave-lean-99ee6b1b70bc4323911614078a78256e` |
| Controlled rounding correction passed | `cave-round-1dc9a9c51b404d48b67c19433f57f92b` |
| Added held-gap check passed | `cave-gap-9c61394218e4454085e13a1e22174a57` |
| Final owner, 51 passed | `cave-ownerfinal-8db876f7040c417fbd13c958c7f18509` |
| Final cave headless, 34 passed | `ph-climb-cave-headless-e29c2a5469a340428fa7e35aa84a69a0` |
| Final cave rendered, 39 passed | `ph-climb-cave-rendered-7e5d1743f77e4952b46dbc20f7ac4e8b` |
| Isolated rendered tail repeat, 39 passed | `ph-climb-cave-rendered-d3f6e77acdb04ffbb8bea613f8f57d65` |
| Throne ledge, 18 passed | `ph-climb-throne-lip-headless-403be0f99a5f462dad2d9377a2bf3b06` |
| Border lead and wall, 26 passed | `ph-movement-headless-da438c56bb6542259d64b671b1ab8671` |
| Manual launch and timeout, 11 passed | `ph-climb-cave-rendered-9b7ba765ff524a6abe78e9f4dba6e9a5` |

After all owned child exits, activity, absolute containment and reparse
checks, 12 fixture-inputs.zip archives were verified entry by entry against
124 original files. Removed 29 inactive runtime directories including 32
shader cache files. These 17 roots retain 136 files (2,544,598 logical
bytes), including original failures, reviewed stills, compact reports,
identities, logs and inputs. No full builds, exports or global inventory.

Implemented and focused-verified. Human feel review and exact playtest
location remain open. PH-21, PH-25, IMP-040, later provider integration
and milestone acceptance do not advance. Comprehensive regression,
integration, stress/performance, platform and corpus sweeps and Windows
debug/release exports remain deferred, awaiting explicit user instruction
and authorization.
