# Dungeon automap owner and view contract

IMP-026 / LOC-018, LOC-019 and UI-019 cover placed interiors and dungeons.
See [notes and connections](../../../design_docs/development/evidence/IMP-026-3-NOTES-2026-12-24.md)
for the generated classic gate and [maps](../../content/geography/MAPS.md)
for outdoor and travel interfaces. Live QUEST marks remain open.
Execution evidence and remaining gates belong in
[original delivery](../../../design_docs/development/evidence/IMP-026-DUNGEON-AUTOMAP-2026-12-10.md),
[DFU fidelity follow-up](../../../design_docs/development/evidence/PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md),
[placed geometry discovery](../../../design_docs/development/evidence/PH-AUTOMAP-PIECES-2026-12-19.md)
and [playtest H](../../../design_docs/development/evidence/M3-PLAYTEST-01-H-2026-12-29.md).

## Ownership, disclosure and lifetime

`automap.gd` is LOC's session adapter. `automap_memory.gd` holds useful character
knowledge. WORLD's `automap_context` projects the actual committed stable site,
layout and visit. MOVE and its resolved gameplay view supply actual position,
self-exclusion and viewing direction; no map camera supplies scan input.

The scoped memory format (`scopes = 2`) keeps one character and indexes each
local map by the canonical JSON array of site, layout and placed interior ID
(empty for a dungeon). A segment ID is local to this key. The active key is
cached for scans and replaced on visit, departure, hydration or retirement.
Only dungeon keys enter the retention queue. Actual building entry
selects the placed interior. Alias doors into one room share that scope. A v1 site-only row already
names its layout and is interpreted as that single dungeon. No matching by
name, reused segment, table index or similar geometry is permitted.

| Record | Purpose / required consumers | Release |
| --- | --- | --- |
| Immutable segment index | LOC disclosure lookup, authorized mesh projection and compatible note anchors | Layout incarnation/session retirement |
| Classic surface membership and bounds | LOC expands a protected hit into compatible leaves of the same static piece | Shared by members in one placement, discarded with the index. No extra visit or SAVE record |
| Earned discovery | Character navigation knowledge / UI, native SAVE | Capacity eviction, approved carryover/reset policy, incompatible segment or character retirement |
| Visit highlights | Distinguish current from remembered exploration / UI, SAVE | Committed new visit under policy, eviction or incompatibility |
| Current remembered order | Deterministic LRU / admission, SAVE | Replace order on actual committed visit; evicted entries leave the ordering |
| Notes | Player text, typed identity and segment-local anchor / UI, SAVE | Explicit removal or character retirement; eviction/incompatibility preserve text |
| Learned directed routes | Successful authored-route knowledge / disclosed on-demand presentation, SAVE | Eviction removes the fact. Incompatible or missing supports suppress both markers. Generated classic action 14 supplies the binding. |
| Actual arrival cue | Current visit's committed physical entry support / UI, SAVE | New committed visit, capacity eviction or incompatible disclosure; never inferred from an exit marker |
| Scan hits | Same-call candidates awaiting current scope/visit/geometry validation / LOC only | End of each synchronous bearing or query |
| Unfinished fan | LOC uses the next bearing and current source keys to select a survey | Selection, failure, interruption, visit or layout change, retirement |
| Unfinished survey | LOC tests up to eight more candidates from the current player view | Completion, stale view, changed mechanism, interruption or scope loss |
| UI camera, selection, focus and draft | Current opening and child return / UI only | Full close or scope retirement; Cancel discards the draft |
| Last closed dungeon camera pair | Built-in UI refocus on compatible reopen, no SAVE | Replaced on ordinary close. Released on departure, load, incompatible view or layout, or retirement. |
| Map meshes/materials and independent render world | Present authorized geometry / UI/AV only | View close/retirement; immutable subdivision arrays end with index |
| Coarse cells and live pose projection | LOC derives the complete block footprint and permitted markers for stock and replacement views | Cells expire with their assembly and index. Replace the detached projection on changes and drop it with the view. |

