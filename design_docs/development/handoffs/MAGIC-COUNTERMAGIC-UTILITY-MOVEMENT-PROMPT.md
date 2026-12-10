# Remaining countermagic, utility and movement spells

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Read root `AGENTS.md`
and use `.agents/skills/implement-increment/SKILL.md`. Issuing this document as
an implementation prompt authorizes the listed work, necessary focused owner
integration, targeted checks, and a concluding mod support review with repairs.
Preparing it starts no implementation, agent/chat, runtime check or acceptance.
Leave changes uncommitted for the user's GitHub Desktop workflow.

## Assignment

Implement the following remaining spell families through the existing real
casting/effect pipeline, with appropriate presentation and shared enemy-caster
support:

- Castable **Spell Absorption** and **Spell Reflection**.
- **Dispel Magic**.
- **Cure Paralysis / Cure Paralyzation**.
- **Light**.
- **Invisibility and Chameleon**, with the applicable approved Normal/True profiles.
- **Detection**: the approved Detect Enemy, Detect Magic and Detect Treasure
  baseline, preserving the approved custom-category/presentation extension points.
- **Charm and Pacification**, including supported category variants.
- **Levitation**.
- **Water Walking and Water Breathing**.
- **Slow Fall**.
- **Recall**, including its anchor, choice and validated arrival lifecycle.

These are implementation deliverables, not merely registration metadata,
placeholder flags, mockups or a proposed API list. Work in coherent stages and
continue through the requested list. Do not stop after the easiest family or
silently substitute a smaller feature. A genuine missing owner/provider or
material design conflict must be identified explicitly; continue independent
authorized work while resolving it.

## Baseline and delivered prerequisites

Prepared December10,2026 against clean HEAD
`31ef7f81242971e9d281bd774fec167d38fd91a4`. Recheck status, history and interfaces
before editing, preserving later user work.

Existing foundations include real player/NPC casting, cost/payment, hands,
projectiles/impact/audio, immediate healing/damage, continuous buffs/controls,
periodic health, timed sources, native restoration and autonomous enemy casting.
**Shield and castable elemental resistance are already delivered; do not redo
them.** Existing innate absorption/saves are foundations, not completion of the
new castable absorption/reflection assignment. Free Action prevents/suppresses
paralysis; it is not a cure. Generic coordinator removal is not a qualified
Dispel/Cure spell implementation.

Current owner contracts under `design_docs/development/`:

- `MAGIC_DEFINITIONS_SELECTION_CONTRACT.md`, `MAGIC_CASTING_PIPELINE_CONTRACT.md`.
- `MAGIC_IMMEDIATE_HEALTH_CONTRACT.md`, `MAGIC_TIMED_EFFECTS_CONTRACT.md`,
  `MAGIC_PERIODIC_EFFECTS_CONTRACT.md`, `MAGIC_DEFENSE_EFFECTS_CONTRACT.md`.
- `MAGIC_SPELL_PRESENTATION_CONTRACT.md`, `ENEMY_SPELLCASTING_CONTRACT.md`.

Read the latest delivery/review evidence, especially
`design_docs/development/evidence/MAGIC-DEFENSES-2026-12-10.md`,
`MAGIC-PERIODIC-2026-12-09.md` and `MAGIC-TIMED-MOD-SUPPORT-2026-12-09.md`.
These establish delivered subsets and their limits, not parent acceptance.
Historical unavailable statements and old whole-task readiness labels do not
override current code/evidence; READY alone does not establish a real provider.

## Authority and dependency order

Read the relevant parts of these existing task cards; this assignment does not
authorize their unrelated remaining scope:

- `design_docs/development/tasks/IMP-033.md`, `IMP-034.md`, `IMP-058.md`:
  casting, effect families, defenses, source lifetime and restoration.
- `design_docs/development/tasks/IMP-064.md`: the requested light/concealment/
  detection/social/Dispel subsets.
- `design_docs/development/tasks/IMP-040.md`: requested magical movement/Recall
  and their necessary physical/transition integrations.

