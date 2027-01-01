# Coding agent instructions

## Timing for significant tasks

For substantial work (generally 15+ minutes, including investigation,
verification and multi-step deliverables, or substantive coding/debugging of
any length), use a reliable clock. Give start time in **EST (UTC−05:00)**,
estimate duration after scoping (prefer a range) and update for material changes.
Report actual end time in EST or label a stop time and remaining work. Once per
session suffices. Skip simple questions, acknowledgments, routine status, trivial
edits and short follow-ups.

## Objective and target

Deliver playable [roadmap](design_docs/development/ROADMAP.md) slices of the
approved Daggerfall-style RPG in **Godot 4.7.2**. Prioritize Windows within
authorized verification. Preserve approved platform boundaries.

- Keep `reference_material/` (pinned DFU at `reference_material/daggerfall-unity-1.1.1-cve-2025/`),
  `base_data_files/` and external classic data read-only.
- Documentation paths start at repo root. Recreation code, `project.godot`
  and `res://` belong in `main_project/` (IMP-001).
- Follow project conventions and the 2026-11-18 split. Use **GDScript** for
  game, UI and tools, **C++ GDExtensions** for native adapters, Luau for
  restricted mods and GDScript for trusted mods. Follow native media/runtime contracts.

## Choose the workflow

Use these repository skills over same-named profile copies. Combine applicable
workflows, reading each skill or shared section once while current. Skills
grant no extra scope. Shared rules apply even outside IMP assignments.

Default to one agent. For explicitly requested delegation, follow the
[coordination guide](design_docs/development/AGENT_DELEGATION.md).
Parallel tool calls and handoff preparation grant no delegation authority.

| Work | Read when applicable |
| --- | --- |
| Increment delivery or authorized checkpoint | [implement-increment](.agents/skills/implement-increment/SKILL.md) |
| Previously working behavior now fails | [diagnose-regression](.agents/skills/diagnose-regression/SKILL.md) |
| Visual iteration on existing UI | [fast-ui-polish](.agents/skills/fast-ui-polish/SKILL.md) |
| Focused DFU source investigation | [trace-dfu-behavior](.agents/skills/trace-dfu-behavior/SKILL.md) |
| Feature mod support review | [review-mod-support](.agents/skills/review-mod-support/SKILL.md) |
| Dedicated performance review or deeper analysis | [review-performance](.agents/skills/review-performance/SKILL.md) |
| Next assignment or fresh-chat prompt | [prepare-increment-handoff](.agents/skills/prepare-increment-handoff/SKILL.md) |

## Read the relevant documents

Start with the request and, for an assigned IMP, its
`design_docs/development/tasks/IMP-NNN.md`. Read linked feature specs, applicable
approved GADs, prerequisites and supporting contracts.
For unfamiliar topics search the [indexes](design_docs/indexes/README.md) by
subject or ID, using `design_docs/indexes/<SYSTEM>.md` for a known system.
Check the linked sources and keep affected rows current. Whenever changes
could affect navigation, automatically run `& ./tools/validate_documentation_indexes.ps1`
from the repository root in PowerShell 7 before finishing. This includes new,
moved or deleted records, titles, linked headings, decisions, task assignments,
milestones, exclusions, index links and the validator itself. Fix in-scope
issues and rerun. Report unresolved failures. Skip progress-only changes
that leave the indexes unaffected.

- In large files locate headings, stable IDs or symbols first. Read the
  relevant sections together, including opening notes before the first heading.
  Read applicable requirements in full with parent rules, table headers and
  exceptions. Follow references and check approval, amendments and supersession.
- For GDScript navigation use `& ./tools/gd_index.ps1` in PowerShell 7 with
  `-Find name`, `-File path` (outline), `-Read name -File path` (source),
  `-Refs name` or `-Links path` (literal resources). It reads current files
  on disk. Use `-Under scripts` to narrow, `-Skip N` or `-All` to expand.
  Treat lexical matches as leads. See `Get-Help ./tools/gd_index.ps1 -Full`.
