# Generated snow on the coast · December 29, 2026

## Before implementation

[IMP-057](../tasks/IMP-057.md) presentation follow-up on 62b6e2df.
The user's Godot capture shows large colored squares and rows of dark
spots. The DFU comparison shows smaller, less conspicuous repeats. The
camera, weather, exposure and location aren't matched between games.

In the pinned DFU Assets tree, MapsFile.GetWorldClimateSettings and
TerrainMaterialProvider.GetClimateInfo select 402 plus one in winter
for Ocean. DaggerfallTerrain covers 819.2 m with 128 tiles per side.
DefaultTerrainTexturing varies tiles by corner classifications including
noise, with transition art and transformations. TextureReader builds a
mipmapped array. DaggerfallTilemapTextureArray.shader uses unwrapped
derivatives and a −0.5 mip bias. The Godot stock bank also repeats every
6.4 m, but uses four weighted records over WORLD's vertices and sampled
only full resolution. The broad grass slope has one alignment. Its
64×64 TEXTURE.403 record 2 contains the dark mark (minimum decoded
luminance 0.255 vs median 0.809, compared with minima 0.682 and 0.650
on winter meadow 103 and 303). Record 1 in 403 is much darker beach.

Targeted baseline from the stock winter approach at pixel (109,157),
climate 223, ground 403, nature 505. All four bound images lacked mips.
At 1152×648, 60 fps cap, Forward+ D3D12, Intel UHD 630, 24 post-draw
warmups then 120 samples before capture, hillside GPU time was
10.839 / 10.977 / 11.879 ms, frame intervals 16.138 / 18.124 / 28.741 ms
(upper median / nearest-rank p95 / worst). See rendered f4f6d6a9c0e4464db05a5de813829fe4
and headless 9389d37d615f4374905d68670af1851a for the source survey.

Headless 5ecc157602f4479c89c6e87305ed3b35 confirmed the source fingerprint.
With decoded 403 cached, creating and acquiring a fresh fixed bank took
801 µs first, 563 median / 736 worst of 16 further acquisitions (timer
around acquire only). A missing newline in the temporary measurement
script was restored during startup before dynamic load. Both the digest
and timing series are in the report. Game code was unchanged.

## Presentation change

[Terrain display](../../../main_project/scripts/av/terrain_display.gd)
creates mipmaps on private copies at first archive upload, using nearest
texels and the half-level bias on continuous UVs. The source cache stays
unmodified. This is shared by generated ground, separate from authored
floors, water planes and vegetation. There is no new per-frame GDScript
work. A 64×64 RGBA8 quartet adds 21,840 logical mip bytes per distinct
resident archive, excluding driver overhead. Reuse, failure, ticket
checks, seasonal commit and last-user release follow the existing bank.

The fine layer is a local visual choice based on the user's comparison.
Only stock 403/2, identified by size and decoded pixel digest, uses two
additional shader reads. Its low-contrast base keeps the original scale
with slight continuous displacement. A rotated copy at about 4.27× the
frequency supplies the grain. Fade dark or unresolved fine samples into
the last mip so grass stays at the larger scale. Mix in 40% luminance
and scale the linear result by 0.72 before vertex tint. This targets
the conspicuous blue and green blocks in this specific snow. All detail
and phase offsets cover whole cycles over 128 tiles in either direction
even with quarter turns. Changed pixels or another selected archive keep
their own colors. All layers retain the existing weights.

No new assets, license, data dependency or source distribution. Images
come from the user's classic files at runtime. No change to layout,
surface, support, climbing, climate, lighting, SAVE or mod interfaces.
This does not port the DFU corner classifier or match DFU vegetation.
Tile repetition remains visible in open fields.

## Reproduction and observations

Use PowerShell 7 from the repo root. For each mode, supply its existing
stock `origin-ground` writer as below, or create a fresh one with the
same mode and `-Focus origin-ground`. Run the two readers separately.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus area-ground-texture -ReadRun main_project/tests/.checks/ph-crossing-headless-8da1a1bc7056487fb5c3c6d81224f9a9
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus area-ground-texture -ReadRun main_project/tests/.checks/ph-crossing-rendered-295f3d7f639e4e7baf4a739b68b57a77
```

The stock exterior load crosses into the coast using the existing
[approach](../../../main_project/tests/terrain_climb_cases.gd). Unshifted
X −368.54584, Z −849.97302, translation (257.5,217.5,721.25), meadow
over grass, revision 01ab4ab061ee4702a5a48142b305b55afe90c7b997724f90cfafc391c11a8107.
Compare `hillside.png` (yaw 110°, pitch 1°), `near.png` (160°, 18°)
and `shore.png` (68°, 15°) under each rendered root. No player save
needed. For a manual look, use the same snowy shore near Runner Testing 3
and look along the slope, then down at the ground.

IDs below expand under `main_project/tests/.checks/ph-crossing-<mode>-<id>`.
In rendered 5c67a329a46144289d0e129aa3b32e33, temporarily disabling the snow layer
after sampling (`filtered.png`, `filtered-near.png`) softened distance
aliasing but left the large squares and rows. The first fine layer
reduced contrast but repeated tiny marks. Rendered 72af17281e5149f0bfe833f71b915c85
broke up the rows but left dotted bands near the horizon. Fading the
fine layer over the last resolvable range reduced those bands.

Final headless 3d9845dcec6b400986d4aed4a6735078 passed 56 assertions. The
isolated reader reports the same system certificate store diagnostic
as the baseline. All tested assets were local. The same acquisition
measurement was 1,337 µs first, 1,191 median / 1,421 worst. The extra
0.628 ms median covers copying, image identification and mip generation
with cached input and dummy rendering. Keep that work once per distinct
resident archive to avoid altering a shared decode or allocating textures
per cell. GPU upload latency on first use was not isolated.

Final rendered b15d02e527384aaaa06e28dbb9aa436c passed 67 assertions. All
four images matched their sources plus six mip levels byte for byte.
The live material was installed, the AV sources retained no mips and a
one-pixel edit failed the stock match. A separate display changed from
winter to summer and back (403 → 402 → 403), verified the selected
texture and flag, held one current archive, uploaded four records per
change and released the cache with its last user.

Same camera, equipment and sampling window as above. GPU time was
10.243 / 10.725 / 11.042 ms. Draw intervals were 16.617 / 20.010 /
35.884 ms with seven at least 20 ms vs six before. The worst interval
was sample 5 with a reported 8.643 ms GPU time. Whole-frame spikes
include scheduling and pacing. They cannot be attributed to GPU
work from these figures alone.

An independent repeat, rendered 92ec2c50bde44801bfdc3b82b0022173, passed the
same 67 checks with GPU 10.461 / 10.615 / 10.964 ms and draw intervals
16.771 / 17.336 / 21.749 ms. One interval reached 20 ms. Mean intervals
were 16.610 ms before and 16.667 and 16.666 ms after. No sustained
slowdown is apparent here. This short capped comparison cannot establish
a speedup or predict other devices, climates or motion.

User visual review remains open. No change to prior acceptance or M3
status. PH-25, comprehensive qualification, broader integration,
regression, performance and platform sweeps and Windows debug/release
exports remain deferred pending explicit instruction and authorization.

Cleanup covered only these eight exited reader roots. The baseline
rendered root contains the snow cleanup plan and result. Removed 129
shader caches, empty leases and byte-identical copies (14,862,000
logical bytes). Retained 129 files (9,333,071 logical bytes before
the result manifest), including unique inputs, captures and reports.
No builds retained. Original writers and player storage were untouched.
