**2027-01-01 · [Playtest X](evidence/M3-PLAYTEST-02-X-2027-01-01.md).**
The live NPC provider chooses the first usable weapon in the
[ITEM projection](ITEM_EQUIPMENT_CONTRACT.md), preferring the right hand
when both qualify. COMBAT applies [source preference](PHYSICAL_SETTLEMENT_CONTRACT.md)
at capture. Prospective reach reads do not commit strikes. Each later
marker rechecks the captured source and contact independently. The
controlled selector described in the original increment is historical.

**PH-08 / PH-16, 2026-12-20.** [Additional sequences](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
use the existing COMBAT cursor. Centaur secondary commits on displayed
slots 5 and 10 of 14. Warlord tertiary commits on 2 and 8 of 10. The
source expression `4 -1` is a displayed 3. No strike is inferred from
subtraction. Attack media refer to image slots, which may repeat. Reference
validation follows the winning sequence or mismatched binding separately
from later unrelated edits.

**2026-12-19 contact work.** Melee and touch test the original nearest
capsule point before generating the remaining 112 surface samples in
their original order. A failed first witness cannot rule out a different
exposed point. For a stock prospective melee check only, a full same-choice
touch roster with matching scope, ticket, space and live endpoint poses
can supply blocker poses. COMBAT checks its own origin, cone, reach,
capsule blockers and solid rays. Actual attacks and later contacts always
use current geometry. See [PH evidence](evidence/PH-SHAMAN-PAIR-2026-12-19.md).

**2026-12-19 tactical choice.** For [close spell competition](ENEMY_SPELLCASTING_CONTRACT.md#tactical-selection)
COMBAT can preview the current melee clock, start contact and alignment
without assigning a phase, consuming a roll or committing an attack.
NPC can yield the current packet. Ordinary COMBAT still checks physical
intent, source, contact, Speed and cadence. A failed gate spends that
opportunity. The shared interval formula remains unchanged.

**Enemy spellcasting extension, 2026-12-09:** the normal tactical phase now precedes
melee admission and uses the actual shared MAGIC pipeline. Melee/casting exclude
one another, and technical recovery continues later owners through the same TIME
packet. See the [bounded contract](ENEMY_SPELLCASTING_CONTRACT.md); bows/ammunition
and parent acceptance remain pending.

**Rat-kiting boundary repair, 2026-12-06:** The player activity guard now examines
scheduled actors (including forced unfinished work), rather than all sleeping
residents. It requests settlement for unknown first-use state, retained admission/
draws, pending physical delivery, a crossed uncommitted wind-up marker or a possible
new DATA opportunity after cooldown/phase alignment. An already settled marker's
recovery only advances its clock. Ordinary MOVE activity batching still settles
on its own depletion, rate, elapsed, event and save boundaries. No performed debt
is discarded; current rates, admission/contact timing and RNG remain unchanged.
See [exact gameplay and final activity comparison](evidence/PH-RAT-KITING-2026-12-06.md).

**Relevance scheduling follow-up, 2026-12-06:** The [scheduler](NPC_RELEVANCE_CONTRACT.md) suppresses unrelated tactical admission. COMBAT retains all living resident records, advances sleeping cooldown/phase under actual restrictions, and forces unfinished attack/admission/draw work. Before first COMBAT use a saved cadence origin preserves actor-local timing. Sleeping queues no missed rolls/opportunities. The originally unchanged player activity guard is superseded by the repair above.

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

**M2 P3 integration, 2026-12-02:** The issued encounter assignment extends the same owners with checked covered fresh construction, real bounded fact composition, populated native AI/body histories and runtime rebinding. Legacy P2 walking capability remains distinct. See [the encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) and [execution evidence](evidence/M2-PLAYABLE-P3-2026-12-02.md) for supported phases, actual checks and limits. Prior component acceptances remain intact; P3 user acceptance, P4/P5, M3 and IMP-024/M2 joint gates remain open. Comprehensive checks and exports await explicit scope authorization. Earlier idle-only/native-pending descriptions retain their historical scope.

# Enemy attack commitment — IMP-020 Increment 4

## Multiple contacts in an animation, 2026-12-15

[COMBAT-015-D13](../design/GAMEPLAY_DECISIONS.md#combat-015-interview-decisions)
revises D01. See [source, checks and limitations](evidence/PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md).

An archetype selects `combat.enemy-attacks:profiles` by its optional
`attack` key. Omission means `stock`. Add, replace or patch a profile.
A patch replaces the entire optional `sequences` array. A profile without
that array uses the existing one-marker wind-up and recovery. Door and bow
timing always uses the base values. Editing `strike` on a visual alone
never adds a gameplay marker.

For example, this loose override selects a two-contact Thief animation.

```json
{
  "domain":"combat.enemy-attacks","path":"profiles","operation":"patch",
  "entries":[{"id":"human-blade","value":{"sequences":[
    {"id":"double","weight":1,"frame_ns":100000000,"frames":[0,1,2,3,4,5,0],"markers":[2,5]}
  ]}}]
}
```

- Supply 1–8 unique sequence IDs. Each weight is 1–1,000,000. After an
  actor-melee admission and interval draw, select once in array order
  using one bounded combat draw on the sum. One option needs no draw.
- `frame_ns` is 1,000,000–1,000,000,000 eligible nanoseconds before the
  profile's captured permanent/live Speed multiplier. Round once to the
  nearest positive nanosecond. The 2–64 `frames` are zero-based image
  slots (0–63) in each attack direction. Repetition is intentional.
  An archetype binding requires all slots in every direction.
- `markers` holds 1–8 strictly increasing **timeline indices** from 1
  through the final frame. Strike on entry. In this example at base speed
  the strikes occur at 200 and 500 ms and recovery ends at 700 ms.
  Movement and the original interval continue throughout. Revalidate
  the same actor, source and intended target per contact. A geometric
  miss consumes that marker only. COMBAT-010 components remain internal
  to each contact and cannot schedule another swing.
- COMBAT keeps the chosen sequence, clock and next marker cursor while
  active. AV reads the current slot and attack identity without taking
  ownership. One missed-swing edge or physical operation per contact
  uses the attack ID first, then `-m2`, `-m3` and so on. The physical
  event also carries the common attack ID. Keep an issued delivery until
  its acknowledgement, then release it before the next contact. Never
  redraw or repeat an earlier contact on retry. Stop on terminal state,
  lost source, pacification or interruption. No action history is saved.
  Current native capture rejects unfinished attacks. After completion
  only existing cadence, serial and content compatibility state remain.

## PH melee reads at 60 Hz

**2026-12-12.** COMBAT can use one M2 encounter context for consecutive callback-free
actor reads in the current packet. The encounter provider checks the
movement composition plus NPC movement, MAGIC utility, resource consequences,
relevance, physical settlement, ITEM equipment and condition owners.
The step read is restricted to the stock coordinator and M2 provider.
Its WORLD and ordinary ITEM proof allows fresh CHAR, paralysis, knockback
and casting reads. It carries no actor decision. The original waiting-only
interface cannot authorize a due attack.

**2026-12-17.** After ordinary timing and restrictions, a fresh opportunity
can end in a miss inside this pure read. Require current player pursuit,
no bash or unfinished admission, live poses and the same conservative
capsule exclusion using the resolved scale, reach and start prediction.
Preserve source readiness and protection. A possible contact or an
unproven condition still needs ordinary intent. No opportunity draw or
retained pose follows a proven miss. See [the chase comparison](evidence/PH-MELEE-DETOURS-2026-12-17.md).

COMBAT drops the read before calling NPC for full intent, resolving new contact,
issuing or retrying delivery, entering ordinary provider dispatch, failing
or leaving the packet, and on retirement. A later actor therefore sees
changes made by an earlier settlement. A changed composition or failed
proof keeps the ordinary checked path, including monitored custom calls.
Sleeping clocks, ordered eligible offsets, interrupted work, source checks
and opportunity draws keep their existing boundaries. There is no new
native state. See [point 13](evidence/PH-ENEMY-COMBAT-SPIKES-2026-12-12.md)
and [physical reads](PHYSICAL_SETTLEMENT_CONTRACT.md#current-melee-reads).

**Current stock boundary, 2026-12-11:** When the physical owner explicitly
qualifies actual player activity boundaries, the stock enemy coordinator omits
the broad possible-opportunity flush described in the dated rat-kiting note.
Physical intake settles the real MOVE debt before numeric/contact consequences.
Custom/legacy coordinators and providers keep their conservative guard. Timing,
RNG, contact eligibility, recovery and ordinary MOVE settlement remain. See the
[physical contract](PHYSICAL_SETTLEMENT_CONTRACT.md#current-performed-activity-boundary--2026-12-11)
and [targeted evidence](evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md).

**IMP-019 Increment 3:** Increment 3 connects captured actor-melee commitments to the shared physical owner with versioned real receipts and retained terminal-obligation recovery. Door resolution and later MAGIC integrations remain conditional. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

The separate [enemy presentation follow-up](ENEMY_PRESENTATION_CONTRACT.md)
adds `presentation(session,actor)`, a detached current-timeline projection without
histories, provider reads or random draws. AV maps its declared visible strike to
the existing captured marker and cannot drive settlement or change cadence.

**IMP-019 Increment 2:** [Player contacts](PLAYER_CONTACT_CONTRACT.md) use a
separate camera-forward volume and enemy-nonblocking geometry path. They share
MOVE's authoritative actor capsule binding but do not change this enemy owner's
capsule-centre origin, cone, actor blocking, cadence or controlled settlement.
One real NPC/CHAR/MOVE target qualifies the player adapter binding; the real
ordered physical-hit encounter and M2 remain pending.

IMP-019 Increment 1 adds a separate `core.player_combat` owner. The stock shell
inserts player timing after existing enemy COMBAT and before NPC movement; TIME →
sensing → enemy COMBAT ordering, enemy APIs/cadence and all random purpose
names/derivation remain intact. See the
[player admission contract](PLAYER_ATTACK_TIMING_CONTRACT.md). Timing-only player
acknowledgements do not replace the controlled enemy resolver or close the real
IMP-019↔IMP-020 encounter.

`settled_interval(packet)` is a narrow retained receipt predicate for the exact
current CORE/TIME packet. After an earlier enemy failure, successful enemy retry
passes that packet to the later player timing owner once, even across the
recovery hold's eligibility generation. It grants no new time/input or enemy
resolution. An isolated `after_packet_capture` fault seam qualifies this ordering
with real owners and an empty roster; constructed-enemy settlement retains its
separate suite and later real-encounter obligation.

Execution and source identities belong to [the increment evidence](evidence/IMP-020-INCREMENT-4-2026-11-29.md). This is the COMBAT-015/016 melee commitment boundary, not IMP-019/041 damage, IMP-042 door mutation, native NPC SAVE, parent acceptance or M2.

## Composition and ownership

CORE composes `combat/enemy_attacks.gd`, retires it with the session and binds its existing RULE `combat` purpose. Existing stream names/derivation are unchanged. One optional ready COMBAT service declares `enemy_attack_resolution:true` and implements `attack_restrictions`, `attack_door` and `attack_resolve`. Missing service means unavailable integration, not a successful hit. The delivered fixture labels its resolver, effects and route selector **controlled**. Production composition runs TIME → NPC sensing → COMBAT → NPC movement. MOVE remains the only physical pose writer.

NPC `movement.attack_intent` submits actor, explicit source, intended target, purpose (`actor-melee` or `door-bash`) and door revision. The NPC provider's `movement_attack_source` selects an identity from the actual ITEM projection; it cannot manufacture a missing weapon. This is a controlled RULE-012 selector today, not the stronger-natural/material implementation. The selected route's material, accuracy, component and damage processing remain IMP-019/041. An ineffective weapon never triggers a natural/unarmed retry.

CHAR projects current living state, live/permanent Speed and the actual player's level and locked CHAR-010 reflex definition. ITEM projects explicit natural identity and equipped, positive-condition weapons, including equipment revision and original typed possession identity. Pending equipment/condition recovery is technical unavailability. An equipment change invalidates captured identity, including a natural source selected before replacement. No copies of CHAR histories or whole ITEM catalogs are made.

## Admission, scheduling and receipts

New actor: expired interval, zero fractional opportunity phase, no attack, no queued intent. It must wait for an eligible tick. Validate current actor/restrictions, fresh NPC intent, source, target/contact, cadence context and retention capacity before opportunity draws. Each passing gate is followed by exactly one inclusive interval draw at genuine admission. Invalid geometry/absent intent consumes no interval draw. Admission captures source/target/purpose, geometry ticket, profile, positive wind-up/recovery, Speed, cadence context and assigned draws. AI retargeting changes future intent only.

`rule/enemy_melee_policy.gd` supplies pure arithmetic. Stock interval is `max(0,U-50*(L-10)+CHAR adjustment)/980` seconds, `U=1500..3000` inclusive. On independent 62,500,000 eligible-nanosecond opportunities, `S=max(8,live Speed)`, `Q=floor(S/8)+6`, unbiased `R=0..S-1`, pass when `R>=Q`. These are initiation gates, not accuracy or natural-component reflex checks.

Packets must be settled current TIME packets, at most one eligible second. Per actor, visit at most sixteen chronological otherwise-eligible ticks, skipping ticks before interval expiry; admit at most one attack per packet. Stock 16 Hz fits this bound. Faster authored ticks explicitly coalesce excess unsuccessful opportunities with no debt or queued burst. Progress the new interval and captured timeline by the packet remainder after the admitted offset. A skipped visual marker still commits once. A packet beginning with an unfinished attack cannot admit a replacement after finishing it within that packet. Zero interval cannot recurse or bypass a later opportunity.

Technical errors stop the packet; newer packets are rejected until its outstanding work is recovered. Assigned draws, elapsed time, marker and emitted request survive exact retry. Exact packet replay may cross a pause/focus eligibility generation but cannot cross another TIME packet. Actor retirement can invalidate sensing; replay may finish issued obligations, while new starts require fresh sensing. Callback queries, diagnostics, duplicate packets and receipt reads cannot roll or deliver again.

The stock shell holds simulation, input and SAVE on an attack failure.
The [recovery window](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md)
offers **Retry**. `retry_enemy_attacks` releases only its own hold, retries
the exact packet and reacquires the hold on failure. Other pause and focus
holds remain authoritative. On success, remaining owners finish the admitted
interval in order. There is no catch-up player displacement. Retirement releases
this scoped recovery hold.

An attack ID is a session-scoped `enemy-melee-N` operation handle, not a new persistent instance category. `result(session,id)` is limited to current outstanding attack work. Finished/cancelled recovery releases that record; later attacks or actor removal do not preserve historical lookup. Capacity guards bound outstanding work, not the number of attacks over a session. Current cooldown/cadence and the scoped sequence counter replace completed histories in SAVE. Marker delivery is simulation-owned; there is no presentation callback that authorizes damage.

## Geometry and native scale

MOVE's current capsule is the sole supported combat collider. The player projection now supplies its real current capsule dimensions just as the NPC projection does. Origin is the attacker capsule centre, including current clearance height. Native geometry uses `dungeon-geometry-metres-v1`, 0.025 metres/classic unit; the chosen DFU reference-unit mapping is 1 reference unit = 1 Godot metre (90 classic units = 2.25 metres). This is an explicit baseline, not original-executable parity.

Reach is measured to a valid capsule surface contact, not the target centre. Stock reach is 2.25 metres for both player and AI. Start/commit horizontal half-angles are strictly below 22.5°/35.156°. The cone uses the contact direction; a conservative 0.00001-degree exclusion strip handles float32 boundary rounding without extending an authored cone. No positive reach epsilon or rear proximity bypass is used. A zero-length genuine overlap still requires a forward-valid contact and obstruction check.

If the origin is already inside the intended capsule, use its centre direction to disambiguate facing before testing surface paths; an overlapping rear capsule cannot qualify through a zero-distance point.

Contacts are deterministic: nearest capsule surface/overlap and seven latitude bands by sixteen azimuths, including caps. Every qualifying path checks current solid world collision and interposing actors. The MOVE registry closes same-frame actor broad-phase lag; blocker poses are sampled once per query, not for every candidate. World rays exclude only attacker/intended collider and detect an origin inside a solid. A wall, floor or closed solid door can block all paths; an exposed upper/side surface can remain reachable. No blocker is substituted as target. This finite surface inventory supports capsules, not arbitrary custom limb meshes or a promise to find every infinitesimal gap.

Bounded prediction adds 0..1 metre at initiation only; stock is zero. Commitment always uses actual current reach. Reach/facing/prediction/scale extensions are validated profile data. Cleaves, custom collider algorithms, independent projectiles and ranged/spell cadence are not silently enabled by this schema; unsupported fields fail validation.

An authored start or commit half-angle of exactly 180° explicitly selects omnidirectional facing at that stage, including overlap; all smaller angles retain strict directional checks. Stock values remain directional. This permits a declared mod extension rather than a default rear bypass.

## Marker sound, 2026-12-15

After an actor-melee marker commits a geometric miss or obstruction,
COMBAT emits `melee_missed` synchronously with session, actor, operation and
source profile. AV alone consumes the edge at the current attacker pose.
There is no physical settlement or retained delivery for it. Door attempts,
protected targets and cancellations do not use it. Resolved contact still
uses the physical component event, including the original melee origin for a
swing against the player. The ordinary swing, parry and impact choices are
exclusive for that component. No playback decision can affect a draw, retry,
attack interval or SAVE. See the [human encounter](evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md).

## Restrictions, settlement and movement

The strict restriction projection explicitly declares paralysis, disable, knockback, start-block and interrupt booleans plus provenance. Cosmetic Hurt is not an interrupt. Pause blocks advancement and retains the active timeline/interval. Paralysis and disable cancel unfinished work and freeze interval/opportunity time. Death/explicit interrupt cancel unfinished work. Source replacement/removal/break cancels without fallback. Knockback alone progresses interval and existing swing but suppresses starts. An expired interval never discards unfinished recovery.

At marker, revalidate actual actor/source/captured target and geometry. `miss`, `blocked`, `door_skipped`, cancellation and technical failure remain distinct. For contact, issue one immutable `attack_resolve` request with session, operation, captured intent, current contact and layout ticket. The provider must retain phase obligations and deduplicate `(session,operation)`, including lost acknowledgements. Its strict receipt contains matching operation, outcome (`hit`, `miss`, `blocked`, `ineffective`, `zero`, `door-request`), explicit controlled flag, stable completed-phase IDs and provenance. COMBAT never applies health, wear, links, noise or a second local damage formula.

Cancellation after request emission retains that outstanding obligation and completed provider facts; it cannot replay the attack or retarget it. Actor removal cancels immediately and allows outstanding acknowledgement recovery. Session retirement revokes execution and retains any unresolved issued requests in `retired_obligations` diagnostics. Such unresolved obligations are not certified native SAVE/cleanup success.

During wind-up/settlement/recovery, actual COMBAT profile permission overrides the fixture/context attack movement field. `hold` stops voluntary motion; `reduced` combines the captured attack multiplier with the existing NPC movement profile multiplier. Both use the real Increment-3/MOVE path, keeping captured target/timing and later contact checks. Outside active work, permission is free. Enhanced default On, saved Off, independent bash capability and ordinary focus behavior are preserved.

## Shared interval with NPC spells · 2026-12-18

Under NPC-016-D04, participating close and self starts consume the actor's
existing melee interval. COMBAT alone owns its draw, phase, elapsed time
and native remainder. A successful spell start advances the phase for this
packet, subtracts time after the exact NPC offset and leaves no same-packet
melee opportunity. Ordinary COMBAT processing respects the progress marker.
Spell starts do not create melee attack identities, test the melee Speed
gate or change the bow or ranged spell rules. See [tactics and configuration](ENEMY_SPELLCASTING_CONTRACT.md).

When no NPC opportunity falls in the current packet, COMBAT can lend the
stock waiting read to advance an existing NPC phase. It checks current
voluntary state and paralysis on each actor. Unsupported providers or flags,
bow work, retained decisions and due opportunities use ordinary processing.
Only consecutive callback-free waiting actors may share this read. The
phase remains with NPC and the melee interval continues through COMBAT.

## Explicit doors

Movement's checked blocked-route path retains explicit door identity/revision and useful-pursuit purpose. When COMBAT is present it offers an intent rather than calling a private bash cadence. Admission additionally requires the current movement profile's independent bash capability, pursuit and an unseen intended actor. Actor contact failure never consults remembered doors.

The controlled door projection returns matching identity, current revision, surface point, closed/moving/eligible state and provenance. COMBAT checks reach/cone and real intervening collision. At commitment, open/moving skips without resolution, closing, substitution or interval reset; ineligible doors also skip. The eventual IMP-042 owner must qualify true door surface/state, lock/hold rules, persistent mutation, exact links, occupancy and authoritative noise. The present controlled `door-request` receipt performs none of those mutations.

An unavailable/changed door also invalidates that exact NPC future bash intent through a checked COMBAT→NPC notification. It cannot leave stale remembered bashing suppressing later fresh actor decisions. This does not redirect the active captured attack or change its interval.

## DATA, bounds, provenance and pending SAVE

`combat.enemy-attacks:profiles`, schema `enemy-attacks-v1`, uses ordinary add/replace/patch, package order, captured loose precedence, field provenance, atomic publication and run-long content locking. Archetype `attack` is a stable typed reference; legacy archetypes-v1 omissions explicitly map through DATA to replaceable `stock`. Missing/invalid explicit refs fail. Owners cache point profiles by content ticket, never the full graph.

The strict shipped schema is authoritative for supported fields. Integers are bounded; Speed 0..1,000,000 and permanent Speed 1..1,000,000 are supported. Archetype publication rejects permanent Speed zero before construction. Timing uses permanent/max(floor,live), clamped to positive authored 0.125..8 stock scaling, then rounded to at least one nanosecond. Stock wind-up/recovery are 0.375 seconds each. Profiles validate positive 1 ms..10 s base durations/ticks, ordered interval values, safe divisors, bounded movement fractions/cones, scale and prediction, and a maximum computed million-second interval including supported reflex adjustment. Every arithmetic operand is type/range validated before conversion or envelope calculation; malformed operands are configuration errors, not script-error default values. These are project tuning/engineering bounds, not claims of vanilla animation fidelity.

Project-authored implementation; cadence/angle/reach defaults are informed by unchanged DFU `EnemyAttack.cs` under its existing MIT attribution. No new dependency/native build or reference/classic mutation. PROJECT-DATA-D01 authorizes this documented, replaceable baseline.

`cancel_unreleased_for_restore` is a controlled in-memory seam: cancel unfinished wind-up, preserve remaining interval, completed receipts and issued obligations, reset opportunity phase and require fresh decision. It does not bind SAVE or restore released projectiles. Native NPC/equipment SAVE, coherent partial-component snapshots and independent released attacks remain their named integration gates. See the evidence's controlled-vs-real matrix and deferred authorization ledger.


## PH-07 P1 nonmagical door settlement, 2026-12-06

P1 connects explicit `door-bash` commitments to real LOC through the shared
physical-settlement owner. Normal cadence, selected ITEM source eligibility,
current contact, door revision and profile capability still apply. LOC owns the
lock roll and opening; NPC never writes mechanism state. The physical owner retains
only the outstanding environment delivery until COMBAT consumes it, then releases
it. Exact delivery retry returns its assigned result without another LOC roll.
Actor-melee misses do not enter this branch. Wider magical doors, LAW/crime,
projectile/effect combat and unrelated joint gates remain pending.
