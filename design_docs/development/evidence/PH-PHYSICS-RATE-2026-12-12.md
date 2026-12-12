# Privateer's Hold physics rate after points 1–7 · 2026-12-12

**Keep 60 Hz. Moderate confidence in the default, high confidence in the
crowd improvement on this PC.** At 50 Hz the five-rat chase delivered
58.16 versus 51.77 FPS. Frames over 33⅓ ms fell from 34 to 4. The median
changed by only 0.10 ms. In the lighter cave, both runs drew about 60 FPS
but 50 Hz repeated the moving camera and body on 15 of 93 intervals.
Fresh poses sometimes arrived 33 ms apart and each step covered 20% more
ground. Fewer long stalls under load come with a risk of uneven movement
on an ordinary walk. One simulated stop also took an extra draw. I would
preserve smooth ordinary movement until the [player check](#player-check)
shows that the trade is worthwhile.

[Point 8 assignment](../handoffs/PH-POLISH-PHYSICS-RATE-REASSESSMENT-PROMPT.md)
on `e028b38d89b43ea0a49d7a9936947bf5d0320270`. All seven changes stayed
active, including CPU scenery facing, staggered NPC checks and the full HUD.
The [earlier heavy catch-up result](PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md#fixed-update-pressure-and-focused-diagnostic)
predates them. [Point 7](PH-NPC-STAGGERING-2026-12-12.md#measurements)
measured 52.59 FPS at 60 Hz. Neither historical sample enters these pools.

## Fresh rendered crowd

Run order was A1, B1, B2, A2. All passed 85 assertions and exited 0.
Times are ms in mean / median / nearest-rank p95 / p99 / worst order.
FPS divides completed intervals by their summed wall time. Pools concatenate
raw samples and keep runs separate for streaks. Strict thresholds compare
integer microseconds × frequency to 1,000,000 before rounding.

| Run | Hz | Draws / seconds | FPS | Draw interval ms | >1/60 s | >1/50 s | >1/30 s |
| --- | ---: | ---: | ---: | --- | ---: | ---: | ---: |
| A1 | 60 | 1028 / 19.984788 | 51.44 | 19.440 / 17.1635 / 30.497 / 34.080 / 43.258 | 709 (68.97%) | 228 (22.18%) | 14 (1.36%) |
| B1 | 50 | 1166 / 19.976079 | 58.37 | 17.132 / 17.050 / 20.457 / 22.231 / 26.816 | 719 (61.66%) | 81 (6.95%) | 0 (0%) |
| B2 | 50 | 1158 / 19.982923 | 57.95 | 17.256 / 16.9805 / 21.023 / 23.570 / 40.991 | 684 (59.07%) | 94 (8.12%) | 4 (0.35%) |
| A2 | 60 | 1041 / 19.983666 | 52.09 | 19.197 / 17.081 / 30.201 / 36.938 / 58.401 | 657 (63.11%) | 209 (20.08%) | 20 (1.92%) |
| A pooled | 60 | 2069 / 39.968454 | 51.77 | 19.318 / 17.1195 / 30.368 / 34.709 / 58.401 | 1366 (66.02%) | 437 (21.12%) | 34 (1.64%) |
| B pooled | 50 | 2324 / 39.959002 | 58.16 | 17.194 / 17.022 / 20.618 / 23.046 / 40.991 | 1403 (60.37%) | 175 (7.53%) | 4 (0.17%) |

The slowest B beat the fastest A by 5.86 FPS. Within-rate spreads were
0.65 and 0.42 FPS. Both tails improved in both repeats. Two runs each
on one machine cannot estimate general hardware or encounter variability.

| Run | Ticks | Callback ms | >1/60 s | >1/50 s | >1/30 s | Over own step | Callback ms / eligible s |
| --- | ---: | --- | ---: | ---: | ---: | ---: | ---: |
| A1 | 1200 | 12.763 / 12.316 / 16.064 / 18.146 / 25.426 | 40 (3.33%) | 3 (0.25%) | 0 (0%) | 40 (3.33%) | 765.76 |
| B1 | 1000 | 13.047 / 12.7185 / 16.275 / 17.436 / 22.817 | 26 (2.60%) | 4 (0.40%) | 0 (0%) | 4 (0.40%) | 652.34 |
| B2 | 1000 | 13.179 / 12.701 / 16.915 / 18.890 / 35.138 | 57 (5.70%) | 7 (0.70%) | 3 (0.30%) | 7 (0.70%) | 658.96 |
| A2 | 1200 | 12.762 / 12.401 / 16.209 / 18.234 / 23.952 | 44 (3.67%) | 5 (0.42%) | 0 (0%) | 44 (3.67%) | 765.71 |
| A pooled | 2400 | 12.762 / 12.3575 / 16.132 / 18.223 / 25.426 | 84 (3.50%) | 8 (0.33%) | 0 (0%) | 84 (3.50%) | 765.74 |
| B pooled | 2000 | 13.113 / 12.707 / 16.475 / 18.549 / 35.138 | 83 (4.15%) | 11 (0.55%) | 3 (0.15%) | 11 (0.55%) | 655.65 |

50 Hz saves about **110 ms of callback time per second** (14.4%) with
16.7% fewer updates. Each call costs 2.7% more on average. The 20 ms
budget explains much of the apparent overrun improvement. Against a common
16⅔ ms budget the fraction rose. B2's worst callback included 13.606 ms
sensing and 8.549 ms NPC motion. All outliers remain in the sample.

| Run | Draws with 0 / 1 / 2 / 3 ticks | Streak counts for 0 / 1 / ≥2 | Longest streaks | Multi-step streaks ≥2 draws | Unpaired ticks |
| --- | --- | --- | --- | ---: | ---: |
| A1 | 0 / 857 / 171 / 0 | 0 / 152 / 151 | 0 / 38 / 9 | 8 | 1 |
| B1 | 166 / 1000 / 0 / 0 | 166 / 167 / 0 | 1 / 17 / 0 | 0 | 0 |
| B2 | 161 / 995 / 2 / 0 | 161 / 163 / 2 | 1 / 16 / 1 | 0 | 1 |
| A2 | 0 / 889 / 146 / 6 | 0 / 128 / 127 | 0 / 71 / 11 | 5 | 1 |
| A pooled | 0 / 1746 / 317 / 6 | 0 / 280 / 278 | 0 / 71 / 11 | 13 | 2 |
| B pooled | 327 / 1995 / 2 / 0 | 327 / 330 / 2 | 1 / 17 / 1 | 0 | 1 |

The 0 / 1 / multiple shares were 0 / 84.39 / 15.61% and
14.07 / 85.84 / 0.09%. All callbacks outside complete intervals count
toward physics statistics. Draws with any physics fell from 51.77 to
49.98 per wall second. A draw can still change look, sprites and HUD
without translation. The separate walk below measures actual poses.

## Where the time went

| Run | Script / enemy render / enemy sync / WorldTarget GPU, ms per draw | Player m | Activity commits | Ticks selecting 7 / 8 actors | Rats reporting moved, IDs 14 / 15 / 43 / 44 / 45 |
| --- | --- | ---: | ---: | --- | --- |
| A1 | 2.448 / 0.836 / 0.015 / 11.194 | 70.88606 | 21 | 985 / 215 | 1140 / 1200 / 1140 / 1194 / 1159 |
| B1 | 2.402 / 0.831 / 0.015 / 10.816 | 70.88606 | 20 | 823 / 177 | 985 / 922 / 987 / 948 / 948 |
| B2 | 2.398 / 0.832 / 0.015 / 10.792 | 70.88613 | 21 | 818 / 182 | 935 / 961 / 922 / 974 / 987 |
| A2 | 2.427 / 0.823 / 0.014 / 10.831 | 70.88603 | 21 | 986 / 214 | 1134 / 1152 / 1155 / 1143 / 1140 |
| A pooled | 2.438 / 0.830 / 0.015 / 11.011 | 141.77209 | 42 | 1971 / 429 | 2274 / 2352 / 2295 / 2337 / 2299 |
| B pooled | 2.400 / 0.832 / 0.015 / 10.804 | 141.77219 | 41 | 1641 / 359 | 1920 / 1883 / 1909 / 1922 / 1935 |

Same order in ms per wall second, A 126.19 / 42.94 / 0.76 / 570.01,
B 139.59 / 48.36 / 0.85 / 628.37. More draws consumed some of the saving.
Enemy work is nested. GPU overlaps CPU. These are observer timings,
with no sum across overlapping work or native cost inferred from monitors.
The existing observer reads selection again **after** the timed callback.
Its recorded portion averaged 0.102 / 0.108 ms per tick.

| Physics phase | ms/tick at 60 Hz | ms/tick at 50 Hz | ms/eligible s, 60 → 50 | ms/wall s, 60 → 50 |
| --- | ---: | ---: | ---: | ---: |
| Calendar | 0.133 | 0.142 | 7.99 → 7.09 | 7.99 → 7.10 |
| Sensing | 3.085 | 3.189 | 185.08 → 159.44 | 185.23 → 159.60 |
| Enemy spells | 0.383 | 0.386 | 22.99 → 19.31 | 23.01 → 19.33 |
| Enemy combat | 1.049 | 1.124 | 62.96 → 56.22 | 63.01 → 56.28 |
| Player combat | 0.184 | 0.184 | 11.05 → 9.20 | 11.06 → 9.21 |
| Arrows | 0.020 | 0.020 | 1.18 → 0.98 | 1.18 → 0.98 |
| Magic | 0.011 | 0.011 | 0.64 → 0.54 | 0.64 → 0.54 |
| NPC motion | 3.282 | 3.287 | 196.89 → 164.36 | 197.05 → 164.53 |
| Presentation | 0.925 | 0.938 | 55.51 → 46.89 | 55.55 → 46.94 |
| Player motion | 2.650 | 2.708 | 158.99 → 135.39 | 159.12 → 135.53 |
| Automap | 0.575 | 0.644 | 34.52 → 32.20 | 34.54 → 32.23 |
| Whole callback | 12.762 | 13.113 | 765.74 → 655.65 | 766.34 → 656.32 |

Eligible seconds use measured callbacks × CORE's rounded packet at normal
rate (16,666,667 or 20,000,000 ns), giving 20.0000004 or 20 s per run.
This is reconstructed from the rate, counts and uninterrupted work.
Wall seconds span complete draw intervals only. All five rats were
selected, processed and pursuing on every tick, about 20 s **each**.
Every tick retained 45 residents. No recovery hold, failed travel or
missing clock interval was apparent. The player driver steers per draw.
The `moved` result covered 96.31% versus 95.69% of rat updates.
Wait / blocked wait / search accounted for 376 / 26 / 41 versus
396 / 33 / 2. The course records player distance and rat outcomes,
not individual rat odometry or fragment counts. Trajectories differ.
Activity commits are batched and do not directly measure fatigue.

| Work | 60 total | 50 total | Per eligible s, 60 → 50 | Range/tick, 60 → 50 |
| --- | ---: | ---: | ---: | --- |
| Selected actors | 17,229 | 14,359 | 430.725 → 358.975 | 7–8 → 7–8 |
| Band checks and pose requests, each | 28,160 | 28,160 | 704 → 704 | 8–17 → 10–19 |
| Sleeping probes | 24,206 | 24,206 | 605.15 → 605.15 | 8–13 → 9–15 |
| Due scans | 2,400 | 2,000 | 60 → 50 | 1 → 1 |

Every run paid 14,080 bands and 12,103 probes. The same timed work
arrived in larger groups. Always-active actors received fewer updates. A longer motion request can change contact and later fragments.

**Melee peaks.** Stock 62.5 ms spans 3.75 or 3.125 steps. Reconstruct
the measurement start within a period by testing the 75 possible offsets
on the shared 1/1200 s grid of the setup, physics and period durations.
For each candidate, advance by the rounded packet and count
[actor-offset crossings](../NPC_RELEVANCE_CONTRACT.md#phase-and-continuation)
for the 44 bound IDs (archer `enemy-5` unbound). Only grid positions
25 / 30 / 49 / 25 matched every measured band count in run order.
Use that eligible clock **without** actor offsets for the separate stock
COMBAT opportunity grid. These are inferred timing groups, not measured
attack counts or proof of an individual actor's eligibility.

| Run | Sensing peak ms | Melee peak ms | Mean melee on 320 crossings / other ticks, ms | Callback p95 on crossings, ms |
| --- | ---: | ---: | ---: | ---: |
| A1 | 4.976 | 9.741 | 1.989 / 0.702 | 17.036 |
| B1 | 6.121 | 9.682 | 1.973 / 0.703 | 16.595 |
| B2 | 13.606 | 8.210 | 2.085 / 0.694 | 17.817 |
| A2 | 5.146 | 9.753 | 2.052 / 0.691 | 16.881 |

All four melee maxima fell on inferred crossings. Pooled melee p99
was 3.665 → 3.604 ms, sensing p99 3.783 → 3.863 ms.

## What the player sees

[Startup](../../../main_project/scripts/startup/startup_shell.gd) observes
input and admits unhandled events. The physics callback delivers actions
through [SessionShell](../../../main_project/scripts/session/session_shell.gd)
before ordinary advancement (after settlement on the controlled scheduler
path). [CORE](../../../main_project/scripts/session/session_lifecycle.gd)
rounds scaled elapsed time once to ns. Pending work takes no fresh delta.
The settled packet drives sensing, enemy spells and combat, player combat,
arrows, magic, NPC motion and presentation.
[MOVE](../../../main_project/scripts/move/ground_coordinator.gd) resolves
gait and current facing, checks contact, commits displacement and derives
performed velocity from actual duration. [CHAR activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md)
can settle across multiple updates. The draw loop advances
[look](../../../main_project/scripts/input/view_cursor.gd) and presentation.
A mouse turn can appear before travel takes the new direction.

The separate stock entrance walk used real entry, a 0.6 s settling
sequence before the switch, 0.5 s scheduler warmup with gameplay stopped,
then four seconds at the selected rate. Interpolation stayed off, rendered
VSync 1 and cap 0. Headless and rendered matched all per-rate committed
poses, velocities, contacts, yaw and before/after state excluding wall times.

| Measure | 60 Hz | 50 Hz |
| --- | ---: | ---: |
| Committed steps / draw intervals | 240 / 240 | 200 / 240 |
| Horizontal path / net displacement m | 7.0884 / 0.8081 | 7.0886 / 0.7837 |
| Displacement x, y, z m | 0.2693, 0.0070, 0.7619 | 0.2770, 0.0070, 0.7331 |
| Back / forward moving steps | 53 / 43 | 44 / 36 |
| Jump launch / grounded again, ms | 1733.33 / 2200 | 1740 / 2200 |
| Peak body y / largest vertical camera step, m | 1.4681 / 0.0760 | 1.4680 / 0.0905 |
| Steady intervals repeating body, eye and yaw | 0 / 94 | 15 / 93 |
| Mean nonzero horizontal body / 3D eye step, mm | 73.84 / 73.84 | 88.61 / 88.61 |
| Fresh moving pose gap p95 / max, ms | 17.40 / 17.47 | 33.39 / 33.45 |

Steady intervals have horizontal speed above 0.01 m/s at both draw
endpoints. Compare actual post-draw positions and yaw. Each sampled
body agreed with the latest commit. Both releases stopped travel on the
first eligible step, with small residual camera bob. One jump landed, no
obstruction was reported and health stayed 45. Both settled fatigue
6399 → 6379 with remainder 7,200,000, CHAR simulation +4,000,000 µs and
game +48,000,000 µs. TIME advanced 48,000 ms, plus 0.00096 ms at 60 Hz
from the 80 ns rounding difference at 12×. No save was written.

**Response.** Matched simulated timestamps select the first packet ending
at or after the event. Inject through the viewport immediately before that
update. Grid wait is the calculated simulation delay. Wall timings run
from actual injection to MOVE's committed signal and the first post-draw
showing that response. These clocks cannot be added. The turn row uses
the first MOVE commit with new facing, after the camera already turned.
Space release at 1816 ms did not initiate a second jump.

| Edge at simulation ms | Grid wait ms, 60 / 50 | Commit ms, 60 / 50 | Draw ms, 60 / 50 |
| --- | ---: | ---: | ---: |
| S down 207 | 9.67 / 13 | 7.06 / 7.04 | 17.18 / 17.14 |
| Mouse +10° 713 | 3.67 / 7 | 23.54 / 23.17 | 17.37 / 16.93 |
| S up 1089 | 11 / 11 | 6.89 / 7.49 | 15.96 / 17.14 |
| Jump 1731 | 2.33 / 9 | 9.59 / 11.23 | 18.00 / 15.93 |
| W down 2967 | 16.33 / 13 | 7.45 / 7.86 | 17.11 / 16.62 |
| W up 3695 | 5 / 5 | 7.02 / 8.86 | 15.84 / 17.80 |

A separate two-second rendered sample sent four S presses and releases
after draws at the first opportunity past 105, 248, 437, 608, 803, 991,
1209 and 1377 wall ms. Actual dispatch times vary with draws. All eight
responded on their first eligible update. Injection to commit averaged
7.18 / 9.58 ms and to draw 15.92 / 18.58 ms. One 50 Hz release took
24.10 / 33.26 ms to commit / draw. At 60 Hz the slowest draw took 17.43 ms.
These eight samples include scheduler wait, with no device, display scanout
or human reaction measurement. For uniformly phased input the ideal mean
wait alone rises from 8.33 to 10 ms. Individual events can go either way.

## Detection and continuation

The production classifier with controlled providers and independent
integer reference paid initial classification plus 16 deadlines per second
at each rate. It checked ordered pose reads and next deadlines on every
packet. For `enemy`, boundaries 28.052 and 90.552 ms arrive on updates
ending 33.333 / 40 and 100 / 100 ms respectively. The existing 60 Hz
checks remain. Matched 200 ms tests include pause and exact retry.

| Exposure in eligible ms | First perception in ms, 60 / 50 Hz |
| --- | --- |
| Sustained approach from 30, then separate trial from 45 | Sight 33.33 / 40, then 100 / 100 |
| Far glimpse [30,38) | Sight 33.33 / missed |
| Far glimpse [36,46) | Missed / sight 40 |
| Closed door from 30, no prior contact | Neither |
| Same door with prior contact | Hearing 33.33 / 40 |
| Wake at 65, next routine sample 100 | Sight 66.67 / 80 |

Wakes bypass the deadline but still need the next eligible update.
Each acquisition immediately selected the player with 12.5 s of pursuit.
Only a seen glimpse requested its controlled passing Chameleon roll.
Phasing itself uses no RNG. Different observed opportunities can change
subsequent rolls and encounters. These checks do not establish identical
gameplay, startup or cold continuation at 50 Hz.

## Player check

The deciding check is a blinded, order-reversed pair at each rate on
the same display with physical input in disposable processes. From
**Explore Privateer's Hold**, back away from the north wall, look slightly
right past a fixed rock edge, stop, jump and walk back. Watch the edge
during travel and release. Then circle the pursuit room while looking
inward and change direction near contact. The five-rat density is authored
for testing. The commands below simulate input and provide no player
setting. Reconsider only if the player consistently prefers the chase
and finds the repeated poses and stop response acceptable on the walk.

Before adoption, check a genuine 50 Hz cold start and a short angled
stair, jump, wall and moving-door crossing with full collision, practice
and fatigue. Test a tap across focus loss, mouse and controller turns,
one wind-up crossing with range loss, a swept arrow and spell impact,
timed magic expiry and matching animation/audio markers. Exercise a
modded gait and independent band/probe and attack periods. Compare a
settled mixed cold SAVE to uninterrupted play at each rate, including
the prior 60 Hz generation, pending wake, motion, cooldown, deadline and
RNG deltas. Recheck compatibility before changing any default.

The fixed 60 Hz assumptions are in tests. `ph_stair_feel_cases.gd`
divides velocity by 60, `ph_rat_kiting_cases.gd` uses 720 steps and
1/60 look, motion and pursuit thresholds, and
`ph_population_relevance_cases.gd` checks a 16-packet continuation and
16,666,666–16,666,667 ns first step. Keep these baselines. Compare new
traces within each rate using actual delta and matched elapsed windows
across rates. Production uses elapsed time but still samples input,
contact and intent on discrete updates. Longer steps can cross a
[marker](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) with different geometry.

## Verification ledger

Godot 4.7.2 stable `ed1daf0bf` Windows console SHA-256 prefix
`c8f0a6bc45a19b33`. Each command used a new process with isolated
APPDATA, LOCALAPPDATA, log and output under `main_project/tests/.runs/`.
H and R mean headless and rendered. For the first table prepend
`ph-rate-headless-` or `ph-rate-rendered-` to each ID.

```powershell
$godot = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe'
# Set APPDATA and LOCALAPPDATA to roaming and local inside each fresh $run.
# Run each independently with --headless for H and without it for R.
& $godot --path main_project --script res://tests/ph_ai_cost_control_cases.gd --log-file "$run/engine.log"
& $godot --path main_project --script res://tests/npc_relevance_cases.gd --log-file "$run/engine.log"
```

| Check / test SHA prefix | H root ID | R root ID | Result each |
| --- | --- | --- | --- |
| Rate control `9acf5045fdd3e377` | `7e93957b392140b5ae8689583ee0e215` | `e7c4215232514a5182ee68db2e835917` | 20 passed |
| Relevance `bff7ce009c0fbd52` | `1a622464675e48878ac5a869447beec3` | `35d77a2836f04afeaf929ff5df81a79e` | 2708 passed |

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
# Separate walk commands use -Mode headless or rendered and one of the two stages.
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus rate-walk-60 -TimeoutSeconds 180
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus rate-walk-50 -TimeoutSeconds 180
```

For this table prepend `ph-population-rendered-` or
`ph-population-headless-`. SHA prefixes identify `natural-frames.json`
for timed runs and `result.json` for walks.

| Run | Crowd suffix or walk stage | Root ID | SHA prefix | Passed |
| --- | --- | --- | --- | ---: |
| R setup | `-SetupOnly` | `ae0e78b27bd34891b57b9f70bde44d8c` | Before switch | 75 |
| R A1 | `-DiagnosticPhysicsHz 60` | `3577159b54fa4b21944c725a31bf15f3` | `4d6f15b9d76e5abf` | 85 |
| R B1 | `-DiagnosticPhysicsHz 50` | `6a3d548490a443d0b76838627c1f1509` | `a9423588036f85ed` | 85 |
| R B2 | `-DiagnosticPhysicsHz 50` | `862c2af27b1e4a30bfc092a602e9020a` | `62f272e3fe047a13` | 85 |
| R A2 | No override | `8b07079716ff429e98c616880cc58d4a` | `620c9516dae403ff` | 85 |
| H | `rate-walk-60` | `bf1f957cbd3c48d19aacf994d25558b8` | `33285cd8cc0819b2` | 23 |
| H | `rate-walk-50` | `d7aef75a868e493ba6cc0aed8eea0f7f` | `dbe902e1ef15590e` | 23 |
| R | `rate-walk-60` | `1e58efcedf754974a17eefba7ae0b4b7` | `b269faf6885e5b67` | 36 |
| R | `rate-walk-50` | `f1d63dfd51584a0984df4bb6afce5fa4` | `586abe5f210f09e3` | 36 |

All population roots retain guarded classic manifest `cc94fd2116ccd2c6`
and `source-identity.json`. Crowd/setup identity `b06951ef4de07328`,
walk `5a3d9041132ec193`. Both used full adapters, DATA opening, 32 zero
gameplay seed bytes, stock content except the disposable crowd layout,
D3D12 Forward+ UHD 630 when rendered. Crowd used 1152 × 648, VSync 1,
max FPS 0, flat PH geometry, 45 residents/bodies/sprites at setup,
all AI, cosmetic seed 241216 and unchanged draw-driven running/look.
Sequential, no profiler, concurrent work or added timing probes. Entry
preceded the switch. Three manual 1/60 steps precede 3 s natural warmup
and 20 s collection. Each timed run observed its selected rate and restored 60 Hz.
A2 started at 60 without override. Four end captures showed the room,
rats and HUD. Headless logged the known root certificate store diagnostic.
Rendered stderr was clean.

**Fixture fixes and reuse.** Additional `ph-rate-headless-` IDs
`c804b6d209ba4f85a2ad4f76384094e2` (relevance parse failure, fixed explicit
type) and `ecd481700eab4e80b044a85d026f7563` (initial walk `--check-only`
passed). `ph-population-headless-7ecf040f79eb4c7c8459139d3327978d`
failed the turn check. Window stretch produced 18° and forward travel
met the cave wall before release. The final fixture injects viewport-local
mouse units, backs into open space first and checks every movement edge.
These are the only superseded trials. Walk dispatch in `ph_population_cases.gd`
and `verify_ph_population.ps1`, new `ph_rate_walk_cases.gd` and standalone
`npc_relevance_cases.gd` are the only changed test inputs. None alter
the measured crowd path. Explicit rate overrides still rejected walk,
stairs and filtered AI before launch. No production, preference, DATA,
mod, interpolation, VSync, SAVE, classic or reference changes.

Test observers exist for their sample, disconnect on exit, release keys
and leave traces only in diagnostic results. Session retirement releases
the roster. No new runtime state or SAVE boundary. Retained 144 files
(58,408,417 logical bytes) in these 16 roots only. Verified archives
preserve inputs. Removed disposable storage and unrelated preview images,
kept the four reviewed captures, logs, identities and raw evidence.
No copied builds, historical cleanup or global inventory.

[PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
[IMP-024](../tasks/IMP-024.md) updated with this ledger. Prior acceptance
stands. Human review, PH, parent, real-provider, native and settled preview
joint checks, environmental presentation and M2 remain open, including
point 7's separate full writer acoustic and reader motion-cache issues.
Comprehensive verification, broad sweeps and Windows debug/release exports
remain **deferred, awaiting explicit user instruction and authorization**.
