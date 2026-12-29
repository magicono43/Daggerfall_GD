# Climbing and edges — IMP-040 C1

**Outdoor follow-up, 2026-12-29.** On dry generated ground steeper than
the active walk limit, hold Forward into the slope within the existing
entry angle. The ordinary standing grip, delay, check, fatigue, idle hold,
release, ledge and descent rules apply. Approaching across or down the
bank does not start a grip. Authored walls keep their separate wall-normal
limit. See the [shoreline case](../../../design_docs/development/evidence/M3-PLAYTEST-01-D-2026-12-29.md#runner-testing-3).

**Starting cave follow-up, 2026-12-16.** See the [angled join and blocked-work
measurements](../../../design_docs/development/evidence/PH-STARTING-CAVE-CLIMBING-2026-12-16.md).

**Player preparation follow-up, 2026-12-07:** LOC validates the same current
layout/root/body/solid layer/shape/pristine binding before a stock immutable-mesh
contact query. It prepares the existing source/transform fingerprint only when
that pure query finds a usable contact. Positive fingerprints and grip identities
are unchanged; negative observations retain no identity or grant. Independent
queries validate afresh. Alternate mesh providers preserve identity-before-query
ordering, and legacy LOC surface overrides retain public dispatch. No grip,
climbing clock, RNG, traversal or native format changes. See
[focused evidence](../../../design_docs/development/evidence/PH-PLAYER-PREPARATION-2026-12-07.md).

**Implemented / targeted-verified; user feel review pending.** See the [execution ledger](../../../design_docs/development/evidence/IMP-040-C1-2026-12-03.md).
The [December 4 feedback](../../../design_docs/development/evidence/IMP-040-C1-FEEDBACK-2026-12-04.md)
temporarily guarantees skill checks and tunes entry/lips/collars. Thin banners
use LOC's [qualified decoration policy](../loc/SOLIDITY.md).
No older-save reader or migration is implemented. Current MOVE native records
advance to `movement-native-v4` and include supported current secure/slip state.

## Owners and physical arbitration

The existing ground coordinator selects ground, air, climbing or short ledge
positioning. `placement_authority.gd` remains the only player capsule writer.
`climbing.gd` owns current contact/mode/timers/gates and outstanding check delivery;
`climb_surface.gd` proposes read-only bounded routes. LOC identifies actual
stationary solid collision, rejects moving mechanisms, and retains an immutable
per-resource triangle BVH. Full capsule routes independently govern every move.
Record/collider identity or equal normals alone never establish continuation.

Fresh contact probes exclude the exact walking faces permitted by
[`move.ground`](POSTURE_SURFACES.md). LOC checks the current placed shape,
triangle, geometric normal and point before ranking candidates. This keeps
a wall eligible even when a nearer floor belongs to the same mesh. The
fallback ray uses the same current ground permission. An existing grip
still revalidates its measured witness, including during native reconstruction.
No support or permission survives the query in a new MOVE cache.

For a sphere overlapping the generated bed, MOVE supplies the published
walking cutoff to [WORLD](../world/TERRAIN.md#physical-publication). An
eligible face supplies the measured normal and nearest point. The grip
record identifies the pixel, quad and triangle. The definition hashes
the terrain version, datum, triangle elevations and gameplay surface.
At a convex join WORLD can supply the capsule's radial normal and
fingerprint both contributing steep triangles. The current grip alone
retains this contact. Native load and collision adoption
repeat the full probe against the active geometry and policy. They require
the same identity and definition. The existing contact schema suffices.

Walk modifiers resolve once through the standing Walk reference, then divide by
the published climbing divisor, multiply once for qualified enhanced climbing,
then apply the climbing speed cap. Run/Sneak add no climbing bonus. Input magnitude
is capped with proportional analog strength. Sideways movement uses the current
wall frame; facing remains under the normal view owner.

CHAR supplies coherent live Climbing/Luck and qualified effective racial/effect
context. The dry local provider explicitly verifies current dry LOC context and
the no-required-effect-source CHAR profile. Absent MAGIC/water facts do not become
favorable defaults. Real enhancement/water exits remain named joint obligations.
RULE's `move.climbing-chance` Dictionary→int hook computes raw chance. The scoped
`climbing` purpose consumes one logical percentile draw per genuine check, even
at effective0/100. CHAR owns practice, climbing fatigue and depletion through its
ordinary interval/event admission and acknowledgement path.

## Replaceable baseline and domains

`move.climb:policy/player`, adapter `climb-policy-v1`, follows shipped → MOD →
captured loose publication, provenance and application content locking. There is
no per-frame file/catalog read. The validator in `climb_policy.gd` declares every
finite numeric domain; malformed inputs/definitions fail explicitly. Live
Climbing/Luck inputs are strict signed integers in −1,000,000..1,000,000. Raw
formula replacement results retain the registry's bounded integer contract;
RULE-001 alone saturates final probability to0..100.

Current vertical-slice probabilities: start/continue/grab/recovery100/100/100/100,
authorized by the user on December 4. To re-enable ordinary failures/slipping,
restore70/50/40/20 in those four published fields; no motor/RNG/practice code needs
changing. The native failure fixture deliberately uses that override to qualify
the retained system. These guarantees apply to skill checks; geometry, fatigue,
ordinary falls and deliberate release remain physical rules.

Raw formula baseline: +30 Khajiit before enhancement×2;
intermediate5..95; saturated skill interpolation and Luck bonus0..10; final
toward-zero integer. Standing Walk/3; actual enhancement×2; speed cap3m/s.
Entry0.77s, continuation0.82s, air grab/recovery0.27s. Timers are finite IEEE754
eligible simulation seconds, retained with full native JSON precision, carrying
phase remainder and at most one due check per supported ≤0.1s step. Secure idle
does not advance continuation; slipping recovery continues without input.
Blocked movement proposals cannot generate continuation checks/practice.
The due preview stops at the first accepted fragment. Even a blocked
preview grants no placement permission. Placement solves current motion
again after the intervening activity and skill work. An optional MOVE
work counter is shared only for one instrumented physics step. The fixture
reads and replaces it each tick and clears it on exit. Retirement also
clears it. No result is reused across steps or added to SAVE.
The entry timer clears when grip succeeds; the continuation/recovery phase
clears on exit. Release gating retains only the consumed-intent flags, not a
past wall normal. Numeric input bounds use direct comparisons, including the
minimum signed integer, rather than an overflowing absolute-value check.
Slipping integrates gravity projected onto the current downward wall tangent;
the retained scalar speed and full world velocity agree. The terminal limit
applies to its vertical component. Recovery is a genuine timed check.

Geometry tuning is project-authored Godot metres: radius/height come from the
existing standing capsule; |wall normal Y|≤0.5, reach0.065m, gap0.012m,
fragment0.015m, connection witness tolerance0.012m. A shared-vertex epsilon is
1% of that witness tolerance. Correction consumes actual route distance; it
cannot add to a diagonal or cut through a pillar. Ground/ceiling clearance remains
the existing full-shape policy. No second classic-source conversion occurs.

For separated inside-corner contacts, the closest point on the intersection
of the measured planes is relative to the active sphere centre, including
its height offset. Both faces must be present within the local join tolerance
with matching identity and normal. The redirected tangent spends the same
budget. If world-coordinate rounding puts an endpoint over budget, shorten
and remeasure it before clearance. On a blocked planar tangent with negligible
correction, an obstructed shortest prefix eliminates the remaining halvings
for that sample. Other samples, bridge proof and upward ledge discovery stay
available. Every new input step sees current geometry.

Adhesion closes reachable separation over as many bounded fragments as needed;
it does not require a complete reach correction to fit inside one fragment.
Inclined ledge endpoints use the standing capsule's spherical-cap clearance,
then the ordinary measured footprint/support rules. A slope steeper than walking
requires the existing source-qualified connector permission; top-out does not
grant general steep-slope walking or turn floors into climb contacts.
Ledge discovery's vertical ray window follows the active contact sample offset,
including a lower capsule sample retained while rounding a lip. A body-centred
window at that point can select the top of an overhead ceiling instead of the
actual ledge. This offsets discovery only: target standing height, vertical
reach, full capsule routes and actual ground handoff remain in world body space.
Entry retains the intended middle-first wall sample and the narrow angle rule;
small trim at the feet cannot redirect that intent. An established sample stays
in use until it cannot move. A different height sample must both propose a clear
bounded fragment and prove a continuous strip of real eligible surface between
the old and new witnesses. The strip is sampled at the published fragment stride;
each adjacent witness must pass the ordinary connection test. The sample change
itself moves no body, creates no check/practice and retains no processing record.
Only the current five-field contact is retained/saved; its offset changes with
the actual accepted fragment. Existing current secure/slip SAVE format is reused.
Each synchronous strip proof validates a collider/shape's LOC identity once and
borrows it for that proof's remaining samples. Point/normal/reach/join checks
still run per sample. The local identity cache ends when the proof returns,
before placement can commit or another simulation phase can change geometry.
The0.5 limit admits the actual steep pillar collars (normalY≈0.40–0.42), while
horizontal floors/ceilings remain unsuitable. Initial facing and resolved travel
must each be within published `entry_degrees`15° of the horizontal wall normal.
That restriction applies only to entry, not established wall/corner traversal.

Fresh Crouch releases/aborts and is consumed. Wall Jump uses up2.4m/s plus measured
outward normal×1.8m/s, pays the existing CHAR Jump event cost/practice once, and
uses the specialized wall-exit air branch. It does not acquire ordinary jump's
launch-command restoration or free steering. Forward must cross the published
release threshold0.12 before a fresh approach exceeds entry threshold0.3; resolved
autorun and analog intent share this gate.

Rappel tuning: minimum drop2m, reach0.8m, nominal drop1.25m, minimum positioning
duration0.65s, bounded speed3.5m/s. Complete up/out/in or down/out/in routes must
fit the standing capsule. Positioning is climbing fatigue, no extra charge or
fall protection. Real grip guarantees success without an entry draw and awards
one separate completion use. Releasing Backward does not abort; fresh Crouch does.
Ledge positioning owns only a `save` restriction, retained through pause and
released on actual grip, abort/failure or teardown. Simulation remains distinct.
Backward must return below the release threshold after an aborted rappel before
another departure can start positioning. Top-out uses the same checked route
owner with separate published `top_out_speed`5m/s (finite0.05..12m/s), instead of
the slow secure-climbing rate. Actual floor support immediately resumes ordinary
movement. Rappel retains its own3.5m/s positioning rate. A narrow/bevelled plinth can
lead to a recessed wall only with an actual
upward-facing support strip, bounded reach and a clear full-capsule up/in route.
Routes commit their actual position before grip, completion practice or save
availability is published.

## State purpose and release

| Record | Owner / purpose / required consumer | Release condition |
| --- | --- | --- |
| Current mode/contact, entry/continuation phase, slip velocity, desired posture and release gate | MOVE; next physical step, SAVE/current-mode consumers | Exit replaces contact/mode; elapsed gates clear on eligible release; scope retirement clears state |
| Assigned check input/result | MOVE/RULE; CHAR practice then actual grip/slip decision | Both required consumers finish; exact failed delivery retries use the same assigned result |
| One movement event and performed interval proof | MOVE/TIME/CHAR; once-only settlement and acknowledgement | CHAR acknowledges and TIME releases proof; no completed request/result history |
| Unperformed ordinary interval proposal | TIME; next actual MOVE interval capture | Capture consumes it; a zero-time event retry or depletion stop explicitly discards it without advancing performed clocks or costs |
| Current ledge route/stage and save token | MOVE; next collision-checked positioning step and CORE save eligibility | Actual completion, abort, invalid route, failure/bounds exit or teardown |
| Scalar event cursors | MOVE/CHAR; reject obsolete deliveries after load | Current save branch/session lifetime, no per-event set |
| Immutable local triangle BVH | LOC; bounded nearest contact queries for the current resource | Geometry/resource retirement; shared across placements, invalidated on shape mutation |

Native saves contain stable record/resource/shape-pose compatibility, current
secure/slip mode, contact point/normal/height sample, phase, slip velocity, desired
posture/regrab gate and coherent existing fall/CHAR/TIME state. No Node/RID or
completed roll/practice tree is serialized. New geometry is ready before actual
standing volume/contact validation. Missing/changed support follows explicit
placement failure/recovery; restore does not force a grace contact, roll entry,
replay practice or select an unrelated spawn. Active ledge positioning is blocked
from native capture rather than serialized or queued for automatic saving.

## Reference provenance

Pinned read-only DFU1.1.1 `Assets/Scripts/`: `PlayerMotor.FixedUpdate` calls
`RappelChecks` before `ClimbingCheck`, with hanging disabled; `ClimbingMotor`
supplies advanced controls and check anchors; `PlayerMoveScanner.FindAdjacentSurface`
recursively searches real adjacent surfaces; `RappelMotor` selects below/above-behind
surfaces and stages curl/grapple; `PlayerSpeedChanger.GetClimbingSpeed` and
`FormulaHelper.CalculateClimbingChance` supply numeric references. SettingsManager
and advanced-settings UI separate Advanced Climbing from the enhancement effect.
Static source evidence only, no DFU or DOS runtime parity claim. Existing
[DFU MIT notice](../rule/DFU_LICENSE.txt) applies to the referenced formula baseline.

Connected perpendicular walls and solid pillar wrapping are explicit project
extensions. Full-shape checks, bounded travel, secure/slip distinction, no
input-release recovery, no perfect bypass, once-only practice and validated
restoration deliberately replace source shortcuts. DFU's0.7s/1.60-unit curl is
not copied as project tuning. Ceiling hanging, ropes, NPC climbing and other
alternate travel modes remain outside C1.
