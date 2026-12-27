# IMP-037 Increment 3 · Quotes

Implement **only [IMP-037 Increment 3](../tasks/IMP-037.md#approved-trade-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, DATA, playable UI, market persistence,
maintained focused tests, evidence, author guidance and a final mod
support review with repairs. Script references start at `main_project/scripts/`.

## What a player can do

Visit [First Class Supply Store](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#try-the-store)
in Gothway Garden with an ordinary created character. Enter the east
door from 06:00 through 22:59 outside Sun's Rest. Select **2** and click
a tall shelf. Choose an affordable partial stack (oil when stocked)
and another item. Inspect how the total was
calculated. Use **Buy** to review the goods, destination, full price and
payment. Choose **No** or Back, edit one quantity, review again and accept.
Try the reverse through Uthywyr Ashford's Sell service with an unequipped
weapon. Also review a Mages Guild offer at rank 3, then at rank 4
when the same supplier exposes soul traps.

**End at a revalidated offer.** Make the review-only boundary clear before
the player chooses Yes. Exercise the real acceptance path and hand the
exact current offer to the ECON settlement boundary. While settlement is
unavailable, explain that nothing changed and return to the editable
basket. Consume the callback and release the handoff. No success message,
debit, credit issue, stock depletion, transfer, practice, completion event
or outstanding transaction. Increment 4 owns those effects, final atomic
revalidation, recovery and release. A controlled receiver can inspect the
handoff in tests. The entire quote flow must work without it in normal play.

## Authority and baseline

Recheck HEAD, local changes, task, roadmap and [prerequisites and approved GADs](../tasks/IMP-037.md#prerequisites-and-proposed-integration),
especially [GAD-08](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards).
The user accepted [ITEM](../evidence/IMP-017-ACCEPTANCE-2026-11-28.md),
[placed interaction](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance),
[guild benefits](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance),
[regional projection](../evidence/IMP-062-3-REGIONS-2026-12-26.md#user-acceptance),
[initial accounts](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance)
and [merchant access and stock](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#user-acceptance)
through `387c11a0`. The regional tests used controlled price decisions.
The merchant delivered a checked single selection with an unavailable market.

Read [ECON-003](../../design/systems/ECON/ECON-003.md) D01–03,
[RULE-021](../../design/systems/RULE/RULE-021.md) and
[RULE-022](../../design/systems/RULE/RULE-022.md) D01–08 each,
[UI-017](../../design/systems/UI/UI-017.md) D01–02 and their
[decisions](../../design/GAMEPLAY_DECISIONS.md#econ-003-interview-decisions).
Use the [indexes](../../indexes/README.md) for adjacent contracts below.
Map each criterion to real, controlled, reused or deferred evidence.

## Install the live regional market first

- Follow [FACT-008](../../design/systems/FACT/FACT-008.md) and the
  [regional exchange](../../../main_project/scripts/time/SCHEDULER.md#regional-exchange).
  `session/session_lifecycle.gd` declares an optional `regional_market`.
  `fact/politics.gd::bind` passes it to `econ/regional_exchange.gd::bind`,
  which currently calls `factory.new()` without dependencies. Install a
  real per-session ECON participant before fresh entry and restore.
  Wire in locked policy, scope and authorized economy randomness.
  Extend `rule/seed_derivation.gd`, session service registration and
  `rule/session_randomness.gd` as needed for covered initialization and
  TIME dispatch. Keep other purpose streams unchanged, including FACT
  politics. Repeated callbacks cannot reroll an assigned result.
- Resolve stable mappings via `fact/regional_policy.gd`. The shipped
  exchange tracks 44 politically mapped regions. The account ledger
  covers 62. Check merchant coverage including added or excluded regions.
  Require valid powers or an explicit supported alternative. Never infer
  a neutral price from an absent mapping. Initialize new multipliers
  once, uniform integer 750–1250 inclusive, in thousandths.
- Keep TIME's ordered work in `fact/standing.gd` and
  `fact/politics.gd::apply`. Due political work consumes previously
  published bands. Use the resulting committed Merchant and provincial
  powers M and P for that day's step on previous multiplier V.
  Compute `trunc((M-P)/5) + 50 - trunc((V-1000)/25)`. Apply RULE-001
  once even at guarantees. Rise uses `trunc(51*V/50)`, fall
  `trunc(49*V/50)`, then clamp to 250–4000. Derive one band, Low below
  500, High above 2000, Normal including both thresholds.
- Keep day-major stable ordering, bounded dispatch (currently 16
  assignments), exact `assign/outcome/release/released` reconciliation
  and publication only after final release. A lost reply retains just
  the uncertain work. No repeating politics, partial visibility, later
  dependent advance, save or executable quote during failure. Preserve
  optional price news. Keep validators, thresholds, readiness and TIME
  deadlines consistent under supported policy changes.
- Read live committed facts via `fact/standing.gd::regional` using the
  merchant's region. Replace `regional_exchange_pending` in
  `econ/merchant.gd::_open`. Recheck readiness when quoting and accepting.
  Browsing can explain missing prices. A query cannot advance time or
  draw a price. Persist through the [government envelope](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing).
  Validate policy identity, exact coverage, values and saved boundary
  during preflight. Restore settled prices without initialization or
  replay. Block capture during unfinished work. Document the previous
  empty-market save boundary and reject incompatible saves safely.

## Build the basket on the existing audience

1. Extend `world/local_session.gd`'s trade owner and
   `econ/merchant.gd` (`_current`, `_collect`, `check`, `select`,
   `selection`, `revalidate`, `clear`, `close`). Replace last-click
   overwrite with an ECON-owned editable basket. Preserve or update every
   caller of the single-selection interface. UI sends requests and gets
   detached projections. Never stage physical transfers or reserve coins.
2. Bind one direction per offer. Combined menus can aggregate authorized
   shelves. Keep each original source, generation, exact ITEM instance
   or stack ID, custody, requested whole quantity and current eligibility.
   Repeated edits cannot double-count a stack exposed by two views.
   Preserve the approved buyback policy. No implicit netting or direction
   switch that discards work. Follow ECON-001/002, ITEM-005–007/021,
   NPC-004 and FACT-014, including provider-independent shelves, current
   reach, staff, guild gates, holiday closure and regional restrictions.
3. Separate audience failure from changed inventory. Today `available`
   treats any inventory revision change as failure and `revalidate`
   can close the visit. Re-read affected current facts. If five requested
   become three, keep five visible, flag that line and block the entire
   offer until edited or removed. Preserve other lines. A replaced
   provider, expired permission or lost reach invalidates the route.
   Explain and close safely. No theft, substitution or automatic subset.
   Keep [stock](../../../main_project/scripts/item/merchant_stock.gd)
   protected through review and Back. Defer due replacement while live
   selections exist. Handle midnight at a coherent boundary without
   resetting or silently retargeting a basket.
4. Bind review to session, actor, audience, route, provider, operation,
   selection and offer revisions, exact lines, destination, price, unit
   and all material payment or payout terms. Editing invalidates review.
   No or Back keeps the draft. Clear releases selections. Exit, retirement
   or loading discards all drafts and callbacks. Keep active trade capture
   guards and [QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
   No persisted quote, acceptance log or abandoned holds. Follow
   [state lifetime](../STATE_LIFETIME_POLICY.md).

## Calculate and check the exact offer

- Use one pure RULE-021 evaluator for previews, breakdown, review and
  revalidation. ITEM supplies the constructed unit value including
  material and enchantment once. Use current quality from the establishment
  and a narrow CHAR-011 read of live Mercantile and Personality.
  `char/actor_state.gd::talk_inputs` accepts dialogue skills only.
  No hidden 100 caps. Use explicit regional thousandths or an authorized
  neutral 1000. Missing context, malformed values or overflow fail.
- For valid units compute `B0=max(1,V)`, `B1=max(1,trunc(B0*r/1000))`,
  `B2=2*(B1+trunc(B1*(Q-10)/100))`. Multiply by quantity, sum, bargain
  **once** using [both fixed-point formulas](../../design/systems/RULE/RULE-021.md#fixed-point-bargaining).
  Division truncates toward zero, signed shifts floor. Check intermediate
  products and bounds. Normalize valid negative raw output to zero
  before independent minima (buy 1, sell 0). Ignore condition by default.
  SellMagic also uses canonical quantities. Empty or invalid baskets
  get no executable quote. Expose all stages and applicable provider
  provenance for inspection while preserving undisclosed item details.
- For [purchase](../../design/systems/ECON/ECON-004.md) and
  [sale](../../design/systems/ECON/ECON-005.md) implement read-only
  planning using [ITEM-008](../../design/systems/ITEM/ITEM-008.md),
  [ITEM-009](../../design/systems/ITEM/ITEM-009.md) and the
  [tender contract](../ITEM_CAPACITY_TENDER_CONTRACT.md#physical-instruments-and-tender-participation).
  Inspect `item/money.gd::prepare`, `item/capacity.gd::validate`,
  `item/accounting.gd` and [shipped profiles](../../../main_project/content/items/capacity_tender.json).
  Current `travel_binding` has no letters. `session/native_local_provider.gd::money_quote`
  delegates to `econ/travel_fare.gd`. The built-in coin path consumes
  virtual inn fare and ordinary outputs assume a single recipient.
  Extend shared planning for merchant permissions, multiple sources and
  explicit credit profiles. Preserve travel and restore bindings. Keep
  the inn recipient exclusive to travel. Allocate no physical IDs and
  create no second wallet on preview.
  `item/money.gd::quote_valid` uses package-style IDs. A WORLD key
  like `packs/classic#region-17` cannot pass that validator directly.
  Bind region and institution through validated, unambiguous references
  across DATA, rates and offers. Test collisions and cross-region rates.
- Purchases default to carried delivery. Use carried coins alone when
  sufficient, otherwise eligible carried letters in stable ID order
  then coins. Use ITEM's explicit gold conversion, denomination search
  and exact credit lots. Check face and local values, fees, change
  supply, access and whole delivery. Preserve partial letter identity.
  Respect overweight intake rules. No implicit bank
  or wagon use. Require explicit authorization and actual access for
  optional sources or destinations.
- For sales plan full carried gold against admissible load after selected
  carried removals. Wagon goods free no carried weight. Check exact fit,
  entry limits and the overweight rule. If gold cannot fit, validate one
  admissible full-value carried letter including issuer and weight.
  If neither works, return an actionable reason. An eligible zero sale
  explicitly offers **0 gold**, requires acceptance and plans no instrument.
  Use controlled holdings where necessary to reach credit cases. Keep
  actual issuance and debit with Increment 4.
- Confirm only the original offer. Revalidate current access, stock,
  custody, funds, capacity and terms immediately at handoff. A higher
  or lower price or material change to fees, funding, payout form or
  destination requires a brief notice, refreshed review and fresh input,
  even repeatedly. Equal totals never authorize switched goods or staff.
  Stale, forged, repeated or reentrant replies cannot deliver another
  offer or dismiss a newer one. Disable duplicate submission until the
  owner responds. Give Increment 4 the same checks for the final
  mutation boundary.

## Present the review

Before UI edits follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity),
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [prior measurements](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#presentation-comparison).
Extend `ui/inventory_view.gd::trade_action`, quantity, Clear and close,
`ui/inventory_classic.gd::_trade_buttons` / `_trade_caption` and
`ui/inventory_input.gd`. Replace the covered action at (226,134,31,14)
and selection-only caption. Preserve the classic inventory artwork,
filters, two lists, scroll and focus. Keep Wagon and Steal out of scope.

Trace pinned DFU 1.1.1 `DaggerfallTradeWindow` selection and Clear,
`UpdateCostAndGold`, `GetTradePrice`, `DoModeAction`, `ShowTradePopup`,
`ConfirmTrade_OnButtonClick` and `OnPop`. Check `SHOP00I0.IMG` at
(49,13,111,9), cost and gold offsets (28,2) and (68,2), TEXT.RSC
260–265 and 454, Amount and ShopName macros. Verify actual resources
and localization. DFU's strip uses pre-bargain cost. Show the actual
final price clearly before acceptance. Follow `DialogShortcuts.txt`
(S Select, B Buy, L Sell, C Clear), ButtonClick and deferred keyboard
activation on release. Use [UI-005](../../design/systems/UI/UI-005.md)
safe No focus and fresh input. Keep completion sounds for settlement.

Show given and received goods, counts, totals, available funds, forms,
destination, applicable fees and reasons. Preserve review readability
and actions in replacement layouts. Compare settled stock renders of
basket, review and rejection with equivalent DFU states at comparable
scale. Test interaction, clipping, timing and cues separately. Record
intentional differences and unverified details. Trace `FormulaHelper`
cost, regional, trade and daily methods and `PlayerEntity` callers.
Preserve approved formulas and ordering. Record DFU holiday discounts
as reference behavior unless an approved pricing policy applies.

## Prove it through short, targeted routes

Use DEV-014 fixtures to place a real character at the shop, guild or
next time boundary. Arrange inventory, rank, funds, seed and injected
faults as needed. Drive actual entry, interaction, UI, TIME and owners.
**No full Privateer's Hold walkthrough**, console dependency or separate
fixture implementation. Smoke-test setup, price vectors and validation
first. Batch fixes before repeating the affected real routes.

1. Pin independent expected values. Unit 100, r=1000, Q=10, live
   S=P=50 gives base 200, buy 112 and sell 100. Two units cost 225
   together versus 224 separately. With the same region and stats,
   unit 99 and Q=9 give base 198, buy 105 and sell 102. For a market
   step with M=50, P=49 and V=999, expect a 50% rise chance and
   1018 or 979 respectively on rise or fall. Check signed division versus shift,
   extended inputs, overflow, condition override, zero resale, blocked
   empty offers and detached breakdowns. Prove identical reviewed and
   submitted terms with no price RNG or mutations.
2. Extend [merchant cases](../../../main_project/tests/merchant_cases.gd)
   and [placed cases](../../../main_project/tests/placed_cases.gd).
   Replace obsolete assertions that prices are always unavailable and
   every custody change closes the view. Retain actual closure and lost
   reach tests. Check two-source edits, hidden guild goods and lost rank,
   five becoming three, removed/equipped goods, stale quantity input,
   midnight, provider replacement and repeated acceptance. Ordinary
   browsing pauses TIME. Use the existing isolated pause release to
   exercise boundary changes. Verify no reroll, false success or leaked
   input gate.
3. Independently vary price up/down, funds, capacity, fee, payment mix
   and same-price coin/credit payout. Submit an obsolete Yes after two
   successive changes. Only a fresh Yes on the latest terms may reach
   the handoff, once. Check exact capacity, neither
   payout fitting, partial letters, unsupported rates, invalid callbacks
   after editing and retry. Compare balances, IDs, quantities, credit
   face, load, merchant stock, events and practice around every result.
4. Repeat the [regional feedback and recovery cases](../evidence/IMP-062-3-REGIONS-2026-12-26.md#acceptance-map)
   with real pricing. [Politics tests](../../../main_project/tests/quest_politics_cases.gd)
   currently expect `not_installed` and install a controlled market.
   [Quest setup](../../../main_project/tests/quest_play_cases.gd) also
   substitutes one under `-Regional`. Keep controls separate. Compare
   38 days against 7+7+7+7+7+3 from identical starting state. Check
   every day and area, political inputs, draws, prior bands, thresholds,
   clamps and final government. Lose assignment and release replies in
   a partial day. Show exact recovery with no skipped work. Include
   quiet, rest/loiter and actual interrupted/completed travel boundaries.
   Update the [old travel market expectation](../../../main_project/tests/fast_travel_cases.gd)
   and preserve inn fare behavior.
5. Use fresh native writers and separate Load Game processes for stock
   and modded state. Save after closing a real review. Check restored
   prices, next due step, stock, accounts, unchanged possessions and a
   newly computed quote. Reject a pre-load callback. Check wrong day,
   missing area, invalid multiplier and changed policy over a live game.
   Preserve the original save and outgoing session on preflight failure.

Before editing record [matched costs](../TARGETED_VERIFICATION.md#compare-costs).
Compare updating affected lines with rebuilding the basket on each edit.
Compare the existing bounded daily dispatch with a staged batch using
the same budget, order and release guarantees. Measure
idle, hover, first open, basket edits, revalidation, daily spikes,
catch-up, save bytes, restore and release. Use the stock shop and
`quest-fact` as baselines. Separately grow selected lines, installed
content and mapped regions. Verify hidden UI does no quote work.

Choose affected controls below from the repo root in PowerShell 7.
Add narrow selectors for missing quote and live-market cases. Match
all current adapters, installed read-only classic data, DATA opening,
32 zero seed bytes, fixed input, normal capture and cold isolated storage.
Keep timing isolated and rendered and headless runs independent. Track
`main_project/tests/.checks/ph-crossing-<mode>-<id>` and
`main_project/tests/.runs/launch-audit-headless-<id>` from creation.
Set `$stock`, `$mod` and `$guild` to the corresponding completed fresh
writer roots with `crossing.json` and `user/saves`, using absolute paths.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-inputs -Commerce invalid
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door -Commerce stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-door -Commerce stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-street -Commerce stock -ReadRun $stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door -Commerce mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-street -Commerce mod -ReadRun $mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer -Commerce guild
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Membership visit -Commerce guild -ReadRun $guild
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest-stop -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-payment
```

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
under [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Reconcile each delta against source and [75 domains, 97 resources, 41,134 records](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#costs-and-content-inventory)
before updating inventory. Repeat after corrections.

Keep rewards, full opening, joint QUEST restore, LAW, banking, repairs,
property and executable mod activation with their assigned tasks.
PH-25, comprehensive qualification, broad regression, integration,
corpus, stress, performance and platform sweeps and Windows debug/release
export builds and qualification remain **deferred, awaiting explicit
user instruction and authorization** for that scope.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Extend [MerchantExchange](../../../main_project/tests/fixtures/MerchantExchange)
and the [author example](../../../main_project/scripts/mod/README.md#configure-a-merchant).
Use disposable installed folder and ZIP packages and a winning loose
override. Follow validated DATA-003 publication through real pricing,
reconfirmation, visible terms and fresh restore. Demonstrate a changed
regional policy, condition-sensitive unit valuation applied once,
independent buy/sell minima, changed tender or payout terms, localized
prompts and a replacement view preserving required actions. Check shared
shelf and buyback quantities through the combined service.

Expose validated stage-specific RULE-004 contracts through
`rule/formula_registry.gd`. Separate unit and basket hooks, direction,
coefficients, rounding, thresholds, cadence and explicit alternatives.
Test resolved order, provenance, lock, failure and recovery. Distinguish
controlled hooks from installed data. Reject invalid divisors, bounds,
mappings and incompatible winners. A runtime failure cannot silently
fall back or publish partial results. Attribute a broken reference to
the responsible contributor despite a later unrelated edit. Repair
through Retry, preserve the later winner, fix in-scope findings and
repeat affected checks.

Update IMP-037, touched RULE, TIME, ECON, ITEM, SAVE and UI contracts,
navigation, author docs and progress. Run `& ./tools/validate_documentation_indexes.ps1`.
Use [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and the [merchant ledger](../evidence/IMP-037-2-MERCHANTS-2026-12-26.md#verification-ledger).
Record grouped outcomes, exact commands, build and content identities,
paths, invalidation limits, costs, repairs, compatibility and open gates.
Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive outputs from this task. Report changed files,
evidence, limits and a short player check. Leave changes uncommitted
and stop for user review. Parent IMP-037 and M3 remain open.