- For pinned DFU use `& ./tools/dfu_index.ps1` with `-Find name`, `-File path`,
  `-Read Type.Member` (`-Line N` for overloads), `-Refs text` or `-Key name`
  (Unity strings). Run `-Build` if the local C# index is missing or stale.
  Declarations use default preprocessor symbols. Check other branches,
  resource sources and actual calls. See `Get-Help ./tools/dfu_index.ps1 -Full`.
- Read complete affected operations with surrounding guards and state. Trace
  actual callers, owners and consumers, including indirect paths such as scene
  bindings, signals and overrides. Follow relevant rejection, recovery, mod,
  SAVE and verification paths.
- Search hits guide inspection. Before concluding something is absent, check
  alternate names, search scope and output truncation. Expand to adjacent
  owners, source analysis or whole files for dependencies, ambiguity, failures
  or required coverage. Never let a reading limit narrow review or verification.
- Reuse current findings within the task. Recheck affected sources after
  relevant edits, dependency or assumption changes, unexpected results or
  lost context. Inspect them afresh for independent review.

Avoid loading the whole catalog by default. For policy audits use explicit
current document roots, excluding generated output, caches, reference corpora
and archives. Honor tighter user exclusions.

- Gameplay follows `design_docs/design/systems/<SYSTEM>/<FEATURE>.md` and
  [GAMEPLAY_DECISIONS.md](design_docs/design/GAMEPLAY_DECISIONS.md).
  Use only [approved architecture decisions](design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md).
  Review proposals retain their recorded status.
- Check [backlog](design_docs/development/TASK_BACKLOG.md),
  [dependency graph](design_docs/development/DEPENDENCY_GRAPH.md),
  [milestones](design_docs/development/MILESTONES.md) and
  [readiness](design_docs/development/IMPLEMENTATION_READINESS.md) for order
  and gates. Use the [second audit](design_docs/development/PRE_IMPLEMENTATION_AUDIT_2.md)
  for planning. The first is historical. Contracts refine approved choices.

## Default UI fidelity

**2026-12-17.** Match pinned Daggerfall Unity (DFU) as closely as possible on
all new or changed player-facing UI and text from the first pass. Explicit
user requests and approved differences take precedence.

- Before editing trace trigger through feedback and dismissal. Check actual
  controls, resources and localized strings. If no equivalent exists, use the
  closest established pattern. Match layout, scale, spacing, fonts, colors,
  wording, formatting, sounds, timing, input, focus and transitions. Keep
  enhancements opt-in.
- Compare a settled stock Godot render with the same DFU state at comparable
  scale using available screenshots and source measurements. Check interaction
  and cue timing separately. Functional passes alone cannot prove fidelity.
  Fix in-scope discrepancies and recheck before showing results. Identify
  intentional differences, assumptions and unverified details.
- Preserve localized, replaceable defaults and stable IDs through approved mod
  interfaces. Gameplay stays with its owners. For preferences test the stock
  handler through the owner, separating application from persistence, including
  rejection, failed save and fresh-process relaunch.

## Standing data-source and correction policy

**2026-11-21. Modding is the highest overall priority.**
[PROJECT-DATA-D01](design_docs/design/GAMEPLAY_DECISIONS.md) supersedes
reference-only and per-correction restrictions. Gameplay may correct bugs.
Routine in-scope choices need no separate permission or original-executable
comparison. Preserve approved gameplay, architecture, readiness and UI fidelity.

Choose a coherent baseline from original data, DFU packaged data, DFU corrections
or a documented mix. Check consistency and references. Record rationale,
provenance, licensing and differences. Keep defaults replaceable, IDs stable and
publication deterministic. Correct only matching inputs so external edits and
later mod/loose overrides survive.

### Unknown classic action records

**2026-11-23, including axis follow-up.** Neither unknown vanilla action codes
nor out-of-enum raw axes alone block structural import.

- Keep unknown code, parameters, target address, source identity and provenance
  as non-executing metadata for diagnostics and future mod/owner qualification.
  Never discard, reinterpret, dispatch or emit executable outgoing links for them.
  Verify the pinned classic inventory including Privateer's Hold.
- For exceptional axes keep the recognized action, raw parameters, IDs and
  required graph links. Record interpretation/provenance separately. Document
  DFU defaults and special cases without guessing motion. Verify the full pinned RDB corpus.
