# IMP-032 Increment 1 · Identity and standing

Implement **only [IMP-032 Increment 1](../tasks/IMP-032.md#approved-faction-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, data and author contracts, maintained focused
tests, evidence and a closing mod support review with in-scope repairs.

## What the player should experience

A created character enters an occupied shop and deals with a specific
person. A quest condition can test the issuing faction's standing or,
when explicitly authored, the current speaker's reaction. Those checks can
give different answers. A change to standing can alter the player's next
interaction. Leaving and returning preserves the person and the quest's
original authority. A lookalike clerk cannot acquire it.

Use the ordinary **New Game and Load Game** composition, locked DATA,
current CHAR, real placed people, MOVE interaction, QUEST execution and TIME.
A fixture may install a small authored pack, submit a trusted start, place
the player near the shop or prepare a clock just before a boundary.
Make the branch observable through existing interaction or Journal feedback.
All decisions and mutations must go through production owners and work
with fixture controls disabled. No automatic quest, debug menu, test-only
standings table or stand-alone simulator.

## Starting point and scope

Recheck HEAD, working changes and callers before editing. Planning baseline
`e73c5c6f`. [IMP-006](../tasks/IMP-006.md), [IMP-009](../tasks/IMP-009.md),
[IMP-014](../tasks/IMP-014.md) and [IMP-016](../tasks/IMP-016.md) are accepted
under their recorded limits and the [M2 decision](../evidence/M2-ACCEPTANCE-2026-12-22.md).
The user accepted [IMP-029 through `8370db61`](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance)
on December 25. Its [acceptance map](../evidence/IMP-029-3-DEATH-2026-12-24.md#acceptance-map)
covers live bindings, cleanup and controlled reconstruction. Faction
qualification is still open. IMP-030 depends on the whole of IMP-032.

Read [the task and approved GADs](../tasks/IMP-032.md#prerequisites-and-proposed-integration),
[GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication)
and the [FACT index and linked decisions](../../indexes/FACT.md).
Implement FACT-001/002/004/005 and the identity and **read-only** inputs
from FACT-009/010/011 described below. FACT-018 constrains restoration.
Use the pinned DFU sources via `tools/dfu_index.ps1` to verify mappings
and behavior. Record sources, licenses, corrections and deliberate
differences under PROJECT-DATA-D01. GDScript paths below are relative to
`main_project/scripts/`.

## Connect the owners

### 1. Publish stable identities and resolve affiliations

- Build on [DATA-009](../../design/systems/DATA/DATA-009.md),
  [the published source contract](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#identity-and-operations)
  and [provenance](../../../main_project/content/faction_quest/PROVENANCE.md).
  `data/faction_quest_inputs.gd` already checks mappings, parents, cycles
  and typed targets in `graph`, derives children and serves narrow
  `point_query` reads. Keep structural readiness distinct from FACT
  readiness. Validate gameplay semantics against final winners before
  `data/definition_registry.gd` publishes. Preserve the QUEST catalog,
  candidate rollback, ticket checks and cache invalidation. The v1 record
  has a closed schema. Provide a validated extension for new policy fields.
- Resolve exact stable definition keys, optional classic aliases, filtered
  multi-results, parent, children and ancestry. Rebuild deterministic
  indexes on publication. Preserve directed relationships without granting
  authority or propagating changes. Support additions without numeric IDs.
  Interpret source regions once in the adapter, including one-based values,
  absent fields and −1. Require exactly one **required** People or Court
  role per applicable region, with diagnostics for all conflicting sources.
  The shipped file has 366 factions and 44 each of People and Court.
  Check actual supported contexts before requiring a role everywhere.
  In Daggerfall, raw region 18 maps to People 518 and Court 595.
  Use these as import assertions only.
- Trace DFU `FactionFile`, `PlayerGPS.GetPeopleOfCurrentRegion`,
  `GetCourtOfCurrentRegion` and `TalkManager.GetStaticNPCFactionData`.
  Connect `data/classic_building_policy.gd`, `data/placed_policy.gd`,
  `npc/placed_people.gd` and `npc/civilian_population.gd::subject`.
  Classic unset palace and generic ruler/noble/knight cases use regional
  Court. Other unset placed actors and ordinary wandering civilians use
  regional People. Keep other explicit affiliations. Support authored
  exact, authorized building, regional and intentionally unaffiliated modes.
  A broken reference fails. Keep raw placement, service and ownership
  evidence intact.

### 2. Own character standing and direct changes

- Compose FACT through `session/session_lifecycle.gd`, including failure,
  replacement and teardown. Follow `session/m2_entry_provider.gd`,
  `char/created_player.gd::capture` and the [created-character handoff](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md#ownership-and-lifetime).
  On fresh entry initialize validated faction defaults once. Preserve
  custom-career reputation, `choices.origin.social`, `factions` and
  `modifiers.reaction_modifier` with their correct targets. Check
  `char/biography_evaluator.gd`, [biography rules](../../../main_project/scripts/char/CREATION_STARTING.md),
  DFU `PlayerEntity.AssignCharacter` and `BiogFile.ApplyPlayerEffect`.
  Keep additive effects distinct from last assignments. AE/AF stay inert.
  Preserve the intent of imported propagated effects for [IMP-062](../tasks/IMP-062.md).
  Do not silently reinterpret them as direct writes, lose them or apply
  the initiating amount twice. Document the staged boundary.
- Expose detached reads and authorized signed deltas. Restrict absolute
  sets to explicitly authorized owners. Check exact integer type, authority,
  target, scope and revision before mutation. Saturate safely to −100…100,
  even at integer extremes. Return target, previous, new and actual change.
  Distinguish neutral, unaffiliated and unavailable. Commit before one
  change notification. Valid zero changes settle silently. Keep legal
  standing, allies, parents, children and other characters unchanged.
- Use scoped operation identity and reconciliation for uncertain delivery.
  Preserve declared order and clamp each write. Verify +95 plus 10 gives
  +100 with +5 applied, then another +10 applies zero. Lower standing and
  retry the original consequence while delivery is outstanding. Return
  its original outcome without reapplying it. Release after required
  consumption and reject obsolete requests. QUEST retains its own progress
  under [QUEST-019](../../design/systems/QUEST/QUEST-019.md).

### 3. Separate speaker reaction, quest authority and guild qualification

- Follow `PersistentFactionData.GetParentGroupFaction` and
  `TalkManager.GetReactionToPlayer`. From the speaker walk upward,
  including self. Greeting organization stops at Group, Province or Temple.
  Opening reaction also accepts People, Court or Individual. Both fall
  back to root. Pin the stock Individual Gortwog (357, −10) under Orsinium
  (358, −5). The two lookups should differ.
- Return the applicable faction standing + biography reaction modifier +
  stored social-group standing + admitted live group modifiers, each once,
  without clamping the total to the standing range. Optional absence adds
  zero. Report missing required input. Rebuild live contributions through
  MAGIC and remove them on expiry. Where that provider is unavailable
  prove the contract with a controlled source and identify the open join.
  [NPC-018](../../design/systems/NPC/NPC-018.md) owns refusal below −20
  and greeting bands at 0, 10 and 30. Queries never open dialogue or roll.
- Trace `npc/placed_people.gd` (`quest_person`, `_offer`, `request` and
  `confirm`) through [QUEST admission](../../../main_project/scripts/quest/EXECUTION.md#admission),
  `quest/execution_ports.gd::context`, `quest/runtime.gd`,
  `quest/site_bindings.gd`, `quest/task_pass.gd` and
  `quest/reconstruction.gd`. Current requests compare integer faction
  IDs and admit a giverless zero. Preserve legacy callers while carrying
  validated stable targets through admission, pending work, follow-ups
  and reconstruction. Distinguish classic unset from explicit absence.
  Never infer a quest or service target from the speaker's current region,
  greeting organization or reaction. Revalidate the same authorization.
- Add the narrow typed [QUEST conditions](../../../main_project/scripts/quest/DEFINITIONS.md#command-contracts)
  needed for real consumption. Ordinary minimum checks use committed
  standing. Explicit reaction checks require the authorized speaker.
  With all other inputs zero, −25 plus a temporary +10 passes a −20
  reaction check and fails the same standing check. Verify expiry and
  recheck when the speaker or standing changes. Missing required support
  closes admission before the first effect. Preserve current item and death paths.
- Supply read-only provider, guild group, exact guild/variant, applicable
  membership set, standing target and rank qualification inputs. Distinguish
  no provider, valid nonmember and broken mapping. Keep temple/order
  variants and ordinary/vampire sets separate. Check DFU
  `GuildManager.GetGuildGroup` including shop 510 and `Guild.CalculateNewRank`.
  Use one defined guild and real CHAR permanent skills. Test below, equal
  and above standing 0 with distinct skills 22/4, then the next row
  10 and 23/5 in [FACT-011](../../design/systems/FACT/FACT-011.md#stock-rank-requirements).
  Duplicate skills and temporary boosts cannot qualify. Invalidate stale
  results. A qualifying row grants no membership, rank or service.

### 4. Normalize on committed TIME and protect saves

- [FACT-004](../../design/systems/FACT/FACT-004.md) uses global calendar
  boundaries every 112 game days, 161,280 minutes from the calendar origin.
  For each `previous < boundary <= current` move each eligible nonzero
  standing one point toward zero. Honor authored opt-outs. Preserve order
  with intervening effects. A LAW-authorized sentence consumes skipped
  boundaries without catch-up. The separate four-hour release interval
  follows ordinary rules under [LAW-015](../../design/systems/LAW/LAW-015.md).
  Use a controlled LAW authority for now. Reject spoofed exemptions.
- Inspect [TIME dispatch](../../../main_project/scripts/time/SCHEDULER.md),
  `time/calendar_clock.gd::bind_activities` and `ordinary`,
  `time/due_work.gd` and `magic/timed_calendar.gd`. The qualified
  continuous path expects one timed provider. A second registration can
  invalidate motion and restore. Include FACT in the actual due decision,
  including ordinary play's no-work shortcut, checked application, outcome
  reconciliation and release. Keep ownership with FACT. Document tie order
  and preserve existing QUEST deadlines. A post-commit listener alone can
  miss intermediate changes. No minute scans or frame-based normalization.
- Check exact arrival, departure from a boundary, split versus combined
  advances, interruption, failed acknowledgment, pause, backward adjustment,
  duplicate delivery and coherent reload. Use the committed endpoint.
  Compare ordinary play, real rest and a short real Fast Travel crossing
  with a prepared nearby boundary. For example, −2 becomes −1 then 0.
  Confirm that a zero value and an opted-out value emit no change.
- Specify owner, purpose, consumer and release point per [state lifetime](../STATE_LIFETIME_POLICY.md).
  Retain current standing, social inputs, boundary progress and only necessary
  unfinished work. Drop derived indexes on retirement. No action histories.
  Trace `save/capture_coordinator.gd`, `session/native_local_provider.gd`
  and [native guards](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
  Keep ordinary settled saves usable. Preserve changed facts and processed
  boundaries on supported round trips. Validate before replacement, rebuild
  derived reads and never reapply defaults, effects or notifications.
  Reject unsupported capture or incompatible required references explicitly,
  preserving the previous generation and live session. Keep controlled
  reconstruction distinct from native coverage. No migration or relaxation
  of QUEST guards.

## Focused checks and evidence

Start with publication, owner and rejection checks. Verify locked winners,
starting inputs, graph shape, clock, actor, branch and provider before
gameplay. Extend [the occupied shop](../../../main_project/tests/quest_play_cases.gd)
with a selectable short branch at Gothway Garden, `packs/classic#place-04328`,
`placement-00003/building-0014`. Use [InnStaff](../../../main_project/tests/fixtures/InnStaff/staff.json)
and [Dispatch](../../../main_project/tests/fixtures/quest/dispatch.txt) or
a companion quest. Give the two alike clerks distinct authority. For
example, bind an issuer at −1 and require at least 0. Start the second
faction at 0. Cross one nearby boundary in ordinary play and interact
again. Verify a changed response for the issuer, the unchanged second
faction, stale confirmation rejection, departure
and return. Also exercise rejected and committed direct writes through
the authenticated owner interface. Use a compatible writer or prepare
a fresh occupied start. No full PH walkthrough, repeated
creator course or long approach.

The current launchers exercise adjacent owners. From repo root,
select relevant checks and document new FACT selectors. For the reader set
`$writer` to the compatible occupied generation's run directory.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer -QuestResources
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer -QuestResources
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -QuestSites
```

Before edits compare viable scheduling and lookup designs. Measure
[stock publication](../PERFORMANCE_ENGINEERING.md#inspect-data-publication)
with `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Match full adapters, installed classic data, a fresh isolated cache, 32
zero seed bytes, DATA opening clock and normal capture with optional counters off. Reconcile
shipped inventory changes and repeat after corrections. Compare idle
due checks, point reads, first interaction and boundary work before and
after, plus separate growth with added factions and deeper ancestry.
Keep idle work independent of catalog size. Check startup and first-use
costs separately. Record counts, timing, outcomes, tradeoffs and risks.

Follow [targeted verification](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
Use [shop evidence](../evidence/IMP-029-2-RESOURCES-2026-12-24.md#evidence-reuse-and-remaining-gates)
and [the latest ledger](../evidence/IMP-029-3-DEATH-2026-12-24.md#evidence-ledger)
only where dependencies still match. Stop on failed setup, isolate faults,
batch fixes and rerun affected observations. Use disposable storage,
independent DEV-014 headless and rendered checks and separate processes
for affected native restores. For changed feedback follow
[Default UI fidelity](../../../AGENTS.md#default-ui-fidelity), trace DFU
`TalkManager` and the matching dialogue or quest message through dismissal,
then compare settled stock renders, wording, input, focus and cues.

Leave join/leave, promotion, expulsion and recruitment to Increment 2,
benefits and full FACT restoration to Increment 3. Keep IMP-030 dialogue
and social offers, IMP-031 reward bundles, IMP-037/046 services, IMP-043/044
legal integration, IMP-062 propagation and politics, IMP-036 opening and
IMP-038 joint persistence open. PH-25, comprehensive qualification, broad
regression, integration, corpus, stress, performance and platform sweeps
and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope defects and recheck the affected real consumers.**

- Extend [the author guide](../../../main_project/scripts/mod/README.md#connect-a-role-to-a-real-owner).
  Exercise a folder addition without a numeric alias, dependent ZIP and
  loose override. Trace a changed parent or affiliation, starting value,
  opt-out and guild threshold through publication to the actual shop,
  TIME and qualification results. Reorder and relabel duplicate names.
  Check stale tickets, content locks, live modifier release and load.
- Reject ambiguous mappings, conflicts, missing parents, cycles, wrong
  kinds and invalid policies atomically. Break a reference in one package
  and patch an unrelated field later. Identify the responsible source,
  distinguish a broken target, repair and preserve the valid edit.
  Respect restricted Luau and trusted GDScript boundaries. IMP-050/051
  retain executable provider qualification.
- Update task evidence, contracts, author examples and affected indexes.
  Run `& ./tools/validate_documentation_indexes.ps1` for navigation changes.
  Report files, findings, repairs, exact commands, roots, build and fixture
  identities, expected and observed results, reuse limits, a short human
  route and open gates. Separate real and controlled coverage.
  [Clean only exact inactive task-owned outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve compact evidence and unique inputs. Leave historical runs,
  global inventories and user storage alone. Leave changes uncommitted
  and all acceptance decisions to the user.
