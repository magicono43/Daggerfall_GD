# PH enemy sprites and scenery, 2026-12-12

[Point 6](../handoffs/PH-POLISH-SPRITE-BILLBOARD-PERFORMANCE-PROMPT.md)
on `020d8e8` with the handoff and IMP-024 preparation note already present.
Earlier scheduling, movement, sensing, validation and HUD work stayed active.
The retained renderer selects enemy art on the CPU, uses native Sprite3D
billboarding and keeps CPU MultiMesh orientation. No gameplay, data, mod
policy, dependency, physics, clock, HUD, SAVE or audio changes.

## Measurements

Windows Godot 4.7.2 stable ed1daf0bf console `c8f0a6bc45a19b33`, D3D12
Forward+ UHD 630, 1152 × 648, 60 Hz, VSync 1, max FPS 0. Production
composition, DATA opening, zero gameplay seed, cosmetic seed 241216, all AI,
45 bodies/sprites, five pursuing rats, flat 20 s running/look driver.
Separate launches with disposable storage. No profiler or additional counters
in the natural measurements. All run IDs refer to `main_project/tests/.runs/`.

Values in ms are mean / median / nearest-rank p95. Parentheses give population
standard deviation. FPS uses complete draw intervals. A is enemy-only and B is
A plus CPU scenery. G is the rejected GPU prototype on the same Classic course.

| Build | Draws / FPS | Frame (SD) | Script | Enemy render | Steps 0/1/2/3 |
| --- | ---: | --- | --- | --- | --- |
| Before | 950 / 47.51 | 21.049/18.776/32.134 (5.713) | 3.021/2.981/3.407 | 1.113/1.090/1.249 | 0/700/250/0 |
| A | 937 / 46.81 | 21.361/18.753/32.504 (6.025) | 2.749/2.688/3.261 | 0.836/0.813/0.997 | 0/676/260/1 |
| B | 1073 / 53.66 | 18.637/16.774/29.359 (4.405) | 2.435/2.403/2.795 | 0.829/0.810/0.954 | 1/944/128/0 |
| G | 1137 / 56.89 | 17.577/16.178/26.543 (3.619) | 2.192/2.166/2.495 | 0.824/0.804/0.936 | 3/1068/66/0 |

| Build | All physics (SD) | Quiet physics | Due physics | Ticks over 16.667 ms, quiet + due | Physics presentation mean |
| --- | --- | --- | --- | --- | ---: |
| Before | 12.621/11.848/16.118 (1.933) | 11.766/11.458/14.935 | 14.975/14.649/18.283 | 10 + 35 | 0.926 |
| A | 12.743/12.005/16.444 (1.980) | 11.949/11.594/15.463 | 14.931/14.660/18.149 | 18 + 34 | 0.946 |
| B | 12.610/11.874/16.148 (1.890) | 11.772/11.472/14.420 | 14.916/14.489/18.575 | 5 + 35 | 0.932 |
| G | 12.684/11.943/16.157 (1.917) | 11.865/11.536/14.754 | 14.937/14.545/17.978 | 8 + 33 | 0.938 |

320 band-check ticks and 881 quiet ticks per run (882 quiet in A).
One tick outside complete frames (three in A) stays in physics statistics.
Quiet / due mean frame ms were 19.749 / 23.610, 19.888 / 24.201,
17.596 / 21.087 and 16.639 / 19.970. Preparation took 19.597, 19.312,
19.209 and 19.217 seconds. Travel 70.945–71.004 m, 20–22 activity commits,
12,101–12,103 probes. Natural input times vary. Due p95 still exceeds a
physics step.

