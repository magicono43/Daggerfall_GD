# Reusable dungeon treasure — PH-14 G2

**PH-21 / PH-14, 2026-12-21.** See [outdoor expiry](evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
Visit disposition skips timestamped exterior piles. Rebind their visit
association without changing their placement, contents, original instant
or last deposit. Dungeon retention controls ordinary abandoned dungeon
items only. Treasure generation, remains and outdoor cleanup have separate
owners. No loot draw or discovery accompanies expiry.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** All eight N
sources now use the [complete profiles](LOOT_ASSIGNMENT_CONTRACT.md),
including ordered 2/4/2 supplements. Dormant unclaimed units keep identity
and resources. A failed reset rolls back custody and RNG. Successful reset
retires supported unclaimed units and follows the route policy for dropped
piles. Carried units, discoveries and passages remain. Unsupported
protections still require their own authority.

This contract refines LOC-014 / ITEM-020 / ITEM-022 for ordinary generated dungeon
sources under the [G2 assignment](handoffs/PH-14-G2-DUNGEON-TREASURE-PILES-PROMPT.md).
Execution and qualification are recorded separately in the
[G2 evidence](evidence/PH-14-G2-2026-12-06.md). Parent acceptance is unchanged.

## Definitions and binding

**2026-12-20.** The eight stock PH declarations keep their placement,
guard, body, captured player level and profile. The partial Human Stronghold
N profile uses inclusive 1–80 gold multiplied by level, 5% WP, 5% AM and
20% CL. At first assignment stock WP uses the [player weapon pool](LOOT_ASSIGNMENT_CONTRACT.md#player-weapon-selection-2026-12-20)
and AM and CL use separate [player armor and clothing pools](LOOT_ASSIGNMENT_CONTRACT.md#player-armor-and-clothing-selection-2026-12-20).
The original source body remains on the WORLD record for direct pools.
Arrows are one WP selection with a fixed ammunition body. See the [ordinary pools and source
mapping](../../main_project/content/items/LOOT_PROVENANCE.md) and the
[assignment checks](LOOT_ASSIGNMENT_CONTRACT.md#ordinary-dungeon-pools-2026-12-20).
The stock inventory shows the full authorized remote independently of
the backpack filter. No new visit, interaction or restore authority is added.

The existing `layout.inputs` layout's optional `data.treasure` array supplies
placed-record declarations. Standard installed add/replace/patch publication and
captured loose precedence apply to that layout; a patch replaces its complete
`data` field under the existing adapter contract. Adding/removing declarations,
replacing their profiles/guards and setting `enabled:false` changes the effective
source set. There is no automatic eight-source policy or PH identity test in the
generation, physical, interaction or persistence owners.

Each declaration names placement, record, `random-treasure` role, enabled/required
flags, block/source-pose guard (plus exact classic payload SHA-256 when applicable),
ITEM loot profile, explicit player/location/fixed level mode and level, body,
appearance-set identity, bounded vertical placement policy and provenance.
Location/fixed levels are explicitly authored here; no location-level provider is
invented. Player level is captured from CHAR at creation. Body is the declared
construction context rather than an implicit current-player lookup.

DATA validates shape and typed profile/appearance references, profile level mode,
body and eligible constructor-pool closure. LOC checks the effective block,
placed record, role, source pose and source provenance against its existing
assembly bindings. Source identity is a canonical digest of originating layout
identity + placed-block ID + record ID + role. It excludes content revision,
coordinates, byte offsets, loop positions, appearance and allocated container IDs.
Explicit replacements preserve originating identity; repeated blocks remain
distinct by placement. Definitions/guards retain separate compatibility digests.
Quest roles, action links and unknown action/axis metadata retain their owners.

MOVE uses the source's composed transform, interprets its declared bottom offset,
and sweeps a 0.30 × 0.08 × 0.30 m support volume only vertically within the declared
depth (maximum 4 m). It checks initial clearance, first actual static support,
slope ≤45°, dry environmental bounds and exact horizontal position. The current
player body is excluded from this static support check. No lateral search,
entrance relocation, barrier bypass or unowned teleport is supplied. A required
physical failure blocks entry; an optional failure retains an absent visit fact.
This version has no authored alternative list or quest fallback provider.

## Creation, custody and lifetime

WORLD admits sources only during the exact CORE fresh-entry ticket, after actual
geometry and player placement. Reattachment, arbitrary generation strings, Info,
refresh and native hydration cannot authorize new visits. ITEM's existing loot
owner performs complete additive publication into its own collection. No other
owner writes possessions or membership. Successful empty assignment is a current
source fact. Pending/unsupported selected providers, admission failures and bounds
failures use retained ITEM work; they never shorten or replace a reward.

Appearance is selected once from the resolved appearance set using cosmetic
entropy independent of the purpose-separated ITEM loot source. Required images
are preflighted. Source preparation retains its appearance and generation context
across exact retries. After ITEM assignment and delivery, construction pool and
coin-issuance operations are removed from the source context. The profile remains
as source attribution; WORLD's exact admission guard denies new assignments.

| Record / owner | Purpose and required consumers | Release condition |
| --- | --- | --- |
| LOC placed source binding | Resolve effective role, guard and transform for WORLD/MOVE | Retiring that layout instance; reconstruct from locked DATA on native load |
| WORLD visit/source link, selected level/body/appearance, actual placement/support/container | Preserve current source identity and presentation for LOC/ITEM/MOVE/UI/SAVE | Explicit owner retirement/reset handoff; scene/UI closure does not release it |
| ITEM minimal assigned/initially-empty fact, actual container/membership/items | Prevent assignment repeats and preserve current custody for WORLD/UI/SAVE | Source/visit retirement through its owner; items acquired by the player remain current possessions |
| WORLD one-source preparation and ITEM draws/selections/prepared publication | Finish exact outstanding assignment and required acknowledgement | Successful publication/delivery; or scoped session cleanup after truthful entry failure |
| MOVE target incarnation/access lease and UI quantity draft | Authorize only the present physical interaction | Target unload/replacement, closure, session retirement or native load; reacquire afterwards |

**Playtest correction, 2026-12-06:** Generated piles have no physical target or
billboard when their current ITEM collection is empty. An already open interaction
keeps its source visible until closure, allowing supported deposits before closing.
After closure MOVE synchronizes away the empty target and billboard. Initially
empty sources are hidden immediately. This supersedes G2's empty-inspection policy.
WORLD source/visit links and ITEM assigned/container facts remain current to prevent
reroll on refresh or native load; presentation removal does not delete those facts.
Visibility reads ITEM's detached count/revision summary without copying possessions.
See the [playtest checks and native continuation evidence](evidence/PH-PLAYTEST-FEEDBACK-2026-12-06.md).
MOVE checks reach and line of sight to the actual source anchor (saved physical
centre +0.08 m), in addition to the selected query contact. A large cosmetic
billboard cannot move the interaction endpoint in front of an authored barrier.
Depletion is the current empty ITEM collection plus retained assigned fact; no
completed pickup or roll history is required. Player drops and corpses continue
their own lifetimes and acquisition/audio rules.

## Native boundary and later reset

Only settled source assignments are capturable. WORLD serializes current source
links/appearance/support and ITEM serializes current assigned/empty facts,
containers and possessions. Open interaction leases/drafts and unfinished source,
generation or handoff work reject capture. Required saved source sets, guards,
definitions, appearance, ITEM requester roles, original assignment destinations
and unique containers are validated before replacement where possible. Actual
geometry support is checked during reconstruction; a failure there follows CORE
post-replacement recovery, without claiming rollback or reroll.

Restoration hydrates current state, reconstructs LOC bindings and recreates target
incarnations only for nonempty piles. It calls no assignment, grant or transfer. The current
`world-local-native-v1` envelope carries an explicit optional `treasure` component;
saves predating the required source definitions fail the existing layout/content
compatibility fences. No migration or acceptance widening is provided.

[PH-21](evidence/PH-21-CROSSING.md) covers this site's paired departure and
return. Settled source and container facts stay dormant outside, without
interactive targets. WORLD and ITEM stage the new visit in private tables.
Only successful return replaces ordinary source assignments and containers.
Acquired possessions retain identity, provenance and custody. The fresh
source uses the new visit for its generation even when its stable ID repeats.
See [selection and retry](DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return).

ITEM evaluates protection per possession. In an abandoned dungeon pile,
ordinary items retire under stock policy. A route may keep ordinary drops.
Current qualified utility items remain under their provider. A retained
mixed pile loses only disposable members and advances its content revision.
An unresolved required item, owner or quest claim blocks disposition.
Outdoor drops remain on their original layout with game timestamps,
independent of dungeon reset. WORLD-007 expiry policy remains open.
Scene refresh, inventory close and native load cannot trigger a reset.
General quest/shared/fixed sources, special ITEM providers and parent
PH-14/20/22/24 and milestone acceptance remain separate gates.
