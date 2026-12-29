**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

# Player admission and timing — IMP-019 Increment 1

**Increment 4 extension, 2026-11-30:** The narrow `presentation()` observation
projects captured scalar timeline/source facts without copying contacts or
calling cancellation-capable `readiness()`. ITEM art facts are captured separately
from gameplay source identity. See the [first-person/feedback contract](FIRST_PERSON_FEEDBACK_CONTRACT.md).

**IMP-019 Increment 3:** Increment 3 adds the validated real settlement capability, retained CHAR fatigue/practice and exact own-depletion continuation; historical controlled timing bindings remain supported. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

**Increment 2 extension, 2026-11-29:** The [player contact contract](PLAYER_CONTACT_CONTRACT.md)
adds commitment-time MOVE aim, collider qualification, ordered contact handoffs,
retained skips/recovery and explicit sampled sweep scheduling. Combined DATA
profiles are now `player-attacks-v2`, with mandatory nested `player-contact-v1`
policy. Opted-in services use the deliberately versioned contact-commitment/contact-only
receipts; explicitly timing-only services retain the historical seam below.
Actual costs/practice/wear/health and environment effects remain pending.

This contract covers COMBAT-001/002/003/004 and RULE-015 admission/timing only.
Contact, physical resolution, actual fatigue/practice/exhaustion settlement,
projectiles, full AV-007, native SAVE and M2 remain separate obligations.

## Composition and authority

CORE composes `scripts/combat/player_attacks.gd` as `core.player_combat`, beside
the existing `core.combat` enemy owner. Both retire with their session. One
session COMBAT service explicitly declares `player_combat:true`, the real CHAR
player `actor`, and a stable player profile ID (omission means `stock`). Its actor
must match the sole CHAR `player_actor` service. The service supplies checked
`player_attack_restrictions`, `player_abort_ready_spell` and
`player_attack_marker` methods. Missing services remain unavailable; no stock
New Game provider or successful hit is fabricated.

The strict restriction projection contains `ok`, boolean `paralyzed`, `climbing`,
`casting`, `ready_spell`, `disabled`, and attributable nonempty `provenance`.
The current course controls missing MAGIC/climbing providers. CHAR supplies real
live Speed, actor revision, living/fatigue/obligation availability. ITEM resolves
actual typed source identity, equipment and item revisions, condition, material,
hand role and source profile. UI labels and art never choose a source.

`request_ready` and `request_hand` expire rejected requests. Drawn intent,
selected hand, derived visibility, preparation, bow recovery and attack
availability are separate. Uncast spell abort ends drawn; actual casting blocks
ready requests. Empty/shield-selected hands use explicit natural identity and
retain ITEM's shield defense. Ordinary hand switching is immediate; the stock replaceable `switch_ticks` is
zero. An added profile can apply explicit bounded destination-hand preparation,
retaining its existing delay, without an
added default penalty. Active attack/cooldown and movement/spell restrictions
block switching. Clearing a gate never starts a queued request.

The [weapon-draw audio repair](evidence/PH-WEAPON-DRAW-AUDIO-2026-12-08.md)
adds only a live optional presentation notification after a successful
sheathed-to-drawn request. It captures the actual ITEM source; AV maps the already
validated equip family. Requests during equipment delay remain allowed under
COMBAT-001, with unchanged hidden/attack-unavailable behavior until preparation
finishes. No other draw, hand, spell, attack, delay or restore semantics change.

## ITEM preparation boundary

