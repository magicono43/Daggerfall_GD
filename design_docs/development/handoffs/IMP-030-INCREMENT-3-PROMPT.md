# IMP-030 Increment 3 · Offers and authored dialogue

Implement **only [IMP-030 Increment 3](../tasks/IMP-030.md#approved-conversation-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, playable content, maintained checks, owner
and author documentation, evidence and a closing mod support review
with in-scope repairs.

## What the player should be able to do

In ordinary New Game with the created character or Load Game, ask a
Gothway Garden pedestrian about **Work**. When work is available, hear
who is hiring and where. Find that person in the named building, even
on the first visit to its interior. Talk to them, read one specific offer
and decide. Declining, closing and accepting have distinct consequences.
After accepting, play a short objective through normal controls. Read
the earned entry with K. Return to the questor and hear the right
follow-up once. Keep ordinary questions and shop services usable.

Prove the route with test controls off and a shipped, replaceable social
job reachable under normal odds. The [import inventory](../../../main_project/content/faction_quest/PROVENANCE.md)
does not establish playability. Check [admission](../../../main_project/scripts/quest/DEFINITIONS.md#admission)
against the current winners. Only the demo `packs/dfu#quest-001` is
documented as validated stock. Prefer a compatible social entry if fully
supported. Otherwise ship a small original job and list through the real
DATA path with distinct IDs, provenance, supported tasks and honest terms.
Keep unsupported imports inspectable and ineligible. Preserve stock
receipts and required-content rejection. No partial scripts, invented
payments, guaranteed giver, forced quest start or special production route
for the fixture. Installing a pack, loading a game or asking for work
cannot start the job without the player's decision.

## Baseline and authority

Recheck HEAD, local edits, [prerequisite evidence and approved GADs](../tasks/IMP-030.md#prerequisites-and-proposed-integration)
and [GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication).
All four prerequisite contributions, [speaker context](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#user-acceptance)
and [text and choices through `b4400318`](../evidence/IMP-030-2-TEXT-2026-12-26.md#user-acceptance)
are accepted within their [limits](../evidence/IMP-030-2-TEXT-2026-12-26.md#limits).
Build on [live conversation](../../../main_project/scripts/npc/CONVERSATION.md#increment-2-integration)
and [structured messages and answers](../../../main_project/scripts/quest/DEFINITIONS.md#messages-and-answers).
Script paths below start at `main_project/scripts/`.

Read the [assigned specifications and decisions](../tasks/IMP-030.md#approved-specifications-and-expected-functionality).
Deliver [NPC-023](../../design/systems/NPC/NPC-023.md) D01–D03,
[QUEST-003](../../design/systems/QUEST/QUEST-003.md) D01–D04 and the
[NPC-022](../../design/systems/NPC/NPC-022.md) D01–D03 dialogue lifecycle.
Apply NPC-017–021/024, QUEST-007/018, DATA-016 and UI-015/016 to these
paths. Check [NPC-004](../../design/systems/NPC/NPC-004.md),
[MOVE-023](../../design/systems/MOVE/MOVE-023.md) and QUEST-001/002/004/008
for binding, selection and acceptance. Approved differences govern.

## From a referral to the right person

1. Trace `world/spatial_frame.gd::_publish`, `npc/civilian_population.gd::changed`,
   `world/talk_places.gd::prepare` and `npc/placed_people.gd::plan` through
   `_assign`. Public signs alone cannot identify an unvisited shop's staff.
   Join validated LOC/DATA placements, roles and actual names to the same
   stable actor IDs as room materialization and `npc/placed_native.gd`.
   Account for moves, removals and overrides. Avoid spawning every interior,
   parallel identity allocation and matching by name, seed or scene handle.
2. NPC owns settlement visit and opportunity. For each eligible nonchild
   merchant, commoner or noble in a named building retain one 1/4 check per
   visit. Resolve the separate castle 1/4 check at first qualifying Talk.
   Ordinary eligibility wins overlaps even on a miss. Use validated role,
   child and castle facts. Preserve successes, misses and spent status over
   doors, crowd refill and supported reload. Real departure and return on
   foot or by travel allow fresh checks. Preserve active and deferred work.
3. Add Work to `data/talk_policy.gd`, `npc/talk_topics.gd::list` and
   `answer`, `ui/talk_words.gd::question` and `ui/talk_view.gd::ask`.
   Preserve tone, reception, practice and question allowances. Preview is
   read-only. At submission choose uniformly among current eligible
   providers. Return authorized name and location, truthful no-work or
   unavailable feedback. Respect NPC-020 disclosure. A referral neither
   spends an offer nor grants a quest, discovery or map mark by itself.
4. Follow `npc/placed_people.gd::request`, `speaking`, `delivery_current`
   and `npc/conversation.gd::_from_claim`. Preserve Info, active role
   reservations, consuming and observing QUEST claims, ordinary fallback
   and mixed-service Talk (T). Avoid double interaction or FACT visit credit.
   Personal work follows the actor after a valid move. Organization and
   establishment offers keep their declared owner. A successor requires a
   fresh authorized interaction. Recheck session, visit, actor incarnation,
   room, reach, access, role and reservations on approach, selection and
   commitment. Missing, dead, silenced or replaced speakers cannot divert
   a choice. Empty pools must leave ordinary Talk available.

## One offer, one decision

- **Eligibility.** Extend `quest/definition_catalog.gd::prepare` and
  `quest/list_edits.gd` for indexed, validated social requirements with
  per-field provenance. Today `pool` takes already eligible list/entry
  pairs. QUEST filters by social group, giver restrictions (N any, M/F
  giver), applicable signed faction standing from `fact/standing.gd::standing`
  and actual CHAR level. Keep reception separate. Imported thresholds pass
  on `rep >= T or (T < 10 and level >= T)`. Support explicit minimum level,
  inclusive signed reputation bounds within −100…100 and declared OR.
  Level cannot bypass a reputation-only range. Apply mature and one-time
  exclusions before collapsing by quest ID. Retain all qualifying sources.
- **Settings.** Implement the independent CORE mature quest preference
  required by [QUEST-002 D03](../../design/systems/QUEST/QUEST-002.md).
  Use off as a documented, replaceable default unless already decided.
  Keep visual nudity independent. Wire the real Settings handler through
  `startup/startup_controller.gd` and its owners. Check application,
  rejection, failed persistence, retry and fresh-process relaunch.
  Recheck before acceptance. Leave active quests intact.
- **Selection.** Use RULE-003 for uniform draws without replacement in
  stable order. Within one request try each distinct candidate at most
  once. Only a classified, world-dependent generation failure before
  settlement and effects permits fallback. Inspect `quest/site_bindings.gd::generate`
  and distinguish genuine exhaustion from missing context, invalid data,
  ambiguous or committed work. Keep empty, exhausted, unavailable and
  recovery outcomes distinct. Support single-attempt policy and an opt-in
  eligible-only picker with safe titles and stable IDs. A picker choice
  requests generation. Any alternative requires explicit new input.
  Failure before settlement leaves the opportunity unspent. Duplicate
  requests reuse their attempt state or outcome while delivery is pending.
- **Settlement.** Trace `quest/runtime.gd::_resolve`, `_submit`,
  `_activate` and `_select_people`. Move necessary decisions ahead of
  display without publishing an active instance, starting clocks,
  transferring custody or installing active roles. Bind request, opportunity,
  provider, content ticket, quest, sites, people, terms, variant and
  answer IDs. Retry the same settled offer. Guard against forged offers
  at `quest/execution_ports.gd::context` and start admission. Preserve
  [guild initiations](../../../main_project/scripts/quest/EXECUTION.md#guild-initiations)
  and existing external sequencing. Never simulate an invitation.
- **Presentation.** `quest/message_text.gd::prepare` and
  `quest/message_delivery.gd::shown` currently assume an active quest.
  Support an offer identity before activation through the same validated
  localization, `ui/dungeon_message.gd` and `session/window_stack.gd`.
  Maintain authored prompt order, focus and explicit responses. Spend a
  stock opportunity for repeat display only after all required pages
  succeed. Failed display retries the same terms. The open window still
  allows acceptance or decline. Closing undecided ends stock availability
  without decline effects. Explicit deferral preserves terms for authorized
  recontact until expiry. Keep K's existing in-quest resume behavior distinct.
- **Commitment.** Revalidate the exact selection, eligibility, deadline
  and one-time history at the actual activation boundary, including any
  delay behind a modal gate. Return the owner's reason on failure. Never
  substitute a new quest, site or person. Commit the authorized QUEST-008
  start, giver and faction, bindings, clock and applicable per-character
  one-time fact together. Then notify once through the existing runner.
  A queued request, refusal, close or failed activation establishes no
  acceptance. Abandonment cannot erase genuine one-time acceptance.
  Test delayed completion, duplicate confirmation and lost acknowledgment.
  Preserve owner recovery without rerolling or repeating effects.

## Authored dialogue and lifetime

Follow `quest/runtime.gd::talk_topics`, `authorize_talk`,
`npc/talk_topics.gd::_news` and quest `_commit_end`. Deliver authored
offer, refusal, acceptance, information and outcome text through real
branches. Bind clues to instance and resource. Default reveal follows
successful display. Support explicit acknowledgment or declared action.
Apply knowledge and NPC-021 rumor rules. Retire applicable topics, links,
rumors and stale choices on decline, completion, failure or abandonment.
Preserve earned entries and discoveries. Only declared post-quest scope
can carry topics forward or reveal new ones.

Capture the outcome's authorized message context and intended questor
before teardown. After ordinary admission present one latest eligible
success or failure greeting, breaking ties by committed order. Leave older
ones for later conversations. Refusal or failed display leaves it pending.
A successful retry consumes only that greeting. Keep ordinary greetings
when none qualify.

Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and SAVE contracts
for [placed people](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people),
[Talk](../SAVE_NATIVE_OWNER_CONTRACT.md#ordinary-conversation) and
[QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
Support closed, settled NPC visit facts across real writer/reader loads,
including negative and spent checks and unvisited providers. Ordinary
Talk restores closed. Specify consumers, release and reconstruction for
pending offers and greetings. Exercise supported same-session reconstruction
separately. Keep `quest/runtime.gd::capture_blocked` effective for
unsupported active, historical and pending state. Refuse unsafe capture
without replacing the last good generation. Release temporary selections,
attempts and acknowledged work. No completed operation archive.

## DFU presentation and targeted checks

Before editing use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
In pinned DFU 1.1.1 under `Assets/Scripts/Game/`, trace `TalkManager`
from `GetBuildingList`, `TalkToStaticNPC`, `IsNpcOfferingQuest` and
`IsCastleNpcOfferingQuest` through `GetNPCQuestGreeting`. Check actual
child and castle predicates. In `DaggerfallTalkWindow` inspect
`SetTalkCategoryWork` (4,56,107×10), J, tone, O, question 7212 + tone,
8075–8078 and `SetRandomQuestor` (%pqn, %pqp). Trace
`DaggerfallQuestOfferWindow.GetQuest`, `QuestListsManager.GetSocialQuest`,
`DaggerfallQuestPopupWindow.OfferQuest_OnButtonClick`, no-work text 600
and castle behavior, `QuestMachine.CreateMessagePrompt`, BUTTONS.RCI and
QRC 1000–1009. Preserve owner identity, retained draws, distinct weighting,
successful-display spending and independent settings over DFU shortcuts.

Compare settled stock Work preview, referral, offer, decision and later
greeting against source measurements and available matching captures,
building on the [existing comparison](../evidence/IMP-030-2-TEXT-2026-12-26.md#rendered-comparison).
Check wording, fonts, spacing, wrapping, paging, mouse, keyboard, focus,
cues, timing, cancellation and return to Talk or play. Document differences
and unverified details. While QUEST prevents native saving, make that
limitation clear before acceptance using localized owner feedback.

- Use disposable saves and mod roots. Start with setup smoke and small
  DEV-014 owner cases. Pin seed, clock, provider, list and input.
  Check thresholds 9/10, signed −40…−10 edges,
  duplicate lists, mature and once exclusions, empty versus exhausted,
  recoverable then valid, blocked or ambiguous, picker, failed final page,
  close, decline, expiry, stale and duplicate work. Compare exact draws,
  bindings, current facts and releases. Race two offers for the same
  one-time quest. Exercise both outcome greetings, equal timestamps and
  failed display. Confirm a spent stock offer stays closed for that visit.
  Reopen an authored deferral that permits return on a later visit and
  compare the original terms.
- Extend [street](../../../main_project/tests/talk_cases.gd) and
  [shop](../../../main_project/tests/quest_play_cases.gd) with focused
  selectors. Start on the street or at the relevant occupied door.
  Test first referral before entry, crossing, refill, save/load and return.
  Compare retained positive and negative checks, including castle overlap.
  Prove actual travel and settlement changes reach the visit owner.
  Follow the [two-actor fixture](../tasks/IMP-030.md#conversation-fixture-and-handoff)
  with Lantern's two Éloi clerks in Gothway Garden. Compare distinct
  service, knowledge and quest identities. Change eligibility during one
  offer. Prove explicit rejection with unchanged committed state. Switch
  locale with a choice highlighted, including duplicate captions. Preserve
  focus, answer, variant and offer without new draws. Accept a valid job,
  retry the old callback, reopen, compare earned facts and play the follow-up.
  A trusted start of [Night Watch](../../../main_project/tests/fixtures/quest/watch.txt)
  alone cannot prove social selection.
- Batch related fixes before rerunning affected consumers. Use separate
  headless and rendered commands and fresh-process restores. No complete
  PH walkthrough, long creation chain or unrelated journey. These existing
  commands are starting points by impact. Add and record exact new selectors.
  Set `$street` and `$shop` to their respective compatible writer roots
  printed under `main_project/tests/.checks/` before invoking readers.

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

Before editing compare a visit index with repeated roster and list scans.
Measure matched inputs or reuse [compatible costs](../evidence/IMP-030-2-TEXT-2026-12-26.md#cost-comparison).
Separate sign construction, first and repeat referral, settlement, retry,
idle and release. Grow actors and entries independently. Inspect startup,
allocations and retained state at visit exit. No idle catalog scans.
If shipped DATA inventory changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
with all adapters, installed classic data, isolated cold cache, 32 zero
seed bytes, DATA opening clock and normal capture. Record the printed
[profile root](../PERFORMANCE_ENGINEERING.md#local-profiling) under
`main_project/tests/.runs/`. Reconcile deltas from 75 domains, 97
resources and 41,073 records. Repeat after corrections.

## Open gates

Leave journal, notebook and supported pending presentation restoration
to Increment 4. Keep board delivery separate. Preserve existing guild
services. [IMP-031](../tasks/IMP-031.md#approved-offer-and-reward-increments)
owns guild Get Quest, FACT-013, rewards and cross-owner consequences.
Leave IMP-036 opening, IMP-038 joint SAVE, IMP-053 recovery inspection
and IMP-056 authoring open. PH-25, comprehensive qualification, broad
regression, integration, corpus, stress, performance and platform sweeps
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings and repeat affected real consumer checks.**

- Extend [Talk authoring](../../../main_project/scripts/mod/README.md#configure-talk)
  and [quest packs](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
  with working examples. Exercise installed folder, ZIP and loose overrides
  through publication and live play. Vary roles, odds, visit refresh,
  referral selection, owner substitution, signed gates, picker, retry,
  deferral and expiry, translation, reveal and follow-up policy. Confirm
  intended differences and unchanged unrelated actors. Reopen a supported
  save with the same installed overrides. Keep previews pure.
- Check missing references, conflicting edits, malformed ranges and
  unsupported commands. Attribute errors to the responsible contributor
  after later edits. Show atomic rejection, repair, fresh publication,
  retained independent winners and stale-ticket rejection. Protect content
  locks and Luau/trusted boundaries. Keep IMP-050/051 executable gates open.
- Update owner contracts, author guide, task evidence, status and affected
  indexes. Run `& ./tools/validate_documentation_indexes.ps1` for navigation
  changes. Apply [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
  to the [ledger](../evidence/IMP-030-2-TEXT-2026-12-26.md#verification-ledger).
  Map acceptance to controlled, live, reused and unverified evidence. Report
  files, commands, build, fixtures, roots, expected and actual outcomes,
  costs, findings, repairs, limits and a short human route. Follow
  [cleanup policy](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
  for exact inactive task outputs only. Preserve evidence, unique inputs,
  user saves and historical runs. Leave changes uncommitted and acceptance
  to the user. Stop after Increment 3.
