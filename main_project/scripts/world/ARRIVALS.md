# Same-session dungeon crossings

**2026-12-21.** An exterior [ground pile](ground_piles.gd) carries its
original drop time and site-bound layout through departure and reset.
[ITEM](../item/outdoor_drops.gd) owns the last positive deposit and
per-entry protection. A resident pile has one target. Removing the last
eligible item revokes its lease, retires the target and releases the
placement once deliveries finish. Dormant expiry needs no resident root.
Revalidate support with MOVE on actual restoration or re-entry.

## Contract

A release on a static doorway reaches [MOVE](../move/world_interaction.gd).
It distinguishes the nearest qualified triangle from walls, other targets
and animated doors. A passage target carries site, doorway, effective
version, session, geometry ticket and serial, contact and reach. WORLD
derives enter or exit from current membership. A requester cannot supply
a pose, destination, replacement character or reset result.

[WORLD](arrival_crossing.gd) accepts `request(core.interactions, target)`.
It checks the hit, distance, visibility, owner and access, then asks CORE
for one exclusive live operation. `ok` with `kind = pending` means admitted.
Only `finished(result)` ends a successful or rolled-back crossing. Observe
`local_session.boundary_changed(previous, current)` for committed membership.
One emission includes both sides and the new MOVE pose is already readable.
Neither a native reconstruction nor a change in scene origin emits it.

[Route data](../../content/scenarios/DUNGEON_CROSSINGS.md) binds a named
door at a site to a layout pair, occurrences, planes, landing policy, Start,
return route, presentation and retention. Distinct sites can share a pixel.
This provider supports multiple individually guarded doors on the same pair
and one outstanding dungeon disposition. More simultaneous inactive sites
require a wider WORLD residency and disposition owner.

