# Individual NPC poses and scenery/HUD submissions — 2026-12-07

## Scope and identity

The user authorized individual pose invalidation, redundant scenery submissions,
profiling the remaining presentation work, and worthwhile focused follow-up
repairs, with matched four/five-rat comparisons. Started **12:58:55 EST** on
clean HEAD `c0adedb013306ffd44981f38a63d0b0d99394125`. Applied implement-increment.
Completed **13:37:16 EST** for user review; implementation, focused checks,
matched comparisons, profiles and cleanup are delivered.
Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, complete
current adapters and real five-block Privateer's Hold. No gameplay tuning,
AI/animation frequency, resolution, image quality, DATA definitions, native code,
dependencies or SAVE schema changed. Classic/reference/base inputs remain
read-only. Changes remain uncommitted; no parent acceptance change.

## Implementation, ownership and lifetime

MOVE's `actor_placement.gd` maintains one current generation per registered body,
using the same construction/native reconstruction, position/yaw, clearance and
death boundaries as the existing aggregate presentation generation. Removal/tree
retirement releases the per-body entry. Its narrow `presentation_versions`
projection checks exact session/layout binding and direct-child registration;
the surrounding stamp includes current physical World3D identity plus the existing
LOC/content/activation and CORE readiness/safety/operation fences. The current
placement-parent transform also fences world-space snapshots, so parent movement
or rotation refreshes stationary peers. Direct-child
membership establishes the same physical world without repeating native space
lookups for every sleeping resident. Other controlled/custom compositions retain
fresh physical reads.

AV's `enemy_visuals.gd` compares these detached versions and refreshes only changed
poses through ordinary `sensory_poses` when the surrounding context is unchanged.
Binding/context transitions invalidate the whole snapshot. Before/after stamps
and the binding callback epoch still reject stale publication. Providers without
the optional method retain the existing batch/point path. Camera direction,
COMBAT timelines and animation/cue clocks remain live. MOVE retains current body
generations only; AV retains only the versions/poses needed by its current visual
bindings. They release on replacement, retry, retirement or invalidation. They
are derived runtime state, never saved processing history or AI observations.

`world_billboards.gd` uses binding/origin/culling events and current camera/up
inputs to decide which native submissions are needed. Independent anchors update
on binding/origin changes; visibility updates on binding/culling changes. Batch
transforms still follow each actual camera/up/origin/visibility change. An
unchanged view submits no equal transforms. Frame clocks still sample each draw
and submit changed image/custom data. Publication/rebatch/preset replacement
forces initial values on new native resources. Pending current visibility changes
release after submission; callbacks can enqueue newly unfinished changes for the
next draw, and retirement clears them. No cumulative history, update-rate setting
or public implementation choice is introduced.

Profiling also identified stock HUD label styling as useful additional work.
`minimal_hud_canvas.gd` now retains the last submitted colour/font/size/shadow
style per owned label and applies overrides only when that style changes.
Text, geometry, wrapping, current visibility, scales, profiles and fallback-font
selection still update through the existing presenter. Its small derived map
releases with the session canvas. Custom view factories and semantic notice
timing remain unchanged. No new mod selector or settings/persistence path is
introduced; existing DATA profiles and provider fallbacks remain authoritative.

## Presentation profile

Separate 20-second built-in profiler captures use the same five-rat running
course. Profiling adds substantial overhead; these diagnostic function timings
must not be treated as unprofiled FPS or added to the GPU/frame budget. Each
capture has about 1,200 physical updates; rendered-frame counts differ. Values
below are normalized per relevant callback or rendered frame.

| Diagnostic | Before | Final | Interpretation |
| --- | ---: | ---: | --- |
| MOVE physical pose constructions | 73,239 | 36,963 | About half as many across presentation and ordinary gameplay consumers |
| NPC animation advance, ms/physics callback | 0.707 | 0.599 | Stationary residents no longer rebuild physical snapshots when peers move |
| Whole HUD process, ms/draw | 0.391 | 0.221 | Measured additional label-submission repair |
| Label styling, ms/call | 0.186 | 0.018 | Repeated theme overrides removed |
| Scenery render across all consumers, ms/draw | 0.785 | 0.818 | No moving-camera speedup claimed; the unchanged-view path avoids redundant submissions |

