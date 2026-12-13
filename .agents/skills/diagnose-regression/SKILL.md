---
name: diagnose-regression
description: Reproduce and isolate behavior that previously worked and now fails, distinguish product defects from fixture or environment drift, and verify an authorized repair at the responsible boundary. Use for focused regression investigations rather than routine feature delivery or cosmetic polish.
---

# Diagnose regression

Find the responsible change or boundary with the smallest useful reproduction.
Match the requested scope: an explanation/investigation request is read-only by
default; a request to fix the defect authorizes focused repairs and verification.
Invoking the skill does not itself authorize unrelated mutations.

## Establish a reliable failure

Capture the concrete trigger, expected behavior, actual result and relevant
environment/data/configuration. Identify the last known good evidence and first
known bad state where available. Use logs, reports, current diffs and callers
before asking the user to repeat information already present.

Reproduce through the actual entry point or responsible owner interface, with
disposable storage and controlled inputs where appropriate. Preserve an original
failure report before changing code or fixtures. Distinguish an actual product
failure from a wrong invocation, obsolete fixture, unavailable dependency,
environment mismatch or unrelated known diagnostic. Do not label all failures
as test drift merely because implementation changed.

Smoke test invocation, setup and the intended failing branch before an expensive
journey. After establishing a long reproduction, isolate the discriminating case
at its responsible boundary or a selectable stage. Reuse the original route
observation while iterating on the short reproducer; stop downstream assertions
when a prerequisite fails rather than collecting cascading symptoms.

In Daggerfall_GD see Local profiling in
`design_docs/development/PERFORMANCE_ENGINEERING.md`. For timing changes
start with the applicable `verify_performance.ps1` case or an existing
owner check. Use `compare_performance.ps1` offline when reports exist.
A mismatch calls for checking inputs and the first divergent owner result.
An incomplete window cannot clear a regression. Use a manual F6 marker
to choose a reproducer when a hitch has no fixed course.

## Narrow the cause

Form specific hypotheses and choose checks that distinguish them. Follow requests
across the boundary that owns the result, including lifecycle, stale callbacks,
publication/override precedence, persistence or retry ordering when relevant.
Inspect adjacent changes only when evidence points there.

For a slowdown, match workload, build mode, cache state and useful outcomes.
Compare calls per operation and cost per call. A caller can double the work
without slowing the helper. Separate cold start, steady cost and individual
spikes as relevant. Vary one suspected cause and check both the affected stage
and its caller. For retained memory, compare equivalent settled points after
release. Separate observed changes from plausible explanations and name
the smallest check that would distinguish competing causes.

Use Git history and diffs read-only. Preserve the checkout and historical
evidence. If needed and authorized, use an isolated snapshot for comparisons.
Avoid inferring causation from a nearby commit or incidental warning.

## Repair and verify when authorized

Make the smallest coherent correction at the owning boundary. Preserve accepted
behavior, domain ownership and user changes. Avoid unrelated refactoring. Fix a
test helper only when its expectations or invocation conflict with the approved
behavior, retaining the original intent of the check.

For an escaped functional or performance regression, add maintained coverage
at the boundary that missed it. Check the relevant rejection, interruption,
retry or restore. For wasted work, prefer a repeatable work count paired with
a behavior check. Keep cosmetic verification proportionate.

Show the focused reproduction passing and check directly affected callers. Batch
compatible repairs before repeating a long route or cold-load course. Identify
which earlier observations the delta invalidates; keep other passing evidence
when its behavior, inputs, callers and configuration remain relevant and unchanged.
A shared filename or changed hash alone does not require a whole-course rerun.
Use the real route/affected restore case when that is needed to prove the repair;
a controlled reproducer does not establish unrelated integration readiness.

Record evidence identities and reuse limits in the existing task ledger. Broader
suites/exports need the project's explicit scope authorization; a checkpoint's
being required does not supply permission. Do not reset the ledger or rerun every
mode/generation because one validator or fixture changed.

## Report and clean up

Explain the trigger, cause, change and verification. Say whether the defect
predates recent work or remains unattributed. For performance claims give
the operation, workload, sample count, units, limits and any cost shifted.

Record exact output roots and clean only understood inactive outputs created
by this task under existing authorization. Preserve evidence and unique inputs.
Avoid historical scans, global storage totals and rehashing untouched evidence.
Leave edits uncommitted unless instructed otherwise. Respect host permissions.
Proceed with authorized work unless a material decision is missing.
