# Coding agent instructions

## Timing for significant tasks

- For substantial implementation, debugging, investigation, verification or
  multi-step deliverable work, state the current start time in **EST (UTC−05:00)**
  at the beginning. After a brief scope inspection, give a rough elapsed-time
  estimate, preferably a range. Use judgment: work expected to take roughly
  15 minutes or more generally qualifies, as does substantive coding or debugging.
- Use a reliable current clock; do not invent timestamps. Update the estimate
  if findings materially change it. At completion, report the actual end time
  in EST. If stopping with work unfinished, label it a stop time and state what
  remains rather than implying completion.
- Omit timing boilerplate for simple questions, acknowledgments, routine status
  replies and trivial edits. Report timing once per substantial work session,
  not again for every short follow-up within the same task.

## Objective and target

Build the approved Daggerfall-style RPG in **Godot 4.7.2**, progressing through playable vertical slices in [the roadmap](design_docs/development/ROADMAP.md). Prioritize Windows within the verification scope authorized below and preserve the approved platform adapter boundaries.

- Keep `reference_material/` (including `reference_material/daggerfall-unity-1.1.1-cve-2025/`), `base_data_files/`, and external classic data read-only. Use DFU as evidence for specified behavior.
- Create recreation code in `main_project/`, which contains `project.godot` and is the game directory for IMP-001. Repository-relative documentation paths start at this repository root; Godot `res://` paths start at `main_project/`.
- Use **GDScript** for the main game, UI and tools, and **C++ GDExtensions** for native adapters, as approved by the user on 2026-11-18. Follow existing project conventions within that split. Approved mod languages are Luau for restricted scripts and GDScript for trusted scripts. Native media/runtime adapters follow the linked contracts.

## Standing data-source and correction policy

**User clarification, 2026-11-21:** Modding is the highest overall priority.
Exact vanilla Daggerfall values and bug-for-bug fidelity are not project goals;
baseline values are expected to be changed or replaced through mods.

- Choose whichever source makes the most sense for the assigned work: original
  Daggerfall data, DFU packaged data, DFU corrections, or an explicitly documented
  combination. DFU data and corrections are allowed, not merely reference-only.
  Prefer a coherent, usable and moddable baseline that is reasonably consistent
  with related Daggerfall content over unnecessary exact-original parity.
- Use engineering judgment to adopt sensible source data and routine corrections
  within the authorized task. Do not ask for separate permission merely because
  a value/correction comes from DFU, differs from vanilla, or lacks an original
  executable comparison. Explain the choice, check relevant consistency and
  references, and record provenance, licensing and intentional differences.
- Keep baseline choices and corrections explicit and replaceable. Preserve stable
  identities, deterministic publication, correction provenance and later mod/loose
  override precedence. Match a correction's intended input so it does not overwrite
  externally modified values accidentally. Never bake vanilla values into owners
  where the approved data/mod interfaces should supply them.
- This standing authorization supersedes older blanket reference-only wording and
  per-correction approval requirements for routine data/compatibility choices.
  It does not authorize unrelated tasks, material changes to explicitly approved
  gameplay/architecture, unsupported behavior, source-file mutation or false
  readiness claims. Ask only when a concrete material conflict or design choice
  remains; ordinary source selection and consistency fixes should proceed.

See `PROJECT-DATA-D01` in
[GAMEPLAY_DECISIONS.md](design_docs/design/GAMEPLAY_DECISIONS.md). Historical
approvals and execution evidence describe what was adopted at the time; they are
not a standing ban on adopting further DFU data or corrections.

### Unknown classic action records

**User clarification, 2026-11-23:** Unknown action codes in vanilla data must
not by themselves prevent structural import. Retain their original code,
parameters, target address, source identity and provenance as explicitly
non-executing metadata; ignore them for action dispatch and outgoing executable
links. Do not guess behavior, silently turn them into a known action or discard
their records. Keep unknown-action/gameplay-owner readiness pending and expose
the retained records to diagnostics and future mod/owner qualification. Apply
this consistently across the pinned classic corpus, including Privateer's Hold,
and verify the inventory. Known actions retain their required-link checks;
malformed bytes, invalid resources and missing required bindings still fail.
This policy does not automatically permit unknown authored
mod actions to execute or establish gameplay, SAVE or milestone readiness.

The user also authorized DFU's north-facing opening as a documented baseline
difference; do not claim that facing was verified against the original executable.