- Keep known-action link checks. Fail malformed bytes, invalid resources and
  missing required bindings. Keep unknown-action and gameplay-owner readiness
  pending. Import authorizes no unknown mod action semantics and certifies no
  execution, geometry resources, connections, placement, gameplay, SAVE or milestone.
  Corpus checks remain subject to verification authorization.

DFU's north-facing opening is an approved baseline difference. Original-executable
facing remains unverified.

## Architecture and ownership

Give each fact one owner. Cross boundaries with validated requests and read-only
projections. Preserve stable identity, scoped callbacks and ordered commitment.

- CORE owns session lifetime and requester-scoped gates, DATA resolved definitions,
  MOVE physical pose, WORLD geography/residency and LOC layouts.
- CHAR owns actor/vital state, ITEM possessions/custody, MAGIC effects, QUEST
  runtime facts, FACT standing/politics, LAW legal state and ECON settlement.
- SAVE coordinates owner snapshots and restore. UI/AV present results. Follow
  task clock, RNG, publication, settlement and persistence contracts. Reference
  behavior alone never authorizes new mechanics or design changes.

### State lifetime — user policy, 2026-12-02

Apply [state lifetime](design_docs/development/STATE_LIFETIME_POLICY.md) and
current owner contracts. Audit legacy owners in scope without unrelated gameplay
changes. For stateful interfaces and handoffs specify owner, purpose, required
consumers, release condition and current SAVE boundaries.

- Retain only current state, scoped sequence cursors and minimal outstanding
  delivery/recovery work. Exact retries keep only needed assigned decisions/results.
  Release processing records when their purpose ends, including acknowledged receipts.
  No cumulative action/receipt histories, session-long dedup sets, arithmetic
  replay journals or checkpoint/hash-chain compaction. A cap cannot replace release.
- Owners retain gameplay facts through their useful life and required consumption
  or restore, then release expired/removed state. This includes pools/practice,
  cooldowns, active effects, item condition, quest/world knowledge, corpse/death IDs
  and applicable NPC memory.
- Native SAVE stores current facts and only supported unfinished work. Restore
  without completed request/roll/phase trees or replay. Content fingerprints and
  capture-coherence checks remain valid. Activity/combat/impact save breaks are
  intentional. No migrations or revival of history tests unless specifically
  requested. Test purpose and release. Older code, handoffs and passing reports
  cannot reinstate completed histories.

## Implementation and dependencies

Confirm authorization and actual prerequisite delivery. READY means planning
only. Follow verified dependency waves over numeric IMP order. Use normal
entry points, existing logic, shared validators and owner contracts. Preserve
unrelated behavior. Use descriptive names, explicit interfaces and readable
Godot conventions. Document units, ownership and subtle ordering. Avoid
speculation, unrelated refactors and formatting churn.

Pin libraries, build options, licenses and provenance. Preserve approved media
and mod runtimes. Explain material dependency/toolchain changes before adoption.
Keep specified Windows export compatibility gates open until qualified.

### Integration and performance checks

Before coding trace callers, triggers, frequency, volume, idle obligations and
growth. Use [performance engineering](design_docs/development/PERFORMANCE_ENGINEERING.md)
sections matching path cost, even for a one-line change.

- **Routine** with no plausible cost change needs diff inspection and normal
  checks only. No benchmark or separate performance report.
- **Targeted** recurring work, loading, shared reads, growing collections or
  expensive interactions need a behavior and observable cost. Establish a matched
  baseline before editing or reuse fresh evidence. Compare meaningful states for new work.
- **Architectural** scheduling, ownership or cross-system scaling changes also
  require comparing viable designs before coding and measuring representative
  growth in content, actors or callers.

Keep repeated work proportional to changes. Separate hidden presentation from
background obligations. Check allocations, scans and physics queries. Prefer
validated owner indexes and narrow detached reads over catalog copies or graph
rebuilds. Define freshness, invalidation, release and recovery before reuse.
Preserve mod support, timing, order, collision, validation, candidate tickets,
atomic publication, content locks and SAVE.

