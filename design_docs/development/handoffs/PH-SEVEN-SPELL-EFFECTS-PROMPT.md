# Privateer’s Hold — seven missing spell effects

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
When given this prompt, **implement and verify Climbing, Jumping, Disintegrate,
Shadow (Normal), Shadow (True), Comprehend Languages and Spell Resistance**.
Make each playable through the ordinary Explore Privateer’s Hold spellbook.
Measure and improve performance where warranted. Finish with a mod support
review, fix issues found within scope and recheck the fixes.

**Exclude MageLight. Leave Light unchanged.** The user may redesign Light
later. Leave general spell catalogue polish, unrelated NPC work, the Spell
Maker interface, PH-21 and milestone qualification for separate assignments.
A fresh play session is fine. Preserve existing user work and leave changes
uncommitted.

## Starting point

Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI fidelity,
verification and cleanup, and use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Recheck Git status and callers. At preparation (`9914c10`), ordinary casting,
timed effects, movement formulas, concealment, absorption and reflection
exist. Their earlier tests do not establish support for these seven effects.
Start with the relevant delivery entries in [IMP-033](../tasks/IMP-033.md),
[IMP-034](../tasks/IMP-034.md), [IMP-058](../tasks/IMP-058.md),
[IMP-040](../tasks/IMP-040.md) and [IMP-064](../tasks/IMP-064.md).
Use the [magic audit](../evidence/PH-MAGIC-SYSTEM-AUDIT-2026-12-16.md)
for the existing routes and the [later changes](../evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md)
for current behavior. Preserve the physical book, casting while climbing
or paralyzed, and the latest Open and Lock behavior.

