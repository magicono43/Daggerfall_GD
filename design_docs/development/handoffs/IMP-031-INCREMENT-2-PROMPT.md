# IMP-031 Increment 2 · Quest rewards

Implement **only [IMP-031 Increment 2](../tasks/IMP-031.md#approved-offer-and-reward-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable playable content, owner
integration, UI, recovery, focused maintained tests, evidence, author
guidance and a final mod support review with repairs. Script paths below
start at `main_project/scripts/`.

## What a player can do

Complete the [settlement fixture](../tasks/IMP-031.md#settlement-fixture)
through an ordinary guild assignment. Use the one-time
[Blue Chalk](../../../main_project/content/faction_quest/BlueChalk.txt)
as the shipped example. Keep its ID, eligibility and exit objective.
Author a modest reward in its content, with suitable offer, objective
and ending text. Choose and document the amounts and useful item
profiles. Preserve unrewarded jobs unless their own content opts in.

1. Start with a created nonmember and save before asking for work.
   Follow the [Gothway Garden hall route](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#short-player-route).
   At noon, use **Get Quest** at the downstairs Mages Guild desk.
   Keep the default random draw. Enable Guild quest player selection
   in Settings to choose Blue Chalk directly. Preview, decline and
   acceptance alone pay nothing.
2. Accept, check **K** and leave through the actual hall door.
   On the success path settle, in order, carried gold, a signed
   issuer standing change and two distinct permanent item awards.
   With room for everything, see the actual results, use the items,
   inspect History and return to the released representative.
3. With room for the gold and first item only, see exactly what arrived,
   what remains owed, why and how to collect it. Keep this second item
   **required** for the example. Stay in closing with inventory and
   authorized claim controls usable. Free space, claim the same item,
   then see one success in History. No second payment, standing change
   or first item. Also deliver a playable authored post-quest claim
   through installed content.

Keep test controls out of this path. Use a separate authored repeat
case to prove a new run, independent of accepting another quest.
Avoid creating a repeatable gold source on every hall exit.

## Authority and boundaries

Recheck HEAD, working changes, task, roadmap, readiness and
[prerequisites](../tasks/IMP-031.md#prerequisites-and-proposed-integration).
The user accepted [resource owners](../evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance),
[journal and dialogue](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance),
[guild benefits](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance),
[merchant settlement](../evidence/IMP-037-4-SETTLEMENT-2026-12-27.md#user-acceptance)
and [guild offers](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#user-acceptance)
through `bf64aff9`. The accepted job already captures its faction
context and ends on a real crossing. The earlier absence of rewards
was an increment boundary.

Read [QUEST-019](../../design/systems/QUEST/QUEST-019.md) in full,
[D01–03](../../design/GAMEPLAY_DECISIONS.md#quest-019-interview-decisions),
[GAD-08](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards)
and GAD-02/09. Follow the [indexes](../../indexes/README.md) for
QUEST-006–011/016/018/020–023, ITEM-005/007–009/023, FACT-001–003/012–015,
DATA-003/012 and the affected RULE, ECON and UI contracts. Preserve
[committed time and outcomes](../../../main_project/scripts/quest/EXECUTION.md#committed-time-and-outcomes).
Architecture review proposals retain their recorded status.

## Author and execute a bundle

Extend `quest/command_registry.gd`, `quest/definition_parser.gd`,
`quest/definition_catalog.gd`, `quest/resource_spec.gd` and
[command contracts](../../../main_project/scripts/quest/DEFINITIONS.md#command-contracts)
as needed. Provide a bounded, versioned data format for a milestone or
outcome branch. Support multiple entries of the same type, explicit
order and dependencies, required closing work, optional post-quest
delivery, payment alternatives and authorized recipients. Validate
unique stable IDs, references, numeric bounds, quantities, compatible
item profiles, targets, prerequisites, dependency cycles, policy
overlaps and reachable providers. Reject contradictory or impossible
closing plans. A required unsupported action blocks the affected
definition before use. Preserve inspection of unsupported historical
scripts. Publish no executable prefix. Loading, inspection, offer
generation and journal reads cannot roll or grant rewards.

- Use [ending tasks](../../../main_project/scripts/quest/DEFINITIONS.md#end-and-follow-up-commands)
  and the existing task pass. Trace `quest/task_pass.gd::operation_id`,
  `_visit`, `_perform`, `begin_end`, `quest/runtime.gd::_resolve`,
  `_tick`, `deliver` and `_commit_end`. Extend the existing operation
  identity with the definition, character, instance, branch, task,
  actual run, command and stable entry identity. Bind callbacks to
  the current session and content. A retry preserves the run even if
  the first command is still pending. Only an authorized reset, fresh
  qualifying event or supported recurrence creates a new run.
- Give each entry independent progress. Record the exact assigned
  terms and owner result through required consumption. Process ready
  entries in authored order. If an item is pending, continue independent
  entries and wait on explicit dependents. Never roll back settled
  siblings or restart a whole branch. A whole-basket merchant commit
  would lose this behavior. Preserve authored insufficient-funds,
  late and failure paths. A technical fault never selects a penalty.
- Gate finalization before releasing sites, people, links or active
  resources. Preserve required suffixes, imported ending delays,
  deadline ordering and the occupied giver while required work waits.
  Close ordinary objectives. Keep required interactions reachable.
  A claim waiting for player input must sleep until relevant work
  arrives. Reevaluate revocable terms at intake and reconcile uncertain
  commits first. Avoid a deadlock when inventory, a modal, crossing,
  rest or travel currently owns input.
- Once required work is satisfied, publish one outcome, end notification
  and cleanup sequence. Transfer authorized deferred obligations to a
  surviving owner before teardown. Keep their custody and authorization
  independently of the released instance, room and speaker. No implicit
  expiry. Protect pending duties from abandonment, cleanup and release.

## Settle through the actual owners

**ITEM delivery.** Read [quest custody](../ITEM_COLLECTIONS_CONTRACT.md#quest-custody-in-imp-029)
and [admission](../ITEM_COLLECTIONS_CONTRACT.md#requests-planning-and-commitment).
`quest/execution_ports.gd::resource` currently requires bound items.
The existing `@quest:give` path in `item/quest_custody.gd::_apply`
constructs a linked grant or places evidence. Its bound profile rules
are narrow and a failed carried grant does not retain an ordinary
reward. Preserve grant, corpse, hand-in and permanent-conversion behavior.
Do not make unbound exact or gold declarations executable by accident.

Resolve each item selection once through validated ITEM construction
and the appropriate owned RNG. Before attempted delivery retain the
actual units, stable typed IDs, quantity, rolled state, condition,
material, knowledge, provenance and any other applicable item facts in
protected ITEM custody. No reroll, cloning on retry, anonymous floor
drop or invisible credit in carried inventory. Use checked admission,
revision and final access guards. Preserve exact quantities, weight,
stack behavior and resulting identity mappings. Never silently take
a subset. A blocked item remains identifiable, unspendable and protected
from ordinary transfer, expiry and quest cleanup. A permanent delivery
must be usable under normal item rules and survive cleanup. Later use,
sale or loss cannot reopen its claim.

**ECON money.** Implement actual credits and authored costs through
a scoped ECON request and ITEM's physical money, with
[tender and release](../ITEM_CAPACITY_TENDER_CONTRACT.md#committed-tender).
Trace `item/money.gd`, `session/native_local_provider.gd::money_quote`,
`econ/travel_fare.gd` and [merchant settlement](../evidence/IMP-037-4-SETTLEMENT-2026-12-27.md#owners-and-failure-boundaries).
The live player binding permits custody and tender. Existing quote
callbacks belong to travel. Supply explicit QUEST settlement authority
and separate operation cursors. No general mint permission, virtual inn
recipient, merchant practice, account edit or direct wallet write.

- Check units, bounds, recipient, admission, carried weight and exact
  covered amount. Honor declared gold-only versus accepted tender,
  ITEM-009 ordering, partial letter use, rates, fees and actual change supply
  where supported. No implied bank, wagon or merchant credit fallback.
  A blocked credit retains the exact outstanding payable. Take the
  unpaid branch only for insufficient funds and leave balances intact.
  A changed material cost needs fresh confirmation where applicable.
- Support authored fixed and ranged amounts and eligible generated gold.
  Use checked arithmetic, the owned QUEST draw and current approved
  level, power and regional inputs for the applicable profile. Document
  any translation of pinned `Questing/Item.cs::CreateGold`. No universal
  scaling. Connect `quest/guild_payable.gd` to the real reward owner.
  Today `guild_reward_current` is exercised by
  [controlled tests](../../../main_project/tests/membership_owner_cases.gd).
  Use the original issuing guild and current entitlement when first
  settling the payable, then freeze it. Follow
  [FACT-015](../../design/systems/FACT/FACT-015.md) and
  `fact/benefits.gd::adjusted`. Fighters rank 5 and generated base 100
  give 150. Preserve stock fixed-point rounding and the generated
  minimum of one. Stock fixed and ranged awards receive no automatic
  bonus. Require explicit stacking. Acknowledge after actual delivery.

**FACT standing and membership.** Read the [guild binding](../../../main_project/scripts/quest/EXECUTION.md#guild-decisions).
`state.faction` is the authorized consequence target. The speaker,
standing check and issuing guild can differ. Support issuer, bound
person's faction and explicit stable faction. Capture the actual ID
at the declared boundary. Never reselect after movement, resignation
or speaker loss. Keep jurisdiction and legacy current-region effects
unavailable pending LAW. Preserve their intended resolution timing.

Use `fact/standing.gd::change` and `acknowledge` through a scoped
authorized integration. Today the CORE provider owns the sequence.
Avoid collisions and never let content impersonate it. Apply signed
entries separately in order. Default to direct changes. Explicit
[propagation](../../../main_project/scripts/fact/STANDING.md#propagated-consequences)
binds policy and graph revision. Consume each actual clamped result,
including zero, before release. Preserve notification and live
eligibility updates. Two intentional entries may stack once each.

Respect [guild initiations](../../../main_project/scripts/quest/EXECUTION.md#guild-initiations)
and `fact/recruitment.gd::settle` before terminal publication.
Validate qualifying definition, guild, set, status and overlap with
authored effects. Reject ambiguous duplicate awards. A successful
authorized initiation grants missing membership once, preserving an
existing member's rank and dates. Check refusal, set loss, missed reply
and acknowledgement. Keep unsupported stock initiation scripts gated.
Never award by name, ordinary guild completion or an end listener.

## Recovery, claims and player feedback

Extend `quest/execution_ports.gd` decision, reconciliation, compatibility
and release paths. Currently generic noncommitted replies can become
uncertain and receipt handling assumes ITEM. Distinguish settled,
ordinary refusal, waiting for a claim, known technical rejection and
unknown commit. Verify the exact operation, scope and response.
On a lost reply recover the same owner result before considering
another write. A failed acknowledgement, observer or popup cannot
duplicate a grant or turn success into failure. Use `quest/recovery.gd`
for faults. Keep routine capacity waits out of fault recovery.

Expose honest committed amounts, actual changes, delivered quantities
and outstanding claims through `quest/message_delivery.gd`,
`quest/journal.gd` and `ui/journal_view.gd`. Include active work
without an existing journal line and History after cleanup. Give a
clear claim action or directions to its authorized recipient and
destination. Let players close the UI, make room and return. Follow
the journal's deferred dispatch pattern. Recheck authority, session,
operation, custody, access and capacity after gate release. Browsing,
searching, map return and dismissal never redeem a claim. An intentional
claim submitted twice delivers once. Preserve earned wording,
disclosure and timestamps.

Apply [state lifetime](../STATE_LIFETIME_POLICY.md). Keep only the
progress protecting an interrupted bundle and necessary outstanding
obligations. Release receipts after required consumers acknowledge,
then remove spent claims, indexes, handles and processing state.
Keep actual possessions, balances, standing, membership and earned
public history. No cumulative receipt log or replay from totals.

Extend [controlled reconstruction](../../../main_project/scripts/quest/EXECUTION.md#recovery-and-lifetime)
in `quest/reconstruction.gd`. Its task receipt checks currently know
give and deliver. Version and validate supported same-session captures
against current owner facts, definition signature, ticket, run, order,
dependencies, target, progress, item custody and claim authority.
Cover active, closing and independently retained terminal work. Reject
missing, duplicate, reordered, stale or inconsistent candidates before
mutation. Refuse unsafe in-flight captures. Invalidate old controls on
restore. Resume only outstanding work with no new draw.

Keep [native refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal),
`quest/runtime.gd::capture_blocked`, the `talk.work.save` warning
and the last good generation intact even after ending. Hand the partial
bundle and terminal claim fixtures to [IMP-038](../tasks/IMP-038.md)
for joint durable receipts and fresh-process quest resume. No migration
or native quest payload here.

## Match stock feedback

Before editing follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
In pinned DFU 1.1.1 trace [GetItem.Update](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/GetItem.cs) through
`youReceiveGoldPieces` (“You receive %s gold pieces.”) and
[GivePc.Update](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions/GivePc.cs) through silent, direct and reward container paths
including dismissal of QuestComplete 1004. Compare `PayMoney.Update`
and its two tender paths, `ChangeReputeWith`, `Quest.EndQuest`,
`FightersGuild.AlterReward` and `GuildManager.QuestMachine_OnQuestEnded`.
Preserve the approved differences above, including payment coverage,
explicit effects, exact pending custody and qualified initiation.
Do not import implicit success or failure reputation.

Use the [desk](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#dfu-comparison)
and [journal](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#dfu-comparison)
comparisons. Check settled stock renders at 1152×648 against available
references and source measurements. Capture success HUD, K while
blocked, K then N for History and the settled claim. Where DFU has
no claim equivalent, follow the established journal controls and record
the difference. Check replaceable localized text, clipping, scrolling,
mouse and keyboard, focus, transitions, cue order, dismissal and input
return separately. One notification per earned result.

## Targeted verification and costs

Use DEV-014 isolated profiles. Start with setup smoke, parser negatives
and small owner cases. Then exercise the real integrated route. Start
at or inside the hall with the created character. No full PH walkthrough.
Extend [guild_offer_cases.gd](../../../main_project/tests/guild_offer_cases.gd)
at `pick_and_finish` and `finish`. Separate real doorway activation
from today's unconditional success and giver release checks. Retain
those assertions for immediate delivery. Allow controlled inventory
setup for exact fit and one blocked item. Use real admission, inventory
changes, claims, journal, FACT and ECON.

- Compare exact balances, weight, item IDs and quantities, rolled state,
  standing, membership, objectives, giver and History before and after
  each step. Verify independent and dependent entries after a blocked
  one, lost access, later recovery, a second job at the released desk
  while deferred custody survives, and a distinct repeat within one
  instance. Check insufficient and exact funds, refusal, capped changes
  (99 then +5 and +5 yield +1 and 0), propagation, speaker loss,
  membership changes, timing, failure and abandonment. Exercise the
  Fighters bonus through QUEST and real payment with a rank change
  between assignment of the amount and retry. Compare fixed and
  ranged controls. A controlled starting membership is fine.
- Inject faults before and after owner commit, lost replies and failed
  acknowledgements. Test duplicate, wrong and retired operations,
  stale controls, reentrancy and reconstruction at the partial and
  terminal boundaries. Verify no extra payout, charge, draw, penalty,
  message or retained work. Reload a supported pre-offer save in a
  fresh process and prove refusal with live and ended quest facts.
- Before edits compare keyed wakeups with scanning sleeping work.
  Measure matched stock, Sorcerer and offers stages below before
  and after. Separate crossing, owner calls, first and repeat journal
  reads, capture and claim latency. Vary entry count, dependencies
  and outstanding claims separately. Track spikes, allocations and
  retained state through repeated settlement and release. Expect no
  idle polling or hidden journal rebuilds.

Use PowerShell 7 from repo root. These are existing starting points.
Add focused reward cases. Choose affected selectors, batch repairs
and rerun invalidated evidence only. Use independent headless and
rendered processes. Set `$hall` to the fresh Sorcerer writer directory
and `$offers` to the completed rendered offers reader with saved
preferences, both absolute under `main_project/tests/.checks/ph-crossing-<mode>-<id>`.
Keep `crossing.json`, `user/saves` and paired settings. Run recovery
and resource selectors separately from membership.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-pack
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership offers -ReadRun $hall
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Membership offers -ReadRun $hall
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership picker -ReadRun $offers
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership guild-mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest -Membership guild-mod
```

Follow [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Use isolated cold profiles, normal capture, all current adapters,
installed read-only classic data, DATA opening, 32 zero seed bytes
and fixed input. Run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
for baseline and changed shipped DATA. Reconcile deltas against source
and [75 domains, 97 resources, 41,140 records](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#costs-and-inventory)
including 652 faction-quest.inputs before updating inventory. Repeat
after corrections. Record `main_project/tests/.runs/launch-audit-headless-<id>`.

Document each reward verb's provider and limits. Leave broader dispatch
and the command table to Increment 3. Keep LAW with IMP-043/044,
travel actions with IMP-059 integration, specialist magic with
IMP-034/047/064 and custom providers with IMP-051. Keep IMP-036 opening
and IMP-038 joint restore open. PH-25, comprehensive qualification,
broad regression, integration, corpus, stress, performance and platform
sweeps and Windows debug/release export builds and qualification are
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Extend the [guild author example](../../../main_project/scripts/mod/README.md#guild-jobs)
and `install_mod` in the guild offer tests. That installer currently
derives Charter from Blue Chalk by text replacement. Keep its pagination,
translated title **The Sealed Charter** and refusal checks meaningful
when editing the source. Give Charter its own explicit reward policy.
Exercise actual folder and ZIP publication and a winning loose override.
Use Charter's distinct target through resignation, reordered and
deliberately stacked effects, changed payout,
a custom item, a deferred claim and replacement wording. Follow the
winner through the desk, owners, journal, cleanup, reconstruction and
claim. Check stable IDs, content locks, stale controls and layout.

Reject duplicate IDs, invalid amounts, cycles, broken targets, unsupported
handlers and conflicting guild effects without partial publication.
Attribute an earlier broken reference despite a later unrelated edit.
Repair through Retry, preserving the valid winner. Separate installed
coverage from controlled hooks. Fix in-scope defects, add regression
coverage and repeat affected checks.

Update IMP-031, contracts, author docs, progress and navigation. Run
`& ./tools/validate_documentation_indexes.ps1`. Map [task acceptance](../tasks/IMP-031.md#acceptance)
and all five QUEST-019 criteria to real, controlled, reused or open
evidence. Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
with the [guild](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#verification-ledger)
and [settlement](../evidence/IMP-037-4-SETTLEMENT-2026-12-27.md#verification-ledger)
ledgers. Record grouped results, commands, paths, build and content
identities, costs, freshness limits, repairs and gaps. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to
understood inactive outputs from this assignment. Report changed files,
evidence, remaining gates and a short player route. Leave changes
uncommitted. Stop for user review of Increment 2. Parent IMP-031
and M3 remain open.