**User clarification, 2026-11-23 (axis follow-up):** Vanilla dungeon blocks must
not be rejected merely because an action's raw axis lies outside the known enum.
Keep the recognized action, original parameters and required graph-link checks.
Retain exceptional-axis interpretation/provenance separately with gameplay-owner
readiness pending; document applicable DFU defaults and special cases rather than
guessing motion or discarding the action. Verify the complete pinned RDB corpus
and preserve existing identities. Structural import does not certify action
execution, geometry resources, connections, actor placement or SAVE. This does
not waive malformed-data checks or authorize unknown authored action semantics.

## Read the relevant documents

Start with the assigned `design_docs/development/tasks/IMP-NNN.md`. Read its linked feature specifications, applicable approved GAD decisions, prerequisites and supporting contracts. Inspect the affected implementation and callers. Expand into adjacent owners or source analysis when a dependency, ambiguity or failure requires it. Avoid loading the entire design catalog for each task.

For stateful work/handoffs, include each record's purpose, required consumers and
release condition, plus current SAVE boundaries. Check current interfaces before
copying old commands/tests. Discover guidance through explicit current document
roots; do not recurse generated output, caches, reference corpora or archive trees
for a policy audit. Respect tighter user exclusions for the assigned task.

- Gameplay authority lives in `design_docs/design/systems/<SYSTEM>/<FEATURE>.md` and [GAMEPLAY_DECISIONS.md](design_docs/design/GAMEPLAY_DECISIONS.md).
- Architecture authority is the **approved decisions** in [ARCHITECTURAL_DECISIONS.md](design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md). Individual review proposals retain their recorded status.
- Delivery order and acceptance gates live in [TASK_BACKLOG.md](design_docs/development/TASK_BACKLOG.md), [DEPENDENCY_GRAPH.md](design_docs/development/DEPENDENCY_GRAPH.md), [MILESTONES.md](design_docs/development/MILESTONES.md), and [IMPLEMENTATION_READINESS.md](design_docs/development/IMPLEMENTATION_READINESS.md).
- [The second audit](design_docs/development/PRE_IMPLEMENTATION_AUDIT_2.md) records current planning readiness. The first audit is historical. Relevant development contracts refine approved task choices.

## Architecture and ownership

- Give each authoritative fact one domain owner. Use validated owner requests and read-only projections across boundaries.
- CORE owns session lifetime and requester-scoped gates. DATA owns resolved definitions. MOVE owns physical pose, WORLD geography/residency, and LOC layouts.
- CHAR owns actor/vital state, ITEM possessions/custody, MAGIC effects, QUEST runtime facts, FACT standing/politics, LAW legal state, and ECON settlement.
- SAVE coordinates owner-defined snapshots and restore. UI/AV present owner results. Preserve stable identity, scoped callbacks and ordered commitment. Retain outcomes only while outstanding delivery/recovery needs them; restore current state without replaying completed actions.
- Follow task-specific clock, RNG, content publication, settlement and persistence contracts. Never silently redesign approved mechanics or treat reference-source behavior as automatic approval.

## Implementation and dependencies

### State lifetime — user policy, 2026-12-02

- Keep a processing record only until its actual purpose is fulfilled, then remove
  it. Specify its owner, purpose and release condition when designing an interface.
  Exact retries retain only the assigned decisions/results still needed to finish
  outstanding work. Acknowledgement is not a reason to keep a permanent receipt.
- Do not build cumulative action/receipt histories, session-long dedup sets,
  arithmetic replay journals, or checkpoint/hash-chain compaction to manage them.
  A cap that eventually fills is not a lifetime policy. Use current state, scoped
  sequence cursors and the smallest necessary in-flight work.
- Keep actual gameplay facts for their useful lifetime: current pools/practice,
  cooldowns, active effects, item condition, quest/world knowledge, corpse/death
  identity and applicable NPC memory. These are not past-action processing logs.
  Release expired/removed state through its owner; do not erase facts still needed
  by gameplay, a required consumer, or an explicitly supported restore boundary.
- Native SAVE contains current owner state and only supported genuinely unfinished
  work. It does not need completed request/roll/phase trees to prove how that state
  arose. Content fingerprints and capture-coherence checks are not action journals.
- The activity/combat/impact simplifications intentionally break older save formats;
  do not add migrations or restore old history-based tests unless specifically
  requested. An old implementation, handoff or passing report is not authority to
  reintroduce that design. Rebuild relevant tests around purpose and release.
- See [STATE_LIFETIME_POLICY.md](design_docs/development/STATE_LIFETIME_POLICY.md)
  and its current owner contracts. Audit remaining legacy owners when they are in
  an assigned scope; this policy does not authorize unrelated gameplay changes.

