# Privateer's Hold player attack cost, 2026-12-17

The [earlier combat course](PH-MELEE-DETOURS-2026-12-17.md) peaked at
24.179 ms on zero-based update 217. The player phase used 15.646 ms.
This was the first damaging player contact after three misses. The
same update combined live weapon validation, candidate selection,
contact revalidation, settlement and first-use effect setup.

## Changes and lifetime

* [Impact feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md) prepares
  complete animations after enemy presentation binding on fresh entry
  and native restore. The visual projection supplies the physical model
  IDs before the physical service is bound. Resolve each distinct model
  through the published DATA profiles and use the same exact ID then
  fallback model mapping as the event. Share textures by classic archive
  and record or ordered export references. Do not preselect a cue, consume
  randomness, start a sprite or submit an audio or combat event.
* [ITEM](../ITEM_EQUIPMENT_CONTRACT.md) indexes the specific captured
  weapon within the current actor's equipped slots. It still inspects the
  current possession on each request, checks original identity, role,
  breakage, recovery and availability, and returns detached current facts.
  No validation result crosses a callback or wear. In the eight-slot
  fixture each weapon read inspects one item. Protection reads inspect
  all eight, including candidates for ambiguous coverage.
* [Contact selection](../PLAYER_CONTACT_CONTRACT.md) retains the most
  recent round shape's local surface by exact radius and half-axis.
  All nine by 32 cap samples and, where applicable, all nine by 32
  waist samples remain. Transform them with the live pose, regenerate
  aim-dependent points and test the least candidate by distance,
  component, sample and XYZ. A blocked first ray resumes in the full
  sorted order without repeating a callback. Both acquisition and
  later validation query current actors and blockers. The template
  expires on replacement or retirement. No cached hit, pose, ray,
  target, decision, completed action or new SAVE field.

Enemy movement, pathfinding, sensing and Stealth schedules, combat
windows, hit rules, wear, damage and RNG ownership were unchanged.

## Matched measurements

Windows, Godot 4.7.2 stable, isolated stock Privateer's Hold, 42 actors,
32 zero seed bytes, DATA opening clock, fixed combat inputs and 256
60 Hz updates after entry and equipping. Separate headless and rendered
`verify_ph_population.ps1 -Focus performance-combat -CapturePerformance`
courses with default physics pacing. No competing game or build.
Each candidate used its corresponding baseline trace. Both pairs
passed `compare_performance.ps1` with the original checks and useful
outcomes. Durations below are milliseconds of host work within the
measured course. One pair per mode cannot establish significance.

| Measured work | Headless before | Headless after | Rendered before | Rendered after |
| --- | ---: | ---: | ---: | ---: |
| Host mean | 10.203 | 10.310 | 10.471 | 10.370 |
| Host p95 | 13.591 | 13.698 | 14.270 | 13.785 |
| Host p99 | 16.175 | 15.396 | 16.512 | 16.302 |
| Peak host, update 217 | 24.179 | 19.148 | 23.851 | 18.278 |
| Player combat mean | 0.928 | 0.912 | 0.949 | 0.917 |
| Player combat, update 25 | 7.856 | 7.238 | 8.056 | 7.316 |
| Player combat, update 89 | 8.324 | 6.948 | 8.393 | 7.450 |
| Player combat, update 153 | 8.314 | 7.533 | 7.958 | 6.978 |
| Player combat, update 217 | 15.646 | 10.745 | 15.612 | 10.095 |

The peak fell 20.8% headless and 23.4% rendered. Each of the four player
attacks improved in both modes. Whole-course mean changes were mixed,
about 0.1 ms either way. Headless sensing, movement and player motion
averaged 0.047, 0.037 and 0.034 ms more respectively. Those phases
were flat or cheaper rendered. The positive hit still exceeds 16.667 ms.
Normal gameplay FPS cannot be inferred from the 31 rendered intervals
in the scripted, traced and batched course.

The opt-in preparation timer covered policy lookup, seven model IDs
and two sequences totaling 23,200 pixels, about 91 KiB of RGBA8. It
recorded 5.812 ms headless and 6.116 ms rendered before reveal.
Total entry went from 2.675 to 2.741 s headless and 4.735 to 4.698 s
rendered. These single entry observations include other work and noise.

## Gameplay equivalence

Both gameplay traces were byte-identical before and after **within each
mode**. SHA-256 prefixes for the 256-update combat trace were
`d3714c99437a1c` headless and `fa1d99737f2fce` rendered. The 32-update
opening trace was `f8bd425b3e490f` throughout. Compared sensing tracks,
targets, movement, physical poses, vital state, combat state, player
position and RNG. The scheduled counts matched at every update (1,195 total). The ordered actor, target and outcome lists
matched exactly, with three player misses, two enemy misses and one
positive player hit.

