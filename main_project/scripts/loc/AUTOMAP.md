# Dungeon automap owner and view contract

Bounded IMP-026 / LOC-018 / dungeon LOC-019 and UI-019 contribution. This does
not supply exterior/travel maps, full PH-21 departure/reset, QUEST marks or an
authored teleport engine. Execution evidence and remaining gates belong in
`design_docs/development/evidence/IMP-026-DUNGEON-AUTOMAP-2026-12-10.md`.

## Ownership, disclosure and lifetime

`automap.gd` is LOC's session adapter. `automap_memory.gd` holds useful character
knowledge. WORLD's `automap_context` projects the actual committed stable site,
layout and visit. MOVE and its resolved gameplay view supply actual position,
self-exclusion and viewing direction; no map camera supplies scan input.

| Record | Purpose / required consumers | Release |
| --- | --- | --- |
| Immutable segment index | LOC disclosure lookup, authorized mesh projection and compatible note anchors | Layout incarnation/session retirement |
| Earned discovery | Character navigation knowledge / UI, native SAVE | Capacity eviction, approved carryover/reset policy, incompatible segment or character retirement |
| Visit highlights | Distinguish current from remembered exploration / UI, SAVE | Committed new visit under policy, eviction or incompatibility |
| Current remembered order | Deterministic LRU / admission, SAVE | Replace order on actual committed visit; evicted entries leave the ordering |
| Notes | Player text, typed identity and segment-local anchor / UI, SAVE | Explicit removal or character retirement; eviction/incompatibility preserve text |
| Learned directed routes | Successful authored-route knowledge / disclosed on-demand presentation, SAVE | Eviction or incompatible endpoints; real provider remains pending |
| Actual arrival cue | Current visit's committed physical entry support / UI, SAVE | New committed visit, capacity eviction or incompatible disclosure; never inferred from an exit marker |
| Scan hits | Same-call candidates awaiting current scope/visit/geometry validation / LOC only | End of each synchronous bearing or query |
| Unfinished fan | LOC uses the next bearing and current source keys to select a survey | Selection, failure, interruption, visit or layout change, retirement |
| Unfinished survey | LOC tests up to eight more candidates from the current player view | Completion, stale view, changed mechanism, interruption or scope loss |
| UI camera, selection, focus and draft | Current opening and child return / UI only | Full close or scope retirement; Cancel discards the draft |
| Map meshes/materials and independent render world | Present authorized geometry / UI/AV only | View close/retirement; immutable subdivision arrays end with index |

Empty evicted maps without notes are removed. Note-only dormant scopes retain no
old visit identity. There is no accumulating visit log or processing history.
Stock departure releases the outgoing visit's highlights; an explicit carryover
policy can retain them. A learned route stores its definition compatibility and
directed endpoints, not a completed traversal status/visit envelope. Presentation
requires the current route binding as well as disclosed compatible endpoints.

## Geometry and scanning

**Fresh entry, 2026-12-12.** After placement, stock LOC on machines with
four or more logical processors can build one index alongside actor setup.
The main thread captures immutable vertex, UV and stock collision-tree data.
The worker has no scene, physics, material, gameplay or SAVE access. It joins
before the readiness handoff, including failed setup. The first ordinary
map update requires the same scope, ticket, layout version, placements,
shapes and collision bindings before attaching current materials and providers.
Otherwise it uses the normal synchronous path, also used for native restore.
Discard the candidate on consumption, failure or retirement. Visiting,
reconciliation, entrance support, scan eligibility and discovery stay in LOC.

The build shares the JSON encoding of each prototype's sorted vertices and
each placement's pose across leaves. The two v1 SHA-256 inputs still contain
the same full canonical arrays. Temporary encodings expire with the build.
See the [PH entry measurements](../../../design_docs/development/evidence/PH-ENTRY-PERFORMANCE-2026-12-12.md).

**Local hit lookup, 2026-12-12.** Each immutable stock collision prototype
shares a grid in model space. Cells are two metres wide. A padded subdivision
spans at most three cells per axis. Offsets index each placement's own segment
IDs. Preparation intersects the original collision and subdivision path bounds
(2 mm and 2.1 mm padding) with the padded triangle bounds. A ray without a
face hint looks in one cell and checks those bounds before testing exact 2 mm
closest-point distance and resolving seams by smallest ID. A cell alone grants
no discovery. Custom collision indexes retain their current tree getter and
traversal. The grid, centres and bounds belong to the index and die with it.
`lookup_build_usec` measures preparation of these lookup structures. See
[point 9 evidence](../../../design_docs/development/evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md)
and the [previous traversal](../../../design_docs/development/evidence/PH-PREPARATION-AUTOMAP-2026-12-11.md).

