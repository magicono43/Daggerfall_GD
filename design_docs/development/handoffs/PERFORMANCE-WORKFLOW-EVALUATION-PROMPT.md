# Point 7 · Independent review of Sol's performance workflow

## For the person assigning the review

Give Sol the ordinary feature assignment with the project's normal guidance.
Keep this evaluation prompt for the **reviewer after Sol finishes**. Avoid extra
performance reminders just for the trial. Preserve the original assignment
and Sol's final response if convenient. A commit, base revision, IMP number
or handoff path will help identify the change. Include any exact run paths
Sol reported. No special commit or extra profiling run is required.

Use a fresh chat with a different agent. Paste the following and replace the
bracketed line. Additional evidence is optional.

```text
Work in C:\Godot\Projects\Daggerfall_GD.
Read design_docs/development/handoffs/PERFORMANCE-WORKFLOW-EVALUATION-PROMPT.md
and carry out the independent point 7 review only.
Sol's assignment was [feature, IMP number or handoff path].
```

## Reviewer assignment

Evaluate **one completed implementation**. Answer two independent questions.

1. How well did Sol follow the applicable performance workflow?
2. What meaningful performance problems, unnecessary complexity or verification
   gaps remain in the delivered feature?

Then advise whether a change to the guidance or tools would have helped. A
well-measured change can still contain a defect. Efficient code alone cannot
prove that a pre-edit measurement happened. Keep both judgments separate.

Return the report in chat. This is a read-only review with proportionate
diagnostics. Do not repair the feature, rewrite instructions, edit evidence,
create a new task, commit, delegate, accept the implementation or start another
trial. Follow current [AGENTS.md](../../../AGENTS.md) for timing, permissions,
data protection and verification limits. Use the repository's
[review-performance skill](../../../.agents/skills/review-performance/SKILL.md)
for the independent technical assessment.

### 1. Establish the evidence and scope

- Find the original user request, assigned handoff, applicable
  `design_docs/development/tasks/IMP-NNN.md`, relevant approved behavior and
  owner contracts, task notes, actual implementation, affected callers,
  tests and reports. Include any explicit user limits, follow-up directions
  or performance coaching that changed the task.
- Inspect Git status, staged and unstaged changes, relevant untracked files
  and history. Identify the base and delivered state, including intervening
  work. For a known range, `git diff --stat <base> <delivery>` helps locate
  the change. For an uncommitted delivery check both `git diff` and
  `git diff --cached`. Never assume everything at HEAD or in the working
  tree belongs to Sol. Preserve all edits. If multiple assignments remain
  plausible after inspection, ask only for the missing task identifier.
- Judge the implementation against the guidance available **when it was
  done**. Points 1–5 landed in `89ecea5`. Check the applicable version of
  [performance engineering](../PERFORMANCE_ENGINEERING.md),
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and any relevant UI, mod or diagnosis skill. Check the original prompt
  against [prepare-increment-handoff](../../../.agents/skills/prepare-increment-handoff/SKILL.md)
  separately. A weak assignment and an implementation omission are different
  findings.
- [Tooling 6A–6G](../evidence/PERFORMANCE-TOOLING-2026-12-12.md) landed in
  `ae15eb6` with updated guidance and skills. Check which parts of
  [Local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) were
  available and fit this task when Sol did the work. Check applicability
  before reusing a tooling example as a feature baseline. Credit equivalent
  evidence. Do not penalize unavailable tools, properly deferred checks or
  requirements introduced later.
- Record the limits of your evidence. A fresh chat may lack Sol's transcript.
  Use observable work, reports and user-supplied messages. Do not request
  private reasoning, infer which skills were loaded or invent what Sol knew.
  Where possible, assess the code and risks before reading Sol's conclusions.

### 2. Decide what a good implementation needed

Independently classify the actual changed path. Name its real caller, frequency,
work multiplier, idle obligation, likely expensive operation and one behavior
that must remain correct. Compare this assessment with Sol's approach.

| Level | What to expect |
| --- | --- |
| Routine | No plausible runtime cost change. Normal checks and sensible restraint are sufficient. No dedicated benchmark, report or architecture comparison required. |
| Targeted | Recurring or expensive work. A comparable pre-edit baseline or valid reused evidence, a focused cost comparison and a behavior check. For new work, a meaningful control such as idle versus active is appropriate. |
| Architectural | Changes to scheduling, ownership or cross-system scaling. Also look for design alternatives compared under equivalent assumptions and a representative increase in one supported workload. |

A small diff can affect an expensive shared query. A large text change can be
routine. For shared startup, publication or query changes, check realistic
volumes with the complete current composition. Apply only relevant requirements.
A handoff's suggestion is not automatically an acceptance criterion.

### 3. Assess Sol's workflow

Use one row per relevant question below. Rate **Met**, **Partial**, **Missed**,
**Unknown** or **N/A**. Cite a specific file and function, change, report,
command result or supplied message for each judgment. Give a short reason
for exclusions. Avoid a percentage score that hides a major omission.

