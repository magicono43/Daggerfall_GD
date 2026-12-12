# PH performance 7 — spread sleeping NPC checks across physics ticks

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this assignment, **implement
and measure deterministic staggering of sleeping NPC proximity checks and
far sensing probes** in ordinary Privateer's Hold play. Keep physics at
**60 Hz**. Leave changes uncommitted for the user's review.

## Decision and scope

On 2026-12-12 the user delegated the adoption decision to the implementing
agent after discussing the possibility of changing the tick of first detection.
Use engineering judgment. You may retain staggering in production if it
meaningfully smooths peaks, preserves the existing response bounds and passes
the gameplay and continuation checks below. Otherwise keep the current timing
and deliver the measured result. Explain the decision either way.

Only the **phase of routine sleeping checks** is in scope. A persistent
opportunity may be sampled earlier or later. A brief glimpse or sound may
fall between different samples. Measure both effects and explain any changes
to subsequent decisions or RNG. Do not move active sensing, tactical clocks,
melee opportunities or owner obligations to make timings look better.
Leave any physics-rate decision for a separate assignment.

## Start from the delivered code

Preparation observed clean HEAD `c8748c4`. Recheck status, history and
interfaces. Preserve later work. Start with [IMP-020](../tasks/IMP-020.md)
and its linked NPC-007 through NPC-011 and COMBAT-015 specifications. Follow
[approved GAD-01 through 05, 07, 09 and 10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
[relevance](../NPC_RELEVANCE_CONTRACT.md), [sensing](../NPC_SENSING_CONTRACT.md),
[construction](../NPC_CONSTRUCTION_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md),
[spells](../ENEMY_SPELLCASTING_CONTRACT.md), [attack timing](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md) where affected.

Keep the previous six changes in the measured workload.

1. [Scheduling, f7bced8](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
   prepares ordered candidates, shares due work and reconciles live
   obligations at each consumer. Change how routine checks become due.
2. [Movement, 63e331f](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
   keeps first-fragment reuse, current poses, callback fences and commitment.
3. [Sight and hearing, ec64fc7](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md)
   shares one eligible LOC ray within an observation. Preserve door fallback,
   prior-contact hearing and separate raw and observed channels.
4. [Validation, ad087e6](../evidence/PH-VALIDATION-POLICY-2026-12-12.md)
   keeps the compiled matcher, gait bounds and closed activity checks.
5. [HUD, 020d8e8](../evidence/PH-HUD-UPDATES-2026-12-12.md) separates
   layout, input and content while retaining live presentation.
6. [Sprites and scenery, c8748c4](../evidence/PH-SPRITE-BILLBOARD-2026-12-12.md)
   retains cheaper sprite reads, shared clocks and CPU billboard orientation.
   Use build **B** as historical context. GPU experiment G failed Enhanced
   image comparisons and was discarded.

## Confirm the remaining peaks

Point 6's unprofiled B run is in
`main_project/tests/.runs/ph-population-rendered-f70847104be54628b66b3026c93b03de/natural-frames.json`
(SHA-256 prefix `cd854bf69d630eda`). Its 1,201 physics ticks included 14,080
band checks and 12,101 probes. Times are ms per tick.

| Band checks per tick | Ticks | Physics mean / p95 | Sensing mean | Melee mean | Over 16.67 ms |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 0 | 881 | 11.772 / 14.420 | 2.557 | 0.713 | 5 |
| 44 | 320 | 14.916 / 18.575 | 4.131 | 1.949 | 35 |

All-tick p95 / p99 were **16.148 / 18.632 ms**. Frame p95 / p99 were
**29.359 / 33.502 ms**, with 128 two-step draws in 1,073 intervals and
53.66 FPS. The stock melee opportunity period also happens to be 62.5 ms.
The two costs coincide here. Attribute them separately.

Before production edits, smoke-test the following command with `-SetupOnly`
appended. Record a fresh baseline without that switch, then a matched
candidate. Stop dependent work on fixture failure and isolate the cause.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Match point 6's flat 20-second run, full adapters, all AI, 45 bodies/sprites,
five pursuing rats, DATA opening, zero gameplay seed, cosmetic seed 241216,
running/look driver, D3D12 Forward+ UHD 630, 1152 × 648, VSync on, max FPS 0.
Record differences. Use isolated storage and logs. Keep timing runs free
of profilers, extra instrumentation and competing jobs. The extra
`scheduled()` call in `tests/ph_rat_frame_cases.gd` is after physics timing.

## Implementation guidance

Paths below start at `main_project/`. Trace `scripts/npc/sensing.gd::advance`
through `scripts/npc/relevance.gd` and the actual consumers. DATA owns
`scripts/data/npc_relevance.gd` and `content/npc/relevance.json`. The stock
band default and explicit probe period are both 62,500,000 eligible ns,
or **3.75 physics steps**. Today `_cadences` groups bands by period and
`_probes` advances to the next global multiple. Moving one alone can split
a shared pose read into two and leave most of the spike.

1. Derive a reproducible offset once per applicable binding from stable,
   restorable identity. Verify identity across hydration, reordered rosters,
   additions and removals. Avoid runtime object IDs, iteration positions,
   random draws and wall time. Prefer sharing a phase when periods match.
   Keep different periods independent. For example, compare the integer
   quotients of `previous_elapsed + offset` and `elapsed + offset` by the
   positive period, with `0 <= offset < period`. Handle the initial check
   separately. A fixed four-tick round robin would change frequency.
   No accumulating drift, debt or catch-up bursts.
2. Preserve immediate first classification and applicable first probe,
   hysteresis and strict range boundaries. Leave near and active work on its
   current schedule. Cover sleep, wake, re-entry and forced-work transitions
   without adding a grace period. A suppressed probe stays unpaid and must
   be reconsidered promptly once eligible. A probe only permits ordinary
   sensing. It cannot grant a target, observation, roll or attack.
3. Preserve point 1's ordered base and late additions at sensing, spells,
   activity, melee and movement. Include provider obligations, retaliation,
   useful pursuit, impulses, routes, pending decisions and delivery. Retain
   live CHAR/MAGIC restrictions, conservative broader senses, infighting,
   custom fallbacks, rejection, exact retry and callback invalidation.
   Keep sleeping cooldowns and restrictions in `scripts/combat/enemy_attacks.gd`.
   Never repurpose `_phase_origins`, which belongs to first COMBAT timing.
4. Retain same-call pose batching and the earliest-due optimization where
   useful. Measure added scans if checks now fall on every tick. Keep only
   current derived membership and deadlines. Document each owner, consumer
   and release on replacement, failure, geometry change, removal or retirement.
   No parallel roster authority, completed history or stale pose reuse.
5. Preserve `band_ns: 0`, independent modded periods, `always`, unbound
   archetypes, installed/loose precedence and policy identity. Document a
   reproducible aligned comparison. If exposing phase control, use the
   existing validated DATA boundary and test invalid publication and recovery.
   Check native policy equality before changing a bundled record. Avoid
   unnecessary schema changes, migrations and compatibility breaks.

## Focused proof

- Extend `tests/npc_relevance_cases.gd` first. Run with Godot
  `--path main_project --script res://tests/npc_relevance_cases.gd` in
  independent headless and rendered processes. Keep aligned assertions.
  Compare candidate deadlines with an independent integer reference. Test
  exact boundaries, variable and long packets, pause, retry, mixed periods,
  suppression/release, churn and failures. Show no starvation, no duplicate
  checks per actor per packet and a maximum wait of the relevant period
  plus tick quantization for a continuously eligible opportunity.
- Exercise real PH entry and a controlled crossing near a check boundary.
  Include a persistent approach, transient exposure, prior-contact hearing,
  an occluding door and an immediate forced wake. Record the first eligible
  interval, actual sample, first observation and gameplay effects. Separate
  controlled evidence from ordinary play.
- Use the population launcher with `-Mode headless -SchedulingOnly` for
  both `-Focus performance-active` and `-Focus relevance-mod`. These 32-step
  traces use `tests/ph_population_performance_cases.gd`. Capture controls
  before edits. The mod fixture resolves to loose `always`, so add a
  nontrivial modded cadence case. Require exact unchanged controls and
  deterministic candidate repeats with `-BaselineRun` and a successful
  matching root. The trace includes deadlines. For aligned versus staggered
  comparisons separately identify the first changed sample, then trace any
  downstream differences in selections, memory, poses, vitals, spells,
  combat and RNG. Keep the original strict comparator intact.
- Preserve sensing v2, v3 with `npc-relevance-state-v1` and the peace wrapper.
  Check `scripts/combat/npc_native_links.gd`, near membership, policy origins,
  saved probe deadlines, pending wake and exactly one COMBAT phase or
  unassigned origin. Rebuild derived offsets from current state. Do not
  silently reset a saved deadline. Use a fresh mixed save and separate
  reader for the candidate.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-writer -SchedulingOnly
```

Use its successful root as `-SourceRun` for a new process with
`-Mode rendered -Focus relevance-reader -SchedulingOnly`.
In `tests/ph_population_relevance_cases.gd`
the existing reader expects the next global multiple. Retain that
expectation for aligned cases. Compare staggered continuation with
uninterrupted play across several windows, including pause, first tick,
retry, wake delivery, point 6's restored sprites and scenery, and no replay.

Also check a supported pre-change generation. Point 6's rendered reader
used the following successful mixed writer (332 checks). Recheck its
inputs and archive before reuse.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-5e390d3796744e57bf9fce9ebfb0a832
```

The unrelated full writer's opening/acoustic assertions and full reader's
motion profile-cache issue remain open. Never use a failed writer.

## Adoption and handback

Compare all-tick and frame mean, median, p95, p99, worst, over-step counts,
multi-step draws and FPS. Show per-tick distributions of band checks,
probes and pose requests, total work per eligible second, sensing and melee
costs, and comparable pursuit and travel. Once staggered, a binary quiet/due
split can be misleading. Check for higher average cost, new spikes, slower
ordinary frames or shifted work. Repeat a matched pair if variability could
change the decision. No promised FPS gain or invented acceptance budget.

Update [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), IMP-020,
affected contracts and a compact ledger with the adoption decision, behavior
tradeoffs, files, commands, identities, evidence limits and player review route.
Reuse unaffected evidence. Use GDScript and keep classic/reference data
read-only. Clean only understood inactive task-owned outputs. No historical
inventory, delegation, commit, push or branch change. Preparing this prompt
starts no implementation or tests. Prior IMP-020 acceptance stands. Human
review, PH, native joint and milestone gates remain open. Comprehensive
verification, broad sweeps and Windows exports remain **deferred, awaiting
explicit user instruction and authorization**.
