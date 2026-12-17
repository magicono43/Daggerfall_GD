# PH-18 — 24 fixed lights and GPU cost, December 16, 2026

[IMP-035](../tasks/IMP-035.md) · [AV-004](../../design/systems/AV/AV-004.md) · [Authoring contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md) · [Prior range work](PH-DUNGEON-LIGHT-RANGE-2026-12-16.md)

Targeted Windows implementation based on `9a8ca3e` and the working changes.
The requested visual baseline is **24 slots at 3× radius**. The performance
decision compares optimizations against that baseline. The previous 12-slot
build is a separate point of comparison.

## Radius and rendering decisions

- The pinned MIT [DFU 1.1.1 RDBLayout.AddLight](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs#L1189)
  sets initial range to three times the radius converted with GlobalScale.
  The local LOC projection already converts to metres. All 71 positive PH
  records now match, from 3 to 15 m. One needed the upper clamp raised from
  11.5 m. Opening fire 00281 goes from 6.4625 to 8.25 m. Gallery torch 00202
  goes from 4.99375 to 6.375 m. Keep seven unpaired fixtures in authored
  metres. No radius animation, color, ambient, intensity or attenuation change.
  Fixed shadows remain off by default. Larger volumes can spill through thin
  walls. Reference and classic data remain read-only.
- Keep 51.5 m selection, 45.75–50.75 m fade, 3D ranking, hysteresis and swaps.
  No scene walks, pixel readbacks or per-light rays in live selection. Keep
  the automatic 0.75 m sample and thresholded turns. Gameplay detection,
  audio, SAVE identity and the Light spell's behavior and art stay unchanged.
- The [Godot 4.7.2 lighting shader](https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/servers/rendering/renderer_rd/shaders/scene_forward_lights_inc.glsl)
  has a compile-time direct specular branch. AV's fixed lights already supply
  zero specular energy. Specialize the shared atlas programs with
  [specular_disabled](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html).
  Retain shadow reception for profiles and spells. A shader disabling both
  shadows and specular saved only another 0.024 / 0.007 / 0.007 ms at
  512 m in the [trial](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-e59b24241c924b84a3732388f12c2da2/gpu-result.json). The extra path was dropped.
- An explicit sphere/frustum test removed 6 / 2 / 7 lights in the three
  poses. [Exploratory measurements](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-ab1dc2344cd04f51aba5059ae8a52d39/gpu-result.json) showed at most
  0.018 ms improvement over the same shader, with a small reversal in the
  gallery. Reject duplicate CPU culling. A separate diagnostic hid lights
  one by one only while every pixel still matched. Seven, eight and one
  lights sufficed at these exact poses. Readback is unsuitable for live
  decisions. An occluded source can still illuminate visible geometry.
  One stairs full-shader sample in this investigation was an impossible
  wrapped timestamp. Do not use that block. The maintained sampler now
  rejects any duration exceeding the entire observed block.
- Use the renderer's own visibility test at better depth resolution.
  [Forward+](https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/servers/rendering/renderer_rd/shaders/forward_clustered/scene_forward_clustered.glsl)
  uses 32 linear depth slices. At the original 4000 m far plane the first
  slice extends to 125 m. At 512 m each covers 16 m. This lets the renderer
  reject more work behind visible surfaces without evicting a single light.
  [192 and 384 m trials](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-960f9ffe5ad74c2b95425cdd1157575c/gpu-result.json) showed savings but gave less
  clearance. Use the larger of the requested minimum and the rounded-up
  whole layout diagonal plus 128 m, capped by the original far plane. The
  PH envelope starts at (−90, −20, −120), size (220, 110, 210). Include
  transformed model bounds and all placed anchors in the same LOC pass.
  Missing actor bounds, outside samples and legacy profiles retain the
  original projection. A later external camera override takes precedence.

## Matched GPU results

Run `& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage gpu`.
[Requested repeat](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/gpu-result.json) after the user's ready signal, Godot 4.7.2
ed1daf0bf D3D12 Forward+ on Intel UHD 630. Real 1152×648 WorldTarget,
75° FOV, 60 Hz physics, seed 0c then 31 zeros, marker-only gallery entry,
simulation/input/save hold, real camera and frozen actors. Only this
diagnostic temporarily uncaps rendering and disables VSync in its disposable
process. [Capped trial](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-ec0979ef2cbd4ef082e3bb6cc0c701c5/gpu-result.json) varied too much to rank the changes.
Each of four interleaved blocks per condition and pose warms for 16 draws
then observes 48 distinct completed GPU frames. Columns give the median of
block medians in milliseconds. The stock tail shows median block p95 and
largest observation. Same 195 / 168 / 123 visible draws, zero shadow draws.

| View | Previous 12 × 2.35 | 24 × 3 unchanged renderer | Fitted depth | Fitted + shader | Stock p95 / max | GPU saving vs 24 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Gallery | 5.494 | 5.782 | 5.426 | 5.306 | 5.941 / 7.08 | 8.2% |
| Stairs | 4.896 | 5.494 | 5.256 | 5.169 | 5.865 / 6.80 | 5.9% |
| Fire | 5.391 | 5.603 | 5.413 | 5.101 | 5.706 / 5.91 | 9.0% |

Stock render CPU medians were 0.477 / 0.462 / 0.379 ms. Draw intervals
were 6.601 / 6.409 / 6.325 ms. The stairs still cost 0.273 ms more GPU
than 12 lights. Both other poses were faster. These are world timings,
not a gameplay FPS prediction. [First integrated run](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-12d39351057f456685cd3de35be43d28/gpu-result.json)
and [second run](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-2ed7655d8cef4bf8963f0cba70167e70/gpu-result.json) with possible background video measured
5.184 / 5.055 / 4.974 and 5.179 / 5.058 / 4.972 ms respectively. All
three runs passed 181 checks. Compare within each run. Desktop activity
and device clocks can change absolute values.

The shader switch touches the 365 live atlas bindings on entry and first
or last magical light. The repeat measured 2.33–3.42 ms for switching,
up to 19.14 ms from the start of an artificial swap to the next completed
draw. This is a possible transient cost on casting or expiration. Repeated
steady frames and turns do no shader rebinding. The cache holds programs
per atlas variant, with existing instance uniforms and textures retained.
The newer camera ownership guard only affects an intervening projection
override at a movement sample. All benchmark overrides were restored before
movement, so the held measurements still apply.

| Pose | Previous | 24 unoptimized | 24 optimized |
| --- | --- | --- | --- |
| gallery | [12](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/gallery-prior.png) | [full](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/gallery-full.png) | [stock](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/gallery-stock.png) |
| stairs | [12](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/stairs-prior.png) | [full](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/stairs-full.png) | [stock](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/stairs-stock.png) |
| fire | [12](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/fire-prior.png) | [full](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/fire-full.png) | [stock](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/fire-stock.png) |

All shader-only comparisons matched byte for byte. Full RGB comparisons of
the 24-light images before and after fitting depth differed at 14, 0 and 8
pixels out of 746,496, with maximum channel changes of 13, 0 and 14 of 255.
No visible loss in the inspected views. The different depth projection is
not bit-exact. At the 0.04 luminance threshold none of 46,656 sampled points
darkened. The new gallery brightened 180 points over the previous 12.

## Ordinary rendering and selection

The following selectors use the same launcher with its ordinary 60 fps cap.
The earlier [headless gallery](../../../main_project/tests/.checks/ph-lighting-headless-range-cb45d7db406043df9eff5a37541ca29e/range-result.json) passed 56 after moving the
fade witness beyond the 24-slot boundary. The torch now survives 36°. A
[first rendered control](../../../main_project/tests/.checks/ph-lighting-rendered-range-9030613aa43c41cab7749feec2c7743d/range-result.json) found that a skeleton could
hide the old eviction patch. The test now suppresses enemy sprites for the
two historical eviction images only. Actors stay visible in the main route
and GPU comparison.

[Rendered gallery](../../../main_project/tests/.checks/ph-lighting-rendered-range-ebaa51b63cab4b3eb7efa5cdb1398cbf/range-result.json) passed 86. Compared with the
original 22 m / eight-light control the gallery gained 306 samples and the
steps gained 354. [Removing 00202 alone](../../../main_project/tests/.checks/ph-lighting-rendered-range-ebaa51b63cab4b3eb7efa5cdb1398cbf/gallery-without-far-light.png)
at 33.87 m isolated 54 bright samples against the
[lit view](../../../main_project/tests/.checks/ph-lighting-rendered-range-ebaa51b63cab4b3eb7efa5cdb1398cbf/gallery-stock.png). The selection remained active
at 41.84 m on the outward and return route. Small aim changes, reversal and
fast turns passed. The slow 36° to 48° pan faded energy from 1.4 to zero
and recovered on return. The full facing callback took 336 / 513 / 521 µs
over 26 calls. The 25 draw intervals were 16.66 / 17.03 / 17.05 ms.

[Previous selection](../../../main_project/tests/.checks/ph-lighting-headless-costs-7c4056cb93264084b466adf4a49f7ea8/costs-result.json) passed 59 and
[final selection](../../../main_project/tests/.checks/ph-lighting-headless-costs-46d0296962554e8ab3ef51202966405d/costs-result.json) passed 64. Same 78 PH
source anchors, 20 warmed prepares and 780 timed detached updates. Times
below give median / p95 / max in µs. Detached rigs price immediate binding.
The live walk covers blending.

| Profile | Prepare | Eligible / active median | Over budget | Admissions / replacements | Anchor update |
| --- | --- | --- | ---: | --- | --- |
| 51.5 m, 12 | 1666 / 1712 / 1806 | 51 / 12 | 70 | 466 / 432 | 185 / 228 / 395 |
| 51.5 m, 24 | 1663 / 1869 / 1933 | 51 / 24 | 63 | 666 / 556 | 245 / 303 / 405 |
| 64 m, 24 | 1645 / 1695 / 1715 | 62 / 24 | 71 | 683 / 617 | 265 / 305 / 375 |
| Stock plus 4 distant copies | 8054 / 8300 / 9238 | 51 / 24 | 63 | 666 / 556 | 244 / 278 / 452 |

All visited 78 locally. Four distant copies added 312 sources without changing
local visits or selected IDs. Full-scan controls agreed. LOC projection changed
from 1275 to 1380 µs. A thousand stationary calls took 311 then 342 µs total.
[Headless stock](../../../main_project/tests/.checks/ph-lighting-headless-stock-b6c6c161d4db43468b2cda49e283831e/stock-result.json) passed 34 including all
78 sources, peak 24, ordinary motion and title retirement. The subsequent
external shader and camera guards affect only replaced programs or projections.

[Capped opening](../../../main_project/tests/.checks/ph-lighting-rendered-held-0035e709b79840ecbcf33433f18d7c5d/held-result.json)
passed 68. Twenty-four active lights increased luminance at 51.1% of
samples. Stock world GPU 9.71 / 10.49 / 10.54 ms, render CPU
0.40 / 0.55 / 1.20 ms, draw intervals 16.66 / 17.42 / 26.04 ms.
Ambient-only GPU median 7.99 ms. Both supported shadow counts submitted
shadow draws during warmup. These capped timings can vary with the desktop.

[Rendered walk](../../../main_project/tests/.checks/ph-lighting-rendered-walk-3c6ac84110414752992c7050906ba801/walk-result.json)
passed 48 from cave exit toward stairs under a one-shadow override. 491
draw intervals measured 16.68 / 17.49 / 20.17 ms, peak at draw 1.
58 observations, 59 replacements, maximum following a replacement or
shadow change 17.76 ms. Both matched-pose controls changed zero of
46,656 samples over the 0.04 threshold.

## Focused mod review

- [Failed replacement reproducer](../../../main_project/tests/.checks/ph-lighting-headless-selectors-4ca15e0737594177920394c9a70a1de9/selectors-result.json) showed that an
  externally supplied shader on an atlas node was specialized when a spell
  ended. Recognize only AV-generated programs by resource identity. The
  controlled smooth cutout with a normal array and emission retains its
  uniforms across full and specialized modes. The new camera guard also
  yields to a later projection owner, including restoration of the original
  depth. The controlled 300, 900, 1200 and 5000 m extents exercise fitting,
  leaving, returning, capping and retirement.
- [Headless selectors](../../../main_project/tests/.checks/ph-lighting-headless-selectors-fba299bb651649e3a50eddd02c9d056b/selectors-result.json) and
  [rendered selectors](../../../main_project/tests/.checks/ph-lighting-rendered-selectors-c7d4d8c356184e5191e38d22a661f4b2/selectors-result.json) passed 99
  each, including the above cases, legacy v1, numeric and nonfinite limits,
  13 and 24 admitted, 25 rejected, shadow bounds and flat IDs.
  [Sampler negatives](../../../main_project/tests/.checks/ph-lighting-headless-sampler-a20de9958a8e40de9f490a87b9ceb6f9/sampler-result.json) passed nine.
- [Invalid contributions](../../../main_project/tests/.checks/ph-lighting-headless-invalid-a61dace9fcb64e369a6df7357046beb6/invalid-result.json) passed six,
  including 25 slots, missing profile, whole-resource removal, omission and
  preservation of a later addition. [Package recovery and renderer](../../../main_project/tests/.checks/ph-lighting-headless-references-56b8615f584a43f998467b457834641f/references-result.json)
  passed 52 through actual publication and locking. Package A failed atomically,
  B's 1.5× radius and 4 m ceiling survived with one shadow, and loose tuning
  won five slots and 700.25 m requested depth rounded to 701 m. The final
  override guard adds a check only on external changes after binding and
  cannot change those publication and first-bind observations.
- Separate [headless writer](../../../main_project/tests/.checks/ph-lighting-headless-restore-a4fddf3ed48c4094ac8c9a821d7b5e2f/writer-result.json) /
  [reader](../../../main_project/tests/.checks/ph-lighting-headless-restore-a4fddf3ed48c4094ac8c9a821d7b5e2f/reader-result.json) (49/36) and
  [rendered writer](../../../main_project/tests/.checks/ph-lighting-rendered-restore-2c94d4b5ff424441b5a8b6bab6c9c315/writer-result.json) /
  [reader](../../../main_project/tests/.checks/ph-lighting-rendered-restore-2c94d4b5ff424441b5a8b6bab6c9c315/reader-result.json) (51/37) passed. The original 22 m,
  eight-light, 2.35× v1 replacement left the camera at 4000 m. The next
  process loaded the same saved pose using a newly selected 60 m, five-light,
  one-shadow profile with 640 m depth. A real Light cast restored ordinary
  shading. The active spell survived restore, cancellation kept the current
  environment and retirement cleared lights and released camera and shader
  settings.
- [Stock launch](../../../main_project/tests/.runs/launch-audit-headless-ba57771e95e14cf1b7f3fc137f648d83/stock-result.json)
  passed 11. Shipped composition remains 70 domains, 88 resources and
  39,743 records. No change to inventory or dependencies.

The [retention record](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-6fcf5ea2d6aa48bc940750c7a326fe02/retention.json) lists all
29 lighting roots and the isolated launch root. After exit, containment
and reparse checks, preserved 231 input files in an entry-hash-verified
archive and removed those copies, 124 shader caches and 97 redundant captures.
Lighting retains 250 files / 12,312,264 logical bytes before the receipt.
The launch runner compacted seven disposable files. No build or global scan.

## Coverage and review

Each lighting run records code, fixture and guarded BLOCKS.BSA, MAPS.BSA and
TEXTURE.210 hashes in `source-identity.json`, plus stage, display, logs, checks
and process exit. Disposable APPDATA and mod roots only. Headless runs allow
the runner's expected Windows certificate store warning. Reproduce the
focused cases with `main_project/tools/verify_ph_lighting.ps1`, selecting
the listed mode and stage. Earlier matching evidence is identified above.

Changed under `main_project/` are `content/av/dungeon_lighting.json`, DATA's
`dungeon_lighting.gd`, LOC's `dungeon_assembly.gd`, session
`m2_entry_provider.gd`, AV's `dungeon_lighting.gd`, `world_materials.gd`,
`utility_magic.gd` and authoring contract, plus the lighting launcher,
`tests/ph_lighting_cases.gd`, `held_view_sampler.gd` and lighting cost, GPU,
range and reference cases. IMP-035 and the PH review link to this evidence.

**Human retest.** On a fresh launch visit the banner gallery, back away from
the stair torch and pan out and back. Look down the stairs toward the two far
corners. Cast Light and watch it expire. Check the illumination and shadows
through the change. Human acceptance, full PH-20 continuation and PH-25,
IMP-024 / IMP-035 and AV-004 joint checks remain open. Comprehensive
verification and Windows debug/release exports are deferred awaiting
explicit user instruction and authorization.
