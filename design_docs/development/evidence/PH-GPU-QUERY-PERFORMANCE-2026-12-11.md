# PH polish 04 — GPU diagnosis and remaining query costs

User-directed follow-up to [polish 03](PH-SYSTEM-PERFORMANCE-2026-12-11.md).
Start: **2026-12-11 13:34:13 EST (UTC−05:00)**; initial estimate 2–3 hours.
Profiling/repair pass completed: **2026-12-11 14:53:21 EST**; elapsed **1 hour 19 minutes 8 seconds**.
Baseline: `a4e4b31e70610f8b742150392a78dcf04568edf4`, initially clean.
Changes are uncommitted. This is focused PH/owner investigation and repair;
human review, parent/joint acceptance, comprehensive verification and Windows
exports remain deferred, awaiting explicit user instruction and authorization.

## Changes retained

| Boundary | Repair and preserved behavior |
| --- | --- |
| MOVE water policy | Cache only detached immutable stock DATA definitions, keyed by provider instance and content ticket. Actual foot, breath, water, bottom and pose reads remain fresh. Custom/derived providers retain individual queries even at an unchanged ticket. Unavailable publication rejects; matching scope retirement clears the cache. |
| NPC restored roster | Resolve the pure native publication fact once, then admit each currently associated native resident before requesting unused fresh-entry grant tables. Resident/operation/content/phase/defeat/banishment checks remain. Native admission and requester admission remain alternatives; custom owners retain ordinary dispatch. |
| LOC map rays | Stock same-call batches share layout admission, direct-space access and query allocation. Five stages preserve wall probes, receiving-floor probes, ordered selected rays and both offset witnesses, including early witness rejection. Every ray reads actual collision and every local hit reads the current source transform. Detached narrow hits omit unused ticket copies. Custom map scans keep their original point-query order. |
| AV display | When color reduction, vignette and dithering are all inactive, a small shader samples/clamps world RGB and forces alpha to one. This preserves sky pixels. Active effects and the on-demand world-only preview retain the full color shader. Target sizes and the display/capture graph are unchanged. |

These caches retain current content definitions only. Map requests/results and
native admission facts exist for one synchronous call. Latest scan diagnostics
replace previous values. No query/impact history, authorization cache, new SAVE
field, gameplay cadence, collision rule, perception rule or lighting change was
introduced. See the updated [map](../../../main_project/scripts/loc/AUTOMAP.md),
[movement](../../../main_project/scripts/move/POSTURE_SURFACES.md),
[NPC](../NPC_RELEVANCE_CONTRACT.md) and
[view](../../../main_project/scripts/av/VIEW_COMPOSITION.md) contracts.

## Measured savings

Measurements use Godot 4.7.2 `ed1daf0bf`, D3D12 Forward+, Intel UHD 630.
Ordinary PH uses 1152×648, VSync enabled, a 60-FPS cap, enhanced combat AI,
default empty mod profile, classic materials and inactive optional view effects.
Each demanding run was isolated from other engine/profiling jobs.

| Focused comparison | Ordinary / before | Prepared / after | Evidence limits |
| --- | ---: | ---: | --- |
| Water context, 200 reads, headless | 19.965 ms | 3.462 ms | Controlled current geometry and real registry/player capsule; exact context comparison |
| Water context, 200 reads, rendered | 20.383 ms | 3.321 ms | Independent command; actual PH water covered separately below |
| Restored NPC roster, 200 reads, headless | 78.539 ms point path | 31.854 ms batch path | 42 residents; previous polish-03 batch was approximately 41 ms |
| Restored NPC roster, 200 reads, rendered | 78.990 ms point path | 32.913 ms batch path | Fresh-entry batch remains approximately 40 ms; no new fresh-entry speedup claimed |
| Actual PH map queries, 640 rays per path | 28.094 ms | 9.027 ms | Held cave pose; 40 × 16-ray packets; exact hits and unchanged knowledge; not a complete discovery scan |
| Processed display GPU, ABBA blocks | 0.423 / 0.411 ms full shader | 0.296 / 0.282 ms passthrough | 24 unique captured GPU frames/block, same pose and exact pixels |

CPU query timings and GPU pass timings are separate measurements, not additive
frame-time/FPS predictions. The capped cave also cannot expose all spare capacity.

## Remaining GPU cost and discarded experiments

The new opt-in `imp-gpu` selection holds the actual gameplay pose under a scoped
CORE gate, warms rendering, reads GPU pass timestamps on the render thread and
returns results to the main thread. It restores materials and releases its gate.
Held frames are explicitly not ordinary gameplay FPS. Camera, actor position,
scope and restored/reference pixels are checked. Temporary controls are diagnostic
only; ordinary rendering is restored before the live encounter.

