# IMP-038 Increment 1 · Native quest and world payloads

Implement **[IMP-038 Increment 1, payloads](../tasks/IMP-038.md#approved-owner-restore-increments)**
for M3 in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, maintained focused tests, the owner schema
and compatibility contract, evidence and a final mod support review with
in-scope repairs. Script paths below start at `main_project/scripts/`.

**Success means a fresh process can read one exact native generation and
account for the quest, the world and every outstanding obligation using
the saved bytes and matching content alone.** In particular, show which
rewards already reached the player, which exact item is still owed and
which quest and owner can settle it. Reading must have no gameplay effect.

## Scope and starting point

On December 27 the user [accepted IMP-031 through `d75cd726`](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#user-acceptance).
Its [coverage](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#acceptance-map)
completes the [prerequisites](../tasks/IMP-038.md#prerequisites-and-proposed-integration)
alongside [session restore](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md),
[exploration](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance),
[resources and death](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance),
[journal and presentation](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance)
and [membership](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance).
Recheck current callers and changes before editing.

Read [QUEST-022](../../design/systems/QUEST/QUEST-022.md),
[QUEST-022-D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-022-interview-decisions),
[SAVE-015](../../design/systems/SAVE/SAVE-015.md) and
[its decision](../../design/GAMEPLAY_DECISIONS.md#save-015-review-decision).
Apply GAD-01/03/04/09 linked by the task. The specs document DFU's
`QuestMachine.GetSaveData` and `SaveLoadManager.LoadGame` as background.
[GAD-04](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-04--native-save-publication-and-restore)
requires one versioned IMP-022 bundle. No separate sidecar files.

**Keep the [native quest refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).**
Manual and quick saves still return `unsettled` with `blocker=quest_state`
from the affected offer states through active work, claims and History,
even after final delivery. Preserve the pre-job warning `talk.work.save`,
picker and pause feedback `save-slots/result.quest_state`, the previous
generation, quick designation and numbering. Never publish an unusable
player save or omit quest facts to obtain success.

Increment 2 owns full compatibility and reference preflight, hydration,
registration and relinking. Increment 3 owns eligible resumption, recovery,
rebuilding journal and choices, and their holds. Keep the joint cold-load
gate open until those owners and [task criteria](../tasks/IMP-038.md#acceptance)
pass. No campaign startup, new quest mechanics, executable mod providers,
invented migrations or live UI redesign.

## Integrate with the real save path

1. Trace manual and quick requests through `save/capture_coordinator.gd::_begin_capture`
   and `_capture`, CORE's hold, `session/native_local_provider.gd::save_capture_profile`
   and `save_restore_profile`. Add the actual owner participant and versioned
   contract to ordinary capture and reading. Exercise the new path in a
   supported quest-free save and playable cold load. An explicit required
   empty QUEST section on new writes is a good default. Account for older
   supported generations, following the notebook precedent where applicable.
   Distinguish valid empty, documented source-format absence, a missing
   required section and an unreadable one. A stripped declaration must
   never silently clear required work.
2. For nonempty state expose the same production collection and validation
   under the real capture fence to a narrowly scoped DEV-014 test. Stage the
   actual generation privately in disposable storage outside player slot
   discovery. Use the real worker, ZIP, manifest and read path. Keep the
   test harness responsible only for setup, capture point, isolation and
   observations. No separate serializer, fabricated participants, cleared
   blockers, public bypass switch or debug menu. Prove ordinary load refuses
   an unsupported nonempty candidate before replacement, even if supplied
   directly. Preserve the outgoing game. Report this as a **payload round
   trip**. Only supported playable loads can reach Session Restored.
3. Follow [capture admission and format](../SAVE_CAPTURE_FORMAT_CONTRACT.md#production-composition-and-admission),
   [publication](../SAVE_PUBLICATION_RECOVERY_CONTRACT.md#isolation-and-lifetime)
   and [exact preflight](../SAVE_PREFLIGHT_CONTRACT.md#runtime-participant-declarations).
   Use owner `save_revision`, `save_capture`, `save_validate` and applicable
   `save_validate_links`. Fence the exact character, session, target,
   generation, storage lease, provider, TIME, content and all participating
   revisions through detachment. Validate original and normalized data.
   Recheck around callbacks and matching preview. Release only your hold.
   Pass detached values to `save/publication_job.gd`. Its byte comparison
   cannot replace semantic checks by the reader's owners.
4. In `save/generation_bundle.gd::decode` and `save/restore_preflight.gd::_prepare`
   preserve bounds, manifest requiredness, versions, byte integrity, exact
   identity and content compatibility. Require coherent local fields and
   checkable joins within the captured set now. Specify identities, required
   references and later geometry obligations for Increment 2. Don't claim
   [reconstruction phases](../SAVE_RECONSTRUCTION_CONTRACT.md#phase-participant-interface)
   with dummy acknowledgments. Use [exact numeric transport](../SAVE_NATIVE_OWNER_CONTRACT.md#exact-numeric-transport)
   for typed IDs, counters, timestamps and fractions. Give bounded failures
   naming the affected participant, quest or dependency and reason.

## What the generation must preserve

Document a field and dependency table with owner, schema/version, units,
identity, consumers, requiredness, recovery, safe capture boundary and
release condition. Extend current participants where facts are missing.
SAVE coordinates. It cannot collect private gameplay dictionaries itself.

- **QUEST and TIME.** Trace `quest/runtime.gd::capture_blocked`,
  [admission](../../../main_project/scripts/quest/EXECUTION.md#admission),
  [clocks and outcomes](../../../main_project/scripts/quest/EXECUTION.md#committed-time-and-outcomes)
  and [faults](../../../main_project/scripts/quest/EXECUTION.md#recovery-and-lifetime).
  Keep compatible definition, source and [command](../../../main_project/scripts/quest/COMMANDS.md)
  IDs, versions and fingerprints, character, instance, issuer, one-time
  acceptance, flags, ordered pending starts and dependencies, live tasks,
  run and command cursors, assigned branches, resolved draws, necessary
  sequence and RNG continuation, cadence, deadlines and expiry decisions
  against the same TIME. Keep meaningful outcomes, earned History and
  pending cleanup. Distinguish suspended, uncertain and known uncommitted
  work. Retain the outstanding decision, recovery notice status and
  [presentation context](../../../main_project/scripts/quest/EXECUTION.md#journal-and-resumable-presentation)
  including message variant, arguments and stable choice IDs where supported.
- **Bindings.** Follow [logical sites](../../../main_project/scripts/quest/EXECUTION.md#logical-sites-and-placement),
  [resource ownership](../../../main_project/scripts/quest/EXECUTION.md#resource-ownership-and-release)
  and [death](../../../main_project/scripts/quest/EXECUTION.md#death-and-ending).
  Keep assignments, selected marker and layout, visit, roles, actor and
  replacement, restrictions, reservations, foe, corpse, protected item,
  hand-in quantities, transfer result and remaining objective or release
  work with their respective owners. Distinguish valid unloaded identities
  from missing ones. Never resolve by display name, proximity or array order.
- **Money, items and standing.** Start with [reward settlement](../../../main_project/scripts/quest/EXECUTION.md#reward-settlement),
  `quest/rewards.gd::checkpoint`, `item/quest_custody.gd::compatible_quests`
  and `item/quest_rewards.gd::reserve`. A waiting unit in
  `items.quest.rewards.held` is outside ordinary possessions. ITEM must
  account for that exact unit once, including typed ID, profile, quantity,
  condition, custody and allocation counters. Link the QUEST entitlement
  by instance, task, run, ordinal, branch, entry, beneficiary, dependencies
  and assigned terms. Record independent terminal claims separately from
  required closing work. Keep ECON/ITEM tender, FACT consequences and
  remaining acknowledgments coherent with actual balances and revisions.
  Never infer settlement from current wealth, text or a new roll.
- **Actions.** For [cross-owner actions](../../../main_project/scripts/quest/EXECUTION.md#cross-owner-actions)
  preserve the watch condition or already matched cast identity, chosen
  target, transfer request and corresponding outstanding WORLD answer,
  earned weather and committed deadline result where applicable. Keep the
  distinction between issuer, actor, recipient and consequence target.
  Distinguish an already transferred item or paid fare from its pending
  QUEST update. Recreate no authority from a saved session or crossing ticket.
- **Existing owners.** Reuse [FACT membership and politics](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing),
  `econ/accounts.gd::save_capture`, `npc/placed_native.gd::save_capture`,
  [conversation and visits](../SAVE_NATIVE_OWNER_CONTRACT.md#social-work-visits),
  [notebook](../SAVE_NATIVE_OWNER_CONTRACT.md#personal-notebook),
  [WORLD and automap](../SAVE_NATIVE_OWNER_CONTRACT.md#world-continuation-imp-026-increment-4)
  and [settled travel](../SAVE_NATIVE_OWNER_CONTRACT.md#settled-fast-travel).
  Preserve dialogue consequences, discovery sources, deadlines, annotations,
  knowledge, world variant and placement dependencies. Retain eligible
  unavailable map-only facts with identity and provenance under their
  disclosure rules. An inactive label cannot grant discovery or satisfy
  a gameplay link. Keep each fact with one owner.

Audit the actual boundaries. `quest/reconstruction.gd::capture` excludes a
SAVE hold and `quest/reconstruction.gd::restore` checks live state.
`quest-execution-9` is a same-session control, unsuitable as a disk schema.
`item/persistence.gd::capture_native_checkpoint` currently emits equipment
references, `session/native_local_provider.gd::save_completion_validate`
guards unsupported item links, WORLD guards claims and variants, and
`fact/standing.gd::capture_blocked` includes unfinished recruitment.
Supply missing owner projections for the assigned payloads. Keep unsupported
gameplay and existing public gates explicit.

Classify each boundary as coherent, temporarily unsafe or unsupported.
Never sample through in-flight callbacks, crossings, flight delivery,
payment or owner mutation. For supported deferral report the reason and
revalidate the original scope and target at the next eligible boundary.
Retire obsolete requests. Unsupported states remain refused. No advancing
TIME, forcing a choice, settling debt or draining work to manufacture a save.

Apply [state lifetime](../STATE_LIFETIME_POLICY.md). Persist only current
facts and the minimum decisions and receipts needed by outstanding consumers.
Release acknowledged work and obsolete credentials. Exclude process-local
tickets, Objects, controls, callbacks, scene references, caches, derived
watch indexes, completed transaction trees and replay logs. Capture and
read must neither consume a result nor mint a new capability.

## Focused integration and testing

Follow [targeted verification](../TARGETED_VERIFICATION.md#start-small-2026-12-10).
Start directly in the occupied hall, on the street or at the relevant
owner boundary. **No complete PH walkthrough.** Use disposable DEV-014
storage, known seed, clock, content and input. Shortcuts may arrange
prior eligibility, capacity, a nearby destination or a fault. Drive the
behavior under test through real entry, quest, owner and SAVE calls.
Keep setup out of shipped menus.

**Before editing**, follow [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare projecting on demand with maintaining duplicate snapshots.
Protect idle frames, capture coherence and normal load time. Measure a
matched pre-job save and cold read before and after with all current
adapters. Use the same headless hall, DATA opening, 32 zero seed bytes,
cache state and normal capture settings. Record main-thread hold, bytes,
encode and read time, peak frame gap and copies or memory. Separately
compare empty, mixed and larger realistic owner sets, varying live tasks,
retained History and unfinished claims. Check post-release cost. Avoid
per-frame serialization, catalog scans and repeated full graph copies.
Use [prior costs](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#costs-and-inventory)
only for matching observations. If shipped DATA changes, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile every delta from 75 domains, 97 resources and 41,141 records.
Check against source and repeat after corrections.

### Shortest useful cases

1. Smoke-test setup and the intended state first. Add selectable owner
   and writer/reader checks. Cover canonical conversion, large typed IDs,
   ordering, detachment and repeated reads. Change a revision during
   collection. Refuse stale scope, conflicting target, incompatible schema,
   missing required record, duplicate unit, broken obligation, malformed
   bounds and wrong clock or generation. Re-encode semantic negatives
   with valid integrity metadata. Separately damage bytes. Verify no
   partial application or catalog change. Repair the input and retry.
2. **One combined generation.** Use the [hall reward cases](../../../main_project/tests/guild_offer_cases.gd).
   A short option is to capture The Sealed Charter after its one-time
   success and payment, while the exact three silver arrows remain owed
   and the next job, `packs/lantern.pack#copy`, is active. Capture before
   exiting the hall. Copy inherits the giver and hall bindings from
   [A Cold Draft](../../../main_project/content/faction_quest/ColdDraft.txt).
   It has no timer. In the disposable pack add a running site clock and
   an actual new discovery using [The Sky Ledger's site and reveal](../../../main_project/content/faction_quest/SkyLedger.txt)
   or arrange equivalent state through real owners. Verify all four
   facts in the same generation against independent live observations.
   Several unrelated round trips cannot establish the combined fixture.
3. **Stock check and human route.** Save at the downstairs Gothway Garden
   Mages Guild representative before work. Enable Guild quest player
   selection. Accept Blue Chalk and exit with room for payment and arrows
   but insufficient capacity for the dagger. Check 12 gold, +1 issuer
   standing subject to clamping, six arrows, occupied giver and the exact
   protected blade in the private bundle. In live play free capacity and
   claim once from K → Actions. Compare a second capture after release.
   Verify refusal of both manual overwrite and quicksave. Compare the
   committed catalog and generation before and after. Quit and load
   the original pre-job slot in a new process. Verify playable control
   and unchanged pre-job balances, facts and inventory.
4. Use [The Sky Ledger](../../../main_project/tests/quest_action_cases.gd)
   for a timed job and actual populated arrival. Take one focused ordinary
   Fast Travel case to Burgley. Compare saved time, deadline result, fare,
   location, discovery, weather and outcome. Use small owner cases for
   a matched release, a retained WORLD answer, a suspended operation and
   a committed owner result awaiting consumption. Check refusal at an
   unsafe instant, then the first coherent payload. Preserve the wider
   [travel and reward cases](../tasks/IMP-038.md#action-fixtures-from-imp-031)
   for the applicable joint restore increments.

For each distinct payload boundary under test, compare the exact staged
bytes in an independent reader process without live writer objects or
fixture state supplying missing records. Check that repeated reads,
failed reads and stale callbacks grant nothing. Keep genuine cold loads
of supported saves separate from private decoding.

### Existing entry points

From the repository root in PowerShell 7, select affected checks only.
These commands provide setup and existing assertions. Add and document
the new selectors. Set `$writer` to the absolute matching writer output
under `main_project/tests/.checks/ph-crossing-<mode>-<id>`. Check for
`crossing.json` and `user/saves` first. The existing reader copies saves
only for this path. Supply the private candidate to its dedicated reader
separately and reopen the same installed content in the fresh process.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-rewards
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership rewards -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership guild-mod
```

For Sky Ledger pair `applicant` with `sky-road` instead. Smoke-test and
batch fixes before repeating the affected course. Run a separate
`-Mode rendered` check of the stock warning, refusal, preserved slot and
return to play. Inspect settled frames, focus, input, timing and cues.
Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity) and
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
before any presentation change. Keep the intentional local restriction
and localized copy. Reuse the [stock comparison](../evidence/IMP-031-2-REWARDS-2026-12-27.md#dfu-comparison)
only for unchanged states.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Use [The Sealed Charter](../../../main_project/scripts/mod/README.md#pay-a-guild-job)
to trace the actual folder, dependent ZIP and loose winner from DATA
publication and content lock through the guild, QUEST, FACT, ECON, ITEM,
bundle and separate reader. Distinguish the 15, 17 and 19 gold versions,
the silver profile and the outstanding quantity. Check stable IDs under
reordering or relabeling. Distinguish display-only edits from changed
gameplay definitions according to the real compatibility policy.

Try an invalid override and a changed or missing required provider,
command version or item profile with the same visible name. Require the
appropriate publication or read failure, original attribution, intact prior
state and successful Retry with compatible inputs. No silent stock fallback,
stale prepared data, executable type loading or package authority over
capture, validation, settlement or refusal. Document supported customization
and limits. Fix in-scope findings, add focused regressions and repeat
affected checks.

Update IMP-038, SAVE and QUEST contracts, author guidance, navigation
and the progress ledger. Run `& ./tools/validate_documentation_indexes.ps1`.
Map task, QUEST-022 and SAVE-015 criteria to direct, controlled, reused
and open evidence. Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
with [actions](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#verification-ledger),
[rewards](../evidence/IMP-031-2-REWARDS-2026-12-27.md#verification-ledger)
and [world persistence](../evidence/IMP-026-4-WORLD-2026-12-24.md#exact-runs).
Record grouped expectations and outcomes, build and content identities,
commands, roots, costs, failures, repairs, reuse limits and remaining
obligations. Limit [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to this assignment's understood inactive outputs. Report changed files,
a short human route, final mod findings and the handoff to Increment 2.

Leave changes uncommitted for user review. No automatic acceptance of the
increment, IMP-038 or M3. [IMP-036](../tasks/IMP-036.md#prerequisites-and-proposed-integration)
still depends on joint restoration. PH-25, comprehensive qualification,
broad regression, integration, corpus, stress, performance and platform
sweeps and Windows debug/release export builds and qualification are
**deferred, awaiting explicit user instruction and authorization**.
