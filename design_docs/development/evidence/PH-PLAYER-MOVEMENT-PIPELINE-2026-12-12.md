# PH performance 12 — Player movement at 60 Hz

2026-12-12 · [IMP-012](../tasks/IMP-012.md) · base `d5ef89d8db521b8c5db0231fc38830619bc373a1`

**Keep the changes.** Across three natural rendered chases per version
the player step saved 0.355 ms on average (13.2%). All three improved
means, medians and p95s beat every fresh control. Fixed movement and
actor results matched. The worst player spike increased to 7.525 ms.
There is no guarantee on tail latency or sustained FPS.

## Natural chase

Each fresh run passed 85 checks. `frames-crowd`, flat terrain, 3 s warm-up
then 20 s, 1152×648, VSync 1, no cap, 60 Hz. Zeroed 32-byte seed and
DATA opening clock. All 45 residents and all five pursuing rats on every
measured tick, full adapters, AI details, world, sprites, HUD and map.
No extra timers or competing verification. Order A1 A2, B1 B2, then A3
B3 to check variance. A3 used the original seven scripts verified against
A1 on the later test tree. The new kiting-only trace does not run here.

| Run | Rendered ID | SHA-256 prefix of natural-frames.json | Travel m | Commits |
| --- | --- | --- | ---: | ---: |
| A1 | `77f845a6a25e43c2b8988b031237818b` | `e49d3d9b7aca5dcf` | 70.886101 | 21 |
| A2 | `9f9337f89842407c90f6c8d495e0eb81` | `3c62bb88181f284e` | 70.886071 | 21 |
| A3 | `8714ce203c96400ca095032975643b2d` | `5f37b7e536201ea1` | 70.886037 | 22 |
| B1 | `16b16b0eb9eb435b8ecbc6cefc470557` | `ff4f5a850c8a5bed` | 70.945127 | 21 |
| B2 | `72bb232a48a448f6b504318dbd9a8535` | `a4327ac3a45281cd` | 70.886112 | 21 |
| B3 | `d39ea4cdc3ad47dda60261a31de5599b` | `19993180dab17949` | 70.886115 | 20 |

Times in ms are mean / median / nearest-rank p95 / p99 / worst. Pooled
rows use raw samples. Overruns count strictly more than 1/60 s. No player
step alone exceeded that limit.

| Run | Ticks | Player | Whole physics callback | Over |
| --- | ---: | --- | --- | ---: |
| A1 | 1200 | 2.729 / 2.596 / 3.500 / 4.417 / 5.427 | 12.517 / 12.194 / 14.881 / 16.807 / 27.082 | 14 |
| A2 | 1200 | 2.709 / 2.633 / 3.265 / 4.008 / 5.363 | 12.401 / 12.114 / 14.476 / 17.490 / 22.687 | 18 |
| A3 | 1200 | 2.629 / 2.558 / 3.091 / 3.495 / 4.455 | 12.151 / 11.899 / 14.222 / 15.658 / 23.511 | 7 |
| A | 3600 | 2.689 / 2.598 / 3.310 / 4.013 / 5.427 | 12.356 / 12.076 / 14.486 / 16.807 / 27.082 | 39 |
| B1 | 1201 | 2.330 / 2.220 / 2.619 / 5.380 / 7.525 | 11.835 / 11.496 / 14.350 / 16.649 / 21.900 | 12 |
| B2 | 1200 | 2.402 / 2.291 / 2.854 / 4.516 / 6.822 | 12.088 / 11.764 / 14.522 / 15.970 / 19.407 | 6 |
| B3 | 1200 | 2.270 / 2.205 / 2.583 / 3.070 / 3.675 | 11.744 / 11.514 / 13.609 / 14.940 / 20.874 | 4 |
| B | 3601 | 2.334 / 2.239 / 2.746 / 3.784 / 7.525 | 11.889 / 11.595 / 14.186 / 16.143 / 21.900 | 22 |

