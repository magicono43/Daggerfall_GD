# PH-21 bounded exterior crossing

## Preparation decision

The 2026-12-20 entry control on 1f88ccbd6ad2533efd2cb84dfa994f6c4052cc59
used `& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`.
Root `main_project/tests/.runs/launch-audit-rendered-b86a1d00c56247b4afaef09f8520e418`
passed 21 fresh and 18 saved checks with inventory 70/89/40065.
Explore to first draw took 5,670,836 and 4,014,561 us respectively.

The shell dispatches a single release through MOVE. The solid ray and nearer
interaction area decide occlusion. Resolve a static plane only for an unmatched
solid in the current geometry. No polling, catalog scan or extra proximity
query is needed during walking. A crossing pays for one destination and holds
one recoverable source. Compare one chosen entrance with additional unrelated
definitions at fixed active workload. Check current counts again on repeat.

Extending fresh entry would replace the session and repeat character, RNG
and inventory setup. Activating LOC directly would discard the old root
before reset and placement can fail. Use WORLD preparation with one
operation-scoped lease instead. Reuse LOC's isolated prepared physics space
and validate the capsule there first. The final synchronous join retains
the old root until the fresh owners and exact pose agree. This costs up to
one five-block layout plus one bounded RMB exterior, their collision, staged
owner facts and art during handoff. Release obsolete work and detach live
presentation, simulation and spatial queries on departure. No idle second
layout or per-trip cache.

## Reference trace

Pinned read-only DFU 1.1.1, Assets/Scripts. PlayerActivate.ActivateStaticDoor
checks 128 classic units (3.2 m), uses `youAreTooFarAway` from
StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv and
ignores exit bashes. The optional Small_cart plus DungeonExitWagonPrompt
branch uses TEXT.RSC 38. The current slice has no owned wagon provider.
No prompt or invented ownership applies. There is no dedicated sound at
the ordinary dungeon transition call. PlayerEnterExit.StartDungeonInterior
prefers Enter, whereas TransitionDungeonInterior moves to Start and faces
the exit normal. Automap.SetupBeacons uses Start. StreamingWorld.
PositionPlayerToDungeonExit offsets by player radius plus 0.1 m and faces
outward. The approved link chooses an exact entrance even with multiple
doors. No lowest-door or origin fallback. FadedTransitionDungeonExterior
blacks out for a frame before switching, then uses 1.5 s uninitialized
or 0.7 s initialized. FadeBehaviour defaults to 0.5 s inside. Use elapsed
presentation time for the linear fade, avoiding DFU's frame-dependent
discard of excess 20 ms step time.

## Delivered boundary

**2026-12-21 update.** [PH-07 / PH-21](./PH-07-21-RETURN-SELECTION-2026-12-21.md) extends the
earlier level-two fixture to earned level 16, both marker policies, an
earned level 17 retry, caster delivery and cold continuation. The older
measurements below retain their original inputs and limits.

See [the production interface and delayed provider](../../../main_project/scripts/world/ARRIVALS.md),
[plane and capsule qualification](PH-21-DOORWAY-GEOMETRY-2026-12-20.md),
[DATA and geographic checks](PH-21-ARRIVAL-DATA-2026-12-20.md) and
[the authoring example](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md).
All measurements below use Godot 4.7.2 stable official ed1daf0bf on Windows,
the original external ARENA2 resources guarded by the [manifest](../../../main_project/content/scenarios/ph_geometry_resources.json)
and the active development tree on the commit above. The launch pair and
crossing fixtures use the opening clock, 32 zero seed bytes, 60 FPS cap
and isolated Windows storage. Each crossing root retains source and engine
hashes, fixture, process record, console output and per-stage result.
The engine reports a local certificate-store read failure in this sandbox.
The checks use local files only.

The entry remains north at record 216. Static exit plane 0 leads from
placement 1, record 172 to CUSTAA30.RMB placement 0, record 0, plane 17.
MAPS location 50049 and dungeon 50050 share the intended site at (109,158).
The qualified exterior is one 102.4 m block. It uses the real grassy terrain
and entrance mound, 29 source placements, a peripheral arrangement of 96
woodland instances, collision on all four sides and overhead, and fixed
daylight. Return starts by record 118 with the guarded local correction
documented in the geometry evidence. No substitution of a survey marker.
The approved DFU-facing baseline has no original executable comparison.

On a release, CORE holds input, simulation, music and save. The outgoing
residency stays recoverable through validation of the destination. WORLD
checks site, doorway, assignment, content, frame, hit, fresh permission,
staged capability and owner readiness. The only provisional swap is
synchronous. LOC's active ticket and MOVE's current handoff replace their
predecessors. The previous pose, mechanism driver, active target leases,
enemy simulation, projectile representations, scenery and local sound are
retired through their owners. A live attack wind-up can be cancelled by
the actor owner. Issued contact work still blocks departure.

Departure retains protected disposition obligations, inactive containers,
assignments and relevant visit facts. It retires current map highlights.
Return stages checked item disposition, mechanism binding and ordinary
enemy and loot selection without fresh player initialization. Candidate
streams branch from current NPC, population and loot sources. Failure
restores the original tables and cursors. Only outstanding decisions,
including absences, empty rolls and appearance, survive a failed selection.
Success consumes the pending reset and publishes one new visit, preserving
current player state, knowledge and notes. See [population](../DUNGEON_POPULATION_CONTRACT.md),
[treasure](../DUNGEON_TREASURE_CONTRACT.md), [native ownership](../SAVE_NATIVE_OWNER_CONTRACT.md)
and [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md).

## Short human route

Select **Explore Privateer's Hold**. Leave the cave through the first rooms
and stairs. Follow the long hall east, turn north, west and south to the
short flight at the west end. Climb into the great hall, ascend its wide
stairs and board the throne lift. Face the lever and activate it. At the
top, step east into the upper corridor. Turn south, climb the paired
flights and follow the diagonal passage around into the exit chamber.
The maintained journey records the actual metre coordinates at each leg.
Enemies are live. The stock spellbook provides healing and concealment.

