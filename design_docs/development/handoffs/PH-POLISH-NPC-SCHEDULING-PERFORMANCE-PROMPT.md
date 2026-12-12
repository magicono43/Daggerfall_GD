# PH performance — NPC scheduling and relevance at 60 Hz

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read
`AGENTS.md` and use the repository's implement-increment workflow. Give the
required EST times and estimate. When the user issues this assignment, **implement
and measure** a more efficient NPC scheduler for Privateer's Hold. Keep the
same residents, the same actors selected in the same order at each consumer,
and the same gameplay results for identical inputs. Keep physics at **60 Hz**.

The user is open to replacing inefficient internals. First capture a reproducible
behavior comparison, then change how the scheduler finds work. This is a focused
PH follow-up to [IMP-020](../tasks/IMP-020.md). Preserve its recorded acceptance.
Preparing this prompt starts no implementation, delegation, tests or acceptance.

## Why this goes first

Scheduling determines which actors reach sensing, movement and combat. Establish
that workload before optimizing individual operations. Leave these **proposed
later assignments** out of this change, in recommended order.

1. Simplify movement context and stationary processing, including repeated
   placement reads and validation that disappear with the old path.
2. Reuse compatible sight/hearing queries within a single observation.
3. Reprofile and remove remaining repeated validation, regex compilation and
   policy setup. Avoid tuning code already replaced in steps 1–2.
4. Separate HUD layout, focus and content updates. This can move earlier
   independently if measured separately.
5. Reduce redundant sprite updates, then evaluate GPU billboard orientation.
6. Only if peaks remain, consider deterministic staggering of sleeping checks
   as a separate gameplay timing decision. Reassess physics rate last.

## Starting point