### Delivery steps

1. Confirm implementation authorization and delivered prerequisites. READY describes planning status. It does not establish completed prerequisites.
2. Implement the assigned increment through normal entry points. Reuse existing logic and keep changes focused. Preserve user work and unrelated behavior.
3. Use descriptive names, explicit interfaces and readable Godot conventions. Document units, ownership and non-obvious ordering. Avoid speculative frameworks, unrelated refactors and formatting churn.
4. Reuse shared validators and owner contracts. Follow verified dependency waves instead of numeric IMP order. Keep named joint checks open until real providers pass.
5. Pin new libraries, build options and relevant licenses/provenance. Windows export compatibility remains a required gate where specified, but executing export qualification requires the user's explicit authorization below; otherwise record it as pending. Preserve approved media/mod runtime selections. Explain a material dependency or toolchain change before adopting it.

### Integration and performance checks

**Before implementation**, trace the changed operation through its callers.
Identify when it runs, how often, how much data or how many objects it touches,
what must still happen while idle and what could make the work grow. Choose the
level by the cost of the affected path, even for a one-line change. Follow the
relevant parts of [Performance engineering](design_docs/development/PERFORMANCE_ENGINEERING.md).

- **Routine** covers changes with no plausible runtime cost change. Inspect the
  diff and use the normal checks. No separate benchmark or performance report.
- **Targeted** covers recurring work, loading, shared reads, growing collections
  and expensive interactions. Pick one observable cost and a behavior to protect.
  Establish a comparable baseline before editing or use fresh evidence. For new
  work, compare meaningful states such as idle and active.
- **Architectural** covers changes to scheduling, ownership or scaling across
  systems. Also compare viable designs before coding and check how work changes
  with a representative increase in content, actors or callers. Use the
  [performance review skill](.agents/skills/review-performance/SKILL.md) for
  dedicated reviews or when deeper analysis is needed.

