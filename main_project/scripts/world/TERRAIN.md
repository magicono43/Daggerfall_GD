# Provisional exterior terrain • IMP-057 Increments 1–2

## Where the data goes

The [startup provider](../startup/provider_boundary.gd) registers the
[terrain adapter](../data/terrain_inputs.gd) beside the normal arrivals
and origin owners. [DATA publication](../data/DEFINITION_PUBLICATION.md)
validates the final typed references and overlaps. Only a committed ticket
can read the resulting indexes. The terrain adapter indexes definitions
and authored influences, without generating any part of the world at launch.
See the [authoring examples](../../content/geography/TERRAIN.md).

On the normal [arch exit](arrival_crossing.gd), LOC qualifies the physical
plane, outside offset and marker. MOVE validates the capsule. WORLD calls
[spatial_frame.prepare](spatial_frame.gd) with the accepted pose and the
destination's private [exterior residency](exterior_residency.gd). Native
completion and mapped entry use the same function through `initialize`.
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
   joining the destination. It supplies no live collision or movement rule.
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
The public spatial snapshot still reports `terrain.available == false`.
It contains no cell buffers. Nothing in this increment extends walkable
space, wet contact, discovery or navigation.

## Scheduling and release

An admitted mapped exterior has one [WORLD window](terrain_window.gd).
It reads the [locked policy and extent](../../content/geography/TERRAIN.md#provisional-terrain-window)
once. The current paired arch has only one exterior side. A private
standalone candidate has its own budget and builds only required data
before publication. With one such candidate, peak retained slots are
bounded by twice the configured capacity. There is no global pixel table.

1. [Exterior residency](exterior_residency.gd) holds the host claim until
   retirement. A pending arrival contributes its own envelope. Arch and
   native geometry preparation can advance under cover even while ordinary
   simulation is blocked. Only the host may drain synchronously, including
   a direct mapped entry. A pending dependency returns to the covered
   loop. Check the operation again after each wait. The existing 30 s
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
   There are no installed terrain neighbor links in this increment.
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
   accept. [The sampler](terrain_cell.gd) also drives immediate builds.
   One slot holds at most one result including its scratch. A preemption
   retains that same slot. No worker joins, separate output backlog or
   retiring buffers. A failed speculation stays quiet until promoted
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
LOC authored Y zero. A capsule's centre is a height relative to that floor.
The stock ocean plane is 27.2 m above the sampler datum.

`world-terrain-1` uses 32 intervals of 25.6 m per axis, 33 × 33 shared
vertices plus one neighboring sample on each side for cardinal slopes
and transitions. This gives four intervals across a 102.4 m RMB floor
and 1,024 potential placements per pixel. The provisional grid does not
resolve sub-grid geometry. Keep the real LOC floor and physical guards.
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

Bilinear interpolation uses the coarse centre of each pixel and the
centres of the three local subdivisions on each axis. The stock base
is 8 m per coarse unit plus 4 m per local unit. Vary it by at most
0.65 m using the signed world sample and profile seed. Smoothstep
attenuates the variation over 12.8 m around the shoreline. The interpolated
coarse value times the sum of both scales determines the wet side of the
unedited coast. Limit fine detail to that side, with a minimum 1 mm
separation for dry ground. Stock beach width is 12.8 vertical metres,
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

Each pixel owns indices 0 through 31 in both axes. The west and north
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
enters these choices. Stock seasons preserve the placement set. Only an
applicable seasonal rule connects the committed TIME observer. At a day
change it queries the calendar, replacing the decorative set only for
a changed season. There are no plant interaction, collision or reward
owners in v1. Required gameplay declarations fail validation.

The revision covers sampler version, frame and geographic input digest,
pixel, extent, spacing, source and profile versions, seed, relevant edits
and season when applicable. Look up the named definitions for per-field
winners. DATA owns the published input index until disposal. Source taps,
eligibility pools and blend accumulators last only through the build.
WORLD retains one fit per exterior assignment and a bounded set of
provisional samples. The lease fences request, session, content and
assignment. The current spatial generation fences reads across rebases.
Teardown releases the window and disconnects the season observer.
No generated values, build timestamps, usage logs or placement lists
enter SAVE. The existing route,
standalone coverage, geography, inverse pose and collision checks remain
required. Rebuild against the new compatible definitions. Recheck the
floor before reveal. Future installed gameplay-dependent surfaces require
their own compatibility decisions.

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
`UpdateNeighbours` manages live neighbor references. Here the scheduler
stops at provisional samples, with no terrain objects or neighbor links.
This project-authored implementation uses centre interpolation without
overshoot, a retained bed, explicit direct transitions, multiple footprints
and deterministic independent plant trials. This is a provisional
calibration, without a claim of exact DFU or original-executable parity.

[IMP-057](../../../design_docs/development/tasks/IMP-057.md) still needs
matching surface and collision publication, supported seams and corners,
compatible ground retention, mismatch rebuild and physical MOVE hold
and recovery evidence. Live traversal, art and density tuning,
submerged geometry, harvesting and durable terrain interactions remain open.
