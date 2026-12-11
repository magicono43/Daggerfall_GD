---
name: implement-increment
description: Deliver an increment within a larger Implementation task using targeted verification, fresh evidence reuse, and an explicit deferred-check ledger. Use for incremental delivery and its final checkpoint, alongside project-specific engineering instructions.
---

# Implement increment

Deliver a usable increment without repeatedly qualifying the entire Implementation.
Use small checks while editing and the affected real-integration courses when
ready. Keep broader regression/export obligations for a separately authorized
checkpoint; finishing an increment does not authorize that checkpoint.
It does not reduce the increment's required functionality or allow building later
work on an unverified prerequisite.

## Establish scope and the finish line

Read the assigned increment/handoff, the task's relevant specifications, approved
decisions and prerequisite delivery evidence. Use existing project instructions
for architecture, ownership, coding, timing, Git and acceptance rules; do not
duplicate the whole project catalog in the working context.

Identify the increment's deliverables, affected interfaces and acceptance checks.
Determine whether this is an intermediate increment or the final Implementation
checkpoint. Use existing records before asking the user; do not mistake a final
increment for permission to accept the parent task on the user's behalf.

## Verify the increment proportionately

- Start with the smallest meaningful owner/interface check. Smoke test fixture
  startup, resources, preconditions and the intended branch before a long route,
  simulation or cold-load course. Stop dependent assertions if setup fails.
- Isolate failures in short maintained tests or selectable stages sharing the
  existing assertions. Repair and retest a bad fixture at that level before
  replaying its long journey; keep product and fixture failures distinct.
- Batch compatible fixes, pass their small checks, then run the affected course
  through real interfaces. Establish the required success, rejection, interruption
  and retry behavior without replaying every scenario after each local repair.
  Identify controlled providers and unavailable real integrations honestly.
- Default to deferring broad cross-system regressions.
  An increment number, shared filename or handoff template alone is not a reason
  to repeat the entire suite or rebuild every platform artifact.
- Expand checks earlier when a concrete dependency or risk warrants it: shared
  startup/publication, persistence or restore, native/build changes, input or
  resource lifetime, cross-owner commitment, or a platform result needed before
  the next increment can safely proceed. Select the relevant boundary checks;
  a shared path selects an impact assessment and relevant boundary check, not
  an automatic repeat of every journey, restore case, suite and export.
- Preserve explicitly named earlier gates and checks needed to establish delivered
  prerequisites. General regression/export boilerplate should use this cadence;
  a concrete required earlier gate must not be silently waived. Preserve the
  project's execution-authorization rules: a required checkpoint is not permission
  to run it. Explain the actual coverage gap and leave unauthorized broader work
  pending instead of adding a blanket permission request.

Do not skip a failing relevant check because a final checkpoint is planned. Fix
the defect or report the actual limitation. Never weaken an assertion to avoid
testing the behavior the increment is supposed to establish.

## Reuse evidence and preparation carefully

Before repeating expensive work, map the latest delta to the observations it can
invalidate: behavior, callers, fixtures, data, dependencies and configuration.
Retain unaffected passing evidence after checking those dependencies, and add
focused evidence for the changed boundary. A shared filename, new whole-file
hash, documentation edit or late review fix alone does not invalidate every
observation. For example, a validator rejection can be checked without replaying
an unchanged boarding route. Record the old run's actual identity and the reuse
reason; never describe it as execution of the latest build.

Independent headless/rendered and separate-process restore obligations apply to
the relevant delivered scope, not every intermediate edit. Rerun affected modes
or restore cases when their behavior changes. Reuse compatible saved generations
as inputs to reader checks when formats/definitions still match. An executable
or prepared artifact itself is reusable only when its relevant inputs and required
outputs still match. None of this waives named real integrations or makes a failed,
interrupted, unavailable or invalidated result pass.

Maintain a compact verification ledger in the task's existing progress/evidence
record. Add a separate small record only if none exists. Capture:

| Check or scope | Code/input identity and result | Remaining obligation |
| --- | --- | --- |
| Targeted increment checks | Command/report reference; passed, failed or unavailable | Affected follow-up, if any |
| Reused preparation/evidence | What matches and why reuse is valid | Freshness limits |

Use commits plus relevant working-tree/input hashes where needed. Keep this light:
no mandatory whole-history artifact scan, exhaustive repository audit or separate
framework for each increment. Avoid overlapping ledgers with contradictory status.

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

Follow AGENTS.md and design_docs/development/tasks/IMP-NNN.md plus the issued
increment handoff. Keep the existing owner/mod boundaries and Windows-first
requirements. Record deferred regressions and exports in the task evidence, and
use the repository fast-ui-polish skill for suitable presentation iterations.
Do not claim playable entry, native SAVE, parent acceptance or milestone readiness
from a controlled fixture or an intermediate increment's passing checks.
