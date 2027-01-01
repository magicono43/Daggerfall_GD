**PH-14 / PH-18, 2026-12-21.** See the [portable light evidence](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md).
Each bottle keeps its calculated unit load and price at every volume
including a retained empty. Isolating a unit for light or refill is an
internal redistribution with the same admission rule as a split. Deleting a
unit removes exactly its own weight. Split, disposal and exhaustion publish
or invalidate the container load via its revision. Burn ticks preserve load.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** The resolved
`weight-dfu-item-287` policy follows the explicit mapping in packaged
ItemTemplates.txt. Map 287 retains its physical quarter kilogram and has
zero effective intake weight. The other admission checks still apply.

**IMP-021 Increment 1, 2026-11-30:** See the [assigned-loot contract](LOOT_ASSIGNMENT_CONTRACT.md) for the additive, complete-publication collaborator, explicit source contexts and retained recovery. Generated possessions remain in the existing ITEM store; admission, money units, identity allocation and protected existing contents keep their current owners. Corpse transfer and retrieval remain later increments.

# ITEM capacity and tender v1

## M3 carried inn fare

[IMP-059](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md) binds the M2 player on entry and
restore to `builtin.physical-coins-v1` with custody and the scoped tender
operation. Other custody declarations gain no tender right. The current
session provider delegates revision, quote and completion to
[ECON](../../main_project/scripts/econ/travel_fare.gd). TIME checks
the price and carried wallet at confirmation. A positive charge needs
the exact provider, context, trip, unit, sources and service recipient.
ITEM prepares and commits under its capacity and custody revisions.
The virtual inn consumes the selected amount immediately. Partial stacks
retain their IDs, exhausted coin leaves custody and carried load changes
through ITEM. There is no inn stock, booking, credit, wagon or change.
Zero cost bypasses tender.

ITEM keeps delivery only until ECON confirms it and releases the request.
An ambiguous acknowledgment retries the exact committed plan. ECON keeps
one unfinished request, quote and plan until release, then only its
session revision. TIME publishes departure once afterward. Native SAVE
captures current holdings only and rejects any active trip or recovery.
The bound provider is reconstructed from validated declarations.

## Current stock currency presentation follow-up

**2026-12-31 · [Playtest U](evidence/M3-PLAYTEST-02-U-2026-12-31.md).**
Remote Equip and Remove take physical coins through the same ordinary
transfer, quantity and feedback rules. Only declared denominations qualify.
Keep origins distinct on merge and count each primary stack once.
Credit letters, Gold deposits and tender retain separate operations.

**2026-12-08 Character Sheet mod review:** The shared read-only coin snapshot now
has `snapshot_context(core, requestor, context)`; the stock Inventory wrapper calls
the same calculation. Character Sheet consumes the interaction coordinator's
existing admitted context instead of private Inventory-view fields. ITEM's context,
custody, currency profile and accounting checks remain authoritative; no new balance,
money rule, processing record or native schema is added. Malformed missing-inventory
contexts fail without reading a UI implementation. See the
[focused review](evidence/CHARACTER-SHEET-MOD-SUPPORT-2026-12-08.md).

**2026-12-06 starting purse:** The [fresh-kit/focus change](evidence/PH-14-STARTING-GOLD-FOCUS-2026-12-06.md)
adds optional scenario-authored `coins` entries. ITEM previews them only against
the captured fresh-entry ticket, admits their mass with the complete equipment
kit, then allocates/inserts ordinary physical coins. Fresh delivery releases
through the existing inventory binding; no ongoing intake authority or grant
history is retained. Native restoration grants nothing. All thirteen PH kits
declare 150 gold; existing native scenario compatibility requires the revised kit.

