# IMP-028 Increment 2 · Task execution

Implement **only [IMP-028 Increment 2](../tasks/IMP-028.md#approved-quest-execution-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript under `main_project/`, focused checks, updated
contracts and evidence, then a mod support review with in-scope repairs.
Preserve existing changes and leave work uncommitted.

## What must work in the game

In an ordinary ready character session with an enabled data-only pack,
an authorized request activates the resolved quest. A player can interact
with a placed NPC, choose between competing quest interactions when
necessary, read an authored message and dismiss it. The right task
advances once. A scripted follow-up waits for the next eligible tick.
A fresh qualifying interaction can run a rearmed task again. Demonstrate
that interruption and retry cannot duplicate the first effect.

**Keep the post-PH integration policy.** Install the QUEST owner in the
normal session composition with test hooks off. Use real locked DATA,
CORE gates, TIME, MOVE/NPC routing, gameplay input and presentation.
A short fixture may supply the initiating request and a logical target
that a later quest giver or generator will supply. From admission onward
exercise the production path. No test-only runner, direct task edits,
hardcoded demo behavior, auto-start on pack installation, new title option
or debug command. Preserve normal New Game, Load Game and quest-free play.

## Check the starting point

Review status, history, current changes and callers first. The user
[accepted Increment 1](../evidence/IMP-028-1-QUEST-2026-12-24.md#user-acceptance)
through `9573e5de` on December 24. [M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md)
covers the [listed prerequisites](../tasks/IMP-028.md#prerequisites-and-proposed-integration)
IMP-005, IMP-009 through `b33fa5a` and IMP-014. Use the accepted
[world](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance)
and [placed people and interiors](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
for real interaction evidence. Parent IMP-028 and M3 remain open.

- Apply [QUEST-008](../../design/systems/QUEST/QUEST-008.md) and
  [QUEST-009](../../design/systems/QUEST/QUEST-009.md) with
  [start decisions](../../design/GAMEPLAY_DECISIONS.md#quest-008-interview-decisions)
  and [task decisions](../../design/GAMEPLAY_DECISIONS.md#quest-009-interview-decisions)
  D01–D03 each. Read [QUEST-004](../../design/systems/QUEST/QUEST-004.md)
  for one-time history, the task's QUEST-005/006 for command contracts
  and 010/011/020/023 for later handoffs.
- Follow the task's approved GAD-01/02/05/09/10, CORE-005/012/015,
  [MOVE-018](../../design/systems/MOVE/MOVE-018.md),
  [MOVE-023](../../design/systems/MOVE/MOVE-023.md), NPC-022/023,
  [QUEST-022](../../design/systems/QUEST/QUEST-022.md) and
  [state lifetime policy](../STATE_LIFETIME_POLICY.md). Keep original
  data, `base_data_files/` and `reference_material/` read-only.

Script paths below are relative to `main_project/scripts/`. C# paths
start at `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Trace `Game/Questing/QuestMachine.cs` (Update, Tick, StartQuest,
ScheduleQuest), `Game/Questing/Quest.cs`, `Game/Questing/Task.cs` and
the relevant actions before editing. DFU calls its started event both
inside StartQuest and again in the scheduled drain. Follow QUEST-008's
single post-commit notification and explicit giver binding.

## Build the production execution path

### Bind the published model

Use the [Increment 1 contract](../../../main_project/scripts/quest/DEFINITIONS.md),
`quest/definition_catalog.gd`, `quest/definition_parser.gd` and
`quest/command_registry.gd`. Read the detached definition against
`core.actors.definitions` and its committed content ticket. Use
`value.model.tasks`, ordered commands, zero-based ordinals, provider,
version, typed operands, decimal message keys and source spans. Avoid
reparsing text, polling DATA or invoking arbitrary methods by name.

Distinguish inspection, static validation and execution capability.
Static reads currently report `runtime_available=false`. Provide an
explicit runtime admission result for the actual owner composition.
Validate required context, references and handlers before exposing
an instance or running a prefix. Keep unsupported stock inspectable.
An optional operation still needs a valid declaration and arguments.
Extend the shared grammar and validation narrowly where the model lacks
required behavior, including start policy, legacy monitoring and explicit
interaction roles. Document defaults, compatibility and diagnostics.
Do not grant giverless starts or execution rights by inference.

### Admit starts and drive ticks

1. In `session/session_lifecycle.gd` trace service construction, readiness,
   retirement and replacement. Give QUEST one activation operation.
   Capture stable request identity, origin, requester authority, character,
   scope, definition, intended giver and faction, offer, prerequisites,
   order and declared wait policy. Revalidate at commit. Never substitute
   the last clicked NPC. A valid unloaded logical target can qualify when
   deferred attachment is supported. Preserve the original target while
   waiting. Reject invalid context, expired offers and lost eligibility.
2. Stage required registrations and bindings. Commit them with the active
   instance, actual activation time from TIME and applicable one-time
   history keyed by character and stable definition. Failure leaves no
   active instance, disclosure, side effect or consumed eligibility.
   Race two requests. Only one can consume a one-time start. Independent
   requests may start a repeatable quest. Emit one scoped notification
   with identity and origin after committed state is readable. Diagnose
   observer failure without rollback or a second notification.
3. Trace `startup/startup_shell.gd` → `session/session_shell.gd`
   (`advance_calendar` and continuations), `session/session_gates.gd`
   and `time/calendar.gd`. Define a single eligible simulation boundary.
   DFU targets ten ticks per second and suppresses load/fade work.
   Document the chosen cadence and gate mapping. Protect startup, pause,
   modal input, crossings, save/restore, retirement, rest, travel and
   interrupted time settlement. No render-driven updates, duplicate
   ticks on continuation or synthetic ticking through skipped game time.
4. At tick entry freeze the eligible requests. Drain in recorded order.
   Explicit waits keep identity and order, independent ready work proceeds
   and declared dependencies still apply. Scheduled activations can update
   later that tick. Safe external immediate requests can commit now and
   first update next eligible tick. Defer new requests from the drain,
   observers and running tasks, including immediate calls, until the next
   eligible tick. Prevent nested updates. Recheck scope after callbacks.

### Execute tasks in order

- Update resources first. Define deterministic ordering across instances.
  Within a quest preserve authored condition/action interleaving and let
  later tasks see earlier commits. Skip dropped tasks and completed
  effects. Respect breaks and terminal signals. Flush messages and pending
  click rearms at task boundaries. Resume at the correct outstanding step.
- An ordinary legacy trigger can activate an inactive task. The first
  evaluated always-on trigger can set or clear it. Later always-on triggers
  can only set it. Trace `Game/Questing/Actions/WhenTask.cs` and
  `Game/Questing/Actions/ClearTask.cs` for chained predicates and self-clear.
  Check `PersistUntil` **after** an eligible action pass even when the target
  was set on entry. Stop if set, otherwise rearm. Test both branches.
- Native event mode needs a fresh authorized event. Rising mode starts
  from false, fires once on initial truth and respects a restored true
  baseline. Continuous truth maintains eligibility without repeating
  completed actions. A reset, fresh qualifying event or authored recurrence
  gets a distinct run. Test clear/rearm without same-pass recursion.
- Implement real local set, clear, predicates, clicked events, message
  delivery and scheduled starts. Read mapped globals through
  `quest/dungeon_flags.gd`. Preserve its 64 flags and narrow writer.
  Query ITEM for eligible units, including split stacks and mixed matching
  definitions for a category. An exact ID counts only that definition.
  A shortfall is false. No consumption, custody change or RNG draw.
  Document trigger classification for each condition. Preserve the
  difference between one compound predicate and separate trigger lines.

### Route interaction and feedback

Follow `move/world_interaction.gd` into `npc/placed_people.gd` through
`bind_participant`, `reserve`, `request`, `confirm` and cancellation.
Today one participant binds and one reservation occupies an actor/action.
Support competing QUEST candidates behind that boundary without losing
ordinary dialogue/service routing, Info or unrelated reservations.
Scope observation or replacement to the intended actor and action.
Release it when the owning action ends. Verify that a second NPC with
the same appearance, name or faction remains independent.
Keep the existing preliminary observation callback effect-free. Use the
authorized event for gameplay. Revalidate actor, incarnation, room,
access, action, session and interaction sequence at dispatch.

Within a chosen quest the first eligible consuming task in authored
order claims the interaction. Keep its claim through interruption.
Explicit observers may react once. A second consumer or rearmed click
needs fresh input. If multiple quests can consume and routing cannot
choose uniquely, offer a scoped **player choice before dispatch**.
Cancellation acts on neither. Reject stale or repeated confirmation,
changed target and dropped tasks. Never resolve ambiguity by load order.

Apply **Default UI fidelity** in AGENTS.md. Trace
`Game/Questing/Actions/Say.cs` → `Quest.ShowMessagePopup` →
`Game/UserInterfaceWindows/DaggerfallMessageBox.cs`, including immediate
break, page order, click-to-close and cancel. Use the closest DFU choice
pattern. Show the resolved message and localized controls through the
game's presentation owner. Compare focused stock renders at like scale
against source measurements and available references. Check wrapping,
focus, pause, dismissal, input leakage, cue timing and continuation.
Record intentional differences and unverified details.

## Retain only what unfinished work needs

Use stable instance, task, run and action identities including authored
ordinal. Carry the same operation identity into owner calls. Distinguish
precommit rejection, committed result, and uncertain delivery requiring
owner reconciliation. Redelivery returns the existing outcome while
owed. Once released, reject obsolete deliveries using scoped identity
and progress. Never repeat an effect to discover whether it committed.

| QUEST record | Consumers and release |
| --- | --- |
| Pending start, original context, dependency and order | Admission and restore need it through wait, commit or definitive failure. Release delivery state after required handoff. |
| Active bindings, locals, trigger baseline, run and next action | Executor, owner projections and restore use current facts. Replace superseded state, release on retirement after obligations settle. One-time history survives ending for the character. |
| Claim, unfinished action and required owner result | Dispatcher, executor and recovery hold only what is needed to finish or reconcile. Release on consumption and settlement. Disconnect scope callbacks on replacement. |

Demonstrate controlled owner snapshot and reconstruction of supported
pending and active states, queue order, waits, one-time history, claims
and partial runs. Check definition and command compatibility. Rebind
valid restored identities and revalidate once required owners are ready.
No replayed activation, new edge, duplicate message or repeated owner
effect. Reject inconsistent references atomically. Keep existing native
saves and `base/dungeon-flags` intact. Treat unsupported capture windows
explicitly through SAVE admission so no live work silently disappears.
Document the boundary and release condition. No permanent save lock,
action journal, growing deduplication set, migration or native quest
restore claim. Use separate processes for affected native SAVE checks.

## Prove the behavior with short routes

1. Smoke-test fixture publication, tickets, requester, gates, target and
   resources. Stop dependent assertions on setup failure. Test the
   QUEST-008/009 criteria at the owner first, including duplicate, failed,
   interrupted and restored cases. Use the real validated
   [__DEMO02](../../../main_project/content/faction_quest/Quests/__DEMO02.txt)
   (`packs/dfu#quest-001`) with authorized context. Verify hat then shades,
   the compound condition and one 1010 popup, “Wearing hat and shades”.
   Compare a native equivalent. Keep unsupported `quest-000` unavailable.
2. Preserve [Lantern](../../../main_project/tests/fixtures/quest/Lantern/quests.json)
   and its [legacy equivalent](../../../main_project/tests/fixtures/quest/lantern-legacy.txt).
   Carry forward the [shared fixture](../tasks/IMP-028.md#execution-and-integration-fixture)
   with its 90-minute cutoff, global-00, quantity checks, give then say,
   self-clear and scheduled follow-up. Use controlled contracts only for
   missing later providers. Preserve the declared command order and
   check the actual handler reached. Commit the first operation of
   the give/say pair through its controlled owner, fault the
   second before commit, retain the first outcome and keep closing work
   pending. Retry the outstanding step and assert one delivery. Also
   interrupt after commit before acknowledgement. No second grant.
   Reject unsupported live bindings cleanly. Preserve the full later
   deadline and recovery checks.
3. Add a small runnable companion using available operations and explicit
   start context. Verify its message, chain, claims and rearm through a
   real production session. Reuse [quest pack setup](../../../main_project/tests/quest_pack_cases.gd)
   and the short room/aim helpers in [placed cases](../../../main_project/tests/placed_cases.gd).
   Keep the controlled Participant checks for single binding, stale
   confirmation and reservation conflicts. Exercise the real participant
   separately through normal input without replacing it with a fake. Start
   ready near the target or reuse a compatible saved generation. No full
   PH walkthrough, creator replay or long travel route. Manually check
   the interaction and fault/retry path in-session and record the result.

### Cost and verification policy

Before editing, follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare a full per-tick scan with active work and indexed event routing.
Measure the unchanged ready idle route first, then idle, one active quest
and a representative increase of active and waiting tasks separately.
Match build settings, inputs, elapsed simulation, cache and capture options.
Record tick cost, tasks evaluated, notifications and useful effects.
Check first use, wakeup, retirement and unchanged ordering. Avoid idle
catalog copies, repeated sorting, unrelated target scans or invented caps.

These are existing selectable checks from repository root. Choose affected
ones. The inn stage checks a placed provider with a controlled consumer.
Reuse its setup selectively. Extend the harness with short execution
stages and record exact new commands. Existing stages alone provide no
quest execution coverage.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-pack
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-inn
```

See [Increment 1 runs 18, 20 and 21](../evidence/IMP-028-1-QUEST-2026-12-24.md#exact-runs).
Run 18 under `main_project/tests/.runs/launch-audit-headless-35bbebc4202747afacfef64d92ac669d/`
used Godot 4.7.2, disposable setup, installed classic data, full composition
and Lantern. Its `quest-pack-result.json` records 36 passes, 98 µs first
read and 7,242 µs for the next 100. Those are static observations only.
Quest selectors do not support `-CapturePerformance`. If shipped DATA
domains, resources or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile all deltas against run 16 before updating the inventory.
Repeat after corrections.

Run independent focused headless and rendered checks for the delivered
path with isolated storage and controlled time, input and seed. Batch
repairs, reproduce failures at the smallest affected boundary and reuse
unaffected passes with their original identities and limits. Update the
task, owner contracts, [author guide](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
and compact ledger with expected/actual results, build, fixture, sources,
configuration, costs, invalidations, human steps and open integrations.

Leave TIME deadlines, exact cutoff, completion, globals and tombstones to
Increment 3 and full fault recovery and episode notices to Increment 4.
[IMP-029](../tasks/IMP-029.md) owns generation and world binding,
[IMP-030](../tasks/IMP-030.md) offers, dialogue and journal,
[IMP-031](../tasks/IMP-031.md) rewards and actions,
[IMP-032](../tasks/IMP-032.md) faction eligibility,
[IMP-036](../tasks/IMP-036.md) opening activation and
[IMP-038](../tasks/IMP-038.md) durable persistence. Keep executable
providers with IMP-050/051 and author starts and inspection with IMP-053.
Leave user acceptance, parent IMP-028 and M3 open. PH-25, comprehensive
verification, broad integration, regression, corpus, performance, stress
and platform sweeps and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace author edits through setup, validation, locked publication, runtime
admission, trigger, effect and visible feedback.

- Exercise a folder pack, dependent ZIP and loose override using disposable
  roots. Change a real condition or rearm rule and a visible message.
  Show the expected winner in play, unchanged unrelated fields and stable
  original IDs. Verify order, provenance, localized presentation and a
  fresh configuration after replacement. Keep the live plan locked.
- Break a required reference in A and make an unrelated valid edit in B.
  Retain A's provider, line, command and reason. Check explicit repair,
  B's survival, rejected or superseded tickets, stale callbacks and no
  partial activation. Distinguish an invalid binding from a valid command
  with an unavailable runtime owner. No fallback, arbitrary script calls
  or new Luau or trusted GDScript authority.
- Check duplicate and retry behavior with the override active. Compare
  publication and real consumption costs separately. **Repair in-scope
  defects** and recheck affected observations. Report findings, repairs,
  evidence and remaining limitations. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
  only for exact task-owned inactive outputs. Preserve compact reports,
  reviewed captures and unique inputs. Leave older roots, live saves,
  installed mods and global storage inventories alone.