| Build | WorldTarget CPU | WorldTarget GPU | WorldColor CPU/GPU mean | Root CPU/GPU mean |
| --- | --- | --- | --- | --- |
| Before | 0.441/0.435/0.630 | 11.699/11.706/12.141 | 0.025/0.320 | 0.048/0.931 |
| A | 0.445/0.433/0.632 | 12.021/12.155/13.796 | 0.024/0.380 | 0.047/0.987 |
| B | 0.432/0.423/0.631 | 10.702/10.560/12.654 | 0.024/0.310 | 0.048/0.874 |
| G | 0.432/0.420/0.607 | 10.776/10.798/12.468 | 0.023/0.311 | 0.047/0.877 |

Sky and on-demand preview targets reported zero during timing. CPU/GPU
work overlaps. A saved 0.277 ms/draw in enemy rendering and 0.272 in script.
B saved a further 0.314 in script, 0.586 overall (19.4%). Multiple-step
draws fell from 250 to 128. [Point 5](PH-HUD-UPDATES-2026-12-12.md)
already measured 44.76 FPS and 2.973 ms script at the same starting
revision. A's lower FPS despite lower script time and the spread in whole-world
GPU times make single-run FPS deltas unsuitable as repeatable speedups.

### Function profiles

Separate captures under `ph-sprites-6`, 351 / 418 draws and 1,202 ticks
each. Values are self / inclusive ms per draw across all instances. Child
times overlap. Profiling changes cadence.

| Function | Calls per draw before → B | Before | B |
| --- | --- | --- | --- |
| Enemy render | 1 | 0.555/1.349 | 0.532/0.992 |
| Direction + frame | 45 each | 0.084/0.090 | 0.074/0.080 |
| Full casting presentation | 46 → 1 | 0.118/0.191 | 0.002/0.007 |
| Sprite cast timing | 0 → 45 | — | 0.010/0.010 |
| Utility concealment, all callers | 48.42 → 47.88 | 0.069/0.198 | 0.065/0.073 |
| Scenery render | 13 | 0.538/0.775 | 0.094/0.456 |
| Clock sample | 138 → 38 | 0.121/0.128 | 0.055/0.059 |
| Fixed-Y transform | inline → 130 | inline | 0.167/0.167 |
| Changed frame | inline → 39.62 | inline | 0.036/0.050 |

The final profile's 54,340 fixed-Y calls each submit one transform. Its
16,560 changed frames reflect lower profiled FPS. The physics-side
`enemy_visuals.advance` averaged 1.061 → 1.051 ms inclusive **per tick**.
Profiles `before` and `cpu` SHA-256 prefixes are `3f407303e341b8e6` and
`96252c7766560c94`. Both returned 2,048 function totals with start and
end markers and no message overflow. As in point 5, the debugger capped
startup warnings (`TOO_MANY_WARNINGS`). This limits warning coverage.


## Attribution

Separate synchronous probes used the real settled 45-actor room, 360 calls
per view, a held camera then three horizontal 3 m circles at 120 steps each.
Poses and action phases stayed held. Scenery time advanced by 1/45 s per
call. Native counters and timer taps ran separately from the plain loops.
The enemy measurements include camera placement. Times below are µs per
call across all residents or views. Short intervals include timer, branch
and diagnostic overhead. Use them for attribution only.

| Enemy work, held / moving | Before | A |
| --- | ---: | ---: |
| Plain render | 995 / 902 | 602 / 605 |
| Camera and pose read | 26 / 21 | 19 / 19 |
| Concealment | 197 / 190 | 100 / 102 |
| Melee, casting, bow and selection setup | 390 / 379 | 227 / 230 |
| Cue, sector and frame selection | 203 / 192 | 164 / 164 |
| Sole calculation | 31 / 29 | 26 / 27 |
| Native root and overlay check/submission | 40 / 37 | 37 / 37 |
| Visibility and native color | 67 / 62 | 74 / 74 |
| Image checks and recording | 81 / 78 | 36 / 37 |
| Changed geometry preparation | 0 / 1.75 | 0 / 1.04 |
| Native image properties, including write counters | 0 / 4.15 | 0 / 4.23 |