Preparation observed clean Work 86, `0753ae7`. Recheck HEAD, status, callers
and fixture inputs. Preserve later user work. Read the relevant portions of
IMP-020's linked specifications (especially NPC-007 through NPC-011 and
COMBAT-015), approved [GAD-01/07/09/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
the [relevance contract](../NPC_RELEVANCE_CONTRACT.md) and
[state lifetime policy](../STATE_LIFETIME_POLICY.md). Follow the affected
[construction](../NPC_CONSTRUCTION_CONTRACT.md), [sensing](../NPC_SENSING_CONTRACT.md),
[movement](../NPC_MOVEMENT_CONTRACT.md), [spellcasting](../ENEMY_SPELLCASTING_CONTRACT.md)
and [attack](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) boundaries as needed.

The [existing scheduler](../evidence/PH-NPC-RELEVANCE-2026-12-06.md),
[current owner reads](../evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md)
and [traits/audio work](../evidence/PH-STATIC-TRAITS-AUDIO-2026-12-12.md)
are delivered. Bands, due probes, prepared policy bindings, same-call pose
batches and live CHAR ports already exist. Preserve them or demonstrate an
equivalent improvement. The latest natural five-rat sample averaged 26.46 FPS
and 13.998 ms/physics tick. Of 1,202 ticks, 881 with no band checks averaged
13.22 ms and 321 with 44 checks averaged 16.14 ms. Melee also peaks on those
ticks. The whole difference cannot be attributed to scheduling.

In the separate 1,203-tick function capture, relevance `advance` averaged
1.213 ms inclusive, `_sensory_members_current` 2.03 calls/tick, CHAR
`encounter_status` 39 calls/tick and `_forced` six calls/tick. One `scheduled`
read per tick is test observation after timing in `tests/ph_rat_frame_cases.gd`.
Separate observer work from production. Inclusive costs overlap. Use these
as leads and establish the actual pre-change baseline on the working tree.

## Implementation scope

Paths below start at `main_project/`. Trace `scripts/npc/sensing.gd::advance`
through `enemy_construction.gd::sensory_roster` and `sensory_members`, then
`relevance.gd::prepare`, `advance`, `_forced`, `residents` and `scheduled`.
Follow `required_updates` and actual consumers in `scripts/npc/movement.gd`,
`scripts/npc/spellcasting.gd` and `scripts/combat/enemy_attacks.gd`, including
the physical activity boundary, idle clocks and retry paths.

Aim to replace repeated full scans, temporary membership tables, unions and
sorts with owner-maintained current membership, changes and due work. Choose
the simplest measured implementation. Work through these boundaries in order.

1. **Residency and binding.** Derive stable ordered membership from NPC's
   existing committed residents. Identify all mutations before reusing a
   result. Handle mid-session additions, availability, removal, defeat,
   banishment, operation and requester changes, native association, scope,
   layout, content and owner replacement. Recheck any admission fact without
   complete invalidation coverage. Keep runtime and public results appropriately
   scoped and detached. Never treat a visual revision as proof of eligibility.
2. **Required work.** Keep the interval's base selection and reconcile live
   obligations at each consumer. A single frozen list for the tick would miss
   work introduced by earlier owners. Preserve existing semantics when one
   obligation clears while another remains. Include useful pursuit, retaliation,
   impulses, unfinished routes, choices, contact/media delivery, casting,
   attack admission, draws and pending delivery. Preserve sorted actor order,
   unique membership and current packet checks. Keep owner callbacks ordered.
3. **Due and always-active work.** Avoid iterating every sleeping resident on
   quiet ticks where freshness can be proved. Use the existing eligible-time
   windows, independent band and probe intervals, first check, hysteresis,
   fallback band and immediate wake rules. Process the same due work even when
   many actors are due together. Preserve `band_ns = 0`, arbitrary supported
   mod intervals, `always`, unbound actors, broad target domains, alternate
   senses, infighting and noise acquisition. An opportunity probe only permits
   ordinary sensing. No new observations, RNG draws or catch-up work.

Preserve the following throughout.

- CORE controls eligible TIME packets. Keep pause, exact retry, rejection,
  expiry, callback invalidation and retirement semantics. Preserve
  `scripts/session/m2_encounter_facts.gd::perception_relevance` and its current
  WORLD/ITEM checks, current provider wake requests, validation failures and
  undeclared/custom fallback. Never bypass mod dispatch. Keep DATA publication,
  policy identities, installed and loose overrides in `scripts/data/npc_relevance.gd`
  and `content/npc/relevance.json` intact.
- CHAR and MAGIC retain live eligibility and restrictions. Check
  `scripts/char/runtime_actor_read.gd` for port retirement and fallback.
  Retain cheap live reads wherever change notifications cannot establish
  freshness. Sleeping cooldown/phase advances exactly once through COMBAT and
  still freezes when restricted, including before first tactical use. Preserve
  the actor-local origin until a real phase takes over.
- Keep bodies, collision, movement, active LOS, observations, attack timing,
  audio, game and cosmetic RNG, and presentation behavior unchanged. No culling,
  cadence changes, staggering, new physics rate, reduced population, alternate
  motor, SAVE migration, native rewrite or unrelated performance work.
- Document owner, consumers and release point for each derived index or
  subscription. Retire on removal, invalidation, rebind or disposal. Rebuild
  from current state on load. No second authoritative roster, completed history,
  permanent event queue or new SAVE fields. Preserve sensing v3 with
  `npc-relevance-state-v1`, supported v2 reads and the one-phase-or-origin
  invariant in `scripts/combat/npc_native_links.gd`.

## Checks and measurements

1. **Before production edits**, smoke-test `tests/npc_relevance_cases.gd`
   and the crowd setup. Use disposable APPDATA/LOCALAPPDATA, separate roots
   and independent headless/rendered checks for affected behavior. With the
   project launcher below, add `-SetupOnly` for the crowd smoke. Stop dependent
   checks on setup failure. Add any missing test-only trace fields from step 3
   before recording the fixed-step baseline. Capture the natural baseline
   without the setup switch or extra trace overhead.
2. Extend short maintained cases first. Prove unchanged quiet intervals avoid
   redundant scans/sorts with operation counts. Cover due boundaries, differing
   mod cadences, entry/exit, expiry, multiple wake reasons, removal during a
   callback, work added and settled between consumers, duplicate packets,
   failed delivery/retry, paused time, restrictions before and after first
   combat use and stale bindings. Exercise stock and custom paths. Useful
   neighbors are `tests/npc_runtime_read_cases.gd` and `tests/npc_owner_read_cases.gd`.
3. **Compare behavior at fixed steps.** Use the launcher's `-Mode headless
   -Focus performance-active` and `-BaselineRun` with the exact successful
   pre-change root where applicable. See `tests/ph_population_performance_cases.gd`.
   Record the actual ordered selections at each consumer, wake and deadline
   state without making extra scheduling calls. Compare targets, memory, poses, vitals, movement,
   cooldowns, spell decisions and gameplay RNG. Require exact agreement on the
   same inputs. Use `-Focus relevance-mod` for real installed/loose precedence
   and full-update behavior. Natural frames alone cannot establish equivalence.
4. **Verify native continuation in separate processes.** The launcher supports
   `-Focus relevance-writer` then `-Focus relevance-reader -SourceRun` with
   the exact successful writer root. The [previous failure ledger](../evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md)
   records two active residents against zero expected, raw/pruned acoustics
   and a separate movement profile-cache equality issue. Check pre-change
   assumptions first. Never run a dependent reader from a failed writer.
   If blocked, isolate a short maintained real-provider stage for sleeping and
   engaged actors using the existing writer/reader helpers. Check current
   membership, phase, probe deadline, pending wake where supported, rebuilt
   indexes, first eligible tick, no replay and release. Preserve failing
   comparisons and record limits. Avoid unrelated native or ray repairs.
5. **Measure again at 60 Hz** from the repository root, with demanding runs
   isolated and the same engine, renderer, resolution, VSync, seeds, inputs,
   instrumentation, all AI, flat terrain, 45 bodies/sprites and five pursuers.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Compare before/after natural FPS, frame and physics mean/median/p95, ticks
over 16.67 ms, sensing, movement, spells and melee, separately identifying
quiet and due ticks. Attribute changes with counters or separate matched
`-ProfilePort` captures with a loopback listener. Report work shifted to
other owners and variability. Retain changes with demonstrated benefit and
equivalent behavior. Drop unsupported complexity and explain remaining costs.
Do not invent a performance gate or promise a particular FPS.

## Delivery

Update the relevance contract, PH/IMP-020 progress and a compact evidence
ledger. Include changed files, source/fixture/data identities, commands,
coverage and actual results, state lifetime, unresolved failures, a short
player review route and the next measured bottleneck. Reuse unaffected
evidence after checking relevant dependencies. Run only proportionate
targeted checks. Keep reference and classic data read-only. Compact only
exact new inactive task-owned run roots under AGENTS.md, preserving evidence
and unique inputs. No historical inventory. Leave work uncommitted for
GitHub Desktop. Do not delegate, push or switch branches. Human review and
joint/PH/milestone acceptance remain open. Comprehensive verification, broad
sweeps and Windows exports remain **deferred, awaiting explicit user
instruction and authorization**.
