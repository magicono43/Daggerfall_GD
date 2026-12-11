# IMP-026 bounded PH dungeon automap delivery

Work began **2026-12-10 22:24:37 EST (UTC−05:00)**, at HEAD
`c389a0718029dc08022b4f87ed0e850991db7d32`. Existing changes in IMP-026 and PH
planning documents and the untracked issued handoff are preserved. Initial
scope-based estimate:3–5hours. The bounded implementation and assigned mod-review
repairs are delivered; completion timing and retained evidence are recorded below.

Completed **2026-12-11 00:21:20 EST (UTC−05:00)**; elapsed **1h56m43s**.

Authority: [issued assignment](../handoffs/IMP-026-PH-DUNGEON-AUTOMAP-PROMPT.md),
LOC-018-D01–05, LOC-019-D01–03, UI-019-D01–02, applicable UI/CORE and native SAVE
contracts. [Owner/interface contract](../../../main_project/scripts/loc/AUTOMAP.md).
No parent, PH-row, milestone, visual/user acceptance or broader qualification is
implied. Changes remain uncommitted.

## DFU source trace and deliberate differences

Primary reference is the pinned read-only DFU1.1.1 snapshot at
`reference_material/daggerfall-unity-1.1.1-cve-2025/`, under its MIT license.
Copyright Daggerfall Workshop; Automap's original author includes Michael Rauter
(Nystul), AutomapModel includes XJDHDR. No reference source was modified. The
supplied2026-12-10_22-10 screenshots show operation/presentation reference only.

| DFU source beneath Assets | Observed behavior → project mapping |
| --- | --- |
| Scripts/Game/Automap.cs, CheckForNewlyDiscoveredMeshes, CoroutineCheckForNewlyDiscoveredMeshes, ScanWithRaycastInDirectionAndUpdateMeshesAndMaterials | Downward and view-direction discovery; floor probes toward the view hit; three rays check both map and true gameplay geometry. Project scans actual LOC gameplay collision with offset protection, while closed or live; no duplicate map collision or render-enabled authoritative fact. |
| Same, CreateDungeonGeometryForAutomap; AutomapModel.cs, Automap_OnInjectMeshAndMaterialProperties, UpdateMaterialsOfMeshRenderer | DFU disables RDB combination for separate models and prepares models-only geometry/materials. Project uses effective placed source resources and small versioned triangle segments, never a second gameplay instantiation. |
| Same, UpdateAutomapStateOnWindowPush/Pop, UpdateSlicingPositionY, SwitchToAutomapRenderModeTransparent/Wireframe/Cutout | Create camera/lights on push, update player/pivot/slice and release on pop. Project independent Godot render world, actual MOVE position, world-height clipping and three modes. Render navigation cannot discover. |
| Same, SetupBeacons | DFU player arrow99900, tall red player and blue pivot beacons, entrance marker revealed by direct sight. Project labels/shape cues accompany color and disclose no raw undiscovered exit marker. |
| Same, TryToAddOrEditUserNoteMarkerOnDungeonSegmentAtScreenPosition, TryToRemoveUserNoteMarkerOnDungeonSegmentAtScreenPosition, EditUserNote | Map hits add/edit/remove a marker, input field limited50source characters. Project validated typed IDs/local anchors, editable published limit, explicit multiline Save/Cancel and retained incompatible text. |
| Same, SaveStateAutomapDungeon, RestoreStateAutomapDungeon, SetNumberOfDungeonMemorized, transition callbacks | DFU stores child-index/model state by location-name key, current-run grayscale flags, notes/routes and timestamp-ranked retention. Project stable identities, separate facts, deterministic actual committed-visit order and note survival after eviction. Load does not count as a visit. |
| Same, OnTeleportAction; Internal/DaggerfallAction.cs, Teleport | DFU records source/destination from an event raised before player placement. Project requires a successful directed authored-route outcome; real provider pending. Attempts/Recall/coincident landing cannot teach it. |
| Scripts/Game/UserInterfaceWindows/DaggerfallAutomapWindow.cs, Setup, SetupHotkeySequences, UpdateButtonToolTipsText, OnPush/OnPop, UpdateAutomapView and pointer/button handlers | AMAP00I0.IMG320×200 frame; map rect1,1,318,169; grid78,171,27,19; bottom arrow/rotation/height/Exit controls. Left/right hold distinguishes viewpoint/pivot, dungeon/camera rotation and height/slice. Mouse wheel zooms; grid wheel changes perspective; left/right/middle drags pan/orbit/slice. Child notes preserve camera. |
| StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv, automapToolTip* rows874–883 | Actual extended control help lives here; window assigns localized strings and a1-second tooltip delay. Project exposes published hover help plus a keyboard/controller reachable Help child, with effective key listing. |
| Shaders/DaggerfallAutomap.shader | World-height slice discard, textured/cutout, wireframe/transparent, grayscale previous-run treatment. Project map-only shader borrows immutable actual surface textures; prior exploration additionally uses diagonal hatching. |
| Resources/defaults.ini.txt, AutomapNumberOfDungeons/RememberSliceLevel/AlwaysMaxOutSliceLevel | Source default retention5; slice preferences are reference. Project approved5default and validated unlimited/configurable retention; full close resets stock camera/slice, child return preserves them. |

