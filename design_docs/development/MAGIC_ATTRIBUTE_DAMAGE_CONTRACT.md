# Attribute damage, repair and transfer contract

Authority: MAGIC-018/019 and CHAR-011/018. This is the resource/stat/condition
assignment's bounded attribute contribution implementation. It does not accept
the parent task or reopen unrelated progression or transformation mechanics.

## Owners and data

`magic.attribute:profiles` contains validated models for `drain-attribute`,
`heal-attribute` and `transfer-attribute`. Each declares attribute, school,
recipient policy, save modifier, healability, ordinary-limit policy, explicit
dispellability and `oldest` or `newest` repair order. Baseline repair is oldest
first. Reserved executable definitions require a matching model in both reference
directions; costs must name the same school. Shipped/package/loose precedence and
content locking use the existing DATA registry. No effect is inferred from a
label, classic ordinal or missing family model.

The 24 native effect models cover eight attributes and the three actions. Their
small training spells/costs are replaceable project balance, informed by approved
rules rather than an exact original-executable comparison. Ordinary spell drain
is explicitly healable and dispellable. Condition sources use their own eligibility
and are never made ordinary dispellable spells by this adapter.

MAGIC's `timed_effects.attribute_damage` companion owns current nonzero penalties
and temporary condition bonuses. It has its own current-source identity cursor;
these facts have no fabricated timer or periodic reapplication. A source stores
only remaining magnitude, attribute, stable application order, permissions and
the required source/profile/attribution. Remaining damage is a gameplay fact,
not an accumulated cast receipt or an arithmetic replay history.

Ordinary source attribution includes original caster, cast bundle and captured
casting level. Dispel offers one current surviving bundle across timed bonuses
and persistent penalties, removes eligible entries in one coherent publication,
and preserves explicit protected entries. Own bundles need no chance; an external
selected bundle uses the existing one assigned Dispel roll. Native validation
rejects inconsistent provenance within a shared bundle.

Each admitted authored spell entry uses its own operation identity as source ID;
the bundle remains the cast identity. Identical effect entries in one spell
therefore preserve separate application order and remaining damage. This is a
current contribution identity, not retained completed delivery work.

CHAR combines signed current contributions and owns permanent attributes, live
clamping and derived pools. Attribute rows permit safe signed values; cap rows
remain nonnegative. Both current and potentially resumed fortification domains
are validated, including the lower envelope after positive sources expire.

Positive and negative sources are also validated independently: opposite signs
cannot conceal a future numeric overflow when one source expires, is repaired or
is removed. This bounded domain is conservative. NPC admission additionally
requires positive fatigue capacity after removable positive MAGIC sources end;
it cannot accept a protected future depletion and later strand unavailable NPC
exhaustion cleanup. Repair/removal that restores a supported state remains legal.

## Admission, conservation and repair

Spell applications use the real paid casting/effect pipeline and captured
magnitude/retained save result. Default ordinary drain permits at most
`max(0, currentPermanent - 1 - existingOrdinaryDamage)` new penalty. The outcome
reports the actual new addition. A saturated source adds zero, creates no
invisible repair debt and supplies zero transfer gain.

The pure `drain_available` query exposes current budget/capacity eligibility to
NPC usefulness without inspecting hidden defenses or drawing RNG. The normal NPC
executor applies the same attributed source mutations and source-aware repair.
The shared usefulness entry point skips attribute damage, transfer and repair
entries whose captured-level maximum magnitude is zero, so they cannot justify
a paid autonomous cast. The [independent mod review](evidence/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md)
also exercises loose newest-first repair, protected nonordinary source damage,
mixed-bundle Dispel and actual native reconstruction.

Repair consumes its resolved budget across current eligible negative sources in
stable application order. Every source moves toward zero; a fully repaired
contribution is removed. Permanent values, protected penalties, positive drug
contributions and unrelated attributes remain unchanged. Repairing disease or
poison symptoms leaves the underlying condition/lifetime/progression owner intact.

Attribute transfer preflights both living endpoints before target mutation, then
uses actual newly added target penalty as the maximum matching-attribute repair
budget for its caster. A healthy caster receives no fortification or permanent
growth. The paired transfer owner retains only unfinished target/gain work and
releases each consumed source result after retaining its actual outcome.

Removing one source recomputes from permanent values and remaining signed
contributions. Capacity increases leave current pools unchanged; decreases clamp
only excess. There is no old whole-character snapshot restoration and no refill
from repair/removal. Source-clamp fatigue exhaustion uses CHAR's explicit
consequence handoff, including safe recovery/death prevention, rather than
stranding a pending transition or inventing an attribute-zero death rule.

## Interfaces and processing lifetime

| Interface / record | Purpose and consumer | Release condition |
| --- | --- | --- |
| `apply_spell` / `repair_spell` | Actual admitted health executor operation; numeric mutation and outcome | One assigned result until executor consumes/releases it |
| `damage_source` / `bonus_source` | Exact condition-owned attributed payload | Condition current payload consumes/releases the result |
| `remove_source` | Clears one condition's remaining contributions; optional positives-only completion cleanup | Condition cleanup consumes/releases it |
| Timed `remove_contributions` | Current Dispel/coordinator selection; mixed timed and persistent spell entries publish atomically | Dispel consumes/releases result; protected/condition sources survive ordinary Dispel |
| Current contribution | MAGIC numeric source; CHAR, HUD, repair/removal and native readers | Full repair, eligible source removal, recipient retirement |
| `source_remaining` | Detached current penalty/bonus magnitudes for the condition owner | Query retains no work or history |
| CHAR `permanent_intake` | Explicit validated permanent producer; reconciles current ordinary penalties | Result/source publication fulfilled, then temporary work removed |

