**2026-12-28 · [Ground pursuit at props](evidence/M3-PLAYTEST-01-B-2026-12-28.md).**
After a failed step beneath a lip, MOVE slides along its horizontal
edge and checks the settled capsule against the next start's clearance.
For stock dry steering, restrict the following two adjustments to clues
within the body's vertical extent plus one authored step up or down.
A lateral or receding detour can face its accepted visual destination
at the usual turn rate. Reaching an
unexpired waypoint away from an opening allows one bounded direct
test toward that destination. Only a low static obstruction can extend
the turn on the incoming side. Count the direct test in the profile
budget. The height ray selects directions only. Require normal support,
occupancy, body, medium and bounds checks and a fresh actual step.
Keep provider precedence, spacing, interruption, retry and the existing
waypoint deadline rules. No retained edge, probe proof or new SAVE field.

**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
A dry ground profile may declare `wings` with a required flight policy.
While the player is targeted, count eligible simulation time once per
interval. Injury skips the waiting period. Continue a started transition
even if the target changes. Retain the actor for updates during the
transition. The stock adapter blocks new voluntary attacks and movement
during the change. Forced motion and valid interrupts keep their owners.
On completion retire the ground plan, expose air motion to MOVE and
exclude this actor from both sides of infighting. Release the current
clock and form with the actor. Native restore resumes the bounded clock
under the matching policy without consuming offline time.

