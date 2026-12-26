# IMP-030 Increment 2 · Text and choices

Implement **only [IMP-030 Increment 2](../tasks/IMP-030.md#approved-conversation-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, content, maintained checks, owner and author
documentation, evidence and a closing mod support review with in-scope repairs.

## What the player should see

From ordinary New Game with the created character or Load Game, talk to
a pedestrian in Gothway Garden. Ask about a local place, change tone,
submit and read the reply. The question names the intended subject and
the answer reflects what the speaker knows. With another validated
language installed, refresh the open conversation. The wording can change
while the speaker, earlier answers, selection and gameplay consequences
stay the same.

At an occupied shop, exercise a running quest through the actual clerk.
Read a message across pages, then highlight one of its answers. Change
language while it is pending. The same answer retains focus even when
two captions coincide. Only confirming it lets QUEST act. A stale choice
cannot silently select another branch. After a clue is shown, ask about
its subject in ordinary Talk. Showing the same text again cannot repeat
the unlock.

Use the live session, content registry, NPCs, quest runner, prompts and
input stack with test controls off. A test can install authored content,
shorten the approach and initiate the quest through the trusted provider.
Do not auto-start a quest on pack installation, New Game, load or Talk.
A codec demo, debug picker or synthetic locale test alone is insufficient.

## Starting point and authority

Recheck HEAD, local changes, [prerequisites and approved GADs](../tasks/IMP-030.md#prerequisites-and-proposed-integration)
and [GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication).
All four prerequisites and [Increment 1 through `08052584`](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#user-acceptance)
are accepted within their recorded limits. Start from its
[handoff to text](../../../main_project/scripts/npc/CONVERSATION.md#increment-2-integration).
Script paths below start at `main_project/scripts/`.

- Deliver [DATA-016](../../design/systems/DATA/DATA-016.md) D01–D06
  and [QUEST-007](../../design/systems/QUEST/QUEST-007.md) D01–D03.
  Read the linked decisions and [IMP-007 live integration criteria](../tasks/IMP-007.md#acceptance).
  Apply [DATA-013](../../design/systems/DATA/DATA-013.md),
  [DATA-014](../../design/systems/DATA/DATA-014.md) and
  [DATA-015](../../design/systems/DATA/DATA-015.md) to every candidate.
- Use [UI-015](../../design/systems/UI/UI-015.md) for Talk and the prompt
  portions of [UI-016](../../design/systems/UI/UI-016.md) and
  [QUEST-018](../../design/systems/QUEST/QUEST-018.md). Follow
  [NPC-022](../../design/systems/NPC/NPC-022.md) for clue disclosure.
  Preserve the [existing conversation commitments](../../../main_project/scripts/npc/CONVERSATION.md#decisions-and-commitments).

## Build one message path

1. Extend `data/text_tokens.gd`, `data/text_author.gd`,
   `data/text_catalog.gd` and `data/structured_text.gd` at their existing
   boundaries. Keep the frozen brace syntax, authored array codec, escaped
   literals, classic byte positions and reversible controls. The sample
   expander is a test aid. Keep raw classic decoding inert. Interpret macros
   only in explicitly mapped templates with a declared source grammar.
2. Extend the [quest grammar](../../../main_project/scripts/quest/DEFINITIONS.md#source-grammar),
   `quest/definition_parser.gd` and `quest/definition_catalog.gd`.
   QRC currently stores literal line arrays. Preserve numeric and mapped
   message keys, source spans, existing plain quests and deadlines.
   Resolve native and supported DFU forms into the same checked model at
   publication. Qualify titles, messages, variants and answers by stable
   source identity. Validate final references against the winning content.
   Preserve [inspection versus admission](../../../main_project/scripts/quest/DEFINITIONS.md#admission).
   Never execute a supported prefix of an unsupported script.
3. Inventory pinned spellings, suffixes and resource forms for this path.
   Publish a macro table with meaning, allowed context, type, output,
   formatting, default, limits, provider and unsupported cases. Cover real
   player, speaker, subject, place, quest person/item and time values where
   authorized. Prove both generic and resource substitutions. Keep unknown
   symbols, absent inputs, missing entities and invalid output distinct.
   Validate static requirements now and live references at use.
4. Separate template, owner-prepared message instance and localized output.
   Bind registry and ticket, session, character, actor and conversation or
   quest instance, operation, message, variant, permitted values and answer
   IDs as applicable. Supply narrow detached facts. No global last speaker,
   live object lookup from UI or implicit replacement by a namesake.
   Owners select once under [RULE-003](../../design/systems/RULE/RULE-003.md).
   Retain generated values and decisions through delivery and retry.
   Use a deterministic or already prepared preview. Highlighting consumes
   no randomness. Never mix presentation draws into skill or knowledge rolls.
5. Expand without side effects. Preserve meaningful spaces, pages, lines, fonts,
   positioning, justification, prompts and interaction controls. Support
   multiple multiline substitutions. Treat inserted names containing
   percent signs, braces, markup or macro syntax literally. Validate typed
   structured output. Permit nesting only by explicit syntax with cycle,
   depth, work and size checks. Fail excessive expansion without truncation.
6. Validate the **requested variant** within each locale. The current
   author codec checks references across the whole record. A placeholder
   in a sibling variant cannot satisfy the selected one. Reject duplicate
   identities. Exclude accidental empty variants from random selection
   with diagnostics. Keep required referents, typed details, controls and
   choice identity even when translators reorder words. Try selected
   locale → declared base → explicit source for that same ID and variant.
   Never revive a shadowed translation, guess a classic ID or reroll.
   Allow only declared optional defaults or suppression. Show a diagnostic
   placeholder for exhausted ordinary text. Essential failure needs
   readable owner recovery with no implicit choice or successful display.

## Connect Talk and QUEST

- Replace the first macro-free literal search in `ui/talk_words.gd::classic`
  and ad hoc formatting for greetings, refusals, questions, news and replies.
  Keep existing HUD keys and literal pack fields working. Use
  `npc/conversation.gd` and `npc/talk_topics.gd` to prepare authorized
  values. Preserve the actual actor, role, reaction band, tone, public
  subject and disclosure precision. Keep a refusal's text context valid
  after the speaker hold is released. Refresh the transcript from the
  facts for each original answer, including a sign or deadline that changed.
- `ui/talk_view.gd::ask` acknowledges before building history today.
  Check essential usability before irreversible effects. Separate taking
  delivery of a reply from proving it was displayed. Preserve the exact
  outstanding reply through a failed handoff. Repaint or retry without
  repeating a question, roll, practice, allowance, map mark or guild visit.
  A genuine permitted repeat still follows Increment 1 rules.
- Follow `quest/task_pass.gd::_perform` through `quest/execution_ports.gd::effect`.
  Say currently joins lines and reports commitment when a window opens.
  Preserve [ordered execution](../../../main_project/scripts/quest/EXECUTION.md#execution-and-interaction),
  the immediate break and scoped claims. Resume the remaining commands
  on the next eligible tick under [QUEST-009](../../design/systems/QUEST/QUEST-009.md).
  Track queuing, presentation of all required pages, acknowledgment and
  decision separately.
  Keep one blocking prompt in authored order, with committed enqueue order
  breaking ties. Passive notices cannot bypass it. Retain once-per-quest
  display only after successful presentation. Use [existing recovery](../../../main_project/scripts/quest/EXECUTION.md#recovery-controls-and-delivery)
  for failure or uncertain delivery. Never run an unseen choice or replay
  an earlier task effect.
- Wire a genuine non-offer question with stable answers through the
  production QUEST owner. The existing `quest/command_registry.gd` has
  Say but no general Prompt or PromptMulti handler. Extend the validated
  grammar, capability checks and execution only as needed for an
  informational acknowledgment, binary choice and multi-answer selection.
  Demonstrate a chosen answer reaching its intended existing task once.
  Keep branch authority in QUEST. Leave social offers and the broader
  authored conversation flow for Increment 3.
- Preserve `quest/runtime.gd::present`, the competing quest picker,
  hand-in review and post-dismissal revalidation. Distinguish those
  selection intents from authored responses. Bind prompt, operation,
  scope, instance, actor, message, variant and answer ID. Revalidate
  eligibility, prerequisites and [deadlines](../../design/systems/QUEST/QUEST-010.md)
  at commitment. Apply authored late, cancel or defer policy. Decline is
  explicit. Deferral keeps the same terms. Reject stale callbacks, lost
  targets and replacement sessions. Duplicate delivery cannot dispatch twice.
- Implement the QUEST-007 clue boundary with one real authored link.
  Successful presentation explicitly asks QUEST/NPC to expose the exact
  resource by default. Support authored acknowledgment or activation. Check
  `quest/runtime.gd::talk_topics` which currently exposes running public
  deadlines only. Preserve ordinary knowledge checks, retirement, expiry
  and scoped visibility. Text cannot grant a topic or map discovery.
  A partial presentation, preview, locale change or retired link grants nothing.
- Replace ad hoc deadline substitution in `quest/clock_book.gd::visible`
  without changing clock math or [existing clock placeholders](../../../main_project/scripts/quest/DEFINITIONS.md#timed-authoring).
  Capture historical values **when earned**.
  Follow journal writes through `quest/journal.gd`, `quest/runtime.gd::_commit_end`
  and `quest/reconstruction.gd`, which currently compares raw joined lines.
  Preserve message and variant IDs, timestamp, original facts and readable
  fallback in the existing projection. After a target moves, retranslate
  its earlier entry and verify that it still names the original inn.
  If compatible text is unavailable, keep the original entry readable.

## Render and refresh safely

Use `session/session_shell.gd::show_prompt`, `session/window_stack.gd`,
`session/session_prompt.gd` and `ui/dungeon_message.gd`. The dungeon
view has its own open path. Bind Talk and quest views to the staged
`session/text_presentation.gd::switch_locale` flow. Recheck context before
committing all plans and release bindings on exit. Keep page, scroll anchor,
tone, selected IDs, valid focus, draft and operation. Reflow with actual
fonts. Failed or interrupted refresh leaves the usable view intact.
Never infer an answer from an array index, translated label, Escape,
click-away, default focus or a stale down/up pair. Preserve shared service,
riddle, hand-in and recovery controls.

Before editing apply [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity). Use
`tools/dfu_index.ps1` against pinned DFU 1.1.1 under `Assets/Scripts/`.

- Trace `Game/TalkManager.cs` GetQuestionText, ExpandRandomTextRecord and
  GetAnswerText through DaggerfallTalkWindow selection versus use.
  Check WhereAmI and records 7212, 7225 and 7231 plus their tone offsets.
  Trace `Utility/MacroHelper.cs` and `QuestMacroHelper.cs` for %key, %pcn,
  %reg, resource prefixes and suffixes. Replace global reads, shared RNG
  and reveal-on-expansion with the approved owner rules.
- Follow `Game/Questing/` Quest.GetMessage, Message.LoadMessage
  (`<ce>`, `<--->`), GetTextTokens versus GetTextTokensByVariant,
  Quest.ShowMessagePopup, Actions/Say, Prompt, PromptMulti and
  QuestMachine.CreateMessagePrompt. Check the popup split after 23 counted
  lines and DaggerfallMessageBox's BUTTONS.RCI, spacing, shortcuts, click
  cue and key release. Respect explicit page breaks. Never adopt the nonrandom
  GetTextTokens path's unconditional variant zero.
- Compare settled stock question, transcript, multipage and choice states
  at matched scale against DFU source, assets and available captures.
  Use the [prior Talk comparison](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#rendered-comparison).
  Test mouse, keyboard, controller focus, cue timing, scrolling and dismissal
  separately. Check translated controls and clipping. Record provenance,
  licensing, differences, opt-ins and unverified details.

## Verify with short routes

Use [targeted verification](../TARGETED_VERIFICATION.md#start-small-2026-12-10).
Add focused DEV-014 selectors. Start with small setup, publication,
expansion and rejection cases. Batch repairs before the affected real
route. Use disposable profiles and prepared street or occupied-shop
starts. Skip the full PH walkthrough, character creation chain and long
travel. Keep independent headless and rendered commands.

1. Extend [structured text](../../../main_project/tests/structured_text_cases.gd)
   and [locale refresh](../../../main_project/tests/locale_font_cases.gd) coverage.
   Pin a classic record and an authored two-variant message. Expand twice.
   Compare tokens, referents, diagnostics, owner revisions and RNG counters.
   Cover reordered placeholders, a missing destination in just one variant,
   a non-English base, two multiline values, literal injection, nested
   cycle or limit, stale context and complete essential fallback failure.
2. Extend [Talk](../../../main_project/tests/talk_cases.gd) and
   [occupied quest checks](../../../main_project/tests/quest_play_cases.gd).
   Keep the [street and service route](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#short-player-route).
   Preserve the stock `packs/dfu#quest-001` popup. Use the two Éloi clerks
   and two instances of The Night Watch in the [shop](../evidence/IMP-028-2-QUEST-2026-12-24.md#in-session-review).
   Exercise the competing quest selection and the authored answer separately.
   Change locale through the presentation owner on page two and again
   with the second answer selected. Prove only the intended instance
   receives it. Cover competing prompts, a failed last page, deferral,
   cancel, stale or expired choice, duplicate input, interrupted refresh,
   recovery and subsequent play. Compare reveals, observer count, practice,
   quest cursor, inventory and draws before and after each relevant step.
3. Use separate processes for supported settled [Talk saves](../SAVE_NATIVE_OWNER_CONTRACT.md#ordinary-conversation).
   Restore closed without replay. Respect [QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
   Shop saves precede quest activation. Test supported same-session
   reconstruction separately. Preserve the previous generation when
   capture is blocked. Under [state lifetime](../STATE_LIFETIME_POLICY.md),
   release completed deliveries, plans, holds and callbacks. Keep only
   current gameplay facts, earned history and necessary unfinished work.

Existing entry points below check adjacent behavior. Select affected
cases in PowerShell 7 from the repo root. Set `$street` and `$shop` to
the corresponding compatible writer directories in `main_project/tests/.checks/`.
For the edited street replace `-Talk` with `-TalkMod` on both ends.
The plain `-Talk` shop reader reaches quest competition. Adding `-Standing`
selects a different course. Never count old checks as new feature proof.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-writer -Talk
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-reader -Talk -ReadRun $street
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-crowd-reader -Talk -ReadRun $street
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Talk
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Talk -ReadRun $shop
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Talk -ReadRun $shop
```

Before edits compare compiling templates at publication with parsing at
use. Take matched measurements or reuse [compatible costs](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#cost-comparison).
Isolate first-open sign building from formatting. Measure first and repeat
expansion, locale reflow, allocations, idle work and retained memory after
close. Grow variants and transcript length separately. Avoid per-frame
rescans. If shipped DATA inventory changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
with all adapters, installed classic data, isolated cold cache, 32 zero
seed bytes, DATA opening clock and normal capture. Use the printed
[profile root](../PERFORMANCE_ENGINEERING.md#local-profiling) under
`main_project/tests/.runs/`. Reconcile every delta from 75 domains,
97 resources and 41,073 records. Repeat after corrections.

## Leave later work open

Leave social offers, Get Quest, work referrals, authored conversations and
follow-ups to Increment 3. Keep the [offer fixture](../tasks/IMP-030.md#conversation-fixture-and-handoff)
for that work. Increment 4 owns the full journal, notebook and supported
pending restoration. Track board delivery separately. Preserve IMP-031
rewards, IMP-036 opening, IMP-038 joint SAVE, IMP-053 recovery inspection
and IMP-056 authoring gates. PH-25, comprehensive qualification, broad
regression, integration, corpus, stress, performance and platform sweeps
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings and repeat affected real consumer checks.**

- Extend [Talk authoring](../../../main_project/scripts/mod/README.md#configure-talk)
  and [quest packs](../../../main_project/scripts/mod/README.md#author-a-quest-pack).
  Provide a usable [QUEST-005](../../design/systems/QUEST/QUEST-005.md)
  preview by quest, message, variant, locale and supplied context. Report
  fallback tier, source, diagnostics, intended links and reveal boundary.
  Invoke the production resolver with no gameplay mutations.
- Exercise real folder, ZIP and loose overrides. Extend
  [NightStreets and Night.zip](../../../main_project/tests/talk_mod_cases.gd)
  beyond label-only translation to questions and responses. Use Lantern
  for quest text and choices. Retain the test locale's limited status.
  Check same-name resources, reordered labels, sparse translation,
  permissions and content locks. Distinguish bad
  translation fallback from atomic rejection of invalid definitions or
  malformed files. Attribute a broken reference to its contributor after
  an unrelated patch. Repair, republish and retain the valid edit. Check
  an unregistered macro and a conflicting registration. Translation
  cannot add effects or invoke arbitrary code. Preserve Luau and
  trusted boundaries and IMP-050/051 executable gates.
- Update contracts, task evidence, status and affected indexes. Run
  `& ./tools/validate_documentation_indexes.ps1` for navigation changes.
  Map acceptance to specific checks, including the IMP-007 live text gate.
  Apply [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
  to the [ledger](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#verification-ledger).
  Report files, commands, build and fixture identities, roots, expected
  and actual outcomes, costs, findings, repairs, remaining limits and a short
  human route. Separate controlled, live, reused and unverified evidence.
  [Clean only exact inactive task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve evidence, unique inputs, user saves and historical runs.
  Leave changes uncommitted and acceptance to the user. Stop after Increment 2.
