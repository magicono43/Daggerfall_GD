# PH polish 03 — movement, perception, NPC motion and display

User-directed follow-up to the [first-Imp/map repair](PH-IMP-AUTOMAP-PERFORMANCE-2026-12-11.md):
improve the remaining player movement, perception, NPC movement and rendering
costs. Start: **2026-12-11 12:02:11 EST (UTC−05:00)**; initial estimate2–3 hours.
Completed: **12:55:53 EST**, elapsed **53 minutes42 seconds**.
Changes remain uncommitted. Parent/user acceptance and comprehensive/export gates
are unchanged. This is focused route/owner verification, not a project checkpoint.

## Implementation and ownership

Runtime edits in this pass: `scripts/av/view_composition.gd`,
`scripts/move/placement_authority.gd`, `scripts/loc/{dungeon_assembly,mechanisms}.gd`,
`scripts/npc/{enemy_construction,native_persistence,relevance,movement}.gd` and
`scripts/session/{session_lifecycle,m2_encounter_facts}.gd` under `main_project/`.
Maintained checks below cover those owners. `ph_imp_performance_cases.gd` records
natural defeat accurately; concealment/rat timing excludes disabled targets, and
the held stair/render probes explicitly request the now-optional preview pass.

| Boundary | Repair and preserved authority |
| --- | --- |
| MOVE player posture | Stock admission avoids an unused detached pose packet. Stationary source-mesh groups delegate directly to the ordinary posture query instead of checking initial volume twice. Current and intended full capsules are still checked independently at proposal and physical commitment. Moving sources and custom dispatch remain intact. |
| LOC spatial facts | Stock point reads use current view/environment metadata instead of broad readiness copies; a fresh view check rejects retirement during the environmental query. Water/area interpretation and detached outputs remain unchanged. |
| NPC roster / CORE | One synchronous stock roster read shares detached requester-context slot tables, current content and native publication scope. Every resident, operation phase, actor association, availability, defeat and banishment is still checked. Custom NPC/CORE/CHAR/DATA/native owners retain point dispatch. Small membership reads remain individual. |
| NPC relevance | Pruning uses an invocation-local membership set. No cadence, range, forced obligation or sleeping-resident rule changes. |
| NPC movement | The exact stock encounter-facts provider explicitly qualifies idle restriction queries. With no useful pursuit, pending contact/media or physical impulse, movement reads current restrictions without constructing unused route/media facts. Pursuit, forces, current CHAR/MAGIC/COMBAT restrictions and custom providers retain full dispatch. |
| LOC mechanism scope | Stock liveness reads current activation scope without copying the full entry packet. Prepared-only, retired and rejected custom geometry cannot provide a live scope. Door/motion/graph behavior remains unchanged. |
| AV display | The processed target applies the existing world color shader directly before first-person art. The separate world-only preview target renders only during held capture. The latest overlapping capture restores the original camera mask; disposal invalidates the group. Raster, shader algorithms, effects, art and overlay order remain unchanged. |

Temporary roster/context/member dictionaries end with their call. Native scope
facts are consumed only inside that read. The original preview mask exists only
until the latest capture finishes or the view is disposed. These introduce no
runtime history, SAVE field, migration, library, renderer or toolchain change.
DATA/MOD/loose definitions remain replaceable; no vanilla tuning is hardcoded.

Contracts: [posture](../../../main_project/scripts/move/POSTURE_SURFACES.md),
[relevance](../NPC_RELEVANCE_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md),
[LOC context](../../../main_project/scripts/loc/DUNGEON_CONTEXT.md),
[mechanisms](../../../main_project/scripts/loc/MECHANISMS.md),
[view](../../../main_project/scripts/av/VIEW_COMPOSITION.md),
[held preview](../M2_LOCAL_PRESENTATION_CONTRACT.md).

## Diagnosis and measurements

Baseline is this session's initial working tree, including the previous pass's
uncommitted map/contact/casting fixes, on HEAD
`578eee8e6adb461a03f15fb05eb0f676178c89c2`. The old source checkpoint is protected
input, not a current cleanup target. DEV output is
`main_project/tests/.runs/ph-system-performance-dev/`; original changed sources
are retained in its `before-source/`, with full runtime identities in route roots.

Built-in function profiles have large diagnostic overhead. Their FPS is not a
performance result. All three captures completed begin/end markers. Normalize
functions by their actual sensing updates:1,147 before,610 after MOVE/display,
2,740 after NPC preparation. `profile-comparison.json` retains calculations.

