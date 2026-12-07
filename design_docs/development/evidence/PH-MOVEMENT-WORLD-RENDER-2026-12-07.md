# Movement admission and world shader specialization — 2026-12-07

## Scope and identity

The user authorized consolidating repeated movement checks, investigating world
rendering, implementing worthwhile fixes and repeating four/five-rat comparisons.
Started **13:53:26 EST** on clean HEAD
`4e62e6bb1812ff7c310275b18c033596a0616f0b`. Applied implement-increment.
Completed **14:34:00 EST** for user review, including focused verification,
matched measurements, rendering investigation and cleanup.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, complete
current adapters and real five-block Privateer's Hold. Changes remain uncommitted.
No AI/animation cadence, movement tuning, source geometry, resolution, image
quality, DATA definitions, native code, dependencies or SAVE schema changed.
Classic/reference/base inputs remained read-only. No parent acceptance change.

## Implementation and lifetime

MOVE `actor_placement.gd` validates current owner/session/body/layout, sequence
and source pose once at entry to `advance_actor`/`try_advance_actor`. The private
admitted probe executes the same native route, current actor/player occupancy
and bounds checks without repeating admission. Compact LOC facts retain their
pure-projection contract; legacy collaborator handoffs revalidate afterward.
Independent public probes always validate afresh. Provider callbacks, retry
rejection, real clearance changes and ordinary fallback/media handling remain.
No proof or physical result is cached across operations/callbacks. Diagnostics
share the existing recorder: public probe timing includes its admission, while
an internally admitted probe starts after the entry admission. Whole-phase and
external profiler timings provide the corresponding before/after comparison.

The profile exposed a separate redundant check: native capsule height 0.85 m is
returned as 0.8500000238, so the old exact comparison against definition value
0.85 requested standing-height restoration every active fragment. It recorded
5,656 clearance calls during the baseline profile. NPC `movement.gd` now compares
against the requested height's exact float32 representation. This removes no-op
volume checks without a fuzzy gameplay tolerance. Actual representable height
changes, including one-ULP differences and real shortening, still restore through
the same MOVE volume checks. Existing full-height/unfinished-work SAVE boundaries
remain; the complete fixed-tick physical/gameplay witness is unchanged.

World rendering inventory showed 365 opaque atlas meshes, one light, no shadow
passes and about 130–135 visible objects/draw calls at the sampled room views.
Loaded classic ArrayMesh geometry totals 9,263 triangles; loaded mesh counts
include hidden debug capsules, while that triangle count excludes PrimitiveMesh
debug geometry. The scene was not dominated by a large shadow configuration.

`replacement_instances.gd` now omits discard code only when the resolved palette
contains no binary-alpha bindings, for both Classic and Enhanced sampling.
`world_materials.gd` adds emission shader work only when the resolved surface
emission array has a nonzero contribution. Cache keys include the effective
alpha/emission requirements alongside existing filter/normal requirements.
Cutout thresholds, blended/mixed alpha, source UVs, images/mipmaps, nonzero
emission and normal maps remain. Data/context/preset preparation recomputes the
requirements, including modded content. No public implementation selector was
added. Material/texture ownership and existing graphics-resource cache lifetimes
remain; none of this derived graphics state enters native SAVE.

