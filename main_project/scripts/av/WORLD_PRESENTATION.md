# World presentation — IMP-024 Increment 1

## Seasonal exterior art

Fitted [return patches](../world/ARRIVALS.md#bounded-exterior-residency)
use the same stable slot IDs and seasonal profile lookup as full RMB
views. Coverage tracks the weak art binding again when a provisional
or suspended host re-enters the tree. Retiring the patch removes its
binding. No separate preview selectors or saved presentation state.

[Shipped rules](../../content/av/exterior.json) use the existing
`data.world-presentation-v1` capability and catalog. See the
[installed examples and gameplay checks](../../tests/seasonal_cases.gd).
An author can patch the calendar separately with `data.calendar-clock-v1`.

```json
{
  "domain":"time.calendar","path":"policy","operation":"patch",
  "entries":[{"id":"world","value":{"seasons":{
    "winter":355,"spring":80,"summer":160,"fall":250
  }}}]
}
```

Save the contribution as `calendar.json` beside this `mod.json` in
`Mods/LateWinter/` under the active profile root. Enable the package
before creating a character. A ZIP uses the same files at its root.

```json
{
  "manifest_version":1,"id":"latewinter","name":"Late Winter",
  "version":"1.0.0","content":["calendar.json"],
  "capabilities":["data.calendar-clock-v1"]
}
```

Replace all four distinct whole days (1–360). Starts are inclusive at
midnight. The most recent start wraps across year end. This example
leaves day 340 in fall. A changed calendar requires a compatible character.
[Weather rows](../time/ENVIRONMENT.md) control precipitation separately.

For example, give the Daggerfall region a different winter ground,
vegetation and one roof record. Use a new ID once, then patch that ID.

```json
{
  "domain":"av.world-presentation","path":"catalog","operation":"add",
  "entries":[{"id":"daggerfall-winter","value":{
    "schema":"world-presentation-v1","kind":"exterior",
    "region":"packs/classic#region-17",
    "ground":{"winter":103},"nature":{"winter":507},
    "models":{"winter":{"169/0":369}},
    "tint":{"winter":[0.9,1,0.95]},
    "provenance":{"source":"Example regional winter"}
  }}]
}
```

To ship both examples, list the second file in `content` and add
`data.world-presentation-v1` to `capabilities`. A dependent package can
patch that record by ID. Loose contributions in `Overrides/` are last.
An unsupported source record can fail a required view during preparation.
Check the real site's floor, model and scenery records on every selected
bank. A live locked profile requires a new publication to change art.

Each rule selects **one** category, climate, region or site. For the
latter three use a stable geography reference of the corresponding kind.
Duplicate selectors, unknown references, empty choices and unknown seasons
are errors. One required category record per published stock category
supplies `all` values for ground, nature, base and snow. A patch replaces
each named field in full. Resolve category, exact climate, region, then
placed site, with `all` followed by the current season at each level.
Missing fields inherit. No region means no regional overlay. Each model
key inherits independently across these levels. Generated terrain uses
its own pixel, including any street fallback. LOC uses the placed site's
geography. Origin shifts change neither.

- `ground` selects a classic archive 0–499, `nature` selects 500–511.
  Only compatible records work. The selected images must exist at use.
  `tint` is a generated foliage RGB multiplier from 0 through 2 per
  channel. Stock uses white. Exact scenery profiles take precedence,
  followed by a modded original profile and then the selected classic flat.
- `base` is the building family offset (0 through 400 in hundreds).
  `snow` enables the winter increment on eligible model sets.
  `exterior-models` defines remapped families, exact fixed archives and
  dry sets. The pinned record exceptions are in
  [the resolver](../data/exterior_art.gd). An explicit `models` map wins
  even over those defaults. Use up to 256 original `archive/record` keys
  per season, archives 0–511 and records 0–127. Each value supplies the
  destination archive, keeping the record. Map to the source archive for
  an explicit unchanged surface. Mesh UVs still use original dimensions.
- Shipped PH, Gothway and automatically derived street art follow this
  policy. A custom v1 location assembly keeps its fixed choices. Opt in
  with `"seasonal_art":true` and a nature source, or set false to pin
  the authored layout. Opt-in delegates classic model slots to the seasonal
  policy. Use site overrides for deliberate substitutions. Nonclassic
  meshes, people, lights, markers and interiors keep their own sources.

The locked catalog owns the selector index. WORLD holds one shared
ground texture set per selected archive and one base material per resident
climate/region pair. Each mapped wilderness surface owns a material
with a private tile map and shares the selected archive textures.
Last release drops the bank. The LOC root retains only current
material and billboard bindings, source keys and anchors
until retirement. Updates stage privately against the current AV preset.
Stock plant placements remain stable. Optional trees keep the scheduler.
SAVE stores no art or history. A reader resolves from compatible content,
the restored location and TIME before exposure.

## Generated terrain

[Terrain display](terrain_display.gd) shares materials and static
billboard resources for one paired exterior. [WORLD](../world/TERRAIN.md)
owns the body lifetime, vertices, installed contacts and plant addresses.
Terrain follows the LOC parent exactly once. No AV work authorizes motion.
The daylight profile supplies sun, mist, sky and ground colors. See
[weather and mist precedence](../time/ENVIRONMENT.md#art-and-local-sound).
At a misty mapped horizon, blend the lower sky from the same horizon
color toward the configured ground at nadir.

Stock ground uses a 128² R8 map aligned to the collision mesh. The low
nibble selects one of sixteen 64² slots in the climate's 4×4 atlas and
the next two bits turn the slot. Limit mip selection to level six to
avoid crossing records. Seasonal publication swaps the shared textures
in every current material. Closing a surface removes that binding.
[Terrain detail](../../../design_docs/development/evidence/M3-TERRAIN-DETAIL-2026-12-29.md)
describes the lookup, eligibility and comparison.

For authored meshes and pixels marked 255 (painted quads and banks
skipping a height band), use the following mapping. It also applies to
an unrecognized archive or missing or nonstandard transition records.
The original four base records remain required.

| Appearance input | Layer rendering |
| --- | --- |
| `tile` | 0 bed, 1 beach, 2 meadow, 3 rock. Use records 0–3 of the pixel’s resolved ground archive, frame 0. Higher symbolic slots reuse that bank modulo four with an extra stable hue. |
| `turns` | Quarter turns of the shared four-repeat lattice UV. Select the dominant interpolated axis, X first on ties. |
| `material` | Stock names retain neutral tint. Winter cools and amber warms. Other symbolic names use a deterministic hue. |
| `transition` | Weight the four layers and normalize in the shader. Stock water, beach, grass and rock use 1, 1.35, 1.2 and 1.8. Other names get a deterministic positive weight. |

Generated ground keeps nearest texels and uses a private mip chain per
record, shared for the lifetime of its selected archive. Calculate the
footprint on the continuous lattice with a half-level bias toward detail.
The stock 64×64 coastal snow meadow (403/2, exact decoded RGBA8 match)
also samples a finer rotated copy of itself. Reduce its saturation and
brightness, shift the exposed patches gradually and fade fine marks at
grazing angles. Both layers repeat over a whole cell. A palette or pixel
edit changing that image skips the snow treatment. Season changes publish
the flag with the textures. Keep source images, tile weights, vertex tints,
collision and SAVE unchanged. See the [snow comparison](../../../design_docs/development/evidence/M3-SNOW-TERRAIN-2026-12-29.md).

The classic image reader uses the user's read-only game files. Required
ground and placed scenery must load under cover. Water retains its own
translucent plane. The original RMB retains authored tile IDs and UVs.
The stock PH perimeter list applies to its host. Seasonal wilderness uses
records 1–31 unless a different border list selects records in order with
repeats. Fixed v1 hosts without a border suppress generated artwork.
Missing optional records appear in bank diagnostics and collapse to zero
size. Required profiles must load. Sample the resolved static frame, pivot
and size. [Foliage](terrain_foliage.gd) batches the fixed-Y cutouts in
102.4 m sectors with a shared sprite sheet per bank. The near pass
culls sectors at 320 m and individual sprites beyond 200 m or across
the near plane. To avoid the [D3D12 timeout](../../../design_docs/development/evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md),
it runs first among transparent draws at minimum material priority.
Alpha at or above 0.5 writes solid color and fragment depth. Holes
blend with zero alpha at reverse-Z far depth. Keep this ordering for
water, effects and distant trees. It does not contribute to earlier
opaque-only buffers. A second draw uses the same MultiMesh and
texture with alpha blending and no depth writes. Beyond 200 m, a
plant fades out at 100 times its height, capped at 819.2 m. The fade
spans up to the final 80 m. Small plants up to 2 m tall use only the
first pass. Cull far sectors beyond the maximum plus 120 m. Fog, terrain
and resident coverage can reduce visibility before these thresholds.
Seasonal publication keeps transforms and swaps both materials together.
See the [range comparison](../../../design_docs/development/evidence/M3-TERRAIN-RANGE-2026-12-29.md). Custom
lists, oversized art, unlit, blended or full-camera sprites use separate profile
batches. A single incompatible record can switch the entire bank. In those
batches, cutouts use the same binary coverage, far depth for holes and
minimum priority as the near pass. They keep their own texture, facing
and range without the sector distance split. Blended profiles retain
ordinary alpha blending. The v1 plant pool retains its 520 m batch range and 18% scale
for scrub and off-bed anchors. Vegetation stays decorative.

Exterior nature receives current ambient, sun and local light. Stock near,
far, separate cutouts and placed batches use a horizontal surface for the
sun and accept local illumination on both faces. This keeps lighting
independent of a tree's rotation toward the viewer. Independent placed
sprites and generated blends use Godot's shaded billboard materials.
Generated art retains the exterior `tint` multiplier. Placed art continues
to use its own frame colors. Lighting adds no shadow pass.

For deliberately full-bright nature set `"nature_unlit": true` on the
resolved `billboard` in `av.world-presentation`. This optional boolean
defaults to false. It affects exterior nature uses only. It leaves fog,
tint, coverage and the authored shadow choice intact. Like full-camera
facing it selects the separate profile path for that generated bank.
Ordinary decorations and indoor placements retain their prior lighting.

**PH scenery submission, 2026-12-12.** Each published AV binding indexes
independent sprites, full-camera and fixed-Y batches, and loops grouped by
profile and exact phase. Static selections are submitted on the first draw.
Loops sample the shared gated elapsed time with the original Float64 half-open
boundaries. Equal phases in one profile share that calculation. Changed frames
reach all group members, even while hidden. The frame read by projection
therefore stays current on reveal. This supersedes the December 7 description
of per-placement sampling. Rebatching and presets inherit current visibility
through attachment, detach pending work before native callbacks and initialize
fresh buffers from current time. Failed preparation retains the previous view.
Replacement and retirement release the indexes and current frame selections.
SAVE reconstructs them with the new session's decorative epoch.

Fixed-Y batches use camera position relative to each anchor and projected
local world-up. A change in camera rotation alone needs no transform.
Full-facing batches use the orthonormalized basis. Origin and pending
visibility changes still submit the relevant transforms. Individual and
blended sprites keep native facing. The GPU experiment changed Enhanced
pixels, so the CPU bases and existing shader remain authoritative.
See [comparisons and limits](../../../design_docs/development/evidence/PH-SPRITE-BILLBOARD-2026-12-12.md).

**Opaque shader follow-up, 2026-12-07:** Classic/Enhanced atlas shader variants
omit cutout discard code only when the resolved palette has no binary-alpha
bindings. Cutout and blended/mixed palettes retain their exact per-binding
threshold/alpha semantics. World materials add emission code only when at least
one resolved surface contributes nonzero emission. Cache keys include these
effective requirements plus existing filter/normal-map variants. Context/preset/
binding replacement recomputes them; source images, UVs, mipmaps, normal maps,
nonzero emission and material ownership remain unchanged. Mods still select
validated data, not a new graphics implementation switch. These are derived
graphics resources, absent from native SAVE. See
[held images, full-room comparison and matched timing](../../../design_docs/development/evidence/PH-MOVEMENT-WORLD-RENDER-2026-12-07.md).

**Submission follow-up, 2026-12-07:** Independent sprites submit local anchors
on binding/origin changes and visibility on binding/culling changes. The consumer
retains only current camera/up/origin inputs and pending visibility changes,
skipping batch transform preparation/submission when those inputs stay equal.
Pending visibility work is consumed by a draw; callbacks can retain newly queued
current changes for the next draw. Exact frame clocks still sample each draw.
Origin, culling, camera/up
changes and visibility return still update the
current transform. Build/rebatch/preset replacement resets submission state so
new native resources receive initial values. Binding replacement/retirement
releases it; it is derived AV state, absent from SAVE. Optional diagnostic counts
retain only the latest render's actual submissions. Existing frame-only image/
custom-data updates and DATA/customization paths remain. See
[focused images and measurements](../../../design_docs/development/evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md).

**Frame-cost follow-up, 2026-12-06:** Decorative bindings prepare cumulative
Float64 frame durations and stable independent phase once, then sample the same
real presentation clock. Rebinding/preset replacement rebuilds that derived timing.
GPU frame data and independent sprite geometry update when the frame changes;
camera/up bases share one pure render call. Current visibility, positions and
facing still update. No timing values, hashes, loop phase or gameplay clocks
change. This binding-owned cache releases at replacement/retirement and is never
saved. See [594 timing comparisons and the real frame course](../../../design_docs/development/evidence/PH-RAT-FRAMES-AND-TURNING-2026-12-06.md).

**PH surface-seam sampling, 2026-12-03:** The nearest dungeon atlas shader
clamps the floored physical tile coordinate and samples texel centres. This
prevents float32 boundary rounding from selecting white transparent padding.
Scaling to the physical replacement region precedes flooring, preserving
higher-resolution replacement detail and the original source UV/repeat contract.
No palette, source mesh, void colour or publication precedence changes. See
[rendered boundary evidence](../../../design_docs/development/evidence/PH-STAIR-FEEL-2026-12-03.md).

**PH texture selection follow-up, 2026-12-03:** The authored PH context now uses
the source-derived location table and temperate archive 74 binding through the
existing LOC palette/material consumer. AV shaders/presets, original UV sizes,
geometry and gameplay bindings are unchanged. See the
[focused correction](../../../design_docs/development/evidence/PRIVATEERS-HOLD-TEXTURE-POLISH-2026-12-03.md)
for source pins, actual atlas checks and rendered review. No new global climate
selection algorithm or runtime RNG is introduced.

**PH-01 source scenery, 2026-12-03:**
`content/av/ph_geometry_scenery.json` adds32 explicit source-sized profiles to the
existing210/0 declaration. All130 non-editor flats in the five-block review use
the same scenery index/billboard consumers. Archive199 remains data-only; source
enemy/treasure markers never become decorative population. Header dimensions,
signed scale fields, exact frames, file hashes and DFU MIT interpretation are
recorded per profile. Centre pivots and truncated size×scale/256 adjustments use
the existing0.025 m frame; archive210 animation uses12 fps, other animated flats5,
single frames static. These are appearance-only declarations, including the flat
whose unknown27 action remains non-executing. No dynamic light/hazard/interaction
owner is inferred. Current bindings retain the existing content/scope lifetime.
See the [register](../../../design_docs/development/evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md).

Increment 2 composes these world consumers through the shared actual camera and
view targets; see [view composition](VIEW_COMPOSITION.md) for raster, color,
effect and HUD ordering. The explicit weak camera binding preserves billboard,
enemy and corpse facing when the camera renders from a child viewport.

`data/world_presentation.gd` owns `av.world-presentation:catalog` under normal
locked DATA package/loose add, replace and patch precedence. No package shader,
script, scene or new executable provider is admitted. `world-presentation-v1`
definitions carry explicit provenance. The trusted built-in shaders only realize
validated data. Existing `av.enemy-visuals` identities and owner-captured COMBAT
timelines remain authoritative for enemies; scenery selectors never construct an
actor or infer gameplay from pictures.

Fresh entry checks every required appearance in an isolated AV candidate
held by the CORE operation. Binding reads the current DATA winners again.
Only matching classic textures from the same locked reader, registry,
content ticket, archive, record and frame can transfer to the selected
roster. The stock reader pins the source bytes and palette until restart.
Custom readers and media replacements still resolve at binding. The
candidate expires when the operation ends, including cancellation and
failure. Session retirement releases the live textures. Neither cache is
saved. See the [PH entry checks](../../../design_docs/development/evidence/PH-ENTRY-PERFORMANCE-2026-12-12.md).

## Presets and materials

The shipped `classic` and `enhanced` presets have a display `label`, `filter`
(`nearest` or `linear-mipmap`) and boolean `normal_maps`. Mods may add presets.
The stock settings selector enumerates a narrow published preset index and calls
the AV owner. `graphics/material_preset` is a live graphics preference using the
existing accepted/effective/persisted settings owner. An absent saved preset is
diagnosed and recovers to validated Classic; invalid selected content still uses
DATA recovery. Save failure leaves accepted visuals applied and offers Retry Save.

Both presets preserve geometry, resolved color imagery, authored emission, alpha,
collision resources and owner bindings. Enhanced uses trilinear mip filtering
with anisotropy; classic uses nearest. Dungeon pixel UVs continue to divide by
the **original classic dimensions**, independently of replacement dimensions.
Enhanced places each surface in a separate texture-array layer with independent
mips, preventing adjacent atlas region bleed. Layers expand to common power-of-two
extents using nearest resampling before mip generation; UVs stay normalized to
their own source. The fixed cutout threshold is 0.5. Blend surfaces retain their
declared alpha path. The existing classic shader and atlas profile remain valid.
Enhanced repairs transparent-edge RGB on private image copies before generating
mips, preventing pale/dark halos without changing source bytes or opaque colors.

Mutable material state, textures and nested resources belong to each binding;
source meshes and trusted equivalent shaders may share. Preset preparation builds
all tracked material and billboard candidates before publication. Failed or stale
preparation retains the previous committed view. Freed placement nodes are weakly
tracked and pruned rather than retaining their scenes or collision owners.
Tree-exit retirement waits until synchronous reparenting ends; dead bindings
release retained materials and disposable image-cache references. Application
disposal clears the remaining service-owned resources.

A `surface` record declares optional `normal` image address (empty means absent),
RGB `emission` in 0..1, `energy` in 0..16 and up to 64 `variants`. Each variant has
unique integer `priority`, a nonempty `when` dictionary and complete normal/
emission/energy values. Supported context keys are `climate`, `season`, `daylight`,
`fog`, `space`; values are explicit owner-supplied strings. The highest-priority
matching rule wins, otherwise the base values apply. No calendar, exposure, light
or fog computation is inferred. Supplied maps must match resolved color dimensions
even when the selected preset disables normals. Absent optional maps are valid.

`bind_root(root, context)` accepts an explicit `surface` ID for ordinary model
materials. Classic dungeon surface keys use optional records named
`surface-<original archive>-<record>`; absent policy records leave baseline
emission unchanged. The original key remains stable across resolved imagery.
Array surfaces use a derivative cotangent frame for compatible authored normals,
preserving original geometry without requiring imported tangent attributes.
`context_update(root, context, token)` prepares and atomically rebinds only that
root's materials. Stale settings/content revisions fail. It never replaces nodes,
door transforms, interaction points, collision or saved identities.

LOC retains the dungeon and interior palettes. The exterior view projects
the resolved climate reference and TIME season to the model surface policy.
Daylight, lamps and windows retain their existing environment owners.

## Decorative billboards

A `billboard` declares exact image `frames`, positive finite `durations` in seconds,
`static_frame` (-1 for a loop), `phase` (`independent` or `synchronized`), `group`,
metre `size`, normalized `pivot`, `alpha` (`cutout`/`blend`), `facing`
(`fixed-y`/`camera`) and booleans `independent` and `shadows`. The two stock profiles
are unshaded cutouts with shadows disabled; both paths honor an authored shadow
request. Images use explicit classic
archive/record/frame or exact media provider/export addresses. Selected image
failures abort preparation; a single loaded frame never implies static fallback.
Classic sources must have been registered before source preparation by the
consuming composition. Media exports use their actual published DATA ticket.

Every synchronized group must declare the same durations and static-frame policy.
Independent phases use a SHA-256 prefix of stable placement ID plus profile ID,
mapped to a frame boundary. Half-open duration intervals select the frame directly
from elapsed time. No callback replay, engine RNG or gameplay mutation occurs.
The inspected DFU batch defaults are **archive 201 animals: 5 fps** and **archive
210 lights: 12 fps** (`DaggerfallBillboardBatch.cs` constants and `TextureReader.cs`
archive constants). Other timing requires declarations. This is source provenance,
not evidence for every stock record's pivot, size or complete animation coverage.
The shipped catalog explicitly maps record zero of each archive: four frames,
centre pivot, 2.425 × 2.2 metres for 201/0 and 1 × 1.3 metres for 210/0. Both source
headers have zero scale adjustments. Complete file hashes are recorded in
`content/av/classic_scenery.json`. Other records are not implicitly mapped.

`world_billboards.gd` stages placement arrays `{id, profile, anchor: Vector3}`
through `prepare`/`commit` receipts. Every new preparation invalidates old receipts;
failure leaves committed nodes intact. Compatible cutouts of one profile share a
MultiMesh and isolated texture-array frame layers. Unshadowed batches, including
town vegetation, share [binary coverage and draw priority](billboard_cutout.gd)
with near and fallback terrain cutouts. Keep texture-array sampling at the
selected filter and mip level. Solid texels write depth before ordinary
transparency. These batches do not populate earlier opaque-only buffers.
Shadow-casting batches retain opaque alpha rejection for their silhouette.
Blended sprites and profiles requesting individual control use independent
Sprite3Ds for sorting. Both paths retain size,
pivot, facing, frame, provenance and placement identity across rebatching, culling
and explicit origin shifts. Culling never changes elapsed time or actor authority.

The AV service supplies one elapsed presentation clock per CORE session, sampled
once per engine frame across all blocks. It freezes when CORE simulation or
presentation is gated (including pause and suspension), ignores gameplay time
acceleration, and starts a new epoch when the CORE session changes, including
native load. Independent controlled fixtures can supply elapsed seconds directly.
No gameplay-bearing attack progress is reconstructed from this decorative clock.

Optional `scenery` records explicitly map a classic flat's `archive`/`record` to a
billboard `profile`. Duplicate selectors or absent profiles fail DATA validation.
LOC looks these up through a constant-cost published index while preparing each
block, uses its actual record pose and stable layout/placement/record identity,
and commits visuals with the existing geometry candidate. These declarations
provide appearance only, not collision, interaction or optionality. Undeclared
source families retain their pre-existing placement-owner qualification limits;
they are not certified as optional omissions. No blanket scenery catalog is
inferred from the two evidenced timing families.
Native texture metadata such as the raw packed address remains with DATA/LOC and
is excluded from the AV selector request. Existing enemy/combat visuals retain
their declared profile sampling and committed owner timing; this increment adds
no competing mobile catalog or new attack presentation route.

Bounds are defensive allocation limits, not measured performance budgets: 4096
placements per request, 256 frames per profile, 8192-pixel image extent and 64 MiB
per array before mipmaps. Capacity failures are explicit. Sorting-sensitive
content is independent. Profiling broader real areas and retention budgets remains
separate from this bounded increment.

## Verification and deferred work

The [2026-12-11 GPU investigation](../../../design_docs/development/evidence/PH-GPU-QUERY-PERFORMANCE-2026-12-11.md)
retains no production 3D shader change: metadata-hoist/texture-size candidates
preserved tested pixels but gave inconsistent timings. Lit opaque rendering
remains substantial on Intel UHD 630. Expanded mixed-cutout/blend coverage exposed
a D3D12 device/readback failure with the unchanged shader; that rendered case is
unresolved, not passing material qualification. Opaque recovery and actual PH
rendering pass; the captured PH atlas inventory is entirely opaque.

Use the maintained `world-presentation` selection with fixture
`world-presentation-v1` through independent headless and rendered launchers. It
uses the complete production adapter composition and actual validated PNG/GLB
resources with controlled placement/time and simulated stock control signals.
No new audio behavior belongs here; committed movement/combat cues are preserved.
Full view/HUD/retro/post-processing belongs to Increment 2 and independent spatial
audio playback/listeners to Increment 3. Real environmental media (IMP-035), further
placement/attack providers, settled SAVE-preview agreement and M2 joint acceptance
remain open. Comprehensive checkpoints and all Windows exports remain deferred,
awaiting explicit user instruction and authorization for their specific scope.
