# PH-18 — Distance-only dungeon lighting, December 16, 2026

[IMP-035](../tasks/IMP-035.md) · [AV-004](../../design/systems/AV/AV-004.md) · [Authoring and override example](../../../main_project/scripts/av/DUNGEON_LIGHTING.md) · [Previous 24-light results](PH-18-LIGHTING-GPU-2026-12-16.md)

Targeted Windows work from `851b2ef` plus the local changes. The user
approved all eligible fixed lights within 51.5 m, independent of facing,
with an optional cap for mods. This supersedes the prior turn-based policy.

## What changed

- The shipped PH profile omits the cap. The AV rig samples the committed
  MOVE eye on entry and every 0.75 m of displacement. It checks 27 spatial
  buckets and admits every positive-energy emitter with squared 3D distance
  below the configured radius squared. The original fade from 45.75 to
  50.75 m leaves a 0.75 m margin so the next sample arrives before a missing
  light would become visible. Stock does no sorting. Turning the camera
  performs no light work. Removed the sole facing subscription and signal,
  view weights, hysteresis, pending swaps and per-frame blending.
- Keep the [DFU 1.1.1 attribution and radius trace](PH-18-LIGHTING-GPU-2026-12-16.md#radius-and-rendering-decisions)
  and [51.5 m reach rationale](PH-DUNGEON-LIGHT-RANGE-2026-12-16.md).
  The distance policy is local AV tuning. Preserve all 71 initial 3× radii
  and seven unpaired fixture ranges, the fitted projection and the atlas
  optimization. The Light spell, gameplay, detection and audio are unchanged.
  Fixed lights still cast no shadows by default and can spill through walls.
- AV keeps stable source-to-node bindings while selected. Hidden nodes are
  reused first. The pool grows to peak simultaneous local demand during the
  visit. A previously unseen crowd can incur first-use allocation.
  Session retirement releases the index, environment, nodes and connections.
  Native SAVE retains gameplay and pose. AV rebuilds from the current published
  profile before reveal and saves no light selection, shadow or transition state.

## Mod support

The existing `av.dungeon-lighting:profiles` domain, scenario selection, v1
capability and record identities are unchanged. Omit `light_limit` on a
complete profile for no cap. A patch inherits omitted fields. Set the field
to zero to clear an inherited cap. Positive caps select the nearest N centres
by distance and break ties by stable source ID. Small caps can visibly change
the selected set on movement. Legacy directional fields remain validated for
compatibility and have no runtime effect. Mods that used them for prioritization
will see different choices.

Review found that lifting the old maximum could make repeated sorted insertion
quadratic at high local density. For caps above 24 the rig collects actual
candidates and sorts once only for overflow or shadow selection. For caps of
1–24 it keeps a bounded shortlist. No pool or array is allocated from the
authored number. Shadows alone track the nearest one or two candidates while
all eligible sources stay active. Invalid budgets fail before publication.

## Movement and scaling

[Headless costs](../../../main_project/tests/.checks/ph-lighting-headless-costs-1f428131a411483390e63146a03787c3/costs-result.json) passed 87 assertions.
Same PH course as the [earlier 24-light measurements](PH-18-LIGHTING-GPU-2026-12-16.md).
Twenty timed preparations. One first binding per detached rig, then ten timed
passes of 78 anchors after accounting and warmup. Including redistributions,
these are synthetic jumps at emitter positions. The independent oracle reads
every bucket. For each row the grid selected the same sources as a full scan.
All times in µs. First binding is a single sample and separate from preparation.

| Profile | Median prepare | First bind | Median / peak active | Update median / p95 / max |
| --- | ---: | ---: | ---: | ---: |
| Previous directional 24 (earlier run) | 1663 | — | 24 / 24 | 245 / 303 / 405 |
| Stock | 1557 | 517 | 51 / 60 | 76 / 114 / 200 |
| Stock with 312 more remote sources | 7849.5 | 526 | 51 / 60 | 71 / 103 / 160 |
| 64 m override | 1488.5 | 586 | 62 / 69 | 76 / 120 / 186 |
| Nearest 24 | 1489 | 378 | 24 / 24 | 156.5 / 195 / 290 |
| Nearest 48, two shadows | 1501 | 714 | 48 / 48 | 252 / 304 / 434 |

Stock lit all 3,306 eligible occurrences across the 78 samples. Another 312
remote emitters increased preparation, while visits stayed at 5,848, the peak
stayed at 60 and the selected ID digest was unchanged. Full scan cost 72 µs
on stock and 123 µs with distant placements. Keep the index. The 1,000
stationary stock calls took 284 µs total. This includes the early out.
No such loop runs on idle frames. The previous prototype preallocated a node
for every emitter. Production instead grows the pool with local demand.

For 24 lights the [first shortlist](../../../main_project/tests/.checks/ph-lighting-headless-costs-05f74a7fb93c46a5b43801de8b5e49fb/costs-result.json) took 155 µs,
[sorting all candidates](../../../main_project/tests/.checks/ph-lighting-headless-costs-a0c6d47eb9c941bcac8c30cc50f90ecc/costs-result.json) took 211 µs. Keep shortlists
for the measured former cap range and a bounded-complexity sort for larger
caps. The 48-light test overflowed at 44 points and fit at the other 34.
The two-shadow measurement includes node settings only. It does not price
GPU shadow rendering. Dense mods can still cost more in both CPU and GPU work.

## Behavior and captures

- [Headless stock](../../../main_project/tests/.checks/ph-lighting-headless-stock-e16a80d8c3ae453383159613f75efc34/stock-result.json) passed 36 checks.
  [Headless range](../../../main_project/tests/.checks/ph-lighting-headless-range-eadf0e0a02114b85b8f77e124338bb0e/range-result.json) passed 78 and
  [rendered range](../../../main_project/tests/.checks/ph-lighting-rendered-range-b4fb4e33980541e7b98f7138eb5122a6/range-result.json) passed 102.
  Both compared source IDs to the full-layout oracle. The far torch kept
  its node out to 41.84 m and back. Across 26 aim changes including a
  180° reversal there were zero swaps or rebindings. Median rendered
  `place_facing` time was 60 µs including input and camera work.
- At 33.87 m, hiding only the gallery torch changed 54 sampled points
  by more than 0.04 luminance, peak 0.243. The
  [lit gallery](../../../main_project/tests/.checks/ph-lighting-rendered-range-b4fb4e33980541e7b98f7138eb5122a6/gallery-stock.png),
  [isolated control](../../../main_project/tests/.checks/ph-lighting-rendered-range-b4fb4e33980541e7b98f7138eb5122a6/gallery-without-far-light.png)
  and [stairs](../../../main_project/tests/.checks/ph-lighting-rendered-range-b4fb4e33980541e7b98f7138eb5122a6/stairs-stock.png)
  use the same geometry. Against the legacy 22 m/eight-light tuning, the
  gallery and stairs gained 306 and 276 brightened samples, zero darkened.
  This control uses today's distance selector with historical tuning.
- [Rendered walk](../../../main_project/tests/.checks/ph-lighting-rendered-walk-33850312801845499cd558a581691db6/walk-result.json) passed 51.
  A real enabled package set a cap of 24 and one shadow. Loose zero cleared
  the cap and preserved the shadow. 44 active at entry. Ordinary movement
  recorded 16 admissions, six departures and two shadow transfers after
  the initial sample. Draw interval median / p95 / max was 16.62 / 18.47 /
  26.10 ms across 489 intervals. These are live intervals with the observer
  and display pacing, separate from GPU durations.
- The [rendered held](../../../main_project/tests/.checks/ph-lighting-rendered-held-6bec612b98774d538814d5b5e1addc87/held-result.json) check passed 70. The opening had 44 fixed
  lights and zero shadow draws in stock. Enabling one and two shadow casters
  produced up to 13 and 44 shadow calls respectively during warmup. Check
  the first shadow frames as well as settled views.
- [headless selectors](../../../main_project/tests/.checks/ph-lighting-headless-selectors-187d2030fd3443faacff7c62e535eefd/selectors-result.json) passed 131, including independent shadow selection,
  an extreme integer cap without preallocation, zero and absent caps, ties,
  reversed inputs, distant jumps and malformed values. [headless invalid](../../../main_project/tests/.checks/ph-lighting-headless-invalid-c7e05602bf924764be01d19dc2ff44eb/invalid-result.json)
  passed six. A negative cap and a missing scenario reference blocked
  publication with separate diagnostics.
- [headless references](../../../main_project/tests/.checks/ph-lighting-headless-references-b9bede834880487685634aa8665fdf9c/references-result.json) passed 56. Enabled package A supplied an invalid flat
  selector and a separate missing scenario reference. DATA attributed both
  contributions, omitted only the requested files, rejected a stale omission
  ticket and rebuilt before entry. B's one shadow and 4 m clamp survived.
  The loose five-light limit superseded B's six. The live capped rig kept its bindings
  through 180° turns despite the inherited legacy view settings.
- Fresh process pairs passed in both modes. The [headless writer](../../../main_project/tests/.checks/ph-lighting-headless-restore-e0f28f0dd29e432887c33bfda50c6f00/writer-result.json)
  and [headless reader](../../../main_project/tests/.checks/ph-lighting-headless-restore-e0f28f0dd29e432887c33bfda50c6f00/reader-result.json) passed 51 and 38.
  The [rendered writer](../../../main_project/tests/.checks/ph-lighting-rendered-restore-f2b1716ee1514a9793cabcca0afd5f18/writer-result.json) and [rendered reader](../../../main_project/tests/.checks/ph-lighting-rendered-restore-f2b1716ee1514a9793cabcca0afd5f18/reader-result.json)
  passed 53 and 39. A replacement using 22 m and eight slots saved with
  Light active. A fresh process added and selected a custom profile with
  60 m reach, five lights, one shadow, 640 m depth and 0.46 ambient energy.
  The pose and spell survived. Returning to title released both lighting
  owners, the camera override and the MOVE subscription.
- [Stock launch](../../../main_project/tests/.runs/launch-audit-headless-9cc43cdaea5d44f8a64764f3b57eda04/stock-result.json)
  passed 11. The reviewed inventory matched 70 domains, 88 resources and
  39,743 records. Only the contents of one existing profile changed.

## GPU costs

The [production comparison](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/gpu-result.json) passed 183 checks.
Godot 4.7.2 official ed1daf0bf, Windows D3D12 Forward+, Intel UHD 630,
1152 × 648, 75° FOV, stock preset and no MSAA. Video paused by the user.
The held PH scene used the gallery arrival marker, seed material 0c followed
by 31 zero bytes, fixed camera and simulation hold. This process temporarily
disabled VSync and the frame cap. Four interleaved blocks per mode and view,
16 warmup frames and 48 completed measurements per block. Visible draw counts
were stable within each view, with zero shadow draws. Values are medians of
block medians for world viewport GPU time in ms, excluding UI. P95 is the
median of the four block p95s. These are measurements at three poses on
one device. Device clocks and other work can affect timing.

| View | Lights | Nearest 24 optimized | All, 4000 m ordinary shader | All, 512 m ordinary shader | Stock, 512 m optimized | Stock p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| [Gallery](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/gallery-stock.png) | 59 | 5.211 | 5.933 | 5.542 | 5.399 | 5.926 |
| [Stairs](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/stairs-stock.png) | 57 | 4.893 | 5.633 | 5.337 | 5.238 | 5.797 |
| [Fire](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/fire-stock.png) | 44 | 5.017 | 5.653 | 5.400 | 5.093 | 5.572 |

- The two existing GPU optimizations together saved 0.53 / 0.39 / 0.56 ms
  with all lights active. At 512 m the fixed shader matched every RGB pixel
  from the ordinary shader. Compared with the 4000 m control, 14 / 0 / 8
  pixels differed, peak channel differences 13 / 0 / 14 out of 255. The
  fitted depth plane was already in place before this change.
- The optional nearest-24 cap costs less by 0.19 / 0.35 / 0.08 ms but loses
  illumination in the [gallery](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/gallery-capped.png) and
  [stairs](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/stairs-capped.png). Full RGB comparisons show
  6,190 / 33,151 / 0 changed pixels. Both optimized modes use identical
  radii. The comparison isolates optional distance capping.
- The [earlier prototype](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-74cd377a4c3244cead364b78ee05c086/gpu-result.json)
  directly compared the old directional 24 with all lights in the same
  process, six blocks per mode. Gallery 5.296 → 5.411, stairs 5.159 → 5.251,
  fire 5.102 → 5.093 ms. Its different source choices explain why the old
  directional comparison and today's nearest-24 comparison measure different
  workloads. All three production stock captures matched the corresponding
  prototype all-light RGB images pixel for pixel. Against the former
  directional stock images, only the gallery changed, with a maximum channel
  difference of 3 out of 255. Avoid subtracting timings between processes.

## Evidence scope and handoff

The targeted selectors are in `main_project/tools/verify_ph_lighting.ps1`.
Each isolated run records the engine, source and classic input hashes,
fixtures, process exit, logs, checks and observations. Use the stage name and
mode from each report. Restore runs writer and reader in separate processes.
The initial selector fixture failed GDScript type inference. Explicit local
types fixed it before dependent tests. The passing stock, gallery and walk
observations predate the final cap optimization. It changes ranking work
only when a cap is set and preserves the distance order. Final costs checked
all IDs against the full oracle, including 24 and 48. The final package, save,
held and GPU cases also exercise the new code. The headless runner allows the
known Windows certificate store warning. No external data was changed.

[Retention record](../../../main_project/tests/.checks/ph-lighting-rendered-gpu-1c3ba2d6db1641df9e0695a022ddf192/retention.json) covers these 17 isolated lighting
roots. Verified 131 disposable user files against the recovery archive and
removed their redundant copies and 45 shader caches after process exit.
Kept the reports, 30 captures and compact inputs, about 11.8 MB before
the receipt. The [stock launcher](../../../main_project/tests/.runs/launch-audit-headless-9cc43cdaea5d44f8a64764f3b57eda04/direct-compaction.json)
compacted its own data. No builds were copied. Earlier experiments were
read only. Repository-wide storage was outside this work.

Changes under `main_project/` cover the profile JSON, AV and DATA
`dungeon_lighting.gd`, `input/view_cursor.gd`, the lighting authoring
contract and the cost, GPU, range, reference, view, walk and PH lighting
fixtures. IMP-035 and the PH review link here.

**Human retest.** Back down the banner gallery, turn away from the far torch
and look back. Check the far corners from the stairs, then cast Light and
watch it expire. Human review, full PH-20 continuation and PH-25, IMP-024,
IMP-035 and AV-004 joint acceptance remain open. Comprehensive qualification
and Windows debug/release exports are deferred awaiting explicit user
instruction and authorization.
