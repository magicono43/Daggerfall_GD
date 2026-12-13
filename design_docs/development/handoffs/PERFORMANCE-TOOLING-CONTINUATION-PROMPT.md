# Reusable profiling and performance regression tooling · points 6A–6G

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md), including EST timing, verification
scope and Git rules. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
and the [performance guide](../PERFORMANCE_ENGINEERING.md). Refer to
[review-performance](../../../.agents/skills/review-performance/SKILL.md)
for focused reviews and comparisons.

## Assignment and resumption

When asked to carry out this assignment, **implement 6A through 6G in that
order**. The goal is a shared measurement system that works in ordinary play
and repeatable checks. A future feature should supply its own workload and
behavioral assertions while reusing timers, counters, reports and comparisons.

At preparation on 2026-12-12, HEAD `89ecea5` included workflow points 1–5.
**6A was next.** Check current Git status, sources, task notes and later
evidence before editing. Resume at the first unfinished point. Honor a
narrower user selection. For each point deliver usable code or guidance,
verify its boundary and record results before depending on it. Continue
through the assigned scope without routine approval pauses.

Keep one compact ledger under `design_docs/development/evidence/`, linked
from [IMP-003](../tasks/IMP-003.md). For each stage record delivered work,
commands and results, code/fixture/configuration identity, measurements,
reuse limits, issues and next action. Distinguish pending checks from passes.
Point 7, evaluating how agents perform on later feature assignments, is
separate. Do not invent gameplay work to evaluate the workflow now.

## Existing infrastructure and constraints

- Start with IMP-003's delivered Windows verification entry points,
  [DEV-014](../../design/systems/DEV/DEV-014.md),
  [GAD-12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-12--verification-architecture)
  and [verification guide](../../../main_project/tests/README.md). Preserve
  production owner assertions, independent modes, isolation, failure and
  incomplete exit semantics. Prior acceptance and open gates stand.
- For manual capture consult [IMP-001](../tasks/IMP-001.md), existing input,
  storage and session owners, and [DEV-002 privacy rules](../../design/systems/DEV/DEV-002.md).
  This is opt-in local development tooling. Full console, environment reports,
  screenshots and other [IMP-052](../tasks/IMP-052.md) features remain separate.
- Reuse Godot facilities where useful. Keep runtime and test logic in GDScript
  and follow the existing PowerShell launcher conventions. Prefer a small
  explicit collector over a large new framework. Keep native acceleration
  out unless measured need and the approved adapter boundaries justify it.
- Preserve 60 Hz, gameplay timing, RNG, input, owner ordering, mod precedence,
  startup responsiveness and SAVE behavior. Follow [state lifetime](../STATE_LIFETIME_POLICY.md).
  Classic and reference inputs stay read-only. No external telemetry. Avoid
  unrelated optimization or migrating every test. Paths below start at
  `main_project/`.

## 6A · Shared timing, counters and statistics

Inventory current measurements before introducing APIs. Inspect
[session_shell.gd](../../../main_project/scripts/session/session_shell.gd)
`advance_calendar`, `_after_calendar_interval` and `update_costs`, existing
MOVE source timings, `tests/ph_combat_performance_cases.gd` and
`tests/source_mechanism_cases.gd`. Check their consumers before changing
any fields. Compare a scoped collector with existing direct timers. Capture
an unmodified baseline on a representative caller before inserting hooks.

Implement reusable named monotonic timings, invocation and work counts, gauges
and per-frame or per-physics-tick samples. Distinguish elapsed time from CPU
time, calls from intervals and actual zeros from absent observations. Support
nested spans with correct inclusive and exclusive accounting. Keep separate
clocks and concurrent producers distinct. Report sample count, units, total,
mean, median, p95, p99 and maximum where meaningful. Document the percentile
method, window, warmup and how small samples are handled.

Default off, selectable by subsystem. Guard hot callers before expensive
argument construction. Bound metric names, samples, contexts and memory.
Avoid per-event disk I/O, deep copies of owner state, permanent histories or
eagerly loading the game through the profiler. Define start, reset, stop,
retirement and invalid-span behavior. Release transient state on every exit.

Test deterministic known durations, nested and repeated names, counters,
gauges, zero/empty input, mismatched spans, overflow, disabled operation and
reset. Measure comparable pre-change, disabled and enabled work. Report
overhead and noise honestly. Avoid absolute machine-specific budgets.