| Run | Draws | Frame | Over | Multi-step draws | FPS |
| --- | ---: | --- | ---: | ---: | ---: |
| A1 | 1084 | 18.449 / 16.993 / 29.629 / 35.206 / 49.099 | 659 | 110 | 54.2 |
| A2 | 1129 | 17.727 / 16.697 / 28.358 / 32.539 / 42.312 | 580 | 71 | 56.41 |
| A3 | 1181 | 16.932 / 16.570 / 19.020 / 28.077 / 30.687 | 512 | 18 | 59.06 |
| A | 3394 | 17.681 / 16.701 / 27.817 / 32.082 / 49.099 | 1751 | 199 | 56.56 |
| B1 | 1193 | 16.766 / 16.638 / 19.102 / 23.396 / 38.361 | 534 | 9 | 59.64 |
| B2 | 1178 | 16.963 / 16.447 / 19.854 / 28.081 / 39.145 | 468 | 24 | 58.95 |
| B3 | 1199 | 16.667 / 16.548 / 18.360 / 19.784 / 24.923 | 479 | 0 | 60.0 |
| B | 3570 | 16.798 / 16.564 / 19.102 / 23.514 / 39.145 | 1481 | 33 | 59.53 |

Steering follows draws. Path and encounter timing can vary even at equal
distance. B1 had an extra step. The other phases together saved about
0.11 ms on average. A3 already reached 59.06 FPS. The observed gain
in frame pacing cannot all be credited to MOVE.

The first two comparisons had **worse** pooled player p99 (4.223 to
4.975 ms). Some peaks were 15 ticks apart. B3 had no step above 4 ms,
so the three-run p99 fell, but there were still 24 steps above 5 ms
in B1–B3 versus three in A1–A3. Of the 39 / 33 player ticks above
4 ms, nine / three coincided with physics overruns. A's worst callback
included 11.156 ms of presentation, B's 5.810 ms of NPC movement.
The instrumented runs did not reproduce the same pattern. Aggregate
commit counts cannot identify individual spikes as settlements.

## Where the time went

Instrumented rendered chases PA `2f3d620aff814850bcd89606d89a7b80` and PB
`bdaaa070723f473b89b83c43f654edf5` used the same setup, 85 checks each.
Temporary microsecond timers and branch counters ran from just before
session work through the synchronous player call. `stages.json` contains
one row per callback. These parent and child spans **overlap**. Costs are
µs per measured tick, including zeros. Counts are calls across 1,200 /
1,201 ticks. Use these to compare work, not to predict FPS. PB predates
minor cleanup of the narrow CHAR projection, script checks and stale LOC
rejection. The final uninstrumented run covers the delivered paths.