For targeted/architectural work follow [cost comparisons](design_docs/development/TARGETED_VERIFICATION.md#compare-costs).
Check costs and outcomes before delivery, including spikes and work shifted
to startup, first use or another owner. Use all current adapters and realistic
volumes for shared startup, publication or queries. Investigate regressions,
correct avoidable costs introduced in scope and record comparisons, tradeoffs
and unmeasured risks in task evidence.

When shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile every delta against source before updating reviewed inventory.
Repeat after corrections. Keep unrelated work on its usual cadence.

After edits to any file in `shipped_cache.gd`'s `GENERATORS` or a pin mismatch, run
[launch cache requalification](design_docs/development/TARGETED_VERIFICATION.md#launch-cache-requalification).

## Verification and completion

### Explicit user authorization for comprehensive verification

**2026-11-29. Every agent, including delegates, needs explicit user instruction
and authorization for the specific checkpoint and scope** before comprehensive
feature/project qualification, broad regression/integration matrices, broad
stress/performance/platform sweeps or Windows debug/release export builds or
qualification. One instruction can supply both. Never ask twice.

This overrides all checkpoint, completion and required-check wording. Ordinary
implementation, repair, testing, review, polish, acceptance, completed mod
reviews, specifications, contracts, skills, plans, handoffs and prior approvals
grant no such permission. No automatic runs, extra configurations, later checkpoints
or unrelated repeat corpus sweeps. Never evade by relabeling, splitting across
commands/turns or delegating.

Without that authorization, comprehensive checks and exports are **deferred,
awaiting explicit user instruction and authorization**. Record exact open gates
and readiness limits. Never waive them, count them as passes or claim parent or
milestone completion. Named joint checks require real providers.

### Targeted verification and cleanup

- **Documentation/instructions only** — check changed text, links and applicable
  skill structure. No engine, journeys or exports.
- **Visual-only iteration (2026-11-26)** — use fast-ui-polish. A focused rendered
  comparison and affected interaction, focus, scrolling and clipping normally
  suffice. Functional or owner changes require normal targeted checks.
- **Other changes** — continue proportionate targeted verification of changed
  behavior, affected callers, boundaries and costs. Use independent headless
  and rendered commands and required separate-process restores for delivered scope.
- When planning, running or reusing checks, follow the applicable sections of
  [verification and evidence](design_docs/development/TARGETED_VERIFICATION.md).
  Start small, reuse unaffected evidence and track exact output roots from creation.
  Prefer compact output. Inspect saved diagnostics on demand before rerunning.
  Add maintained coverage where an integration or performance defect escaped,
  preserving assertions and recording before/after measurements.
- **Standing cleanup authorization** covers only understood, inactive, reproducible
  current-task outputs under `main_project/tests/.runs/` and `main_project/tests/.checks/`.
  Read [Default retention policy](design_docs/development/RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
  directly, skipping historical reports.
  Preserve evidence and unique inputs. Defer uncertain targets. Never routinely
  scan or rehash entire run trees or calculate global totals. Older-root maintenance
  or global inventory needs explicit user scope. Respect host permissions.

### Concurrent execution — user preference, 2026-11-29

Parallelize independent authorized reads, analysis, checks and tests when
practical. Start modestly and reduce overlap under contention or desktop hitches.
Prefer one demanding job at a time. Overlap heavy work only with capacity,
isolation, responsiveness and valid results. Serialize dependencies and shared
mutable resources, focus or audio. Isolate timing from competing workloads.

## Git workflow

Use status, diffs and history. Preserve user changes and unrelated work. Leave
changes uncommitted for GitHub Desktop review. No commit, push, branch switch,
merge, rebase or remote change without explicit permission. Keep classic data,
references, generated caches, credentials and machine-specific files out of commits.

## Documentation and clarification

Update task progress/evidence, affected contracts and prerequisite links with
implementation. Preserve feature/IMP IDs and approval history. Sync backlog,
readiness and milestones when status changes. Report scope, files, validation,
remaining integrations, issues and blockers.

Resolve routine details within contracts and record them with code and fixtures.
Stop affected work and ask with the concrete gap and options for material
conflicts, missing essential behavior, changes to approved gameplay/architecture
or scope, unsatisfied dependency contracts or unavailable essential verification
inputs. Continue independent authorized work.
