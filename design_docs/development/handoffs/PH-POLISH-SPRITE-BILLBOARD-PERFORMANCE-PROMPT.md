# PH performance 6 — enemy sprite updates and GPU billboard orientation

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give EST times and an estimate, and use the repository's
implement-increment workflow. When the user issues this assignment,
**implement and measure cheaper enemy sprite updates, then evaluate moving
batched scenery orientation to the GPU** in ordinary Privateer's Hold play.
You may redesign presentation internals. Keep physics at **60 Hz**, all
residents, identical gameplay, animation timing, image quality and mod support.
Leave changes uncommitted for review.

## Start from the delivered code

Preparation observed clean HEAD `020d8e8`. Recheck status, history, interfaces
and fixture inputs. Preserve later work. Read the relevant sections of
[IMP-024](../tasks/IMP-024.md) and [IMP-020](../tasks/IMP-020.md),
[AV-001](../../design/systems/AV/AV-001.md), [AV-002](../../design/systems/AV/AV-002.md),
[approved GAD-01/02/03/07/10/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
[enemy presentation](../ENEMY_PRESENTATION_CONTRACT.md),
[world presentation](../../../main_project/scripts/av/WORLD_PRESENTATION.md),
[view composition](../../../main_project/scripts/av/VIEW_COMPOSITION.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md).

Preserve the first five changes and measure against their combined workload.

1. [Scheduling, f7bced8](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
   maintains ordered candidates, live per-consumer admission, wakes and due
   windows. AI eligibility cannot decide whether a sprite needs an update.
2. [Movement, 63e331f](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
   shares first-fragment facts under live checks. AV still reads committed
   MOVE poses, including stationary turns, shape and parent-frame changes.
3. [Sight and hearing, ec64fc7](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md)
   shares a visual ray within one observation. Keep sensing, acoustic fallback
   and gameplay visibility independent of rendering and culling.
4. [Validation, ad087e6](../evidence/PH-VALIDATION-POLICY-2026-12-12.md)
   reuses the ID matcher and gait bounds and streamlines activity checks.
   Preserve validated content, callbacks, fatigue and settlement.
5. [HUD, 020d8e8](../evidence/PH-HUD-UPDATES-2026-12-12.md) separates layout,
   input and content. Leave it active, with the same view targets, moving
   cues, live owner reads and normal draw cadence.

## Establish the baseline

Point 5's final unprofiled [natural run](../evidence/PH-HUD-UPDATES-2026-12-12.md#natural-frame-timing)
recorded 895 complete draw intervals, 44.76 FPS, 2.973 ms script process
per draw and 12.783 ms physics per tick. Its raw `natural-frames.json` under
`main_project/tests/.runs/ph-population-rendered-faec482ecd414b978cbf160cba0c6938`
shows enemy `visuals.render_usec` at **1.090 ms mean / 1.290 ms p95** and
zero modulation writes. `WorldTarget` GPU time averaged 12.138 ms for the
whole world. CPU and GPU timings can overlap.

The separate `main_project/tests/.runs/ph-hud-5/final-function-profile.json`
(SHA-256 prefix `50b9d2079da92927`) covered 371 draws and 1,201 ticks.
These figures divide total cost by draws, across all instances. Inclusive
times overlap. Keep the physics-side `enemy_visuals.advance` separate.

| Function | Calls per draw | Self / inclusive ms per draw |
| --- | ---: | ---: |
| `enemy_visuals.render` | 1 | 0.553 / 1.341 |
| `orientation` and `frame_index` combined | 45 each | 0.081 / 0.087 |
| `world_billboards.render` | 13 | 0.523 / 0.755 |
| `world_billboards.clock_frame` | 138 | 0.118 / 0.125 |

Recheck the current tree. Before production edits, smoke-test the command
below with `-SetupOnly` appended, capture the visual controls below and run
the command as written. Repeat the natural measurement after the retained
changes. Keep timing free of competing jobs, extra counters and profiling.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Match point 5's complete composition, flat 20-second running/look course,
45 bodies and sprites, five pursuing rats, all AI, DATA opening, zero gameplay
seed, cosmetic seed 241216, D3D12 Forward+, UHD 630, 1152 × 648, VSync on
and max FPS 0. Record any differences. For separate profiles, if available,
copy `profile.ps1` and `profile_listener.gd` from `ph-hud-5` into a fresh
sibling directory. Verify the interfaces and use
`-PopulationFocus frames-crowd -CrowdCount 5 -AIDetails -Label <label>`.
Never write into prior evidence.

## A. Reduce enemy sprite work first

Paths below start at `main_project/`. Trace `scripts/av/enemy_visuals.gd`
from `synchronize`, `advance` and `_poses` through `render`, with
`scripts/av/enemy_visual_resources.gd` and `scripts/av/view_camera.gd`.
The [existing pose and submission work](../evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md)
and [concealment repair](../evidence/PH-PERFORMANCE-HISTORY-2026-12-11.md)
already avoid many equal writes. Enemy Sprite3Ds already use fixed-Y
billboarding. CPU direction selects **which authored image** to show.

- Measure owner queries, state selection, geometry preparation and native
  writes separately for settled and moving views. Start with redundant
  overlay/transform work and per-actor preparation. A stationary actor can
  change direction as the camera moves, or change frame without moving.
  Preserve eight-sector ties, unequal sequence lengths, mirrored pivots,
  profile scale, sole height and overlay shape. Shared texture identity
  cannot prove the same size, pivot or mirror. Test a state change reusing
  an image and sector with different mirroring.
- Check the cost of inactive owner reads. For example,
  `scripts/magic/casting.gd::presentation` prepares a hands policy the
  enemy renderer never consumes. If worthwhile, use a narrow current owner
  projection. Preserve existing public callers, custom provider fallbacks,
  scope checks and live concealment on every draw. No direct private owner
  reads, cache of past eligibility or blanket sleeping/offscreen shortcut.
- Preserve pose versions and context fences, callback invalidation, action
  priority and precise owner timing for movement, attack, cast, bow, hurt,
  Blood Off, death omission and corpse handoff. Check Invisibility,
  Chameleon, native RGB, failed poses and immediate reveal. Keep cue delivery,
  audio, RNG and settled-interval advancement unchanged. Measure A in isolation.

## B. Evaluate GPU orientation for batched scenery

Trace `scripts/av/world_billboards.gd` through `scripts/loc/dungeon_assembly.gd`
and `scripts/move/interaction_targets.gd`. Independent sprites already face
the camera natively. The MultiMesh path submits transforms when the view
changes. A previous per-transform cache increased moving-camera overhead.
All 32 billboard profiles in `content/av/ph_geometry_scenery.json` are fixed-Y
cutouts with shadows off, 22 static. Count actual placements, paths, clock
samples and submissions separately. Profile counts alone do not tell us
how many transforms changed.

1. Remove worthwhile redundant CPU work first, including static-frame
   sampling or irrelevant view changes. Measure moving and held cameras.
2. If camera-facing transforms still cost significant CPU time, prototype
   a vertex shader for compatible batches. Compare it with the best CPU path
   on the same moving view. Retain the shader only if it preserves visual
   behavior and the CPU savings outweigh any extra GPU or setup cost.
   Document the measurements either way. No new player or mod toggle.
3. Preserve the actual display camera through child viewports and preview.
   Fixed-Y uses **camera position relative to each anchor**, projected onto
   the plane perpendicular to local world-up, with the current degenerate
   fallback. Full-camera facing uses the orthonormalized camera basis.
   Preserve rotated parents, origin shifts, pivot offsets, scale, depth,
   winding, filtering, alpha cutoff, texture-array frame selection and
   shadows. Provide conservative bounds for rotated quads. Culled instances
   must stay hidden even if the shader reconstructs the basis. Keep a correct
   existing path for incompatible cases, blended sorting and individual control.
4. Preserve the gated shared presentation clock, half-open frame boundaries,
   stable phases, synchronized groups and current frame on reveal, rebatch,
   preset or binding replacement. Retain pending visibility changes queued
   by callbacks. Preserve IDs, provenance, mod/loose precedence, atomic
   publication, required failure recovery and independent interaction targets.

## Focused checks and delivery

- Add small maintained checks before longer courses. Use separate headless
  and rendered processes with isolated storage and evidence roots. The
  SceneTree scripts `tests/enemy_concealment_presentation_cases.gd` and
  `tests/scenery_submission_cases.gd` are direct `--script` entry points.
  Use `tests/enemy_visual_revision_cases.gd` and
  `tests/enemy_pose_incremental_cases.gd` for affected bindings or poses.
  Verify real owner integration as well as controlled alternatives. Stop
  dependent checks on setup failure.
- For A, check each current native sprite against independent fresh poses
  and expected properties. `tests/enemy_visual_reference.gd` calls production
  direction/frame helpers and omits cast, bow and concealment. Add independent
  boundary expectations where needed. The following fixed 720-step comparison
  uses point 4's successful control. Point 5 changed only HUD runtime scripts.
  Recheck inputs and both retained hashes before reuse. If unavailable or
  invalidated, capture a new pre-edit control without `-BaselineRun`.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-two -BaselineRun main_project/tests/.runs/ph-population-headless-97c3bb0d7e1c467d86e8adcf7c83b2bd
```

  Require exact behavior and activity comparisons including RNG. Retained
  SHA-256 prefixes are `9cc68b3b36367da5` and `01cc2acf7ea9e4d7`.
- For B, preserve an independent CPU reference with the original material.
  The scenery test currently rewrites transforms on the same batch. Doing
  that under the new shader could test the shader against itself. Retain
  the original CPU assertions and compare effective geometry and held images
  on the new path. Include translation, rotation, pitch, changed up, offset
  pivots, edge-of-frustum culling, reveal, animation, pause, rebatch and both
  presets. Reuse the relevant `tests/world_presentation_cases.gd` raster
  checks. Inspect a matched, visibly populated PH view too.
  `-CompareWorldRendering` currently compares atlas materials only.
  Investigate pixel differences and retain the CPU path if parity fails.
  Keep shader compilation errors and missing or blank samples visible as
  failures. Headless checks alone cannot establish rendered equivalence.
- Record separate A and B deltas, per-draw calls and writes, script and
  enemy render time, viewport CPU/GPU, frame and physics mean/median/p95,
  quiet/due ticks, catch-up steps, FPS and variability. Check costs shifted
  to preparation, GPU or reveal. Do not infer a gain from one FPS reading.

Keep new derived state scoped to current AV consumers. Document validity,
ownership and release on replacement, retry or retirement. Reconstruct on
load without replay. Verify affected restore paths in a separate process
when bindings change. No SAVE fields, histories, gameplay changes, physics
experiments, AI staggering, new dependencies or edits to classic/reference
data. Use GDScript and project-owned shaders within existing boundaries.

Update [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), IMP-024 and
affected contracts. Provide a compact ledger with changed files, commands,
identities, comparisons, reviewed captures, limits and a player review route.
Reuse unaffected evidence. Clean only understood, inactive task-owned outputs.
No historical inventory, delegation, commit, push or branch change. Preparing
this prompt starts no implementation or tests. Prior acceptance stands.
Human review, PH, parent and joint gates including formal settled SAVE
preview remain open. Comprehensive verification, broad sweeps and Windows
exports remain **deferred, awaiting explicit user instruction and authorization**.