The [stock Gold follow-up](evidence/PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
supersedes G1's default visible coin rows/filter-style Gold control. The stock
`inventory-currency` policy (`currency-view`) uses `balance`: primary carried rows
are hidden, Gold opens an aggregate quantity prompt immediately without changing
mode/category, and hover shows actual count/weight. Zero cancels. Physical coins
remain in ITEM. Other denominations remain ordinary rows; authorable `stacks`
mode retains denomination rows/filter behavior. Required text signatures, primary
custody denomination and image/audio types validate atomically. Pickup audio is
logical `inventory.coin.pickup` (baseline external sound ordinal 361).

The read-only policy and coin display are excluded from mechanical persistence
compatibility. `collections.transfer_coins` moves an exact primary quantity across
current source stacks in one ordinary plan. It validates source selection IDs,
revisions/counts, state/access, capacity and destination; it does not mint/relabel
coins. A prompt is only a current draft, released on confirm/cancel/retire.

## PH-14 G1 current physical-coin extension

The [G1 execution ledger](evidence/PH-14-G1-2026-12-05.md) records current work
and exact verification status. The following supersedes the historical money
receipt/lifetime and production-unavailable statements below in this bounded scope.

`money.operations` explicitly selects `custody`, source-scoped `loot`, `intake`
and/or `tender`. Legacy component declarations without this field retain their
full-participant meaning. The stock player, pile and native-loader declarations
receive custody only; no mint, quote, letter or bank permission follows from a
wallet projection. NPC `loot` intake checks the actual unresolved assignment,
source/generation and selected denomination/count, and closes at publication.
Neither a valid empty profile nor a gold-only profile requires a dummy template.

Standalone intake and tender requests include a positive increasing `sequence`
within their exclusive custody/context. Quotes include their provider/context
`sequence` separately from mutable offer `revision`. ITEM keeps current cursors,
and only unfinished delivery/acknowledgement records and quote indexes. Exact
current-operation retries return the retained result. After acknowledgement the
requester calls `money.release_delivery(owner, request)`; that removes the receipt
and associated quote index. Completed request/quote histories are not retained.
These current-operation cursors expire with the owning scope. A restored pending
operation rebuilds its cursors from its retained work; no completed payment replay
is needed. Production native composition rejects unfinished settlement.

Coin `origin` retains its issuing custody/context and, for assigned loot, original
source/generation. Splits/moves copy it, and compatible merges include this origin
as well as denomination identity, unit/value, weight and ordinary state. This is
current possession provenance, not an action or arithmetic replay journal.

Wallet `counts` and per-unit `totals` are checked projections from the sole ITEM
store. Coin Info reads nominal `money.value`, never generic `record.value`.
Physical denominations require positive exact weight. Required `coin-display`
records provide singular/plural/unit text references and image targets through
ordinary DATA/MOD/text/media publication. Presentation is separate from monetary
identity and excluded from ITEM's mechanical compatibility signature. No fixed
exchange ratio, automatic denomination conversion or extra vanilla currency is
introduced. Missing/wrong-kind required display dependencies reject publication.

Later ECON/QUEST sources must supply actual scoped issuance/settlement authority
and their own current-operation lifetime. Current possession transfers, capacity,
quotes and tender continue against the same live records. G1 does not dispatch
IMP-037 or enable a live merchant, wagon, credit issuer, account or reward engine.

**2026-11-28 IMP-018 Increment 3:** Increment 3 condition changes/retirement continue through collection/capacity commitment and share retained operation identities with tender. A pending source lifecycle cannot be consumed or transferred around its recovery guard. No repair prices, jobs or new ECON settlement are supplied. See [condition lifecycle](ITEM_CONDITION_CONTRACT.md).

**Increment-4 participant extension:** [ITEM persistence v1](ITEM_PERSISTENCE_CONTRACT.md) adds isolated capture, decimal high-water preservation, durable custody/context/request operation identity, exact-load preflight and gated atomic hydration. Earlier statements that native ITEM capture is pending describe prior delivery scopes. Full SAVE/room orchestration and live-owner gates remain with their named tasks.

IMP-017 increment 3 extends the existing CORE-owned ITEM authority with
`capacity` and `money` collaborators. All possessions, including coins and
letters, remain in `_possessions`; collection indexes contain references.
Targeted qualification and open gates are recorded in the
[increment-3 execution evidence](evidence/IMP-017-increment-3-2026-11-27.md).
User acceptance and native persistence remain open.

## Publication and numeric boundaries

`item.capacity-tender:profiles` uses ordinary DATA/MOD add/replace/patch and
captured loose overrides. Provider keys and supported intake/quote/valuation
contracts are declared before preparation through
`StartupProviderBoundary.declare_item_money_provider`. Duplicate, unsupported,
late and missing declarations reject. Publication locks configuration for the run.

Profiles explicitly name accounting, capacity, template weight/exemption, wagon
access, denominations, money algorithm/gold mapping, letters and valuation rates.
Every record carries provenance. Vanilla publishes gold only, 1 gold accounting
unit per gold-formula unit and 2.5 g per coin. Regional rates, additional coins,
letter weights and physical-wagon settings in tests are controlled examples.
No bank balances, issuance service, live merchant owner or world simulation is
introduced. The sole adopted template exemption in the currently constructible
subset is `dfu-item-131`, verified against the pinned DFU template's actual
`hasNoEncumbrance` flag. Its source hash/record/license are retained in DATA.

Weights enter capacity accounting in integer billionths of kg (`nanokg`), with
the existing construction/material calculation completed first. Existing
construction and semantic intake now retain exact `weight_nanokg` from their
calculated microkg result; the legacy kg field remains presentation-compatible.
Legacy microkg records recover that declared boundary, rejecting a positive value
that would disappear. Monetary records retain exact `weight_nanokg` too.
Baseline quantum is 2,500,000 nanokg
(1/400 kg). Finer profiles must divide 1,000,000,000 exactly. Conversion rounds
nearest-even per effective unit, before quantity multiplication and aggregation;
positive-to-zero conversion rejects. True zero and explicit exemption remain
distinct. Transfers do not re-round retained physical weights. Loads/capacities
use one selected quantum throughout a storage plan. Display precision must
distinguish its quantum. Nonnegative integer arithmetic is bounded by
9,007,199,254,740,991; checked sum/product overflow rejects. Integral JSON numeric
values are accepted only within that exact range; fractions/nonfinite values fail.

The [classic carry readout](evidence/INVENTORY-OPTIMIZATIONS-MOD-REVIEW-2026-12-21.md)
uses the selected accounting precision when two decimals would turn a
positive load into zero or conceal a difference from the limit. It
otherwise keeps the classic compact display. The carry total uses effective
weights and exemptions. Item details still describe physical weight.

## Storage, capacity and wagon context

Collection requester contexts may additionally declare `capacity`:
`{kind, actor, profile, access, wagon, exit}`. `kind` is `carried` or `wagon`.
The other fields are explicit stable references/profile keys. Legacy unbound
collection contexts retain their prior contracts. Capacity-bound contexts have
one storage collection. The actual CHAR narrow `capacity_projection` returns
selected live capacity in kg with actor/content/revision and formula provenance;
it does not copy the actor's retained history. The baseline remains
floor(live Strength × 3/2). ITEM never reimplements that formula.

The bound provider's pure `item_capacity_context(request)` returns
`{ok, revision, modifiers, wagon}`. Modifiers are unique `{source, kg}` signed
integer contributions, rebuilt from source facts rather than accumulated.
The checked effective result must be nonnegative; zero is valid.
Real equipment/MAGIC contributions remain pending; controlled additional
contributions exercise this interface. Equipment references and wallet summaries
are not additional possessions and add no weight. Wagon storage is separate;
bank balances have no physical ITEM entry.

The wagon snapshot has exactly `owned`, `available`, `valid_exit`, `reach_mm`,
`feet_mm`, `anchor_mm`, `location_mm`, `wagon`, `exit`, `context_id`, `context`.
Positions are three integer millimetre coordinates in the same local frame.
Distance is Euclidean from the actor feet reference point to the stable original
exit anchor. The 5,000 mm boundary is **inclusive**: [3000,4000,0] passes;
[3001,4000,0] fails. This engineering equality choice is documented rather than
claimed as original-executable parity. Baseline exterior access needs ownership
and availability; interiors deny unless the selected profile explicitly allows
them. Dungeon access also requires the original valid exit and range.
`physical-reach-v1` additionally requires current location/reach/availability.
Missing/unavailable spatial facts reject, never return empty replacement storage.
Storage access performs no exit; MOVE-022 Access wagon / Leave dungeon / Cancel
remain distinct, with full interaction and real WORLD/LOC ownership pending.

Admission validates cumulative before/after loads, current CHAR/source/access
facts and revisions before callbacks, then repeats after staged callbacks.
Exact fills pass. Capacity loss retains contents; removal and genuine weightless
intake remain possible. Any positive intake while already overweight rejects,
even if another removal would yield a lower final load. No dropping/deletion or
movement penalty is added. Load totals are cached by the authoritative collection
revision and locked quantum; staged plans subtract old contributions before
adding new ones with checked arithmetic. Cache misses traverse member references,
without copying possessions or CHAR retention. The [collection commit](evidence/IMP-017-INVENTORY-GRANTS-2026-12-21.md)
compares the exact planned load in both validation passes. After the final
guards, allocation and membership changes, the owner records that load for
the immediate next revision and the same accounting quantum. Other revision
changes still invalidate it. Rejections publish no planned weight. Live
capacity, bonuses, wagon access and provider decisions are always rechecked.
Session retirement clears the derived totals. Template weight lookups cache explicit absence as
well as overrides for the session's locked publication. Splitting already retained
contents within the same storage preserves weight and is not positive intake;
a same-storage fitting request is a validated no-op. Fitting queries require
collection authorization and revalidate provider revision, source access/state
and capacity after their pure admission callbacks.

`maximum_fitting` uses the actual source quantity, weight bound and the same
whole-plan nonweight admission. Its explicit `bounded_maximum_whole_v1` profile
searches descending for the maximum accepted whole quantity. Arbitrary admission
callbacks are not assumed monotonic; more than 65,536 candidates rejects with
`fitting_search_limit`, never reports a false maximum. `transfer_fitting` opts
into that profile; ordinary explicit quantities remain atomic.
`stable_whole_entries_v1` retains its previous whole-entry-only behavior.

## Physical instruments and tender participation

Requester contexts may declare `money: {profile, provider, coins, letters}`.
Complete provider methods are `money_revision()`, `money_intake(request)`,
`money_quote(request)` and `money_complete(outcome)`, all pure except completion
acknowledgment. Intake requires an explicit authorization response and current
revision/session. Coins are homogeneous stack possessions with a stable
denomination/profile, accounting unit, unit value and individual physical weight.
Letters allocate distinct item IDs and retain issuer, face unit, remaining face,
provider/version and independent physical weight. Generic homogeneous semantic
intake cannot construct these instruments. Generic copy, consume or partial split
cannot duplicate/debit finite credit. Authorized physical transfers use normal
collection custody and all-or-reject plans. Wallet counts/letter summaries are
read-only projections, never a second spendable store.

ECON supplies a quote containing exactly `id`, `revision`, `price`, `fees`, `unit`,
`region`, `institution`, `provider`, `coin_offer`, `tender`, `wagon`, `rates`,
`sources`, `recipient`, `destination`, `outputs`, `change`. Sources/recipient/
destination are typed stable container IDs. Outputs/change name exact existing
item IDs and whole quantities. `wagon` permits wagon sources only with current
access. Bank references cannot become physical sources. A controlled coordinator
qualifies this contract; live ECON settlement and its practice/stock obligations
remain IMP-037 gates.

The selected `bounded-exact-search-v1` profile names denomination order and a
search limit. It searches explicit count subsets, earlier denominations taking
larger counts first, and fails explicitly on exhaustion. It never falls back to
greedy/optimal selection. Gold-formula mapping is explicit. Coins fund the full
price/fees when sufficient; otherwise carried eligible letters are used in stable
numeric typed-ID order, then coins. Exact tender requires equality. Change tender
uses the explicit accepted `coin_offer`; its excess must equal supplied physical
change. No donation, invented change or automatic exchange is assumed.

Rates bind issuer/institution/region/face-unit/local-unit/provider with positive
integer numerator and denominator. `exact-lots-v1` consumes denominator face units
for numerator local units. It conserves exact rational lots with no fractional
residual to discard or reproduce. Unrepresentable tiny amounts require other
accepted funds or rejection. Unsupported/missing/conflicting rates reject; no
1:1 fallback exists. Queries, travel and repricing never alter face amount.

## Merchant preview

[Merchant planning](../../main_project/scripts/item/merchant_plan.gd) uses
the bound carried inventory and a scoped read operation. Resolve explicit
gold conversion and purchase fee, use the same ordered funding search as
`prepare` and check no-stack arrivals with provisional keys. ECON verifies
each original source. Do not grant general transfers from shop custody.
The current service accepts exact payment only and offers no change,
bank or virtual inn recipient. Explicit wagon contexts require an actual provider. The player context can hold
`merchant-letter`. Travel has no merchant rates.

For each supported area the `merchant-rates` profile names an institution
and exact pair of positive local and face units keyed by full WORLD
reference. The paper profile binds issuer, provider, unit and weight.
Stock uses explicit parity for the 44 mapped regions and weightless paper.
Preserve partially used IDs and show remaining face. A sale removes
selected carried quantities from the capacity plan before testing a full
gold payout. Check positive intake against current and resulting load.
If inadmissible try one full-value letter subject to exact representation,
entry, weight and admission checks. A zero sale proposes no instrument.
Preview returns detached terms only. On confirmed [settlement](ECON_QUOTE_CONTRACT.md#completion-and-recovery)
ITEM reconstructs the plan with original sources, recipient or retirement,
accepted exact reductions and scoped instrument issuance. Allocate after
all fences. Stock accepts spent value by retirement and issues physical
proceeds under the merchant profile. A configured buyback destination
requires the matching fixture, generation, character and expiry. Remove
only departing shelf tags. A purchased trap retains its validated
`contained-soul` (empty string for empty) and corresponding ITEM value.

## Committed tender

[Quest settlement](../../main_project/scripts/econ/quest_settlement.gd)
has its own cursor. A current entry, accepted player binding and live
ECON posting jointly authorize ITEM. Gold credits use the existing
formula conversion, denomination and carried capacity. Costs cover
price plus fee exactly. With tender enabled use ITEM funding order,
the accepted merchant letter policy and regional exact lots. A partial
letter retains its identity and remaining face. The issuing faction
supplies no physical change. Unsupported rates or nonrepresentable sums
are technical failures. No merchant practice, storage, wagon or bank
fallback. Changed physical debits require a fresh player decision.
See [current consumers](../../main_project/scripts/quest/EXECUTION.md#reward-settlement).

`prepare` returns the quote, exact plan, coin debit/change, face debits/local
credits, source and provider revisions and capacity/access facts. Confirmation
passes this complete accepted result to `commit`; changed material facts require
renewed acceptance. Full coin moves, face debit/retirement, goods and actual
change supply are staged together. ITEM rechecks quote/provider/capacity after
callbacks before callback-free owned commitment. Ordinary rejection mutates none.
Tender uses explicit no-stack output moves, preserving source remainders/new IDs
without merging an incoming payment into a separately quoted change supply.
An already committed provider/quote identity cannot be spent again by assigning
another ITEM request identity; exact original-request retries use their receipt.

After owned commitment, a scoped receipt is retained before ECON acknowledgment.
Failure returns exact committed facts plus `econ-acknowledgment`; retry attempts
only that outstanding acknowledgment. It cannot debit/deliver/issue twice. The
coordinator must acknowledge idempotently using the quote/operation identity.
Partial face spend preserves identity; exhaustion retires once. Receipts are
session-only. Increment 4/IMP-023 must capture actual facts rather than replaying
intake or payments; this contract establishes no native SAVE readiness.
