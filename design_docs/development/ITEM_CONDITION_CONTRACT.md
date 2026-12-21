**PH-08 / PH-14, 2026-12-21.** [Weapon poison and wear](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md)
settle on the same typed possession. Wear reads the post-consumption
revision. An ordinary positive-condition physical wear can renew ITEM's
existing encounter proof if only that operation advanced the serial.
Keep all custody, admission, durability, feedback and freshness checks.
A break, power payment, failed operation or intervening mutation still
invalidates the proof.

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

# ITEM condition and recoverable break lifecycle — IMP-018 Increment 3

## PH regular power payments, 2026-12-20

The [regular power inventory](evidence/PH-REGULAR-MAGIC-2026-12-20.md)
uses an explicit durable `enchanted-condition` selection on the unit. A
non-wearable wand or religious item has no pretend equipment slot. Its
condition is still checked against this profile. Physical wear and
`magic.item-power-v1` payments use separate original-source intents through
the custody requester's existing admission. A live cast release, eligible
positive-D0 strike or due held-power maintenance event authorizes only its
own payment. A separately charged store and fuel are not interchangeable
with condition.

Stock Used and Strikes require ten points for each paid member. They use
the committed-power phase, including delivery before final break cleanup.
An earlier physical break suppresses live-source work. Released flights,
timed effects and other items survive the break. A retained outstanding
consumer resumes through the same operation. The condition owner releases
completed requests, cleanup and auxiliary indexes via `release_combat`.
Settled native state retains condition and power provenance on the original
unit, with ongoing held powers in MAGIC. The pending-operation capture gate
still applies. This supersedes the earlier controlled-only limitation below
for these specific regular profiles.

**IMP-023 Increment 2:** The [native owner contract](SAVE_NATIVE_OWNER_CONTRACT.md)
retains settled condition profiles, episodes, outcomes, retired identities and
original combat-wear requests. Owner validation checks arithmetic and ITEM links;
loading publishes those facts without replaying wear, repair or break work.
Pending obligations still reject before replacement.

**IMP-019 Increment 3:** Increment 3 qualifies narrow real physical wear through the original custody requester and this condition/Breaks pipeline. It grants no generic COMBAT item mutation authority; real later effect and SAVE gates remain open. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

Extends [equipment](ITEM_EQUIPMENT_CONTRACT.md) and
[protection/powers](ITEM_PROTECTION_POWERS_CONTRACT.md). ITEM-013 governs condition;
RULE-016 calculates physical wear; COMBAT/MAGIC authorize their actual phases.
Repair services, costs and jobs remain ITEM-014/ECON. Native equipment SAVE and
real combat/MAGIC/QUEST providers remain named integration gates.

## DATA and source choice

`item.equipment:profiles`, `item-equipment-v1`, now includes `condition.json`.
Each equipment mapping explicitly references `condition`; its durability must
agree. Normal package add/replace/patch, captured loose precedence, deterministic
publication and atomic candidate rejection remain. Incomplete replacements reject.
Condition definitions are project-authored from ITEM-013-D01–D12, especially D04;
no appearance, generic power name or controlled power declaration selects fate.
Existing DFU construction values/art retain their recorded provenance/licenses.

A condition profile has schema/kind/provenance, `durability` (durable/non-durable),
`repairable`, `classification` (physical/enchanted/artifact), `fate` (retain/destroy),
`representation` (single-unit-v1/homogeneous-per-unit-v1), `charge` (empty or resource
key), `charge_maximum`, separate `charge_fate`, `breaks` (empty or participant key),
`protected` (reject/participant), `protection_provider`, and `warning_percent`.
Finite charge amounts are 0..2,147,483,647. Empty charge requires maximum zero.
Protected participation requires an explicit provider. Non-durable profiles cannot
repair or manufacture a physical break. Warning 0 disables warnings; 1..100 is
mechanically inert disclosure configuration, **not a stock gameplay threshold**.

