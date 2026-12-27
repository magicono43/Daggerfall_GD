# IMP-062 Increment 2 · Political updates

Implement **only [IMP-062 Increment 2](../tasks/IMP-062.md#approved-political-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable data, focused maintained coverage,
owner and mod author documentation, evidence and a closing mod support
review with in-scope repairs.

## What the player should experience

Politics runs in an ordinary created character's game, including while
the player is elsewhere. Let time pass through a political boundary.
Ask **Any news?** in an affected town and hear about a real change of
ruler or war. The same event supplies an eligible regional notice.
A newly settled alliance or rivalry changes subsequent reception or
reputation propagation. A quest can explicitly check a political fact.
An existing job keeps its giver, terms, deadline and obligations through
succession unless its own authored branch changes them.

Save between war updates, return through Load Game and continue through
the next one. Both provinces agree on the phase, outcome and relationships.
A saved ruler keeps their name. Reading news, retrying delivery or loading
never creates another transition. Do not add an automatic quest, politics
menu, global announcement, forced war or guaranteed stock rumor.

## Authority and starting point

Recheck HEAD and local changes. [Increment 1](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#user-acceptance)
was accepted through `83d8b304`. It supplied live links, propagation,
province borders, declaration and peace, and standing v4. [IMP-014](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md)
and [IMP-032](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
supply TIME and standing. [IMP-030](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance)
supplies Talk and supported quest presentation. Script paths below start
at `main_project/scripts/`.

Deliver all five [FACT-007 acceptance criteria](../../design/systems/FACT/FACT-007.md#acceptance-criteria)
under [D01, D02 and A01](../../design/GAMEPLAY_DECISIONS.md#fact-007-interview-decisions).
Read the entire feature, [FACT-006](../../design/systems/FACT/FACT-006.md),
[task prerequisites and GAD-02/05/06](../tasks/IMP-062.md#prerequisites-and-proposed-integration)
and [approved GAD-01/03/04/10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
Keep proposal status distinct. Use FACT-004 for normalization and FACT-008
for the next handoff.

## Prepare live political state

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
with pinned DFU 1.1.1. Trace `PlayerEntity.Update`,
`RegionPowerAndConditionsUpdate`, `isFactionValidForRumorMill` and
`InitializeRegionData`, `FactionFile.ParseFactions`, `PersistentFactionData`
and `MacroHelper.GetLordNameForFaction`. Keep references read-only.
Document stock inputs, corrections, licensing and intentional differences.

- Extend [DATA-009](../../design/systems/DATA/DATA-009.md) through the
  [current adapter](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#political-inputs),
  `fact/catalog.gd::build` and `fact/propagation.gd::build`. Raw `power`,
  `flags`, `race` and `ruler` survive import but the live graph lacks
  these inputs. Publish validated policies and stable participant order
  from final winners. Distinguish omitted fields, explicit values and
  ineligible records. Map DFU province/group/subgroup eligibility and
  exceptions by validated identities. Preserve existing nonpolitical
  additions. Provide explicit mod participation and regional mappings.
- FACT owns live power, ruler identity, immunity, bonus, war progress and
  due positions. Keep political power separate from player reputation.
  Raw `ruler` is a title parameter. Honor fixed individual rulers, race,
  title and generated identity. Use [shared name inputs](../RANDOMNESS_CONTRACT.md#imp-027-shared-name-inputs)
  and check `data/name_banks.gd::compose` purpose restrictions. Retain
  meaningful old and new identities for the event. Never rename bound
  actors or previously assigned signs when a ruler changes.
- Use a dedicated FACT purpose through `rule/seed_derivation.gd`,
  `rule/session_randomness.gd` and `session/session_lifecycle.gd`.
  Bind the actual session owner. Ordinary draws are suspended at
  `fact/standing.gd::bind`. Provide a checked fresh-entry path for initial
  assignments and unwind failed entry. No startup simulation of DFU's
  twelve double passes. On load restore assigned facts and start fresh
  streams for future rolls. Preserve unrelated vectors. Apply
  [RULE-001](../../design/systems/RULE/RULE-001.md) and
  [RULE-003](../../design/systems/RULE/RULE-003.md). Draw once per
  eligible check even at 0 or 100 percent. Planning, UI and inspection
  consume no political draws.

## Settle every due instant

Use [TIME-004](../../design/systems/TIME/TIME-004.md) and the
[checked scheduler](../../../main_project/scripts/time/SCHEDULER.md#owner-declarations-and-checked-calls).
Trace `time/calendar_clock.gd::ordinary` and `activity`,
`time/due_work.gd::_process_pass`, `time/rest_activity.gd` and
`time/fast_travel.gd::_advance`. The sole qualified `magic-timed`
dispatcher in `magic/timed_calendar.gd` also serves the ordinary shortcut.
Include political deadlines even when nothing else is due. Keep FACT
authoritative. No parallel clock, minute scans, frame polling of factions
or required mutations on observer signals.

Use native [TIME-001](../../design/systems/TIME/TIME-001.md) calendar zero
as for [standing](../../../main_project/scripts/fact/STANDING.md#time-and-native-state).
Document this anchor versus DFU's classic-minute offset. Initialize at
the committed timestamp. Process `start < due <= actual end` chronologically
with checked arithmetic through the calendar limit. Preserve existing
spell, condition, object, drop, career, QUEST and FACT precedence,
including quest expiry before normalization. Preserve recruitment and
membership deadlines. Only reputation normalization has the LAW sentence
exception. Declare interacting precedence before activation. Reject cycles
and missing precedence. Resolve independent work in stable order.

1. **Every 7 days** run power once. Use a coherent input view and distinct
   outgoing relationships. Percent chance is
   `floor(parent/10) + floor(sum(allies)/10) + bonus − floor(sum(enemies)/10)`,
   bounded to 0–100 with absent parent zero. Success adds 1, failure
   subtracts 1. Clamp power to 1–100 and report actual change. Omit DFU's
   extra stronger-child increment.
2. **Every 38 days** run diplomacy, succession and war. At a tie use
   the committed power pass first. Never repeat drift. Deliver real
   alliance and rivalry starts, expiry and eligible declarations.
   Candidate choice and transition odds are open implementation details.
   Derive a documented, replaceable stock policy from DFU's filters,
   ancestry, power, bonus and common-link tests. Pin candidates, thresholds,
   stage order, conflict handling and draw order with numerical examples.
   Bound unsuccessful selection. Distinguish expected ineligibility from
   invalid required state. Test natural declaration through the policy.
3. Reuse [FACT-006 operations](../../../main_project/scripts/fact/STANDING.md#relationships),
   `fact/relationships.gd::transition`, distinct `common` counts and
   [WORLD border mappings](../../../main_project/content/faction_quest/PROVENANCE.md#province-borders).
   Keep source bits, both capacities, directional rivalry and atomic
   reciprocity. The public standing guard rejects calendar work while
   committing. Share checked internals through exact authorized dispatch.
   Preserve the external guard. No implied standing, LAW or combat change.
4. For each eligible nonimmune ruler, replacement chance is
   `clamp(100 − (70 + floor(bonus/3)), 0, 100)` percent. Commit the
   successor and uniform integer bonus 20–70 inclusive once.
5. Resolve each pre-existing war once by stable ID, including multiple
   wars sharing a province. Define deterministic shared-participant order.
   Declaration enters Beginning. The **next** pass advances to Ongoing.
   Only later passes offer a battle at 95 percent. A miss leaves war
   ongoing. For each side compute `S = power + floor(sum(allied power)/5)`
   before losses. Draw independent inclusive losses from 1 through
   `max(1, floor(opposing S/10))`. Subtract each own loss from stored
   power with the common clamp. Compare `max(0, S − own loss)`. Strictly
   more than twice the other wins. Equality continues. No winner bonus.
   Commit both participants, terminal fact and native peace together.
   Preserve independent rivalry. Keep compatibility cleanup opt-in.

Extend `next_due`, `due_current`, `apply_due`, `due_outcome` and
`release_due`. Use unique occurrence identities across same-time phases,
validate session, ticket, timestamp and revisions, and replan affected
heads. Stage participants and required publications before exposing results.
Handle budget continuation, interruption, stale work, failed acknowledgments
and ambiguous mutations without repeated draws or partial delivery.
Keep TIME's settlement hold through recovery. Release each receipt after
acceptance. Follow [state lifetime](../STATE_LIFETIME_POLICY.md) for
cursors, pending outcomes, subscriber retirement and consumer release.

## Reach real consumers and survive reload

**News.** Deliver committed succession, declaration and terminal facts
exactly once to [NPC-021](../../design/systems/NPC/NPC-021.md) with
stable occurrence, subjects, affected regions, time, variant inputs and
expiry. Keep routine power private unless content explicitly uses it.
One war fact can serve two regions and two channels. NPC owns eligibility,
selection and release. In `npc/talk_topics.gd::eligible` the `faction`
field restricts the speaker. Distinguish subjects from audience filters.
Use `_news`, `npc/conversation.gd::_commit` and `ui/talk_words.gd`.
Preserve scoped suppression, 50:1 quest versus ambient weights, allowance,
retained answers, repeat checks, quiet fallback and independent expiry.
Supply and test real NPC notice selection by stable location, order and
first variant. Retain a board's eligible notice until expiry, withdrawal
or supersession. A notice read never accepts work or advances time.
[Physical board delivery remains separate](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#remaining-integrations-and-authorization).
Do not turn a shop sign into a board or claim MOVE-023 activation.

Trace DFU `TalkManager.AddNonQuestRumor`, `RefreshRumorMill`,
`GetValidRumors`, `GetNewsOrRumors` and `GetNewsOrRumorsForBulletinBoard`.
Inspect text IDs 1480, 1407, 1479 and 1408, macros, flags and the
43,140 classic-minute lifetime. Document differences for approved
regional scope, both channels and exact expiry. Use localized replaceable
text. Follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [existing Talk measurements](../evidence/IMP-030-1-CONTEXT-2026-12-26.md#rendered-comparison).
Compare settled stock Any News at matching scale, wrapping, controls,
focus, cues, timing and dismissal. Separate authored fixture text from
stock evidence.

**QUEST.** Add narrow validated [authored conditions](../../../main_project/scripts/quest/DEFINITIONS.md#command-contracts)
for current state and a specifically recorded event. Follow
`quest/command_registry.gd`, `quest/runtime.gd::capability`,
`quest/execution_ports.gd::supports`, `quest/task_pass.gd::_condition`
and reconstruction. Validate references and permissions at admission and
use. Test an explicit response with existing operations and an untouched
job as control. Keep a required event until its actual consumers finish,
independent of spoken expiry. Avoid an all-time event log, quest mutations
inside FACT or a scan of every quest per faction.

**SAVE.** Version [base/standing](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing)
and affected NPC records. `fact/relationships.gd::restore` currently
accepts only Beginning. Extend preflight, capture revisions, CHAR/TIME
links, hydration and retirement. Validate policy identity, processed
boundaries, live power and rulers, reciprocal phase and sources,
branch-local IDs, required outcomes, live news and expiry. Keep regional
facts independent of the current visit. Restore without time passage,
reposting or reroll. Reject corrupt links before replacing play and
block unsettled capture. Preserve [ordinary Talk closure](../SAVE_NATIVE_OWNER_CONTRACT.md#ordinary-conversation)
and [native QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
No migration or hidden quest reset.

## Focused evidence

Before coding, compare indexed due heads and staged work with per-frame
scans and whole-graph copies. Take [matched measurements](../TARGETED_VERIFICATION.md#compare-costs)
on the current revision using [Increment 1 costs](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#cost-comparison)
as context. Recheck idle probes, cold publication, direct writes,
normalization, active save/load and release. Measure weekly, diplomatic
and tied passes, draw and edge counts, busy ticks, first and repeat news
queries, expiry and retained sizes. Compare 369/497 factions. The extra
128 are currently type 4. Include a separate growth case with participating
factions, shared wars and more listeners. Protect responsiveness and
ordering during catch-up. Isolate timings and report spikes.

Use maintained DEV-014 cases. Smoke-test publication and selectors first.
Use small graphs and deterministic entropy, clocks and IDs. Start just
before a boundary, already outdoors or at the occupied shop. **No full
PH walkthrough, long approach or real-time waiting.** Keep test shortcuts
in setup. Use normal created entry, installed DATA, TIME, RULE, FACT,
NPC, QUEST and SAVE paths with testing controls off in ordinary play.

- Stock [opening](../../../main_project/content/time/calendar.json) is
  405-01-04 at 13:30. From calendar zero the next diplomatic pass is
  405-01-07 at midnight, then power on 405-01-11. Use
  `12617337600000` ms (day 146034, a multiple of 266) for a tie.
  Compare one long advance with equivalent smaller advances under the
  same inputs. Check exact start, one ms before, exact end, pause, zero,
  reversed time and interruption.
  Vary registration order. Test dependency rejection and a real QUEST
  expiry/normalization tie. Use budget one and
  [LostDelivery](../../../main_project/tests/quest_time_cases.gd)
  to lose apply and release replies. Assert counts, state, no premature
  input or save, safe retry, no replay and eventual release.
- Extend [political cases](../../../main_project/tests/quest_politics_cases.gd).
  Stock Daggerfall 201 starts at 80 with immunity bit 16 and King
  Gothryd 364. Glenpoint 202 starts at 50 without immunity. They border,
  while Wayrest 207 needs the existing override to border 201. Test
  immunity, replacement extremes, threshold ±1, caps, shared and duplicate
  links, full capacity, absent references, war opportunity miss and peace.
  Parent power 80, ally total 39, enemy total 25 and bonus 41 give
  50 percent power success and 17 percent replacement if eligible.
  With powers 60/32 and allied totals 50/15, strengths are 70/35.
  Losses 2/1 leave 68/34, so continue. Losses 2/2 leave 68/33, so
  the first wins and stored powers are 58/30. Check reversed sides,
  equal remainders, floor at 1 and continuing independent rivalry.
- [Standing tests](../../../main_project/tests/quest_fact_cases.gd)
  currently jump the timestamp near `f.next_ms` and assume one dispatch.
  Initialize all due positions coherently. Preserve 112-day and
  lost-delivery assertions by targeting the intended occurrence. Isolate
  the original manual `-Politics` war/slot controls from simulated changes.
  Verify politics alone wakes ordinary time, one short loiter crosses
  a deadline and one short Fast Travel leg respects its actual endpoint.
- Extend the [Gothway Garden route](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#player-route-and-boundaries)
  and [Talk checks](../../../main_project/tests/talk_cases.gd). With
  fixed inputs get a genuine scheduled declaration. Check both affected
  regions and exclusion elsewhere. Select Talk (4), ask twice, compare
  the notice and close Talk. Save before quest activation and check a
  fresh reader while news is live. DFU's 43,140 minutes expire before
  the next 38-day update. Prove the declaration can disappear from news
  while the war continues. Also restore Ongoing and cross the next due
  update once. Check ruler continuity, outcome and peace. Exercise the
  accepted job separately while native saving is blocked. Reject invalid
  restore with live play preserved.

These PowerShell 7 commands are existing controls. Select by impact,
add focused selectors for the new paths and record the exact invocations.
Set `$writer` to the successful matching writer root under
`main_project/tests/.checks/`. Use independent headless and rendered
commands and separate-process restores. Batch repairs before repeating
the affected real route.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact-growth
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Politics
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Politics -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Politics -ReadRun $writer
```

For shipped DATA domain, resource or record count changes, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
from root. Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
under `main_project/tests/.runs/` with all adapters, installed classic data,
cold cache, DATA opening clock, 32 zero seed bytes and normal capture.
Reconcile each change from [75 domains, 97 resources and 41,117 records](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#stock-inventory)
against source before updating inventory. Repeat after corrections.

## Open gates

Leave [FACT-008](../../design/systems/FACT/FACT-008.md) conditions and
ECON/WORLD projection to Increment 3. Preserve the order for later
integration. Politics reads prior published bands and commits before
daily pricing. Supply committed power and war facts without duplicate
news. No invented prices or market pass. Actual consumption stays with
IMP-037, rewards with IMP-031, opening integration with IMP-036, joint
persistence with IMP-038, LAW with IMP-043/044 and executable mods with
IMP-050/051. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**.

## Finish with a mod support review

Run [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on the completed feature. Use disposable folder, ZIP and supported loose
overrides through real publication. Change eligible factions, immunity,
odds, candidate order, borders, name inputs, regional filters, localized
text and expiry. Follow a changed winner into a scheduled outcome, Talk,
notice, quest condition and reload. Check stable IDs under relabeling,
content locks and detached reads. Reject invalid ranges, missing targets
and unsafe scheduling without partial publication. Attribute a broken
reference to its contributor even after a later unrelated patch. Repair
through Retry, preserve the later winner and repeat affected checks.
Fix in-scope gaps and document limits and a working [author example](../../../main_project/scripts/mod/README.md#configure-talk).

Update the task, contracts, indexes and evidence using the
[prior ledger](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#verification-ledger)
and [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
Run `& ./tools/validate_documentation_indexes.ps1`. Apply
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) only to
eligible exact new roots. Report files, measured outcomes, failures,
evidence identities and paths, reuse limits, review findings and repairs,
a short human route and open gates. Leave changes uncommitted. Stop after
Increment 2 for user review. Parent and M3 remain open.
