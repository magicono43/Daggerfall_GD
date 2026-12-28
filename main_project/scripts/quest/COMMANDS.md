# QUEST command and provider inventory

[Definition forms](DEFINITIONS.md) · [Dispatch and recovery](EXECUTION.md) · [Pack example](../mod/README.md#the-sky-ledger)

The first 56 rows are the complete production declarations in registry order.
`quest-owner` checks their signatures and disjoint dispatch sets. The ID prefix
names the declaration provider. The host supplies all built-ins. Legacy
spellings are inspection or parser aliases only. The execution consumer is
QUEST TaskPass unless stated. Every row inherits the attribution, permission,
lifetime and verification rules below, including implicit requests.

| Declaration, role and ordered arguments | Owner and protocol | Authority or commit point and evidence |
| --- | --- | --- |
| `@quest:if-away@1 operation place task` | QUEST + WORLD • R | Set task on current nonmembership at execution, fail closed without a spatial view • Tutorial 1041 |
| `@quest:weather@1 condition place sky` | TIME + WORLD • R | Current outdoor membership, committed day and group • Sky |
| `@quest:cast@1 condition caster filter identifiers` | MAGIC • E | Player learned or item release after cleanup, all listed effects or one spell • Signal |
| `@quest:transport@1 operation place clock markers exception task task` | WORLD + MOVE • T | Locked Yes, current exterior settlement, declared marker order and spell price waiver only • Sky |
| `@quest:regional@1 condition area condition-kind phase subject` | FACT • R | Committed area or participant, issuer standing or current authorized conversation • Politics |
| `@quest:transition@1 condition area condition-kind phase subject` | FACT • F | First matching occurrence since activation • Politics |
| `@quest:power@1 condition participant power` | FACT • R | Committed area or participant, issuer standing or current authorized conversation • Politics |
| `@quest:political@1 condition participant political-event` | FACT • F | First matching occurrence since activation • Politics |
| `@quest:standing@1 condition minimum` | FACT • R | Committed area or participant, issuer standing or current authorized conversation • Politics |
| `@quest:reaction@1 condition minimum` | FACT • R | Committed area or participant, issuer standing or current authorized conversation • Politics |
| `@quest:set@1 operation symbol` | QUEST • L | Declared task or predicate, readable globals via dungeon flags • Execute |
| `@quest:clear@1 operation symbol` | QUEST • L | Declared task or predicate, readable globals via dungeon flags • Execute |
| `@quest:when@1 condition predicate` | QUEST • L | Declared task or predicate, readable globals via dungeon flags • Execute |
| `@quest:say@1 operation message` | QUEST + UI • P | Bound message, explicit response or authorized dismissal • Text |
| `@quest:notice@1 operation message` | QUEST + UI • P | Bound message, explicit response or authorized dismissal • Text |
| `@quest:prompt@1 operation message answers` | QUEST + UI • P | Bound message, explicit response or authorized dismissal • Text |
| `@quest:promptmulti@1 operation message answers` | QUEST + UI • P | Bound message, explicit response or authorized dismissal • Text |
| `@quest:start-clock@1 operation clock` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:stop-clock@1 operation clock` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:schedule@1 operation quest` | QUEST • Q | Validated child and optional outcome branches • Time |
| `@quest:hide@1 operation person` | NPC • W | Bound person, scoped restriction or authored position • Sites |
| `@quest:show@1 operation person` | NPC • W | Bound person, scoped restriction or authored position • Sites |
| `@quest:mute@1 operation person` | NPC • W | Bound person, scoped restriction or authored position • Sites |
| `@quest:unmute@1 operation person` | NPC • W | Bound person, scoped restriction or authored position • Sites |
| `@quest:move-person@1 operation person quantity` | NPC • W | Bound person, scoped restriction or authored position • Sites |
| `@quest:deliver@1 operation item person` | ITEM • I | Bound grant or handover to authorized person • Sites |
| `@quest:permanent@1 operation item` | ITEM • W | Bound object and disposition under declared policy • Sites |
| `@quest:forfeit@1 operation item` | ITEM • W | Bound object and disposition under declared policy • Sites |
| `@quest:used@1 condition item` | ITEM • E | Bound instance and matching custody transition • Sites |
| `@quest:recovered@1 condition item` | ITEM • E | Bound instance and matching custody transition • Sites |
| `@quest:dropped@1 condition item` | ITEM • E | Bound instance and matching custody transition • Sites |
| `@quest:carrying@1 condition item` | ITEM • R | Current custody or available eligible count • Execute |
| `@quest:reward@1 operation bundle` | QUEST • B | Ordered named bundle, see four verbs below • Rewards |
| `@quest:give@1 operation item` | ITEM • I | Bound grant or handover to authorized person • Sites |
| `@quest:clicked@1 condition person` | MOVE + NPC • E | Current scoped activation, actor, role, range and action • Sites |
| `@quest:present-type@1 condition place-kind place-type` | WORLD • R | Bound place or matching kind and type • Sites |
| `@quest:enter-type@1 condition place-kind place-type` | WORLD • E | Committed membership edge or eligible travel endpoint • Sites |
| `@quest:exit-type@1 condition place-kind place-type` | WORLD • E | Committed membership edge or eligible travel endpoint • Sites |
| `@quest:present@1 condition place` | WORLD • R | Bound place or matching kind and type • Sites |
| `@quest:enter@1 condition place` | WORLD • E | Committed membership edge or eligible travel endpoint • Sites |
| `@quest:exit@1 condition place` | WORLD • E | Committed membership edge or eligible travel endpoint • Sites |
| `@quest:reveal@1 operation place` | WORLD • W | Declared discovery level and source, retain permanent knowledge • Sites |
| `@quest:has-item@1 condition exact quantity` | ITEM • R | Current custody or available eligible count • Execute |
| `@quest:has-category@1 condition category quantity` | ITEM • R | Current custody or available eligible count • Execute |
| `@quest:restart-clock@1 operation clock` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:before@1 condition clock` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:expired@1 condition clock` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:window@1 condition minute minute` | QUEST + TIME • L | Committed instant, declared clock or local minutes • Time |
| `@quest:write@1 operation flag` | QUEST • L | Declared story flag or latest ended definition status • Time |
| `@quest:unset@1 operation flag` | QUEST • L | Declared story flag or latest ended definition status • Time |
| `@quest:latest@1 condition quest status` | QUEST • L | Declared story flag or latest ended definition status • Time |
| `@quest:link@1 operation quest policy branch branch branch` | QUEST • Q | Validated child and optional outcome branches • Time |
| `@quest:follow@1 operation quest branch` | QUEST • Q | Validated child and optional outcome branches • Time |
| `@quest:journal@1 operation message` | QUEST • L | Earn formatted text once per operation • Text |
| `@quest:end@1 operation` | QUEST • Q | Latch outcome then require closing and cleanup • Time |
| `@quest:fail@1 operation` | QUEST • Q | Latch outcome then require closing and cleanup • Time |
| reward-v1 gold player fixed/ranged/generated amount [high] | ECON + ITEM • B | Admitted assignment, purse credit • Rewards |
| reward-v1 pay issuer price coins/tender fees | ECON + ITEM • B | Explicit payment consent, funds and fee settlement • Rewards |
| reward-v1 standing issuer/person/faction signed-delta [direct/dfu] | FACT • B | Resolved actor attribution, authorized standing change • Rewards |
| reward-v1 item player profile quantity materials [post] | ITEM • B | Exact construction and insertion or retained delivery claim • Rewards |
| implicit v1 issuer, affiliation, guild outcome, pool, start | NPC + FACT + QUEST • Q | Authorized giver and current terms at selection and acceptance • Offers |
| implicit v1 site tiers, placement and deadline | WORLD + LOC + TIME + RNG • Q | Resolve from issuer and travel inputs, commit assignment on activation • Sites |
| implicit v1 random variants, terms and generation | CORE RNG • Q | Scoped consumer and purpose, retain assigned result only • Rewards |
| implicit v1 people, replacements and service constraints | NPC + LOC • W | Validated slot and occupant reservations, release on disposition • Sites |
| implicit v1 foe, placement and death | AI + LOC + CHAR • E | Bound identity, valid placement and authoritative defeat only • Sites |
| implicit v1 item use, disappearance, loss and ending | ITEM • W | Current custody and loss policy, settle disposition before release • Sites |
| implicit v1 cleanup members, item, site | NPC + ITEM + WORLD • W | Ended ownership, scoped releases, retain failed cleanup only • Recovery |
| implicit v1 site objective on ordinary journey | TIME + WORLD + MOVE • E | Player travel terms, calendar, actual endpoint, interruption • Sky |
| implicit v1 message, journal, map, recovery, HUD | UI + AV • P | Read-only projection and scoped input to QUEST • Text |
| implicit v1 capture and restore | SAVE + QUEST • Q | [Native quest facts](EXECUTION.md#native-quest-facts), linked restoration and eligible continuation • Recovery |
| unavailable training / free price | CHAR, IMP-046 | Choose, check actual time, fatigue, practice, cooldown, deadlines, retry and waiver |
| unavailable crime / legal standing | LAW, IMP-043/044 | Require jurisdiction, attribution and confirmed consequences |
| unavailable general attack, encounter or lock write | combat, encounter, lock owners | Require target, ownership, interruption and retry tests |
| unavailable scripted cast or specialist magic | MAGIC, IMP-034/047/064 | Require paid or expressly exempt owner delivery and release tests |
| unavailable weather mutation or wider transfer | TIME, WORLD, MOVE, IMP-059 | Require climate or destination authority and recovery tests |
| unavailable campaign or executable extensions | IMP-036/050/051 | Require trusted registration, lifecycle, permissions and version tests |

## Protocols shared by the rows

Only final DATA bindings with a supported version and handler may run.
There is no implicit override, fee exemption, arbitrary code execution or
owner impersonation. Player means the session character. Person, place,
item, foe, flag and child are resolved symbols under the definition.
Current facts belong to the listed owners. QUEST owns the active instance,
definition and signature, task, run and ordinal. Current session, content,
generation, ticket and receipt checks are specific to the owner interface.
A row without a supported provider has no dispatch, retry or SAVE data.

- **L** applies or tests local state in order. False is a nonmatch. Clock
  work uses committed calendar time. Keep current flags, History and live cursors.
- **R** samples the named owner's committed projection at evaluation. No
  remote initialization. Failed required reads suspend for revalidation.
- **E** accepts only the current owner edge. Keep a pending claim through
  consumption then clear it. Release subscriptions at drop, end or retirement.
  **F** keeps an earned predicate until its instance ends.
- **W** commits only on owner confirmation. Keep the scoped fact while
  needed. **I** also holds exact transfer receipts through the suffix.
  Retry known noncommit after eligibility. Check uncertain work only
  where owner reconciliation exists. Preserve unresolved holds otherwise.
- **P** presents a validated projection. Keep unanswered prompts through
  authorized resolution. No owner write from a button callback.
- **Q** queues or latches scoped work. Reject invalid admission without
  history. Commit through the responsible owner and release on consumption.
- **B** executes ordered reward entries with declared dependencies. Retain
  assigned terms, unpaid decisions, claim or outstanding receipt only.
  Retry or Check that entry, never replay settled siblings.
- **T** binds the active prompt branch, site clock, actual issuer town,
  target, host, content and crossing. Pending waits for eligible resume.
  Published placement selects success, safe refusal selects the alternative.
  Technical rejection permits Retry. Unknown outcome requires Check against
  the original WORLD answer. Consume the answer after correlation.

[IMP-038](../../../design_docs/development/evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)
supports native continuation of active and ended quests within the
[owner boundaries](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
Controlled `quest-execution-9` remains a separate same-session check.
The evidence names identify focused examples. Any unexercised success, refusal or interruption
remains open at the relevant owner and comprehensive IMP-031 checkpoint.

## Evidence key

- Sky and Signal use [actions](../../../design_docs/development/evidence/IMP-031-3-ACTIONS-2026-12-27.md).
- Offers and Rewards use [desk](../../../design_docs/development/evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md)
  and [settlement](../../../design_docs/development/evidence/IMP-031-2-REWARDS-2026-12-27.md).
- Sites and Recovery use [sites](../../../design_docs/development/evidence/IMP-029-1-SITES-2026-12-24.md)
  and [recovery](../../../design_docs/development/evidence/IMP-028-4-QUEST-2026-12-24.md).
- Text uses [messages](../../../design_docs/development/evidence/IMP-030-2-TEXT-2026-12-26.md).
  Execute, Time and Politics refer to the focused `quest-execute`, `quest-time`
  and `quest-fact` fixtures and their respective open parent checks.
