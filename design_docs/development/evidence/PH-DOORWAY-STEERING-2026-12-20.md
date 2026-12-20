# Privateer's Hold · doorway steering · 2026-12-20

At the bear closet, the grizzly went 1.01 m past the centre of a
1.20 m opening and had to come back. A correction to the current
approach brought the crossing from 85 to 24 ticks. The full body
still has to fit.

## Why it happened

The [previous climb](PH-LOCAL-FLIGHT-2026-12-20.md) exposed hesitation
even after LOC made the leaf nonblocking. At placement 3 door 51, the
grizzly started at (10.862, 32.720, 7.025). The centre of the frame
was (9.600, 33.125, 6.475). A direct line to the player met the wall
beside the frame. After sliding along it the bear tried a clear 2 m
lateral detour towards X = 8.329. It reached X = 8.586 before turning.
A 0.45 m radius leaves only 0.15 m either side of centre. Even the usual
0.30 m waypoint arrival tolerance exceeds that allowance.

### Pinned DFU 1.1.1 source, MIT

* [EnemySenses.CanSeeTarget](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemySenses.cs#L876)
  remembers an action door on the first eye-ray hit.
  [EnemyMotor.ObstacleCheck](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1140)
  uses a short capsule cast with half the controller radius and a
  range of radius / √2. A door hit suppresses ordinary avoidance
  and can update the remembered door within 22.5° yaw. That is
  distinct from the body's actual collision size.
* [OpenDoors and HeightAdjust](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1425)
  handle capable enemies within 2 m, conditional bashing and temporary
  height reduction to 1.65 m on a side collision for tall enemies.
  [DaggerfallActionDoor](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallActionDoor.cs#L283)
  can make an opening leaf trigger-only.
* [AttemptMove and FindDetour](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L977)
  follow a target or a 2 m local detour. The
  [detour timer](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L394) ends after 0.75 s or
  within 0.30 m horizontally. I found no separate doorway centring
  action here. The local alignment below is a project improvement.
  DFU runtime frame times were not measured.

## Implementation

[LOC](../../../main_project/scripts/loc/mechanisms.gd) records the
ordinary closed frame in layout coordinates using the model bounds,
independent of the rotating leaf. Open or opening frames occupy up to
eight 4 m cells apiece. Starting to close removes the entries, even
when occupancy delays solid collision. Hydration rebuilds the lookup
from the restored door facts. Layout retirement releases it. There is
one transform per ordinary door and no new saved data or actor history.

The [stock provider](../../../main_project/scripts/session/m2_encounter_facts.gd)
offers a single nearby frame and size. No door ID, target or permission
is supplied. An empty index returns immediately. Otherwise only the
current cell is examined. Ambiguous nearby openings leave the current
step alone. There is no all-door scan, extra ray or route probe.

[NPC](../../../main_project/scripts/npc/movement.gd) applies the
[alignment rule](../../../main_project/scripts/rule/npc_doorway.gd)
on the first eligible dry approach fragment. In local coordinates,
check the projected line at the near and far sides, accounting for
body radius, thickness and collision margin. If it would clip a jamb,
aim towards the near-side centre until aligned and then through the
gap. Limit the displacement to the available horizontal step and the
remaining distance. Keep the normal facing clock. Flyers keep their
vertical velocity component and use existing height avoidance when
above or below the usable opening.

The outer limit is 2 m or the profile's shorter detour distance.
Zero detour probes disable the correction. Custom route providers,
non-dry paths, ongoing detours, strafing, retreat, holds and forced
motion retain ordinary behavior. No special cases for a monster type,
map, door ID or player identity. The approved [movement contract](../NPC_MOVEMENT_CONTRACT.md)
still requires MOVE to check the current full capsule, actors, bounds
and support. A blocked step can still seek a detour or wait. A nearby
opening cannot grant sight, open a closed door or trigger a bash.
No shipped DATA, RNG, mod API or native schema change.

## Matched measurements

Windows, Godot 4.7.2 stable `ed1daf0bf`, Jolt, D3D12, Intel UHD 630.
Base `5395810`. Used the [bear stairs selector](../../../main_project/tests/ph_bear_stairs.gd)
with `-AIDetails`, 42 residents, DATA opening clock, zero seed bytes
and 60 Hz. After the climb and landing wait the harness starts opening
door 51 through LOC. The player stays still and the grizzly retains
its acquired target. No new clue or relocation. Controlled ticks count
until the centre is one radius past the door plane. The door still
finishes moving normally. The rendered capture shows the bear outside.

| Open closet | Ticks | Seconds | Travel | Past centre laterally | Sweeps | Searches | Mean bear update | P95 | Total bear time to cross |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before | 85 | 1.417 | 4.053 m | 1.014 m | 93 | 1 | 565 µs | 618 µs | 48.046 ms |
| Headless after | 24 | 0.400 | 2.200 m | 0 m | 24 | 0 | 552 µs | 614 µs | 13.243 ms |
| Rendered after, controlled ticks | 24 | 0.400 | 2.200 m | 0 m | 24 | 0 | 585 µs | 656 µs | 14.035 ms |

Fewer steps account for most of the total saving. The controlled
crossing is separate from the natural rendered climb below. Prior
rendered evidence comes from the [flight follow-up](PH-LOCAL-FLIGHT-2026-12-20.md).
Only the orc fixture and the post-climb observer differed between its
input manifest and the fresh pre-change headless baseline. The orc
fixture is not executed here.

| 883 steps before opening | Mean physics ms | P95 ms | Mean movement ms | Steps over 16.667 ms |
| --- | ---: | ---: | ---: | ---: |
| Headless before | 8.569 | 11.452 | 1.963 | 4 |
| Headless after | 8.620 | 11.423 | 1.982 | 7 |
| Rendered before | 10.362 | 13.829 | 2.126 | 5 |
| Rendered after | 9.885 | 13.015 | 2.079 | 2 |

P95 uses nearest rank. The final stair and landing (legs 3–5) had
357 draws at 60.0 FPS in each rendered run, 1152 × 648, vsync on,
no engine cap. Median frame intervals were 16.592 and 16.662 ms,
P95 19.153 and 18.557 ms. GPU times and system load varied. These
measurements show no significant cost on this route. They cannot
establish an FPS gain or cover every crowded or modified doorway.

All four climbs had identical resident starts, final RNG counts and
883-tick traces of player positions, pursuits and scheduled actor
outcomes and positions. SHA-256 was
`C2B60D1C1A35273E9E56A36D9D32C58B3A126EFC35BAE71D28524D83F8274216`.
The blocked bat still took ten sweeps on each of 29 retries.

## Checks and limits

The [movement pipeline](../../../main_project/tests/npc_movement_pipeline_cases.gd)
passed 166 checks. These include both directions, a rotated frame,
a live occupied step, unchanged clear lines, an oversized body, stale
scope and layout, opening and closing, a second nearby frame, flight,
zero budget and custom provider dispatch. A first test compared 3D
distance to horizontal speed. The corrected check isolates X/Z and
leaves MOVE's vertical floor settlement intact.

Run `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus <stage>`.
For the climb use `-AIDetails` and compare the measured approach via
`-BaselineRun`. For the cold reader use `-SourceRun` with the successful
flight writer. IDs are under `main_project/tests/.runs/ph-population-<mode>-<id>`.
All rows are headless except the two marked rendered.

| Focus | ID | Check |
| --- | --- | --- |
| bear-stairs before | `8e0046f867504bfbbe4f019e19976f21` | 18 passed |
| bear-stairs after | `d3e9ecd2d40544639eadfab5224efe43` | 18 passed, matched trace |
| bear-stairs rendered before | `b824faaabbf14b90a05b6207e4823c05` | Reused prior measurement |
| bear-stairs rendered after | `99c3db64f3c94191a6c3c2d949b41263` | 22 passed including new overshoot and sweep checks, matched trace, closet-open.png |
| flight-mixed | `7fa29af998cd41a693ffcb8c450ccb7c` | 320 passed, all three position series match prior `9ff8fdbc97b944d9b7665a142e74bc43` |
| flight-writer | `addbd1b1ee1548e5bc122b80f9b0e90a` | 357 passed, inside and beyond the opening |
| reader | `74185730003d49f0b3242c4f063de42a` | 558 passed, both open frames rebuilt, no replay |
| flight-doors | `44781adecdd348c599d86d1d9360a055` | 339 passed, four crossings, lock refusal, closing and pending occupancy |
| orc-doors | `39f7a40b630b48b59fbe9a83233a4a63` | 323 passed, three independent openings and crossings, same final positions as `cd3580dccf464a74bfd8d9bcad397e17` |

The final rendered observer adds assertions and a capture after the
measured climb. The headless report satisfies the same overshoot and
sweep conditions. Production inputs match. The orc case uses the
existing test-only override for two historical border orcs.

The flight writer's old negative test referenced a completed request.
It now validates current body and tactical mode with the owner links.
The initial writer `3d775f4811ae408fad45eff2c426e24d` lacked LOC facts for the new positive
check. That fixture failure is excluded. Including the current
mechanism snapshot allowed both valid joins and malformed-body
rejections to be checked before saving. The reader checks each original
door centre against the rebuilt projection.

Reports, archived disposable inputs, captures and the local trace plot
remain in the run roots and `ph-door-alignment-20261220`. No copied
build or export. This is local steering, with no new multi-room path
search. Comprehensive qualification and Windows exports remain deferred
awaiting explicit user instruction and authorization. No change to PH-21,
parent task or milestone acceptance.
