**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
The Seducer now has both classic spells, including legacy 52 Transfer
Health. The candidate validator also checks that a physical paralysis
binding resolves to one touch effect in the current spell and timed
definitions. A committed physical hit supplies its own contact and
does not consume a tactical spell opportunity or spell points.

**Ambient casters, 2026-12-20.** [Source crosswalk and costs](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md).
Spellsword uses seven tiers, clamped by its assigned level, with no bow.
Nightblade's single tier stays clamped independently. Wraith learns Far
Silence and Lightning. Vampire learns Sleep. The stable spell ID selects a
whole recipe including its ordered effects and purpose. A carrier's
original grants and current cadence survive a supported settled save.
Selection caches are rebuilt on demand without replaying a cast.

**Physical archery extension, 2026-12-10:** The same tactical coordinator now arbitrates owned finite bows before eligible ranged spells, then close/self/melee policy. Exact stock bow odds are 1/32 per 62.5 ms, with fresh sight, strict range/yaw and ally clearance. One retained bow intent uses captured enemy timing, revalidates its target/source/ammo at release and excludes parallel MAGIC/melee. See [physical archery](PHYSICAL_ARCHERY_CONTRACT.md); existing caster behavior remains with MAGIC.

# Autonomous enemy spellcasting

**Current disabled-assignment queries, 2026-12-11:** After current roster
admission releases unavailable actors, the stock pure owner skips unused
availability packets for an immutable `none` assignment with no tactical state,
claim or decision. First use, unfinished work and custom providers/owners keep
normal checks. Enabled actors retain both current availability reads through
the existing read-only layout-ticket interface. Disabled assignments still end
on actor/session retirement; optional per-actor timing is latest-only and never
SAVE. Spell choices, payment/effects, RNG and scheduling are unchanged. See
[boundary/native/actual PH evidence](evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

**Remaining-family extension, 2026-12-10:** Shared counter/concealment models add
paid Spell Absorption, Spell Reflection and useful suppressed-paralysis cures;
the original demonstration book exercised both normal concealment effects. Pure utility avoids early
recasts without inspecting hidden defenses. Dispel/Recall's unqualified NPC
choice adapters reject before payment. NPC spell-driven traversal, autonomous
detection-memory integration and player-target social magic remain unsupported;
shared qualified NPC-recipient social casting and NPC Light use the real owners.
See the [combined delivery ledger](evidence/MAGIC-UTILITY-MOVEMENT-2026-12-10.md).

The [Shield/resistance extension](MAGIC_DEFENSE_EFFECTS_CONTRACT.md),2026-12-10,
adds both families to `buff-self`, with declared low-pool Shield refill utility.
The controlled book includes Shield and Resist Fire. Other authored
resistance elements can use the same qualified hooks and purpose records.

User-authorized extension of IMP-041/NPC-016 on 2026-12-09. This is a bounded
spellcasting delivery using the delivered MAGIC selection, casting, immediate
health and spell presentation owners. The subsequent
[timed-family extension](MAGIC_TIMED_EFFECTS_CONTRACT.md) adds fortification,
Paralysis, Silence and Free Action through the same real hooks. Physical bow integration is described above. Unsupported families and parent acceptance remain open.

The [periodic health extension](MAGIC_PERIODIC_EFFECTS_CONTRACT.md) adds
regeneration to `heal-self` and damage over time to `harm`, with the same
eligibility, affordability and authored-order checks. The original demonstration
loadout includes corresponding self-heal/projectile spells. Source-aware utility
avoids early recasts of active matching effects without reading hidden retained
defenses. The admitted timed owner continues independent payloads after original
caster removal/defeat; no absent actor is reacquired for retaliation. Original
attribution is preserved. Scheduled pulses are not new AI decisions or casts.

## Authority and data

NPC's `enemy_spells` owner chooses an assigned, useful and affordable spell.
CORE supplies eligible intervals and named RNG (`npc-tactics` for the tactical
choice, `combat` for exact start odds). MAGIC owns admission, full/reduced/free
payment policy, wind-up, interruption, recovery, captured delivery and health
effects. CHAR owns health/magicka/death. AV reads owner phases and notifications.
An explicitly bound current coordinator opts into `npc_spellcasting`; a package
cannot claim that executable capability or impersonate the coordinator.

`npc.archetypes` optionally names `spellcasting`, defaulting to explicit disabled
semantics when absent/`none`. Existing assigned explicit or tiered spell lists
remain authoritative. `npc.spellcasting:profiles` version `npc-spellcasting-v1`
contains tactics and spell-purpose records. All spells in every assigned tier
must resolve completely through MAGIC's candidate point interface and qualified
immediate or timed models. No unsupported classic component is truncated or substituted.
Purpose records support `harm`, `buff-self` and `heal-self`; the latter declares missing-health
and percentage thresholds. Utility is a pure MAGIC query over supported family,
recipient, chance, safe magnitude and current health; it reads no hidden defenses
and consumes no RNG. Mixed immediate health spells may qualify when a matching
component is useful. Timed benefit/refresh utility reads the actual source/lifetime
owner, avoids early refresh, checks live caps and current effective restrictions,
and scales warning units through the declared clock. It consumes no hidden
immunity knowledge. The controlled tactics fixture includes a self Strength buff,
touch Paralysis and projectile Silence; each has a replaceable purpose record.

The [timed mod review](evidence/MAGIC-TIMED-MOD-SUPPORT-2026-12-09.md) fixes timed
recipient/chance/duration/power filtering and source-aware refresh. The actual
NPC candidate query passes its captured learned intent into whole-spell utility;
another learned source cannot suppress a useful candidate. Independent stacks
remain candidates below the live cap. Immediate damage cannot make a zero-benefit
`buff-self` spell useful. No defense knowledge or RNG is added to this query.

Tactics declare unique category order (`bow`, `ranged`, `close`, `self`, `melee`), exact
opportunity period/odds, strict range/yaw, bounded accepted-observation lead,
visible-ally risk and casting movement. Stock ranged uses 1/40 per 62.5ms,
strictly 6 < distance < 51.2 metres and yaw <22.5 degrees. Stock close/self use
1/1 at that cadence once the melee interval permits a start. At most
one cast is admitted per actor per settled frame; failed selected start chances
do not fall through to melee within that same frame. Busy actors and sleeping
relevance bands accumulate no attack debt. Bows and ranged spells ignore
the melee interval and leave it running.
Omitting `melee` from the policy also blocks later physical fallback. Casting
`stop`/`slow` map to MOVE's actual hold/reduced modes; the spell multiplier is
applied once without adding the physical attack multiplier.

Publication uses normal shipped → ordered packages → loose overrides, atomic
validation and session content locking. `patch` changes named records; resource
`replace` requires the complete replacement resource. Stable IDs, not labels or
list positions, bind the consumer. Current-policy caches live only within the
locked session. No runtime mod loader, untrusted script privilege or dependency
is added.

## Tactical selection

**NPC-016-D05, 2026-12-19.** Stock uses the new policy in Enhanced Combat
AI. Classic retains the uniform first viable category. The stock tactical
weights and thresholds below are replaceable project balance choices. DFU
1.1.1 supplies the delivery and timing reference. See the
[execution and cost comparison](evidence/PH-SHAMAN-TACTICS-2026-12-19.md)
and [package examples](../../main_project/content/npc/README.md#tactical-preferences).

* A viable higher-priority bow retains priority. An available self route
  before the melee fallback can promote healing ahead of spells when health
  is strictly below 50%. Check only assigned, currently useful and affordable
  healing. If none qualifies, continue in order. Below 25%, immediate
  recovery has eight times its usual weight. Healing uses its regular chance,
  shared interval, wind-up, cost and release conditions.
* A non-heal with positive payment must leave at least seven magicka if a
  heal is assigned and self is reachable in the profile. This protects a
  fixed pool even while healing is cooling. It makes no promise that a
  modded heal costs that amount. Free casts remain eligible. The current
  binding lazily records whether a heal is assigned, never the price.
* A self choice favors relevant benefits. When close offense wins and
  self follows before melee, only matching buffs can join that choice.
  Double the matching spell's weight. At 3 m or closer favor Strength and
  Shield. Further out favor concealment. A visible drawn player weapon can
  also favor Shield. Visible casting favors absorption or reflection.
  Current effective fire damage over time on the caster favors Resist Fire.
  Sensing requires current accepted sight for all opponent cues. No hidden
  equipment, readied spell, resistance, old damage record or defense value
  informs these preferences.
* A viable close spell can yield to COMBAT if melee is enabled, no prior
  spell claims the packet, the physical clock permits a start at or after
  this offset within the packet, and current melee contact succeeds.
  Stock gives this route 35% of the draw. COMBAT rechecks the source,
  geometry, Speed gate and timing. A choice grants no automatic swing.
  Failed admission or Speed never rolls a substitute spell. Physical
  fallback when no spell qualifies remains independent of the percentage.
* One bounded `npc-tactics` draw selects a route. For spell weight sum
  W and available physical percentage P, the first W × P of 100 × W
  outcomes yield to COMBAT. Each spell of weight w has w × (100 − P)
  outcomes, in stable spell ID order within each category. With P zero,
  use W outcomes directly. The category chance still draws from `combat`.
  Keep the chosen route through technical acknowledgement. Never persist
  a distribution, completed choice, tuning cache or decision history.
  A replacement uses the existing locked content and policy signatures.

## Shared melee interval · NPC-016-D04

The optional v1 tactics array `melee_cooldown` accepts distinct `close`
(touch and caster-centered area) and `self` (caster-only) categories.
Stock includes both. An empty list or a full older record without the field
uses independent spell odds. Patching unrelated fields retains the resolved
membership. To share only for close attacks and tune self odds separately,
use the existing `data.npc-spellcasting-v1` package or loose override route.

```json
{
  "domain": "npc.spellcasting", "path": "profiles", "operation": "patch",
  "entries": [{"id": "stock-caster", "value": {
    "melee_cooldown": ["close"],
    "self": {"odds": {"numerator": 1, "denominator": 16}}
  }}]
}
```

The actor's `combat.enemy-attacks` profile controls duration through
`interval_min`, `interval_max`, `level_factor`, `level_anchor` and
`interval_divisor`. CHAR supplies current player level and Reflex adjustment.
NPC compares the COMBAT remainder with the actual offset of each tactical
opportunity. Skip blocked categories before utility, aim, selection or gate
draws. Other eligible categories retain their priority. Reconsider blocked
categories if the interval expires within the packet. The chosen spell
still consumes its configured chance draw even at 1/1. There is no melee
Speed gate on a spell.

MAGIC requests the interval at final admission, before wind-up observers.
COMBAT draws once, accounts for the post-start fraction and marks that packet
advanced. Rejection consumes no interval. Interrupted wind-up retains the
remainder. An outstanding acknowledgement reuses the same start. Existing
`base/rules` enemy state retains only current cadence for this purpose.
No second timer, completed cast record or SAVE schema is added.
See the [room checks and mod review](evidence/PH-SHAMAN-COOLDOWN-2026-12-18.md).

## Selection and release

**2026-12-18 PH follow-up.** For the pure stock composition, MAGIC checks
current knowledge and live provider fingerprints in stable spell-ID order.
MAGIC indexes the assigned learned spell IDs by delivery in its current
actor-book lookup. The assignment, book revision and DATA ticket govern
reuse. A changed assignment or ticket rebuilds on the next query. A revision
change replaces the lookup, including on manual reorder. Actor retirement
and session end release it. Derived groups never enter native SAVE. A warm
read still checks provider availability and fingerprints for every assigned
spell. Only detached ID lists leave the index. Settings are read from the
current learned book for the next possible category.

Except for the tactical preferences above, NPC follows authored order through the first viable category
or melee. Check cooldown, yaw and ranged distance before capturing choices.
For a touch-only group, a sweep that cannot intersect the target capsule
rejects the group. Mixed caster areas retain separate reach checks. A
possible shot still requires the full
checks below. Only identical geometry shares an aim result within one actor's
opportunity. Projectile and area-at-range use the same flight policy. Touch
and caster-centred area require separate contacts. Bow remains independent.
All viable members of the resulting group participate in the same draw.

For grouped projectile selection the full current roster still supplies
collision exclusions. Query relationship and visibility only on capsules
that can intersect the actual tested segments, including both present and
predicted paths for lead. Every possible actor retains the same sweep,
ordering, obstruction and ally rules. Bow, release and flight collision
use their existing full paths.

**Close decisions, 2026-12-19.** A stock touch sweep can lend its full
post-sight MOVE context to a following self aim and COMBAT's prospective
melee test in the same synchronous decision. A later offensive perception
read discards that context. No pose or space handle enters a candidate,
draw, admission, callback, retry or SAVE. Another actor always starts fresh.
Custom providers keep their individual reads and a MOVE provider offering
only pose batching retains its own blocker query. See the
[synchronized Shaman measurements](evidence/PH-SHAMAN-PAIR-2026-12-19.md).

The temporary candidate facts and lanes expire on return. No aim proof crosses a
custom callback, a retry, a later opportunity or release. Custom providers
keep individual dispatch. The existing outstanding decision still owns
its selected input through acknowledgement. Current effect utility, costs,
cadence, odds, interruption, release checks and native state retain their
owners. DEV query counts cover only the latest measured interval and are
never serialized. See the [room baseline](evidence/PH-SHAMAN-PERFORMANCE-2026-12-18.md)
and [selection performance and mod review](evidence/PH-SHAMAN-SELECTION-2026-12-18.md).

The normal shell runs TIME, sensing, spell decisions, enemy melee, player combat,
MAGIC, NPC movement and presentation in that order. MAGIC and melee both refuse
an actor already committed to the other action. Actual configured casting
movement applies while casting; forced physical motion remains its existing owner.

Offensive selection requires a fresh accepted visual sample, current target
eligibility, current physical range/facing and a checked capsule/radius lane.
Pursuit/hearing memory alone cannot authorize ranged fire. Enhanced lead uses
only accepted visual samples within configured time/speed/distance bounds.
Visible friendly blockers withhold selection; release rechecks the retained
identity, current aim, lane and usefulness before payment. Release cannot choose a
replacement action or retarget. Released flights always use actual physical
contact, captured source/power/payment and the common health/retaliation path;
later source removal does not create a second release or refund.

Stock pure MOVE/LOC/contact providers explicitly opt into narrow tactical pose
reads. Self and initial offensive range/facing queries read only the caster and
intended target. After perception callbacks, their current poses are reread.
A qualified ranged/bow lane still obtains the full current blocker roster;
close attacks obtain it through the real contact preparation. Full contact reads
batch current NPC poses with one LOC-space resolution per identical ticket,
validating every actor/body binding. Missing required poses fail closed. No view
survives a provider callback or tactical invocation. Derived providers keep
individual/full-context dispatch unless they explicitly opt into the complete
pure-query contract. Selection, odds, cadence, usefulness and real release
validation remain unchanged. See the [PH query/performance evidence](evidence/PH-IMP-AUTOMAP-PERFORMANCE-2026-12-11.md).

On a qualified direct NPC touch release, NPC supplies current aim and the
required target to MAGIC after the usual restriction, usefulness, sight
and facing checks. MAGIC performs one fresh physical sweep over the whole
current roster. Only that exact first actor permits payment. A miss, wall or
intervening actor cancels the spell without refunding the melee interval
already started. A technical failure still requires recovery. The ordinary
`release_aim` interface retains its full contact check for other callers.
See the [release comparison](evidence/PH-SHAMAN-RELEASE-2026-12-19.md).

Direct NPC caster-centred release similarly requires the current intended
actor in the complete sphere. Its physical query uses a point sweep at
the caster's current centre and the published area radius. Keep all body
RIDs excluded from world rays and retain every qualifying recipient,
including allies. Payment freezes that list. Each first application checks
current eligibility at the released origin. A new arrival cannot join.
Custom geometry and callback providers retain independent checks.

The coordinator retires unavailable assignment bindings through NPC's
`sensory_members(scope, requested)` point membership projection. Stock membership
uses the same current residency/requester/content gates as `sensory_roster` and
only visits the requested retained identities. It is invocation-local, requires
no durable directory/cache and preserves derived providers' roster filtering.

Imp and Orc Shaman use pinned DFU EnemyEntity.SetEnemySpells identities.
Imp learns Wizard's Fire, Free Action, Toxic Cloud and normal Chameleon.
Shaman learns normal Invisibility, Wizard's Fire, Spell Shield (Spell
Resistance), Fire Storm and Lightning. Source order is significant.
The [index and cost crosswalk](evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md) records conversion, Classic
and Enhanced differences, and the superseded demonstration loadout.
Both books lack a heal and reserve no magicka for one. Neither purpose
declarations nor a reusable effect add knowledge. Every assigned component
requires an executable model and cost at candidate validation, including
unused tiers. See the [construction contract](NPC_CONSTRUCTION_CONTRACT.md)
for the player-quality equipment and ordinary loot boundary. Imp retains
the Steel minimum. Body dimensions remain project collision data.
Three original Imp markers and one Archer are fixed in PH. The
[level 1 opening](evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md)
adds Archers and Rogues by default. Alternate Random Enemy Selection also
allows Warriors and Nightblades. Each uses the stock bow-first
tactics. Nightblades also know Ice Bolt 015 and Ice Storm 019. These types
use ordinary relevance bands. Random markers explicitly offset flying centres
by +0.4m to clear the authored Imp capsule, while fixed Imps retain original
marker centres. Raw source guards/parameters and required clearance remain.

Optional AV `states.cast` uses the same directions/strike structure as attack,
driven by MAGIC wind-up/recovery. Absent cast art falls back to attack art.
Orc Shaman uses DFU Spell/RangedAttack1 records20–24 and sequence 0,0,1,2,3,3,3;
Imp uses the primary-attack fallback. AV grants no release/damage authority.
Nightblade uses records 20–24 for casting and 25–29 for bow shots.
On entry and restore, AV asks MAGIC for each distinct assigned spell
definition so native and converted classic deliveries use the same
bounded preparation. Reuse is scoped to the current session, and the
existing pixel cap and normal on-demand fallback still apply. These
reads grant no knowledge, spend no magicka and play no cues. Elemental
projectiles, impacts and audio follow actual combat events.

## State purpose and release

| Record | Owner and purpose | Required consumers and release |
| --- | --- | --- |
| Per-resident assignment, healing capability and policy cache | NPC holds current locked actor setup | Tactical point queries until actor or scope retirement |
| Fractional opportunity phase | NPC; next current opportunity | Live AI and native SAVE; remove on actor retirement |
| One roster/index and selected decision | NPC; finish an outstanding technical retry | Same interval only; release immediately when settled/retired |
| Wind-up intended target/category/cast | NPC; prevent retargeting and recheck release | MAGIC release guard; release at payment/release, cancellation or retirement |
| Current frame claims/offset list | NPC; exclusive admission and fractional timing | COMBAT/MAGIC within that interval; remove after later owners settle |
| Admission offset | MAGIC; prevent time before admission from progressing cast | Same interval's MAGIC step; erase when consumed/cancelled |
| Paid cast/recovery/flight | MAGIC; actual unfinished action | Existing delivery/health/AV/native consumers; existing completion/expiry rules |

Actual NPC residency removal retires its learned book and useless recovery.
A committing in-step cast survives only long enough to supply a new flight's
exact remaining elapsed time; its independent paid flight remains authoritative.
The public NPC readiness projection reads MAGIC preparation, never capability
metadata or the legacy false CHAR construction field.

No cumulative choice/roll/request receipts or completed action trees are retained.
Technical faults hold simulation/input/SAVE and retain only the selected stage.
Retry finishes the same TIME packet without reselection, chance reroll, duplicate
admission/payment or fresh elapsed time, then continues later owners once.

## Native boundary

For [dungeon rest arrivals](REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters)
with autonomous spells, settlement initializes the same MAGIC book and NPC
cadence used by the first eligible tactical interval. This lets an immediate
save include both even before a physics step. Initial phase is zero. No target,
opportunity, bow release or spell cost is assigned by this preparation. An
existing book survives retry and restore with its learned IDs. Ordinary
marker setup and the existing native formats remain unchanged.

`base/enemy-spells` / `npc-spellcasting-native-v1` stores only actor → fractional
phase, policy ID and compatibility signature. It links to living saved NPCs,
their assigned policy and actual assigned MAGIC knowledge. Autonomous grants
also require their current cadence. A missing participant is tolerated only for older
generations without autonomous-caster archetypes; a declared missing/corrupt
record has no recovery substitution. Changed tactics signatures reject.

MAGIC's existing native schema stores current learned grants, paid recovery and
released flights. Unpaid wind-up is cancelled and its AI preparation is removed;
eligibility is recomputed from restored observations on a fresh opportunity.
No uncommitted selection/roll/phase tree is serialized. Capturing a genuinely
unfinished technical decision or unapplied admission offset is blocked.

## Verification boundary

Focused evidence and the separately requested mod review are recorded in
[the delivery ledger](evidence/ENEMY-SPELLCASTING-2026-12-09.md). Controlled
encounters prove owner integration, not whole-catalog parity or milestone
acceptance. Comprehensive regression/platform/corpus sweeps and Windows exports
remain deferred, awaiting explicit user instruction and authorization.