- Full sensory-roster work:0.844→0.406 ms/update. Individual sensory-current
  calls fell from75.76 to24.54/update. The 42-resident controlled owner check
  independently measured200 full reads: fresh60,983→39,174 µs, native
  78,059→41,059 µs. Rendered repeats measured60,853→38,923 and79,536→41,620 µs.
- Player current-capsule volume checks fell from about4 to2/update. The focused
  preparation check's1,000 interleaved operations measured56,277→45,655 µs
  headless and59,799→46,820 µs rendered. Whole player MOVE still costs several
  milliseconds; its normalized function profile did not show a large total gain.
- NPC motion profiled1.68→1.43 ms/update. The later capture has different combat
  outcomes and includes retreat, so this is supporting evidence, not a matched
  tactical benchmark. The small check directly proves skipped idle media work
  and fresh restrictions while force/pursuit retain full preparation.
- Mechanism scope consumed about0.37 ms/update through repeated broad readiness
  reads. The final narrow query is covered by exact/custom/retirement checks;
  no later function profile is claimed for that last delta.
- In the fresh hallway sample, combined color-target GPU time fell from
  1.169 to0.676 ms. Exact rendered comparison checks all seven color/sky cases
  against the original two-pass display. World3D remains the dominant GPU cost.

## Ordinary frame observations

Same Intel UHD630, D3D12 Forward+,1152×648 world raster, VSync on,60-FPS cap,
60-Hz physics, no mods/concealment;42 source residents and41 living after the
first rat. Daedric dagger is equipped through ordinary inventory. No graphics,
population, AI cadence or collision settings were lowered.

| Sample | Previous delivered fresh run | New fresh run | Final native-load run |
| --- | --- | --- | --- |
| Opening, armed FPS |59.47|58.69|Not sampled|
| Hallway FPS / p95 frame ms |24.44 /86.89|32.23 /43.02|35.58 /36.76|
| Close FPS / p95 frame ms |33.26 /40.00|44.74 /33.16|46.88 /34.41|
| Close observed seconds |10.40|2.66|11.48|
| Close mean physics ms |13.57|12.78|12.66|

The player was naturally defeated in each close comparison, so no full12-second
survival or final retreat is claimed. Native loading reuses the new fresh
post-rat checkpoint; it is not an identical combat replay. Timing affects
contacts, tactical choices and RNG consumption. These observed improvements do
not establish steady60 FPS. The final close run still measures roughly4.16 ms
player MOVE,2.79 sensing,1.16 NPC motion and13.77 ms summed viewport GPU time.
World rendering and required current owner/physical work remain material costs.

Frame calculation/data: `combined-fresh-measurements.json`,
`final-native-measurements.json`, `viewport-gpu-comparison.json`, `summarize.ps1`.
Disabled preview targets report zero current render time rather than reusing an
old asynchronous timestamp. The matching rat diagnostic receives the same fix;
its script was parse-checked, not used for a new rat journey.

## Focused verification and reuse

| Check | Result / evidence |
| --- | --- |
| `player_preparation_cases.gd`, independent headless/rendered |PASS28 each; exact motion traces, unchanged full-volume rejection, custom dispatch and stationary-source posture/attachment. DEV `stationary-posture2-headless` / `stationary-posture-rendered`. |
| `view_sky_gating_cases.gd`, independent headless/rendered |PASS33/60; all seven images exactly match, first-person separation, held/stale/overlapping capture, restored camera mask and disabled idle preview. DEV `view-fusion-*`. |
| `npc_query_scope_cases.gd`, independent headless/rendered |PASS49 each; ready/reconstruction/native scope parity, actual collision rays, exact spatial metadata, custom rejection, callback retirement and activation scope. DEV `scope-activation-*`. |
| `npc_roster_batch_cases.gd`, independent headless/rendered |PASS30 each;42 residents, fresh/native equality, content/session/requester/operation/death/banishment/unsafe/busy invalidation, detached read-only tables and custom CORE/DATA dispatch. DEV `npc-roster-final-*`. |
| `npc_fragment_context_cases.gd`, independent headless/rendered |PASS30 each; idle opt-in, live restriction change, pursuit/force media, malformed/retired providers and ordinary wet/hazard paths. DEV `npc-idle-*`. |
| Existing relevance/crowd/prepared queries, independent headless/rendered |PASS84/103/53 each; current scheduling obligations including casting, callback-invalidated crowd reads and2,000 interleaved actual native movement results. DEV `relevance2-*`, `crowd-*`, `prepared3-*`. |
| Actual enemy casting boundaries, headless |PASS45; `enemy-spellcasting-headless-d37f4faf8827450abadcdf5147999d5b`. Existing rendered casting observations remain applicable to unchanged payment/release mechanics; the rendered routes also contain actual Imp casts/releases. |
| New fresh ordinary Imp route, rendered |PASS27; `ph-hud-rendered-6919322a5ff24bc6bf75b9dfc21c9271`. Includes ordinary Daedric equip/rat defeat, native checkpoint writer and real Imp releases. |
| Separate-process new-checkpoint Imp route, rendered |PASS16; `ph-hud-rendered-c36eb8dffca548928dc41f31a9fda2c3`. Includes final activation query and actual casts/releases. |
| Separate-process new-checkpoint native reader, headless |PASS10; `ph-hud-headless-048ef965771648fdba7a9da47e47318a`. Rebuilds43,675 segments and retains688 saved earned segments by count. |
| Actual ordinary saved preview |Manifest and SHA-256 verify a current320×180 world-only PNG; inspected without weapon/HUD. DEV `fresh-stock-save-preview.{json,png}`. |
| Static review |Changed runtime/fixture inputs are recorded by launchers; `git diff --check` passes. Documentation links are checked separately. |

