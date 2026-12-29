# Terrain range and elevation · December 29, 2026

## Before changes

[IMP-057](../tasks/IMP-057.md) follow-up at fbccb837. Reuse the last two
[stock coastal runs](M3-TERRAIN-DETAIL-2026-12-29.md) at the same resolution,
hardware and 60 FPS cap. 200 m sprite / 320 m sector limits, 102.4 m sectors,
GPU medians 11.483 and 11.490 ms, p95 11.586 and 11.626, worst 12.152 and
12.227. Mean intervals 16.668 and 16.667 ms. Headless at 4 rows per step
27.262 / 31.533 ms coastal / inland cell build. Peak stage 3.361 / 3.551 ms.
9 geography taps, 32² quads, 3424 / 4534 sprites, 48 / 63 sectors.

Pinned DFU 1.1.1 in reference_material/daggerfall-unity-1.1.1-cve-2025/Assets.
Resources/defaults.ini.txt TerrainDistance=3, SettingsManager.LoadSettings and
StartGameBehaviour assign the supported 1–4 setting to StreamingWorld.
UpdateWorld requests a square of 7×7 pixels at that default.
MapsFile.WorldMapTerrainDim × MeshReader.GlobalScale gives
32768 × 0.025 = 819.2 m per edge. UpdateTerrainNature calls
TerrainNature.LayoutNature.
The distance-one condition concerns replacement meshes. DaggerfallBillboardBatch
and both DaggerfallBillboardBatch shaders have no corresponding 200 m range.
PlayerAdvanced.prefab MainCamera in Scenes/DaggerfallUnityGame.unity uses
a 2600 m far plane. WeatherManager.SetFog uses the scene's exponential
densities, including sunny 0.0005, overcast 0.0008 and snow 0.003.
Loading range, view depth and visible contrast are distinct.

Keep the bounded 3×3 active square. Test farther cutouts on existing
resident geometry with larger sectors, near-plane protection and projected
size rejection. Compare against a 200 m control at the same camera.
Avoid growing the simulation and collision window to DFU's 49 cells.
For WORLD-008 compare the installed heights, costs, seams, coast,
host clearance and native restore. Prefer sampling the DFU curves on
the existing collision grid over 16× more triangles or displacement
only visible to the renderer. Authored overrides retain their rules.
Older saves may fail support validation per user guidance. Do not move
the player or rewrite a saved key to force acceptance.

## First trials

The first wide trial c4ec2f4b8ad0464782e5498968214bc9 passed its original
placement checks but the capture showed no trees. D3D12 projection Y
was negative in a projected-size check. This is not valid timing evidence.
After correction, d4dd15144d8442a38babe114108d9f2c (2600 m) and
bb7e168976d94279b7349abad790a424 (512 m) lost the Intel D3D12 device
with 0x887a0005 around the climate change. A height-dependent 400 m
variant with engine vertex projection 2113f9cc188e46b0a15e75798c549bec also
failed. Errors surfaced at sky texture or terrain buffer allocation,
which does not identify a driver root cause. Abandon the widened
depth-writing cutout path.

The first headless elevation fixture f4c131ded8dc45c9be37e9af83005e1a failed
to parse a shadowed local variable. Stopped its isolated stalled process,
renamed the staging buffer and checked the affected scripts. A literal
DFU sample origin in dae1e39ccff54ddbaacb2069d03bf8fe passed 45 checks but
put the nearby unflattened surface at about 150–180 m beside the fixed
312 m PH datum. The short host margin then created an artificial cliff.
Keep our existing centre registration for both sources and preserve the
coarse shoreline. Headless 31287724b31244e2b7988a67e66545c3 passed 45 again
and the ground around the host now stays near its entrance elevation.
The stock writer 7e20620ae81d4b6ea097cd7bf69265c0 passed 91 headless checks.
Reader 97071f2ecb8d4cfead9294c9e5096cda passed 75 including re-creation
of the current pose and original dropped pile. A first 5×5 read
fetched 25 complete source neighborhoods per cell, raising the isolated
cell builds to 32.439 / 35.399 ms. Only the nine inner details and
climates are needed. Use the existing WOODS coarse index and validate
one bounded read for the larger stencil.