The initial scenery transform cache raised moving-camera overhead, so it was
replaced with the owner-driven change checks above. An intermediate pose version
query also repeated native world/space reads; the final query uses validated body
parentage and a current World3D stamp. Intermediate profiles/identities are
retained as diagnostic experiments, not final qualification. First-person process
cost was about 0.13 ms/draw in this weapon-hidden course; no extra combat-owner
cache was added on that evidence. Weapon-drawn/mod-model costs are not inferred.

Baseline profile root `ph-population-rendered-f8dbac55d5734702926bc15b6bb8fa02`;
final profile root `ph-population-rendered-05f29a5c9556465588115f5b9216abaa`.
Intermediate roots are `ph-population-rendered-554dcdaf675e4addab57085a455ce5ce`
and `ph-population-rendered-1e50f05e5508496db31f172d8f4975ca`; the pre-parent-frame
capture is `ph-population-rendered-09b6934a6d1944cda5dbe2107d3e7f57`.
All pass their 76 course assertions; profile captures record actual completion,
function counts and debugger warnings/errors. Script warnings are distinguished
from runtime errors.

## Focused checks

| Boundary | Result | Scope/limit |
| --- | --- | --- |
| Existing visual directory/snapshot lifetime | 17 and 29 assertions per independent headless/rendered command | Existing recovery, scope/content/LOC/CORE fences, shape, yaw, death and removal |
| Individual pose refresh | 56 assertions per mode | Real MOVE/AV methods with controlled 35-body composition; five changed bodies refresh only five; independent live poses match; callbacks/context/parent-frame changes reject stale reuse; versions release with bodies |
| Scenery submissions | 65 headless /76 rendered assertions | Eleven exact held-image comparisons against previous unconditional native calculations; independent/batch, animation, camera basis/up, origin, culling, reveal, rebatch, preset, callbacks and retirement |
| HUD styling | 16 headless /21 rendered assertions | Native label states plus five exact held-image comparisons with previous style code; heading-only updates emit no redundant theme notification; changed scale/colour/font, non-ASCII fallback, wrapping, hiding/reveal match |

Scenery initial and restyled HUD captures were reviewed. An early test attempted
to reparent the MOVE owner, which correctly retires its registered bodies; a
second attempted a headless root-world replacement and hit an engine null-scenario
diagnostic. These unsupported fixture operations are retained in separate logs.
The maintained check uses the actual current-world stamp and supported owner
context transitions. Neither failed attempt is counted as passing. Final focused
commands contain no unexpected engine/script errors or leaks; the known root
certificate-store environment diagnostic remains.

## Measurement and remaining-gate ledger

Natural measurements use the established unprofiled 20-second running orbit,
three-second warmup, normal VSync/scheduling, 60 Hz physics, native display raster
and complete 34/35-resident composition. Demanding jobs run sequentially. The
user's exact room route, weapon attacks and sustained stairs are not reproduced
by this course. Final results and source/engine/classic/trace audit are retained
under `main_project/tests/.runs/ph-resident-presentation-dev/`.

| Pursuers | FPS before → final | Mean frame ms before → final | Whole physics ms before → final | Physics presentation ms before → final |
| --- | ---: | ---: | ---: | ---: |
| Four rats | 59.62 → 60.00 | 16.774 → 16.668 | 11.279 → 10.725 | 0.656 → 0.519 |
| Five rats | 58.46 → 58.54 | 17.107 → 17.081 | 12.236 → 12.258 | 0.651 → 0.546 |

