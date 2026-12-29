**PH sleeping checks, 2026-12-12.** The [relevance scheduler](NPC_RELEVANCE_CONTRACT.md#phase-and-continuation)
phases routine proximity and far sensing checks by actor ID. Persistent
opportunities wait at most the applicable period plus packet quantization
while eligible. Brief exposures can move into or out of a sampled packet.
Ordinary sensing still decides target, observation, concealment rolls, memory
and practice. Active pursuit, prior-contact hearing rules and forced wake
delivery keep their existing owners. See the [controlled and ordinary comparisons](evidence/PH-NPC-STAGGERING-2026-12-12.md).

**Relevance scheduling follow-up, 2026-12-06:** The authorized [scheduler](NPC_RELEVANCE_CONTRACT.md) separates residents from costly observers, preserving useful pursuit, clocks, notification invalidation and unfinished delivery. Production providers explicitly opt in; legacy providers retain full updates. DATA profiles and sensing native v3 carry the documented current scheduling facts; supported v2 remains readable. See [focused checks and deferred gates](evidence/PH-NPC-RELEVANCE-2026-12-06.md).

**Stealth lifetime simplification, 2026-12-02:** Completed per-minute report histories are replaced by one current minute cursor and one temporary delivery. See [current contract and verification ledger](STEALTH_PRACTICE_STATE_CONTRACT.md). Old receipt/save expectations must not be restored.

**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

**M2 P3 integration, 2026-12-02:** The issued encounter assignment extends the same owners with checked covered fresh construction, real bounded fact composition, populated native AI/body histories and runtime rebinding. Legacy P2 walking capability remains distinct. See [the encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) and [execution evidence](evidence/M2-PLAYABLE-P3-2026-12-02.md) for supported phases, actual checks and limits. Prior component acceptances remain intact; P3 user acceptance, P4/P5, M3 and IMP-024/M2 joint gates remain open. Comprehensive checks and exports await explicit scope authorization. Earlier idle-only/native-pending descriptions retain their historical scope.

# NPC sensing and target intent — IMP-020 Increment 2

**PH-22, 2026-12-21.** [NPC-012-D03 as amended](../design/GAMEPLAY_DECISIONS.md#npc-012-interview-decisions)
applies to successful first detection only. In `npc.sensing:policies` the complete
`language` field may include `disclosure`. Omitting it or using `"all"` permits
the public type and skill for sight, accepted hearing and accepted stealth clues.
`"sight"` preserves the old generic message outside sight. Reject other supplied
values. Omitting the whole language policy or setting `enabled` false disables
the attempt. `feedback` false suppresses the signal independently of practice.

Capture the disclosure decision at detection. After cancellation and CHAR
acknowledgement, remove the pending entry before emitting `language_pacified`
with session, public type, mapped skill key and a scoped notice sequence.
Anonymous results carry two empty strings. Read only a current resident's
optional public label. Do not derive it from private actor data. The cursor
distinguishes simultaneous successes and ends at session retirement. No UI
receipt, cursor or popup enters SAVE. Keep the existing resolved-policy
compatibility check and stock record shape. See [examples and checks](evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md).

**2026-12-17 PH extension.** On first accepted player detection by a hostile
observer, resolve a mapped nonquest monster or class language before alert and
targeting. The published language policy uses live CHAR skill, Personality, weapon
state and MAGIC's captured bonus for one 0–199 draw. NPC owns per-resident
exclusion, failure, peace or broken protection. Successful protection cancels
pending hostile intent. CHAR delivers the configured practice once. Keep only
undelivered work until cancellation and practice acknowledge. Block capture
meanwhile. Restore current memory without a roll or award. Release it on permanent
actor removal. A break never reopens the attempt. This composition has no
companion or quest exception provider. See the [seven-effect evidence](evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

**Current runtime reads, 2026-12-11:** Qualified stock sensing and encounter
relations borrow NPC's current immutable setup views instead of rebuilding the
same sensory/body/layout dictionaries. Current CHAR, MOVE and MAGIC reads remain
at their existing observation boundaries. Pair preparation retains the existing
provider/formula epoch and geometry fences; custom owners retain point dispatch
unless they explicitly implement the relevant read interface. Relevance can hold
a CHAR port, but its living/voluntary result reads current owner state on every
use. Public `movement_read(session, actor)` keeps its detached editable actor
metadata and two-argument signature; stock movement uses the explicit
`runtime_movement_read` entry, which preserves derived sensing overrides.
No observation, scheduling, RNG, collision or native format change. See
[focused evidence and limits](evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).

**Actor/body preparation, 2026-12-11:** After the pure pair provider returns,
qualified stock sensing shares current NPC admission for its requested observers
and reads each observer's current CHAR capabilities. MOVE body/layout preparation
is lazy until an eligible pair needs geometry, then serves only this callback-free
observation loop. Existing read-epoch/geometry fences discard actor and pose views
after provider/formula handoff, scope/geometry invalidation or function return.
Custom sensing/actor/pose owners keep original query dispatch unless they adopt
the relevant pure contract. Stock encounter relation reads also batch only under
qualified owners; active custom MAGIC counters retain their original order before
the observer read. Actual sight/hearing rays, eligibility, clocks, RNG and pursuit
remain. No native format changes. See [focused evidence](evidence/PH-PREPARATION-AUTOMAP-2026-12-11.md).

**Operation-local owner preparation, 2026-12-07:** A current pure perception batch
shares each observer's CHAR/NPC read between policy preparation and eligibility.
The existing provider/formula epoch and geometry fences invalidate the entire
batch before later consumers. Ordinary pairs and broader mod target domains keep
fresh independent reads. No current actor grant is cached across callbacks/frames.

Opted-in LOC `prepared_actor_queries()` implementations supply
`sensory_paths(ticket,start,end,excluded,visual_needed,hearing_in_range,sight_in_cone)`
with `{ok,visual,acoustic}` using the existing channel result shapes. Both channels
share one live layout/space/endpoints validation. Required rays, door exclusions,
sight/hearing/Stealth ranges, raw diagnostic channels and hearing precedence stay
unchanged. Existing custom/derived LOC scripts retain ordinary `sensory_path`
dispatch unless they explicitly implement that pure contract. Prepared physical
space/results release before any callback; no SAVE payload or decision cadence
changes. See [focused evidence](evidence/PH-OWNER-PREPARATION-2026-12-07.md).

**Pursuit projection follow-up, 2026-12-07:** `movement_intent(scope,observer)`
shares full projection validation/prediction but detaches only the current
observation and pursuit `remaining` within `track`. MOVE consumes this narrow
view; full `projection`/memory/SAVE remain unchanged. This is a current read,
never attack permission or an observation refresh. The pure first-fragment
reuse boundary and callback invalidation are documented in the
[movement contract](NPC_MOVEMENT_CONTRACT.md) and
[focused evidence](evidence/PH-PURSUIT-SCALING-2026-12-07.md).

Status and executed versions belong to the [increment evidence](evidence/IMP-020-INCREMENT-2-2026-11-29.md).
This extends [construction](NPC_CONSTRUCTION_CONTRACT.md); movement, attacks,
real MAGIC, death/rest/streaming owners and native NPC SAVE remain separate gates.

## Composition and authorization

### PH observer preparation, 2026-12-12

The stock M2 provider and the session's own sensing script can use a
private monitored batch for the same player-only domain. M2 needs current
NPC admission for allegiance. After reading WORLD, ITEM and the player,
it can return that same observer header to NPC when the remaining owner
reads are qualified and pure. Each header is detached, including an already
frozen layout ticket. No runtime port or grant passes through the result.
Without concealment these observers can read one immutable player context.
Active concealment still resolves MAGIC counters for each observer in order.
The public batch keeps independent contexts and its original shape.

Encounter capabilities check effects, obligations and living state. NPC
still requests perception capabilities separately for current content,
living state and live Stealth. Preparation failures remain ordered by
observer. Derived providers, unqualified owner combinations, additional
targets and retaliation retain their original dispatch. The callback,
formula and geometry fences below apply to the whole bundle, including
lazy poses. Discard it on invalidation, failure or return. Every new batch
checks live owners, tickets and membership again.

NPC detaches each accepted observation once. Observation, destination and
timed visual history can reference that sample until each independently
replaces or releases it. None edits the sample. Loss, expiry and prediction
still operate on separate track fields. Public projections, history and
native encoding detach their values. No new retention, SAVE fields or
changes to spell checks, RNG, practice delivery or sensing cadence.
See [point 11 evidence](evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md).

### Pure crowd reads, 2026-12-07

An optional strict service capability `npc_perception_batch:true` requires the
existing pure `npc_perception_pair:true` fallback and `perception_pairs(request)`.
NPC requests `{session,observers}` only for observers whose complete current
candidate domain is the player. The result is `{ok,pairs:{observer:pair_result}}`,
with exactly the requested unique IDs; each pair retains the existing relationship
and context validation. The stock encounter provider reads current WORLD/ITEM and
player capabilities once within this synchronous call, while checking each
observer separately. No new enemy-count limit or gameplay setting is added.

After the callback, NPC validates current actors and samples geometry for every
eligible observer. Current target actor/pose facts can be shared within that
callback-free loop, keyed by the actual layout ticket. An external provider
handoff or Stealth formula invocation changes a runtime read epoch; geometry
generation also fences reuse. Remaining prepared facts are then discarded and
ordinary pairs reread. Broader domains/retaliation and providers without the
capability retain their ordinary paths. A sampled observer pose can prepare the
same prediction without another read only on accepted sight with supplied pure
context. Legacy context callbacks retain the fresh pose read.

NPC owns this invocation-local bundle solely to finish the current observation
loop. It is released at invalidation or function return; it is not pursuit memory,
a processing history or native SAVE data. Cadences, continuous sight/hearing,
Stealth/RNG/practice, target selection and existing pursuit/native facts remain.
See [focused execution](evidence/PH-CROWD-SHARED-READS-2026-12-07.md).

CORE composes `scripts/npc/sensing.gd`. A session may declare one ready NPC
service with `npc_perception:true` and the actual provider object. It implements
pure `perception_context`, `perception_relation` and `perception_outcome` methods.
The course provider is explicitly controlled: it does not impersonate MAGIC,
QUEST, FACT, LAW or COMBAT. Real integrations must resolve their owner facts into
this checked NPC coordination seam. An absent provider yields unavailable sensing;
it is not an unconcealed or permissive relationship default. Existing unrelated
controlled sessions may omit this optional, undelivered gameplay integration.

Packets include session and observer/target IDs (or settled outcome ID). Context
requires `{ok,active,speed_fraction,invisibility,chameleon,shadow,counter,
alternate,noise,dungeon,provenance}`. Booleans are strict; speed is finite 0..16
of current owner-resolved normal speed. Concealment flags represent effective
Normal/True source composition; `counter` means the currently applicable resolved
counter against the effective families, not a generic ability to see invisible
actors. MAGIC must perform real source/variant composition when delivered.

Relationships require `{ok,allowed,hostile,ally,suppressed_observer,
suppressed_target,protection,quest_allowed,provenance}`. The ally flag authorizes
the player-ally exception for this pair. Neither team nor reaction is overwritten.
Hard access, quest and actor-scoped protection restrictions precede retaliation
and proactive rules. Infighting alone creates no hostility. Suppression on either
participant blocks proactive infighting; settled local retaliation is independent.
Providers can issue checked monotonic `relationships_changed` notifications;
eligibility also revalidates on each eligible update. A setting change invalidates
ineligible targets immediately and forces the next eligible reassessment.

Callbacks are monitored and scope/geometry rechecked. UI projections, scores,
history and alert queries never advance clocks, refresh contact, draw or report
practice. Returned dictionaries are detached. A target is intent, never a hit.

## DATA/MOD and RULE

`npc.sensing:policies` uses `npc-sensing-v1`, ordinary add/replace/patch, locked
atomic publication and field provenance. Shipped archetypes have an explicit typed
`sensing` reference. Legacy `npc-archetypes-v1` additions lacking this new field
map through DATA's documented compatibility rule to the replaceable `stock`
profile; the narrow actor projection labels this mapping. Empty/invalid explicit
references fail, and missing profiles (including the legacy stock mapping) fail
reference validation. Owners cache only
resolved profiles by content ticket; point queries do not clone whole catalogs.

A complete resource replacement can remove `stock` when all archetypes explicitly
reference other valid profiles. The owner prepares each observer's resolved
binding, without an extra global stock query. Empty-roster updates and alert
queries use the captured decay and need no additional sensing policy read. The legacy omitted-field mapping still requires `stock`.

**Practice controls verified December 29, 2026.** On the resolved observer
profile, `stealth_minutes` (integer 1–60) groups absolute game minutes into
aligned per-pair windows. `practice_amount` (integer 0–100) supplies the
first qualifying report for a player minute. Even zero consumes that
minute's opportunity. A different observer may earn the next minute within
the same multi-minute window. There is no separate setting for the
player-wide award interval. Independent cadence under NPC-010-D03 remains
open. See [Playtest E](evidence/M3-PLAYTEST-01-E-2026-12-29.md).

Supported fields are listed by the strict validator and shipped
`content/npc/sensing.json`: ranges/cone, uncertainty, noise/alternate policy,
reassessment/illusion/Stealth cadence, Chameleon/Shadow percentiles, scale, slow threshold/even-minute rule,
practice amount, pursuit/prediction limits, alert decay, scoring weights,
infighting policy (`different-team`, `all-teams`, `disabled`), ally exception,
current-target tie preference and local-clue/disabled retaliation. Quest/protection
requirements cannot be bypassed by a tuning field. Alternate policy explicitly
declares none/presence/area/exact, uses the resolved capability attestation and
ordinary concealment, and permits geometry-independent information at that
precision. These are bounded supported policies, not a generic expression engine.
The stock alternate policy is none and noise acquisition is false.

The pure RULE hook `npc.remaining-hidden` has contract `stealth-formula-v1`, a
`(Dictionary)->int` raw-percent replacement under the existing formula registry.
Input is `{distance,classic_scale,skill}`: distance 0..16384 metres, scale
0.000001..1 metre per classic step, integer live skill -1,000,000..1,000,000.
`D=trunc(d/g)` and `2*floor(D*S/1024)` use checked bounded integer product and
signed floor. RULE-001 clamps the raw result and resolves one percentile; NPC
uses its complement for detection. No second detection draw, climbing owner,
universal skill clamp or silent failed-hook fallback is added.

The new purpose is `npc-perception`, bound only to sensing in CORE's composition.
The derivation algorithm and five existing purpose keys remain unchanged. With
32 zero initialization bytes, independent Python hashlib/PCG calculation gives
initstate `038e3b7282817983`, initseq `3ca4048bbc0ea6bc`, then
`6c882f59 e99271e4 6310963d a8c6d68c 40cbc7e4 85e8b5b8`.
NPC retains assigned results; random leases are not result stores.

## Geometry, observations and time

MOVE supplies narrow current capsule position, eye (centre + 35% body height),
forward and RID projections qualified by session and exact layout ticket. CHAR
supplies current living state and live Stealth without copying actor histories.
LOC casts eye-to-eye rays in its actual ready physics space. Sight excludes the
two participating bodies; other solid collisions occlude. Stock full cone is
180 degrees with strict angle <90 degrees and distance <effective range.
Sight range is 4096*0.025 = 102.4 metres; hearing is 25 metres and fallback range
is 1024*0.025 = 25.6 metres. This explicit native mapping is a documented baseline,
not an original-executable comparison.

LOC's bounded authored `register_acoustic_door(ticket, StaticBody3D)` seam accepts
only bodies beneath current live geometry. It is classification, not door
open/close mutation or IMP-042 readiness. Hearing excludes only these explicitly
classified ordinary doors for that ticket; a wall behind a door still blocks.
Stock hearing maintains prior contact, cannot acquire from loud actions, and
returns a 2-metre quantized centre with a 3-metre encompassing search radius.
Within one cell, if nearest rounding loses the horizontal bearing by more
than 45 degrees or centres the area under the listener, try the grid point
one cell along the sampled bearing. Keep the same radius and require both
the listener and source to remain inside. Only the resulting area survives.
Exact visual history remains separate. Presence carries no position/destination.
The course uses a 20-metre MOD sight override and additional explicit noise and
presence profiles to qualify policy replacement without changing the stock file.

CORE's stock calendar handler accounts eligible nanoseconds after intended rate,
TIME commits game time, then sensing consumes that exact interval before MOVE.
`ordinary_interval_settled` is TIME's narrow read-only proof: minting an interval
does not establish commitment. Sensing checks CORE eligibility and current scope.
No wall time, UI query or rendered-frame cadence drives checks. A zero/obsolete,
uncommitted, paused or changed interval cannot draw. Technical bounds are 60
eligible seconds per submitted interval and 9e15 accumulated nanoseconds; callers
must segment larger durations rather than silently consume unsupported work.

Illusion results retain one assigned percentile per pair per nominal 62.5 ms
eligible interval. Missed intervals produce no catch-up storm. Current counter
and Invisibility barriers apply before reuse; Chameleon precedes Shadow. A family
change reinterprets the same assigned percentile against the current published
family percentage (stock 8%/4%, valid 0..100), never rerolls.
**Stealth, 2026-12-17.** NPC-010-D04 follows the pinned DFU fallback after
the illusion gate, when neither sight nor eligible hearing supplies contact.
An explicit alternate sense retains its own priority. Require active capability
and the observer's current classic band membership (including hysteresis), or
full-rate eligibility in compositions without that band. A far wake or forced
update alone confers no Stealth eligibility. Compare distance inclusively in
MOVE's vector precision. The optional boolean `stealth_requires_clear_path`
in `npc.sensing/policies` defaults to false. Set true to require the clear
visual ray independently of the sight cone. Stock can check through any solid
cover, including a closed door, even when it also blocks ordinary hearing.

A pair reuses current `detected` in its assigned window. Below half speed,
odd player minutes reuse current detection without assigning a roll. At or
above half speed, a prior encounter can bypass a new roll. Otherwise RULE
resolves one remaining-hidden percentile. Failure supplies detection. Keep
a recent sight or sound at its original time and precision until expiry,
then use the current exact `stealth-clue` point. This is a pursuit sample
only. It cannot seed visual prediction, authorize a hit or raise a sight alert.
Loss clears current detection independently of encounter memory. The optional
native pair flag is boolean, defaults to false and requires prior encounter
when true. The native window, cursor and practice release rules still apply.
See [the two-room and mod checks](evidence/PH-STEALTH-2026-12-17.md).

Only genuine player Stealth rolls enqueue CHAR reports. Across observers there
is one report per game minute. The first qualifying observer in stable update
order supplies that minute's configured amount. CHAR uses its accepted practice arithmetic and
published cap through `perception_practice`. The actor record stores only
`stealth_practice_cursor` (last awarded game minute + 1). One temporary exact
request/result remains outside the record until NPC accepts it and calls
`release_perception_practice`; both owners then release delivery work. Failed/lost
acknowledgements retry the assigned result without rerolling or awarding again.
A later sensing interval first settles this work; it cannot grow a report queue. Illusion-only checks, reused rolls and movement bypasses award none.

## Memory, prediction, retaliation and alert

Observations retain observer/target/session/layout ticket, sense, precision,
eligible sample time and game minute. Exact visual samples remain distinct from
hearing areas and derived predictions. Fresh positional contact refreshes 12.5
eligible active seconds; old impact clues retain their age and cannot reset a
stale clue to a fresh full budget. Expiry clears active destination, not lifetime
prior encounter. Loss of target eligibility clears active pursuit.

Enhanced Combat AI defaults on (Increment 3, NPC-015); explicitly saved Off remains
respected. Consecutive accepted visual samples provide
velocity; target switches, invalid gaps or excessive sample speed invalidate
prediction. The default sample/post-loss horizon is 1 second, velocity limit
12 m/s, projection displacement 4 metres and assumed pursuer speed 4 m/s.
A valid earliest positive intercept within those bounds can supply a lead;
otherwise brief bounded post-loss extrapolation or retained observations apply.
A newer accepted hearing/impact clue takes precedence over older visual prediction.
Prediction never samples the hidden target's live pose. It supplies no route,
navigation permission, projectile, attack or through-wall hit authority.

`hostile_outcome(actual_provider,id)` accepts only an attributed settled outcome
for current registered actors: `{ok,session,id,settled,victim,attacker,clue,
provenance}`. Clue is empty or a strictly shaped `settled-impact` observation
with presence/area/exact precision, original time and permitted position fields.
Retaliation preserves that precision, changes only the victim's local response,
and is idempotent. It changes no team and cannot fabricate COMBAT/MAGIC outcomes.
Quest/protection must already be resolved by their actual owners; the seam does
not invent MAGIC-026 break predicates.

**PH rear awareness, 2026-12-20.** The first landed physical component
per target operation can supply the captured melee origin or incoming
arrow segment. Immediate hostile MAGIC can supply the frozen impact
or blast centre for a current recipient. Reflections and subsequent
pulses provide no new positional clue. NPC quantizes the witness using
the victim's resolved hearing grid and radius. A valid area establishes
prior contact and pursuit while preserving any current sight of the same
source. It grants no sight, new detection roll, team change or shared alert.
Normal hearing may then maintain contact. Existing sensing delivery,
memory expiry and native observation rules apply.
See the [PH comparison and tests](evidence/PH-REAR-AWARENESS-2026-12-20.md).

The [rest encounter policy](REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters)
selects the alert mode. NPC-011-D05 uses one player timer across visits.
NPC records accepted sight of the player as current target or an enabled
nearby-enemy denial. Polling, hearing and pursuit alone never refresh it.
Use the current game minute and triggering profile's decay. Simultaneous
sources take the longest decay. A subsequent minute starts a fresh timer.
A confirmed defeat checks the dying actor's current target before target
removal. A player target clears the clock. Another observer can immediately
refresh it on the next accepted sight sample.

Mods selecting `contributors` retain visit and actor keys. Each eligible
hostile sighting or enabled blocker updates only its contribution. Checked
removal ends only the relevant contribution. The controlled contributor
removal seam rejects shared mode. Either mode retains the original timing
through SAVE and rejects a mismatched alert shape against the locked policy.
Geometry retirement alone does not end an alert. Expiry is strictly after
the configured duration (stock 480 game minutes).

Geometry replacement retires stale tracks, destinations and interval callbacks.
In contributor mode, contributions remain under their original IDs until scoped
owner removal/expiry; the bounded course qualifies this retention seam, not WORLD
streaming or durable branch identities. Complete session retirement clears all
retention. The course's `course-dungeon` label is a controlled scope mapping over
ready dry RMB geometry, not a real WORLD dungeon residency/RDB population provider.
The later M2 profile supports settled current observation/AI state through its
owner-native SAVE schemas. Current sensing v2 saves the practice cursor, not
completed acknowledgements. Unsupported pending work and broader residency/owner
compositions remain unqualified; see the current Stealth and M2 contracts.

## Preferences and qualification

Startup settings declares `npc/infighting` and `npc/enhanced_combat_ai` as live
booleans: infighting defaults false, Enhanced Combat AI defaults true. Stock title/setup and session Settings controls submit
through `StartupSettingsOwner.apply` to sensing. Rejection retains prior effective
values; failed persistence retains an accepted live application and permits Save
retry. Initial persisted values apply once, rather than every render.

Maintained selections are `npc-sensing/npc-sensing-v1` and the existing
`enemy-construction/enemy-construction-v1`, with exact assertion rosters. The
sensing selection independently launches a fresh process to verify persistence
and initial live application. Commands/results and the combined-checkpoint
deferrals are recorded in the increment evidence. The rendered course supplies
settled diagnostics and neutral real actor capsules, not pursuit or attack art.


## PH-07 P1 ordinary roster integration, 2026-12-06

The bounded ordinary relationship provider declares `npc_perception_targets` as
its complete ordinary target domain (the scenario's actual player identity).
NPC still includes current retaliation targets outside that domain and validates
all candidate relationships through the provider. Providers without this optional
declaration retain full-roster evaluation. Invalid typed target declarations fail
binding. This removes redundant pairwise checks for relationships the ordinary
provider explicitly cannot supply; it does not create faction hostility, bypass
suppression, alter Enhanced/infighting preferences or invent an observation.
The declaration is a runtime binding, released/rebuilt with that binding; it is
not SAVE history. Current observation/memory remains NPC-owned.

All selected residents receive normal sensing; imported activation-distance data
is retained, with the P1 loaded-body residency difference documented in the
[population contract](DUNGEON_POPULATION_CONTRACT.md). LOC now registers actual
ordinary mechanism bodies for acoustic exclusion. A closed door can block sight
while hearing continues past that door; ordinary walls remain occluders. Registrations
are current-layout weak bindings and release at retirement. Missing QUEST, MAGIC,
faction or broader perception providers remain unavailable.

## Timed visual prediction preparation, 2026-12-07

Current accepted sight, occlusion, pursuit refresh and attack eligibility remain
continuous. Optional DATA `prediction_interval_ns` (1 ms–10 s, effective default
62.5 ms) samples visual velocity and prepares one bounded held prediction.
Consumer projections perform no pose query/intercept calculation. This separates
DFU's continuous observation from timed prediction; reassessment, illusion and
Stealth retain their separate existing clocks.

NPC owns optional `track.prediction {position,sample_ns,method}` for movement/aim
consumers. It is a current gameplay fact, strictly validated and preserved by the
existing native codec; it is not a query cache or processing receipt. Refresh
replaces it. Expiry, superseding clue, pursuit/eligibility/geometry retirement and
actor/session removal release it. Sight loss ends the velocity sequence while
allowing the existing bounded prediction briefly; reacquisition starts a new
sequence. Hearing retains precedence. Supported current payloads without this
additive field remain valid. Raw profile identities remain unchanged when the
optional interval is absent. No unsupported historical save migration is added.
See [implementation and focused checks](evidence/PH-ENGINE-PURSUIT-2026-12-07.md).

## PH-07 P1 focused update cost repair, 2026-12-06

**2026-12-07 pure pair follow-up:** Optional perception service capability
`npc_perception_pair:true` requires pure
`perception_pair({session,observer,target}) -> {ok,relation,context}`. The children
use the existing strict boolean/field validators. NPC consumes one snapshot only
for the declared sole player target, without competing target/retaliation domains;
broader providers retain the ordinary reassessment path and existing required
methods. The callback cannot mutate owners, advance clocks, draw RNG or dispatch
effects. Its validated context is consumed after current eligibility and pure LOC
geometry, without an intervening provider handoff. No snapshot survives that
invocation or enters SAVE. The ordinary provider shares its current WORLD/ITEM/
CHAR proof within this call, never across frames or callbacks.

Current sight/occlusion remains continuous for active observers. Observation-only
hearing is queried when sight did not succeed, matching DFU's distinction. Raw
geometry queries retain both channels. A successful pure visual call already
validated the same live space/endpoints, so an unused acoustic channel requires
no second LOC read. Illusion/Stealth, pursuit expiry, prediction and reassessment
clocks remain unchanged. Activation-band cadence is separately owned by
[relevance](NPC_RELEVANCE_CONTRACT.md). See [focused evidence](evidence/PH-LEAN-PURSUIT-2026-12-07.md).

The ordinary encounter path uses narrow current CHAR capabilities and LOC geometry
versions, and checks common WORLD/ITEM context once within a synchronous pair of
callback-free CHAR reads. These results are invocation-local; actor, relationship,
content and geometry checks still run at each provider boundary. MOVE resolves
the same physics space once per sensory pose query. No new persistent cache,
processing history, SAVE payload or gameplay cadence is introduced.

Actual observation casts a visual ray when current sight range/cone or Stealth
range can use it, and requests an acoustic result within hearing range when
sight fails. LOC validates
the current ticket/physics space and bounded endpoints even for an omitted ray,
which returns no positive clue. Inside Stealth range visual occlusion still runs
outside the sight cone for acoustic classification and the optional cover rule. Raw geometry/score queries preserve both results. Current
published mod ranges govern this choice; callbacks, target order, clocks, memory,
rolls and retry delivery retain their ordering. See the
[focused measurements and exact gameplay/RNG comparisons](evidence/PH-07-P1-NPC-UPDATE-COST-2026-12-06.md).
Comprehensive qualification and exports remain deferred.
**Enemy audio follow-up, 2026-12-07:** `presentation_target(scope,observer)` returns
only the current registered target ID for AV edge detection. It returns empty
for stale scope, absent registration or unavailable provider; defeat/retirement
remove registration. It queries no hidden pose, copies no planning observation,
refreshes no memory and grants no attack authority. The existing movement intent
and full projections retain their own validation and semantics. See
[bounded source/feedback evidence](evidence/PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

## Combined visual and acoustic paths, 2026-12-12

In the stock prepared LOC query the endpoints, physics space, collision mask
and participant exclusions are identical. Hearing additionally excludes live
ordinary door bodies registered to this ticket. After validating the current
space and bounded endpoints, LOC can answer requested hearing from a clear
visual ray (including an outside-cone Stealth check) or a first hit that
remains solid to hearing. A registered door, missing hit identity or skipped
visual ray requires an independent acoustic check. Stock LOC can exclude
the just-qualified visual door first. Without a visual hit, start with
the original participant exclusions. An empty ray or solid blocker settles
hearing. Another eligible door or missing identity requires one full exclusion
pass over current registrations. A wall behind any doors still blocks.
Custom providers keep their dispatch and full exclusions. See the
[measured follow-up](evidence/M3-PLAYTEST-01-A-2026-12-28.md#four-follow-up-checks).
A skipped visual ray
never grants a clue. Successful in-cone sight still suppresses observation
hearing. Raw geometry requests both channels.

LOC consumes the hit locally to produce the two channel results and drops
all query facts on return or failure. Weak door bindings are checked against
the body RID and ticket. Stale entries are pruned on lookup or exclusion
scan and the map clears on replacement or retirement. No pose, hit or
physics handle crosses into another query, action or SAVE. NPC still applies
prior contact, noise and concealment to the result. Point providers, custom
dispatch, relevance probes, MAGIC and AV keep their own queries.
See [measurements and limits](evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md).
