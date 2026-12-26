---
name: prepare-increment-handoff
description: Write a self-contained next-increment assignment for a fresh chat from delivered prerequisites, decisions and open gates. Preparation grants no implementation or acceptance.
---

# Prepare increment handoff

Write a compact, copyable assignment usable with the repository alone.
Keep the established format. Save to the usual location when requested or
required. Keep completion reports separate and existing prompts intact.

## Identify the next increment

Follow [project instructions](../../../AGENTS.md). Read the IMP task, issued
plan, relevant approved specifications and decisions. Check current code,
delivery and acceptance evidence against roadmap and readiness. Reconcile
older plans with later decisions and delivery records. Explain dependency
order. READY or numbering alone cannot establish delivery. Make blocked work
conditional on its missing prerequisite.

Build from current facts without appending prior prompts or requiring earlier
chats. Preserve durable user decisions, differences, deferrals and verification
cadence. Keep chat-only constraints, unresolved defects, workarounds and
failed approaches worth avoiding with reasons. Separate proposals and open
questions. Resolve routine choices and ask only about material gaps.

## Include in the prompt

Refer once to AGENTS.md and the repository's implement-increment skill for
standing rules. Replace repeated specifications, history and policy text with
the action, its limits and a precise source. Keep unique requirements and
exceptions explicit. State each fact once. Merge or omit headings as useful.

- **Assignment.** Stable IMP, increment and feature IDs, objective, authorized
  deliverables, exclusions, later integrations and observable acceptance
  criteria. Distinguish ordinary behavior from permitted fixture shortcuts.
- **Baseline and reading.** Separate implemented, verified, accepted and pending
  work. Link prerequisite evidence and approval history. Use the
  [indexes](../../../design_docs/indexes/README.md) to find authority.
  Cite paths with headings, decision IDs or symbols and why they matter.
  Separate required reading from background.
- **Implementation.** Map outcomes to entry and caller paths, owners, interfaces
  and consumers. Include user and data/mod constraints, state purpose, release
  condition and SAVE boundaries. For player-facing work link [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
  Give known DFU entry points, screenshot states, approved differences, opt-ins
  and a focused stock render comparison.
- **Verification.** Check fast stages and commands against launchers. Specify
  fixtures, expected results, setup smoke tests, smallest owner/rejection/retry
  cases and batched fixes before the affected real route. Preserve independent
  modes, separate-process restores and named real providers.
- **Evidence.** Link the existing ledger under [evidence reuse](../../../design_docs/development/TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
  Prefer one line per group sharing results and dependencies. Give coverage,
  what passed, failed or remains unverified, evidence paths and identities,
  reuse rationale, freshness limits and invalidating changes. Skip log dumps
  and blanket reruns for hash changes.
- **Completion.** Name documentation, evidence, authorized reviews and repairs,
  focused human review where applicable, cleanup of exact new roots, user Git
  and acceptance steps. Keep deferred broader checks and applicable IMP-036,
  SAVE and milestone gates explicit. Never assign automatic suites, exports or
  every route/save generation after each edit. No routine historical inventory
  or global storage sweep.

For recurring, high-volume or expensive work give caller, frequency, idle
obligation, growth, protected behavior and comparison. Supply a valid baseline
and limits or pre-edit measurement instructions. For architecture add alternatives
and representative growth. Keep routine checks small. For
[profiling](../../../design_docs/development/PERFORMANCE_ENGINEERING.md#local-profiling)
give root, mode, workload, cache, capture options and outcome. `-BaselineRun`
takes a trace directory. Offline comparison takes two JSON files. Separate growth
experiments.

Check as a fresh reader. Verify scope, dependencies, source links, checks and
open decisions. Use repo-relative paths or state the base for copied links.
Keep essential facts inline if a source is unavailable or incomplete. No length cap.

Preparation alone starts no game, measurement, implementation, agent, chat or
message. It grants no acceptance, parent completion, commit or push.
