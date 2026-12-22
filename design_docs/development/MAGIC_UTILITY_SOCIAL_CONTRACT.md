# MAGIC utility and social families

**2026-12-17 PH extension.** Normal and True Shadow share the existing illusion gate
after Invisibility and Chameleon, with a stock 4% pass rate. Normal uses the
existing positive D0 and accepted hostile magic breaks. True survives both.
Comprehend Languages supplies a score bonus only to the first eligible encounter.
The [sensing owner](NPC_SENSING_CONTRACT.md) keeps the result independently of MAGIC
expiry. See the [seven-effect evidence](evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

**2026-12-16 amendment.** Only meaningful hostile applications can break matching peace and source-specific concealment. Refusal, zero admitted strength, absorption, healing and later periodic ticks do not count. Hostile source creation and genuine lifetime extension count even when there is no new initial pulse. A positive Shield capacity loss reported by CHAR is meaningful damage even if health is unchanged. Spell Absorption intercepts before damage. Physical positive D0 remains independent. See the [PH magic follow-up](evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md).

Scope: the MAGIC-025 Light, Invisibility/Chameleon Normal/True and detection
baseline, and MAGIC-026 Charm/Pacification subsets assigned by the
[December 10 prompt](handoffs/MAGIC-COUNTERMAGIC-UTILITY-MOVEMENT-PROMPT.md).
This is a delivery contract; it grants no parent/milestone acceptance.

## Definitions and publication

The existing locked `magic.definitions`, `magic.casting`, `magic.timed` and
`magic.health` adapters publish these definitions together. Utility profiles use
`utility_models.json`, `utility_spells.json`, `utility_costs.json` and
`utility_social_models.json`. Stable custom effect/spell IDs, package precedence
and loose patches follow the existing adapter publication. Invalid complete
candidates fail atomically. Mandatory first-party provider declarations remain
reserved; data additions do not acquire script execution or owner-write privileges.

Light/concealment/detection are ordinary source-owned timed contributions with
duration, explicit dispellability and existing extend/refresh/replace/independent
policies. Compatible source matching retains captured incumbent power;
different sources remain independently removable. Common admission, costs,
percentile ownership, saves, timed clocks and content compatibility stay in the
existing casting/effect owners. `utility_rules.gd` validates each nested profile.

Utility `strongest` composition explicitly rejects until a family-specific range/
energy/category/tier comparison is qualified. Binary power must not silently
suppress unrelated detector categories or Normal/True tiers.

Charm and Pacify have chance settings and no duration. The existing per-recipient
applicability/defense/chance/save pipeline admits them. Positive retained save
percentage means binary social acceptance, never partial allegiance or an invented
countdown. Class targets are authoritative archetype `class`/`watch`; Pacify uses
the explicit body group `animals`, `humanoid`, `undead` or `daedra`. Wrong category,
player recipients and absent required providers have distinct normal/recovery
outcomes. Ordinary CHAR civilians have no implied adapter.

Baseline durations/costs are documented native training balance informed by DFU's
MIT behavioral reference. They do not claim exact classic values. Social chance
coefficients are deliberately affordable through the ordinary normal cost path.
Stock Light is warm following illumination; detector radius is strict `<14`
native metres and the stock current-membership refresh interval is 100 eligible
gameplay milliseconds.

## Concealment and perception

`timed_effects.utility.concealment(actor)` projects surviving source capabilities.
The actual M2 perception provider supplies those capabilities to NPC sensing.
Existing NPC eligible-time illusion windows retain their one percentile; UI,
detector refresh and render rate cannot create more draws. Invisibility blocks
the gate; stock Chameleon passes at 8%, through the published sensing policy.
Normal/True have equal baseline strength and independent break profiles. The December 17 extension adds Shadow to this same gate.

Optional NPC body `illusion_counters` names supported families. A counter removes
only its family from the current illusion context before priority selection. An
Invisibility counter therefore cannot silently counter coexisting Chameleon.
Counters grant no wall/geometry bypass or loss of ordinary sensory requirements.

Positive COMBAT `D0` breaks configured physical-break sources even when later
mitigation produces no loss. The callback requires the exact synchronous settled
COMBAT event proof. Accepted hostile magical applications break configured
magic-break sources after the actual intake releases. Fully resisted/missed
payloads never enter this callback. Hostile DOT emits one internal admitted-source
consequence for accepted creation or duration extension; a genuine extension is a
new hostile application even without another initial health pulse. Protected
targets' ongoing periodic notifications do not initiate fresh retaliation or
break renewed peace. All health pulses remain periodic, and the source consequence
emits no extra public health cue. Exact retry retains only its outstanding result.
Normal stock profiles break; True stock profiles
survive. Benign actions, Light, failed attempts and presentation never break them.

Enemy visual opacity is derived independently of gameplay perception: current
Invisibility hides ordinary actor art; Chameleon attenuates it. Detector proxies
remain independently authorized information and cannot make an attack eligible.

## Detection and illumination consumers

`utility.presentation(scope,actor)` returns detached current `lights`, `subjects`
and `refresh_ms`, or an explicit failed required-provider query. Enemy membership
uses current class/monster construction, independently of hostility. Magic uses
current active timed effects or a live soul mark. Treasure uses current ITEM collection membership for
WORLD dungeon treasure, ground piles and ready corpse containers; empty containers
and defeated actor representations are excluded. Every candidate belongs to the
current ready loaded location. No unloaded map/room discovery or inventory access
lease is granted.

Profiles select stable category identity, `enemy`/`magic`/`treasure`/`tags` filter,
explicit tags, bounded range, line-of-sight policy, eligible refresh interval,
color and any combination of `compass` and `aura` representations. NPC body
`detection_tags` supplies authoritative custom tags. The compatibility default is
`undead` for body group Undead and `life` otherwise, explicitly replaceable by data.
No new Life/Undead spell is silently unlocked.

[WORLD proximity](../../main_project/scripts/world/ARRIVALS.md#nearby-subjects)
runs a shared scan for the effective detectors. A detector can add
`scope` to its existing model. The default `loaded` includes admitted
subjects in this layout across a ready seam. `interior` and `exterior`
limit the side. `same-settlement` requires the same nonempty selected
town outdoors. A valid mismatch yields no matches. A missing required
provider yields unavailable. Stock uses strict three-dimensional
distance below 14 m, 100 ms of eligible time and no sight test.

For example, replace the complete `detector` inside a copy of the
[shipped model](../../main_project/content/magic/utility_models.json)
and patch its enclosing `value` field in `magic.timed` / `profiles`.
The [utility fixture](../../main_project/tests/magic_utility_cases.gd)
includes the spell, cost, grant and loose override for a new ID.

```json
{
  "scope": "interior", "category": "custom-life", "filter": "tags",
  "tags": ["life"], "range": 40, "line_of_sight": false,
  "refresh_ms": 60, "presentations": ["compass", "aura"], "color": [1, 0.5, 0.25]
}
```

Range is 0.01–512 m, refresh is an integer 1–1000 ms and each RGB
component is 0–1. A tag filter needs at least one valid tag. With
`line_of_sight` true, a blocked ray suppresses that contribution alone.
The shortest active interval schedules the shared sample. Incompatible
bindings invalidate it immediately. A failed read clears pointers and
auras and reports unavailable until a successful refresh. A saved active
source requires the same effective model, including any explicit scope.

Equivalent subject/category results deduplicate with stable source order; requested
representations compose. The stock AV consumer implements directional markers and
noncolliding generic through-wall aura proxies. It does not disclose names, exact
contents, active-effect details or attack authorization. Ending a source, subject
despawn or teardown removes its derived handles; another surviving source keeps
its authorized representation. Optional render quality never changes membership.

The AV consumer queries detection at the selected eligible-time cadence and on
source revision changes. Its per-frame light read is narrow and never rescans the
actor/loot population. Following candle placement raychecks its forward offset;
geometry, candle and aura nodes have no collision shape. One source-order-selected
current Light per actor prevents repeated rebuilds or overlapping sources from
multiplying emitter brightness. Color/range/energy/offset and candle/glow appearance
are validated data, not renderer-derived gameplay illumination. No implicit
light-reveals-concealment rule is introduced.

A failed required detector projection displays a source-owned `Detection
unavailable` status distinct from a successful empty result. Recovery or source
retirement clears it; presentation failure does not pause simulation or mutate
sources. The owner query returns explicit failure, not false empty-query success.

## Lasting NPC peace and attack boundaries

`sensing.pacify()` accepts only the current MAGIC utility operation proved by the
health delivery owner. NPC owns one current relationship per target/protected
caster. Repeated accepted applications replace the same relationship, preserve
normal cast cost/practice and grant no extra rewards. Peace has no default expiry
and survives caster absence, native restoration and ordinary source expiry.
It changes no team/faction/quest/crime/follower fact.

Pacification cancels unfinished protected-target melee admission/windup and
autonomous spell windup through the actual owners. Existing cadence/recovery and
committed facts remain; released spell flights, committed contacts, settled damage
and unrelated combat remain independent. Both NPC eligibility and physical contact
admission reject new attacks against protected actors. Accepted hostile physical
or initial magical action by that protected caster breaks only its matching
relationship if its policy permits. Pacification itself is not a hostile-break
action. Existing observations remain gameplay memory; stopping pursuit clears
only the now-ineligible destination/active target.

Default social spells cannot pacify the player, and there is no automatic NPC
choice for pacifying a player. Shared enemy casting can apply the same family to
eligible supported NPC recipients. Broader quest/civilian/global-calm adapters are
not supplied by this subset.

## Lifetime and SAVE

| Record | Owner and purpose | Consumers and release |
| --- | --- | --- |
| Active utility contribution | MAGIC, current capability/source lifetime | NPC/MOVE/UI/AV projections; remove on expiry, authorized removal or recipient retirement |
| Current peace relation | NPC, current nonhostility toward one stable caster | NPC eligibility, physical contact and native restore; remove on eligible hostile break or target's actual lifetime ending, not caster absence |
| Utility removal request/result | MAGIC, finish one actual accepted offensive cleanup | Existing timed source publication/release; clear immediately after delivery; retained failure blocks capture and retries before next time step |
| Social permission | MAGIC, synchronous admission proof only | NPC pacification/cancellation; clear after callback |
| Lights/markers/proxies | AV, current derived presentation | Reconcile/remove on source/subject/session changes; never SAVE |

Timed native v4 stores current sources and explicit bundle provenance under the
existing timed participant. Peace extends sensing state with
`sensing-native-peace-v1`, its exact underlying sensing schema and validated current
relationship policies. Original caster presence is not a required link; the living
NPC recipient is. A changed required social policy rejects before replacement.
Hydration restores sources/relationships without casting, charging, admission,
hostile breaks, cancellation, practice or replaying relationship creation. Source
and pending cleanup coherence guards must settle before capture. No old-format
history migration, completed receipt set or permanent action journal is added.

## Verification limits

Focused evidence is recorded in
[MAGIC-UTILITY-SOCIAL-2026-12-10.md](evidence/MAGIC-UTILITY-SOCIAL-2026-12-10.md).
Full IMP-064 and broader NPC and quest integration remain open. The December 17
extension covers language encounters in the current local composition. Comprehensive checkpoints and
exports remain deferred awaiting explicit user authorization.
