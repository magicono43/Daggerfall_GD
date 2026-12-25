**PH-08 / PH-14, 2026-12-21.** See the [weapon poison evidence](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
NPC checks the [resolved map and policy](../../main_project/content/npc/README.md)
after actual starting equipment, before ITEM settlement or registration.
Only an equipped right-hand melee grant from this construction and an
eligible captured player level use npc-generation. One 0–99 draw, one
pool index only on success. Keep the weapon, revisions and outcome only
during assignment and retries. Resident state carries no chance or dose.

**PH-07 / PH-21, 2026-12-21.** A [fresh marker visit](evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md)
uses WORLD's authorized generation level for the exact slot and type.
Classes use the player level within their approved envelope. Monsters
retain their authored level. Equipment and treasure keep the player
context. Nightblade and Spellsword use tier min(6, floor(assigned level / 3))
with the stock seven tiers. Shorter definitions clamp at their last tier.
On return NPC binds assigned spells, MAGIC grants and zero-phase cadence
under the current candidate ticket before activation delivery. Rollback
releases those grants and cadence. Settled restore consumes current facts.

**PH-08 / PH-16, 2026-12-20.** [Seven additional ambient types](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
use the existing character, outfit, loot and equipment pipeline. Centaur
uses variant 1 and Orc Warlord uses variant 2. Spellsword, Knight and
Barbarian use ordinary player-level class construction. Only the latter
two carry a required finite bow. Wraith and Vampire use monster HP,
no outfit and independent keyed treasure. An activated ambient caster
retains the assigned ID until its book and tactical state are ready.
Successful retries do not repeat rolls, gear or activation. No construction
history is needed by SAVE.

**2026-12-19.** [Enemy comparison and verification](evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md).
A player-level or enemy-level loadout may lead with one `mode: outfit`
entry referencing an ordered set of `kind: outfit` variant IDs. The NPC
generation source chooses uniformly after placement. Each unique slot
has ordered, disjoint whole-percent choices with a uniform template pool
per choice. The remaining probability skips that slot. Validate the entire
variant set, race/sex body coverage, ordinary ITEM templates, equipment
placements and cross-slot reservations before publication. A two-handed
left-hand alternative is carried. Only fixed, carried supplies may follow.
Existing fixed lists remain valid.

NPC retains the selected variant, unfinished slot, draws still needed and
resolved requests until publication or cancellation. ITEM chooses quality
at the captured level for the authorized template. It owns inventory,
equipment and ordinary loot. Player quality does not change the enemy
level. Native restore checks locked content, selected loadout, current
items and bindings. Completed outfit rolls are never saved or rerolled.

**Physical archery extension, 2026-12-10:** The original guarded PH fixed archer and existing Thief now declare qualified archery/tactics and finite actual ITEM bow/ammo loadouts. Archer CLASS13 attributes and classic ranged media have explicit source provenance. Fresh loadouts must contain compatible own bow/ammunition; native restoration does not rerun them. See [physical archery](PHYSICAL_ARCHERY_CONTRACT.md) and its source trace.

**2026-12-09 bounded casting extension:** Autonomous health casters now use
the [shared casting contract](ENEMY_SPELLCASTING_CONTRACT.md). The public NPC
`casting_ready` projection reads actual MAGIC preparation; the historical CHAR
construction field remains non-authoritative and false. Assigned spell metadata
alone establishes capability, not readiness or payment. Earlier unavailability
statements below describe the original construction increment. See the
[focused execution/review ledger](evidence/ENEMY-SPELLCASTING-2026-12-09.md).

**M2 P3 integration, 2026-12-02:** The issued encounter assignment extends the same owners with checked covered fresh construction, real bounded fact composition, populated native AI/body histories and runtime rebinding. Legacy P2 walking capability remains distinct. See [the encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) and [execution evidence](evidence/M2-PLAYABLE-P3-2026-12-02.md) for supported phases, actual checks and limits. Prior component acceptances remain intact; P3 user acceptance, P4/P5, M3 and IMP-024/M2 joint gates remain open. Comprehensive checks and exports await explicit scope authorization. Earlier idle-only/native-pending descriptions retain their historical scope.

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

**IMP-021 Increment 1, 2026-11-30:** See the [assigned-loot contract](LOOT_ASSIGNMENT_CONTRACT.md) for the additive, complete-publication collaborator, explicit source contexts and retained recovery. Optional authored loadout loot runs before actor availability through actual ITEM custody. The course is not a universal enemy policy; NPC money/location-level source and native restore remain unavailable.

# NPC construction and authored placement — IMP-020 Increment 1

**Current actor batches, 2026-12-11:** `sensory_actors(scope, requested,
readonly_ticket=false)` returns detached current views keyed by requested actor.
Stock NPC/CORE/CHAR/DATA/native owners share content and requester-slot admission
only within that call. Every actor still checks current association, availability,
defeat/banishment, scope, content and requester/native qualification. Later reads
validate anew. `sensory_members` uses the same subset admission without scanning
the full roster. Order/duplicates of membership queries remain; a view dictionary
has one result per identity. Derived query owners retain point dispatch, including
each requested callback. There is no new retained grant or SAVE field. See the
[preparation/map evidence](evidence/PH-PREPARATION-AUTOMAP-2026-12-11.md).

**PH-07/08 P2 flight, 2026-12-07:** Dry ordinary flying bodies now use the
same required-source construction and atomic publication as ground bodies.
`support.flying_centre_y` is an explicit metre offset from the guarded native
marker to the capsule centre (default zero, range -2..2). Ground lift/drop
semantics remain separate. Flying candidates require a resolved air movement
profile with bounded flight policy. Full dimensions, loaded bounds, static
geometry and current/staged player/NPC occupancy qualify each candidate; a
floor is unnecessary. Authored alternatives remain bounded and swept from the
original marker. No failed source is shrunk, rerolled or made optional. Fulfilled
construction work releases as before. See [source choices](evidence/PH-07-P2-DFU-TRACE-2026-12-07.md)
and the [population contract](DUNGEON_POPULATION_CONTRACT.md).

**Pursuit read follow-up, 2026-12-07:** Optional `dimensions_only` on
`movement_actor` supplies the same current height/radius without body annotations;
the default public full-body read is unchanged. Narrow MOVE/COMBAT and internal
sensing reads may borrow a detached recursively read-only layout-ticket view.
This caches no grants/readiness: every read still validates the current resident,
CORE requester/scope and content. One current ticket view/source binding is
replaced on binding changes and released on removal, geometry change or scope
retirement. Resident request ticket bindings are immutable for their incarnation;
native rebinding replaces them. Public default ticket projections stay detached
and mutable. See [focused evidence](evidence/PH-PURSUIT-SCALING-2026-12-07.md).

**Rat-kiting projection follow-up, 2026-12-06:** NPC owns a runtime-only scalar
visual-directory revision, incremented on actual actor publication/removal,
confirmed defeat and native association publication. `visual_stamp(session)`
combines that revision with current content and CORE eligibility fences. Its sole
purpose is avoiding unchanged AV identity scans; retirement/replacement makes the
old consumer shortcut unusable. It is neither a gameplay fact nor a saved history.
Native restoration publishes current associations without replaying availability,
death or loot. See [AV lifetime rules](ENEMY_PRESENTATION_CONTRACT.md) and
[focused evidence](evidence/PH-RAT-KITING-2026-12-06.md).

**IMP-019 Increment 3:** Increment 3 adds explicit physical-model projections and actual CHAR-confirmed NPC defeat facts. Defeat suppresses sensing/attacks without ending the player session; corpse, loot, quest-death and native SAVE remain conditional. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

The separate [enemy presentation follow-up](ENEMY_PRESENTATION_CONTRACT.md)
adds an optional validated `visual` profile reference and the narrow read-only
`visual_actor` projection. Shipped course actors have explicit representative
bindings; omission/`none` preserves legacy art omission. Art loading never gates
construction or changes body/stats/attack identity. Accepted construction
semantics and the historical delivery scopes below remain intact.

Increment 2 adds the [sensing/intent contract](NPC_SENSING_CONTRACT.md), narrow
current actor/pose projections and checked unavailability notifications. Explicit
construction cancellation removes that actor's alert contribution; geometry
retirement preserves scoped alert history. Legacy archetypes-v1 additions map
through DATA to the replaceable stock sensing profile when the new reference is
absent. Earlier no-sensing statements below describe Increment 1's delivery.

This bounded course supplies construction and authored-slot placement. It does
not supply ambient selection, classic dungeon population, pursuit, live attacks,
casting, native NPC SAVE, full entry or M2 acceptance.

## Ownership and interfaces

CORE composes `enemies`, binds session requesters with explicit
`enemy_contexts:{context:[slot IDs]}`, and binds the independent random purpose
`npc-generation`. Only ready LOC/NPC/QUEST session services can declare these
grants. A request contains exactly `session`, `operation`, `context`, `slot`,
`archetype`, and the current `layout_ticket`. Retargeting an operation rejects.

NPC captures the narrow CHAR actor/session/revision/content/level projection once,
without copying player creation history. Its retained operation tracks
assignment, each independent health result, ITEM work, candidate index, physical
commitment, CHAR registration, availability and activation separately. An exact
retry continues outstanding work; committed construction returns its settled
result. Queries cannot draw or create possessions.

CHAR's `prepare_enemy` uses an NPC schema, not a captured player-creation receipt.
It owns assigned health, pools, attributes and skills. `commit_enemy` registers
that prepared state only after required ITEM work and MOVE placement. ITEM can
read a narrowly authorized prepared actor projection while constructing initial
equipment. That projection grants no public NPC availability or live attack.

During a [PH-21 return](evidence/PH-21-RETURN-BATCHES-2026-12-21.md), NPC settles ITEM work
at the end of each actor. A `prepared-return` operation retains resident
facts and the physical request pending registration. Between batches CORE
withdraws the temporary slot grant. No private candidate owns a live CHAR
registration, spell cadence, availability event or gameplay action. The
final join rechecks the actual body and its placement, excluding only that
body from its own clearance and support queries. Registration and spell
preparation follow source order. Delivery waits for the whole visit to
commit. Rollback removes candidates, receipts, bodies and any registered
actors without death or loot events.

MOVE's `actor_placement.gd` owns separate real CharacterBody3D capsules. It uses
the same active LOC physics space and exact geometry ticket, a full capsule
clearance query and downward capsule sweep/contact normal. Occupants include
registered physics bodies and MOVE's newly committed bodies. The latter closes
the interval before physics-server registration. The player body is never reused
or excluded from enemy clearance. Final checks follow admission callbacks and
precede registration, including when recovering a prior physical commitment.

LOC's `geometry_committed` notification retires bindings to replaced layouts.
Placement requires an explicit bounded `authored-actor-environment-v1` LOC
declaration. The complete capsule must fit its bounds and dry/water suitability;
absence of an environment provider is unavailable rather than guessed support.
Session retirement removes bodies and CHAR state, revokes source capabilities
and discards session-only construction retention. Removal is never death and
awards no loot, kill, practice or quest outcome. ITEM retains custody until its
own retirement/disposition; removal does not destroy possessions through NPC.

Cancellation after ITEM equipment committed but before its acknowledgement enters
`cancelling`. NPC removes availability and physical placement immediately, retains
the private CHAR candidate and captured ITEM request, and redelivers only that
acknowledgement until closure. It never rerolls, reallocates, resumes placement or
emits activation while closing. CORE's live predicate excludes closing operations;
ITEM separately admits only the exact pending recovery request. Committed actors
allow narrowly scoped read-only ITEM projections, not new initial grants. Terminal
possessions remain known quarantined custody until ITEM disposition/session retirement.

## Definitions and supported content

`npc.archetypes:catalog`, schema `npc-archetypes-v1`, uses the ordinary DATA/MOD
add/replace/patch path: shipped definitions, enabled package order, captured loose
overrides, full validation and atomic locked menu publication. Matching replacements
retain definition identities and provider/field provenance. Point reads use the
registry's detached single-record query; NPC has no copied global definition graph.

The catalog has typed `archetype`, `body`, `loadout`, and `slot` records:

- Archetypes declare monster/class/watch/custom policy, bounded authored/player
  levels, health policy, all eight authored stats, base armor, body/loadout refs,
  independent team/reaction, spell metadata and construction parameters.
  Authored permanent Speed is 1..1,000,000 to satisfy captured COMBAT timing;
  other authored attributes remain 0..1,000,000. Live Speed can become zero.
  Invalid permanent Speed fails DATA publication before actor construction.
- Parameters declare skill offset/rate/cap, casting-school skill, magicka
  offset/rate, watch bonus bounds and spell-tier divisor. Shipped values use
  `min(100,5*L+30)`, school skill 80, `10*L+100` magicka for assigned spells,
  inclusive watch bonus 3–6, and tier divisor 3. Explicit lists and up to seven
  authored class tiers are supported. Required spell refs bind structural
  `item-spell.inputs` spell-source records; **casting remains unavailable**.
- Bodies explicitly declare metre capsule dimensions, locomotion/water policy,
  group, language or intentional `none`, and base classic weight. The verified
  physical scope is dry ground, radius 0.05–1 m and height 2*radius–3 m.
  Flying/swimming declarations receive an unavailable-support-provider outcome.
  Base armor is an explicit CHAR construction fact. Enemy live defense integration
  remains pending; CHAR never substitutes the player's unarmored protection policy.
- Loadouts explicitly permit empty entries. Nonempty supported loadouts use real
  ITEM custody, ordinary collections and equipment transitions. Fixed entries
  carry explicit ITEM construction parameters. Generated loadouts use one scoped
  template pool and captured player-level or assigned enemy-level quality.
  Equipment layouts/maps are required refs. Initial nonmagical equipment is
  assigned while the actor is unpublished, with explicit zero live equip time.
  Live re-equipping, curse removal, enchantment/power and protected-state providers
  cannot be replaced by this initial-assignment participant.
- Slots bind a layout, placed record, allowed archetypes, ordered authored sole
  poses/facing and required/optional outcome. Up to sixteen explicit candidates
  are permitted. There is no procedural fallback or incumbent displacement.

Technical limits are 4,096 retained operations per session, 4,096 class-health
rolls, HP parameter at most 1,000,000 and max health 1,000,000,000. Validate the
entire worst-case sum before draws. `enemy_health.gd` exposes pure begin/step
operations; NPC retains each returned partial state. Singleton ranges consume
one logical bounded draw. Existing stream derivation and four old vectors remain
unchanged; the new stream uses the distinct ASCII key `npc-generation`.

## Baseline provenance and limits

The six shipped records are **project-authored course content**: one humanoid
body, an explicitly empty loadout, and four named course construction profiles.
Stats, HP parameters and body size are explicit replaceable course choices,
not claimed classic career/mobile-table conversions. The mod fixture supplies
its authored slots and real ITEM template/loadout refs, and independently changes
monster health, level, reaction and team through package/loose overrides.

The numeric policies implement approved NPC-005 and RULE-019 decisions. The
course monster health bounds 9–16 and armor 6 are informed by DFU's Rat entry;
the humanoid body/stat pairing is an intentional project-authored course choice.
DFU EnemyBasics/EnemyEntity were inspected as reference; no source code, art or raw
data payload is copied. See the catalog README for attribution. No new dependency
is introduced.
Existing ITEM and LOC classic resources retain their existing provenance/licenses.
The body/property inventory is complete for these course profiles, not a claim to
have mapped the entire classic creature corpus or supplied stock population tables.

Runtime enemy handles are session-scoped transient identities. `restore` rejects
explicitly until IMP-023 qualifies saved branch allocation and owner reconstruction.
Owner-level retained results and current ITEM possessions do not establish native
SAVE. Full game entry and later IMP-020 increments require their real providers.

## Qualification and human review

DEV-014 selection: `enemy-construction` / `enemy-construction-v1`, with separate
headless and rendered invocations of the maintained verification launchers.
The fixture uses the complete ordinary adapter composition, selected read-only
classic installation, real initialized TIME/CHAR/ITEM/LOC/MOVE/RULE/CORE, a controlled
entry/requester and explicit 32-zero-byte initialization material. The changed
upstream player-level check is controlled fixture input, not a leveling test.

The rendered result retains `enemy-course.png`: neutral capsules represent
committed enemies and a box marks blocked placement. There is no enemy art,
pursuit, attack, spell playback or physical-device qualification claim. Review
the compact execution ledger for exact versioned results and deferred obligations.


## PH-07 P1 current population / lifetime boundary, 2026-12-06

The issued P1 assignment extends the accepted construction component through
[DUNGEON_POPULATION_CONTRACT.md](DUNGEON_POPULATION_CONTRACT.md). LOC produces
checked source slots from effective layout bindings; WORLD grants the exact current
fresh visit. A string/ready session cannot authorize a new population occupant.

`_operations` now contains genuinely unfinished construction/cancellation only.
`_residents` and the actor/source indexes contain current identities, selected
immutable definitions, assigned level/maximum health and original inventory/loot
association. A settled resident is not a retained construction receipt. NPC health
rolls, gear requests/results, attempts and callback/phase trees end at publication;
CHAR candidate input, MOVE placement receipts and ITEM initial deliveries release
when consumed. Body/support commitment precedes possessions, so optional placement
exhaustion cannot strand granted items. The old 4,096 completed-operation guard and
NPC equipment-acknowledgment history are removed. Earlier retained-history examples
and native-unavailable statements above are historical within their original scope.

The current ordinary native format is `npc-native-v3`, with compact assigned-health
maxima. It validates complete unordered associations through current WORLD, CHAR,
MOVE, ITEM and corpse facts. It does not migrate old construction-history saves.
Unsupported genuinely unfinished work still blocks capture. The P1 execution
ledger records the exact focused coverage and remaining gates; this is not a new
acceptance of all enemy or location capabilities.
## Focused playtest follow-up, 2026-12-06

`sensory_roster` checks current resident bindings without building and discarding
full sensory dictionaries. `visual_roster` supplies detached current visual
bindings in one owner pass; point-query behavior remains available. AV preserves
stable actor order and rechecks bindings after resource/tree callback boundaries.
See [playtest evidence](evidence/PH-PLAYTEST-FEEDBACK-2026-12-06.md).

## Current runtime reads — 2026-12-11

**PH sensing follow-up, 2026-12-12.** In the stock roster scan a committed
resident can supply its own operation request after checking its current
session. A shadowing operation or different operation key still requires
the independently resolved request and scope. Actor, availability, phase,
content, requester slot and native admission checks remain live. This local
request reference ends with the iteration. The [sensing contract](NPC_SENSING_CONTRACT.md#ph-observer-preparation-2026-12-12)
also allows NPC and M2 to use the same detached observer facts within
one qualified batch. No positive admission survives that call.

Stock NPC optionally supplies `runtime_actor(session, actor)`: an owner-backed
read port for immutable sensory, locomotion, attack-profile, body and layout
bindings. Every acquisition checks current resident/operation identity,
availability/activation, defeat/banishment, DATA owner/ticket and actual requester
or native-scope admission. Resident request headers remain immutable after
publication; replacement changes their record identity. Unsupported phases and
custom compositions retain ordinary detached point-query dispatch.

NPC owns the current ports; sensing, movement and COMBAT borrow read-only views.
They do not supply pose, health, effects or mutation authority. Grant publication,
scope/CHAR replacement, defeat, banishment, resident closure and disposal retire
affected ports; a changed binding is retired before its next replacement read.
CORE's requester port reads the current grant directory and gate state, rather
than retaining an earlier successful admission. Existing callback/geometry fences
still end an operation's borrowed views. Ports never enter native SAVE and are
rebuilt from reconstructed current owners. See the
[implementation and focused evidence](evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).

## Required QUEST members in IMP-029

[QuestFoes](../../main_project/scripts/npc/quest_foes.gd) uses one scoped
construction slot per required member. LOC supplies a current marker, MOVE
checks the actual shape, and NPC compares ownership, body, pose, loot and
visit source before publishing. A replacement targets one random source.
Only the compared body may be excluded from placement checks. Keep its
resident custody until ordinary visit disposal. No corpse or defeat event
is generated for replacement.

A claimed actor cannot be banished through the ordinary unclaimed route.
MAGIC-026 excludes automatic language pacification during the claim.
Direct spell eligibility and actual combat still belong to their owners.

While construction itself is interrupted, retain the exact selected slot and
occupant with the unfinished NPC request. Only an explicit retry continues
its physical and equipment work. Prevent a competing fallback or abandonment
until that construction settles. Clear the association on rejection,
publication or session teardown.

An obstructed member keeps a logical requirement without an ambient retry
queue. Re-entry or an explicit owner change retries it. A living parked
actor keeps CHAR, gear and current loot. Reattach through MOVE without a
second roll. A defeated member retains the actual corpse and association.
Crossing with an outstanding quest corpse remains guarded pending Increment 3.
See [owner release and SAVE limits](../../main_project/scripts/quest/EXECUTION.md#resource-ownership-and-release).
