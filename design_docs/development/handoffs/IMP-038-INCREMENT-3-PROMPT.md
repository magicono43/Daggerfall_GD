# IMP-038 Increment 3 · Recovery and UI

Implement **[IMP-038 Increment 3](../tasks/IMP-038.md#approved-owner-restore-increments)**
for M3 in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, localized UI, maintained focused checks,
contracts, evidence and a final mod support review with in-scope repairs.
Script paths below start at `main_project/scripts/`.

**Finish playable native quest saving and loading.** A player should be
able to accept a job, save, quit, load from the title screen, see the
right objective or unanswered choice, finish or recover the job, collect
only what is owed and save again. Load that second generation in another
process and verify the settled outcome and remaining obligations. Integrate
with ordinary New Game, the created character, real world, gameplay owners,
player controls and slot publication.

## Starting point and authority

On December 27 the user accepted [payloads through `326fe0e6`](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#user-acceptance)
and [references through `e24dcac2`](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#user-acceptance).
The listed [prerequisites and GAD-01/03/04/09](../tasks/IMP-038.md#prerequisites-and-proposed-integration)
apply. Read the [acceptance map and owner handoff](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#acceptance-map-and-next-owner-work)
and [native facts](../../../main_project/scripts/quest/EXECUTION.md#native-quest-facts).
Check current files, callers and changes before editing. Nonempty private
readers reached linked bodies at `reconstructed_gated` with play suspended.
That course retires its scope. Start a new request for playable entry.

Use [QUEST-022](../../design/systems/QUEST/QUEST-022.md) and
[D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-022-interview-decisions),
[SAVE-015](../../design/systems/SAVE/SAVE-015.md) and
[its decision](../../design/GAMEPLAY_DECISIONS.md#save-015-review-decision),
[CORE-013](../../design/systems/CORE/CORE-013.md) and the
[task criteria](../tasks/IMP-038.md#acceptance). This is the joint delivery
specified by the [temporary refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
Stage the change through the real owners. Replace the blanket restriction
with state-specific checks and prove each supported boundary through the
ordinary path without editor authority before shipping it. Fix gaps in scope.
Keep precise refusals for genuinely unsupported states and document each.
No new quest design, migrations, campaign opening or IMP-036 work.

## Admit one coherent save

1. Follow manual Save and quicksave through [slot policy](../SAVE_SLOT_WORKFLOW_CONTRACT.md#quicksave-and-session-policy),
   [SAVE-004](../../design/systems/SAVE/SAVE-004.md) and
   `save/capture_coordinator.gd::_begin_capture` on both sides of preparation.
   **Split state presence from eligibility.** `quest/runtime.gd::capture_blocked`
   also selects the empty branch of `quest/native.gd::save_capture`.
   Returning false globally could publish an empty quest. Audit FACT,
   ITEM, WORLD and presentation guards, the pause consumer and all peers.
   Include settled pending work, faulted and ended states through History.
2. Keep the [single generation and owner joins](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-038-native-quest-payload).
   Require format 2 `base/quest.json` even when empty. Accept legitimate
   format 1 absence only. Preserve the capture fence, exact TIME, content,
   revisions, numeric bounds, validators, durable commit, catalog and
   last good generation. A failed overwrite or quicksave must leave the
   prior target, designation and numbering usable.
3. Implement QUEST-022-D03 for an **already admitted** request when
   `quest/native.gd::collection_boundary` must briefly wait. Report
   deferral, retain only the outstanding intent and complete once at the
   next coherent boundary. Revalidate session, character, provider, content,
   storage, target generation, policy and current owner eligibility. Drop
   obsolete or cancelled work. Do not freeze the work needed to settle,
   spin, advance time, auto-answer, force settlement or redirect the save.
   Busy input, active transitions, unsafe unsupported activities and
   incompatible states still reject and need fresh input. No general queue.
   Distinguish waiting, refusal, failure and actual commit in feedback.

## Complete the replacement under cover

- Trace title, pause and quickload through [SAVE-005](../../design/systems/SAVE/SAVE-005.md),
  `save/restore_preflight.gd::_read_playable`, preparation and attestation,
  `session/native_local_provider.gd::_validate_local`,
  `save/reconstruction.gd` and `quest/native.gd::save_reconstruction_validate`.
  Replace review-only checks with explicit playable capabilities for the
  selected composition. Keep `phase-only-v1` isolated and unable to play.
  No flag, file, mod or selection can supply review or readiness authority.
- Validate [required participants](../SAVE_PREFLIGHT_CONTRACT.md#runtime-participant-declarations),
  commands, protected items, outstanding work and restorable UI before
  teardown wherever detectable. Preserve the outgoing session on refusal
  or cancellation. Honor disclosure and consent. Use the exact sealed
  bytes, lease and locked providers through [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md#phase-participant-interface)
  and [completion](../SAVE_COMPLETION_CONTRACT.md#admission-and-required-work).
  Retain existing placement, service and geometry checks.
- Follow `session/native_local_provider.gd::save_complete` through runtime,
  derived state, UI, input and presentation. Require the actual owners'
  attestations for the exact operation, scope, ticket, visit and step.
  Keep loading cover, input quarantine and simulation suspension until
  required work and fresh holds are installed. At
  `session/session_lifecycle.gd::complete_native_entry` expect one
  **Session Restored** and one success indication. Release only load-owned
  gates. Reject duplicate, reentrant, cancelled, stale and wrong-provider
  callbacks. No early tick, visible play frame or carried input.
- Exercise [late failure and recovery](../SAVE_COMPLETION_CONTRACT.md#failure-and-recovery).
  Preserve cause and source, retire the partial scope under cover and use
  the real Retry control for fresh validation of the same generation.
  Unsafe cleanup offers Retry Cleanup or Quit. No success on failure,
  partial continuation, default substitution or silent quest deletion.

## Resume only outstanding work

1. Consume the replacement built by `quest/native_restore.gd::apply`.
   Audit `session/session_lifecycle.gd::install_native_runtime` and
   `complete_readiness`. Hydration indexes saved clocks, then the normal
   service bind calls `quest/clock_book.gd::reset` and clears exact and
   recurring indexes. Preserve or reconstruct them once for this scope.
   Compare owner facts before and after binding. Activate the staged
   QUEST continuation from `rule/session_randomness.gd::stage_quest`
   without a draw. Keep other streams' approved policies.
2. Rebuild eligible wakeups, political and cast observers, resource
   interactions and recovery providers. Use `quest/reconstruction.gd::restore`
   as a behavioral reference only. Its same-session projection cannot
   serve as native input. Preserve pending order, shared start results,
   child dependencies, reverse links, reservations, elapsed fractions,
   due order, FACT claims, dialogue terms and one-time outcomes. At the
   first eligible `quest/runtime.gd::_tick` advance only runnable work.
   Waiting, deferred, faulted and claim-blocked work keeps its own rules.
   Attach unloaded targets on actual activation without reissuing a start.
3. Trace [rewards](../../../main_project/scripts/quest/EXECUTION.md#reward-settlement),
   [cross-owner actions](../../../main_project/scripts/quest/EXECUTION.md#cross-owner-actions)
   and [recovery](../../../main_project/scripts/quest/EXECUTION.md#recovery-controls-and-delivery).
   Match the saved operation, beneficiary, step and exact owner result
   before consuming it. For example, `world/arrival_crossing.gd::restore_quest_answers`
   preserves the answer without a usable travel ticket. Never repeat
   movement, casting, death, transfer, payment, standing, roll or reveal.
   Fulfil only the outstanding objective, acknowledgement, delivery or
   cleanup step. Keep ordinary blocked claims distinct from technical faults.
4. Follow [QUEST-011](../../design/systems/QUEST/QUEST-011.md) and
   [QUEST-023](../../design/systems/QUEST/QUEST-023.md). Suspended episodes
   survive load. Check queries the original uncertain operation. Missing
   or mismatched answers stay uncertain. Permit explicit Retry only when
   safe and eligible, including proof of noncommit before reissue.
   Keep expiry and abandonment safeguards. Renew controls for the current
   episode only. Show an outstanding notice once when the HUD can actually
   acknowledge it. Never replay an acknowledged notice. Apply
   [state lifetime](../STATE_LIFETIME_POLICY.md) to every hold, receipt,
   observer, pending result and staging record. Release on consumption,
   resolution, cancellation or retirement. Keep durable facts without a
   replay log.

## Restore what the player sees

- Use [QUEST-018](../../design/systems/QUEST/QUEST-018.md) and the
  [journal and presentation rules](../../../main_project/scripts/quest/EXECUTION.md#journal-and-resumable-presentation).
  Connect `messages.restored` to `quest/message_delivery.gd` and
  `session/session_shell.gd::prepare_native_ui`. Today's `stage` expects
  an existing settled window and `_open` checks a ready runtime. Provide
  a cold path scoped to completion without weakening ordinary guards.
  Install the unanswered front page and its own hold before reveal.
  Rebuild queue order, variant, substitutions, speaker, page, shown flags,
  choices and dismissal policy. Renew tokens and focus. No synthetic
  response, duplicate clue or frame of free movement. Keep deferred pages
  asleep until requested or expired. Revalidate access, deadline, actor,
  resources and choice on submission. Retire a failed staged window.
- K resumes the oldest deferred response first. Check K, J, sheet Log,
  Active, History, Actions, personal notes, search and map links through
  `quest/journal.gd`. Preserve J's Work meaning in Talk. Rebuild earned
  text, deadlines, status and eligible actions on demand. Do not reopen
  browsing, replay dialogue, renew expired grants or restore old approach
  authority. Require fresh contact where applicable.
- Replace obsolete blanket warnings at `quest/message_delivery.gd::_project`
  (`talk.work.save`), pause, `save/presentation.gd` and
  [save text](../../../main_project/content/text/save_slots.csv)
  (`save-slots/result.quest_state`). Check localized fallbacks, slot refresh,
  failure focus and `session/session_shell.gd::show_native_loaded`.
  A success cue cannot dismiss a prompt or consume its response.
- Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity) and
  [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
  before editing. In pinned DFU follow [SaveLoadManager](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Serialization/SaveLoadManager.cs)
  from `Load(int)` through `LoadGame`. Check [QuestMachine](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/QuestMachine.cs)
  for `RestoreSaveData`, `GetAllQuestLogMessages` and `CreateMessagePrompt`,
  then [Prompt](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/Prompt.cs),
  [DaggerfallMessageBox](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallMessageBox.cs)
  and [DaggerfallQuestJournalWindow.OnPush](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallQuestJournalWindow.cs).
  Check `gameSaved` and `gameLoaded`, black cover, fade, button click,
  journal sounds and dismissal. Keep our required-state failures and
  success only after readiness despite DFU's skipped quests and early cue.
  Preserve approved local journal extensions. Keep enhancements opt-in.

## Verify the shortest real routes

Use targeted DEV-014 checks. Start a created character already at the
Gothway Garden Mages Guild desk, just outside, at the Castle gate or near
the relevant cutoff. **Do not walk through Privateer's Hold.** Fixtures
can shorten setup and induce a lost reply or failure. They cannot supply
the result under test. Exercise Get Quest, the actual journal, travel,
inventory, SAVE and CORE. No debug menu or test-only completion.

Extend the [crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1)
and [cases](../../../main_project/tests/ph_crossing_cases.gd) with small
selectable ordinary writers and readers. Update obsolete refusal assertions
in [payload](../../../main_project/tests/quest_payload_cases.gd),
[reference](../../../main_project/tests/quest_reference_cases.gd),
[guild](../../../main_project/tests/guild_offer_cases.gd) and affected callers.
Keep meaningful unsafe-state and gated controls. Smoke-test setup and
focused owner, rejection and retry checks first. Batch fixes before
repeating only affected routes.

These are **existing baseline controls** in PowerShell 7 from the repo
root. Use absolute matching writer directories under
`main_project/tests/.checks/ph-crossing-headless-<id>`. See
[IDs, tags and regeneration commands](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#reproduction-and-source)
and [original writers](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#verification-ledger).
Set `$blue` to the Blue writer (`4492bd6ea7ba4d61ae4acb06f5416589`)
and `$charter` to the mixed writer (`59f0e6489f2a4dd385b4ff78fbf54ca0`).
Check availability, inputs, provider and ZIP identity before reuse.
Regenerate missing or invalidated inputs with the linked writer commands.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership rewards -ReadRun $blue -PreJobOnly
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer -PayloadRun $blue -GatedQuest -PayloadNegatives
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership guild-mod -PayloadRun $charter -GatedQuest
```

`-ReadRun` uses `crossing.json` and player `user/saves` in disposable
storage. Private `-QuestPayload`, `-PayloadRun` and `-GatedQuest` cannot
prove playable delivery. Record the new public commands. Use actual
manual and quick slot commits, independent fresh readers through title
Load Game, living-session replacement and quickload. Check after play
and another save/relaunch. Compare owners, visible results and scene
bindings independently of writer observations. Keep quest-free controls
for both supported formats.

| Focus | Decisive result in play |
| --- | --- |
| Blue Chalk | Save after the lost 12-gold reply. Check consumes its exact answer once. Standing +1 and six arrows stay paid. Save again with `placed-5` occupied and iron dagger `item:102` held. Make room, use K → Actions → Claim and verify that same unit, four earned lines, released giver and empty escrow. Old claim, notice and start callbacks stay inert after reload. |
| Charter and Copy | In **one** generation retain active Copy, real issuer, due clock, earned Burgley, completed one-time Charter, separate standing target, posted 19 gold and three silver `charter-arrow` units in `stack:60`. Claim from History while Copy continues. Cross a restored due instant once. Repeated acceptance cannot restart Charter. |
| [Sky Ledger](../tasks/IMP-038.md#action-fixtures-from-imp-031) | Restore the locked guide question, submit once, reject stale input. Check the committed guide answer independently. Take the ordinary travel branch to populated Burgley [111,159]. Compare 450 → 445 fare → 453 after report, exact TIME, weather, discovery, placement and deadline. Use short completed and interrupted Fast Travel cases before, at and after cutoff. Save settled results only. Check learned and item release watches, Guild Signal's shared `cast-1` and unmatched work without casting twice. |
| [Gate and Castle](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#unloaded-castle-and-inactive-discovery) | Resume queued starts 2 and 3 in order with the child result. Enter and leave in the same restored game. Verify the guide, sentinel replacing the bat, suppressed original, defender corpse, proof and cleanup. Check unloaded attachment, one physical binding and obsolete supply rejection. Keep unsupported detached custody refused. |
| Knowledge and interaction | Reopen an earned topic, notebook, journal and rebuilt map using saved knowledge only. Check deferred choice, expired access, inactive map disclosure, cancel, carry through re-save and compatible return with rights rechecked. An inactive label cannot satisfy a required quest link. |

Use narrow cases for hand-in after transfer, pending cleanup, recurrence,
both notice states, refused and successful Retry, deferred save completion and lost
scope, failed publication, duplicate UI/relink, missing provider and
incompatible semantics with valid integrity. Exercise a late UI failure
and the [obstructed MOVE recovery](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#rendered-and-human-check).
Use the MAGIC release callback as a deferral case. Prove that the accepted
request completes at the first safe boundary with no second input.
For a settled page or other state unreachable by a shortcut, drive the
real scoped save request at that boundary and identify the controlled
setup. Never bypass modal input policy.

Run a separate `-Mode rendered` check and a short human route. Inspect
settled stock frames at 1152 × 648 against pinned resources and the
[guide question](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#rendered-review)
and [journal comparison](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#dfu-comparison).
Check offer, save feedback, loading, restored page, claim and recovery.
Verify focus, held input, Escape, outside click, selection, clipping,
timing and cues separately. Fix discrepancies and identify differences
and unverified details.

## Measure the affected work

Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Before coding compare indexed wakeups and owner-driven delivery with
repeated scans. Use [prior measurements](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#cost-measurements)
within their limits. Gated timings omit playable completion. Take matched
[before and after controls](../TARGETED_VERIFICATION.md#compare-costs)
using the headless commands above one at a time with all current adapters,
DATA opening, 32 zero seed bytes, fresh disposable cache per run and
the launcher's default capture settings. Compare pre-job load and
the same hall work, separating capture, validation, reconstruction,
binding, first eligible tick, K open and cleanup. Record maximum frame
gap, memory, scans, results and release. Check idle and hidden UI work,
then vary active tasks, claims or history separately at realistic scale.
Investigate regressions and fix avoidable costs. If shipped DATA changes,
run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta against 75 domains, 97 resources and 41,141 records
and repeat after corrections.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Take [installed Charter](../evidence/IMP-038-2-REFERENCES-2026-12-27.md#mod-support)
through discovery, validation, atomic publication, locked owner queries,
ordinary save, live load, actual History claim and re-save. Verify Lantern
folder 15 → dependent Night ZIP 17 → loose winner 19. Check independent
reorder, Another Charter and South Archive, unchanged identity and correct
escrow. Exercise replaceable localized feedback through the same control,
including clipping and focus. Use `-PayloadRelabel` and `-PayloadAudit`
separately for existing controls.

Reject a different winning gameplay definition with the same title,
missing command or incompatible claim before replacement where detectable.
Trace `missing-arrow` to its original source despite a later unrelated patch.
Preserve prior publication and invalidate obsolete preparation. Restore
compatible content and retry the unchanged slot in a fresh process.
Check mod permissions, stable IDs and release. Never grant packages
validation, gameplay ownership or readiness authority. Fix in-scope
findings, add focused regressions and repeat affected consumer checks.
Update the [author guide](../../../main_project/scripts/mod/README.md#pay-a-guild-job).

Update IMP-038, QUEST execution, SAVE admission, owner, preflight,
reconstruction, completion, progress and navigation. Reconcile temporary
warnings and restrictions with verified coverage. Run
`& ./tools/validate_documentation_indexes.ps1` and check the diff.
Map task, QUEST-022 and SAVE-015 criteria to direct, controlled,
[reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10) and
open evidence. Group commands, roots, source, content and generation
identities, costs, failures, fixes, reuse limits and unverified gates.
Record a short player route and mod findings. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to known
inactive outputs of this task. Preserve prior writers and unique evidence.

Leave changes uncommitted for user review. Report playable boundaries,
remaining blockers and files changed. No automatic acceptance of Increment 3,
parent IMP-038 or M3. Keep [IMP-036](../tasks/IMP-036.md#prerequisites-and-proposed-integration)
open. PH-25, comprehensive qualification, broad regression, integration,
corpus, stress, performance and platform sweeps and Windows debug/release
export builds and qualification are **deferred, awaiting explicit user
instruction and authorization**.
