# Generated terrain detail · December 29, 2026

## Before implementation

Requested comparison after the [snow change](M3-SNOW-TERRAIN-2026-12-29.md)
on 62b6e2df plus the in-progress snow edits. Screenshots alone do not
establish a population difference. The actual coastal pixel (109,157)
is Ocean 223, WOODS coarse 2. Neighbor (109,158) is Woodlands 231,
coarse 25. Both give 0.4 elevation scale. Winter selects nature 505.
Using the same native exterior reader and survey as below, headless
f9ad4b27765b4376ac35fe53e961c529 found 95 scrub flats at 18% scale, one within
64 m on the coast, and 524 woodland + 83 scrub inland. Four and seven
batches respectively. Isolated 4-row build totals 7,255 and 11,239 µs,
largest measured stage 1,853 and 1,857 µs, decoration 220 and 1,040 µs.
For capped rendered costs reuse the preceding two snow runs (same
site, settings, camera and workload).

In the pinned MIT DFU 1.1.1 Assets/Scripts, StreamingWorld.UpdateTerrainNature
calls DefaultTerrainNature.LayoutNature. It tests 128² 6.4 m sites,
compared with our 32² 25.6 m vertices. MapsFile.GetWorldClimateSettings
selects temperate woodland nature for Ocean. Apply 0.20/0.90/0.05 on
pure dirt/grass/stone, scaled by clamp(worldHeight/128,0.4,1), and
another 0.25 for Desert base type (224,225,229). Avoid water and
transitions, heights below 40 m and slopes above 50°. Records 1–31
use their own size. Our PH border narrowed the entire wilderness to
seven records. At equal grass area a 0.36 chance on 16 sites per quad
vs one 0.14 coastal scrub or the combined inland 0.6044 chance confirms
a real difference in sampling even without a matched Unity camera.

Keep the collision bed and modded v1 placements. Derive packed stock
detail alongside WORLD rows, shared by appearance and plant eligibility.
A shader-only approximation cannot drive WORLD plant eligibility and
subdividing physics or creating a dictionary per tree is unnecessary.
The initial design favored a cell map with shared transition textures over
duplicated mesh vertices or a 128² tile atlas per cell. Measure the
larger data and batch costs separately and check the live installed view.

## Source mapping and interim observations

DFU references above and below are local [MIT sources](../../../main_project/scripts/rule/DFU_LICENSE.txt)
in the pinned Assets/Scripts tree. DefaultTerrainTexturing.GenerateTileDataJob
classifies 129² corners. AssignTilesJob, CreateLookupTable and AddLookupRange
encode them. TerrainHelper.UpdateTileMapDataJob repacks the six-bit record
and orientation for the shader. BaseImageFile.GetColor32 reverses rows for
Unity, so Godot rotates in north-down UV. The stock families use records
0–3, 5–7, 10–12, 15–17 and saddles 48, 51, 53. Honor the user's external
classic images and resolved archive, with no new bundled media or licenses.

The [new tile field](../../../main_project/scripts/world/terrain_tiles.gd)
keeps the existing 32² collision quads. Evaluate the same two planes per
quad at 6.4 m. Use stock sea and beach (27.2, 40 m), world-addressed
±1.5 m beach jitter and Perlin at 0.05 / 0.1 / 0.2 with weights
0.9 / 0.36 / 0.144. Use thresholds 0.5 and 0.95. Retain project
determinism with Godot 4.7.2 FastNoiseLite, seed 417028, and the existing
coordinate mixer. Unity Mathf.PerlinNoise, its exact offsets, terrain
heights, GetSteepness and Random.InitState sequences are not reproduced.
The same-pixel density comparison uses DFU's probabilities on our sites,
not a count from a running Unity game. It measures all decorative flats.

