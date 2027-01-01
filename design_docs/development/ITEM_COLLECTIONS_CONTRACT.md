**PH-21 / PH-14, 2026-12-21.** See [outdoor expiry](evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
A positive exterior transfer prepares the locked
[policy](../../main_project/content/items/OUTDOOR_DROPS.md) after final
access and fitting checks. Commit the whole destination's clock with
custody before callbacks, even if the incoming ID merges away. A new
pile publishes WORLD placement in that same section. A removal, refusal,
cancellation or outstanding acknowledgement never renews the clock.
Only a current MOVE permit can change a published remote pile.
Recheck overdue survivors on release of their last protection or delivery.

**PH-14 / PH-18, 2026-12-21.** See the [portable light evidence](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md).
Oil now uses the built-in ordinary provider with exact substance
and volume per unit. A light is individual unless its construction
identity and the selected eligibility policy allow stacking. Refillable
or lit lights remain individual. The complete plan admits both endpoints,
the prior flame if switching and any split remainder before ID allocation.
Checked movement extinguishes the outgoing unit in that commit. Exposure,
formula and capacity checks still apply. Equal quantities alone cannot merge
different contents, fractions or physical state.

**PH-08 / PH-14, 2026-12-21.** See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
A weapon's optional `state.coating` follows its typed possession through
corpse, Take, drop, pickup, direct Equip and visit disposition. An unspent
dose prevents stacking regardless of template policy. The short reservation
blocks mutation or transfer before the acknowledgement of consumption.
Inspection remains read-only and reveals no new tooltip text.

**[Playtest T](evidence/M3-PLAYTEST-02-T-2026-12-31.md), 2026-12-31.** Direct drinking reserves the exact typed unit, revision, custody and quantity through MAGIC delivery. No intake, destination, pickup credit or capacity check occurs. ITEM decrements that stack after the last acknowledgement and advances its revision or retires it at zero. Conflicting mutations, outdoor claims and visit replacement wait for resolution. Current knowledge still participates in stack matching.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** Homogeneous
book, ingredient and potion stacks require matching profiles, physical
fields, current contents, knowledge and resources. Books follow the
existing project stack policy. Map, paper, accessory and religious
profiles are individual. Transfer preserves condition, identity and
fractional fuel and douses a lit unit at commitment. Pending paid
Identify units and unfinished drinks reject conflicting custody changes.
The checked Use path spends exactly one dose or map when its consumer
accepts. A partial stack keeps its ID. Exhaustion removes the corresponding
unit and retires its owner indexes.

**IMP-021 Increment 3, 2026-11-30:** [Checked world retrieval](WORLD_RETRIEVAL_CONTRACT.md)
retains the actual player requester, exact original target lease and acquisition
receipts on this store. Context authorization and a final pure fence reject stale
world access/item revisions after callbacks. Existing quantity/stack/state/capacity
rules remain unchanged; entry counts have a narrow validated read-only projection.
Required acquisition acknowledgment failure retains committed quantities/lineage
and retries follow-up only. Native corpse/interaction restore remains rejected.

**IMP-021 Increment 2:** [Corpse preparation](CORPSE_PREPARATION_CONTRACT.md) adds a confirmed-death-scoped destination custody context and uses ordinary checked full-entry `no_stack` transfers. No stacking, state, condition, expiry, access or provider assertion is bypassed. Pending corpses remain inaccessible as finalized loot; retrieval is Increment 3.

**IMP-021 Increment 1, 2026-11-30:** See the [assigned-loot contract](LOOT_ASSIGNMENT_CONTRACT.md) for the additive, complete-publication collaborator, explicit source contexts and retained recovery. Generated possessions remain in the existing ITEM store; admission, money units, identity allocation and protected existing contents keep their current owners. Corpse transfer and retrieval remain later increments.

# ITEM collections v1

**Current currency transfer extension:** The
[stock Gold follow-up](evidence/PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
adds `transfer_coins` with current source selection, denomination and exact total.
The existing plan/commit/admission/capacity machinery moves actual stacks atomically
in stable owner order and preserves per-origin identity. Internal per-record
planning quantities do not rewrite the original request observed by access and
admission callbacks. Changed selections reject without a partial debit. Normal
collection delivery release and scope lifetimes apply; no balance store or
completed-operation history is added.

**2026-11-28 IMP-018 Increment 3:** Increment 3 adds ITEM-owned per-unit `state.provenance["condition-profile"]` selections. Existing exact state compatibility and splits preserve them; explicit and implicit selections do not merge silently. Pending condition lifecycles block incumbent mutation through the shared state boundary. Provisional semantic intake remains ID-free until normal allocation. See [condition lifecycle](ITEM_CONDITION_CONTRACT.md).

**IMP-018 Increment-1 equipment extension:** [Equipment admission and stock
inventory](ITEM_EQUIPMENT_CONTRACT.md) adds ITEM-owned bindings on this same
possession store. Its locked complete plan uses the existing collection state,
admission, identity allocation and callback-free commitment. The equipped-state
exception is confined to that active equipment request/touched identities;
ordinary transfer/split/consume callers still receive
`required_equipment_transition`. A final equipment freshness guard follows all
capacity callbacks; existing tender guard ordering is unchanged. Equipment,
construction, collection and monetary operation identities cannot collide.
The stock view now routes actual collection requests, including explicit local
split, whole/Exact/All transfer and separately opted-in fitting.

**Increment-4 participant extension:** [ITEM persistence v1](ITEM_PERSISTENCE_CONTRACT.md) adds isolated capture, decimal high-water preservation, durable custody/context/request operation identity, exact-load preflight and gated atomic hydration. Earlier statements that native ITEM capture is pending describe prior delivery scopes. Full SAVE/room orchestration and live-owner gates remain with their named tasks.

**Increment-3 extension, 2026-11-27:** Optional capacity/money requester bindings,
whole-plan physical admission, explicit fitting transfer and typed monetary
participation are defined in the [capacity/tender contract](ITEM_CAPACITY_TENDER_CONTRACT.md).
The single possession store, existing whole-entry profile and identity retirement
rules remain authoritative. New physical records retain exact `weight_nanokg`
after construction/semantic microkg calculation; compatibility includes that
physical boundary. Legacy pending generic gold/special-content providers are not
promoted into currency. Historical increment-2-only pending-capacity statements
below describe that earlier delivery. Native SAVE and live integrations remain open.

IMP-017 increment 2 extends the CORE-composed ITEM construction authority.
`core.items.collections` is its owned collaborator. The only possession store
remains `construction_owner._possessions`; membership indexes hold references,
not independently mutable item copies. This is an owner service and DEV
diagnostic, not a playable inventory or native SAVE participant.

## Readiness, access and identity

Existing five-field construction requester contexts remain valid. Collection
requesters add a sixth field `collections: {provider, types}`. CORE admits the
actual ready session requester, whose weak binding expires with the session.
The provider key is an explicit versioned semantic contract key; `types` is a
unique list of published type keys with that provider. A requester implements:

| Method | Contract |
| --- | --- |
| `collection_now()` | Absolute native game milliseconds, integer 0..2^53−1; TIME adapter in a future real composition |
| `collection_revision()` | Nonnegative integer 0..2^53−1; changes whenever staged access/admission/state authorization changes |
| `collection_intake(request)` | Pure semantic grant preparation; explicit `{ok, properties}` with complete per-unit physical properties, no default substitution |
| `collection_state(request)` | Pure preflight for the named semantic type, retained contents, bindings and action; explicit `{ok, kind/reason}` |
| `collection_admit(plan)` | Pure combined admission for each affected collection. Receives detached complete before/after entries by default and returns explicit `{ok, kind/reason}`. |
| Optional `collection_admission_context_only(header: Dictionary) -> bool` | Return true only if this decision needs no entry data. The header contains session, operation, action and a detached collection record. |

**Individual grants, 2026-12-21.** During plan admission ITEM calls the
optional selector on its own detached header, checks the live requester,
then calls `collection_admit` once per affected collection. A true result
omits both `before` and `after`. Absence or false supplies the complete
lists. The selector is pure, subject to the same lock and provider revision,
and confers no access. Only the exact stock local and M2 player providers
opt in by default. Derived providers retain full rows unless they opt in.
No change to the published collections schema, custody, capacity,
freshness or native SAVE contracts is required. See the
[measured grant path](evidence/IMP-017-INVENTORY-GRANTS-2026-12-21.md).

Callbacks may reject; they perform no equipment, LAW, QUEST, MAGIC, settlement
or item-use effects. Such an operation needs its actual owner's coordinated
interface. No implicit unequip, effect removal, legalization or quest transition
is supplied. Equipped mutation fails with `required_equipment_transition`.
Unavailable required semantic providers fail. Controlled providers qualify
these preflight interfaces, not the corresponding gameplay integrations.
Responses must be plain detached data with a boolean `ok`; failures require a
stable `kind`, and an optional reason must be text. Malformed responses become
`provider_failure`. Partial batches skip only the declared ordinary exclusion
kinds; all other failures stop with retained technical recovery facts.

Collection creation allocates `{category: container, number: decimal}` from the
same branch allocator as item/stack identities, with independent per-category
high-water counters. The complete unsigned range is 1..18446744073709551615;
zero remains invalid. Decimal comparison uses digit count then equal-length
ASCII order, never floats. Category order is ASCII ascending, then numeric
component. That is also the retrieval and automatic-survivor order.

When requested, admission builds separate detached before and after lists
from ITEM's ordered membership index. Pending numbers sort numerically
after issued numbers within their category. After commitment a single
membership change removes, appends or inserts at the numeric position.
An unchanged identity keeps its position. Multi-entry plans rebuild the
order from committed membership. Validation-only callers can
request the live context decision without copying the grant pool. This
repeats all access checks and preserves provider callbacks. Public reads
still return detached data. See the [return checks](evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md#return-performance-follow-up).

Collection access requires a current requester binding for its custody/context.
One requester may bind multiple explicit contexts. A destination can use another
of those contexts; successful custody becomes its owner/context/container tuple.
Possession IDs, query results and detached projections grant no mutation rights.
Insertion admits initial construction custody directly; it is not a second
grant or a copied possession. `insert` cannot extract from a different collection.

## DATA and RULE

`item.collections:policies` publishes through normal DATA/MOD add/replace/patch,
captured loose precedence and actual menu commitment. It is registered with
construction's full ordinary adapter composition. Baseline category policies
are project-authored from approved RULE-025, with provenance in each record.
No source file, reference implementation or classic data is modified.

Type records declare schema, provenance, eligibility, cap, semantic provider,
representation, contents schema, instance restriction overrides and state rule.
Template policy records use `template-<stable-profile-key>`, name their construction
profile and type, and explicitly replace both eligibility and cap. Missing or
conflicting references fail DATA validation. Type defaults permit ingredients,
potions, books, gold, arrows and oil; equipment defaults deny. Pending special
type providers are explicit, not structural records promoted to live contents.

The selected `item.eligible` hook uses `item-formula-v1`, Dictionary→integer 0/1.
Input has exactly `default`, nullable `template`, `restrictions`, and four typed
instance flags: equipped, quest, enchanted, summoned_nonarrow. Template allow
and deny both replace the category result; instance restrictions apply last.
Output validation prevents a hook from bypassing an undeclared restriction.
Selected failure has no fallback. Results expose layers, reason and provenance.
Queries allocate/draw/mutate nothing. Eligibility is not pair compatibility,
access authorization, cap admission or permission to use an item.

The [Inventory mod review](evidence/INVENTORY-OPTIMIZATIONS-MOD-REVIEW-2026-12-21.md)
clarifies that eligibility returns the selected template's declared
`provenance` when an override applies. The type's own provenance stays
in `contract.provenance`. DATA retains per-field contributors. Invalid
type or construction references identify the contribution that wrote
that field, allowing a separate valid patch to survive explicit recovery.

`homogeneous-per-unit-v1` state has exactly these fields:

| Field | Meaning |
| --- | --- |
| `representation` | The declared homogeneous per-unit representation |
| `contents` | Complete declared key/text/integer/boolean or key-set payload fields |
| `knowledge` | Stable-key → boolean facts, per unit |
| `resources` | Stable-key → nonnegative integer, **per unit**, not a shared stack pool |
| `provenance`, `bindings` | Stable-key → string source/owner references |
| `expiry` | Absolute native game milliseconds; 0 means no expiry, summoned requires nonzero |
| `equipped`, `quest`, `enchanted`, `summoned` | Explicit booleans, never inferred from display names |

`exact-per-unit-v1` compares all these facts. `set-content-v1` additionally
declares `key-set` fields as unique unordered stable keys (maximum 256); only
their detached comparison keys are sorted. Different sets remain different.
This provides a complete supported type-aware compatibility extension without
discarding information. Text payloads are limited to 16,384 characters;
content/resource integers to 0..2147483647. Unknown/missing required fields fail.
Stack-wide pools and heterogeneous units have no allocator/selector in v1 and
reject explicitly. Splits retain per-unit resources, so Q units with R charges
each still have Q×R charges across both results. No refill/reroll occurs.

Compatibility explicitly includes definition, profile, type/kind, category,
material, persistent style/dye, condition/max condition, per-unit value/weight
and semantic state. It excludes possession identity, custody, revisions, receipts,
wearer body and derived visual mapping. Both sides must be eligible. Summoned
versus ordinary, differing expiry, contents, knowledge, charges and provenance
remain separate. No generic whole-projection comparison is used.

Construction now permits mod-enabled multiple quantities while preserving its
declared item/stack identity category. Existing identities are never retyped.
An authorized semantic `intake` is a narrow provider grant with explicit profile,
type, quantity and complete state. It creates a semantic record in initial
custody; it does not invoke potion/book/currency behavior or derive contents
from structural records. The provider must supply exactly value, weight_microkg,
condition, maximum_condition, material, style and dye. Numeric properties are
nonnegative integers up to 1e9, condition cannot exceed maximum, and weight is
converted from millionths of a kilogram. Missing properties reject before grant.
Semantic intake and persistence share `semantic_properties_reason`, so restored
per-unit properties retain these same supported ranges and stable-key rules.
The record retains `contents-runtime`, `capacity`, `tender`, `save` consumers
pending; physical value is not a currency valuation or settlement contract.
Construction recalculation/appearance/copy helpers reject
semantic records instead of substituting equipment behavior. Ordinary admitted
copies remain fresh authorized grants in initial custody, awaiting admission.
Pure recalculation uses validated current possession access, including after a
cross-context transfer outside the destination's construction grant pool. It does
not expand that grant pool or copy permission. Foreign/obsolete custody still fails.

Semantic provider/version keys and supported state rules are declared through
`StartupProviderBoundary.declare_item_collection_semantics` before DATA source
preparation. Duplicate, malformed, unavailable or late declarations fail.
DATA rejects type records naming undeclared keys/rules. Fixed `pending.*` baseline
keys describe explicitly unavailable special integrations and cannot bind a live
requester; an actual provider needs its supported declaration and a mod-published
type selection. This is a narrow readiness inventory, not an executable loader
or a second eligibility-policy override registry. Current custom providers are
controlled DEV compositions; executable MOD activation remains its existing gate.

## Requests, planning and commitment

`execute(requester, request)` requires session, context, stable request and action.
Unknown fields fail. Create additionally names a unique collection name within
the context. Insert/transfer name ID, quantity, destination and mode; target mode
also names the single destination ID. Split/consume name ID and quantity.
Batch names source/destination, mode and explicit batch_mode. There is no
clear/replace/import/native restore endpoint.

Quantities are positive integers 1..2147483647. Cap 0 means no gameplay cap;
positive caps have the same integer bound. Uncapped overflow rejects rather than
spilling into another entry. Capped automatic insertion fills stable-ID compatible
entries then creates capped remainder entries. Automatic insertion skips
the destination search when the resolved source rule already disallows a
merge. Explicit target mode always checks the target and is all into that
destination or rejection. No-stack skips merges but respects caps. A technical
staging limit of 65,536 new entries bounds a single plan; `plan_too_large` rejects
unchanged. This is separate from gameplay stack caps/carry limits.

Plans hold detached touched records. Source reduction and every destination fill
or new entry are staged together. Both ends' complete admission runs first.
After callbacks, session, retained source state/expiry and provider revision are
revalidated. The scoped operation lock rejects provider reentry, including other
construction mutations. All fresh identities are preflighted together, then
allocated together. Exhaustion burns no prefix. The callback-free owned commit
publishes quantities, custody and membership together, then retains its receipt.
Results enumerate changed IDs, before/after counts, custody and new/surviving/
retired status. No retired-reference alias is installed.

Full moves preserve identity unless fully merged. Partial movement leaves the
original on its remainder and allocates separated identities only as required.
Standalone partial split creates a fresh separate same-collection entry; it
never immediately remerges. Full-count split, including an ineligible singleton,
returns the validated original unchanged. Valid same-collection movement is an
explicit no-op after request/access/state validation. Consumption accepts exactly
one unit; final-unit removal retires the identity. None invokes effect/payment/
projectile/reward/use hooks.

Atomic batch validates cumulative plans and commits all or none. The separate
`stable_whole_entries_v1` take-what-fits profile uses stable typed numeric identity,
whole source entries only, skips ordinary exclusions and stops on technical
failure. It does **not** partially move a final entry or optimize packing. Each
completed move persists. Results retain exact moves, remaining quantities and
failure/not-attempted reasons; retry returns retained progress, never repeats
completed moves. A new explicit request may recover remaining current entries.

Request identity is requester/context/session scoped. Conflicts with construction,
copy or retained generation reject. Successful/no-op/partial results are detached
and retained before caller reentry. Ordinary precommit rejection leaves both ends
unchanged. Scope retirement clears operations, indexes and weak authorization.
No native capture/restore/no-replay claim follows from these session receipts.

## Queries, performance and gates

`projection` returns detached collection/entry state. `query` accepts only profile,
type, quest/enchanted inclusion booleans and summoned_first. Ordinary selection
uses maintained numeric identity order and stops at the first valid match.
Summoned preference uses earliest absolute expiry then identity, before ordinary
fallback. Expired candidates are excluded without cleanup. Invalid filters,
unavailable collections, missing definitions/provider errors and no_match are
distinct. Commitment always revalidates a prior selection.

Locked policy lookups cache only per-profile/type DATA records for the session;
they do not copy the entire catalog or reuse a candidate across publication.
Membership order is owner-maintained; display sorting cannot choose survivors.
Admission projections deliberately cover each complete affected collection.

Maintained qualification is `item-collections` / `item-collections-v1`, through
independent `verify_headless.ps1` and `verify_rendered.ps1`. The rendered suite
shows actual owner transfer results using a simulated diagnostic control signal;
it is not physical-device or playable-inventory testing. See increment-2 evidence
for frozen inventories, measurements, source identities and remaining checks.
Increment 3 owns real carry/wagon/tender, increment 4/native SAVE actual durable
snapshots; live equipment/loot/quest/trade/starting grants retain their named gates.

## QUEST custody in IMP-029

[QuestCustody](../../main_project/scripts/item/quest_custody.gd) is an ITEM
component. A link names the exact possession, instance, role and allowed
operations. The flag alone is insufficient. Separate read-only carried-unit
counts from transferable selections. Review holds no inventory lock. The
final collection transaction checks quantity, state, capacity, recipient
access and exact selection before allocation or removal. The recipient is
a scripted surrender destination. There is no general NPC trade or resale
inventory here. Equipped gear stays equipped.

A marker retains the possession without a view. A permitted outdoor transfer
keeps the original pile deadline. Releasing protection checks any overdue
work. Missing identity or unknown custody blocks disposition. Reclaim
touches only named possessions. Permanent conversion retains ordinary
properties and revision tracking. See [command settlement and release](../../main_project/scripts/quest/EXECUTION.md#resource-ownership-and-release).
Active QUEST capture remains unavailable.

## Permanent rewards in IMP-031

[ITEM reward custody](../../main_project/scripts/item/quest_rewards.gd)
holds a fully constructed ordinary unit or homogeneous quantity under
its typed ID and exact QUEST operation. It remains outside possession,
equipment, piles and linked evidence until full collection admission.
Use normal planning, stack caps, revisions and final access checks.
At commitment the receipt maps the reserved source to actual changes,
including merge or split. Retire the reservation at transfer and release
delivery evidence after QUEST consumes it. No quest marker on delivered
stock. The held unit can outlive the quest only under its explicit
terminal authorization. Native restore awaits IMP-038.

## IMP-029 evidence custody

A linked readable book for a specific dead foe has one exact owner
and container. ITEM verifies the current quest operation and CHAR-backed
body association before allocating the unit. Insertion updates membership,
ordered IDs, serial, link and revision in one ITEM transaction. It never
merges a unit or uses player capacity for the destination. The private
container is unreachable until COMBAT publishes readiness. Original work
reconciles against that exact membership. Repeated late operations use
the outstanding ITEM delivery until the task consumes it. A completed
grant cannot be reissued under a second ID for the same resource.

Taking the unit requires the current body lease, normal player destination
and a valid quest event. Existing access, capacity, revision and pickup
guards still apply. Ending protects in-use bodies and reclaims only the
linked IDs, or clears their quest restriction in place. Unrelated units
and previous pickups survive. See [the owner details](../../main_project/scripts/quest/EXECUTION.md#death-and-ending).
