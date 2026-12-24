# IMP-028 Increment 4 · Fault recovery

Implement **only [IMP-028 Increment 4](../tasks/IMP-028.md#approved-quest-execution-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript in `main_project/`, focused checks, updated
contracts and evidence, then a mod support review with in-scope repairs.
Preserve existing changes. Leave work uncommitted.

## What must work in the game

When a quest needs technical recovery, the player gets **one notice**.
Opening the Journal shows which quest needs attention, what went wrong
in player terms and what the player can do now. A failed retry keeps the
same status without another notice. Once the owner confirms recovery,
the status clears and the quest continues from the outstanding step.
The player keeps earned progress and cannot collect a second reward.

A late delivery that ends in authored failure is an ordinary quest outcome.
If delivering that ending itself breaks, preserve the intended ending,
recover the interrupted work and show the final result once. If cleanup
breaks after completion, keep the ending readable throughout recovery.

**Keep the post-PH integration policy.** Connect the normal session's
`core.quests`, locked DATA, TIME, placed NPC interaction, HUD, Journal
and owner responses. Use the real input and presentation paths. A fixture
can arrange a nearby character, submit a trusted start and inject a failure
at a named boundary. All recovery behavior must work with test controls
off. No parallel runner for the playable proof, automatic quest starts,
new cheats, title options or hardcoded sample quest behavior.

## Check authority and delivered work

Inspect status, recent commits, local changes and callers first. The user
accepted [Increment 3 through `6cea101e`](../evidence/IMP-028-3-QUEST-2026-12-24.md#user-acceptance)
on December 24, following [execution at `40c5f89c`](../evidence/IMP-028-2-QUEST-2026-12-24.md#user-acceptance)
and [definitions at `9573e5de`](../evidence/IMP-028-1-QUEST-2026-12-24.md#user-acceptance).
[M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md) covers the
[listed prerequisites](../tasks/IMP-028.md#prerequisites-and-proposed-integration)
IMP-005, IMP-009 through `b33fa5a` and IMP-014.

- Apply [QUEST-023](../../design/systems/QUEST/QUEST-023.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-023-interview-decisions),
  [QUEST-011](../../design/systems/QUEST/QUEST-011.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-011-interview-decisions).
  Preserve QUEST-004/005/006/008/009/010/020 and the task's approved
  GAD-01/02/05/09/10. Check [QUEST-018](../../design/systems/QUEST/QUEST-018.md),
  [QUEST-022](../../design/systems/QUEST/QUEST-022.md), CORE-013/015/016,
  UI-001 and [state lifetime](../STATE_LIFETIME_POLICY.md).
- Read [definitions](../../../main_project/scripts/quest/DEFINITIONS.md),
  [execution](../../../main_project/scripts/quest/EXECUTION.md) and the
  [Increment 3 ledger](../evidence/IMP-028-3-QUEST-2026-12-24.md#decisions-and-criterion-ledger).
  Script paths below start at `main_project/scripts/`. Keep classic data,
  `base_data_files/` and `reference_material/` read-only.

## Make recovery an explicit QUEST responsibility

Trace `quest/runtime.gd`, `quest/task_pass.gd`, `quest/execution_ports.gd`,
`quest/clock_book.gd` and `quest/reconstruction.gd`. Build on the existing
cursors, owner receipts and `recovery(id)` query. Today `retry()` can
clear `state.fault` and wake a task before the next pass knows whether
it succeeded. Resource/read faults may have no operation string.
Postcommit work is in `_cleanup` after the active instance disappears.
Cover all three cases.

### Classify the result before presenting it

| Situation | Required behavior |
| --- | --- |
| Invalid content, failed candidate or uncommitted activation | Keep diagnostics with phase, source and requester. Surface a blocker through setup, load or the requesting flow when action is needed. No phantom active quest, consumed one-time history or recovery popup for a handled candidate. |
| False predicate, missed deadline, consumed one-time target, authored failure or permitted abandonment | Use the declared branch and normal ending rules. An unavailable owner read must remain distinguishable from a false condition. |
| Required work interrupted before outcome commit | Suspend the affected task or closing phase. Retain its exact position, claims, intended outcome and owed owner results. Independent quests continue when eligible. |
| Cleanup interrupted after commit | Keep the terminal record, history and delivered continuations intact. Recover only outstanding cleanup under its owner and step identity. |
| Optional observer or diagnostic failure | Diagnose without undoing committed work, repeating a notification or manufacturing a gameplay failure. |

### Recover the exact obligation

1. Identify the episode independently of its display text and the current
   retry attempt. Scope it to character, definition, instance, phase and
   stable affected work. Bind controls to the current session, content
   ticket, episode and action revision. Give failures such as
   `resource_unavailable` a stable target even when no command ran.
   The current child test calls `retry` with an empty operation. Extend
   the check so an old retry cannot target a later fault in that child.
   Keep one episode through repeated reports, pending reconciliation
   and unsuccessful retries. Only confirmed resolution
   ends it. A later independent fault can start a fresh episode.
2. Keep the existing instance/task/run/ordinal operation key and owner
   decision. For a confirmed rejection, revalidate current eligibility
   before another attempt. For an uncertain result, ask the original
   owner about that exact operation first. Adopt a confirmed commit,
   retry only on an explicit safe noncommit and retain unknown work
   without guessing. Preserve prior writes, items, assigned draws,
   earlier commands and receipt release conditions. Inspect every fault
   path, including read errors, deadline actions and cleanup. Never
   recognize an unsafe result as successful just to advance the cursor.
3. Prevent ordinary ticks, fresh clicks, link callbacks and presentation
   from running suspended tasks. Preserve TIME's committed facts, exact
   dispatch and release through `magic/timed_calendar.gd`. Expiry still
   closes an uncommitted on-time path. An earlier committed transfer
   stands through a lost reply. Reconcile overdue work in order without
   replaying a clock, masking a pending deadline or bypassing a TIME hold.
   Test a failed required action with time advancing before recovery.
4. Distinguish a failed child activation from a fault in an admitted
   child. Preserve the parent wait, specific child, consumed/unavailable
   branch and one continuation. Keep refused cancellation recoverable.
   Check `_release_links()`, `_commit_end()` and `_clean()`. Multiple
   cleanup steps share an operation prefix. A stale reply for an earlier
   step must never authorize the next one.
5. Only present supported owner actions. Retry or reconciliation needs
   current authority. Offer repair only where a real owner supports it.
   Recheck protection and disposition at dispatch. The current
   `_abandon()` rejects every fault. Support an explicit ordinary
   abandonment when `ending abandoned` authorizes it and settlement is
   safe. Keep protected quests, ambiguous transfers and required closing
   or cleanup work intact. No force-finish, deletion, rollback, provider
   substitution or implicit retry loop.

## Connect notices and actions to ordinary play

- Extend `present_journal()` through the mapped Journal action (stock K)
  in `session/session_shell.gd`. It currently skips an active instance
  without visible deadlines or earned entries and only shows a summary
  for finished quests. Include recovery in both cases. Keep deadlines,
  earned entries and summaries. Distinguish simultaneous instances with
  identical titles. Show a localized, actionable public reason, status
  and available actions. Preserve hidden branches and undisclosed targets.
  Keep operation IDs, exception details and author data out of player text.
- Present one scoped notice when safe. Retain undelivered notice state
  across covered UI, rest, travel and crossings. Define and test the
  delivery acknowledgement. Reopening, polling, dismissal, a failed
  presentation and restore must neither lose an owed notice nor repeat
  a delivered one. Retire stale UI on resolution or session change.
  If using `session/gameplay_recovery.gd`, note that `notify()` discards
  the result. `ui/gameplay_hud.gd` filters unknown routes by default and
  `ui/hud_notices.gd` can merge, supersede or evict queued text.
  Prove actual visibility and avoid losing a second quest's notice.
  Check the [notice routes](../../../main_project/content/ui/hud.json)
  and [recovery text](../../../main_project/content/text/recovery.csv).
  Respect input remapping when directing the player to the Journal.
- Trace `session/session_prompt.gd`, `session/window_stack.gd` and
  `ui/dungeon_message.gd`. The response callback runs **before** the
  window closes. The runner requires eligible gameplay. Follow the
  deferred confirmation pattern in `_choose()` and `_confirmed()`.
  Retire the exact hold and revalidate through the trusted requester.
  Handle cancellation, repeated input, changed authority and a stale
  callback. Keep legitimate pending prompts in order. A Journal read
  must never advance simulation or implicitly accept an action.

Apply **Default UI fidelity** before editing. In the pinned
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`
trace `Game/Questing/QuestMachine.cs` (Tick and StoreQuestException),
`Game/UserInterface/HUDQuestDebugger.cs`,
`Game/UserInterfaceWindows/DaggerfallQuestJournalWindow.cs`,
`Game/UserInterfaceWindows/DaggerfallMessageBox.cs` and
`Game/UserInterfaceWindows/DaggerfallListPickerWindow.cs`. DFU can remove
an ordinary faulty quest and log a protected one. Follow the approved
suspension rules. For new controls use the closest DFU pattern and
[existing 1152×648 comparisons](../evidence/IMP-028-3-QUEST-2026-12-24.md#presentation-and-short-review-route).
Compare focused stock renders at like scale. Check wording, glyphs,
wrapping, dismissal, focus, pause, click-through, cue timing and
translated variants. Record deliberate differences and unverified details.

## Separate recovery facts from diagnostic detail

| Record | Owner, consumers and release |
| --- | --- |
| Episode summary, current reason and notice state | QUEST supplies the current player and restore projections. Retain through attempts, release on resolution. Keep the notice obligation only until delivered or obsolete. |
| Suspended operation, decision, claim and step cursor | QUEST and the responsible owner retain only what retry, continuation, cleanup or supported reconstruction still needs. Release on checked consumption. Character history, earned outcomes and one-time facts survive. |
| Open control and deferred response | UI holds a scoped action reference until close, cancellation, dispatch or invalidation. Rebuild availability from the owner. |
| Bounded diagnostic detail | Supply disposable, detached context for tests and later DEV tools. Eviction, unavailable logging and session retirement cannot determine gameplay or erase an outstanding obligation. |

- Classify validation, generation, activation, execution, cleanup and
  restoration. Distinguish finalization when relevant. Aggregate by
  instance or definition, phase, action/operation and stable reason.
  Retain a count and recent context. Include available source and span,
  original identity, winning provider, command/version, task/run/ordinal,
  owner and relevant committed/pending outcomes. Missing context stays
  explicitly unavailable. Inspect `quest/definition_catalog.gd` and
  `mod/content_diagnostics.gd`. Avoid raw save contents, credentials,
  stack dumps and personal paths.
- Honor [DEV-004](../../design/systems/DEV/DEV-004.md#approved-retention-and-export-rules).
  Its detailed application trace has ceilings of 1,000 entries and 4 MiB,
  whichever comes first, with least-recently-updated eviction and a loss
  indication. Keep this increment's context bounded within those limits.
  No per-quest multiplication of that budget. Provide a small sanitized
  reproduction report in the test evidence. Leave the full run trace,
  search, export UI, console and isolated author starts to
  [IMP-053](../tasks/IMP-053.md). Inspection uses recorded results,
  never reevaluates conditions, spends RNG or invokes effects.
- Extend the controlled `snapshot()` and `restore()` contract. Validate
  current time, content signatures, owner results, phase, links, operation,
  step and notice coherence before atomic publication. Rebind supported
  episodes to the new scope. Restore with detailed diagnostics absent.
  A suspended quest stays suspended. A delivered notice stays delivered.
  Reject inconsistent projections without mutating the live owner.
  Preserve explicit exclusions for unsupported windows and in-flight work.
- Keep `capture_blocked()`, `save/capture_coordinator.gd`, quest-free saves
  and `base/dungeon-flags` intact. No durable QUEST codec or migrations.
  Blocked loads remain with CORE-013. Leave durable recovery to
  [IMP-038](../tasks/IMP-038.md) and complete journal restoration to
  [IMP-030](../tasks/IMP-030.md). Never clear an obligation to enable SAVE
  or grow an action journal or session-wide deduplication set.

## Prove the behavior at the shortest useful boundary

1. Smoke-test publication, requester, scope, content lock, target and fault
   point. Stop dependent assertions on setup failure. Extend
   [execution cases](../../../main_project/tests/quest_execution_cases.gd)
   and [timing cases](../../../main_project/tests/quest_time_cases.gd).
   Preserve [Lantern](../../../main_project/tests/fixtures/quest/Lantern/quests.json)
   and [Closing](../../../main_project/tests/fixtures/quest/closing.txt).
   Commit the grant, reject Say, fail a retry, reconstruct and settle it.
   Assert one episode, one grant, one message and one ending. Separately
   lose the grant reply, retain uncertainty and reconcile by key. Fail
   site cleanup after item cleanup. Verify that only the site resumes.
   Keep child, cutoff, protected refusal and lost TIME release assertions.
2. Exercise the **live** owner in [occupied play](../../../main_project/tests/quest_play_cases.gd).
   The existing `Cases._fault()` builds another Runtime. Retain that
   controlled evidence and add a selectable case using the actual
   `core.quests`. A useful route is [Courier](../../../main_project/tests/fixtures/quest/courier.txt)
   at the clerk. Compare normal late return with a controlled rejection
   of its required Say after `@quest:fail`. Inject only at that boundary.
   Use real Talk, notice, Journal, Retry, dismissal and follow-up.
   No direct fault edits, manual ticking or direct retry as the player
   proof. Check one failure outcome, one continuation, retained journal
   entry and released reservation. Recheck an unrelated interaction.
   Include a still-suspended instance with no timer or earned entry.
   Prove the Journal can find it and the ordinary game remains playable.
3. Verify two simultaneous episodes, unavailability after opening,
   duplicate response, replacement session, repeated Journal reads,
   no-action status and a new fault after recovery. Test aggregation and
   eviction with small controlled limits. Confirm no status loss or new
   draws. Reject mismatched episode, cursor or receipt data atomically.
   Manually inspect the fault/retry route and reproduction report.

### Matched cost and testing policy

Before editing follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Use the [Increment 3 measurements](../evidence/IMP-028-3-QUEST-2026-12-24.md#matched-observations)
and [run identities](../evidence/IMP-028-3-QUEST-2026-12-24.md#reproduction-and-exact-runs).
The headless reader at
`main_project/tests/.checks/ph-crossing-headless-ac6796b3f3d0403da19073b30a59dd9b/`
passed 185 checks. Full adapters, installed classic data, fixed 32 zero
bytes, DATA opening, fresh process with copied shop save, no performance
switch. Its idle 60 intervals included 10 quest passes, 105 µs total
runner time and 10,190 µs calendar time. Those observations exclude
recovery. Measure Journal opening before edits. Compare unchanged idle,
one and sixteen suspended instances, repeated reports and Journal reads
with matching inputs. Track actual dispatches, notice count, retained
bytes and peak cost. Avoid scanning history per frame, formatting on
every tick or deep-copying definitions to read one status. Check release
on retirement. The prior launch ledger noted an unresolved two-instance
ObjectDB warning. Check for new retention without expanding into unrelated
cleanup.

Existing selectors from repository root are alternatives. Extend the
relevant ones or add small recovery stages. Verify the saved generation
and content identity before reuse. Run the writer only if needed, then
substitute its printed root. The rendered reader supports `-QuestReview`
for [stepped inspection](../evidence/IMP-028-3-QUEST-2026-12-24.md#presentation-and-short-review-route).
Add the recovery stop and document it. Use automatic playback otherwise.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest
$writer = 'main_project/tests/.checks/ph-crossing-headless-52e671e02e0d4f2da61009790bc94e24'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer
```

Use independent focused headless and rendered runs with disposable storage.
Use separate processes for affected native restore checks. Batch repairs,
keep short reproducers and repeat only invalidated checks. **No full PH
walkthrough, creator replay or long approach.** If shipped DATA domains,
resources or record counts change, including new labels, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile deltas before inventory updates and repeat after corrections.

Update the owner contracts, [author guide](../../../main_project/scripts/mod/README.md#author-a-quest-pack),
task and compact evidence ledger with human steps, commands, build,
inputs, expected/actual results, costs and remaining gaps. As this is the
last planned increment, map parent acceptance criteria to new and still
valid evidence from all four increments. Record dependencies and reuse
limits. Keep real bindings, offers, rewards, faction eligibility, opening,
jail and executable providers with IMP-029/030/031/032/036/044/050/051.
Leave user acceptance, parent IMP-028 and M3 open. PH-25, comprehensive
verification, broad integration, regression, corpus, stress, performance
and platform sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace an author's changes from [pack setup](../../../main_project/tests/quest_pack_cases.gd)
to the real recovery controls, owner dispatch and outcome.

- Reuse Lantern folder → dependent Night ZIP → loose override. Courier's
  deadline changes from three minutes to two to one. Verify the winning
  message, late branch and provider provenance during recovery. Override
  a localized reason or control through the supported text path. Verify
  legibility, stable action identity and unchanged authorization.
  Compare the cost of publishing the added data separately from
  displaying and resolving the player's recovery actions.
- Break a required binding in one package and change an unrelated field
  in another. Check source attribution, rejection, explicit repair, stale
  callbacks and menu lock. An invalid pack cannot trigger a live episode.
  A valid definition with a missing required runtime provider cannot run
  a prefix. Check protected and authorized abandonment, trace redaction
  and restored recovery with overrides. Preserve restricted Luau and
  trusted GDScript boundaries.
- **Repair in-scope defects** and repeat affected checks. Report findings,
  fixes, evidence and limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
  only for exact task-owned inactive outputs. Preserve compact reports,
  reviewed captures and unique inputs. Leave historical roots, live mods,
  saves, global inventories and Git commits alone.
