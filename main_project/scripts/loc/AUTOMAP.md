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
| Scan hits | Same-call candidates awaiting current scope/visit/geometry validation / LOC only | End of synchronous scan; no completed receipts or ray journal |
| UI camera, selection, focus and draft | Current opening and child return / UI only | Full close or scope retirement; Cancel discards the draft |
| Map meshes/materials and independent render world | Present authorized geometry / UI/AV only | View close/retirement; immutable subdivision arrays end with index |

Empty evicted maps without notes are removed. Note-only dormant scopes retain no
old visit identity. There is no accumulating visit log or processing history.
Stock departure releases the outgoing visit's highlights; an explicit carryover
policy can retain them. A learned route stores its definition compatibility and
directed endpoints, not a completed traversal status/visit envelope. Presentation
requires the current route binding as well as disclosed compatible endpoints.

## Geometry and scanning

**Prepared hit traversal, 2026-12-11:** Each immutable prototype/stock collision
index now prepares a grafted traversal of its existing collision BVH and subdivision
trees. It keeps the original 2mm/2.1mm broad-phase padding, exact 2mm closest-point
test, face-hint semantics and lexicographic segment winner. Placed instances share
this lookup; cached query bounds and segment centres end with the index. Stable
segment/compatibility identities and native knowledge are unchanged. Custom
collision indexes retain the original live tree getter/traversal on each query;
their getters/replacements are not presumed immutable at preparation. A survey
shares repeated source-pose reads only while building its current eight-candidate
pure packet; final scope/view/visit/mechanism fences remain. No rays, witnesses,
survey cadence or disclosure policy are removed. `lookup_build_usec` reports only
the current index's preparation. See
[measurements and exact-query checks](../../../design_docs/development/evidence/PH-PREPARATION-AUTOMAP-2026-12-11.md).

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

Stock scans batch walls, receiving floors, ordered selected hits, first witnesses
and passing second witnesses separately. They preserve the same ray directions,
protection tests, early rejection, earned IDs/order and bounded survey. Cadence,
disclosure policy and native knowledge format are unchanged. Custom/derived
providers keep original point-query dispatch/order unless they explicitly opt
into the complete pure batch contract. Latest-only scan diagnostics identify the
physics frame and prepared path. See the
[focused evidence](../../../design_docs/development/evidence/PH-GPU-QUERY-PERFORMANCE-2026-12-11.md).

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
and existing immutable collision BVHs. Godot/Jolt's absent face hint is resolved
through that BVH, without enabling a global physics setting.

Each prototype also shares a local AABB tree over the existing subdivisions of
each original face. A ray hit queries that tree before the unchanged exact 2mm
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

After a ray fan, at most256 nearby triangles from hit sources form one unfinished
sweep, at most8 candidates per frame. Each earns disclosure only after its own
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
