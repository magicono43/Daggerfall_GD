# IMP-030 Increment 4 · Journal and restoration

Implement **only [IMP-030 Increment 4](../tasks/IMP-030.md#approved-conversation-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, content and owner contracts, maintained
checks, evidence and a final mod support review with in-scope repairs.

## What the player should be able to do

From ordinary New Game with a created character or Load Game, open the
Journal before starting a quest. Add a personal note, save at a supported
boundary, reload and find it beside a read-only map annotation. In
Gothway Garden use [the shipped Work route](../evidence/IMP-030-3-OFFERS-2026-12-26.md#play-it)
to accept [A Watchful Eye](../../../main_project/content/faction_quest/StreetWatch.txt).
Read the objective and earned entry. Step outside the issuing shop.
**The exit commits success.** Check History before going back. Return to
the same questor for the separate follow-up. Browsing cannot consume it.

Find a disclosed place from a linked entry, inspect it on the actual map
and return to the same search result. Resume a deferred authored question
with its original terms. When a quest is suspended, read the reason and
choose a supported recovery action. Prove these through the live session,
normal input and installed content with test controls off. Use separate
short scenarios where needed. The existing save warning still applies
after accepting work, including after completion.

## Baseline and authority

Recheck HEAD, local changes, [prerequisites and approved GADs](../tasks/IMP-030.md#prerequisites-and-proposed-integration),
[GAD-03](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-03--session-operations-and-eligibility),
[GAD-04](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-04--native-save-publication-and-restore)
and [GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication).
The four prerequisites, [conversation context](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#user-acceptance),
[text and choices](../evidence/IMP-030-2-TEXT-2026-12-26.md#user-acceptance)
and [social offers through `87c46474`](../evidence/IMP-030-3-OFFERS-2026-12-26.md#user-acceptance)
are accepted within their [recorded limits](../evidence/IMP-030-3-OFFERS-2026-12-26.md#limits).
Script paths below start at `main_project/scripts/`.

Deliver [UI-016 D01–02](../../design/systems/UI/UI-016.md),
[QUEST-018 D01–03](../../design/systems/QUEST/QUEST-018.md) and the
conversation and interaction portion of [NPC-024 D01–03](../../design/systems/NPC/NPC-024.md).
Apply the [linked decisions](../tasks/IMP-030.md#approved-specifications-and-expected-functionality),
UI-001–005, QUEST-007/010/011 and [QUEST-023](../../design/systems/QUEST/QUEST-023.md)
player recovery rules. Preserve accepted NPC, combat and world behavior.
Consult CORE-013/020, [QUEST-022](../../design/systems/QUEST/QUEST-022.md)
and [SAVE-015](../../design/systems/SAVE/SAVE-015.md) for the handoff to
[IMP-038](../tasks/IMP-038.md#approved-owner-restore-increments).

## Connect the existing entry points

- Trace `session/session_shell.gd::deliver_input`, `quest/runtime.gd::present_journal`,
  `quest/journal.gd::open`, `world/readables.gd::notebook` and
  `ui/character_sheet_view.gd::activate`. Replace the combined text popup
  and connect the sheet's Log control. Keep character biography separate.
  One journal serves remappable K (Active Quests with empty search) and
  J (Notebook). Preserve K's existing priority for a deferred authored
  response. J in Talk still previews Work. Support an empty character
  before QUEST binds. A sheet or child window can own a pause. Give
  browsing its own validated entry without relaxing gameplay eligibility.
- Use `session/window_stack.gd` for holds, parent/child focus, input
  consumption, Back, Return to Game, replacement and teardown. Restore the
  valid parent on return. Recheck scope and revisions when covered or
  unpaused. No input leakage or stale targets. Keep books, item reading
  and the character history reader functional.
- QUEST supplies narrow detached records. Trace `quest/task_pass.gd::_perform`
  (today `@quest:journal@1` earns each message once),
  `quest/message_text.gd::earn`, `quest/message_text.gd::historical`,
  `quest/message_text.gd::valid_entry`, `quest/runtime.gd::deadlines`
  and `quest/runtime.gd::_commit_end`. Expose disclosed
  current objectives separately from chronological earned updates.
  Support authored update, replacement and removal without overwriting
  earned text. Extend the validated grammar and registry minimally where
  needed. Preserve old scripts and write-once semantics. Never infer an
  objective from hidden task flags or a timer.
- Show success, failure and authorized abandonment with terminal summary
  and earned entries. Keep closing work active until commitment. Use stable
  instance and entry identities and committed order for timestamp ties.
  Keep historical facts, referents, variant and readable fallback. Rerender
  from those facts under compatible locale changes. A later move, rename
  or changed objective cannot rewrite an earlier clue.
- Provide one case-insensitive literal search over visible titles, earned
  text including fallbacks, and personal notes. Show the source view,
  navigate to the exact record, and let Clear return to browsing. Exclude
  hidden facts from counts and suggestions. Selection, search, highlighting,
  reopening and reflow cannot acknowledge, reveal, roll or dispatch.

## Notebook and Show on Map

Keep WORLD's [earned map annotations](../SAVE_NATIVE_OWNER_CONTRACT.md#discovery-facts-imp-026-increment-1)
and authored entries read-only. Give personal notes one character-scoped
owner, stable IDs and checked revisions. Add, edit and confirm deletion
by identity even with duplicate text. Apply [UI-005](../../design/systems/UI/UI-005.md)
to validation, draft preservation, IME, safe focus and fresh confirmation.
Cancel, rejection and stale edits leave original text intact. Render user
text literally. No macro, markup, map or quest effects. Document validated
limits and fallback glyph handling. Keep local automap notes separate.

Close [IMP-026's controlled journal link](../evidence/IMP-026-2-MAPS-2026-12-23.md#mod-support-review)
through a real provider. `session/session_shell.gd::open_map_link` and
`ui/place_map_view.gd::open` currently reject a covered journal.
`time/destinations.gd::journal` requires provider attestation and
[the map test](../../../main_project/tests/map_cases.gd) temporarily
substitutes that provider. Implement the production authorization path
through `session/m2_entry_provider.gd` and its native base. Route
`authorizes_map_link` to the authoritative record and WORLD disclosure
checks. Open a scoped map child. Keep unrelated modals blocked.

- Bind an explicit authored link to the earned entry and recorded site,
  layout or building identity and maximum precision. Validate through DATA
  and QUEST. A mention, translated name, last resource or shared map pixel
  grants no authority. Revalidate current character, session, content,
  entry, link and WORLD disclosure on use and invalidation.
- Apply [UI-019](../../design/systems/UI/UI-019.md), WORLD-015/016 and
  TIME-012. A text-only clue stays text. Partial authority permits only
  the authorized region. Exact links focus the proper map without changing
  filters or granting discovery. Respect `world/discovery.gd::building`
  separately from `site`. Local knowledge cannot grant the parent settlement.
  Keep unavailable entries readable with the owner's reason. Never retarget
  historical links. Preserve eligible journal view, query, position and
  focus on Back. No automatic travel, payment or time advance. Retire
  invalid parents on actual transition or session replacement.

## Restoration and recovery

Keep three boundaries explicit in code, tests and reporting.

1. **Native character facts now.** Persist personal notes and identities
   through the existing coherent SAVE generation in otherwise supported
   sessions. Trace `session/native_local_provider.gd::save_capture_profile`,
   `session/native_local_provider.gd::save_restore_profile`,
   `save/capture_coordinator.gd::_begin_capture`,
   `save/restore_preflight.gd` and `save/reconstruction.gd`. Validate schema,
   character, IDs, text, ordering and revision before replacing play.
   Distinguish valid empty state, declared omission and corruption.
   Preserve [ordinary conversation](../SAVE_NATIVE_OWNER_CONTRACT.md#ordinary-conversation)
   and [social work visits](../SAVE_NATIVE_OWNER_CONTRACT.md#social-work-visits).
   Load with Talk and ordinary browsing closed. No saved tabs, query, draft,
   focus, nodes, callbacks or live claims. No global profile or separate file.
2. **Reconstruct supported presentation now.** Extend the production
   `quest/reconstruction.gd` versioned capture, validation and restore
   through `quest/runtime.gd::snapshot` and `quest/runtime.gd::restore`.
   It rejects all `messages.pending` today. Its social path compares current
   live terms and strips approach claims. Prove actual reconstruction from
   detached owner facts with the old presentation retired. Equality with
   still-live dictionaries alone cannot demonstrate rebuilding. Keep
   coherence and authority checks. Support at least a deferred in-quest
   choice and a resumable required presentation at a defined safe boundary,
   plus retained social deferral and pending follow-up. Preserve committed
   outcomes, disclosures, shown state, visit, issuer and expiry. Spent stock
   offers stay spent. Recontact requires a fresh authorized interaction.
   Restore NPC references by stable ID. Valid unloaded actors wait for
   attachment. Check [NPC memory and work](../../../main_project/scripts/npc/CONVERSATION.md#work-and-visit-lifetime),
   active and retired clues, rumors and pending versus consumed greetings.
   Required missing or conflicting bindings need explicit
   recovery or refusal. Never generate substitute actors or fresh greetings.

   Follow `quest/message_delivery.gd` from enqueue through `shown`, `respond`
   and `resume`, `quest/social_offers.gd` and `ui/dungeon_message.gd`.
   Retain only necessary order, operation, task cursor, terms, variant,
   recorded values, page progress, answer IDs, dismissal policy and
   outstanding delivery. Rebuild controls under fresh scope after required
   links are ready. Present one blocking request at a time in authored and
   committed enqueue order. Keep a deferral asleep until its permitted
   resume. Revalidate actor, MOVE access, resources, branch and deadline
   at actual commitment. Reject stale input. No automatic choice, reveal,
   acknowledgment, reroll, tick or activation on reconstruction. Treat
   interrupted display, shown-but-unanswered and committed responses
   separately. Reject incoherent or unsupported transitions atomically.
3. **Joint native QUEST restore later.** Preserve
   [the capture refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal),
   `quest/runtime.gd::capture_blocked`, player warning and last valid
   generation for unsupported quest records, histories and pending work.
   Do not save notes by dropping quest facts. Explain temporary deferral
   versus unsupported failure. Document exact supported states, dependency
   order, release and refusal for IMP-038. A same-session reconstruction
   cannot count as a cold quest load.

Preserve [IMP-028 recovery](../../../main_project/scripts/quest/EXECUTION.md#recovery-controls-and-delivery).
Show one HUD notice per episode and an actionable Journal reason until
resolution. Distinguish a suspended active quest from committed History
with unfinished cleanup. Use only `quest/recovery.gd::actions` and its
current control token. Check uncertain results without issuing work again.
Retry only eligible outstanding work. Respect protected quests and
confirmation for abandonment. Preserve `quest/journal.gd::_dispatch`
revalidation after layer release. Reopening, restoring or cancelling
cannot wake a suspended task, replay settled effects or erase cleanup.
Apply [state lifetime](../STATE_LIFETIME_POLICY.md) to each addition.
Release resolved work and obsolete projections, retain earned narrative
facts, and keep technical traces outside player text and saves.

## DFU presentation

Before editing use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
In pinned DFU 1.1.1 trace `DaggerfallUI.ProcessMessages` through
`DaggerfallQuestJournalWindow` Setup, OnPush, Update, mode switching,
paging, entry clicks, EnterNote, HandleQuestClicks, FindPlace and close.
Check `PlayerNotebook`, `QuestMachine.GetAllQuestLogMessages`,
`StreamingAssets/Text/DialogShortcuts.txt` (N, Down, Up, E), actual strings,
`OpenBook`, `PageTurn` and `ButtonClick` timing. Reuse `reading.notebook`
from `av/inventory_art.gd` and the qualified `ui/reading_view.gd` treatment.
Compare against LGBK00I0.IMG at 320×200, title (30,22), body (30,38)
238×138, category and bottom hit areas, fonts, dimming, highlight and
20/28-line reference layouts. Check DFU's 70-character note input before
choosing the validated limit.

Use the approved three views, read-only authored history, explicit edits,
search, map return and owner recovery. Do not copy mutable finished quests,
implicit place selection or removal of the journal on map open. Compare
settled stock Active, History, Notebook, edit/confirm, search, map return
and restored choice against available matching captures or source metrics.
Check localized wrapping, clipping, wheel, keyboard, mouse, controller,
focus, pause, cue count and dismissal separately. Report differences and
unverified states.

## Focused verification and cost

Use small DEV-014 setup and owner cases first. Pin build, installed content,
character, seed, time and input. Use disposable storage. Start directly on
the street, inside the shop or beside the affected control. No complete PH
walkthrough, long creation sequence or unnecessary travel. Batch repairs
before repeating affected routes. Use independent headless and rendered
commands and separate-process native readers.

- Extend [quest play](../../../main_project/tests/quest_play_cases.gd)
  and [street](../../../main_project/tests/talk_cases.gd). Adapt
  `_finish_work` and old popup checks to inspect the actual journal and
  owner effects. Keep the two Éloi actors, stale offer rejection and one
  valid activation. Include duplicate titles, same-time outcomes, revised
  objectives, literal punctuation, translation fallback, hidden branches
  and search after locale change. At fixed time, check navigation leaves
  clocks, draws, disclosures, receipts and outstanding greetings unchanged.
- Extend [Clue](../../../main_project/tests/fixtures/quest/clue.txt)
  with explicit link metadata. Its current Burgley sentence and separate
  reveal commands alone cannot authorize a link. Exercise text, partial,
  exact, filtered, expired, moved and foreign references before the
  knowledge fixture releases the quest. Include one reachable shipped
  example of Show on Map, such as an authorized earned map annotation.
  Avoid a forced grant.
- Extend [Night Watch](../../../main_project/tests/fixtures/quest/watch.txt).
  Replace the blanket empty-snapshot assertion for supported deferral
  with a real owner round trip. Compare page two, terms, French duplicate
  captions, answer IDs, actor and deadline. Reject the old callback,
  commit once and test stale scope, expiry, malformed binding and
  incomplete display. Exercise the authored `-Talk` reader without
  `-Standing` or `-Work`, which divert to other cases. Use the Courier
  recovery case for refusal, a stale control and exact retry. Use a lost
  reply to check reconciliation. Confirm no unsolicited progress while
  suspended and no repeated cleanup. Check pending notices separately.
- Write personal notes, cancel edits, reject stale deletion, reload in
  another process, edit, confirm deletion and reload the empty result.
  Adapt [discovery](../../../main_project/tests/discovery_cases.gd) and
  [reading](../../../main_project/tests/reading_inventory_cases.gd)
  assertions tied to the old reader. Keep the exact original annotation
  once and preserve knowledge, bookmarks and RNG on dismissal.
  Check character isolation, map-note integrity, malformed payload refusal
  and preservation of the previous generation. Verify closed visit facts
  and the unsupported accepted-quest save failure separately.

Existing selectors from the repository root follow. Choose by impact.
Add focused selectors for new cases and record exact commands. Set
`$street` and `$shop` to the compatible headless street and plain occupied
writer roots under `main_project/tests/.checks/` before running readers.
Use a separate `$talk` root for the occupied `-Talk` writer. The plain
writer continues into gameplay after saving. Prefer compatible existing
inputs where the [prior ledger](../evidence/IMP-030-3-OFFERS-2026-12-26.md#verification-ledger)
and [Talk evidence](../evidence/IMP-030-2-TEXT-2026-12-26.md#verification-ledger)
allow reuse. Add a short entry directly at the interaction if useful.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-writer -Work
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-reader -Work -ReadRun $street
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-crowd-reader -Work -ReadRun $street
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -QuestSites -QuestKnowledge -ReadRun $shop
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -QuestRecovery -ReadRun $shop
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Talk
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Talk -ReadRun $talk
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Talk -ReadRun $talk
```

Before editing use `_journal_cost` and the [matched method](../evidence/IMP-028-4-QUEST-2026-12-24.md#costs-and-behavior)
to measure current acquisition. Compare eager formatting with revision-keyed
reads and visible pages. Measure first and repeat open, search, reflow,
covered and closed idle, native note capture, reconstruction and release.
Grow history, notes and suspended instances separately. Check retained
memory and first-use spikes. No per-frame archive scans or hidden formatting.
If shipped DATA inventory changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
with all adapters, installed classic data, isolated cold cache, 32 zero
seed bytes, DATA opening clock and normal capture. Record the printed
[profile root](../PERFORMANCE_ENGINEERING.md#local-profiling) under
`main_project/tests/.runs/`. Reconcile deltas from [75 domains, 97 resources
and 41,077 records](../evidence/IMP-030-3-OFFERS-2026-12-26.md#shipped-data-and-verification-scope).
Repeat after corrections.

## Open gates

Keep board delivery separate. Leave IMP-031 guild offers and rewards,
IMP-036 opening, IMP-038 joint native restore, IMP-050/051 executable
extensions, IMP-053 inspection and IMP-056 authoring open. PH-25,
comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings and repeat affected real consumer checks.**

- Extend the [quest pack guide](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
  and [recovery examples](../../../main_project/scripts/mod/README.md#make-quest-recovery-readable).
  Test installed folder, ZIP and loose contributions through real publication,
  UI, submission and restore. Vary objective and link definitions, language,
  layout, bindings, art, prompts and recovery labels. Check targeted and
  whole-view replacement against [UI-003](../../design/systems/UI/UI-003.md).
  Try a compatible named edit, missing target and failed replacement.
  Prove safe recovery with explicit built-in fallback where supported.
  Preserve accessible controls, mandatory choices, stable selection,
  disclosure and owner checks.
- Check malformed references, conflicting edits and broken overrides.
  Attribute failure to the contributor after later edits. Prove atomic
  rejection, repair, fresh publication, unaffected winners, content locks,
  stale-ticket rejection and compatible fallback. No unrestricted access
  to personal notes, hidden facts or quest mutation through presentation.
- Update contracts, author docs, task, status, evidence and affected
  indexes. Run `& ./tools/validate_documentation_indexes.ps1` for navigation
  changes. Map [parent acceptance criteria](../tasks/IMP-030.md#acceptance)
  to targeted, live, reused and still-open proof under the
  [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
  Report files, commands, roots, fixture identities, expected and observed
  results, costs, repairs, remaining limits and a short human route.
  [Clean only exact inactive task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve unique inputs, evidence, user saves and older runs. Leave edits
  uncommitted. Stop after Increment 4 for user review of the increment
  and parent. No automatic parent or M3 completion.