The retained headless control and freshly captured rendered control
had identical engine and 739 input hashes. Each optimized inventory
differed only in the seven production files, the combat fixture's
out-of-window preparation observation and the feedback mod fixture.
The optimized inputs matched the working tree. Classic and effective
content manifests were identical. The dedicated lethal-hit fixture
now owns readiness and texture identity assertions. Intermediate runs
with those extra assertions in the benchmark proved trace equivalence
but are excluded from the matched timing comparison.

## Mod-support review and fixes

* The first implementation attempted a physical actor lookup before
  fresh combat binding. The new readiness check failed. The resident
  visual projection now carries the resolved model ID. No hardcoded
  actor, stock art record, equipment slot, dimension or target count is
  used by the optimization.
* Speculative reads must not displace other classic or mod art.
  Classic preview uses a local copy of the archive directory with
  shared byte buffers. No additional persistent archive slot is claimed.
  Custom classic providers without the stock preview path retain normal
  on-demand reads. The speculative budget is 262,144 pixels per pass
  (about 1 MiB RGBA8 before driver overhead). Over-budget and later
  arrivals can still incur first-use cost. Stream large on-demand
  effects one frame at a time to avoid retaining a second full sequence
  of raw images. No new mod limit or change to the 16 live sprite limit.
* Installed feedback and loose precedence were exercised through the
  real content pipeline. A loose skeleton override referenced an
  installed 6 by 6 image. The sprite used that very texture on the
  first cue. The existing missing sound export case still rejected
  publication without creating actors and recovered after correction.
  A controlled missing final image verified no partial cache entry,
  no entry-time recovery hold, required recovery on actual use, complete
  retry and release. Timing, size, accessibility and requiredness stay
  per cue. Textures live only for the locked scope and are never saved.
* Controlled custom equipment covered changed role, wear, breakage,
  removal, pending work and ambiguous armor. Custom samples and live
  Jolt bodies covered ties, ordered blocked rays, later yaw frames,
  changed pose and radius, exposed capsule edges behind a narrow bar,
  a new solid wall, sphere and box order and the authored cap. New
  assertions target the actual interfaces without adding script
  permissions, new schemas or content. No open defect found within
  those extension points. Arbitrary third-party combinations remain
  untested.

## Focused evidence and retention

Local `main_project/tests/.runs/ph-population-<mode>-<id>` reports
from `main_project/tools/verify_ph_population.ps1`. The first two rows
use `-BaselineRun` and the last reader reuses the verified
[Stealth](PH-STEALTH-2026-12-17.md) writer via `-SourceRun`.

| Mode and focus | Checks | Input or control | Candidate |
| --- | ---: | --- | --- |
| Headless performance-combat | 801 | `0b5651c03e5649e39204414e45b9ec88` | `f3427cad44664ff9a9d0ff68c51937aa` |
| Rendered performance-combat | 822 | `c82fa2e40869448b915f6def3e77185c` | `681777ab15384b84b30eba12292df2fb` |
| Headless feedback-mod | 331 | Installed and loose | `dbee3bd1755e47d1ae0b8a116d086a7d` |
| Headless fall-death-bat | 20 | Lethal hit | `2caf274a284b4410980064a1712ab81c` |
| Headless back-rooms-reader | 15 | `062d4e6b4d194ad785b09fd3ffcba8cb` | `17e5cd550a2c4c7397aa0ea8fd95bb5a` |

All passed. The lethal hit used the five prepared frames without a
second decode. The cold reader rebuilt textures with no live cue,
reroll or repeated practice. Headless direct Godot scripts
`res://tests/player_hit_preparation_cases.gd` (32) and
`res://tests/ph_feedback_boundary_cases.gd` (57) passed. Logs are in
`ph-player-hit-20261217/joltfinal` and `initfinal` under the same
task root. The headless sandbox emitted its known root certificate
store warning.

Intermediate headless IDs were `7a1e23d610f241beacdc3b80904e9740`
(failed early binding check, retained as negative evidence),
`48a7aa5b84ed4d61913afec0063256e6`, `df8cf7b494704e5d8ca4d6d4cf826df0`,
`b8d94111d8fc4589b5172f2eef5cdf52`, `651abcd0190e4b7bb4b204cfcf018bc5`
and `f0d95395a1b443d7bc381890d9d390cc`. Intermediate rendered ID
`3b404fcf8b5246068f99e8d6b24eb3fe`. All 13 owned population
roots retained reports, logs, captures where generated and verified
disposable inputs. The separate script root retains small logs.
31 large JSON files were transparently compressed and verified.
107,623,465 logical bytes across owned roots. No copied project,
export or isolated profile remains. Earlier inputs were read-only.

No acceptance or readiness change. Comprehensive combat, pathfinding,
mod and project qualification and Windows debug/release exports remain
deferred pending explicit user instruction and authorization.