Each draw read concealment, melee, casting and bow for all 45 actors.
No sole, visibility or alpha changes on the held actors. The prior 45 equal
overlay writes became zero. Neither held camera needed image writes.
Moving changed 222 sequences in both runs. Texture, flip, size, scale,
offset writes per draw went from 0.617 each to 0.617 / 0.133 / 0.617 /
0.617 / 0.617. Skipping empty MAGIC work mattered more than changing
native image submission. No modulation writes in any natural run.
The renderer still visits every binding regardless of AI, visibility or
frame. The [enemy contract](../ENEMY_PRESENTATION_CONTRACT.md) describes
the scope, priority, native comparison and release rules.

| Scenery per draw | Before | A (old scenery) | CPU | GPU |
| --- | ---: | ---: | ---: | ---: |
| Held µs | 508 | 315 | 90 | 91 |
| Moving µs | 496 | 435 | 230 | 90 |
| Clock samples | 138 | 138 | 38 | 38 |
| Held / moving transforms | 0 / 129.64 | 0 / 129.64 | 0 / 129.64 | 0 / 0 |
| Frame submissions either way | 18.34 | 18.34 | 18.34 | 18.34 |

13 views, 130 placements in 41 batches and eight independent sprites.
69 static and 69 animated. No independent position or visibility writes
after initialization. 6,603 frame writes in each loop, 46,670 moving
transforms on CPU (359 position changes × 130). The first held time was
unusually high. A provides an unchanged-scenery repeat. CPU and GPU each
ran 650 extra single-placement reveals across the 13 views with a 150 ms
clock advance. The containing view's render averaged 13.92 and 13.63 µs.
CPU probe preceded a publication-only improvement to inherit culling on
attachment and skip copying old handles. The moving transform loop and
timelines were the same. Final B timed the complete change.

### GPU disposition

The project-owned experimental vertex code for non-shadowing fixed-Y
batches transformed the rendering camera position and world up into
instance-local space, projected the direction, and rotated the quad about
its anchor. Degenerate directions kept identity. A zero basis stayed
hidden. A full quad diagonal of extra culling margin covered offset pivots.
Other paths kept their existing behavior. No switch or shader change ships.

At matched room angles 0, 0.71 and 1.47 radians, hiding scenery changed
22,076 / 22,069 / 22,067 pixels of the child-camera world-only target.
The fire and surrounding rats were visible. Original CPU buffers and
material versus candidate, then restored candidate, differed by zero
pixels for both CPU and GPU. A 64² asymmetric red/blue texture on an
offset quad under a rotated parent revealed 5 / 6 / 14 / 3 mismatching
pixels at 320 × 200 with Enhanced filtering. Maximum 8-bit channel differences
were 1 / 1 / 3 / 4. Repeated held GPU and CPU controls were each exact.
Three of four extra identity-parent views matched. The fourth differed by
11 pixels. Nearest matched. The pattern is consistent with interpolation
precision after moving rotation to the vertex stage. It does not isolate
a particular floating point operation. Classic CPU savings were about
140 µs in the controlled loop, with 74 µs higher whole-world GPU mean in
the natural pair. The image discrepancy alone rejects the shader.
The [world contract](../../../main_project/scripts/av/WORLD_PRESENTATION.md)
records the retained CPU path.

## Reproduction and evidence

