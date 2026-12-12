# PH runtime design investigation — 2026-12-11

**Implementation follow-up:** The user selected current runtime reads and melee
waiting paths before a 50-Hz change. Their implementation, separate 60-Hz stages,
return control and remaining limits are recorded in the
[focused follow-up](PH-RUNTIME-READS-WAITING-2026-12-11.md). The findings below
retain their original diagnostic scope; production remains at 60 Hz.

Started **8:55:23 PM EST (UTC−05:00)** on clean `70b68f3` (Work84).
Initial estimate: 35–60 minutes. The user requested a concrete design diagnosis,
comparison with DFU, and an assessment of whether Godot can support the intended
behavior on the current machine. This follows the
[preparation/map refactor](PH-PREPARATION-AUTOMAP-2026-12-11.md) and
[cost attribution](PH-PERFORMANCE-ATTRIBUTION-2026-12-11.md).
Completed **9:20:58 PM EST**, approximately 25.6 minutes elapsed.
The return control confirms the rate sensitivity; retention is recorded below.

## Finding

The evidence points first to **expensive repeated runtime state access and
excessive fixed-update workload**, rather than a demonstrated Godot population
or physics ceiling. The recreation often accesses live simulation facts through
the same kind of dictionary/request/eligibility machinery used for external
operations. Narrow decisions therefore recheck multiple owners and reconstruct
projections, even when no consequential decision is due. Sleeping residents also
retain significant per-tick admission/status/presentation work.

Godot/GDScript costs and the integrated GPU still matter. This diagnosis does not
prove that a proposed redesign will achieve 60 FPS, or that all engine/native
overhead is negligible. It establishes specific implementation patterns to
replace and a measured rate sensitivity. No production setting, gameplay rule,
owner interface, renderer or language was changed in this investigation.

## Concrete source and cost evidence

The retained accepted script capture is
`ph-preparation-map-dev/final-preparation-map-five-function-profile.json`, 1203
physics ticks, with begin/end/total and no dropped-message events. It is from
before the stock-only custom-collision guard; that guard does not change the
stock NPC/player/scheduling paths examined here. Work84 commits the delivered
refactor. These are reused observations under their actual source identity.

| Current pattern | Observed cost/frequency | Why the design matters |
| --- | --- | --- |
| NPC subset/roster admission | 0.741 ms inclusive/tick, 4.03 helper calls | Repeated content, association, requester/native and projection work around stable resident bindings |
| CHAR encounter capabilities | 72.23 reads/tick, 0.666 ms inclusive | A small active group still causes many current-state queries across resident scheduling and actor phases |
| LOC current view | 103.34 reads/tick, 0.661 ms inclusive | Repeated nested-ticket comparisons, content/readiness and CORE layout qualification for the same loaded layout |
| Relevance classification | 1.219 ms inclusive/tick | All 44 applicable residents check band cadence; nonforced actors read CHAR status even when band/probe work is not due |
| Required-work collection | `_forced` 6 times/tick, 0.266 ms inclusive | Five schedule consumers recalculate pursuit and unfinished-owner sets instead of reading maintained current membership |
| Full player career interpretation | `_career` twice/tick, 0.214 ms inclusive | `native_ground_traits` rebuilds progression skill groups/tiers to obtain athleticism; the two trait calls total 0.270 ms |
| Creature audio scheduler | 41 calls/tick, 0.417 ms inclusive | All instances read current cue/target/attack state, including those producing no new sound |
| Native-backed NPC movement segment | 5.07 calls/tick, 0.710 ms inclusive | The physical planning kernel is a minority of the 4.204-ms NPC movement workflow in this course |

Rows overlap: relevance includes some CHAR/pose work; required-work collection is
also inside schedule consumers; trait cost includes career interpretation. Do
not add this table as a removable budget. The first three rows' function bodies
alone have 0.889 ms exclusive self time; their inclusive costs include further
validation and projection work. All are observed workload, not wholly unnecessary.

Specific call paths:

- [NPC movement](../../../main_project/scripts/npc/movement.gd) starts with
  `sensing.movement_read`, NPC/CHAR reads and a physical pose; then obtains a
  fragment context through `_call`. The stock
  [encounter bridge](../../../main_project/scripts/session/m2_encounter_facts.gd)
  checks ITEM/WORLD, CHAR actor/target, current movement/conditions and LOC media.
  MOVE then checks the returned media against LOC again. Some checks are required
  after an extensible handoff, but this broad path is also used for ordinary
  stock no-pursuit/waiting states before their early return.