| Scope | A / B calls | A µs | B µs |
| --- | ---: | ---: | ---: |
| player | 1200 / 1201 | 2981.2 | 2636.11 |
| coordinated | 1200 / 1201 | 2750.64 | 2420.74 |
| inspect | 1200 / 1201 | 138.97 | 105.14 |
| first water | 1200 / 1201 | 99.6 | 65.8 |
| breathing | 1200 / 1201 | 96.27 | 63.83 |
| LOC feet | 2400 / 2402 | 71.85 | 39.59 |
| LOC eye | 2400 / 2402 | 51.7 | 25.02 |
| magic inspect | 1200 / 1201 | 12.23 | 12.51 |
| traits | 1200 / 1201 | 38.01 | 37.06 |
| native traits | 2400 / 2402 | 30.45 | 30.98 |
| magic traits | 2400 / 2402 | 17.93 | 18.23 |
| air traits | 1200 / 1201 | 56.01 | 55.79 |
| air refresh | 1200 / 1201 | 34.39 | 35.51 |
| magic air | 1200 / 1201 | 9.61 | 9.59 |
| magic breath | 1200 / 1201 | 8.07 | 8.18 |
| traversal exit | 1200 / 1201 | 74.28 | 30.24 |
| capability | 1200 / 1201 | 29.52 | 23.56 |
| restriction | 1200 / 1201 | 38.63 | 33.09 |
| restrict cap | 1200 / 1201 | 18.75 | 13.83 |
| mechanisms | 1200 / 1201 | 185.43 | 148.13 |
| posture | 1200 / 1201 | 116.52 | 116.32 |
| gait | 1200 / 1201 | 307.38 | 308.14 |
| gait schema | 1200 / 1201 | 28.71 | 29.72 |
| intent | 1200 / 1201 | 25.06 | 25.23 |
| selected | 1200 / 1201 | 131.11 | 130.86 |
| reference | 1200 / 1201 | 95.82 | 95.92 |
| copy gait | 2400 / 2402 | 15.3 | 15.29 |
| source | 1200 / 1201 | 3.64 | 3.58 |
| rule context | 3621 / 3623 | 63.05 | 61.84 |
| copy registry | 3621 / 3623 | 18.16 | 18.74 |
| rule invocation | 3621 / 3623 | 54.21 | 55.61 |
| air preparation | 1200 / 1201 | 131.69 | 115.56 |
| proposal | 1200 / 1201 | 44.78 | 45.15 |
| proposal check | 1200 / 1201 | 93.53 | 80.25 |
| custody | 1200 / 1201 | 31.26 | 26.56 |
| advance | 1200 / 1201 | 611.71 | 564.11 |
| context commit | 1200 / 1201 | 21.11 | 12.9 |
| posture commit | 1200 / 1201 | 88.23 | 90.75 |
| support admission | 1200 / 1201 | 90.45 | 86.2 |
| support commit | 1200 / 1201 | 80.66 | 75.04 |
| support candidate | 2400 / 2402 | 145.1 | 133.01 |
| follow | 2400 / 2402 | 59.23 | 35.39 |
| retained placement | 1200 / 1201 | 30.61 | 30.37 |
| merge classify | 1200 / 1201 | 24.06 | 24.71 |
| pending | 1200 / 1201 | 16.69 | 17.25 |
| proof | 1200 / 1201 | 17.52 | 7.74 |
| stage before capture | 1200 / 1201 | 19.95 | 19.78 |
| capture | 1200 / 1201 | 47.7 | 48.75 |
| copy capture | 1200 / 1201 | 11.89 | 12.33 |
| bridge proof | 1200 / 1201 | 19.53 | 19.9 |
| preview | 1200 / 1201 | 305.05 | 247.21 |
| preview check | 1200 / 1201 | 82.18 | 72.13 |
| preview custody | 1200 / 1201 | 36.06 | 36.83 |
| preview clock | 1200 / 1201 | 16.2 | 15.32 |
| preview segment | 1200 / 1201 | 53.51 | 4.59 |
| preview rate | 1200 / 1201 | 94.54 | 97.61 |
| intake | 21 / 20 | 11.8 | 10.34 |
| release | 21 / 20 | 5.31 | 4.67 |
| boundary | 19 / 18 | 16.09 | 13.97 |
| staged | 1200 / 1201 | 16.66 | 16.2 |
| view origin | 1200 / 1201 | 67.21 | 57.37 |
| feedback | 1200 / 1201 | 33.06 | 31.89 |
| bob | 1200 / 1201 | 10.99 | 10.85 |
| view route | 1200 / 1201 | 57.38 | 46.76 |
| last | 1200 / 1201 | 15.86 | 15.82 |
| signal | 1200 / 1201 | 27.91 | 28.05 |
| copy observer | 1200 / 1201 | 10.64 | 10.7 |

All timed chase steps were moving crouched runs. There were 1,179 /
1,181 compatible merges, no changed-kind split, blocked step, transition,
posture change or run fallback. The extra 16 / 13 stand checks were
climb-related. The outer timer still includes feedback, camera work and
observers after the calendar and before map discovery.

