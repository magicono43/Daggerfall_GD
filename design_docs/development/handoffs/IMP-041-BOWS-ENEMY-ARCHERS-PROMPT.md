# Player bows and enemy archers — physical ranged combat

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Read root `AGENTS.md`
and use `.agents/skills/implement-increment/SKILL.md`. Use
`.agents/skills/trace-dfu-behavior/SKILL.md` for the focused bow/archer source trace,
and `.agents/skills/review-mod-support/SKILL.md` for the concluding review.
Follow EST timing, ownership/state lifetime, targeted verification, cleanup and
user-managed Git instructions. Leave changes uncommitted.

## Authorized assignment

The user requests **playable ranged combat with bows, arrows and enemies capable
of using bows**, followed by a **mod support review and repairs of issues found**.
Implement the physical-ranged contribution of IMP-041 through normal gameplay:
player bow lifecycle, ammunition, independent flight/physical impact/recovery,
enemy archer intent and presentation, and supported native save/load.

The user suggests arrows may share code with flying spell projectiles, while
explicitly leaving that engineering choice open. Assess actual reuse and choose
the smallest coherent integration. Do not assume a spell projectile is already
a qualified physical arrow.

Issuing this prompt in the receiving chat authorizes this implementation, needed
narrow supporting owner/data/UI work, proportionate targeted checks, and the
review/repairs. Preparation itself starts no implementation, runtime tests,
other agent/chat or acceptance. Continue through both player and enemy behavior;
metadata, a controlled firing API or a player-only bow is not the finish line.
Resolve routine engineering details within the approved contracts. Ask only about
a concrete material design conflict or essential unavailable dependency.

## Starting state and prerequisite evidence

Prepared **2026-12-10** against clean HEAD
`c3e0df77206482bc14de07abd2c1eb1cc0ec5e2f`. Recheck current Git state and interfaces
before editing; preserve subsequent user work. No game code was changed or runtime
qualification performed while preparing this prompt.

IMP-019/020 delivered physical combat, real opponents and associated acceptance
in their recorded scopes. Later work supplies ordinary dungeon populations,
flying bats, autonomous enemy spellcasting, actual spell flights/impacts, physical
MAGIC phase consumers and native reconstruction. The utility-spell increment
adds real temporary arrows and expiry through ITEM/TIME/COMBAT; it does not fire
them. These are delivered contributions, not whole-parent/milestone acceptance.

Read these focused authority/evidence roots and follow relevant links:

- [IMP-041](../tasks/IMP-041.md), its prerequisite tasks IMP-019/020/033/058 and
  their current delivery entries. IMP-041's planning READY and parent
  “Not dispatchable” are not a claim that every prerequisite is complete. This
  assignment explicitly brings forward the bounded physical-bow contribution
  using delivered providers; keep formal parent/joint gates open and implement
  narrowly missing interfaces instead of declaring the parents complete.
