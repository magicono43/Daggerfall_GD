# Magical traversal and Recall owner contract

**2026-12-17 PH extension.** Independent timed Climbing and Jumping flags feed the
existing MOVE request. Climbing reads the current enhancement for grip rolls and
speed, including during an existing hold. Jumping contributes E = 0.6 only to a
permitted launch. Expiry during flight cannot recalculate velocity. Slow Fall and
the collision and landing owners retain authority. See the [seven-effect
evidence](evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

**2026-12-16 amendment.** The visible gameplay notice follows the committed choice after the picker closes. Failed teleport preserves the anchor. Cancel stays quiet. A settled stock PH mechanism bridge without support or pending movement may use ordinary placement. See the [PH magic follow-up](evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md).

Issued assignment: [remaining spell handoff](handoffs/MAGIC-COUNTERMAGIC-UTILITY-MOVEMENT-PROMPT.md).
Gameplay authority remains MAGIC-023/024 and MOVE-009/010/013/014/015/026/027.
This contract describes the bounded implementation; it grants no parent acceptance.

## Current capabilities and physical authority

`magic.timed` owns independently timed Slow Fall, Levitation, Water Walking and
Water Breathing sources. `traversal_profiles.gd` validates their DATA parameters;
`traversal.gd` creates detached current projections from effective contributions.
Slow Fall selects the lowest valid descent cap, Levitation the highest valid
speed (stable source order breaks ties); repeated flags never multiply speed.
Native training values and costs are explicit replaceable project definitions,
not a classic executable parity claim. Contributions are ordinary dispellable
spells by explicit model data. Suppressed/overlapping contributions retain their
existing timed owner lifetime. Removing one cannot clear another.

`native_local_motion.gd` supplies real current Slow Fall traits to the ordinary
MOVE air consumer. A source change participates in narrow trait revisioning.
MOVE cancels accumulated damaging fall distance while protected; expiry starts
the next unprotected segment at the actual height. It retains the ordinary
moddable jump restriction and uses physical metre-space descent limits.

`ground_coordinator.gd` is the sole motion coordinator for surface movement,
climbing, swimming and levitation. Its traversal specialist uses the same physical
body, sequence, TIME proof and CHAR performed-activity custody. Capsule sweeps and
current actor collision constrain each <=1/240-second motion fragment. There is
no second player motor or direct effect-driven position change. Traversal activity
settles immediately rather than accumulating completed interval records.

Levitation has independent camera-relative proportional movement, combined 3D
normalization and contextual held world-up/down. Entry-held vertical controls
require release/fresh press; Run/Sneak do not change flight speed. Entry cancels
prior motion and damaging fall accumulation. Hover retains collision and
paralysis blocks voluntary movement. Final-source expiry selects current water,
ground or unsupported falling with zero initial vertical speed and current
horizontal travel. Native reconstruction preserves a physical support marker and
does not replay that entry transition.

**2027-01-01 · [Playtest V](evidence/M3-PLAYTEST-02-V-2027-01-01.md).**
Forward follows the camera's local −Z, with negative X rotation for a
positive downward view pitch. Add held Jump or Float Up and subtract
held Crouch or Float Down in world space before limiting length. Each
side contributes at most once. MOVE blocks each vertical action already
held at entry until its release. Input invalidation clears logical holds
and that block. A still-held ordinary direction can resume after a menu.
The native handoff requires neutral input. Flight and mechanism preparation
retain the current standing or crouched capsule separately from desired
land posture. Ground reconciliation checks clearance on exit.

## Water and breath boundary

`move.traversal:policy/player` supplies the replaceable native swim shape/eye,
entry/exit depths, breathing tolerance, swim formula and cap. Its adapter supports
ordinary shipped/package/loose publication and content locking. Default swim speed
is standing Walk times `(Swimming/200 + .25)`; Water Walking replaces that
multiplier with 1. It supplies no solid water floor, breathing or fall immunity.

`placement.traversal_water_context()` samples the actual physical foot and
breathing point through LOC's checked `spatial_context`. Cosmetic eye smoothing
and graphics settings cannot classify breath. [M3 playtest S](evidence/M3-PLAYTEST-02-S-2026-12-31.md)
also exercises WORLD exterior columns, surface-only coast and street water
and an explicitly depth-enabled spring. LOC dispatches prepared MOVE reads
to the same installed coverage. Solid contact takes precedence over the
receiving column. Shallow support remains ordinary movement with wet steps. Actual swimming
uses a dedicated validated capsule and eye. Resize around the feet and
sweep buoyancy toward a breathable surface-only pose above the exit
threshold. Depth-enabled water keeps neutral hold and clamped ascent.
A committed entry selects one splash. Only actual swimming travel drives
strokes, independently of ground distance, walking bob and audible delivery.
Restore requires the exact swimmer pose and current water at exit depth. Low shore
exit attempts standing, then the ordinary crouched shape, preserving desired
land posture. Levitation can control movement in water while breath remains
based on actual submersion.

MOVE supplies `{holding, breathable, water_breathing}` to CHAR activity. CHAR owns
reserve, consumption and authorized lethal/prevention settlement; see the
current CHAR breath contract/evidence for the explicitly authorized DFU baseline.
Water Breathing protects reserve during its actual source lifetime. Timed source
publication invokes CHAR's genuine protected-to-unprotected transition once;
the default last-source end underwater grants full ordinary reserve. A validated
`preserve` profile is supported. Hydration/rebuild and expiry in air do not grant
another underwater transition. Mixed reserve-profile sources resolve in stable
application order. Derived projection queries themselves never refill breath.

## Recall interaction and placement

**IMP-025 Increment 2.** A paid teleport choice on a mapped layout asks
[WORLD](../../main_project/scripts/world/ARRIVALS.md#local-arrival-requests)
for exclusive coverage under that exact choice. The active anchor, payment
and recovery remain MAGIC facts. The picker closes on dispatch. A deferred
arrival owns its own cover and deadline and sends the final localized
notice once. A duplicate choice cannot consume or move again. Only a
successful MOVE commit may consume the anchor. A blocked, cancelled or
unsupported destination leaves it intact. The unmapped local-only profile
keeps the same qualified MOVE route. IMP-040 still owns cross-location
Recall.

**IMP-025 Increment 1.** Record the anchor in authored layout metres.
Subtract the live WORLD translation on capture and add the current one on
arrival. Check coverage and local safety before committing the new pose.
Successful placement refreshes the [current frame](../../main_project/scripts/world/ARRIVALS.md#current-frame).
Refusal retains the anchor under the existing choice contract.

`recall.gd` owns one current anchor, one current paid interaction and an anchor
identity cursor. A successful normal self cast opens the stock paid cancelable
choice through `magic.counter` action `recall`. The model explicitly declares
`recall.consume`; default true consumes after successful arrival and false
supports a reusable current anchor. Current capacity remains one. Additional
anchor counts, attached anchors, timed journeys and NPC choice adapters require
their own qualified owner/UI integrations and are rejected rather than guessed.

`choice_projection()` provides a detached token and current anchor. `choose`
requires that exact scoped token. Cancellation/no-anchor/failure retain committed
payment; stale callbacks cannot replace an anchor or place the actor. The choice
owns only its `recall-choice` hold; closing releases it and leaves casting recovery
to the casting owner. Choice/loading wall time adds no simulation. Unfinished
choice/arrival blocks SAVE. The record is removed when its choice is fulfilled.

Anchor capture records actor, stable layout identity, coordinate version, current
physical position/facing and required effect/profile fingerprint. It validates
the complete replacement before releasing the old anchor. Anchors have no expiry
and contain no old character pools, effects, enemies, loot or scene objects.

The current real provider supports validated arrival inside the loaded location.
MOVE tries the exact current full-capsule position, then the declared bounded
placement corrections using current geometry and actor collisions. It clears
departure velocity/fall distance, reconciles current magical support and retains
current resources/effects. Consumption follows successful placement only.

**Full cross-location Recall remains unavailable:** there is no real WORLD/LOC
provider that reconstructs an arbitrary anchored exterior/building/dungeon while
preserving that destination's current resident enemies, loot and visit state.
Selecting another layout reports that exact missing provider and retains the
anchor. Same-location placement does not qualify the approved cross-context
feature. No fallback marker/location or unrelated transport system is invented.

## Lifetime, native state and actor limits

| Record | Owner and required consumers | Release condition |
| --- | --- | --- |
| Active traversal source | MAGIC timed; MOVE/CHAR/UI/native readers | Expiry, eligible removal, recipient retirement |
| Current air/swim mode/protection and actual velocity | MOVE; collision, fall and native continuation | Actual mode/source/support transition |
| Vertical-input release latch | MOVE input adapter; current contextual controls | Context invalidation/mode exit; never saved as held input |
| Performed interval proof/result | MOVE/TIME/CHAR | Actual settlement/acknowledgement, retaining only unfinished work |
| Current anchor | MAGIC Recall; picker, validated arrival, native SAVE | Valid replacement or successful consuming arrival |
| Paid Recall choice | MAGIC Recall; stock UI and SAVE guard | Current choice cancellation, completion/failure, session retirement |

MOVE native schema is `movement-native-v5`; earlier movement history formats are
intentionally unsupported. Capture/validation pin traversal policy and current
magical support links; native restore does not replay entry, source admission,
payments, practice, breath grants or teleport. Recall native schema is
`magic-recall-native-v1`, required as `base/recall`. It stores only the committed
anchor/cursor and validates required model compatibility before hydration.
Missing destination content retains an unavailable anchor rather than deleting it.

The player motor and player Recall picker are qualified adapters. NPC traversal,
NPC breath and NPC Recall choice/movement adapters remain unsupported. Incoming
traversal to those actors is explicitly inapplicable before defense/RNG/admission;
no inert accepted capability is represented as real enemy-caster support. Other
new enemy-capable families use their shared real owners independently.

Comprehensive checkpoints, exports and full parent/milestone acceptance remain
deferred awaiting explicit instruction and authorization.