Stock ordinary physical equipment retains at zero, unequipped/unusable. Explicit
enchanted/artifact profiles default to destruction. Overrides can retain either.
Those definitions do not attach actual enchantments/artifact families. Separate
charges retain on depletion unless their profile explicitly declares destruction.

`physical-wear` declares RULE-016 routing and arithmetic: weapon plus covering
shield instead of selected-part armor, numerator 10, offset 50, denominator 100,
fallback 20%, and `require_weapon: true`. This last routing predicate suppresses all baseline wear for unarmed/natural hits, including defensive wear. An explicit mod can change it. The pure `rule/item_wear.gd.resolve` uses positive D0 before health
saturation, captured source IDs/revisions and independent retained 0..99 draws
only when the integer formula returns zero. It draws nothing, mutates nothing,
and invents no natural/unarmed equipment source. COMBAT must retain the result
and authorize each original item outcome; retries cannot reselect equipment.

## Request and authorization

`core.items.condition.execute(requester, request)` requires exactly:
session/context/request/actor/inventory/layout, action, typed id, item_revision,
equipment_revision, provider, outcome, amount, profile. Actions are wear, repair,
charge, maximum and profile. Amounts are checked integers 0..2,147,483,647;
profile is empty except for an explicit profile change. Negative wear rejects,
zero wear is a no-op, excess wear subtracts `min(current, amount)` safely.
Maximum increases preserve current; positive decreases clamp. Zero maxima or
durability removal require an unsupported explicit transformation/migration.

The actual equipment requester declares `condition_providers: {action: provider}`
and optional `condition_participants: [provider]`. Typed one-Dictionary
`condition_prepare` and `condition_phase` methods are mandatory for this binding.
There is no production default authorizer. Preparation independently confirms the
exact request/outcome using detached original-source/current/candidate/profile
facts and required participant keys. It returns `{ok:true, contract:
"item-condition-v1", phase, participants}`. Participants must exactly match the
required list. Allowed phases are physical-wear/committed-power for wear,
charge/committed-charge for charge, otherwise the named action.
Committed condition power payments require the full amount; no implicit
underfunded exception or generic extra ten-point hit wear is introduced.
MAGIC-016's normal Used/Strikes ten-point cost remains its provider contract.

ITEM validates actual custody/container, actor/session, original source and both
revisions. Collection/capacity/semantic participants admit changes through the
existing commitment boundary. Shared operation identity conflicts across ITEM
services; authorizer/outcome/original-item identity also prevents spending the
same outcome under another request. Separate affected items can share a physical
component outcome. Exact retry returns retained progress/outcome; changed retry
conflicts. The shared operation lock bounds synchronous payload recursion.
Internal equipment cleanup uses a reserved four-component operation key and
carries its parent `condition_operation` explicitly. Public three-component
request keys, including cleanup, retain receipts only while their delivery remains
outstanding. Completed combat wear/cleanup records and auxiliary indexes release
through `release_combat`; current unit condition/provenance remains authoritative.

Single-unit profiles reject stack mutations. Explicit homogeneous profiles can
change homogeneous per-unit condition without changing quantity. Breaking or
destroying multiple units still requires an explicit split/semantic allocator;
this interface rejects without resource loss. Stack-wide/heterogeneous models
remain unsupported under the collection contract.

Repair is separately authorized, cannot resurrect retired identity, refill charges,
or rearm pending recovery. After completed recovery, repair above zero permits a
later genuine episode. Profile changes preserve condition and existing resources. The explicit selection is ITEM-owned `state.provenance["condition-profile"]`, so existing exact per-unit split/compatibility rules carry it with new identities and prevent merging explicit and implicit selections. The retained profile index is not a second policy authority. Generic special-state copying remains gated.
An explicit authorized first charge-model migration can initialize a previously
absent named resource using the requested bounded amount; reapplying a model
cannot refill it. Removing/replacing an existing charge model, or lowering its maximum below retained charges, requires migration.
Material reconciliation now calculates the new positive maximum and clamps current
without refill; it still uses construction/admission/collection interfaces.

