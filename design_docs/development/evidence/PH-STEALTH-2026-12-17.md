# PH note 22 · Stealth at the two closed doors

**2026-12-17, user-directed DFU Stealth change.** In the fixed-seed east
junction both orcs now detect the running player while their own doors
are still closed. Each opens the correct unlocked door and follows into
the passage on the aligned run. A quick turn away can leave one searching
its last heard area. No single outcome is guaranteed for another seed,
character, arrival time or route.

## Cause and owner decisions

[The earlier pursuit repair](PH-BACK-ROOM-ORC-DOORS-2026-12-17.md)
addressed an orc facing the frame at melee spacing. Its initial quiet
approach was consistent with the previous cover rule. The old fallback
required a clear visual path, excluded the outer edge, reused the old
die result and allowed a failed illusion gate to reach Stealth. The current
[NPC-010 decision](../../design/systems/NPC/NPC-010.md) supersedes that
cover rule. No door, actor or location ID enters the runtime decision.

* Inspected the read-only pinned DFU 1.1.1 source under
  `Assets/Scripts/Game`. `EnemySenses.cs` lines 431–470 and 618–656
  separate hearing after detection from an independent Stealth check.
  `FormulaHelper.CalculateStealthChance` supplies the chance of staying
  hidden. A failed roll detects. The fallback has no ray veto, including
  at solid walls. This is a source comparison. No DFU binary was run.
* NPC uses existing eligibility, classic activation membership and current
  concealment before resolving fallback. A forced update or broad distance
  probe does not grant band membership. At up to 25.6 m inclusive, reuse
  current detection within an assigned window. Below half speed skip odd
  player minutes. Otherwise a previously encountered player at or above
  half speed can be detected without another roll. RULE still computes
  `2 × floor(trunc(distance / 0.025) × live_skill / 1024)`. Its published
  formula hook, percentile mapping and NPC random purpose are unchanged.