Reference hotkeys/constants are not automatically approved target values. The
published project distances/cadence and segment sizing are documented in the
owner contract and require current PH evidence. No original-executable facing or
UI fidelity claim follows from static source inspection.

## Delivered behavior and boundaries

Ordinary Explore PH supplies LOC discovery from the actual gameplay viewpoint,
including while the map is closed. Versioned local triangle segments limit coarse
mesh disclosure; closed doors, solid floors and current moving collision protect
hidden space. WORLD supplies the actual committed visit. Only disclosed triangles
enter the independent map render world, picking, focus and note projections.
Map navigation never moves the player, discovers geometry or draws gameplay RNG.

The remappable Automap action (stock V; M remains travel map) opens a classic-art
map with top/3D, pan, pivot, orbit/viewpoint rotation, zoom, height/slice, recenter,
cutout/wireframe/transparent, player/facing/authorized arrival cues, Inspect and
reachable Help. Child notes preserve camera/focus; full close resets it. Explicit
Save/Cancel preserves multiline text ownership. Stock pauses; the supported
no-UI-pause profile keeps the real lift/world live while map input remains owned.
Controller checks use simulated device88, not a physical-controller qualification.

Current discovery/highlights, actual visit ordering, retained note text and stable
local anchors are owner facts. Default retention is five, with configurable cap,
unlimited and explicit carryover policy. Six-dungeon/revisit/reset and route
learning tests use controlled committed suppliers; no exterior engine or invented
visit provider was added to gameplay. Real PH-21 and authored-route integration
remain pending. The native adapter explicitly rejects nonempty route knowledge
until its qualified provider exists. No debug reveal/teleport, QUEST marks,
building/exterior/travel maps or general world cleanup is delivered.

## Commands and input identities

Engine: `C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe`,
Godot4.7.2 official `ed1daf0bf001b61586d9930840f2f1394092c079`; Windows D3D12
Forward+ / Intel UHD630 for rendered observations. External source:
`C:/Games/Daggerfall/arena2`, read-only guards from
`content/scenarios/ph_geometry_resources.json`. No engine/backend/toolchain or
native library changed. The launcher records HEAD, engine/DLL/project/content/
production and relevant fixture SHA256 identities in each source-identity JSON,
plus fixture, process exit, engine/stdout/stderr and assertion results. It uses
disposable APPDATA/LOCALAPPDATA/user storage; the actual player profile is untouched.

Run from the repository root using PowerShell7:

```powershell
& 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe' --headless --path main_project --script res://tests/automap_owner_cases.gd
& 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe' --headless --path main_project --script res://tests/automap_disclosure_cases.gd
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage mod
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage invalid
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage invalid-assets
```

Selectable stages also include smoke/controls/reopen/modes/child-reopen,
exploration/bookshelf, writer/reader/styles/incompatible and preview. For the
following saved-input stages use `-RunRoot` with the exact retained ordinary
course root below. `writer` automatically starts its independent reader;
`reader` does not create a new save. `bookshelf` continues the real route save,
avoiding another cave/stair/lift course. `styles` labels its detached prior/current
presentation fixture and never modifies LOC facts. Mode-prefixed reports preserve
independent modes when a root is reused.