## Defaults and differences

Pinned sources under Assets/Scripts include DaggerfallUnity,
Terrain/DefaultTerrainSampler.GenerateSamplesJob.Execute,
API/WoodsFile, Terrain/TerrainHelper.CubicInterpolator and GetNoise,
Terrain/TerrainTexturing and DaggerfallTerrain. The
[MIT notice](../../../main_project/scripts/rule/DFU_LICENSE.txt)
covers the adapted math. Original user WOODS, climate and art inputs
remain external and read-only. No new content domain or bundled assets.

Use the DFU cubic polynomial in both axes on both WOODS inputs.
A pixel-centred 5×5 coarse and 9×9 inner grid permit a shared one-sample
halo. The same lattice and triangles feed motion, grips, water, plants
and rendering. Combine 8× coarse and 4× local with 10× the product of
two half-amplitude Perlin fields. Sample at 0.3 and 0.9 on DFU's
east and north coordinates, using every fourth interval on its 129²
grid. For ground classification use offset 417028 after each frequency
scale (0.05, 0.1, 0.2), previously a generator seed. Godot FastNoiseLite
Perlin with fractals off and seed zero approximates Unity Mathf.PerlinNoise.
Samples and resulting layouts will differ. Retain deterministic beach jitter.

Keep the 32² collision grid, installed host datum and metre scale
without the reference scene's additional 1.25 vertical multiplier.
Retain submerged beds and the bilinear coast constraint, easing relief
over the beach band. Keep explicit v1 height overrides on their original
sampler. The new world-terrain-2 fingerprint includes the coarse grid
for stock heights. Validate current support as usual. There is no
migration for older poses or saved grips.

The new range pass reuses each sector's buffers and seasonal atlas.
Near cutouts keep their exact 200 m limit. Far vegetation blends without
writing depth. The height-based range stops at one 819.2 m pixel,
with up to 80 m of fade. No extra collision, placement, world streaming
or per-frame CPU distance walk. It costs an extra node per sector and
additional visible draws. Blended sprites may overlap out of order.
Small plants stay close and custom batches keep their existing rules.
Godot's 4000 m camera and weather remain unchanged.


## Targeted checks

Godot 4.7.2, isolated storage under main_project/tests/.checks/.
Use `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-ground`.
Substitute the listed mode and focus. For readers add
`-ReadRun main_project/tests/.checks/ph-crossing-<mode>-<writer GUID>`.
The headless writer is listed above. The rendered origin-ground writer
28391c3ab94b4d53beaa21789b4112e5 passed 97. Each reader starts a new process.
The known Windows headless root certificate store diagnostic is unrelated.

- Headless terrain-smoke 2ea9e656b7cb47aab4f0f7fb3ebc6f41 passed 50, including cubic
  coefficients, centre and outer taps, two support heights and exact
  halo equality. The later contact change during this process affects
  installed climbing only. The smoke case builds detached cells.
- Headless terrain-cells de1e869846bf41fdb7346e954948df1a passed 82, including custom
  profile fallback and authored extension taps.
- Headless area-ground-texture e438352afb1f46c6a1bd552be88c3545 passed 75 from the
  headless writer after optimizing coarse reads. Coastal and inland
  cell builds 26.838 / 31.679 ms, largest steps 3.332 / 3.375 ms.
  Decoration 2.061 / 2.864 ms vs 2.034 / 2.725 before. One matched
  pair, subject to timing variation. Placements 3011 / 4523 against
  probability expectations 3006.02 / 4664.96 on those same beds,
  47 / 63 sectors. At the old shore viewpoint the new height is
  about 29.35 m, below the 40 m nature cutoff. Only one placement
  remains within 64 m. The source shape drives this change in density.

### Steep descent, grip and restore

Headless area-ground-climb, from the same headless origin-ground writer.
The former Runner Testing 3 face is now beach. Setup
1f607648083e4cfa9f382707c49e5942 reached a 44.85° approach and stopped short.
e273b628e78c461b8edf5cd4c8ceb79e reached a steeper bank but gained 2.956 m,
short of the existing 3 m assertion. Keep that assertion. Start at
−54.5, −802.5 m, walk north 35.84 m, turn to 175°, hold W.
51372c6d454645239e7725a8c3a0e1dc passed 58 including delayed entry on tick 46,
3.768 m gain, rest, changed-face rejection, saving a grip and backing down.

