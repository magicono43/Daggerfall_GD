# Privateer's Hold polish — Invisibility performance first

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Read root
`AGENTS.md`. I want to use this chat for substantial iterative polishing of the
existing PH vertical slice, starting with the reported slowdown below. Diagnose
and repair it, then incorporate further concrete polish feedback I give you.

Issuing this prompt authorizes the focused investigation, necessary in-scope
repairs and proportionate checks below. Preparing it starts no implementation,
runtime tests, other agent/chat or acceptance. Leave changes uncommitted for my
GitHub Desktop workflow. Do not create another chat or delegate this assignment
merely because this handoff mentions another agent.

## First priority and observable result

**User report, 2026-12-11:** Using **Invisibility or True Invisibility** causes a
fairly significant frame-rate drop. It is especially noticeable while moving,
but also happens while standing still. No exact FPS, route, save, duration of
degradation or last-known-good revision was supplied. Establish those facts from
available evidence and reproduction; do not invent them or assume a regression
from the latest automap work.

Reproduce through ordinary **Explore Privateer's Hold**, the stock spellbook and
real paid casts. Find which work increases, explain the cause with measurements,
and fix the responsible boundary. Deliver an actual repair and a short repeatable
player test, rather than stopping at guesses, a profiler screenshot or a list of
possible optimizations. If essential reproduction information remains missing
after useful investigation, ask a concise question and state what is established.

Treat the inactive-effect case in the same scene as the comparator. Do not promise
60 FPS on arbitrary hardware, invent a project budget or mask the difference by
lowering resolution, disabling NPCs, weakening perception, changing effect rules,
turning off unrelated features or changing renderer/toolchain as the fix.

## Starting state, authority and delivered prerequisites

Preparation inspected clean HEAD
`54becaa0ebfd76fc1c3c0b2ec955a1d0dc471c98`. Recheck HEAD/status and current
interfaces before editing; preserve later user work. The automap, real lift,
population, casting, concealment, archery, rest and ordinary item/native paths
already exist. Older PH planning entries that call these missing are historical.

- [PH review and boundaries](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).
- [IMP-024](../tasks/IMP-024.md) for presentation/integration performance;
  [IMP-058](../tasks/IMP-058.md) for timed effects and current-state consumers.
  Expand [IMP-033](../tasks/IMP-033.md) / [IMP-034](../tasks/IMP-034.md) only where
  casting or family behavior is actually affected. Parent READY is not delivery.
- [MAGIC-025](../../design/systems/MAGIC/MAGIC-025.md), particularly approved
  MAGIC-025-D01–D13 in [GAMEPLAY_DECISIONS](../../design/GAMEPLAY_DECISIONS.md).
