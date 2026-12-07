# NPC presentation reads and conditional sky rendering — 2026-12-07

## Scope and identity

The user authorized removing duplicate presentation reads and conditional
rendering work, with matched four/five-rat measurements and image checks.
Started **12:16:40 EST** on clean HEAD
`a927bf4bf372c9d8a0bfd38e903a933a46821fee`. Applied implement-increment.
Completed **12:37:07 EST**; implementation, focused checks and cleanup delivered
for user review. Changes remain uncommitted.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630;
complete current adapter composition, real five-block Privateer's Hold,
disposable declared four/five-rat source markers and isolated storage.
No gameplay tuning, AI cadence, resolution, asset quality, native code, dependency,
classic/reference/base-data or SAVE-schema change. No commits or exports.

## Implementation and lifetime

`scripts/av/enemy_visuals.gd` now reuses its detached physical pose snapshot
between settled animation and render callbacks while MOVE's current presentation
stamp remains equal. MOVE owns a scalar pose generation and increments it on
construction/native reconstruction, actual position or yaw changes (including
blocked turns), clearance changes, death collision retirement and removal/tree
retirement. Its stamp also rechecks current LOC and CORE readiness/safety/operation
state. LOC resolves its current view afresh, checking content/source availability,
session and activation; the small stamp contains owner identity and current
generation fields, without copying the layout.

AV binding scans, remains events, explicit retry and scope retirement release
the snapshot. Before/after owner stamps and the binding epoch reject publication
across provider/binding callbacks. Legacy providers without a stamp retain fresh
reads. The snapshot is internal read-only AV state used only for current physical
presentation; release occurs on invalidation/replacement/retirement. Its stamp and
MOVE generation are transient derived state, absent from native SAVE. Ordinary
body construction rebuilds them during restore. No processing history is added.

Each draw still resolves the live camera, selects its direction frame and reads
COMBAT's current timeline. Eligible animation/cue clocks and all movement,
perception, collision and gameplay decisions retain their previous cadence.
The maintained native-sprite oracle now reads MOVE independently of AV's cache.

`scripts/av/view_composition.gd` enables the separate sky-only reference viewport
only when the **effective committed shader** excludes sky from quantization or
dithering. Off, sky-inclusive effects and an optional quantization bypass disable
the viewport, its per-draw camera alignment and the unused sampler dependency.
`view_color.gdshader` samples that texture only in the geometry-reconstruction
branch. Re-enabling aligns the sky camera immediately; raster replacement and
rejected allocation preserve the same policy. The actual world camera continues
rendering its sky. This is automatic internal scheduling, with no new preference
or mod selector; existing DATA effect/preset overrides and bypasses still govern
the effective shader.

World-only colour, first-person composition, root/HUD and save-preview separation
remain. Those passes still provide alpha/colour and overlay semantics even with
effects off. Their removal is not claimed to be a safe equivalent optimization.

## Four- and five-rat comparisons

Fresh unprofiled baselines and after runs use the established 20-second running
orbit after three seconds warmup, normal scheduling/VSync, 60 Hz physics, native
display raster and the complete 34/35-resident composition. Measurements run
sequentially without competing test/render jobs. The user's exact play route is
not claimed to match the controlled orbit.

| Pursuers | FPS before → after | Mean frame ms before → after | Whole physics ms before → after | NPC visual render callback ms before → after |
| --- | ---: | ---: | ---: | ---: |
| Four rats | 59.59 → 59.72 | 16.780 → 16.746 | 11.116 → 11.211 | 0.921 → 0.428 |
| Five rats | 49.48 → 54.77 | 20.209 → 18.258 | 12.394 → 12.323 | 0.903 → 0.438 |

These are arithmetic means for the whole scene/callback, not each rat. FPS is
1,000,000 divided by mean rendered inter-frame microseconds. Four rats were
already near the 60 FPS cap; the small FPS difference does not establish a
meaningful improvement there. Five rats gain about 10.7% average FPS in this
matched pair, but **steady 60 FPS is still unestablished**.

Mean script process cost falls 3.164→2.444 ms (four) and 2.972→2.459 ms (five).
The removed sky-reference GPU pass measures 1.318→0 and 1.365→0 ms respectively.
Other GPU timings vary: the main world pass measures 9.586→10.425 ms and
10.236→11.269 ms. CPU/GPU execute with overlap, so the removed viewport cost
must not be added directly to CPU savings or promised as an equal frame-time
reduction. Main world rendering and active simulation remain substantial.
Physics presentation itself is about 0.62–0.66 ms; this change primarily removes
the duplicate render-side read rather than reducing gameplay physics work.

