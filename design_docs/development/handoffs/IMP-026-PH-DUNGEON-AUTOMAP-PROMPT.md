# IMP-026 — Dungeon Automap function and UI

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Implement the usable
Dungeon Automap through ordinary **Explore Privateer's Hold**, using **DFU's
actual code heavily as the primary reference for its operation and UI**. After
implementation, perform a focused **mod support review and fix the issues found**.
Deliver the feature and repairs, not only an investigation or recommendations.

This is the bounded **PH-17 / LOC-018 / dungeon portions of LOC-019 and UI-019**
contribution of IMP-026. It includes discovery, map controls/rendering, dungeon
notes, remembered-map retention and supported native SAVE integration. Issuing
this prompt authorizes that implementation and proportionate targeted checks.
Preparing it starts no implementation, runtime checks, other agent/chat,
acceptance, comprehensive checkpoint or export. Leave changes uncommitted.

## Authority and starting state

Prepared **2026-12-10** against clean HEAD
`c389a0718029dc08022b4f87ed0e850991db7d32`. Inspect current status/interfaces and
preserve later user work. Read root `AGENTS.md`, especially the current small-test,
evidence-reuse and task-owned-cleanup rules. Report reliable EST start/end times
and a scope-based estimate. Game/UI implementation remains GDScript; preserve the
approved C++ adapter/toolchain boundaries and read-only classic/reference inputs.

Use the repository skills:

- `.agents/skills/implement-increment/SKILL.md` for delivery and verification.
- `.agents/skills/trace-dfu-behavior/SKILL.md` for the required source trace.
- `.agents/skills/review-mod-support/SKILL.md` for the concluding review/repairs.
- `.agents/skills/fast-ui-polish/SKILL.md` for subsequent presentation iterations,
  after the functional path exists.