## 6B · Standard reports and before/after comparison

Build a versioned machine-readable report and concise human summary. Provide
a local comparison command that consumes completed reports without launching
the game. Keep existing assertions and raw evidence useful. Include scenario
and fixture version, code and engine identity, mode, relevant rendering and
pacing settings, tick rate, input/seed, data/mod identity, population, cache
state, capture options, warmup, counts and outcome. Separate private local
reproduction metadata from shareable summaries.

Show comparable values, absolute and relative change, units and uncertainty.
Handle a zero baseline, missing metrics, truncated captures and different
schemas explicitly. Check workload and useful outcomes before claiming gains.
Allow the intended code change. Explain mismatched environments and distinguish
intentional scaling experiments from matched speed comparisons. Keep behavioral
failures, missing required checks, invalid comparisons and timing warnings
distinct. Unapproved timing thresholds should never fail an otherwise valid
functional test. Invalid results must never appear green.

Test matching reports, changed code with equivalent outcomes, mixed modes,
cache mismatch, missing/failed cases, different populations and malformed or
partial files with small synthetic inputs. Demonstrate a real matched pair.

## 6C · Ordinary gameplay capture and manual spike markers

Provide a documented opt-in way for the user to launch the ordinary game,
play freely, mark a hitch and finish with a readable local report. Keep
fixture automation separate. Inspect `scripts/startup/startup_shell.gd`,
`scripts/input/action_bindings.gd`, `scripts/session/session_shell.gd` and
the existing frame counter. Choose a discoverable, conflict-checked marker
binding or equivalent explicit control. Respect UI focus, rebinding, pause,
text entry and reserved shortcuts. No diagnostic input when disabled.

Correlate rendered intervals and physics ticks without assuming one per frame.
Keep a bounded rolling window, selected slow intervals and manual markers
with context before and after, including markers pressed just after the hitch.
Record useful workload counts alongside measured stages. Clearly label gaps
in attribution. Do not infer CPU percentages, GPU time or native work from
overlapping wall timings. Allow stop, normal exit and scene/session changes.
Report incomplete windows and failed writes safely without disrupting play.
Use approved local storage, collision-safe filenames and sanitized outputs.
No raw keystrokes, personal paths, credentials, save contents or routine
per-frame writes. No profiler state in SAVE.

Verify ring wrap, repeated markers, interrupted capture, reset, boundedness
and write failure. Exercise ordinary rendered play with isolated storage,
marker handling, report output and a disabled control. Supply a short manual
recipe with the actual command, binding, stop action and output location.
Separate simulated input evidence from user-observed physical key behavior.

## 6D · Integrate existing automated scenarios

Use thin adapters between the shared tools and existing fixtures. Demonstrate
reuse across interactive gameplay, an automated gameplay course and startup.
Provide a consistent selectable launcher or shared options on the existing
launchers. Keep old commands, assertion results, trace comparisons, storage
isolation and process exit status working. Avoid duplicate runners.

- [Population launcher](../../../main_project/tools/verify_ph_population.ps1)
  already has `-BaselineRun` for behavioral traces on supported courses.
  Preserve that comparison including outcomes and RNG. Use the fixed combat
  or active course for deterministic work, and actual rendered intervals
  for frame pacing. Inspect [combat evidence](../evidence/PH-ENEMY-COMBAT-SPIKES-2026-12-12.md)
  for prior fixture differences and sample limits.
- [Launch profiler](../../../main_project/tools/profile_launch.ps1) records
  first draw, response, menu and PH markers with 50 ms process polling.
  Keep setup and saved routes, cache hits and misses distinct. Preserve
  [prior launch work](../evidence/LAUNCH-PERFORMANCE-2026-12-12.md). Check
  that disabled tooling adds no unexpected startup dependency.
- Keep feature-specific setup, owner assertions and lightweight measurements
  in the appropriate fixtures. Check comparable enabled/disabled outcomes and
  a deliberately failed or unavailable check. Document how another scenario
  opts in without editing the shared collector.

## 6E · Scaling and workload comparisons

Allow a fixture to supply named workload levels, actual observed counts,
setup, warmup, measured operation, correctness checks and teardown. Vary one
factor, identify the quantities held fixed and report cost per operation as
well as total work and slow samples. Reject missing preparation or a run that
silently does less work. Keep growth data separate from timing regressions.