All runtime paths in the ledger below are beneath `main_project/tests/.runs/`.
The ordinary course/native input root is
`ph-automap-rendered-a2af300131664282889252c55311d635` (abbreviated **route-root**
below, never a wildcard). Its actual manual generation is character1/slot1/
generation2, `gen-8e788547447936d7fec65d5d419004cf96459b559994625de2943fa80c286.zip`,
1,583,076bytes / SHA256
`9f94afa0cb0d3402742ca9d59ff459adbb30d2b85d2e7e0f7652093bf620d141`.
`automap-native.json` retains exact expected facts via the actual canonical native
JSON writer/reader:3,877disclosed segments and the committed lift note.

## Targeted verification and evidence reuse

| Scope | Exact evidence and result |
| --- | --- |
| Owner/schema/index/native policy | `automap_owner_cases.gd`:157passed; `ph-automap-audit/owner-final.log` and `unit-source-identity.json`. Includes six maps/tied-time-independent order, configured/unlimited retention, note survival, compatible/unmatched geometry, source/vertex reorder, repeated placement, bounded subdivision, reserved activation keys and actual native JSON transport. |
| Actual collision boundary | `automap_disclosure_cases.gd`:19passed; `ph-automap-audit/disclosure-final.log`. Closed/open controlled physical door, solid ceiling/other storey, moving transform, fabricated view/exclusion rejection, stale WORLD visit/child edit, pause/view/geometry invalidation and retirement. Controlled layout, not a real PH-21 visit. |
| Actual rendered modes | `ph-automap-rendered-b8135d52080948169aa34d59bc99aa24`:20passed after opaque/transparent pipeline repair; reviewed cutout/wireframe/transparent captures. Later batching preserves mode shader/disclosure rules; current mod consumer independently revisits them. |
| Ordinary rendered controls | `ph-automap-rendered-815bf97ab0be4103805a892febd57e6a`:48passed, including note CRUD/cancel/child return, pause/live holds, full reopen/resize/picking, normal Automap remap and simulated controller. Subsequent visit-tagged edits, batching and controller repairs checked by current mod consumer; earlier observations are not relabeled latest-build runs. |
| Real Explore cave/stairs/lift/SAVE | **route-root**, `exploration-result.json`:59of60passed; sole failure was fixture planning a direct bookshelf route from the disconnected upper lift ledge. Actual cave closed/open aim/door, ordinary closed-map stairs, stacked hall, live carried marker/source transform, map-opening purity, lift note and stock moving-lift native save/upper landing passed. The failed whole course is not counted as passing. Separate saved-input bookshelf stage covers the remaining leg. |
| Actual saved ordinary bookshelf continuation | **route-root**, `rendered-bookshelf-result.json`:34passed. Stock load of the real approached-door checkpoint, ordinary learned healing, scoped restored upper-door activation/capsule crossing, source control231, actual panel230 endpoint and walking through the original passage; no map-opening disclosure.4,816earned segments at the end. Reviewed closed/open passage map captures. |
| Independent headless cold reader | **route-root**, `headless-reader-result.json`:14passed after the registration repair, before any eligible post-load scan. Exact discovery/highlights/order/notes, no new visit/discovery on load/open, actual complete participant composition and correctly scoped actual mechanism targets. Current batching:55nodes /3,877disclosed segments. |
| Independent rendered cold reader | **route-root**, earlier reader15passed; exact facts, map open and covered load captures reviewed. See measurement provenance below; current styles reader retains a separate latest report. |
| Final independent rendered restore/style reader | **route-root**, `rendered-styles-result.json`:19passed, including exact knowledge before any eligible scan, correctly scoped actual mechanism targets, opening purity and a labeled detached prior/current styling preview. Reviewed current cold map and controlled hatching captures. |
| Actual required-binding preflight failure | **route-root**, `headless-incompatible-result.json`:32passed. A new disposable native generation is locally schema-valid but map/WORLD visit-incompatible. Stock Load rejects before replacement; outgoing scope, map facts, player pose, view callbacks and pause remain intact. The original source generation is not edited. |
| Actual invalid setting publication | `ph-automap-headless-782f69a920804f94bb60175a076f525f`:2passed. Installed and loose negative range reject atomically before menu; provider-attributed diagnostics. |
| Actual missing required image publication | `ph-automap-headless-bbfb36b819b840cbb1421387cfa4b4ed`:3passed. Selected missing required image target rejects before menu; no silent stock substitution. |
| Current installed/loose/trusted view consumer | `ph-automap-rendered-6f99e79450e641c89146dc31c3372d94`:69passed. Installed cap7/scan12, later loose scan10, field origins, blue solid background, moved grid artwork/hit region, custom Z binding, note/Exit/mode captions, trusted factory and closed registration, invalid ranges/NaN/keys/overlap/art. Actual keyboard/right-hold, all modes, notes/child/reopen, remap and simulated controller primary/secondary/zoom passed. A final caption-alignment-only delta does not invalidate those consumer observations. |
| Final caption consumer | `ph-automap-rendered-387b670b19044475829a31cf94754203`, `rendered-mod-preview-result.json`:34passed. Actual publication, installed/loose attribution and view checks repeated only for the affected visible caption/grid consumer. Reviewed custom Leave caption is now centered within its selected art control. Other69-assertion control observations remain reused. |

