# Privateer's Hold · multiple pursuers at a door · 2026-12-20

A short pause is acceptable. An enemy holding a doorway in combat
or immobilised there can block the route for as long as it physically
occupies the gap. No timer lets another enemy pass through its body.

## DFU and the project choice

The pinned MIT reference [sets the enemy layer](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/SetupDemoEnemy.cs#L98).
[EnemyMotor.ObstacleCheck](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1140)
uses a short, half-radius capsule cast. Its target and action door
exceptions leave other enemies as obstacles. [AttemptMove and FindDetour](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L977)
choose local alternatives per actor, including vertical alternatives
for flyers, 45° turns and a 2 m detour. [Door use and headroom](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs#L1425)
are separate. I found no shared doorway queue or permission for enemies
to pass through one another after waiting. This comparison used source,
without timing a live DFU crowd.

[Earlier steering](PH-DOORWAY-STEERING-2026-12-20.md) can send two actors
towards the same part of an opening. In PH one orc veered 1.95 m from
centre, then had to follow the wall back. The first pair test at the
near face of a narrower doorway exposed a more serious case. Both tried
to move sideways into one another and each exhausted the same options
again on retry.

## Local response

* [NPC movement](../../../main_project/scripts/npc/movement.gd) first asks
  MOVE for the normal full step. Only a blocked or occupied dry stock
  approach at an eligible opening can trigger a local occupant read.
  The tested bounds enclose the current capsule and requested step.
  Check actual capsule conflict, insufficient width for two, recent
  approach or yield, live pursuit of the same target and independent
  destinations across this frame in the same direction.
* [Doorway rule](../../../main_project/scripts/rule/npc_doorway.gd)
  favours the front actor, then the one closer to the centre line,
  then stable ID for a tie. It can go straight briefly to separate
  converging shoulders. When there is no room left to go straight
  and the leader needs to centre, the follower can back away.
  Other followers can give up this step. A second mutual wait, a
  stale actor or an immobile blocker permits ordinary avoidance.
* At most one alternative step enters full MOVE admission. A failed
  alternative keeps the existing collision, headroom, capability,
  detour and retry rules. No edits to the collision solver or masks.
  No added scheduling pass, new saved fields, traffic history or
  door reservation. A yield is only the current interval result.
  Unchanged custom routes, authored zero detours, attack holds,
  forced motion and pursuit expiry. No new content or RNG draw.

## Reproduction and coverage

Windows, Godot 4.7.2 stable `ed1daf0bf`, Jolt. Base `d832b82`.
The [movement pipeline](../../../main_project/tests/npc_movement_pipeline_cases.gd)
uses two 0.30 m radius bodies, two solid jambs 1.05 m apart, one
rotated open frame and a shared clue. At 60 Hz, the pair has 90 ticks to
clear the frame. Reverse the order of movement in the second trial.
The engine has the old actor positions during this synchronous course.
The live MOVE registry has to keep both bodies apart after every step.

| Formation | Base, normal / reversed | New, normal / reversed | New detour searches |
| --- | --- | --- | ---: |
| Abreast | Only one cleared in either order | 35 / 36 ticks | 0 |
| In line | 27 ticks / only one cleared | 27 / 28 ticks | 0 |
| Both against the jamb | Neither cleared, 12 searches each trial | 28 / 28 ticks | 0 |
| Air profile, abreast | 75 / 75 ticks | 28 / 29 ticks | 0 |

The same fixture ran against a disposable archive of the original
scripts, project settings and movement profile. The original failed
the new assertions as expected. The final headless pipeline passed
211 checks. Flight uses controlled capsules and the flying melee
profile. The test checks stable priority, separation, retries within a
packet, an unscheduled blocker and an opposing clue. For both an attack
hold and paralysis, a controlled COMBAT or MAGIC status keeps the lead
actor at the centre of the door. The follower remained on the near
side for all 180 ticks through repeated blocked retries. Once the hold
was removed it crossed within 60 ticks, still clear of the leader.
The fixtures exercise movement in response to those states. They do
not simulate a player casting the spell.

### Three real orcs

Run `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus door-crowd`
and repeat with `-Mode rendered`. The [PH fixture](../../../main_project/tests/ph_orc_door_cases.gd)
uses the existing orc override for flags 4 and 6 and selects the same
three resident identities as the independent door tests. It starts
opening placement 1 door 199 through LOC. The three start at X/Z
(22, −3.65), (22, −2.75), (21.15, −3.2) with verified floors and
clear volumes. Each receives one historical clue at (32, 26.535, −3.2).
The rest uses ordinary sensing, movement and physics. A crossing
requires the trailing edge of the capsule beyond X = 27.2, the end
of the narrow passage. The measurement stops there. Door completion
is checked separately.

| Run | Ticks to clear by starting slot | Group time | Sweeps | Searches | Minimum horizontal gap |
| --- | --- | ---: | ---: | ---: | ---: |
| Headless base | 67, 119, 77 | 1.983 s | 272 | 1 | 17.24 mm |
| Headless changed | 67, 76, 84 | 1.400 s | 230 | 0 | 1.72 mm |
| Rendered changed | 67, 76, 84 | 1.400 s | 230 | 0 | 1.72 mm |

The changed runs matched at every sampled X/Z position, movement
classification, sweep and search count. The second orc yielded for
three ticks in total. It previously took a 21-tick detour. No
overlap occurred. The before and after plot uses the headless traces.

Per-actor cost includes each update up to that actor's crossing.
Headless mean increased from 689 to 747 µs, P95 fell from 1124 to
1015 µs and the sum fell from 181.21 to 169.59 ms for the shorter
journey. Counting all three through the very last crossing, P95 of
the combined movement time per tick was 3.33 ms before and 3.05 ms
after. These are single controlled measurements, with extra work on
some occupied steps. They do not predict frame rate for a larger crowd.

### Previous landing

Rendered `-Focus bear-stairs -AIDetails` with `-BaselineRun` pointing
to the prior rendered result. D3D12, Intel UHD 630, 1152 × 648, vsync.
Both repeats matched the [prior 883-tick trace](PH-DOORWAY-STEERING-2026-12-20.md)
and all per-actor sweep, candidate, search and collision result counts.
No crowd yield on the climb. In both runs the bear cleared the open
closet in 24 ticks, 24 sweeps and zero searches, with zero overshoot.

| Rendered | Physics P95, whole climb | Mean NPC movement | Final legs FPS | Frame P95, final legs | Frames >25 ms, final legs |
| --- | ---: | ---: | ---: | ---: | ---: |
| Prior | 13.015 ms | 2.079 ms | 60.0 | 18.557 ms | 0 |
| First | 13.018 ms | 2.095 ms | 59.0 | 18.894 ms | 9 |
| Repeat | 12.815 ms | 2.047 ms | 60.0 | 18.049 ms | 1 |

The first run had a cluster of slow frames at ticks 625–642. Sensing
and player movement also took longer on those slow steps. The repeat's
single final-leg frame over 25 ms was at tick 577. The burst did not
repeat. Its cause remains uncertain. P95 uses nearest rank.

### Evidence under `main_project/tests/.runs/`

Population root names begin with `ph-population-<mode>-`.

| Case | Mode | ID | Result |
| --- | --- | --- | --- |
| door-crowd base | headless | `90df8fe219a84654bb3b39d7de1a0724` | 312 passed |
| door-crowd | headless | `d8a5a7c2d81a42508c6e88fa933471f8` | 313 passed |
| door-crowd | rendered | `827b7ac5964543699cac03ed888681a3` | 334 passed |
| bear-stairs baseline | rendered | `99c3db64f3c94191a6c3c2d949b41263` | prior evidence |
| bear-stairs | rendered | `d74003c4b8414cf5b191f13d3036ec97` | 22 passed |
| bear-stairs repeat | rendered | `1713ff0881534d5ca1f4031fa39aeca4` | 22 passed |

Two earlier headless fixtures are excluded. `d1eee80f0d754f648742bd536744da76`
counted all eight orcs instead of the three intended sources.
`be3d51eb18524dfb88dcd5844ec11bad` checked the door before the
opening animation finished. Later fixture work only populated the
pipeline's fallback flight definition fields, outside the PH selector.

`ph-door-crowd-20261220` retains pipeline logs including the original
and final runs and `door-crowd.png`. The temporary comparison project,
archive and caches were removed. Population reports, captures and
verified disposable inputs remain in their respective compacted roots.
The Windows root certificate store warning also occurred in the original
offline test. No network access was required.

This is local avoidance. Opposing traffic, a solid blocker or no
available manoeuvring space can still prevent passage. No changes
to door permissions, attacks, player collision, mod interfaces, native
schema or milestone acceptance. Comprehensive regression, broader stress
qualification and Windows exports remain deferred awaiting explicit
user instruction and authorization.
