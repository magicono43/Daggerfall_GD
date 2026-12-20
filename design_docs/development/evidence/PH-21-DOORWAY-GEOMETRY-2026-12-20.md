# PH-21 doorway geometry and bounded exterior

The [PH-21 assignment](../handoffs/PH-21-EXTERIOR-LANDING-EXIT-RETURN-AND-RESET-PROMPT.md)
extends [the original geometry register](PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md)
at `PH-EXIT-01`. This note describes the active physical bindings and their
isolated check. Ordinary session, reaction, native restore and visit reset
evidence is separate. No IMP-025 or milestone closure is claimed.

## Source observations

Base `1f88ccbd6ad2533efd2cb84dfa994f6c4052cc59`, Godot 4.7.2
`ed1daf0bf` on Windows. The [resource manifest](../../../main_project/content/scenarios/ph_geometry_resources.json)
pins the external source files. [PH crossing](../../../main_project/content/scenarios/ph_crossing.json)
pins both block payloads, both model payloads, occurrences, record poses and
original plane numbers. [The layout](../../../main_project/content/scenarios/ph_geometry_layout.json)
retains the marker guards and separately names the actual exterior return.
Original game assets remain external and read-only under their original
license. The independent source interpretation uses local DFU 1.1.1 MIT
and the project archive formats. The annotations and temporary boundary
are project-authored.

* MAPS region 17, ordinal 179, PItem offset 280567, exterior key **50049**,
  map ID 187853213, pixel (109,158), CLIMATE.PAK sample (110,158) = 231,
  Woodlands. Dungeon LocationId **50050** remains separate. The one-by-one
  exterior's original block codes (40,30,143) give CUSTAA30.RMB,
  `packs/classic#block-0578`, at `placement-00000`. There are no building
  parents. The single miscellaneous model at byte 6776 is the mound and door.
  The additional exterior editor flat 199/10 is distinct from dungeon Start.
* The source conversion in [layout_geometry_frame.gd](../../../main_project/scripts/data/layout_geometry_frame.gd)
  uses 0.025 metres per layout unit, model integers divided by 256,
  angles in 2048ths of a turn and reflected Y and Z. RMB miscellaneous props
  add 4096 source units in Z and four in Y before reflection. The RDB has
  its own grid in that same local metre frame.

| Side | Static surface | Centre in Godot metres | Unit normal into playable space |
| --- | --- | --- | --- |
| Dungeon | S0000999.RDB `placement-00001/record-00172`, byte 22663, EXT 70300 plane 0, texture 95/0 | (27.825, 39.575, -11.425) | (0.707107, 0, -0.707107) |
| Exterior | CUSTAA30.RMB `placement-00000/record-00000`, model 43601 plane 17, texture 331/2 | (65.286816, 0.96123, -70.64309) | (-0.707107, 0, 0.707107) |

The RDB plane is 1.25 by 2.25 m. At centre height and lateral offsets
±0.45 m a first-contact Jolt ray strikes it. At ±0.8 m it strikes stone
model 58006 / LX0 (`record-00206`, address 14928) instead. That record
also supplies the room floor and roof at Start. The outdoor face is about
0.99 by 1.95 m. At ±0.8 m its stone jambs share the **same model and
record** but fail the aperture test. Jolt reports face index -1 here.
The owner resolves the scoped collision shape and tests the first contact
against the decoded original triangles and facing. A body, nearby wall,
animated leaf, or coincident ambiguity cannot authorize traversal. An
intervening collider wins before surface selection.

Two different source records can be authored over the same wall. With
multiple declared doorways, LOC sorts their aperture bounds along the
widest axis during preparation. It compares potentially intersecting
coplanar triangle pairs in the wall plane and refuses any common area.
Only candidate neighbors need precise tests. In the worst case all
bounds overlap. No comparison list persists or runs per frame. The
single-pair stock site skips this preparation work.

## Landing and presentation decisions

The pinned DFU files are relative to
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
`MeshReader` classifies door textures. `Utility/RDBLayout` gathers
70300 exits. `Game/PlayerActivate` distinguishes a static dungeon exit
from bashing at the same face. Ordinary exit goes directly to
`Game/PlayerEnterExit.TransitionDungeonExterior`. The cart option uses
TEXT.RSC 38 only when the cart and preference are present.
`Terrain/StreamingWorld.PositionPlayerToDungeonExit` finds a low entrance,
adds radius plus 0.1 m and faces outward. This site has one actual entrance.
Explicit mappings select it and the same-site return. No origin or nearest
door fallback is used.

