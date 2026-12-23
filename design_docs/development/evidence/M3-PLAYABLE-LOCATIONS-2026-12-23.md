# M3 playable world locations

## User acceptance

On 2026-12-23 the user confirmed [Playable World Locations](../handoffs/M3-PLAYABLE-WORLD-LOCATIONS-PROMPT.md)
complete through `a061f857`. The delivered sequence covers the stock
Gothway Garden route (`57d47194`), [automatic locations](M3-AUTOMATIC-LOCATIONS-2026-12-23.md)
(`19c07509`), [automatic dungeons](M3-AUTOMATIC-DUNGEONS-2026-12-23.md)
(`f00ad780`), [dungeon mechanics](M3-DUNGEON-MECHANICS-2026-12-23.md)
(`7baecf82`) and the [follow-up](M3-DUNGEON-FOLLOWUP-2026-12-23.md)
(`a061f857`). This closes the assignment review recorded as pending in
the delivery reports. Their coverage limits, unresolved bindings, later
owner integrations and deferred checks still apply. Acceptance adds no
new verification results or atlas-wide qualification.

[Local maps and World Map selection](../handoffs/IMP-026-INCREMENT-2-PROMPT.md)
come next. IMP-026, IMP-059 and M3 remain open.

## Original delivery

Work over `2ac8d03` with existing planning edits. PH, M2 and discovery
acceptance retain their scopes.

## Preparation and cost plan

The earlier 62-assertion stock sample `12050` covers the PH exterior.
Seven tracked inputs differ, including WORLD local session and discovery.
Fresh stock baseline `be999` passed 62 assertions before implementation.
Compare completed reports with matching settings. Keep 60 Hz, 60 FPS cap,
normal imports, all stock adapters and DATA, the DATA opening and 32 zero
seed bytes. Measure first play, 32 idle ticks, 29 walking ticks and 16
settled ticks, the movement delta and pile hit.

MOVE supplies the next physical envelope each physics step. WORLD adds
flight and placement dependencies, then claims terrain and LOC geometry.
Walking into a 12-block site could build a single whole-town root. That
makes release and conflicts simple but delays the first usable street
for every distant model, collision and texture. A placed RMB unit can
stage independently on a shared fitted bed, prioritize current contacts,
cancel by lease, retain nearby neighbors and prepare only the requested
interior. Choose that unit. Keep the resolving index with the locked
publication. Share immutable inputs only within the active site's demand.
Compare an empty approach, one block, a join, a mod addition, retirement,
revisit and restore. Check peak step costs separately from first load.
Idle must continue necessary terrain and actor jobs. Held movement cannot
enter missing collision. No new timing threshold.

## Reference

Pinned DFU 1.1.1, MIT, inspected read-only. StreamingWorld.UpdateLocation
uses TerrainHelper.GetLocationTerrainTileOrigin and advances per block.
The centered 4 × 3 grid starts at southwest tile [32,40]. PH retains its
custom [72,55]. RMBLayout.AddModels uses the 4096-unit north transformation.
GetLocationBuildingData takes the next unused named MAPS entry of the
matching type in block order. BuildingDirectory scopes by X, Y and local
record. PlayerActivate uses 128 source units, Info through HUD, locked
feedback through lockedExteriorDoor, and hours inclusive/exclusive.
PlayerEnterExit and DaggerfallInterior use the subrecord behind the hit,
entry or rest flats and closest doors. The project's explicit matched
links and MOVE validation supersede proximity. FadedTransitionExterior
uses 0.7 seconds or 1.5 on a cold world. Entry uses the default HUD fade.
The static activation branch has no action-door swing cue.

External classic bytes stay outside the repository. Project-authored grid
and binding annotations use the edition pinned by the layout profile.
The first DATA survey counted 117 MAPS buildings, 143 MAPS doors and 175
RMB building subrecords. ARCH3D model 162 occurs twice. DFU Arch3dFile
GetRecordIndex selects the first ordinal. Require that exact payload on
the guarded occurrence. Preserve unrelated ambiguity checks.

## Working route and owners

The stock candidate remains Gothway Garden, location `packs/classic#place-04328`,
one cell south of PH. The winning `world.arrivals:packs/classic#gothway`
declares its host frame, the settlement policy and its independently
qualified surface. Its layout annotation supplies 12 guarded RMB occurrences
in MAPS order, temperate archive substitutions, ground 302 and scenery
504. No original archive or geometry is shipped. TEXTURE.504 SHA-256
`3a711a6b7e83ad6d78a424fc2ec0d4e7f93ec04cc2dcbe9118e40287fec7fa9b`
records 2, 9, 10, 22 and 27 require five extra selector/profile pairs.
The first north approach stopped on an unresolved profile on placement 11.
Measured sizes use the archive width, height and 256-based signed scale,
truncated to integer source units and multiplied by 0.025 m.