Start with [IMP-026](../tasks/IMP-026.md),
[LOC-018](../../design/systems/LOC/LOC-018.md),
[LOC-019](../../design/systems/LOC/LOC-019.md) and
[UI-019](../../design/systems/UI/UI-019.md). Apply their approvals in
[GAMEPLAY_DECISIONS](../../design/GAMEPLAY_DECISIONS.md): LOC-018-D01–05,
LOC-019-D01–03 and UI-019-D01–02. Read UI-001/002/003/004/005 for the actual
window, input, customization and child-dialog boundaries, CORE-016 where affected,
and LOC-005/009/013/020 for effective layouts, visits and restore. Follow applicable
approved GAD-01/02/03/04/07/11 in
[ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
Expand other specifications only when an actual dependency requires them.

Read the [state lifetime policy](../STATE_LIFETIME_POLICY.md) and current
[native owner](../SAVE_NATIVE_OWNER_CONTRACT.md),
[reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and
[completion](../SAVE_COMPLETION_CONTRACT.md) contracts.

## Delivered foundations and bounded prerequisites

The accepted IMP-012/013/023 foundations provide movement, assembled local
geometry and native entry/restore. The
[PH-01 delivery](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md) and
[source/route register](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md) supply
the real five-placement dungeon and stable source bindings. Later contributions
supersede their historical closed-door/unpopulated review limits:

- [D1 doors/bookshelf](../evidence/IMP-042-D1-2026-12-03.md),
  [throne/lift](../evidence/IMP-042-PH-THRONE-LIFT-2026-12-10.md) and
  [actual Open/Lock](../evidence/MAGIC-OBJECTS-2026-12-10.md) supply current moving
  geometry and occlusion cases. Preserve their gameplay and native support.
- [Minimal HUD](../evidence/PH-22-H1-MINIMAL-HUD-2026-12-05.md) and existing
  inventory/status/spellbook views provide actual input, layered UI, DATA/MOD
  view replacement and presentation examples. Reuse those contracts.

The automap owner/UI is new work. Existing `automap` input is stock **V**;
**M** is the separate travel-map action. A shortcut/stack identifier is not an
implemented automap. Inspect current bindings rather than hardcoding a key.

Full IMP-026 still has formal IMP-025/057 edges. This assignment brings forward
the dungeon-local LOC/UI/SAVE interfaces without requiring exterior terrain,
world/travel maps or a full world-state implementation. It does not complete
those prerequisites, full IMP-026, all PH-17 or any milestone. Full PH-21
exit/reentry/reset and real authored-teleporter integration are not delivered by
the existing lift. Keep those real-provider gates explicit rather than inventing
transitions to make map tests appear integrated.

## Mandatory DFU trace: behavior and UI

Use the pinned read-only `reference_material/daggerfall-unity-1.1.1-cve-2025/`.
Read the relevant implementations and helpers, then record a concise
source-to-project mapping with version/file/function identities, provenance/MIT
licensing and deliberate differences. Continue consulting this code while
implementing the behavior and presentation. Primary entry points:

| DFU path beneath `Assets/` | Trace |
| --- | --- |
| `Scripts/Game/Automap.cs` | `CheckForNewlyDiscoveredMeshes`, `CoroutineCheckForNewlyDiscoveredMeshes`, `ScanWithRaycastInDirectionAndUpdateMeshesAndMaterials`; occupied/downward and view scans, true-geometry protection/occlusion, closed-map discovery and lifecycle |
| Same file | `CreateDungeonGeometryForAutomap`, `UpdateAutomapStateOnWindowPush/Pop`, `UpdateSlicingPositionY`, `SwitchToAutomapRenderModeTransparent/Wireframe/Cutout`, `SetupBeacons`; map geometry, slicing, modes, player/facing/entry markers |
| Same file | Note add/edit/remove and picking helpers, `SaveStateAutomapDungeon`, `RestoreStateAutomapDungeon`, `SetNumberOfDungeonMemorized`, transition callbacks and `OnTeleportAction`; discovery/highlights, retention, annotations and restore |
| `Scripts/Game/AutomapModel.cs` | Geometry/material preparation and discovered/current-run styling; separate render representation from authoritative knowledge |
| `Scripts/Game/UserInterfaceWindows/DaggerfallAutomapWindow.cs` | `Setup`, `SetupHotkeySequences`, `OnPush/OnPop`, `UpdateAutomapView`, camera/pivot reset, resizing and pointer/button/compass handlers; actual control semantics and UI layout |
| `Shaders/DaggerfallAutomap.shader` | Slice/clipping, transparency/wireframe/cutout and prior/current visual treatment; implement appropriate Godot equivalents |
| `Resources/defaults.ini.txt` | `AutomapNumberOfDungeons` and automap view/slice settings; distinguish reference defaults from approved project policy |

Follow `Game/DaggerfallUI.cs`, serialization callers and referenced resource
helpers only as needed to complete these paths. The UI loads `AMAP00I0.IMG` and
`AMAP01I0.IMG`; inspect their actual selectors/layout through existing classic
asset adapters. Keep original data external/read-only. Do not introduce a new
decoder or media library merely for this screen.

Use DFU for a recognizable map experience: top/3D views, pan/zoom/rotation,
height/slicing, useful render modes, orientation cues, picking and note controls.
Choose editable, validated view/scan defaults using the trace and actual PH
fixtures. Record units and conversion through `layout_geometry_frame.gd`.
Source constants and source inspection alone do not establish target approval,
original-executable fidelity or runtime qualification.

Approved project rules take precedence over DFU implementation details. In
particular, use stable IDs instead of scene-child indices or location names,
non-color current/prior cues, deterministic visit order, notes surviving eviction,
and committed teleport outcomes rather than DFU's pre-placement event. Reference
reveal-all, console teleport and debug controls are not player automap features.

## Concrete implementation entry points

Paths below start at `main_project/scripts/`:

| Concern | Current boundary/examples |
| --- | --- |
| Effective geometry/identity | `data/layout_inputs.gd`, `data/layout_geometry_frame.gd`, `loc/dungeon_assembly.gd`, `loc/dungeon_geometry.gd`, `loc/location_assembly.gd`; actual bindings, readiness/tickets and `geometry_ray` |
| Current pose, look, visit | `move/placement_authority.gd`, `input/view_cursor.gd` (actual facing/camera, bound by the session shell), `world/local_session.gd` (`geometry(scope)`), `session/session_lifecycle.gd` |
| Controls and UI lifecycle | `input/action_bindings.gd`, `input/binding_configuration.gd`, `input/action_input.gd`, `session/window_stack.gd`, `session/session_shell.gd` |
| Views/definitions/art | `ui/character_sheet_view.gd`, `ui/character_sheet_views.gd`, `ui/spellbook_view.gd`, `ui/spellbook_views.gd`, `ui/rest_view.gd`, `ui/rest_views.gd`, `av/view_composition.gd`, `data/classic_access.gd`, `data/definition_registry.gd` |
| Native integration | `session/native_local_provider.gd`, `session/m2_entry_provider.gd`, current owner persistence adapters and SAVE contracts; existing physical state is `movement-native-v6` and mechanisms `mechanisms-native-v2` |
| Moving geometry | `loc/mechanisms.gd`, `move/source_mechanisms.gd` and [their contract](../../../main_project/scripts/loc/MECHANISMS.md) |

These are foundations to inspect, not permission to copy private mutable state
across owners. Add narrow validated owner requests/read-only projections. Keep
LOC authoritative for disclosure/annotations, MOVE for committed pose, WORLD for
the committed layout/visit, CORE for gates, DATA for definitions, and UI/AV for
presentation. No map camera or marker may move the player or activate gameplay.

## Required playable result

### 1. Earn discovery during ordinary exploration

Discover occupied segments and bounded nearby segments in direct sight while the
map is closed. Solid walls/floors, closed doors and relevant current moving
geometry occlude discovery. Define and document useful segment granularity from
the effective layout/variant. A hit on one coarse combined mesh must not disclose
unseen branches or another storey. Bind deterministic segment IDs to placed source
records or authored identities plus explicit compatibility context; repeated block
instances must remain independent.

Map opening, orbiting, slicing, zoom, inspection, note editing and geometry
preparation grant no discovery, visits or RNG draws. Hidden geometry must stay
hidden in every render mode and in picking, hover text, focus cycling, auto-fit
bounds and note/marker projections. Only owner-authorized marks may disclose their
approved information. Entrance cues must come from valid disclosed/authorized
context; do not infer an undiscovered exit from raw editor markers.

Index geometry once per applicable layout incarnation. Schedule bounded discovery
work from eligible exploration context, including when the map is closed, without
rebuilding/copying the whole dungeon every frame. Revalidate scoped scan results
before commitment and invalidate/update affected moving geometry correctly.

### 2. Deliver the DFU-referenced map UI

Open from the normal remappable Automap action in Explore PH. Provide usable
top/3D views, pan, zoom, rotate, recenter, height/slice controls and the traced
render modes through appropriate Godot rendering. Show current player position
and facing accurately across stacked rooms/stairs and the real throne lift.
Offer clear control help, hover/Inspect and Back with mouse, keyboard and
controller access. Moddable controls/styles must preserve disclosure.

Fresh open/recenter uses the approved player-centered default. A child note/editor
view preserves valid pan/zoom/rotation/height, selection and focus on return. Full
close releases transient view state and reopens at defaults. Handle resize,
sampling/aspect/letterbox transforms and picking together using existing UI/view
contracts. Keep prior/current exploration distinguishable without color alone.

Integrate with the existing window stack, input/text ownership and CORE gates.
Pause by default; support the approved live/no-UI-pause profile. A live map owns
its UI input while the world continues normally. Map orbit must not become player
look/movement, clicks must not fall through on close, and independent focus/load/
recovery/device holds must survive. Dispose old-scope views and callbacks on
replacement. Map-only geometry must not instantiate actors, actions, audio or
other gameplay objects or alter the gameplay camera/collision world.

### 3. Notes, remembered maps and visit policy

Implement add/edit/remove notes on disclosed dungeon geometry with stable typed
note IDs, validated text and segment-local anchors. Preserve text when an anchor
becomes incompatible; hide unresolved or undisclosed pins. Notes cannot reveal
geometry. UI drafts/selections have their own explicit close/cancel rules.

Remember **five dungeon maps by default**, with validated configurable cap and
unlimited retention. Use actual committed visit order, with deterministic ties;
revisits update recency, map open/close and load do not. Evict least-recently-visited
geometry/highlights while retaining notes and hiding their pins until compatible
rediscovery. Keep current-visit highlights separate from remembered discovery;
stock reentry starts fresh highlights, load inside preserves them, and approved
carryover policies remain moddable. Character and dungeon scopes never leak.

Consume genuine committed visit identities; deliver a narrow map visit interface
where needed. Test six-dungeon/return/reset policy with controlled committed-visit
suppliers where full exterior/reentry is unavailable, and label that evidence.
Do not implement full PH-21 or claim its real integration from those suppliers.

Trace teleporter learning and keep the annotation contract ready for successful
directed authored-route outcomes with disclosure checks. If no qualified real
teleporter provider exists, leave that integration explicitly pending; controlled
failure/reverse/hidden-endpoint checks may qualify its seam. Do not invent a
teleport engine, learn from an attempt, or enable unknown source actions. Likewise
do not fabricate QUEST marks, journal links or building/exterior map owners.

### 4. Current-state lifetime and native SAVE

Specify each record's owner, purpose, consumers and release condition. Definition/
segment indexes belong to their content/layout incarnation; discovery and notes
are useful character knowledge; current-visit highlights end under visit policy;
recency is one current ordering, not a visit journal. UI camera/focus/drafts and
render handles are runtime state. Keep at most necessary unfinished work/cursors;
release completed scan/edit delivery records. Follow the current lifetime policy.

Persist committed discovery, visit highlights, recency/order, notes and applicable
compatibility context through an owner-defined native participant. Validate
identity/mappings and required layout joins before outgoing-session replacement.
Compatible segments retain discovery; new/unmatched segments start hidden.
Preserve unresolved note text with hidden pins. Rebuild views behind CORE holds
from owner facts, without replaying discovery, visits, note edits, RNG or notices.
The map camera/selection is not durable state.

Version changed formats and document supported capture boundaries and missing-
component/recovery policy under SAVE. Do not silently reset existing knowledge,
bind a note to a nearby object, fabricate explored geometry or add an unrelated
old-save migration project. Preserve the current doors/lift, actor and other
native participants; a map-only UI must not disable otherwise supported saves.

## Efficient targeted verification

Use maintained, selectable small stages and shared setup/assertions. There is no
existing automap launcher to assume. Inspect current examples such as
`tools/review_ph_hud.ps1` and the PH lift fixtures, then add a focused automap
launcher/interactive preview without making it run an unrelated suite first.

1. Smoke-test publication, map setup/resources and intended fixture branches.
   Isolate identity, occlusion, disclosure, note CRUD, compatibility and retention
   checks at their owner boundaries. Fail setup promptly and distinguish fixture
   faults from game defects. Batch compatible repairs before longer courses.
2. Demonstrate ordinary PH exploration with the map closed, then real opening and
   navigation across representative stacked geometry, a closed/opened door and
   the bookshelf/lift boundary. Hidden space remains hidden; viewed space earns
   discovery independently of map camera movement. Use a focused rendered preview
   for UI/picking/child-return/pause/live/resize/input checks and reviewed captures.
3. Test prior/current non-color styling, six-dungeon LRU with tied timestamps,
   revisit order, unlimited/configured retention, retained hidden notes and
   compatible/unmatched geometry. Use small supplied layouts/visit providers for
   these policy cases rather than six full dungeon journeys.
4. Use actual stock native save/load and a separate-process reader for representative
   discovery/notes/highlight/recency state. Compare owner facts before an eligible
   post-load scan; load/open grants no new visit/discovery. Include an incompatible
   required binding rejection preserving outgoing play and old-scope callbacks.
5. Record complete current PH composition and focused preparation/scan/map-open
   costs where shared paths change. Use realistic geometry for that observation,
   not a broad stress matrix or an invented performance budget.

Provide independent headless/rendered coverage for the relevant delivered scope.
Reuse valid motion, native and presentation evidence with explicit identities and
dependency/invalidation reasoning. A new file hash or one validator/cache fix does
not require repeating every route, mode and save generation. Reuse compatible
saved inputs for reader stages. Preserve named real-provider gates, and rerun the
affected course when its behavior changes. Controlled evidence cannot substitute
for the ordinary playable map or actual native entry.

## Concluding mod support review and repairs

After the functional implementation, review definitions → schema/references →
installed/captured-loose precedence → atomic publication/content lock → discovery,
UI/picking, annotations and native consumers. **Fix findings within this scope**
and report them under their own heading with causes, repairs and focused evidence.

Exercise a real installed override and later loose winner for a meaningful scan/
retention or view behavior, plus visible UI/style/control customization. Verify
stable IDs under reorder/addition/repeated placement and preserve compatible
notes/discovery. Cover invalid/nonfinite/out-of-range settings, missing required
assets/references, unsafe bindings and stale projections without partial usable
publication or silent stock substitution. All supported modes/custom views obey
owner disclosure; hidden geometry must not leak through hover/picking/markers.

Keep important extension points replaceable: scan/carryover/retention policy,
segment/compatibility declarations where supported, view controls/ranges/styles,
labels/art and note constraints. Preserve normal DATA/MOD trust and publication
rules. Arbitrary new map algorithms/scripts are not automatically promised.
Use small negative/boundary tests for repairs and reuse unaffected course evidence.
Finish the review/repairs; a list of recommendations alone does not satisfy it.

## Limits and completion

No exterior/travel maps, travel confirmation, building naming/discovery, full
world/loose-item state, general teleport actions, full dungeon exit/reset,
quest/journal engine, minimap HUD or unrelated lighting/music task is assigned.
Support shared interfaces without implementing those parents. Stop only for a
concrete material conflict or essential missing dependency; resolve ordinary
implementation/data choices within the approved contracts and record them.

Update IMP-026 execution evidence, LOC/map/UI/SAVE contracts and the relevant PH
prerequisite links. Distinguish implemented, targeted-verified, unavailable and
user-accepted work. Give exact commands/input identities, DFU trace/differences,
mod-review findings/fixes, supported SAVE inventory and a short ordinary player
route with reviewed captures. The user judges actual usability/appearance.

Clean only exact inactive output roots created/assigned to this task under the
current [cleanup policy](../RUN_ARTIFACT_CLEANUP.md), preserving compact evidence
and unique inputs. Do not inventory historical runs or calculate global allocated
storage; an old size warning is separate backlog, not a completion job.
Comprehensive feature/project checkpoints, broad regression/stress/platform/corpus
sweeps and Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**. No parent, PH-row or milestone acceptance follows
automatically. Leave changes uncommitted for the user's GitHub Desktop workflow.