- Ordinary player time outside either settlement group averaged 2,964 /
  2,623 µs. On 19 / 18 in-step settlement ticks it averaged 4,055 /
  3,535 µs. The boundary alone cost 1,016 / 932 µs per call. Across
  both phases CHAR intake and release averaged 674 + 303 / 621 + 280 µs
  per settlement. Two earlier settlements per run occurred in session
  processing alongside enemy combat. Intake plus release took 1,028 and
  998 / 1,008 and 963 µs there. The explicit enemy and player attack
  flush sites did not fire. The archery and casting checks ran every
  tick. No work moved out of the player timer.
- Traversal inspection checks MAGIC and current water. The bridge then
  reads native traits twice including the air refresh, with separate
  MAGIC capability checks for air and for breath. That is five live
  MAGIC samples per step. Each water pass reads both feet and eye.
  Between passes are callbacks including gait and TIME preparation.
  A qualified dry assembly only skips looking through an empty water
  collection. Changed bindings, wet assemblies and inherited providers
  still need their own answers. The traversal-exit span includes reading
  the current capsule base to update slow-fall protection.
- Selected gait and standing walk reference keep separate profile copies,
  validated RULE dispatch and live speed sources. Registry rows include
  other formulas in these phases, including activity. Two gait copies
  cost about 15 µs total. There was no evidence that freezing a provider
  or reusing one result for the other call would be valid.
- Each step took four support probes, one for the initial air and support
  decision, one at commit after the callbacks and two along candidate travel. No additional
  bounded, mechanism or actual-position fallback probe fired in this
  chase. Each ordinary probe retains the centre and four footprint
  samples. One edge parameter object per probe saves twelve constructions
  per step. No ray result survives the probe. Idle source transforms use
  exact equality before the original tolerance checks. Mechanism timing
  includes the old snapshot read in A and excludes the narrow serial read
  in B. Compare total player time for that change.
- The stock path avoids two full placement snapshots per step and skips
  exporting a full ticket and physical state to read just the necessary
  fields. The actual placement request and result still have independent
  retained copies. Exact zero-distance follow and a full unobstructed
  same-endpoint view cast reuse proofs inside a synchronous query. There
  were two view sweeps per tick. A clipped or rounded prefix still sweeps.
  Commit rechecks current session, pose, shape, mode, transport, air
  history, geometry, support, initial volume, desired and actual posture
  and pending stand after provider calls.
- On the ordinary path four deep activity copies become three. MOVE
  keeps the final private proposal as proof and a separate pending
  aggregate. TIME receives a detached capture argument and keeps its
  own copy. The three staged/result copies and detached signal payload
  remain. See the [activity contract](../ORDINARY_ACTIVITY_STATE_CONTRACT.md)
  for consumers and release. Preview and intake use the same resolved
  priority selector. Removing the dummy segment saves about 49 µs on
  selection alone. Rates, proposals and performed proofs still validate.

### Walk, contact and settlement branches

Temporary headless 60 Hz cave diagnostics
`b0608256cf6540a0a07f8ab83653771a` / `dc1ed05b655c4d6ea2d78219f3fd9eea`
passed 24 checks each. After the normal 240 steps the probe turned north,
toggled left Ctrl on ticks 0, 8, 84 and 149, held W on [15,79) and S on
[94,141) for 172 more ticks. Both sequences matched exactly on recorded
body, velocity and contact, plus posture, visual position and actual speed
in the extension. An earlier diagnostic `05fae807d25a4cae90bc03a97627459e`
sent unlocated Ctrl and is excluded from stance evidence.

| Branch | Ticks each | A player µs | B player µs |
| --- | ---: | ---: | ---: |
| Moving without stance or settlement | 179 | 3084 | 2279 |
| Stopped without stance or settlement | 169 | 2610 | 1895 |
| Blocked including 23 follow-clearance stops | 24 | 3509 | 2915 |
| Air or landing | 29 | 2986 | 2222 |
| Changed height | 4 | 2351 | 1963 |
| Split | 8 | 4279 | 2982 |

