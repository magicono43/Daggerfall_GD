# Privateer's Hold bear closet approach · 2026-12-20

The [local flight follow-up](PH-LOCAL-FLIGHT-2026-12-20.md) uses the
last two measurements here as its baseline. It reduces the remaining
blocked bat work and checks the grizzly after opening door 51.

The frame drop was real on the first climb and intermittent on replay.
The bear was one of six pursuing enemies. A bat that had stayed behind was
still trying to get around an obstruction. Its half-second retries landed
on busy melee ticks. The normal cost of tracking the rest of the dungeon
also left less time for those bursts.

## Reproduction

[The focused climb](../../../main_project/tests/ph_bear_stairs.gd) adds
one checked arrival using the existing [slope harness](../../../main_project/tests/ph_border_slopes.gd).
All 42 residents, their bodies, sensing, movement, spells, combat, terrain
and doors use the ordinary population. In `B0000006.RDB` placement 3,
record 25 is the grizzly at (11.2, 32.72, 8.225), behind closed door 51.
Starting at (32.6, 12.8, 3.2), walk west up slope 55, south up 32,
west to the turn and north up 33. Walk west to the landing and look
south for 90 ticks. The route ends at (9.679155, 32.91, 3.315841).
Turns use explicit headings. This does not reconstruct the user's exact
save, loadout, movements or background workload.

Windows, Godot 4.7.2 stable `ed1daf0bf`, Jolt, Intel UHD Graphics 630,
1152 × 648, vsync on and no engine FPS cap. Base `13deb11`, 32 zero seed
bytes, DATA opening clock. Run from repository root using PowerShell 7.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus bear-stairs -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus bear-stairs -AIDetails
```

Add `-BaselineRun main_project/tests/.runs/<baseline>` to compare with
a retained climb. The controlled headless callback and the natural
rendered physics window are different measurements. Compare within a
mode. The rendered observer brackets physics callbacks, then records
each frame after draw. Trace collection runs outside the timed physics
window but adds to frame work. Legs 3–5 use the last completed tick
on each draw, 358 physics steps in total.

All climbs matched 883 ticks of player position, pursuit IDs and scheduled
actor IDs, targets, movement outcomes and positions. SHA-256 of
`stairs-trace.json` was `C2B60D1C1A35273E9E56A36D9D32C58B3A126EFC35BAE71D28524D83F8274216`.
Initial resident assignments and positions and final RNG counts also
matched, including 15 perception draws and zero combat draws. These are
checks on this route. They do not prove every possible outcome.

## Work per tick

* [MOVE](../../../main_project/scripts/move/actor_placement.gd) scans one
  integer generation per current body. [Enemy visuals](../../../main_project/scripts/av/enemy_visuals.gd)
  copy the pose map shallowly and check only changed bodies after the
  initial full read. Scope, world, layout, parent transform, membership
  and visual binding changes force fresh reads. Failed reads cannot
  publish a stock snapshot. Derived placements retain the older per-body
  checks. Current poses and generation counters are disposable at retirement.
  Animation, sound, concealment and offscreen simulation remain live.
* [COMBAT](../../../main_project/scripts/combat/enemy_attacks.gd) reuses
  the current stock attack profile on the same call that checked the
  opportunity clock. For a potential distant miss,
  [NPC sensing](../../../main_project/scripts/npc/sensing.gd) checks for a
  living pursuer, current player target and nonempty destination.
  [Movement](../../../main_project/scripts/npc/movement.gd) supplies the
  frozen binding ticket without copying the observation, predicting a
  target point or transferring permission. Current placement, reach,
  equipment, model and protection checks still apply. Unavailable proof,
  a possible hit or a bash retains ordinary handling. No read survives a
  callback. Custom providers keep ordinary dispatch.
* [Relevance](../../../main_project/scripts/npc/relevance.gd) asks
  [CHAR](../../../main_project/scripts/char/actor_state.gd) directly
  whether a stock actor is currently voluntary. The live directory,
  scope, health, fatigue, effects, obligations, lethal state and pending
  activity still matter at that actor's turn. Missing or unsupported
  facts force scheduling. Custom compositions keep their existing read
  ports or capability calls. No new deadlines, RNG, DATA, native SAVE
  fields or retained action records.

## Measurements

Milliseconds per physics step. P95 is nearest rank. The last column
isolates enemy combat during the same 29 blocked bat retries on each run.

| Course | Mean | Median | P95 | Over 16.667 ms | Presentation mean | Sensing mean | Combat on retries |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Original headless | 9.269 | 8.649 | 14.102 | 13 | 0.775 | 2.239 | 1.708 |
| Final headless | 9.195 | 8.617 | 13.527 | 8 | 0.599 | 2.317 | 1.492 |
| Original rendered | 11.700 | 10.902 | 17.899 | 65 | 0.914 | 2.980 | 1.996 |
| Original rendered repeat | 10.411 | 9.923 | 14.097 | 24 | 0.843 | 2.650 | 1.741 |
| Poses and CHAR rendered | 10.001 | 9.458 | 13.591 | 20 | 0.613 | 2.588 | 1.721 |
| Final rendered | 10.371 | 9.580 | 16.365 | 39 | 0.638 | 2.693 | 1.559 |

Natural frame intervals on the final approach and landing only. GPU time
is for the world viewport. It can overlap CPU work.

| Course | Draws | FPS | Median ms | P95 ms | Max ms | Over 25 ms | Mean world GPU ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Original rendered | 229 | 38.4 | 25.039 | 43.481 | 76.185 | 115 | 11.561 |
| Original rendered repeat | 357 | 60.0 | 16.608 | 18.997 | 26.099 | 1 | 9.668 |
| Poses and CHAR rendered | 356 | 59.8 | 16.590 | 21.296 | 39.056 | 4 | 9.730 |
| Final rendered | 357 | 60.0 | 16.411 | 23.063 | 28.999 | 5 | 10.288 |

The first original climb ran at 59.6 FPS on the initial slope and slowed
as the number pursuing rose from three to six. For the repeat, only
the production changes were backed out temporarily. The original code
also managed 60 FPS on that repeat. The final rendered P95 frame interval
was worse than the smooth repeat and better than the original slow run.
The final run and smooth repeat had similar average physics cost. Sensing did not
show a reliable end-to-end gain. Differences in GPU time, workload
outside these functions and clock rates remain uncontrolled. The evidence
shows less repeated work. Frame pacing still varies between runs.

The bat made 29 searches of 129 segments. Its motor alone averaged
4.897 ms on those steps in the original repeat and 4.915 ms in the
final rendered run. Including all actors, those 29 physics steps averaged
17.700 → 17.460 ms, with 22 → 16 over 16.667 ms. The final headless
comparison was 15.810 → 15.447 ms. This remains a source of spikes.
We kept the [current flight policy](PH-FLIGHT-RETRY-2026-12-17.md),
full [collision checks](PH-BLOCKED-FLIGHT-2026-12-17.md) and moving
targets. The [Jolt implementation](https://github.com/godotengine/godot/blob/4.7.2-stable/modules/jolt_physics/spaces/jolt_physics_direct_space_state_3d.cpp#L771-L821)
still does recovery and casting without a result buffer. Successful
sweeps need the recovered travel.

Separate function captures with the loopback Godot profiler, 512
functions and internal calls enabled, cover the same 883 ticks. Use
these only for attribution. They had different draw counts and include
profiler overhead. Times below include callees and overlap.

| Operation | Original calls → final | µs per physics tick original → final |
| --- | ---: | ---: |
| Enemy visual pose reads | 1,168 → 1,360 | 430 → 165 |
| MOVE presentation versions | 795 → 795 | 219 → 28 |
| MOVE changed IDs | 0 → 795 | 0 → 14 |
| CHAR scheduling check | 33,181 → 33,181 | 358 → 322 |
| Full movement reads | 5,745 → 4,623 | 390 → 288 |
| Player melee ticket | 1,122 → 1,122 | 98 → 61 |
| Outside reach checks | 1,231 → 1,231 | 355 → 296 |

## Coverage and retention

Direct headless checks in `main_project/tests/.runs/bear-stairs-profile-20261220`
use the same engine. Run `--headless --path main_project --script res://tests/<name>.gd`.
The profiler helper, captures and small check logs are retained there.