[Arrival routes](arrival_routes.gd) project east/south metres within the map
pixel and local height using `world-rmb-pixel-metres-v1`. The exterior tile
origin is measured from the southwest. The indoor geographic point stays
anchored to the site. See [origin policy and override](../../content/scenarios/DUNGEON_CROSSINGS.md#floating-origin)
and [political coverage](../data/GEOGRAPHY_INPUTS.md). Bounded authored
areas use the host floor. Paired PH travel also uses the installed
[terrain window](TERRAIN.md#physical-publication). Distant weather remains open.

## Current frame

[Spatial frame](spatial_frame.gd) belongs to the WORLD session. New placement
and native completion install it before reveal. Read `world.geography(scope)`
for a detached committed snapshot. It includes session, layout, generation,
area, site, return doorway if any, frame, pixel, offset, height, origin,
political region, site region and terrain availability. Unsupported coverage
or a stale assignment fails explicitly. Indoor movement preserves the site
point, including before any return reference exists. The doorway never
selects a site by proximity. Legacy standalone rooms without routes retain
their local-only contract.

The active layout's authored zero is at local `origin`. Add that vector to
authored points, subtract it from physical points and leave directions alone.
For a shift add the same delta to origin and live local points. General
`project` and `unproject` use signed integer pixels and double scalar metre
offsets. The bounded exterior wrappers also check the unshifted LOC extent.
Use these wrappers for door markers and isolated floors. For a paired
exterior, `travel` and `restore_position` also allow supported positions
beyond the clearing. Neither projection nor the host identity proves
political or physical coverage. The 8,192 m layout conversion limit and
the current-frame safety checks still apply.
Offsets are half-open [0, 819.2). Round a seam in the local frame and also
translate the float32 authored seam. Their inclusive range represents the
edge, preserving the side when a large coordinate cancels during a shift.
Inverse agreement requires the same pixel and at most
1 mm error. Neither operation accumulates successive movement deltas.

After actor and flight work, MOVE settles the physics step before movement
listeners, survey and render. A successful same-layout placement refreshes
the point immediately. Translation waits for an eligible physics boundary.
WORLD checks policy, assignment, content, accepted pose, readiness and
precision. A quiet CORE hold fences simulation, input and capture during
the synchronous transform. Flush LOC and actor collision before MOVE tests
the whole translated capsule. Refusal restores those transforms and enters
CORE recovery. Pending work can defer in an intact frame within the hard
envelope. Each eligible step recomputes the request. No queue survives it.

The first callback can read the complete new frame. `origin_shifted(change)`
includes session, layout, previous and current generation, delta and origin.
`pixel_changed(previous,current)` and `region_changed(previous,current)`
follow only on actual changes. Initialization, reconstruction and a pure
recenter publish no movement or membership events. Crossing retains its
old committed view through provisional placement and checks both preparation
and spatial generations. On success it installs the verified actual landing
before membership notification. An invalidated or cancelled lease cannot
revoke another assignment. Retirement drops the view, provider references
and coverage cache.

## Bounded exterior residency

The [terrain window](TERRAIN.md#scheduling-and-release)
uses map pixels. It takes its own claims from the same authored movement,
actor, flight and placement envelopes, including on hosts with an empty
8 m area grid. The fitted landing and required data are checked alongside
LOC coverage. A paired host must also have every required collision
binding and link. Optional jobs never block play. A local arrival releases
only its temporary demand. The arch deadline continues through coverage
and the final pre-join checks. Rebinding happens inside spatial publication
before movement listeners. A failed transfer restores and checks the old
space. Rollback or rejection publishes no origin or presence change.

[WORLD](exterior_residency.gd) has one table per current host and a
separate table during a provisional destination. New Game, door activation
and native Load Game all recheck the joint registered LOC assignment and
MOVE pose before control. An explicit dry frame can anchor a layout without
an arch. Only a paired dungeon has a visit disposition. A host is the
committed layout, even when several sites inside it have live targets.
See [authored areas](../../content/scenarios/DUNGEON_CROSSINGS.md#bounded-exterior-areas).

Before input delivery, TIME, NPC and flight advancement and MOVE, the stock
physics callback asks WORLD to cover the player's swept reach, active actor
routes and live delivery envelopes. A grid in authored metres narrows the
work to intersecting footprints. The extra 8 m band starts preparation
early. It grants no authority to enter an unfinished footprint. One advance
can start one full LOC assembly or a small batch of simple boxes. Demand
has priority over lookahead. The host floor and boundary remain live.

For mapped streets, local landing uses the required envelope only. Ordinary
play adds 128 m of sight demand. WORLD resolves the cheap header and bed
on main, charging that work to the 30 s deadline. For an automatic block,
reserve the assignment before full unit generation. Check the resolved
host, site, placement, bounds, tile origin, version and pixel against the
reservation. The fitted height belongs to WORLD. Reject a replaced bed,
frame, season, content or operation on resume. The prepared result cannot
move the player, open a gate or make an occurrence live.

One installing street can overlap one optional capture. Keep a further
admission for mandatory contact. Promote a matching lease in place.
A single sleeping low-priority thread on the LOC host handles detached
[DATA inputs](../data/LAYOUT_INPUTS.md#streamed-classic-locations).
At most three mailbox entries include waiting, running, cancelled and
completed work together. Take results by required status then assignment
serial, allowing the next source capture during installation. Cancel by
handle before releasing a unit. A retired handle has no delivery path even
when the same footprint returns. Only host teardown joins the worker.

One main-thread installation slice per process frame spans any catch-up
ticks. Yield between batches of records, scenery, ground, door preparation,
registration and activation. Check time between indivisible operations
(3.5 ms records, 3 ms flats or textures, up to a 10.5 ms target while
mandatory prepared contact blocks play). This limits work, with no hard
wall-time bound on an individual upload, registration or scene operation.
Keep both physics registration ticks and verify the attached bodies in
their actual space before publication. Ground materials retain their
occurrence's immutable uploads. [P](../../../design_docs/development/evidence/M3-PLAYTEST-02-P-2026-12-31.md)
and [P2](../../../design_docs/development/evidence/M3-PLAYTEST-02-P2-2026-12-31.md)
cover live demand, retirement and paid retry.

On an occupied building return, [Q](../../../design_docs/development/evidence/M3-PLAYTEST-02-Q-2026-12-31.md)
uses existing private waits to decorate the installed landing. Preview
only same-site automatic scenery on visible fitted patches in the sight
envelope. One attempt per process frame, no optional job admission,
activation or added wait. The registered occurrence hides its patch and
replaces the preview in one call. Rejection, demand loss or removal also
releases it. Keep the complete normal preparation and registration path
even when a patch looks finished. No preview in SAVE or indoors.

This provider supports dry static additions. The underlying owner keeps
moving supports, actors and unsettled deliveries. Supplemental triggers,
population, treasure and action bindings without their providers fail closed.

On a missing required dependency, WORLD owns just the `world-stream`
simulation, input and save hold. The same check advances preparation while
waiting. It leaves unrelated gates intact. Held movement can continue
after release. Time, momentum, fall history and pending casts stay with
their original owners. The HUD displays `play.streaming` while held.
Lost mandatory collision, refusal or timeout at a live seam goes to CORE
recovery. A failed destination instead returns to the still-qualified
source. The 30 s safety deadline uses monotonic wall time.

An assignment identifies the session, enclosing operation if any, host
and layout serial, locked content ticket, effective area version, frame
and local serial. A scheduler can only admit or refuse work. LOC must
actually construct, attach and prove registration in the parent's physics
space. A rebase translates the host once and discards unfinished old-frame
preparations. A changed frame invalidates external handles even when the
body remains. A rejected build or activation immediately closes its LOC
occurrence, including staged or attached geometry and lamp connections.
Closing restores the street patch. Keep the failed assignment and reason
while demanded so required contact still fails closed. Shared preparation
ends with the last nonfailed user of that version. Re-entering after demand
drops gets a new lease. Dropping demand first removes the lookup, then releases the
occurrence and any private preparation. Static entrances hold no open
container or gameplay lease. Host pile custody and expiry do not depend
on their presence. No activation counter, stale result or job is durable.

Use `world.residency.handle(area_id)` and `door(token, entrance_id)` for
current targets. A definition can exist before either succeeds.
`path_ready(token, start, end, radius)` tests coverage of a local sweep.
MOVE still checks actual clearance. A building entrance is distinct from
an arch. A bounded inspection-only host has no transfer authority.
Qualified settlements use the [live operation](#street-and-occupied-building).
Mounting a neighboring block changes no discovery, political region,
visit, reset or location membership.

## Settlement presence and delivery

A town is a geographic site with an explicit [authored rectangle](../../content/scenarios/DUNGEON_CROSSINGS.md#town-footprints).
Use `world.presence(scope)` for the detached committed view, including
`towns` (all sites in key order), `town` (highest priority or the empty
string), `town_region`, `hidden`, `overlap`, `building`, `interior`,
`law`, `ambience`, `discovery` and `eligible`. These are internal owner
facts. Player-facing Status uses `status_context`, with a validated
exact site grant required for a hidden name. A public fallback uses the
political region. The durable host site, its region, the visit, the
physical assignment and the town are independent. Unsupported geography
fails the read. Ambiguous equal-priority matches fail single selection.

[SpatialFrame](spatial_frame.gd) prepares against the actual target
assignment. MOVE's final pose and origin determine the point. Door
commit installs the new layout and holds the original public context
until the cutover. Walking, coordinate arrival, general arrival and local
Recall synchronize the same point. A pure rebase republishes the frame
without changing the place. Initial placement, native hydration and
neighbour activation emit no entries. No position history is kept.

On a logical boundary, WORLD installs the view before sending
`context_changed(change)`. The detached envelope has session, transition,
cause, entrance (if verified), previous/current, changed fields, ordered
reactions and eligible offers. The same session/transition identifies
`scope_changed` exits before entries and `discovery_entry` offers.
Observers can reread immediately. A repeated endpoint has no second
delta. The session cursor dies with the frame. There is no queue of
receipts. The existing `boundary_changed` doorway contract, pixel, region
and origin signals retain their own conditions. For each new eligible
site the active frame first offers its specific transition synchronously
to [WORLD discovery](discovery.gd). WORLD rechecks the actual MOVE frame,
session, content, cause, membership and resolved policy. The one live
offer ends before its detached public signal. No observer can spend an
old signal. A grant changes no quests, legal state or access.

Use `world.discovery.site(scope, key)` and `building(scope, key_array)`
for detached current disclosures. Unknown returns `precision = none`.
Partial site reads expose the stable identity and region only. Require
`exact` before presenting or selecting a coordinate. Resolve exact names
and pixels from current DATA. A local mark by itself gives no parent
precision. Membership, the public name of a non-hidden settlement in
Status and the saved PH label are separate from destination knowledge.
The [author guide](../../content/geography/DISCOVERY.md) covers sources.

`world.containment(scope, area_token, entrance_id)` checks LOC's current
door and parent membership. Its child view preserves the towns and keys
the building by site, layout, placement and building, extending that
key with the interior ID. A dungeon instead uses its anchored layout
and has no outdoor town. The read cannot initiate entry. The crossing owner
commits eligible trips through a separate operation. MOVE Info
checks the live nearest ray twice, around the synchronous request, and
WORLD checks the active door, placement and interior before commitment.
Only the provider attesting a successful building arrival can supply the
other trigger. Both preserve assigned names and MOVE's separate lock state.

## Nearby subjects

[NearbyObjects](nearby_objects.gd) serves one synchronous MAGIC read.
It uses the live sorted NPC roster, MOVE poses and current magical
eligibility or ITEM summaries for local loot, piles and ready corpses.
Each requested profile gets detached kind, ID and current position.
The query checks current session, content, layout ticket, activation,
MOVE placement, origin generation and relevant owner revisions. A valid
empty list differs from an invalid request, expired binding or unavailable
required coverage. Optional sight requires a covered ray with observer
and subject bodies excluded. An obstruction excludes that subject.
No read starts a job, grants targeting or returns container contents.

Passive bindings include the requested filters, strict 3D metre range,
observation point and eligible interval. Only AV retains a sample.
Replace it on invalidation or expiry and retire it on session release.
The presentation shell translates cached positions once during rebasing.
The frame change then requires a fresh sample. MAGIC combines matching
categories and representations. HUD consumes direction and tint.
Banishment always requests a fresh observation before NPC protection
checks and initial assignment. Discard that query immediately. Only
the remaining targets, pending decision, cursor and running result for
the unfinished cast survive retry. Completion releases them.

SAVE checks effective dependency versions and active MAGIC models.
Rebuild the grid, current membership, targets and indicators under the
new session before reveal. No index, observation, generation counter,
activation lease, event or indicator belongs in a save.

## Local arrival requests

The composed route owner calls `world.crossing.teleport(core.provider,
request, access)` for the **current exterior host**. Include the current
`session`, `layout` and spatial `generation` plus one of the following.

* `"intent":"coordinate"` with `"point":{"position":[63,0.91,-68],"yaw":0}`
  names an authored capsule centre in metres and facing in degrees.
* `"intent":"general"` with `"site":"packs/hamlets#west"` selects that
  site's ordered DATA markers. No hint means the first marker. No approach
  hints are accepted by this profile. Only an unplaceable general landing
  advances to a backup. Invalid references fail publication. A lost
  provider or revoked permission ends the request.

The authority callback receives a copy of the ticket, site and marker
(empty strings for a coordinate). It must return true for the current
candidate and at commit. A false or expired callback denies the request.
MAGIC calls `recall` with its exact paid choice and live anchor instead.
There is no fare, journey time or new player travel control.

Immediate completion returns the result directly. A pending request
retains its source, covers presentation and retries on the physics clock.
For each admitted request `finished` emits once, including cancellation
and terminal recovery. A synchronous return and signal describe the same
outcome. The result includes the operation ticket, intent and, on success,
actual position, exact/corrected placement and correction index. Local
arrivals also report displacement, site, marker and zero-based backup
index. A door reports the matched doorway. A refused admission owns no
work. Cancellation drops only this assignment's retry and preparation.

### Quest-arranged general transfer

The composed session provider accepts a [QUEST transport](../quest/EXECUTION.md#cross-owner-actions)
cursor only during its current dispatch. The current WORLD host resolves
the published settlement approach list, filters it by pixel and footprint
and honors forward or reverse general order. No untrusted position or
trip is supplied. Check membership, source, access and disclosure during
preparation and again at physical validation. The active ticket scopes
the residency demand. The scripted cause shares the bounded provisional
origin shift, rollback, street fit, actor and MOVE checks with paid travel.
No fare, calendar settlement, refill, learned spell, anchor or service
entitlement accompanies it.

Publish the playable context and refresh the environment before reporting
success. Keep an unsafe failure covered. A public completion signal carries
no authority. The exact private WORLD result survives a lost reply until
acknowledged by the same cursor or retired. Ordinary map travel still
belongs to TIME and advances quest work only through settled time and
physical presence.

## Destination readiness

[Terrain](TERRAIN.md) belongs to the exterior assignment. WORLD checks the
original dry footprint and entrances, then attaches the required paired
terrain to the candidate root for MOVE. `spatial_frame.prepare` checks
the accepted landing against this assignment. Native reconstruction
also requires the saved position, active flights and pile support.
Keep the source readable until join. Refusal releases the candidate.
At activation, recheck the actual Jolt space before committing the new
geographic view. Keep the original fit separate from the current contact.

Configure `core.world.crossing.bind(shell, factory)` while idle. The factory
returns one provider per admitted operation. The default
[local implementation](local_arrival.gd) begins the actual LOC request and
advances its bounded steps. A future coverage provider can delay the start.

```gdscript
extends "res://scripts/world/local_arrival.gd"

var active := {}
var coverage  # Injected by the factory.

func begin(assembly: Node, lease: Dictionary, request: Dictionary, complete: Callable) -> void:
    active = lease.duplicate(true)
    var ready: Dictionary = await coverage.prepare(request.layout, lease)
    if active != lease: return
    if not ready.ok:
        complete.call(lease, ready)
        return
    super.begin(assembly, lease, request, complete)

func release(lease: Dictionary, committed: bool) -> void:
    if active != lease: return
    active = {}
    coverage.finish(lease, committed)
    super.release(lease, committed)
```

The coverage API above illustrates the new provider's responsibility.
[The six-frame provider](../../tests/ph_neighbor_crossing.gd) runs through
the actual interface. Do not activate a root in a readiness callback.
Return the exact lease plus LOC's ready result, including the original
request, collision proof and geometry frame. A failed result may include
a reason. Call `invalidate(lease, changed_frame)` before reassigning cells
or changing frame. WORLD rejects a stale lease, content, frame, operation,
session, assignment, source access revision, target, route or pose. Escape
calls `dismiss()` during black, preparation or a parked actor batch.
A 30 second real-time timer
bounds stalled readiness. The timer is disconnected and freed on completion,
cancellation or retirement. A synchronous blocked main thread cannot be
interrupted by that timer.

## Publication and release

**[Starting outside PH](../../../design_docs/development/evidence/IMP-036-1-STARTS-2026-12-27.md).**
CORE can prepare the unique published `packs/ph#entrance` pair for a
fresh character. This uses the exterior door marker, active geometry,
authored outward offset and heading. LOC, terrain residency and MOVE
qualify the actual standing capsule and WORLD commits that spatial point.
The exterior presence has traversal serial zero, origin
`ph-created-exterior-v1`, no departed visit, dormant NPCs, reset deadline
or dungeon map. It emits no exit. It can host piles and ordinary travel
and building transitions. Its ID scopes exterior custody until entry.

An actual targeted hit still drives the first dungeon crossing through
the linked ordinary Start. Source checks accept this empty disposition
only for that versioned presence. A failed assignment rolls back to the
source and preserves the existing exact-retry obligations. Successful
entry publishes a generated visit with serial one. From then on, normal
departure, dormant custody, retention and return rules apply, including
the requirement for departed data on every visited exterior save.

* CORE owns suspension, input, SAVE and music holds until terminal delivery.
  Other holds retain their own tokens. UI clears held edges and interpolation.
  Black is drawn before preparation. Loading and the reveal do not accrue
  calendar time. Recovery keeps the scope suspended until explicit discard.
* LOC owns the staged root, actual shapes and source bindings. MOVE validates
  the full capsule in staged collision and again during the synchronous join.
  WORLD retains the old context, LOC retains the old root and MOVE retains
  its old handoff until the destination visit can publish. A refusal restores
  all three before dropping the operation. A successful activation retires
  the former geometry, projectile and spatial presentation obligations.
* For a paired dungeon, [LOC](../loc/dungeon_assembly.gd) can keep one
  set of packed model inputs with the active layout and its exterior.
  A return must match the session, layout and content ticket. The stock
  [DATA reader](../data/layout_inputs.gd) rereads each archive record and
  checks its provenance, bytes and converter. A miss decodes normally.
  Traversal models, replacement resources and custom readers use full
  preparation. Each visit builds fresh meshes, materials, shapes and
  bindings. A failed candidate drops its own set. Unrelated layout
  replacement or retirement releases the old set. SAVE carries none of it.
* [Dungeon visit](dungeon_visit.gd) prepares the visit without character
  creation. Departure retains inactive item claims, source outcomes,
  mechanism facts and map memory for disposition. Return protects claims
  first, uses current level and selection policy, then commits or restores
  candidate owner tables and RNG. Failed selections stay reserved only
  while the same work is outstanding. The reservation prevents capture.
  A changed level or policy supersedes that work. Success and session
  retirement release it. Refer to the [native owner contract](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md).
* On a [covered return](../../../design_docs/development/evidence/PH-21-RETURN-BATCHES-2026-12-21.md),
  WORLD advances ordered population sources on the main thread. It yields
  to the next process frame after six sources or once a completed source
  reaches the 40 ms target. One actor and all its callbacks stay together.
  The last batch also yields before the synchronous join. A late
  continuation checks the original ticket and phase before doing any work.
* While parked, the exterior WORLD context, MOVE pose projection, ITEM
  tables and CORE requester bindings remain the public view. LOC holds
  provisional collision under black. NPC has private CHAR candidates and
  checked MOVE bodies. Interaction targets wait for publication. Escape
  or invalidation rolls these back together. On resume WORLD checks the
  exact operation, lease, gates, source, player, settings, providers,
  content, mechanisms and landing. The join rechecks each real capsule,
  registers actors and spell grants in order, assigns treasure and checks
  the final landing and bindings. Only a complete visit can deliver
  availability or start the ordinary fade.
* Within this staged reset, [ITEM](../item/visit_custody.gd) shares
  method declarations for the two stock requesters and successful template
  type checks for the same locked registry and content ticket. Construction
  also reuses detached profiles, base inputs, policy and materials as they
  are requested. It still validates each binding, invokes every formula
  and performs every assignment. Custom requesters supply their own methods
  and custom registries receive each query. Both commit and rollback
  discard the inputs. SAVE and the retry reservation contain none of them.
* A return can start [LOC's automap builder](../loc/automap.gd) from the
  checked layout while the visit qualifies appearances and constructs actors.
  The worker reads a geometry snapshot and grants no discovery. WORLD joins
  it at reset or signals it to stop between models and joins it before
  rollback. Session retirement also stops and joins any remaining worker.
  Only the matching live layout can adopt the result at
  first use. The synchronous path remains available. No worker or prepared
  index enters SAVE.
* [Appearance preparation](../session/m2_entry_provider.gd) is private to
  the visit. WORLD captures the CHAR level under the pending return ticket.
  [Dry marker preparation](../../../design_docs/development/DUNGEON_POPULATION_CONTRACT.md#new-dry-visits-2026-12-21)
  covers every reachable body and requests art for both settings at that
  level. WORLD hands the level to assignment and releases the pending copy
  on cancellation or delivery. A matching return may borrow already realized classic textures
  from the current session. [AV](../av/enemy_visual_resources.gd) resolves
  each image again and checks the content ticket, pinned reader and frame.
  For animated classic textures the [decoder](../data/classic_image.gd)
  checks each run against its row and frame boundaries, then copies the
  literal bytes straight into the frame. See the [return measurements](../../../design_docs/development/evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md#return-performance-follow-up).
  Other providers still supply their own pixels. New sessions and native loads
  do their own preparation. No additional textures are held for a future trip.
* On success the provider relinquishes its lease to active residency.
  On cancellation or rollback it discards only its own preparation. The one
  committed MOVE receipt supplies the active capsule policy. No callback
  list, operation log, earlier assignment or previous placement history is
  needed. The session's exterior-initialization bit selects the next reveal.
  The optional observer receives timestamps only when explicitly installed.

## Street and occupied building

Use the locked [settlement records](../../content/scenarios/DUNGEON_CROSSINGS.md#geographic-settlements).
A district index narrows selection by physical host and signed pixel.
WORLD tests actual footprints and loads nearby blocks from the current
terrain window. The home anchor, current pixel, political region and
contained site can differ. Placement, swept movement and sight recheck
required geometry. One optional worker may overlap one newly required
worker. Idle lookahead reuses only a single unchanged envelope, invalidated
by motion, reach or terrain revision. Current contacts still require live
registration. A general marker resolves against the installed bed, then
passes the same local authorization and capsule checks.

A current exterior hit selects the exact building. Check physical lock,
declared hours, holidays, permission and existing WORLD claims. Info and
successful entry use independent policies. A covered entry can display
the shop quality message before black. The committed WORLD kind is
`building` for LOC's scoped `interior`. A return uses the activated
exit's paired street surface and a fresh LOCAL frame. Neither direction
performs a dungeon reset. The PH visit stays dormant until real dungeon
entry. Both handoffs use the existing CORE gate, provisional collision,
MOVE pose and presentation agreement. Roll back to a verified source
before release. Irreversible loss remains covered for recovery. See the
[owner lifetimes](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).

A host can enable [automatic classic sites](../../content/scenarios/DUNGEON_CROSSINGS.md#automatic-classic-sites).
WORLD reads one pixel's districts on demand. Resolve a placement when
mounting the actual street or validating a specific room, policy or
discovery record. Explicit declarations take precedence. The long-range
horizontal translation is separate from the existing per-pose limits.
For [automatic dungeons](../../content/scenarios/DUNGEON_CROSSINGS.md#automatic-classic-dungeons),
a streamed gate supplies a physical target. WORLD requires the current
occurrence, exact plane, content and site before admitting a crossing.
Resolve the signed RDB grid under the exclusive arrival ticket. Preserve
the selected gate across an active visit and native hydration. Rebuild
the original terrain host and the target street in private on exit.
Resolve the gate there before publishing the exterior. Never use an
outstanding dungeon handoff as the terrain coordinate frame. The explicit
PH opening and its ordinary route keep their existing policies.

## Quest observers

At a committed change the spatial frame privately supplies the verified
previous and next local poses and traversed doorway to the session's
[QUEST subscriptions](../quest/site_bindings.gd). A child exit supplies the
occupied entrance. Only subscribed rooms on this floor require a private
pose comparison between geographic changes. This path cannot create town
entries, public travel notifications or discovery. Detached signals and
restore are inert. Position checks use layout metres before translation.

[Discovery](discovery.gd) validates the composed QUEST owner, live
session and character, exact in-flight command, current instance and
definition-bound place and precision. A permanent grant keeps the best
earned precision. A temporary source is scoped to instance and symbol.
Only the pending site cleanup can withdraw it. The public source-policy
API keeps its existing checks. The map and travel still require normal
disclosure and route eligibility. See [QUEST lifetimes](../quest/EXECUTION.md#logical-sites-and-placement).