Small setup failures stopped dependent checks. Historical development roots retain
their reports rather than being counted as passes. Product repairs included private
runtime binding catalogs, Jolt no-face-index lookup, fitting/close-state reset,
detached native capture normalization and input-before-scan ordering. The latter
invalidated the first course's opening-frame purity observation; the second real
course passed that assertion. A fixture default JSON writer lost float precision;
expected facts now use the actual native codec. No production save was patched to
make a comparison pass.

D3D12 device removal was isolated to wireframe using the transparent pipeline even
when a uniform ALPHA equaled1. Separate opaque cutout/wireframe and alpha-only
transparent shader variants repaired it without changing the renderer/backend.
Failed GPU processes were stopped as owned process trees and their modes are not
passing evidence. Reopen/modes small stages isolated this before another long run.

### Realistic composition and cost observations

Actual PH has365placed map sources (137unique geometry builds/9,263source
triangles). The final canonical tie subdivision has43,675segments; earlier43,683
counts preceded the stable tie correction and are not current. The ordinary course
observed full cold content preparation17.29s and bounded sweep batch867µs; initial
index preparation was a few seconds, not per frame. Narrow source transforms
follow actual lift/doors; no whole dungeon graph is rebuilt for a point query.

On the same retained generation, batching reduced3,877map nodes to55. Before:
open353,909µs/index3,681,872µs; after:open78,412µs/index2,443,025µs (rendered).
These are single observations on this machine, without invented budgets. The
original baseline and first after reader report names were inadvertently
overwritten by later reader stages; those numbers survive in the session's tool
output, not as independently retained benchmark reports. A later headless reader
also observed61,966µs open/index2,335,239µs; its report was subsequently replaced
by the14-assertion registration-repair reader, whose own costs are retained.
Mode-prefixed
reports now prevent that headless/rendered overwrite. This limitation does not
turn console observations into a broad performance qualification.

The final isolated rendered styles reader retains74,224µs open,
2,400,254µs index preparation,55nodes/3,877earned segments; it ran after the other
owned engines exited. Source/fixture hashes are independently checked against
that final report. Earlier actual route scans also observed21,117µs for93rays and
1,272µs for a bounded sweep batch; these are observations, not frame-time budgets.

## Mod support review and repairs

Reviewed DATA definitions/schema/references → installed/captured-loose winner →
atomic publication/content lock → LOC index/disclosure/notes/native → UI art,
camera/picking/control consumers. Arbitrary new map algorithms and authored
teleport execution remain outside the promised extension surface.

| Finding/cause | Repair and focused evidence |
| --- | --- |
| Required art could be a declared but unusable selected image, allowing late blank/fallback UI | Candidate required-image admission validates the actual selected export or baseline through existing media. Actual missing-target publication negative passes. No new decoder or library. |
| Source/vertex enumeration and repeated placement could destabilize segment knowledge | Canonical local vertices, deterministic longest-edge ties, placed-record IDs and explicit original frame/pose compatibility. Maintained reorder/cyclic triangle/repeated-placement tests pass. |
| Source-mesh-sized render nodes and per-leaf shader work scaled badly | Batch only disclosed triangles by placed part/style; share shaders/materials, preserve picking leaves and moving source transforms. Same actual saved knowledge passes cold readers with55nodes. |
| A stale note child could target a later visit with the same segment | Originating layout/visit tags plus owner/current WORLD checks for edit/delete/archive; controlled stale callback rejects and current rendered note path passes. |
| Outgoing highlights/route outcomes retained obsolete processing context | Stock departure releases highlights; eviction removes empty maps; route facts discard status/visit envelope and require current binding plus both disclosed endpoints. Controlled lifetime/failure/reverse checks pass. |
| Scan inputs could be fabricated or ignore gameplay collision | Owner matches exact current gameplay view/player exclusion and CORE eligibility. Actual controlled occlusion and forged-input rejection pass. |
| Invalid/overlapping/unreachable controls or keys could shadow Back/focus/activation | Finite/range/overlap/unique-safe-key validation, including reserved Space. Atomic negatives plus small schema checks. Normal Automap remapping remains through the existing controls owner. |
| Mode/Exit captions and relocated controls still exposed stock display assumptions | Published mode captions/custom Exit overlay and art movement with chosen hit regions; current actual mod capture and assertions. |
| Controller focus could not leave the map, and Confirm on held arrows did nothing | X switches map/control focus; held Confirm primary, shoulders secondary, triggers zoom; maintained simulated controller consumer assertions pass. |
| Excessive subdivision or changed load retention could violate supported bounds | Explicit resource/layout envelopes, same-ticket failure cache and current-cap trimming on saved order without a visit. Small bounded/retention checks; existing compatible PH cold input reused. |