| Test | Passed | Boundary |
| --- | ---: | --- |
| enemy_pose_incremental_cases | 103 | Stock and derived, changed subset, repeated turn, reparent, removal, stale read, retirement |
| enemy_pose_snapshot_cases | 29 | Scope, availability, defeat and invalidation |
| npc_runtime_read_cases | 74 | Live actor eligibility, recovery and retirement |
| npc_relevance_cases | 2,710 | Scheduling, crossings, probes and wakeups |
| npc_movement_pipeline_cases | 121 | Distance, missing destination, bash, equipment recovery, protection, replacement and movement |
| enemy_waiting_read_cases | 591 | Waiting and due transitions, interruption and current flags |

Initial controlled scheduling and movement tests emitted script errors
despite zero exit status. Supplied the rat's explicit language exclusion,
live Speed and waypoint pace in the fixtures. Only clean reruns count.
Godot reports a Windows root certificate store warning in the sandbox.
The last fixture edit only renamed local variables shadowing base methods.
Godot checked the final fixture script separately. Runtime hashes and
measured logic are unchanged by those renames.

Exact children of `main_project/tests/.runs/` contain source identities,
input hashes, reports and compacted evidence. The headless pilot predates
the natural frame observer. The later fixture adds landing, pursuit and
flight assertions and automated trace comparison. No exported or copied
project was created. The eight run directories and profiler directory
retain about 12.6 MiB of reports, logs, captures and inputs in total.

| Stage | Run |
| --- | --- |
| Original headless | `ph-population-headless-c443a9aa56d848a8b7ec31f0f3ee0d46` |
| Original rendered | `ph-population-rendered-80603816b2dd499dbe17bcd5f2cbdc5a` |
| Original profiler | `ph-population-rendered-1342037602c8452387201b46bb7415ba` |
| Poses and CHAR rendered | `ph-population-rendered-c21e2dfd7d7d46e497f74e456a97ef0b` |
| Original rendered repeat | `ph-population-rendered-4245a443f0754e2f9c120b57ef6e9e60` |
| Final headless | `ph-population-headless-ee0cef594139429f80b519c3f82bfa93` |
| Final rendered | `ph-population-rendered-29bbd57371b94b96bafe0986fc8abbba` |
| Final profiler | `ph-population-rendered-f5b1f99040cf493b83ac568bdd7f4157` |

This is a focused performance repair. The exact human hitch, other
population seeds, sustained combat, broad regressions, save and restore
qualification and Windows debug/release exports remain unverified.
Comprehensive checks and exports are deferred awaiting explicit user
instruction and authorization. Parent, joint and milestone status is unchanged.