From the repository root, run one demanding course at a time. Use fresh
labels for the copied loopback launcher and direct scripts.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
& ./main_project/tests/.runs/ph-sprites-6/profile.ps1 -PopulationFocus frames-crowd -CrowdCount 5 -AIDetails -Label <label>
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-two -BaselineRun main_project/tests/.runs/ph-population-headless-97c3bb0d7e1c467d86e8adcf7c83b2bd
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-5e390d3796744e57bf9fce9ebfb0a832
& ./main_project/tools/verify_world_presentation.ps1 -Mode <mode>
& ./main_project/tests/.runs/ph-sprites-6/direct.ps1 -Label <label> -Mode <mode> -Suites enemy_concealment_presentation,enemy_visual_revision,enemy_pose_incremental,scenery_submission
```

Append `-SetupOnly` to the first command for smoke and both
`-SetupOnly -CompareWorldRendering` for held PH billboards. The timed course's existing
atlas comparison remains separate. `stats.ps1 -Ids <IDs>` in the same
local diagnostic folder computes the tables from preserved frame and tick
records. `bench.gd`, `counter-before.gd`, `counter-a.gd` and `gpu-boards.gd`
preserve the temporary diagnostic and candidate sources. The probe ran only
inside setup. No additional timing instrumentation remains in the game.

| Rendered population stage | Assertions | ID after `ph-population-rendered-` |
| --- | ---: | --- |
| Smoke | 75 | `02cf200055264d5aba4691b207ae2b4d` |
| Natural before | 85 | `5074fcded4194045a7cda5550352171c` |
| Natural A | 85 | `6a0402dc7a1a40769805d100f2e83421` |
| Natural B | 85 | `f70847104be54628b66b3026c93b03de` |
| Natural G | 85 | `94072cb669c24234aae28cb0c0de0ff6` |
| Profile before | 85 | `f7a83e18fa7340f5a0c55af9bf1a8a49` |
| Profile B | 85 | `db76eaa068664c15bce80173ee07b868` |
| Probe before | 76 | `63280e25ca7b4479b05c52cbedea3549` |
| Probe A | 76 | `77f18bda8444415d9d9bb81f894228cf` |
| Probe CPU + held | 77 | `fc2f55fb0b7b4373947ace5f2664a7eb` |
| Probe GPU + held | 77 | `cfe1b790324a47fe9ea94869e54e6010` |
| Cold reader | 62 | `59345d0ed5014d8db98b57aedb164858` |
| Final held control | 76 | `e18b05ae001e4fe1a5813353af860063` |

All four natural runs matched classic `cc94fd2116ccd2c6`, effective
sources `d56d9665c2ba8088`, original block `a60f8307660bc6d0` and frame
fixture code `1fb1a95626f385f2`. Compare `source-identity.json` in each.
The production changes among 704 → 706 tracked inputs were
`scripts/av/enemy_visuals.gd` ddbb7c9b → 20c3d424,
`scripts/magic/casting.gd` 989fa348 → d289c58f,
`scripts/magic/utility_effects.gd` 06fca1d9 → 44eed339, then
`scripts/av/world_billboards.gd` ed591adf → 9027219c (G 77b79b51).
The retained B runtime matches final source. Later changes were confined
to tests, documentation and removal of the temporary setup probe. They
leave the natural timing path and fixed gameplay observations intact.

## Focused checks

- `ph-population-headless-dc9532eebca64872b68b87e5cd380981` passed 60 assertions,
  720 fixed steps and 30,240 current sprite comparisons. The independent
  `tests/enemy_visual_reference.gd` uses fresh poses, separate angle and
  marker calculations, public hand/cast, bow and concealment reads.
  Both trace SHA-256 prefixes match `9cc68b3b36367da5` and
  `01cc2acf7ea9e4d7`, including RNG and final settled activity. Of the
  control's 704 inputs only the two HUD scripts had changed at setup.
  [Prior movement evidence](PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
  identifies the retained mixed writer above. Its verified archive and
  unchanged data and native dependencies supplied a separate rendered
  reader. `tests/ph_population_relevance_cases.gd` verified 42 restored
  sprites and 138 frames before an eligible tick, no lifecycle replay,
  held state, first interval and retry. Existing full-reader profile-cache
  and earlier full-writer limitations remain outside this check.
- Direct `--script res://tests/<suite>_cases.gd` roots under `ph-sprites-6`
  use `<label>-<suite>-<mode>`. Headless / rendered passes were
  `stock` enemy_concealment_presentation 67 / 67, `a2` / `a3`
  enemy_visual_revision 17 / 17 and enemy_pose_incremental 56 / 56.
  Controlled poses, timings and effect records exercised native nodes and
  stock MAGIC projections plus custom readers. Includes eight ties and
  both sides, unequal lengths, shared pixels and pivot, mirror changes,
  shape, parent, action priority, Blood Off, death omission, opacity,
  RGB preservation, missing pose, immediate reveal and callback retry.
  The pre-edit `mirror` case failed the hurt and cast flips as expected.
  Reused unchanged pose and binding coverage after a render callback guard.