Empty evicted maps without notes are removed. Note-only dormant scopes retain no
old visit identity. There is no accumulating visit log or processing history.
Stock departure releases the outgoing visit's highlights; an explicit carryover
policy can retain them. A learned route stores its definition compatibility and
directed endpoints, not a completed traversal status/visit envelope. Presentation
requires the current route binding as well as disclosed compatible endpoints.

[PH-21](../../../design_docs/development/evidence/PH-21-CROSSING.md)
deactivates the index, current arrival marker and scan work on committed
departure. The dormant map keeps knowledge, notes, recency and its latest
visit, with no active layout. Outside native saves validate that join against
the pending dungeon. Failed re-entry leaves memory unchanged. On successful
return LOC reconciles compatible geometry and anchors the new cue to MOVE's
actual committed arrival support. The exterior runs no indoor disclosure.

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

The pure batch path also serves each eight-candidate survey. It checks ordered
centroid hits, passing first witnesses and passing second witnesses. It skips
candidates already highlighted by an earlier piece in the sweep. Final scope/view/visit/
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

Subdivision is bounded at 32,768 leaves per resource and 65,536 per layout, matching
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

All distances are Godot metres through `layout_geometry_frame.gd`. Classic
units ×0.025, classic model fractions ÷256, native block side 51.2 m. The
shipped scan profile uses DFU's 30 m view ray, 3 m downward probe, 0.2 s
interval and 0.10 m protection offset. The scheduled fan and survey above
can extend the time between complete scans.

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

### Discovery granularity

The stock profile groups the existing leaves of a static solid classic RDB
record by original ARCH3D plane. A compact model within a three-metre box or
a CLM column within a three-metre horizontal footprint forms one piece.
An uninterrupted flight of stairs forms one piece across several planes.
`automap_steps.gd` recognizes at least three successive risers linked by
upward treads sharing both full-width endpoints. Thresholds, trim, adjoining
landings, walls, ceilings and other flights retain separate eligibility.
Doors, action targets, replacement meshes and unclassified or authored
records keep individual leaves. Instances of the same model never share
knowledge. The worker reuses plane classification per prototype and binds
membership and static bounds separately for each placed source.

After a protected hit, LOC earns the piece only if the farthest corner of
its world bounds fits the view range from the current gameplay eye.
Otherwise only the directly witnessed leaf qualifies. Each member gets its
own v1 compatibility and highlight. A hit on a previously known leaf can
complete a partially learned piece after an approach or a load. Loading,
reindexing and viewing never expand saved knowledge. The larger discovery
unit intentionally includes the far side of a column or the adjoining
treads of the same staircase. It never authorizes the entire multi-floor
source, a neighboring model, a route, an exit or another floor by proximity.

The two protection rays must strike the same placed record. For grazing
sight lines the stock profile also accepts contacts beyond the usual six
offsets when both normals agree (dot above 0.9999) and the hit lies within
1 cm of the same plane. All hits use current world collision.

After a ray fan, up to 256 nearby triangles from hit sources form one unfinished
sweep. The index sorts by squared distance and resolves approximate ties against
each group's nearest distance by segment ID before the cutoff. LOC tests at
most eight candidates per physics update. Each new piece needs an actual
collision hit and both protection witnesses. View/pose, visit, pause or mechanism
revision changes discard the unfinished sweep. The projection copies only earned
triangle arrays. UI batches them by placed part and current/prior style; undisclosed
triangles never enter a submitted mesh. Current moving poses use narrow reads.

The UI receives disclosed entries only. Rendering, slicing, picking, focus
cycling, note pins and selection use that same projection. It creates a separate
SubViewport world with meshes and a camera; it creates no gameplay collision,
actors, actions, audio or alternate player pose.

### Display updates and coarse cells

Full `projection(scope)` includes gameplay eye, pose, forward, committed visit,
compatible pins and entrance, authorized triangles, pose revision and micromap.
Each triangle's three-bit `edges` mask marks original edges opposite each
vertex. Splitting does not change v1 compatibility or introduce wire seams.
The UI material borrows resolved surface textures. Only the upper transparent
pass blends. The opaque pass clips or draws wire above the slice. Prior visits
retain grayscale and hatching. All modes use the same disclosed set.