Milliseconds are arithmetic means for the entire callback/scene, not each rat.
FPS is 1,000,000 /mean rendered inter-frame microseconds. Both final courses
sample about 1,200 physics updates and 1,200/1,170 draws; travel is about
70.6–70.9 m. The final five-rat script process mean is 2.299 ms versus baseline
2.417 ms; the main world GPU pass is 10.619 ms versus 10.575 ms. CPU/GPU overlap,
so these values must not be added as independent frame-time savings.

Four-rat before/final roots are
`ph-population-rendered-a16d4cd59d4b4b20a3a7e81b9c57a918` /
`ph-population-rendered-3cf4467bcf74491e9dbce4387d23fee5`.
Five-rat before/final roots are
`ph-population-rendered-9f1d1d5f068441f6b39d7d3fda7db9fd` /
`ph-population-rendered-109221fe9fa040f494b3b7f34aaecde1`.
Each passes 76 assertions with unchanged classic/effective source inputs.

**Mixed-result follow-up:** The initial five-rat after run measured 56.83 FPS
against 58.46 before, despite lower presentation CPU work. A bounded back-to-back
old/new repeat measured 58.25→59.53 FPS. The final parent-frame fence was then
added, relevant unit checks repeated, and the final profile, four/five-rat timing
and fixed-tick witness rerun on the exact final source. The final five-rat mean
is 58.54 FPS above. These results establish lower pose/presentation work, but
**do not establish a reliable overall five-rat FPS increase or sustained 60 FPS**.
The earlier task's 54.8 FPS is not used as this task's matched baseline.

The initial after roots are
`ph-population-rendered-925a0b24473944958000f31535f3876f` (four, 60.00 FPS) and
`ph-population-rendered-473b4efb17f1446da25175e80e2c35bd` (five, 56.83 FPS).
Repeat roots are `ph-population-rendered-dab7dcb6deba49d4a7e1e9b1ffbd88d3` (old)
and `ph-population-rendered-0220c36343f74756aa9949769cc0e595` (new). Original and
current comparison sources are preserved; exact current hashes were checked on
restoration before adding the documented parent-frame fence. No branch/worktree
switch or user-file discard was used for comparison.

The final five-rat witness
`ph-population-rendered-c105af901e254b0783fee1c4d6b4985e` passes 79 assertions,
matches the complete 720-tick gameplay/RNG and final activity hashes from
`ph-population-rendered-415db35a3a954dcab89c921456a65799`, and passes 25,200 native
sprite comparisons against independent fresh MOVE reads. The preceding witness
`ph-population-rendered-68a78f5d66fd4b87869d9cdbe22e11ab` also passes but is not
substituted for final-source qualification. The final five-rat room capture was
reviewed. Natural captures are not pixel-equivalent across independent runs;
fixed-tick/native and held-image oracles provide the corresponding comparisons.

`final-verification.json` checks final runtime/fixture/engine/classic identities,
snapshot hashes, restored comparison sources, focused logs and exact trace
equality. `final-roots.json` names all sixteen bounded owned runs, including
intermediate profiles and mixed-result repeats. Intermediate identities are
recorded as such rather than counted as current-source evidence.

All sixteen exact inactive owned roots were compacted/audited after their jobs
returned and ordinary engine/decoder inventory was empty. Removed 288 disposable
files /20,295,446 logical bytes; verified 176 recovery members and 378 retained
evidence hashes. Six cache-only development files /670,564 bytes were separately
classified and removed under exact containment/no-reparse checks. Forty-three
large JSON files (133,676,072 logical bytes) retain identical hashes and paths
under transparent NTFS compression; allocated savings were not measured.
Original/current source snapshots, failed fixture logs, intermediate profiles,
generated input archives and reviewed captures remain. No copied project, full
build or export was created/retained; earlier unrelated roots, real player storage
and external/reference/base inputs were excluded.

User playtest, sustained stair-crowd performance, other populations/hardware,
full native reconstruction and broad UI/AV/feature/project qualification, release
comparisons and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**. Existing supported native schemas and
owner-state boundaries remain; transient pose/submission/style state is rebuilt
from current owners. No IMP, PH row or milestone is marked complete.