- `reference` scenery_submission passed 111 / 238. The separate
  `tests/scenery_cpu_reference.gd` builds fresh buffers, profile geometry
  and the original material. Tests retain native checks and add nonblank
  pixels, edge, pitch, changed up, origin, reattachment culling, half-open
  boundary, synchronized and static replacement, detailed texture, both
  filters, rebatching, callback reveal and release. Headless MultiMesh
  getters return dummy values. The first GPU headless comparison failed
  on those defaults. `gpu2` isolated this limitation. `gpu3` checked the
  mathematical input instead (184 headless). Only rendered checks observe
  real buffers. `gpu1` rendered passed 243, expanded `gpu3` and `diagnose`
  failed the Enhanced comparisons above. No shader errors were accepted.
- `tests/ph_pursuit_crowd_cases.gd`, `tests/ph_billboard_probe.gd` and
  `tools/verify_ph_population.ps1` maintain the held setup comparison.
  Reviewed `billboard-0.71.png`, natural rat room, edge Classic, detailed
  smooth and Enhanced location imagery. All 11 population inspection
  images matched between the natural baseline, A, B and final setup. The
  earlier smoke differed from baseline in three captures even before edits.
  Early harness issues were a certificate diagnostic filter, an inferred
  boolean (`a1`) and a test shell type
  (`ph-population-rendered-bec0418e4c464ecba7ffbac65da33b2b`, stopped on parse
  failure). Corrected before dependent work. The launchers allow the
  known Windows certificate-store diagnostic. No script or shader failures
  were counted as passing.
- `world-presentation-headless-7d0bb74c187d4deca2310e4df7bfb54f` passed 106 + 6,
  `world-presentation-rendered-dfbe593c772141089bf9474ceb4cb932` passed 156 + 6.
  Real composition and media with controlled placements and time. Includes
  publication rejection/recovery, loose and mod contributions, actual LOC
  selectors, both presets, phase, pause and gates, retirement, raster and
  fresh-process preference checks. These observations precede test-only
  refinements to the direct probes and cold reader. After strengthening
  the geometry reference and requiring visible scenery at every angle, the
  final held control reproduced all three exact matches without the probe.

## Retention

`ph-sprites-6/roots.json` lists 18 owned roots. All children exited.
Launchers compacted successful population and world runs. Verified their
input archives, archived and verified the stopped setup's isolated storage,
removed direct shader caches and deduplicated 116 identical inspection PNGs
against the retained natural baseline. See `retention.json` for exact
hashes and locations. Retained 566 files, 126,457,546 logical bytes.
No builds, exports, older-root maintenance or global size measurement.

## Review and limits

Enter Explore Privateer's Hold, circle the first brazier and look up and
down. Approach and sidestep a rat, pause, switch Classic / Enhanced and
resume. Check the fire's anchor and motion, feet during turns, attack and
hurt with Blood Off and On, then save at a settled point and reload.
The five-rat crowd and inspection cameras are test controls. Inputs were
simulated. Human review, PH and parent IMP-024 acceptance, remaining
real-provider and joint work including formal settled SAVE-preview
agreement and environmental presentation, and M2 stay open. Earlier
acceptance stands. Comprehensive verification, broad regression,
performance and platform sweeps and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**.