The real bookshelf continuation also exposed a native integration defect outside
the map renderer: `interaction_targets.gd` can synchronize while LOC is live but
before the interaction hydrate phase. `register_mechanism` accepted that attempt
and permanently registered empty-session targets, making restored doors reject as
stale. It now requires the interaction scope to match the live LOC scope, allowing
the existing synchronizer to retry. The cold-reader assertion checks all actual
targets against the replacement session; the real saved door approach checks
activation. This repair changes no door geometry, access/reach rule or save schema.
`native-target-registration-failure.json` retains the isolated failed observation.

Navigation fixture repairs do not change gameplay: the upper lift ledge was the
wrong route; a full-height walk-off killed the low-health actor; an unlocked door
was initially mistaken for a lock; broad BFS exhausted its bounded grid in a
doorway-dependent region. The continuation now uses the actual lower approach,
real learned healing and the same full-capsule/floor support samples with a
bounded goal-directed frontier. Living source actors can enter a prepared path;
up to three actual-pose replans are allowed. Final passage preparation expanded
1,086nodes/1,217samples for72points. No body/source transform, HP, collision,
NPC admission or owner readiness is assigned by the fixture. Failed courses and
interrupted/dead continuations are not counted as passing.

The review and in-scope repairs are delivered; this is not a claim that every
project owner or arbitrary trusted script is qualified. Content remains locked
within a session, runtime views cannot grant disclosure, late factory registration
rejects and authored invalid winners do not silently select stock.

## Supported SAVE inventory

New required `base/automap` uses `automap-native-v1`. Existing local participants
remain: CHAR`char-native-v4`, NPC`npc-native-v4`, corpse`corpse-native-v2`,
interaction`interaction-native-v2`, WORLD`world-local-native-v1`, MOVE`movement-native-v6`,
rules`combat-native-v2`, arrows`physical-arrows-native-v1`, mechanisms`mechanisms-native-v2`,
magic knowledge`magic-knowledge-native-v3`, Recall`magic-recall-native-v1`,
conditions`ordinary-conditions-native-v1`, objects`magic-objects-native-v1`,
ITEM utility`item-utility-native-v1`, plus unchanged coordinated ITEM/TIME records.
The existing optional providers remain enemy spells`npc-spellcasting-native-v1`
and active effects`magic-timed-native-v5`, subject to their existing capture gates.

Capture supports committed map knowledge during otherwise supported exploration,
paused map/note UI and actual supported moving lift state. Drafts are runtime only;
committed notes survive. Missing required map state is incompatible with explicit
rejection, not an empty-map migration. Schema/CHAR/WORLD joins precede teardown;
actual index/compatibility rebuild happens under holds, without replay, and current
cap applies to saved recency. Existing required WORLD/mechanism/MOVE binding checks
remain authoritative. The explicit disabled component is for the supported fresh
non-dungeon profile, not a full exterior departure/history implementation. No
existing participant is disabled to make a map save work.

## Player review and remaining gates