Headless area-ground-climb-read 401df6b5367e4eb5a77b8419317732e7 from that grip
correctly restored without a new roll but stopped after another
9.227 m. Quad (15,17) in (109,157) has two steep triangles.
The lower cap's closest point reached the diagonal. Its radial
normal then disagreed with each plane beyond the single-face
tolerance. Neither could supply the next contact and the next
slope could not support an ordinary top-out. The existing test
had covered a lone lip. A convex edge between steep faces now
requires two local witnesses, the same interior edge point, a
steep exposed radial normal between their normals, dry ground
and the normal MOVE connectivity and route checks. Both faces
contribute to the contact fingerprint. No new stored state.

Replay f5bce90dcc6547dc9b41037694a46ddf loaded the very same grip and passed 14,
including direct midpoint acceptance, rejection with a walkable
neighbor, unchanged restore phase and roll count, then top-out and
supported walking on tick 642. Total Y gain 13.006 m through the
following walk. On the first 400 motion ticks before reaching the
diagonal, median / p95 / worst changed from 2447 / 4521 / 10457 to
2259 / 2780 / 10232 µs. Whole replay moved from a stalled 1200 ticks
to 704 ticks including post-exit walking. The extra comparison is
local to a single bed. Joins across separate bodies remain unverified.

Final headless area-ground-climb 02379d752c7443b8b7b63ae1d68cc68d passed
the same 58 assertions after the repair. Saved pose, four checks
and phase 0.7566667 match the earlier writer used for both reads.

### Rendered comparison

Rendered area-ground-texture, from the rendered writer above. Forward+
D3D12 on Intel UHD 630 at 1152×648, 60 FPS cap. Each view has 24 warmup
frames and 120 post-draw intervals. In a fixed inland view compare
the new default with the same view hiding all distant batches,
including their draw overhead. Captures forest.png and short-range.png.
The separate hillside.png coast view keeps the previous test's
coordinates and view angle, now over the reshaped terrain. Compare
the paired inland measurements for the isolated range effect.

| Run / view | GPU median / p95 / worst (ms) | Mean / worst interval (ms) |
| --- | --- | --- |
| 1 · 200 m | 9.454 / 9.546 / 9.975 | 16.667 / 18.963 |
| 1 · extended | 10.328 / 10.451 / 10.861 | 16.696 / 20.447 |
| 1 · coast | 10.226 / 10.360 / 10.846 | 16.668 / 23.064 |
| 2 · 200 m | 9.194 / 9.765 / 10.445 | 16.668 / 20.423 |
| 2 · extended | 10.307 / 10.468 / 10.913 | 16.666 / 17.487 |
| 2 · coast | 10.249 / 10.367 / 10.901 | 16.668 / 20.222 |

Both 0e8bf666c4014026b96ab1f43cfb206c and 308f02a64b014ae5926c9c0c1ba0112d
passed 170 assertions. Both saw 544 sectors and 4338 potential
sites beyond 200 m in the view frustum before terrain occlusion
and size filtering. Each capture pair differed by more than 0.02
luminance at 992 sampled points, every third pixel in both axes in
the central band. Tree silhouettes fill the gap along the left bank.
Both seasonal changes preserved shared buffers and matching sheets.
Added median GPU time was 0.874 and 1.113 ms. Mean frame rate stayed
near the cap. This does not establish uncapped performance, GPU
stability elsewhere, or a direct DFU performance comparison.

## Retention and limits

Retained reports, diagnostics, screenshots, unique inputs, failed
reproducers and replay writer sets. The cleanup plan and result under
the dae1e39ccff54ddbaacb2069d03bf8fe headless root cover only these
21 isolated runs. Removed 110 shader caches, 20 empty leases and
48 verified duplicate settings or saves (19,413,256 bytes total).
No player storage or source data changed.

Targeted evidence only. M3 player review remains open. Comprehensive
qualification, broader performance and platform sweeps, and Windows
debug and release exports remain deferred awaiting explicit user
instruction and authorization. No milestone or parent status change.