- Approved [COMBAT-007](../../design/systems/COMBAT/COMBAT-007.md),
  [COMBAT-008](../../design/systems/COMBAT/COMBAT-008.md),
  [COMBAT-009](../../design/systems/COMBAT/COMBAT-009.md),
  [COMBAT-017](../../design/systems/COMBAT/COMBAT-017.md) and
  [NPC-016](../../design/systems/NPC/NPC-016.md), plus their approval/interview
  decisions in [GAMEPLAY_DECISIONS.md](../../design/GAMEPLAY_DECISIONS.md).
  Read applicable COMBAT-001/002/004/010/011/013/015, RULE-012–016 and MOVE-021/027
  details where their owner boundaries are affected. Use approved GAD-02/06/09/11
  from [the architecture decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  not unapproved architecture-review proposals.
- [Physical settlement](../PHYSICAL_SETTLEMENT_CONTRACT.md),
  [numeric foundation](../PHYSICAL_NUMERIC_FOUNDATION.md),
  [combat/impact lifetime](../COMBAT_IMPACT_STATE_CONTRACT.md),
  [enemy commitment](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md),
  [enemy spellcasting](../ENEMY_SPELLCASTING_CONTRACT.md),
  [casting/delivery](../MAGIC_CASTING_PIPELINE_CONTRACT.md) and
  [first-person feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md).
- [NPC construction](../NPC_CONSTRUCTION_CONTRACT.md),
  [sensing](../NPC_SENSING_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md),
  [relevance](../NPC_RELEVANCE_CONTRACT.md),
  [population](../DUNGEON_POPULATION_CONTRACT.md) and
  [enemy presentation](../ENEMY_PRESENTATION_CONTRACT.md).
- [Corpse preparation](../CORPSE_PREPARATION_CONTRACT.md),
  [ordinary custody](../M2_CUSTODY_PERSISTENCE_CONTRACT.md),
  [native owners](../SAVE_NATIVE_OWNER_CONTRACT.md),
  [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md),
  [completion](../SAVE_COMPLETION_CONTRACT.md),
  [object/temporary-item contract](../MAGIC_OBJECT_UTILITY_CONTRACT.md) and
  [state lifetime](../STATE_LIFETIME_POLICY.md).
- Current implementation evidence:
  [enemy spellcasting/review](../evidence/ENEMY-SPELLCASTING-2026-12-09.md),
  [casting](../evidence/IMP-033-CASTING-2026-12-09.md),
  [player combat](../evidence/PH-15-C1-2026-12-04.md),
  [materials/review](../evidence/PH-15-C2-MOD-SUPPORT-REVIEW-2026-12-05.md),
  [utility spells/review](../evidence/MAGIC-OBJECTS-2026-12-10.md).
  Older blanket deferrals and controlled-provider evidence retain their dated
  scope; inspect actual later implementations before claiming a dependency absent.

## Concrete implementation entry points

Paths below are relative to `main_project/`:

| Concern | Existing implementation to inspect |
| --- | --- |
| Player source/readiness/timeline/cooldown | `scripts/combat/player_attacks.gd`, `captured_bow_recovery.gd`, `scripts/data/player_attacks.gd`, `content/combat/player_attacks.json` |
| Logical input, settings and current aim | `scripts/input/player_combat_input.gd`, `binding_configuration.gd`, actual stock settings consumer, `scripts/av/view_camera.gd` |
| Physical source/formulas/settlement | `scripts/combat/physical_settlement.gd`, `physical_numeric.gd`, `scripts/data/physical_combat.gd`, `content/combat/physical.json`, `scripts/rule/physical_hit.gd` |
| Swept actor/world collision and spell flight | `scripts/combat/magic_contact_world.gd`, `scripts/magic/casting.gd` |
| Enemy tactics, current observations, exclusivity | `scripts/npc/spellcasting.gd`, `scripts/data/npc_spellcasting.gd`, `scripts/combat/enemy_attacks.gd`, `scripts/npc/enemy_construction.gd` and their current sensing/movement callers |
| Possessions/ammo/equipment/expiry | `scripts/item/construction_owner.gd`, `collections.gd`, `equipment.gd`, `magic_utility.gd`, relevant ITEM native owners |
| Hands, missiles, enemy action art and cues | `scripts/av/first_person_visuals.gd`, `first_person_model.gd`, `spell_presentation.gd`, `enemy_visuals.gd`, `combat_feedback.gd`; their DATA profiles |
| Shell scheduling and real/native composition | `scripts/session/session_shell.gd`, `session_lifecycle.gd`, `native_local_provider.gd`; current SAVE participant registration |
| Real dungeon sources/loadouts | `content/scenarios/ph_geometry_layout.json`, `content/npc/dungeon_enemies.json`, `scripts/data/enemy_archetypes.gd`, `scripts/world/dungeon_population.gd` |

Current limitations confirmed during preparation:

- `player_attacks.admit()` rejects bow sources with `bow_not_delivered`.
  `captured_bow_recovery.gd` explicitly supplies only a controlled lifecycle
  primitive; it does not admit draws, spend ammo or launch arrows.
- The input path still recognizes melee gestures/repeat. Bow handling must keep
  current look available rather than inheriting melee gesture look reservations.
- `npc.spellcasting` currently chooses ranged/close/self spells and melee fallback;
  its DATA categories do not yet include a physical-bow route. Population capability
  validation also rejects bow equipment. Change actual affected validators and
  consumers together; do not just insert bow flags into content.
- `magic_contact_world` already supplies initial-overlap checks, sphere/world
  sweeps, analytic actor capsule contact, stable actor order and world-first ties.
  `casting` clips travel to remaining lifetime and retains a frozen unfinished
  impact. These are reuse candidates, not proof of all arrow collision policies.
- Physical settlement currently resolves melee through live source/actor inputs.
  Arrows require the approved captured-offense/current-defender exception, including
  when the original shooter or bow has gone. Copying a source ID alone is insufficient.

## Required playable behavior

### 1. Player bow lifecycle and presentation

Implement stock **press-to-fire**, optional **hold-and-release**, fresh logical
press per shot, no held auto-repeat/queued shot, minimum/full draw, deliberate
early release, held-draw Activate cancellation and configured full-draw timeout
(baseline10 eligible seconds). Activate cancellation consumes that input; it must
not also open a door, talk or cast. Context/focus/device loss is cancellation,
not a deliberate release. Apply COMBAT-007's distinct suspension/interruption
policies and keep current resolved look/aim available until actual release.

Capture attack-start mode/profile/cooldown; use current resolved camera aim at
release. Default draw adds no damage/speed bonus. Every admitted attack receives
its captured cooldown: after firing animation finishes, or immediately on cancel.
No-ammo start rejects without cooldown; loss at release cancels with cooldown and
without ammo/fatigue/practice. Baseline successful release pays11 internal fatigue
and +1 Archery/+1 Critical Strike; impact does not award them again. Preserve
drawn intent without ammo and hide/reveal the bow during recovery correctly.

Integrate actual first-person draw/fire/recovery art, visible flying arrows and
appropriate release/impact feedback through AV observers. Presentation cannot
commit shots. Expose bow mode through existing application settings, preserving
captured active-mode behavior and the session restriction on left-hand bow policy.
Resolve exact marker/tie ordering explicitly and pin source/profile evidence.

### 2. Ammunition, flight, physical impact and recovery

ITEM owns finite carried units, eligibility, custody and mutation. Check availability
at admission without reserving; reselect/revalidate at release. Exclude quest arrows;
summoned-first, shortest summoned lifetime, configured ordinary priority and stable
identity ties follow COMBAT-008. Preserve custom type/material/properties rather
than replacing every recovered arrow with a generic template. Support validated
custom ammo and the approved configurable volley extension with distinct per-arrow
identity; baseline is one arrow. A small explicit multishot mod must conserve units,
one attack fatigue/cooldown and practice per successfully released ammunition-bearing
arrow, including partial technical recovery.

Prepare required projectile resources before consumption and define exact owner
commitment/recovery. A lost acknowledgement cannot consume another unit, pay again,
emit another arrow or replay the volley. Keep only genuinely unfinished work.

Capture full required offensive inputs/source/payload at release; read the actual
contacted defender's current defenses at impact. Use shared physical RULE/COMBAT,
CHAR intake, qualified MAGIC phases, ITEM condition, reaction and death owners.
Do not route arrows through spell resistance/payment or create a second damage
formula. Source loss does not recall flight; source-specific mutation addresses
only the original identity and has an explicit absent-source outcome.

Stock flight is straight, gravity-free, nonhoming,35 reference units/eligible second
for8 eligible seconds, after checking current native scale. Summoned arrows use
their captured projectile lifetime after release, independent of former inventory
expiry, and remain nonrecoverable. Validate origin-to-visual-offset clearance,
initial overlaps and the whole lifetime-clipped traveled segment. First eligible
blocker stops flight even on miss/zero damage; solid world wins effective ties,
then stable identity. Ignore shooter colliders and ordinary projectiles; other
actors and effective closed-door/world solids can intercept. Define contact/expiry
ties and moving-geometry observation explicitly. Unready collision is not empty space.

Actual valid living combat-actor contact recovers at most one matching nonsummoned
arrow even on miss/zero damage. Handle lethal contact into the correct corpse
exactly once through real custody/death ordering. Summoned, scenery, existing-corpse
and expiry contacts lose the arrow by default; do not invent world pickups. Missing
eligible receiving custody and technical transfer failure remain distinct.
Preserve spent payload properties and never duplicate poison/charges on recovery.

### 3. Enemy archers in ordinary play

Inventory source-backed bow capabilities among the currently delivered dungeon
archetypes. Enable the preserved fixed PH archer and qualified bow use by current
bow-capable archetypes, including the Thief's explicitly pending ranged capability.
Provide real bow/ammo loadouts, appropriate ranged action media and finite DATA
quantities with provenance. Do not needlessly add every otherwise unsupported
classic enemy to deliver this contribution.

The fixed archer declaration is
`content/scenarios/ph_geometry_layout.json`, **placement-00001 / record-00005**,
source **S0000999.RDB/record-00005**, currently `selection.kind=excluded`,
`selection.id=classic-archer`, pending `ranged`. Preserve original identity,
transform, parameters and guarded source provenance; enable through normal
publication/population rather than a second debug spawn. Current Thief metadata
lives in `content/npc/dungeon_enemies.json`. Recheck effective definitions, actual
career/body/visual bindings and loadout compatibility; do not infer gameplay from art.

Use **one NPC tactical opportunity/action owner** across bows, MAGIC and melee.
Stock NPC-016 prefers a viable bow, then viable ranged spells, then eligible
close/self/melee/reposition policy. Selected failed start odds do not try another
route in that opportunity. Retain real existing caster utility and movement.
Do not independently admit a bow and spell or import the player bow cooldown,
fatigue or practice into NPCs.

Stock bow opportunity is exactly **1/32 per62.5ms** of otherwise eligible time
(spell remains1/40), with strict **6<distance<51.2**, fresh accepted visual
observation and yaw<22.5°. No catch-up bursts or debt from sleeping relevance
bands. Preserve retained target/timing; recheck own ammo, geometry and intended
target at release without retargeting. Use current target geometry and supported
bounded Enhanced AI lead. Visible allies block tactical selection/release; an
ally moving into an already released arrow can be hit by actual contact.
No direct universal hostility/target-switch mutation belongs in damage delivery.
Existing NPC/LAW/QUEST owners decide qualified consequences from truthful attribution.

When finite ammo ends, use the declared viable spell/melee/reposition fallback.
Loading or rebuilding eligibility must not replenish ammo. Generated/unlimited
supply, if exposed, needs an explicit qualified policy and provenance; default
NPC archery is finite own-inventory supply.

### 4. Reuse, lifetime and native integration

Inspect spell geometry, flight stepping, presentation and NPC aiming before choosing
reuse. Prefer narrowly shared mechanics or an explicit physical adapter where
semantics match; retain separate authoritative COMBAT and MAGIC payload owners.
Do not duplicate an entire projectile engine, force physical arrows into spell
receiver tickets, or refactor unrelated MAGIC families merely to generalize names.
Document what was shared, what remains distinct and why. If shared startup/query
paths change, assess cost in the complete composition at actual encounter volume;
avoid per-projectile whole-catalog copies or repeated roster graph construction.

Give each record its owner, purpose, required consumers and release condition.
Flights, current cooldown/cadence and recovered possessions are useful current
facts; exact assigned release/impact work lasts only until its consumers finish.
No session-long shot/dedup/roll history or permanent acknowledgements. Scope
retirement releases transient guards and cannot affect a replacement scope.

Native SAVE must preserve **in-flight arrows in the saved location**, captured
offense/payload/remaining lifetime and required supported unfinished work. Restore
world/actor/collision context before resuming, without release/cost/practice replay,
fresh rolls, duplicate recovery or load-time motion. Cancel unfinished player/enemy
draw/wind-up according to their approved load policies; preserve applicable player
captured cooldown and NPC cadence. Require fresh input/AI opportunity afterward.
Gating a truly unfinished technical release/impact until coherent is permitted;
blanket rejection of all airborne-arrow saves does not satisfy COMBAT-009.
Same-location rebase preserves flight; different-location exit discards remaining
flight without refund/recovery while preserving already committed consequences.
Use actual supported location/native boundaries and label unavailable broader
providers honestly. Do not add old-save migrations or revive receipt histories.

## Focused verification

Create/extend maintained scoped fixtures and launchers using current interfaces.
Existing examples are `main_project/tools/verify_enemy_spellcasting.ps1`
(`-Mode headless|rendered`, `-Stage basic|retry|boundaries|native|mod-review`, among
other declared stages), `verify_ph_combat.ps1` and `verify_magic_objects.ps1`.
Inspect their current parameter sets; these examples are not an instruction to
run every course or invent a nonexistent ranged command.

Use independent headless and rendered commands for this contribution, with actual
production input/owners, disposable storage, controlled seed/time and exact input
identities. Keep selection queries pure. A controlled encounter can isolate
interception/retry; also demonstrate ordinary **Explore Privateer's Hold** player
bow use and the actual preserved archer population source.

Cover the following focused acceptance cases, batching compatible assertions:

1. Both input modes, quick deliberate release, held cancellation/timeout, fresh
   input after recovery/context/load, aim changes before release, no-ammo at start
   versus release, captured cooldown and truthful stock settings application.
2. Last-arrow use, quest/summoned ordering and expiry, custom ammo, small volley,
   partial release/recovery and duplicate callbacks without extra costs/practice.
3. Near-wall/initial-overlap and thin-wall/high-speed sweep, nearer solid before
   actor, stable ties, effective door blocking, first-stop miss/zero and actual
   interceptor rather than original target. Pin relevant moving-body/geometry order.
4. Shooter death/bow swap/removal and later buffs cannot rewrite an airborne shot;
   defender changes before impact do apply. Original missing-source mutation
   cannot affect a replacement actor/bow. Real corpse recovery conserves one unit.
5. Actual archer finite supply, bow/spell/melee exclusivity, no-ammo fallback,
   exact opportunity behavior, retained-target release cancellation and ally
   obstruction/interception. Preserve a representative existing spellcaster path
   if shared tactical/geometry behavior changes.
6. Stock save/load and separate-process cold restoration with an incoming arrow,
   remaining flight/cooldown/cadence, no re-release/payment/recovery; stale scope
   callbacks reject. Check actual reconstruction, not unchanged outgoing readiness.
7. Rendered hands/arrow/enemy ranged action, feedback and normal control/settings
   flow. If preferences change, test actual stock handler through its owner,
   application rejection/save failure and fresh-process persistence separately.

## Concluding mod support review and repairs

**After implementation, perform the requested focused mod support review and fix
issues found.** Trace definitions → validation → package/loose precedence → atomic
publication/content lock → actual input/NPC/ITEM/projectile/physical/native consumers.
Exercise a valid mechanically/visually different override and representative invalid
references/ranges/unsupported policies. Include stable-ID reorder/addition, custom
ammo/volley conservation, tactics/loadout/cadence, expiry and source compatibility.
Verify invalid publication leaves no partial catalog and does not silently substitute
stock. Add maintained coverage at boundaries that missed a defect and recheck repaired
behavior. Distinguish data-tunable supported mechanics from arbitrary new executable
providers. Do not advertise unimplemented piercing/homing/world-pickup/artifact adapters.
Report the review under its own heading with concrete findings, repairs and evidence.

This authorizes proportionate checks of the implemented behavior and directly
affected callers. **Comprehensive feature/project checkpoints, broad regression,
stress/performance/platform/corpus sweeps and Windows debug/release exports remain
deferred, awaiting explicit user instruction and authorization.** Do not turn the
above cases into unrelated catalog/configuration matrices. Reuse prior evidence
only with a documented freshness assessment; never count an unavailable gate as pass.

## Scope limits and completion evidence

No crossbows, thrown weapons, firearms, siege systems, arbitrary new classic enemy
families, broad AI/renderer rewrite, full LAW/QUEST/civilian/guard delivery, full
artifact/enchantment source framework or automatic world arrow pickups. Advanced
flight/contact mods require real qualified providers rather than permissive flags.
Unsupported required recipients/adapters must be explicit, not given silent damage
or recovery fallbacks. This scope completes no parent IMP, full PH row or milestone.

Record a focused DFU trace using the read-only snapshot
`reference_material/daggerfall-unity-1.1.1-cve-2025/`: relevant
`Assets/Scripts/Game/{WeaponManager,FPSWeapon,DaggerfallMissile,EnemyAttack,EnemyMotor}.cs`,
`Assets/Scripts/Utility/{WeaponBasics,EnemyBasics}.cs` and
`Assets/Prefabs/Missiles/ArrowMissile.prefab`. Record values, timing/markers,
capability/loadout/media choices, source/license/provenance and intentional native
differences. PROJECT-DATA-D01 permits sensible DFU/project baseline tuning; exact
vanilla numbers and bug parity are not goals. Keep all reference/base/external
classic inputs read-only and all baseline choices replaceable.

Update IMP-041 execution evidence, affected owner/SAVE contracts and prerequisite
links, plus PH/dependency/backlog/readiness records only where status actually
changes. Preserve approval history and deferred-check ledger. State implemented,
targeted-verified, source-inspected, unavailable and user-accepted scopes separately.
Provide a short human playtest route for player bows and the actual archer encounter,
changed files, exact checks/source identities, review findings/fixes and remaining
integration limits. Follow `RUN_ARTIFACT_CLEANUP.md`: preserve compact reports,
unique inputs and reviewed captures, remove understood inactive reproducible outputs,
protect active/unrelated roots, and record cleanup. No commits or pushes.
