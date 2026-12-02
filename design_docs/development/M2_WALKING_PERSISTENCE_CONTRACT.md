# M2 P2 walking persistence

Implementation contract for the issued [P2 assignment](handoffs/M2-PLAYABLE-INTEGRATION-2-PROMPT.md).
Execution status and focused evidence belong to the P2 delivery ledger. This
extends accepted P1 and the accepted component owners; it does not accept M2,
IMP-024 or start P3–P5/M3.

## Fresh save-character identity

CHAR owns `scripts/char/save_character_identity.gd`, composed by `actor_state.gd`.
Its canonical nonzero uint64 decimal character number is distinct from actor key
`player`, transient CORE scope, and SAVE's independent slot/generation numbers.
The existing storage owner/adapter and catalog authority must be current. Allocation
holds that adapter's existing work guard and rechecks the exact gated fresh CORE
operation before returning. A loaded session retains its manifest character.

`saves/character-sequence.json` is CHAR allocation authority, exactly
`{schema: "char-save-sequence-v1", high_water: "<canonical uint64 including zero>"}`.
It contains no slot, generation, display ordering or save-file index. There is
still one SAVE catalog. Before reserving the successor, CHAR takes the maximum of
the valid primary/staged sequence and SAVE's indexed maximum existing character.
SAVE updates that scalar while indexing existing committed references; allocation
does not copy or scan the full catalog on a point query.

The existing Windows stage/readback/flush/atomic-replace primitive commits a
reservation before playable reveal. A valid staged reservation burns its number
after interruption, even when the primary remained old. Malformed, partial,
unsafe or unreadable sequence inputs block fresh allocation rather than reset it.
Exhaustion rejects without wrap. Cancellation or later initialization failure does
not reclaim a committed number. An admitted result, including failure, is retained
for that exact request/root during the application lifetime (bounded at 65,536).
An exact retry returns it; a new CORE request revalidates storage and reserves a
new number. Process restart does not replay an old operation or reuse its number.
External deletion/rollback of both allocation files is outside this contract;
restore/backup must preserve them alongside saves.

## ITEM baseline

P2 grants no possessions. ITEM's gated `initialize_fresh_inventory` validates the
actual entry provider and a narrow `builtin.walking-inventory-v1` declaration:
empty generation pool, no worn/copy authority, ordinary collections, stock
equipment layout. It uses the real collection operation and allocator to create
one empty inventory, then publishes a revision-one empty equipment arrangement.
The exact initialized operation/context permits the stock view's read-only fresh
binding before reveal; this is not a generic ready-state bypass.

The same services are composed in CORE's actual readiness inventory. Fresh and
native sessions retain normal ITEM requester/custody, native factories,
equipment/protection, collection counters and restore links. The explicit empty
entry context is distinguished from the existing no-grant corpse context in ITEM
and corpse cross-owner checks. No review gear, M3 grants or money/capacity/effect
provider is substituted. Unsupported equipment transitions continue to reject
without their real combat preparation owner.

## WORLD, LOC and compatibility

Fresh entry retains `world-dungeon-visit-v1`. Capture emits the existing
`world-local-native-v1` with `area: {kind: "dungeon"}` and a required `scenario`
record. Existing twelve-field exterior records retain their exact supported path;
the dungeon variant has thirteen fields. Its scenario declares capability
`m2-walking-native-v1`, stable scenario key, required gameplay-definition digest
and portable originating identity/field provenance.

Required scenario schema/layout/location/arrival/actor/requirements values and
their originating field sources must still match current locked DATA. Label,
description, lighting and presentation provenance can change through the normal
validated DATA/MOD/loose path. Loaded lighting comes from that current published
scenario. WORLD independently checks the saved layout/location and resolved layout
digest. Missing or incompatible required content rejects before teardown; there
is no layout substitution or migration. Bundle/participant schemas stay explicit.
Older binaries reject the additive dungeon/disabled-history variants rather than
silently treating them as exterior/combat-enabled records.

Saved visit ID, entry instant/reset eligibility, static environment, access,
ownership and discovery facts are restored before geometry. RDB reconstruction
omits LOC's optional `area` argument; RMB exterior reconstruction keeps it.
Reconstruction never selects the opening marker or repeats entry/discovery.
Source remains `packs/m2#opening-room`, `packs/classic#block-1094`
(S0000999.RDB), `packs/classic#place-04310`. Original unknown action/exceptional
axis provenance remains retained non-executing metadata with owner readiness
pending. No source bytes or action interpretation are changed.

