# PH performance 8 — is 50 Hz still worth it after points 1–7?

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give EST times and an estimate, and use the repository's
implement-increment workflow for any focused diagnostic changes.

**Run the comparison and recommend whether to keep 60 Hz or pursue 50 Hz
as the production physics rate.** Explain the tradeoff in terms the player
will notice. This assignment authorizes focused investigation, measurements,
test tooling and documentation. Keep production at **60 Hz**. Change the
rate only inside disposable diagnostic processes. Leave `project.godot`,
runtime behavior, interpolation, VSync, preferences, DATA, mods and SAVE
unchanged. Leave work uncommitted for review.

## Starting point

Preparation observed clean HEAD `e028b38`. Recheck history, status, fixture
interfaces and actual settings. Preserve later work. Start with the relevant
parts of [IMP-024](../tasks/IMP-024.md), [IMP-012](../tasks/IMP-012.md),
[IMP-014](../tasks/IMP-014.md) and [IMP-020](../tasks/IMP-020.md). Follow
[approved GAD-02 through 07 and 09 through 12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
[ground movement](../../../main_project/scripts/move/GROUND.md),
[ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
[relevance](../NPC_RELEVANCE_CONTRACT.md#phase-and-continuation),
[attack timing](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md),
[view composition](../../../main_project/scripts/av/VIEW_COMPOSITION.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md).

The [December 11 diagnostic](../evidence/PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md#fixed-update-pressure-and-focused-diagnostic)
measured 19.62 → 42.24 → 20.34 FPS at 60 → 50 → 60 Hz during heavy
physics catch-up. It predates these changes. Keep **all seven** active
on both sides of the new comparison.

1. [Scheduling, f7bced8](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
   retains ordered residents, current admission and late obligations.
2. [Movement, 63e331f](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
   shares qualified first-fragment work. A longer step can change collision
   and subsequent fragment counts.
3. [Sight and hearing, ec64fc7](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md)
   reuses a ray within one observation and keeps door fallback.
4. [Validation, ad087e6](../evidence/PH-VALIDATION-POLICY-2026-12-12.md)
   reduces ID, gait and activity work while retaining current checks.
5. [HUD, 020d8e8](../evidence/PH-HUD-UPDATES-2026-12-12.md) separates
   layout, focus and content. Its live moving cues still follow draws.
6. [Sprites, c8748c4](../evidence/PH-SPRITE-BILLBOARD-2026-12-12.md)
   retained CPU scenery orientation, shared clocks and cheaper sprite reads.
   Leave the discarded GPU experiment out.
7. [Staggering, e028b38](../evidence/PH-NPC-STAGGERING-2026-12-12.md#measurements)
   retains per-actor eligible-time offsets. Keep the stock 62.5 ms bands
   and probes, immediate wakes and separate COMBAT opportunity phases.
   The old split into zero versus 44 band checks no longer describes play.

Point 7's two staggered 60 Hz runs pooled to **52.59 FPS**. Their raw
`natural-frames.json` files give the following reference in milliseconds.
Use fresh controls to decide. At 50 Hz the nominal interval grows from
16.67 to 20 ms and there are 16.7% fewer scheduled updates per second.
Measure how much work this actually saves and whether motion stays smooth.

| Sample | Count | Mean | Median | p95 | p99 | Over 16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Physics callbacks | 2,401 | 12.704 | 12.339 | 15.953 | 18.112 | 67 |
| Draw intervals | 2,102 | 19.017 | 17.086 | 29.944 | 32.309 | 1,321 |

There were 297 two-step draws and 15 intervals over 33.33 ms. Staggering
improved the longest frames while slightly increasing the median. Judge
both. The two historical roots under `main_project/tests/.runs/` are
`ph-population-rendered-36c0a1025ab44d75815a0dd1cdaffb72` and
`ph-population-rendered-19ed429821d145aeb13da790f5ff5444`.

## Matched experiment

Paths below start at `main_project/` except shell commands, which run from
the repository root. Inspect `tools/verify_ph_population.ps1`,
`tests/ph_pursuit_crowd_cases.gd` and `tests/ph_rat_frame_cases.gd`.
Run the small rate-control check `tests/ph_ai_cost_control_cases.gd` via
Godot `--path main_project --script res://tests/ph_ai_cost_control_cases.gd`
independently headless and rendered. Isolate APPDATA, LOCALAPPDATA, logs
and outputs. Smoke-test the following command with `-SetupOnly` appended.
Stop dependent work on a failed precondition and isolate the failure.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Run that one course sequentially in fresh processes, with these arguments
in order. Record each exact run root, engine and source identity.

| Run | Append | Purpose |
| --- | --- | --- |
| A1 | `-DiagnosticPhysicsHz 60` | Explicit current rate |
| B1 | `-DiagnosticPhysicsHz 50` | Candidate |
| B2 | `-DiagnosticPhysicsHz 50` | Candidate repeat |
| A2 | Nothing | Verify the untouched project returns to 60 Hz |

Keep full adapters, flat PH geometry, all AI, 45 residents/bodies/sprites,
five pursuing rats, DATA opening, 32 zero gameplay seed bytes, cosmetic seed
241216 and the same running/look driver. Match D3D12 Forward+ UHD 630,
1152 × 648, VSync on and max FPS 0 where available. Record any differences.
No profiler, extra instrumentation, competing jobs or analysis during timing.
Keep the 3 s warmup and 20 s measurement. Check exit, assertions, diagnostics,
actual selected and restored rates, rendering, simulation holds and travel.

The launcher restricts explicit rates to flat `frames-crowd` with all AI.
`-SetupOnly` returns before the switch. The real rate switch happens after
entry and the base fixture manually advances three setup steps at 1/60 s
before natural pacing. Verify approximately 1,200 versus 1,000 measured ticks
and comparable simulated time. This course cannot qualify 50 Hz startup.
The steering driver runs per draw, so trajectories may differ.

## What to measure

- Report each run first. Pool raw samples by rate for percentiles and
  divide total completed draw intervals by their total duration for FPS.
  Include mean, median, nearest-rank p95/p99 and worst frame and physics
  times. Report counts and percentages above the same frame thresholds
  at both rates (1/60, 1/50 and 1/30 s).
  Calculate with exact fractions before rounding the displayed results.
  Separately count physics overruns against each rate's own step. A larger
  budget alone can lower the overrun count.
- Compare distributions and consecutive runs of zero, one and multiple
  physics steps per draw. Keep ticks outside complete draw intervals in
  physics statistics. Report script and enemy rendering per draw, WorldTarget
  GPU time and physics phase costs per tick **and per elapsed second**.
  The frame observer's extra scheduler read occurs after physics timing.
  Avoid adding overlapping CPU/GPU times or inferring native physics
  cost by subtracting engine monitors.
- Check pursuit time for each rat, motion, distance, activity commitments,
  selection, band checks, pose requests, probes, sensing and melee peaks.
  Compare timed work per eligible second. A 62.5 ms period spans 3.75 steps
  at 60 Hz and 3.125 at 50 Hz. Recompute from actual eligible time. Do not
  reuse the old modulo-15 grouping or treat a timing peak as an attack count.
  Investigate gains caused by lost work, a dropped pursuer or a stalled clock.

## Check the gameplay cost

Trace `scripts/startup/startup_shell.gd` through `scripts/session/session_shell.gd`,
`scripts/session/session_lifecycle.gd::advance_calendar_frame`,
`scripts/move/ground_coordinator.gd` and `scripts/input/view_cursor.gd`.
Input delivery, elapsed-time accounting and committed movement run on
physics updates. Look and presentation also have draw-time work.

1. Outside the timed runs, use a short matched ordinary movement sample
   at both rates, preferably a lighter PH corridor with a turn, stop and
   jump or step. A separate test-only stage can use the existing rate
   validator without relaxing the crowd launcher's guards. Keep any such
   checks isolated from the benchmark. Compare equal elapsed durations
   and input times, displacement, stopping, landing/contact, fatigue and
   clock progress. Sample several input edges at different points in the
   tick cycle. Measure time to first committed response and first draw
   showing it. Observe camera and body displacement across draws,
   including repeated poses and jumps in displayed motion.
   A zero-step draw alone cannot establish visible judder. Label simulated
   input and engine-side timing accurately. Human feel remains for review.
2. Use a focused elapsed-time check for point 7's deadlines, acquisition
   and immediate wake at both step sizes. `tests/npc_relevance_cases.gd`
   has independent phase and crossing checks. Preserve the 60 Hz assertions.
   Compare equal-time scenarios, including brief versus sustained exposure.
   Explain quantization and any changes to outcomes or RNG. Existing
   fixed-step traces assume a particular step count and delta.
3. Identify concrete adoption risks and the smallest follow-up checks.
   Inspect assumptions in `tests/ph_stair_feel_cases.gd` (velocity divided
   by 60), `tests/ph_rat_kiting_cases.gd` and
   `tests/ph_population_relevance_cases.gd` (60 Hz continuation).
   Distinguish test constants from production dependencies. Flag outstanding
   movement, collision, attack/contact, projectile, magic, animation,
   input, mod timing and cold SAVE obligations without running a broad matrix.

## Decision and delivery

Lead with one recommendation and confidence. Is the difference repeatable
relative to the spread between controls? Does 50 Hz improve typical play,
long frames and processing headroom enough to justify coarser motion and
input sampling? If evidence is mixed, keep 60 Hz pending a specific deciding
check. If 50 Hz wins, describe the smallest safe adoption and rollback plan.
Do not change the default or imply full qualification.

Update [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), IMP-024 and
a compact evidence ledger with commands, identities, results, limitations,
changed files and a player comparison route. Keep diagnostics test-owned,
release their state and restore process settings on exit. Reuse compatible
evidence. Clean only understood, inactive task-owned outputs. Keep classic
and reference data read-only. No historical inventory, delegation, commit,
push or branch change. Preparing this prompt starts no tests or rate change.
Prior acceptance stands. Human review, PH, parent, joint and milestone gates
remain open. Comprehensive verification, broad sweeps and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
