# PH performance 13 — Enemy combat spikes

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this prompt, **profile,
implement and measure a reduction in enemy melee spikes in Privateer's Hold
at 60 Hz**. The user welcomes substantial internal redesign if the gains
justify it. Preserve actual combat timing, outcomes and mod behavior.

## Start from point 12

Preparation observed clean HEAD `df9cff6`. Recheck history, status, inputs
and callers. Preserve later user changes. Start with [IMP-020 increment 4](../tasks/IMP-020.md)
and the shared [IMP-019 physical settlement](../tasks/IMP-019.md). Follow
NPC-014/015, COMBAT-015/016, applicable COMBAT-010/012/013 and approved
GAD-01/07/09/11. Read [attack commitment](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md),
[combat and impact lifetime](../COMBAT_IMPACT_STATE_CONTRACT.md),
[ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
[relevance](../NPC_RELEVANCE_CONTRACT.md#phase-and-continuation),
[spellcasting](../ENEMY_SPELLCASTING_CONTRACT.md), [state lifetime](../STATE_LIFETIME_POLICY.md)
and [native continuation](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md#supported-native-boundary).
Current lifetime rules supersede old completed-action histories.

- Preserve the [existing waiting path](../evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).
  Points 1–3 and 7 keep ordered work, late obligations, movement preparation,
  shared rays and staggered **sleeping** checks. Staggering attack opportunities
  would change decisions and RNG. Keep melee on its existing actor clocks.
- Retain points 4–6 validation, HUD and CPU billboards. Keep [point 8's 60 Hz](../evidence/PH-PHYSICS-RATE-2026-12-12.md),
  point 9 map discovery, [point 10 collision](../evidence/PH-NPC-MOVEMENT-COLLISION-2026-12-12.md)
  and [point 11 sensing](../evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md).
  Current awareness and visual poses cannot authorize physical contact.
- [Point 12](../evidence/PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md) reduced
  ordinary player work. Its separate profile saw two player activity
  settlements during session processing alongside enemy combat per run.
  The explicit enemy and player attack flush sites did not fire. Trace the
  actual owner boundary before blaming or moving that cost.

## Start with four reproducible spikes

Under `main_project/tests/.runs/ph-population-headless-abb704fe76cf4b3ea343d41f632428fe/`,
join `kiting-crowd-result.json` → `observations.kiting.samples[i].phases.enemy_combat_usec`
to `kiting-behavior-detail.json[i].combat`. Both have 720 entries. Use
**zero-based** indices. Compare the same attack ID's marker with the prior
sample, ignoring entry 0 for transitions. Read logical draw deltas from
`rng.sources.combat.logical_count`. Point 12's fixed chase recorded the following events.

| Index | Newly marked actor | Outcome | Enemy combat (ms) | Combat draws in tick |
| ---: | --- | --- | ---: | ---: |
| 65 | enemy-43 | miss | 6.161 | 2 |
| 95 | enemy-15 | miss | 6.198 | 2 |
| 140 | enemy-45 | hit | 8.851 | 6 |
| 208 | enemy-44 | hit | 8.488 | 6 |

The same attack IDs (`enemy-melee-3` through `enemy-melee-6`) went from
wind-up to recovery at these indices in all three retained fixed runs.
These were all four samples over 4 ms in the point 12 candidate. The same
four exceeded 5 ms in point 12's earlier control and point 11's fixed run.
The detailed state hashes agree across all three runs. Eight other new
markers were misses with zero combat draws and cost 1.160–2.443 ms.
Compare those paths. **Did the costly misses reach physical settlement
while the cheaper misses failed the contact check?** The saved outcome
alone cannot distinguish them. Draw counts cover the whole tick.

There is also a recurring cost. Across the 720 steps, 528 with no nonempty
`eligible_offsets` averaged 0.630 ms. The 192 with offsets averaged
2.155 ms, including 180 without a new marker at 2.049 ms. An offset
alone cannot prove that an attack, roll or hit occurred.
Investigate both the peaks and the repeated cost on these ticks.

## Check how often this matters in play

Read `physics[].phases.enemy_combat_usec` from point 12's
[rendered runs](../evidence/PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md#natural-chase).
Keep B1–B3 separate from the [final validator run](../evidence/PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md#final-validator-isolation-check).
Times are milliseconds. Overlap counts combat above 4 ms on callbacks
longer than 1/60 s.

| Sample | Ticks | Mean | Median | p95 | p99 | Worst | Combat >4 ms | Overlap / overruns |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| B1–B3 | 3,601 | 1.052 | 0.739 | 2.340 | 3.578 | 9.827 | 10 | 3 / 22 |
| Final | 1,200 | 1.066 | 0.743 | 2.365 | 3.601 | 8.709 | 4 | 2 / 16 |

Final rendered ID `baf4e17dddfd4c159436e7bf403f2961` has
`natural-frames.json` SHA-256 prefix `c35ff50f344bb51c`. It averaged
59.00 FPS, 12.113 ms physics, 28.801 ms frame p99 and 24 multi-step draws.
Most overruns did not coincide with these spikes. Report the limits of the
gain and any remaining causes. The thresholds here describe the sample.

## Implementation

Paths start at `main_project/scripts/`. Instrument a separate fixed run
before editing production behavior. Attribute each expensive tick to actual
actors and branches. Count calls and time spent inside each stage without
adding nested inclusive durations together. Keep diagnostics test-only.

1. Follow `session/session_shell.gd` from `_after_enemy_spell_decisions`
   through `_advance_enemy_attack`. Separate the boundary check, any
   `ground.retry_activity()`, COMBAT and synchronous listeners. Enemy spells,
   player combat and later presentation have separate timers.
2. In `combat/enemy_attacks.gd` trace `advance`, `_advance_idle`,
   `_advance_waiting` and `_advance_actor`. Distinguish sleeping, waiting,
   due but rejected, admitted, wind-up, marker and recovery work. Measure
   restrictions, current actor/profile reads, `npc/movement.gd::attack_intent`,
   equipment source selection, source revalidation, contact and draws.
   Inspect `session/m2_encounter_facts.gd` and `session/enemy_waiting_read.gd`.
3. In `combat/melee_contact.gd`, count early range rejections, ordered
   contact points, current blockers and actual rays at start and marker.
   Investigate preparing invariant sample geometry or testing candidates
   in order only until success, preserving numeric boundaries, original
   first valid point, failures and custom provider calls. Measure first.
4. Follow `_marker` → `_deliver` → `combat/physical_settlement.gd` →
   `enemy_contact`, `resolve`, `_activity_boundary`, `_settle`,
   `_numeric_context`, `_component` and `release_target`. Separate performed
   activity flush, formula context and rolls, actual owner writes, impact,
   feedback and cleanup. Time `component_settled` consumers. Check if the
   same immutable inputs are built repeatedly for one resolution. Identify
   the cost of misses that reach this owner as well as damaging hits.

Choose the largest measured opportunities. A new internal preparation
path is welcome where facts stay valid. Keep stock shortcuts conditional
on proven owner composition. No sharing live decisions across callbacks,
changed actors, equipment, geometry or commitments. Preserve monitored
custom dispatch, detached public results and installed/loose overrides.
Give new scratch an owner, consumers and release on invalidation or return.
Remove losing prototypes and intrusive timers.

## Preserve combat and continuation

- Keep exact TIME packets, actor order, stock 62.5 ms and authored periods,
  cooldown expiry, bounded chronological offsets, gate then interval RNG,
  packet remainder and one admission per actor per packet. No staggering,
  tick skipping, deferred settlement or new RNG streams. Keep sleeping
  progression, forced unfinished work, pause, paralysis, knockback,
  casting exclusion, movement permissions, interrupts and retirement.
- Capture the original intent and source. Recheck live contact at the
  marker, including protection, strict facing, reach, capsule obstruction,
  doors and current occupancy. Keep door bashing explicit. Preserve all
  miss, blocked, cancelled, zero, ineffective and failure distinctions.
- Keep the stock physical intake boundary before rolls and CHAR writes,
  plus fallback settlement for other providers. Preserve fatigue, wear,
  effects, prevention, health, impulse, feedback and death order. Exact
  retries resume unfinished work without repeating a draw, hit, cue or
  payment. Release completed work. Preserve settled native eligibility,
  rejected pending work and restoration without replay. No new SAVE fields.

## Focused checks

Use isolated disposable storage and logs. Start with the smallest affected
case. Run the Godot console with `--path main_project -s res://tests/enemy_waiting_read_cases.gd`
for the waiting boundary. Select `tests/enemy_activity_boundary_cases.gd`,
`tests/physical_actor_boundary_cases.gd` or `tests/npc_melee_bound_cases.gd`
as appropriate. Run independently headless (`--headless`) and rendered.
Add a short maintained comparison at the actual changed path proving work
avoided, equivalent output, invalidation and rejection. Include same-packet
multi-actor changes and interrupted delivery with exact retry. Check
changed cadence or contact against an authored override.

From repository root, first smoke-test the rendered command with
`-SetupOnly` appended. Stop dependent work on setup failure. Measure a
fresh control **without** that switch before editing and a matched
candidate afterward. Keep timing free of competing workloads.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Use point 12's flat 3 s warm-up and 20 s chase, 45 residents and five
pursuing rats, same engine, adapters, steering, seeds, resolution, VSync
and AI details. Preserve full HUD, sprites, map and gameplay. Compare
per-branch work, travel and encounters. Report mean, median, p95, p99,
worst, counts above 4 and 5 ms, physics overruns and overlap, frame
times, multi-step draws and FPS. Compare matched repeats when rare events
or draw-driven paths could change the decision. Check for shifted costs.
Separate diagnostic timings from the natural runs.

Verify retained inputs before production edits. Point 12's fixed run
predates its final validator dispatch guard. Check compatibility or
capture a fresh control without `-BaselineRun`. SHA-256 prefixes are
`7bd2221932963c62` for behavior, `57a0ab379e94741a` for detail,
`5fe6109c225e2916` for activity and `52b548fab03dfac0` for player steps.
Require the launcher's exact comparisons plus detailed states and
`observations.kiting.samples[].results`. Compare the four indices above,
marker outcomes, draw deltas and other due ticks individually.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -TimeoutSeconds 360 -BaselineRun main_project/tests/.runs/ph-population-headless-abb704fe76cf4b3ea343d41f632428fe
```

For shared physical work use the affected current owner check and the
256-step real two-sided course below. Establish a successful pre-edit
combat control first and append `-BaselineRun` with its exact root to the
second combat run. Compare actual contact events as well as the trace.
If the fixture has pre-existing failures, isolate them before relying on
it. Keep the fixed chase and targeted owner evidence separate.

```powershell
& ./main_project/tools/review_physical_settlement.ps1 -Check -Transient -Headless
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -TimeoutSeconds 360
```

For changes to cadence, retained combat state or continuation, use the
separate mixed reader with the compatible point 7 writer archive
(`c68ed28d27a5b84a`). If capture changes or input is stale, produce a
successful headless `-Focus relevance-writer -SchedulingOnly` input first.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus relevance-reader -SchedulingOnly -SourceRun main_project/tests/.runs/ph-population-headless-30ea4a48237c45d088274022ab628ffe
```

Check restored cooldown and phase, first step, wake, duplicate delivery,
draw consumption and retirement. Keep the separate full writer opening
and acoustic failures and full reader profile-cache issue open. Never
weaken a comparator or reuse a failed writer.

## Handback

Keep measurable savings with matching behavior. If experiments lose,
remove them and explain the evidence. Leave tradeoffs requiring gameplay
or architecture changes for user decision. Update IMP-020, affected
contracts, [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and a compact
ledger with changed files, inputs, run IDs, results, reuse limits and
remaining issues. Include a player check for circling pursuers, stepping
out of reach during wind-up, taking a hit and resuming after a settled save.

Preserve the GDScript/native split. Keep reference material and classic data
read-only. Leave unrelated systems unchanged. Clean only exact new inactive
task-owned outputs under AGENTS.md. No delegation or Git history changes. Leave work
uncommitted for GitHub Desktop. Prior acceptance and open human, PH,
real-provider, IMP-024 and M2 gates stand. Comprehensive verification,
broad sweeps and Windows exports remain **deferred, awaiting explicit
user instruction and authorization**.
