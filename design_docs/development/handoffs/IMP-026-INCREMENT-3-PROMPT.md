# IMP-026 Increment 3 · Notes and teleporter markers

Implement **only Increment 3** of [IMP-026](../tasks/IMP-026.md#approved-discovery-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver the changes in `main_project/`, focused checks, documentation
and the closing mod support review with repairs. Preserve user work.
Leave changes uncommitted.

## What the player should experience

Enter First Class Supply Store in Gothway Garden. Explore a little,
open the interior automap with **V** and leave a note beside the door.
Check the town map with **T**, return, edit the note and leave. Come back
or load a save. Find the same note on the same surface. Another shop
using the same layout has its own notes. The town's building label
remains separate.

In Castle Masterwing, successfully use a teleporter. Once both ends
are known, hover over either marker to see which end it is and its
connection. Double-click to follow the route with the map camera.
The player stays put. After the dungeon is forgotten, recover a note
by exploring its location again. Learn the route again by using it.

**Keep the post-PH integration policy.** Work through ordinary New Game →
created character → PH → exterior and Load Game with test hooks off.
Use the actual occupied buildings, generated dungeon, player senses,
action dispatch, movement, map controls, published content and native
saves. Complete the existing implementation in place. A separate viewer,
prepopulated map or controlled success response cannot establish delivery.

**Start tests near the change.** Use a current save or owner-prepared
start beside the shop, inside the room or near the actual portal. Keep
the action being proved under normal controls. Skip character creation,
the PH walkthrough, `journey`, `corridor` and long overland approaches.
No new game-menu shortcuts. Reuse valid evidence for getting there.

## Starting point and authority

Recheck HEAD, local changes, recent history and the affected callers
before editing. This prompt was prepared on 2026-12-24 at `7a6a51b2`
with the IMP-027 acceptance edits in the working tree.

- The listed prerequisites [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md),
  [IMP-025](../tasks/IMP-025.md) and [IMP-057](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md)
  are accepted. Build on [discovery](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md)
  at `2ac8d03`, [playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
  through `a061f857` and [maps and selection](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
  at `c24e4b0c`. Preserve [Fast Travel for M3](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
  at `49068eb5` and [IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
  including names, occupied rooms and property at `7a6a51b2`.
- Read [LOC-019](../../design/systems/LOC/LOC-019.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#loc-019-interview-decisions),
  [LOC-018](../../design/systems/LOC/LOC-018.md), [UI-019](../../design/systems/UI/UI-019.md),
  [LOC-016](../../design/systems/LOC/LOC-016.md) and
  [WORLD-003](../../design/systems/WORLD/WORLD-003.md). Apply
  [GAD-01, 04, 06, 07 and 11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  and the applicable ownership and publication decisions. Follow LOC-005/009,
  UI-001–005, WORLD-018 and DATA-003 at the affected boundaries.
- Read the [automap contract](../../../main_project/scripts/loc/AUTOMAP.md),
  [placed interiors](../../../main_project/scripts/loc/AUTOMAP.md#placed-interiors)
  and [generated dungeon SAVE rules](../SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits).
  The December 10 description of an unavailable live teleporter predates
  [generated actions](../evidence/M3-DUNGEON-MECHANICS-2026-12-23.md#action-and-presentation-rules).
  Preserve the working classic route and qualify any other supported source
  through its actual provider. Document remaining limits.

## Trace the stock interaction before editing

Apply **Default UI fidelity** in AGENTS.md. The pinned DFU root is
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/`. Paths below
are relative to its `Scripts/` directory. Keep reference, base and external
classic inputs read-only. Record source provenance and intentional differences.

1. Follow `Game/UserInterfaceWindows/DaggerfallAutomapWindow.cs` from opening
   through hover, double-click handlers and dismissal. In `Game/Automap.cs`
   check nearest-hit selection, `CreateUserMarker`, `EditUserNote`,
   `UserNote_OnGotUserInput`, removal, `OnTeleportAction`,
   `AddTeleporterMarkerOnMap`, `GetMouseHoverOverText`,
   `UpdateMouseHoverOverGameObjects` and `TryForTeleporterPortalsAtScreenPosition`.
   Trace the input box, fonts, actual resources and any cues.
2. Verify `youNote`, `automapTeleporterEntrance` and `automapTeleporterExit`
   in `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`.
   Match the stock orange diamond, distinct purple endpoints, hover text
   “teleporter (entrance)” and “teleporter (exit)” and transient connector.
   Compare DFU's diamond scale 0.6, oriented portal cylinders (2, 0.1, 1),
   display offsets and connector tint (0.43, 0.34, 0.85). Keep display
   adjustments out of saved anchors and physical destinations.
3. Preserve the [existing project differences](../evidence/PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md).
   DFU guards building creation and limits its input to 50 characters.
   LOC-019 covers both interior types here. Keep the published 500-character
   stock limit, multiline editor, explicit Save/Cancel, Ctrl-click inspection
   and no empty marker shortcut. In `Internal/DaggerfallAction.cs` the
   notification precedes placement. Only committed travel teaches a route
   here. Exclude debug teleportation and reveal-all behavior.

## Complete the existing gameplay paths

Paths in this section are relative to `main_project/scripts/`.

### 1. Notes in buildings and dungeons

- Follow `session/session_shell.gd` → `open_automap`, the chosen
  `ui/automap_views.gd` provider, `ui/automap_view.gd` and
  `ui/automap_overlay.gd`. Respect remapping, window ownership, pause,
  controller focus, camera controls and layered Back. Preserve the
  `ui/place_map_view.gd` parent-town round trip without resetting a valid
  interior view. Exterior labels, World Map destinations and QUEST marks
  stay with their own owners.
- Trace `world/local_session.gd` → `automap_context`,
  `loc/automap_index.gd`, `loc/automap.gd` and `loc/automap_memory.gd`.
  Keep discovery active during ordinary exploration with the map closed.
  The complete coarse dungeon footprint grants no segment knowledge.
  Project only compatible, disclosed geometry. Picking, hover, camera
  movement, annotation and replacement views cannot survey hidden rooms.
- Use the same eligible surface or marker for rendering, hover and input
  in top and 3D views. Test stacked floors, rotation, slice changes and
  overlapping markers. Check the actual nearest visible target after
  scaling. Presently `pick` checks faces, `_pin_at` uses a 4-pixel radius
  and `_portal_at` uses 5. Resolve ties deterministically. Make sure an
  obscured or clipped marker cannot steal an edit, deletion or pan.
- Left double-click a disclosed surface to add a note or a visible pin
  to edit it. Right double-click removes the chosen pin. Otherwise keep
  pivot placement. Preserve **N**, inspection and the notes archive,
  including middle-click on Exit. Check hover and the full saved text.
  Enter inserts a newline. Cancel discards the draft. Invalid input keeps
  text and focus for correction. Test Unicode, line breaks, blank text,
  over-limit input, paste, composition and a rejected or repeated callback.
  Verify the real Save, Cancel and Delete controls.
- LOC validates each write. Bind the character, site, effective layout,
  placed interior instance where applicable, current visit and local
  segment with compatibility and surface-local anchor. Keep the stable
  note ID on edit. Recheck the actual edit target on submit or deletion,
  including after a child window, motion, replacement or a same-site
  return. Reject stale or forged requests without changing any map.
  A compatible moving surface carries its pin. Preserve unresolved text
  in its proper scope and hide the pin until compatible rediscovery or
  validated remapping. Never snap it to a nearby triangle or another copy.

### 2. Learn and show the right directed link

- Trace action 14 in `loc/dungeon_actions.gd` through
  `world/arrival_crossing.gd` → `dungeon_teleport` and
  `move/placement_authority.gd` → `dungeon_arrival`. Follow the committed
  result into `dungeon_route`, `_endpoint`, `learned_route` and `_routes`.
  Preserve collision checks, visit, facing, support adjustment, motor hold
  and ordinary movement. An obstruction, cancellation, stale ticket, Recall,
  fast travel or an equivalent landing coordinate teaches nothing.
- Retain one current fact per character, dungeon, layout and authored
  direction. Validate the occurrence, compatible action, endpoints and
  support segments. Distinguish layout-space route anchors from local note
  anchors and the adjusted landing pose. Repeated use refreshes the same
  binding, including a changed valid support. Separate portals can share a
  destination. Reverse knowledge requires a separate successful traversal.
  Handle a missing or incompatible binding explicitly without inventing
  a link, rediscovering geometry or running the teleport again.
- Keep the existing rule that **both ends must be disclosed** before a
  pair reaches any view. Enforce it before exposing coordinates, labels,
  counts, tooltips, selection or camera targets. A changed action under
  the same ID must not display the old connection. Check visibility when
  a slice hides one end and while a target moves or becomes unavailable.
- The current overlay draws two colored ovals and the view implements
  double-click panning. Its hover path checks pins and
  `ui/automap_beacons.gd`, leaving out the portal label and connector.
  Implement both through the stock view. Highlight only the hovered pair.
  Clear or refresh hover and pan on pointer exit, changed eligibility,
  camera or slice changes, interruption, close and teardown. Verify access
  through existing keyboard/controller navigation where supported.
- Double-clicking either visible portal takes precedence over adding a
  note at that hit. Keep the one-second, pause-independent eased movement
  to its partner. Move only the map camera and pivot. Check the player
  pose, time, RNG, visit, highlights and discoveries remain unchanged.
  Following the view from exit to entrance never teaches reverse travel.

### 3. Retention and native continuation

Follow [state lifetime](../STATE_LIFETIME_POLICY.md), [map capture](../SAVE_NATIVE_OWNER_CONTRACT.md#dungeon-automap-native-extension--2026-12-10)
and [the occupied-room join](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).
Inspect `session/native_local_provider.gd`, `save/reconstruction.gd` and
the automap owner's capture, validate, hydrate and link phases.

| State | Owner, purpose and release |
| --- | --- |
| Notes | LOC retains committed player text, ID and anchor for display and editing until explicit deletion or character retirement. Keep text when geometry is forgotten or incompatible. Archive access must reveal no hidden coordinates. |
| Discovery and routes | LOC keeps compatible knowledge for the remembered scope. Stock remembers five dungeons in visit order. A real revisit updates recency and starts fresh highlighting. Buildings never consume these slots. Eviction removes geometry and links. Rediscovery alone cannot restore a forgotten link. |
| Live presentation | UI owns camera, drafts, hover, animation, focus and render resources. Release them on the owning layer's dismissal or replacement. LOC retires geometry indexes and pending work with their incarnation. SAVE excludes these and completed action histories. |

Preserve `base/automap`, `automap-native-v1`, scoped addresses and the
separate SAVE character and WORLD joins. Restore prior recency and current
visit highlights before the first exploration tick. Honor changed retention
settings without creating a visit or truncating saved text. Validate active
and dormant maps, note IDs, anchors and route bindings. A forged or missing
required reference must follow explicit recovery before replacing the live
session. Keep optional unresolved notes distinct from required layout
failure. Rebuilding or loading cannot replay a note, route, trigger or notice.

## Performance and focused verification

### Compare before changing the runtime

Follow [Performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Trace closed exploration, first open, per-frame polling, pointer motion,
note edits, route disclosure, dismissal and restore. In `loc/automap.gd`
a revision change can request full geometry. In `ui/automap_view.gd`
`poll` can then rebuild it. Measure a single edit and steady hover.
Compare keeping geometry while updating changed annotations with the
present full refresh. Preserve transform invalidation, disclosure, the
unchanged and pose-only paths, and valid behavior under replacement views.
Keep closed discovery running without a hidden viewport, hover work or
marker resources. Check dismissal and reopening.

For a shared-view comparison use [map run 26](../evidence/IMP-026-2-MAPS-2026-12-23.md#exact-run-roots-and-retention)
at `main_project/tests/.runs/ph-automap-rendered-be31ac954344485d972786ee13fb03d1/controls-result.json`.
Windows Godot 4.7.2 `ed1daf0bf`, full adapters, installed classic inputs,
normal imports, DATA opening, 32 zero seed bytes, 60 Hz, max 60 FPS,
rendered `controls`, default capture without `-CapturePerformance`.
151 assertions passed. `open_usec` was 202059 for the V input sequence,
including its waits. It predates population and measures neither pure
render cost nor portal hover. Check comparability or take a fresh baseline.
Compare matching completed JSON reports offline. Neither launcher takes
`-BaselineRun`. Measure new hover and edit work separately on current
inputs with one versus several visible markers. Track useful hits and
geometry rebuilds alongside cost, with no arbitrary timing or mod limits.
Use full current composition for shared reads. Isolate measurements.

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile every delta before updating the reviewed inventory and repeat
after corrections.

### Start small, then exercise the real actions

1. Smoke test scope, content, collision, visibility and save inputs first.
   Stop dependent checks on setup failure. Extend
   [owner cases](../../../main_project/tests/automap_owner_cases.gd)
   and [disclosure cases](../../../main_project/tests/automap_disclosure_cases.gd).
   These are standalone headless SceneTree scripts. Use controlled cases
   for same segment IDs across layouts, reused interiors, alias doors,
   invalid anchors, repeat and reverse links, a hidden endpoint and
   eviction. Check stock five-map ordering cheaply. Use a lower modded cap
   for a short live eviction and relearning check.
2. Add selectable [DEV-014](../../design/systems/DEV/DEV-014.md) checks
   to the [crossing harness](../../../main_project/tests/ph_crossing_cases.gd)
   and [launcher](../../../main_project/tools/verify_ph_crossing.ps1).
   Cover independent headless and rendered behavior, with ordinary inputs,
   disposable storage and separate writer/reader processes where affected.
   Reuse the [existing editor checks](../../../main_project/tests/ph_automap_cases.gd)
   for rejection, stale callbacks, text input, focus, resizing and release.
3. **Occupied room.** Use [the short shop route](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#try-the-shop)
   at `packs/classic#place-04328`, `placement-00003`, `building-0014`,
   `general-store`. Enter through `shop-east` during 06:00–22:59 outside
   Sun's Rest. [Settlement cases](../../../main_project/tests/settlement_cases.gd)
   already write “By the shop door” directly on a disclosed centroid.
   [Map cases](../../../main_project/tests/map_cases.gd) already cover
   V → T → Escape. Combine these through real screen picking and the
   editor. Verify an edit, cancellation, delete, re-entry and fresh load
   using the same ID until deletion. Compare a second placed room, such
   as Burgley's `packs/classic#place-04329`, `placement-00000`,
   `building-0010`. A building label cannot stand in for a note.
4. **Generated dungeon.** Follow [Castle Masterwing](../../../main_project/tests/classic_dungeon_cases.gd)
   at `packs/classic#place-04311`. In
   [dungeon action cases](../../../main_project/tests/dungeon_action_cases.gd),
   isolate `_portal` and the relevant part of `_map`. The stock gate
   `placement-00003/record-00057` links to `record-00056`. Check the
   actual resolved program. Prior layout anchors were (34.6, 14.4, −13.05)
   and (36.8, 45.575, −15.2). Use these as test references only.
   Aim and click the actual target. Block the exit, verify no new route,
   clear it and retry. Show normal discovery and a note on an earned
   surface. Inspect the endpoints, hover connection and both camera
   directions, including overlap with player and pivot markers.
5. The [existing test](../evidence/M3-DUNGEON-MECHANICS-2026-12-23.md#targeted-checks)
   observes disclosure on landing, then calls `_discover` for both ends
   and invokes `map_input` directly. Keep that isolated evidence. Prove
   natural disclosure through movement and sight before any forced reveal
   and use the stock input route for the new rendered check. Verify a
   single hidden end leaks nothing. After leaving and returning, check
   remembered knowledge across the new visit. Load separately, compare
   before scanning, then test forgetting, rediscovery and relearning.
   Check compatible and incompatible content, failed restore, repaired
   retry, stale UI and no replay. Use controlled rare cases alongside
   the real gate where a stock reverse or extra route is unavailable.
6. Compare focused Godot captures against matching DFU states where
   available and the measured source at comparable scale. Include a note
   on stacked geometry, editor, hover and cleared hover, a hidden endpoint
   and the paired view. Check glyphs, scale, hit alignment, focus, cue
   timing, animation while paused and return to play. Fix discrepancies
   in scope and recheck. Distinguish source comparisons from matched
   renders. Record assumptions and unverified details.

Current examples from the repository root are **selectors to reuse**.
Run only what the changes invalidate. The first two use a short opening
fixture. For the last two, set each variable to a compatible current
writer directory before running the command.

```powershell
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage smoke
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage controls
$tool = './main_project/tools/verify_ph_crossing.ps1'
# $entrance contains the Castle Masterwing rdb-read generation.
& $tool -Mode rendered -Focus rdb-actions -ReadRun $entrance
# $afterPortal is the rdb-actions output containing rdb-continue.
& $tool -Mode headless -Focus rdb-continue -ReadRun $afterPortal
```

The latter stages include other mechanisms. Prefer a new short portal
selector. `-ReadRun` expects `crossing.json` and `user/saves` beneath an
eligible `main_project/tests/.checks/` root. [Runs 46 → 50 → 51](../evidence/M3-DUNGEON-MECHANICS-2026-12-23.md#run-ledger)
passed 113, 95 and 42 checks on the older build. Run 50 at
`main_project/tests/.checks/ph-crossing-rendered-fdbaa9bcfa8f4a94b07798bd9cbcca3f/`
records one disclosed pair on landing. Inspect `learned.png` and
`paired.png`. These archived saves predate the required
[placed owner](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people).
Use a compatible generation or make a fresh near-gate writer. Never
relax validation, alter old roots or repeat the 3 km approach to set up
a marker test.

Keep a compact ledger of build, data, fixtures, modes, roots, expected and
actual results and what was controlled. Batch fixes. Reuse unaffected
evidence after checking dependencies. A hit-test change can invalidate
editing, hover and pan. A binding or native change can invalidate reader
results. Neither automatically requires redoing travel, combat or puzzles.
Record failures and unavailable checks separately from passes.

Update the task, affected contracts, M3 evidence and author guide. Reconcile
historical teleporter wording and map LOC-019's three criteria to the
evidence. Include short human routes. Leave acceptance to the user.
Keep IMP-026 Increment 4 world and loose-object persistence, IMP-038
quest/world restore, live QUEST marks, parent IMP-026 and M3 open.
PH-25, comprehensive verification, broad regression, integration,
performance, corpus, stress and platform sweeps and Windows debug/release
exports remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace [the published profile](../../../main_project/content/ui/automap.json)
through `data/automap_profile.gd` and the [view contract](../../../main_project/scripts/loc/AUTOMAP.md#publication-and-customization).
Preserve `loc.automap:profiles#default`, existing v1 profiles, the shared
`places` group, optional controls, remapping, trusted replacement and
stock recovery. Keep new words, colors and supported display settings
replaceable. Respect script permissions, content lock and restart rules.

- Extend `install_automap_mod` in the current fixture. Install a real
  package under isolated storage. Change a note limit, retention and
  portal presentation. Compete with a captured loose override in one
  field and prove unaffected settings survive. Respect the adapter's
  top-level patch semantics. Verify winners in ordinary rendered use,
  including translated text, a remapped control and a replacement view.
- Reload with a tighter limit and retention cap. Check existing text,
  new input rejection, correct eviction and hidden geometry. Exercise
  a compatible surface change and an incompatible segment or changed
  portal under a stable ID. Neither stale knowledge nor replacement
  views may bypass disclosure.
- Reject invalid ranges, bad references and conflicting controls before
  publication. Follow a broken contribution with a valid unrelated patch.
  Attribute the original field, keep the last good publication usable,
  demonstrate repair preserving the valid patch and reject stale callbacks.

Provide a working author example. **Repair in-scope findings** and repeat
affected consumer, rendered, cost and restore checks. Report fixes and
remaining limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) for exact
task-owned inactive outputs. Preserve compact evidence and unique inputs.
Leave old roots, live mods, saves and global storage inventories alone.