**Inventory notifications, 2026-12-20.** A successful inventory close
reads the current player's two preparation values and looks up occupied
anchors only for hands with time remaining. The HUD presents the base
template name per occupied hand. Both combat advance paths signal the
live transition from a positive delay to zero, once per hand. The HUD
receives the originating scope and hand after both values are current.
Neither restore nor a repaint emits that transition. The existing HUD
queue owns expiry. No SAVE additions, attack gates or new time source.
See [message and route overrides](../../main_project/content/items/LOOT_PROVENANCE.md#inventory-actions-and-equipment-feedback)
and [focused evidence](evidence/PH-EQUIP-ACTIONS-2026-12-20.md).

ITEM remains the custody and equipment writer. Its validated
`equipment-transition-v1` boundary includes COMBAT as an independent narrow
participant for the declared player. ITEM builds the outgoing/incoming hand and
profile projection inside its owner; COMBAT never reads ITEM's private maps.
COMBAT validates preparation before collection commitment, then acknowledges the
committed complete transition before the requester's retained final acknowledgement.
Existing requester/MAGIC/protection obligations remain required.

Each affected hand accumulates outgoing plus incoming duration, including an
unselected hand. Stock weapon durations follow COMBAT-002's explicit profile map
at **980 ticks/second**. Internal nanoseconds round each contribution upward;
the existing integer-ms transition adapter separately rounds upward, and is never
used to recalculate authoritative time. No fixture 17/23 or 19/29 ms values become
gameplay defaults. Natural and shield preparation are explicitly zero in the
replaceable stock profile: a documented nonweapon engineering baseline. Clothing
outside hand slots adds no hand delay. Missing selected mappings fail before
commitment rather than indexing arbitrary template data.

Complete transition receipts deduplicate operation identity and reject changed
delivery. Lost acknowledgement/exact retry cannot add preparation twice. Genuine
shield equip selects the opposite hand once. ITEM no-ops produce no transition;
unchanged reconciliation adds no preparation and does not cancel an active swing.
Forced break cancels unfinished work without inventing a new equip penalty.
Ordinary positive-condition wear leaves the captured swing intact. Replacement,
removal or break cannot substitute another source. An unrelated hand transition
cannot cancel the selected source merely because the global equipment revision
changed; the original revision remains captured provenance.

`bow_hand_policy` on ITEM bow mappings is `application` or `authored`; omission
retains authored placement. The stock two bows opt into the application option for the player; NPC placement
remains authored.
Default remains two-handed exclusion. Optional left bows resolve the validated
layout's unique left slot and allow the other weapon, without a switch penalty.
The shared Controls preference rejects a changed bow option during any character
session, including pause. It can apply and persist outside a session. Saved bow
equipment relocation/recovery provenance remains **pending native SAVE**; this
increment implements no unsafe reconciliation or automatic item disposal.

## MOVE input and view ownership

The stock shell routes current ordered logical `ready_weapon`, `switch_hand` and
`attack` edges through MOVE's `player_combat_input.gd`. Default bindings and
multi-binding/device/context handling remain MOVE-owned. Brief press/release
pairs can admit once; consumed UI input never reaches COMBAT. Duplicate edge
sequence delivery is ignored. A rejected press is never retained for later use.

Controls exposes Gesture (default), Press-once and Hold-to-repeat. Repeat remains
armed only across ordinary attack/recovery; context/source/restriction/settings
changes disarm it. Gesture holds reserve the corresponding mouse or look stick,
clear pending smoothing and discard reserved motion throughout attacks/recovery.
The other sources retain MOVE's arbitration; keyboard looking remains eligible.
Releasing a reservation clears pending motion rather than replaying it.

**2026-12-08 fresh-hold repair:** A new Gesture-mode Attack hold may reserve its
mouse/look stick while a visible, otherwise eligible non-bow melee swing is
already in windup/recovery. Attack admission remains unavailable. The existing
recognizer discards ineligible mouse motion and resets stick neutral state, so
finishing the swing cannot replay a rejected gesture. A held mouse then requires
new post-readiness motion; a stick requires neutral/new deflection. Release still
restores looking during an animation. Real restrictions, hidden/sheathed weapons,
bow input and non-gesture admission retain their prior gates. No new DATA, input
state, SAVE field or configurable threshold is introduced. See the
[source trace and focused checks](evidence/PH-ATTACK-LOOK-CAPTURE-2026-12-08.md).

**2026-12-29, [M3 playtest C](evidence/M3-PLAYTEST-01-C-2026-12-29.md).**
When a player's melee hit would kill an enemy, CHAR blocks simulation,
gameplay input and SAVE during the synchronous prevention check. That
hold alone preserves the current input epoch and reservation. A retained hold becomes an ordinary interruption before
intake returns, even on failure. Independent restrictions still win immediately.
Neither confirmed victim death nor same-call prevention cancels the attacker.
No button or gesture is reconstructed. Recovery, release and fresh input follow
the rules above.

Mouse samples use eligible simulation time and their rolling **net vector**.
Opposing displacement cancels; zero cannot choose a direction. Samples coalesce
within an eligible packet, expire once, and maintain a cached net sum with an
amortized queue. No per-query whole-trail summation or unbounded path history.
Stock profile window is one eligible second, threshold 48 logical viewport pixels.
Controls sensitivity divides the DATA threshold; window scale multiplies the DATA
window (both default 1, validated 0.1..10). Thus DATA overrides remain meaningful.
Mouse displacement is not multiplied by frame time. Technical intake bounds are
one million pixels/component/event and 65,536 unexpired coalesced samples;
overflow/nonfinite motion explicitly disarms with a diagnostic result.

Controller capture requires neutral before entry/each new deflection, including
after recovery. Stock normalized neutral/activation thresholds are 0.2/0.65 after
MOVE deadzone processing. Ineligible deflections are discarded. Settings changes
clear recognition/repetition without rewriting an admitted attack. Transient
holds, trails, neutral state and repetition are never restored.

## Captured timing, ordering and recovery

DATA publishes `combat.player-attacks:profiles`, `player-attacks-v1`. The strict
combined typed profile defines numeric timing, authored frame/marker counts,
distinct supported directions, explicit angular mappings, recognition,
preparation and captured obligation amounts/skill routing. The practice policy
references real CHAR skill IDs (weapon skill plus Critical Strike), per-distinct-
target raw counters, internal fatigue units and strike/practice-before-exhaustion
ordering. These facts are captured without applying any mutation. It follows normal DATA/MOD
add/replace/patch, provenance, atomic publication, captured loose precedence and
run-long content locking. The mandatory `stock` service profile must survive
publication. COMBAT caches a narrow selected profile for the locked scope.

RULE registers `combat.melee-frame` and `combat.bow-cooldown` under
`player-timing-v1` through the existing checked formula registry. CORE declares
both consumers and the existing RULE `combat` random purpose. No stream names,
derivation, enemy cadence or executable runtime/trust boundary changes.
Fixture-staged callable overrides qualify this registry interface, **not**
executable package activation or delivered restricted/trusted script-mod support.

Pure hook input is `{speed,profile,source,hand,direction}`. For automatic selection,
the request direction is empty: timing hooks cannot select a direction. Both
durations validate before the automatic direction draw. Stock formulas are
`max(1/60,3*(115-Speed)/980)` seconds per melee frame and
`max(0.1,(10*(100-Speed)+800)/980)` seconds bow recovery. Valid extended Speed
saturates at independent minima. Inputs/outputs must be finite and bounded;
invalid selected callbacks enter CORE recovery without fallback or a new draw.
Speed is 0..1,000,000, durations at most 1,000,000 seconds, authored frames 2..256,
marker 1..frames-1, and at most 256 preparation-type mappings. The arithmetic
envelope fits signed 64-bit nanoseconds.

Admission captures source/revisions/condition, hand, live Speed/actor revision,
profile/provider facts, direction, positive frame interval and total/marker
deadlines. Frame nanoseconds round upward once. Stock five frames/marker index two
mean marker at `2*frame_ns`, completion at `5*frame_ns`; frame interval and total
swing duration are distinct. No NPC 0.375-second phases are reused.

Automatic direction chooses one unbiased bounded index from distinct supported
IDs only after readiness/source/direction/timing/capacity gates. Explicit supported
gestures draw nothing. Unsupported directions and rejected requests draw nothing;
assigned current results and exact retries cannot reroll. Completed timelines
are released after their required settlement/animation/cancellation. Equipment
transition deduplication ends when ITEM confirms delivery. Capacity guards apply
to outstanding work, not a session-long attack/transition budget.

Production order remains TIME → sensing → enemy COMBAT, then player COMBAT → NPC
MOVE. Player COMBAT consumes only current **settled** eligible TIME packets up to
one simulation second. Each packet progresses preparation/timing at most once.
Pause/load/focus wall time contributes nothing. Crossed-marker detection issues
one immutable `(session,attack)` obligation even across skipped rendered frames.
Callbacks, projections and visual cues cannot issue a marker.

### Player spells during a swing

The [December 19 correction](evidence/PH-CAST-DURING-SWING-2026-12-19.md)
lets a player ready and cast a spell during a melee swing. While a spell
is readied or casting, COMBAT keeps that swing's elapsed nanoseconds,
direction, source, marker and contact progress. No new preflight, hit,
fatigue or practice is due from those intervals. The existing attack
resumes on the first eligible interval after abort or the end of hand
recovery. It receives no elapsed time from the pause. A new attack still
requires eligible input. Hand preparation and other actors keep their
ordinary clocks.

Forced cancellation still wins. Pending technical deliveries and the
own-depletion continuation keep their exact recovery rules. The
[bow sequence](PHYSICAL_ARCHERY_CONTRACT.md#player-ordering-and-release-commitment)
also yields to spells, including during cooldown, which keeps ticking.
An unfinished melee swing retains
the existing Rest and native capture guards, including while hidden.

The increment's strict marker acknowledgement is explicitly `timing-only`,
`controlled:true`, matching `operation`, and nonempty provenance. It does not
claim contact, fatigue, practice, health or exhaustion settlement. Captured
obligations remain `settled:false` for later increments. Missing/failing consumer
returns unavailable/recovery. Exact packet retry retains elapsed, direction,
marker and issued request. Newer packets are blocked until recovery. The stock
shell acquires its own input, simulation and SAVE hold. The
[recovery window](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md)
offers **Retry** and **Cancel remaining attack work**. Retry releases only
that hold and never donates catch-up motion.
If enemy COMBAT failed first, its successful exact retry passes the same settled
packet to player timing once, without recognizing new attack input; a player
failure transfers recovery to its own scoped hold rather than losing that interval.
Cancellation before marker prevents emission. After emission, outstanding
acknowledgement survives cancellation, while no new marker is issued. Retirement
revokes callbacks and retains unresolved issued requests diagnostically.

`captured_bow_recovery.gd` supplies shared started/finished/cancelled/remaining
semantics without enabling bow attacks. An explicitly declared controlled service
can exercise an idempotent owner restore seam; it cancels unfinished draw state,
starts captured recovery or preserves remaining recovery, and gates ready/hand/
attack requests through the same owner. Duplicate cancel, restore operation or
packet cannot recharge it. This seam is not native SAVE. Actual bow admission,
draw/release, ammunition, flight and durable released obligations remain IMP-041.

## Reference boundaries and intentional differences

Read-only source is the pinned DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`:

- `Game/WeaponManager.cs`, lines 812–866: ceil(angle/15°) angular partition.
  Coordinate conversion is `(Godot x, -Godot screen/stick y)`. Exact sector zero
  maps Right; sectors 1/24 Right, 2..11 Up, 12..13 Left, 14..17 Down-left,
  18..19 Down, 20..23 Down-right. Boundaries belong to the lower angular sector
  under the inspected ceil rule. A 0.000015-degree conversion strip snaps float32
  vectors to the authored boundary; 24 boundary fixtures pin that engineering tie
  rule. Upward diagonals map Up. No nearest/random
  fallback is invented for unsupported authored mappings.
- `Game/FPSWeapon.cs#GetHitFrame`: melee marker frame two, bow reference frame five.
- `Utility/WeaponBasics.cs`: five authored frames for six melee strike sequences,
  dagger/general/ordinary melee. Reference FPS values do not override RULE-015.

DFU is MIT, copyright Daggerfall Workshop; original attribution remains in the
read-only source and repository third-party notices. This is project-authored
recreation code/data, not source-file modification. Differences are intentional:
net displacement, unbiased distinct automatic directions, one crossed marker,
eligible owner time, explicit shield-hand unarmed choice and no default switch
penalty. These are approved policies and replaceable engineering defaults under
PROJECT-DATA-D01; original-executable parity is unverified.

## Verification and remaining gates

Independent maintained selectors are `player-attacks/player-attacks-v1` for both
headless and rendered launchers, with an exact versioned assertion inventory and
fresh-process preference checks. The course uses real CORE/DATA/TIME/MOVE/CHAR/ITEM
and controlled missing WORLD/MAGIC/contact/settlement providers. Human launch is
`main_project/tools/review_player_attacks.ps1`; its source freshness guards and
isolated storage follow the existing review tooling. Human/physical-device
acceptance remains distinct from synthetic input and rendered captures.

Later contact/cleave/material/accuracy/body-part/damage and actual cost/practice/
exhaustion settlement, knockback/death, real IMP-019↔IMP-020 encounter, full AV,
MAGIC/doors/loot/quests, projectiles/native SAVE and M2 remain open. Comprehensive
regression/platform/stress checks and Windows debug/release exports are deferred,
awaiting explicit user instruction and authorization. Increment/parent acceptance
belongs to the user.