* The 0.30 m player radius and 0.10 m gap put the outside centre 0.40 m
  along the normal. MOVE derives the sole from the bottom of the actual door
  and tests (65.00397, 0.898086, -70.36025) against RMB support at -0.025 m.
  The exact capsule passes, with downward support sweep distance 0.01625 m.
* DFU `StartDungeonInterior` prefers Enter and faces north. The user's
  north-facing cave assumption remains in place for Explore only. DFU
  `TransitionDungeonInterior` uses Start and orients away from the exit.
  Its `MovePlayerToMarker` offsets the standing controller and calls
  `SetStanding`. The project instead uses a checked sole and bounded MOVE
  candidates. `Game/Automap` uses Start for its entrance beacon. Native
  restoration uses the saved pose, with neither fresh marker selection nor
  fresh arrivals.
* Start 199/10 `placement-00001/record-00118` is at
  (28.375, 38.975, -12.400). Measured floor Y = 38.400, roof Y = 41.600.
  At the exact centre Y = 39.885 the support sweep misses. The legacy
  candidates through -0.50 m still miss and -0.60 m intersects the floor.
  A guarded, landing-specific -0.575 m candidate (23 source units) fits
  between those two. Candidate 8 gives centre (28.375, 39.310, -12.400),
  downward support distance 0.0040625 m and a clear full capsule sweep,
  headroom and doorway side. No source marker moves.
* The bounded exterior reuses all 256 CUSTAA30 ground records (grass 2)
  and real mound collision. The layout chooses Temperate texture 302 and
  woodland nature 504 following `API/MapsFile.GetClimateSettings` and
  `Utility/ClimateSwaps.GetNatureArchive`. `Utility/RMBLayout` orders
  nature offsets by x, reversed row plus one tile, and -2 source units of
  engine elevation. The 29 nonempty placements use 17 original single-frame
  [replaceable billboard profiles](../../../main_project/content/av/woodland_scenery.json)
  with source header dimensions, truncated size × scale / 256 adjustments
  and base pivot. The engine never treats those flats as world actors.
  An optional `nature_border` declaration adds 96 decorative instances
  just beyond the four edges. These reuse the woodland profiles on one
  batched view without collision, object identities, simulation draws or
  neighbor residency. They are project scenery outside the original RMB.
* The extent comes from the resolved exterior actor environment. This
  provider requires an axis-aligned, dry rectangle wholly supported by
  an actual RMB. One extra static body has four side boxes and a roof,
  inset 0.05 m for movement and native clearance. The body has no grippable
  climb mesh, doorway, item support, or map record. Travel and levitation
  cannot cross the boundary. There is no streamed neighbor or terrain seam.

## Staging and release

Point reads of the published WORLD index select routes by layout and
side during preparation. MOVE now reuses the existing body and area rays
when targeting. LOC considers only the door list for the nearest body’s
scoped shape and record. A fresh ray and occluder check at commitment
protect against changes since targeting. A route guard checks
the actual decoded model, effective block, exact pose and source plane
under that activation. A replacement without equivalent topology fails.
The world provider uses the same arrival name and doorway in both directions.

The existing local preparation isolates Jolt collision in a temporary
SubViewport. Destroying the source at activation would leave no recovery
when live MOVE validation or visit preparation fails. Preparing an entire
second session would duplicate unrelated actors and services. Instead LOC
temporarily detaches the old root under the current CORE hold, keeps its
current view, map resources, environment, marker and acoustic references,
and stages only the one target. Maximum geometry is one source and one
target. `finish_provisional` frees one root and retires its query receipt,
either restoring the old root without dispatch or announcing the new one.
No provisional root or counterparty receipt belongs in SAVE.

The [AV bindings](../../../main_project/scripts/av/world_materials.gd)
share one deferred cleanup per synchronous scene change. Formerly each
mesh exit queued a sweep and billboard weak references could survive
disposal. Deferred cleanup keeps reparented live nodes and prunes dead
mesh and billboard registrations together. A rendered disposal before
the fix left five dead billboard references after the dungeon and six
after the exterior. Both counts returned to zero after the fix, with
zero live mesh registrations left on either side.

