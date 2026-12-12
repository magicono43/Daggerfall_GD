# PH performance 3 — NPC sight and hearing queries at 60 Hz

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md` and use the repository's implement-increment workflow. Give EST
times and an estimate. When the user issues this prompt, **implement and measure
the removal of redundant physics queries for NPC sight and hearing** in
Privateer's Hold. Keep physics at **60 Hz** and preserve current perception,
gameplay timing, mod dispatch and native continuation.

## Starting point

Preparation observed clean HEAD `63e331f`. Check status, history and interfaces
again. Preserve later user work. Read [IMP-020](../tasks/IMP-020.md), especially
its linked NPC-008 through NPC-011 rules, [NPC-009](../../design/systems/NPC/NPC-009.md),
applicable [GAD-01/02/07/09/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
the [sensing contract](../NPC_SENSING_CONTRACT.md) and
[state lifetime policy](../STATE_LIFETIME_POLICY.md). Build on both deliveries.

- **Point 1, `f7bced8`** — [scheduler evidence](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
  and [ordered selection](../NPC_RELEVANCE_CONTRACT.md#ordered-selection-and-eligible-deadlines).
  Preserve the interval base, fresh obligations at each consumer, stable order,
  wake delivery, band/probe deadlines and continuous active sensing. A far
  opportunity probe only selects ordinary processing. It grants no observation
  or roll. Do not carry a probe result into later sensing.
- **Point 2, `63e331f`** — [movement evidence](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
  and [first-fragment contract](../NPC_MOVEMENT_CONTRACT.md#ph-first-fragment-preparation--2026-12-12).
  Keep MOVE's `movement_pose`, M2's qualified `movement_fragment`, current
  sight sample and observer/target checks, live permissions and independent
  motion admission. Movement must see earlier commits. No sensing pose or
  physics result may be reused for a later action, spell release or actor.

The final point 2 natural run measured 35.98 FPS, 13.334 ms physics,
3.346 ms movement and **3.372 ms sensing** per tick. In its 1,200 samples,
mean/p95 sensing was 2.940/3.324 ms on 880 quiet ticks and 4.559/5.120 ms
on 320 ticks with 44 band checks. Those ticks included 12,103 relevance
probes in total. A probe can use zero or more rays. These samples establish
where to measure, without assigning the whole difference to raycasts.

## What to change

Paths here start at `main_project/`. Trace `scripts/npc/sensing.gd` from
`_observe_pair` and ordinary candidate selection through `_geometry`, `_observe`
and `_fallback_usable`. Inspect `scripts/npc/relevance.gd::_probe` separately.
LOC owns ray execution in `scripts/loc/dungeon_assembly.gd`, also inherited by
`scripts/loc/location_assembly.gd`. Follow `sensory_paths`, `sensory_path`,
`_sensory_path`, `register_acoustic_door` and `scripts/loc/mechanisms.gd::acoustic_bodies`.

**First optimize the combined LOC query.** It already shares one live space
and endpoint validation, prunes out-of-range work and suppresses hearing on
successful in-cone sight during observation. The remaining opportunity is
that an actual eye-to-eye visual ray and the acoustic ray use the same inputs
except for extra ordinary-door exclusions. Use this reasoning only for the
same synchronous query, when acoustic information is requested.

| Visual result | Acoustic work |
| --- | --- |
| Actual ray clear, including a Stealth ray outside the sight cone | The same path remains clear after excluding doors. |
| First hit is a confirmed blocker that hearing also collides with | The path remains blocked. Avoid a second cast and door-list construction. |
| First hit is a current registered acoustic door | Perform the ordinary acoustic cast excluding all qualifying doors. A wall or other body behind the door can still block. |
| Visual ray skipped or hit classification inconclusive | Run the normal hearing query if needed. A skipped ray proves nothing about obstruction. |

Keep the first hit private to LOC. Preserve collision masks, endpoints,
participant RID exclusions, channel result shapes, source information and
failure behavior. Validate the current space, ticket and bounded endpoints
even when no ray is necessary. Classify by live ticket-qualified registration,
including weak-body validity, replacement and retirement. Never infer door
status from a name, art or proximity. Preserve stale-entry cleanup. Avoid
long-lived result caches. Only change door-list preparation further if
measured cost warrants it and lifecycle coverage is complete.

**Then evaluate avoidable requests at the caller.** A qualified observation
with no prior contact and no possible noise acquisition cannot use hearing.
Use current resolved policy and validated context where available. Do not
create tracks or reorder callbacks to find out. Keep conservative dispatch
where facts may change before use. Preserve raw geometry, candidate scoring,
direct single-channel callers and custom behavior. If measurements justify
sharing the same proof inside one relevance probe, preserve its existing
early exits, prior-contact rule and opportunity-only result. Measure changes
separately with counters. Keep the simplest supported improvement.

## Behavior that must stay exact

- Keep effective DATA/mod ranges, strict cone and distance boundaries,
  independent Stealth clues outside the cone, concealment/counters, alternate
  senses, prior contact, noise overrides and perception RNG/practice order.
  A clear acoustic path cannot by itself acquire a target. Hearing supplies
  an area and keeps exact visual history separate. Presence grants no position.
  Keep target scoring, alert, prediction and pursuit expiry unchanged.
- Preserve `prepared_actor_queries()` opt-in, point-provider fallback and
  existing overrides, including `_geometry` signatures. A custom provider
  may implement different channel semantics. Keep ordered calls, errors,
  current pose/geometry and read-epoch fences across callbacks, retries,
  door movement, scope changes and load. Preserve fresh `spell_observation`
  and `visible_ally` checks. Leave MAGIC single-ray callers and AV's separate
  `audio_path` unchanged.
- No changes to population, movement, scheduler cadence, staggering, combat,
  detection rules, SAVE schemas, validation policy, HUD, billboards or physics
  rate. Keep the GDScript/native split and read-only source data. Release
  temporary hit/space facts on return or failure. Document ownership, required
  consumers and release of any new preparation. No history or saved handles.

## Checks and measurements

1. **Start small before production edits.** Smoke-test
   `tests/npc_sensory_geometry_cases.gd` and real physics setup in
   `tests/npc_prepared_query_cases.gd`. Use isolated APPDATA/LOCALAPPDATA,
   logs and separate headless/rendered commands. From repository root use
   Godot `--path main_project -s res://tests/<name>.gd` with `--headless`
   only for headless. Require the suite result. Smoke-test the crowd command
   below with `-SetupOnly`, then capture a fresh natural baseline without it.
   Stop dependent checks on setup failure.