Godot documents that shader `discard` reduces the effectiveness of depth prepass;
an unused uniform branch still leaves that operation in the compiled shader.
This supports specializing genuinely opaque materials, with real output checks
and measurements determining this project's result. See
[Godot shading-language guidance](https://docs.godotengine.org/en/latest/tutorials/shaders/shader_reference/shading_language.html).
No shadow, lighting-quality, mesh-culling or resolution reduction was used.

## Matched measurements

The established unprofiled course runs for 20 seconds after three seconds warmup,
with normal scheduling/VSync, 60 Hz physics, native display raster, running input
and the complete 34/35-resident composition. Demanding jobs run sequentially.
Rendering inventory and image comparisons occur after the measured interval.

| Pursuers | FPS before → after | Whole physics ms before → after | NPC MOVE ms before → after | Main world GPU ms before → after |
| --- | ---: | ---: | ---: | ---: |
| Four rats | 60.03 → 60.00 | 10.752 → 10.357 | 3.079 → 2.671 | 10.337 → 9.688 |
| Five rats | 57.06 → 59.99 | 12.382 → 11.475 | 3.844 → 3.265 | 10.506 → 9.518 |

FPS uses 1,000,000 divided by mean rendered inter-frame microseconds; a short
window can round slightly above the nominal cap. Milliseconds are whole-scene/
phase means, not each rat. The sampled five-rat Engine FPS counter stayed at 60
through the initial after window. A focused final-source repeat measured
**60.00 FPS**, physics **11.700 ms**, NPC MOVE **3.471 ms**, world GPU **10.411 ms**.
Both new five-rat runs reach the cap in this course. GPU timing varies between
runs, so a fixed 1 ms saving from one shader change is not established. CPU/GPU
work overlaps, and nested profiler totals are not additive.

Complete-adapter preparation also remains comparable: DATA/menu preparation
17.163–17.176 s before and 17.215–17.221 s after; provider preparation within entry
3.591–3.626 s before and 3.574–3.628 s after. These observed startup ranges are not
budgets or confidence intervals. No new whole-catalog point-query work was added.

Baseline four/five roots:
`ph-population-rendered-0c43b7b2f72d4e69a7ac5be9b403fc7e` /
`ph-population-rendered-1d4994b5b01a45c693aaee9ae126e352`.
After roots:
`ph-population-rendered-9e5d2a78ab214d27b82907a9bf002ff6` /
`ph-population-rendered-d331cb82de804e57bf532d1ec1a24579`.
The five-rat repeat is
`ph-population-rendered-9c34bfc27cdf42c1b0e6ac1fc96838a5`.
Courses pass 76 assertions; the image-comparison run passes 77. Travel remains
about 70.9 m with about 1,200 physics updates per measured window.

Separate built-in profiler captures are diagnostic and substantially slower
than normal execution. Current-motion admission checks fall **17,422→5,981** over
approximately 1,200 physical updates. The redundant clearance function disappears
from the captured hot-path totals. NPC movement advance totals normalize to about
4.649→4.057 ms/update under profiling. Baseline/final profile roots are
`ph-population-rendered-a01785dc13414e138a5c3a234c7a3a21` /
`ph-population-rendered-393993bcdb2c4cad8f774ab5f943c07f`, both 76 assertions.
Neither profiled FPS nor nested call times substitute for natural measurements.

## Focused checks and remaining gates

| Boundary | Result | Limit |
| --- | --- | --- |
| Existing direct motion, fragment callbacks, current occupancy and pose invalidation | Independent headless/rendered commands: 26, 24, 17 and 56 assertions per mode | Existing real geometry kernels with controlled owners; maintained probe counter moved to the actual geometry boundary |
| Admission/height precision regression | `npc_motion_admission_cases.gd`, 21 assertions per mode | One admission/native probe, exact retry, stale rejection, legacy callback retirement, actual CapsuleShape3D precision and representable height differences |
| Shader specialization | `world_shader_specialization_cases.gd`, 40 headless /48 rendered assertions | Eight exact held-image comparisons: nearest/smooth opaque/cutout/blend plus emission and normal-map paths, including repeated/negative UVs |
| Real dungeon output | All 365 atlas materials temporarily use the previous shaders, then restore | 746,496 world-only pixels exactly match both reference and restored output; reviewed actual room image; test runs outside timing |
| Gameplay/state preservation | Final five-rat witness, 79 assertions | Complete 720-tick gameplay/RNG and final activity hashes equal baseline; 25,200 native sprite comparisons use independent live poses |

Witness before/after roots:
`ph-population-rendered-293a6fd4789b4b40ac2ef469f63ff1fe` /
`ph-population-rendered-b04d013fb2dd4228812338eb1204347c`.
Gameplay trace SHA-256:
`83CD464B81205CD032E1F814F458B5A738B28E8B70D381FFAFC052735EC4D68E`.
Activity SHA-256:
`F7E366CA6726BCEB5585B7AFC22371665E45A1323995DF78E8DCBD19B6A317EA`.

`main_project/tests/.runs/ph-move-render-dev/` retains original source snapshots,
commands, profiles, focused logs, source/engine/classic/input identities and
`final-verification.json`. Its audit verifies final current sources, baseline
snapshots against the initial HEAD, unchanged classic/effective inputs, legacy
shader fixture provenance, focused log hashes and exact gameplay/image equality.
Final commands contain no unexpected script/engine errors or leaks; the known
root-certificate-store environment diagnostic remains. No failed checks were
waived or assertions relaxed.

Nine exact inactive owned roots were compacted/audited after the jobs returned
and ordinary engine/decoder inventory was empty. Removed 159 disposable files /
10,729,900 logical bytes; verified 99 recovery members and 222 retained evidence
hashes. Fifteen cache-only development files /3,228,440 bytes were separately
classified and removed with exact containment/no-reparse checks. Twenty-five
large JSON files (81,885,055 logical bytes) retain identical hashes/paths under
transparent NTFS compression; allocated savings were not measured. Original
source snapshots, commands, profiles, input archives, logs and reviewed images
remain. No copied project, full build or export was created/retained. Earlier
unrelated roots, real player storage and external/reference/base data were excluded.

User playtest, sustained stair-crowd performance, other populations/hardware,
broader mod/content/render combinations, native multi-owner reconstruction,
comprehensive feature/project qualification, release comparisons and Windows
debug/release exports remain **deferred, awaiting explicit user instruction and
authorization**. These scoped results do not complete a parent IMP, PH row or
milestone, or guarantee 60 FPS in other encounters.