Original opaque-pass means at cave / hallway / room were approximately
**7.22 / 7.68 / 7.13 ms**. The corresponding visible world draw counts were
59 / 141 / 32, despite similar opaque GPU cost. The loaded inventory was 406 mesh
instances, 9,263 triangles, 178 unique meshes, 365 opaque atlas materials, one
world shader and one light, with no shadow lights. This does not establish a
draw-count or triangle-count bottleneck.

At one held cave pose, the original/reference/restored opaque means were
7.41 / 7.16 / 7.08 ms. Gray albedo with ordinary lighting cost 5.65 ms;
textured unshaded cost 1.307 ms; gray unshaded cost 1.137 ms. The large difference
points to lit forward shading on this GPU. Those visual changes were not kept.
Moving atlas metadata reads to flat vertex varyings and replacing fragment
`textureSize` with a uniform each preserved the checked pixels but produced
inconsistent GPU timings across poses/repeats. Both production experiments were
fully removed. `replacement_instances.gd` and `world_atlas_reference.gd` match HEAD.

GPU intervals are differences between consecutive captured markers; the opaque
marker begins the pass, rather than ending it. Interpretation was checked against
[Godot 4.7.2's Forward+ implementation](https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp).
No engine code was copied. Raw timestamps and interval summaries remain below.

## Live route and spike limits

Both final ordinary commands loaded the same separate-process post-rat native
checkpoint, with the Daedric dagger already equipped, through stock Load Game.
The checkpoint is the protected input
`ph-hud-rendered-6919322a5ff24bc6bf75b9dfc21c9271`; it is not a cleanup target.
It contains 42 source actors / 41 living and 688 earned map segments. The equipped
weapon uses the stock inventory path. No teleport, invulnerability or resident
disabling was introduced to shorten this route.
Scripted navigation/input is identified in travel samples.

| Live observation | Baseline runtime | Candidate runtime |
| --- | ---: | ---: |
| Cave-to-Imp travel, approximately 23.65 s | 55.37 FPS; p95 29.77 ms | 56.78 FPS; p95 25.74 ms |
| Hallway, approximately 5.97 s | 37.70 FPS; p95 35.83 ms | 39.40 FPS; p95 35.90 ms |
| Hallway physics per tick | 13.02 ms | 12.81 ms |
| Hallway MOVE / sensing per tick | 4.48 / 2.66 ms | 4.10 / 2.53 ms |

The baseline command **failed** its real-spell-release and successful live-retreat
assertions: the Imp released no spells and the nondefeated player could not finish
retreat. Its completed travel samples are retained as observations, not a passing
integration run. The candidate passed all **16** assertions and observed three
real hallway releases. Its close encounter ended in actual player defeat after
3.28 s, versus the baseline's approximately 12 s living sample. The 55.77 versus
45.23 FPS fight averages are therefore not an equivalent combat speedup claim.
Natural attack/physical outcomes were preserved; no assertion was weakened.

Detailed trace initially serialized large phase JSON between samples. That DEV
work manufactured catch-up physics in the next sample. Writes now occur only
after every live sample. The two final commands above use the same corrected
fixture. Earlier boundary maxima are not product hitch evidence. A temporary
exchange of only this pass's five changed production files provided the baseline;
candidate hashes were verified after restoration, with no external edits found.

Clean candidate maxima were 51.85 ms in travel, 49.30 ms in the hallway,
38.12 ms entering the room and 31.29 ms engaged. Slow frames included two or
three physics ticks, rather than only one exceptionally expensive render.
Latest map scans averaged 4.83 ms in travel and 5.67 ms in the hallway; the hallway
maximum scan was 6.66 ms. A hallway MAGIC interval reached 13.97 ms. That phase
contains release/flight/impact and exact actor settlement; the trace does not
identify one inner method as its cause. It remains a specific follow-up lead,
not a repaired or proven recurring per-frame leak. NPC motion and spell decisions
also remain measurable costs. Specialization counters increased from 33 to 69
during travel but remained at 69 throughout hallway/room samples; surface/canvas/
mesh/draw compilation counters were stable. Hallway loss is not explained by
continuous shader compilation.

## Focused verification and evidence identities

All paths in this section are below `main_project/tests/.runs/`.
`ph-gpu-query-performance-dev` retains command scripts, source snapshots,
process/engine logs, summaries, source hashes and the compact coverage record.

| Check | Result / identity |
| --- | --- |
| `player_water_policy_cases.gd`, independent headless/rendered | 19 / 19 pass; exact dry/wet, standing/crouched, swimming, fresh geometry, detached results, content/provider changes, custom rejection and retirement |
| `automap_prepared_queries_cases.gd`, independent headless/rendered | 27 / 27 pass; actual native rays/misses/exclusions/transforms, stale/invalid rejection, closed/open occlusion, exact earned IDs/order/survey, custom point dispatch; final headless read-only-response case also 27 pass |
| Existing `npc_roster_batch_cases.gd`, independent headless/rendered | 30 / 30 pass; fresh/native membership, custom owners and current invalidation |
| `view_sky_gating_cases.gd`, independent headless/rendered | 33 / 60 pass; seven exact-pixel configurations, sky exclusion, overlays, overlapping capture and retirement |
| Real water `basic`, headless | 65 pass; `magic-water-headless-bd89baac133c4ad782751691127cba3c` |
| Final held GPU plus live Imp integration | 28 pass; `ph-hud-rendered-97ae535e5bce478a897e7ffc4996f5a6` |
| Final unprofiled detailed candidate | 16 pass; `ph-hud-rendered-3b77a8610640493a85e6a84aad0a8693` |
| Matched restored baseline | Failed as described above; `ph-hud-rendered-6dd20abc5a0b465cb46b3c5124fca53b` |
| Current expanded shader headless check | 56 pass; construction/selection only, not rendered transparency proof |
| Opaque renderer recovery after the driver failure below | Selected `nearest-0`, 7 pass; final PH GPU/live runs also pass |

Earlier original GPU baseline: `ph-hud-rendered-46069055f8b84488833153a11297ec64`.
Discarded metadata experiment: `ph-hud-rendered-5ef15196d75f48d3b06cab95de7fd5c7`.
Discarded texture-size experiment/lighting controls:
`ph-hud-rendered-8aafb115eec54c59a10055029215b330`.
First detailed candidate with between-sample writes:
`ph-hud-rendered-27457061302243f0b871d5e8c7b132f9` (16 pass, boundary timing limited).
Original GPU setup failure:
`ph-hud-rendered-feba574b2e5e4ae2a460480a8afcee93` (wrong DEV gate-release signature,
fixed before subsequent runs; no valid completed GPU profile claimed).
The initial map fixture's typed-array invocation errors were corrected before
comparison; original failure logs remain. Passing evidence is reused only for
unchanged covered behavior; documentation does not invalidate runtime results.

**Unresolved rendered shader case:** The new mixed-cutout/blend case reproduces
D3D12 buffer/readback failure `0x887a0005` on this Intel GPU with the unchanged
production world shader. An initial full check timed out and its owned child was
terminated; an isolated `mixed-nearest` command exits with failed readback rather
than hanging. Original homogeneous shader cases passed before adding this edge
case; that does not qualify mixed transparency. Both failure logs remain under
the DEV root. No renderer/backend switch, lighting reduction or deletion of the
failing assertion masks it. Stock PH's captured atlas materials were all opaque.
Further isolation/repair of mixed transparency and the substantial remaining lit
GPU cost is pending; no all-material or platform-readiness claim is made.

## Review and retention

Repeatable player check: Explore PH at the same view settings, equip a Daedric
weapon, defeat the opening rat, then walk to the first Imp hallway, enter its room
and allow actual ranged/melee engagement. Compare cave/hall feel and momentary
spell-impact hitches. Optional map/view effects and actual player settings should
be recorded when comparing machines. An automated repeat can use
`review_ph_hud.ps1 -Mode rendered -Stage imp-combat -DetailedTimings -SourceRun`
with the protected checkpoint above. `imp-gpu` additionally requires a visual
remote-profiler connection; its held samples are diagnostic.

Exact current-task roots, checked recoverable input archives and retained-file
hashes are recorded in the DEV root's `owned-roots.json`, `cleanup-plan.json`,
`cleanup-result.json` and `retention-verification.json`. Original source input,
user storage and older evidence roots remain protected. No copied project,
export or installed tool was created; broader historical storage is unmeasured.

Final retention verification: 10 exact roots, 48 disposable runtime directories
removed, 101 archived input entries independently hash-verified and 392 retained
files / 98,097,527 logical bytes before separate retention metadata. All retained
hashes passed. The final route manifest's 630 current code/content/native/fixture
inputs and engine hash match the reviewed working files. Fifteen new/affected
local documentation links and Git's whitespace check pass. No engine process
remains.