## Rules, capture and usable completion

Every required native record remains present: CHAR, MOVE, WORLD, rules, TIME,
ITEM, NPC, corpse and interaction. COMBAT's existing physical/player schemas
admit explicit exact disabled records only when the actual owners have no
configuration, operations, preparation or history to discard. The aggregate
rules validator cross-checks disabled physical/player state against the saved
walking scenario, no NPC operations and no CHAR combat history. WORLD rejects
combat-enabled records under that walking capability. Required physical policy
and portable-origin consistency checks remain unchanged on enabled exterior saves.

Before acquiring the settled capture fence, SAVE optionally calls the entry's
`save_prepare_capture({session}) -> Dictionary`. P2 delegates to MOVE's checked current ready
owner, which delivers actual pending activity, landing and crush requests through
their existing retry APIs. This can release only those owners' own consequence
holds. SAVE rechecks the originating CORE/provider/root and then applies the same
ready/alive/save-gate fence. It never clears debt, history or proofs or advances
TIME to manufacture eligibility. Unresolved unsupported work still rejects. The
existing owner captures detach and validate
both runtime and canonical JSON projections, cross-owner links and revisions
before publication through the sole exact-generation catalog/recovery protocol.

MOVE preserves saved capsule/pose/facing, air and performed history, endpoints,
nanosecond remainder and operation serial. The integer-rate bridge's remainder
must be 0..999 ns; its serial cannot precede any retained CHAR `native-ground-N`
proof ID. These consistency checks reject invalid required records before teardown
instead of admitting a load that would later collide with proof history.
Retained gait `Vector2` directions use
the bounded `$move.direction2` codec within movement-native-v1; finite components
in [-1,1] round-trip without admitting engine handles. Retained inherited `Vector3`
velocities use `$move.velocity3`, finite metre/second components with vector length
at most 1,000, matching MOVE's inheritance envelope. Both vectors remain in original
takeoff/landing history instead of being discarded. This covers ordinary
walk-off/landing history present in the source opening room. Existing plain
movement records remain readable. Runtime rebinding uses already-restored CHAR
and TIME; it never invokes the fresh elapsed-clock baseline on load. The retained
clock projection is scoped to the exact restored publication/placement, so a later
fresh entry cannot accidentally inherit an old load's clock.

`ground.jump_sequence` is the durable jump-operation high-water. It advances on
admitted fresh Jump press edges, including presses that later prove ineligible;
release edges do not allocate jump IDs. Previously saved larger high-waters remain
valid and continue upward without migration or reuse. The current input binding
has a separate transient edge replay fence, reset on binding/load/retirement and
never serialized. Input context/epoch checks and native held-key quarantine remain
mandatory. A cold process's first fresh Jump press must not wait for its input
serial to exceed the saved jump counter or require movement/running first.

Native poses with a performed-motion clock use the current published MOVE surface
margin and support-angle limit for restore collision/support queries. Doorway
entry clearance is not a condition on an already-performed movement pose. The
saved original placement policy/provenance and their required DATA consistency
checks remain intact; full capsule collision, support, bounds and ordered bounded
correction checks still apply. See the walk-off repair in the P2 execution ledger.

Completion retains exact-generation preflight, required native inventory-factory
qualification, geometry/placement, runtime/derived/UI/input/presentation
attestations and one terminal outcome. Walking-only completion installs the real
motion, ground, CHAR, TIME, ITEM and WORLD services without a combat service.
The stock inventory/HUD/view/input and current source-published lighting prepare
behind cover. Lighting belongs to the actual restored session and retires with
it. Rejected preflight preserves outgoing runtime/lighting; late failure uses
covered cleanup/recovery. Independent holds survive.

Ordinary development play uses the existing persistent storage policy. Save,
Quicksave, picker, overwrite/cancel and subsequent native saves use the same owners
for fresh and loaded sessions. Matching world preview remains the approved absent
placeholder. Effects, active AI/opponents, loot, mechanisms/doors, quest/property/
legal extensions, full creation/opening and additional areas remain unavailable.
Comprehensive verification, corpus sweeps and every Windows export remain
deferred, awaiting explicit user instruction and authorization for their scope.