Rows can overlap. The 399 merges and eight splits occurred at the same
cadence. Split classification cost 17 / 9 µs per split and its settlement
1,014 / 828 µs. Eleven settlements in ten ticks averaged 682 / 543 µs
for intake and 250 / 247 for release. This small, instrumented pair is
sensitive to scheduling. Use the repeated natural runs for the decision.

## Focused evidence

[Assignment and exact commands](../handoffs/PH-POLISH-PLAYER-MOVEMENT-PIPELINE-PROMPT.md).
Windows Godot 4.7.2.stable.official.ed1daf0bf console, SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`,
D3D12 Forward+ on Intel UHD Graphics 630 for rendering. Isolated APPDATA,
LOCALAPPDATA, logs and user data. Classic source `C:/Games/Daggerfall/arena2`.
IDs below select `main_project/tests/.runs/ph-population-<mode>-<ID>`
unless specified. Each successful PH population root contains input hashes,
fixture, report and logs. No change to reference or classic inputs, installed
dependencies, published stock data or the simulation rate.

- Before runtime edits the console headless validation-policy smoke passed
  1,564 checks and rendered chase setup `336440a9442d4ea59cd796ba71261223`
  passed 75. Two fresh chase controls and the rendered cave control preceded
  production edits. The original 706 source inputs, 58 classic hashes and
  engine matched the retained point 11 fixed run despite different Git
  metadata. Preserve point 11's NPC evidence within its original scope.
- `main_project/tests/.runs/ph12-player-1602` holds the short console
  driver, input hashes, diagnostic scripts and logs. Separate headless H
  and rendered R runs passed 1,762 checks **each** before the final validator
  guard with `--path main_project` and `-s res://tests/<name>_cases.gd`.
  Counts were validation_policy
  1,635, player_preparation 48, player_water_policy 43 and
  source_mechanism_idle 36. These cover activity priority and live gates,
  exact equivalent steps, start and endpoint query counts, stopped input,
  a wall, clearance changes between proposal and commitment, current water
  on one ticket, rejection and mechanism behavior. The stationary capsule
  used one volume check instead of three and no sweep. A fully clear camera
  cast needed two volumes instead of three and no repeat route. The clipped
  result stayed exact. The qualified dry pair took two live LOC checks
  instead of four. Unqualified replacement water rejected and the qualified
  wet result matched the full query at the same ticket.
- Headless validation `47dc1ec95f4c4372b0a145e828511048` passed 105 checks,
  including real publication, installed and loose selection, proposal
  rejection, changed-source split, invalid clock, SAVE flush and a failed
  post-CHAR release. Only TIME's copy is disturbed in that test. Exact
  retry clears outstanding work without a second move, debit, practice
  award or RNG advance. At 5,000 settlements the activity state was still
  12 fields and 371 bytes. Headless validation-rule
  `dc9238fc45d9449bb53520b557943f05` passed 40 checks including selected
  formula failure and ordered dispatch.
- Headless kiting used `-BaselineRun main_project/tests/.runs/ph-population-headless-33c80c154132418eb58f469c8aa6a459`
  for both `b08900cf722f4b898ea0b5e4d12e2058` before and
  `abb704fe76cf4b3ea343d41f632428fe` after, 65 checks each. All three
  traces match byte for byte across the three runs. SHA-256 prefixes
  are `7bd2221932963c62` for behavior, `57a0ab379e94741a` for detail
  and `5fe6109c225e2916` for settled activity. They cover tracks, poses,
  movement, combat, RNG, pools, clocks, breath, remainders and practice.
  Separately, all 720 per-step actor result arrays matched
  (`502743dcb247977e`, sorted JSON). The two new runs also match on
  supplemental `kiting-player-steps.json` (`52b548fab03dfac0`) including
  performed velocity, gait, posture, view and feedback. Travel was
  41.420924 m with 15 commits. Mean player time was 2.417 / 2.130 ms.

