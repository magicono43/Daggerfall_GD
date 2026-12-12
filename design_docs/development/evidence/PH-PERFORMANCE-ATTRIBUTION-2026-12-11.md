# PH performance attribution — 2026-12-11

**Implemented follow-up:** The user subsequently authorized actor/body preparation
and automap refactors. [Separate impact measurements and coverage](PH-PREPARATION-AUTOMAP-2026-12-11.md)
show a modest sensing saving and clearer map improvement; the diagnostic's
1.256-ms saving is not a fully recoverable optimization budget. The dated
observations and diagnostic-only scope below retain their original identity.

Started **6:55:01 PM EST (UTC−05:00)** on clean HEAD `0654b25` (Work82).
Completed **7:25:08 PM EST**, approximately 30.1 minutes elapsed.
Initial estimate 45–75 minutes. The user requested identifying the specific
post-baseline work with the best optimization/refactoring payoff. This continues
the [PH polish assignment](../handoffs/PH-POLISH-INVISIBILITY-PERFORMANCE-PROMPT.md)
and [history investigation](PH-PERFORMANCE-HISTORY-2026-12-11.md).

This pass delivers measured attribution, a maintained diagnostic control and
profiler fixture repairs. Shipping AI, gameplay tuning, resident population,
renderer and SAVE schemas are unchanged. No comprehensive matrix or export ran.
Changes remain uncommitted for user review.

## Main finding and priorities

The strongest first target is the common update chain around nearby enemies:
perception/geometry queries, current-owner admission, idle movement preparation,
melee cadence and tactical availability. The current five-rat course normally
updates another two or three nonpursuing actors. A diagnostic that filters only
those downstream idle updates saves **1.256 ms per physics tick**, retaining all
45 bodies/sprites and the normal complete relevance band/probe pass.

| Priority | Measured scope | Concrete deep-dive/refactor target |
| --- | --- | --- |
|1 |Extra nearby downstream AI: 1.256 ms/tick in the normal-versus-control comparison |Consolidate current NPC/CHAR/LOC reads within qualified pure operations; shorten idle preparation while preserving sensing, eligibility, callbacks and unfinished work. Start at `sensing.advance/_observe_pair`, `movement._advance_actor/_fragment_context` and COMBAT admission. |
|2 |Automap: 0.657 ms/tick unprofiled;0.797 ms/tick in the matched function capture, absent at the old baseline |Survey candidate/index work, especially `automap_index.hit_segment/leaf_candidates` and `dungeon_assembly.automap_query_batch`. Preserve ordered visibility witnesses and knowledge publication. |
|3 |Player physics:profiled 2.823→3.403 ms/tick, about+0.581 ms |The utility/traversal branch at the start of `ground_coordinator._advance`, traversal inspection, repeated ground context and pre/post-move water queries. Share preparation only where current geometry and callback fences permit it. |
|4 |NPC AV update:profiled 0.588→1.180 ms/tick; creature audio accounts for 0.418 ms/tick |`enemy_visuals.advance/_advance_audio` updates 41 audio instances each tick. Reduce repeated current target/attack/pose reads and unnecessary idle preparation while retaining cue timing and current appearance. |
|5 |NPC tactics:0.368 ms/tick unprofiled,0.412 profiled;0.225 remains in the filtered control |The shared coordinator's roster/availability work, including the nearby Archer's empty tactical path. Rats/bats already skip spell selection. Preserve actual cast/bow timing and required owner checks. |

These are observed workloads, not promised removable budgets. The AI control is
an upper bound on work to investigate, not permission to stop sensing nearby
actors. Its saved tactical time is already part of priority1; do not add it again.
Profiled rows include instrumentation overhead and parent/child overlap.

The ground motor itself is a weaker regression lead: the matched
`npc_kinematic_motor.segment` cost is 0.741→0.724 ms/tick. Enhanced movement
`_tactic` is 0.03288→0.03286 ms/tick. Every scheduled bat movement result in the
ordinary course is `pursuit_stopped`, before the air-detour branch. This is no
evidence of expensive flight avoidance in this particular course. It does not
qualify a bat negotiating headers or an Imp battle with repeated spell releases.

## Normal versus idle-AI control

Same Godot 4.7.2 `ed1daf0bf`, Intel UHD 630, D3D12 Forward+, 1152×648,
VSync 1, 60-Hz physics, production `max_fps=0`, fixed fixture seed and ordinary
running input. One demanding job ran at a time; no function profiler attached.
The authored course measures 20 seconds after warmup. Actual steering/contact
events can vary with render scheduling; these are matched courses, not identical
per-tick physical traces. CPU and GPU run concurrently.

