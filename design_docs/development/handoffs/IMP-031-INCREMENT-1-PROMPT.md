# IMP-031 Increment 1 · Guild offers

Implement **only [IMP-031 Increment 1](../tasks/IMP-031.md#approved-offer-and-reward-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, playable content, settings, UI, owner
integration, focused maintained checks, evidence, author guidance
and a final mod support review with repairs. Script references start at
`main_project/scripts/`.

## What a player can do

Start with an ordinary created character. At noon enter the
[Gothway Garden Mages Guild](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#short-player-route)
through the lower +Z door. In Talk mode activate the quest representative.
After any due review or recharge, select **Get Quest** by mouse or **G**.
By default hear one eligible assignment. Decline, then make a fresh
request when permitted. With guild quest selection enabled in Settings,
see only available titles, choose one, read the offer and decide separately.
Back out without accepting. Get a useful response when no work qualifies.

On **Yes**, start that exact quest once. See the acceptance message,
read the objective with **K**, complete a short real objective through
existing gameplay and see the result in History with **K**, then **N**.
Check the occupied giver while working and after release. Keep ordinary
Talk, recruitment, service and quest turn-in behavior intact. Repeat the
request as a member to see the appropriate work. Use a supported save
from **before** acceptance for alternate paths. Explain the current
QUEST save restriction in the human check.

## Authority and delivered baseline

Recheck HEAD, local changes, roadmap, readiness and the
[task prerequisites and GADs](../tasks/IMP-031.md#prerequisites-and-proposed-integration).
The user has accepted [IMP-029](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance),
[IMP-030](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance),
[IMP-032](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
and [IMP-037](../evidence/IMP-037-4-SETTLEMENT-2026-12-27.md#user-acceptance)
through `b1376b30`. Settlement is available for later rewards.
This increment ends at genuine activation and preserved issuer context.
Use existing execution and ending behavior to prove the integration.

Read [QUEST-002](../../design/systems/QUEST/QUEST-002.md),
[FACT-013](../../design/systems/FACT/FACT-013.md), their
[QUEST decisions](../../design/GAMEPLAY_DECISIONS.md#quest-002-interview-decisions)
and [FACT decisions](../../design/GAMEPLAY_DECISIONS.md#fact-013-interview-decisions).
Apply GAD-02/08/09. Follow the [indexes](../../indexes/README.md)
for DATA-003/012, QUEST-001/004/008/020, FACT-001/002/005/009/011/014,
NPC-004/023 and MOVE-023. QUEST-019/021 define the later consumption
boundary. Architecture review proposals retain their recorded status.

## Connect the existing Get Quest route

1. Trace `npc/placed_people.gd::_visit` and `guild_current`,
   `npc/guild_visit.gd::begin`, `_choose` and `_service`.
   `data/faction_guild_policy.gd::label` maps roles 63, 851, 804, 807,
   240 and 846 to `quests`. `fact/benefits.gd::inspect` resolves
   overrides and defaults. Today the service reaches the generic
   quote handler and reports a technical failure. Provider registration
   excludes quests. Dispatch the **resolved authorized route** to QUEST.
   Preserve remapped desks, locks, staff hours, hall authorization,
   existing modal ownership, reach and post-dismissal recast.
2. Respect QUEST replace/observe reservations and any active questor
   even before a turn-in task is ready. Check both Talk and Grab,
   including conflicts with social work. A busy giver cannot yield a
   second job. Preserve unrelated services. Reuse the original visit
   on return where valid. No repeat rank review or recharge. Keep
   `npc/work_visit.gd` social referrals and visit odds, guild initiation
   and armor selection independent of Get Quest.
3. Use `fact/membership.gd::visit` for due FACT-011 review once.
   Read the [current membership](../../../main_project/scripts/fact/STANDING.md#membership-and-recruitment)
   and `fact/benefits.gd::current`. Bind the exact placed actor,
   establishment, provider, session, character, membership set and
   instance, transformation, guild, variant and policy ticket. Use
   the committed rank in `earned`. The `qualified` field projects a
   possible rank. Never substitute a neighboring chapter, holy order
   or inactive set.
4. Distinguish the speaker's affiliation, eligibility faction and
   authorized consequence target. Trace `fact/catalog.gd` provider
   mapping through hall aliases. Check the building faction for temples
   and knightly orders and group mapping elsewhere against pinned DFU.
   Resolve standing only for gates that need it. A valid unrestricted
   outsider needs no extra standing predicate. A missing required target
   cannot become neutral standing, faction zero or the nearest parent.
   Preserve the accepted target through later changes and reconstruction.
   Keep `quest/execution_ports.gd::authorized` strict for ordinary
   givers. A separate validated guild binding must survive even when
   the representative's faction differs from the guild's.

## Publish playable work and evaluate one pool

Check [static admission](../../../main_project/scripts/quest/DEFINITIONS.md#admission)
and [shipped provenance](../../../main_project/content/faction_quest/PROVENANCE.md).
The two historical lists are structural. The sole validated pinned demo
`packs/dfu#quest-001` supplies no playable guild pool. The shipped
[A Watchful Eye](../../../main_project/content/faction_quest/StreetWatch.txt)
is social work. Follow its publication pattern in
`data/faction_quest_inputs.gd` for a compact, original, replaceable
set of ordinary guild jobs using supported commands. Provide reachable
member and outsider work and a genuine choice between distinct titles
for a qualifying player. Use valid giver, offer and refusal messages,
an entry task, objective and a reachable ending. No promised payout,
forced start, guaranteed test desk, repurposed historical ID or one-off
hardcoded fallback. Keep unsupported scripts inspectable and unavailable.
Full catalog conversion is outside this increment.

Extend [faction and quest inputs](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#identity-and-operations),
`quest/list_edits.gd`, `quest/definition_catalog.gd` and resolved FACT
policy as needed. Validate linked references, dependencies, giver,
start mode, offer messages, reachable commands and one-time policy.
Preserve the distinction between structural inventory, validated
definitions and usable offers. Reject invalid required contributions
at the responsible source. Keep existing list-only author examples
working or update them with explicit valid contracts and regression
checks. In particular, the Lantern and Night pack tests already use
FightersGuild lists for structural edits and pooling. Distinguish that
evidence from ready-to-offer content. Never execute a prefix or skip
a broken required action.

- Map stock group and membership codes explicitly. Match N outsiders,
  M members and Holy Order members' general plus own deity rows
  (T/A/D/J/K/R/S/Z). Another deity's provider uses its nonmember
  audience. Keep P prospects separate. Social N/M/F gender and
  level-or-reputation logic do not apply.
- Import `minReq < 10` as rank and `>= 10` as standing. Both include
  equality. Imported N with zero is unrestricted for that audience
  even at rank −1. Use typed authored requirements, including standing
  5, actual rank and combinations with membership and recorded outcomes.
  Only a permitted rank gate uses max(applicable rank, actual CHAR
  level). Resolve variant before guild default. Stock enables Mages
  and knightly orders. Actual rank requires the exact membership.
- Use committed FACT standing, never reaction. Use QUEST-020 outcome
  IDs and explicit selectors for repeatable work, including
  `quest/runtime.gd::latest` by commit order. Distinguish an unmet
  predicate from a broken dependency. Exclude consumed one-time
  definitions and disallowed mature rows before deduplicating.
- Keep all eligible list and entry references for each stable definition
  ID. Reject duplicate targets within a resolved list. Across lists
  one qualifying definition gets one slot. Reuse the catalog's `pool`
  operation for eligible list and entry pairs. Use the same pool for both
  paths. Querying or displaying titles spends no draw. Draw uniformly
  in deterministic ID order through the QUEST stream for the default.
  A valid provider with an unknown pool or no matches gets no work.
  Report invalid authority, missing required inputs and generation
  failures separately. Expose explicit eligible, ineligible and failed
  results to callers. Preserve actionable diagnostics beyond the public text.
  Never silently substitute another job on failure.

## Keep selection, presentation and activation separate

Use the [social offer lifecycle](../../../main_project/scripts/quest/EXECUTION.md#social-decisions)
and `quest/social_offers.gd` for shared behavior. Its speaker, roster,
checks and work policy are specific to Talk. Give the guild route its
own validated claim. Reuse message preparation, site resolution,
journal and start machinery without inventing a second runtime.

1. Bind a picker to its window, visit, eligible IDs and qualifying
   source references. Recheck the chosen row before generating.
   Use public localized titles only. Duplicate names, translated order
   or refresh cannot change the addressed job. A click opens an offer.
   Neither browsing, canceling nor generating it accepts work.
2. Settle the selected definition, authorized issuer, source terms,
   people, sites, origin, message values and variant once. Keep identities
   distinct from active instances and social presentations. No speculative
   clocks, items, reservations, history or visible journal and map facts.
   Reuse settled terms across redraw, interruption and failed presentation.
   Apply NPC-023's one-shot rule at successful full display. Closing spends
   that opportunity. Respect explicit supported deferral and expiry.
   A new authorized request is distinct from replaying the same response.
3. Bind Yes and No to the exact completed presentation and consume once.
   On Yes recheck after modal release and again at actual activation,
   including waits or intervening calls. Check live provider, authority,
   reservations, set, membership, audience, rank, level, standing, outcome,
   content, settings, one-time history and originally qualifying source
   and bindings. No replacement draw or different issuer. Decline, lost
   eligibility, technical failure and obsolete callbacks leave no partial
   start. Return distinct unavailable, rejected, failed or committed
   outcomes with localized feedback and diagnostic detail for developers.
4. Follow `quest/runtime.gd` from `start` and `_submit` through
   `_activate` and `_finish`, `quest/execution_ports.gd::context`,
   `quest/message_delivery.gd` and `quest/task_pass.gd`. Reject forged
   external offer packets. Preserve the gate checks in `_eligible`.
   Release the deciding modal without losing the validated visit.
   Bind the settled resources instead of generating again. Stage and
   unwind failed attachment as one start. Publish instance, required
   logical bindings, clocks and once history before one notification.
   Run entry tasks on the existing eligible update. Retire competing
   offers for consumed definitions across channels. A failed observer
   or interrupted response cannot start a second quest. No automatic
   membership, rank, practice, standing or gold award follows acceptance.
5. Carry the authorized target through active state, tasks, terminal
   outcome and [supported reconstruction](../../../main_project/scripts/quest/EXECUTION.md#recovery-and-lifetime).
   Validate issuer, definition, policy, outcome and history in
   `quest/reconstruction.gd`. Preserve settled bindings across later
   resignation, promotion or standing changes. Revalidate a retained
   undecided offer on fresh interaction. Invalidate old controls.
   Follow [state lifetime](../STATE_LIFETIME_POLICY.md). Keep only
   useful current facts, scoped cursors and unfinished delivery.
   Release transient pools, claims and decisions on consumption, loss,
   expiry or retirement as appropriate. Release active giver occupancy
   on ending. No completed callback, roll or request history.

Preserve [native QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal)
and the previous good save. Extend `capture_blocked` and presentation
checks for unsupported guild state. Before Yes, show the existing
localized `talk.work.save` warning that accepting prevents saving even
after completion. Never drop a real outcome or once fact to make capture
succeed. Keep native active QUEST, durable history and joint reload
proof with IMP-038.

## Settings and DFU presentation

Add a separate boolean player preference for guild selection, default
off. Use `startup/startup_controller.gd`, `startup/settings_owner.gd`,
`startup/startup_shell.gd::show_npc_settings` and the live application
handler. Apply selection mode to the next request without rerolling
an existing offer. Reuse the live `quest/mature` default off for
eligibility including revalidation. Keep visual nudity and the social
`work_picker` policy independent.

Before editing apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
These are static leads from the pinned DFU 1.1.1 source and assets.

- Follow `DaggerfallGuildServicePopupWindow.GetQuest`,
  `QuestMachine.IsLastNPCClickedAnActiveQuestor`, guild rank and
  faction overrides, `QuestListsManager.GetGuildQuestPool` and
  `SelectQuest`. Preserve approved differences including independent
  mature gating, explicit faction resolution, distinct weighting and
  reliable stable-ID selection. DFU's generic nonmember returns faction
  zero. That supplies no authority for a missing target.
- Check `DialogShortcuts.txt` GuildsGetQuest G, `GameSettings.txt`
  “Guild quest player selection”, and the picker-only centered
  `gettingQuests1` and `gettingQuests2` prompt with %pcf. Dismiss
  before listing. Compare `DaggerfallListPickerWindow` PICK00I0.IMG,
  list at (26,27) sized 138×72, against `ui/dungeon_message.gd::_choices`
  and `ui/classic_list_picker.gd`. Check scroll, selection click,
  mouse and keyboard, Back, long titles, clipping and restored focus.
- Trace `DaggerfallQuestPopupWindow` and `OfferQuest`. Use classic
  TEXT.RSC 600 for no work where appropriate, with replaceable general
  guidance and no hidden jobs or thresholds. QRC 1000 offers, 1001
  refuses and 1002 acknowledges acceptance. Refusal returns to a valid
  guild menu. Acceptance feedback follows commitment and dismissal
  returns to play. Keep the warning and safe choice behavior.
- Compare settled stock renders of the menu, picker, decision and
  result at comparable scale against the pinned controls, resources and
  available images. Reuse [guild measurements](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#dfu-comparison-and-reproduction)
  and [offer measurements](../evidence/IMP-030-3-OFFERS-2026-12-26.md#rendered-comparison)
  at 1152 × 648. Verify cues, press versus release, pagination and
  dismissal timing separately. Document differences and missing references.

## Focused proof and cost

Start with setup, parse and small owner cases. Extend
[quest pack](../../../main_project/tests/quest_pack_cases.gd),
[quest play](../../../main_project/tests/quest_play_cases.gd),
[membership](../../../main_project/tests/membership_cases.gd) and
[benefit](../../../main_project/tests/benefit_cases.gd) checks where
affected. Replace the three G → technical expectations in the latter
two, preserving Talk, refill, menu, permission and stale visit coverage.
Use short disposable starts already at or inside the hall. **No complete
PH walkthrough.** Use fixtures to position or prepare prerequisites.
Drive real targeting, controls, FACT, QUEST, CHAR, RULE, journal and
SAVE boundaries. Separate controlled inputs from live provider evidence.

- Check imported N zero, 9/10 boundaries, equality, authored standing
  5, rank 2 at level 8 versus minimum 5 with and without substitution,
  wrong set, other deity, overlapping lists, valid/absent/broken
  outcomes, mature filtering, one-time history and empty pools.
  Compare exact eligible IDs between modes and deterministic draw
  bounds and state. No statistical sweep.
- Change membership or rank after display and before Yes. Also exercise
  a lost provider, reservation, changed standing or setting and a race
  after Yes before activation. Assert no instance, consumption, partial
  attachment, reward or journal leak. Retry a failed display, interrupt
  pagination, cancel, replay a stale picker and double-submit. A fresh
  eligible selection starts once. Force a binding failure and compare
  the same facts. Race two offers for one one-time quest, fail an
  observer after commitment and verify a new repeatable assignment
  gets its own instance.
- Reconstruct a supported settled offer and accepted quest through
  owner checks. Compare identity and target after membership loss.
  Reject inconsistent candidates without replacing live state.
  Use a fresh process to reload supported pre-offer membership and
  verify native refusal after acceptance and ending. Test both settings
  through the actual controls and owner, including rejected application,
  failed persistence, Retry Save and fresh-process relaunch. The current
  crossing reader copies settings only for its specific Work path.
  Extend the narrow fixture to preserve the saved preferences explicitly.
  Keep the settings file separate from the character save.
- Before editing compare indexing applicable rows at publication with
  scanning all definitions on each request. Measure stock publication
  and the Sorcerer writer and visit reader below. Match shared stages
  afterward. Separate first/repeat Get Quest, picker, acceptance,
  teardown, idle frames and save preflight. Vary eligible rows and
  overlapping lists at fixed input. Track resolved definitions, owner
  reads, draws, retained objects, allocations and spikes. Keep selection
  out of targeting and idle frames. Bind indexes to the content ticket
  and rebuild eligibility from current inputs on demand.

Use PowerShell 7 at repo root. These existing selectors are starting
points. Add focused guild-offer selectors and fixture identity tracking.
Choose affected groups, batch fixes and rerun only invalidated checks.
Use independent headless and rendered processes. Set `$hall` and
`$member` to the corresponding fresh absolute writer directories under
`main_project/tests/.checks/ph-crossing-<mode>-<id>`, preserving
`crossing.json`, `user/saves` and any required settings.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-pack
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership visit -ReadRun $hall
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Membership visit -Talk -ReadRun $hall
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership write
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership read -ReadRun $member
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -WorkCase policy
```

Follow [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Use cold isolated profiles, normal capture, current adapters, installed
read-only classic data, DATA opening, 32 zero seed bytes and fixed input.
Isolate timings. Run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
for the baseline and changed shipped DATA. Reconcile each delta against
source and [75 domains, 97 resources, 41,136 records](../evidence/IMP-037-3-QUOTES-2026-12-27.md#costs-and-inventory)
before updating inventory. Record `main_project/tests/.runs/launch-audit-headless-<id>`
and repeat after corrections.

Leave the [reward bundle](../tasks/IMP-031.md#settlement-fixture),
payment, claims and reputation mutations for Increment 2. Keep new
cross-owner actions and the command/provider table with Increment 3
and the named later gates. Preserve IMP-036 opening and IMP-038 joint
restore checks. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release export builds and qualification remain **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Extend the [quest pack example](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
and [guild service example](../../../main_project/scripts/mod/README.md#configure-guild-services-and-recovery).
Use installed folder and ZIP contributions and a winning loose override.
Exercise list addition, patch, removal and replacement in resolved
order. Demonstrate a custom variant overriding substitution, a typed
standing and outcome gate, distinct consequence target, overlapping
lists, changed title and replacement feedback through the real desk,
both selection paths, activation and supported reconstruction.
Check remapped service roles and fixed strings or leaked hidden titles.

Reject malformed thresholds, audiences, conflicting once flags,
unresolved targets and unsupported handlers without partial publication
or fallback. Attribute an earlier broken reference despite a later
unrelated edit. Repair through Retry, preserving the valid winner.
Verify content locks, diagnostics, changed winners, invalidated controls
and release. Distinguish installed data from controlled hooks and later
executable provider activation. Fix in-scope findings and repeat affected
checks.

Update IMP-031, affected contracts, author docs, progress and navigation.
Run `& ./tools/validate_documentation_indexes.ps1`. Map the first
[task criterion](../tasks/IMP-031.md#acceptance) and every QUEST-002 and
FACT-013 criterion to real, controlled, reused or open evidence.
Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
using the [guild](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#verification-ledger),
[social](../evidence/IMP-030-3-OFFERS-2026-12-26.md#verification-ledger)
and [journal](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#verification-ledger)
ledgers. Record grouped results, commands, paths, build and content
identities, costs, freshness limits, repairs and gaps. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to understood
inactive outputs from this assignment. Report changed files, evidence,
remaining gates and a short player route. Leave changes uncommitted.
Stop for user review of Increment 1. Parent IMP-031 and M3 remain open.