## Episodes, ordering and recovery

A genuine positive-to-zero transition creates one stable operation-based episode.
Wear at zero does not repeat it. Separate declared destructive charge exhaustion
is recorded as a nonphysical lifecycle, without physical Breaks/feedback.

Condition payment commits first. A committed last-condition payload completes
against its retained bindings before actual source removal. The broken source is
unusable and CORE gates dependent gameplay throughout. Then required protected
participants acknowledge, the whole multi-slot binding departs, MAGIC removes
only departing source-bound powers, CHAR rebuilds physical protection, and the
equipment timing/interruption participant acknowledges. Declared Breaks runs once,
then concise feedback, then any custody removal/identity retirement. Ordinary
physical break finishes this lifecycle before later live-source strike work;
the existing physical outcome and independently released effects are retained.

Protected items reject unless profile and owner explicitly support their lifecycle.
A removal policy can declare `forced: compatible-break`; the requester must still
bind its removal provider and condition protection participant. The older
`recovery-required` policy and `forced_removal_status` query remain gates, never a
generic veto bypass. Missing required Breaks/protection providers reject admission.
Real quest/curse semantics remain their actual provider integrations.

Receipts retain input, event, episode, result, paid-payload/protection/bindings/
power/protection-projection/timing/Breaks/feedback/retirement completion facts and
outstanding CORE gates. Genuine partial failure returns committed recovery with
the unfinished obligation. Successful phases are skipped. Cleanup operations use the reserved four-component `condition-cleanup:<custody>:<context>:<request>` namespace and carry their original `condition_operation`; they cannot overwrite public three-component request receipts. External participants
retain idempotent outcomes by operation and phase, including commitment followed
by lost acknowledgment. Bindings and item properties cannot be transferred,
repaired, replaced or otherwise mutated around recovery. Cleanup's equipment gate
and the outer lifecycle gate are separate, so cleanup cannot release gameplay
before Breaks/feedback/retirement complete. CORE returns the original hold token even when a synchronous observer acquires another hold. ITEM fences both acquisition callbacks before continuing, so observer-triggered retirement cannot republish stale receipts or episodes. Session retirement clears all scoped
receipts and old callbacks fail.

## Current release and legacy controlled reconstruction

Combat wear now drops completed delivery/cleanup episodes, request/outcome indexes
and auxiliary selection entries. Do not serialize these merely because older
controlled APIs below expose such fields. Other non-combat ITEM lifecycle paths
need a scoped lifetime audit when assigned; this is not a claim they were rewritten.

The legacy controlled `retention` API can expose current condition/resource records, explicit profile overrides,
legacy episode/receipt/index fields, counters/content
identity and pending work. `reconstruct` is an owner-level controlled cold
reconstruction **after possessions/bindings/counters were already hydrated**.
It checks actual records/absent retired identities, profiles, complete phase facts,
outcome identities, content and counters, plus `condition_reconstruct_prepare`.
It neither creates items nor emits payloads, repairs, refills or break notices.
Pending reconstruction fails explicitly. Real persistence capture blocks condition
receipts and explicit per-unit profile selections (including split sources) with an explained `unsupported_condition_restore`; equipment SAVE/restore
is still gated. This is not native-SAVE or complete cross-session qualification.

Info/hover disclose actual current/max and Broken for durable sources. The stock
view observes one knowledge-safe committed notice per genuine break; rebuilding
does not wear, repair, replay or disclose enchantment/fate. Optional warnings use
the explicit profile threshold and do not change mechanics. UI owns presentation
only; temporary notice observation is separate from retained owner phase facts.

`review_inventory.ps1 -ConditionReview` demonstrates controlled wear/break/repair
in the real stock inventory and leaves the review open. `-SmokeTest` also exercises
that sequence and preserves worn/broken/repaired captures. No arbitrary player
debug controls, cheats, repair economy or full attack/casting families are supplied.
