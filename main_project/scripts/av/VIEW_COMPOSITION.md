# PH-22 H1 HUD extension — 2026-12-05

**HUD refresh, 2026-12-12.** AV still supplies the current frame, dock,
sampling raster and effective scale. UI reapplies the labeled target and
calculates available rows on first binding, composition or style change,
viewport resize, theme change and changed control minima. Deferred container
size notifications invalidate the next layout. Breath visibility invalidates
it immediately. The current area, capacity and pending layout flag belong to
the view and are recalculated on rebind. Details stay native when the labeled
scroll container moves into or out of the sampled target.

The view checks actual visibility, readiness, cover, preferences, gates and
sibling order independently of geometry. Window transitions reconcile input
immediately, including a second check after opening details returns its ID.
New compact buttons inherit current admission. Minimal hides the interactive
rows and disables sampled input. The passive canvas still follows AV's frame
every draw. See [targeted measurements and captures](../../../design_docs/development/evidence/PH-HUD-UPDATES-2026-12-12.md).

The composition's `hud` endpoint is now the passive gameplay HUD coordinator,
which forwards legacy vital sampling and keeps details at display resolution.
Minimal is the stock style; labeled, docked/overlay, HUD sampling and world
resolution remain independent. Compass and crosshair have independent settings.
See [GAMEPLAY_HUD.md](../ui/GAMEPLAY_HUD.md) and the
[focused evidence](../../../design_docs/development/evidence/PH-22-H1-MINIMAL-HUD-2026-12-05.md).
The maintained direct ordinary PH preview is `tools/review_ph_hud.ps1 -Interactive`.
Older `review_room.ps1`/WalkingRoom descriptions below are historical and do not
describe the current supported preview route. Parent/joint/export gates remain.

**Current P5 extension, 2026-12-03:** [Local audio and matching capture agreement](../../../design_docs/development/M2_LOCAL_PRESENTATION_CONTRACT.md) supersedes historical placeholder-only/non-spatial descriptions below within the same ordinary M2 scope. Synchronous owner-only capture still returns placeholder; ordinary publication awaits the held render/readback path. No completed cue/capture history is retained. Independent focused evidence is recorded in the P5 execution ledger; P5 user acceptance and parent/joint/comprehensive/export gates remain open.

# View composition — IMP-024 Increment 2

**M2 P2 integration, 2026-12-02:** P2 uses the existing checked native view/HUD/input preparation and adds a session-scoped lifetime for the source-published walking lighting on cold load. No rendered mesh or current menu choice selects capability. Required failures stay covered, and recovery precedes stale picker presentation. Matching settled-world SAVE preview and local spatial audio remain P5/formal joint gates. See the
[P2 owner contract](../../../design_docs/development/M2_WALKING_PERSISTENCE_CONTRACT.md) for compatibility and the linked focused evidence.
This extends the accepted component scope without accepting IMP-024/M2 or
authorizing comprehensive checks/exports. Historical limitations below retain
their original delivery scope.

P1 normal title entry now shares the actual gameplay view-target preparation with
native reveal through `SessionShell._prepare_gameplay_view`. Fresh readiness checks
actual WORLD/placement/runtime/HUD/input before setting its reveal scope; it never
forges native completion. Existing recovery/chrome policy remains shared. The
production [entry contract](../session/M2_ENTRY.md) documents authored lighting,
pending combat/audio/SAVE and focused evidence. This does not accept IMP-024/M2.

Increment 2 is implemented; targeted evidence is recorded in the task ledger. This does not
establish user acceptance, parent completion, settled SAVE-preview agreement or M2.

`view_composition.gd` owns a per-view world SubViewport sharing the existing
World3D, a processed target that applies world color and then appends first-person
art, an on-demand world-only color target for SAVE previews, and the final
nearest-neighbor display rectangle. Normal display applies the same color shader
directly in the processed target; the preview target stays disabled between
captures. Capture enables it only for its held render/readback, then disables it
on success or failure. Overlapping captures share the original camera mask;
only the latest capture restores it, and retirement releases the transient mask.
No preview or capture history is retained. See the
[focused performance evidence](../../../design_docs/development/evidence/PH-SYSTEM-PERFORMANCE-2026-12-11.md).
When color reduction, vignette and dithering are all effectively inactive, normal
display uses `view_color_passthrough.gdshader`: the same RGB clamp and forced
opaque output preserve sky coverage without unused effect branches. The full
material remains authoritative for active color effects and world-only preview.
Both materials belong to the view lifetime; no new capture/history/SAVE state is
introduced. Seven exact-pixel configurations and held PH GPU comparisons are in
the [query/GPU follow-up](../../../design_docs/development/evidence/PH-GPU-QUERY-PERFORMANCE-2026-12-11.md).
The actual resolved-look Camera3D moves between these render targets;
no aiming camera or gameplay geometry is duplicated. INPUT converts display
points through the published geometry receipt before projecting that camera.
Physical Window/SubViewport dimensions determine allocation and integer fitting;
the inverse root stretch transform converts the same rectangles to canvas/input
coordinates. Bars and docked HUD space reject world queries. Before any target
exists, native Off remains usable and composition bars stay hidden. Mode changes emit presentation
changes only. Native preparation and scope retirement reset motion eligibility.

