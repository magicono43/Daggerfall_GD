---
name: diagnose-regression
description: Isolate previously working behavior that now fails, distinguish fixture drift and verify authorized repairs. Excludes routine delivery and cosmetic polish.
---

# Diagnose regression

Investigations and explanations default to read-only. A fix request covers
focused repair and verification. Preserve user work, the checkout and original
failure evidence. Follow [project scope and permissions](../../../AGENTS.md).

## Establish the failure

- Start from the first divergence in [available evidence](../../../design_docs/development/TARGETED_VERIFICATION.md#read-verification-output).
  Check surrounding logs, reports, diffs and callers before asking for known
  information. Follow setup and indirect causes even outside the recent diff.
  Capture trigger, expected and actual behavior, environment, data, configuration
  and available last-good and first-bad evidence.
- Reproduce through the real entry or responsible owner with controlled inputs
  and disposable storage. Preserve the original report before edits. Check
  invocation, fixture age, unavailable dependencies, environment mismatch and
  unrelated diagnostics. Implementation changes alone do not establish test drift.
- Follow [small checks and evidence reuse](../../../design_docs/development/TARGETED_VERIFICATION.md).
  Smoke test the failing branch before an expensive journey. Preserve the route
  observation and iterate on a short maintained reproducer or selectable stage.

## Narrow the cause

Choose discriminating checks for specific hypotheses. Trace the responsible
requests across lifecycle, stale callbacks, publication/override precedence,
persistence and retries as relevant. Follow evidence into adjacent changes.
Use Git history and diffs read-only, with isolated snapshots if needed and
authorized. Nearby commits or warnings alone establish no cause.

For slowdowns use [local profiling](../../../design_docs/development/PERFORMANCE_ENGINEERING.md#local-profiling).
Start with the applicable `verify_performance.ps1` case or owner check. Use F6
for a hitch without a fixed course and `compare_performance.ps1` offline for
completed reports. Incomplete windows cannot clear a regression.

Match workload, build mode, cache and useful outcomes. Check inputs and first
divergent owner result on mismatch. Separate calls per operation from cost
per call, cold start from steady work and individual spikes. Vary one cause
and measure both stage and caller. Compare retained memory at equivalent
settled points after release. Separate observations from hypotheses and name
the smallest check to distinguish remaining explanations.

## Repair if authorized and report

Correct the cause at the owning boundary without changing accepted behavior
or refactoring unrelated code. Fix helpers only for invocation or expectations
inconsistent with approved behavior. Preserve test intent. Add maintained
coverage for escaped defects, favoring repeatable work counts plus behavior
assertions for wasted work.

Show the reproducer passing and check affected callers, relevant rejections,
interruptions, retries, real routes and restores. Keep cosmetic checks
proportionate. Batch repairs and update the existing task ledger with evidence
identities and reuse limits. Preserve unaffected modes and generations.

Report trigger, cause, change, verification and whether the defect predates
recent work or remains unattributed. For cost claims include operation, workload,
samples, units, limits and shifted cost. Follow shared cleanup and Git rules.
Proceed with authorized work unless a material decision is missing.
