**[Playtest W, 2027-01-01](evidence/M3-PLAYTEST-02-W-2027-01-01.md).** The PH Imp's empty equipment plan still admits its ordinary D assignment. A keyed enemy's single 3% supplement and a placed N pile's 4% supplement each select one dose on success. Neither corpse preparation nor inspection adds a roll. These are replaceable stock profile values. The audit changes no interface.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** The [live
tables and stage order](../../main_project/content/items/LOOT_PROVENANCE.md#special-loot-and-use--2026-12-20)
supersede partial profiles below. A generated pool lists ITEM construction
IDs. An `item.magic-v1` pool lists dated source-backed power IDs and
ordered base-pool arrays keyed by source group. Duplicate array elements
are weights. Continuous powers may select from `wearable_groups`. A new
definition changes no probability until explicitly selected. DATA checks
each reachable leaf, including undrawn player forms. ITEM caches only
template membership for the locked registry, ticket and player form,
released on retirement. It rolls the power, weighted group entry and base
within MI before any property construction. All results, including every
supplement, must be valid before a single additive commit. An explicitly
missing provider or rejection keeps the outstanding assignment. After
delivery only current source and custody facts remain. See the focused
rejection and exact retry selector in the linked evidence.

**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**Current lifetime / P4 implementation rule, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). Existing loot/corpse/retrieval implementations contain legacy completed processing records; they are not templates to preserve. P4 must release fulfilled assignment/cleanup/transfer/follow-up work and corresponding indexes in the paths it activates, retaining only actual current death/custody/items, minimal once-assigned source facts (including empty loot), and genuinely unfinished work. Schema breaks are allowed; old-save/history-course compatibility is not required. This documentation change implements none of that runtime cleanup by itself.

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

# Assigned loot — IMP-021 Increment 1

## Player weapon selection, 2026-12-20

`item.player-weapon-v1` uses the same complete player forms, live grants
and assignment lifetime as armor and clothing. Stock WP links to
`ph-player-weapons`. Every form selects the same 19 ordered candidates.
Melee weapons and both bows use the mapped body. Stock construction
selects archive 233 for women and 234 for men across all races. A mod
can redirect any race and gender pair independently.