* An exact Stealth sample is a point for pursuit. Recent sight or sound
  keeps its original sample time and priority for up to 12.5 eligible
  seconds (DFU's 200 classic ticks). A Stealth point confers no visual
  velocity, visual spell permission, sight alert or clearance to attack.
  [Ordinary hearing](../../design/systems/NPC/NPC-009.md) retains the
  project's prior-contact requirement and approximate search area.
  Closed doors can pass sound, walls block it. Existing hostility, content,
  activation and alternate-sense rules still govern the delivered scope.
* NPC owns current detection separately from lifetime encounter memory.
  Reevaluate on each eligible observation, clear on loss or invalidation,
  and reset on switching to a target. Native pair state accepts an optional
  boolean `detected` with true requiring prior contact. The current window
  supports reuse. NPC and CHAR still release any in-flight practice after
  acknowledgment. Only a genuine roll can grant the minute's single use.
  No new journal, replay, save migration or activation history.
* [MOVE](../NPC_MOVEMENT_CONTRACT.md) now admits a read-only dry flight
  search once after an obstructed direct step. The previous path repeated
  player and owner validation and a start-volume test for up to 129 segments
  in this chase. Reuse only synchronous facts and native scratch, and
  check each distinct leg, endpoint, occupancy and bounds. Exhaust the same
  height, diagonal and level options in order. NPC retains only its selected
  waypoint and existing deadline. A committed step always checks again.
  Callbacks, water, hazards, door operators and resizing keep ordinary
  dispatch. A cross-tick blocked-route cache would need invalidation on
  player, body, door and layout changes, so none was added.

## Reproduction and outcomes

Windows, Godot 4.7.2 stable `ed1daf0bf`, source base
`09ac13e4622b2ee8b9956a05428d3ab15175b1a2`. Each population run carries
its own engine, source and classic input identities. Retained paths below
are under `main_project/tests/.runs/ph-population-headless-<id>` unless
marked rendered. The junction uses a checked arrival marker, 32 zero seed
bytes, 42 real residents, block 0911 placement 00004 and normal 60 Hz
updates. Start at sole (60.8, 12.875, −24.8) facing south. No injected
memory, player activation, door mutation or actor teleport in either
Stealth course. Ticks below are zero-based.

* `back-rooms-lure` selects odd minute 209957131 via TIME, waits six
  ticks, runs toward (60.8, −22.28) in XZ, holds alignment for 148 ticks,
  then withdraws. Both observers first detect at tick 7. South enemy-34
  at 6.98 m rolls 41 against 4% remaining hidden. East enemy-35 at 14.24 m
  rolls 22 against 10%. Both are unsighted. The east acoustic path is also
  blocked. Each keeps its one assigned roll. CHAR gains one use altogether.
  South opens 00007 at tick 22 and crosses at 50. East opens 00006 at
  162 and crosses at 190. Both reach the passage by tick 287 at Z −26.47
  and −27.13 m with valid capsules. Headless 36 checks
  `47a82e85b58b4fc6bdfb65a67d112bc2`.
* `back-rooms-stealth` starts in even minute 209957130. Both can detect
  an initially stationary player at tick 0, at 7.10 and 14.26 m. Run
  toward (61.5, −22.28), hold for 85 ticks and withdraw. South opens at
  15 and crosses at 45. East reaches (64.76, 13.73, −23.01), within 3 m
  of its last heard centre (62, 14, −24). It searches there with no door
  request. This is the hearing-area stopping rule. 31 checks
  `62a4a20a71254542999b6ad0a252c7e2`.
* `back-rooms-close` isolates the older player-opened path with the
  clear-path policy. After player opening at 178 and closing at 391, the
  east orc reopens at 442, crosses at 483 and continues. South stays
  unaware. 27 checks `42f964c942f64945a3e936b704d22b5b`.
* Separate menu save and cold load, `back-rooms-writer` (23 checks,
  `062d4e6b4d194ad785b09fd3ffcba8cb`) and `back-rooms-reader` (14,
  `69f323c801c14eb39b541d41443f5fb9`). Exact sensing payload including
  both covered contacts and practice restored. First resumed tick adds
  no perception draw or practice. Use the writer root as `-SourceRun`.
  Loading uses the same resolved content. Older content locks were not
  qualified.
* Independent rendered `back-rooms-lure` (37 checks,
  `ph-population-rendered-765edb8f34e6496fa3701183772d0838`) matched
  all 288 headless player positions, both orc sample arrays, pursuit counts
  and door ticks. Reviewed `east-junction.png` at tick 74 with the south
  orc out and east door still shut. The initial headless course preceded
  the dry flight optimization. Total segment counts fell by eight each
  at ticks 70, 142 and 212, consistent with reusing the vertical leg.
  Rechecked the final headless build (36 checks,
  `4c3fd307590f4c42b85509a445e0d11e`). Every field except the three
  timing measurements matched the rendered trace across all 288 ticks.
* Existing `orc-doors` (312, `26bd986f044145e9987ab86e5b237f11`),
  `doors` (316, `6f5ddde432e741c98bc46f9cc328e700`) and
  `flight-doors` (332, `4018e9dc7f624ff6bf78d1eecf82f7fe`) passed on
  the final path planner. These use controlled memories, including the
  original seed 0x14 lock and bash control. They protect stale revisions,
  pause, deliberate bash and retry, actual passage, bat refusal of closed
  panels and repeated clearance under an open header.

## Performance and behavior

Headless elapsed microseconds per instrumented simulation callback. P99 is
nearest rank. The 16,667 μs count helps locate spikes at 60 Hz. These are
single local runs, excluding rendering and out-of-band diagnostic rays.

| Course | Pursuers | Ticks | Mean sensing | Mean movement | Mean callback | P99 | Max | Above 16,667 | Motion segments |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Early turn, previous | 0 | 226 | 2122 | 712 | 6797 | 11210 | 23183 | 1 | 0 |
| Early turn, new | 3 | 226 | 2129 | 1629 | 8434 | 16378 | 29824 | 2 | 676 |
| Run, previous | 0 | 25 | 2107 | 728 | 7066 | 8130 | 8130 | 0 | 0 |
| Run, new | 3 | 25 | 2370 | 1925 | 9844 | 14857 | 14857 | 0 | 92 |
| Hold, previous | 0 | 85 | 2095 | 707 | 6517 | 8046 | 8046 | 0 | 0 |
| Hold, new | 3 | 85 | 2123 | 1655 | 8305 | 17893 | 17893 | 1 | 270 |
| Last wait, previous | 0 | 50 | 2130 | 731 | 6745 | 11766 | 11766 | 0 | 0 |
| Last wait, new | 3 | 50 | 1951 | 1468 | 7845 | 10547 | 10547 | 0 | 111 |

Compared the first 226 recorded player positions against the same input
before editing (`f6dbc861fa98427a92de6020281dd2e5`), all equal.
The table includes the first callback, the largest in each run. With it
excluded, callback maxima were 11,766 and 17,893 μs. There were no opening requests on the old route and one on the
new early-turn run. Neither run needed static spacing rays. The three active
pursuers include a third nearby enemy. The additional movement buys real
pursuit. The stationary wait in the final aligned run had three pursuing, mean
1,822 μs sensing, 1,931 μs movement and 7,842 μs total (50 ticks).
Timings describe their recorded builds. The final flight-only refinements
preserved the measured orc behavior.

### Five-rat movement control

`-Focus kiting-crowd -CrowdCount 5`, 720 fixed ticks. Reused the
[prior trace](PH-BACK-ROOM-ORC-DOORS-2026-12-17.md) for context after
checking engine and relevant runtime identities. Stealth intentionally
changes detection, participating actors and RNG, so compare exact traces
across the flight repair with Stealth enabled on both sides.

| Run | Mean / P99 movement μs | Mean / P99 sensing μs | Mean / P99 / max callback μs | Above 16,667 | Results | Segments |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Before Stealth `38894983e9a246cfb922dac54139d46b` | 2854 / 3897 | 2375 / 2804 | 10188 / 12749 / 19353 | 1 | 5253 | 3377 |
| New Stealth, original planner `2b35618390f7492ba5d581d81dfd461b` | 4325 / 18196 | 2368 / 3344 | 11765 / 25145 / 27786 | 50 | 5344 | 10608 |
| New Stealth, final planner `281ab4ae71a54b0fb99356c7c84e0480` | 3848 / 9725 | 2482 / 2945 | 11624 / 17322 / 18682 | 14 | 5344 | 10566 |

The newly aware flyer enemy-12 exhausted 129 segments in each of 48
blocked searches. Intermediate `c8484e099ad240f5a1a780f82bf1faed`
reduced movement P99 to 11,195 μs. Including level probes and reusing
scratch brought it to 9,725 μs. Every pass had 65 assertions. The final
`-BaselineRun` comparison matched the unoptimized Stealth trace byte for
byte (SHA-256 starts `720B1FF48B874F03`), including 42.393 m travel,
all poses, pursuit, activity, combat and RNG. The two Stealth runs each
had 4,761 counted probes, 165 route rays and 38 ground searches over
178 options. Native sweeps still cost time. Twelve of the 14 remaining
long callbacks included this obstructed flyer. No new cap, deferred
decision or lower collision quality was used to suppress that work.

## Mod-support review

Removing the old obstruction condition unconditionally would have left
no way for an author to retain a sight-first approach. Added the optional
boolean `stealth_requires_clear_path` under `npc.sensing/policies`.
Stock and omission use false. True checks the same visual obstruction
independently of cone and of the acoustic path. Existing range, speed,
cadence, practice, capability and `npc.remaining-hidden` interfaces remain
replaceable. No new manifest capability or privileged script is needed.
[Contract and state fields](../NPC_SENSING_CONTRACT.md) are current.

* `profile_launch.ps1 -Mode headless -Stage stock`, 11 checks, unchanged
  70 domains, 88 resources, 39,743 records. Evidence in
  `launch-audit-headless-4f8ca1e870e841d981a9145c491b48be`. Later edits
  changed flight queries and fixtures, with no publication changes.
* `back-rooms-invalid`, 7 checks, `c9eae8768f9f4b77a6fa5612732cd18d`.
  A managed integer in place of the flag, missing movement link and invalid
  reach reject before publication, each with its contributing file.
  Correcting and rescanning succeeds and preserves the later name patch.
* `back-rooms-mod`, 31 checks, `933b686c72614a878cb2f892f0b4c31c`.
  Managed `junction.review` adds a policy with false and custom actors.
  A loose patch sets true, keeps managed identity and wins in both live
  profiles. Neither actor gets a covered Stealth roll. With explicit
  noise acquisition, south hears the player's vertical settling motion
  at tick 1. East first hears the run at 34. South opens at 61, shortens
  from 2.4 to 1.55 m, crosses at 129 and returns to full height. East has
  opening permission but 0.1 m reach and waits.
* `back-rooms-refusal`, 31 checks, `6f02e117d4c44a9fbc445e8aef252084`.
  With shortening disabled south opens but cannot fit. East has 1.5 m
  reach and bash permission only, remains ineligible to open and leaves
  the unlocked panel untouched. No unresolved defect found in these seams.

## Focused checks, retained inputs and limits

Use `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus <stage>`
with the named options above. For the visual check use `-Mode rendered
-Focus back-rooms-lure`. The launcher reports source identities and cleans
owned disposable storage after exit. Independent script checks used the
same Godot binary with `--path main_project --headless --quit-after 120 -s
res://tests/<script>.gd` and isolated APPDATA, LOCALAPPDATA and log roots.

Under `main_project/tests/.runs/stealth-20261217` the final small tests are
`lifetime` (stealth_lifetime_cases, 113), `bands2` (npc_relevance_cases,
2,710), `vertical` (npc_vertical_occlusion_cases, 26), `pipeline3`
(npc_movement_pipeline_cases, 84), `kinematic` (npc_kinematic_cases, 19)
and `flight` (npc_flight_cases, 21). All passed. These include successful
hiding at the inclusive range, skipped and reused checks, concealment,
authored shorter range and four-minute window, expired contact, practice
retry and release, native validation, grounded step and detour selection,
airborne ordering, dynamic occupancy, full capsule and stale-ticket refusal.
The separate legacy `sensing_cases.gd` explicitly selects the former
clear-path behavior and guaranteed illusion passage for its controlled
roll-count test. It passed parse check only (`coursecheck`). Its larger
historical UI and preferences course was outside this review.

The same short root retains logs for `red`, `red2`, `covered`, `bands`,
`readercheck`, `pipeline1` and `pipeline2`. Corrected stale progression
and rest fixture dependencies. Seven covered checks failed against the old
sensor. Intermediate passes preceded the added boundary and level cases.
The Windows root certificate store message is present on sandboxed headless
runs. No script error was accepted as passing.

The launch and population reports retain their own manifests, bounded traces
and archives. The earlier 15-assertion running probe used
`697d20b657e74c35b8eeca6e6c21400d`. The following diagnostic runs are
excluded from passes. Verified archives of 84 non-cache files across these
six inactive roots before removing only disposable storage.

* `19d5b7134186475f9f3de0e89645d29b` ran past the intended observation
  into player death. The early-turn course now ends after 50 wait ticks.
* `af3ce6f352664dd8ab4cd8506bbec6e8` and
  `cab17fb5b72043e989f05458c0cab653` compared session-local diagnostic
  counters across a restart. The new session starts at zero. Compare the
  actual payload across processes and draw deltas inside the reader.
  `f73918855cda4d4aa02eed8d2efd7404` timed out on a diagnostic script
  indentation error, fixed before the successful reader.
* `04a24a49874a4f39be7a831252c00644` and
  `9fbaee28353a491ea4b4a3353ff150b5` treated lack of keyboard input
  as silence. MOVE reports vertical travel during settling. Both corrected
  courses verify each first contact and the absence of covered rolls.

Changed owners are DATA sensing policy and stock JSON, NPC relevance,
sensing, native validation and movement, and MOVE actor placement and
kinematic motor. Startup and the PH launcher dispatch the new stages.
[IMP-020](../tasks/IMP-020.md) and the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md)
remain open. This is focused evidence for this seeded junction and the named
controls. Human confirmation of the original rooms and feel, general dungeon
routing, arbitrary custom compositions and milestone acceptance remain open.
Comprehensive regression, stress and platform qualification and Windows
debug/release exports are deferred, awaiting explicit user instruction and
authorization.
