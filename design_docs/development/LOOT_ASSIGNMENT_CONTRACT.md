**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**Current lifetime / P4 implementation rule, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). Existing loot/corpse/retrieval implementations contain legacy completed processing records; they are not templates to preserve. P4 must release fulfilled assignment/cleanup/transfer/follow-up work and corresponding indexes in the paths it activates, retaining only actual current death/custody/items, minimal once-assigned source facts (including empty loot), and genuinely unfinished work. Schema breaks are allowed; old-save/history-course compatibility is not required. This documentation change implements none of that runtime cleanup by itself.

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

# Assigned loot — IMP-021 Increment 1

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