The final launcher-only edit compares the supplement whenever the retained
kiting baseline has one. The study's `player-assert.ps1` exercised the two
actual comparison blocks offline with the original and supplemental
baselines, matched output, deliberate mismatch and changed baseline.
All passed. The launcher SHA-256 prefix changed from `9cd0d46f08be8e61`
to `cb44caf9330a45f6`. This changes offline comparison only. Fixtures,
runtime inputs, measured sections and original digests are unaffected.

### Camera and cold contact

Rendered rate-walk-60 `c641c4557e6e43d6b2d4740ac33cf56d` /
`731d09fb246046a8857704f7467700ff` passed 36 checks each, VSync 1,
cap 0, interpolation off. The seven input edges and all 240 commits
matched excluding wall time. Both covered 7.089037 m, turned 10°, jumped
and landed once and stopped with equal state, clocks and fatigue remainder.
All 239 shared draw ticks had identical camera, body and yaw. Across 240 /
239 draw intervals the camera and body never repeated together on the
94 / 93 steady moving pairs. Peak camera vertical delta was 0.075972 m
in both. The eight separate draw-triggered edges reached the next commit
in 6.89–7.37 / 6.35–7.02 ms and both had zero repeats in 36 moving pairs.
These are software observations, without a display latency guarantee.

Movement IDs select `main_project/tests/.checks/ph-movement-rendered-<ID>`.
The requested contact run `23251ad9100d446d8a1a7fe3ad9f7f7f` passed
21 writer checks on the ordinary entry, then the upper central hall
survey, bookcase stair approach and on-foot side ramp. It saved character
2, slot 1, generation 2 at (38.11449, 26.76358, -38.92229). The cold
reader **failed** the final walk test. This populated route saved 36/45 HP.
Walking off toward +Z produced a 13.060558 m drop and 40 damage.
The same generation on the original seven runtime scripts in
`9498452882294c8ca17fc1dccb2befb7` reproduced death at exactly the same
position. Neither reader is counted as passing.

The launcher now accepts that successful side-ramp writer as a separate
replay source. Run the following before compacting the writer, or restore
its archived `user` subtree to the original disposable root first.

```powershell
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route replay -ReplayFrom main_project/tests/.checks/ph-movement-rendered-23251ad9100d446d8a1a7fe3ad9f7f7f -TimeoutSeconds 300
```

The corrected cold reader `daf024f1e60247e2aa021d5fb793e396` passed 21
checks using that generation. It cast the explorer's actual Lesser Healing
once at the unchanged saved lip, spending 5 magicka to reach 45 HP.
No pose or pool assignment, simulated immunity or damage change. It left
support, landed at (34.13687, 13.70302, -33.13904), lost the same 40 HP,
retained 5 and walked 0.836802 m with no recovery. All 144 sampled
capsule volumes were clear. This reuses the passing writer and exercises
the same cold reader in a separate process. The continuous route from
the cave to this survey is outside that evidence.

### Final validator isolation check

A custom CHAR implementation could keep the proposal supplied to its
validator. Stock CHAR performs a pure schema check. The final
`_valid_ground_proposal` passes a deep copy to every other implementation
before MOVE takes ownership of the proof. The two final validation_policy
runs (headless and rendered, `final-validation-H` and `final-validation-R`)
passed 1,639 each including mutation after return and rejection.
Headless validation `f2b0e2edb8ce45da98d78735caccce85` passed 105 again.

This adds a dispatch check on the stock path. It leaves the stock argument,
result and call order identical. Fixed kiting, cave and cold-reader evidence
above is from before that guard and is reused for unchanged behavior.
The final timings were checked separately using the original command.
Rendered `baf4e17dddfd4c159436e7bf403f2961` passed 85 checks,
`natural-frames.json` SHA-256 prefix `c35ff50f344bb51c`. Travel was
70.886130 m with 21 commits, 45 residents and five pursuing rats throughout.