Gameplay authority lives in `design_docs/design/systems/MAGIC/`:
`MAGIC-007.md`, `MAGIC-008.md`, `MAGIC-009.md`, `MAGIC-010.md`,
`MAGIC-022.md`, `MAGIC-023.md`, `MAGIC-024.md`, `MAGIC-025.md`,
`MAGIC-026.md`, `MAGIC-027.md`. Follow applicable RULE-017/019, MOVE-009/010/
013/014/015/026/027 and CHAR-018 contracts when those owners are affected.
Use their approvals in `design_docs/design/GAMEPLAY_DECISIONS.md` and applicable
approved GAD decisions in
`design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.

Recommended execution order: source/removal provenance and countermagic/cure;
light and concealment/detection; social magic; Slow Fall and other magical
locomotion; Recall after the required transition/placement providers are real.
This order is dependency guidance, not approval to declare all providers ready.
Keep an explicit per-family progress/dependency/deferred-check ledger.

## Required behavior and integration boundaries

- **Countermagic:** preserve per-effect/per-recipient defense order, distinct
  source permissions, normal cost valuation, full-capacity eligibility and the
  original-caster refund budget. Reflection returns only the intercepted entry,
  preserves offensive attribution and has a finite delivery-chain limit. It is
  not a new cast/projectile/area, debit or practice award. Missing recipients and
  missing required providers have different outcomes. Retain assigned decisions
  only while needed for outstanding delivery. Do not conflate elemental
  resistance, ordinary saves and the separate Spell Resistance family.
- **Dispel/Cure:** add explicit eligibility and current source/bundle provenance.
  The current contribution removal API and HUD grouping do not by themselves
  establish a selectable dispellable bundle. Follow MAGIC-027's paid cancelable
  self-Dispel selection and own/external-source rules. Remove only eligible
  surviving contributions, preserving unrelated/protected sources and already
  applied consequences. Cure removes eligible paralysis, including suppressed
  paralysis, without granting Free Action or immunity. Do not bypass normal
  casting restrictions just to demonstrate a cure; use an eligible ally route or
  Free-Action-suppressed paralysis as appropriate.
- **Light/concealment/detection:** connect actual NPC sensing, offensive break
  predicates, current loaded-location actor/loot/effect queries and source-owned
  presentation. Keep Normal/True behavior and concealment families distinct.
  Detection is information, not attack authorization through walls. Honor
  approved custom detector categories and optional through-wall representations;
  do not make the mod API compass-only. Light must not block collision, reveal
  actors through graphics-quality settings or multiply emitters on refresh/load.
- **Charm/Pacify:** use authoritative target classifications and NPC-owned
  nonhostility toward the protected caster. The default relationship has no
  fabricated timed expiry. Correctly cancel unfinished attacks and later break
  eligible protection on accepted hostile action while preserving released
  payloads, other relationships, factions, quests and current gameplay memory.
  Pacification's own acceptance must not immediately break itself.
- **Movement:** MAGIC owns capability/source lifetime; MOVE remains the single
  physical authority and CHAR owns breath/resources. Slow Fall must affect real
  descent and damaging-fall segments. Levitation must implement actual movement,
  collision and last-source transitions. Water Walking's approved baseline is
  swim-speed substitution, not an invented solid floor. Water Breathing's last
  genuine source ending underwater grants the approved full ordinary reserve
  once, not on every rebuild/load. Verify overlapping sources and expiry in air
  and water. Existing grounded/climbing/native movement must remain coherent.
- **Recall:** MAGIC owns a current anchor; WORLD/LOC prepare destinations and
  MOVE validates placement under CORE's transition/readiness gates. Preserve the
  old anchor on failed replacement or arrival; consume it only on successful
  default arrival. Choice/loading add no wall-clock simulation. Recall does not
  restore old vitals/effects or reset destination enemies/loot. A same-room
  teleport is not full approved cross-location Recall. If a required real world
  provider is unavailable, identify the exact remaining integration rather than
  inventing a fallback location, claiming completion or rebuilding unrelated
  travel/transport systems.

Shared enemy-caster APIs must use the same definitions, eligibility, costs,
defenses and real outcomes. Add useful AI choices for appropriate supported
actors; avoid wasteful recasts or knowledge of hidden defenses. Do not force
player UI/Recall choices or a player flight motor onto an NPC without an approved
adapter. Explicitly report any actor/family integration still unsupported.

## Useful implementation entry points

Under `main_project/`, inspect current callers before extending them:

- `scripts/magic/{definitions,spellbook,casting,health_effects,timed_effects,timed_native}.gd`.
- `scripts/data/{casting_rules,timed_effect_rules,npc_spellcasting}.gd` and
  `content/magic/`, `content/npc/`, `content/text/spellbook.csv`.
- `scripts/npc/{spellcasting,sensing}.gd`,
  `scripts/session/m2_encounter_facts.gd`: current perception projections still
  hardcode concealment/counter capabilities inactive; update real consumers.
- `scripts/session/native_local_motion.gd` (`air_traits`),
  `scripts/move/{ground_coordinator,placement_authority}.gd`: a Slow Fall consumer
  exists, but the ordinary provider currently supplies inactive magical traits.
  Connect fresh and reconstructed sessions, not just a controlled fixture.
- `scripts/char/actor_state.gd`, `scripts/combat/physical_settlement.gd`, existing
  session/AV/UI owners and native participants as each family requires.

Reuse current validators/publication and existing source-aware timed behavior.
Add new family contracts/schemas rather than accumulating unsupported branches
in a generic health executor. Preserve the current spellbook interaction,
custom icon packs, crisp presentation and quiet successful heal/regeneration
notifications. Provide practical access through a small playable/review loadout,
preserving existing learned spells; do not unlock unsupported classic spells.

## State, ownership and scope constraints

Follow `design_docs/development/STATE_LIFETIME_POLICY.md`. For each new state
record specify owner, purpose, required consumers and release condition. Keep
current active effects, relationships, anchors and truly unfinished work; do not
introduce cumulative receipts, session-long dedup sets or completed-action trees.
Native restore rebuilds current state without cast/roll/payment/refund, emission,
relationship or teleport replay. Explicitly define capture guards and any changed
schema/content compatibility; do not add unrequested history migrations.

Modding is the highest priority. Values, costs, eligibility, timing, source
composition, supported policies and presentation should use the approved DATA/mod
interfaces with stable identities, deterministic package/loose precedence,
detached projections, validation and content locking. DFU may inform coherent
documented baseline choices under the standing data policy; original/reference/
external classic files remain read-only. Main game/UI code remains GDScript.

Do not expand into crafting, potion/item systems, Shadow, Comprehend Languages,
other object utilities/banishment/soul capture, transformations, unrelated
movement/transport or full parent/milestone completion. Existing implementations
are integration dependencies, not features to redo.

## Targeted verification and final mod support review

For each delivered family exercise actual production casting and owner consumers:
success, ineligible/resisted/blocked outcome, source overlap/removal/expiry,
interruption/repeated delivery, and supported native restore. Cover pertinent
modded values/IDs, accepted versus rejected mutations, RNG/clock ownership and
processing-record release. Use independent focused headless/rendered checks for
affected visual, motion and interaction behavior. Verify real enemy choices where
supported, plus Dispel/Recall picker cancellation and stale selection handling.
Controlled providers qualify only their stated boundary; they do not establish
real water, cross-location Recall or milestone readiness.

Existing `main_project/tools/verify_magic_defenses.ps1` and the other maintained
`verify_magic_*.ps1` / `verify_enemy_spellcasting.ps1` launchers are patterns and
relevant regression entry points. Inspect current parameters before use, reuse
fresh evidence where applicable, and add focused maintained coverage at changed
boundaries. Do not automatically run every historical suite.

**After implementation, use `.agents/skills/review-mod-support/SKILL.md` to review
all newly added families and their shared interfaces, and fix the issues found.**
Trace representative custom IDs and package/loose overrides through publication,
real behavior/UI, enemy consumers, removal and native restoration. Verify a
meaningful non-default policy, invalid-candidate rejection, compatibility failure
without partial mutation, source lifetime and resource cleanup. Review supported
script boundaries without adding new privileges. Add focused coverage for repairs;
do not stop at a findings-only report.

Comprehensive project/feature checkpoints, broad regression/stress/platform/corpus
sweeps and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**. This prompt does not authorize them.

Update affected contracts/task execution evidence and the per-family/deferred
ledger. Preserve compact reports, identities, necessary mod/native inputs and
reviewed captures; clean understood inactive disposable `.runs` outputs under
`design_docs/development/RUN_ARTIFACT_CLEANUP.md`. Report implemented families,
changed files, targeted checks, mod-review findings/fixes and concrete remaining
dependencies honestly. Leave Git changes uncommitted; no push or parent acceptance.