Off uses the available display raster. Stock retro modes use 320×200 and 640×400.
The default framing is 4:3; 16:10 is square-pixel. Corrected integer rasters retain
source width and round width/aspect to nearest positive integer height: 320×240
and 640×480 for stock 4:3. Fit and integer modes use the same corrected raster.
Fit floors the destination extent and centers on integer canvas pixels, without
cropping. Integer mode uses its largest fitting whole multiplier. A smaller
window reports an effective nearest-neighbor fit fallback. Preset bounds are
64..1920 × 64..1200, aspect 0.5..4; display targets have a defensive ceiling of
3840×2160 /8,294,400 pixels. These are allocation bounds, not a frame-time promise.

World material filtering remains the Increment-1 policy. First-person art is
composed after world processing at the world raster and before final scaling;
its owner-captured timing, required-art recovery and input authority remain intact.
World blood geometry is processed with the 3D view; the existing flash layer
remains an accessibility-controlled display overlay below HUD/menus. Gameplay
HUD sampling is independently optional; its details window and stock settings
remain display-resolution controls. Docked layout reserves world destination
space. UI size is an independent 75..200% preference, with a 12-physical-pixel
minimum body font where the bounded scale permits it. Windows have a 640×480
minimum. Sampled HUD glyphs retain at least eight raster pixels; overflow scrolls.
Covered HUD controls reject pointer/focus admission, including embedded viewport
input. Native menus sit above gameplay HUD; details remain native resolution.

## Effects and buffers

The trusted per-camera `CompositorEffect` runs after transparent 3D drawing.
It uses Forward+ resolved RGBA16F color, reverse-Z depth (far/sky zero), and
Godot's native signed previous-minus-current UV motion vectors. Depth reconstructs
view-space metres with the inverse projection. Each neighborhood pass reads a
separate storage-image copy, avoiding intra-dispatch feedback. No package shader
executes. Scope/target/configuration epochs suppress motion for the first new
frame; no previous color frame is retained or reused.

Stock order is depth of field, motion blur, bloom, then a 2D world-color stage
with vignette followed by quantization/dithering. All effects default Off. Color
mode is mutually exclusive Off, Posterization or Palette Mapping. Sky inclusion
defaults on and affects color reduction independently of the other effects.
An aligned sky-only camera shares the actual camera's pose/projection but never
supplies aim. Transparent world rendering retains sky RGB with zero alpha. The
color shader uses that coverage plus the sky texture to reconstruct geometry in
linear light when sky is excluded, reduce its encoded-sRGB color and recompose
unchanged sky. Partially covered pixels may therefore lie outside the palette.
The separate sky-reference viewport updates and aligns only when the effective
committed colour shader excludes sky and applies quantization or dithering.
Off, sky-inclusive effects and optional quantization bypasses disable that pass
and bind an inert sampler; the actual world camera still renders its sky.
Enabling the reference aligns pose/projection immediately, including after
raster replacement. Rejected preparations retain the committed pass policy.
The shader samples the reference only in this geometry-reconstruction branch.
World-only colour, first-person composition and final HUD passes remain separate.
Depth blur/motion use native geometry depth; bloom weights geometry highlights
and expands glow coverage independently of the sky-color preference.

Stock parameters: 8 sRGB levels/channel; focus 4 m with 3 m transition range;
maximum depth blur radius 3 source pixels; motion strength 0.6, clamped to 5% UV;
bloom strength 0.2 above linear 0.7 using a 3×3 source-pixel neighborhood;
vignette strength 0.25; centered 4×4 Bayer dithering strength 0.5 of one color step.
Standalone dithering uses the same eight-level sRGB reduction profile.

Palette mapping uses squared Euclidean distance in encoded sRGB and first-entry
ties. A deterministic 16³ nearest-cell LUT amortizes palette lookup; lattice
rounding is at most 1/30 per channel before nearest-palette selection. Every LUT
output is an actual RGB8-realized palette entry, including after dithering. Palettes contain
1..256 finite RGB values. The stock art palette reads ART_PAL.COL through a
separate bounded read-only capability and existing COL decoder. Source imagery
continues to use its own declared decode palette. No classic bytes are bundled.

