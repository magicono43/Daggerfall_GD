# Location assembly — IMP-013 increments 1–3

**IMP-025 Increment 2.** [Exterior occurrences](exterior_occurrence.gd)
borrow one qualified dry host floor. Each town stages an independent
authored RMB layout in a private physics space. Its building records,
linked static planes, prepared collision extents and effective owner
bindings must qualify before attachment. The parent move carries every
active child exactly once. Features are solid static boxes. Retain body
witnesses only while the corresponding prepared or live root exists.
Check the physics space and actual shape count before accepting a landing.
See [residency](../world/ARRIVALS.md#bounded-exterior-residency).

**PH-21 bounded exterior.** A [dungeon crossing](LOCATION_DOORWAYS.md#ph-21-dungeon-crossings)
uses the normal isolated preparation and one reversible activation under
CORE's hold. `activate_provisional` detaches the source before connecting
the target. `finish_provisional` releases the target and reconnects the
source on rejection, or retires the source on success. No suspended scene
or pending LOC activation is saved. Exterior requests select the declared
RMB area, dry environment, bounded floor, perimeter collision and daylight.
Optional `nature_archive` maps ground slots to replaceable AV profiles.
`nature_border` uses selected profiles as offstage scenery only. Native
restore uses the settled area and pose. The [PH-21 geometry evidence](../../../design_docs/development/evidence/PH-21-DOORWAY-GEOMETRY-2026-12-20.md)
describes the scope of this provider and its continuity limits.

**M2 P2 integration, 2026-12-02:** P2 WORLD native dungeon reconstruction deliberately omits the optional `area` field, selecting the existing RDB path. Existing exterior requests retain their RMB `area` context. It rebuilds the saved layout/content/visit before MOVE's saved-pose placement; no opening marker/discovery/grant is replayed and unknown-action/exceptional-axis metadata remains non-executing. See the
[P2 owner contract](../../../design_docs/development/M2_WALKING_PERSISTENCE_CONTRACT.md) for compatibility and the linked focused evidence.
This extends the accepted component scope without accepting IMP-024/M2 or
authorizing comprehensive checks/exports. Historical limitations below retain
their original delivery scope.

P1 now consumes these interfaces from the normal title through the production
[M2 entry coordinator](../session/M2_ENTRY.md). A DATA-published authored layout
prepares the original opening block during cancellable CORE preflight and activates
only during gated initialization. WORLD supplies explicit bounded dungeon context
and access; MOVE commits the actual marker/capsule. Unknown actions and exceptional
axes retain their original pending metadata. Full dungeon actions/connections,
native dungeon restore and M2 acceptance remain open. Older review-only statements
below retain their delivery-time scopes.

IMP-024's bounded walking entry projects the existing validated
`location_assembly.actor_environment` and `placement_policy` declarations for
RDB layouts too, delegating from the shared owner to dungeon preparation. No
default dry-water context is inferred from collision. Marker placement remains
MOVE-owned and uses the original CORE operation; see [the review contract](../av/VIEW_COMPOSITION.md).

Increment 3 composes the real [MOVE placement authority](../move/PLACEMENT.md).
LOC exposes the scoped prepared/active `placement_space` query surface and
captures optional DATA `placement_policy` in each RMB handoff. Binding and
geometry readiness remain independent of physical commitment and destination
readiness. Earlier increment-3-pending statements below are historical.

Increment 2 adds [explicit entrance/exit bindings](LOCATION_DOORWAYS.md) inside
this same owner and transaction. That contract supersedes increment-1 pending
binding statements below for its qualified pairs and explicit entry-only aliases.
The TVRNBS04 tavern uses two actual interior exits and a courtyard entry alias
to the rear landing; no geometry or original marker role/position changes.
MOVE commitment retains
increment 3; neither delivery establishes parent IMP-013/M2 acceptance.

`location_assembly.gd` specializes the existing dungeon assembly owner. The normal
session shell composes one instance with the existing DATA/media/geography/variant
providers and CORE. Requests without `area` retain the accepted dungeon interface,
environment and marker handoffs. The stock unavailable gameplay provider remains
unavailable. Geometry assembly never completes a transition or releases CORE gates.

## Requests and identities

The original seven-field request and CORE ticket remain unchanged. An optional
`area={kind:"exterior"}` selects exterior RMB occurrences. An interior uses
`area={kind:"interior",placement,building,instance}`. The explicit instance is
independent of reusable block/building template, entrance and transient nodes.
Inspection/reconstruction is not an arrival request. Entrance/exit binding and
physical actor placement remain increments 2/3.

The inherited `begin/step/finish/cancel/activate` interface stages in an isolated
physics world, checks original CORE/content scope across physics registration,
and publishes coherently. Failure discards staging and preserves previous valid
geometry. CORE preflight results remain isolated until the original operation
reaches initialization. Activation records a separate session and activation
version; it does not rewrite the admission ticket. Retired/superseded tickets
cannot query current geometry. Repeated IDs with changed inputs reject.

Bindings retain layout/placement/record, building and interior-instance identity.
Definition/directory queries require no live geometry or session:

- `building_definition(layout,placement,building)` returns one detached record.
- `building_candidates(layout,"type"|"faction",value)` uses cached sorted indexes.
- `binding(ticket,placement,record)` returns only the requested detached binding,
  with layout/content/activation context.
- `marker_candidates(ticket,interior,role)` returns scoped role candidates. It
  grants no access, rental, guard spawning or placement result.

Directory caches are tied to the exact published content ticket and require an
active classic provider. Buildings use stable placement/building mappings,
including repeated occurrences. RMB metadata is retained directly. Unqualified
MAPS named-building/door-pool pairing is not guessed; `service_binding_ready=false`.
Names, ordinals and coordinates are not substitute building identities.

## Source composition and surfaces

All geometry uses DATA's `dungeon-geometry-metres-v1` conversion: 0.025 m per
classic unit, model points divided by 256, source angle revolution 2048, transformed
normals and clockwise Godot triangles. RMB grid side is **4096 units / 102.4 m**;
the accepted RDB side remains **2048 / 51.2 m**. They are separate source contexts.

For classic RMB building exteriors, the parent uses encoded X, zero source Y,
`4096 - encoded Z`, and encoded yaw. Models compose parent then record. Exterior
flats use parent translation without yaw, following DFU `RMBLayout.AddBlockFlats`.
Miscellaneous source props use their own `+4096` source-Z origin and DFU's
`-4` engine-up source-unit offset. Authored transforms do not inherit these source
special cases. Interior records remain local to their instance, independent of
exterior placement and building parent. Classic type-3 interior props use encoded positive
Y and bottom alignment, as documented in DFU `DaggerfallInterior.AddModels`.
Authored native poses remain literal in their declared units, including type-3
models in metre frames; the classic bottom/axis interpretation cannot rewrite them.

All selected model and action-door resources are real IMP-008 outputs. Required
model surfaces use their original archive/record textures through the existing
AV material factory; missing resources fail. Closed action-door geometry is
retained with explicitly pending gameplay state. No door is silently omitted.

Exterior assembly includes all 256 RMB ground tiles: 16 by 16, each 256 source
units / 6.4 m, at **-0.025 m**. Source row order is reflected as in DFU MeshReader.
The tile's rotation flag selects a 90-degree variant; its flip flag selects a
180-degree variant, including the combined case. DFU uploads image rows bottom-up;
DATA/Godot images are top-left-first, so the final sampled V coordinate is
inverted after the flag transform. `rmb-ground-top-left-uv-v1` is retained in
ground provenance and exterior geometry versions. Editor tile records >=56 use
the documented DFU grass record 2. Meshes group by texture, with preparation-local
prototype reuse and independent placed materials. One collision body per ground
occurrence is registered with Jolt. Raw tiles and detached triangle/UV probes
remain inspectable through the synthetic scoped `@ground` surface binding.

The replaceable DATA `location_assembly` declaration contains schema
`location-assembly-declarations-v1`, `ground_archive`, `required_bindings` and
`hit_rules`. It uses existing complete publication/override precedence. The
shipped source-guarded annotation qualifies `place-00001` / `TVRNBS04.RMB` and
explicitly selects desert ground archive 2. This is an inspection baseline,
not WORLD terrain, seasonal/climate substitution or full exterior traversal.
Unannotated classic RMB locations remain explicitly unsupported for assembly.

## Door and marker metadata

Classic static door planes are derived from actual decoded model topology and
DFU's texture classification (base archives 74/56/95; positive records of 331,
with the 156/331 archive exceptions). Region identity retains the owning scoped
record and original model plane. It is separate from an RMB action-door record.
All source model hashes, plane addresses and original records remain available.

`geometry_ray` resolves the actual Jolt shape owner and transformed hit point.
A preparation-built index limits candidate regions to those overlapping that
geometry. The point must lie on a real triangle. A facade hit alone grants no
door action. Several matching regions return `ambiguous` and no entrance unless
one exact validated `hit_rules={candidates,selected}` declaration resolves that
set. Missing/conflicting selectors fail preparation; enumeration order never
selects an entrance. All traversal/access dispatch remains unavailable here.

Source interior 199/4 exposes `rest`; 199/8 exposes `entry`. Original raw purpose
metadata remains intact. Rest is never silently promoted to entry. Authored RMB
flat `marker_roles` supports explicit distinct multiple roles through DATA
validation. Required owner state and entry/exit associations remain pending.

## Qualification and remaining gates

The independent Python observer reads source bytes without runtime importers or
conversion helpers. It pins source/build hashes, 161 model/action-door vectors,
building parents, marker roles/poses, UV correction vectors and ground tile
inventory. The production fixture qualifies the complete one-block exterior,
one representative building interior, repeated/reordered snapped/free/rotated
occurrences, coincident hit ambiguity/selectors, and a 64-occurrence exterior
scaling case. Numerical position tolerance remains **0.001 m**, with the accepted
**8192 m** local precision extent and configured Jolt capacity. These are geometry
limits, not actor clearance, correction budgets or WORLD coordinates.

Geometry/collision/context readiness are independent of bindings and gameplay.
`destination_ready`, `owner_state_ready`, `placement_committed` and
`save_compatible` remain false. Terrain, routes, gate schedules/occupancy, access,
MOVE shape/pose commitment, NPC/loot/action/QUEST owners, native SAVE, full story
entry and WORLD membership/streaming retain their named providers. Fresh-process
reconstruction verifies geometry compatibility only. See task execution evidence
for actual commands, counts, captures, failures and acceptance status.

## Streamed RMB blocks

[Geographic settlements](../../content/scenarios/DUNGEON_CROSSINGS.md#geographic-settlements)
use one private worker per demanded placement. The host owns the dry
terrain collider. LOC mounts the matching oriented tiles and models,
withdraws that patch's fallback visual, and restores it on retirement.
Stage geometry in a private space and yield between record groups.
Recheck the lease, current terrain surface and Jolt registration at
publication. The worker reads a detached layout and shares immutable
image data within the site version. Its material fingerprint includes
only its own reads. Required unbound actions, unsupported people, treasure
and owner bindings prevent publication. Unlinked static door polygons
remain identifiable, solid and explicitly unavailable. An occupied
room loads only its selected child, with its own guarded sprite and
body for each declared stationary occupant. No service inference.
