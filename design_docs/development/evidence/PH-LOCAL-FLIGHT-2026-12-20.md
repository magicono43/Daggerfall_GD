# Privateer's Hold · blocked flight and the bear landing · 2026-12-20

The bat that stayed behind the player was still doing 129 collision
sweeps on each blocked retry. With the local search it did 10. The
same 29 steps produced the same gameplay trace. The bear also hesitated
at its door, but that was a different movement problem.
The [doorway steering follow-up](PH-DOORWAY-STEERING-2026-12-20.md) measures
and corrects that overshoot.

## DFU comparison

These counts come from reading the pinned DFU 1.1.1 source (MIT).
Unity runtime timing was not measured.

* [EnemyBasics](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/EnemyBasics.cs#L265)
  marks the imp (1) and giant bat (3) as flying.
  [EnemyMotor](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L977)
  keeps their vertical direction. In both AI modes a blocked forward
  attempt can request a detour. Strafing and backing away do not.
* [FindDetour](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1002)
  adds ±0.3 to the direction's Y component, randomizing which comes
  first. If necessary it checks up to two 45° turns to choose a side
  and sweeps that way in at most eight 45° steps. This can repeat a
  45° direction and return to the incoming heading at 360°. That makes
  **at most 12 obstacle checks per detour**, plus the direct check.
  There are at most nine distinct alternative directions.
* [ObstacleCheck](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1140)
  casts a smaller capsule with half the controller radius for a distance
  of radius / √2. Flyers skip the fall and ground slope checks. DFU
  sets a 2 m detour even when the last direction was blocked. It keeps
  a 0.75 s timer and can clear it within 0.3 m horizontally. The side
  preference lasts up to five seconds and resets after two seconds clear.
  Another attempt can occur on a later [20 ms physics step](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/ProjectSettings/TimeManager.asset#L6).
  The bound describes one search. It excludes sensing and other movement
  checks and does not imply a cap per second.

## Project choices and mod support

The old failed search on this climb comprised one direct step, twelve
blocked height changes, 12 × 9 diagonal attempts and eight level attempts.
Caching a failure could miss a moving actor or door. A longer retry would
delay pursuit without reducing the peak. The new [NPC movement policy](../../../main_project/scripts/npc/movement.gd)
instead limits the work done now. It keeps live collision, the existing
[retry rule](PH-FLIGHT-RETRY-2026-12-17.md) and the current route lifetime.

* Try one vertical adjustment each way with straight and off-centre
  crossings, then DFU-style pitches and forward or side turns. Keep
  a steep straight diagonal for the stair tunnel. A completely blocked
  pair of height changes costs two legs plus seven alternatives. At
  most ten additional crossing legs are possible when both heights
  are clear. The direct attempt and a selected route's actual movement
  checks are separate. Stop on first success. Use the actor's facing
  when the target is directly above or below. No random side selection.
* An early prototype allowed reverse waypoints. At the full-size door
  the bat repeatedly backed out instead of passing. Limiting headings
  to the forward half and restoring short off-centre crossings resolved
  this. A typed empty array error in the next iteration also prevented
  a route. Both failing runs are excluded from the comparison.
* [DATA](../../../main_project/scripts/data/npc_movement.gd) checks the
  resolved search fields and provenance. The rule applies to eligible
  flyers without checking actor IDs. Explicit search overrides keep
  the full grid. No change to published resources, counts or versions.
  Imp opening and bashing still precede avoidance. Ordinary callback,
  resize, non-dry and custom paths retain their checks.
* [MOVE](../../../main_project/scripts/move/actor_placement.gd) keeps
  the full capsule, path length, current actors and media bounds.
  A route cannot authorize a movement step. Search scratch dies on
  return. NPC keeps only the current waypoint and optional crossing
  until reached, blocked, expired or invalidated. No new saved state,
  RNG draws, schedules, callbacks or retained failure records. The
  opt-in counters belong to the measurement interval. See the
  [movement contract](../NPC_MOVEMENT_CONTRACT.md).
* This is a local avoidance heuristic. A route that requires a larger
  height change, reversing or a more complex combination can still
  leave the actor waiting. Ground steering, detection and door permission
  are unchanged.

## Matched climb

Used the [previous measured runs and route](PH-BEAR-STAIRS-2026-12-20.md)
at the same stock opening, checked arrival, fixed inputs, 42 residents,
60 Hz, 32 zero seed bytes and DATA clock. Windows Godot 4.7.2 stable
`ed1daf0bf`, Jolt, D3D12, Intel UHD 630, 1152 × 648, vsync on, no
engine FPS cap. Before editing, 758 of 759 input hashes matched the
previous run. Only local variable names in the observer had changed.
Base for this change was `fae1663`. New runs used the same commands
with `-AIDetails` and compared rendered to headless with `-BaselineRun`.

All four runs matched starting residents, final RNG counts (15 perception
and zero combat draws) and the 883-tick player and scheduled pursuit trace
`C2B60D1C1A35273E9E56A36D9D32C58B3A126EFC35BAE71D28524D83F8274216`.
Pursuit peaked at six enemies. The bat was enemy-12. Means and
nearest-rank P95 below are milliseconds. Compare within each mode.

| Course | Sweeps on 29 retries | Bat motor mean on retries | Full step mean on retries | Full step P95 on retries | Retries over 16.667 ms | All 883 steps P95 | All steps over 16.667 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before | 3,741 | 4.830 | 15.447 | 19.660 | 6 | 13.527 | 8 |
| Headless now | 290 | 0.384 | 11.229 | 13.369 | 0 | 11.794 | 1 |
| Rendered before | 3,741 | 4.915 | 17.460 | 20.530 | 16 | 16.365 | 39 |
| Rendered now | 290 | 0.396 | 12.609 | 14.950 | 0 | 13.829 | 5 |

On legs 3–5 the two rendered runs each drew 357 frames at 60.0 FPS.
Median frame interval went from 16.411 to 16.592 ms, P95 from 23.063
to 19.153 ms, max from 28.999 to 26.311 ms and intervals above 25 ms
from five to one. Average world GPU time was 10.288 and 9.824 ms.
Across the full climb rendered mean physics time changed little
(10.371 to 10.362 ms). This removes the measured retry spike. Frame
intervals still vary. A previous slow run was intermittent and the
player's exact save, load and input sequence remain unmeasured.

## Door and stair checks

* [Full-height bat](../../../main_project/tests/ph_population_flight_cases.gd)
  crossed placement 1 door 94 four times, both ways, including an
  approach above the header. Closing respected the occupant. The bat
  could neither open nor bash. Door 205 also admitted the off-centre
  lower bat with a second flyer and ground traffic nearby.
* The real imp (enemy-10) received a controlled historical point below
  the floor. It used three candidate legs and six total segments on its
  first blocked step, including execution. It stayed physically valid.
* [After the timed climb](../../../main_project/tests/ph_bear_stairs.gd),
  LOC opened the grizzly's door 51. The bear slid along the wall, went
  past the centre and corrected. In both modes it cleared the opening
  at full valid size, ending at (9.50241, 32.71996, 5.61118). This
  checks passage after a controlled opening. Bears cannot operate doors.
* The fixed orc opened and crossed door 199 with stock content. The
  previous test assumed a second orc outside the
  [current level-one pool](PH-RANDOM-SPAWNS-2026-12-19.md). A
  [disposable test override](../../../main_project/tests/ph_orc_door_cases.gd)
  now binds flags 4 and 6 to orcs. It checks the two historical marker
  and door pairs (5/56 to 63 and 2/27 to 32) and fixed 1/4 to 199.
  All three independently opened and crossed after receiving a historical
  clue. No changes to stock assignments or detection. These approaches
  do not exclude other cases of snagging at an angle or in a crowd.
* Both bat assertions in `stairs-diagnose` passed. The original corridor
  bat climbed stair 57 with a valid capsule. **The course failed** on
  skeleton remains at sample 41:9. The same failure occurred on an
  isolated `fae1663` build. All moving-skeleton samples matched, including
  the unsupported first contact at (30.2952, 18.55826, −27.78742),
  normal Y 0.069942. The separate remains issue and assertion stay open.

## Reproduction and evidence

Run `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus <stage>`.
Use `-AIDetails` on `bear-stairs` and repeat in rendered mode. IDs below
are under `main_project/tests/.runs/ph-population-<mode>-<id>`. Only
the marked row uses rendered mode.

| Stage | ID | Result |
| --- | --- | --- |
| bear-stairs | `464d7978abf34a87b709bd8e819425de` | 18 passed |
| bear-stairs rendered | `b824faaabbf14b90a05b6207e4823c05` | 19 passed, matched trace |
| flight-doors | `a011935e09624c5ca3ea3c249dd96cc9` | 335 passed |
| flight-mixed | `9ff8fdbc97b944d9b7665a142e74bc43` | 320 passed |
| flight | `7efec670d5914419808bbb4afca83750` | 354 passed |
| flight-mod | `45b0192744f44d219ff1948ba5c6c776` | 82 passed, custom route and expiry match ordinary probes |
| orc-doors | `cd3580dccf464a74bfd8d9bcad397e17` | 323 passed, controlled border orcs |
| stairs-diagnose | `6a8cde1fbabd4c4f910f4e3bcfd321a0` | 1 failure in 985 |
| stairs-diagnose before | `de3be9feba674f0ba52e40833303918c` | same failure |

The [movement pipeline](../../../main_project/tests/npc_movement_pipeline_cases.gd)
passed 133 checks in `ph-local-flight-20261220/local3-npc_movement_pipeline_cases.log`,
including vertical pursuit, first-clear ordering, rejection, authored
overrides and the full grid. The door 94 and stair 57 checks preceded
the final isolated vertical-heading guard and candidate counter.
Both routes retained horizontal targets. No change to their crossing
or stair logic. The imp ran again with the final counter. The new
orc fixture affects only its own selector.

Earlier headless runs include prototype climb `2d8688218e7c499ba816d9062da5974b`,
failed door iterations `d3d6d08dc0a94c5fb971970681633a0d` and `94b1481eb5bc4f2bb2343a64601144f2`,
first imp `d2057d18b03540e4b188cbed4fcd3f9a` and missing border orc `37bbb2fae9194c448a46d724fdffea59`.
The isolated baseline required the editor class list, imported fonts
and original byte endings for pinned DATA. Two setup timeouts
(`324ed78409c141eaa40fa13a02b3124e`, `3d6b1d6123d746d8910bee4ccc5a44a4`) are excluded.
The working baseline differed from the stair run only in the three
changed production scripts and two flight fixtures in its input manifest.
Reports and verified disposable inputs were kept. The temporary project,
its dependencies and caches were removed. See `ph-local-flight-20261220`
for setup diagnostics and the cleanup receipt.

No full PH regression, population sweep, independent SAVE continuation
or export qualification was run here. Comprehensive and Windows export
checks remain deferred awaiting explicit user instruction and authorization.
No change to IMP-020, PH-21 or milestone acceptance.