| Observation |Normal production schedule |Diagnostic focus control |
| --- | ---: | ---: |
|Mean FPS |16.30 |32.52 |
|Mean/median frame |61.348/60.581 ms |30.753/31.828 ms |
|95th percentile frame |88.708 ms |42.615 ms |
|Mean physics |14.839 ms |13.583 ms |
|Sensing |3.755 ms |3.262 ms |
|NPC movement |3.741 ms |3.332 ms |
|NPC melee |1.422 ms |1.252 ms |
|NPC tactical coordinator |0.368 ms |0.225 ms |
|Player motion |3.060 ms |3.029 ms |
|NPC presentation update |1.031 ms |1.026 ms |
|Automap |0.657 ms |0.649 ms |
|World GPU |11.895 ms |12.073 ms |
|Live residents/bodies/sprites |45/45/45 |45/45/45 |
|Scheduled actors |7–8 |5 |
|Rendered frames /physics ticks |325/1202 |650/1201 |
|Travel |71.004 m |70.945 m |

All five intended rats remain pursuing for every observed tick. The control
excludes 2–3 idle actors but retains their collision, rendering, audio, owner
identity and the complete normal relevance classification/probe work. Unchanged
GPU/presentation costs support attributing the saving to downstream AI work.
The sharp FPS change reflects physics catch-up; it does not mean each skipped
actor consumes8 FPS. The control still falls well short of the old 60-FPS result.

Normal root: `ph-population-rendered-a0e9d6d9329147aca5df5579d8b069ff`,82 assertions.
Control: `ph-population-rendered-b21f54539d314706a038cd09ec7cc744`,84 assertions.
These remain under `main_project/tests/.runs/`.

## Matched historical function comparison

The actual last optimization revision `74c8c48` and current Work82 run the same
five-rat course independently with the same script-profiler settings. Historical
composition is35 residents /5 scheduled; current is45 /7–8. This identifies code
and frequency growth in the real compositions; it does not isolate every commit
or distinguish all population effects from per-call code changes.

| Workflow, profiled inclusive ms per physics tick |`74c8c48` |Current |Change |
| --- | ---: | ---: | ---: |
|NPC sensing |3.446 |4.213 |+0.767 |
|NPC movement |3.622 |4.259 |+0.637 |
|NPC melee |1.142 |1.655 |+0.513 |
|Player physics |2.823 |3.403 |+0.581 |
|NPC animation/audio update |0.588 |1.180 |+0.591 |
|Automap |Absent |0.797 |New work |
|NPC tactical coordinator |Absent |0.412 |New work |

The call-frequency evidence is particularly useful:

- `_observe_pair` and `_fragment_context` run 5→7.163 times per tick. Observation
  geometry rises 0.613→0.907 ms/tick; movement fragment preparation 0.967→1.321.
- LOC `_sensory_path` runs 9.599→14.070 times per tick, and `_view` 82.053→112.035.
- CHAR `encounter_capabilities` runs 53.859→72.370 times per tick. The new
  `qualified_magic_sources` check itself is only 0.053 ms/tick in this capture.
- Current creature `_advance_audio` runs 41 times each tick; it was absent from
  this baseline. Its 0.418-ms inclusive cost is inside the 1.180-ms AV update.
- Traversal water context is queried twice per player step, 0.199 ms/tick total.
  `traversal_motor.inspect` is 0.144 ms/tick and includes part of that work.
- Effective timed-source/status consumers are measurable but much smaller than
  the whole AI pipeline. They are not evidence of spell selection by ordinary rats.

The new `_sensory_roster_current` helper replaces older roster code; its apparent
“zero→nonzero” row is not a wholly new cost. Coroutine suspended time, anonymous
lambdas, native child rows and unresolved/zero rows are excluded from the ranked
comparison. Inclusive parent/child times must never be added. Normal frame-rate
claims use the unprofiled runs above, not the heavily instrumented captures.

Useful next implementation is a small proof-preserving preparation refactor at
one of those call chains, then the same normal course. Avoid a general frame-wide
cache:combat, effects, physical commitment, mod/formula handoffs and retirement
can invalidate current facts. A cache surviving those boundaries would change
correctness even if it looks fast. The prior spatial index, native height fix,
shared sensing preparation and individual pose versions remain intact.

## Diagnostic interfaces, lifetime and integrity

The maintained launcher accepts `-CrowdAIControl all|pursuers` and `-SetupOnly`
only for the flat `frames-crowd` fixture. Default `all` retains production behavior.
Before live binding, the diagnostic replaces only the relevance object with a
test subclass. At the measured course it identifies the authored rats through
their original source records. `scheduled()` filters ordinary idle entries but
preserves the stock `_forced()` result: pending wakes, current pursuits, impulses,
unfinished movement, COMBAT and tactical obligations. Full resident/band/probe
processing remains. This is not a new production setting or a proposed AI policy.