Follow the [approved decisions](../../design/GAMEPLAY_DECISIONS.md) and
[architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
Trace the pinned read-only [DFU effects](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/)
and their callers, especially `EntityEffectManager.cs`, `EnemySenses.cs`,
and the movement, health and spellbook consumers. Compare targeting, elements,
costs, chance, duration, recasts, descriptions and feedback. Record provenance
and intentional differences. Approved project rules take precedence. If a
material gameplay decision is genuinely unresolved, identify the exact
conflict and continue independent work.

## Deliver the effects through their real consumers

Paths beginning `scripts/`, `content/` and `tools/` below are under
`main_project/`. Follow [definitions and selection](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md),
[casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md), [timed effects](../MAGIC_TIMED_EFFECTS_CONTRACT.md)
and [presentation](../MAGIC_SPELL_PRESENTATION_CONTRACT.md). Trace
`scripts/magic/{definitions,spellbook,casting,health_effects,timed_effects,timed_native}.gd`.
Publish replaceable effects, cost/model data and castable examples through
[the existing magic content](../../../main_project/content/magic/README.md)
and [PH loadout](../../../main_project/content/scenarios/ph_geometry.json).
Prefer existing canonical spell records where available. Label any new
playtest recipes and document how to change them. Preserve existing IDs,
grants and ordering. Keep PH-specific choices out of shared mechanics.
The key pairs below are DFU type/subtype bytes. Use the importer’s conventions.

### Climbing and Jumping

Trace `Alteration/Climbing.cs` (28/255) and `Jumping.cs` (27/255).
Follow [MAGIC-023](../../design/systems/MAGIC/MAGIC-023.md) and
[traversal](../MAGIC_TRAVERSAL_RECALL_CONTRACT.md). Trace `scripts/magic/traversal.gd`
through `scripts/char/actor_state.gd` and `scripts/session/native_local_motion.gd`,
where current paths supply `enhanced: false`. Connect separate live capabilities
to `scripts/move/climbing.gd` and `ground_coordinator.gd`.

* Check climb success calculations and speed on the same climbable wall
  before, during and after the buff. Default enhanced speed doubles standing
  Walk/3 subject to MOVE limits. Verify casting and expiry on the wall.
* Verify Jumping contributes E = 0.6 at takeoff. Compare actual takeoff and
  apex, expire midair and check the next jump. Preserve the original impulse,
  collision, fall handling and Slow Fall restrictions. Neither effect should
  amplify itself on recast or activate the other.

### Disintegrate

Trace `Destruction/Disintegrate.cs` (5/255), [effect admission](../../design/systems/MAGIC/MAGIC-006.md),
[saving throws](../../design/systems/RULE/RULE-017.md) and
[immediate health](../MAGIC_IMMEDIATE_HEALTH_CONTRACT.md). DFU targets
others, supports chance and sets the admitted target’s health to zero in
`MagicRound()`. Verify actual first application timing and binary save
semantics. Route lethal resolution through CHAR and the ordinary death,
attribution, corpse, loot and soul-trap consumers. Avoid arbitrary large
damage, direct actor deletion or invented loot destruction. Check a healthy
high-HP victim, a missed or failed cast, immunity, resistance, reflection
back to the caster and duplicate delivery. A successful kill settles once.

### Shadow (Normal) and Shadow (True)

Trace `Illusion/ShadowNormal.cs` (24/0) and `ShadowTrue.cs` (24/1).
Follow [MAGIC-025](../../design/systems/MAGIC/MAGIC-025.md),
[utility](../MAGIC_UTILITY_SOCIAL_CONTRACT.md) and [NPC sensing](../NPC_SENSING_CONTRACT.md).
Connect `scripts/magic/utility_effects.gd` to both player and NPC projections
in `scripts/session/m2_encounter_facts.gd`, which currently supply false.
`scripts/npc/sensing.gd` already understands Shadow.

Verify one eligible illusion check with priority Invisibility, Chameleon
(8% pass), then Shadow (4% pass). Preserve observer counters, walls, sensing
cadence and memory. Test overlapping sources. Normal breaks on positive
initial physical formula damage or successfully applied hostile magic.
Misses, fully resisted effects and friendly buffs leave it intact. True
survives ordinary offensive breaks. Dispel and expiry remove only eligible
sources. Check actual acquisition and loss of concealment.

### Comprehend Languages

Trace `Mysticism/ComprehendLanguages.cs` (44/255),
[MAGIC-026](../../design/systems/MAGIC/MAGIC-026.md),
[NPC-012](../../design/systems/NPC/NPC-012.md) and
[RULE-019](../../design/systems/RULE/RULE-019.md). The utility contract left
encounter language work open. Check current delivery and implement the
smallest missing real first-detection integration, including a valid actor
language mapping, NPC relationship change and CHAR practice.

Use the self-buff’s chance fields as score bonus E = B + I × floor(L/D)
with release-captured power. No extra cast roll. Recasts extend the original
bonus. At the first eligible detection use live skill, Personality, weapon
state and E with the approved single 0–199 draw. Respect quest exclusions.
Demonstrate a controlled encounter where the bonus changes the outcome,
plus failure, expiry and late casting. Check success and failure practice,
continued peace after expiry and no retry or duplicate award on reacquisition
or native reload. Leave general dialogue translation alone.

### Spell Resistance

Trace `Thaumaturgy/SpellResistance.cs` (22/255),
[MAGIC-007](../../design/systems/MAGIC/MAGIC-007.md) and
[countermagic](../MAGIC_COUNTERMAGIC_CONTRACT.md). Extend
`scripts/magic/countermagic.gd`, its policy validation and the shared
`health_effects.gd` dispatch. Keep elemental Resist Magic and ordinary saves
separate. Default order per recipient and effect is absorption → reflection
→ Spell Resistance → applicable cast chance → ordinary save. Preserve
validated overrides. Caster-only delivery bypasses resistance. Other modes
can hit the caster. Saving-throw exemption alone does not bypass resistance.

Capture defensive power on application. Roll the clamped percentage at
eligible interception. Success cancels that entry, failure continues.
Check 0% and 100%, mixed entries, prior interception, returned effects,
recasts, expiry, removal and a real hostile incoming spell. Protect existing
refunds, bounded reflection and RNG ordering.

## Integration, performance and verification

1. **Before editing**, map the affected callers and capture comparable
   baselines. Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
   and [review-performance](../../../.agents/skills/review-performance/SKILL.md)
   where warranted. For example,
   `& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage concealment-performance -MaxFps 0`
   is a control for [existing concealment cost](../evidence/PH-CONCEALMENT-PERFORMANCE-2026-12-11.md).
   Add a focused Shadow comparison. Record run roots, build, cache, capture
   options, route, inputs and outcome. Compare matched before/after controls
   and new inactive/active/expired states separately.
2. Measure relevant physics-tick cost walking, climbing and idle with timed
   sources, sensing work per eligible observer and first detection, and
   interception work per incoming entry. Protect movement, detection outcomes,
   draw counts and combat ordering. Avoid per-frame effect scans, repeated
   language checks or forced activity flushes. Check first-use spikes,
   address regressions and remeasure. If changing scheduling or indexing,
   compare alternatives and one representative increase in actors or effects.
   With changed shipped records run
   `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
   Reconcile every delta before updating the reviewed inventory and recheck.
3. Follow the [state lifetime policy](../STATE_LIFETIME_POLICY.md).
   Document purpose, owner, consumers and release conditions. Keep current
   sources, timers, captured power, meaningful NPC memory and only necessary
   unfinished work. Preserve capture restrictions. Verify supported restore
   in a fresh process without replaying casts, costs, kills, checks or practice.
4. Smoke-test data, fixture and preconditions first. Extend maintained
   selectors under `tools/` as useful. Existing starting points include
   `verify_magic_traversal.ps1 -Stage basic`, `verify_ph_climbing.ps1 -Route casting`,
   `verify_magic_health.ps1 -Stage basic`, `verify_magic_utility.ps1 -Stage npc`
   and `verify_magic_counter.ps1 -Stage interception`. Add short deterministic
   cases for new behavior. Spawn by the wall, jump space or relevant enemy
   with usable spells and resources. Avoid full dungeon walks. Run focused
   independent headless and rendered checks through real entry points.
5. Confirm all seven through the actual book and gameplay. Check cost,
   targeting, rejection, payment, school practice, recast, active effects
   and feedback as applicable. Use the pinned DFU controls and localized
   strings. Compare like-scale stock renders for the book, descriptions
   and active effects against available DFU captures or source measurements.
   Check input, sounds, timing and dismissal separately. Distinguish
   controlled examples from real player and supported NPC behavior.
6. **Finish with [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).**
   Exercise real package and loose overrides, stable identities, custom
   recipes, policy and cost changes, localization, malformed inputs,
   deterministic publication and save compatibility. Check for hardcoded
   spell names, actor IDs or PH assumptions. Fix in-scope findings, recheck
   affected behavior and costs, and update authoring examples.

Update affected contracts and task evidence with a dated per-effect record
of observed results, remaining limits, exact checks, performance comparisons
and mod findings. Reuse unaffected evidence with its limits. Report changed
files, deliberate differences, outstanding dependencies and a short human
playtest route for all seven. Clean only understood inactive outputs created
by this work under the [cleanup policy](../RUN_ARTIFACT_CLEANUP.md).
Comprehensive qualification, broad suites and Windows exports remain
deferred pending explicit user authorization. Leave parent completion and
human acceptance open.
