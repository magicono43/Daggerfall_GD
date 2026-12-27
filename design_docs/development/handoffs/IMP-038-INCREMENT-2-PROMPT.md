# IMP-038 Increment 2 · Quest and world references

Implement **[IMP-038 Increment 2, references](../tasks/IMP-038.md#approved-owner-restore-increments)**
for M3 in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, maintained focused tests, owner contracts,
evidence and a final mod support review with in-scope repairs. Script
paths below start at `main_project/scripts/`.

**A fresh process must rebuild the saved quest in the actual replacement
world.** Starting from one exact generation, resolve the issuer to the
right person in the occupied hall, the owed reward to the exact protected
unit and the objective to its saved site and deadline. Demonstrate physical
bindings in a real dungeon too. A missing required reference must stop the
load at the earliest point its owner can detect it.

## Start from the accepted payloads

The user [accepted Increment 1 through `326fe0e6`](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#user-acceptance)
on December 27. Read the [delivery and limits](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#acceptance-map),
[native QUEST schema](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-038-native-quest-payload)
and [execution notes](../../../main_project/scripts/quest/EXECUTION.md#native-quest-facts).
Review the current tree and callers first. Existing nonempty tests decode
and validate bytes in another process. Only quest-free slots reached play.

Use [QUEST-022](../../design/systems/QUEST/QUEST-022.md) and
[D01–D03](../../design/GAMEPLAY_DECISIONS.md#quest-022-interview-decisions),
[SAVE-015](../../design/systems/SAVE/SAVE-015.md) and
[its decision](../../design/GAMEPLAY_DECISIONS.md#save-015-review-decision).
Follow the [task's approved GAD-01/03/04/09](../tasks/IMP-038.md#prerequisites-and-proposed-integration),
[CORE-013](../../design/systems/CORE/CORE-013.md),
[SAVE-008 identity](../../design/systems/SAVE/SAVE-008.md),
[SAVE-011 early context](../../design/systems/SAVE/SAVE-011.md),
[SAVE-012 reconstruction](../../design/systems/SAVE/SAVE-012.md)
and [LOC-020](../../design/systems/LOC/LOC-020.md). DFU's
`QuestMachine.GetSaveData`, `Quest.RestoreSaveData` and
`SaveLoadManager.LoadGame` are background in those specs. Use the native
Godot format and approved failure rules.

### Where to stop

- For supported nonempty input reach the existing trusted
  [phase-only course](../SAVE_RECONSTRUCTION_CONTRACT.md#exact-retained-input-and-scope-transfer)
  with live, linked owners, confirmed placement, `reconstructed_gated`
  and `entry_ready: false`. Retain loading cover, input and simulation
  suspension. No Session Restored, successful-load cue or playable frame.
  End review through `session/session_lifecycle.gd::end_reconstruction_review`.
- Keep the [public refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
  Manual and quick saves still refuse quest state through History with
  `unsettled` and `blocker=quest_state`. Keep `talk.work.save` and
  `save-slots/result.quest_state`. Ordinary loads of otherwise valid
  nonempty candidates still reject before replacement with
  `unsupported_reconstruction`. Keep ordinary supported quest-free
  saves playable through [completion](../SAVE_COMPLETION_CONTRACT.md#admission-and-required-work).
- Increment 3 owns resuming eligible work, claims, recovery actions and
  notices, restoring journal and choice controls, renewed holds and the
  joint playable gate. Provide the actual linked state it will consume.
  No new gameplay, campaign opening, migrations, executable package providers
  or change to unsupported save boundaries.

## Preflight the exact generation

1. Trace CORE's normal request through `save/capture_coordinator.gd::validate_load`,
   `save/restore_preflight.gd::_prepare` and `session/native_local_provider.gd::save_restore_profile`.
   Today `_read_playable` stops before `_dependencies`. Share decoding,
   provider checks, dependency preparation and the real replacement path.
   Only the isolated trusted course may cross the nonempty gate. Keep
   normal title, pause and quickload selection, authority and consent
   intact. A saved field, mod, caller flag alone or loose path cannot
   authorize a review or make its candidate playable.
2. Preserve [exact bytes and immutable preparation](../SAVE_PREFLIGHT_CONTRACT.md#exact-bytes-and-immutable-preparation).
   Format 2 requires `base/quest` / `quest-native-v1`, even when empty.
   Format 1 forbids the section and permits no orphaned peer work.
   Retain empty-state fast paths, manifest checks, exact numeric transport
   and canonical typed IDs. Reuse `quest/native_checks.gd`,
   `quest/native_rewards.gd`, `quest/native_links.gd` and
   `save/generation_bundle.gd::link_input`. Check the winning DATA source,
   compatible definitions, command versions, required providers and actual
   owner capabilities, character, TIME, layouts and checkable links in both
   directions. Reject unsupported work, collisions and orphan references
   with bounded, actionable participant, quest, target and reason.
3. Replace the partial declarations in `quest/native.gd::save_restore_dependencies`.
   It currently emits instance IDs, giver references and one free-form
   `later` string. `save/reconstruction.gd::_prepare` rejects such strings.
   Define the scoped identities, edges, phases, required consumers and
   release conditions for supported work. Leave unknown obligations
   blocking. For each geometry-dependent check name the responsible owner
   and explicit completion or failure result. Keep the existing aggregate
   bounds and distinguish historical IDs from live dependencies.
4. Respect [inactive map disclosure](../SAVE_PREFLIGHT_CONTRACT.md#imp-026-increment-4)
   and [FACT-018](../../design/systems/FACT/FACT-018.md). Only eligible
   optional facts may remain inactive under their stated policies, with
   original identity, provenance and disclosure. An unavailable map mark
   cannot resolve a quest site. A required claim cannot lose its provider.
   Recheck request, content, lease, selection and provider through consent.
   Seal and transfer the same prepared bytes and ITEM candidate once into
   the clean replacement scope. No reread, re-selection or outgoing facts
   used to fill gaps.

## Restore through the real owners

Follow [the participant interface](../SAVE_RECONSTRUCTION_CONTRACT.md#phase-participant-interface).
Trace `save/reconstruction.gd::_phases`, `_advance`, `complete`,
`_publish_item` and CORE's early baseline, completion and retirement.
Make dependency order explicit. Sorting participant names cannot establish
readiness. Document the phase changes and why each is needed.

1. **Early context and claims.** After TIME initialization, make the
   saved variant, origin, visit, layout, weather, discovery, access,
   applicable FACT context, quest identity, outcomes, restrictions,
   reservations and replacements available before dependent builders
   or competing population. Respect supported world variants only.
   `npc/placed_native.gd::save_reconstruct` already installs early people
   and reservations. Check when FACT, WORLD and the quest-specific
   assignments become available. No transient duplicate residents.
2. **Hydration.** Add actual QUEST reconstruction participants. Restore
   compiled instances, flags, one-time facts, task cursors, pending and
   child starts, cleanup, History, choices, recovery state, assigned rolls,
   clocks and cadence against saved TIME. Restore allocator high-water
   marks and exact queue order. Stage the saved QUEST stream through
   `rule/session_randomness.gd` without drawing or activating it. Keep
   other stream policies intact. `quest/runtime.gd::_bind` and
   `quest/site_bindings.gd::bind_placement` assume a ready game. Provide a
   scoped reconstruction path without relaxing live guards. The controlled
   `quest-execution-9` restore depends on existing live state.
3. **Registration.** Match the frozen participant/scope/kind/ID set
   exactly once against what owners actually installed. Include
   character-scoped quest instances, distinct placed and generated people,
   foes, corpses, items and relevant visit and site identities. Reject
   missing, extra, duplicate, wrong-kind or foreign registrations.
   ITEM and TIME sit outside the ordinary profile loop. Integrate typed
   ITEM identities with its prepared candidate and actual publication
   after hydration. Use `item/persistence.gd::validate_quest_work`,
   `native_restore_links` and `publish`. Preserve service, equipment,
   capacity and custody checks. An echoed declaration cannot prove a link.
4. **Relinking.** Resolve both ends through the real owners. Rebind
   protected books and transfers, proof, hand-ins, closing and independent
   post claims, ITEM escrow outside possessions, outstanding answers,
   ECON sequence, FACT standing and recruitment, dialogue and notebook.
   Link spell predicates or matched casts and WORLD transfer answers to
   the exact issuing operation. Respect `quest/native.gd::_disarm`.
   Recreate only necessary replacement-scope bindings. Never revive old
   session, ticket, click, raycast or callback authority. Preserve known
   noncommit versus uncertain delivery and the original consumer.
5. **Scene verification.** Check source and destination, room, slot,
   unique marker, layout and context versions, original visit, saved
   origin, collision and placement against actual LOC/WORLD/MOVE results.
   The current order is early → geometry → hydrate → link → placement.
   `move/native_persistence.gd::_place` commits bodies after logical
   linking. Verify the final actor, corpse and support bindings before
   reporting gated success. Discovery and spatial runtime binding currently
   occur in `session/native_local_provider.gd::save_complete`. Occupied
   people are matched in `session/session_shell.gd::prepare_native_presentation`
   via `npc/placed_people.gd::arrive`. Factor the necessary owner work
   into reconstruction so the phase course can verify real bindings.
   Avoid double installation or consuming the room match twice on normal
   loads. Leave presentation and readiness with their existing owners.

Two cases need special attention.

- **Unloaded targets.** A valid unloaded target keeps its logical
  assignment and reservation without spawning a body, loading a remote
  area or granting access. Prove attachment against the intended
  compatible activation, and stale attachment rejection after unload
  or retirement. Use `quest/site_bindings.gd` and `loc/quest_members.gd`.
  Guard the deferred supply in `register`. Missing required owners or
  altered markers cannot be reclassified as unloaded.
- **Displaced residents.** Apply [dungeon custody](../SAVE_NATIVE_OWNER_CONTRACT.md#dungeon-members-and-custody).
  `npc/native_persistence.gd::save_capture` expects QUEST ownership for
  `quest-member`. Its reconstruction currently assigns ambient or entry
  ownership. Restore the right owner, member and suppression maps in
  `npc/quest_foes.gd`, matching `world/dungeon_population.gd::validate_links`.
  Retain the displaced original's visit, CHAR and inventory custody
  without an active NPC registration or MOVE body. Preserve its exact
  `quest-replacement` source. Do not replay creation, displacement, death
  or loot. Parked physical actors and remains, unfinished construction
  and unqualified claims stay unsupported.

Preserve [state lifetime](../STATE_LIFETIME_POLICY.md). Keep current
facts and minimal unfinished work. Release temporary indexes, candidate
copies, callbacks and scope-owned bindings at their actual boundaries.
No action histories, permanent dedup sets or replay. No task dispatch,
clock catch-up, watch activation, payment, item delivery, reputation change,
new discovery, entry event, grant or reset during reconstruction.

## Failure and cleanup

Fail detectable incompatibility before teardown. Preserve the outgoing
session, current generation, catalog, quick designation, independent holds
and original inputs. Cancel and retry with fresh validation. On required
failure after replacement use [CORE's covered cleanup](../SAVE_RECONSTRUCTION_CONTRACT.md#gated-result-and-failure).
Keep the original cause and retiring provider. Unsafe cleanup keeps entry
blocked with Retry Cleanup and Quit. A new load requires fresh preflight.
Reject stale, reentrant, duplicate and wrong-provider completions without
advancing another phase. Never reveal a partial world or silently move
to another site.

## Focused verification

Use [targeted verification](../TARGETED_VERIFICATION.md#start-small-2026-12-10)
with disposable DEV-014 profiles. **No complete PH walkthrough.** Start
in the hall, outside at the needed destination, or at the Castle gate.
Arrange only prerequisites and fault injection. Exercise real owners,
locked content, selection, phase dispatch, scene construction and cleanup.

**Before editing**, follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
and [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs).
Compare indexed scoped resolution with repeated scans. Measure matched
headless pre-job load and private validation before and after, isolated
with all current adapters, the same DATA opening, 32 zero seed bytes,
cache and capture settings. Separate decode, declaration, hydration,
geometry, linking, placement and cleanup. Report maximum frame gap,
lookups or copies, memory and results. Compare representative growth in
tasks, actors and claims separately. Check release and zero idle polling.
[Previous timings](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#costs-and-inventory)
include long synchronous gaps. Private read timings exclude reconstruction.
If shipped DATA changes, run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile changes against the reviewed 75 domains, 97 resources and
41,141 records, then repeat after fixes.

### Reuse the short routes

Extend the [crossing harness](../../../main_project/tests/ph_crossing_cases.gd)
where it routes the private ZIPs to [the passive reader](../../../main_project/tests/quest_payload_cases.gd).
Add a selectable **gated reconstruction** course and retain the passive
reader's assertions. Use the [real-room phase example](../../../main_project/tests/native_room_cases.gd)
for `core.request` and `reconstruction_course = "phase-only-v1"`.
Keep private generations out of player catalogs. For example, prepare a
matching committed reference for the exact copied ZIP inside an isolated
test-only storage root using real catalog checks. Never relax
`validate_load`, forge a prepared token or use writer observations to
fill missing data. Use an unrelated outgoing session. Inspect replacement
owner queries and actual scene bindings independently of the decoded input.

The following PowerShell 7 commands run the **existing controls** from
the repository root. They stop short of nonempty reconstruction. Add the
new commands to the launcher and ledger. Use only affected selectors.
See the [writer and reader commands](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#verification-ledger)
and [exact outputs](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#exact-outputs-and-diagnostic-history).
Set variables to absolute writer directories under
`main_project/tests/.checks/ph-crossing-headless-<id>`.
Validate the matching fixture, DATA and ZIP identity, length and digest
before reuse. Regenerate missing or invalidated inputs with `-QuestPayload`.
`-PayloadRun` copies private ZIPs. `-ReadRun` requires `crossing.json` and
`user/saves` for the ordinary slot.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership guild-mod -PayloadRun $charter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-gate -QuestDeaths clean -PayloadRun $castle
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer -PayloadRun $blue -PayloadNegatives
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership rewards -ReadRun $blue -PreJobOnly
```

| Prior writer ID and tag | What to prove in the replacement scope |
| --- | --- |
| `$charter` · `59f0e6489f2a4dd385b4ff78fbf54ca0` · mixed | In one occupied hall generation, resolve Copy to the actual giver and hall, the running site clock and earned Burgley discovery. Verify the one-time Charter outcome, separate neighbor standing, 19 gold already posted and the independent claim for three silver `charter-arrow` units in ITEM escrow. |
| `$castle` · `94b99eb67dad4693acf7124d56260523` · tower | Check the relocated guide, sentinel replacing the bat at `placement-00003/record-00003`, original suppression, dead defender, matching corpse and attribution, parcel and protected proof in correct custody. Check real bodies and unique occupants. |
| `$blue` · `4492bd6ea7ba4d61ae4acb06f5416589` · committed, blue, released | Distinguish 12 gold posted before acknowledgement, a blocked closing with issuer occupied, standing and six arrows delivered, then the same iron dagger in inventory with no remaining escrow. No second payment, claim or repeated start. |
| `7c9b5fe552e84d9498ba8c4f333f5979` · road | Check actual populated Burgley, pixel [111,159], fare, TIME, weather, deadline, discovery, earned eight gold and final balance 453. No new arrival event. |

Smoke-test selection, the smallest owner joins and [semantic negatives](../../../main_project/tests/quest_payload_negatives.gd)
first. Preserve valid integrity metadata for logical failures. Include a
wrong owner, missing required provider, conflicting marker, orphan claim,
stale ticket, cancelled preparation, duplicate registration and genuine
late geometry failure. Correct the source and retry. Prove one gated
outcome, no stale mutation and complete cleanup. Batch compatible repairs
before repeating affected real courses.

Use focused cases for pending starts, child links, hand-in after transfer,
unloaded attachment, cleanup and inactive disclosure. For prompt, MAGIC
match and unconsumed WORLD answer use the existing `prompt`, `signal` and
`answer` inputs. Check retained choices, cast ID and suspended cursor
without executing them. Leave full [action](../tasks/IMP-038.md#action-fixtures-from-imp-031)
and [claim resumption](../tasks/IMP-038.md#reward-fixtures-from-imp-031)
checks for joint delivery.

Keep an ordinary playable pre-job control for both supported formats.
Run an independent `-Mode rendered` check of loading cover, failure and
retry, focus, input and the [short player route](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#human-route).
Check preserved slots and public refusals. Inspect frames and timing.
If changing feedback, apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
before editing. Preserve localized, replaceable copy and the intentional
quest restriction.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Extend [the installed Charter case](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md#mod-support)
through **actual reconstruction**. Trace the folder (15), dependent ZIP
(17) and loose winner (19) from discovery, validation, precedence and
content lock to the linked guild, quest, standing and exact silver claim.
Use `-PayloadRelabel` and `-PayloadAudit` separately with the Charter
reader. Compatible text-catalog edits and independent reorder preserve
bindings. A different winning gameplay source with the same title,
missing command provider, changed item profile or incompatible marker
must fail at the responsible boundary. Include a compatible replacement
or layout edit and check the live resolved actor or target.

Preserve original attribution and prior valid publication on invalid
input. Restore matching content in a fresh process and retry the unchanged
generation. Reject obsolete preparation, saved executable types and mod
authority over validation, ownership or readiness. Document the supported
editing boundaries in the [author guide](../../../main_project/scripts/mod/README.md#pay-a-guild-job).
Fix in-scope findings with focused regressions and repeat affected checks.

Update IMP-038, SAVE preflight, reconstruction and owner contracts, QUEST
execution guidance, navigation and progress. Reconcile old restrictions
with the exact phase-only scope. Run `& ./tools/validate_documentation_indexes.ps1`.
Map the task, QUEST-022 and SAVE-015 criteria to direct, controlled, reused
and still-open evidence. Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
Record grouped outcomes, source, content and generation identities,
commands, roots, costs, failures, repairs and limits. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to understood
inactive outputs of this task. Preserve prior writers and unique evidence.

Report changed files, a short human check, remaining mod gaps and the
precise owner state and obligations ready for Increment 3. Leave changes
uncommitted for user review. No automatic acceptance. Parent IMP-038,
[IMP-036](../tasks/IMP-036.md#prerequisites-and-proposed-integration)
and M3 remain open. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release export builds and qualification are **deferred, awaiting
explicit user instruction and authorization**.