- [Utility/concealment contract](../MAGIC_UTILITY_SOCIAL_CONTRACT.md),
  [timed source contract](../MAGIC_TIMED_EFFECTS_CONTRACT.md),
  [state lifetime policy](../STATE_LIFETIME_POLICY.md). Follow applicable approved
  ownership/publication/identity decisions in
  [ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- [Utility/social delivery and mod repairs](../evidence/MAGIC-UTILITY-SOCIAL-2026-12-10.md)
  and [combined delivery](../evidence/MAGIC-UTILITY-MOVEMENT-2026-12-10.md).
- Relevant earlier preparation/performance work:
  [owner preparation](../evidence/PH-OWNER-PREPARATION-2026-12-07.md),
  [engine pursuit](../evidence/PH-ENGINE-PURSUIT-2026-12-07.md),
  [resident presentation](../evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md).
  Read the owning contract if changing those boundaries. Do not assume an older
  partial pursuit report describes the latest motor.

Use `.agents/skills/diagnose-regression/SKILL.md` for the focused investigation,
without assuming a historical regression has already been established. Use
`.agents/skills/fast-ui-polish/SKILL.md` for subsequent presentation-only changes.
Apply the increment workflow when a substantive owner repair requires its ledger.
Report reliable EST start/end times and a scope-based estimate under AGENTS.md.

## Current entry points and unproven leads

Paths in this table start at `main_project/`. Inspect their actual callers; this
is a starting map, not a diagnosis or an instruction to optimize every file.

| Boundary | Current paths / entry points |
| --- | --- |
| Paid casts and published Normal/True profiles | `content/magic/utility_spells.json`, `utility_models.json`, `utility_costs.json`; `scripts/ui/spellbook_view.gd`, `scripts/magic/casting.gd` and the actual casting owner bound by the shell |
| Effective concealment and source changes | `scripts/magic/utility_effects.gd`: `concealment`, `counter`, offensive cleanup; `scripts/magic/timed_effects.gd`: `effective_ids`, source publication/removal, `changed`, revisions and native lifecycle |
| Perception provider and per-observer counters | `scripts/session/m2_encounter_facts.gd`: `_perception_target`, `perception_pairs`, `_illusion_counter`; `scripts/npc/enemy_construction.gd`: `utility_actor`, `sensory_actor`, `_sensory_current` and their current validation chain |
| Sensing, target loss, search and movement | `scripts/npc/sensing.gd`, `relevance.gd`, `scripts/npc/movement.gd` where currently composed; follow the actual shell/MOVE provider rather than copying an obsolete motor |
| Frame and simulation orchestration | `scripts/startup/startup_shell.gd`, `scripts/session/session_shell.gd`: `advance_calendar`, `update_costs` and the actual visual/physics update ordering |
| Derived effect/actor/HUD presentation | `scripts/av/utility_magic.gd`: `refresh`, `_light_projection`, `_render_subjects`; `scripts/av/enemy_visuals.gd`: `render`; actual first-person and Status/HUD effect consumers if profiling points there |
| Existing checks | `tests/magic_utility_cases.gd`, `tools/verify_magic_utility.ps1`; `tests/npc_prepared_query_cases.gd`, `npc_crowd_read_cases.gd`, `player_preparation_cases.gd` if the corresponding boundary changes |

Source inspection shows illusion-counter reads depend on active concealment, and
several consumers read effective timed-source state. Measure call count and cost
before deciding whether repeated validation, copies, composition, callback
invalidation, NPC search/motion, visual submissions or GPU work is responsible.
An invisible player does not by itself prove a transparency/shader problem.

The previous utility review already repaired full detector-query work on every
render. Verify the current narrow light projection and declared detector cadence;
do not blindly repeat that old diagnosis. The prior 41-resident measurement
(100 detector queries, about2.179ms/query) concerns **detection**, not Invisibility
frame performance. Earlier basic/native tests prove their recorded semantics, not
this user report's absence.

## Small reproduction and measurement sequence

1. Smoke-test source publication, ordinary entry and the intended spell branch.
   Identify actual renderer/GPU, viewport/resolution, VSync/frame cap, settings,
   active mods/effects, resident composition and source/fixture identity. Earlier
   Windows evidence used D3D12 Forward+ on Intel UHD630; verify current hardware.
   Distinguish fixture/configuration failures from a product failure immediately.
2. Preserve the original failure. In one representative PH area, compare **no
   concealment / Normal Invisibility / True Invisibility**, each **standing still
   / walking the same short route**. These six matched conditions and necessary
   narrow isolating checks are authorized; they are not a broad benchmark matrix.
   Keep camera, route, population/settings and other effects comparable; account
   for time, NPC relevance/target/search changes and discovery work. Verify the
   actual current effect in every sample. Follow with removal/expiry and a return
   to the inactive baseline to distinguish steady overhead from growth/leakage.
3. Record frame-time distribution (including a representative median/tail), FPS
   and relevant main/physics/render costs. Separate casting/first-use preparation
   from sustained stationary/moving cost. Report measurable CPU/GPU evidence and
   uncertainty; process time alone is not GPU time. A60-FPS cap can conceal spare
   capacity, so record it and use a temporary controlled measurement configuration
   only when needed, restoring the user's settings afterward.
4. Add lightweight, opt-in timing/call/resource counters at the suspected owner
   boundary. Avoid per-frame console logging, full-state serialization or copying
   the whole catalog to profile it. Measure without competing demanding jobs.
   Reduce a long reproduction to a short maintained selectable case; do not
   repeatedly walk the dungeon to reach the same query.
5. Batch compatible repairs, pass the small reproducer, then rerun the affected
   actual PH comparison. Restore ordinary providers/features before claiming a
   repair. Controlled consumers can isolate cause but cannot establish playable
   performance or rendering. Give before/after values with matched conditions.

`tools/verify_magic_utility.ps1` currently has headless/rendered modes and
`basic`, `native`, `invalid`, `crowd`, `npc`, `class`, `dot`, `physical` stages.
Its fixture disables ordinary host physics and uses controlled encounter/time
helpers; it is useful for affected semantics, **not a real-time FPS reproducer**.
Do not run all stages before opening a performance preview. If needed, add a
focused concealment-performance stage/launcher sharing normal startup and casts.

For disposable ordinary PH entry, the existing direct HUD preview is:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_ph_hud.ps1' -Mode rendered -Stage review -Interactive
```

It enters Explore without running the HUD course first; it does not cast
Invisibility for you and is not already an automated performance test. Check
current parameters before copying this command. Classic source defaults to
`C:/Games/Daggerfall/arena2`. Existing launchers cap FPS at60; account for that.

## Repair constraints and focused verification

- MAGIC owns active sources/tier/lifetime and break policy; NPC owns perception,
  relevance, memory and decisions; MOVE owns physical pose; UI/AV present owner
  results. Preserve CORE holds, actual eligible time, ordered callbacks and RNG.
- Preserve stock Normal versus True behavior, family-specific illusion counters,
  coexisting Chameleon, hostile/benign action distinction and actual wall/range
  checks. Preserve DATA/MOD policies and custom provider/override dispatch. Faster
  rendering or lower graphics settings must not change concealment eligibility.
- An optimization may share validated pure reads within their verified scope or
  maintain an owner-derived index with explicit invalidation. Do not reuse stale
  authorization across a formula/provider callback, source change, death/removal,
  geometry/content/session replacement or reconstruction. Specify purpose,
  consumers and release for new records. No cumulative action histories, permanent
  dedup sets, replay journals or saved profiling/render/cache handles.
- Add maintained coverage at the escaped boundary. Select only affected semantic
  cases: live source/counter changes, Normal/True removal/offense, overlap,
  pause/retry and retirement as relevant. Use independent headless and rendered
  evidence for their respective responsibilities; headless proves no rendered
  FPS claim. If derived-cache/source lifecycle changes can affect restoration,
  include the relevant actual native load/rebuild case and stale-scope rejection.
  A performance-only repair should preserve current save formats unless evidence
  establishes a necessary change; do not begin an old-save migration project.
- Reuse earlier passing spell, motion, lift, map and native evidence after checking
  actual dependencies. State which observations changed code invalidates and why.
  A shared filename/hash change is not a reason to repeat every course or save.

## Further polish in this chat

After handling this first issue, work through my subsequent concrete feedback in
small useful batches. For visual-only changes, use a direct rendered preview,
review its screenshot and check affected focus/picking/controls. For bugs or owner
changes, use the corresponding small functional reproducer. Keep a compact issue
and coverage ledger so unrelated observations remain reusable across iterations.
Use judgment to fix nearby causes necessary for the reported issue; do not turn
"polishing" into an unsolicited full-PH audit, feature rollout or gameplay redesign.
Ask only about a concrete material ambiguity or unavailable essential input.

## Delivery, scope limits and cleanup

Explain the reproduced conditions, measured cause, repair and before/after result;
say whether historical causation is established or unknown. Include changed files,
exact commands/input identities, maintained checks, evidence-reuse limits and a
short player reproduction/review route. Provide authentic captures when appearance
changes, and leave visual/feel acceptance to the user. Update the relevant task/
owner evidence and PH review links; do not mark a whole PH row/IMP/milestone done.

No lighting/soundscape rollout, new exit/exterior/teleport engine, population
expansion, full progression, campaign work, native/toolchain replacement or
unrelated architecture refactor is assigned. Existing real-provider limitations
remain explicit; do not manufacture integrations to close them.

Comprehensive feature/project qualification, broad regression/stress/performance/
platform/corpus matrices and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization for the specific scope**.
The focused comparison above does not authorize those broader jobs.

Track exact output roots as created. Clean only understood inactive outputs owned
by this assignment under `main_project/tests/.runs/` or `.checks/`, following
[RUN_ARTIFACT_CLEANUP](../RUN_ARTIFACT_CLEANUP.md); preserve compact original failure,
timings, identities, necessary reviewed captures and unique inputs. Older evidence
is protected input. No historical-root inventory or repository-wide storage/
allocation sweep is part of polish completion. Reference/base/classic data remain
read-only. Leave all changes uncommitted.