The final activation-only delta does not invalidate earlier MOVE, idle-query or
pixel-comparison observations: it changes no motion/capture inputs or algorithms.
Its two-mode scope tests and the final real native route cover that boundary.
Later edits only repair/add fixtures, diagnostics and documentation; they do not
invalidate either rendered route's runtime observations. Earlier map lookup,
occlusion, casting activity and actual paid concealment evidence from polish02
remain applicable to their unchanged owners. No older run is relabeled as
execution of a later build.

The headless image fixture predates only the final JSON report's `root` field.
Removing that reporting field exactly reproduces its recorded SHA-256; assertions
and runtime are unchanged. `focused-checks.json` records this verified reuse and
the actual16 independent small reports rather than requiring another game run.

Original failures remain retained. New stationary posture setup originally lacked
required pose/serial fields; one spatial fixture shadowed Godot's Environment
class; the first roster fixture mutated a read-only snapshot and used an invalid
association. The first grouped roster draft was slower and was replaced. The
existing relevance fixture lacked its required enemy-spell owner; the prepared
fixture redeclared an inherited movement field. The latter was then explicitly
initialized before the final `prepared3` runs. Assertions were preserved and an
actual committed-spell scheduling assertion was added.

Before-profile `ph-hud-rendered-0902943cda8540f1a94af4b46f99b800` failed the old
retreat assertion after natural defeat; the fixture now records defeat separately
and still rejects technical route/hold failures. MOVE/display profile
`ph-hud-rendered-d0014601f9354c0081bad5e3b2cda135` passed16 checks. Combined profile
`ph-hud-rendered-6b440445973f412ea41308b05fdf35c0` failed its required spell-release
assertion because it chose melee throughout, while completing the live retreat.
Those profiles provide diagnostic counts only. Subsequent ordinary fresh/native
courses passed with real releases; the failed casting observation was not waived.

## Review and remaining gates

Repeatable player check: enter Explore PH, equip a Daedric weapon, kill the first
rat, walk through the initial stairs/hallway, engage the first Imp, then retreat.
Compare the same camera/settings. Check ordinary walking/crouching, real enemy
casting/flight, earned automap disclosure and current world-only save previews.
Maintained course: `tools/review_ph_hud.ps1 -Mode rendered -Stage imp-combat`;
`-SourceRun <exact checkpoint root>` reuses post-rat setup.

Human feel review remains open. No comprehensive project/AI stress matrix,
Windows export or platform qualification was run. Those gates remain deferred,
awaiting explicit user instruction and authorization. Existing parent/joint and
milestone status is unchanged.

## Retention

All owned launchers/engines exited; ordinary process inspection found no active
Godot before cleanup. Only the exact9 roots in DEV `owned-roots.json` were
considered. Literal PowerShell paths, direct containment and no-reparse checks
guarded compaction of46 inactive runtime directories.63 unique settings/native
inputs were archived and independently checked by member length/SHA-256.

An empty-root null path was rejected after the completed DEV row, before any
mutation of that empty target. The remaining plan was corrected and completed;
`cleanup-partial.json`, the initial/final plans and `cleanup-result.json` retain
the interruption and exact outcomes. Final verification checked294 retained
evidence files /19,733,896 logical bytes before final audit metadata. Reports,
original failures, before sources, profiles, identity records and reviewed
captures remain. No copied project, full build or export was created.

The new fresh `6919322…/user` checkpoint stays directly usable for further PH
polish until a verified replacement supersedes it. The previous pass's24 roots,
real player storage, shared project caches, tools and classic/reference/base data
were untouched. Global storage and allocated bytes were not inventoried.