- [Melee](../../../main_project/scripts/combat/enemy_attacks.gd) obtains the
  profile, CHAR attack facts and provider restrictions before it reaches the
  cooldown/no-eligible-opportunity return. `attack_capabilities` obtains a full
  vital projection and discards maximum pools/units and other fields it does not
  need. Cheap current liveness/status must remain; broad preparation need not be
  the price of every timer update.
- [CHAR traits](../../../main_project/scripts/char/actor_state.gd)
  `native_ground_traits` calls `_career` for a normal published career.
  `_career` queries the definition, validates and translates all primary/major/
  minor skill mappings, builds tiers and derives progression multipliers. The
  movement caller ultimately needs one flag. This is a concrete static-data
  preparation problem, independent of enemy spell choice or Godot ray speed.
- [Relevance](../../../main_project/scripts/npc/relevance.gd) already has distance
  bands, probe deadlines and retained bindings. Nevertheless it rebuilds current
  membership and queries nonforced actors' CHAR restrictions each physics tick;
  `scheduled` recomputes `_forced` for its consumers. Current capability/required
  sets could be maintained by owner changes, with due work processed separately.
  That is a larger change than batching the same full reads for four actors.

The earlier small actor batch recovered only about 0.05–0.10 ms/tick because it
still performs almost the same per-actor work and adds its own preparation.
Moving the same checks into another helper is insufficient. Full-catalog copying,
rat spell selection and an unbounded all-pairs collision loop are not established
as the current dominant cause. MOVE already uses a spatial occupancy broadphase.

## Fixed-update pressure and focused diagnostic

The prior current course spent **17.636 seconds inside measured physics callbacks
over 19.959 wall seconds**, about 88% of the main-loop wall budget. It recorded
3.479 ms of script presentation per rendered frame. Sixty physics callbacks at
14.684 ms plus sixty presentation callbacks at 3.479 ms demand approximately
1090 ms per wall second, before additional engine/render work. These wall-time
probes are not isolated CPU instruction counters, but show why there is little
room for 60 rendered frames. GPU time overlaps CPU time and must not be added.

Most of those frames contained three physics updates; some contained up to eight.
The last-good historical course was mostly one update per rendered frame. This
is fixed-update catch-up pressure. It does not establish an unbounded physics
spiral or imply the physics server itself consumes the entire measured interval.

The diagnostic compares the same current 45-body five-rat course at normal 60 Hz,
50 Hz, then normal 60 Hz again. The 50-Hz choice follows DFU's pinned project
setting; it is an attribution control, not a qualified new production default.
All ordinary providers, AI scheduling, graphics, VSync, input course, seed and
population remain enabled. Each run uses a separate disposable process/storage.
No script profiler or competing demanding job runs. There was a short retained-
JSON analysis during the first run; the return control checks this comparison
without that analysis. Actual steering/contacts may differ with render/tick rate.

| Observation | 60 Hz first | 50 Hz diagnostic | 60 Hz return |
| --- | ---: | ---: | ---: |
| Mean FPS | 19.62 | 42.24 | 20.34 |
| Frame median /p95, ms | 49.949 /66.671 | 21.181 /36.877 | 49.198 /65.637 |
| Mean physics callback, ms | 14.599 | 15.372 | 14.550 |
| Measured ticks | 1201 | 1000 | 1201 |
| Actual travel, m | 70.945 | 70.886 | 70.945 |
| World GPU, ms | 12.429 | 12.664 | 12.393 |
| General course assertions | 85 passed | 85 passed | 85 passed |

The 50-Hz step is more expensive individually, yet performs less work per wall
second and renders more than twice as many frames. Approximately equal travel
over 20 seconds and the actual 1000 ticks show real-time simulation continues;
this is not a 20% game-speed reduction. The diagnostic still falls short of 60 FPS.
The return control returns close to the first 60-Hz result, rather than retaining
the faster rate. This supports fixed-update workload as a major contributor;
lower graphics cost or removal of bodies/providers did not cause the gain.
All three runs scheduled the same actor ID set, 7–8 actors per tick. Lowering the
rate reduces both game callbacks and engine physics work, so the experiment does
not isolate every saved microsecond to the API design. The source traces/profile
independently establish the expensive preparation patterns. Full native server
step cost is not claimed to have been separately measured here.
It does not establish identical decision/RNG/contact traces or qualify jumping,
stairs, missiles, callbacks, SAVE and every other feature at a changed tick rate.