Four-rat before/after roots:
`ph-population-rendered-ff10c770d1f74724a20f7cce1e54b322` /
`ph-population-rendered-f123f39fc0ce4034bd63482b0ae37d20`.
Five-rat roots:
`ph-population-rendered-f20cb4b2226f45f395be65de14e14efe` /
`ph-population-rendered-3db77e20bdd440f3bb47af8ca9eeee20`.
Each passes 76 assertions; player travel remains about 70.9 m. Average physics
steps per draw remain about 1.005 (four), and fall 1.212→1.095 (five).
These development measurements are one matched pair per population, not confidence
intervals, a release comparison or a guarantee for other rooms/hardware.

## Focused checks and remaining gates

| Check | Evidence/result | Limit |
| --- | --- | --- |
| Current visual directory and physical snapshot lifetime | `enemy_visual_revision_cases.gd`: 17 assertions per mode; `enemy_pose_snapshot_cases.gd`: 29 per mode; independent headless/rendered passes | Controlled boundary providers exercise movement/blocked yaw, shape, death/removal, CORE, LOC content/source/scope, retries and callbacks; full restoration is not newly qualified |
| Conditional rendering, rejection and capture | `view_sky_gating_cases.gd`: 26 headless /39 rendered assertions | Real composition/shader/capture with controlled stock-definition provider; no settings UI/persistence change |
| Held image comparison | Seven 640×400 images exactly match the pre-change shader with the sky pass forced on: Off, Off sky-excluded, posterization sky-included/excluded, standalone dithering, palette exclusion and vignette | Covers opaque/translucent geometry and sky; reviewed Off/palette captures; not a broad effects/resolution matrix |
| Preview/overlay split | Actual capture equals world-only pixels, excludes first-person/HUD; stale capture returns placeholder; raster replacement, reactivation alignment, optional bypass and rejected allocation pass | No full native publication/export checkpoint repeated |
| Five-rat fixed course | 720-tick gameplay/RNG and final activity hashes exactly equal; 79 assertions; 25,200 independent live-pose/native-sprite comparisons pass | Separate from natural-frame timing; covers current scope, not all combat/content |
| Room appearance | Final four/five-rat room captures reviewed | Natural captures are not pixel-equivalent across runs because scheduling changes poses/camera interpolation |

Witness before/after roots:
`ph-population-rendered-ff92b54b65604d40b5d86045a6f13237` /
`ph-population-rendered-986e3aae6bea4bf197c3b6d6ecb74aaa`.
Gameplay trace SHA-256:
`83CD464B81205CD032E1F814F458B5A738B28E8B70D381FFAFC052735EC4D68E`.
Final activity SHA-256:
`F7E366CA6726BCEB5585B7AFC22371665E45A1323995DF78E8DCBD19B6A317EA`.

Compact reports, commands, original source snapshots, hashes and reviewed images
are under `main_project/tests/.runs/ph-presentation-cost-dev/` and the six exact
roots above. `final-verification.json` checks runtime/engine/classic/source
identity and trace equality. The launcher now guards `.gdshader` inputs too.
After measurements, the image-only test gained isolated output-root handling;
it is not loaded by crowd runs, production inputs remain identical, and focused
tests were rerun on final source. Initial development failures retain their logs:
a float-width assertion was corrected to approximate comparison, and rendered
shader-cache writes succeeded after using the intended isolated user directories.
Final checks contain only the known root-certificate-store environment warning.

All six exact inactive run roots were compacted and audited after the owned jobs
returned and ordinary engine/decoder inventory was empty: 108 disposable files /
7,608,848 logical bytes removed; 66 recovery members and 144 retained evidence
hashes verified. The standalone checks' four cache-only files /340,856 bytes were
separately verified and removed with exact containment/no-reparse checks.
Eighteen large JSON reports (66,774,167 logical bytes) retain identical hashes and
paths under transparent NTFS compression; allocated savings were not measured.
No copied project, full build or export was created/retained. Original source
snapshots, failures, input archives, identities, logs and reviewed images remain.

User playtest remains open. Sustained stair-crowd performance, other population/
hardware/renderer cases, native multi-owner/comprehensive AV/feature/project
qualification, release comparisons and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**. Existing
supported native state/schema boundaries remain unchanged; previous acceptance
is not expanded. No parent IMP, PH row or milestone is marked complete.