For targeted and architectural work, prefer a matching existing selector
from [Local profiling](design_docs/development/PERFORMANCE_ENGINEERING.md#local-profiling).
Reuse owner assertions and traces. Compare completed reports offline with
matching inputs and capture settings. Keep manual hitch windows, matched
timings and population growth separate. If a feature needs a new counter,
pair it with the useful result and keep its observer opt-in and bounded.
These tools do not expand verification authorization.

**During implementation**, keep recurring work proportional to relevant changes.
Separate background obligations from hidden presentation. Check allocations,
broad scans and physics queries. Prefer validated owner indexes and narrow
detached reads over copying catalogs or rebuilding graphs for point queries.
Reuse preparation only when freshness, invalidation, release and recovery are
defined. Preserve mod support, gameplay timing, ordering, collision, validation,
candidate tickets, atomic publication, content locks and SAVE guarantees.

**Before delivery** of targeted or architectural work, check the selected costs
and behavior. Look for spikes and work shifted to startup, first use or another
owner. Investigate regressions and correct avoidable costs introduced within
scope. Record comparisons, tradeoffs and any unmeasured risk in the existing
task evidence. The verification limits below still apply.

- For shared startup, publication or query changes, assess cost with the complete
  current adapter composition and realistic data volumes. A small fixture alone
  cannot establish scaling. Do not invent timing budgets.
- When shipped DATA domains, resources or record counts change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
  Reconcile every delta with the source changes before updating the reviewed
  inventory. Repeat after corrections. Unrelated work keeps its usual cadence.
- For preference UI changes, verify the actual stock control handler through
  its owner interface. Check application independently from persistence,
  including rejection, failed saving and fresh-process relaunch.
- When an integration defect or performance problem escapes existing tests, add
  maintained coverage at the boundary that missed it. Record before/after
  measurements and preserve existing assertions.

## Git workflow

- The user reviews changes, creates commits, and pushes through GitHub Desktop. Leave changes uncommitted unless explicitly instructed otherwise.
- Use Git status, diffs, and history to understand existing work and verify your changes.
- Do not commit, push, switch branches, merge, rebase, or change remotes without explicit authorization.
- Preserve existing user changes. Never discard or overwrite unrelated work.
- Keep classic data, reference material, generated caches, credentials, and machine-specific files out of commits.
- Report changed files, validation results, and remaining issues for the user's review.

## Verification and completion

### Explicit user authorization for comprehensive verification

**User instruction, 2026-11-29:** No agent may start a comprehensive verification
checkpoint unless the user explicitly tells the agent to perform it and authorizes
that specific scope. This applies to every agent, including delegated agents.

- This restriction covers comprehensive feature/project qualification, broad
  regression or integration matrices, broad stress/performance/platform sweeps,
  and Windows debug/release export builds or qualification. Do not start any of
  these automatically at the end of an increment, Implementation, mod review,
  repair, UI iteration or acceptance checkpoint.
- Ordinary authorization to implement, fix, review, test or verify a change,
  acceptance of an increment, and completion of a mod review do **not** authorize
  this broader work. Neither do task/specification acceptance criteria, a skill's
  default workflow, an agent-authored plan/handoff, or historical approvals.
  They identify obligations; the user must explicitly authorize their execution.
  One explicit user instruction can both request and authorize the named scope;
  do not require a second confirmation for permission already granted.
- Authorization applies only to the requested checkpoint and scope. It is not
  standing permission for later checkpoints, extra configurations or broader
  sweeps. Do not evade this rule by renaming comprehensive work "targeted,"
  splitting a matrix across commands/turns, or delegating it to another agent.
- Continue proportionate targeted checks for the changed behavior and directly
  affected callers within the authorized task, including focused independent
  headless/rendered checks and necessary boundary/performance checks. Do not
  silently expand these into a broad matrix or export run.
- Without explicit authorization, leave comprehensive checks and exports
  **deferred, awaiting explicit user instruction and authorization**. Record the
  exact outstanding gates and readiness limits; do not waive them, count them as
  passing, or claim parent/milestone completion. A final checkpoint's being due
  is not permission to run it.

This rule controls execution wherever wording elsewhere in this file, a task,
contract or skill says checks are "required," "at checkpoints" or "at completion."
Historical full-corpus verification directions also do not grant standing
permission to repeat corpus sweeps during unrelated work.

### Small tests and evidence reuse — user preference, 2026-12-10

- Start with the smallest meaningful check at the changed owner/interface. Smoke
  test fixture setup, resources and preconditions before a long navigation,
  gameplay or cold-load course. Stop dependent assertions when setup fails;
  distinguish fixture defects from product defects without weakening either test.
- Isolate a discovered failure in a short maintained reproducer. Prefer selectable
  stages sharing the existing assertions over replaying the entire journey to
  reach one validator, callback or persistence join. Controlled fixtures prove
  their boundary; required real-provider and ordinary-entry evidence still applies.
- Batch compatible fixes, pass their small checks, then run the affected integration
  course. Repeat a long course only when the changed behavior or an unresolved
  failure can invalidate its observations. A shared filename, new commit/hash,
  documentation edit or late review fix alone does not justify restarting it.
- Keep a compact coverage record: check/result and relevant code, fixture, data,
  dependency and configuration identities. For each later change, state which
  observations it invalidates and why. Reuse unaffected passing evidence after
  checking those dependencies; add focused evidence for the changed boundary.
  Do not describe an older run as execution of the latest build or require every
  whole-file hash to match when the covered behavior and its dependencies did not
  change. Evidence reuse does not make a stale executable or prepared artifact
  current; rebuild/revalidate it when its required inputs change. Reuse compatible
  saved generations for reader checks where valid.
- Independent headless/rendered and separate-process restore obligations apply
  to the relevant delivered scope, not automatically to every intermediate edit.
  Rerun the affected mode/restore case when its behavior changes; preserve other
  valid evidence. Do not omit a named real integration, waive a gate, or count
  failed, interrupted, unavailable or invalidated evidence as passing.
- For documentation/instruction-only changes, check the changed text, links and
  applicable skill structure. Do not start game engines, journey suites or exports.

### Concurrent execution — user preference, 2026-11-29

- Run independent authorized work concurrently when practical, including reads,
  analysis, documentation checks and focused tests. Verification does not have
  to run entirely in sequential order. This updates the earlier blanket
  one-heavy-suite-at-a-time wording; the authorization gate above still applies.
- Prefer one demanding job at a time: large imports/builds, exports, expensive
  full-catalog suites, GPU-heavy rendering or media/stress runs. Lightweight
  independent work may continue alongside it. Overlap demanding jobs only when
  resource capacity and isolation make that sensible and desktop responsiveness
  and result validity can be preserved.
- Use bounded concurrency. Start with a modest number of jobs and reduce overlap
  if CPU/GPU saturation, memory pressure, disk contention or desktop hitches
  appear. Do not maximize concurrency merely because more processes can launch.
- Keep dependent steps and jobs that contend for mutable state, input focus,
  audio devices or other shared resources sequential. Give concurrent checks
  isolated storage/output roots, fixture environments and logs; preserve exact
  source/input identities and never clean up an active job's artifacts.
- Run timing/performance measurements without competing workloads when contention
  could distort the result. Independent headless/rendered commands remain
  separate evidence even when safe to overlap; concurrency never permits skipping
  required checks or treating an interrupted/incomplete run as passing.

### Iterative UI polish — user preference, 2026-11-26

For small presentation iterations, use the repository's
[fast-ui-polish skill](.agents/skills/fast-ui-polish/SKILL.md). Default to a focused
rendered preview and affected control/focus/scrolling checks. Defer broader
regressions and exports/comprehensive checks to a separately and explicitly
user-authorized presentation checkpoint. Several approved changes alone do not
authorize that checkpoint. This refines the per-iteration headless/rendered cadence
below for visual-only changes. Functional/owner-boundary changes need appropriate
targeted verification, and named acceptance gates remain required but pending
until their execution is authorized. Record deferred checks accurately. Do not
rerun the full creator and both exports, or scan all historical artifacts, for
every spacing/color tweak.

- Select targeted checks for the changed behavior and its affected callers;
  unrelated IMP work does not automatically require the dungeon stress suite.
  Schedule independent checks concurrently where practical under the concurrency
  guidance above; prefer one demanding job at a time rather than serializing
  every operation.
- Run authorized automated and manual checks through production interfaces with disposable storage. Control seed, clock and input where relevant. Task checklists do not override the explicit authorization gate above.
- Use independent headless and rendered commands under IMP-003/DEV-014 for the targeted scope, reusing valid evidence under the cadence above. Run focused rendered checks for affected frame, presentation or playback behavior. Broader suites and required exported checks remain pending until explicitly authorized by the user.
- Assert rejected, interrupted, repeated and restored outcomes as specified. Record fixture/build identity, expected/actual results, and unavailable or skipped checks.
- Controlled providers verify interfaces. Milestone acceptance requires the named real integrations. Never mark unverified functionality complete or count an unavailable required check as passing.
- Report implemented scope, verification evidence, remaining integration obligations and blockers.
- Keep the current task's outputs small: track exact run roots as they are created. After verification, preserve compact reports/logs, necessary reviewed captures and unique inputs, then remove understood inactive copied projects, exports, dependency copies and caches from those roots. A report reference does not justify retaining a full build; an active review/debugging exception needs a purpose and expiry. Follow [RUN_ARTIFACT_CLEANUP.md](design_docs/development/RUN_ARTIFACT_CLEANUP.md).
- **Standing cleanup authorization:** Routine cleanup of current-task-owned, understood, inactive, reproducible outputs inside `main_project/tests/.runs/` and `main_project/tests/.checks/` is already authorized as part of verification. Record the exact roots; merely reading older evidence or matching a filename prefix does not make an older root task-owned. Apply containment, no-reparse, activity and evidence-preservation checks only to the candidate roots. Prefer owned-child exit evidence and reliable non-elevated activity checks; defer uncertain targets. Preserve unique inputs and required evidence, including verified recoverable archives where appropriate. This does not authorize new tests/exports to regenerate artifacts, removal of authoritative files, installed tools or external data, or bypassing host permissions. Do not ask again for task-level approval already supplied by this rule.
- Routine cleanup must not scan or rehash the whole `.runs`/`.checks` tree, inventory all historical roots, or calculate repository-wide allocated storage. Report current-task retention; calculate allocated bytes only when the task needs that measurement. Existing global storage warnings, the 8-GiB maintenance trigger and historical cleanup reports are backlog information, not an automatic end-of-task job. A repository-wide inventory or older-root maintenance requires an explicit user request authorizing that scope. Reuse a relevant existing inventory with its date/limits stated, or leave global size unmeasured; neither blocks completion of the current task.

## Documentation and clarification

Update the task's execution/progress evidence, affected contracts and prerequisite links with the implementation. Preserve stable feature/IMP IDs and approval history. Synchronize backlog/readiness or milestone records when their status changes.

Resolve routine engineering details within approved contracts and record them alongside code and fixtures. Stop the affected work and request clarification when requirements materially conflict, essential behavior is unspecified, a change would alter approved gameplay/architecture or scope, a required dependency cannot satisfy its contract, or verification requires unavailable essential inputs. State the concrete gap and proposed options. Continue independent authorized work where possible.
