# IMP-036 Increment 2 · Opening quests and presentation

Implement [IMP-036 Increment 2](../tasks/IMP-036.md#delivery-sequence) for M3
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript and replaceable content, maintained targeted
checks, owner contracts, evidence and a closing mod support review with
repairs. Script paths below start at `main_project/scripts/`.

**Start a real campaign through Continue → New Game → Overview → OK.**
After any enabled introductions, both the default deep cave and the
saved outside start must reach this [approved sequence](../STARTUP_CONTENT_REVIEW.md#opening-trace)
before the player can move or use gameplay actions.

| Tutorial outcome | What the player sees, one window at a time |
| --- | --- |
| Yes | Tutorial offer 1010 → Lady Brisienna's story opening 1025 → tutorial Page 1 (1012) → play |
| No | Tutorial offer 1010 → story opening 1025 → play |
| Tutorial cannot initialize | One actionable warning, no tutorial → required story opening → play |
| Required initialization fails | Safe entry recovery with no playable partial session |

The story starts independently of participation. Key each message by
definition and message ID. Brisienna's 1010 is a journal entry and the
tutorial also has a later 1025. A player's answer is distinct from a
content failure.

## Baseline and authority

The user [accepted both starts through `c9161ecf`](../evidence/IMP-036-1-STARTS-2026-12-27.md#user-acceptance)
on December 27. Replace the interim permission to release before opening
quests on **both** fresh routes. Preserve the creator, captured
`creation/start_in_dungeon`, biography, grants, account/property baseline,
standing, regional weather, placement, presentation and the outside
character's unvisited dungeon. No test menu, automatic save or new origin.

Read [CORE-011](../../design/systems/CORE/CORE-011.md),
[CORE-012](../../design/systems/CORE/CORE-012.md) and
[D01–09](../../design/GAMEPLAY_DECISIONS.md#core-012-interview-decisions),
[QUEST-004](../../design/systems/QUEST/QUEST-004.md) and
[D01–03](../../design/GAMEPLAY_DECISIONS.md#quest-004-interview-decisions),
[CORE-007](../../design/systems/CORE/CORE-007.md) and
[the approved plan, prerequisites and GAD-02/03/07/09/11](../tasks/IMP-036.md#prerequisites-and-proposed-integration).
Use the [startup review](../STARTUP_CONTENT_REVIEW.md#opening-trace)
for the resolved order and exterior wording policy. Recheck current
callers and winners before editing.

Build on [created entry](../../../main_project/scripts/session/M2_ENTRY.md#covered-ordering-and-retirement),
IMP-028 execution, IMP-029 sites and resources, IMP-030 text and journal,
IMP-031 owner actions and [accepted IMP-038 restoration](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance).
Trace relevant [QUEST contracts](../../indexes/QUEST.md) to the real
owners. Preserve the [remaining provider limits](../evidence/IMP-036-1-STARTS-2026-12-27.md#criteria-and-reuse)
for IMP-033/035/058. Identify any unavailable required provider precisely,
keep the affected path closed and continue independent work.

## Make the definitions executable

1. The [shipped inventory](../../../main_project/content/faction_quest/profile.json)
   maps [`_TUTOR__`](../../../main_project/content/faction_quest/Quests/_TUTOR__.txt)
   to `packs/dfu#quest-022` and [`_BRISIEN`](../../../main_project/content/faction_quest/Quests/_BRISIEN.txt)
   to `packs/dfu#quest-021`. Their bytes match the pin at this revision.
   [Static admission](../../../main_project/scripts/quest/DEFINITIONS.md#admission)
   documents only `quest-001` as validated pinned stock. Demonstrate
   actual inspection, definition and [runtime capability](../../../main_project/scripts/quest/EXECUTION.md#admission)
   results. `quest/runtime.gd::_resolve` checks the reachable child chain,
   events, handlers and resources. A raw source, executable prefix or
   popup with no quest behind it cannot satisfy this assignment.
2. Publish validated, versioned opening definitions through normal DATA
   resolution. Map QRC text and QBN behavior to supported owners. Extend
   [commands](../../../main_project/scripts/quest/COMMANDS.md), authoring
   and validation where necessary. Preserve stable IDs, source spans,
   licensing, provenance, replacement precedence and compatible saves.
   Gate stock adaptations on matching input. Never overwrite an edited
   winner, parse scripts in UI, unlock unrelated stock or weaken checks
   for ordinary authored quests.
3. Build a data-only startup plan from the final ticket. Validate stable
   registration and definition IDs, duplicates of either, references,
   conflicting one-time policy, missing dependencies and cycles before
   use. Respect dependencies first, then resolved content order and stable
   registration ID. Preserve optional tutorial and required story. Extra
   registrations default to optional and may explicitly require success.
   A failed prerequisite blocks dependents under each dependent's own
   policy. Name the cause and affected registration. Separate malformed
   DATA rejection from a valid plan's optional runtime failure. Exclude
   arbitrary LaunchQuest overrides and executable registration hooks.

## Run the opening under CORE suspension

1. Trace `session/m2_entry_provider.gd::_prepare_created` through
   `_resume_created`, `_initialize_m2` and
   `session/session_lifecycle.gd::complete_readiness`. Preflight checkable
   requirements before destructive replacement. Seal the plan to this
   operation, draft, character, route, registry and ticket across video
   callbacks. Invoke it once after the native branch has returned and
   fresh placement, view, accounts, service and regional checks pass.
   Recheck before the single final ready result. Do not rebind services,
   replay grants or trigger on general session readiness.
2. Close the dependency loop explicitly. `quest/runtime.gd::_bind`,
   `current`, `_eligible` and `rule/session_randomness.gd::_check` normally
   require readiness. Trace `save/capture_coordinator.gd::current_character`,
   site generation, clocks, message callbacks and UI stack checks too.
   Give only the pending creation operation the scoped authority needed
   to prepare and advance immediate QUEST work. Reuse validated start,
   `_submit`, `_activate`, owner bindings and deterministic draws.
   [Ordinary execution](../../../main_project/scripts/quest/EXECUTION.md#execution-and-interaction)
   gets no physics intervals during startup. An immediate start commits
   before its first task runs. Drive bounded opening work explicitly,
   including continuations after a message break. Leave the ordinary
   100 ms cadence and carry untouched. Never pulse ready, relax ordinary
   checks, impersonate native restore or run a general simulation tick.
3. Reuse one committed start and notification per successful request.
   Preserve `policy.once` and history by character and stable definition
   across automatic, social, guild and scripted starts. Showing an offer,
   declining, closing or failing activation consumes no one-time offer.
   Commit acceptance with activation and history. Later failure, completion
   or abandonment preserves consumption. Respect NPC opportunity lifetime,
   legitimate repeatable starts and independent characters. Revalidate
   competing offers. Duplicate deliveries reuse the assigned result only
   while needed. Stale tokens cannot answer another prompt.
4. Integrate `quest/message_delivery.gd::enqueue`, `_open`, responses and
   `session/session_shell.gd::show_prompt` with the loading cover, creator,
   modal stack and focus. Reveal the settled world for the prompts.
   Allow one active dialog. Account for every immediate producer,
   answer continuation and acknowledgment, including extra registrations.
   Finish only when the batch is closed, all required results are known
   and the last window is settled. An empty frame proves nothing.
   Future clocks and location conditions return to normal QUEST execution.
   No arbitrary timeout, automatic answer or delay to simulate ordering.
5. Hold gameplay input, movement, falling, AI, TIME, effects, save
   capture and ordinary interactions throughout. No catch-up or input
   leaking to the next page or play. Release only entry-owned holds.
   Optional initialization failure warns once and leaves no orphan
   instance, history, NPC, letter or timer. Required failure preserves
   the safe source where possible or cleans up under cover. Preserve
   Retry Begin Game, cleanup recovery and quit. Retire pending work,
   references, decisions and callbacks when consumed or invalidated.
   Retry with revalidation and one clean replacement.

## Follow the authored triggers into play

Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity) and
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
before editing. Trace [StartNewCharacter](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Utility/StartGameBehaviour.cs),
[InitAtGameStartQuests](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/QuestListsManager.cs),
[QuestMachine](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/QuestMachine.cs) StartQuest, Tick,
CreateMessagePrompt, [Quest.ShowMessagePopup](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Quest.cs), [Prompt](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/Prompt.cs)
and [DaggerfallMessageBox](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallMessageBox.cs).
DFU requests tutorial then story and releases pause earlier. Request order
alone cannot prove visible order. Use the approved queue above and keep
CORE suspended. Do not copy DFU's possible double start notification.

- Match localized wording, names, dates, line breaks, alignment, scale,
  fonts, colors, frame, backdrop, paging, sound and dismissal. Lock the
  offer to an explicit Yes or No. For informational pages match DFU's
  click-anywhere and cancel behavior separately. Resolve effective input
  labels at display through the live configuration and
  `input/binding_configuration.gd::label`. Check movement, swing, inventory,
  save, spells, map and journal against the controls the player can use.
  Cover remaps, alternate devices, unbound actions and long translations.
  Check the actual controls and available features before promising
  shortcuts, menus or timings. Preserve source intent and document changes.
- Keep cave-specific advice where applicable. Use the [approved exterior adaptation](../STARTUP_CONTENT_REVIEW.md#approved-exterior-adaptation)
  in the story, journal and tutorial. Retain the storm and Emperor's
  mission. Outside, remove claims of being trapped, replace throne,
  lever and arch directions with orientation at the entrance and offer
  travel guidance without requiring an exit. Derive this from the
  submitted start even if settings or current location change later.
- On Yes, arm the authored first clock and show Page 1. Continue the
  real tutorial through timed prompts, later No choices and final 1057.
  Use committed game time for authored clocks. Check 1041 → 1042
  against actual PH presence and choice, including an early departure.
  Preserve 1045's independent city-entry condition. Trace
  [WhenPcEntersExits](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/WhenPcEntersExits.cs)
  and [place aliases](../../../main_project/content/faction_quest/Tables/Quests-Places.txt).
  Distinguish a city from a village, load, failed crossing or map preview.
  Resolve arrivals while another page is outstanding without losing
  or duplicating either event.
- Bind Brisienna, dialog, journal step 0 and a reachable remote tavern
  using actual QUEST, WORLD, LOC and NPC. `quest/site_bindings.gd::origin`
  currently rejects non-town origins for relative giverless searches.
  Check the matching constraint in `quest/native_checks.gd::_origin`.
  Support the verified PH geography and regional selection explicitly.
  Never invent a settlement or speaker. Follow [Task.Update](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Task.cs),
  [PcAt](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/PcAt.cs), [Place](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Place.cs)
  and [Clock](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Clock.cs). The persistent task runs before
  its termination check. Trace `until _exitstarter_ performed` in both
  contexts, including step 0 removal. Avoid a blind wait for a first
  dungeon exit, repeated timer rolls or duplicate mission entries.
- Send the invitation after the assigned 7–14 game days. Preserve
  the chosen destination, reminder after 30 more days, failure after
  another 14 days, −15 reputation with Brisienna and one-day close
  under the authored conditions. Deliver actual readable ITEM letters
  1020–1022 and notification 1026. Support ordinary travel to the named
  inn and meeting the real person. Apply timer stops, journal step 1,
  1015/1016, `MetLadyBrisienna` and cleanup through the owners. Check
  [deadline ordering](../../../main_project/scripts/quest/EXECUTION.md#committed-time-and-outcomes)
  across rest and travel. Do not accelerate or await any of this at entry.
- **Campaign boundary.** Trace [StartQuest](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/StartQuest.cs).
  The tutorial's `_no_` path, including normal completion, requests
  [977](../../../main_project/content/faction_quest/Quests/S0000977.txt)
  (`packs/dfu#quest-255`). Brisienna's persistent task requests
  [999](../../../main_project/content/faction_quest/Quests/S0000999.txt)
  (`packs/dfu#quest-257`). Scope this assignment to the two opening
  quests. Preserve the earned handoffs to the Curse of Daggerfall and
  the main quest backbone for later implementation. Specify and verify
  their exact triggers, stable targets, ownership, SAVE and release.
  Distinguish a deliberate No from optional initialization failure.
  Check both handoffs after a separate-process load.
  Retain only the current outstanding story fact until its real consumer
  takes over. Keep the Emperor's mission visible across the step 0
  transition. No unvalidated scheduled start, dummy success, lost or
  duplicated entry, startup wait, polling or claim that these later
  scripts ran. Flag any required change to approved story behavior for
  decision before making it.

## Restore through the owners

Extend the [native payload](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-038-native-quest-payload)
and [QUEST joins](../../../main_project/scripts/quest/EXECUTION.md#native-quest-facts)
only as needed. Save current participation, authored branch, active
tasks, one-time history, outcomes, journal, deadlines, assigned sites,
story flags, letter custody, NPC bindings and supported pending work
coherently. Restore through preflight, reconstruction and completion
against locked DATA before eligibility. Respect [existing limits](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#acceptance-map-and-limits).
Keep unsafe saves blocked and original slots intact.

Restore only supported outstanding later presentation with fresh authority.
No opening dispatch on title load, quickload, respawn, ordinary door
crossing, travel, return or profile change. An Increment 1 save with no
opening stays that way. No retroactive campaign, reroll, duplicate grant,
notification replay, serialized popup handles, startup ledger or migration.

## Targeted checks and cost

Use DEV-014 disposable profiles and short production paths. **No full
Privateer's Hold walkthrough.** Extend [created cases](../../../main_project/tests/created_entry_cases.gd)
at `submit_game` before [wait_entry](../../../main_project/tests/m2_entry_cases.gd)
waits for CORE to stop being busy. Drive the actual buttons. Audit other
creator helpers so they cannot hang, disable the opening or silently
skip assertions. Use [profile_launch.ps1](../../../main_project/tools/profile_launch.ps1)
from the repo root in PowerShell 7. Select affected stages, add focused
selectors as needed and record exact invocations. Reuse unaffected
results instead of repeating these controls after every change.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-smoke
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-outside
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-outside
```

1. Smoke-test setup and definition admission first. Start with focused
   owner cases for order, blocked dependencies, history, repeatability,
   cancellation, reentrancy, stale callbacks, an empty queue with a
   producer still outstanding and an independent modal hold. Exercise
   optional tutorial failure, missing required story, failure after
   placement, cleanup rejection and clean retry. Recheck actual starter
   grants, accounts and weather after retry. Assert one grant set,
   effect set, quest instance per successful start and notification.
   Batch repairs before repeating affected routes.
2. Through ordinary creation test Yes and No inside and outside. Cover
   an enabled introduction. Assert exact popup order, player identity,
   pose, unchanged opening timestamp and fraction, no early input, one
   ready transition, usable HUD, journal and subsequent play. Use a short
   checked [exit approach](../../../main_project/tests/ph_crossing_cases.gd)
   after verifying the real cave spawn. Start directly outside for travel.
   Reuse `created-travel` with `-TitleSeed` pointing at an absolute
   outdoor writer directory. Verify the destination type before counting
   a city arrival. Use a real qualifying destination for 1045.
3. Put later cases just before relevant boundaries using legal owner
   setup. Cross with ordinary time, rest, travel or interaction. Cover
   later tutorial stop and completion, early city entry, reading a real
   letter, reaching the chosen tavern, meeting and timeout separately.
   Check once-only consequences, no stale reminder and no duplicate
   presence after leaving and returning.
4. `created-write` launches `created-read` in a separate process.
   Use independent title loads for an outside pre-visit save, a later
   active deadline or pending prompt, a terminal result and a genuine
   [pre-increment writer](../evidence/IMP-036-1-STARTS-2026-12-27.md#final-matched-controls).
   Preserve old roots. Check opposite settings, manual and affected
   quick paths, missing or changed bindings and repaired retry. Assert
   owner equality and usable continuation after load.
5. Run independent rendered checks and provide a short human route
   from Settings / Setup → Start In Dungeon through both choices and
   failure recovery. Compare settled stock frames with pinned DFU
   references and source measurements. Use the [prior Yes/No comparison](../evidence/IMP-031-3-ACTIONS-2026-12-27.md#rendered-review)
   at 1152×648 for scale and interaction. Check the transition out
   of loading, offer, story, Page 1, warning, first playable frame
   and journal. Use the [prior journal comparison](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#dfu-comparison)
   only for unchanged controls. Inspect focus, clipping, held input,
   mouse, keyboard, controller and cue timing separately. Fix differences
   and record intentional deviations and unverified details.

Before editing compare a scoped continuation of the normal quest runner
with a dedicated opening pass sharing the same validated command handlers.
Assess order, safety and cost. Use [matched controls](../TARGETED_VERIFICATION.md#compare-costs)
and the [Increment 1 baseline](../evidence/IMP-036-1-STARTS-2026-12-27.md#cost-and-release).
Measure headless `created-write` and `created-outside` serially before
and after, full adapters, same drafts, DATA clock, 32 zero seed bytes,
fresh isolated caches and normal capture. Separate answer time from
submission to first prompt, dismissal to play, largest gap, cold load
and retirement. Check idle waits, retired callbacks, memory and growth
with more registrations and candidate sites. Keep per-character facts
separate from any content-ticket cache. Avoid idle catalog scans
and repeated planning. Fix regressions. If shipped DATA changes, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile [75 domains, 97 resources and 41,145 records](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#stock-inventory)
against source and repeat after corrections.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Extend [quest pack guidance](../../../main_project/scripts/mod/README.md#author-a-quest-pack).
Use isolated installed folder, dependent ZIP and loose inputs through real
discovery, validation, publication, creation, presentation, play and
fresh-process restore. Reuse the smallest relevant `quest-pack`,
`quest-repair` or `created-mod` controls. Extend seeded readers to carry
only the identified fixture inputs.

- Add an optional startup quest and a dependent registration with an
  observable result. Exercise ordering ties, an explicit required entry,
  changed winners and a translated opening with remapped controls. Check
  visible content, actual submissions, cues, ownership and persistence.
  Recheck a compatible load and rejection of an incompatible active
  definition. No mod may release CORE gates or forge activation.
- Reject duplicate registrations and definitions, cycles, missing or
  broken targets, unsupported commands and dependency or policy conflicts.
  Prove warning versus required recovery, attribution to the responsible
  package even after another patches a different field, intact previous
  publication and original save, correction and clean retry. Fix in-scope
  findings and repeat affected checks.

Update IMP-036, startup review, affected DATA, session, QUEST, SAVE and
mod contracts, progress and indexes. Run
`& ./tools/validate_documentation_indexes.ps1` and inspect the diff.
Map task and feature criteria to direct, controlled, [reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and open evidence. Reference the [prior ledger](../evidence/IMP-036-1-STARTS-2026-12-27.md#verification-ledger).
Record commands, inputs, identities, exact roots under
`main_project/tests/.runs/launch-audit-<mode>-<id>` or the selected
harness, outcomes, fixes, costs and reuse limits. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to
understood inactive current-task outputs. Preserve unique evidence.

Report files, player route, mod findings, open integrations and exact
remaining gates. Leave work uncommitted for user review. No automatic
acceptance of this increment, parent IMP-036 or M3. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release export builds and
qualification are **deferred, awaiting explicit user instruction and
authorization**.