**Dry Wraith, 2026-12-20.** [Ambient arrival and restore](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
use the existing dry flight owner. The sole starts 1.5 m above valid support.
Full height, radius, bounds, occupants, doors and blocked routes still
apply. The spectral profile disables force with zero classic weight.
Other flight profiles retain their own force eligibility. Grounded Vampire
and airborne Wraith both counter invisibility, chameleon and shadow.

**Search area facing, 2026-12-20.** Reaching an unexpired area clue
ends translation and discards the old detour. Check arrival again
after committed travel and contact, before a slide can request a door
or a later fragment can plan further travel. Use the horizontal bearing
to its centre and the resolved idle turning rule after forced motion,
incapacity and combat holds. An unchanged or undefined heading costs no
commit. MOVE checks the current body, ticket, start and sequence and
rotates the upright capsule in place without changing occupied volume.
Release the operation after the NPC cursor advances. Later perception
decides whether the target has entered view. See the
[PH rear awareness checks](evidence/PH-REAR-AWARENESS-2026-12-20.md).

**Shared doorway clearance, 2026-12-20.** If a dry stock approach
through an eligible narrow opening is physically blocked by another
active pursuer crossing the same way toward the same target, NPC
may yield the current interval or try one speed-limited alternative.
Prefer the body farther through, then the one closer to the centre,
then stable actor ID. A leader can straighten its approach. A follower
can give it room to turn at a jamb. Use current local MOVE occupancy
and the actors' own clues. Keep the full clearance and support checks
on every displacement, including a step back. No wait or expiry
permits overlap. An attacking or immobilised body can continue to
block the opening. Ordinary avoidance still applies if an alternative
fails. No exclusive door claims, new clocks or saved queue.
See [crowd tests and timing](evidence/PH-DOOR-CROWD-2026-12-20.md).

**Open door steering, 2026-12-20.** [DFU comparison, timing and checks](evidence/PH-DOORWAY-STEERING-2026-12-20.md).
On a stock dry approach with a nonzero detour budget, NPC may adjust
the current horizontal step to clear a jamb. The clue, spacing, speed
limit and turning clock stay authoritative. Keep an already clear line.
Use the near side for lateral alignment and aim through the opening
once the body fits. Clamp the step to the distance left. Keep the
vertical component and existing header avoidance for flight. The ordinary
MOVE probe still decides collision, support and occupancy. An obstruction
keeps the normal clearance, first-solid door, detour and wait handling.
No route permission, awareness or door operation comes from this hint.

LOC indexes ordinary open or opening frames near their original closed
position. Remove them at the start of closing and exclude pending or
locked leaves. An eligible pursuer can read only the unambiguous frame
and size within 2 m in this layout and session. Its own detour distance
can narrow that range. Retire the derived lookup with the geometry and
rebuild from current mechanism facts during hydration. The step consumes
the projection immediately. No new SAVE fields, retained waypoints,
random draws or changes to custom route providers.

**Local flight, 2026-12-20.** For a blocked approach or detour with
shipped `flight`, `detour_probes` and `detour_metres`, NPC selects the
[local search](evidence/PH-LOCAL-FLIGHT-2026-12-20.md) on qualified dry
stock paths. This includes bats and door-capable imps. Door handling
retains priority. After a handoff, qualify the current dry media and
MOVE admission again. Do not reuse the earlier direct step's proof.

Try a 0.4 m height adjustment toward the clue and then away, with
level crossings straight ahead and at ±22.5° and ±45° for each clear
height. Then test two pitch adjustments, one straight stair diagonal
and turns at ±45° and ±90°. Stop at the first clear route, at most 19
candidate legs. MOVE still checks the full live body, occupied path
and bounds. The caller must check the actual step. Retain only the
existing waypoint and optional crossing until reached, blocked, expired
or invalidated. An exhausted search waits as before. No extra draws,
new SAVE fields, cached clearance or changes to ground steering.

An explicit package or loose override to any search field, including
one matching its stock value, keeps the full grid described below.
Custom providers, route extensions, resizing and route-specific media
keep their ordinary checks. Other fields, including retry, retain their
independent override semantics.

**2026-12-20.** For a [stock distant melee check](evidence/PH-BEAR-STAIRS-2026-12-20.md),
NPC may answer whether a living, active observer pursues the player
without copying or predicting the destination. This is sufficient only
for a possible rejection. COMBAT still checks current reach and source.
MOVE exposes changes since AV's last valid snapshot using each current
body's generation. A direct-child membership change invalidates stock
snapshot reuse. These reads add no native state.

**2026-12-19.** [PH movement comparison](evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md).
The optional `speed_per_point` adds metres per second per live CHAR
Speed point to the profile's `speed`, clamped to 0.05–8 m/s. Flight route
duration uses the same pace. A speed-only patch selects a fixed pace.
With `enhanced_slowdown_only` enabled, reduced movement applies only
under Enhanced AI. Stock PH melee uses the COMBAT half once. Casting
retains its own multiplier. Locked-door bashing requires Enhanced AI.
Rat and Imp use distinct PH profiles so M2 and Bat retain their door
rules. No scheduler, collision, SAVE or residency authority moves.

**Blocked flight trial, 2026-12-17.** On exhausting an airborne approach
or detour with no route left, use a 500 ms eligible wait for the shipped
250 ms flight setting. A mod-supplied `retry_ns` remains literal. Keep
the original clock for successful waypoint expiry, ground movement and
door interactions. The current NPC deadline follows existing release and
native continuation rules. See [the comparison](evidence/PH-FLIGHT-RETRY-2026-12-17.md)
for the measured delay after a clue changes.

**Door-capable ground detours, 2026-12-17.** The original first-fragment
shortcut still excludes door and clearance capabilities. After checking
clearance and handling the first actual door, a blocked ground pursuer
can start a *fresh* ordered MOVE search in that fragment. Requalify
the stock provider and dry bounds, reacquire body, space, support and
player pose, and discard the search on return. Keep custom routing,
water, hazards and uncertain cases on individual probes. A waypoint
still requires the ordinary short motion check. See the [comparison](evidence/PH-MELEE-DETOURS-2026-12-17.md).

**Flight probe cost, 2026-12-17.** In the qualified dry search below,
MOVE prepares the live body RID, basis and doubled surface margin once.
A blocked proposal needs only one reported contact. A clear proposal
uses the ordinary travel correction, endpoint, occupancy and bounds
checks. Diagonal proposals share horizontal endpoints in the same
search. Keep every direction in order and always query the current
physics space. No scratch crosses a callback, retry, commit or save.
Ordinary segments retain full contact reporting for their response.
On native placement, validate every incoming capsule against its current
surface. Resolve unused profiles for that check without adding them to
the hydrated set of movement profiles. A sleeping resident must not
change the next capture simply because MOVE rebuilt its body.
See [trace comparisons and mod coverage](evidence/PH-BLOCKED-FLIGHT-2026-12-17.md).

**Obstructed flight, 2026-12-17.** Covered Stealth can bring a nearby flyer
into pursuit. A failed first dry step can share one fresh MOVE admission,
player pose, starting capsule check and native scratch across its ordered
proposals. Each successful vertical endpoint proves the start of its
crossings. Retain every swept leg, occupancy, cumulative 8 m limit, media
bounds, directional ordering and retry clock. A waypoint never authorizes
a step. Drop all query data on return. Custom route callbacks, clearance
changes, wet or hazardous paths and unqualified providers keep the
ordinary probes. The local policy above now requalifies door-capable
flyers after door handling. See [matched flight and chase checks](evidence/PH-STEALTH-2026-12-17.md).

**Ground pursuit at melee spacing, 2026-12-17.** An old visual observation
can put a ground pursuer within its spacing distance across a wall. After
ordinary tactical selection, face or strafe may instead advance towards
the authorized remembered or predicted point when it lies beyond the
0.3 m ground waypoint tolerance and MOVE finds static geometry first on
the segment. Keep the tactical draws and clock. Limit travel to the point
and retain normal attack restrictions, capsule validation, route proposals,
door permissions and retry timing. Current sight, hearing areas, clear
lines, actor-first hits, ongoing detours and flight keep their existing
rules. MOVE checks the current owner, body, layout and space. Its answer
expires on use within that fragment and grants no door or movement authority.
No retained record, sensing refresh or native SAVE change.
See [playtest note 22 and mod checks](evidence/PH-BACK-ROOM-ORC-DOORS-2026-12-17.md).

**Relevance scheduling follow-up, 2026-12-06:** The [scheduler](NPC_RELEVANCE_CONTRACT.md) selects ordinary tactical updates while all MOVE bodies remain resident. Useful pursuit, impulses, unfinished contact/media and retained tactical settlement force updates, including obligations arising later in the current interval. Sleeping does not erase pose, shape, routes or current owner facts. Existing native full-height/unfinished-work boundaries remain.

**Retired contact clarification:** `retired_contacts` contains unacknowledged contact/hazard obligations, not completed histories. Its unsupported recovery path currently blocks native capture. Do not erase performed effects to make a save pass or copy it as a permanent diagnostic archive; qualify actual owner completion/cancellation and release when that integration is assigned.

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

**M2 P3 integration, 2026-12-02:** The issued encounter assignment extends the same owners with checked covered fresh construction, real bounded fact composition, native current AI/body state and runtime rebinding. Legacy P2 walking capability remains distinct. See [the encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) and [execution evidence](evidence/M2-PLAYABLE-P3-2026-12-02.md) for supported phases, actual checks and limits. Prior component acceptances remain intact; P3 user acceptance, P4/P5, M3 and IMP-024/M2 joint gates remain open. Comprehensive checks and exports await explicit scope authorization. Earlier idle-only/native-pending descriptions retain their historical scope.

# NPC movement and positioning — IMP-020 Increment 3

### PH ground detours and collision · 2026-12-12

The [point 10 checks](evidence/PH-NPC-MOVEMENT-COLLISION-2026-12-12.md) extend the first
fragment rule below. An unsuccessful direct attempt consumes its physical
admission. NPC may still use the *planning* context for a ground approach
or a blocked retained route within the same clean stock fragment. This
requires qualified M2 dry facts, no eligible height adjustment, neither
door capability, no route provider and a nonzero horizontal direction.
Other paths retain ordinary monitored dispatch and rechecks. The final
door query on blockage and the door check after an eligible slide remain.

* NPC supplies the resolved number, order and length of local proposals.
  MOVE's `first_ground_route` admits the current body afresh. It lends
  its starting volume check, floor normal, live player capsule and native
  sweep scratch to the ordered candidates only. They share one start,
  shape, tuning and space. For a steep obstruction the qualified motor
  may reuse the detached result of the identical upward step sweep from
  that start, including a blocked lift, in this one synchronous search.
  Horizontal sweeps and support still depend on direction. Direct travel,
  slides, commitments, retries and custom providers get no shared lift.
  The first viable waypoint ends the query.
  No authorization or contact passes back to NPC. Rejection, exhaustion
  and success all release the scratch. No callback, yield, geometry move,
  body mutation or fragment change can intervene.
* A candidate still attempts the native stair step before a blocking hit
  makes deflection inevitable. A deflected proposal cannot be chosen, so
  the motor may end that proposal before computing a slide. Direct travel
  and the performed step retain slide, recovery and floor following. An
  ordinary walkable centre ray needs no connector exception unless a wall
  contact or a support report needs the grant. Custom LOC calls remain.
* The long route never certifies the short step. NPC stores the selected
  waypoint and deadline, then submits the actual displacement and original
  desired facing through the atomic path with fresh MOVE admission. A failed
  short step retains the route and uses its own rejection for the wait.
  Exhaustion uses the original direct rejection. A committed dry step
  consumes the same empty contact proof as direct travel, advances one
  sequence and releases the delivery. Changed geometry or occupancy must
  qualify again even on the next fragment of this packet.
* MOVE still tests both bounds and every swept segment against live
  capsules. Equal boxes need one containment test. Unchanged inclusive
  cell limits preserve membership only. Even a one-cell query reads live
  poses, including earlier commits this tick. A stationary turn still
  checks overlap and full support and has no swept segment.

Opt-in MOVE counts belong to the current diagnostic sample. The measuring
caller clears them between samples and on exit. No search, admission,
diagnostic or physical proof enters SAVE. The settled full-height, pending
delivery and reconstruction rules below are unchanged.

### PH first-fragment preparation · 2026-12-12

[Point 2 evidence](evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md) follows
[ordered selection](NPC_RELEVANCE_CONTRACT.md#ordered-selection-and-eligible-deadlines).
Movement still selects at its own turn and reconciles every live state and
impulse. No selection, pose or permission passes from actor to actor.

| Owner | Consumer and purpose | Validity and release |
| --- | --- | --- |
| NPC construction and movement | Existing immutable runtime metadata supplies body dimensions and profile identity. Movement reads the resolved profile and current CHAR level and vitals. | Current resident admission and DATA ticket still apply. Existing runtime reads retire on binding changes and scope disposal. Public `movement_read` stays editable. |
| MOVE | `movement_pose` validates body, ticket, shape and current space. NPC takes the heading on initialization. Active plans take centre, heading and LOC environment from one view. | First clean fragment only. A stopped, initialized actor without a sight sample needs just body validity. No space handle leaves MOVE. Reacquire after callbacks, clearance, commitment or at the next fragment. |
| M2 encounter | `movement_fragment` reads actual ITEM, WORLD, CHAR and MAGIC facts. Current sight still requires current target pose and level. The observer position is shared only on the same ticket. NPC applies live melee and spell permission. | Check exact stock composition each use. No persisted qualification. Only the existing timed NPC observation survives the decision. Idle skips planning, never current restrictions. |

Pending contact/media, impulses, custom services and later fragments use
the existing monitored path with detached requests. The stock dry record
still requires WORLD ticket agreement, dry LOC facts, valid revision and
bounded volume. Its empty planning path needs no second loaded view. MOVE
independently admits and probes actual travel against current geometry,
both bounds and current occupants. Failure consumes the direct proof.
Detours, doors, clearance, turning, actual contact and sequence handoff use
the same algorithm. The next actor observes the committed body immediately.

No new SAVE fields or retained handles. Settled full-height continuation
keeps current pose, heading, cursor, decisions and clocks. Pending delivery,
retired unresolved contact and unsupported shapes still block capture.
Restore rebuilds runtime bindings without replaying completed MOVE deliveries.
The existing rules profile cache and its full-reader comparison remain separate.

**Current retry preparation, 2026-12-11:** While an existing retry deadline is
pending, an otherwise clean pure stock actor reads current restrictions and
observations without preparing unused route/media facts. Due retries, impulses,
unfinished contact/media and changed actor/target/mode resume the ordinary path;
custom providers must explicitly support the existing idle query interface.
No retry/cadence or collision rule changed. Optional diagnostic timings contain
only the latest actor update and end at the next update or scope retirement.
See [focused checks and PH measurements](evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

**2026-12-08 door approach correction:** A successful deflected capsule step can
still be blocked by a door. After settling performed media work, NPC checks the
existing door owner before sliding out of its aperture; complete blockage checks
opening before local detours. First-solid geometry, reach, capabilities, pursuit,
locks and COMBAT bash cadence remain authoritative. No new awareness or retained
door history is added. See [reproduction and targeted checks](evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).

**IMP-019 Increment 4 extension, 2026-11-30:** Explicit movement-profile knockback
policy and retained physical-intake requests now feed collision-safe force through
this owner. Active force blocks voluntary travel/new attack starts and preserves
already-started attacks. See the [first-person/feedback contract](FIRST_PERSON_FEEDBACK_CONTRACT.md)
for units, strict-stronger combination, eligible-time integration, mode limits,
retirement and native SAVE gating. Legacy profiles without the field are unqualified.

Increment 4 adds the [COMBAT commitment boundary](ENEMY_ATTACK_COMMITMENT_CONTRACT.md): actual admitted attack permission feeds this movement owner, and a checked explicit bash route feeds COMBAT's shared cadence. Source selection and restriction/resolution providers are explicitly controlled until their real integrations. Earlier Increment-3-only statements below retain their original scope.

Execution and verification status belong to the increment evidence. This contract
defines the bounded implementation; it does not certify later COMBAT, MAGIC,
door mutation, WORLD population, native SAVE, parent IMP-020 or M2.

## Composition, clocks and physical authority

### Forced displacement and landing, 2026-12-16

[Playtest note 18](evidence/PH-ENEMY-FALLS-2026-12-16.md) extends the dry
NPC motor under COMBAT-012 and MOVE-010. Ordinary AI still requires supported
steps. On an unsafe drop, a horizontal force may leave support only after
a clear capsule sweep and current occupancy check. Walking and forced travel
share the normal stair, slope and wall solver. Once unsupported, MOVE sweeps
the residual push and gravity, checks the actual path and settles at the first
qualified support. Native contact with another actor confers no floor or damage.
Landing distance ends at the lowest foot position on the actual landing
path. The small upward separation after contact contributes no reduction
in damage. The final separated pose remains authoritative for occupancy.
NPC delivers the existing media obligations. Forced motion owns the movement
interval and clears stale maneuvers. Knockback still blocks new starts while
already-admitted attacks follow their own interruption rules.

| Owner and current fact | Consumers and release |
| --- | --- |
| MAGIC effective paralysis, Free Action, Levitation and Slow Fall | MOVE checks current control on displacement and during descent. A changed paralysis source schedules a control check even outside sight. Consume the check on movement or retire it with the actor. |
| MOVE active fall per unsupported actor | NPC relevance, MOVE and SAVE use downward speed and peak foot height until support, regained innate flight, removal or scope end. MAGIC provides effective protection. A falling actor stays scheduled independently of pursuit and force, including after load. |
| MOVE pending landing | After contact delivery, RULE resolves distance and CHAR settles the assigned request. Hold only through acknowledgment and release, including synchronous defeat. AV receives a detached result once. |

An innate flyer with control retains 3D displacement. Paralysis without
effective flight control starts gravity even without a hit. Levitation
cancels damaging history, Slow Fall limits descent and cancels distance,
and expiry starts a fresh segment at the actual feet. Resuming innate flight
discards the unresolved fall. A levitating ground enemy displaced over a
void remains supported by the effect until release. No new voluntary aerial
steering, water behavior or player movement is assigned here.

The distance input is the vertical difference from the unprotected peak
to foot contact, divided by the air policy's metres per reference unit.
Horizontal travel can change which floor an actor reaches. It adds no
distance to this calculation. See the [matched gait and modded save tests](evidence/PH-ENEMY-FALLS-2026-12-16.md#modded-airborne-saves-and-running).

These rules refine the earlier free-flight description below. See the
[encounter capture boundary](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md).

### P2 dry innate flight, 2026-12-07

The user-reported corridor stair follow-up adds a diagonal fallback when bounded
vertical-then-level avoidance cannot fit a stair tunnel. It uses the same resolved
height/lateral limits and full capsule/media proof, one current route and the
existing expiry/clearance/native boundaries. Original source bat 6 climbs original
stair 57 without automatic crouch or collider shrink. See the
[focused repair evidence](evidence/PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

Resolved body `locomotion:flying` and movement `mode:air` plus a complete
`flight {vertical_step,vertical_probes}` qualify ordinary innate flight.
`vertical_step` is 0.05..1 m, probes are 1..8, and their product is at most 4 m.
The shipped fields are 0.4 m /6 probes. The local search above uses only
the first height in each direction. DATA rejects incompatible body/profile/
medium combinations, including undrawn random candidates. The real encounter
provider returns `mode:profile`; no sprite ID chooses movement.

One MOVE motor sweeps the full capsule in 3D without footing, ground Y, jump,
fall or stamina state. Existing dry atomic admission now includes air. Every
segment still checks loaded/media bounds, real collision and current capsule
occupancy, and synchronously updates spatial and presentation generations.
`probe_air_route` is a read-only, owner-admitted plan of at most three legs and
8 m total; it cannot commit pose. NPC validates media, retains only a current
route, and rechecks execution. Up/down alignment followed by a level crossing
can pass below a header before resuming an elevated authorized clue. In
the full grid, at each physically clear candidate height, the bounded `detour_probes` angular
alternatives may combine lateral and vertical alignment. This handles an
off-centre frame approach; separate vertical-only/level-only attempts can both
fail even when the unchanged capsule fits. Impossible vertical legs reject once
before angular combinations. Existing
bounded horizontal detours, retry, facing, tactical/prediction cadences,
relevance, pause and Enhanced AI remain composed.

Stock bats use normal height 1.6 m /radius 0.4 m, opening=false, bashing=false,
automatic_clearance=false. Other authored flyers can independently choose the
existing validated door capabilities. Oversized bodies may remain blocked.
MOVE-021's approved moving/open ordinary doors are nonblocking; fully closed
collision restores only when current player/NPC capsules and native occupants
are clear. Current occupancy covers a same-packet vertical move before the native
snapshot catches up. No owner pushes, shrinks or teleports a flyer to close.

| New retained fact / owner | Purpose and consumers | Release |
| --- | --- | --- |
| Resolved flight policy / DATA, borrowed NPC profile cache | Qualified body/mode and bounded routing for NPC/MOVE/SAVE | Content/cache retirement; definitions remain locked for the run |
| Current `air_route` waypoints / NPC | Complete an active vertical alignment/crossing for movement | Consumption, obstruction, expiry, target/mode/settings/restriction invalidation or actor/session retirement; omitted from SAVE |
| Existing MOVE body/sequence/current result | Actual physical pose, occupancy, contact and immediate retry | Next commitment or body retirement; no cumulative flight log |

Current full-height air poses and current pursuit, heading, clocks, vitals,
cooldown and possessions support owner-native continuation. Body motion mode
must match the saved body and resolved archetype/profile. Restore validates
exact free-space bounds/collision/current staged occupancy without support,
rebuilds routes/handles and emits no new observation, construction or action.
Unsupported unfinished work and temporary reduced shapes still reject capture.
The [P2 trace](evidence/PH-07-P2-DFU-TRACE-2026-12-07.md) distinguishes source
evidence from intentional footwork/height differences; execution has separate
targeted evidence, with comprehensive checks/exports and acceptance deferred.

### Operation-local owner preparation, 2026-12-07

MOVE's private admission query returns the current borrowed LOC space and compact
environment together. The stock LOC implementations resolve one live view for
activation, collision space and environment. The admitted operation consumes that
environment and reads the current stock player capsule in the same space; scope,
ticket and native-world/body checks remain. Physical sweeps, current occupancy,
loaded/media bounds, sequence retries and commitment are unchanged. Independent
requests and retries always admit afresh. No context survives a call or enters SAVE.

`prepared_actor_queries() -> true` declares the pure combined LOC query contract:
`actor_motion_context(ticket)` returns the ordinary actor-space fields plus
`environment` with the existing compact environment result. The stock dungeon and
location scripts declare it; existing derived/custom scripts default to the old
method dispatch unless they explicitly adopt the contract. Custom player pose
providers retain `sensory_pose` dispatch. This is implementation qualification,
not a gameplay preference or a replacement for DATA definitions/mod overrides.
Legacy environment callbacks still require fresh admission after their handoff.
See [focused evidence](evidence/PH-OWNER-PREPARATION-2026-12-07.md).

### Stair settling and request-local scratch, 2026-12-07

Downward native settling retains the engine's small lateral recovery when
generic slide cancellation would produce a capsule rejected by the existing
full-volume check. Contact tolerance, deep-overlap rejection, step/slope limits,
current occupancy and tactical clocks remain unchanged. This repairs erroneous
stuck endpoints, rather than adding a new movement rule. A synchronous NPC
segment reuses a single native motion parameter/result pair for its sweeps,
then releases it on success or rejection; nested controlled calls restore the
outer pair. No physical query result survives between operations or enters SAVE.
LOC rejects unmarked connector shapes before its expensive current-layout read;
positive grants retain every existing scope, binding, physical and source check.
See [large-stair crowd investigation](evidence/PH-STAIR-CROWD-2026-12-07.md) for
focused native, occupancy, presentation and real stair-course evidence/limits.

Player air corridors also use MOVE's current registered capsule occupancy. A
bounded first-contact refinement runs only for obstructed corridors and supplies
the geometric capsule normal alongside the unchanged native static collision
checks. A shortened air prefix must satisfy both. This closes a same-packet gap
where an NPC's new pose was not yet in the native snapshot; grounded movement
already checked that registry. No contact proof survives the call, and initial
embedding remains a recovery failure rather than an authorized escape.
The unsupported ground departure prefix applies that same current occupancy
check before commitment or walk-off handoff; blocked fragments remain ordinary
actor collisions without creating an embedded departure.

### Atomic admission and native height precision, 2026-12-07

MOVE validates owner/session/body/layout, sequence and current source pose once
at entry to an ordinary or atomic dry movement operation. Its private admitted
probe runs the same complete native geometry/current-occupancy checks without
another ownership traversal. Pure compact LOC environment reads may occur in
that synchronous operation; legacy collaborator handoffs retain fresh admission
afterward. Public independent probes always validate afresh. Bounds, collision,
clearance, retry and callback/RNG ordering remain. No authorization/probe result
is retained across operations or provider callbacks.

Standing restoration compares current CapsuleShape3D height to the exact float32
representation of the requested definition height. A standing 0.85 m capsule
must not repeatedly resize because its getter returns 0.8500000238. This avoids
no-op volume queries while preserving real representable clearance differences;
it does not replace checks with an approximate gameplay tolerance. Full-height
and unfinished-work native boundaries remain; no schema/history is added.
See [focused movement/render evidence](evidence/PH-MOVEMENT-WORLD-RENDER-2026-12-07.md).

### Compact reads and current spatial occupancy, 2026-12-07

`sensing.movement_read(scope,actor)` joins the current NPC binding, CHAR
`movement_capabilities` and existing narrow intent in one callback-free read.
CHAR combines its current perception/definition proof and actual progression
level without a second scope traversal. Movement can reuse that actor binding for
its immediate definition read before callbacks; normal intent/restriction/physical
checks still refresh at later handoffs and commitment. No actor authorization is
kept with the definition cache. LOC `actor_environment_facts` returns only current
water/bounds under the same view fences; WORLD `layout_ticket_matches` compares
the actual binding without cloning it. Full public projections remain unchanged.

MOVE owns a derived spatial lookup for resident capsule AABBs in 2 m cells.
Construction/native reconstruction, committed motion and clearance synchronously
update membership. Death removes blocking bucket entries; body removal/tree
retirement release membership. Queries conservatively collect possible nearby
bodies, then run the existing current-pose exact capsule tests with caller margins,
scope, ticket and blocking-layer checks. Large queries and controlled compositions
without complete indexed construction use the complete registry. There is no
collision-result cache or changed collision shape/footwork. The index is rebuilt
from bodies, never serialized or retained as past-position history. An empty
membership marks a current nonblocking registered body, not a completed receipt.

Pure perception bundles, compact movement reads and spatial membership have
separate lifetimes; no shared pose is reused across movement or an external
callback. SAVE formats and full-height/unfinished-work boundaries are unchanged.
See [focused execution](evidence/PH-CROWD-SHARED-READS-2026-12-07.md).

### Native NPC motor and timed preparation, 2026-12-07

The individual-pose follow-up adds a current generation per registered MOVE
body. `presentation_versions` supplies a detached narrow map for exact current
session/layout bindings, allowing AV to retain unchanged resident poses while
other bodies move. Per-body entries release on removal/tree retirement; restore
rebuilds them through construction. Existing context stamps still invalidate
all reuse on LOC/CORE/content or physical parent-frame transitions. This does not
change gameplay pose, collision, movement, sensing or SAVE reads. See
[resident presentation evidence](evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md).

The later presentation-cost extension adds a MOVE-owned current pose generation
for AV only. Construction/native reconstruction, actual position/yaw changes,
clearance, death collision retirement and removal invalidate it. Its narrow
`presentation_stamp(session)` also revalidates current LOC content/activation and
CORE readiness/safety/operation state. AV may reuse detached poses while that
stamp matches; movement, sensing and collision still read current owner facts.
This scalar and AV's current snapshot are reconstructed transient state, absent
from native SAVE. See [presentation evidence](evidence/PH-PRESENTATION-COST-2026-12-07.md).

The user's follow-up supersedes the lean/certified implementation choice below:
there is now one NPC engine-driven motor, with no `ground_motor` DATA field or
public old/new switch. `PhysicsServer3D.body_test_motion` supplies full capsule
travel, contact and recovery. Bounded step/slide/floor following replaces the
player solver at each 5 cm. Pure planning, current registry occupancy and loaded/
media bounds run before atomic application of the checked native path. No yield
or provider handoff can intervene; commitment does not repeat the same native
solver. Actual path/shape and partial safe travel remain with MOVE and existing
media/contact recovery. Player movement and unsupported locomotion gates remain.

An atomic dry attempt's validated empty hazard/water proof also completes its
no-contact classification: no provider handoff occurs between that proof and the
physical commit. It creates no pending media work or second empty classification
callback. Ordinary/hazard/wet/fallback/impulse paths retain their fresh post-move
classification and required delivery. The proof is local to the synchronous
attempt, never a saved flag or permission reused by the next fragment.

Settled physical capsules are validated without expanding their volume into
touching walls; native movement retains its collision margin. Continued SAVE
placement uses the same physical volume and short full-capsule support. Rounded
cap contact can precede centre crossing at a riser, with a centre-floor ray within
the declared step height. Bounded secondary settlement handles tread-edge
separation. This is intentionally different footwork, pending user playtest, not
exact Unity controller parity.

Native safe endpoints can have microscopic concave-triangle contact. Continued
volume accepts only complete, unsaturated contact pairs within the smaller of
1 mm and the movement margin; deep embedding still rejects. Detached SAVE support
uses a capsule witness inset by that precision, with zero query expansion, because
`cast_motion` skips initially touching colliders (a riser and floor can share one
mesh). The exact full saved volume is checked separately; neither saved pose nor
live body changes. The short support distance and centre-floor requirement remain.
Continued occupancy uses actual rounded capsules; fresh construction retains its
conservative padding. Long tactical route proposals reject deflected partial
paths. Floor settling alone cannot count as forward progress through a door.

Player posture and ground commitment check current registry capsules. A physical
volume query may resolve an exact registered NPC hit against that body's current
capsule and exclude an obsolete snapshot hit; true overlap, unknown bodies and
static walls remain blocking. Only actual query hits need this additional read.
Conservative primitive bounds prune distant candidates before exact capsule
separation, with native margins included. No collision observation crosses a
provider handoff or physics update.

Optional service capability `npc_decision_preparation:true` lets NPC request
`prepare_observed:false` in `movement_context`/`movement_plan_context` between
preparation ticks. Providers must still return fresh own movement restrictions
and media authority; only observed target decision facts may be omitted. NPC
validates a newly supplied observed fact and retains its honest sample time for
the current target's preparation window. Other providers keep the original
fresh behavior. COMBAT permissions, paralysis, impulses, collision and media
checks remain continuous. Opt-in is part of the current service binding, not SAVE.

DATA optional `preparation_ns` defaults to 62,500,000 ns and `route_ns` to
750,000,000 ns; both validate in 1 ms–10 s. Existing tactical choice windows remain.
A useful detour is followed before retrying a direct route or drawing tactics;
arrival, blockage, timeout and scope/target/mode/settings changes invalidate it.
NPC owns current `preparation {next_ns,observed}` and `route_until`. They are
optional validated current facts in native state, released at expiry/invalidation
or actor/session retirement, without offline time or action histories. Absent
fields in supported earlier current-state payloads remain valid. Existing native
full-height, unfinished-contact and aggregate reconstruction gates remain.
See [focused evidence and outstanding gates](evidence/PH-ENGINE-PURSUIT-2026-12-07.md).

### Lean NPC flat-ground path, 2026-12-07

The user authorizes a DFU-inspired lean NPC motor. Optional DATA profile field
`ground_motor` accepts `flat-sweep` (effective default) or `certified` (old full
motor). Legacy raw profile/native definition identities remain unchanged. MOVE
receives the effective choice explicitly; player movement and non-ground modes
are unchanged. This adds no saved state or physics cache.

On current level static ground, MOVE samples centre/opposing footprint floors at
the existing bounded stride, requires actual full-capsule downward contact, sweeps
the entire across route, and qualifies bounded down following. The performed
across/down segments obey live player/NPC occupancy and loaded/media bounds.
Same-level actors block before terrain step recovery, following DFU's actor
obstruction behavior. Uncertain slopes, lips, steps, ceilings, moving supports or
other terrain retain the detailed motor and ordinary clearance/detour/door path.
No failed speculative attempt changes pose/heading/sequence. All query facts and
the selected query mode release at exit; current body/pursuit/custody/native
lifetimes are unchanged. This is an intentional technical baseline change, not
an assertion of identical traversal in every edge case or full Unity controller
parity. See [implementation, focused checks and limitations](evidence/PH-LEAN-PURSUIT-2026-12-07.md).

### Pursuit cost and atomic direct routes, 2026-12-07

The dry encounter provider may implement optional `movement_plan_context` with
`{ok,context,media}`, using the existing validated movement-context/media shapes,
or explicitly return `{ok:true,available:false}`. This supplies pure,
route-independent facts for this synchronous fragment; it cannot advance clocks,
draw RNG, move actors or dispatch effects. Omission/opt-out retains the ordinary
path. Only ground mode with empty water/hazard declarations uses the atomic
direct route. Other modes/media retain ordinary qualification and delivery.

NPC reads these facts before local tactic/RULE work. MOVE's `try_advance_actor`
checks current scope, owner, from-pose, sequence, heading and the entire existing
capsule route, including live occupancy and both loaded/media bounds, then commits
without a provider callback. Rejection changes no pose/heading/sequence and feeds
the same clearance/detour/door logic. That fallback refreshes after callbacks.
Later fragments and recovered contact work refresh pursuit/prediction; the first
fragment may reuse its intent only when no contact callback followed its read.
Media authorization is discarded before fallback callbacks and never saved.
Actual post-move media/contact delivery and recovery are unchanged. The ordinary
rechecking commit path remains. Both use the existing single current physical
result for exact retry, replaced by the next movement commitment.

Internal MOVE profile reads borrow the owner's content-ticket-qualified cache;
public queries remain detached. Narrow current dimensions and intent avoid
copying unrelated annotations/memory. Speeds, cadence, turning, collision stride,
support/step/ledge rules, pursuit and native schemas are unchanged. See
[reproduction, measurements and limits](evidence/PH-PURSUIT-SCALING-2026-12-07.md).

### DFU-inspired target facing, 2026-12-06

The user authorized slower bounded turning after observing that instantaneous
target-facing hid side/diagonal frames. MOVE applies RULE `npc_turning.gd` at its
existing validated heading commitment. Optional `turning` on `npc-movement-v1`
profiles supplies `mode: stepped|instant`, `interval_ns`, `step_degrees`,
`moving_tolerance_degrees`, `idle_tolerance_degrees`. Missing blocks use DATA
defaults: stepped, 62,500,000 eligible ns, 20°, 5.625° moving /22.5° idle tolerance.
`instant` restores previous target snapping. Nested patches merge supplied fields
over prior authored values and defaults; replacement stepped blocks are complete.
Unknown fields, invalid/nonfinite values, intervals outside 1 ms–10 s, steps
outside 0.01–180° and tolerances outside 0–180° reject publication.

Turning uses crossed absolute eligible windows within each actual MOVE fragment,
current physical forward and captured desired forward. It clamps the shortest
horizontal turn by admitted window count; no sleep/pause turns are replayed.
Existing pursuit, traversal, blocked-wait and attack-hold rules remain. This does
not import DFU's separate classic turn-in-place movement restriction. AV still
chooses the eight-direction image every draw from actual MOVE facing.

Existing saved heading and movement `elapsed` completely determine continuation.
No new native field/schema or turn history is introduced. Raw legacy profiles stay
unchanged when the block is absent; effective defaults resolve in DATA. Explicit
authored fields participate in normal native definition comparison. No history
migration is added. See [source trace and focused gates](evidence/PH-RAT-FRAMES-AND-TURNING-2026-12-06.md).

### Frame-cost follow-up, 2026-12-06

The first traversal fragment reuses its immediately preceding context only across
local bookkeeping and a pure pose read. Later fragments and pre-commit checks
refresh after provider/body handoffs. Full-height restoration runs only when the
actual committed capsule is reduced. LOC activation/readiness reads stay fresh.
Instant-mode performance traces preserve the prior complete 720-tick gameplay and
settled activity/RNG results; slower facing is a separately authorized difference.

CORE constructs `npc/movement.gd` beside sensing. A session may declare one ready
NPC coordination service with `npc_movement:true`. Missing providers leave this
integration unavailable. This optional seam preserves unrelated accepted fixtures;
it does not make normal full gameplay entry available. The provider implements
`movement_context`, `movement_media`, `movement_door`, `movement_open`,
`movement_bash` and `movement_contact`. The movement course labels it controlled.
Real owners must supply their actual facts, permissions and retained results.

Provider packets always carry the session and actor; route/media/door packets
also carry the exact layout ticket. Required successful responses are:

| Method | Response and authority |
| --- | --- |
| `movement_context` | `{ok,paralyzed,knockback,mode,attack_movement,attack_multiplier,observed,provenance}`. Strict booleans; mode `profile/ground/aquatic/air`; attack permission `free/hold/reduced`, multiplier 0..1. Empty observed facts are valid; otherwise require sight `sample_ns`, `level`, `paralyzed`, `facing_away`, `bow`, `weapon_sheathed`. |
| `movement_media` | `{ok,revision,bounds,water,hazards,provenance}`. Finite bounded AABB environment, at most 64 AABB water volumes and 64 stable hazard IDs. Input includes ordered swept path, actual/query capsule shape, mode and strict `planning`. Actual contact carries its retained original clock context; planning carries an empty context and cannot apply effects. |
| `movement_route` (optional) | `{ok,points}` with at most 16 finite Vector3 waypoints within eight metres. Exact session/actor/target/layout/content and authorized destination are input. Physical/media checks remain mandatory. |
| `movement_door` | `{ok:true,found:false}` or complete `{ok,found,id,revision,position,closed,moving,locked,held,bash_eligible,useful,provenance}`. Door identity/state/usefulness are authoritative owner facts, not a nearest-object guess. |
| `movement_open`, `movement_bash` | Checked `ok` acknowledgement and owner outcome for explicit stable `request`, `door`, `revision`, `purpose`, actor/target/session/layout. Opening must revalidate state/revision; bashing is an intent for COMBAT admission, never a mutation permission. |
| `movement_contact` | Checked `ok` acknowledgement, retaining actual request identity/path/shape/clock and any owner outcome. Failure preserves the packet for recovery; it cannot become a successful miss or restart travel. |

Provider callbacks are monitored for engine errors and rechecked against scope.
The `ok` field must be a boolean. A malformed/unavailable owner result is technical
failure; a route blocked by valid geometry is an ordinary wait/reassessment.

The shell orders committed TIME → sensing → NPC movement → player MOVE. Movement
requires that exact committed, current sensing/TIME interval, a ready live session,
and eligible simulation. Duplicate delivery returns retained results. Changed
eligibility, obsolete intervals and uncommitted clocks fail. Movement supports
positive intervals up to one eligible second, sliced into at most twenty 50 ms
steps. Longer sources must segment physical intervals. No wall clock, UI query,
route result or door request refreshes perception or pursuit.

NPC consumes registered actors and sensing's authorized destination, including
area uncertainty and pursuit expiry. It never reads a hidden target's live pose.
MOVE owns physical pose, collision shape and sequence receipts. `actor_motor.gd`
is a narrow adapter over existing placement-authority capsule geometry helpers;
it does not duplicate player input, gait, camera, billing or air coordination.
The shared pure `_follow_ground_route` is also used by the player, preserving
rounded stair-lip descent and bounded clearance checks. Construction's support-gap
allowance can exceed the player's settled contact tolerance; the first NPC step
settles within the validated step-down envelope.

Certified probes subdivide routes by the smaller of profile stride and one quarter radius.
Every fragment requires full capsule clearance and, for ground movement, actual
capsule support, centre/footprint floors and bounded slope/step/drop following.
MOVE also checks its live actor registry before the physics broad phase catches
up with newly committed bodies. A physical sequence commits once, after the entire
bounded route is qualified synchronously. The same sequence with changed inputs
fails; queries never assign pose. Unsupported ground requests containing vertical
motion fail. Unsafe/unavailable support produces a safe stop and diagnostic,
not an invented swim, airborne controller or placement recovery success.

## Published profiles and supported extensions

`npc.movement:profiles` / `npc-movement-v1` uses ordinary add/replace/patch,
package and loose override precedence, field provenance, reference validation,
atomic publication and existing content locking. Archetypes have a typed
`movement` reference. Legacy archetypes-v1 records without the field map through
DATA to replaceable `stock`; an empty, invalid or missing referenced profile fails.
Owners cache resolved profiles by content ticket, never clone the full catalog
for a point query. Stock references are explicit in shipped archetypes.

The strict schema declares locomotion (`ground`, `aquatic`, `air`), per-archetype
enhanced-positioning eligibility, optional level-biased retreat and a bounded
rational strafe chance, speed in m/s,
spacing/crowded bands in metres, decision/retry cadence in eligible nanoseconds,
bounded detour distance/count, approach-band multiplier, maneuver/attack speed fractions, independent door
opening/bashing capabilities, door reach, automatic clearance and shortened
height, surface policy and hazard routing (`contact` or `avoid`). Surface fields
reuse the existing ground-policy validator. Unsupported traversal such as climbing
and breath effects fails explicitly; this increment does not pretend to implement
those owner mechanics. A mod can select supported air/aquatic traversal or an
effect provider can supply a currently authorized locomotion mode. A real effect
integration must enforce grants and revocation, rather than treating a setting
as an unconditional MAGIC capability.

Ground actors can walk supported submerged floors without upward swimming or
stock breath depletion. Aquatic movement requires the entire body and segment
inside one declared convex AABB water volume. Air movement requires physical
clearance. The controlled media seam supplies bounded environment, water volumes,
revision, hazard identities and provenance. LOC's ready collision geometry is
always required; every path point/body must also remain inside LOC's actual ready
environment bounds. A wider media declaration cannot authorize unloaded space,
and media attestation cannot fabricate a successful collision route.
Land-water transitions for ground movement retain the same support checks.

Direct movement precedes bounded local detours. Failure waits and retries from
the actual pose. Waypoints are transient and scoped to actor/target/layout/content;
each segment revalidates geometry and medium. An optional pure `movement_route`
provider can return at most sixteen finite local waypoints, each within eight
metres of the current actor. Only validated reachable segments can execute. This
consumes the first waypoint as the next local segment; the provider must retain
or recompute its broader route when asked again. Remaining points are validated
but are not an execution queue. This is an extension seam, not unrestricted script
execution or a complete navmesh.

Stock traversable hazards can be entered. Planning only obtains facts. After
actual travel, NPC requests the hazard owner using actual swept segment contact
classification and a stable actor/motion-sequence identity. Failed acknowledgements
retain the exact request before further travel, including before a later attack
hold. Original committed TIME interval, substep offset/duration and eligible sample
time travel with the contact; retry cannot present the old contact as a new instant.
`eligible_ns` is the movement owner's accumulated eligible clock, not an absolute
calendar timestamp; the retained TIME packet and substep offset identify the
committed interval. NPC never advances TIME from that derived counter.
Failed contact classification retains the travelled path/shape before querying
again. Owner callbacks must retain effects by that identity. Cancellation preserves
unacknowledged contact packets in scoped retired diagnostics; session retirement
ends this transient scope. Durable outstanding effects need their real owner/SAVE
contracts. Avoid policy rejects recognized hazardous segments; immunity and risk
classification can be supplied by the owner without planning applying an effect.

## Positioning, restrictions and randomness

Enhanced Combat AI now defaults **On** in startup and NPC, as required by NPC-015
and the user's 2026-11-29 clarification. Explicitly saved Off remains Off;
infighting remains Off. Stock controls still use the settings owner and existing
live-application/persistence failure semantics. Earlier Increment-2 Off-default
evidence is historical, not the current baseline.

Classic behavior approaches to configured spacing and faces accepted destinations.
Enhanced behavior adds crowded backstep, strafe and level-biased retreat.
Stock spacing is 2.25 m, crowded band 1.1 m, approach band 2.75 times spacing,
approach speed 4 m/s, strafe fraction 1/4,
backstep fraction 1/2 and attack reduction fraction 1/2. These are replaceable
project metre tuning, not original-executable verification. Stock strafe chance is
1/4, with even side and a retained 1–2 eligible-second window. Configured decision
duration scales that window (1 ms–4 s base duration, bounded by the RULE primitive).
Relative level uses NPC-015's signed truncation,
clamped -4..4 bias, ten-outcome draw, >4 advance and approved retreat multiplier.
Forced advance evaluates unseen status or currently observed paralysis, facing,
bow/sheathed player state before the level draw. Target-state packets must cite
an accepted sight sample; they contain no live hidden position. Current observed
levels are checked against CHAR, and the actor's own level comes from CHAR's narrow
progression projection. The course resolves fresh observed facing through actual
MOVE snapshots; paralysis and bow/drawn-state facts remain explicitly controlled.
Providers are responsible for truthful observed facts at that sample. Forced
advance can reinterpret a retained retreat without consuming another draw.
Mods can choose classic positioning for an archetype while the global setting is
On, independently disable level-biased retreat, and vary strafe chance, including
zero/guaranteed outcomes. The global Off setting still selects classic behavior.
The strict `strafe_chance` object requires both `numerator` and `denominator`;
ordinary field patching replaces that complete nested object.

`npc-tactics` is a distinct RULE purpose, using unchanged `rpg-rng-v1` derivation;
only the composed movement owner receives it. Existing purpose keys and numeric
algorithms are unchanged. Each settled partial draw and choice is retained across
technical retry. Diagnostics and geometry probes do not draw. A target/geometry
change invalidates affected maneuvers. Pause suspends time and preserves choices;
paralysis/knockback discard voluntary choices. Recovery reassesses the actual MOVE
pose. Real forced displacement remains COMBAT-012; this seam never applies a hit
or substitutes voluntary movement for knockback. Attack hold/reduced permissions
are separate inputs, with admission, captured target and commitment still COMBAT.

## Doors and temporary clearance

Shipped class/watch archetypes reference `door-capable`, informed by DFU
`EnemyBasics.cs` class/watch `CanOpenDoors` assignments; other bounded course
archetypes use an explicit non-door-capable profile. Opening and bashing remain
independent moddable booleans. Eligible bashing defaults enabled independently of
Enhanced Combat AI. This is not a full classic creature capability catalog.

A blocked useful route supplies a checked stable door ID/revision, state, reach,
lock/hold, eligibility and provenance. NPC checks current actor, target, pursuit,
layout and reach before submitting explicit `open` or `bash` purpose. Open/moving,
ineligible and obsolete doors cannot toggle or become substitute targets.
Callbacks retain request identity. Real owners must revalidate revision/state
when accepting the request. The controlled owner returns requests/intents only;
it does not unlock, move, execute links, roll, damage or publish bash noise.
COMBAT/Increment 4 alone admits opportunities and cadence. Route retry timing
does not create a private bash cadence or permission to commit. IMP-042 retains
real door locks/motion/authored-link and occupancy qualification. There is no
failed-actor-attack fallback or exterior transition authority.

MOVE can reduce a tall body to its published clearance height only from a clear
current capsule to a clear smaller volume, preserving the sole. Each physical
step attempts normal-height restoration only if expansion is clear. No occupant
is pushed or ignored. Mods can disable the automatic adjustment. Actual shape
and ready geometry remain authoritative; no capsule resize certifies a door's
mutation or authored links. NPC eye projection follows the actual capsule height.
Hazard classification retains the committed ordered swept path and actual shape,
including the up/across/down fragments of steps. This increment does not introduce
enemy attack/contact origins.

## Provenance and remaining integrations

New code/content is project-authored. DFU-informed ratios, decision formulae and
class/watch door capability choices retain existing DFU MIT attribution. No DFU
code was copied, no dependency/native build changed, and reference/classic inputs
remain read-only. Exact original parity is not claimed.

The maintained course uses real CORE/DATA/MOD/RULE/TIME/CHAR/ITEM/LOC/MOVE and
registered bodies. Effect, observed tactical state, media/hazard and door-response
providers are controlled. Live COMBAT damage, real MAGIC, IMP-042, WORLD residency/
population, native NPC/equipment SAVE, Increment 4, parent acceptance and M2 stay
open. Routes rebuild after restore; in-memory receipts are not native SAVE.


## PH-07 P1 real nonmagical door composition, 2026-12-06

The ordinary provider now queries the actual LOC first solid on the proposed
route. It returns the selected door's current identity, revision, lock/motion,
contact position and eligibility; a nearer wall/actor is not skipped. Only the
current synchronous NPC opening handoff permits LOC mutation. LOC rechecks actual
NPC pose, profile, pursuit target, route, reach and revision before opening.
Locked doors produce an explicit COMBAT bash intent; an ordinary actor miss cannot
be converted into one. Opening/bashing does not grant knowledge of the player.

The [population contract](DUNGEON_POPULATION_CONTRACT.md) supplies source-driven
bodies and bounded support. The existing physical motor, automatic clearance,
tactics, clocks and saved application preferences remain authoritative. Full
navigation, flying/swimming and magical-door behavior remain outside P1.
## Focused running-contact repair, 2026-12-06

Godot's collision-query snapshot can lag current moving CharacterBody transforms
within a frame. NPC ground probes therefore also test the current player capsule;
player ground fragments test current NPC capsules before committing a candidate.
MOVE owns both checks and uses exact swept capsule separation, including rounded
caps and skin. A blocked fragment remains ordinary occupancy, without technical
pause or deferred displacement. Static geometry/support and existing native shape
boundaries retain their original checks. This qualifies the exercised ground
joint, not a new air/platform/reduced-shape matrix. See
[reproduction and checks](evidence/PH-PLAYTEST-FEEDBACK-2026-12-06.md).

## Sustained rat kiting, 2026-12-06

The real source-room one/two-rat course reproduces additional blocked movement and
detour work while the player circles open floor. See [measurements and remaining
performance gap](evidence/PH-RAT-KITING-2026-12-06.md). The bounded repair preserves
the exact 720-tick route/combat/RNG trace; it does not establish smooth 60 FPS.

The MOVE motor may reuse exact clearance/support observations only inside one
synchronous pure route probe. Query maps release on success/rejection before any
provider handoff, body commitment or next probe; native support certification is
unchanged. Current occupant primitive snapshots share only that lifetime and
preserve collision order/conditions. LOC's optional `actor_space(ticket)` returns
current activation/collision readiness and borrowed physics space, avoiding a full
readiness clone and second LOC resolution. MOVE's original provider fallback and
session/content/native gates remain. No clock, retry, detour, pursuit, tuning or
SAVE format changes are supplied by these optimizations.

Occupant selection may conservatively exclude bodies outside the probe's maximum
horizontal displacement plus combined radii, or outside a deliberately enlarged
vertical travel/step/drop envelope. Float roundoff padding enlarges this set. The
original exact per-fragment occupancy predicate still decides the result; every
new probe rebuilds current poses/layers/heights. The stock 5 cm subdivision remains
unchanged: a tested 7.5 cm override altered small-gap traversal and was rejected.

## Idle movement preparation — 2026-12-11

The exact stock encounter-facts provider declares
`prepared_idle_movement_queries()`. With no usable pursuit and no pending
contact/media or physical impulse, NPC reads ordinary current restrictions
without constructing unused route/media facts. CHAR, MAGIC, COMBAT and current
provider checks still run. Active pursuit, force and unfinished physical work
retain complete media preparation; custom/derived providers retain ordinary
dispatch unless they explicitly supply the capability. This retains no extra
state and changes no scheduling, flight geometry, tactical choice or SAVE field.
See [focused evidence](evidence/PH-SYSTEM-PERFORMANCE-2026-12-11.md).
