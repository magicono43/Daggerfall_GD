# Performance engineering

Use this guide with [AGENTS.md](../../AGENTS.md#integration-and-performance-checks)
when planning and delivering a change. Read the sections that match the risk.
An explicit performance review can use [review-performance](../../.agents/skills/review-performance/SKILL.md).
This guide grants no extra implementation, testing or export authority.

## Choose the smallest useful check

| Level | Typical change | Before editing | Before delivery |
| --- | --- | --- | --- |
| Routine | Tooltip wording, spacing or a local correction with unchanged work | Check the caller and confirm why cost should stay the same | Inspect the diff and perform the usual task checks |
| Targeted | A HUD refresh, shared query, save operation or recurring sensor | Choose a specific behavior, cost signal and comparable starting case | Exercise the changed path, including idle or repeat use when relevant, and compare the result |
| Architectural | Changing NPC scheduling, startup dependencies or how moving objects interact | Compare viable designs, identify what multiplies and select a representative growth case | Check behavior, scaling and cost across the affected owners and the real entry point |

Use the highest relevant level for the affected path. A one-line validator
can copy a whole catalog. An extensive text edit may change no runtime work.
Documentation and instruction-only tasks get text, link and structure checks
only. A visual tweak keeps the usual fast preview unless the update path changes.
There is no separate sign-off or new report for routine work.

## Before coding

For targeted and architectural work answer these questions in the working
plan or existing task notes. Keep it short.

1. **Who pays?** Trace one real trigger to its consumer. Include indirect
   calls through signals, queries, scene dependencies, validation and retries.
   Which part runs once, on change, on demand, every frame or every physics tick?
2. **What multiplies?** Estimate calls per update × items visited per call ×
   expensive operations per item. Check for a nested scan inside a cheap-looking
   helper. Separate total residents, eligible actors and actual candidates.
   Consider a supported mod that adds more entries.
3. **What can wait?** Identify the facts that must stay current while hidden,
   idle, paused or blocked. What wakes the system, invalidates cached work
   or releases resources? Which consumers need the result immediately?
4. **What would expose a mistake?** Choose a representative input, an observable
   cost and a behavioral assertion. Reuse valid evidence or capture the baseline
   before replacing the old path. For a new feature, measure the existing parent
   path and the added workload where possible. Label any missing comparison.

For architecture changes compare the simplest viable design with a plausible
alternative against the same cases. Consider preparation, steady work, bursts,
memory, invalidation, mod compatibility and failure recovery. For instance,
compare checking all objects with tracking eligible ones. Include the cost of
maintaining membership on spawn, changes, retirement and restore. Prefer the
simpler design when the extra machinery has no demonstrated value.

## While implementing

| Watch for | Prefer | Check the failure mode |
| --- | --- | --- |
| Per-frame polling or synchronized periodic checks | Work on relevant changes or eligible deadlines under the approved clock | No missed wakeups, late first response, changed RNG order or catch-up after pause |
| One full scan per actor, source or nearby query | Owner-maintained candidates and narrow current projections | Same-tick moves, stale handles, overrides and custom providers remain correct |
| Repeated deep copies, decoding or graph construction | Prepare immutable parts once per valid scope and isolate mutable outputs | Caller mutation, failed replacement or stale content cannot leak into live state |
| Many exact collision queries | Conservatively reject impossible pairs before exact tests | Check swept paths, thin solids, moving peers and saturated results. Unknown clearance must stay uncertain |
| Hidden UI building rows, drawing or loading art | Keep required facts current and refresh affected presentation when needed | Reopening shows current state and does not multiply callbacks or rebuild resources indefinitely |
| Eager dependencies or deferred blocking loads | Prepare what the next usable action needs, then stage remaining work safely | Measure the first handled input and first play. Keep validation, cancellation and publication gates |
| Growing caches, buffers, callbacks or retry records | Define the owner, consumers, invalidators and release event | Sample after settling, reopening or retiring. Confirm stale work is gone and required facts survive |

Before adding a cache, identify which inputs can change and how the owner
knows. Test one valid reuse, one change that forces refresh and the failure
path. A content ticket alone may not describe external source bytes or live
actor state. Follow [state lifetime](STATE_LIFETIME_POLICY.md). Preserve
detached reads, mod precedence and preflight before teardown.

Keep the approved physics rate, gameplay semantics and platform boundaries.
A new thread, native adapter, persistent cache, arbitrary entity cap or reduced
simulation frequency needs a concrete justification and any applicable
approval. Avoid speculative rewrites and unrelated cleanup.

## Before delivery

1. **Verify equivalent work.** Smoke test setup and the smallest affected
   success and rejection cases. Confirm the intended branch ran, the same
   useful result was delivered and required owners still participated.
   A faster run that skipped actors, validation or an effect is invalid.
2. **Compare like with like.** Match engine/build, inputs, mods, settings,
   mode, route, seed and cache state where relevant. Keep timings free of
   competing workloads. Distinguish headless from rendered and first use
   from warm reuse. Reuse unaffected checks under AGENTS.md.
3. **Measure the suspected cost.** Pick the smallest useful subset below.
   Use existing counters first. Keep new diagnostics opt-in and bounded.
   Separate instrumentation overhead from ordinary behavior.
4. **Check the result beyond the helper.** For shared startup, publication
   and query changes use the complete current composition and realistic
   volumes. Check the affected real caller for a stall shifted to the next
   frame, first interaction, release, save or load. Compare one representative
   increase for architectural changes while keeping unrelated inputs fixed.
5. **Decide.** Investigate new regressions and correct avoidable costs introduced
   within the assignment. Retest the affected boundary. If results are noisy,
   say what remains uncertain. Report necessary tradeoffs and out-of-scope
   findings separately. Avoid adding complexity just to improve a microbenchmark.

| Suspected cost | Useful observation |
| --- | --- |
| Unnecessary repeated work | Count calls, records visited, copies, queries or rebuilds per meaningful operation |
| Uneven frame pacing | Measure time per tick or frame including quiet intervals. Compare typical and slow samples, with counts and worst cases |
| Input or startup latency | Time to first accepted action and visible response, validated readiness and first use |
| Retained state | Compare live objects or bytes before, during and after release at equivalent settled points |
| Growth with content | Vary one supported input, such as idle objects with active count fixed, and compare work and total time |

State units, sample count and denominator. A per-call mean can hide rising
call counts. Use percentiles only with enough observations to interpret the
tail. For rare events reproduce the same trigger directly. Never add a child
timer to its enclosing total. Avoid machine-specific pass thresholds without
an approved budget. Favor a durable assertion about work that must or must
not happen, alongside actual timings when speed is the question.

Record a compact entry in the existing task evidence. Include the path and
input identity, comparison and units, behavior preserved, remaining risk and
which earlier observations the change invalidates. Document unavailable
measurements honestly. A controlled check cannot qualify an unobserved real
integration. Broad performance sweeps and exports remain separately authorized.

## Examples from this project

- [Automap discovery](evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md).
  Closed-map discovery still serves gameplay. Test that exploration advances
  while hidden and that presentation catches up on reopening.
- [NPC sensing](evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md).
  Reuse the current observer's setup within its valid interval. Check the
  selected observations and their order as well as the number of owner reads.
- [Breath validation](evidence/LAUNCH-PERFORMANCE-2026-12-12.md).
  Verify that the validator receives only its domain, retains missing-player
  diagnostics and cannot mutate the catalog. Measure construction and release.
- [Lift motion](evidence/DUNGEON-MECHANISMS-CONTINUATION-2026-12-12.md).
  Compare one active assembly with more inactive peers. A blocked lift should
  notice clearance without repeatedly invalidating unchanged map geometry.
  A concise evidence entry could read as follows.

  > In the controlled headless case with one moving trio among 12 bodies,
  > median time fell from 1,058 to 553 µs across 100 samples per run after
  > 10 warmups. The blocked-lift check still detected clearance. Remote pose
  > validation still scales with body count. This isolates mechanism work
  > and does not establish a frame-rate improvement.

- [Combat spikes](evidence/PH-ENEMY-COMBAT-SPIKES-2026-12-12.md).
  Pair ordinary frame samples with specific expensive outcomes. A better
  average can coexist with costly individual events.
