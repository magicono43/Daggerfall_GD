**PH-21 / PH-14, 2026-12-21.** See [outdoor expiry](evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
For a live exterior pile ITEM carries a keyed clock in `native.outdoor`.
Each value identifies site, exterior layout, exact container, last deposit
as canonical unsigned decimal milliseconds and the resolved policy ID,
duration and protection. WORLD supplies original time and placement.
Check current custody and remaining eligibility against saved TIME.
Unsupported claims, empty placements and unfinished transfers block
publication. Release on removal or scope retirement. No heap or move log.

**PH-14 / PH-18, 2026-12-21.** See the [portable light evidence](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md).
Keep per-unit fuel, progress in milliseconds plus residual nanoseconds
and a lit bit in resources. Oil carries substance and current volume.
Validate locked type, disposition, membership, cap, identity and bounds.
Only one carried quantity-one source may be lit. Rebuild the index from
those possessions. SAVE excludes the input cursor, picker and settled operations.
The checked mutation is synchronous. Neither a split nor a pour can be saved
partly complete.

**PH-08 / PH-14, 2026-12-21.** See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
The optional unspent dose is part of the quantity-one weapon in
`item-state-v2`. Validate exact shape, original typed ID, template,
resolved policy, effect, compatible model and signature. The ordinary
native identity, equipment, custody and reconstruction validators still
apply. A pending dose blocks capture. Spending removes the field.
Uncoated items retain their previous shape.

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** The existing
native owner captures the actual contents of current possessions. Validate
book and recipe links, dose settings, knowledge, light bounds and unique
carried source, and enchantment signature, source uses and paid resources
against compatible definitions before replacing live state. Hydration
reindexes the lit unit and reconnects held MAGIC state without another
activation, charge, learning event or discovery. Earlier data fingerprints
are incompatible. No historical assignment or receipt migration.

**PH-15 A1, 2026-12-05:** [Selected armor outfit compatibility](ARMOR_PRESENTATION_OUTFITS_CONTRACT.md)
resolves the saved declared construction pool independently of the current title
choice. Current ITEM category/material/style/body/dye, condition, custody and
equipment restore without grants. Equipment-reference capture now emits stable
owner/slot order after removal/re-equip; no reference meaning or native schema
changes. Existing settled boundaries and owner/provider checks remain.

**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**IMP-022 Increment-3 consumer, 2026-11-30:** [Committed-slot workflows](SAVE_SLOT_WORKFLOW_CONTRACT.md) transport an exact catalog reference to CORE preflight and retain the existing ITEM capture participant. They do not change `item-state-v1`, reconstruct ITEM state, rerun grants, or establish missing native equipment/condition/NPC/corpse/interaction readiness. Real multi-owner reconstruction/linking remains IMP-023.

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

**IMP-021 Increment 1, 2026-11-30:** See the [assigned-loot contract](LOOT_ASSIGNMENT_CONTRACT.md) for the additive, complete-publication collaborator, explicit source contexts and retained recovery. The optional loot extension retains pending/empty/published facts and validates retained selections without live draws. Existing equipment/NPC/native SAVE gates remain unchanged.

# ITEM persistence participant v1

**Stock Gold follow-up:** [Current evidence](evidence/PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
keeps hidden carried balances as the same physical ITEM records. Currency view
mode/text/audio are cosmetic compatibility exclusions. WORLD now retains a chosen
pile billboard profile, checked with its current required resource before native
replacement. Actual contents, quantities, values, weights, origins and custody
remain current owner facts; UI drafts/remotes do not become restored authority.

**M2 P2 integration, 2026-12-02:** P2 supports a real empty entry inventory under the narrow `builtin.walking-inventory-v1` requester declaration. Its ITEM-allocated collection, revision-one empty arrangement, counters and custody restore normally. Native/corpse cross-owner checks distinguish this qualified entry context from retained no-grant corpse custody. No possessions, grants, equipment callbacks or owner obligations are fabricated or omitted. See the
[P2 owner contract](M2_WALKING_PERSISTENCE_CONTRACT.md) for compatibility and the linked focused evidence.
This extends the accepted component scope without accepting IMP-024/M2 or
authorizing comprehensive checks/exports. Historical limitations below retain
their original delivery scope.

**IMP-023 Increment-2 native integration:** `prepared_current` attests the original
owner/ticket/token/content without copying possessions. SAVE alone can call
`transfer_preparation` at CORE's clean replacement baseline; it checks exact original
and replacement tickets, operation ID/generation, provider, content and one-time
lifetime. Transferred publication requires the exact replacement ticket. Old-ticket
retirement cannot clear it. Real publication requires saved requester/source
equality and exact owner links. The additive `item-native-v1` component retains
settled equipment/condition records only when the exact real native participant
composition is present. Its private publication permit cannot admit ordinary
ITEM mutations during loading. Corpse containers use checked retained no-grant
contexts; they cannot call fresh construction. Scoped cleanup expires published
restore capabilities. Legacy profiles retain their unsupported-state gates.
See the [native owner contract](SAVE_NATIVE_OWNER_CONTRACT.md),
[phase contract](SAVE_RECONSTRUCTION_CONTRACT.md) and
[execution record](evidence/IMP-023-INCREMENT-2-2026-12-01.md).

**IMP-023 Increment 1:** [SAVE native preflight](SAVE_PREFLIGHT_CONTRACT.md)
consumes actual `validate_payload` and `prepare` under the exact CORE provider/load
ticket. `compatibility_context()` returns a detached current compatibility value;
`cancel_preparation(ticket)` retires only that request's transient candidate.
Neither changes ITEM facts, grants wider preparation authority or publishes saved
state. Equipment/condition/corpse and real linking/native entry gates remain.

**IMP-022 Increment 2 integration:** SAVE publication consumes the same settled,
detached ITEM capture through the [publication/recovery contract](SAVE_PUBLICATION_RECOVERY_CONTRACT.md).
It validates owners on the main thread before handing value data to background
encoding/staging; it never copies ITEM's private store or invokes live ITEM
validators on the worker. `item-state-v1` and every native reconstruction and
unsupported-state gate remain unchanged. Committed transport does not restore ITEM.

**IMP-022 Increment 1, 2026-11-30:** The actual participant is now consumed by
the [settled capture/generation boundary](SAVE_CAPTURE_FORMAT_CONTRACT.md).
`capture()` additionally returns a transient decimal `revision`;
`capture_revision()` detects another owner callback changing ITEM after capture.
Validation-time ITEM mutation rejects as unsettled. `validate_payload()` exposes
read-only owner validation for the envelope without creating a restore ticket.
The durable `item-state-v1` schema and every unsupported-state/native-restore gate
remain unchanged. An encoded generation is not a committed slot or room restore.

**2026-11-28 Increment 3:** [Condition lifecycle contract](ITEM_CONDITION_CONTRACT.md) adds checked resources, explicit profiles, phased break cleanup, material-max clamp and controlled owner reconstruction. Native equipment/condition SAVE and real gameplay providers remain gated. Earlier increment limitations below retain their historical scope.

**IMP-018 Increment-1 readiness gate:** [Equipment admission](ITEM_EQUIPMENT_CONTRACT.md)
does not yet supply a native equipment restore participant. Capture explicitly
gates equipment requester contexts, live bindings and retained equipment receipts.
Preflight gates an equipment context, equipped state or equipment state binding
without that participant. Existing controlled typed-reference acknowledgments
remain valid in their previous non-equipped scope; they cannot reconstruct this
owner's slot arrangement/preparation. The maintained negative cases verify
rejection without modifying payload, outgoing ITEM state or restore context.

IMP-017 increment 4 implements `core.items.persistence`. SAVE still owns file
transport, generation integrity, slots and multi-owner orchestration (IMP-022).
CORE owns replacement, gating, cleanup and Session Restored (IMP-023). A successful
ITEM publication alone establishes none of those complete-service gates.

## PH-14 G1 supported coin and pile composition

See the [G1 ledger](evidence/PH-14-G1-2026-12-05.md) for current implementation
and focused/deferred evidence. The current `item-state-v2` payload retains current
coin counts, denomination/unit/value/weight identity, origin and actual custody.
The native component can identify the actual WORLD requester for a ground-pile
context. WORLD contributes stable pile placement/visit/container links, and its
cross-owner validator rejects orphan or conflicting contexts/containers. Native
hydration rebuilds membership from the actual possessions; it does not call money
intake, loot assignment or payment commitment.

Production still supports settled work only: open UI/leases, pending source or
corpse preparation, money delivery/settlement and required acquisition follow-up
reject capture. Coin contexts do not admit credit/issuance/tender providers by
being called ordinary. Missing/incompatible monetary definitions and unsupported
provider declarations reject preflight before outgoing teardown. Old session
quantity prompts and target incarnations do not survive restoration as authority.
No historical-save migration is assigned. Earlier receipt/history statements
below retain their original component scope, subject to the current lifetime
policy and explicit release contract in [capacity/tender](ITEM_CAPACITY_TENDER_CONTRACT.md).

## Durable payload

`item-state-v1` contains compatibility, explicit physical/identity units, all three
canonical uint64 decimal high-water counters, exclusive custody/context
declarations, authoritative source clock and original wagon/context identities,
possessions, containers, construction/generation/collection/monetary operation
records, committed quote claims, collection serial and typed references. Capture
is isolated and requires the composed coordinator, ready scope and settled ITEM
boundary. All currently supported custodians are included regardless of access.
Each possession occurs once; container membership and identity order are rebuilt.
No restacking or positive-intake admission occurs during hydration.

The participant accepts at most 32 nesting levels, 4,000,000 visited values,
65,536 entries per container, 1,024-character keys and 65,536-character strings.
Quantities remain 1..2,147,483,647; physical/accounting integers use the existing
exact 0..9,007,199,254,740,991 domain. Persistent IDs/counters use canonical
decimal strings through 18,446,744,073,709,551,615, with zero only as an unused
counter sentinel. These are explicit technical bounds, not new vanilla stack caps.

Runtime Objects authorize requests. Durable operation keys use the CORE-validated
exclusive `custody:context:request` claim. Scope fields in participant envelopes
are normalized on capture and explicitly rebound to the replacement session.
Neither engine Object IDs nor WeakRefs, capabilities, callbacks, UI selections,
uncommitted tender plans or derived capacity caches are durable authority.

Monetary records retain actual denomination quantities and each letter's identity,
issuer, face unit, remaining face, provider/version, weight and provenance.
Committed tender records retain exact quote/debit/delivery/change facts and the
outstanding ECON acknowledgment. `econ-ack-v1` marks restored settlement receipts;
`recover_money` only calls the current authorized ECON acknowledgment participant.
It never invokes payment preparation, debit, delivery, issuance or RNG. Old UI
acceptance cannot resume a restored operation. ECON must retain its own durable
idempotency result under the stable quote/operation identity.
Providers must explicitly declare `recovery-v1` before pending acknowledgment
capture/restore is supported. The controlled fixture persists ECON facts separately
and loses a response after credit commitment; recovery cannot repeat that credit.

Incomplete generation and collection technical recovery without a delivered
continuation owner explicitly prevent capture/restore. They are not omitted or
reported as completed. Complete/partial terminal collection outcomes and retired
construction outcomes remain retained. Live equipment/effect/service/quest/light
semantics are not introduced: required references must be typed and linked by an
explicit participant, and unavailable required owners fail readiness.

## Preflight and publication

`prepare(coordinator, core_ticket, payload)` is permitted only during the exact
CORE load preflight. It validates bounded plain typed data, v1 schema, exact locked
DATA compatibility, canonical IDs/counters including retired receipt claims,
uniqueness, custody, physical quantities, instrument representation and references
without changing the source or outgoing store.

Nonmonetary semantic records must match the semantic intake representation:
matching kind/type, stack identity, no constructed body/visual projection, and
the same bounded per-unit properties and exact microkg boundary used at intake.
Their stack policy must resolve to a type contract before state validation.
The `semantic` category string alone cannot waive construction-reference checks.

No legacy migration is registered;
unsupported versions and required definition/provider differences require an
explicit future migration. No fallback item or money conversion exists.

`publish(coordinator, core_ticket, candidate, links)` requires the matching
operation generation, current coordinator, content ticket and replacement scope,
and CORE's initializing phase. Candidate records register before references;
membership/order are rebuilt off to the side. Current providers must explicitly
rebind exactly the saved custody/capacity declarations. The required participant
reports restored clock, linked references and reconstructed sources through
`item_restore_links`. The original clock and wagon/context identities are checked
again. Publication is one callback-free replacement after all required checks.
Failure consumes the candidate without partially replacing ITEM; CORE coordinates
other participants' cleanup. Duplicate, stale and reentrant publication rejects.
CORE's load-only `bind_item_restore_participants` composes the replacement
requesters before hydration, and final admission checks the exact declared services
and ITEM publication ticket. Required real CHAR capacity projections and current
provider modifiers must be valid before ITEM publication. Precision and aggregate
load overflow are checked independently of ordinary intake capacity admission.

Compatibility includes selected RULE contracts/providers/versions and monetary
provider capabilities. DATA hashes resolved values, identities, field winners and
contributor provenance. Absolute staging roots and attempt-specific omission tokens
are excluded from durable compatibility; package/file/version identity remains.

CHAR's own reconstruction remains authoritative for saved current pools and
source-derived limits. ITEM rebuilds its indexes/caches from actual records and
does not replay equip/use/grants or contribute a second copy of modifiers. Current
access remains a query against the original storage and provider context; lack of
access never means an empty inventory. Overweight storage is preserved.

The controlled persistence suite uses actual CORE/ITEM/CHAR/DATA/RULE interfaces
and a disposable transport, with controlled SAVE, ECON and link participants.
Production slots, complete-room phased restore, live owner links and M2 remain
separate gates. Execution evidence records exact qualified scope and limitations.
**PH-14 G2, 2026-12-06:** Native WORLD requester validation now also recognizes
exact settled dungeon source contexts, with cross-owner original source/visit,
assignment/container, appearance and definition checks. No load-time issuance,
completed processing trees or old-save migration is added. See the
[dungeon treasure contract](DUNGEON_TREASURE_CONTRACT.md) and
[execution evidence](evidence/PH-14-G2-2026-12-06.md). Required changed layouts/data
reject through the existing compatibility fences; broader gates stay deferred.