Headless 0528d3a02c9b4ecdaa09842a33eaaf65 confirmed dry anchors and identical
live/rebuilt records but exposed the numeric type of the PH border
override. Headless 8b588cdc4c954250abe2ea5e195dd273 then resolved 31, with
one batch per record. Rendered trials a356f67a8f554cb78590749df5ddc8aa,
9017d4ed400643d6854e4c6a7829fa91, c4f97b5a6a4b41f49d39fcdb065ec9e1
lost the D3D12 device (0x887a0005) during first settlement even after
changing array storage and tile sampling. The first two used texture
arrays, the third a 2D atlas. With draws hidden and simplified
floating-point tile selection, 8b8b1a20313347859a757f24c85c02d6 reached the
shore but the test incorrectly compared rectangles including mips with
base pixels. Compare after checking and stripping mips from the detached
readback. Per-record cutouts 37d88f05e1814c2a9f31f7142a5afae1 reached the
climate change before another loss. No cause assigned to a specific
driver operation. None of these trials is passing evidence.

Headless c644136f2ffa4c3382b457129d1ca926 passed 70 assertions on a single
large batch. Rendered 438b905977f346e4a4abd3de2f3e4f75 again lost the
device at the climate boundary. The final design uses a 2D atlas for
ground and [one shared cutout sheet](../../../main_project/scripts/av/terrain_foliage.gd)
per compatible climate bank, fixed sectors and vertex rejection for
near-camera or distant sprites. Keep the v1 profile batches for custom
lists, oversized or incompatible art. Keep zero-area slots for missing
optional sprites. Avoid a material reference to a previous season's art.
Each visible cell releases its own map when the surface closes. A
season can change the art and profile shape without moving any plants.

This gave two successful rendered runs, d57d2e83edbb435c82b7c731a3a700bb
(143 checks) and 18b20b87ead64fcd8d468d4794fe6ed2 (153 with the extra
uphill and dirt/grass captures). Same capped sample as the snow comparison.
GPU median / p95 / worst were 10.410 / 10.556 / 11.051 ms and 9.529 /
11.340 / 11.963 ms. Draw intervals 16.725 / 17.333 / 20.892 ms and
16.563 / 17.638 / 22.460 ms. Two and three intervals reached 20 ms.

## Targeted verification

