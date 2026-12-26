# IMP-032 Increment 2 · Membership

Implement **only [IMP-032 Increment 2](../tasks/IMP-032.md#approved-faction-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, data, localized UI, maintained focused checks,
owner and author contracts, evidence and a closing mod support review with repairs.

## What the player can do

A created character walks up to a real guild representative during opening
hours. They can be turned down, qualify, decline or confirm joining. On
return the same guild recognizes them. A due visit can change rank or end
membership. They can resign deliberately and apply again under current rules.
Crime guilds recruit through deeds, a delayed invitation and a successful
initiation. Show what happens in play, including why an attempt failed.

Connect ordinary **New Game and Load Game** sessions to locked DATA, CHAR,
MOVE, occupied rooms, FACT, TIME, QUEST, UI and supported SAVE. Pin an actual
stock Fighters or Mages Guild hall, doorway, representative and provider
from the installed data. Give a short reproducible player route. The stock
hall interaction must work with all fixture controls off. No debug menu,
automatic admission, stand-alone simulator or hard-coded test NPC.

## Baseline and authority

Recheck HEAD, local changes, [prerequisites and approved GADs](../tasks/IMP-032.md#prerequisites-and-proposed-integration)
and affected callers. IMP-006/009/014/016 are accepted within the
[M2 limits](../evidence/M2-ACCEPTANCE-2026-12-22.md). Use the delivered
[placed people](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance)
and [quest owners](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance).
The user accepted [Increment 1 through `ab3fc2b7`](../evidence/IMP-032-1-STANDING-2026-12-25.md#user-acceptance)
on December 25. Preserve [its limits](../evidence/IMP-032-1-STANDING-2026-12-25.md#remaining-work-and-acceptance).
IMP-030 requires the whole parent.

Read [FACT and its decisions](../../indexes/FACT.md), particularly
[provider identity](../../design/systems/FACT/FACT-009.md),
[joining and leaving](../../design/systems/FACT/FACT-010.md),
[rank rules](../../design/systems/FACT/FACT-011.md#stock-rank-requirements),
[recruitment](../../design/systems/FACT/FACT-012.md),
[restoration](../../design/systems/FACT/FACT-018.md) and
[GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication).
Script paths below start at `main_project/scripts/`.

## Resolve the right person and organization

- Trace `session/session_lifecycle.gd` and [the current queries](../../../main_project/scripts/fact/STANDING.md#creation-and-queries).
  `fact/standing.gd::qualify` returns a nonmember's highest passing row
  (−1 for none). `qualification_current` assumes nonmembership. Keep
  definition reads immutable. Let session FACT own actual memberships.
  Return earned rank, potential rank and admission separately. Resolve the
  active set from authorized CHAR and transformation state. Keep ordinary
  and vampire records independent. Test switching through a controlled
  provider until [MAGIC-028](../../design/systems/MAGIC/MAGIC-028.md) lands.
  Never accept the caller's preferred set or merge histories.
- Resolve stable provider, standing faction, guild, variant, group and set.
  Two halls of one organization share membership. A different valid
  variant returns its own nonmember context. Distinguish no provider from
  invalid or ambiguous mappings. Enumerate group matches deterministically.
  Stock permits one temple and one knightly order per set. Allow explicitly
  configured multiple memberships with independent ranks.
- Extend [FACT publication](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#fact-gameplay-publication)
  through `data/faction_guild_policy.gd` and `fact/catalog.gd::policy_error`.
  The current exact guild shape has group, variant, skills and rows.
  Preserve valid Increment 1 content. Define versioned defaults and explicit
  inheritance, validate final winners and cross-references before publication,
  and invalidate incompatible shipped caches. Keep classic aliases, deity
  and order translations in DATA. Pin Fighters 41, Mages 40, Thieves 42,
  Brotherhood 108 and contrasting temple aliases 82→21 and 92→26 as
  import examples. Record licensing, provenance and differences.
- Follow `move/world_interaction.gd` into `npc/placed_people.gd` request,
  offer and confirmation, [NPC-023](../../design/systems/NPC/NPC-023.md),
  `data/placed_policy.gd::service` and `econ/provider_access.gd::resolve`.
  Placed people have one participant consumer and QUEST binds it on demand.
  Preserve observing and replacing claims, mode handling and release.
  Route applications through a specifically authorized representative.
  Guild hours currently check a `qualified` flag. Permit eligible nonmembers
  to apply without forging flags or unlocking services. Preserve staffing,
  hours, restrictions, temple and spymaster exclusions. Test the Gothway
  shop, faction 510 and a lookalike clerk as negative cases. Respect
  [service discovery](../../design/systems/FACT/FACT-014.md) and keep
  secret routes hidden until authorized.

## Commit membership and rank

1. Check current committed standing ≥0 and two distinct permanent guild
   skills ≥22 and ≥4 for stock ordinary admission. Two high skills pass.
   Exercise below, equality and above. Reject repeated IDs, temporary
   boosts and live reaction as substitutes. Keep admission independent
   of promotion and secret guild initiation.
2. Scope offers to character, session, content ticket, set, exact actor,
   provider, target, terms and current membership instance. Recheck live
   reach, visibility, staffing, access, revisions, rank, policy, qualifications,
   cooldown and capacity on confirmation. Change each relevant fact between
   offer and use. Stale choices require fresh terms. Decline, dismissal and
   lost authority must release UI and gates without mutation.
3. Join once at rank 0. Set join and last-change dates to the committed
   TIME world day. An existing exact membership keeps its rank and dates.
   Report a conflicting variant intact. Require a separate confirmed
   resignation explaining lost access. Preserve standing, accepted quest
   bindings and settled effects unless explicitly changed through their
   owners. Stock has no extra cooldown. Test a configured boundary, fresh
   rejoin with new identity and dates, and an old resignation after rejoin.
4. Review the exact active membership on an authorized visit **before**
   new offers or benefits. Stock is due at `worldDay >= lastRankChangeDay + 28`.
   Test days 27 and 28, highest contiguous qualifying rank, multi-rank
   promotion and demotion. Only an actual rank change restarts the interval.
   Failing rank 0 expels ordinary members with cause. Thieves Guild and
   Dark Brotherhood retain rank 0. Missing inputs make review unavailable.
   Do not review on ordinary reads, ticks or load.
5. Publish one post-commit result with identity, cause, day and actual
   rank change. A fresh consumer must observe it. Retry an interrupted
   acknowledgement and an already committed award without repeating
   standing, rewards or feedback. Apply [state lifetime](../STATE_LIFETIME_POLICY.md)
   to every handoff. Keep scoped cursors, facts and outstanding deliveries.
   Release acknowledged work and retired scopes. No cumulative deed IDs,
   completed request logs or replay.

## Connect recruitment to the existing clock and quest runtime

- Accept authenticated, committed, player-attributed deeds with stable
  occurrence and outcome. LAW owns classification and penalties. Detection
  is irrelevant. Credit each qualifying success once per policy, respecting
  the deed owner's multi-item boundary. Reject attempts, duplicates,
  ordinary dungeon locks and monster deaths. Connect available producers.
  Use controlled owner inputs only for missing IMP-043/044 outcomes.
- Thieves Guild gains 1 per qualifying exterior lockpick, pickpocket or
  theft at threshold 10. Dark Brotherhood gains 5 per civilian murder or
  1 per watch kill at threshold 15. Test both routes. At first crossing
  schedule one invitation per character, guild and set for **4,320 game
  minutes later**. Further deeds cannot postpone or duplicate it.
- Inspect `magic/timed_calendar.gd`, `fact/standing.gd::apply_due` and
  `quest/runtime.gd::_eligible`. Preserve QUEST ordering, 112-day
  normalization, exact boundary and interruption behavior. Separate due
  work from presentation. Dispatch at equality outdoors when eligible,
  or on the next eligible outdoor arrival after indoor, busy or inactive
  set deferral. `time/fast_travel.gd::_finish` emits before releasing
  its gate. Wake after release, never at intermediate outdoor points.
  Test simultaneous invitations, rest, travel and interruption. Let QUEST
  order presentation. Avoid per-frame retries and blocked clock loops.
- Follow [QUEST-008](../../design/systems/QUEST/QUEST-008.md) and
  [runtime admission](../../../main_project/scripts/quest/EXECUTION.md#admission).
  `quest/runtime.gd::start` authenticates CORE's provider and sequences
  requests. `quest/execution_ports.gd::context` restricts start contexts.
  Add only the scoped initiation path. Bind invitation, activation request,
  exact definition and committed instance, character, guild, variant and
  original set. Pending admission is unfinished. Preserve identity through
  technical failure and retry only on readiness change or explicit recovery.
- Use [QUEST-019](../../design/systems/QUEST/QUEST-019.md) for reliable
  membership settlement. The optional observer in `quest/runtime.gd::_commit_end`
  alone cannot guarantee delivery. Handle immediate completion, deferred
  award and lost acknowledgement. Only authorized authored success grants
  rank 0 once. Preserve existing membership. Refusal or authored failure
  closes the stock opportunity. Neither resignation, reload, a namesake
  quest nor an old completion may reopen it or reset rank.
- Inspect the shipped [O0A0AL00](../../../main_project/content/faction_quest/Quests/O0A0AL00.txt)
  and [L0A01L00](../../../main_project/content/faction_quest/Quests/L0A01L00.txt)
  against [definition admission](../../../main_project/scripts/quest/DEFINITIONS.md#admission).
  Both contain unsupported instructions at planning time. Check
  `core.quests.capability` for `packs/dfu#quest-160` and `packs/dfu#quest-109`
  respectively and document the blocking commands. Exercise both paths
  with supported authored initiations through real DATA, QUEST and FACT,
  using an installed pack where needed. Keep
  incompatible stock starts recoverable. Do not execute prefixes, simulate
  completion or expand this into a general quest grammar rewrite. Report
  stock compatibility separately.

## Presentation and save boundaries

Before editing UI use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Trace pinned DFU from `PlayerActivate.StaticNPCClick` through
`DaggerfallGuildServicePopupWindow` setup, push, join and confirmation,
`Guild.UpdateRank`, concrete guild tokens, `PlayerEntity.TallyCrimeGuildRequirements`,
`HandleStartingCrimeGuildQuests` and `GuildManager.QuestMachine_OnQuestEnded`.
Keep FACT's inclusive deadline, committed delivery and bound award in
place of DFU's late check, early sent flag and name match. Compare
settled stock renders of the applicant menu, denial, confirmation,
welcome and rank feedback against source measurements and available
screenshots. Check GILD00I0.IMG / GILD01I0.IMG, 130×51 panel offset
(0,50), Join (5,5,120,7), Talk and service rows, Exit, localized wording,
shortcuts, focus, dismissal, click cues and timing. Follow the closest
pattern for confirmed resignation. Explain approved differences and keep
enhancements opt-in. Leave unavailable services closed. Do not copy
automatic temple benefits from the popup's push handler.

Preserve [the native boundary](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing)
through `session/native_local_provider.gd` and `save/capture_coordinator.gd`.
Extend required `base/standing` coherently for supported settled play. Prove
a fresh-process save/load and next visit retain identities, both sets,
ranks, dates, needed departure facts, cooldowns and recruitment state.
Cover partial points, a due invitation and a closed opportunity within
supported boundaries. Keep the minimum source cursors needed to reject
redelivery after loading. Close unconfirmed choices.
Validate dependencies, capacity, deadlines, claim identity and content on
a candidate before replacement. No pending UI, join, review, award or time
advance on restore. Reject corrupt or unsupported states explicitly and
preserve the prior generation and live session. Preserve QUEST refusal
precedence. Use controlled owner reconstruction for unfinished work beyond
native support. No silent loss, invented migration or joint restore claim.

Leave benefits, hall and reward entitlements and full FACT restore to
Increment 3. Keep IMP-030/031 dialogue, offers and general settlement,
IMP-037/046 services and pricing, IMP-043/044 legal integration, IMP-062
propagation and politics, IMP-036 opening and IMP-038 joint persistence open.
No parent or M3 acceptance here.

## Proportionate verification

Use [targeted verification](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and the [Increment 1 ledger](../evidence/IMP-032-1-STANDING-2026-12-25.md#verification-ledger).
Smoke-test setup and the actual provider first. Add small deterministic
owner, failure, retry and release checks. Then exercise the affected real
hall, revisit, recruitment and save paths in independent DEV-014 headless
and rendered runs as applicable. Start in or just outside the open hall,
near an outdoor arrival or a millisecond before a boundary. Prepare class,
permanent skills, standing and time through supported owners. **No full PH
walkthrough, repeated creator route or long approach.** Isolate failed
setup, batch fixes and repeat only affected checks.

Add and document focused membership selectors. These existing PowerShell 7
commands from repo root cover adjacent behavior. Select by changed path.
Set `$writer` to a fresh compatible standing writer's run directory.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact-growth
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -QuestSites -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest-stop -QuestSites -Standing
```

Before coding compare indexed visits and due work with scans and polling.
Use [prior costs](../evidence/IMP-032-1-STANDING-2026-12-25.md#cost-comparison)
where fresh. The 369/497 comparison grew factions only. Measure matched
first interaction, repeated reads, idle TIME, due dispatch and release,
then separately scale actual guilds and invitations. Protect ordered
delivery and avoid frame or catalog scans. For [publication](../PERFORMANCE_ENGINEERING.md#local-profiling)
use `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
before and after affected changes with all adapters, installed classic
data, isolated cold cache, 32 zero launch seed bytes, DATA opening clock
and normal capture. Reconcile inventory deltas and repeat after corrections.

PH-25, comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope defects and recheck the affected real consumers.**

- Extend [the author guide](../../../main_project/scripts/mod/README.md#attach-a-faction-to-a-clerk).
  Exercise an installed folder guild without a numeric alias, dependent
  ZIP and loose override. Prove provider remapping, independent variants,
  policy inheritance, distinct permanent skills, stable rank IDs, titles,
  ordered thresholds, admission and rank prerequisites, entry rank,
  selection rule, review interval, retention, resignation exceptions,
  cooldown and capacity. Change qualifying outcomes, weights, threshold,
  delay, delivery context, initiation and authored retry behavior through
  the live route. Preserve unaffected stock behavior.
- Reorder and relabel duplicate names. Reject conflicting providers,
  duplicate skills or ranks, invalid rows, cycles, missing dependencies,
  incompatible quests and stale tickets atomically. Break a reference in
  one package and patch another field later. Identify the responsible
  source, repair and retain the unrelated edit. Verify content locks,
  restore refusal and recovery. Respect restricted Luau and trusted
  GDScript boundaries. IMP-050/051 retain executable provider qualification.
- Update task progress, evidence, contracts, author examples and affected
  indexes. Run `& ./tools/validate_documentation_indexes.ps1` for navigation
  changes. Report findings, fixes, files, exact commands, roots, build,
  fixture identities, expected and observed outcomes, costs, reuse and
  invalidation limits, short human route and remaining gates. Distinguish
  real, controlled and unverified paths. [Clean only exact inactive task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve compact evidence and unique inputs. Leave historical runs,
  global inventories and user storage alone. Leave changes uncommitted
  and acceptance to the user.
