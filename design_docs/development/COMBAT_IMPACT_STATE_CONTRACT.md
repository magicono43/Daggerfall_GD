**AV attack reads, 2026-12-12.** The stock enemy timeline exposes only its
current active attack ID to creature audio. A stale scope, absent attack or
finished or cancelled phase yields an empty cursor. Rendering retains the full
presentation interface and custom providers retain ordered callbacks. The
[AV contract](M2_LOCAL_PRESENTATION_CONTRACT.md) covers the consumer's lifetime.

**Physical archery extension, 2026-12-10:** [Physical archery](PHYSICAL_ARCHERY_CONTRACT.md) keeps current airborne facts and genuinely unfinished release/impact stages. ITEM consumes distinct units and releases its delivery when COMBAT accepts it; recovery inserts the matching unit before physical damage so real corpse transfer conserves it. Terminal flights and completed processing records are removed. The saved scalar release cursor prevents identity reuse without storing shot histories.

**Nonmagical door D1 extension, 2026-12-03:** An actual admitted player central contact can now settle through LOC. COMBAT retains `_environment_pending` only until the original player contact consumes its result, including lost-ack retry. CHAR pays the genuine swing cost first; no door health or environmental hand practice is added. LOC receives the exact contact and current WORLD unclaimed/nonmagical proof, owns the one bash roll and resulting lock/motion, and rejects missing required context. Native capture refuses unfinished delivery; scope retirement releases it. See [D1 contract](../../main_project/scripts/loc/MECHANISMS.md) and [execution evidence](evidence/IMP-042-D1-2026-12-03.md).

**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

# Combat and impacts — current work and resulting state

**PH-15 C1 static-contact delivery, 2026-12-04:** Static world impacts now share
the existing `_environment_pending` lifetime with mechanism contacts. Physical
COMBAT retains the original request/result only until player COMBAT accepts it;
`environment_feedback_current` attests the exact current receipt for AV, and
`operation_released` releases AV dedup after contact consumption. Lost return
acknowledgements neither re-emit the contact nor replay its cue. Static receipts
still contain no actor components, health loss, practice or wall mutation.
Native capture refuses unfinished delivery; completed contact/audio is not saved.
See [C1 evidence](evidence/PH-15-C1-2026-12-04.md).

**PH physical prevention composition, 2026-12-03:** Fresh nonmagical entry and
native local load bind the actual CHAR physical prevention directory. The same
bounded absence proof checks current CHAR obligations/sources, ordinary ITEM
state and WORLD unclaimed physical context. It admits no absent MAGIC/claim
provider. This lets actual fatal falls complete CHAR death settlement and MOVE
release without changing the lifetime table or SAVE schemas below. See
[focused movement evidence](evidence/PH-MOVEMENT-POLISH-2026-12-03.md).

**User authorization, 2026-12-02:** Replace accumulating combat/impact histories
with current state and temporary delivery work. A miss remains an actual outcome
for feedback and reactions. Forget processing records once all their purposes are
fulfilled. No old-save migration, history checkpoints or digest chains. See the
[increment evidence](evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md).

## Lifetime and ownership

| Owner | Temporary work | Release boundary | Resulting state kept |
| --- | --- | --- | --- |
| Player COMBAT | Current timeline, captured source/contacts and pending delivery | Required settlement and animation/cancellation complete | Hand, preparation/cooldown and scalar sequence |
| Enemy COMBAT | Current attack and assigned opportunity draws | Required contact delivery and recovery/cancellation complete | Actor's current cooldown/cadence and scalar sequence |
| Physical COMBAT | Current target components, assigned numeric rolls, phase results and owner requests | Producer accepts result; required owners release delivery receipts | Current effect cadence where it still affects gameplay |
| CHAR combat accounting | One current strike's cost/practice and depletion obligation | Strike complete; exhaustion complete if required | Current fatigue/practice totals |
| CHAR vital intake | Committed change awaiting acknowledgement/release | Exact bound consumer accepts its settled result | Current pools and any unresolved depletion |
| CHAR lethal intake | Current source decisions/consumption and continuation | Bound consumer completes continuation and provider releases its receipt | Compact confirmed death identity/attribution, or current surviving health |
| ITEM condition | Wear delivery, break cleanup, equipment transition | All condition phases complete and COMBAT accepts result | Actual item condition, possessions and equipped arrangement |
| NPC motion | Impulse delivery receipt | COMBAT accepts impulse result | Current impulse strength/direction until consumed by motion |
| NPC sensing | Hostile-outcome delivery receipt | COMBAT's completed target delivery releases it | Current victim/attacker hostility and applicable observation |
| MOVE landing | Current fall/landing and pending health request | Health settlement and owner release, then feedback dispatch | Current airborne state or standing pose; scalar landing cursor |
| MOVE crush | Pending health consequence; prevented crush awaiting safe proposal | Death settles, or original mechanism provides safe collision recovery | Current body/geometry and scoped sequence |
| AV | Delivery dedup while COMBAT can redeliver; active voices/animations | COMBAT releases operation; playback finishes independently | Bounded active playback and finite resource caches |