## Focused verification

The [maintained fixture](../../../main_project/tests/ph_doorway_probe.gd)
publishes the stock catalog, uses an isolated CORE admission fixture and
prepares real LOC geometry and MOVE candidates in Jolt. The fixture
uses a fixed seed, no simulated time and no player events. A fresh
process exercised each mode. The independent ordinary session and SAVE
courses cover the parts beyond this physical handoff.

```powershell
& ./main_project/tools/verify_ph_doorway_probe.ps1 -Mode headless -TimeoutSeconds 90
& ./main_project/tools/verify_ph_doorway_probe.ps1 -Mode rendered -TimeoutSeconds 90
```

| December 20, 2026 run under `main_project/tests/.checks/` | Observed result |
| --- | --- |
| `ph-doorway-probe-headless-5aab3deccea2452291e69069fc528ce0` | Passed 83/83 |
| `ph-doorway-probe-rendered-72d362cff9c24eabb92443b68c3063e6` | Passed 86/86 on D3D12 Forward+, Intel UHD 630 |
| `ph-doorway-probe-headless-f100194816b64c3da0c6a3f54d745435` | Passed 91/91 after the multiple-door guard |

Both modes checked the original plane identities, rejected unknown
doorways and intervening bodies, matched the raw first contact against
the scoped recast at all five lateral samples on both sides, and checked
the two capsule outcomes above. The outdoor case checked dry motion, 29
original placements, 96 peripheral instances and three registered static
bodies. Swept standing capsules hit all four sides and the ceiling before
the full 110 m motion. These bounds checks exercise collision geometry.
They do not separately qualify every movement spell.

The last headless run used the same command with eight additional
assertions. A synthetic second record used the real triangles on each
side. Exact copies and partial overlaps failed preparation. Separated
parallel and side-by-side doors passed. The earlier rendered run still
applies to the single-door layouts and their unchanged presentation.
It did not exercise the added multiple-door guard.

The reviewed `landing.png` and `entrance.png` in the rendered root use a
960 × 600 isolated view at the actual candidate plus 0.7 m eye offset,
then 5 m farther out looking back. The first shows a woodland clearing
and grass. The second shows the recessed wooden door, stone cheeks and
turf mound. This comparison uses the source measurements and placement
rules above. Fixed [daylight and mist](../../../main_project/scripts/av/exterior_lighting.gd)
use a procedural sky and one directional light. The finite clearing
leaves a visible horizon between distant trees. No streamed terrain,
weather, seasonal sky or time-of-day simulation is implied. DFU runtime
screenshots and pixel equivalence remain unverified.

### Earlier diagnostic runs

All roots below are under `main_project/tests/.checks/`. They preserve the
original observations and are excluded from the passes above.

| Root | Use and disposition |
| --- | --- |
| `ph-doorway-probe-headless-33f14dbd308f47298f9ec9c451fc06c3` | Initial dungeon survey identified the unresolved doorway context and measured the actual arch. |
| `ph-doorway-probe-headless-10400e9c0cfe423d90e2ebade08e6db3` | Exterior qualification failed at a precision mismatch between a scalar and the 102.4 m Vector3 edge. The comparison now uses the same frame conversion as the floor. |
| `ph-doorway-probe-headless-55440ee5d54c41e28fca2e37ddffc03c` | Both poses resolved, but the water assertion passed an untyped exclusion array. Fixed the fixture. |
| `ph-doorway-probe-headless-44fb1a60bfa142e68197bab95ad9bfd7` | Concurrent runtime source change invalidated the run. |
| `ph-doorway-probe-rendered-d6168ef5801f4840ada0af69188c0fd2` | Release assertions found the retained billboard registrations. The earlier captures also informed the peripheral scenery. |

The eight roots retain 2,241,543 logical bytes of fixtures, file
identities, logs, settings, reports and reviewed captures. Only the
isolated shader caches were removed after the owned processes exited
and their paths and contents were checked. No copied build remains.
The host's root-certificate-store diagnostic was present in both modes.
No run used network input. Comprehensive qualification
and exports remain deferred pending explicit user authorization.