The stock view checks `projection(scope,false,model,true)` every 0.15 seconds.
The final opt-in allows an `annotations_only` reply on a note write with
unchanged geometry and tracked transforms. Replace notes, selection context,
pose and micromap player together. Keep the entry batch, routes and cells.
Without opt-in the changed annotation cursor requests geometry. Neither
cursor is durable.
LOC validates session, visit, layout and current placement first. A stock
mechanism revision and unchanged knowledge permit an unchanged or pose-only
answer. Movement updates live transforms, compatible annotations and arrival.
Untracked providers keep point reads. A new knowledge revision returns full
geometry in one read. The previous model can only narrow work. It grants
no disclosure. The existing two-argument projection remains available.
Each changed camera, slice, mode, geometry or marker schedules one map
viewport draw. Idle viewing has no map render loop. The closed-map exploration
schedule above is independent of this presentation policy.

The dungeon micromap shows the complete coarse footprint from first open
(player direction, 2026-12-19). LOC adds one cell per dungeon block during
assembly, including blocks without drawable records. A cell contains only
its grid coordinate and a border flag. Classic B blocks are borders.
For rotated or off-grid placements the transformed center determines the
51.2 m cell. Interior takes priority over border in a shared cell. LOC
attaches these cells to the matching index and returns a detached copy
on full reads. Idle and pose-only reads skip the copy.

Only compatible discovered triangles feed 3D meshes, selection and notes.
Each marker is the floor of (X, −Z) divided by 25.6 m. A point-filtered
square at least 14×14 texels paints the footprint, then the permitted
entrance and player. The player takes priority on overlap. Raw start and
exit markers stay private. Footprint, raster, live pose cursors, edge flags
and anchors used only for drawing stay out of SAVE.

For dungeons the index attaches the half-block of the unique successful
`dungeon-start` landing from the selected assembly's validated marker set.
Its placed pose precedes WORLD translation. Never ask for a different route.
Only publish that cell where a current, compatible, disclosed physical
arrival already qualifies. Missing or multiple qualified starts use that
arrival, as do buildings. Subtract WORLD translation from live points
before flooring. Preserve the arrival for the 3D beacon and focus cycle.

## Publication and customization

The outdoor [place map host](../ui/place_map_view.gd) uses the same
profile's optional `places` group. See the [public contract](../../content/geography/MAPS.md)
for separate renderer registration, geometry, controls and search.
A building's Town Map control covers this window without discarding its
camera, notes or visit. A map camera never becomes a sensory pose.
Whole indoor replacements retain their existing contract and can open
the same parent through `shell.place_map.open(true)` from a committed room.

`loc.automap:profiles#default` / `automap-profile-v1` supplies scan settings,
retention/carryover, note limits, camera rates/ranges, control rectangles, labels,
help, mode captions, key bindings, colors and required logical art targets. Full profile patches
follow normal installed/captured-loose precedence, atomic publication and content
locking. Nonfinite/out-of-range values and reserved/duplicate keys reject.
Background policy selects classic stone or a solid published color. Selected
control art follows its selected hit rectangle. The algorithm/compatibility
version and resource envelopes are engine contracts; trusted whole views can
replace presentation, not LOC disclosure authority.

The shipped record keeps the same schema. A patch replaces each supplied
top-level field as a whole. Leave out fields you do not intend to replace.
A legacy full record retains its own plain keys, camera and colors. The
legacy seven-color group and original command set also work in patches.