The provider also requires a separate `ammo_body` construction ID. After
one candidate draw, ITEM checks the selected construction template's type.
An `ammo` candidate uses `ammo_body` regardless of position or template
ID. Stock arrows retain `male-human` and the shared 207/16 artwork.
DATA checks weapon candidates against the form body and ammunition
against the declared ammunition body. Other types reject. A direct
`item.generated-v1` pool continues to use the source body for every
candidate. See [mod examples](../../main_project/content/items/LOOT_PROVENANCE.md#fixed-overrides)
and [weapon checks](evidence/PH-PLAYER-WEAPONS-2026-12-20.md).

## Player armor and clothing selection, 2026-12-20

The optional `item.player-armor-v1` and `item.player-clothing-v1` providers
use separate `item.loot` pools with `forms[race][gender] = {body,pool}`.
Each playable race requires both genders. Each pair must resolve directly
to an `item.generated-v1` pool. Every template must match the provider's
item type and support the mapped construction body. Armor includes shields.
Missing, recursive, special-provider and incompatible links reject during
DATA preparation even if the form is never drawn. Mapping two player
forms to the same compatible body and pool is allowed. See [stock bindings
and fixed overrides](../../main_project/content/items/LOOT_PROVENANCE.md#player-armor-and-clothing).

Preflight before CHAR entry can inspect the full candidate set. Fresh
WORLD and NPC construction grants use only the applicable form's candidates
alongside other required pools and gear. NPC supplies selected gear and
loot profile IDs. ITEM resolves each profile once per NPC grant for both
templates and coin authority, sharing one CHAR lookup across mapped pools.
On the first mapped selection ITEM reads the current CHAR appearance
projection. It pins the race and gender for all selections in this
assignment and carries each chosen body, pool and template
through construction and retry. The map consumes no entropy. Probability,
repeat rules and the independent authored source body and level stay
unchanged. Ordinary direct pools still use the request body. This is an
explicit profile choice, never a fallback for missing appearance.

`loot.assign` takes no caller-supplied player appearance. The detached
`diagnose` path takes an explicit `appearance` with `race` and `gender`
for player-mapped selections. It never reads the live actor. No new
completed receipt or save field is added. Transfer, equip, death and
restore use the constructed item's own body, dye, style and identity.
See the [armor checks](evidence/PH-PLAYER-ARMOR-2026-12-20.md) and
[clothing checks](evidence/PH-PLAYER-CLOTHING-2026-12-20.md).

## Ordinary dungeon pools, 2026-12-20

See the [source comparison and mod example](../../main_project/content/items/LOOT_PROVENANCE.md)
and [play evidence](evidence/PH-LOOT-2026-12-20.md). The initial partial profiles
use independent WP, AM and eligible CL rolls. WP includes arrow stacks
as one of 19 choices. The explicit ammunition pool remains available to
authored stages. The stock pile no longer adds a second arrow chance.

During DATA publication, every generated candidate must admit the possible
constructor outcomes, including the configured armor categories/materials,
neutral ammunition and clothing dyes. Explicit-only construction may be
narrower. Each referenced category and stage must support its declared
level context and the applicable source or mapped body, including undrawn
ones. Population requires resolved, supported providers. A declared pending
treasure provider retains the selected result and blocks publication if
drawn. Table, pool and stage links are independently typed.

These checks run on the candidate, before ITEM rolls. Selection, issuance,
acknowledgement and current facts retain their existing release conditions.
An incompatible content lock rejects restore. No reroll or migration is
introduced.

## PH-14 G1 physical-coin source extension

The [G1 delivery](evidence/PH-14-G1-2026-12-05.md) enables actual NPC mixed,
gold-only and empty profiles without inventing a construction template. Required
templates and selected denomination are separate projections. Monetary selection
must belong to the supported resolved accounting/custody mapping; nonintegral
conversion rejects without rounding or shortened publication.

NPC money authority checks the actual unfinished source/generation assignment,
selected denomination and exact converted quantity. Its `loot` capability is
distinct from custody/intake/tender; committed sources, UI and native loaders have
no general issuance grant. Current assigned/empty facts and original source
provenance survive death/custody/native restoration. Completed source delivery
work is released under the existing assignment lifetime; no death/load reroll.

**IMP-023 Increment 2:** The [native owner contract](SAVE_NATIVE_OWNER_CONTRACT.md)
composes original NPC assignment/gear/loot receipts with actual ITEM custody and
corpse/interaction outcomes. Native hydration neither reassigns contents nor
repeats committed transfer operations. Unfinished required work still rejects.

Implemented, targeted-verified and [user-accepted](evidence/IMP-021-INCREMENT-1-ACCEPTANCE-2026-11-30.md), 2026-11-30. See [execution evidence](evidence/IMP-021-INCREMENT-1-2026-11-30.md). This contract covers assigned contents,
not corpse readiness, access, retrieval or parent/milestone acceptance.

## Ownership and authorization

`construction_owner.loot` is an ITEM collaborator. The only possession store and
membership indexes remain ITEM construction/collections. DATA owns
`item.loot:catalog` (`loot-v1`); RULE owns pure chance/scaling mappings and the
existing material hooks. CORE supplies ITEM's requester-scoped `loot` RNG source.
UI/AV only query committed results. No process-global random source or per-call
reseed is introduced.

A composed requester declares `loot: [profile IDs]` in an existing ITEM context,
alongside checked collections and, for monetary rewards, its existing money
participant. Loot contexts cannot declare carried/wagon capacity. World contents
are bounded by actual collection admission and the technical entry limit, never
by the player's carrying capacity. Initial assignment is additive; replacement
disposition is deliberately unsupported. Existing/protected possessions are not
cleared, merged, reidentified or modified.

`loot.assign(requester, request)` requires exactly session, context, request,
source, generation, profile, level_mode, level, body and destination. The source
owner authorizes that context; profile level mode must match explicit player,
enemy, location or fixed context. Level is 1..1000. No current-player fallback is
used. The durable operation key is custody/context/request; a second operation
cannot reuse the same custody/context/source/generation assignment. Exact reuse
continues retained work; changed inputs conflict; old sessions reject.

## DATA, probabilities and constructors

The ordinary DATA/MOD add/replace/patch and captured loose path publishes tables,
pools, profiles, dungeon mappings and supplemental baseline metadata. Stable
identities, winner/field attribution and typed references are preserved. Unknown
probability modes, malformed finite pools and invalid references reject before
publication. Profiles declare stage order, source level mode, scaling, explicit
denomination, category pools and item bound. Mods may use independent repeating
whole-percent chances or explicit whole category counts (`count-v1`); the latter
uses the matrix category values as counts and rejects fractional/unbounded counts.

`tools/extract_loot_baseline.py` pins all 22 DefaultLootTables matrices (including
the explicit empty `-` matrix), all 19 dungeon mappings and six J–O supplemental
stage records. It records the SHA-256 of the read-only local DFU source. This is
DFU's MIT-licensed data baseline under PROJECT-DATA-D01 and ITEM-020-A01, with
native probability semantics. No original-executable parity or fallback table is
claimed. Extracted records alone enable no world population policy.

Draw order is inclusive gold, WP, AM, C1, C2, C3, P1, P2, M1, M2, MI, CL, BK, RL,
then declared supplemental/authored stages. Within categories: percentile then
finite uniform pool choice for each success; after all selections, constructor
decisions in selection order. A singleton pool/range consumes no entropy.
Percentile checks including 100 consume one logical draw. Tested zero stops
without a draw; tested chance is min(100,trunc(raw)); success halves raw, retaining
excess above 100. Thus raw 200 tests 100,100,50,... . Chance inputs are finite
0..1,000,000; only C1/C2/P1/P2 and gold scale by level under `baseline-level`.
`fixed` scaling does not multiply them. Supported numeric arithmetic remains
exact in the permitted domain; positive monetary quantity is bounded by int32.

Profiles allow 1..1024 generated entries and at most 32 ordered stages; pools
have 1..1024 unique candidates. A configured bound failure retains recovery;
it never publishes a shortened reward. Supplemental chance stages use one check
and a bounded count; guaranteed stages bypass chance and remain distinct.

Real generated-item construction reuses ITEM's explicit template/body/style/dye,
quantity and RULE-026 category/material calculations. Supported initial state is
ordinary, full-condition, undisclosed state under the existing constructor;
ammo retains its declared inclusive quantity range. No fabricated magic, potion,
recipe, map, book, religious or ingredient payload is supplied. Explicit pending
provider pools retain selected candidates and block complete publication. QUEST
protection/content providers and special constructors remain live enabling gates.
Authored additions use those same contracts rather than unrestricted callbacks.

## Preparation, commitment and recovery

The [merchant and household path](evidence/IMP-037-2-MERCHANTS-2026-12-26.md) shares
ITEM’s construction, isolated loot stream and collection commitment.
It uses an occurrence or guild source and a calendar day as its
assignment boundary. Retain decisions and prepared units only while
delivery is incomplete. Replace only the prior authorized generated
partition and expired resale units. A failed fence leaves membership
and last success intact. The [native contract](SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture)
describes persistence and the save gate.

An [open basket](ECON_QUOTE_CONTRACT.md#current-basket) protects each
bound source from due replacement. A review never redraws goods or
changes membership. Release protection on Clear, last removal or exit.
Buyback stock uses the same physical quantity in the individual shelf
and combined service and preserves the seller and expiry checks.

In-flight assignment state stores only the exact request, captured profile/table,
assigned draws/selections and prepared/publication decisions still needed to
finish required delivery. After acknowledgment, release that processing tree and
its operation index; retain actual items and a minimal once-assigned source fact. Selection is complete before constructor dispatch;
a failed special provider cannot erase an authored addition. Preparation allocates
no possession identities. The complete plan passes the existing collection
admission and freshness checks. Its callback-free commit allocates and publishes
all new identities together. A valid empty result has an explicit receipt.

After publication `loot_complete` receives a detached source/generation/publication
receipt. The source participant must acknowledge idempotently; a lost response
leaves publication retained and exact retry only repeats acknowledgment. It never
reconstructs, rerolls or republishes possessions. Inspection/refresh are detached
queries and cannot grant, draw or call authoritative completion stages.

NPC loadouts may optionally declare `loot: {profile, body, level}`. Before actor
publication, NPC captures player/enemy level or uses the declared fixed value,
binds actual ITEM custody, creates its inventory and requests assignment. A course
policy exercises real CHAR/LOC/MOVE/NPC/ITEM construction; it is project-authored,
not a universal monster drop table. NPC location-level and monetary source
participants remain explicitly unavailable. Death notification never assigns loot.

## Persistence and presentation limits

The existing ITEM participant carries an optional `loot` extension containing
pending, empty and published facts. Preflight validates saved definitions,
requester grants, current source-assignment/item identities and any explicitly
supported unfinished preparation; the
content compatibility fence includes required loot DATA. Unsupported changed
content may reject clearly; neither migration nor fresh generation is mandatory. Reconstruction restores current state without draws/grants or completed
request/roll/receipt trees. Existing source indexes must follow that lifetime. Existing equipment, NPC and multi-owner
restore gates remain binding; this is not IMP-023 native room/session readiness.

`review_loot_assignment.ps1` is the focused production-interface course and human
review entry point. Ready/Empty/Pending/Rejected tabs are query-only; developer
identity/provenance stay in diagnostics. Stock inventory icons are reused with a
readable native fallback, keyboard focus, scrolling and responsive layout.
Assignment is silent/offscreen: it creates no player action requiring an audio
cue. No pickup/equip sound, corpse art, access prompt or retrieval behavior is
pulled forward. The review cannot make pending corpse contents accessible.

Comprehensive checks, broad regression/performance/platform sweeps and exports
remain deferred pending explicit user instruction and authorization. Increment 2
owns corpse/death/quest acknowledgment, equipment cleanup and transfer; Increment
3 owns targeting/prompts/retrieval/capacity revalidation. IMP-029/043/023 retain
real quest/property/native reconstruction obligations. Parent IMP-021 and M2
remain open. Execution evidence records actual checks and unresolved limits.
# PH-14 G2 placed-source consumer

The [dungeon treasure contract](DUNGEON_TREASURE_CONTRACT.md) adds reusable
layout-declared WORLD source admission at the exact CORE fresh-visit boundary.
It uses this existing generator and source facts, explicitly named ordinary
tables/pools, complete additive publication and the same release policy. Settled
sources retain only current attribution/custody and have no issuance grant.
Full special providers and LOC-013 reset remain pending. See
[G2 execution evidence](evidence/PH-14-G2-2026-12-06.md); accepted component history
and broader qualification/acceptance gates are unchanged.

## PH-07 P1 population closure, 2026-12-06

The separately named ground/melee population profile qualifies every candidate's
ordinary loadout/loot closure at DATA publication. Each profile pool and supplement
stage must use actual ordinary ITEM construction; pending special providers cannot
be hidden behind an undrawn candidate or zero observed success. Orc/skeleton/thief
use documented ordinary A/H/O subsets and real equipped/corpse custody; rats have
explicit empty source loot. The once-assigned source fact and current destination
remain; completed generation/publication/acknowledgment work does not enter NPC
native records. See [the population contract](DUNGEON_POPULATION_CONTRACT.md) and
[focused review](evidence/PH-07-P1-MOD-REVIEW-2026-12-06.md). Full special tables and
their real providers remain pending.