2. **Extend maintained boundary coverage.** Compare combined results with
   independent single-channel rays on the same real geometry. Keep an
   independent reference path. Assert actual `intersect_ray` counts as well
   as results. Include open space, a wall, an intervening actor, a registered
   closed door alone, two doors, a wall behind a door, unregistered/stale
   bodies, door removal, skipped visual with hearing needed and invalid
   inputs. Check changed geometry on the next call. Exercise prior/no prior,
   mod noise, Stealth-only clues, concealment and custom dispatch through
   the affected sensing entry points. Select relevant neighbors from
   `tests/npc_vertical_occlusion_cases.gd`, `tests/npc_pair_sensing_cases.gd`,
   `tests/npc_sensing_preparation_cases.gd` and `tests/npc_relevance_cases.gd`.
   Include a focused real PH door comparison. The launcher's `-Focus doors`
   and `tests/ph_population_door_cases.gd` locate real acoustic pairs using
   single rays. Exercise the optimized combined call there or in a short
   selectable stage using the same setup.
3. **Isolate the known acoustic mismatch.** The original full relevance
   writer saw raw acoustic true and observation acoustic false for enemy-2.
   `tests/ph_population_performance_cases.gd::check_projection_boundaries`
   compares both directly. Reproduce the specific case before and after,
   checking visibility, range and why a channel was requested or suppressed.
   Raw geometry requests both channels. Observation already suppresses
   hearing on clear in-cone sight. Establish the cause before attributing
   any difference. Preserve original assertions and failure evidence.
   The isolated traces below omit this comparison. The unrelated opening
   count assumptions and full-reader motion profile-cache mismatch remain
   separate. Do not run a reader from a failed writer.
4. **Compare fixed-step gameplay and cold continuation.** From repository
   root use point 2's successful stock and installed/loose traces. The reader
   uses point 1's successful mixed writer with point 2's movement assertions.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-618f63a9faa347258f1266071b0ca306
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-mod -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-ae767feabd4c484a8bbf2fc34fd8491a
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-5e390d3796744e57bf9fce9ebfb0a832
```

   Trace SHA-256 prefixes verified at preparation were `819647c0ebb8d9d0` and
   `17ae849fdf06eda3`. The later crowd fixture change only checks sprites
   during setup. Confirm compatibility before edits. If missing or invalid,
   make matching pre-change controls without `-BaselineRun` or a successful
   `-Focus relevance-writer -SchedulingOnly` as needed. Do not modify earlier
   roots. Require exact ordered selections, wakes, memory, poses, movement,
   combat, spells, vitals and RNG. Check first eligible tick, no replay and
   retirement on load. Reuse unaffected evidence under its original identity.
5. **Measure the full composition** before and after with matched renderer,
   resolution, VSync, seeds, inputs and instrumentation. Use 45 bodies and
   sprites, five pursuing rats, flat terrain and all AI. Run demanding jobs alone.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Report actual visual/acoustic casts, reuse and fallback counts by reason
in separate attribution runs. Distinguish relevance probes from observations.
Compare natural sensing, movement, physics and frame mean/median/p95, FPS
and ticks over 16.67 ms, separating quiet and due intervals. Exclude fixture
observer work. Report variability and any costs shifted elsewhere. Remove
unhelpful complexity and explain inconclusive gains. No FPS guarantee.

## Delivery

Update the sensing contract, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
IMP-020 and a compact evidence ledger with changed files, source/fixture
identities, commands, measured results, coverage limits, unresolved failures
and a short human review route. Preserve existing acceptance history.
Clean only new, understood, inactive task-owned roots under AGENTS.md.
Preserve compact evidence and unique inputs. No global inventory. Leave
changes uncommitted for GitHub Desktop. No delegation, push or branch changes.
Prompt preparation starts no implementation, tests or acceptance. Human
review and joint/PH/milestone gates remain open. Comprehensive verification,
broad sweeps and Windows exports remain **deferred, awaiting explicit user
instruction and authorization**.