Use Godot 4.7.2 on Windows and the existing stock winter exterior
[reader setup](M3-SNOW-TERRAIN-2026-12-29.md). Run from repository root.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus area-ground-texture -ReadRun main_project/tests/.checks/ph-crossing-headless-8da1a1bc7056487fb5c3c6d81224f9a9
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus area-ground-texture -ReadRun main_project/tests/.checks/ph-crossing-rendered-295f3d7f639e4e7baf4a739b68b57a77
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus terrain-cells
```

Headless 6bcb62c73de741e5a75a7f4493f456d6 passed 71 assertions. The two measured
pixels use real installed cells, a separate fresh build at four rows per
step, and a single-pass summer build of the coast. All shared corner pairs
agree. Sampled support agrees at every anchor. Aligned vertices return the
record actually selected. Neither seasonal artwork nor a different build
budget changes the groups. Headless 20c4ab9cc9c246a1b4f1b69ec756c4a0 passed
80 assertions including authored wetlands, water anchors, eligibility and
seasonal changes. The headless logs retain the baseline Windows certificate
store diagnostic. The inputs are local.

| Measured quantity | Coast 109,157 | Inland 109,158 |
| --- | ---: | ---: |
| Eligible dirt / grass / stone | 972 / 9322 / 364 | 1439 / 12375 / 481 |
| Expected total ± one standard deviation | 3440.96 ± 47.19 | 4579.74 ± 54.47 |
| Old → new decorative flats | 95 → 3424 | 607 → 4534 |
| New nonempty sectors | 48 | 63 |
| Packed tile, vertex index and group bytes | 72192 | 89952 |
| Data build / largest stage, µs | 27262 / 3361 | 31533 / 3551 |
| Decoration, µs | 2034 | 2725 |

Within 64 m of the viewpoint the coast changed from one small scrub
to 64 decorative flats. Nineteen coastal tiles skip a band. Use the
existing weighted material on these instead of misreading nonadjacent
corners as a pure tile. Inland included one saddle record 51. Keep
the WORLD protection stencil around locations rather than inferring
clearance from the displayed texture. V1 additions and rule overrides
retain the existing authored placement pool. Neither collision nor
the SAVE schema changes.

Cost increases on cell construction and display admission are real.
The additional roughly 20 ms of generation in these cells is split
across scheduled rows. The headless cached archive acquisition increased
from 1337 / 1191 / 1421 to 2441 / 2229 / 2328 µs (first / median of
16 further calls / worst of those 16). The additional transition work is
shared by all users of an archive. Batches retain the per-record
textures needed by the v1 path and one combined sheet. This comparison
does not measure peak VRAM, cold GPU uploads or long-distance streaming.

Rendered 7b99a9c2c71149d6b70b584ab5d1e2f8 passed 159 assertions after adding
readback of all selected cutout pixels and sizes, the live sector
check, zero-size omissions, support vertex reporting and the fallback
for skipped bands. All sixteen atlas slots matched the source.
At the same viewpoint GPU median / p95 / worst were 11.483 /
11.586 / 12.152 ms. Draw intervals were 16.416 / 17.404 / 23.159 ms.
Mean 16.668 ms with five intervals of at least 20 ms. Captures are
`hillside.png`, `uphill.png`, `near.png`, `shore.png`, `summer.png`,
`summer-near.png` and the same dirt/grass edge in `transition.png`
and `transition-summer.png`. The summer comparison uses an isolated
art swap with winter sky and lighting, then restores winter.

Current limitations include the 200 m individual cutout limit, potential
popping near a sprite, some trunks projecting over steep edges as the
flat turns, different billboard size rounding and the earlier snow
treatment on 403. These figures cover one Intel device and cap. They
cannot rule out device issues on other terrain, profiles or hardware.
This run adds about 1 ms of median GPU time relative to the last
snow-only run, still below the frame interval in this sample.

## Mixed placement border

Stock uses southwest anchors. The v1 pool owns the northwest edge.
Where the southern climate can use a v1 addition or a nonclassic pool,
reserve its 32 shared coarse sites throughout the year. This uses the
already-read southern geography tap and a climate index at publication.
The other 96 sites remain available to stock. An eligible mod wins even
when its current season forbids planting.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus terrain-growth
```

The first fixture 4c83c73200034454849ef77b2d041074 failed to parse an inferred
test boolean. After declaring its type, f06b4f52965c4492ba44a26b6ab10d46
passed 67 checks, including exclusive ownership across the actual
223/231 boundary with a seasonal addition, a winter-to-spring change,
pending work invalidation, fitted support and observer release.

Rendered 21af5cf7e22141e3b99ed4eba43b4e00 repeated the stock reader after this
guard and passed all 159 assertions. Both counts and the 64 nearby
placements were unchanged. Uphill and both edge PNGs matched the prior
run byte for byte. Of 746496 hillside pixels, 7425 varied by at most
one channel level out of 255. Draw intervals 16.570 / 17.368 / 22.194 ms
(mean 16.667, three at least 20 ms), GPU 11.490 / 11.626 / 12.227 ms.

## Retention and status

The cleanup plan and result are in the baseline headless f9ad4b27765b4376ac35fe53e961c529
root. Checked the 18 exited task roots and retained reports, captures,
source identities, logs, unique inputs and failed fixtures. Removed
147 shader caches, 18 empty leases and 59 identical settings or save
copies (224 files, 24,877,228 logical bytes). Retained 297 files,
24,155,479 logical bytes before the result manifest. No export or build
artifacts. The prior writers and player saves were untouched.

This [IMP-057](../tasks/IMP-057.md) follow-up awaits visual review.
No change to existing acceptance or M3 status. PH-25, comprehensive
qualification, wider integration, regression, performance and platform
sweeps and Windows debug/release exports remain deferred pending
explicit instruction and authorization.
