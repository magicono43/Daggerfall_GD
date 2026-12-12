# PH performance 11 — NPC sensing architecture, second pass

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this assignment,
**investigate, implement and measure a second pass on NPC sensing in
Privateer's Hold at 60 Hz**. The user welcomes a substantial internal
redesign where the savings justify it. Focus on the recurring cost of
producing current observations and intent. Keep detection behavior intact.

## Current baseline

Preparation observed clean HEAD `7926164`. Recheck status, history, live
interfaces and inputs. Preserve later work. Start with [IMP-020 increment 2](../tasks/IMP-020.md),
the linked NPC-007 through NPC-011, NPC-013, COMBAT-015 and GAD-01/07/09/11
decisions, [sensing](../NPC_SENSING_CONTRACT.md), [relevance](../NPC_RELEVANCE_CONTRACT.md),
[construction](../NPC_CONSTRUCTION_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md),
[state lifetime](../STATE_LIFETIME_POLICY.md) and
[native continuation](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md).

Use both final [point 10 chases](../evidence/PH-NPC-MOVEMENT-COLLISION-2026-12-12.md#natural-frames).
The inputs are `main_project/tests/.runs/ph-population-rendered-<ID>/natural-frames.json`,
IDs `65ab788e30ba43f599a21db725fa4015` and `fca08088740343f4840978fdbc374362`,
SHA-256 prefixes `49b7d86d4337ed01` and `1b665de7b57b5c54`. Reanalysis of
`physics[].phases.sensing_usec` and `physics[].ai.relevance` gives these
figures across 2,400 ticks.

| Group | Ticks | Mean sensing (ms) | p95 (ms) |
| --- | ---: | ---: | ---: |
| All | 2,400 | 3.103 | 3.436 |
| 8 band checks | 320 | 2.982 | 3.299 |
| 17 band checks | 160 | 3.215 | 3.552 |
| 7 scheduled | 1,972 | 3.087 | 3.434 |
| 8 scheduled | 428 | 3.180 | 3.444 |

Groups overlap. Sensing p99 was 3.966 ms, worst 5.179. There were 28,160
band checks, 24,206 opportunity probes and zero selection sorts. Probe
counts do not measure raycasts. Even the lightest band group costs nearly
3 ms. Separate the common work from the variable work before choosing a
design. These groups cannot isolate the cost of one check.

Mean movement was 3.043 ms, player motion 2.734 and physics 12.547.
The two runs averaged 54.91 FPS with frame p99 30.922 ms and 204 two-step
draws. Only 12 callbacks exceeded 1/60 s. Enemy combat took 9.731 ms in
the worst one. Keep that distinction when discussing any remaining spikes.

## Find and remove repeated work

Paths here start at `main_project/`. Follow `scripts/session/session_shell.gd`
from `_after_calendar_interval` into `scripts/npc/sensing.gd` → `advance`.
Measure calls, elapsed time, failed work and fallback frequency separately
for these stages. Use short-lived counters or a separate profiling run.
Avoid adding nested inclusive costs together.

1. Trace `scripts/npc/enemy_construction.gd` → `sensory_roster` and
   `scripts/npc/relevance.gd` → `prepare`, `advance`, `_forced`, `_probe`
   and `scheduled`. Split resident admission, live CHAR checks, memory aging,
   due poses and far probes from full observations. Count actual casts.
2. Compare `scripts/session/m2_encounter_facts.gd` → `perception_pairs`
   with NPC's `_pair_samples`, `_prepare_pair_reads`, `_prepare`,
   `_observe_pair` and `_eligibility`. Both sides can acquire
   `runtime_actor` and query CHAR. Trace `scripts/npc/runtime_actor_read.gd`
   and `scripts/char/actor_state.gd`. Determine which facts actually overlap.
   Encounter and perception capabilities have different contracts. Count
   repeated validation, detached copies and batches discarded on callbacks.
   Time `_call` including its error monitor and request copy, and separate
   that overhead from work inside the provider.
3. Split `_geometry`, `_observe`, `_accept`, prediction, Stealth and practice.
   Check `scripts/move/actor_placement.gd` → `sensory_poses` and
   `scripts/loc/dungeon_assembly.gd` → `sensory_paths`. Distinguish building
   and validating queries from doing physics and applying the results.

A promising experiment is to have the qualified stock path prepare narrow
current owner facts once for the selected observers, then consume them in
order. Compare it with today's already batched path. Consider cheaper
resident checks or query preparation instead if measurements favor them.
Keep the simplest design that removes substantial work. Remove losing
prototypes and intrusive timing hooks.

## Preserve the delivered work

- [Point 1](../evidence/PH-NPC-SCHEDULING-2026-12-12.md) keeps ordered
  candidates and reconciles late obligations at each consumer.
  [Point 7](../evidence/PH-NPC-STAGGERING-2026-12-12.md) staggered sleeping
  checks. Keep exact phases, independently resolved band and probe periods,
  immediate wakes, first detection, overdue and unpaid probes, active work
  and the separate melee clock. A probe can request full sensing. It cannot
  create an observation, track or roll.
- [Point 3](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md) already let LOC
  share eligible rays. Keep raw geometry and observation distinct, including
  sight suppression, prior contact, noise, alternate senses, cone and range
  edges, participant exclusions, registered doors and walls behind them.
  Preserve live geometry and separate spell authorization.
- Respect the [pure batch contract](../NPC_SENSING_CONTRACT.md#pure-crowd-reads-2026-12-07).
  No borrowed data across an external handoff. A provider or formula call,
  changed read epoch, geometry, session, ticket, grant, actor or content
  invalidates affected facts. Reacquire before continuing. Preserve provider
  error monitoring, callback order, detached public results, point and
  inherited overrides, broader targets, retaliation and loose/mod policies.
  Never infer purity from a method name. Give scratch one owner, named
  consumers and release on invalidation, failure or return. No cross-tick
  observation cache, new history or SAVE fields.
- Keep exact target choice, eligibility, pacification, suppression, illusion
  and counters, practice acknowledgement, RNG order, alerts, memory expiry
  and prediction. Preserve failures and exact retry without duplicate effects.
  Keep [point 2](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md) and
  point 10 movement, including live commitment and same-tick occupancy.
  Keep points 4–6 validation, HUD and CPU billboards, [point 8's 60 Hz](../evidence/PH-PHYSICS-RATE-2026-12-12.md)
  and [point 9 automap discovery](../evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md).
  No throttling, reduced populations, combat changes or retuned DATA.

## Verification

Use isolated storage and logs. Start with `tests/npc_crowd_read_cases.gd`
and the rendered setup below. The crowd-read test subclasses sensing.
If production checks the exact script identity, add a short maintained case
that **proves the new path ran** with the real script. Assert work avoided
and compare it against the ordinary path. Include a callback between two
observers that changes what the second can see or target, a stale binding,
malformed provider output, lost contact, expiry and a retry. Select affected
checks from `tests/npc_pair_sensing_cases.gd`, `tests/npc_runtime_read_cases.gd`,
`tests/npc_sensing_preparation_cases.gd` and `tests/npc_relevance_cases.gd`.
Run short affected checks independently headless and rendered with the
Godot console and `--path main_project -s res://tests/npc_crowd_read_cases.gd`.
Add `--headless` for headless only. Substitute the selected test filenames.
If geometry changes, include `tests/npc_prepared_query_cases.gd`, the real
`-Focus doors` and `-Focus performance-active -ProjectionOnly` as separate
focused checks.

Before production edits, smoke-test with `-SetupOnly` appended to this
command. Stop dependent work on setup failure. Run it without that switch
for fresh before and after timing, free of competing work.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Use the same 20-second flat chase, 45 residents, five pursuing rats,
full AI and adapters, input, seeds, resolution, VSync and instrumentation.
Compare per-stage counts and costs, scheduled mix, probes, rays, travel
and actor outcomes. Give mean, median, p95, p99 and worst for sensing,
physics and frames, plus overruns, multi-step draws and FPS. Separate
profiling from natural timing. Check for cost shifted to other phases.
Repeat matched runs if variance affects the decision. Natural steering
depends on draw timing. Use the fixed controls below for exact equivalence.

Before editing, verify engine, fixture, relevant sources, content and retained
inputs. Point 10's stock and independent mod traces have SHA-256 prefixes
`2ebeddc40b281b99` and `3d48dd66050e2517`. Fixed kiting trace and activity
prefixes are `7bd2221932963c62` and `5fe6109c225e2916`. The successful point 7
mixed writer archive is `c68ed28d27a5b84a`. If stale or missing, create the
needed pre-edit controls without `-BaselineRun`. Use a successful headless
`-Focus relevance-writer -SchedulingOnly` if fresh input is needed. Recheck
the writer on capture changes. Run from the repository root.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-6b14664f62be4cc080713935fa6e2f67
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-mod -SchedulingOnly -IndependentCadence -BaselineRun main_project/tests/.runs/ph-population-headless-0937e06d10c94de4b507b6a8db6d4997
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -TimeoutSeconds 360 -BaselineRun main_project/tests/.runs/ph-population-headless-ae3c2217f3ea4d3ca2e34956fc2b7599
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-30ea4a48237c45d088274022ab628ffe
```

Preserve both 32-tick comparisons and all 720 fixed steps. Compare kiting
actor outcomes separately in `observations.kiting.samples[].results`.
Check restored targets, memory, deadlines, wake, pause, first step,
retry, RNG consumption and retirement through the separate reader.
Keep the distinct full writer opening/acoustic failures and full reader
motion profile-cache mismatch open. Investigate differences without
weakening assertions or treating failed runs as controls.

## Handback

Keep measured gains with matching behavior. If the tested designs lose,
remove them and report the measured constraint and best remaining option.
Explain any tradeoff needing a gameplay or architecture decision before
making it. Update IMP-020, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
affected contracts and a compact evidence ledger with changed files,
input and run IDs, before/after results, reuse limits and open issues.
Include a player check for first notice, breaking sight behind a door,
reacquisition and settled save/load.

Keep the approved GDScript/native split and reference/classic data read-only.
Clean only exact task-owned inactive outputs under AGENTS.md. Leave changes
uncommitted for GitHub Desktop. No delegation or Git history changes.
Preserve existing acceptance and open human, PH, real-provider, IMP-024
and M2 gates. Comprehensive verification, broad sweeps and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