Start with [the mechanism scale case](../../../main_project/tests/source_mechanism_cases.gd).
Reproduce three versus twelve bodies with one moving trio, separating remote,
stationary and active windows. Compare visited members, exact queries and
time. [The delivered lift evidence](../evidence/DUNGEON-MECHANISMS-CONTINUATION-2026-12-12.md)
used 10 warmups and 100 measured calls. Its 12-body moving median was 553 µs.
That is historical context only. Full remote validation can still grow with
body count. Do not require constant total cost. Show a second small workload
can use the same interface without adding feature logic to the harness.

## 6F · Protect existing optimizations

Prefer deterministic assertions on unnecessary work paired with positive
behavior checks. Reuse existing tests first. Cover representative different
owners with small selectable cases, including a demonstrated failing control
that cannot contaminate real gameplay. Good initial cases follow.

- [Idle mechanisms](../../../main_project/tests/source_mechanism_idle_cases.gd)
  skip full proposals only under the qualified proof. The native body stays
  solid, activation wakes it, and stale or pending state cannot bypass checks.
- [Catalog projections](../../../main_project/tests/catalog_projection_cases.gd)
  keep the breath validator scoped to its domain, preserve missing-player
  diagnostics and isolate mutation. Check the actual adapter declaration.
- [Map discovery](../evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md) continues
  while closed without unnecessary hidden presentation work. Check reopening
  and the existing `wait_revision` or `refine` lift cases for correct invalidation.

Choose assertions that survive equivalent implementations. Avoid brittle
function counts, blanket zero-work rules or failures based on one noisy
measurement. Confirm the harness detects a real violation and distinguishes
an unavailable check from a pass. Do not weaken existing assertions.

## 6G · Teach agents to use what shipped

Update [AGENTS.md](../../../AGENTS.md), the performance guide and relevant
project skills, especially `implement-increment`, `prepare-increment-handoff`,
`review-performance` and `diagnose-regression`. Use the skill-creator workflow
for skill changes. The user previously chose synchronized project and user
copies. Check corresponding `.agents/skills/<name>/SKILL.md` and
`%USERPROFILE%\.codex\skills\<name>\SKILL.md` before updating affected
matches. Preserve divergent user edits and unrelated skills. Verify structure,
links and intended parity. Respect host permissions.

Give agents a short decision path for the existing routine, targeted and
architectural levels. Include verified examples for a baseline, candidate,
comparison, manual marker, scaling check and a new feature's counter plus
behavior assertion. Document actual commands and report locations, sample
limits, failure meanings and how to interpret overhead. Keep ordinary edits
light. Remove obsolete instructions where this tooling supersedes them.
Documentation-only edits get static validation. No point 7 trial here.

## Focused verification and delivery

These are existing entry points from the repository root, selectable when
relevant. Check current options before use. They do not describe commands
that still need to be built.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -TimeoutSeconds 300
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -TimeoutSeconds 300
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus performance-combat -RenderPaced -TimeoutSeconds 300
& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage projections -TimeoutSeconds 360
```

For isolated mechanism checks, the Godot 4.7.2 console takes
`--headless --path main_project --max-fps 60 --script res://tests/source_mechanism_cases.gd -- scale`.
Use disposable APPDATA, LOCALAPPDATA and log paths. The other named mechanism
stages are selectable after `--`. The independent idle script takes
`--script res://tests/source_mechanism_idle_cases.gd`.

Start with the smallest checks. Stop dependent assertions on setup failure.
Batch fixes before real courses. Keep timing runs uncontended. Reuse unaffected
evidence after checking fixture, input, behavior and configuration identities.
Changes to metric semantics invalidate affected comparisons. Changes to
gameplay hooks need fresh outcome and overhead checks. Separate headless and
rendered evidence and preserve affected restore obligations. Neither a new
report renderer nor a wording change alone requires replaying a journey.

Keep compact evidence and clean only exact, inactive task-owned outputs under
[the cleanup policy](../RUN_ARTIFACT_CLEANUP.md). Comprehensive verification,
broad performance sweeps and Windows exports remain deferred awaiting explicit
user instruction and authorization. Leave changes uncommitted for GitHub Desktop.
Report point-by-point status, changed files, how the user can profile a real
session, actual evidence, overhead, limits, remaining gates and next action.