| Optional v1 field | Consumer and compatibility |
| --- | --- |
| `entrance_source` | LOC uses `start` by default. Select `arrival` for the physical arrival pixel. |
| `dungeon_reopen` | Built-in dungeon view uses `refocus` by default. Select `reset` for fresh cameras every opening. |
| `note_editor` | Default `inline` confirms on Return. Select `buttons` for an immediate action row, explicit Save and Return for newline. |
| `hover_outline` | Boolean, default false. True restores the translucent pointer edge over the frame artwork. |
| `note_style` | Editable `input` RGB and `caret` RGBA. Defaults E3DF00 and 9A8600C8. Supply both together. The existing ink controls prompts, actions and focus. |
| `discovery` | LOC uses `classic-pieces` in the stock profile. Select `triangles` for individual three-metre leaves. Older complete profiles without this field retain individual leaves. A patch to `scan` does not replace this choice. |
| `optional_controls` | Array drawn from mode, note, inspect and help. Stock supplies an empty list. A complete older record without the field shows all four. Only displayed controls receive hits, focus and overlap checks. Grid wins the one-column DFU compass overlap. |
| `navigation` | Opening mode, perspective angles, top height, pivot/turn rates, zoom, wheel fraction and FOV step rate. Values use metres, degrees and seconds. |
| `micromap` | Enabled and QoL flags, logical rectangle, eight-digit RGBA border, inner, yellow, player and entrance colors. Disabled creates no map texture. Relocation does not intercept input. |
| `text`, `shortcut_labels`, `tooltip` | Published prompts, feedback, effective keyboard captions, tooltip delay in seconds, RGB text and RGBA panel color. Help interpolates the actual bindings. A rejection may include `{limit}`. Missing glyphs in UI use the text provider. Editable text stays literal. |
| `colors.camera_clear` | Optional six-digit RGB for the translucent camera blend. The classic or solid background remains a separate control. |

The expanded `keys` group accepts physical key codes combined with Godot
Ctrl, Shift and Alt masks. The old group retains Shift alternates. Automap,
Back and explicit focus/activation take priority. Displaced shortcuts receive
deterministic fallbacks for the opening. A modifier change stops an old chord.
Controller changes clear unfinished controller holds. Wheel impulses have no
release. A full close or retirement drops the per-opening mapping.

`automap_views.gd` exposes trusted package-attested whole-view replacement through
`automap-view-v1`. Required targets are the profile's stable control IDs. The
replacement receives the same owner API; no reveal-all/debug-teleport consumer is
part of this contract. The shell checks a fresh replacement before retiring the
previous inactive view. The window stack withdraws a refused provisional layer
and releases its own holds. The current recovery prompt alone can choose the
built-in view for this opening or cancel. The next open retries the published
provider. A bad external artwork reference identifies the declaring field's
provider. Explicit omission rebuilds the candidate and rechecks all references.
The validator requests at most four canonical media target values through the
registry's selected-values projection. Media validates package exports, type
and file decoding. The absence of an override requires a valid declared image
and a successful baseline read. Invalid authored media never falls back to a
different image.

Stock art uses `automap.frame` / AMAP00I0.IMG and `automap.grid` / AMAP01I0.IMG
through existing bounded IMG and media adapters. Required assets do not silently
substitute another image. Stock fresh open/recenter centers on actual player pose;
active reset preserves the other camera, render mode and 3D FOV.
Child return preserves valid camera/selection and
focus. In the stock note field, Enter or keypad Enter submits, Shift+Enter
adds a line and Escape discards the draft. Composition consumes confirmation
without submission. LOC rejection preserves the draft. TextEdit owns the text.
Stock Tab cycles disclosed beacons then eligible pins and pairs in key order.
N edits a selection, follows a portal or opens the archive without a selection. Shift-Tab reaches frame controls and
keypad Enter operates them, with Shift for the secondary action. Controller X switches map/control focus,
D-pad pans or navigates, held Confirm operates primary controls, shoulders operate
secondary focused controls (or cycle disclosed surfaces and markers on the map), and triggers
zoom. The ordinary remapped Automap/Back action takes priority over map shortcuts.
Controller stick clicks open help and cycle mode. Middle click on the compass,
grid or Exit opens help, changes mode or browses notes respectively. Ctrl-click
inspects. Left/right/middle double clicks edit, delete or position the axis,
and center. The map's main action and Back dismiss on a fresh release.
Escape in a draft cancels unless text composition is active.