The subclass's focus directory exists only for that fixture scope, is consumed
only by diagnostic scheduling and releases on `retire()`. It adds no owner fact,
SAVE field, receipt history or public authority. `ph_ai_cost_control_cases.gd`
passes 12 focused cases for default behavior, each forced-work source, completion,
residency preservation, ordinary schedule immutability and retirement. Actual
headless setup passes 54 checks; the actual rendered control passes 84.

The earlier 512-row capture omitted part of the function inventory. Attempts to
include thousands of native child signatures overflowed Godot's debugger queue;
some lacked the final total/end packet. Their game courses passed but their
captures are invalid for attribution. Original logs/data remain. The development
listener now accepts an 8-MiB packet; the maintained fixture uses 2048 profiler rows
without native child tracing. Both final captures have begin/end/total packets
and zero dropped-message events. The helper rejects incomplete/dropped captures.
The selected hot script functions are present; this is no claim that every cold
or native engine function has been exhaustively measured.

Historical resource/class preparation and a setup-only smoke preceded profiling.
Native sources match current before DLL reuse. Six historical content files match
their original pinned CRLF SHA256 values exactly; no source pin was relaxed.
Historical-only changes are launcher identity, setup selection, resident-count
expectations, scheduled-ID observations and profiler options. Gameplay code and
data stay at `74c8c48`; classic/reference/base inputs remain read-only.

All owned engines/listeners/launchers exited. Cleanup removed the copied historical
project and its reproducible Git ZIP, preserved 60 historical evidence files and
archived unique runtime inputs before deleting caches/payload directories. An
independent check verified 12 input archives /122 members and nine exact current
fixture hashes for the accepted profile and normal/control runs. The 10 exact run
roots plus this development root retain about 123.7 MB logical before final small
records. No full copied project/export remains. Global/allocated storage was not
measured; prior run roots remained protected. Exact plans and results are in
`{owned-roots,cleanup-plan,cleanup-result,retention-verification}.json` under the
development root.

## Coverage and reproducibility

Development root: `main_project/tests/.runs/ph-cost-attribution-dev/`.
`profile-delta.json`, raw captures, `reused-actor-costs.json`, source identities and
normal/control summaries retain the numeric evidence. Historical reports relocate
to `historical-evidence/74c8c48/<root>` when the copied project is removed.

| Check |Root or development label |Result |
| --- | --- | --- |
|Historical setup |`ph-population-headless-82df1e9effe042fc92b02fc7edb3a344` |52 passed |
|Historical script profile |`ph-population-rendered-d2d40a5ac14844bf811f24a6eca98c7b`, `baseline-five-scripts` |77 game checks; capture valid |
|Current script profile |`ph-population-rendered-e9cc3b47a5e0416e8b035270a2a3c7c8`, `current-five-scripts` |82 game checks; capture valid |
|Controlled setup |`ph-population-headless-bd2de4ff6eb946a99f1a5448b24834b5` |54 passed |
|Diagnostic forced-work boundary |`control-boundary-headless` |12 passed |
|Normal/control actual rendered courses |`a0e9d6d...` /`b21f5453...`, full roots above |82/84 passed |

Commands use `tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd
-CrowdCount 5 -ProductionFramePacing -AIDetails`, adding `-CrowdAIControl pursuers`
for the diagnostic. Smoke uses `-Mode headless -SetupOnly`. The development
`profile.ps1` starts a loopback-only capture listener and supplies `-ProfilePort`;
historical execution uses its recorded isolated project. Direct small coverage:
Godot `--headless --path main_project --script res://tests/ph_ai_cost_control_cases.gd`.

Runtime owner source is unchanged in this pass. Prior paid-concealment, actual
first-Imp, native restore, geometry and effect observations retain their original
identities/limits; they are not described as new executions. The ordinary default
rendered course independently verifies that the added diagnostic path is opt-in.
Human feel review and existing PH/parent/joint gates remain open. Comprehensive
verification, broader performance/platform sweeps and Windows exports remain
deferred awaiting explicit user instruction and authorization.

Changed implementation files are the
[crowd diagnostic](../../../main_project/tests/ph_pursuit_crowd_cases.gd),
[frame profiler configuration](../../../main_project/tests/ph_rat_frame_cases.gd),
[forced-work test](../../../main_project/tests/ph_ai_cost_control_cases.gd) and
[population launcher](../../../main_project/tools/verify_ph_population.ps1).
This ledger, the [PH progress record](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
[IMP-024](../tasks/IMP-024.md) and
[history follow-up](PH-PERFORMANCE-HISTORY-2026-12-11.md) record the scope and limits.
