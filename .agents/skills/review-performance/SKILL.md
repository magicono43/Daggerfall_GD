---
name: review-performance
description: Investigate performance bottlenecks, scaling and latency in a feature or design. Use for requested optimization reviews, before/after comparisons or prioritizing refactors. Routine edits use the normal implementation checks.
---

# Review performance

Start with the user's actual symptom or design decision. A review is read-only
by default. Use authorized, isolated diagnostics. Change production code only
when the user requests implementation or repairs. Stay on the affected path.
Follow local verification limits, including separate authorization for broad
sweeps and exports where required. In Daggerfall_GD use AGENTS.md and
`design_docs/development/PERFORMANCE_ENGINEERING.md` from the project root.

## Define the comparison

- **For a proposed design**, compare plausible alternatives on the same workload,
  including update frequency, total versus active population, growth, preparation,
  memory and invalidation. Identify the cheapest experiment that could change
  the decision. Label predictions explicitly.
- **For an existing feature**, start from a real action and a user-visible outcome.
  Compare the relevant states, such as idle versus active, first versus
  repeated use or one active object with more inactive neighbors.
- **For a suspected regression**, match the last known good case and first affected
  case where possible. Check build, content, workload, environment and fixture
  drift before attributing the change. Preserve both observations.
- **For an authorized optimization**, capture or verify a baseline before editing.
  Choose one cause to test and one behavior that must survive. After the
  change, repeat the matched case and check the actual consumer.

## Using the Daggerfall_GD tools

See Local profiling in the performance guide. Choose one relevant selector.
For hitches inspect F6 windows and the number of physics ticks between draws.
For repeatable work compare completed profiles with
`main_project/tools/compare_performance.ps1`. Check the owner outcome, trace
and instrumentation cost before interpreting deltas. Reserve `-Growth` for
a single population change on the same code. Keep manual observations,
process polling and nested elapsed times separate.

For rendering, verify the route shows the effect and triggers the changes
under review. For example, `& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage held`
separates warmed world GPU and render CPU times from draw intervals and
shadow submissions. Check fresh completed samples and a visual witness.
Report unavailable timings explicitly. A held pose cannot establish gameplay
FPS or movement stability. Use the guide's walk example for replacements.

## Find where the work comes from

1. Trace trigger, callers, owner and visible result. Include indirect loads,
   fan-out, validation, callbacks, deferred work and release. Identify what
   must continue while idle, hidden, paused or blocked.
2. Estimate calls per operation, items visited per call and cost per item.
   Look for repeated setup, overlapping scans, deep copies, allocation,
   excessive exact queries, unnecessary invalidation and unbounded retention.
   Test the assumption most likely to fail. Could one supported outlier
   defeat a spatial index? Vary one radius while holding the other ranges,
   population and listener path fixed. For bounded pools separate visits,
   eligible candidates, selected IDs, new admissions, replacements and
   downstream work such as decoding or shadow draws.
3. Smoke test the input and assert the intended work occurred. Use existing
   counters or bounded, opt-in probes. Separate setup from steady state and
   waiting from computation. Use comparable builds, modes, data, settings
   and cache state. Isolate timing runs from competing workloads.
4. Measure the affected stage and its caller. Give units, sample counts and
   the denominator. Compare typical and slow cases where supported. For rare
   events, reproduce the trigger directly. Never sum nested timers or infer
   whole-frame gains from isolated savings. Check whether a faster path moved
   cost to first use, another owner, memory, invalidation or shutdown.
5. Verify equivalent results, including relevant failures and recovery.
   Preserve approved semantics, deterministic order, extension points and
   persistence. Check the real composition where needed. If evidence is
   noisy or a check is unavailable, name the uncertainty and the smallest
   useful follow-up. Stop when the decision is supported.

## Deliver a decision

Lead with what to keep, change or investigate first and why. For each material
finding give the affected code or owner, triggering workload, observed cost
or explicit hypothesis, expected benefit, risk and the test that would
demonstrate success. Distinguish work already addressed from remaining gaps.
Rank by likely user impact and confidence, then order changes by dependency.
Include a simpler option when a redesign has substantial maintenance cost.

For authorized repairs, correct the cause within scope and compare before
and after. Add maintained coverage for missed regressions, favoring stable
work counts plus functional assertions over arbitrary timing thresholds.
Record any tradeoffs, inconclusive results and remaining gates in existing
evidence. Preserve compact outputs and clean only task-owned inactive
artifacts under local rules. Avoid unrelated rewrites and verification.
