# IMP-037 Increment 4 · Settlement

Implement **only [IMP-037 Increment 4](../tasks/IMP-037.md#approved-trade-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, DATA, playable UI, recovery, persistence,
focused maintained tests, evidence, author guidance and a final mod
support review with repairs. Script paths below start at `main_project/scripts/`.

## What a player can do

Complete the [existing store visit](../evidence/IMP-037-3-QUOTES-2026-12-27.md#try-the-store)
with an ordinary created character. In Gothway Garden enter First Class
Supply Store from the east between 06:00 and 22:59 outside Sun's Rest.
Use **2** and click a tall shelf. Use **S** to select part of a stack
(oil when stocked) and a second affordable light item. Press and release
**B**, inspect Details, back out, edit and review again. **Yes** pays
the accepted price and delivers the exact goods. See the depleted stock,
empty selection and new funds immediately. Use what you bought.

Grab or Talk to Uthywyr Ashford, choose Sell, select an eligible unequipped
weapon and use **L**. Receive the agreed proceeds. If gold won't fit,
review and accept a physical letter, inspect it and spend it on a later
purchase. Close trade, save, quit, load and revisit the same shop.
Goods, money, remaining stock and Mercantile practice must agree.
Cover the existing combined and guild routes too. Normal play needs
no test receiver, grant, debug menu or fixture.

## Authority and starting point

Recheck HEAD and local changes, task, roadmap, readiness and
[prerequisites and GADs](../tasks/IMP-037.md#prerequisites-and-proposed-integration).
Apply GAD-02/05/11 and [GAD-08](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards).
The user accepted [ITEM](../evidence/IMP-017-ACCEPTANCE-2026-11-28.md),
[placed interaction](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance),
[guild benefits](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance),
[regional projection](../evidence/IMP-062-3-REGIONS-2026-12-26.md#user-acceptance),
[initial state](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance),
[merchant access and stock](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#user-acceptance)
and [quotes and live markets](../evidence/IMP-037-3-QUOTES-2026-12-27.md#user-acceptance)
through `e2f0fb19`. [Physical gold](../evidence/PH-14-G1-2026-12-05.md)
has controlled coordinator evidence. Prove live merchant settlement here.

Read [ECON-004](../../design/systems/ECON/ECON-004.md),
[ECON-005](../../design/systems/ECON/ECON-005.md), their D01–03
[decisions](../../design/GAMEPLAY_DECISIONS.md#econ-004-interview-decisions)
and the [quote contract](../ECON_QUOTE_CONTRACT.md). Follow the task
specs and [indexes](../../indexes/README.md) for affected rules in
ECON-001–003, ITEM-001/005–009/021, RULE-004/021/022, CHAR-011/012,
UI-005/015/017, FACT-014, NPC-004 and MOVE-020/022/023.

## Turn Yes into one exchange

Trace `world/local_session.gd`, `ui/inventory_input.gd`,
`ui/inventory_view.gd::trade_review` and `trade_reply` into
`econ/merchant.gd::reply`. Today Yes consumes a single-use token,
recalculates and compares the complete quote, then calls `_settle`.
That only shows a detached copy to an optional receiver, reports
unavailable and discards the handoff. Replace that stop with a real
session-owned ECON operation. UI and observers have no commit authority.

- Bind the actor, session, visit, draft, review sequence, direction,
  establishment, route, provider, exact lines, quantities, custody,
  source generations, revisions, destination, accepted price and
  payment terms. Keep simultaneous directions out of one basket.
  Preserve the opaque callback and synchronous reentry
  guards. Reject forged, obsolete, repeated and late responses without
  dismissing a newer review. No or Back keeps the draft.
- Revalidate through final mutation, including reach, hours/day, staff,
  guild benefits, actual eligibility, protections, access, stock, quality,
  published regional day, stats, RULE-021 result, funds, issuer, fees,
  instruments and capacity. After all potentially mutating callbacks,
  guard the actual inputs again before allocation. Account for `_busy`,
  the ITEM operation lock and its own revision advance. Recursively
  quoting inside commit can invalidate the operation itself. Preserve
  the deterministic price calculation and unchanged RNG on review.
- Renew confirmation for any changed terms, including cheaper offers
  and a different payout at the same total. Explain blocked lines in
  the editable basket. Five requested with three left stays five with
  availability shown. Never clamp, drop a line, redirect or silently
  swap tender. End a lost visit without retargeting. Ordinary refusal
  leaves all exchange facts and practice untouched.
- After success invalidate stale projections, clear the basket, release
  source selections and refresh the current audience, funds, inventory,
  lists, eligibility and totals from committed facts. Keep a valid service
  usable for the next deliberate transaction. Respect due refresh without
  regenerating purchased stock on close, reopen or load.

## Commit both sides through ITEM

Read [merchant preview](../ITEM_CAPACITY_TENDER_CONTRACT.md#merchant-preview),
[committed tender](../ITEM_CAPACITY_TENDER_CONTRACT.md#committed-tender)
and [collection authority](../ITEM_COLLECTIONS_CONTRACT.md#readiness-access-and-identity).
`item/merchant_plan.gd::preview` currently projects carried changes with
provisional IDs, omits the actual shelf debit and simulates payout.
Share the calculations and build a fresh, complete commit plan. Never
publish preview records.

1. Stage tender, recipient or authorized disposition, actual stock and
   player deltas together. Reuse `item/money.gd::funding`, checked
   reductions and issuance, `item/collections.gd` move planning,
   admission and commit, and `item/capacity.gd::validate`. Check all
   providers, limits, revisions, final guards and allocations before
   callback-free publication. Separate successful debit and fallible
   delivery calls would expose half a trade.
2. Scope authorization to this exact exchange across WORLD fixtures
   and player inventory. Trace `item/construction_owner.gd::_authorize_context`,
   `world/local_session.gd::collection_admit` and
   `move/world_interaction.gd::final_guard`. Preserve ordinary pickup,
   theft, equipment, quest, household and restock boundaries. No forged
   lease, generic mint, direct dictionary edits or reuse of the virtual
   inn recipient in `econ/travel_fare.gd`. Keep its sequences independent.
3. Preserve whole identities, split exact quantities with a distinct
   ID and intact remainder, and honor accepted no-stack admission.
   Remove shelf, generation and resale tags only from departing goods.
   Preserve condition, fuel, expiry, enchantment, knowledge and intrinsic
   provenance. In particular, `item/magic_utility.gd` reads `stock-soul`
   while `world/fixture_access.gd::links` checks stock provenance.
   Carry filled souls and value into validated durable ITEM state.
   Verify empty traps too. Keep restore validation strict.
4. For sales apply `data/merchant_policy.gd` and ECON-002. Default
   merchant custody ends in retirement. Keep no hidden accumulation.
   For configured buyback, bind an authorized matching source and
   generation before commitment, including clerk routes without a
   selected shelf. Never guess the first shelf or require one for
   ordinary retirement. Honor `item/merchant_stock.gd::resale` seller,
   day, profile, expiry and refresh rules. Show one real quantity
   across views and deplete it on repurchase.

## Money, capacity and practice

- **Buy.** Deliver to carried inventory. Cover the complete accepted
  cost including fees with carried coins alone if sufficient. Otherwise
  spend eligible carried credit first in stable typed-ID order, then
  coins. Use checked exact lots from `merchant-rates` keyed by the full
  WORLD reference. Stock maps 44 regions at parity, with no change.
  Keep a partially spent letter's ID and remaining face, retire exhausted
  instruments. Never invent missing rates or accept short payment.
- **Sell.** For positive proceeds first try the full carried gold
  payout at the projected load after removing only the selected
  carried goods. Exact fit succeeds. Apply ITEM-008's positive-intake
  rule while overweight, entry limits and whole-plan checks in both
  directions. If gold cannot be admitted, try one full-value physical
  `merchant-letter` with checked issuer, weight, exact conversion
  (`face_for`) and admission. Stock paper is weightless. If neither
  fits, reject unchanged. Explicitly accepted eligible zero-gold sales
  transfer the goods and issue nothing. Empty baskets cannot settle.
- **Extensions.** Support validated changes to accepted forms, fees,
  funding, explicit wagon access and destination, manual or split
  payout and practice. Bind every choice to the review. Conserve
  value across denominations, face, local credit, fees and any actual
  change supply. Require real owner permission, capacity and current
  access. Wagon removals free no carried weight. Use controlled provider
  tests for absent dependencies, fail closed in play and record limits.
  No implicit wagon, bank finance, account entry or loan.
- **Practice.** Award one Mercantile point per committed paid purchase,
  none for free purchases, one per completed sale including zero. Count
  separate deliberate trades independently. Provide a scoped CHAR-012
  request and acknowledgement using the pattern in
  `char/actor_state.gd::talk_practice` and normal capped advancement.
  Keep dialogue authority separate. Bind the validated RULE-004 award
  to the exact committed goods value and unit, including zero, with
  fees, tender face and change separate. Validate before mutation,
  apply once after commit. Never reroll on retry.

## Recovery and native state

Publish one immutable ECON outcome only after both sides commit.
Include operation, direction, merchant, exact transferred identities
and quantities, destinations, value, unit and actual payment result.
Listeners must see settled facts. Separate required consumers from
optional observers. Listener or UI failure cannot repeat the exchange.

Handle lost replies across ITEM commit, completion delivery, CHAR credit
and acknowledgements. Keep the exact assigned result and only outstanding
work until consumed. Give the player actionable recovery through CORE.
Retry the missing step without repricing, restocking, paying, delivering,
awarding or notifying twice. Closing a view, losing reach or attempting
a transition must not discard a committed obligation. Release pending
records on acknowledgement, then reject old requests by scope and cursor.
Follow [state lifetime](../STATE_LIFETIME_POLICY.md). No completed
receipt lists, replay trees or accumulating deduplication sets.

Preserve the [active trade capture guard](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture),
[regional baseline](../SAVE_NATIVE_OWNER_CONTRACT.md#regional-accounts)
and [quest refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
Block unsupported capture during recovery with a clear reason. If a
supported save boundary can cross unfinished work, persist and validate
only what is needed to resume it once. After close, restore actual
custody, depletion, resale, IDs, remaining face and practice without
replaying settlement or recreating a basket. Check `item/persistence.gd`,
issuer, origin, version, links, allocator and content locks. Reject
corrupt candidates before replacing the live session.

## Match the player experience

Before UI edits follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Trace pinned DFU 1.1.1 `DaggerfallTradeWindow.ConfirmTrade_OnButtonClick`,
`PlayerEntity.DeductGoldAmount`, inventory, classic resources and dismissal.
Preserve approved differences including full coverage, projected sale
load, post-commit notification, safe No, Details and reconfirmation.
DFU ignores an unpaid remainder and signals before transfer.

Remove review-only notices from stock and replacement text, including
`ui/trade_review.gd::summary` and the installed example. Preserve click
on press, B/L review on release, focus, scroll, Escape and cue ordering.
On success refresh trade and dismiss confirmation. Check `GoldPieces`
(361) and the credit payout sequence of `ParchmentScratching` (363)
followed by localized `letterOfCredit` (“You are paid with a letter of
credit.”). No success cue on refusal or duplicate on recovery.
Check real letters through `ui/inventory_names.gd`, `ui/inventory_info.gd`
and `av/inventory_art.gd::item_icon` for correct icon, name, issuer and
remaining face. Keep coin totals, sale eligibility, Gold dialog and
travel fare semantics distinct. Compare settled stock review, refreshed
inventory and credit popup to DFU at comparable scale using the
[existing measurements](../evidence/IMP-037-3-QUOTES-2026-12-27.md#presentation-comparison)
(1152 × 648, 864-wide classic area at x=144). Verify input and timing
separately. Record differences and unverified details.

## Focused proof and cost

Start with setup, parse and small owner checks. Extend
[trade cases](../../../main_project/tests/trade_cases.gd),
[merchant controls](../../../main_project/tests/merchant_cases.gd),
[placed cases](../../../main_project/tests/placed_cases.gd) and
[crossing cases](../../../main_project/tests/ph_crossing_cases.gd)
where affected. Replace expectations of unavailable Yes while keeping
decline, invalid and stale assertions. A receiver, injected letter,
fabricated resale or simulated depletion proves only its boundary.
Use short disposable starts already in the shop or guild. Exercise
real targeting, UI, session, RULE, TIME, FACT, ECON, ITEM, CHAR and SAVE.
**No complete PH walkthrough.** Batch fixes before repeating affected routes.

- Compare independently expected totals, IDs, revisions, custody,
  load, wallet, unchanged accounts, completion and practice for
  partial and multi-source buys, repeated deliberate trades, coin,
  credit, zero and refusal. Check mixed tender, exact fit, overweight,
  both payouts blocked and access or input changes at the last guard.
  Inject failures before publication and after each committed handoff,
  including lost acknowledgements, reentry and a failing observer.
  Retry, repeat the old Yes, then prove a new trade and bounded release.
- Use ordinary shelf, clerk and guild services. Check rank 3/4 Mages
  Guild supply, a spellbook, magic goods, filled and empty traps and
  the Thieves Guild enchanted-only Sell Magic service. Check overlapping
  guild views stay depleted until the next authorized refresh. Verify
  equipped, quest-bound and in-use cart exclusions. Earn a letter in
  a real sale, spend part of it with insufficient coins, restore its
  remaining face in a fresh process and spend the rest.
  Check purchased goods in use, depleted shelves, resale and practice
  across closed-menu saves, stale callbacks after load and malformed
  restore refusal. Keep fresh character baselines independent.
- Before edits compare staging with sequential settlement and its
  recovery cost. Measure the current stock door writer below, then
  match unchanged stages after edits. Separate review from new commit,
  recovery, first and repeat access, save size, save and load.
  Compare one line with the expanded `many` workload (up to 26 lines).
  Track spikes, scans, allocations and retained work across repeated
  trades. No new idle, hover or closed-window settlement work.
  Follow [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs).
  Use cold isolated profiles, installed read-only classic data, DATA
  opening, all current adapters, 32 zero seed bytes, fixed input and
  normal capture. Isolate timings from competing jobs.

PowerShell 7 at repository root. Choose affected stages and add focused
settlement selectors where needed. Existing `fault` exercises formula
failure. Add distinct settlement faults. Use independent headless and
rendered commands. Set `$stock`, `$mod` and `$guild` to matching fresh
completed writer roots, absolute `main_project/tests/.checks/ph-crossing-<mode>-<id>`
with `crossing.json` and `user/saves`. Readers start separate processes.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-inputs -Commerce invalid
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door -Commerce stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-door -Commerce stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-street -Commerce stock -ReadRun $stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door -Commerce many
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door -Commerce mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-street -Commerce mod -ReadRun $mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer -Commerce guild
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership visit -Commerce guild -ReadRun $guild
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-payment
```

For shipped DATA domain, resource or record count changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
under [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Use `main_project/tests/.runs/launch-audit-headless-<id>`. Reconcile
deltas against source and [75 domains, 97 resources, 41,136 records](../evidence/IMP-037-3-QUOTES-2026-12-27.md#costs-and-inventory)
before updating inventory. Repeat after corrections.

Preserve IMP-031 rewards, IMP-036 opening and initializer failure,
IMP-038 active quest restore, IMP-043 LAW, IMP-045 banking, loans and
same-ledger restore after account activity, IMP-046 repairs and IMP-060
property for their own integrations. PH-25, comprehensive qualification,
broad regression, integration, corpus, stress, performance and platform
sweeps and Windows debug/release export builds and qualification remain
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Extend [MerchantExchange](../../../main_project/tests/fixtures/MerchantExchange)
and the [author example](../../../main_project/scripts/mod/README.md#configure-quotes).
Keep the empty `accept` list in `store.json` as a refusal control.
Update the obsolete `talk.trade.review` text in `words.csv`. Add a valid seller
variant with an eligible light item, explicit resale destination and
affordable multi-shelf basket. Prove sale, seller-only buyback,
shared depletion, expiry and restore through the actual service.

Exercise installed folder and ZIP packages and a winning loose override
through DATA publication, UI, commitment, recovery and load. Demonstrate
a changed fee, credit rate or weight, value-based practice including
zero, disposition, localized feedback and replacement view. Verify
stable IDs, locks, ordering and provenance. Reject invalid rates,
weights, permissions, conflicting or incomplete payouts and broken
references. Attribute the responsible contributor despite a later
unrelated edit, repair through Retry and preserve later valid winners.
Separate installed data from controlled hooks and pending executable
mod activation. Fix in-scope findings and repeat affected checks.

Update IMP-037, affected contracts, author docs, progress and navigation.
Run `& ./tools/validate_documentation_indexes.ps1`. Map [task acceptance](../tasks/IMP-037.md#acceptance)
and feature criteria to real, controlled, [reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
or open evidence. Build on the [quote ledger](../evidence/IMP-037-3-QUOTES-2026-12-27.md#verification-ledger).
Record grouped outcomes, commands, paths, build and content identities,
costs, invalidation limits, repairs and gaps. Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive outputs from this task. Report files, evidence,
open gates and a short player check. Leave changes uncommitted and stop
for user review of Increment 4 and parent readiness. Do not mark IMP-037
or M3 accepted or begin the next assignment.