The linked building is GENRAM00.RMB, placement 3, building 14, MAPS
general store type 9, quality 3, faction 510. The accepted build
displayed the authored literal **The Adventurer's Trading Post**.
[Increment 2](IMP-026-2-MAPS-2026-12-23.md#vanilla-names) corrected
the earlier seed attribution. Fresh discovery reads **First Class
Supply Store** from seed 2609, GeneralStoresB[1] and StoresA[14].
Previously learned signs retain their assigned text. Record 640 model 120 plane 8 faces east. Doorway
`shop-east` leads to instance `general-store`. Exit 648 model 3702
plane 0 faces north, its bottom at 0.025 m. Flat 657 (199/8) is at
(-1.6,0,1.6) m, directly in line with the right jamb at sole height.
The declared 25 mm sill must exactly fit the guarded plane for the
perpendicular aperture test. The marker and MOVE policy stay unchanged.
MOVE's capsule clearance converts the sole to (-1.91,0.91,1.6).
The outdoor side uses the matched normal and a 0.9 m outward offset.
Flat 661 (184/17) has a scoped stationary person and an actual body.
Service, AI and dialogue qualification remain with later providers.

The greeting resolves quality 270 from the selected TEXT.RSC through
structured text and the current locale. DFU PlayerActivate.PresentShopQuality,
DaggerfallUI.MessageBox and DaggerfallMessageBox use a click-anywhere
parchment, minimum mouse time 0.0833 seconds and Enter release. Use the
same stock popup font, #f3ef2c text and aspect correction as Status.
A fresh press is needed. Escape cancels under the project's reversible
arrival rule. No opening swing or lockpick sound on ordinary open entry.
Info and the door operation are distinct discovery producers. Neither
rendering the greeting nor rebuilding the interior emits a grant.


## How to try the route

Use normal New Game, create a character and leave Privateer's Hold
through its main arch. For another visit start from a save facing the
east door of the general store or a few steps outside the arch. Use the
daytime public opening from 06:00 up to 23:00, outside Sun's Rest.
The location is already known. Visiting the building and learning its
name are separate from that starting knowledge.

1. Head south from the arch into the field. Bear slightly west,
   about 16 metres over the next 290 metres. Continue south over
   the cell boundary. Aim for the north–south lane about three
   quarters of the way from the town's west edge. H now names
   Gothway Garden.
2. Continue down the lane into the southern row. About 67 metres
   north of the town's southern edge turn east, walk about 14 metres
   and turn south again for about nine metres. Face west. The
   east-facing shop door is on your right when walking south. Stand
   within two metres. Choose Info (3), click the door, then choose
   Grab (2) and click again. Dismiss the quality message with Enter
   or a fresh click. Explore the room and activate the door behind
   you. Save Game works on either side of this doorway.
3. Retrace the lane north, across the field to PH. Keep a little
   west of the pile for the last few strides, then angle toward
   the arch. Aim at its face and activate to start a new PH visit.

For reproducibility, these are metres in the exterior host frame
before subtraction of local origins. PH's outdoor landing is near
(65.004,0.898,-70.360). The pixel changes at Z = 352. The southwest
grid corner is (-256,128,915.2), east edge X = 153.6 and north edge
Z = 608. The tested southbound line follows X = 48.5 through the
Z = 710.4 and 812.8 joins. The bend is at Z = 848, the final aim
from (62.6,128.885,856.625) toward X = 60.8. The paired exit lands
near X = 61.7. Neither a displayed status name nor a pixel match
selects a door.

## Publication, ownership and limits

See the [working author example](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#geographic-settlements),
[residency](../../../main_project/scripts/world/ARRIVALS.md#street-and-occupied-building),
[paired surfaces](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md#live-settlement-endpoints)
and [record and SAVE lifetimes](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).
The active parent is a WORLD building with a LOC interior request.
It carries the settlement's geographic identity and the existing
exterior frame's parent site and pairing. Admission and final join
require the actual registered occurrence, contact, reach, occlusion,
permission, physical lock and TIME's regional hours and holiday result.
An unavailable property, lock exception, trespass or unauthorized
entry provider blocks that attempt. No new lock history is claimed.

Only the explicitly linked shop has live traversal in stock Gothway.
No Burgley annotation was needed. The other static surfaces stay
unavailable, with their doors and unresolved status retained. An
unresolved required actor, action, trigger, scenery or access binding
cannot complete the affected placement. This does not qualify other
towns, the classic corpus, second stock exits, guild or residential
access, theft, service, store inventory, dialogue or general population.
The previously qualified multiple-entrance tavern illustrates alias
semantics in isolation. Its bounded test host retains its old behavior.
Unknown classic actions and exceptional axes retain their prior import
and non-execution rules. No external classic or reference files changed.
The declared corrections, geometry and access checks use the selected
edition, with no original-executable comparison.

## Focused checks and corrections

Run numbers below refer to the output ledger. Each crossing uses the real
startup, DATA candidate and adapter composition, with DEV-014 fixture
inputs. The short arch approach places the character on checked support
in PH. The arch interaction and the subsequent walk use the live owners.
The player-facing path uses ordinary session entry with fixture switches
off. Character creation and the rest of the dungeon were outside this
check. There is no settlement switch, teleport menu or test route in
production. The other probes use a short controlled approach or copy
the indicated compatible writer into a new isolated process.

- #55 decoded the winning MAPS site and all 12 placements. Early doorway
  checks #6, #7 and #9 exposed a numeric pixel comparison, the actual
  sill height, then an elevation applied twice. The fix uses the same
  world translation for picking, marker and physics. #10 and #11
  reached the real shop. #17 exposed the missing temperate scenery.
  #20 aimed into a real obstruction. A clear lane through the north
  edge passed #21. #30 and #33 also tested the ordered approach, beds,
  corners, replacement and a second independent SAVE hold. All twelve
  different street occurrences appeared across the sampled neighborhoods.
- #12 saved the street but MOVE's dormant support check excluded
  buildings. #14 expected PH treasure in the active shop layout.
  Separate the dormant PH visit from the live interior and keep custody
  with the original layout. #22 exposed a missing optional mode on the
  classic input. #23 captured the current street and the entered shop
  without prior inspection. #35 and #36 read the two endpoints.
  #45 cast Lesser Fortify Strength on the player and carried the active
  effect indoors. #46 verified the occupied save from that process,
  including the current effect and a usable return. A building visit
  neither starts nor completes a PH reset.
- #49 loaded the street from #42, entered, walked about 0.89 m and
  back with the map closed, disclosed 45 segments, and saved a note
  on the centroid of an actually disclosed face. The note edit uses
  the map owner directly. #50 restored those facts but refused the
  exit. #51 and #53 isolated the short commitment ray. Its contact on
  record 648 was inside the selected surface, exactly at the shared
  diagonal to displayed precision. Independent single-precision
  barycentric sums had excluded it from both triangles. LOC now tests
  signed edges using scalar doubles on the dominant plane. The original
  plane tolerance, actual shape, unique selection, reach and nearer
  collision still apply. #52 had a bad diagnostic field, #54 a fixture
  variable conflict. #55 includes eleven contacts straddling that edge
  and rejects an outside point. The occupied reader now checks the
  live link and settlement of the parent before the actual click.
- #43 exercised fresh cancellation, double input, closing at 23:00,
  physical obstruction of the capsule, permission loss and a late
  reversible failure after provisional publication. The same source
  resumed, the stale callback had no authority, the blocked landing
  exhausted its own candidates and refused attempts gained no entry.
  The subsequent ordinary retry entered and left. #41 tested a
  physical lock during opening hours independently of permission.
  #32 caught an opaque changed-binding diagnostic. #34 rejected the
  changed required content before replacing the playable session.


## Rendering and interaction

Rendered on Intel UHD Graphics 630, D3D12 Forward+, 1152 × 648.
The stock images are in the rendered roots, including `street.png`,
`blocked.png`, `threshold.png`, `info.png`, `quality.png`, `room.png`,
`occupant.png`, `indoors.png` and `returned.png` in #47.
The first #42 threshold still showed the previous blocked notice after
a rapid fixture relocation. #47 lets the real HUD queue clear before
the next capture. The NPC view follows the door view with no changes
to the HUD timer. A departing Info line can still be visible at the top.
Walking and actual Jolt contacts, the nearest interaction ray and the
reverse exit verified the displayed door sides separately.

Compared against the pinned control paths, dimensions and available
classic assets at stock scale. #47 shows a centered parchment roughly
X 265–886 and Y 224–427, five centered lines beginning “Rusty relics”,
and Info with the full stock name at the top. H reads “You are in
Gothway Garden.” inside. #48 shows the changed name on the same HUD and
one line on the smaller parchment at X 336–815 and Y 266–381.
The 320 × 200 reference canvas scales with vertical aspect correction.
#42 used fresh Enter, #47 a fresh click, #43 Escape. The opening release
never dismissed the new modal. The mouse guard is 83,300 μs. Keypad,
alternate mouse buttons and controller confirm were traced in code.
No matched running DFU capture or original-executable pixel comparison
was available. Exact lighting, color, audible mix and frame-level DFU
timing remain unverified.

The #47 acceptance-to-preparation interval of 254.661 ms includes the
test's greeting dwell. Entry reveal began at 735.428 ms and control
returned at 1238.985 ms. Exit was 1102.383 → 1814.737 ms. The fades
therefore measured 503.557 and 712.354 ms, with 1508.350 ms on the
initial PH departure. The simulation clock stayed at the accepted
timestamp. Door mode and aim use the normal input binding and VIEW.
A fresh click after dismissal is required for any further action.

## Measurement windows

The full adapter startup check initially found one new arrival resource
and record, going from 75 domains / 96 resources / 40,668 records to
75 / 97 / 40,669 (#4). The patch changes an existing layout. #5 observed
the new totals but a live code edit invalidated the run. The five
additional scenery appearances and five selectors brought #18 to
75 / 97 / 40,679. #19 verified the corrected inventory, 11 checks.
The shipped generator pins changed with the layout inputs. No new
library, archive or code-loading authority was introduced.

The probes below separate capped process-frame intervals from the
physics probe and from loading. These are local samples, with no
timing threshold. #33 used the same host, with one building worker
active at a time in the sampled frames. Two are allowed if a required
contact arrives during optional work. Counts include other live bodies
under LOC. The settling timer starts after controlled approach placement.
It includes capped waits and any remaining preparation.

| Sample | Resident units | Bodies | Settle ms | Peak interval ms | Idle physics mean / max μs, 32 ticks |
| --- | ---: | ---: | ---: | ---: | ---: |
| #33 PH field | 0 | 11 | — | — | 2942 / 3646 |
| #33 north approach | 6 | 17 | 950.950 | 118.362 | — |
| #33 central join | 9 | 20 | 732.080 | 77.585 | — |
| #33 western join | 9 | 20 | 196.682 | 23.171 | 3524 / 4668 |
| #38 installed + loose shop | 3 | 14 | 216.631 | 16.710 | 5811 / 12961 |
| #42 rendered stock shop | 6 | 17 | 136.275 | 25.183 | 4354 / 12316 |
| #48 rendered installed + loose shop | 3 | 14 | 135.690 | 25.103 | 4835 / 14577 |

The one-block addition and two nearby stock occurrences were present
at the same time. #24's market approach had four units and 15 bodies.
Only district candidates for resident pixels are examined. A stationary
envelope reuses demand until a pose, reach, preparation or surface
change. Active loads, coverage holds, terrain and unrelated owner ticks
still advance. An earlier full-header and unshared preparation (#21)
had north / central peak intervals of 234.356 / 420.677 ms. After
narrower header reads and sharing material inputs #30 saw 116.143 /
74.702 ms. Frame intervals include other work. Individual model decodes,
texture setup, collision publication and initial terrain streaming can
still hitch. The cooperative 3.5 ms record grouping cannot preempt an
individual resource. This is a remaining cost risk.

| Sample | Startup preparation s | Street save s | Occupied save s | Load s |
| --- | ---: | ---: | ---: | ---: |
| #23 stock | 14.737 | 2.123 | 2.505 | — |
| #24 installed | 17.211 | 1.957 | 1.854 | — |
| #38 installed + loose | 17.567 | 2.152 | 1.843 | — |
| #49 stock street | 14.823 | — | 2.711 | 2.475 |
| #36 stock room | 14.627 | — | — | 3.316 |
| #40 installed room | 17.408 | — | — | 2.062 |
| #39 loose room | 16.870 | — | — | 2.012 |

Startup preparation includes mod validation and publication. Different
approaches and neighbor sets affect live costs. These samples cannot
isolate a per-record time. The added site increases validation work
and leaves the live body count proportional to current street demand.


## Mod support review

The original one-block host restriction and a source-specific named
building assumption prevented an independent settlement from using the
same physical and discovery path. The settlement policy now joins the
effective geographic record, block occurrences and access declarations
through DATA. The crossing uses the installed surface, occupancy and
matching outbound offset. The previous stock name is absent from
gameplay code. Room lighting can be supplied per building. Greeting
and Info have HUD catalog keys as well as the installed fallback.
Structural variant or block changes still need the existing DATA and
LOC compatibility checks. Assembly refuses proposals with a changed
unqualified meaning. No new variant, scripting privilege or live
hot-reload mechanism is implied.

- #24 installed the separate Crossroads addition at [109,159]. A
  four-metre walk crossed its actual boundary. The previously unknown
  site gained discovery without a grant from the neighboring known
  site. Info showed Crossroads Trading Post. #40 restored its occupied
  room, then returned at X = 189.90 m.
- #37 exposed a missing fixture Overrides directory. After that setup
  repair #38, #39 and #48 exercised the competing loose changes,
  including a changed room light (0.4), name, localized quality text
  and return at X = 190.25 m. The author example uses the actual
  installed record formats. Script support is unnecessary for these
  changes. The room and street saves are ordinary native generations.
- #29 tried applying a patch before its own addition. Ordering the
  fixture files after the defining files let #31 and #44 reach the
  intended validation failures. #44 rejected duplicate exterior
  selection, an overlapping bed and a conflicting height channel.
  Diagnostics identified the supplying patch and record. Each omission
  consumed its own token. Rescanning invalidated even the clean candidate.
  The original valid package then published both independently indexed
  sites. Private candidate validation precedes gameplay. #33 separately
  rejected retired assignments and required fresh physics.


## Continuous exterior walk

#25 reached both shop visits and the arch vicinity, but deflection
near the outdoor pile missed the final waypoint tolerance. #27 tested
a short return from the opposite side of the pile. #58 then passed 173
checks on the connected route. It starts with the checked short PH
approach, clicks the real arch and uses forward / run input and the
owner's facing interface. There is no controlled repositioning in any
exterior leg. Info, two building entries, closed-map movement, both
exits and the PH return all used the same session. It crossed
[109,158] → [109,159] → [109,158], with eight frame-generation changes
during the walk. The same character, equipment, dormant visit, actors'
population facts, loot, piles and notes survived the two building trips.

Across 16 legs the sum of forward progress was 1883.234 m in 16,295
sampled frames, 271.669 seconds of movement windows. At most nine
street jobs existed. No required streaming wait interrupted movement.
The longest sampled frame was 216.863 ms on the outward cell transition
(#25 saw 227.909 ms on that leg). The largest sampled displacement was
0.338 m near the arch. The town edge and both interior block joins
reported zero airborne frames. As in #25, leaving the shop threshold
involved two airborne ticks on the 5 cm descent from Y 128.935 to
128.885. The return leg settled on support and no ground failure was
reported. The chosen inside landing was exact. MOVE used correction
1 at the matched street exit and 8 at PH.

At the arch all street jobs were gone, the original door handle was
unusable, and the live exterior was down to 11 bodies with one root
and one current LOC and MOVE assignment. PH re-entry returned 42 actors,
69 bodies, 134 interaction targets and the same five geometry callbacks.
The new visit and automap were ready, including the reset and placement
checks in the existing short crossing case.


## Final review checks

The first forced-loss case #57 retained all CORE holds and gave focus
to the explicit recovery choice with the correct diagnostic. Inspection
showed the fade could still uncover a lost endpoint before its last
check. WORLD now supplies its current-operation and playable checks
at each reveal step. The shell keeps or restores opaque black on loss.
This validation runs only during a fade. #59 forced loss at reveal and
verified no uncovered frame, the site, placement, door and phase
diagnostic, retained holds and the explicit handoff to title.

#60 stock and #61 installed plus loose rechecked the real rendered
doorway and the fade with this guard. The rendered command uses a
separate process and profile per case. The stock entry / exit fades
measured 503 / 715 ms and the modified pair 516 / 710 ms. Both had zero
new local cue submissions on the two static transfers, no surviving
old voice, a listener bound to the current camera and no stale PH
music, ambience or scenery ticket. This checks cue routing separately
from the screenshots. The previous Info line is scrolling off the top
in #60's room capture. See #42 for the same settled room. #61's quality
message and darker occupied view were reviewed separately.

These runs also recorded DATA's validator timers in μs using the same
full launch composition. The installed case adds one area with its own
site and layout, plus the loose winners. Projection, validation and
release are separate from the total startup measurement.

| Domain | #60 copy / validate / release | #61 copy / validate / release |
| --- | ---: | ---: |
| world.arrivals | 1184 / 223 / 312 | 1308 / 294 / 361 |
| geography.inputs | 185591 / 265925 / 108307 | 189451 / 221695 / 69174 |
| layout.inputs | 327191 / 149412 / 140022 | 319687 / 146713 / 145313 |

Total preparation was 14.640 s versus 16.663 s, including intake.
No single validator explains that difference. #61 settled at three
units and 14 bodies, with idle physics 4190 / 10563 μs mean / maximum.


#62 repeated the malformed-input checks, verified that a published
registry rejected preparation and a stale commit, then cleared the
returned site array. Both real area policies were still readable from
the untouched active publication. No gameplay was admitted by that
menu-only test. #63 loaded #61's occupied generation in a fresh
headless process in 2.027 s. It retained the loose lighting and the
paired exit returned to the changed street position. This separates
compatible reuse from #34's changed required binding.

### Evidence dependencies

#2, #3 and #8 are input surveys. #15, #16, #26, #27, #28, #30 and
#31 are development observations superseded on the relevant interfaces.
The launcher flagged concurrent edits to interaction, session and
crossing code in #15 and the layout reader in #28. Do not use them
as final proof. Warnings on #23, #26, #27, #30, #39, #44 and #47
concerned the case scripts or launcher. The saves were subsequently
checked by fresh readers. #33, #43, #58, #60, #62 and #63 cover
the corresponding final geometry, negative, presentation and mod
observations as specified above. The shared-edge correction changes
hit qualification. #55, #56, #58, #60, #61 and #63 exercise its
consumers. The final guard changes the reveal and failure cover.
The continuous movement evidence in #58 predates that guard. Its
terrain, geometry, input sequence, target selection, saved facts and
assignment release logic are unchanged. Short checks cover the new
guard independently. This evidence reuse avoids another full walk.

The [existing terrain seam evidence](IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence)
retains its original scope for unchanged providers. The new fitted
bed, edge, frame shift and returns rely on this assignment's own checks.
The [discovery ledger](IMP-026-1-DISCOVERY-2026-12-22.md#exact-task-outputs)
retains the unrelated prior catalog, map and journal observations.


#64 covered the short PH arch outbound and inbound after the fade
repair. #65 repeated the stock exit with the full composition. The
external historical report is
`main_project/tests/.checks/ph-crossing-headless-120501d399ac4a4c830ea692ce346759/origin-stock-result.json`.
The comparison reads completed reports offline. Each row passed
62 checks. The first three timings are seconds. Physics and coverage
costs give the mean / maximum in μs in each matched tick window.

| Stock | Preparation | Entry | First playable | Peak frame ms | Physics idle ×32 | Walk ×29 | Settled ×16 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Historical 12050 | 14.061 | 2.607 | 1.758 | 125.447 | 3426 / 4917 | 4244 / 8540 | 2559 / 2673 |
| #1 before | 17.718 | 2.995 | 1.845 | 153.476 | 5246 / 9346 | 5580 / 9214 | 3100 / 3981 |
| #65 after | 14.426 | 2.626 | 1.762 | 125.067 | 3761 / 5762 | 4736 / 8391 | 3159 / 3734 |

| Stock | Coverage idle ×32 | Walk ×29 | Settled ×16 | Pile centre Y m | Hit m |
| --- | ---: | ---: | ---: | ---: | ---: |
| Historical 12050 | 1013 / 2368 | 1186 / 2270 | 105 / 134 | 0.276602 | 1.652462 |
| #1 before | 1204 / 2446 | 1390 / 3286 | 172 / 217 | 0.264102 | 1.683388 |
| #65 after | 1116 / 2567 | 1292 / 2515 | 138 / 165 | 0.326602 | 1.563872 |

All three measured (-1.200943, -0.013086, 1.200958) m and hit
`pile-1` from (63.80303,0.885,-69.15929). X and Z of the pile agree.
MOVE sizes the target and its centre from the visible pile profile.
The reported Y and first contact vary. These observations establish
targeting and motion, without claiming an identical sampled sprite.
Settled physics averaged 59 μs higher than the fresh baseline while
its coverage mean decreased 34 μs. Historical means were lower on
all three windows. Startup and first-play times vary between processes.
The three individual runs do not establish a speedup or a stable
performance budget.


#66 exposed a compatibility error in the WORLD spatial validator.
The independent bounded exterior provider preflights the spatial
projection before it has an area payload. A direct area read raised
an error there. The helper now recognizes an occupied child only
when present. Full native callers still require a valid area and
complete child joins before checking spatial compatibility. #67 passed
86 checks, including standalone support, changed coverage rejection,
release and continued control. The corrected condition has the same
outcome for every previously accepted full payload. The unchanged
standalone assertions remain the regression check.

#68 and #69 used a fresh installed hamlets writer / reader (135 / 178)
with the current content lock. The original shared edge, deliberate
inspection, eastern arrival with western unload, hidden membership,
H status and per-character grants passed independently from Gothway.

#70 reloaded the explored #49 room after that correction in 2.795 s
and passed 58 checks, including entry knowledge, visit, disclosure,
highlights, notes and the live return. Final #71 stock launch passed
11 checks with 75 / 97 / 40,679 as reviewed. The code change after
#65 only affects the independent preflight with an omitted area.
It does not run on the measured walk or alter behavior for the full
occupied payload. The final launch and both kinds of reader include it.

## Files for review

| Directory | Files |
| --- | --- |
| `main_project/content/av` | `woodland_scenery.json` |
| `main_project/content/geography` | `DISCOVERY.md` |
| `main_project/content/scenarios` | `DUNGEON_CROSSINGS.md`, `gothway_layout.json`, `settlements.json` |
| `main_project/scripts/data` | `LAYOUT_INPUTS.md`, `dungeon_crossings.gd`, `exterior_areas.gd`, `layout_inputs.gd`, `location_assembly_schema.gd`, `location_doorway_schema.gd`, `m2_layout_inputs.gd`, `settlement_inputs.gd`, `shipped_cache.gd`, `terrain_inputs.gd` |
| `main_project/scripts/item` | `outdoor_drops.gd` |
| `main_project/scripts/loc` | `AUTOMAP.md`, `LOCATION_ASSEMBLY.md`, `LOCATION_DOORWAYS.md`, `automap.gd`, `dungeon_assembly.gd`, `dungeon_materials.gd`, `dungeon_traversal.gd`, `exterior_occurrence.gd`, `location_assembly.gd`, `mechanism_persistence.gd` |
| `main_project/scripts/move` | `PLACEMENT.md`, `native_persistence.gd`, `source_support_native.gd`, `world_interaction.gd` |
| `main_project/scripts/session` | `m2_entry_provider.gd`, `session_shell.gd` |
| `main_project/scripts/startup` | `startup_shell.gd` |
| `main_project/scripts/ui` | `shop_greeting.gd`, `status_view.gd` |
| `main_project/scripts/world` | `ARRIVALS.md`, `TERRAIN.md`, `arrival_crossing.gd`, `arrival_routes.gd`, `building_routes.gd`, `discovery.gd`, `dungeon_population.gd`, `dungeon_visit.gd`, `exterior_residency.gd`, `ground_piles.gd`, `local_session.gd`, `location_context.gd`, `spatial_frame.gd`, `terrain_cell.gd`, `terrain_coverage.gd`, `terrain_surface.gd` |
| `main_project/tests` | `ph_crossing_cases.gd`, `settlement_cases.gd`, `stock_composition.gd` |
| `main_project/tools` | `verify_ph_crossing.ps1` |
| `design_docs/development` | `M3_WORLD_LOCATIONS_AND_TRAVEL.md` (existing working changes retained), `SAVE_NATIVE_OWNER_CONTRACT.md` |
| `design_docs/development/tasks` | `IMP-010.md`, `IMP-013.md`, `IMP-023.md`, `IMP-025.md`, `IMP-026.md`, `IMP-057.md`, `IMP-061.md` |
| `design_docs/development/evidence` | This ledger |

Existing edits in the other planning records, discovery evidence and
the original assignment prompt remain in the working tree. No commit,
branch, remote or external data changes.

## Reproduction and exact task outputs

Windows Godot console 4.7.2 stable ed1daf0bf, project imports, Jolt,
60 Hz, 60 FPS cap, fixed 32 zero bytes and DATA opening time for
crossings. Each root has its own source identity, fixture and process
evidence. The run identities distinguish working edits over
`2ac8d03ed0647621d633a411053988d25ed93681`. The headless Windows
certificate-store warning is the existing launcher exception.
No test read a live player profile.

| Input | SHA-256 |
| --- | --- |
| Godot console | `c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643` |
| MAPS.BSA | `8b5550bfcac03b6f605842568fdbfb7cc6bbed7ace5999c33c900ad286fc24be` |
| BLOCKS.BSA | `6f5a4c8d9401c1b00ef83eaac9b0c6c32f53cef6eaa4c7d7027deb739bde4795` |
| ARCH3D.BSA | `a51a9e149168814c4a14dc80bb93d38f153be18dc9754be44bc9c7b25dd46a85` |
| TEXT.RSC | `cdbf1d8caced2888eac2b131185ef508de431ad3b2bb86fe973c5981164d4b52` |
| gothway_layout.json (#58) | `c13e829572ebd2b7f5fbc8ff14fa22bff6b071254b11c58cde9df0aac2b6ff16` |
| settlements.json (#58) | `4737df807735c97a0818c89dced32d616df5666d7c65521da1c5d01cedf8ca86` |

From the repository root use the command below for each row. H means
`headless` and R means `rendered`. Set `$focus` to the indicated selector.
Crossing roots are `main_project/tests/.checks/ph-crossing-<mode>-<suffix>`.
For a reader, set `$writer` to the full root of the indicated earlier
row with its original `crossing.json` and expanded `user/`. To reuse an
archive, copy that JSON and extract `fixture-user.zip` into `user/` of
a new disposable writer under `.checks/` first. Revised shipped inputs
required fresh generations. Historical writers stayed untouched.
Launch roots are `main_project/tests/.runs/launch-audit-headless-<suffix>`.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode $mode -Focus $focus
# For reader rows use this form
& $tool -Mode $mode -Focus $focus -ReadRun $writer
# For the two continuous walk attempts
& $tool -Mode headless -Focus town-walk -TimeoutSeconds 900
# For the stock launch rows
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

A number in the last column is the passing assertion count for that
run's inputs. Failed attempts remain traceable and confer no pass.

| Run | Mode | Selector | Writer | Root suffix | Result |
| ---: | --- | --- | ---: | --- | ---: |
| 1 | H | origin-stock | — | `be9992a4a63d4d5f8df156d8f8b75291` | 62 |
| 2 | H | town-inputs | — | `954e9328dd6440d0bd2323c666b21112` | 16 |
| 3 | H | town-inputs | — | `fae62d2665c5472892ff547b0797590e` | 16 |
| 4 | H | stock launch | — | `c7d36fc0271f46338e1c99a97754c866` | failed |
| 5 | H | stock launch | — | `1c99692f6f1b47318dc51090eef14c95` | failed |
| 6 | H | town-door | — | `8b0c80b5e4e4456190b3ed2b9045dfe6` | failed |
| 7 | H | town-door | — | `b58f760bf27f4e5aab7cc3e76b33c344` | failed |
| 8 | H | town-inputs | — | `ed773c3965b848e4a23ce4b8968e4e31` | 16 |
| 9 | H | town-door | — | `5e89e983a38743aca9b92ec26a10246a` | failed |
| 10 | H | town-door | — | `0dc36ceea42242a8b8894b9e83e1af42` | 39 |
| 11 | H | town-door | — | `336ba9ad3eb643c8a191aae6ec6459e7` | 52 |
| 12 | H | town-writer | — | `c8e62d93eb7d46e8b771839d97bd843d` | failed |
| 13 | H | town-street | 12 | `ace4ed36dda045928e29f8de1b6106af` | 58 |
| 14 | H | town-room | 13 | `bfc431cb677e4906bea933e8ca1376ca` | failed |
| 15 | H | town-room | 13 | `f031d6148ef34bb2b7b44027b8164997` | 40 |
| 16 | R | town-writer | — | `8b46a65d42f34d26a47240765a2a4a04` | 85 |
| 17 | H | town-edge | — | `1f2d06fe7f184528a3627a4c43d2f8d5` | failed |
| 18 | H | stock launch | — | `3f4fe6348da04917a3acf84889a04410` | failed |
| 19 | H | stock launch | — | `fa074872b54345c5a2cc42ad1967416f` | 11 |
| 20 | H | town-edge | — | `2cdcb67fea8f4213b0bddc4f593ee70c` | failed |
| 21 | H | town-edge | — | `c8aa8963e34f492b8eb90a11d347ecac` | 53 |
| 22 | H | town-writer | — | `3a9340a45dd1438ca3a965feaa89c265` | failed |
| 23 | H | town-writer | — | `315ff166e7274e2ab338e43103065eb6` | 80 |
| 24 | H | town-mod | — | `b90a5edf1f1346248f2fd64a872c30ee` | 88 |
| 25 | H | town-walk | — | `58aea34e65094366b5e6368a61f41d11` | failed |
| 26 | H | town-failure | 23 | `a9451df146f44eb0b524d336d72bf8da` | 78 |
| 27 | H | town-return | — | `89b406c2b2d4423890259fc07f102591` | 62 |
| 28 | H | town-door | — | `898539708797436295e39f20d0031b37` | 85 |
| 29 | H | town-invalid | — | `a9e6902d88664520955c4b533fbc5690` | failed |
| 30 | H | town-edge | — | `cff96f691acc4cbc875668c1e27d94d1` | 57 |
| 31 | H | town-invalid | — | `6a327a07f60a4f52805173cae8311cac` | 16 |
| 32 | H | town-changed | 23 | `5cd2bca3c8f94710bb0fa575ce6ec0d3` | failed |
| 33 | H | town-edge | — | `8394b8242a854990a715996bfaf5071b` | 61 |
| 34 | H | town-changed | 23 | `4d5eb661828446ac9add40eae2a855a5` | 17 |
| 35 | H | town-street | 23 | `b54119db5a764451aa0dc7cc01ad5f4d` | 84 |
| 36 | H | town-room | 23 | `11d0c73237974f99ab56b2742c662f32` | 50 |
| 37 | H | town-loose | — | `a9ab613aed51419ba3d90da81d9e05bb` | failed |
| 38 | H | town-loose | — | `e3d534f8d7414665a719eb0cf19bb06c` | 116 |
| 39 | H | town-room | 38 | `4cbb122d58b14df990dbc3afa61d4dd8` | 51 |
| 40 | H | town-room | 24 | `fd9933e1bfd54b34a03d41edaa8565f6` | 51 |
| 41 | H | town-growth | — | `f3ae69c47f30441fb79969cea1babdfb` | 49 |
| 42 | R | town-writer | — | `05c9f0b765654381835063508f702239` | 124 |
| 43 | H | town-failure | 23 | `1697a5984da5446fb22b79df705c5532` | 95 |
| 44 | H | town-invalid | — | `7b65652ca5534097b5ae90c42daf5d56` | 20 |
| 45 | H | town-effect | 23 | `be236e67abaf43c6b5d8f9e7da55a898` | 88 |
| 46 | H | town-room | 45 | `7426618ec0d14463bc28cd90ccecdac8` | 55 |
| 47 | R | town-door | — | `5837e07d5cf44aaabfbc84c3ce365a89` | 98 |
| 48 | R | town-loose | — | `e8ef18dc58ee4e31aa8486ac0c4894b4` | 124 |
| 49 | H | town-street | 42 | `a6cdca9b7e7f453ea0aea89b416bf5af` | 87 |
| 50 | H | town-room | 49 | `31769ea75e3c4661b997122c59a1f2e9` | failed |
| 51 | H | town-room | 49 | `65b1f1fad46a40e495956fb25a90298f` | failed |
| 52 | H | town-room | 49 | `43eda904546e4cc7b20f43a08f4d55f2` | failed |
| 53 | H | town-room | 49 | `e97e99531ff2457fac3b96be16ca7f36` | failed |
| 54 | H | town-inputs | — | `88b22acc979e4b3495dd13ff77156bf0` | failed |
| 55 | H | town-inputs | — | `beec5e747165411cafcd712913c00695` | 29 |
| 56 | H | town-room | 49 | `909c09bbc4e2430ea7476006c6926148` | 58 |
| 57 | H | town-loss | 23 | `05d12b7e866344938982af8ead764cde` | 37 |
| 58 | H | town-walk | — | `52e563f80ccb4178989032f90d6405cf` | 173 |
| 59 | H | town-loss | 23 | `e1b4479c4cc04d58ab8fc5cfbfe97add` | 38 |
| 60 | R | town-door | — | `1d60a36aca344456bdeafd8b9b991431` | 105 |
| 61 | R | town-loose | — | `b36a0609d0f14b86b9bd2bdad6d36c9b` | 131 |
| 62 | H | town-invalid | — | `07bba2d378a840a5b17a3a8a034108ee` | 22 |
| 63 | H | town-room | 61 | `9dc624ac63bb4d59bc499a340e7e733a` | 58 |
| 64 | H | town-return | — | `fa89295973e34dd18d4205c65c962b8b` | 62 |
| 65 | H | origin-stock | — | `dd66c94d11a94487b3a2b579bd8457ec` | 62 |
| 66 | H | origin-areas-smoke | — | `f05df3009ae546f5b0e4d67a6c4c55e3` | failed |
| 67 | H | origin-areas-smoke | — | `a704ed4bfa65428ebce8c06df16b5175` | 86 |
| 68 | H | origin-areas-discovery | — | `b75a8c6eeefc4722b9c85c7eb8697f36` | 135 |
| 69 | H | area-discovery | 68 | `59191e8628d1460eabe6776dec472593` | 178 |
| 70 | H | town-room | 49 | `157ba426b4fa440b9eb2d2d1243c81ed` | 58 |
| 71 | H | stock launch | — | `aa364a99800f4303addbf1d1597a4268` | 11 |

### Retention and open gates

Only the 71 explicit test roots above and the separate
`main_project/tests/.checks/m3-streets-0752` support directory were
maintained. The latter keeps the parse log, owned-root list and cleanup
script. All owned children exited. After checking containment, links,
process records, fixture identities and inactive storage, each manual
archive was reopened and its entries verified against their source
hashes. Two launch roots used the launcher's own compaction. The 71
test roots retain 537 JSON files, 213 logs, 48 captures and 71 archives
(55.031 MiB of logical file content in total). No copied project,
export, unpacked user profile or shader cache remains there. No global
storage inventory was taken.

The user [accepted the supported route](#user-acceptance). PH and M2
closures and IMP-026 Increment 1 keep their prior status. Local map and
World Map selection, Fast Travel (IMP-059), general population (IMP-027),
services, quests, campaign integration, IMP-026 Increments 2–4 and
IMP-038 remain with their later providers. The west and central
corners, lane and threshold are focused samples. They do not certify
every sidewalk, weather, exterior, supported placement combination or
unlinked building. Broader structural variants and other save
generations have their own gates.

PH-25, comprehensive qualification, broad regression, performance,
platform and corpus sweeps and Windows debug/release exports are
**deferred, awaiting explicit user instruction and authorization**.
No additional parent task or M3 acceptance is claimed.