## Definitions, recovery and persistence

`av.view:catalog`, schema `view-profiles-v1`, participates in ordinary locked DATA
package/loose add/replace/patch precedence and provenance. Named resolutions,
framings, palettes, effect registrations and complete parameter presets reach
the stock settings controls through a narrow index. Effects declare a trusted
implementation, world scope, display/retro modes, exact input requirements and
fixed implementation stage. Ordering/dependency validation rejects non-preceding
edges (including cycles), stage ambiguity and missing required outputs.

The world color target explicitly disables HDR 2D. Palette inputs are canonicalized
to RGB8 before lookup; up to eight LUTs are cached. Diagnostics retain at most 32
entries and deduplicate frame repetition. Shared camera consumers use the weak,
explicit active-view camera binding while geometry remains in the original world.

`view/*` preferences use the existing accepted/effective/persisted settings owner.
Application rejection retains the committed configuration. Save failure retains
accepted live presentation and supports the existing Retry Save. Missing saved
IDs recover to stock choices with diagnostics; missing saved palettes also turn
the color mode Off. Invalid selected required content still fails DATA publication.
Parameter overrides are finite/range-checked; choosing a preset clears overrides.
Failed allocations retain the committed target and refit its input/drawing geometry
on resize. Content/scope/generation receipts fence stale preparations and callbacks.
Optional GPU failures bypass the affected effect and its declared dependents;
rendering-device absence has an explicit diagnostic fallback. Windows Forward+
is the rendered qualification scope. Transient targets, LUTs and effect state
are absent from native gameplay snapshots.

Later environment media, additional placement/attack providers, spatial audio,
formal settled SAVE-preview and M2 joint gates remain open. Comprehensive checks,
broad matrices and Windows exports await specific explicit user authorization.

## Direct textured walking review

`tools/review_room.ps1` opens a disposable, bounded Privateer's Hold opening-block
review directly; it does not run the old combat or full qualification courses
first. `-SmokeTest` exercises the same entry and exits; `-Headless -SmokeTest`
is its independent logical/physics check. Normal source preparation still loads
the complete current adapter composition.

The review prepares and activates real LOC geometry during CORE's gated
initialization, before real MOVE capsule validation/commit and readiness. It uses
the source-matched opening marker and adopted DFU north-facing baseline; original
executable opening/facing parity is not claimed. A declared sole-anchor policy
tries exact placement then bounded downward candidates against actual floor
support. Dungeon markers have no fabricated doorway plane. Generic doorway
placement retains its side/aperture checks. Explicit actor-environment and
placement-policy declarations now project through the shared LOC owner for RDB
as well as RMB layouts; they are not inferred from a visible mesh.

`tests/room_review_resources.json` pins the one source block, 102 referenced
models and 30 texture archives. Its read-only generator observes only that
block's resource references. The launcher verifies and holds read-only handles
to those exact external sources; no classic asset bytes are bundled. The fixed
six-slot material baseline reuses the delivered dungeon context contract rather
than claiming exact original Privateer's Hold palette parity. Inspection ambient
and carried light are review presentation, not a torch/stealth/weather mechanic.

Walking uses production input, view, MOVE, Jolt, CHAR and ordinary TIME. The
existing local motion bridge accepts a new entry without a restored MOVE clock,
projects the explicitly no-required-effect profile's ordinary air traits, and
uses scoped fact revisions independent of CHAR's broad record revision. Actual
interval IDs and performed clocks still fence consumption. This permits batching
unchanged work without discarding receipts, retrying performed motion or erasing
fall history. Source/callback/content fencing and data override ownership remain.

The entry participant and no-effects scenario are controlled review inputs;
camera motion and collision are real. This is a visual/walking contribution,
not full M2 acceptance or an ordinary full-game New Game path. Dynamic dungeon
actions/doors, water/special traversal, opponent/loot/native-save agreement for
this dungeon, later environment media and audio remain pending. The older combat
preview remains a separate maintained course. See the task's execution ledger.

Walking-review contact repair, 2026-12-01: real COMBAT accepts LOC-classified
static impacts as terminal non-mutating receipts. No damage, melee practice,
wear, action, door transition or impact audio is fabricated. Unsupported central
contacts are recorded as not-issued/environment-owner-required before creating
a pending owner operation; committed swing fatigue remains payable. Enemy-first
purpose and normal enemy settlement remain unchanged. This scoped fallback must
be replaced by the actual approved COMBAT-006 owner handoff as it is delivered;
it is not door/action or full native-save qualification.
