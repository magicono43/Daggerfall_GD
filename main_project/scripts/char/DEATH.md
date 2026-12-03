**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](../../../design_docs/development/STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

# Current lethal resolution and death facts

Use the [state lifetime policy](../../../design_docs/development/STATE_LIFETIME_POLICY.md)
and [combat/impact contract](../../../design_docs/development/COMBAT_IMPACT_STATE_CONTRACT.md).
CHAR-023 still governs prevention, coherent survival and confirmed death. Removing
processing history does not change eligibility, source priorities, charges,
health math, corpse identity, CORE gating or the death presentation/return sequence.

## Only current lethal work

The shared `lethal_events.gd` resolver accepts the exact CHAR-owned vital request.
It retains the current source catalog/order, assigned decisions, completed success
consumption and phase cursor only while required settlement/delivery is unfinished.
Exact retry uses those decisions and never rolls or consumes again. Missing,
malformed or failed providers leave explicit pending work; they do not invent
survival/death. Source owners use their declared gameplay RNG and own their actual
eligibility/charge/effect state. Actor/session retirement fences late callbacks.

A bound prevention provider implements `lethal_sources(context)`,
`lethal_evaluate(context)` and `lethal_consume(context)` under the current typed
contract. After continuation is fulfilled, CHAR calls idempotent
`release_lethal_event(original_vital_request) -> {ok: true}` through the bound
provider. A failed/malformed release keeps the work pending. Provider-owned current
benefits/resources persist separately; their evaluation/consumption delivery
receipts are not a permanent per-attempt log.

For ordinary consumers, `acknowledge_vital` and `release_vital` close delivery.
Exhaustion uses the same resolver, retains incapacitation if fatigue remains zero,
and releases prevention work when its actual resolution finishes. There is no
legacy prevention-continuation path or migration of old unavailable episodes.

## Resulting facts and SAVE

Positive prevented health publishes coherently before notification; independent
fatigue/other holds remain authoritative. Otherwise CHAR commits zero health and
the exact death identity; CORE validates that fact before death/defeat handoff.
Presentation cannot create death. Once delivery closes, `lethal-state-v2` retains
only current confirmed death identity and small attribution/revision metadata.
It does not retain policy catalogs, failed decisions, rolls or receipt trees.
The fact lasts while its actor/corpse/quest consumer still needs it; owning-state
removal ends that lifetime. Death blocks player saves and does not modify existing
save files. Corpses/loot remain real gameplay state, not disposable receipts.

Current `char-native-v4` requires settled lethal delivery. Runtime pending event
formats are not a supported native history format. Restore validates current
facts/definitions and never re-evaluates prevention, consumes a charge, emits death
again or repeats corpse grants. Older v1/v2/v3/v4 actor-ledger compatibility claims
in prior increment evidence are historical, not current requirements.

Current details and qualified/controlled provider limits are recorded in the
[combat/impact implementation evidence](../../../design_docs/development/evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md).