Approach the arch, select Grab with **2** and release the left mouse button
on the opening within 3.2 m. Walk out across the grass, turn around and
approach the timber door in the stone mound. Use the same control. Turn
back after the fade to see the arch again. A non-protected item left on
the dungeon floor is removed on successful stock return. An item dropped
in the clearing belongs to a separate exterior pile.

## Focused checks

Unless otherwise specified, use `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus NAME`.
For a reader append `-ReadRun main_project/tests/.checks/ROOT`.
The `journey` stage uses ordinary title selection, walking, live collision,
door and lever input, the stock lift and owner-mediated paid casts. It
steers the existing look controller to measured waypoints. It has no
Recall, survey or synthetic collision. Short checks use a controlled
same-layout approach through MOVE's capsule-checked Recall interface.
Both crossing directions always use the real release, bindings and owners.
All named crossing roots below are under `main_project/tests/.checks/`.

* `delay` in `ph-crossing-headless-d0833206ba44430e9565d66257af6d11`
  passed 114 assertions. Actual range feedback was “You are too far away...”.
  A nearer body blocked activation. Reassignment, frame change, Escape,
  provider timeout signal, malformed result, explicit refusal, lost access
  and staged cancellation kept the source. Old completions and a second
  request could neither commit nor release another hold. The independent
  focus gate survived cancellation. A cancelled return retained the
  disposition and the next real return succeeded.
* `writer` in `ph-crossing-headless-5c838f8e06c44144abc6105f37f5f86a`
  passed 80 assertions including actual committed saves before departure,
  outside after walking and after return. Detached contradictions in the
  reset flags, required routes, roster and subpixel position were refused.
* The earlier compatible writer `ph-crossing-headless-d6a6208fff7a4a57b58181834fcd910d`
  passed 66 checks. Its separate `reader`, `outside` and `returned`
  processes passed 29, 46 and 29 checks. Source-order-independent identity
  sets, pose, current pools, visit, population, custody context and map
  observations matched. The outdoor reader restored pixel (109,158),
  offset (524.707455,397.936275) and height 0.885 m, then re-entered.
  `incompatible` against that writer passed 15 checks in
  `ph-crossing-headless-7a6d2b4047454a72864bbc5040e53f83`.
  WORLD returned `invalid_local_world` before replacing a paused live session.
  Changes to the walk-only fixture during the two indoor reader runs
  affected neither reader. Later label, weather, refusal, scheduling and
  fade edits do not change those saved positions, visits or associations.
  The later writer and modified-content readers cover the changed joins.