| Final run | Samples | Mean / median / p95 / p99 / worst ms | Over |
| --- | ---: | --- | ---: |
| Player | 1200 | 2.410 / 2.290 / 2.899 / 5.220 / 6.616 | 0 |
| Physics | 1200 | 12.113 / 11.785 / 14.860 / 16.904 / 20.151 | 16 |
| Frame | 1179 | 16.950 / 16.420 / 20.054 / 28.801 / 39.277 | 464 |

59.00 FPS, 24 multi-step draws. Mean player time was 10.4% below
the three-control mean. Five of 21 player steps above 4 ms coincided
with physics overruns. The first six of those player spikes were 15 ticks
apart. Including this extra run with B1–B3 gives 2.353 ms mean but
4.418 ms p99 against 4.013 ms in controls. Spikes also clustered in
unchanged sensing and NPC movement phases. Timing alone does not identify
a cause. The gain is in recurring work. Occasional long steps remain a
performance issue.

### Retained evidence

`ph12-player-1602/owned.json` lists the 25 new roots. The first temporary
rendered profiler `8cb6cb4095124a63bb9282691c904d3b` failed before
setup on a timer script error. Its logs are archived. Development syntax
checks and this failed probe carry no passing claims. The headless console
also logged the launcher's allowed Windows certificate-store warning.

All owned children exited. The focused cleanup checked path containment,
reparse points and inactivity. It retained source identities, reports, logs,
unique inputs and captures, verified 230 entries in 24 archives, removed
47 temporary source backups and kept a hash mapping for 98 identical setup
image copies. The study's `retention.json` also records 84 transparently
compressed JSON files. No copied project, runtime cache, export or active
timer remains. No historical inventory or global size measurement.

## Changed files and limits

- Under `main_project/scripts/`, MOVE changes are in `move/ground_coordinator.gd`,
  `move/placement_authority.gd`, `move/mechanism_motion.gd`,
  [GROUND](../../../main_project/scripts/move/GROUND.md) and
  [POSTURE_SURFACES](../../../main_project/scripts/move/POSTURE_SURFACES.md).
  LOC changes are `loc/dungeon_assembly.gd` and
  [DUNGEON_CONTEXT](../../../main_project/scripts/loc/DUNGEON_CONTEXT.md).
  CHAR changes are `char/actor_state.gd`, `char/activity_math.gd` and
  `char/activity_owner.gd`. The activity contract, IMP-012 and
  [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) link this record.
- Under `main_project/tests/`, changed cases are `validation_policy_cases.gd`,
  `player_preparation_cases.gd`, `player_water_policy_cases.gd`,
  `ph_validation_cases.gd`, `ph_rat_kiting_cases.gd` and
  `ph_movement_cases.gd`. Replay selection and identity checks are in
  `main_project/tools/verify_ph_movement.ps1`. The optional supplemental
  trace comparison is in `main_project/tools/verify_ph_population.ps1`.
- No new SAVE fields or migration. Prior IMP-012 acceptance stands.
  Human review, PH acceptance, named real-provider integrations, IMP-024
  and M2 joint gates remain open. The separate full writer opening and
  acoustic failures and full reader motion profile-cache mismatch from
  [point 11](PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md) remain unresolved.
  Comprehensive verification, broad sweeps and Windows exports are
  **deferred, awaiting explicit user instruction and authorization**.

### Player review

Enter Explore Privateer's Hold. Back away from the entrance wall, turn
into the cave, walk, hold Shift to run and release movement abruptly.
Look for drift, bob after stopping or extra footfalls. Toggle left Ctrl
under an overhang, request standing there and walk clear. Approach the
first doorway at an angle, slide along its jamb and go through. Take the
stairs up and down, stop partway, then save on a clear tread. Load it
from a fresh launch, check facing and eye height, and walk on. In the
upper hall, use the bookcase stairs to check the side ramp from safe
ground. A drop over the lip can kill a wounded explorer.
