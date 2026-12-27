# IMP-037 Increment 2 · Merchant access and stock

Implement **only [IMP-037 Increment 2](../tasks/IMP-037.md#approved-trade-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first, Godot 4.7.2. Follow
[AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, resolved data, playable UI, supported native
restore, maintained focused tests, evidence, author documentation and a
closing mod support review with repairs. Script paths below start at
`main_project/scripts/`.

## What the player should be able to do

Use an ordinary created character in Gothway Garden. Follow the
[shop route and aim points](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#try-the-shop)
at First Class Supply Store. Replace the documented unavailable responses.

1. On a day other than Sun's Rest, enter through the east door from
   06:00 inclusive to 23:00 exclusive. Select **3** and click to inspect.
   Select **2** and click each tall shelf
   (`record-00652`, `record-00653`) to open that shelf's actual merchandise.
   Browse, inspect, select an eligible quantity and back out. The two
   shelves keep separate contents even with identical models or rolls.
2. Grab or Talk to Uthywyr Ashford and choose **S / Sell**. Show what
   this merchant accepts from this character and why a selection can
   fail. Keep dialogue reachable. An absent merchant prevents that sale
   route while both authorized shelves still work. The low cupboard
   `record-00651` remains private.
3. Leave, return, save, quit and use **Load Game** in a fresh process.
   Check the same instances, knowledge, quantities and empty results.
   Advance to the next eligible day and see one new retained generation.
   Do the equivalent through a qualified guild supplier.

Browsing ends at checked selection. No transfer, binding quote, payment,
practice, theft, free loot, pretend checkout or success message. Stock
must be usable through the normal game without a console or test service.

## Authority and limits

Recheck HEAD, working changes, task, roadmap and current evidence.
The user accepted [ITEM](../evidence/IMP-017-ACCEPTANCE-2026-11-28.md),
[placed interactions](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance),
[guild benefits](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance),
[regional projection](../evidence/IMP-062-3-REGIONS-2026-12-26.md#user-acceptance)
and [Increment 1](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance)
through `c1bafe1c`. [Physical gold](../evidence/PH-14-G1-2026-12-05.md)
qualifies ITEM operations with a controlled coordinator. Live settlement
remains open.

Read [ECON-001](../../design/systems/ECON/ECON-001.md),
[ECON-002](../../design/systems/ECON/ECON-002.md),
[ITEM-021](../../design/systems/ITEM/ITEM-021.md) D01–D09 and the merchant
portion of [UI-017](../../design/systems/UI/UI-017.md), including
[decisions](../../design/GAMEPLAY_DECISIONS.md#econ-001-interview-decisions).
Follow the [task prerequisites and GADs](../tasks/IMP-037.md#prerequisites-and-proposed-integration)
and applicable [approved decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
Use the [indexes](../../indexes/README.md) for MOVE-020/022/023, NPC-004,
FACT-014, ITEM-003/005–007/020, RULE-001/003/026 and UI-015 at their
boundaries. Map acceptance criteria to existing evidence, new real paths,
controlled checks and later joint checks.

ECON must return a detached, revisioned selection with the exact route,
provider if required, establishment, service, stock source, item, quantity,
eligibility and price inputs including region, quality and policy. Give
future callers one revalidation path. Keep unavailable market data explicit.
Increment 3 needs real [RULE-022](../../design/systems/RULE/RULE-022.md)
initialization, daily changes and [regional exchange](../../../main_project/scripts/time/SCHEDULER.md#regional-exchange)
feedback, recovery and restore before RULE-021 / ECON-003 baskets,
prices, tender and renewed acceptance. Never substitute a normal multiplier
or the controlled market. Increment 4 owns ECON-004/005 atomic delivery,
depletion, sale custody, payout, credit, practice and recovery.

## Connect the existing entry points

- Follow [placed policy](../../../main_project/content/scenarios/ph_crossing.json),
  `data/classic_building_policy.gd`, `data/placed_policy.gd::classify`,
  `loc/room_population.gd::_fixtures`, `move/world_interaction.gd::_fixture`
  and `world/fixture_access.gd::context`. Preserve the occurrence-specific
  stock key through unload and return. Read actual building type and
  quality. Keep merchant, property, actor and stock identities distinct.
- Only tests currently bind the fixture participant. Compose a production
  shelf owner through `world/local_session.gd`. The shared weak binding
  also expects property revision, context and private inspection. Separate
  or compose these responsibilities without granting property or LAW access.
  `browse` installs its offer only after the participant returns and
  access is rechecked. Redeem it once via `confirm_shelf` before admission.
  Never publish stock from the preliminary callback. Use `close_shelf`
  for abandoned offers. Recheck the original hit, reach, occlusion, shape, room
  incarnation, requester, permissions and revisions after callbacks and
  on selection. Close on dismissal, invalidation, crossing or retirement.
- Use `world/building_routes.gd::hours` and `status`, current TIME,
  applicable holiday, access and `econ/provider_access.gd::regional`
  for the exact provider/service and regional phase. Keep entry locks,
  shelf authorization and staff availability separate. Forced entry
  grants no shopping. Fresh unauthorized attempts follow MOVE-022.
  A stale selection can never start theft. Info, hover, prompt, No,
  Escape or denied access must never draw stock. Private Yes still
  needs a real inspection authority. Wire household generation into
  `world/fixture_access.gd::open` after authorization. Test this through
  a scoped inspection participant until IMP-043 supplies LAW.
- Follow `npc/placed_people.gd::request` through offer, speaking,
  QUEST interception and confirmation. In `npc/conversation.gd::_choose`
  dispatch the existing Sell choice to ECON for both `sell` and
  `sell-repair`. Preserve Talk, refusals, cancellation and unrelated
  services. Respect explicit actor versus establishment profiles and
  authorized operating contexts. Replacing staff requires fresh contact
  and preserves establishment stock. Recheck the actual reachable actor.
- `npc/guild_visit.gd::_service` currently leads to the paid
  `fact/benefits.gd::quote` and service confirmation path. Add a typed
  browse result without manufacturing a zero-price transaction. Keep
  FACT inspection and freshness checks, visibility, chapter, provider,
  rank, benefits and reservation release. Explain ordinary locked offers
  and conceal undiscovered ones. Respect [guild profiles](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#guild-benefits)
  and the [service inventory](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#source-and-policy-inventory).
  Test Mages items at 3, souls at 4 and enchanting at 5 without anytime
  entry. Mages and Fighters anytime entry starts at 6 where applicable.
  Keep Thieves and Brotherhood membership rules and Thieves resale at 2.
  In a valid after-hours hall a qualified reachable provider can serve
  without an extra shop cutoff. Hall access alone grants no service.

## Derive and retain the goods

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
against read-only pinned DFU 1.1.1. Verify actual callers, branches,
resource data and constructor inputs. Record coverage, provenance, license,
rounding and differences under PROJECT-DATA-D01. These are static leads.

- Trace `PlayerActivate.ActivateLootContainer` and `StaticNPCClick`,
  `RMBLayout.IsShop`, `DaggerfallInterior.AddFurnitureAction` /
  `MakeHouseContainer`, `DaggerfallLoot.StockShopShelf`,
  `StockHouseContainer` and `DaggerfallLootDataTables`. Reconcile
  placed shop types 0, 2, 5, 6, 7, 8, 9, 12, 13 with schedules,
  generation and buyer tables. FurnitureStore (7) has a buyer list
  and table but no shelf switch case, leaving an invalid one-byte pair.
  Use an explicit retained empty shelf by default given DFU's Furniture
  exclusion. Preserve furniture acceptance and replaceable pools.
  Document this correction. Missing or malformed profiles still fail.
- For ordinary eligible templates require rarity ≤ quality. Truncate
  `chanceMod * 5 * (21 - rarity) / 100` (20 and 5 give 16%). Follow
  RULE-001 with one draw even at 0 and 100. For books truncate
  `(quality + 3) / 5`, subtract one if at least four, then add two for
  the inclusive loop. Check general-store Horse and Small_cart, alchemist
  25% recipe, oil 5–20 with portable lights, appropriate material, dye,
  gender, appearance, magic and book construction. Stocking transport
  items adds no riding or wagon mechanics.
- For households use building and furniture texture record (verify
  model modulo 100), bands 0–1, 2–3, 4–10, 11–14 and 15+. Preserve
  weighted group choices, exclusions, clothing branches and the first
  item followed by halving continuation chances. Document approved
  probability semantics versus DFU's raw comparison at zero.
- Trace `DaggerfallGuildServicePopupWindow.GetMerchantMagicItems`.
  Each eligible loop yields `floor(quality / 2) + 2` items. At quality
  10 the full view has seven identified magic items plus a spellbook and,
  where entitled, seven soul traps (25% filled, empty value 5000).
  The soul-only view shows the same traps. Keep one retained daily source.
  Entitlement or opening order cannot leak, reroll or duplicate rows.
  Separate potion generation remains follow-on work.
- Use `DaggerfallTradeWindow.storeBuysItemType`, `FilterLocalItems`
  and selection handlers for independent resale policy. Check exact ITEM
  ownership, transferability, custody and available counts. Exclude
  equipped or protected goods and the in-use cart holding goods.
  At the general store test an unequipped weapon accepted and ordinary
  armor rejected. SellMagic requires enchantment regardless of identification.
  Keep unidentified properties hidden. Distinguish an explicit policy to buy nothing,
  empty stock, depleted stock and unavailable data. Apply the same checks
  to each supported caller.

Extend `item/loot_assignment.gd::assign`, `item/construction_owner.gd::prepare_generated`,
`data/item_spell_inputs.gd` and `data/magic_loot.gd` where appropriate.
Follow [assignment and recovery](../LOOT_ASSIGNMENT_CONTRACT.md#preparation-commitment-and-recovery)
and [special loot](../evidence/PH-SPECIAL-LOOT-2026-12-20.md). Implement
missing required construction through ITEM. Use explicit pools, level,
appearance and isolated randomness. No dungeon reset semantics, global
player reads, implicit inclusion of all registered items or placeholder goods.

## Changes of day, custody and SAVE

- ECON owns service eligibility and commerce context. ITEM owns generated
  instances, stacks, custody and provenance. Resolve lazily on authorized
  access by stable source, generation policy and calendar day. Retain
  emptiness and actual depletion. Across years or missed days resolve
  only the latest due replacement. Defer while a selection or pending
  operation is live, then invalidate stale intents safely. Never silently
  retarget a selection across midnight.
- Stage and validate all additions, retirements and links before changing
  stock or its successful marker. On overflow, interrupted construction
  or invalid disposition retain old stock and required assigned decisions
  for exact retry. Lost replies and repeated notifications cannot add
  twice. Release acknowledged work per [state lifetime](../STATE_LIFETIME_POLICY.md).
- Preserve deposits, protected additions, ownership and legal consequences.
  Keep distinct provenance even for stack-compatible items. Follow
  `item/visit_custody.gd::property_kind`. Check the specific house or
  ship. Owned storage defaults to persistent, unstocked contents. Require
  explicit disposition on ownership changes. Define merchant-sold custody
  separately with retirement and no stock buyback. Validate optional
  resale policies including owner, buyer, goods, shared quantity, terms,
  period and expiry. Exercise with controlled ITEM custody until Increment 4.
- Trace `session/session_lifecycle.gd` and `session/m2_entry_provider.gd::_initialize_m2`.
  Preserve `core.economy` (`econ/accounts.gd`), N → Gold and
  [regional accounts](../SAVE_NATIVE_OWNER_CONTRACT.md#regional-accounts).
  Use the same character/session, including regions outside political
  coverage. Extend `session/native_local_provider.gd` with versioned
  stock and custody links. [Occupied furniture](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture)
  and `world/fixture_access.gd::validate` / `links` currently cover
  private storage. Check distinct shelf and guild links including unloaded
  sources. Persist current facts, last success and supported unfinished
  work. Gate capture during unsupported operations and live menus.
  Preserve [QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
  Preflight before replacement. Reject missing, duplicated, incompatible
  or foreign bindings without harming the running game or save. Document
  version limits. Hydrate without new rolls or refresh, then evaluate
  overdue work at the next authorized boundary. Rebuild transient views.

## Presentation and targeted evidence

Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity) before
editing. Trace `DaggerfallMerchantServicePopupWindow`, guild dispatch,
`DaggerfallTradeWindow.OnPush` / `OnPop`, inherited inventory controls,
`GNRC01I0.IMG`, `INVE08I0.IMG`, `INVE10I0.IMG`, `INVE11I0.IMG` and
`SHOP00I0.IMG`. Compare settled stock Godot shelf and Sell renders
with corresponding DFU states using available captures and measured
geometry at comparable scale. Check art, layout, fonts, localized wording,
item disclosure, quantities, filters, scroll, shortcuts, mouse, sounds,
timing, focus, cancellation and return to play. Record the deliberate
browse-only limit and visual uncertainties. Keep enhancements opt-in.

Use short DEV-014 fixtures to put a production character outside the
store, inside a supplied room or hall, or just before a boundary. Drive
actual movement, activation, menus, owners, TIME, save and load. **No
full Privateer's Hold walkthrough.** A fixture may arrange prerequisites,
time, seeds and faults. It cannot stand in for the delivered route.

1. Smoke-test admission and resolved profiles first. Pin table rows,
   construction branches and probability boundaries. Exercise empty,
   malformed and rejected cases. Batch fixes before repeating real routes.
2. Extend [placed cases](../../../main_project/tests/placed_cases.gd).
   Replace hardcoded unavailable expectations only on supported routes.
   Retain negative controls with deliberately absent owners. Keep reach,
   occlusion, identity, privacy and callback assertions. Check a second
   generated shop via `town-market` and its three separate sources.
   Preserve the controlled 23:00 expiry, absent clerk and single-use
   checks in `town-placed-hours`. Exercise the real shelf owner separately.
   Extend the [guild cases](../../../main_project/tests/quest_politics_cases.gd)
   to reach a real merchandise provider. Test closing time, Sun's Rest,
   forced entry, absent and replaced providers, lost reach,
   rank loss, regional restrictions and stale UI after custody changes.
3. Through the actual ITEM owner arrange controlled partial and complete
   depletion without a public test setter. Check shared guild quantities,
   mixed deposits, duplicates, midnight while selected, missed days
   across New Year, failed refresh, exact retry and interrupted delivery.
   Compare IDs, quantities, draws, markers and unrelated coins, accounts,
   practice and legal facts. Distinguish this from completed trade proof.
4. Add focused stock writer and fresh reader coverage for ordinary and
   modded sessions, unloaded stock, corrected retry, corrupt preflight
   over a live game and save again. Verify independent characters, no
   stale callbacks and no state growth across repeated reopens.

Before editing record a [matched baseline](../TARGETED_VERIFICATION.md#compare-costs).
Compare lazy source lookup against eager generation. Check that idle
frames and Info do no generation or catalog scans. Measure first
generation, repeat opens, day change, capture time and size, preflight,
restore and release. Compare the existing
`town-market` route before/after with fixed input, then separately grow
visited sources and authored pools. Isolate timing. Use current adapters,
the same read-only classic install, cold disposable storage and normal
capture. Keep output roots from creation.

Select affected controls from this list (repo root, PowerShell 7).
Extend launchers narrowly for new cases. Run headless and rendered
independently. Crossing roots use `main_project/tests/.checks/ph-crossing-<mode>-<id>`.
For the existing property readers set `$writer` to the absolute matching
fresh `town-placed-mod` root with `crossing.json` and `user/saves`.
Those readers alone cannot establish new stock persistence.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-inputs
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-market
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-hours
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-property
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership sorcerer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-door
```

For shipped DATA domain, resource or record count changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
with [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling),
DATA opening, 32 zero seed bytes, normal capture and a fresh
`main_project/tests/.runs/launch-audit-headless-<id>`. Reconcile each
delta against source and [75 domains, 97 resources, 41,118 records](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#corrections-and-reuse)
before updating inventory. Repeat after corrections.

Keep IMP-031 rewards, IMP-036 full entry, IMP-038 joint restore, LAW,
banking, repairs, deeds and executable mod activation with their owners.
PH-25, comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release export
builds and qualification remain **deferred, awaiting explicit user
instruction and authorization** for the specific scope.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Exercise actual installed folder and ZIP packages and
a winning loose override through publication, playable interaction and
fresh restore. Show an authored combined menu and direct shelf sharing
quantities, provider-required access, changed guild hours, a custom shop
with changed or empty acceptance, replacement pools, refresh cadence,
disposition and localized text. Preserve stable IDs and action checks
through replacement UI. Demonstrate supported buyback visibility and
expiry on controlled retained goods without executing settlement.

Reject conflicting bindings, malformed distributions and missing source
or item dependencies with attributable diagnostics. Check a bad contributor
followed by an unrelated valid change. Repair via Retry, preserve the
later winner, fix in-scope findings and repeat affected cases. Supply a
working [author example](../../../main_project/scripts/mod/README.md).

Update IMP-037, touched owner, DATA and SAVE contracts, navigation and
progress. Run `& ./tools/validate_documentation_indexes.ps1`. Follow
[evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and the [prior ledger](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#verification-ledger).
Record commands, build and content identities, exact roots, grouped
outcomes, costs, repairs, reuse limits and remaining checks. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to this
task's understood inactive outputs. Report changed files, evidence,
compatibility limits, a short player route and open gates. Leave changes
uncommitted and stop for user review. Parent IMP-037 and M3 remain open.
