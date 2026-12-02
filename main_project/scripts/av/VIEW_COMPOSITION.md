# View composition — IMP-024 Increment 2

Increment 2 is implemented; targeted evidence is recorded in the task ledger. This does not
establish user acceptance, parent completion, settled SAVE-preview agreement or M2.

`view_composition.gd` owns a per-view world SubViewport sharing the existing
World3D, a color-stage 2D SubViewport, and the final nearest-neighbor display
rectangle. The actual resolved-look Camera3D moves between these render targets;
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
