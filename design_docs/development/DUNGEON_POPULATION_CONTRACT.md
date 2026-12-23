# Reusable dungeon population — PH-07/08

**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
The ordinary loadout map includes the human class careers, Orc,
Orc Sergeant and Centaur. The Assassin's coating policy has a separate
level and chance. Character and ITEM construction still decide what
was equipped and whether the weapon can carry a coating. Zombie and
submerged Zombie share a physical model. See the
[creature guide](../../main_project/content/npc/README.md#creature-strikes-and-the-seducer).

**[Generated roster](evidence/M3-DUNGEON-MECHANICS-2026-12-23.md), 2026-12-23.**
For generated visits the winning dungeon rules map 60 fixed mobile IDs and
select the dry population profile or separate type 19 underwater table.
The latter applies below the source water plane. The marker's original
binding, scope, flag, provenance and ordered candidates remain required.
A swimmer requires a compatible aquatic body and movement policy, a supported
volume and actual capsule clearance on placement, movement and restore.
A dry actor cannot use the submerged placement rule. Existing assignment,
unavailable-marker, current visit and replacement rules retain their owners.
See the [content guide](../../main_project/content/npc/README.md).

**[PH-14 / PH-27 special loot](evidence/PH-SPECIAL-LOOT-2026-12-20.md), 2026-12-20.** The shared O
and U tables now have separate Rogue and Nightblade profiles for the
different map chances. All nine profiles resolve complete matrices and
three stages for keyed mobiles through the existing loadouts, including
alternate and rest selection. No-key creatures remain unchanged. See the
[mobile table](../../main_project/content/items/LOOT_PROVENANCE.md).

**2026-12-20 loot follow-up.** Resolved loadouts declare an explicit
construction body and use player, enemy or fixed quality. Direct candidates,
including ordered additions, must fit that body before publication.
For [player armor and clothing pools](LOOT_ASSIGNMENT_CONTRACT.md#player-armor-and-clothing-selection-2026-12-20)
each candidate must fit its mapped player body. All nine stock dungeon
loot profiles use the armor mapping for AM, including Skeleton and Imp
with zero AM chance. Orc and Skeleton use the clothing mapping for CL.
The nine profiles also bind the [player weapon pool](LOOT_ASSIGNMENT_CONTRACT.md#player-weapon-selection-2026-12-20)
for WP. Random bows and melee weapons use the player's gender for
stock artwork. The authored iron bow and ammunition supplies keep
their separate loadout settings. The Imp still has zero WP chance.
Corpse preparation transfers the items generated at spawn.
The [ordinary profiles](../../main_project/content/items/LOOT_PROVENANCE.md)
retain all equipment, ammunition and separate coin rules. Orc A and Skeleton H
now include CL at 4% and 2% respectively. The WP pool includes arrows.
Population selection, actor setup and combat policy remain unchanged.
The [human retrieval fixture](evidence/PH-HUMAN-RETRIEVAL-2026-12-20.md)
compares the living inventory at death to the actual ready corpse.

## Opening assignments, 2026-12-19

The [selection preference](evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md)
supersedes earlier single-policy openings. PH has 25 fixed actors and 17
dry random markers. The stock `ground-melee-baseline` in
`caster_population.json` supports both DFU level 1 HumanStronghold policies.

* **Off by default** uses the [classic slots](evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md)
  for dungeon LocationId 50050. Flags 1–6 select Rogue, Rat, Rogue, Archer,
  Rat and Grizzly Bear respectively across all blocks.
* **Alternate Random Enemy Selection** enables [independent rolls](evidence/PH-RANDOM-SPAWNS-2026-12-19.md)
  with equal weights for Warrior, Rogue, Rat, Grizzly Bear, Archer and Nightblade.

Startup owns the boolean `npc/alternate_random_enemy_selection`. WORLD
accepts the preference for fresh visits and rejects edits while population
delivery is pending. Retiring a visit keeps the preference. Changing it
does not modify residents or draw randomness. No new roll is due on
inspection or restore. No choice is persisted in the save as a user option.
[PH-07 / PH-21 returns](evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md) now use
the earned level on the next successful entry. Water remains open.
The [ambient table](REST_ACTIVITY_CONTRACT.md#modding-encounters) now covers
all 20 dry positions independently. An ambient actor retains its visit,
layout, stable identity, assigned level, MOVE pose and surviving possessions.
The active locked table must still contain the actor at restore. Never
redraw the current player's window to validate an earlier arrival.
The [cold checks](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md) cover equipped
Spellsword and airborne Wraith. The same PH-21 visit retirement rules apply.

## New dry visits, 2026-12-21

The 25 fixed bindings remain unchanged. The 17 dry markers use a separate
copy of the 20 ordered HumanStronghold positions, including repetitions.
At covered return preparation WORLD captures the current CHAR level for
both appearance qualification and assignment. The pending level ends with
cancellation or handoff. Fresh Explore uses the approved level-one scenario
and captures the actual CHAR context on entry. LOC retains the complete
distinct reachable set for each source. WORLD checks every archetype and
body and requests AV textures for the union of possible positions at this
level across both settings. Legacy profiles still prepare their full pool.

* Classic starts a local DFRandom sequence from the DATA dungeon LocationId.
  Generate slots 0 through 255 including unused zero. For each slot draw
  1–100 then a position, both inclusive. Above 95 through level 5 use
  [0,L+2]. Otherwise above 80 use [0,L+1]. Otherwise use [L−3,L+3].
  A negative lower endpoint replaces both endpoints with [0,5]. An upper
  endpoint above 19 replaces both with [14,19]. Reuse the result across
  blocks, indexed by the actual positive marker flag. Only a zero flag
  spends a bounded session draw for index 1–6.
* Alternate draws once per source in placement ID then record ID order.
  B truncates 20 × clamp(L / 20.0, 0, 1). Use positions max(0,B−4)
  through min(19,B+4) inclusive. Keep repeated positions and ignore every
  flag. Use the current `npc-population` stream shared with ambient work.
  No table draw or preparation occurs during ordinary frames.
* WORLD's resolved profile cache and local columns live only for one
  initialize or validate call. NPC uses the captured generation level,
  with authored monster levels preserved. On return the NPC spell owner
  installs actual grants and zero-phase cadence before announcement.
  A failed candidate releases both along with the unpublished residents.
  The existing reservation, including any selected but undelivered type,
  is the only outstanding decision holder. A different accepted preference
  or level supersedes it. Never serialize a column, random state or receipt.
  Both active and departed profiles bind the durable winner, original
  generation level and branch. Validate each seeded slot locally and each
  independent choice by membership, without using today's level or option.

In `npc.archetypes:catalog`, a `population` record accepts one of three
forms for its entire `candidates` array.

* Exactly 20 archetype IDs in order require `source`. This gives the
  independent level window. `classic_candidates: {"location_id":50050}`
  supplies the classic branch with an unsigned 16-bit dungeon ID.
  Only ordered profiles support a seed. An explicit six-flag array can
  instead replace the default branch. Legacy arrays take 1–32 entries.

* Existing `{archetype, weight}` candidates retain positive weights,
  unique types and `source` or `classic-flags` correlation. The first
  occurrence of a correlated index draws the encounter for that index.
  Independent sources ignore flags for selection and persist index −1.
  They neither draw fallback indices nor look up earlier assignments.
* `{archetype, flag}` candidates require `classic-flags` and distinct
  integer flags from 1 through 255. Types may repeat. Order has no
  meaning for lookup. Every enabled source needs its positive binding.
  For a source with zero flags all six indices 1 through 6 must resolve.
  Only zero draws a fallback index from `npc-population`. Positive mapped
  flags need no RNG lease. Missing, mixed and duplicate bindings reject.
  A v1 patch supplying a flag array without a correlation field selects
  `classic-flags` and owns both fields for provenance. An explicit
  `source` plus flag array is invalid. Weights alone inherit the current
  correlation. All candidates require compatible references even when unused.

An optional `classic_candidates` array on a weighted or ordered `source`
pool maps six flags exactly once to members of the full pool. Absent or
empty means the primary policy always applies. An ordered replacement
inherits a seed only. Replacing the legacy candidates or correlation
clears inherited classic bindings unless explicitly supplied. A correlation
patch alone against an ordered profile restores the level-independent
opening pool, combining repeats among the first six positions as weights.
Patching provenance alone preserves both modes. See the
[author examples](../../main_project/content/npc/README.md).

DATA validates the profile and enabled layout coverage. LOC prepares
reachable types per source. WORLD binds the resolved index before NPC
construction and retains the current assignment for visit and restore.
Transient choice work ends on delivery. For a switchable pool the profile
guard binds the resolved record, captured level and selected correlation. Restore infers
the policy from index −1 or the positive flag and verifies the guard,
consistent policy across the visit, allowed type, flag binding and actor.
The current preference never enters validation or LOC closure. There is no durable
table, secondary actor registry, new save schema or content migration.
Changing resolved content can invalidate old saves. See the
[mod example](../../main_project/content/npc/README.md).

## P2 innate flight extension, 2026-12-07

**Native profile portability repair:** WORLD's current random-profile guard uses
DATA's `DefinitionRegistry.persistence_record` projection: resolved identity,
value and provider/file/version field precedence/contributors. Absolute package
roots and per-publication omission tokens remain diagnostic data and do not enter
durable compatibility. The same policy already governs ITEM source compatibility.
Changing a provider/version, field source or resolved policy still rejects. This
fixes identical installed content restored under another isolated root; it does
not relax source guards or reroll selection. Earlier guards computed from whole
diagnostic records are intentionally incompatible; no migration is supplied.

The issued [P2 assignment](handoffs/PH-07-P2-FLYING-BATS-PROMPT.md) extends the
same owners to dry, noncasting flying/melee candidates. Publication requires
body locomotion and movement mode to agree, including a complete bounded flight
policy. The complete fixed/random candidate closure still rejects unsupported
media, casting, equipment/effects or loot providers without filtering/reroll.

Six original placement-00001 bat records (00003, 00006, 00103, 00111, 00116,
00298) select `dungeon-bat`, retaining their guards, transforms and required
policy. The fresh inventory becomes 21 fixed +17 random =38 residents and four
explicit imp/archer exclusions. These are effective inventory observations,
not owner constants. `ground-melee-baseline` keeps rat/thief/orc weights 4/3/2.
The focused installed example uses a separate explicit bat random profile and
two placements of an original block; it does not broaden the stock table.

`support.flying_centre_y` is an optional -2..2 m source-height interpretation,
default zero, used only for a selected flying body. A flying source's marker
specifies capsule centre plus that declared Y offset; ground sources retain
their existing vertical support policy. The six stock bats explicitly use zero.
Full body, dry loaded bounds, real geometry and current/staged player/NPC
occupancy remain required. There is no ground-support requirement for air and
no unbounded or lateral fallback. Authored alternatives sweep the full capsule.
See [the source trace](evidence/PH-07-P2-DFU-TRACE-2026-12-07.md) for the explicit
Unity-controller centre difference and external-data provenance.

The body/pose, source, vitals, sensing, cooldown, inventory and death facts keep
the owners and release conditions below. Full-height clear flight supports
current-state native continuation; transient flight routes rebuild against
loaded collision. Reduced temporary shapes and unsupported unfinished work
retain their explicit SAVE rejection. No parent/PH/milestone acceptance follows.
Earlier P1 counts and ground-only descriptions below record that delivery.

The issued [P1 assignment](handoffs/PH-07-P1-REUSABLE-DUNGEON-ENEMIES-PROMPT.md)
authorizes ordinary ground/melee population, its real doors/custody/native links,
focused mod review and targeted verification. Execution results are recorded in
the P1 evidence; this contract does not claim parent or milestone acceptance.

## Definitions and source identity

`layout.inputs` layout `data.population` declares `dungeon-population-v1`, the
explicit `ordinary-unclaimed-only-v1` claims boundary, dungeon type and complete
source inventory. Each source specifies placement, record, fixed/random role,
enabled/required policy, original block/pose/payload/parameter guards, selection,
bounded vertical support, explicit marker-local alternatives and provenance.
Disabled sources and capability exclusions retain distinct visit dispositions.
An excluded declaration retains original type and pending capability names.
Every effective enemy marker in a population-enabled layout needs a declaration;
unknown action and exceptional-axis metadata retain their existing owners.

LOC checks effective bindings and composes transforms. Source identity is the
digest of originating layout identity, placed-block ID, local record and role.
Content revision, position, selected type, visit and allocated actor IDs are
separate. Repeated blocks and different layouts therefore remain distinct.
Compatibility guards cover the source declaration and composed placement.

The existing `npc.archetypes:catalog` owns `population` profiles, with explicit
ordered, weighted or flag-mapped candidates, dungeon type and correlation.
The complete selected candidate closure must publish supported dry
archetypes with real body, physical, art, corpse and ITEM references. Unsupported
providers cannot cause filtering, substitution or selection retry.

The historical P1 baseline used **15 fixed ground/melee sources**, **10 explicit capability
exclusions**, and **17 random sources**. These are pinned inventory observations,
not owner constants. `ground-melee-baseline` then used rat/thief/orc weights **4/3/2**.
All four enabled species, including fixed skeletal warriors, use their own
definitions. This is an intentional project profile; it does not implement the
full source HumanStronghold table. Thief ranged attacks, rat disease and special
loot remain documented unavailable capabilities, rather than successful effects.

Installed packages and captured loose overrides use ordinary deterministic
add/replace/patch publication, originating identity, full reference validation,
atomic menu publication and run-long content locking. Layout patches replace
their complete nested `data` object under the existing adapter contract.

## Visit, construction and current state

WORLD owns the original authorized visit and its population assignment component.
Only a current CORE ticket for fresh entry or covered return admits population.
Arbitrary generation
strings, queries, frames, level changes, block/scene rebinding and native load do
not authorize a new visit. Nonempty quest/ownership claims reject this bounded
ordinary composition; there is no successful empty QUEST claims provider.

`npc-population` is the stream for marker selection and ambient encounters.
Health setup uses `npc-generation`. Ordinary possessions use ITEM's `loot`.
Existing derivation and
purpose vectors remain unchanged. Capture player level, location, dungeon type,
original flags and environmental/source binding before setup. Only `classic-flags`
shares assigned types by positive index and draws a fallback index in
1..6 for zero. Stock PH has positive flags only. Default selection spends
zero logical draws and alternate selection spends 17 starting at the current
position, including any earlier rest encounters.

NPC receives exact scoped source grants from CORE, constructs each selected actor
through CHAR/ITEM/MOVE, and publishes availability only after commitment. MOVE
grounds the selected full capsule vertically, checks support/normal/environment,
clearance and both physics and staged occupancy, and rechecks at final admission.
Explicit local alternatives retain the selected type and cannot cross an
intervening solid. Required exhaustion fails entry; optional exhaustion retains
an absent fact. Actor setup is never rerolled to fit a slot.

Imported distance indices remain original source metadata. The loaded five-block
composition keeps assigned bodies resident; availability/activation occurs once,
and these authored slots do not use an ambient foe cap. The separately authorized
[relevance scheduler](NPC_RELEVANCE_CONTRACT.md) consumes the original index through
replaceable DATA bands to select costly sensing, movement and COMBAT work. Distant
sight, useful pursuit and unfinished owner obligations remain eligible. Crossing
a band does not despawn or reset a body, health, gear, memory or cooldown.
This implements the residency/thinking separation recommended by the
[DFU comparison](evidence/PH-NPC-ACTIVATION-DFU-COMPARISON-2026-12-06.md), with
explicit project cadence, mod opt-outs and native continuation.

| Record / owner | Purpose and consumers | Release |
| --- | --- | --- |
| DATA definitions, LOC source bindings/guards | Resolve source and compatibility for WORLD/NPC/MOVE/SAVE/diagnostics | Content/layout retirement; rebuild from locked definitions on load |
| WORLD captured population context, type/absence/exclusion and source-to-actor link | Preserve current visit and prevent reroll/respawn; CHAR/NPC/MOVE/ITEM/AV/SAVE | Explicit later visit reset/retirement through owners |
| NPC current resident/source identity, assigned level/maximum, original inventory | Behavior, defeat/corpse association and native linking | Actor/visit retirement; defeat remains a current association |
| CHAR vitals/stats, MOVE current body/pose, ITEM gear/custody, NPC memory/COMBAT cooldown | Actual current gameplay | Respective owners expire or retire the fact |
| WORLD selection work, NPC health rolls/setup, CHAR unpublished candidate, MOVE placement receipt, ITEM construction/delivery work | Finish the exact admitted construction and required acknowledgments | Complete delivery or settled cancellation; no completed request/roll/phase history |
| Defeat/corpse identity and actual ITEM contents | Current visit defeat/retrieval and protected obligations | Later owner-authorized disposition; acquisition preserves player possessions |
| Scoped requester tickets, callback/AV/interaction handles | Current runtime incarnation | Rebuild on load/rebinding; stale requests reject |

## Native boundary and later reset

NPC native v3 contains current resident/source/setup facts and defeat associations.
Assigned health is a maximum, without completed roll arrays. Unsupported unfinished
construction/cancellation rejects saving. WORLD's current population component
contains original context and every required source disposition. CHAR/ITEM/MOVE,
sensing, COMBAT and corpse providers retain their own current state.

MOVE also rejects native capture while an NPC is using temporary reduced doorway
clearance. Its full-height shape must settle first; this contribution does not
certify restoring that temporary shape. A refused save retains the live session
and reports the pending physical boundary. Player crouched native poses retain
their existing supported current-shape behavior.

Validation requires complete unordered source/actor associations, original selected
profiles/guards, unique actor ownership, exact CHAR setup and defeat, actual body,
original inventory/loot and corpse custody links. Count-only or first-entry checks
do not establish compatibility. Preflight failure preserves the outgoing session;
later geometry/placement failure follows CORE's post-replacement recovery.

Native hydration calls no construction, selection, item grant, death, activation
or acquisition path. It restores original living/dead IDs, current poses/vitals,
gear, and untouched/partial/depleted corpse contents. No old-save migration is
provided. Loading inside and menu/title presentation do not reset a visit.

## Bounded departure and return

[PH-21](evidence/PH-21-CROSSING.md) adds one inactive dungeon disposition
for the current site. WORLD holds source selections and NPC's settled claims
on current inventory, remains and absence. At committed departure NPC, CHAR,
MOVE and encounter owners retire live actors, rest encounters and transient
reads. ITEM retains actual contents. No actor can be interacted with or
simulated outside. Loading outdoors restores the pending facts with no
resident roster. A successful return replaces the disposition with fresh
assignments using the current player level and resolved selection option.
Operations are scoped to the visit and stable source. Actor and possession
identities advance monotonically, including failed allocations. No crossing
grants a kill, advancement, pickup or starting kit.

The [covered return](evidence/PH-21-RETURN-BATCHES-2026-12-21.md) keeps one ordered
source cursor and its resolved policies under the visit ticket. Only the
crossing can resume this work. It yields between whole sources while the
screen stays covered and gameplay, time and SAVE remain suspended. Changing
batch boundaries cannot change source order, repeated-flag correlation,
optional absence, actor allocation or callback order within an actor. After
the last pause recheck placement and register the prepared actors in source
order, including spell grants, before treasure and publication. Retire the
cursor and private owner state on refusal or completion. Fresh starts and
native hydration do not use the cursor.

The covered return isolates the three construction streams in private
branches. Advance live positions only on success. After partial assignment
WORLD retains just the pending source choices, absence, initially empty
facts, cosmetic variants and [coating decisions](evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).
The latter bind policy and effect or miss by marker. They never retain
provisional possession IDs. NPC finishes delivery before each source pause.
The retry has exclusive use of those stream
positions. Refuse capture until the pending assignment settles. Validate
the selections before committing, then release the reservation. A changed
level or resolved policy starts different work. Session retirement releases
every reservation. No generator state enters native SAVE. Before any selection
a settled exterior remains saveable. Loading starts fresh streams under
RULE-003-D04 while keeping committed dormant facts intact.

Required claims without a real participant refuse the transition before
disposition. The actual QUEST assignment, death and recoverable-item joint
gate remains open. General multi-site residency and teleport are separate work.


## Review and definition example

The [DFU trace](evidence/PH-07-P1-DFU-TRACE-2026-12-06.md) records source policies,
selected mechanics, intentional differences, licensing and inspected hashes.
`main_project/tests/fixtures/population_two_blocks.json` is a real installed-package
example in namespace `packs/population.review`, using two placements of the same
border block and independent source identities. Its first review landing explicitly
disables only the coincident source; five required enemies remain. There is no
claim that these two separated rooms have a connecting traversal route. An add
contribution must use its manifest's originating package namespace; patches keep
original identities. The maintained mod fixture also demonstrates source enable/
required policy, fixed type, profile/weights and independent body/art/loadout
changes through installed then captured-loose precedence, with publication locking.

The ordinary relationship service declares its player target domain and still
admits actual retaliation targets. Other relationship providers retain full-roster
evaluation. Last-frame `session_shell.update_costs` is an O(1) diagnostic projection,
overwritten per frame and never saved. It does not retain an action history.
