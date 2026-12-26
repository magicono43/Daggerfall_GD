---
name: review-performance
description: Assess bottlenecks, scaling or latency for a requested review, design choice, matched comparison or refactor priority. Routine edits use normal implementation checks.
---

# Review performance

Start with the user's symptom or decision. Stay on the affected path. Reviews
default to read-only with authorized isolated diagnostics. Production changes
require a request for implementation or repair. Follow [project verification limits](../../../AGENTS.md#verification-and-completion)
and [performance engineering](../../../design_docs/development/PERFORMANCE_ENGINEERING.md).

## Choose a comparison

- **Design** — compare plausible alternatives on one workload. Include update
  frequency, total versus active population, growth, preparation, memory and
  invalidation. Label predictions and identify the cheapest decisive experiment.
- **Existing feature** — start with a real action and visible outcome. Compare
  idle/active, first/repeated use or fixed activity with more inactive neighbors.
- **Regression** — match and preserve last-good and first-affected cases where
  possible. Check build, content, workload, environment and fixture drift first.
- **Authorized optimization** — establish or verify a baseline before editing.
  Test one cause, protect one behavior and repeat the matched case through the
  actual consumer.

## Locate and measure the work

1. For a reported metric locate its recording site, sampling conditions and
   enclosing loop. Trace trigger, callers, owner and result including indirect
   loads, fan-out, validation, callbacks, deferred work and release. Identify
   duties during idle, hidden, paused and blocked states.
2. Estimate calls per operation, visits per call and cost per item. Check
   repeated setup, overlapping scans, deep copies, allocations, exact queries,
   invalidation and retention. Test the weakest assumption. For spatial outliers
   vary one radius with other ranges, population and listener path fixed.
   For bounded pools separate visits, eligibility, selected IDs, admissions,
   replacements and downstream decoding or shadow draws.
3. Select one [local profiling case](../../../design_docs/development/PERFORMANCE_ENGINEERING.md#local-profiling).
   Smoke test inputs and assert intended work. Use existing counters or bounded
   opt-in probes. Match builds, modes, data, settings and cache. Isolate timing.
   Separate setup from steady state and waiting from computation.
4. For hitches check F6 windows and physics ticks between draws. Compare completed
   profiles offline with `main_project/tools/compare_performance.ps1`. Verify owner
   outcome, trace and instrumentation cost first. Reserve `-Growth` for one
   population change on the same code. Separate manual observations, process
   polling and nested timers. Never sum nested times.
5. Measure stage and caller. Give units, sample counts and denominator. Compare
   typical and slow cases where supported and reproduce rare triggers directly.
   Avoid extrapolating isolated savings to whole frames. Check for cost shifted
   to first use, another owner, memory, invalidation or shutdown.
6. Verify equivalent results, failures and recovery, with real composition as
   needed. Preserve semantics, deterministic order, extension points and SAVE.
   Name uncertainty and the smallest follow-up for noisy or missing evidence.
   Stop once the decision is supported.

For rendering confirm the effect and changes are visible on the selected route.
For example, `& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage held`
separates warmed world GPU and render CPU times from draw intervals and shadow
submissions. Require fresh complete samples and a visual witness. Mark unavailable
timings. Held poses cannot establish gameplay FPS or movement stability.
Use the guide's walk example for replacements.

## Deliver a decision

Lead with what to keep, change or investigate and why. For each material finding
give code/owner, workload, measured cost or hypothesis, benefit, risk and success
test. Separate addressed work from gaps. Rank by user impact and confidence,
then sequence by dependency. Offer a simpler option for costly redesigns.

For authorized repairs correct the cause in scope, compare before/after and
cover missed regressions with stable work counts and functional assertions.
Avoid arbitrary timing thresholds, unrelated changes and unrelated tests.
Record tradeoffs, inconclusive results and gates in existing evidence.
Follow [shared retention rules](../../../design_docs/development/TARGETED_VERIFICATION.md#isolate-runs-and-retain-evidence).