These are purpose-based lifetimes, not periodic pruning. No finished swing,
target, landing or crush needs an indefinite slot in an array/map. Current scalar
counters may gain digits without creating a per-action collection. DATA provenance,
content compatibility fingerprints and existing operation-ID construction are
separate from action-history retention; no hash chain/checkpoint is introduced.

## Retry and ordering

Assigned gameplay draws and completed phases remain attached to the in-flight
operation through technical retries. Health, wear, practice and effects are not
reapplied just because a return value was lost. The producer accepts the result,
then asks required consumers to release delivery data. Failed release leaves the
operation recoverable. Erasure is idempotent while the original request remains
authorized. After closure, an obsolete request fails current admission/revision or
scope checks. Late callbacks cannot complete work in a replacement session.

A final exhausting strike completes its contacts/practice before exhaustion is
announced. Its depletion record remains only until that recovery resolves and is
acknowledged. A prevented crush remains gated until actual safe body clearance;
survival does not grant immunity. An already fulfilled crush recovery is obsolete,
not a historical query returning its old result.

## Feedback and provider contracts

Existing AV handles swing playback from current player presentation and impact,
parry, voice/blood and enemy cues from settled component events. Misses retain
their outcome until these consumers can observe it. Sound resources/playback own
their lifetimes and do not require a permanent gameplay receipt. Current playback
is not cancelled when its delivery-dedup entry is removed.

Required physical phase providers implement idempotent
`release_physical_phase(original_request) -> {ok: true}` after successful phase
delivery. They retain resulting active effects independently. Required prevention
providers implement idempotent `release_lethal_event(original_vital_request)` after
the event's continuation completes. Missing/failed release is an explicit pending
obligation, not permission to drop the provider's work. Real MAGIC/prevention
families remain separately unqualified; focused tests label controlled providers.

Confirmed death retains a small `lethal-state-v2` fact for CORE/NPC/corpse identity
checks. It does not retain evaluated source lists, rolls or provider receipt trees.
Death still blocks player saves and preserves the existing return sequence.
Permanent NPC cancellation/defeat also retires its effect cadence and local
retaliation facts, after pending delivery closes. Existing geometry-residency
memory/contribution rules remain distinct; this does not change their gameplay.
Completed wear does not retain a second per-item selection index: current unit
provenance and validated definitions own that selection. Broken items retain their
actual condition/equipment state, without the processing episode.

## Persistence and verification

**PH enemy melee, 2026-12-12.** The additional
[stock step read](ENEMY_ATTACK_COMMITMENT_CONTRACT.md#ph-melee-reads-at-60-hz)
extends the waiting optimization below. It shares context preparation
while reading full current restrictions on due or active actors.
[Physical checks](PHYSICAL_SETTLEMENT_CONTRACT.md#current-melee-reads)
can also share a context within one actor pair. Neither survives provider
delivery. Only locked definition data can span packets. No new processing
record, save field, migration or change to settled eligibility.

**Enemy melee waiting reads, 2026-12-11:** Stock COMBAT can omit full restriction
preparation only when the existing cadence calculation finds no eligible
opportunity in the current packet and no attack, admission or draw remains
unfinished. The optional encounter `attack_waiting_read(session)` contract reads
current CHAR eligibility/Speed and MAGIC paralysis without callbacks. It advances
the same cooldown/phase once, or freezes both under the same restrictions. It
does not query intent/contact or draw RNG when no opportunity is due.

The stock encounter grants this interface only after current WORLD/ITEM context
and the complete pure owner/placement composition qualify, including the
resource-consequence owner queried between actors. Custom providers keep
ordinary restriction callbacks unless they explicitly supply the interface.
COMBAT drops the waiting port before ordinary provider/commit work and on return;
held CHAR ports end with their current actor state or scope. Due opportunities,
unfinished delivery, source/contact/collision checks and attack cancellation use
the existing full path. Runtime ports are not SAVE fields; existing cooldown and
phase facts retain their current native contract. Physics remains 60 Hz. See
[measurements and focused coverage](evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).

Current native envelopes are **`char-native-v4`**, **`movement-native-v3`** and
**`combat-native-v2`**. `move-air-state-v2` has no completed `outcomes` collection.
`physical-native-v2` stores current configuration/definitions and applicable
cadence; `player-attacks-native-v2` stores current hand/preparation/configuration
and the sequence counter. Neither has completed attack/target/request histories.
Start a fresh session; no migration or legacy-save qualification is included.
Native save requires settled owner work; restoration assigns current state rather
than replaying old attacks, effects, damage, practice or wear.

Focused selectors: `verify_m2_persistence.ps1 -Mode headless|rendered -Consequences`
for real entry/play/fresh save/separate cold load;
`review_physical_settlement.ps1 -Check [-Headless] -Transient` for the new combat
owner course; and `-ImpactTransient`
with optional `-ImpactDeath` for real jumps/compression and labelled assigned-distance
landing boundary checks. Historical retention-course tests are not current passes.
No comprehensive matrix, corpus sweep or export is authorized by this increment.
