# IMP-028 Increment 3 · Clocks and completion

Implement **only [IMP-028 Increment 3](../tasks/IMP-028.md#approved-quest-execution-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript in `main_project/`, focused checks, updated
contracts and evidence, then a mod support review with in-scope repairs.
Preserve existing work. Leave changes uncommitted.

## What must work in the game

A timed errand from an enabled data pack runs in a real character session.
The player can see when it is due, reach the giver in time or return late.
A reply that commits before the deadline stands. At the exact cutoff an
uncommitted response loses the on-time route, even if the player opened
the choice earlier. The author can keep the errand playable or end it.
Once required closing work settles, the quest ends once, releases its
interaction and leaves a readable result that a follow-up can use.

**Keep the post-PH integration policy.** Use the normal locked content
plan, `core.quests`, TIME scheduler, NPC interaction, UI, rest and fast
travel. Keep the initiating shortcut from Increment 2. A fixture can
supply a trusted start request, prepared character and nearby target.
Run the same production owner and consumers with test hooks off. No
second quest runner, simulated calendar in the playable route, automatic
starts on pack installation, title changes or new console. Keep ordinary
New Game, Load Game and play without active quests working.

## Review the current tree first

Check Git status, recent changes, contracts and callers. On December 24
the user accepted [Increment 2 through `40c5f89c`](../evidence/IMP-028-2-QUEST-2026-12-24.md#user-acceptance)
after [Increment 1 through `9573e5de`](../evidence/IMP-028-1-QUEST-2026-12-24.md#user-acceptance).
[M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md) covers the
[listed prerequisites](../tasks/IMP-028.md#prerequisites-and-proposed-integration)
IMP-005, IMP-009 through `b33fa5a` and IMP-014. Use delivered
[world persistence](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance),
[placed NPCs](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
and [M3 travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md).

Read the task, the approved rules below and their linked acceptance criteria.

- [QUEST-010](../../design/systems/QUEST/QUEST-010.md) and
  [D01–D04](../../design/GAMEPLAY_DECISIONS.md#quest-010-interview-decisions)
  govern clocks, cutoff, recurrence and visibility.
- [QUEST-011](../../design/systems/QUEST/QUEST-011.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-011-interview-decisions)
  govern closing work, outcomes, cleanup and suspension.
- [QUEST-020](../../design/systems/QUEST/QUEST-020.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-020-interview-decisions)
  govern globals, linked children and repeat gates.
- Apply the task's GAD-01/02/05/09/10, [GAD-06](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-06--random-streams-and-retained-outcomes),
  QUEST-004/005/006/008/009, RULE-003, TIME-002,
  [TIME-004](../../design/systems/TIME/TIME-004.md),
  [TIME-013](../../design/systems/TIME/TIME-013.md) and
  [TIME-015](../../design/systems/TIME/TIME-015.md).
  Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and current owner
  contracts where historical reports describe longer retention.

Script paths below start at `main_project/scripts/`. C# paths start at
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Keep reference material, `base_data_files/` and classic sources read-only.

## Extend the accepted runner

Start with [definitions](../../../main_project/scripts/quest/DEFINITIONS.md)
and [execution](../../../main_project/scripts/quest/EXECUTION.md).
Trace `quest/definition_parser.gd`, `quest/command_registry.gd`,
`quest/definition_catalog.gd`, `quest/runtime.gd`, `quest/task_pass.gd`
and `quest/execution_ports.gd`. Fixed `Clock cutoff 01:30` already binds
5,400,000 ms and a matching deadline task. The wake list skips deadline
tasks. The live effect port supplies Say. The owner fixture records
duration and returns a terminal boolean. Neither implements expiry or
completion. Runtime `release()` is a lifetime handoff.

Extend the shared typed model, bindings and capability checks for this
scope. Keep command identity, provider/version, role, operands, source
spans and field provenance. Document supported import forms and native
syntax. Validate required references and the reachable execution plan
before side effects. Preserve inspection-only stock and reject unsupported
required commands without running a prefix. No parser, RNG draw, route
calculation or gameplay callback during a clock read or redraw.

## Make deadlines part of committed game time

### Close the production scheduling gap

Read [TIME scheduling](../../../main_project/scripts/time/SCHEDULER.md),
[activity policies](../../../main_project/scripts/time/ACTIVITY_POLICIES.md)
and [rest](../REST_ACTIVITY_CONTRACT.md). Trace `session/session_lifecycle.gd`
through the separate service lists for randomness, rest and calendar,
`time/calendar_clock.gd`, `time/due_work.gd`, `session/session_shell.gd`
and `startup/startup_shell.gd`. Address these integration risks explicitly.

1. Today `_continuous_effects` qualifies exactly one due provider,
   `core.timed_effects`. Ordinary time can commit directly after asking
   only that provider. Restore, MOVE/CHAR, continuation and capture also
   depend on this qualification. Compare a separately qualified QUEST
   provider with extending the existing timed dispatcher in
   `magic/timed_effects.gd` and `magic/timed_calendar.gd`. Keep TIME
   the sole timestamp and fraction writer. QUEST owns its clocks and
   requests effects from their domain owners. Prove the exact
   chosen composition, including **a quest as the only due work**.
   Preserve guard failures for unqualified compositions.
2. Bind and retire scoped services with CORE, including the idle state
   before the first lazy QUEST admission. Supply the appropriate rest
   declaration under `time/rest_participants.gd`. Follow the checked
   `calendar_next_due`, `calendar_due_current`, `calendar_apply_due`,
   `calendar_due_outcome` and `calendar_release_due` protocol. Keep planning
   pure and indexed. Use stable occurrence IDs and current revisions.
   Declare dependencies with existing timed work. Test same-instant ties,
   changes to later work, duplicate passes, stale scope, ambiguous dispatch
   and failed release. Reject a cycle or unresolved interacting order.
3. Cross `previous < due <= committed endpoint`. Settle order-sensitive
   work before advancing past it. Replan after relevant mutations. A
   newly created rule cannot earn time from before its creation.
   Preserve fractions, elapsed input and work position across budget
   yields. Keep consequential actions and
   dependent completion gated until settlement. Retry only a confirmed
   noncommit. Recover an acknowledged result without applying it again.
   Do not mutate quests from a calendar notification or advance MOVE twice.
4. Trace `time/rest_activity.gd` and `time/fast_travel.gd`. Sleep and
   loiter use paced segments. Travel splits at legs and day boundaries.
   Use actual elapsed time including interruption. Never charge an unused
   tail or treat an internal segment as the final destination for catch-up.
   Keep ordinary 100 ms quest updates gated during these activities.
   Dispatch due consequences through TIME without synthesizing task ticks
   or weakening `_eligible()`. Defer presentation safely when covered.
   A required blocking decision needs an explicit stop or continuation
   boundary that cannot deadlock the activity.

### Resolve clocks and occurrences

- Use checked integer game milliseconds. Support explicit activation
  and command starts. Retain one resolved duration per fresh clock run.
  A fixed duration comes from the definition. A random range uses the
  authorized `quest` stream via `rule/session_randomness.gd` once.
  For travel use `time/travel_route.gd` and `data/travel_policy.gd` with
  validated authored endpoints, profile and assumptions. Resolve
  `max(minimum allowance, estimate × multiplier)` once. Document rounding.
  Reject invalid estimates, nonpositive durations and overflow. No fare,
  knowledge grant, transport entitlement or later recalculation.
- Running due time is start plus duration. Stop preserves
  `max(0, due - now)`. Resume adds that remainder to the current time.
  Repeated starts cannot extend a running deadline. Paused simulation,
  offline time and stopped time spend nothing. Only an explicit new run
  can restart an expired clock. Check cancellation and stale due entries.
- Publish expiry once per run and wake the authored deadline task.
  Revalidate any pending interaction, choice and hand-in at the actual
  owner commit. Test one millisecond before, exactly at and just after
  cutoff. Keep an earlier committed transfer even if its reply arrives
  late. Verify both continuing late play and explicit terminal failure.
- Evaluate availability at the actual destination. Skipping a window
  creates no visit. Separate it from scheduled recurrence. For a jump
  from minute 0 to 40 with occurrences every 10 minutes, default catch-up
  executes 30 then 40. Skip executes 40 only. Replay with limit two
  executes 10, 20 and 40, marking 30 skipped with a diagnostic. Test an
  interruption at minute 25. Default catch-up now executes 20 only.
  Neither a budget split nor repeated delivery may change that result.
  Select missed occurrences once the actual endpoint is known. Require
  explicit ordering for work that can itself change that endpoint.
  Compute missed ranges directly. Never loop over every elapsed second.

## Finish once and keep the right facts

1. Admit an authorized ending request with instance, stable operation,
   intended success, authored failure or permitted abandonment, and
   explicit closing steps. Close ordinary objectives while finalizing.
   Keep required last prompts, choices and owner actions operable.
   Revalidate them. Preserve the supported legacy ending delay for final
   tasks. A delay expiring cannot bypass required work.
2. Distinguish precommit rejection, uncertain owner outcome and committed
   effect by existing instance/task/run/ordinal identity. A technical
   fault suspends the affected phase. Keep committed progress, recovery
   reason and outstanding step. No automatic narrative failure, tick
   retries or abandonment of protected story quests. Other independent
   quests progress when safe. Do not let `release()` bypass obligations.
3. After all required closing work settles, commit one outcome with
   identity, ending time, status, authored summary, earned journal
   references and historical context for translation. Preserve one-time
   history. Notify observers once after commit. Observer failure cannot
   undo it. Retire stale choices, clicks, timers and active reservations.
   Request cleanup from the actual owners. Preserve earned discoveries
   and permanent items. Respect NPC-021/022 follow-ups, ITEM-023 custody
   including unloaded items, and WORLD/LOC links. A postcommit fault
   resumes only unfinished cleanup. Preserve the outcome throughout.
4. Give characters typed, package-qualified story flags with declared
   initial values, readers, writers and dependencies. Keep task locals
   private. Use ordered, authorized writes and committed reads. Preserve
   the existing 64 classic mappings through `quest/dungeon_flags.gd`
   and `base/dungeon-flags`. Keep read-only links read-only. Route any
   supported legacy write through explicit mapping and owner permission.
   Require an instance or a declared selection rule for repeatable outcomes.
5. Extend `_check_starts()`, `chain()` and activation delivery. Keep
   independent follow-ups scheduled for the next eligible tick. A linked
   parent waits for its exact child instance and consumes its result once.
   Test two children of the same definition. If the parent ends first,
   release the wait and continue the child or request authorized cancellation
   as declared. Preserve recovery on refused cancellation. Use the authored
   unavailable branch for a consumed one-time target. Distinguish failed
   activation, technical fault and authored child failure. Reuse the same
   result for duplicate triggers. Reject static and dynamic circular waits
   and ungated automatic loops. Allow a legitimate repeat only on a fresh
   qualifying event or cooldown occurrence. Do not mistake an outcome
   reference for a start edge.

### Lifetime and SAVE

| Current fact or obligation | Required consumers and release |
| --- | --- |
| Clock run, due or paused remainder, recurrence cursor | TIME and QUEST use the current schedule. Invalidate replaced entries immediately. Release the dispatch result after checked acknowledgement. |
| Closing work, claims and cleanup | Responsible owners and recovery need the outstanding step and still-needed results. Release each after its last consumer settles. |
| Global, one-time fact, outcome and earned history | Character, journal and declared dependencies retain gameplay facts after active teardown. Compact tombstones retain only still-needed links, cleanup and follow-ups. Retire those as their owners finish. |
| Child link and continuation | Keep the specific result until the parent settles or explicitly releases its wait. |

Extend the controlled projection in `quest/reconstruction.gd`, which
currently rejects terminal instances. Validate character, saved TIME,
signatures, IDs, authority, links, cursors and owed outcomes atomically.
Rebuild indexes on restore. Exercise running and stopped clocks, processed
recurrence, suspended finalization, cleanup, flags, tombstones and linked
continuations. No reroll, route refresh, reopened cutoff, duplicate start,
reward, notification or repeated continuation. A completed one-time
quest stays consumed. No cumulative action histories or universal
one-week purge.

Preserve `save/capture_coordinator.gd` and `capture_blocked()` protections.
Refuse unsupported QUEST state before native capture, including retained
history. Release transient blockers when their work ends. Never erase
facts to permit a save. Preserve quest-free native saves and existing
flag restoration. Controlled reconstruction does not qualify durable
[QUEST-022](../../design/systems/QUEST/QUEST-022.md) or
[IMP-038](../tasks/IMP-038.md). No migration.

### Player feedback and DFU trace

Before editing trace `Game/Questing/Clock.cs`,
`Game/Questing/Actions/StartStopTimer.cs`, `Game/Questing/Actions/DailyFrom.cs`,
`Game/Questing/Actions/EndQuest.cs`, `Game/Questing/Quest.cs`,
`Game/Questing/QuestMachine.cs`, `Game/Questing/Actions/StartQuest.cs`
and `Game/Questing/Actions/RunQuest.cs`. Check the two-tick imported
ending intent, final actions and tombstone cleanup. Approved timing,
retention and fault rules take precedence over sampled DFU behavior.

Apply **Default UI fidelity** in AGENTS.md. Trace
`Game/UserInterfaceWindows/DaggerfallQuestJournalWindow.cs` and the
existing Say/message-box path. Supply detached deadline and outcome
projections. Show the due date/time and live remaining time for a visible
deadline, paused status and remainder when stopped, and the authored
outcome or revised objective on expiry. Use the smallest integrated quest
presentation needed. Hide internal clocks and undisclosed branches.
No new permanent HUD overlay or full journal. Compare focused stock
renders at like scale with available references and source measurements.
Check localized wording, wrapping, input, focus, dismissal, pause, cues
and timing separately. Record differences and unverified details.

## Verification and delivery

**Measure before editing.** Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
The ordinary calendar check runs every eligible physics interval.
Keep an indexed earliest due instant and narrow reads. Compare the
two integration designs above for idle overhead, ordering and recovery.
Measure the same occupied-room input before and after, then compare
one clock with sixteen sleeping clocks and a simultaneous due burst.
Record lookups, effects, pass count, first use, peak and total cost,
and identical committed time and order. Check idle release and a long
jump with sparse events separately. No invented timing or mod limits.

Use [Increment 2 runs 5, 13–15 and 18](../evidence/IMP-028-2-QUEST-2026-12-24.md#reproduction-and-exact-runs).
Run 5 holds a **pre-quest** occupied shop generation. Run 13 at
`main_project/tests/.checks/ph-crossing-headless-d3c0bbd19aeb4d5ca255ccbfa965fc6b/`
passed 132 checks with installed classic data, full adapters, fixed seed,
copied save, fresh reader process and no performance switch. Its ten
settled ticks took 110 µs idle and 109 µs with sixteen errands awaiting
Talk. This probe omits calendar work. Capture a matched TIME observation
before changing that path. Quest launch stages do not support
`-CapturePerformance`.

Existing selectors below are alternatives for affected boundaries.
Run from repository root. Check the writer's content plan, character,
schema and occupied facts first. If incompatible, use the short writer
with the new inputs and replace `$writer` with its printed root.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest
$writer = 'main_project/tests/.checks/ph-crossing-headless-312d53aca81e4ecd9e54047e7466c8da'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer
```

1. Smoke-test pack publication, bindings, seed, clock, requester, save
   and target. Stop dependent assertions on setup failure. Extend
   [owner cases](../../../main_project/tests/quest_execution_cases.gd)
   with small selectable timing, rejection, retry and reconstruction
   checks. Existing selectors alone cannot prove this increment.
2. Preserve [Lantern](../../../main_project/tests/fixtures/quest/Lantern/quests.json)
   and its [legacy equivalent](../../../main_project/tests/fixtures/quest/lantern-legacy.txt).
   Carry the [shared fixture](../tasks/IMP-028.md#execution-and-integration-fixture)
   through real clock start, global-00, rearm and scheduled child.
   Add explicit closing work to a companion. Commit the controlled grant,
   fail the second operation before commit, keep the quest nonterminal,
   reconstruct, retry only the second and prove one grant and one end.
   Also interrupt after mutation before acknowledgement and during cleanup.
   Keep unavailable generation, hand-in, reward, jail and cleanup providers
   clearly controlled. A production plan requiring an absent owner must fail.
3. Extend [occupied play](../../../main_project/tests/quest_play_cases.gd)
   with a runnable timed companion to [Errand](../../../main_project/tests/fixtures/quest/errand.txt).
   Use real Talk, dismissal, timer, outcome and follow-up. Manually inspect
   cutoff and retry in-session. Add short real elapsed checks via
   [rest](../../../main_project/tests/ph_rest_cases.gd) and
   [travel](../../../main_project/tests/fast_travel_cases.gd).
   Their injected due providers alone cannot demonstrate QUEST. Cross an
   actual quest cutoff during rest and during a short map trip. Interrupt
   a trip before a later deadline. Verify the retained remainder, lack
   of a premature expiry and no extra fare. Check the same recurrence
   across different internal segment sizes. Use an authorized controlled
   jail advance for the TIME boundary pending IMP-044.
   Start ready to rest or already outside near a valid destination.
   **No full PH walkthrough, creator replay or long approach.**
4. Run independent focused headless and rendered checks with disposable
   storage. Verify affected native save/load in separate processes.
   Batch repairs, isolate failures and repeat invalidated checks only.
   Reuse unaffected evidence with original identities and limits.
   If shipped DATA domains, resources or counts change, run
   `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
   and reconcile every delta before inventory updates. Repeat after fixes.

Update task progress, affected owner contracts, [author guide](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
and a compact criterion ledger. Include commands, short human route,
build, fixture, configuration, expected/actual results, timing, limitations
and deferred joins. Keep full recovery episodes and notices in Increment 4,
resource binding in IMP-029, journal/dialogue in [IMP-030](../tasks/IMP-030.md),
rewards in IMP-031, faction eligibility in IMP-032, opening in IMP-036,
native quest persistence in IMP-038, jail in IMP-044, executable providers
in IMP-050/051 and author tooling in IMP-053.

Leave acceptance, IMP-028 and M3 open. PH-25, comprehensive verification,
broad regression, integration, corpus, performance, stress and platform
sweeps and Windows debug/release exports are **deferred, awaiting explicit
user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace edits from [pack setup](../../../main_project/tests/quest_pack_cases.gd)
through resolved DATA, activation, TIME, outcome and the real consumer.

- Exercise a disposable folder pack, dependent ZIP and loose override.
  Change the deadline or route allowance and an expiry branch with visible
  translated text. Prove the winning cutoff, result and follow-up in play.
  Check stable IDs, untouched fields, provenance, menu lock and fresh
  publication. Compare added-pack preparation and runtime cost separately.
- Test same-name flags across packages, authorized and denied reads and
  writes, invalid clock parameters, a missing link and an automatic cycle.
  Keep diagnostics attributable to the offending source after an unrelated
  edit. Reject stale tickets, partial publication and silent fallback.
  Repair explicitly and verify the corrected behavior and reconstruction.
  Preserve restricted Luau and trusted GDScript boundaries.
- **Repair in-scope defects** and repeat affected checks. Report findings,
  fixes, evidence and remaining limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
  only for exact task-owned inactive outputs. Preserve compact reports,
  reviewed captures and unique inputs. Leave prior writers, live saves,
  installed mods, global inventories and Git commits alone.