Start the project, select the classic source, Continue and **Explore Privateer's
Hold**. Walk/look around with the map closed. Press the remapped Automap action
(stock V). Help explains left/right hold, drag, top/3D, slice, modes and notes.
Double-click earned geometry for a note, Save/Cancel explicitly, then close/reopen
to compare child preservation with fresh camera defaults. Walk the cave door and
stairs into the central hall; the actual lever/lift shows carried player/source
motion in the live profile. The bookshelf is reached via the lower hall's separate
stairs/ordinary door, not directly across the upper lift ledge. The retained
journey's low-health actor uses its actual learned healing spell for this
continuation; no health/collision/source values are assigned. A genuine stock
save at the approached door supports further continuation without replaying the
stairs. Its identity is in `automap-bookshelf-checkpoint.json` under route-root.

Direct ordinary Explore/map preview (no unrelated suite runs first):

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_dungeon_automap.ps1' -Interactive
```

Reviewed captures retain exact paths in their run roots: route-root's
`automap-closed-cave.png`, `automap-open-cave.png`,
`automap-stacked-central-hall.png`, `automap-real-lift-live.png`,
`automap-cold-native.png`; controls-root's `automap-controls.png`; current mod
root's `automap-mod-overrides.png`. Appearance/usability acceptance belongs to the
user. Controlled prior/current styling is labeled as such, not a real reentry.
The successful ordinary continuation also retains `automap-bookshelf-closed.png`
and `automap-bookshelf-explored.png` under route-root.

Full PH-21 exit/reentry/reset, genuine authored directed teleporter and their native
provider integrations remain pending. So do full exterior/world/building/travel
owners, IMP-025/057 prerequisites and parent/joint/PH-row/milestone acceptance.
Comprehensive feature/project checkpoints, broad regression/stress/platform/corpus
sweeps and Windows debug/release exports were not run and remain **deferred,
awaiting explicit user instruction and authorization**. No global historical-run
inventory or allocated-storage measurement is part of this task.

## Changed files and retention

All recreation changes are under `main_project/`; reference/classic/base data
remain read-only. The original user planning additions and issued handoff are
preserved. No commits, branch changes, pushes, copied project or exports were made.

| Group | Changed paths (relative to main_project unless noted) |
| --- | --- |
| LOC owner/geometry | `scripts/loc/automap.gd`, `automap_memory.gd`, `automap_index.gd`, `AUTOMAP.md`, `dungeon_assembly.gd` |
| Published policy/art | `content/ui/automap.json`, `scripts/data/automap_profile.gd`, `classic_access.gd`, `media_replacements.gd`, `scripts/av/automap_art.gd` |
| Map presentation | `scripts/ui/automap_view.gd`, `automap_views.gd`, `automap_material.gd`, `automap_overlay.gd`, `automap_compass.gd` |
| Current owner contexts/restore target repair | `scripts/input/view_cursor.gd`, `scripts/move/placement_authority.gd`, `world_interaction.gd`, `scripts/world/local_session.gd` |
| Ordinary composition/native participant | `scripts/session/session_lifecycle.gd`, `session_shell.gd`, `native_local_provider.gd`, `scripts/startup/provider_boundary.gd`, `startup_shell.gd` |
| Maintained targeted tools | `tests/automap_owner_cases.gd`, `automap_disclosure_cases.gd`, `automap_ph_route.gd`, `ph_automap_cases.gd`, `tools/review_dungeon_automap.ps1` |
| Repository documentation | `design_docs/development/tasks/IMP-026.md`, both PH review/dependency documents, SAVE native-owner/reconstruction/completion contracts and this ledger; LOC interface contract above |

After all owned engine/launcher processes returned, ordinary non-elevated activity
checks found no engine/decoder. Cleanup touched23exact current-task roots only:
removed15reproducible shader-cache directories /110files /14,539,964logical bytes.
All501retained file hashes were checked after removal;38,622,063logical bytes of
reports, source/fixture identities, original failures, reviewed captures and unique
native/mod/settings inputs remain in place (excluding the separate small audit
directory). No full build/copied project/export is retained. Allocated/global size
is unmeasured. There was no historical-root or repository storage inventory.

Exact root list, descendant/no-reparse guards, removal plan and retained hashes
are in `main_project/tests/.runs/ph-automap-audit/{cleanup.ps1,cleanup-plan.json,cleanup-result.json}`.
Final read-only validation checks233changed-document links,625current source/input
hashes, the named actual reports and reviewed-capture hashes in
`ph-automap-audit/final-check.json`. `git diff --check` passes. Existing root
certificate-store warnings are the only known benign engine diagnostic in passing
runs. Cleanup preserves recoverable native inputs for readers without regenerating
gameplay evidence. None of these checks is a comprehensive checkpoint or export.
