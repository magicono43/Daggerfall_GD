# IMP-030 Increment 1 · Conversation context

Implement **only [IMP-030 Increment 1](../tasks/IMP-030.md#approved-conversation-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, data, localized presentation, maintained focused
tests, owner and author contracts, evidence and a closing mod support review
with in-scope repairs.

## What the player can do

Start with a created character in ordinary **New Game or Load Game**.
In Gothway Garden, approach a pedestrian, Talk, ask “Where am I?” and
a question about a local subject, change tone, read the answer and say
goodbye. Talk to a second person and return to the first. Each remembers
what they know and any applicable refusal. A new conversation gets a fresh
answer allowance. The player can also choose Talk from a real service menu
without purchasing anything, starting a quest or repeating a guild benefit.

Make this work with fixture controls off. Ship a usable stock Talk window,
real questions and observable responses through the existing game owners.
Fixtures may prepare a short approach, actor context, clock or installed
pack. A context inspector or standalone conversation scene cannot finish
this assignment.

## Baseline and limits

Recheck HEAD, local changes, [task prerequisites and approved GADs](../tasks/IMP-030.md#prerequisites-and-proposed-integration)
and actual callers. The four contributions are accepted within their recorded limits.

- [IMP-007](../tasks/IMP-007.md#increment-4-acceptance-and-imp-008-handoff--2026-11-20)
  supplies structured text, localization and refresh. Production DATA-016
  macro integration remains open.
- [IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
  supplies civilian and placed identities, names, service roles and providers.
- [IMP-029](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance)
  supplies live quest participants, bindings, delivery and cleanup.
- On December 26 the user accepted [IMP-032 through `7eeaff85`](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance).
  Use real FACT reactions, guild visits and [service boundaries](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#remaining-gates).
  Talk is still unavailable there. Get Quest remains a separate service.

Read the [NPC index and decisions](../../indexes/NPC.md), especially
[NPC-017](../../design/systems/NPC/NPC-017.md), [NPC-018](../../design/systems/NPC/NPC-018.md),
[NPC-019](../../design/systems/NPC/NPC-019.md), [MOVE-023](../../design/systems/MOVE/MOVE-023.md)
and [UI-015](../../design/systems/UI/UI-015.md). Apply NPC-020–024 at
the context, disclosure, ownership and lifetime boundaries below.
Script paths start at `main_project/scripts/`.

## Bind the actual speaker

1. Follow `move/world_interaction.gd` into both NPC paths. Use one
   session-scoped NPC conversation owner in `session/session_lifecycle.gd`.
   Bind character, conversation, actor, live incarnation, area, region,
   settlement, building, original action, provider and applicable service
   and quest identity. Capture settled name, portrait, role and affiliation.
   Never identify by label, art, collider, list index or last click.
   Check reach, obstruction, current scope, dialogue capability, hostility
   and suppression on entry. Preserve configured Grab/Talk routing. Keep
   Info descriptive and Steal separate.
2. `npc/civilian_population.gd::interact` currently needs a participant.
   Integrate production Talk without displacing the other participant
   checks or inventing lawful, hostile or transformation facts. Use
   `subject` and the regional People affiliation. Hold the exact wandering
   actor while speaking even when unpaused. Release through the owner on
   failure, dismissal, invalidation and teardown. Never release a reused
   lease. Info cannot leave a hold or generate a greeting.
3. `npc/placed_people.gd::request` currently refuses ordinary non-hall
   interactions without a consumer. Preserve the single QUEST participant,
   `_offer`, `confirm` and [runtime routing](../../../main_project/scripts/quest/EXECUTION.md#execution-and-interaction).
   A replacing claim wins. Deliver observers once and continue the still
   valid ordinary route. An owner failure, pending picker or cancelled
   quest decision cannot fall through to another actor. Test a released
   claim, multiple candidates, stale selection and an unaffected lookalike.
4. Open direct Talk for dialogue-only people and a compact menu for mixed
   providers. Keep service-only and hidden routes scoped. Replace the Talk
   refusal in `npc/guild_visit.gd::_choose`. Revalidate the original speaker
   and staffing after modal release, before closing the provider context.
   Avoid a second membership visit, review, recharge or service dispatch.
   Back returns one valid layer. Stock service completion returns to play.
   A configured return to the menu must refresh choices and authority.
5. Use `session/window_stack.gd` and [CORE-016](../../design/systems/CORE/CORE-016.md).
   Pause by default. Support non-pausing dialogue without changing unrelated
   windows. Consume closing input. Tolerate minor motion after admission.
   Do not demand a fresh gameplay ray every frame under a modal. End with
   appropriate feedback on removal, death, departure, lost availability,
   hostility or suppression. Revalidate consequential requests. Release
   only owned gates, focus, callbacks and holds.

## Resolve reception and questions through their owners

- Use `fact/standing.gd::reaction` and [FACT-005](../../design/systems/FACT/FACT-005.md).
  Opening faction and greeting organization can differ. Count standing,
  biography, social standing and the applicable live modifier once. Keep
  missing required inputs distinct from an authorized absence. Hard refusal
  applies only while **below −20**. Generic bands start at 0, 10 and 30.
  For applicable faction greetings compare the relevant reputation with one
  uniform integer from −10 through 5 inclusive. Lower reputation refuses.
  Test equality and the adjacent boundaries.
- Keep a temporary faction refusal for that actor and governing context for one
  game day. Repeat attempts give the short response without another roll
  or extending expiry. Clear at equality or a relevant reputation or
  quest change, then reconsider current admission. An unrelated FACT
  revision, another speaker and reload cannot reset it. Honor only an
  explicit scoped quest refusal exception. After admission an applicable
  authored greeting precedes the ordinary greeting. Preserve suppression.
- Resolve answer score as `trunc(live Personality / 5) + question modifier + tone modifier`.
  Normal adds zero. Polite uses Etiquette and Blunt uses Streetwise.
  Add the corresponding group modifier and +5 on success or −10 on
  failure. Use live CHAR inputs and `rule/random_mapping.gd::percentile`
  under [RULE-001](../../design/systems/RULE/RULE-001.md). Retain **one
  skill result per linked tone per conversation** on first eligible use.
  Recompute each question's score. Compare against the actor's stable
  0–20 inclusive threshold T. Test below T, T through T+19, and T+20 up.
- Award one [CHAR-012](../../design/systems/CHAR/CHAR-012.md) use for
  **each committed eligible option** in a linked tone, including failed
  rolls, unfavorable answers and genuine permitted repeats. No award for
  Normal, disabled choices, navigation or replay. Inspect
  `char/actor_state.gd::perception_practice` for acknowledgement and release.
  Its sensing-only authorization cannot stand in for Talk. Bind a narrow
  CHAR request to the genuine option commitment. Recover a lost response
  without duplicating practice, allowance, discovery or feedback.
- Use [RULE-003](../../design/systems/RULE/RULE-003.md) and
  `rule/session_randomness.gd` for purpose-owned decisions. Never reseed
  shared randomness from presentation. Retain resolved decisions, including
  zero values. List assembly, previews, selection, redraw, locale changes
  and retries must draw nothing and commit nothing new.

## Make topics meaningful

- Build stable categories, topic and subject IDs from authorized general,
  local place/person, organization and quest context. Disambiguate duplicate
  captions with public facts only. Separate visibility, knowledge and
  willingness. Check region, quest exposure and expiry before specialist
  exceptions. Apply same-building, authorized spymaster and related
  organization rules. Otherwise retain the actor/topic draw from 1–20,
  known at or below `10 + knowledge modifier`. Reevaluate changed role,
  location or disclosure against the original draw. Reject stale subjects.
- Reset questions, selection, tone results and allowance on genuine new
  entry. Share **one useful Tell Me About or rumor answer** by default.
  Only a committed qualifying useful answer spends it. Unknown, unhelpful,
  refused, failed or exempt answers preserve it. Keep spymaster and
  same-building exemptions scoped. Where Am I uses current authorized
  location. Directions have their own rules.

Use the following as bounded, playable examples of context. Limit new
text to the stock responses needed to exercise these decisions.

- Exercise [NPC-020](../../design/systems/NPC/NPC-020.md) through real
  WORLD/LOC context. Include already here, indoor compass hint and the
  retained 35% outdoor mark decision. Choose uniformly among eligible
  regional service records and disclose only the authorized settlement.
  Trace `world/discovery.gd::disclosure` and the separate QUEST issuer.
  Validate the speaker, subject and exact
  destination before committing a grant. Check the actual map. No reveals
  on hover, wrong-location fallback or repeated progress.
- Connect Any News to eligible [NPC-021](../../design/systems/NPC/NPC-021.md)
  context. Retain the spoken result per conversation. Weight each eligible
  quest entry at 50 and each ambient entry at 1. Apply 75% suppression
  only to applicable flagged common rumors. Allow a no-news result.
  Keep board scope and ordering independent. Support [NPC-022](../../design/systems/NPC/NPC-022.md)
  authorized topic projections and [NPC-023](../../design/systems/NPC/NPC-023.md)
  actor versus establishment bindings. Use live exposed subjects where
  supported and bounded authored inputs for missing sources. Do not mine
  hidden quest state or turn a question into an offer. Record unimplemented
  board, clue and follow-up paths against their later text or quest work.

## Preserve settled facts

Apply [NPC-024](../../design/systems/NPC/NPC-024.md) and
[state lifetime](../STATE_LIFETIME_POLICY.md). Follow `save/capture_coordinator.gd`,
`npc/civilian_native.gd` and `npc/placed_native.gd` through capture,
validation, owner linking and activation. Preserve the
[civilian](../SAVE_NATIVE_OWNER_CONTRACT.md#outdoor-civilians),
[placed](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people) and
[quest](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal) guards.
Wait for a coherent supported boundary during a hold, picker or commitment.

Save current thresholds, knowledge, applicable refusal with expiry and
retained hint decisions for the lifetime of the underlying identities.
Keep practice, standing and discoveries with their owners. Retain valid
unloaded references. Release retired pedestrian state, expired facts and
acknowledged work. No completed action histories. A replacement inherits
nothing. Fail invalid required links before replacing the live session.
Load with ordinary Talk closed, no held speaker, selection, pause, greeting,
practice, discovery or RNG replay. A later Talk is a new conversation.

## Match the stock interaction

Before editing follow [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity). In pinned
DFU 1.1.1 under `Assets/Scripts/Game/` trace these paths with `tools/dfu_index.ps1`.

- Follow `PlayerActivate` mobile and static clicks, guild and merchant
  service popup Talk actions into `TalkManager`. Check `StartNewConversation`,
  `GetNPCGreetingRecord`, `GetGreetingIndex`, `GetClassicQuestionIndex`,
  `GetNPCKnowledgeAboutItem`, `GetReactionToPlayer_0_1_2`, `AssembleTopicLists`
  and the chosen answer branches. Pin short refusal 7205, generic 7206–7209,
  question, knowledge and tone tables with the actual commoner/merchant
  column order. Validate mappings beyond the stock five groups. Preserve
  approved differences in identity, RNG, stable knowledge and practice.
- Trace `UserInterfaceWindows/DaggerfallTalkWindow.cs` from push and setup
  through topic selection, explicit use, Goodbye and pop. Check TALK01I0.IMG
  through TALK03I0.IMG, TFAC00I0.RCI, FACES.CIF and INVE06/07I0.IMG.
  Verify approved access through `data/classic_access.gd`. Compare settled
  stock greeting, selected question, answer and refusal at matched scale.
  Check the 64×64 portrait at (119,65), tone controls, fonts, wrap, scrolling,
  cues, input, controller focus, timing and dismissal separately.
- Use `data/structured_text.gd` and `data/text_catalog.gd` for localized,
  replaceable output. Preserve speaker, topic, pending choice, scroll and
  focus by ID across language changes. Compare owner state and draw counts.
  Keep reference and classic inputs read-only. Document sources, licensing,
  approved differences, opt-ins and unverified details.

## Verify with short routes

Start outside beside a [pedestrian](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#try-the-streets)
or inside the occupied [shop](../evidence/IMP-032-1-STANDING-2026-12-25.md#player-route-and-boundaries)
or [hall](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#short-player-route).
No complete PH walkthrough, creator chain or long travel setup. Seed only
prerequisites. Use real aim, activation, modal controls and owner submissions.

1. Smoke-test setup and pin small deterministic vectors first. Extend
   [civilian](../../../main_project/tests/civilian_cases.gd), [placed](../../../main_project/tests/placed_cases.gd)
   and [quest standing](../../../main_project/tests/quest_fact_cases.gd) cases.
   Separate the controlled civilian callback and unavailable-provider
   assertions from actual Talk. Preserve rejection coverage. Add focused
   DEV-014 selectors for new behavior. Batch fixes.
2. In Gothway Garden (`packs/classic#place-04328`) use the Lantern shop
   at `placement-00003/building-0014`. Give `record-00661` and
   `packs/inn.staff#assistant` distinct knowledge and quest contexts.
   Compare A → B → A, entry retries, changed standing, exact refusal expiry,
   stale choice, unpause, retirement and close. Verify one held actor,
   one practice per eligible linked-tone option and unchanged siblings.
   Exercise hall Talk at noon with the Mages Guild quest representative
   `record-00230` at `placement-00009/building-0000`.
3. Verify outcomes headlessly, then independently in a rendered run.
   Use separate writer and fresh reader processes after closure. Compare
   restored facts, rejection on incompatible content and subsequent play.
   The commands below check adjacent behavior. Select affected cases
   from the repository root in PowerShell 7.
   Set `$street`, `$shop` and `$hall` to the corresponding compatible writer
   directories under `main_project/tests/.checks/`. Regenerate stale writers.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-inputs
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-reader -ReadRun $street
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $shop -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $hall -Membership visit
```

Before editing compare keyed speaker and topic lookups with rescanning.
Use [prior costs](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#cost-comparison)
only for matched work. Measure first and repeated openings, idle closed
and open, refresh, capture and restore. Separately grow actual actors and
subjects. Track latency, allocations, scans and draws. Avoid per-frame
catalog work. If shipped DATA inventory changes, follow
[profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) with
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
from root, all adapters, installed classic data, isolated cold cache,
32 zero launch seed bytes, DATA opening clock and normal capture. Reconcile
deltas from 75 domains, 97 resources and 41,073 records. Repeat after fixes.

## Leave later work open

Hand explicit context and stable question identities to Increment 2
(DATA-016 macros, QUEST-007 and full text and choices). Leave social
offers, acceptance and authored dialogue to Increment 3, journal and
restoration to Increment 4. Preserve the [later fixture](../tasks/IMP-030.md#conversation-fixture-and-handoff)
for valid and invalidated offers. Keep IMP-031 guild offers and rewards,
IMP-036 opening, IMP-038 joint native SAVE, IMP-053 recovery inspection,
later service, LAW and MAGIC providers open. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings and repeat affected real consumer checks.**

- Extend the [author guide](../../../main_project/scripts/mod/README.md#attach-a-faction-to-a-clerk).
  Trace stock, installed folder, ZIP and loose precedence through validation,
  atomic publication, content locks, owners, Talk and reload. Use disposable
  Lantern, Night.zip or NightStreets variants. Demonstrate non-pausing Talk,
  changed reaction or knowledge, allowance or practice, and localized topic
  changes through the same real controls. Check edited media and clipping.
- Reorder identical labels, add and retire subjects, change an affiliation
  and invalidate stale selections. Check malformed tables, missing required
  links, optional removal, unsupported policies and conflicts. Attribute a
  broken reference to its source after an unrelated later patch. Preserve
  valid edits on recovery. Respect script permissions and IMP-050/051 gates.
- Update task, owner contracts, readiness, evidence and affected indexes.
  Run `& ./tools/validate_documentation_indexes.ps1` for navigation changes.
  Apply [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
  to the [ledger](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#verification-ledger).
  Report files, commands, exact roots, build and fixture identities,
  expected and actual outcomes, findings, repairs, costs, limits and a
  short human route. Separate live, controlled, reused and unverified work.
  [Clean only exact inactive task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve evidence, unique inputs, user saves and historical runs.
  Leave changes uncommitted and acceptance to the user. Stop after Increment 1.
