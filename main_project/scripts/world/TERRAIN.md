# Exterior terrain • IMP-057 Increments 1–3

## Where the data goes

The [startup provider](../startup/provider_boundary.gd) registers the
[terrain adapter](../data/terrain_inputs.gd) beside the normal arrivals
and origin owners. [DATA publication](../data/DEFINITION_PUBLICATION.md)
validates the final typed references and overlaps. Only a committed ticket
can read the resulting indexes. The terrain adapter indexes definitions
and authored influences, without generating any part of the world at launch.
See the [authoring examples](../../content/geography/TERRAIN.md).

On the normal [arch exit](arrival_crossing.gd), LOC qualifies the physical
plane, outside offset and marker. WORLD fits the original host, then
prepares installed coverage in LOC's private space **before** MOVE places
the capsule. [Spatial preparation](spatial_frame.gd) checks the actual
accepted pose. Native reconstruction uses the same destination and fit.
This includes independent mapped floors without doors. The M2 and created
character providers initially anchor the dungeon indoors. Indoor and
unmapped local assignments have no generated terrain.

1. Resolve the actual point and political region through the
   [current frame](ARRIVALS.md#current-frame). Require the assignment,
   content, exact layout and site. Check every qualified exterior LOC
   doorway for this layout with its own version and projected position.
2. Use the [scheduled cell](terrain_window.gd) for the committed TIME
   season and actual pixel. From the dry host bounds check the entire
   supporting lattice, including all four extremal corners. Resolve
   the floor datum, local material and transition samples, water coverage
   and vegetation exclusions for the accepted landing and each entrance.
   An uneven or flooded support stencil, lost door or obstructed route
   refuses the candidate. The preparation is used for the floor fit before
   joining the destination. Only the registered geometry supplies support.
3. Crossing retains the source until `local_session.finish_boundary`.
   The same operation, content, frame, assignment, qualified LOC geometry
   and fresh placement checks still govern the join. Cancellation or
   rollback retires the destination. Success retires the source. Native
   failure follows CORE's covered recovery. No generation path releases a
   hold, changes a visit, adjusts a pose or emits geographic events.

Call `world.residency.terrain(scope, frame_generation)` for a detached
current summary with the original fit. Pass `Vector2i(x,y)` as a third
argument for one detached vertex. Get the generation from
`world.geography(scope)`. The fit describes the assignment's initial
landing. A moving actor's current position remains with MOVE and WORLD.
A stale session, frame, host, ticket or absent cell fails explicitly.
A valid empty placement or water dictionary means none at that sample.
The spatial snapshot reports availability, gameplay surface, material,
rotation, local bed Y, elevation, face normal, water column and whether
the point is on the authored footprint. Indoors and when classification
is unavailable, test `terrain.available` before reading. A detached
`terrain_cell.summary()` always describes data alone. The window and
residency add `installed` only for a validated binding.

## Physical publication

[WORLD coverage](terrain_coverage.gd) owns a separate active table,
bilateral links and pending optional decoration. [One binding](terrain_surface.gd)
builds a clockwise NW–NE–SE, NW–SE–SW indexed mesh. Its faces also create
the concave Jolt bed. Expand the same CPU indices in order before releasing
the buffers. Apply the 0.0001 m vector snap used by Godot 4.7.2 for
Mesh.get_faces() to the terrain vertices. Append each fitted street patch
in its original order with unsnapped coordinates. Check both against the
render meshes outside timed gameplay when changing engine or generation.
Use the exact triangle for height and normal.
Bilinear interpolation is confined to the flat fitting stencil. Gameplay
and water pick the nearest vertex, ties east and south. The opaque bed
occludes water below it. Equal wet quadrants share a plane. Mixed quads
use matching half-interval planes, with sea level as the dry-side limit.
MOVE checks actual foot and breathing points, intervening geometry,
receiving depth and pool identity. Surface-only swimmers stay at the
surface and cannot dive. A dry bridge carries its own support.

For [climbing](../move/CLIMBING.md), an overlapping terrain body must
still be the current installed shape. Search only the sphere's local
lattice bounds. Reconstruct regular faces in bed order, excluding cuts
and fitted streets. Qualify the dry face by its geometric grade, nearest
point, approach side and measured height. The gameplay water column at
the point decides wetness even on a dry strip with ocean art. At a
convex crease within the same bed, two steep faces with coincident
closest points inside the shared edge can supply a radial normal.
It must face out of both triangles, lie between their normals and
remain steep. The support fingerprint then includes both triangles.
A lone lip cannot supply this arc. A grip retains no lease, scene
object or cached terrain query.

The paired PH route has a whole, unrotated, single dry RMB. Cut out its
actual rectangle, including partial Z intervals. Subtract the fitted
height plus 0.025 m to put the bed exactly at the authored `@ground`
plane. Preserve its texture, record, approach, models and original flats.
Retire the four walls and cap only after qualifying the join. On the
paired exterior use the former optional perimeter profiles for generated
scenery. An isolated bounded floor retains its guards and travel extent.
No path expands a location's presence, door, town or political region.

New bodies must have the intended parent, layer, single shape RID,
transform, immutable matching mesh and shape, correct physics space
and a positive physical ray. Recheck after private promotion or a
frame transfer. Compare shared samples and their cardinal height, water
and visual dependencies exactly. Probe both live banks 62.5 mm inside,
125 mm from each end and near the middle. The 2 mm contact tolerance
allows float32 vertex and Jolt interpolation error. Require a normal dot
product above 0.9999. This tolerance never adjusts an edge or moves
a capsule. Check each consumer's closed footprint separately. A corner
needs all four bodies and all four links.

Exchange the complete group at one simulation boundary, without a
yield, gameplay callback, render or physics step. Detach the old body
only for the final registration attempt. Restore and re-probe it on
failure. Readers borrow synchronously. Remove both link directions
before releasing a binding. A mismatch identifies the pixels and
revisions and rebuilds the affected pair from current DATA once.
A second failure keeps compatible old ground or isolates the missing
bank. A required gap holds WORLD simulation, input and saving while
work advances. Release only `world-stream` after checking current demand.
An unrecoverable requirement goes to CORE. Speculation cannot stall play.

## Scheduling and release

An admitted mapped exterior has one [WORLD window](terrain_window.gd).
It reads the [locked policy and extent](../../content/geography/TERRAIN.md#provisional-terrain-window)
once. The current paired arch has only one exterior side. A private
standalone candidate has its own budget and builds only required cells
before publication. With one such candidate, peak retained slots are
bounded by twice the configured capacity. There is no global pixel table.

[Building returns](ARRIVALS.md#bounded-exterior-residency) may spend
existing private street waits decorating installed ground when the queue
is empty. Check elapsed time between up to four record dispatches (1.5 ms
target), submit the mesh separately and try one fitted patch only if
under 2 ms so far. No individual upload time guarantee. Optional progress
never qualifies a cell or adds a wait. Ordinary streaming retains unfinished
work and error handling. A closing coverage releases its weak view index.

1. [Exterior residency](exterior_residency.gd) holds the original host
   only for fitting. Transfer physical demand to the destination, then
   to live consumers. A distant restore can discard the host body.
   Sampling the host and installing the required private landing use
   separate covered ticks. Other construction stays staged.
   Check the operation again after each wait. The existing 30 s
   safety deadlines cover arch preparation, local arrivals, native area
   preparation and the live WORLD hold.
2. [Spatial preparation](spatial_frame.gd) fits the actual accepted pose
   and LOC bindings on that slot. Fit belongs to the assignment. No
   cached cell supplies landing permission. Keep the previous public
   assignment through provisional construction. Rollback closes the
   candidate. Successful publication retires the source and transfers
   private dependencies to the first live motion check. Teleport and
   Recall keep the public host and release just the arrival claim.
3. Spatial publication centers the square on committed geography. The
   origin, route and generation define one current northwest corner
   conversion for the active index. A rebase invalidates old handles
   before publication, preserves authoritative samples and binds the new
   frame before notifications. Inactive cells have no readable binding.
   A cached sample always needs a fresh binding and renewed links.
4. Before gameplay dispatch, WORLD covers MOVE reach and the union of
   actor, arrow and spell envelopes. The [conversion](arrival_routes.gd)
   includes both banks on a closed tangent and all touched corner pixels.
   A disappearing flight releases only cells no remaining envelope needs.
   Recalculate the union for moving inputs and replace it only on change.
   The optional square clips to geographic coverage. Required requests
   outside coverage fail. This works independently of the 8 m LOC grid.
   A stationary player with no sweeps and a settled window needs no
   selection or job scan.
5. Reserve distinct required pixels first. Fill remaining capacity by
   squared distance, then south coordinate and east coordinate. Preserve
   overlapping jobs. A previously optional cell moves into required order
   without restarting. Keep eligible completed departures in insertion
   order, evict oldest first. When capacity is tight reclaim the cache,
   then omit farthest optional cells. Reconsider them on demand changes.
   An impossible required request leaves the old claims intact. Refuse a
   reversible arrival, fail covered reconstruction or use CORE recovery
   for lost live requirements. A pending live requirement uses the existing
   simulation, input and save hold. No speculative hold or gate release
   from a job.
6. Each slot is queued, building, awaiting delivery, ready or failed.
   Advance one front slot per eligible physics call. Stages acquire nine
   taps and resolved rules, interpolate, apply one indexed influence at a
   time, classify, populate a configured number of rows at a time and
   accept. Ready samples still need geometry. On public steps build up to eight
   mesh rows, then upload and stage, then register. Batch optional scenery
   by profile, decoding at most one new bitmap per optional dispatch.
   A failed speculation stays quiet until promoted
   (one new request) or dropped. An explicit new arrival can retry a
   released failure. Removing a mapping cancels unfinished work before
   recycling the slot.
7. Match the session, host, layout serial, enclosing operation during
   preparation, ticket, signed pixel, slot, assignment and request. The
   slot alone supplies its private candidate. Its revision folds in the
   sampler, effective geography, profile, edits and applicable season.
   Check the guard at dispatch and delivery, including failure. Recheck
   compatibility on cache hits and mint a fresh assignment. No callback
   can itself publish gameplay readiness. The current claims, results
   and bounded cache last only until release or retirement.

## Coordinates, scale and dependencies

Use [geographic pixels](../data/GEOGRAPHY_INPUTS.md#coordinate-and-sampling-handoff)
and [arrival conversion](arrival_routes.gd). Signed integer pixels run
east and south. The half-open local square starts in the northwest.
One pixel spans 128 classic tiles of 6.4 m. A southwest-relative tile
origin contributes `tile_x * 6.4` east and `(128 - tile_y) * 6.4` south
before adding unshifted layout X and Z. Vertical coordinates are metres
above the sampler datum. The fitted height of the dry floor corresponds to
LOC Y −0.025 m. The capsule centre remains a MOVE pose relative to LOC zero.
The stock ocean plane is 27.2 m above the sampler datum.

`world-terrain-2` uses 32 intervals of 25.6 m per axis, 33 × 33 shared
vertices plus one neighboring sample on each side for cardinal slopes
and transitions. This gives four intervals across a 102.4 m RMB floor
and 1,024 authored plant candidates per pixel. Stock scenery uses 16,384.
The original LOC floor supplies sub-grid authored geometry, including the doorway.
Horizontal sample addresses are integer pairs `32 * pixel + index`.
Indices 0 and 32 share samples with adjoining cells. Exact equality
applies to repeated vertices, including slopes, water, visual assignments
and transitions. The dry floor's maximum elevation disagreement is
0.001 m, consistent with the existing inverse placement tolerance.

The geographic reader gathers a 3 × 3 neighborhood of coarse and local
samples. The destination must be covered. Only explicit interpolation
neighbors may clamp to the declared outer bounds. The reader keeps raw
5 × 5 WOODS bytes separate from the classic reversed-Y inner 3 × 3.
For a southward grid, read those northward rows in reverse order.
Authored tiles already run southward. Resolve CLIMATE at classic
`[x+1,y]` or authored `[x,y]`. There is no political, weather, site
or player-position inference. A complete extension can generate even
when it lacks political coverage for travel.

Stock elevation combines bicubic surfaces at 8 m per coarse unit and
4 m per local unit. Use a 5 × 5 coarse stencil and the 9 × 9 local
samples from those nine neighborhoods. Both sources retain the pixel
and subdivision centre registration. Evaluate DFU's cubic polynomial
on each axis. On land add ten times the product of two half-amplitude
Perlin samples at 0.3 and 0.9 cycles per classic interval. Sample every
fourth interval, east and north, on one world field. FastNoiseLite with
seed zero approximates Unity noise. Cap natural land at 1539 m.
The geography fingerprint includes the coarse stencil. Rebuild support
on load and reject stale revisions, including old terrain grips.

The bilinear coarse value times the sum of both scales fixes the unedited
coast. Smoothstep fades relief to that coarse elevation across the 12.8 m
beach band on either side. Keep at least 1 mm clearance on dry land.
For v1 profile overrides of seed, either scale, detail, sea or beach,
retain bilinear interpolation on both grids with signed, seeded variation
bounded by the profile detail amplitude. Stock beach width is 12.8 vertical metres,
and the rock threshold is 600 m. Water has an independent level, extent
at the sampled vertices, reference and surface-only or depth-enabled mode.
A declared plane covers its footprint where the bed is at or below it.
A ground material cannot establish contact or depth. The dry side supplies
the shoreline transition on both sides, including grass and stone.
The ordered transitions are north, east, south, west.

The current dry host uses its source pixel centre as the flat datum,
protecting the entire floor with one extra interval for interpolation.
The outer margin blends with cubic smoothstep of distance to the rectangle
(maximum axis distance). Automatic host margins combine by the weighted
mean of their targets and the maximum influence. Town and independent
area collision bounds contribute exclusions. Neither the settlement
presence policy nor the 8 m demand index defines an edit footprint.
Explicit edits then compose by increasing priority for each declared
channel. A height blends in the same distance metric. Non-height fields
apply inside the rectangle only. All relevant neighboring effects are
indexed with their margins and sampling halo. Revalidate the final fit
even for a valid, intentional override.

## Nature and lifetime

The stock tile field refines each of the two support triangles at
6.4 m spacing for texture and scenery decisions. [Terrain tiles](terrain_tiles.gd)
classifies the 129×129 shared corners and keeps 128×128 one-byte
assignments. Use north-down WORLD rows and reverse latitude for the
DFU noise coordinates. Add 417028 to each scaled coordinate in all
three octaves, using the same Perlin field as elevation. See the
[range and elevation comparison](../../../design_docs/development/evidence/M3-TERRAIN-RANGE-2026-12-29.md).
The three octaves, threshold bands and corner
lookup are documented in the [comparison](../../../design_docs/development/evidence/M3-TERRAIN-DETAIL-2026-12-29.md).
A slot holds the packed record index and two turn bits. Each pending build
retains two classification rows and one elevation and slope row. Release
those scratch arrays and the local Perlin sampler when the cell finishes.

Stock decorative anchors use the southwest corner of each tile. Thus a
cell owns west and south anchors. Its neighbors own east and north.
When the southern climate can use an authored pool, reserve the 32
shared coarse sites for that pool year round. Keep the other 96 sites.
Reject every tile touching a protected coarse vertex, any anchor in water or
below the beach line and slopes above 50°. Dirt, grass and stone use
0.20, 0.90 and 0.05 trials scaled by clamped WOODS height and the
desert multiplier. Mixed tiles have no plants. Keep compact groups of
east, bed height, south and visual slope sink by record. The implicit
identity is pixel and integer tile address. Only AV applies the sink.
No global random stream, time, presentation preset or saved detail cache
enters generation. Seasons keep these groups and exchange their artwork.
The stable 32-interval surface queries and collision plane remain unchanged.

An additional 1,024 bytes index the records on coarse support vertices.
The vertex projection exposes the classic record and world address for
these sites. Authored v1 placements retain plant and variant fields.

For the [authored v1 plant pool](../../content/geography/TERRAIN.md),
each pixel owns indices 0 through 31 in both axes. The west and north
edges are included. The east and south neighbors own their starting
edges and the southeast cell owns the shared corner. A candidate must
pass the union of exclusions, climate, surface, elevation, maximum
cardinal slope, habitat and season. Land and shore require dry ground.
Shore needs a wet neighbor. Aquatic placements use the actual water
reference and level. On land use the sampled bed. The
[stock rules](../../content/geography/terrain.json) give woodlands denser
coverage and desert or high ground only the sparse scrub pool.

A stateless coordinate mixer provides variation, each eligible rule's
density trial, weighted choice in stable ID order and its variant.
Plant IDs combine the originating reference and the integer lattice
address. No session stream, quality setting, activation order or ticket
enters these choices. Stock seasons preserve the placement set. A mounted
window uses [seasonal art](../av/WORLD_PRESENTATION.md#seasonal-exterior-art)
for each resolved climate and optional region. DAY changes use committed
TIME and the settled endpoint of scheduled activity. The generated bed
and the fallback street patches borrow the same seasonal archive. A
stock ground mesh binds its own tile map. Streets keep authored weights.
A sampler alone subscribes only for applicable rules. A day change queries the calendar,
replacing the decorative set only for a changed season. There are no
plant interaction, collision or reward
owners in v1. Required gameplay declarations fail validation.

The revision covers sampler version, frame and geographic input digest,
pixel, extent, spacing, source and profile versions, seed, relevant edits
and season when applicable. Look up the named definitions for per-field
winners. DATA owns the published input index until disposal. Source taps,
eligibility pools and blend accumulators last only through the build.
WORLD retains the original fit separately from the current samples.
A slot holds one pending or completed result. A compatible refresh may
also retain one previous installed version for that slot until exchange.
A fault rebuild stages at most two banks together. At most capacity
active bodies and capacity private candidates per window can coexist,
including preemption. No retirement queue. Cached departures keep only
data. Optional seasonal replacements verify identical support inputs
and swap their placement data on the existing binding. Eviction,
cancellation or teardown frees nodes and references, unlinks neighbors
and releases observer obligations. Shared AV resources last for one
window. The current [SAVE contract](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md)
stores the paired contact's gameplay compatibility key and any actual
pile facts. Rebuild all scene and sampling state before reveal.

## Source choices and remaining gates

Under PROJECT-DATA-D01 the source is the externally supplied classic
edition in the [geography inventory](../data/GEOGRAPHY_INPUTS.md).
No classic bytes are shipped here. Static references in the pinned DFU
1.1.1 snapshot include [WoodsFile](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/API/WoodsFile.cs)
and the [Terrain sources](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/).
DFU is MIT licensed, see the [notice](../rule/DFU_LICENSE.txt).
`DefaultTerrainSampler.ScheduleGenerateSamplesJob` uses two cubic
neighborhoods, scales 8 and 4, product noise and a clamped ocean.
`TerrainHelper` flattens a location rectangle. `TerrainTexturing` uses
ocean and beach thresholds and a limited transition lookup.
`TerrainNature.LayoutNature` applies tile, climate, elevation and location
filters. `StreamingWorld.UpdateTerrainNature` selects seasonal appearance.
`StreamingWorld.UpdateWorld` and `PlaceTerrain` request a clipped square.
`CollectTerrains` and `FindNextAvailableTerrain` recycle terrain slots.
`UpdateTerrainDataCoroutine` waits for the work started by
`DaggerfallTerrain.BeginMapPixelDataUpdate` before `PromoteTerrainData`.
`CompleteUpdateTerrainDataJobs` completes generation and `UpdateNeighbours`
sets Unity terrain references. Here DATA stays locked and WORLD stages
and probes the new Jolt geometry before it can authorize a crossing.
Project-authored differences include centre interpolation without
overshoot, retained beds, direct grass and rock banks, multiple footprints,
independent plant trials and batched decorative flats. See
[materials](../av/WORLD_PRESENTATION.md) and the
[publication evidence](../../../design_docs/development/evidence/IMP-057-3-PUBLICATION-2026-12-22.md).
This calibration makes no exact DFU or original-executable parity claim.
Discovery, wider persistence, authoring qualification and interactive
vegetation remain outside this increment.

## Dry settlement support

A [settlement](../../content/scenarios/DUNGEON_CROSSINGS.md#geographic-settlements)
contributes one fitted rectangular pad to its true map cell. The original
PH clearing retains its cutout. Street terrain keeps one continuous Jolt
bed across all adjoining pieces. Split its visual fallback by occurrence
and hide a patch only when LOC owns the visible ground. Demand the
declared overhang too. Check dry, level samples before mounting, reject
height or water overrides that conflict with this support, and exclude
obstructing decoration. Seasonal decoration can reuse the physical
surface. Removing or exchanging it invalidates dependent street leases
before the next step. The WORLD hold protects required reconstruction.
A depleted optional job cannot certify a missing contact.

**M3 playtest S.** Inside this dry stencil the
[terrain profile](../../content/geography/TERRAIN.md#supported-changes)
can designate verified RMB channels. DATA checks the effective MAPS placement,
block payload and source tiles for the current publication. WORLD owns the
result throughout terrain residency. It builds sparse half-tile nodes (3.2 m)
from each occurrence, taking the minimum depth at shared edges and corners.
The same NW–SE triangles feed Jolt and ground queries. Wet nodes participate
in the saved contact key. The fallback liquid sits 5 mm below the receiving
plane to clear LOC's street art. Loading and retiring art only exchanges
visibility. The original coarse floor and blend still guard conflicting edits.
Dry approach and arrival requests still require actual dry support. The
starting RMB cutout has no street water. NPC path exclusions remain separate.

The [automatic site index](../data/LAYOUT_INPUTS.md#streamed-classic-locations)
uses the geographic pixel and its immediate neighbours for intersecting
support and blending. Include the host/version in the terrain inputs.
An 8×8 district may use every terrain triangle. Split custom tile origins
at their actual boundaries. Include each resulting face once in the
collision bed, including those whose fallback visual is hidden.

At long distances, translate terrain and occurrence anchors by exact
4096 metre multiples before applying the small local portion. This keeps
faraway vertices and door surfaces near their own origins. The actual
scene parent still owns the floating-origin shift. Registration checks
validate the anchor, body and collision space.