The existing `Performance.TIME_PHYSICS_PROCESS` samples are not subtracted from
the callback timer to invent a missing native cost. Inspected upstream
[main-loop source](https://github.com/godotengine/godot/blob/master/main/main.cpp)
publishes a periodic maximum for that monitor; this upstream source is not a
byte-matched source build of the local 4.7.2 binary. The focused experiment uses
the actual callback/frame samples and tick counts instead.

## What DFU actually does

Pinned source: `reference_material/daggerfall-unity-1.1.1-cve-2025`, MIT license.
This is source analysis, not a new Unity runtime benchmark or original-executable
parity claim. Exact six-file SHA256 identities are retained in the development
root. Reference/classic/base inputs remain read-only.

| DFU source | Observed design |
| --- | --- |
| [EnemyMotor.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs), `Start` /`FixedUpdate` | Stores controller/senses/entity/effect/attack references; movement reads current components and performs native controller/physics work |
| [EnemySenses.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemySenses.cs), `Start` /`FixedUpdate` | Stores components/delegates; current-target sight is checked in the physics loop; expensive target reselection, prediction and illusion work use their timers |
| `CanHearTarget` /`StealthCheck` | Hearing reuses a result buffer and is needed for an already detected target when sight fails; stealth avoids rerolling the same game-minute result |
| [EnemyAttack.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyAttack.cs), `FixedUpdate` | Reads current local paralysis/animation/speed and decrements its timer; classic-update opportunities gate attack attempts |
| [GameManager.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/GameManager.cs) /[TimeManager.asset](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/ProjectSettings/TimeManager.asset) | Nominal classic interval 0.0625 s; configured physics timestep 0.02 s (50 Hz). Classic/prediction timers are quantized by physics steps, so these constants are not proof of an exact 16-Hz Unity runtime |

The important mapping is a small amount of current component state plus explicit
expensive decisions when due. DFU still runs sight/movement in `FixedUpdate`;
the source does not justify putting all AI, collision or perception on a coarse
timer. Our project already uses timed illusion/stealth/opportunity windows. The
main structural issue is the cost paid between such windows and to obtain the
current facts. Exact Unity timer quantization should not silently replace the
approved nanosecond scheduling/RNG behavior.

## Recommended redesign and next proof

Keep Godot, the approved main GDScript/native adapter split and single-domain
ownership. Replace the expensive inner access pattern with **owner-backed typed
runtime reads and current membership**, rather than introducing another layer of
dictionary batches:

1. Resolve stable actor/archetype/profile/body/layout bindings at publication,
   construction or native reconstruction. Maintain narrow CHAR eligibility and
   static trait projections at their owner revisions. Avoid rebuilding class
   progression metadata or reinterpreting immutable IDs for live flag queries.
2. Give the AI phase a bound read interface with cheap session/actor/layout
   generation checks. Reads still obtain current owner facts; other owners never
   mutate CHAR/MOVE state. Keep validated public requests and actual health,
   MAGIC, inventory and physical commitment checks at consequential boundaries.
3. Maintain current resident/required/dirty sets through owner changes. Let
   unchanged sleeping residents and cooldown states take cheap paths. Process
   actual due sensing/decision/cue work on their declared deadlines, while retaining
   required movement, observation, cancellation and unfinished delivery work.
4. Use one decision algorithm through stock/mod read adapters. Select capabilities
   at binding; keep authored hooks and their ordered dispatch. A mod/formula
   callback can change owner state, so subsequent reads must see new facts and
   generation changes immediately. A universal stale frame snapshot is unsuitable.
5. Prototype one complete NPC path with the same 45-body course before expanding.
   Compare observations/targets, decision windows and RNG, death/effect/geometry/
   session invalidation, custom callbacks, collision results and real frame cost.
   Retain owner SAVE facts and reconstruct runtime bindings on load. Remove the
   prototype if the real course does not improve materially.

Proposed records are current owner-derived facts/bindings, consumed by AI/AV and
released on relevant publication/binding replacement, actor removal or session
retirement. Pending gameplay work retains its existing owner lifetime. No
processing histories or persisted runtime handles are proposed. GAD-02 requires
ownership and read-only projections, not repeated serialization-shaped preparation
for every internal read. This is a proposed implementation direction, not a
replacement approved architecture or completed optimization.

The best first proof is stable NPC/CHAR/LOC binding access together with the
nonacting/cooldown paths. Career-trait preparation is a smaller clear example;
audio is another bounded follow-up. A global 50-Hz default is a separate timing/
feel choice: this experiment supplies useful evidence, but it is not adopted.

Godot's [CPU guidance](https://docs.godotengine.org/en/stable/tutorials/performance/cpu_optimization.html)
states that built-in engine functions have the same speed regardless of script
language, while heavy script calculations can benefit from native code. Moving
wrappers wholesale does not make the same native ray/capsule query intrinsically
faster. A lean runtime prototype can establish whether a measured computation
still needs a native kernel. The same Godot build already reproduced the old
five-rat 59.96-FPS baseline; current GPU/native costs still need their own evidence.

## Scope, checks and retention

Only diagnostics/tools and this evidence/progress documentation change. The
launcher adds `-DiagnosticPhysicsHz 0|50|60`, restricted to the ordinary flat
`frames-crowd` fixture, incompatible with the idle-AI filter. Zero preserves the
original process rate. Configuration is checked before the course; the selected
rate is recorded, and the process rate is restored afterward. No preference or
project file changes. The maintained control test covers default preservation,
numeric JSON input and rejection of strings, fractional/unsupported rates and
booleans, alongside the prior forced-work control boundaries.

The first small check caught a fixture error: Godot array membership distinguishes
integer/float variants, so JSON's `50.0` was rejected by the initial integer list.
Normalizing the already validated numeric type fixed it; no dependent game course
ran on that failed setup. Final small checks pass 20 headless /20 rendered.
Final fixture review also avoids setting the engine rate when unchanged and
restricts the natural-frame assertion to `frames-crowd`: the shared
`kiting-crowd` parent supplies a behavior trace instead. Fresh 20/20 small checks
pass after that review. The measured frame-course branches and workload are
unchanged; the three long measurements are reused from before that guard, under
their recorded identities, not claimed as fresh execution. Measured and final
diagnostic source hashes are kept separately. No long kiting course was rerun.

Development root: `main_project/tests/.runs/ph-runtime-design-dev/`.
`hot-paths.json`, `frame-pressure.json`, `dfu-source-identity.json`, rate summaries,
fixture/source identities and retained logs contain reproducible evidence. The
three new course roots are:

- `ph-population-rendered-10703f2485de4812bb909035af354c78` — explicit normal 60 Hz;
- `ph-population-rendered-e5dd6088b74b4c31b4e6b831957d8666` — diagnostic 50 Hz;
- `ph-population-rendered-572182bc04f94997a712861947b7d5ca` — default return to 60 Hz.

Commands use `tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd
-CrowdCount 5 -ProductionFramePacing -AIDetails`, adding `-DiagnosticPhysicsHz 60`
or `50` for the first two. Independent small checks run
`res://tests/ph_ai_cost_control_cases.gd` headless/rendered, with disposable storage.

Existing reference/profiling/checkpoint roots remain protected inputs. No Unity
runtime, new release/export build, language/renderer change, broad stress matrix
or comprehensive checkpoint was run. Human timing/feel review and existing
PH/parent/joint/comprehensive/export gates remain open.

Changed maintained code is limited to the
[rate-control boundary test](../../../main_project/tests/ph_ai_cost_control_cases.gd),
[crowd diagnostic](../../../main_project/tests/ph_pursuit_crowd_cases.gd) and
[launcher](../../../main_project/tools/verify_ph_population.ps1). The PH progress,
IMP-024 and previous refactor ledger link this investigation. No production
script or project configuration changed, and all changes remain uncommitted.

All owned engines/launchers exited. Cleanup touched only the three named current-
task course roots and development root. It preserved input archives, reports,
captures, identities, derived measurements and the original failed fixture logs;
removed inactive reproducible caches and only byte-identical duplicate reports.
Independent archive verification checked **four archives /33 members** and the
three final diagnostic source files. These roots retain about **34.8 MB logical**,
with no copied project/export. Global/allocated storage was not measured. Exact
activity/containment plans, actions and verification are in `cleanup-plan.json`,
`cleanup-result.json` and `retention-verification.json`. Protected older evidence,
reference and classic sources remain untouched.