The pure batch path also serves each eight-candidate survey: ordered centroid
hits, passing first witnesses and passing second witnesses. Exact segment/tie
lookup, protection tests, range and earned order remain. Final scope/view/visit/
mechanism fences reject stale disclosure, and a failed batch releases the
unfinished sweep without granting knowledge. Requests, hits and pose reads end
with this synchronous call; custom point providers retain their ordinary path.
See [2026-12-11 active-enemy evidence](../../../design_docs/development/evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

Stock pure LOC implementations support bounded `automap_query_batch` packets
(at most 128 rays). One synchronous packet shares layout admission and direct
space/query preparation; every ray and local transform is still current. Narrow
detached hits carry geometry identity/position/normal/face and, for map requests,
local position, without an unused ticket copy. A final layout check rejects
retirement before publication. Temporary native space, requests, hits and poses
end with the call and never enter SAVE.

The configured interval starts a stock scan. Check down and straight ahead
first, then one bearing per eligible update at −20°, +20°, −40° and +40°.
The sixth update selects survey candidates. The interval timer advances during
these steps and waits while the follow-up survey is unfinished. Each bearing
uses the current gameplay eye, basis, self-exclusion and collision. Its wall,
floor, selected rays and witnesses finish together. A quick turn or opening
the UI can change peripheral discovery compared with sampling all angles at
once. Eligibility loss, pause, capture, visit or layout replacement, failed
queries and retirement release pending work. There is no catch-up replay.

Only sources that passed both witnesses can suggest survey targets. A current
highlight on an already suggested source needs no further witnesses for that
hit. Remembered surfaces without the highlight still require both. A change of
mechanism revision, eye displacement over 0.5 m or forward dot below 0.99
discards old suggestions. No prior ray authorizes a later discovery. Direct
`scan` remains synchronous. Providers outside the pure batch contract retain
their point-query order. Latest-only scan diagnostics refer to the most recent
bearing for scheduled scans. See the
[original batch contract](../../../design_docs/development/evidence/PH-GPU-QUERY-PERFORMANCE-2026-12-11.md).

`automap-triangles-3m-v1` splits the longest edge until every edge is at most
three metres, in the effective model's local coordinate system. Each segment
combines its placed source-record key and canonical local vertices. Repeated
instances remain independent. Compatibility additionally binds the conversion
version and original placed pose. Reordering records does not change identity;
changed/new/unmatched triangles start hidden. Text anchors never snap to a nearby
surface. The three-metre policy is the supported algorithm version, not a promise
of arbitrary custom map algorithms.

Subdivision is bounded at32,768 leaves per resource and65,536 per layout, matching
the native collection envelope. Oversized layouts fail explicitly. A failed
incarnation is cached until its inputs change or retirement; frames do not retry
the same expensive failing build. Classic resources share prototype subdivision
and derive the grid from existing immutable collision BVHs. Global physics
settings are unchanged.

Each prototype also shares a local AABB tree over the existing subdivisions of
each original face. A ray with a face hint queries that tree before the exact 2mm
triangle-distance test and lexical segment-ID tie break. Conservative bounds
include subdivision seams. This lookup does not alter subdivision, identity,
compatibility, discovery cadence or protection rays. Trees belong to the current
immutable index and are released with it; they are rebuilt after native load and
never enter SAVE. See the [PH performance repair](../../../design_docs/development/evidence/PH-IMP-AUTOMAP-PERFORMANCE-2026-12-11.md).

All distances are Godot metres through `layout_geometry_frame.gd`: classic
units ×0.025, classic model fractions ÷256, native block side51.2m. Scan defaults
are editable DATA policy:18m direct sight,4m down,0.25s cadence,0.04m protection
offset. They are project baseline choices requiring PH fixture evidence, not
adopted source constants or original-executable parity.

Only actual exploration under CORE simulation eligibility can earn discovery.
The UI navigation handoff precedes scanning, so an opening press acquires its hold
before that frame can scan. The owner verifies the actual MOVE viewpoint and
self-exclusion list; callers cannot supply a map camera or exclude a closed door.
Downward, bounded view-fan and visible-floor rays hit actual current gameplay
collision. Two offset witnesses protect against thin gaps. A hit never reveals
an entire coarse combined mesh. The index is prepared once per applicable
incarnation, and moving geometry uses narrow current-node pose reads. Preparation,
opening, camera navigation, fitting, picking and annotation create no visits,
discovery or RNG draws. Foreign colliders fail closed.

After a ray fan, up to 256 nearby triangles from hit sources form one unfinished
sweep. The index sorts by squared distance and resolves approximate ties against
each group's nearest distance by segment ID before the cutoff. LOC tests at
most eight candidates per physics update. Each earns disclosure only after its own
true-geometry ray and protection witnesses. View/pose, visit, pause or mechanism
revision changes discard the unfinished sweep. The projection copies only earned
triangle arrays. UI batches them by placed part and current/prior style; undisclosed
triangles never enter a submitted mesh. Current moving poses use narrow reads.

The UI receives disclosed entries only. Rendering, slicing, picking, focus
cycling, note pins and selection use that same projection. It creates a separate
SubViewport world with meshes and a camera; it creates no gameplay collision,
actors, actions, audio or alternate player pose.

## Publication and customization

`loc.automap:profiles#default` / `automap-profile-v1` supplies scan settings,
retention/carryover, note limits, camera rates/ranges, control rectangles, labels,
help, mode captions, key bindings, colors and required logical art targets. Full profile patches
follow normal installed/captured-loose precedence, atomic publication and content
locking. Nonfinite/out-of-range values and reserved/duplicate keys reject.
Background policy selects classic stone or a solid published color. Selected
control art follows its selected hit rectangle. The algorithm/compatibility
version and resource envelopes are engine contracts; trusted whole views can
replace presentation, not LOC disclosure authority.

`automap_views.gd` exposes trusted package-attested whole-view replacement through
`automap-view-v1`. Required targets are the profile's stable control IDs. The
replacement receives the same owner API; no reveal-all/debug-teleport consumer is
part of this contract. Failed views use an explicit built-in/Cancel recovery.

Stock art uses `automap.frame` / AMAP00I0.IMG and `automap.grid` / AMAP01I0.IMG
through existing bounded IMG and media adapters. Required assets do not silently
substitute another image. Stock fresh open/recenter centers on actual player pose;
full close resets camera state. Child return preserves valid camera/selection and
focus. Multiline notes require explicit Save; Enter is text, Cancel discards the
draft, owner rejection keeps it. Text composition remains with TextEdit.
Keyboard Tab reaches controls; held Enter/Space operates focused movement controls,
with Shift for the secondary action. Controller X switches map/control focus,
D-pad pans or navigates, held Confirm operates primary controls, shoulders operate
secondary focused controls (or cycle disclosed surfaces on the map), and triggers
zoom. The ordinary remapped Automap/Back action takes priority over map shortcuts.
Edit requests carry the originating session/layout/visit and compatible local
selection. Remove/archive requests carry the current visit. A stale child cannot
edit a later visit even if the same source identity reappears.

## Native SAVE

`base/automap` / `automap-native-v1` is an owner-defined participant in the current
local native composition. It persists current character/site/layout/visit,
discovery compatibility, highlights, recency, typed notes and learned route facts.
No camera, selection, draft, scan cursor, material or scene handle is durable.
An explicit disabled record covers supported non-dungeon compositions.

Missing required map state has no silent-empty recovery. Schema and required
character/WORLD layout/visit joins validate before outgoing replacement. Existing
WORLD/LOC required-definition checks remain authoritative; compatible triangle
reconciliation cannot waive an incompatible required WORLD layout. Covered
hydration rebuilds the actual geometry index, retains matching discovery, hides
unmatched/new geometry and keeps unresolved note text. Load performs no visit,
scan, note edit, RNG draw or gameplay replay. Existing mechanism v2/MOVE v6 and
other participant inventories remain required. No old-save migration is added.
Hydration applies the current selected retention cap to saved recency without
adding a visit. A tighter current text-edit limit does not truncate existing text.
The supplied fresh non-dungeon profile has an explicit disabled component; it is
not an implicit reset path for a dungeon or existing character knowledge.

An unqualified authored teleporter provider remains unavailable. Controlled
committed-outcome suppliers can test the directed learning seam, failure/reverse
rules and endpoint disclosure; Recall and attempted/pre-placement action events
do not grant authored-route knowledge. That does not close the real-provider gate.