All mutation requests require current session, stable identities, bounded typed
amounts and owner attestation. An arbitrary callback possessing a source ID cannot
mutate another owner's facts. Only one source result is in flight at a time.

There are at most 128 current contributions per actor. A new addition at source,
identity or supported cumulative numeric limits produces an ordinary zero actual
addition and releases its result. Existing penalties and identity cursor remain
unchanged; repair/removal remain available. Unsafe individual requests still
reject validation. No overflowing source creates hidden damage or retry deadlock.
Retry reuses its assigned candidate/result; capture remains blocked until that
actual consumer releases it. No completed result is retained solely as proof of
acknowledgement. Condition notification follows source result release so lifecycle
cleanup cannot reenter an unfinished numeric publication.

Magicka cap-clamp notifications are removed after their synchronous presentation
delivery; they do not become a history of source toggles. Actual pending fatigue
consequences retain their separate CHAR consumer until it settles.

`timed.modifier_consequence_context(request)` is a pure projection available only
during the exact current modifier publication. Matching unfinished attribute work
projects original spell caster/profile, or delegates to the conditions owner's
exact actor/operation/source projection. All condition-owned current work delegates,
including bonus removal/cleanup requests with no origin dictionary. A physical
condition additionally
projects its exact unfinished COMBAT parent component, so attribute-induced
capacity collapse cannot discard owed physical damage. Missing known condition
provenance rejects; unrelated expiry/removal/permanent changes use the explicit
neutral capacity-change cause. CHAR retains these small causal fields only in
its current collapse episode. No completed request or duplicate history is added.

## Permanent values and actor boundaries

`CHAR.magic_modifiers.permanent_intake(provider, request)` requires exact current
provider attestation and current actor revision, plus published permanent bounds.
The old permanent value and ordinary penalties change in one CHAR/MAGIC source
publication. A decrease removes only excess ordinary damage, newest source first,
preserving older penalties. A later increase neither reintroduces removed excess
nor creates fresh damage. Existing disease/poison and protected sources are not
silently reconciled as ordinary drain.

No stock progression/reward producer of runtime permanent-attribute changes is
delivered. The maintained course qualifies this explicit owner boundary using a
controlled authorized producer and real CHAR state; it does not claim completed
progression integration. Ordinary spell damage/repair never uses this permanent
mutation route.

The permanent-producer seam currently accepts the actual player only. NPC
permanent assignment changes require a separate encounter-assignment/native
adapter and reject before publication. Ordinary NPC source penalties and repair
remain supported through the shared spell executor.

Player and NPC spell effects share the actual pipeline and typed source owner.
NPC exhaustion behavior remains unqualified. A prospective new NPC source that
would cause fatigue depletion is explicitly ineligible before numeric mutation.
If source removal requires an unavailable NPC exhaustion adapter, recovery retains
the truthful current source rather than claiming completion or leaving an orphan
bonus. This is a stated provider limit, not NPC attribute-damage immunity.

## Native state and presentation

`magic-timed-native-v5` stores timed sources plus `damage` and `damage_serial`.
Persistent damage alone keeps the active-source participant required. Native
validation checks identities, nonzero safe amounts, source/model compatibility,
combined signed CHAR projection and ordinary damage's current permanent-value
budget. Conditions validate their cross-participant source IDs/signatures; an
orphan condition contribution is rejected before reconstruction.

Restore rebuilds current owner facts and CHAR projection without fresh magnitude,
payment, damage, repair, transfer or source activation. The original caster may be
unloaded/dead without erasing ordinary remaining damage. Missing required source
definitions use explicit incompatibility recovery. Old source formats are not
migrated to this schema implicitly.

The existing character sheet reads actual live/permanent values and source
breakdowns. Ordinary persistent spell penalties are disclosed with their remaining
value and healability. The conditions owner controls whether an infection/poison
is known; hidden condition penalties do not leak a separate unconditional HUD
entry. Labels are presentation bounded without restricting valid DATA names.

IMP-034 adds an optional player-from-enemy Agility transfer. Declare an
external, nonrepairable, nondispellable transfer with the complete link in
[the mod guide](../../main_project/content/magic/README.md). Measure range
once at admission. Bound the post-defense amount by both the victim floor
and the receiver's free capacity. This conserving variant has no separate
permanent injury. It publishes equal signed rows under one identity and
one calendar deadline. A missing recipient rejects before loss. Between
loss and credit MAGIC retains the prepared rows and blocks capture. Death
or departure retracts the counterpart. Native validation requires both
endpoints, the same spell, component, power, phase and supported model.
Ordinary unlinked drains retain their own actual-loss and overflow rules.
No baseline linked spell, new script privilege,
resurrection or unrelated permanent-stat mechanic was added. Broad checkpoints,
exports and parent/milestone acceptance remain separately deferred.