* [Prior indoor custody evidence](PH-LOOT-REFUSALS-2026-12-20.md#focused-verification)
  remains specific to indoor transfers and refusals. It establishes no
  outdoor custody or re-entry result. Those joins use the new fixtures.

## Mod review and corrective work

The review traced ordinary package discovery, validation of
the effective DATA candidate, the locked point query, actual LOC hit,
MOVE landing, WORLD disposition, native capture, fresh-process restore,
and the first subsequent re-entry. The [example](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md)
uses the same files as the [test installer](../../../main_project/tests/ph_crossing_mods.gd).
No changes to installed player mods or storage.

| Selection and root | Observed in play | Additional process |
| --- | --- | --- |
| `installed` in `ph-crossing-headless-b17e211f10f44c6396cfdd835b2991b4` | 160 checks. `woodland-gate` and `woodland-return`, 0.8 m out. Removed dungeon pile 1. | `outside` 53 checks. Reset after load removes the abandoned pile and keeps outdoor pile 2. |
| `loose` in `ph-crossing-headless-8e013564a5da4a1282226bf196746a66` | 160 checks. Same installed door, loose offset 1.2 m. Kept pile 1 and its original ITEM identity. | `outside` 53 checks. Both piles remain after load and re-entry. |

Both readers restored the current character before crossing. Item 18 from
the looted corpse and map-note-1 remained. The opened door at record 39
was closed on the new visit. The effective versions were
`d4349f2c0d274b6ddc954bc3ed9916d2caac3cba43c66cb022619b53ed0ab094`
and `46a166130f19e8d82cbf53f24cf34b921cfe0957bfed6f890ac999a720848451`.
Reader source-drift warnings correspond to additions to other selectors
and the journey's spell and lift steering. None changed these reader
paths, their stock bindings, saved inputs or gameplay owners.

The first authoring review exposed stale block coverage, ambiguous
door/arrival identities, overlapping physical planes and a possible
cross-reset between layouts sharing the same exterior. DATA now checks
guards and enforces consistent paired layouts and policy. LOC checks
actual plane overlap before activation. The delayed Ridge exercise,
atomic rejection checks, content lock and geographic invariance are in
the [DATA evidence](PH-21-ARRIVAL-DATA-2026-12-20.md).
The first stock save exposed assumptions that dormant inventories required
live NPCs and that the departed lift required a rider support provider
outside. CORPSE and MOVE now require the actual dormant links instead.
Indoor geography uses the native numeric comparison across JSON
normalization. A pending reset on an active dungeon is refused.

The post-implementation review found that an explicit refusal carrying
otherwise valid collision could be accepted. A malformed ticket could also
strand the gate after timeout removal. WORLD now requires affirmative
readiness, a typed matching ticket and current authorization. A late result
cannot use a cancelled assignment. The final failure selector checks both
cases, including actual staged geometry. No separate mod path can bypass
the CORE fence.

The original disposition course in
`ph-crossing-headless-d105b9b53646426db8db490e8be4cba2` passed 168 checks.
The active combat fixture uses controlled lethal CHAR input for the corpse.
The drop, take, changed door, map note, entry and published custody are real.
Controlled per-item protection and a required claim exercise refusal and
mixed disposition. Level 2 and alternate selection are controlled inputs
to the normal return owner. They do not exercise level award UI. The
failed post-selection return preserved the three original RNG positions,
all 50 source decisions including absence and empty loot, item custody
and map state. The retry published those decisions and released the
reservation. A subsequent trip exercised repeat replacement. Source
identities remain stable. New allocations do not reuse carried identities.
The qualified population is the current published roster. Broader level
and species coverage and real QUEST claims remain open.

The final `disposition` run in
`ph-crossing-headless-f78715f92ad4475fa8f9d0284cc8647d` passed 200 checks.
It includes the revised fade timing and rollback, an independent focus
hold in the related delay selector, blocked site rest, no live dungeon
map outdoors, current music site and ambience, and the renewed indoor
bindings. Deliberately losing the WORLD assignment held simulation and SAVE
until the single discard choice retired that disposable session. No
unusable session resumed. The focused existing
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus retry`
passed 445 checks in
`main_project/tests/.runs/ph-population-headless-806b4272dcfc4fc19632c39eaa1cebeb`.

## Evidence boundaries

The change touches the scenario, geometry and provenance files, startup
registration, route and presentation DATA, the [WORLD provider](../../../main_project/scripts/world/ARRIVALS.md),
LOC assembly, traversal, mechanisms and map memory, CORE lifecycle and
shell, entry and restore providers, MOVE targeting, support and placement,
NPC, CHAR, ITEM, combat, MAGIC, RNG and rest participants, and AV's
scenery, enemy and local-audio bindings. The three focused launchers
are [crossing](../../../main_project/tools/verify_ph_crossing.ps1),
[geometry](../../../main_project/tools/verify_ph_doorway_probe.ps1)
and [DATA](../../../main_project/tools/verify_ph_arrival_data.ps1).
Use their source manifests for file-level identities and the uncommitted
working tree for the complete changed-file list.

The original crossing preserved the outdoor pile and creation time across
reset and save. It left duration and protection open. **2026-12-21**
[outdoor expiry](PH-21-14-OUTDOOR-DROPS-2026-12-21.md) now implements
[WORLD-007](../../design/systems/WORLD/WORLD-007.md) for the clearing.
The earlier runs here cover crossing only. The current map and rest models
are dungeon-only. There is no campaign opening, owned cart, wider
streaming or simulated outdoor weather. The real QUEST joint check must
prove claimed actors, recorded deaths, recoverable objects and mixed
custody with the claim owner present. Unsupported required claims refuse
before disposition. Whole IMP-025 remains planning READY and not
dispatchable. PH-20 composed continuation, PH-25, formal human and
milestone acceptance, comprehensive qualification, broad sweeps and
Windows debug/release exports remain open. The comprehensive checks and
exports are deferred, awaiting explicit user instruction and authorization.

## Crossing cost

The opt-in observer samples these two matched headless runs without a
competing engine. Normal play retains no timing samples. The shipped
`trip` root `ph-crossing-headless-a96c55dde8514fc391c7384556a87b91`
passed 152 checks. The `growth` root
`ph-crossing-headless-017a443ed6a04caba614c2d981668498` passed 159.
Sixteen extra same-pixel sites with two doors each changed the locked
route count from 1 to 33. In both runs 1,024 of 1,024 point lookups
resolved to `packs/ph#exterior` at version
`e3a4bcb1f325e913d8a4a1851955df4263195c3308aaf2ec351225e4cfe1eaef`.
Total query time was 29.980 versus 30.841 ms. Validator copy, check and
release grew from 0.977 / 0.116 / 0.259 to 3.740 / 2.624 / 1.055 ms at
publication. Per-frame matching stayed local. Thirty idle frames took
472.1 / 471.9 ms, worst 22.5 / 23.0. Thirty frames aiming at the arch
took 490.4 / 490.8 ms, worst 19.2 / 20.8.

All durations below are milliseconds rounded to one decimal. Collision
is prepare to ready. Capsule is the first clearance check. Qualification
includes visit and appearance readiness. Join is provisional activation,
live recheck and MOVE handoff. Visit is the actual departure or reset.
Release includes old geometry retirement and presentation binding. Black
after release is the interval to the reveal frame. Playable is elapsed
from acceptance to the first process-frame observation with both gates open.
The worst sampled interval includes covered work. The columns omit entry,
guard and scheduling gaps and do not sum to total elapsed.

| Definitions and direction | Collision | Capsule | Qualification | Join | Visit | Release | Black after release | Fade | Playable | Worst |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 first exit | 43.3 | 1.6 | 0.0 | 3.7 | 78.6 | 26.5 | 14.5 | 1515.8 | 1742.9 | 126.0 |
| 1 first return | 800.1 | 2.5 | 902.2 | 7.7 | 985.9 | 43.9 | 1108.2 | 502.0 | 4420.1 | 2155.6 |
| 1 repeat exit | 43.9 | 1.7 | 0.0 | 3.7 | 76.0 | 18.9 | 13.5 | 715.7 | 938.6 | 114.3 |
| 1 repeat return | 803.9 | 2.4 | 904.6 | 7.6 | 907.6 | 39.9 | 1100.1 | 502.2 | 4336.5 | 2065.0 |
| 33 first exit | 45.6 | 1.7 | 0.0 | 3.7 | 78.6 | 27.0 | 14.4 | 1516.1 | 1741.2 | 126.0 |
| 33 first return | 898.1 | 2.5 | 935.9 | 7.6 | 951.4 | 40.0 | 1130.0 | 502.3 | 4536.8 | 2139.3 |
| 33 repeat exit | 51.6 | 1.7 | 0.0 | 3.7 | 76.5 | 28.0 | 13.8 | 715.7 | 947.5 | 124.3 |
| 33 repeat return | 843.7 | 2.4 | 918.6 | 8.5 | 945.3 | 40.4 | 1136.6 | 502.3 | 4463.5 | 2141.0 |

At equivalent stops both runs returned to one active root, one LOC
assignment, one MOVE handoff and five geometry listeners. Indoors the
five blocks had 69 layout bodies, 42 enemy bodies and 134 targets.
Outdoors there were three layout bodies, no enemy bodies and no
indoor targets. The 42 source slots and eight treasure records outside
serve pending disposition only. Preparation peaked at two roots with 72
layout bodies, two LOC assignments and one current MOVE handoff. Neither
the staging counts nor settled counts increased on the second trip.

The earlier disposition diagnostic showed a 3,629 ms covered frame and
about 300 ms from the first observed return fade to playable. The first
tween delta included loading work. The revised code starts an independent
presentation clock after the covered join, splits collision and owner
checks across frames and rechecks the active lease after each yield.
The 1.5 / 0.7 / 0.5 s fades now have their full intervals. The earlier
diagnostic exercised a different inventory and failure workload, so it
does not establish a matched speedup. At that point return took about
4.4 s headless. The atomic visit change and first covered frame after
release accounted for an interval above two seconds. No calendar advance
or delayed simulation catch-up was charged for that pause. See the
[nearby-room follow-up](#nearby-room-return-performance) for the revised path.

## Nearby-room check and screen review

Use `& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus room`
for the short round trip. It selects Explore, verifies the opening cave,
then uses controlled same-layout Recall to (26.17,39.32,−21.62) inside
the exit chamber. Walk about 10 m to the arch with the regular movement
controller, release Grab, walk on the grass, turn around and activate the
real outside door. This fixture needs neither the lower dungeon nor the
lift. The `smoke` selector stops at the arch and `trip` covers repeated
transitions. The longer `journey` is a separate connectivity check.

The first controlled point at the bend outside the chamber was occupied
by a group of enemies. The revised point avoids that crowd without
changing actors or collision. The first successful 57-assertion render
in `ph-crossing-rendered-56074876626d4c7c9d984b0f9a4d7921` exposed a black
sky above otherwise lit trees. The isolated geometry camera missed this.
Forward+ omitted the procedural sky on the transparent gameplay viewport.
AV now draws the normal exterior in one opaque pass. If colour reduction
excludes the sky, the already aligned reference pass supplies it behind
the transparent foreground. The lighting lifetime restores the indoor
target on exit, including when replacing a restored exterior.

The corrected D3D12 Forward+ run at 1152 × 648 on Intel UHD Graphics 630
passed 63 checks. The observed sky sample was RGB (0.5412,0.6471,0.8118)
in stock and geometry-only posterization. The default extra sky pass
remained disabled. The test restored the original in-memory filter before
walking. The first exit and return fades took 1,510 and 500 ms. Playable
frame observations were 3,021 and 4,916 ms with worst gaps of 1,056 and
2,249 ms. These include screenshot readbacks and GPU work and are separate
from the headless comparisons. Input resumed and the character walked
1.55 m away from the entrance before turning. Tests checked the music
site, retirement and ambience processing separately. No live comparative
audio recording or synchronized DFU build was available.

Reviewed captures are retained locally in
`main_project/tests/.checks/ph-crossing-rendered-851db8a393ff4c40b71281f688ae3b44/`.
The names are in presentation order.

| Frame | Compared with the pinned DFU controls, source layout and timing |
| --- | --- |
| `approach.png` | The dark skull arch fills the centre of the view, with Grab and the compass visible. |
| `black.png` | Fully covered before the geometry changes, including the HUD. |
| `fade-0.png`, `outside.png` | Facing out over grass, shrubs and woodland. The full HUD reveals with the landscape. |
| `entrance.png` | The return ray faces the recessed wooden door between the stone cheeks and below the turf roof. |
| `fade-1.png`, `returned.png` | Facing into the room from Start. The brazier, creatures and dungeon lighting have returned. |
| `returned-arch.png` | Turning back at the landing brings the original skull arch into the crosshair. |

The fixed sky, authored woodland margin and straight visible horizon
are bounded presentation differences. This is a comparison with DFU
source measurements and the real classic models. Live DFU pixel and
sound equivalence remain unverified. The AV correction does not change
the route, reset, save format, body counts, selection or RNG. The
later boarding change affects the long navigation selector alone.

## Files for review

The 86 implementation, test, content and documentation files below
include the additional PH review paragraph. The previously present handoff
and its review announcement remain with the user's work.

| Repository directory | Files |
| --- | --- |
| `design_docs/development` | `DUNGEON_POPULATION_CONTRACT.md`, `DUNGEON_TREASURE_CONTRACT.md`, `PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`, `SAVE_RECONSTRUCTION_CONTRACT.md` |
| `design_docs/development/evidence` | `PH-21-ARRIVAL-DATA-2026-12-20.md`, `PH-21-CROSSING.md`, `PH-21-DOORWAY-GEOMETRY-2026-12-20.md` |
| `design_docs/development/tasks` | `IMP-025.md` |
| `main_project/content/av` | `woodland_scenery.json` |
| `main_project/content/layouts` | `PROVENANCE.md` |
| `main_project/content/scenarios` | `DUNGEON_CROSSINGS.md`, `ph_crossing.json`, `ph_geometry.json`, `ph_geometry_layout.json`, `ph_geometry_resources.json` |
| `main_project/scripts/av` | `dungeon_scenery_audio.gd`, `enemy_visuals.gd`, `exterior_lighting.gd`, `local_audio.gd`, `view_color.gdshader`, `view_composition.gd`, `world_materials.gd` |
| `main_project/scripts/char` | `actor_state.gd` |
| `main_project/scripts/combat` | `archery.gd`, `corpse_persistence.gd`, `corpse_preparation.gd`, `enemy_attacks.gd` |
| `main_project/scripts/data` | `GEOGRAPHY_INPUTS.md`, `LAYOUT_INPUTS.md`, `dungeon_crossings.gd`, `dungeon_marker_schema.gd`, `location_assembly_schema.gd`, `world_presentation.gd` |
| `main_project/scripts/item` | `construction_owner.gd`, `visit_custody.gd` |
| `main_project/scripts/loc` | `AUTOMAP.md`, `DUNGEON_MARKERS.md`, `LOCATION_ASSEMBLY.md`, `LOCATION_DOORWAYS.md`, `MECHANISMS.md`, `automap.gd`, `automap_memory.gd`, `dungeon_assembly.gd`, `dungeon_traversal.gd`, `location_assembly.gd`, `mechanism_persistence.gd` |
| `main_project/scripts/magic` | `casting.gd` |
| `main_project/scripts/mod` | `README.md` |
| `main_project/scripts/move` | `ground_coordinator.gd`, `interaction_targets.gd`, `placement_authority.gd`, `source_support_native.gd`, `world_interaction.gd` |
| `main_project/scripts/npc` | `enemy_construction.gd`, `sensing.gd` |
| `main_project/scripts/rule` | `pcg32.gd`, `session_randomness.gd` |
| `main_project/scripts/session` | `m2_entry_provider.gd`, `session_lifecycle.gd`, `session_shell.gd` |
| `main_project/scripts/startup` | `provider_boundary.gd`, `startup_shell.gd` |
| `main_project/scripts/time` | `rest_activity.gd`, `rest_participants.gd` |
| `main_project/scripts/world` | `ARRIVALS.md`, `arrival_crossing.gd`, `arrival_routes.gd`, `dungeon_population.gd`, `dungeon_treasure.gd`, `dungeon_visit.gd`, `ground_piles.gd`, `local_arrival.gd`, `local_session.gd` |
| `main_project/tests` | `catalog_projection_faults.gd`, `ph_arrival_data.gd`, `ph_crossing_cases.gd`, `ph_crossing_mods.gd`, `ph_doorway_probe.gd`, `ph_neighbor_crossing.gd`, `ph_visit_checks.gd`, `stock_composition.gd` |
| `main_project/tools` | `verify_ph_arrival_data.ps1`, `verify_ph_crossing.ps1`, `verify_ph_doorway_probe.ps1` |

## Rendered restore after the sky correction

`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus outside -ReadRun main_project/tests/.checks/ph-crossing-headless-5c838f8e06c44144abc6105f37f5f86a`
passed 49 checks in a fresh process using the existing headless writer.
The writer files keep the original source hashes. The reader has its own
`outside-source-identity.json`. It observed the saved pose, geography and
pending visit before input, with no crossing notification. The reviewed
`restored-exterior.png` shows the grass and daylight from the saved offset.
The existing load notice scrolls away along the top of the HUD. Turning
back and using the door committed one new indoor visit. Later changes
only add diagnostics when the walking selector fails before the arch.

## Isolating the navigation failures

The first cave courses inherited the lift fixture's search limit of
150 samples per horizontal axis at 0.2 m. The long course uses measured
turns to stay within that search range. This route proves connectivity
only. It does not establish the shortest route. Separate approach
selectors make it unnecessary for doorway or reset development.

The early `corridor` check in
`ph-crossing-headless-ceb9ed2c503d4624b355376f1e1fd94f` passed 26 checks
from a controlled lower-hall pose through the stair, lift and upper floor.
Earlier long attempts stopped on the stair, ran out of spell points,
encountered occupied steps or reached the upper chamber without finishing
the round trip. None counts as end-to-end evidence. The rendered attempt
in `ph-crossing-rendered-5f48e912c94343b19b0bbedf3ed3b056` started the
platform but stopped at 29.15 m. Its report does not establish the cause.
A subsequent headless diagnostic in
`ph-crossing-headless-d099ef09685646c3ab75319a04f4213e` confirmed player
death at the lift. The fixture now casts True Invisibility before both
exposed halls, runs through them and reserves the final cast. It does not
disable attacks, remove enemies or change collision or player stats.

In `ph-crossing-headless-99e6f68947854cb28a248f22902700bc` the same
character then reached the upper bend with 31 health. A creature moved
into the path planned for the doorway. The `bend` selector starts at
(33.14,39.32,−3.42) and isolates the last two diagonals with a live
population. Walk through the measured corner, replan if blocked and
retreat if no route remains. The new short selector passed 12 checks
in `ph-crossing-headless-220ffe858a774e07a9e4baede28e3e92` with a
current Grab hit at (27.825,39.575,−11.425). The late fixture edits
do not change any other gameplay or reader code.

The next headless attempt in
`ph-crossing-headless-f7c10ef6e048462e8835c60a8ab6db86` ended while
the living rider was still ascending at 31.45 m. The nine-second fixture
limit was too short for motion with real temporary obstructions. The
journey now waits for the upper endpoint within a bounded 1,200 physics
ticks. After sustained obstruction it can sidestep on the platform,
following the existing lift course. The actual mechanism, its obstruction
rules and published travel duration are unchanged.

**Uninterrupted walk passed.**
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus journey`
passed 77 checks in
`ph-crossing-headless-f541deca872f40b3b51365b13b57cbf1`.
The player selected Explore, started in the north-facing cave, followed
the corridors and stairs, boarded the real lift and released Grab on its
lever. Eight blocked physics frames preceded a successful upper landing
at (42.450,33.011,−26.771). The navigator replanned around enemy 10 at
the bend. It entered the chamber with 16 health and five spell points.
No Recall or relocation was used. The two commits in the same session
landed at (65.004,0.898,−70.360) outdoors and (28.375,39.310,−12.400)
indoors. Walking and strafing displaced the player 1.751 m before the
return hit at (65.287,0.961,−70.643). No title visit or load intervened.
The ordinary path includes live combat risk and may vary with movement
and attack timing. Use the nearby-room selector for routine checks.

## Entry comparison

After the rendering repair, repeated the original pair command once in
isolation. The candidate passed 21 fresh and 18 saved checks in
`main_project/tests/.runs/launch-audit-rendered-d0c1f847f99845119a95f6aa298cb805`.
Both controls used stock Explore in Godot 4.7.2, D3D12 Forward+, 1152 × 648,
VSync 1, 60 FPS cap, 60 Hz physics, 32 zero seed bytes, the DATA opening
clock and 50 ms launch markers. The fresh path was ordinary setup with
both caches initially cold. The saved-settings path hit both caches.
The first gameplay frame used the joined map index and reused 760
preflight images. Geometry stayed at five blocks, 365 instances, 9,263
triangles and 69 physics bodies. The room and journey checks separately
verified the opening pose, HUD/input and live cave gameplay.

```powershell
$before = 'main_project/tests/.runs/launch-audit-rendered-b86a1d00c56247b4afaef09f8520e418'
$after = 'main_project/tests/.runs/launch-audit-rendered-d0c1f847f99845119a95f6aa298cb805'
& ./main_project/tools/compare_performance.ps1 -Baseline "$before/fresh-profile.json" -Candidate "$after/fresh-profile.json"
& ./main_project/tools/compare_performance.ps1 -Baseline "$before/saved-profile.json" -Candidate "$after/saved-profile.json"
```

Both offline comparisons rejected the pair as `INVALID mismatch`.
The data digest changed from
`6D8DB71215306418B43AA44317B1A9D28604AA9A62D6124954484FDD953470B9`
to `5E85A4059C2017928A13FDB4E42418BDE1C9EBDD76CA13D66916334EEA87562D`
and the record count changed from 40,065 to 40,102. These are the only
reported input mismatches. See [the inventory ledger](PH-21-ARRIVAL-DATA-2026-12-20.md#inventory-reconciliation)
for the two new route/layout records and 35 AV records. The code identities
are `cb9296fb7af6568c06b9632827cdbf23f3c6892d007088339809c2d39e3c8054`
and `8ab8abaa90687f293fe9909c147ffbc43d344e6afbb5437e377599f31eb7e6d6`.
No rewritten inputs or relaxed comparator. The values below are raw
observations in ms, one per configuration. They show no increase at the
main stops in these samples. A matched performance result and a causal
speedup cannot be inferred.

| Configuration | First draw | Menu | Geometry assembly | PH ready after Explore | Explore to first gameplay draw | Worst gap | Engine start to PH draw |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Setup before | 2665.4 | 24369.5 | 2707.7 | 5602.4 | 5670.8 | 226.3 | 30170.3 |
| Setup after | 2618.5 | 24255.5 | 2615.5 | 5541.2 | 5612.0 | 222.9 | 29995.3 |
| Saved before | 2801.5 | 12956.3 | 1148.6 | 3946.3 | 4014.6 | 160.3 | 17100.1 |
| Saved after | 2549.9 | 12117.4 | 1104.2 | 3772.0 | 3846.6 | 156.7 | 16094.7 |

## Evidence retention

The exact crossing plan, test index and retention totals are in
`main_project/tests/.checks/ph21-parse-1f88ccbd/` as `roots.json`,
`courses.json` and `retention.json`. The index includes failed
development probes. Early inherited smoke assertions ran before the
crossing harness owned its result and before the corrected approach.
Later trip, writer and room checks reached that same qualified arch.
The early upper-path attempts used the old last bend. The final journey
covers both flights and the corrected approach. The early disposition
fixtures missed the corpse interaction and the door endpoint. Later
successful owner runs supersede those observations. Counts in this
record refer to the specified selectors, never the whole development
history. The index retains the latest report for a reused reader name.

All owned children exited. After checking activity, containment and
reparse points in those 46 crossing roots, verified each of 358 retained
runtime inputs by SHA-256 against its ZIP entry. Removed 451 disposable
runtime and cache files totalling 28,469,769 logical bytes. Verified
all 52 retained stage report hashes. The crossing roots hold 12,714,394
logical bytes, including the screenshots, compact inputs, logs and source
identities. To repeat a reader from an archived writer, copy the writer
evidence into a new disposable direct child of `main_project/tests/.checks/`,
expand that root's `runtime-inputs.zip` there and point `-ReadRun` there.
A new writer already has these directories until cleanup.

The two launch controls and the focused population run have successful
direct compaction reports. Their retained logical sizes are 6,712,450,
6,715,347 and 3,345,010 bytes respectively. The audit directory above
and `main_project/tests/.runs/ph21-visit-parse-01` retain 41,922 and 365
bytes. Together with the separately documented geometry and DATA
outputs this task retains 39,650,639 logical bytes. No copied projects,
builds or exports remain. Historical roots and global storage were not
inventoried.

## Nearby-room return performance

On 2026-12-20 the earlier 4,420 ms headless `trip` observation prompted
a focused re-entry pass. The controlled walk starts in the exit chamber
described [above](#nearby-room-check-and-screen-review). Both directions
use the real door, support, reset and presentation owners. Only the time
from WORLD accepting the **exterior** door to the first frame with input
and simulation released is compared. No full dungeon navigation was run.

A separate headless diagnostic (`79217b89`) timed 1,077 ms to rebuild
the current map synchronously in the covered frame after release.
AV realized 760 images even with 580 already live. Across 20 inventory
bindings, checking the collection callbacks took 108 ms and equipment
callbacks took 28 ms. Another diagnostic (`eb81637e`) measured 197 ms
creating models and instances in the geometry pass. The temporary
timers were removed. These observations identify work within the stages
below and cannot be added to the totals.

* [WORLD](../../../main_project/scripts/world/dungeon_visit.gd) starts
  [LOC preparation](../../../main_project/scripts/loc/automap.gd) on
  the owned return layout. The [index worker](../../../main_project/scripts/loc/automap_index.gd)
  overlaps appearance checks and visit construction. The main thread
  rechecks the ticket, scope, version, transforms, shapes and collision
  providers before attaching live materials. Only the current visit
  can expose knowledge. Cancellation signals the worker between models,
  joins and discards its candidate. The existing synchronous fallback
  remains for fewer than four logical processors, unsupported assembly
  providers, unavailable workers and stale candidates. Its latency was
  not separately measured here.
* The [entry provider](../../../main_project/scripts/session/m2_entry_provider.gd)
  qualifies every current visual. Matching stock classic images can
  use the same session's realized textures. On both warm runs it reused
  580 and decoded 180. No new inactive dungeon, actor or texture cache
  is kept. The [arrival contract](../../../main_project/scripts/world/ARRIVALS.md#publication-and-release)
  records the authority and release conditions. Native state is unchanged.
* [Geometry](../../../main_project/scripts/loc/dungeon_geometry.gd) now
  calculates each plane normal and surface binding once and writes the
  same winding and UV order directly to the final arrays. ITEM takes one
  method list per [collection](../../../main_project/scripts/item/collections.gd)
  or [equipment](../../../main_project/scripts/item/equipment.gd) validation.
  Each required callback and each actor's equipment layout still qualify.
  No validation result survives the call.

Godot 4.7.2 stable `ed1daf0bf` on Windows, base
`120e11d998fa861b01819ce30d5e3b297cd2f3ad`, fixed zero seed, DATA opening
clock, stock Explore, 60 FPS cap, isolated storage, one engine at a time.
Both pairs share the engine and 675 unchanged inputs out of 683 in
`source-identity.json`. The other eight are the seven scripts linked
above and the [fixture](../../../main_project/tests/ph_crossing_cases.gd).
The same pinned PH sources passed the harness guards. Each row is one
sample. Rendered results include screenshot readbacks on Intel UHD 630,
D3D12 Forward+ at 1152 × 648. The new observations read existing counters.
The extra source geometry assertions run after the measured return.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus room
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus room
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus delay
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus disposition
```

Times in ms use the same [stage boundaries](#crossing-cost) as the first
review. Small intervals between frames are included in playable time.
The worst frame is a subset of elapsed time. The first eight characters
of each run ID below identify one full root in the local index.

| Room run | Checks | Collision | Qualification | Visit reset | Release | Black after release | Fade | Playable | Worst frame |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before `e35c765c` | 48 | 875.4 | 972.0 | 1194.2 | 45.4 | 1199.5 | 502.1 | 4870.8 | 2458.2 |
| Headless after `ce546c10` | 821 | 778.8 | 297.6 | 911.5 | 38.4 | 21.8 | 505.4 | 2632.0 | 990.1 |
| Rendered before `aea6ca8d` | 63 | 1133.6 | 972.2 | 900.3 | 55.3 | 1188.4 | 504.9 | 4824.2 | 2163.0 |
| Rendered after `9defe92d` | 836 | 1034.6 | 382.5 | 900.7 | 67.8 | 44.9 | 509.3 | 3010.7 | 1033.5 |

Observed reductions were 46.0% headless and 37.6% rendered. The worker
took 1,154.5 and 1,152.4 ms respectively, including lookup construction.
The final waits were 0.463 and 0.451 ms. All 43,675 map segments from
365 sources were available, with the current entrance. Five blocks,
137 unique geometry builds, 9,263 triangles, 42 actors, eight piles,
one live root, 69 bodies and 134 targets returned. Two roots existed
only during staging. No extra idle work was added.

The rendered reset itself stayed near 0.90 s. Release rose by 12.6 ms
in that pair. The previous optimized sample (`9e3289ef`) measured 57.5 ms
for release and 2,983.7 ms total. Treat small differences as observations,
without attributing them to one change. A covered interval of about a
second remains. The first exit took 1,747 / 1,729 ms headless and
3,241 / 3,063 ms rendered before / after. Fresh Explore initialization
on the final build took 2,954 / 5,268 ms headless / rendered. No paired
startup claim. Reviewed the indoor render and fade. The approach,
covered black, exterior entrance and returned arch PNGs were byte-identical
between the rendered pair. Animated frames can differ.

Other checks started at the arch or the saved exterior. Headless
`delay` cancelled a return after qualification, while the matching
worker was outstanding. Both `2ee7cc58` and `2350224c` passed 130 checks.
Signalling between models reduced time inside cancellation from 928.0
to 100.3 ms. No pending map, disclosure, lost disposition or leaked
operation remained. The next return worked. Cancellation can still
wait for a current model and resource release. Headless `disposition`
(`57ae9ab8`, 208 checks) exercised refusal after assignment, rollback,
retry, repeated visits and recovery.

For the cold control (`3b840b09`, 49 checks), copied the compatible
`crossing.json`, saved generations and settings from archived writer
`ph-crossing-headless-5c838f8e06c44144abc6105f37f5f86a` into a fresh
root and verified the archived inputs against its retention hashes.
Ran `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun $copy`
with that root. The exterior restored without a crossing. The following
door activation rebuilt the map, decoded all 760 images, reused zero and
took 3,364.4 ms to playable. This observation predates the cooperative
stop check. It covers unchanged restore and cold image selection. The
final room runs cover successful worker handoff and the final delay and
disposition runs cover both modified discard paths. No prior route or
growth timing is presented as a result on the new build.

The exact 15 new roots and stage reports are indexed under
`main_project/tests/.checks/ph21-return-120e11d/` in `roots.json`,
`courses.json` and `retention.json`. Earlier rows include diagnostic
and intermediate builds. Each report records its own source identities
alongside it. All children exited. After the activity, path and reparse
checks, verified 107 runtime inputs against their archives and removed
140 disposable files totalling 6,794,810 logical bytes. Rechecked all
15 report and source manifest hashes. The roots retain 8,340,573 logical
bytes plus 17,366 for the index and cleanup script. No older output was
modified. The Windows certificate-store warning occurred on both builds
and was excluded by the existing harness. No new script or engine errors.
The broader acceptance, comprehensive verification and Windows export
gates recorded above remain deferred pending explicit authorization.

## Geometry and population initialization

On 2026-12-20 we timed the same short `room` walk before and after a
second pass, starting at `e2aee271184a3d17779a62ac9ac741c285807f65`.
Each mode ran independently on Windows with Godot 4.7.2 `ed1daf0bf`,
a 60 FPS cap, the fixed zero seed, opening clock and locked PH sources.
Rendered used Forward+ D3D12 on Intel UHD 630 at 1152 × 648. The baseline
added the same three observer marks and post-return fingerprints. The
fixture walks from the exit chamber, activates the real arch, walks outside
and activates the return door. No full navigation course ran.

One sample per build and mode, in milliseconds. Geometry spans prepare
to collision ready. Population and treasure divide the synchronous reset.
Map work overlaps qualification and reset. Playable includes the fade.

| Room report | Checks | Geometry | Population | Treasure | Full reset | Map worker | Worst frame | Playable |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before `8569b26a` | 821 | 764.2 | 796.3 | 61.2 | 866.4 | 1136.5 | 942.9 | 2565.3 |
| Headless after `e163a67c` | 828 | 580.9 | 682.6 | 35.1 | 727.8 | 936.8 | 808.1 | 2252.3 |
| Rendered before `587247ca` | 836 | 1009.8 | 828.3 | 53.0 | 890.3 | 1139.8 | 1004.7 | 2947.5 |
| Rendered after `be1118ce` | 843 | 833.7 | 676.2 | 35.3 | 721.9 | 931.8 | 844.0 | 2616.4 |

Rendered geometry fell 17.4%, population 18.4% and input wait 11.2%.
Headless input wait fell 12.2%. Initial Explore took 2873 → 2714 ms
headless and 5280 → 5041 ms rendered. First exit took 1732 → 1735 and
3025 → 3008 ms respectively. Final map waits were about 0.5 ms. A visible
pause remains. These are observations on this machine, with no timing gate.

### What changed

* Diagnostic `6756ea68` measured about 118 ms decoding model resources,
  72 ms preparing materials and 147 ms instantiating geometry. [LOC](../../../main_project/scripts/loc/dungeon_assembly.gd)
  now reuses 136 verified packed model inputs across the paired exterior.
  They serialize to 639,320 bytes. Actual heap overhead was not measured.
  The arch still decodes for source topology. The first development probe
  `4d53ae74` failed both reuse checks because it omitted the M2 reader.
  The corrected path recognizes the exact stock reader and excludes the
  traversal model. Stale data falls back to source. See the
  [lifetime and validation rules](../../../main_project/scripts/world/ARRIVALS.md#publication-and-release).
* Materials use the prototype's ordered texture keys and direct atlas pixels.
  AV indexes weak bindings by instance ID. The return restored 365 bindings
  and rejected a duplicate. RDB hashing avoids a redundant tree copy.
  The map worker shares exact vertex labels within one model, including
  signed zeros, so faster actor construction does not stall on the map.
* Enemy equipment and inventory accounted for much of population time.
  Probe `aec6b271` measured 157 ms across 20 ITEM constructor bindings,
  including 65 ms in repeated signature checks. ITEM now shares stock
  method declarations and positive locked template checks within one
  reset. It skips stack searches for non-stacking moves. CORE checks
  pending work before validating the current ticket. The diagnostics were
  removed. The three stage marks remain available to the opt-in observer.
* All four room reports agreed on the full SHA-256 fingerprints of geometry,
  43,675 segment IDs and compatibility values, 42 population sources,
  possessions and eight treasure assignments. Pile artwork alone was
  excluded from the treasure comparison because it uses cosmetic entropy.
  The approach, covered black, outside, entrance and returned arch PNGs
  matched byte for byte. Reviewed both returned views. Animated fire and
  in-progress fade captures can vary. Both modes released the input gates
  with one live root, 69 bodies and 134 targets.

### Focused checks and retention

Repeated the four commands in [the first pass](#nearby-room-return-performance).
Headless `delay` (`6e05f163`, 133 checks) cancelled a qualified return,
then invalidated one private provenance hash. The next return reused 135
models, decoded the changed input and restored the correct hash. Headless
`disposition` (`2f06d937`, 208) passed rollback after assignment, retry
and repeated visits. These focused checks also passed.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun $copy
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus loose
& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage selectors
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

* `6b27f55e` (50) used a new hash-verified copy of the same archived
  exterior writer as above. Fresh-process return reused zero models and
  zero images, decoded 760 images and took 3120.4 ms headless.
* `020c38e2` (163) exercised the installed replacement doorway with the
  loose landing and drop retention policy. `d5732680` (131) covered
  lighting and live shader changes with the indexed material fixture.
* The runtime lookup in `layout_inputs.gd` changed the generator source
  fingerprint. Recomputed the old and new pins from normalized sources.
  The stock guard passed 11 checks at 71 domains, 90 resources and 40,102
  records. The reviewed inventory did not change. The launch tool removed
  63,647,714 logical bytes and retained 6,573,565 under
  `main_project/tests/.runs/launch-audit-headless-41c134c9eda8454b98b8dcfe82a87073`.

The 15 crossing and lighting roots, including diagnostics and the failed
probe, are indexed in `main_project/tests/.checks/ph21-init-e2aee27/`.
See `roots.json`, `courses.json` and `retention.json` for exact paths,
statuses, report hashes and source identities. Each room manifest covers
683 inputs. All children exited. Verified 105 archived inputs, removed
127 inactive files (6,741,104 logical bytes) after path and activity
checks, then rechecked all 15 reports and manifests. Retained 7,647,262
logical bytes plus 23,925 for the index and script. The existing Windows
certificate-store warning occurred in both modes. Earlier navigation and
restore evidence retains its original scope. Human acceptance, PH-25,
comprehensive verification and Windows exports remain deferred pending
explicit instruction and authorization.

### Files changed in this pass

Under `main_project/scripts/`, the changes are grouped by owner.

* LOC covers `loc/dungeon_assembly.gd`, `loc/dungeon_geometry.gd`,
  `loc/dungeon_materials.gd` and `loc/automap_index.gd`.
* DATA covers `data/layout_inputs.gd`, `data/classic_model.gd` and
  `data/shipped_cache.gd`. AV covers `av/classic_media_inspector.gd`
  and `av/world_materials.gd`.
* ITEM covers `item/visit_custody.gd`, `item/construction_owner.gd`,
  `item/accounting.gd`, `item/collections.gd`, `item/equipment.gd`,
  `item/loot_assignment.gd` and `item/money.gd`.
* CORE and WORLD cover `session/session_lifecycle.gd`,
  `world/dungeon_visit.gd` and `world/ARRIVALS.md`.

The fixtures are `main_project/tests/ph_crossing_cases.gd` and
`main_project/tests/lighting_reference_cases.gd`. This record and the
[PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) track the results.
