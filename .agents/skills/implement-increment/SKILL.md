---
name: implement-increment
description: Deliver a scoped implementation increment with cost-aware design, targeted verification, evidence reuse and an explicit record of open gates. Use for incremental delivery or an authorized checkpoint.
---

# Implement increment

Read the assignment, relevant owner contracts, approved decisions and delivered
prerequisites. Follow project instructions for timing, implementation, Git and
acceptance. Define what must work through the actual entry point and which
earlier gates this delivery needs. Distinguish an intermediate increment from
a final checkpoint. Neither grants permission for comprehensive verification
or user acceptance.

In Daggerfall_GD apply **Default UI fidelity** in `AGENTS.md` during initial
implementation, including incidental text and HUD feedback. Trace the pinned
DFU interaction and its resources before choosing a layout or wording. Define
the expected player-visible states and how mods can replace the defaults.

## Plan the cost before editing

Trace the operation from caller to consumer. What triggers it, how often, at
what volume and with what idle obligations? Separate preparation and
candidate selection from first use, ongoing work and release. A cheap
lookup can still trigger a costly decode for each selected item.

- **Routine** with unchanged cost needs only inspection and normal checks.
- **Targeted** recurring or expensive work needs a behavior to protect, a
  measurable cost and a starting case. Capture or verify a comparable baseline
  now. For a new feature, compare the existing path with the added work or
  use idle and active cases. State any missing baseline.
- **Architectural** changes also need a comparison of viable designs under
  the same assumptions. Choose a representative increase in one relevant
  input. Include preparation, peak work, memory and recovery in the decision.

Keep targeted and architectural plans in existing task notes. For architecture,
record the alternatives, the growth case, measured results and why the chosen
design fits. Consult the project's performance guide where available.

In Daggerfall_GD the Local profiling section of
`design_docs/development/PERFORMANCE_ENGINEERING.md` lists supported courses.
For a targeted change, reuse a relevant owner counter and assertion or add
a gated sample to that fixture. Match `-CapturePerformance` on both runs and
retain the ordinary behavior trace. Reserve `-Growth` for population changes
on the same code. Routine changes need no profiler run.

## Implement through the real owners

Keep repeated work proportional to relevant changes. Check for repeated full
reads, nested scans, allocation, unnecessary wakeups and hidden presentation.
Preserve mandatory background behavior. Define invalidation and release before
reusing preparation. Keep measurements bounded and opt-in. Prefer a simpler
design when the added complexity has no demonstrated payoff.

## Verify the increment proportionately

- Trace changed signatures, results and handoffs through callers, overrides
  and inherited fixtures. Parse-check entry scripts early. Exercise success
  and failure through the smallest real caller.
- For UI, compare the actual stock render and behavior with the reference
  states before delivery. Correct discrepancies, check a relevant override
  when that path changes and show the result. Keep later polish focused.
- Start with the smallest meaningful owner/interface check. Smoke test fixture
  startup, resources, preconditions and the intended branch before a long route,
  simulation or cold-load course. When content or shared providers change,
  check affected fixture assumptions, including stock counts and cache state.
  Stop dependent assertions if setup fails.
- Isolate failures in short maintained tests or selectable stages sharing the
  existing assertions. Repair and retest a bad fixture at that level before
  replaying its long journey; keep product and fixture failures distinct.
- Batch compatible fixes, pass their small checks, then run the affected course
  through real interfaces. Establish the required success, rejection, interruption
  and retry behavior without replaying every scenario after each local repair.
  For cancellable operations, check what survives suspension and resumes
  after cancellation, then what replacement or retirement must release.
  Identify controlled providers and unavailable real integrations honestly.
- Expand focused checks when a prerequisite depends on shared startup,
  publication, persistence, native builds, platform behavior, input, lifetime or
  cross-owner commitment. Preserve named real integrations and earlier gates.
  Record unavailable checks and separately authorized broader work as pending.
  Fix failures within scope or report them. Keep assertions intact.

## Check the final cost

Review the final diff and callers. For targeted or architectural work, compare
the chosen signal with matched inputs, including idle, first use and repeated
or peak activity as relevant. For architecture, vary the selected input and
compare how the work grows. Confirm equivalent outcomes. Look for stalls
moved to another consumer, spikes hidden by averages or state surviving release.
For a new regression, isolate its cause, fix avoidable cost introduced within
scope and repeat the affected check. Add maintained coverage for escaped
defects. Report any unresolved tradeoff or missing measurement.

## Reuse evidence and preparation carefully

Map changes to the behavior, callers, data, fixtures and configuration they
can invalidate. Reuse unaffected passes with the original identity and reason.
A shared filename or new whole-file hash alone does not invalidate a course.
Revalidate prepared artifacts against their inputs and expected outputs.

Independent headless, rendered and separate-process restore obligations apply
to delivered scope. Rerun affected modes when behavior changes. Reuse saved
generations under compatible formats and definitions. Preserve real-provider
gates and never count failed, interrupted, missing or stale evidence as passing.

Keep one compact ledger in the existing progress record. Identify the code,
inputs, checks, outcomes, evidence reused and open obligations. Include
relevant working-tree changes. For measured work give the workload, units,
before/after or control comparison, behavior verified and remaining risk.

## Handoff, cleanup and acceptance

State what changed, what passed, what remains deferred and whether the next
increment can use this delivery as a prerequisite. Provide a short human review
focused on this increment's behavior; distinguish simulated input from physical
device testing. Use an available UI-polish workflow for small visual iterations.

Distinguish implemented, targeted-verified, combined-checkpoint-verified and
user-accepted status. Intermediate increments may be accepted in their documented
scope while combined verification remains deferred. Parent completion requires
its applicable final checks and the project's user-acceptance process.

Record exact output roots as the current task creates them. Preserve compact
reports, identities, necessary reviewed captures and unique inputs; clean only
those understood inactive task-owned outputs under existing authorization. Reading
older evidence does not assign its root for cleanup. Do not inventory all historical
runs, rehash untouched evidence or calculate global allocated storage at handoff.
An existing size warning is separate maintenance backlog, not a new task. Retain
a full build only for active review/debugging with a purpose and expiry. Protect
unique inputs, active/uncertain roots, external data and user work.

Leave commits and pushes to the user unless explicitly authorized. This skill
adds no permission gate: proceed with already-authorized implementation, targeted
checks, routine fixes and cleanup. Respect host-enforced permissions; request
user input only for a concrete missing requirement, material design conflict or
authorization that is actually absent.

## Daggerfall_GD context

Follow AGENTS.md, the assigned IMP task and handoff. Preserve Windows-first,
owner and mod requirements. Check shared paths with realistic full composition.
Keep playable entry, native SAVE and milestone claims within demonstrated scope.