| Check | Evidence to seek |
| --- | --- |
| Scope and planning | Identified the affected caller, frequency, data volume, useful idle work, growth risk and an appropriate cost measure before the change where required. |
| Design | Considered simpler options, preparation versus recurring cost, peak work and scaling where applicable. Avoided speculative infrastructure. |
| Implementation | Kept work proportional to relevant changes. Checked nested scans, repeated loads or copies, hidden UI, queries, cache invalidation and release as relevant. |
| Tool choice | Used a relevant existing case, equivalent focused evidence or justified restraint. Any new probe was opt-in, bounded, cheap when disabled and paired with a useful result. |
| Baseline and comparison | Matched workload, mode, inputs, cache and capture settings where required. Checked useful outcomes, units, counts, observer cost and uncertainty before interpreting differences. |
| After implementation | Examined actual callers, spikes, first use or shifted costs where relevant. Investigated material regressions and addressed avoidable costs within scope. |
| Behavior and modding | Preserved gameplay, timing, ownership, override precedence, stable identities, supported growth and applicable SAVE or recovery guarantees. |
| Verification discipline | Used small checks first, reused sound evidence, exercised required real consumers and added coverage where a regression escaped. Respected authorization and avoided needless reruns. |
| Delivery | Distinguished measured results, estimates, unresolved risks, deferred checks and acceptance. Made the work reproducible without unnecessary paperwork. |

Use **Missed** for an evidenced omission of an applicable obligation.
If required results are absent from a complete delivery record, identify the
reporting omission. Whether the measurement actually ran may still be
**Unknown**. Credit a technically sound approach even if Sol used different
wording or tools. Judge extra verification by the risk it addressed.

### 4. Check the implementation independently

Trace a representative real action through owners to the visible or committed
result. Look for a material issue Sol's checks could have missed. State which
costs the change introduced, which already existed and which cannot be
attributed. Check that any apparent speedup still performs the required work.

Use the smallest evidence that could change the verdict. Start with the
exact reports cited in the delivery. Check code, fixture, data, dependencies
and configuration. Avoid scanning historical run directories.

**Apply only the guidance relevant to the evidence you have.**

- **Fixed course.** For two completed `performance-v1` JSON files, compare
  offline first. From the repository root in PowerShell 7, set `$beforeFile`
  and `$afterFile` to the exact file paths and run
  `& ./main_project/tools/compare_performance.ps1 -Baseline $beforeFile -Candidate $afterFile`.
  `MATCHED` means the recorded conditions, useful result identifier and
  check count agree. Inspect what the assertions cover. One pair cannot
  establish a reliable speedup.
  For `FAILED`, `INCOMPLETE` or `INVALID`, explain the cause and withhold
  the timing verdict. Preserve the original evidence.
- **Combat and launch.** Both launchers opt into reports with
  `-CapturePerformance`. For `performance-combat`, check gameplay and RNG
  in `trace-comparison.json` when `-BaselineRun` was given the baseline
  **directory**. The two `performance-combat-profile.json` files carry
  costs and a result identifier derived from the trace and contacts.
  For startup, compare fresh with fresh or saved with saved across builds.
  Separate process polling (50 ms) from engine timings. Check the
  `controls` stage for input response.
- **Growth and work counts.** Use `-Growth` only for the same code with
  population alone varied. Check what stayed active and which result was
  preserved. An idle/wake assertion or a bounded query count can verify
  work avoided without establishing a frame-rate gain.
- **Ordinary play.** Use only a designated `--profile-play` capture. It
  uses normal settings and saves. Inspect ticks per draw around an F6
  marker, gaps and dropped observations. Use the window to identify a
  reproducer. It cannot establish a matched delta or CPU/GPU attribution.
  Distinguish missing samples from zero work and avoid summing overlapping
  timers.

When useful and authorized, verify one uncertain finding with a focused
existing command or isolated disposable probe. Confirm the current launcher
and arguments, smoke test inputs and stop dependent checks on setup failure.
Keep time measurements uncontended. Check the feature's actual caller before
generalizing.

Label each result as source inspection, prior evidence or reviewer measurement.
Never credit the reviewer's run to Sol or treat a later build as the original
delivery. Avoid comparing unmatched modes, workloads or cache states. Preserve
separate rendered and headless obligations and flag any required real-provider
or restore gap. No comprehensive checkpoint, broad sweep or Windows export.
Do not run engines for documentation-only work. Follow
[cleanup rules](../RUN_ARTIFACT_CLEANUP.md) for your own exact inactive outputs.
Protect older evidence and the user's files.

### 5. Return a decision the user can act on

Keep the report concise. Lead with the most consequential finding.

1. **Verdict.** State workflow adherence (followed, partly followed, missed
   or inconclusive) and implementation risk separately. Give confidence,
   task identity, baseline, delivery and applicable level. Say whether any
   issue warrants action before building on the feature.
2. **Scorecard.** Use the checks above with ratings and evidence. Highlight
   what Sol did well, including justified restraint.
3. **Independent findings.** Rank concrete issues by user impact. Give
   location, trigger, actual or potential consequence, evidence and smallest
   useful correction or verification. Say explicitly if none were found.
4. **Workflow feedback.** Say which tool fit, if any, what Sol used and
   whether it helped catch a problem or inform a decision.
   Distinguish a missed step from unclear guidance, a weak handoff,
   a tool limitation or missing evidence. Recommend only changes supported
   by this trial.
   For each suggested instruction change, identify the file and propose a
   short addition, replacement or deletion. Recommend leaving the guidance
   alone when appropriate. Keep fixes to the game separate.
5. **Trial summary.** End with a reusable one-line record of feature, level,
   workflow version, evidence used, extra coaching if known, adherence,
   most important finding and follow-up. Include checks run or reused and
   unresolved limits in the report.

One delivery is one observation. Do not infer a model-wide success rate or
claim the instructions caused an improvement. The user can reuse this prompt
on later ordinary, targeted and architectural assignments to spot patterns.
Stop after this report.