On ordinary close the built-in dungeon view retains one pair of camera
values for its current instance, locked profile, session, address, layout
and visit. Reopen replaces top X/Z and aims the saved 3D direction at
the player using the old camera's distance to that player. Use layout
coordinates for both. Reset both pivots and eye-relative slice, keeping
active mode, FOV, bearing and grid presentation. No camera motion,
viewport, render resources, selection or draft survives close.
LOC signals `view_invalidated` on visit change, replacement index,
committed departure and retirement. Failed opens and stale polls cannot
update the remembered pair. Native load starts fresh. Whole replacement
views own their presentation and receive no scene state from a previous
provider.

The shared indoor editor starts at 308×44 square logical pixels on a
320×240 shield. It reflows on edits and rejection, with scrollable long
text. The inline field also accepts selected-controller Confirm. Tab or
D-pad up/down exposes explicit actions for the draft. Save, Cancel and
Delete buttons act on release. A queued paste notification for the rejected
text cannot erase the reason. Changing the draft clears that reason.
Inspection, archive and help retain their own reader.

The built-in view and its children share [navigation frame visibility](../ui/navigation_frame.gd)
for one opening. Mouse presses and nonzero motion suppress the focus
stroke. Hover, logical focus, selection, the editor caret and the optional
transparent-button hover edge remain independent. Keyboard and selected
controller navigation restore each control's resolved style. Child return
uses the current input mode. Editing text alone does not switch modes.
Full close or retirement drops the mode. No profile or SAVE field is needed.
Replacement views keep their existing accessible navigation obligations.
### Interior selection and writes

Keep the detached `projection.selection` from the originating read. Merge it
into a hit with `segment`, `compatibility` and local Vector3 `anchor` before
opening a child. Existing pins also carry `note` (stable ID) and the original
literal `text`. Submit with `edit_note(session,hit,text,id)` (empty ID for add)
or `remove_note(session,id,visit,hit)`. Never refresh the token under a draft.
LOC checks character, address, layout, visit, annotation cursor, compatible
disclosure, live transform, point on the original triangle (2 mm tolerance)
and the saved target. Rejects leave the draft intact. A moving part carries
its local point. Only `notes_archive(session,visit)` returns unresolved text,
without locations. Each successful write advances the transient cursor.

[Marker geometry](../ui/automap_markers.gd) uses the same transformed
triangles for drawing and pointer tests, including the diamond's 0.7 m
normal offset. Resolve the closest visible face, beacon or marker in the
current camera and slice. Coincident markers use stable key order.
A portal wins over adding a note at that hit. Hide both when either
support is above the slice. Hover or focused inspection connects only
that pair. Double left or Confirm translates the map center and pivot by
the authored endpoint delta over one second of UI time. Navigation,
changed eligibility, cover, child entry and dismissal interrupt the follow.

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
other participant inventories remain required. Current scoped saves also bind
the allocated SAVE character to WORLD and LOC, independently of the actor ID.
Hydration applies the current selected retention cap to saved recency without
adding a visit. A tighter current text-edit limit does not truncate existing text.
The supplied fresh non-dungeon profile has an explicit disabled component; it is
not an implicit reset path for a dungeon or existing character knowledge.

Generated classic action 14 supplies the live route after MOVE commits.
Retain one binding per authored direction. Retry with changed supports
replaces that direction. Recall, equivalent landings, attempts and camera
movement supply no authority. A failed support lookup diagnoses the missing
binding without reversing or replaying placement. Native validation checks
the occurrence, effective operation digest and both layout anchors even for
dormant routes. Projection requires both matching disclosed segments and a
current support intersection at each authored probe. Only then derive the
translated points and entrance basis. Display raises the entrance 1 m and
exit 0.2 m independently of motor support adjustment. Other teleport
providers remain unqualified.

## Placed interiors

The current building visit activates the site's effective layout and
independent interior id. Scan actual registered room geometry with the
map closed. Apply segment compatibility and the existing visit highlight
policy. Keep notes under the placed scope. Building visits never enter
the dungeon eviction queue. Returning to the street departs the room,
preserving PH's dormant visit. Reconstruction verifies both joins without
creating a visit or a discovery event. See the
[native boundary](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).
