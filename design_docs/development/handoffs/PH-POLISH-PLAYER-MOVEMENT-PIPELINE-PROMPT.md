# PH performance 12 — Player movement pipeline

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this prompt, **profile,
implement and measure a faster player movement pipeline in Privateer's Hold
at 60 Hz**. The user welcomes a substantial internal redesign if the savings
justify it. Reduce the cost of ordinary walking and running while preserving
the player's control, contact, camera response and physical consequences.

## Start from point 11

Preparation observed clean HEAD `d5ef89d`. Recheck status, history, inputs
and interfaces. Preserve later work. This is a focused [IMP-012](../tasks/IMP-012.md)
follow-up. Read its MOVE-004 through MOVE-010 and MOVE-017 specifications
as applicable, approved GAD-07/09/11, [ground movement](../../../main_project/scripts/move/GROUND.md),
[ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
[breath](../BREATH_ACTIVITY_CONTRACT.md), [impact](../COMBAT_IMPACT_STATE_CONTRACT.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md). Follow the affected
[calendar](../tasks/IMP-014.md) and [actor](../tasks/IMP-016.md) interfaces.
Current owner contracts supersede old receipt and save-history examples.

Keep all previous changes active in the comparison.

- [Static traits](../evidence/PH-STATIC-TRAITS-AUDIO-2026-12-12.md) and
  [point 4](../evidence/PH-VALIDATION-POLICY-2026-12-12.md) already reduced
  repeated class reads, ID matching, policy table creation and activity
  validation. Stock water policy lookup is already cached by owner and
  content. Physical water, posture and effect facts remain live.
- Points 1–3 and 7 delivered ordered NPC work, movement preparation, shared
  sensory rays and staggered sleeping checks. Points 5–6 optimized the HUD,
  enemy sprites and CPU scenery. Preserve [point 8's 60 Hz decision](../evidence/PH-PHYSICS-RATE-2026-12-12.md)
  and [point 9 map discovery](../evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md).
- [Point 10](../evidence/PH-NPC-MOVEMENT-COLLISION-2026-12-12.md) optimized
  NPC ground searches. The player has a different motor and callback order.
  [Point 11](../evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md#natural-frames)
  reduced sensing to 2.833 ms/tick. Preserve its observations of current
  player pose and performed motion. Neither pass establishes player costs
  inside the ground step.

## Evidence and decision

Point 11's final `natural-frames.json` files are under
`main_project/tests/.runs/ph-population-rendered-<ID>/`. IDs
`abc2297f8f704efeb6da3de86d3b2e0a` and `a1f49063d78f484bbbeaf2fad9bb0033`
have SHA-256 prefixes `7597bd2d4bb70356` and `9c332d4dab2b8775`.
Reanalysis of `physics[].phases.player_motion_usec` in milliseconds follows.

| Run | Ticks | Mean | Median | p95 | p99 | Worst | Activity commits |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| B1 | 1,200 | 2.641 | 2.574 | 3.103 | 3.566 | 4.456 | 21 |
| B2 | 1,201 | 2.662 | 2.595 | 3.125 | 3.801 | 5.994 | 20 |
| Pooled | 2,401 | 2.652 | 2.588 | 3.113 | 3.645 | 5.994 | 41 |

Player motion took about 22% of the 12.229 ms mean physics callback.
Only eight player steps exceeded 4 ms. Five coincided with the 15 callbacks
over 1/60 s. The worst callback included 10.644 ms of enemy combat.
The files give aggregate activity counts, so measure settlement ticks
directly before attributing spikes. Prioritize recurring work. At 58.17 FPS
with VSync, report time saved even if FPS barely changes. Frame p99 was
29.787 ms and 74 draws had multiple physics steps.

An older [point 4 profile](../evidence/PH-VALIDATION-POLICY-2026-12-12.md#live-profiling)
in `main_project/tests/.runs/ph-validation-4/final-function-profile.json`
(`e8e019d10a8ed1f7`, 1,201 ticks) offers starting hypotheses. Inclusive
µs/tick were 593 for `advance_ground`, 300 for `preview_ground_activity`,
296 for gait resolution, 284 for 4,804 support checks and 197 for 2,402
water-context reads. These timings overlap and predate points 5–11.
Reprofile the current game. Count actual calls by caller, branch and
inputs. Repeated function names alone do not establish redundant work.

## Implementation

Paths start at `main_project/scripts/`. In `startup/startup_shell.gd`,
the player timer surrounds `ground.physics_step` after calendar advancement
and before automap. Include synchronous feedback and observers. Attribute
any earlier activity flushes in `session/session_shell.gd` separately so
moving cost out of the timer cannot masquerade as savings.

1. Trace `move/ground_coordinator.gd` from `physics_step` through
   `_advance_coordinated` and `_advance`. Split ordinary grounded steps
   from stance changes, blocked travel, transitions and settlement.
   Compare `move/traversal_motor.gd::inspect` with the later breath sample
   and `session/native_local_motion.gd` trait and air reads. Count current
   feet/eye LOC queries and MAGIC reads across the intervening callbacks.
2. In `move/ground_gait.gd` separate formula dispatch, detached inputs,
   selected speed, standing walk reference, live speed sources and run
   fallback. In `move/placement_authority.gd` trace `prepare_ground_posture`,
   `ground_air_context`, `advance_ground`, `_ground_support` and view
   clearance. Label start, candidate and actual support probes. Identify
   which facts the final posture check must revalidate after callbacks.
3. Trace `char/actor_state.gd`, `char/activity_owner.gd` and the native
   local motion bridge. Measure proposal, custody, performed proof,
   preview, segment merge/split, settlement and release separately. Count
   deep copies of activity, placement, staged results and observer payloads.
   Distinguish private intermediate copies from required detached outputs.
4. Prototype the largest avoidable costs first. For example, test a narrow
   owner-prepared set of stable inputs for one ordinary grounded step,
   cheaper query setup, or fewer private copies. Compare each change to
   the current path. Keep the simplest measured improvements. Remove
   intrusive probes and unsuccessful prototypes.

## Behavior that must survive

- MOVE remains the sole pose writer. Keep input edges, pause and rate
  gates, actual facing, gait and complete capsule. Preserve contact margins,
  crouch clearance and pending stand, slopes, steps, walls, ledges, moving
  supports, passive pushes, jumps, air, climbing and water handoffs.
  Preserve voluntary versus passive distance, actual clipped velocity,
  camera safety, footstep timing and publication order. Never use the
  smoothed camera or intended velocity as physical truth.
- Preserve resolved DATA, installed/loose precedence and live RULE/provider
  dispatch, including failure, order and mutation isolation. A full-height
  check before a callback cannot prove clearance afterward. Reuse only
  provably current facts. Invalidate on relevant callbacks, changed sources,
  bindings, content, pose, shape, effects, geometry or retirement. Keep the
  general path for custom providers and unproven conditions. No cross-tick
  contact cache, new trust flags, tuning, reduced probes by fiat or new
  native dependencies.
- Keep TIME's exact settled interval and remainders. Validate the proposed
  `actor-activity-v2` request before displacement. Retain custody through
  actual movement, performed proof, CHAR preview and settlement. Preserve
  interruption, depletion, breath, fatigue, practice, RNG, landing and
  crush ordering. Failed acknowledgement retries only outstanding work.
  A retry cannot move, spend or award twice. Keep save flush and restore
  without replay. Name each temporary record's owner, consumers and release
  condition. No permanent receipts, new SAVE fields or migration.

## Focused verification

Use disposable storage, isolated APPDATA, LOCALAPPDATA and logs. Before
production edits, smoke-test the affected short fixture and the following
command **with** `-SetupOnly` appended. Stop dependent assertions on setup
failure. Record a fresh unprofiled control without that switch and the
`rate-walk-60` control below. Verify the retained fixed input in step 3
before editing. Repeat the natural chase and cave walk after the changes.
Run from the repository root.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

1. Add a maintained short case that proves the optimized path actually
   ran and counts work avoided. Compare equivalent steps and an invalidating
   change between preparation and commit. Exercise stopped and moving input,
   a blocked step, changed source, rejected proposal without motion,
   performed split, failed release and exact retry as applicable. Start
   with the Godot console and `--path main_project -s res://tests/validation_policy_cases.gd`.
   Use `tests/player_water_policy_cases.gd` or `tests/movement_trait_cases.gd`
   for those boundaries. Check affected behavior independently headless
   (`--headless`) and rendered. Batch repairs before longer courses.
2. Use the relevant commands below. The `validation` stage runs the real
   publication/override and ground bridge plus the ordinary activity
   fixture. `validation-rule` isolates selected formula failure. Preserve
   ordered calls, changed-source splitting, malformed clock rejection,
   proof release and save preparation. Avoid the retired persistence
   launcher and old history-based ground assertions.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus validation
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus validation-rule
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus rate-walk-60 -TimeoutSeconds 180
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -TimeoutSeconds 360 -BaselineRun main_project/tests/.runs/ph-population-headless-33c80c154132418eb58f469c8aa6a459
```

3. Point 11's successful kiting control has SHA-256 prefixes
   `7bd2221932963c62` (behavior), `57a0ab379e94741a` (detail) and
   `5fe6109c225e2916` (settled activity). Check engine, fixture, sources
   and data before editing. If incompatible or unavailable, first create a
   fresh control without `-BaselineRun`. Require exact 720-step player and
   NPC poses, tracks, movement, combat, RNG and settled pools, clocks,
   breath, remainders and practice. Also compare actor results in
   `observations.kiting.samples[].results`. The fixed trace does not prove
   camera response. Compare before/after 60 Hz cave input, stopping,
   committed velocity and camera/body draw cadence in `tests/ph_rate_walk_cases.gd`.
   If a change affects a player fact outside the fixed digest, add a
   focused before/after assertion for that fact. Keep existing digests intact.
4. For changes to ground contact, support, the shared coordinator or
   native continuation, exercise the real stair approach and side-ramp
   save/load below. The launcher runs the writer and cold reader separately.
   Verify actual departure, landing and continued control. Add a narrow
   adjoining water, mechanism or air case if its path changes. Reuse
   unaffected point 11 NPC evidence. Its mixed NPC reader cannot establish
   player contact. Isolate pre-existing fixture failures without weakening
   assertions or counting a failed writer as a valid input.

```powershell
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route contact -TimeoutSeconds 300
```

5. Match the flat 3 s warm-up and 20 s chase with 45 residents, five
   pursuing rats, full adapters, AI, HUD, sprites, map, seeds, steering,
   resolution and VSync. Keep timing free of competing work. Separate
   instrumentation from natural runs. Report per-stage counts and costs,
   travel, activity commits, mean/median/p95/p99/worst player, physics and
   frame times, overruns, multi-step draws and FPS. Account for different
   draw-driven paths. Repeat matched comparisons if variance affects the
   decision. No invented FPS target or broad matrix.

## Handback

Keep defensible gains with matching behavior. If experiments lose, remove
them and report what ruled them out. Leave material gameplay or architecture
changes for user decision. Update IMP-012, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
affected contracts and compact evidence including changed files, exact
inputs, run IDs, reuse limits and remaining issues. Give the player a short
walk/run/stop, crouch, stair, doorway and save/load review route.

Keep GDScript and the approved native split. Leave NPC, combat, map,
rendering, simulation rate and reference/classic data unchanged. Clean
only exact new inactive task-owned outputs under AGENTS.md. No delegation
or Git history changes. Leave work uncommitted for GitHub Desktop. Preserve
prior acceptance and pending human, PH, real-provider, IMP-024 and M2
gates. Comprehensive verification, broad sweeps and Windows exports remain
**deferred, awaiting explicit user instruction and authorization**.
