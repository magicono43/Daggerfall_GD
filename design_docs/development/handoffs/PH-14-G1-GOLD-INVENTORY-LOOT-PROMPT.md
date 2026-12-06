# PH-14 G1 — reusable physical gold, inventory and loot integration

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md` first. Apply the
repository's `implement-increment` workflow and timing/reporting instructions.

## Assignment and authorization

Implement physical gold as a reusable, properly owned inventory possession through
normal Explore Privateer's Hold gameplay: generation, corpse/container retrieval,
carried balance, quantity operations, ground drop and recovery, and native
save/load. Deliver working production paths and focused verification, including
repairs found at these boundaries. A helper-only money implementation or debug
grant screen does not fulfill this assignment.

This is **PH-14 G1**, a bounded enabling contribution to ITEM-008/009/020/022 under
accepted IMP-017/021, with PH-20 persistence and PH-22 presentation contributions.
It supplies reusable physical-money interfaces for later IMP-037 consumers; it
does not dispatch or complete full IMP-037. Full trade's unfinished prerequisites
are not prerequisites to this narrower coin/custody work.

Use `review-mod-support` for the focused currency customization review; this
assignment authorizes scoped repairs. Preparing this prompt starts no
implementation, tests or other chat. Issuing it authorizes the bounded work here,
not comprehensive qualification, exports, milestone acceptance or commits.

## Inspected prerequisites and concrete gaps

Preparation inspected clean HEAD `125a5fb270e21dfeeb3130ee5867333a29f53f16` on
2026-12-05. Inspect current HEAD/working tree and preserve later user work.

- [IMP-017](../tasks/IMP-017.md) is complete/user-accepted in its recorded scope:
  stable identities, possessions, collections, capacity, money/tender foundations
  and ITEM persistence. It already has physical coin records; do not create a
  second money subsystem.
- [IMP-021](../tasks/IMP-021.md) is complete/user-accepted in its component scope:
  source assignment, corpse preparation, targeting and retrieval. Its loot DATA
  already supports gold, explicit denomination selection and gold-formula units.
- [P4 acceptance](../evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md) establishes
  ordinary assigned loot, real corpse retrieval/custody, and settled native
  continuation. Its production scope excludes monetary participants. Current
  [custody contract](../M2_CUSTODY_PERSISTENCE_CONTRACT.md) describes that limit.
- [A1 delivery](../evidence/PH-15-A1-2026-12-05.md) and
  [mod review/repairs](../evidence/PH-15-A1-MOD-SUPPORT-REVIEW-2026-12-05.md)
  supply ordinary armor/material presentation. Preserve existing weapons, outfits,
  equipment, capacity, text safety and native restoration.
- `scripts/item/money.gd` already constructs denomination stacks, projects wallet
  counts, maps gold units and prepares physical tender. Its existing
  `_receipts`/`_committed_quotes` retention predates the current lifetime policy.
- `loot_assignment.gd::required_templates` rejects NPC gold profiles;
  `bind_enemy_constructor` requires an ordinary nonempty template pool. A valid
  gold-only profile must not need an invented ordinary item to satisfy these seams.
- `construction_owner.gd` ordinary inventory/encounter predicates exclude money;
  `session/native_local_provider.gd` rejects money contexts. ITEM's underlying
  persistence can represent money, but this is not proof of production readiness.
- `ui/inventory_classic.gd` has a placeholder Gold button. Name/Info/icon consumers
  assume ordinary construction templates; money has its own definition identity
  and nominal monetary value, while its generic `record.value` is currently zero.
- Existing remote transfer is usable infrastructure. Ground-drop placement,
  ownership and native linking must be inspected and completed where missing;
  do not claim they already exist merely because a container can be registered.

## Required authority and working entry points

Read relevant sections, expanding only for a concrete dependency:

- Task cards [IMP-017](../tasks/IMP-017.md), [IMP-021](../tasks/IMP-021.md), and
  [IMP-037](../tasks/IMP-037.md) for the later settlement boundary.
- `design_docs/design/systems/ITEM/ITEM-001.md`, `ITEM-002.md`, `ITEM-003.md`,
  `ITEM-005.md` through `ITEM-009.md`, `ITEM-020.md`, and `ITEM-022.md`.
  ITEM-009 is the currency authority; ITEM-022 explicitly requires reachable,
  atomically committed drops and durable nonempty piles. Check relevant
  ITEM-009/020/022 decisions in `design_docs/design/GAMEPLAY_DECISIONS.md` and
  approved GAD-02/06/08/10/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- [Capacity/tender](../ITEM_CAPACITY_TENDER_CONTRACT.md),
  [collections](../ITEM_COLLECTIONS_CONTRACT.md),
  [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md),
  [loot assignment](../LOOT_ASSIGNMENT_CONTRACT.md),
  [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md),
  [ordinary custody](../M2_CUSTODY_PERSISTENCE_CONTRACT.md),
  [SAVE reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md), and
  [state lifetime](../STATE_LIFETIME_POLICY.md).
- [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
  [bounded dependency guidance](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).

All paths below are relative to `main_project/`:

- Definitions/publication: `scripts/data/item_capacity_tender.gd`, `loot.gd`,
  `m2_scenarios.gd`, `scripts/startup/provider_boundary.gd`,
  `content/items/capacity_tender.json`, `content/items/loot.json`.
- ITEM: `scripts/item/money.gd`, `accounting.gd`, `construction_owner.gd`,
  `collections.gd`, `capacity.gd`, `loot_assignment.gd`, `persistence.gd`,
  `native_state.gd`; NPC: `scripts/npc/enemy_construction.gd`.
- Production composition: `scripts/session/m2_entry_provider.gd`,
  `native_local_provider.gd`, `scripts/move/world_interaction.gd`,
  `interaction_targets.gd`, `interaction_persistence.gd`, and the existing
  WORLD/LOC layout, placement and native owners they use.
- Presentation: `scripts/ui/inventory_view.gd`, `inventory_classic.gd`,
  `inventory_names.gd`, `inventory_info.gd`, `inventory_views.gd`,
  `scripts/av/inventory_art.gd` and shared text/media adapters.

## 1. One physical-money owner and reusable interfaces

Keep all physical coins in ITEM's authoritative possession store. Container
indexes, carried balances, HUD/UI totals and later payment plans are projections
or references. Do not introduce a separate mutable numeric wallet alongside coin
stacks. Preserve the distinction between physical coins, credit instruments and
bank balances. A balance display grants no wagon, bank or foreign-credit access.

Vanilla remains gold-only. Baseline gold is one gold accounting unit per coin,
one unit per gold-formula unit, initially **2.5 g per coin**. Obtain these from
validated definitions. Counts/values use checked integer arithmetic; physical
weight uses existing exact capacity units and rounding. No floats for money,
fixed 100:1 exchange ratios, implicit denomination swaps or weightless gold.

Provide narrow production owner requests for authorized source issuance,
inspection/count/value projection and physical quantity transfers. Reuse existing
contracts; adapt their capability split if necessary so a loot source need not
pretend to be a merchant with a successful quote/settlement service. Scope every
issuance grant to its actual source/generation, permitted profiles and lifetime.
The player inventory, UI, refresh, Info and native loader receive no general mint
capability. Later rewards/services must be able to use these owner boundaries
without writing `_possessions` or bypassing custody/capacity.

Keep existing tender integration compatible with the same live coin records.
Use a focused controlled coordinator to prove quote/prepare/commit consumes or
transfers these actual funds, rejects insufficient funds unchanged, and rechecks
stale accepted terms. This is interface qualification, not a fake live shop.
Do not expand into new trading, account, issuance/redemption or credit features.

## 2. Actual gold loot and inventory interaction

Enable gold through existing loot selection, explicit gold mapping and source
authorization. Bind at least one declared ordinary encounter loadout/source in
normal Explore Privateer's Hold to a replaceable gold-bearing profile, retaining
its existing ordinary loot. Record any authored demonstration amount/chance as a
project baseline, not a researched universal monster drop table. Also qualify a
valid gold-only profile and an empty result through real owner requests.

Gold must be assigned at the authorized source boundary, not on death, inspection,
reopening or load. Existing contents remain additive. Prepare the complete mixed
result before publication; unavailable selected providers cannot silently drop
coins, replace special outcomes or publish a shortened reward. NPC-to-corpse
transfer preserves the actual assigned coins rather than issuing another reward.

Make gold usable through the stock inventory and actual corpse/container pane:
meaningful denomination names/icons, quantities, monetary unit/value, physical
weight, carried balance and partial/full moves. Replace the Gold placeholder with
working balance/denomination and quantity interaction. It may reuse ordinary
stack rows and quantity controls; avoid a second inventory framework. Refresh all
projections from current ITEM state after successful changes. Never display
`record.value == 0` as the coin's face value or offer unsupported equip/consume.

Preserve stack identity/lineage and compatible merge rules. Different denomination
IDs cannot merge because their labels or nominal value match. Exact transfers
remain all-or-reject; only an explicitly selected Fit operation may move a smaller
quantity with clear remainder feedback. Use actual CHAR capacity, including exact
fills, overweight rejection and no double-counted balance weight.

## 3. Drop, world custody and recovery

Support an explicit positive quantity gold drop from the normal inventory. Under
ITEM-022, an ordinary drop prepares a **new reachable pile** and commits its
placement plus ITEM transfer together. Failed/blocked placement or cancellation
leaves the original funds intact. Closing inventory is not drop confirmation.
Deposit into an existing target is a separate checked transfer; proximity alone
does not merge piles. No physics throwing system is required.

Use existing WORLD/LOC/MOVE placement, target, reach, access, lease and content
interfaces. Supply the narrow missing ground-pile owner/native contribution if
necessary, rather than dropping a scene node with unowned contents. The result
must be visible, targetable and recoverable through normal Grab/inventory, including
partial pickup. Do not bypass property/quest restrictions with a blanket allowed
response; use the actual bounded ordinary unclaimed context and reject unavailable
required providers.

Nonempty piles retain stable world/container identity, placement and contents
through ordinary unload/rebind, revisit and native save/load. Do not remove them
on UI closure or scene teardown. Release empty disposable piles only after active
leases and required delivery/recovery end. Full PH exit/reset simulation is outside
scope; preserve the facts and owner hooks needed for later explicit reset policy.

## 4. Persistence, lifetime and later reuse

Extend actual fresh/native composition and validation narrowly for supported coin
contexts, source/corpse links and ground piles. Do not broadly declare every
semantic or money provider ordinary. Missing denominations, incompatible units,
weights/value definitions or required providers must reject preflight before
teardown, preserving the outgoing session. Maintain content locking and detached
projections. Schema advancement is allowed; no historical-save migration is assigned.

Save current coin quantities, definition/unit/custody identities, stable source
assignment including empty state, and current pile placement/contents. Load binds
real owners and hydrates those facts without intake/grant callbacks, loot RNG,
fresh-entry grants or completed payment replay. Old-session quantity prompts,
requests and target incarnations cannot act in the restored session.

Audit the money paths this work activates against `STATE_LIFETIME_POLICY.md`.
Replace accumulating completed money intake/tender receipts and committed-quote
indexes with scoped current-operation/cursor handling at their owning boundaries.
Keep only assigned decisions/committed outcomes still needed for actual unfinished
delivery; release them and associated indexes when required consumers finish.
Do not retain permanent quote/request histories, caps, replay trees or hash chains.
If unfinished settlement is unsupported by this production slice, saving rejects
until settled; do not invent cross-load recovery success. Preserve supported
existing owner recovery where it is actually qualified, with explicit release.
Do not refactor unrelated legacy owners.

Document each new/changed retained record's owner, purpose, consumers and release
condition. Explain how later ECON/QUEST rewards and payments access the same coin
store, and which permissions/integrations remain deliberately unavailable.

## 5. Mod support and presentation

Trace shipped definitions -> installed add/replace/patch -> captured loose
precedence -> validation/atomic publication -> ITEM/loot/UI -> native restore.
Exercise actual installed/captured-loose inputs, not only helper dictionaries.

Make denomination names, singular/plural or quantity formatting as needed, icons,
weights, unit values, gold mapping and source selection authorable through the
existing DATA/text/media boundaries. Choose a small coherent schema extension
where current definitions lack presentation; keep monetary identity separate from
labels/art and record provenance/licenses. Reuse source-backed coin art through
existing adapters without editing or redistributing external classic data.

Verify non-English labels/glyph fallback, long names and literal inserted `%`/
braces without macro re-expansion. Required missing/wrong-kind presentation or
monetary records reject atomically when their consumers require them. Qualify a
controlled mod with at least two denominations of distinct identity, value and
weight, an explicit accounting/gold mapping and different labels/icons. No extra
vanilla currencies or universal exchange market is requested. Unsupported or
nonintegral generation conversions reject truthfully without rounding/minting.
Cosmetic overrides must preserve count, value, physical weight and custody.

## Focused acceptance and verification

Use disposable storage, current Godot 4.7.2 interfaces and maintained assertions.
Add focused coverage at the integration boundaries that previously rejected or
misrepresented money. Independent authorized reads/headless work may overlap;
keep input-sensitive rendered work and competing mutable fixtures isolated.

1. Mixed and gold-only source assignment publishes complete results; empty results,
   retries, death, inspection and reopening neither mint nor reroll. Missing money
   authority/provider rejects without partial reward publication.
2. Stock inventory retrieves/deposits/splits/merges exact supported coin quantities,
   shows correct denomination balance/value/weight, and honors exact capacity,
   explicit Fit, insufficient quantity, invalid/overflow amounts and stale state.
3. Normal Gold control drops a selected quantity into a reachable targetable pile;
   recover part/all through production interaction. Inject failed placement and
   stale target/access; verify unchanged rejection and count/value conservation.
4. Independent fresh-process writer/reader runs preserve untouched/partial/empty
   source state, carried and dropped counts, identities/lineage, placement and
   aggregate physical weight. Restoration does not grant or replay. Incompatible
   definitions/providers fail before outgoing teardown; stale UI cannot mutate.
5. Same live coins fund the existing controlled tender boundary; stale/insufficient
   plans reject unchanged. Inject outstanding delivery where supported, retry only
   unfinished work, then assert completed processing records/indexes disappear.
   Repetition must not cause money bookkeeping to accumulate.
6. Installed/loose denomination and presentation overrides reach actual consumers;
   malformed references, missing required labels, incompatible units, unsupported
   providers and unrepresentable gold mapping fail atomically.
7. Run separate focused headless and rendered checks. Rendered checks exercise
   actual stock Gold/quantity controls, pointer and keyboard/controller focus,
   cancellation, long-label readability, icons, modal holds and world recovery.
   Preserve ordinary armor/equipment and directly affected encounter behavior.

Useful existing coverage: `main_project/tests/item_capacity_tender_cases.gd`,
`loot_assignment_cases.gd`, `m2_custody_cases.gd`, `custody_delivery_cases.gd`, and
their inventories; launchers `main_project/tools/verify_headless.ps1`,
`verify_rendered.ps1`, `review_loot_assignment.ps1`, `review_world_retrieval.ps1`
and `review_inventory.ps1`. The loot review currently supports `-Headless` and
independent rendered `-Check`, with `-ClassicSource` and `-TimeoutSeconds`.
Inspect current selections first; extend a focused maintained route instead of
running every legacy course or treating an old history assertion as authority.

**Deferred, awaiting explicit user instruction and authorization:** comprehensive
feature/project qualification, broad integration/regression/performance matrices,
full PH corpus checks and Windows debug/release exports. Preserve existing
deferred gates; do not count them as passing or infer whole PH-14/20, IMP-037,
SAVE/M2 or milestone completion. If publication or point-query paths change,
perform proportionate complete-composition cost checks required by AGENTS.md,
without expanding into a broad sweep or repeatedly copying the whole catalog.

## Exclusions and delivery

No shops, prices/bargaining, banking, credit issuance/redemption, loans, currency
exchange service, real wagon integration, quest reward engine, theft/law simulation,
full creature population/loot rebalance, all eight treasure-marker bindings,
special-item constructors, full New Game, or full PH reset/exit implementation.
Existing credit/provider definitions must not be silently enabled as playable.

Update affected owner contracts and PH/task execution links with a compact
`design_docs/development/evidence/PH-14-G1-YYYY-MM-DD.md` report: final behavior,
data/provenance choices, owner/lifetime/SAVE boundaries, exact focused evidence,
human review route, mod findings/repairs and remaining integrations/deferred gates.
Do not rewrite historical acceptance or mark the parent trade task dispatchable.

Preserve compact logs/reports and reviewed captures; clean only understood inactive
task outputs following [run-artifact cleanup](../RUN_ARTIFACT_CLEANUP.md). Leave
changes uncommitted for the user's GitHub Desktop review. Report changed files,
verification and remaining issues, with actual completion or stop time in EST.
