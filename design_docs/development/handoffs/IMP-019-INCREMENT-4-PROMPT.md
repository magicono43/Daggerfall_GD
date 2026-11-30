# IMP-019 Increment 4 — First-person visuals and settled combat feedback

Work in `C:/Godot/Projects/Daggerfall_GD`, Windows, **Godot 4.7.2**. Implement
**IMP-019 Increment 4**, not just a plan: classic first-person weapon/fist
presentation, settled melee feedback and approved COMBAT-012 knockback, including
narrowly necessary DATA/MOD/CHAR/ITEM/NPC/MOVE/CORE interfaces. Reuse the delivered
DFU/classic enemy visuals. This assignment does not authorize full IMP-024,
unrelated later gameplay, a comprehensive checkpoint or Windows exports.

## Starting state and authority

At handoff preparation HEAD is `b5aa7f7f587fa7df5b931a96cb7b563c4e4d9db0` with
Increment-3 implementation/docs **uncommitted**. Inspect current Git state and
preserve all existing/subsequent work. Do not check out that HEAD, discard work,
commit/push, switch branches, merge/rebase or change remotes. The user handles Git
through GitHub Desktop.

Read `AGENTS.md`, `.agents/skills/implement-increment/SKILL.md`, and:

- `design_docs/development/tasks/IMP-019.md`: approved four-increment plan and
  tracking scope. Increment 4 is Feedback; it consumes captured gameplay timing.
- `design_docs/design/systems/AV/AV-007.md`, `AV-008.md`;
  `design_docs/design/systems/COMBAT/COMBAT-001.md`, `COMBAT-002.md`,
  `COMBAT-004.md`, `COMBAT-010.md`, `COMBAT-012.md`, `COMBAT-013.md`.
- Applicable approved AV-007/008 and COMBAT-012 decisions plus PROJECT-DATA-D01
  in `design_docs/design/GAMEPLAY_DECISIONS.md`; approved GAD-02/06/09/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- Contracts under `design_docs/development/`: `PHYSICAL_SETTLEMENT_CONTRACT.md`,
  `PLAYER_ATTACK_TIMING_CONTRACT.md`, `PLAYER_CONTACT_CONTRACT.md`,
  `ENEMY_ATTACK_COMMITMENT_CONTRACT.md`, `NPC_CONSTRUCTION_CONTRACT.md`,
  `NPC_MOVEMENT_CONTRACT.md`, `ENEMY_PRESENTATION_CONTRACT.md`.
- `design_docs/development/tasks/IMP-024.md` for adjacent AV boundaries only;
  `main_project/scripts/move/PLATFORMS_FEEDBACK.md` for existing movement cues and
  cosmetic-versus-authoritative camera behavior. Consult AV-004/005/006/009 and
  DATA/MOD/media contracts only where composition/resource dependencies require.

Delivered prerequisites, not merely planning READY:

- IMP-019 Increments 1/2/3 are user-accepted. Evidence under
  `design_docs/development/evidence/`: `IMP-019-INCREMENT-1-ACCEPTANCE-2026-11-29.md`,
  `IMP-019-INCREMENT-2-ACCEPTANCE-2026-11-29.md`,
  `IMP-019-INCREMENT-3-ACCEPTANCE-2026-11-30.md`, and the corresponding delivery
  ledgers, especially `IMP-019-INCREMENT-3-2026-11-30.md` and its audit/review.
- IMP-011/012/018 are accepted in their recorded scopes. IMP-020 and all its
  original increments are accepted: `IMP-020-ACCEPTANCE-2026-11-29.md` there.
  Relevant prerequisite records include `IMP-012-ACCEPTANCE-2026-11-25.md` and
  `IMP-018-ACCEPTANCE-2026-11-28.md` in that directory.
- The additional classic enemy renderer is implemented, mod-reviewed/repaired
  and targeted-verified: `IMP-020-ENEMY-PRESENTATION-2026-11-29.md` and the
  presentation contract. Do not infer a separately recorded appearance approval.

Increment 3 supplies real ordered melee, costs/practice, ITEM wear/break, CHAR
prevention/NPC defeat, retained D0/Dp/actual-loss receipts, typed controlled missing
effect seams and actual hurt/death cues. It does **not** supply first-person art,
complete impact/audio or an authoritative knockback pipeline. Native combat SAVE
is explicitly pending (`unsupported_combat_restore`). Carry these limits forward.

## Deliverables

1. **Real first-person presentation.** Render stock classic weapon/fist sprites
   matching actual selected hand/source, weapon, material, direction and applicable
   qualified form. Cover the supported melee weapon mappings and natural/shield-
   selected hand behavior; preserve preparation hiding, sheath/ready, cancellation
   and recovery. Trace actual DFU assets, palettes, material remaps, anchors,
   mirroring and frames. Do not stretch inventory icons into weapon animations or
   replace intended classic art with diagnostic shapes. Use external classic data
   read-only and normal checked media/resource publication.
2. **Authoritative timeline, cosmetic view.** AV samples captured COMBAT elapsed,
   wind-up/commitment/recovery and cancellation. Add narrow read-only player
   presentation projections if needed; avoid copying attack/contact histories
   every frame. Visible strike aligns to the crossed marker, but skipped renders,
   extra frames, animation notifications and asset retries cannot authorize,
   cancel, retime or repeat hits/costs/practice. Separate view-relative weapon/sway
   transforms from resolved aim, reach, obstruction and projectile origin.
3. **Mod support and composition.** Implement approved compatible sprite and
   animated 3D first-person replacements, dedicated hand placements, bounded
   configurable movement sway, declared clip/marker alignment and requiredness.
   Use ordinary DATA add/replace/patch, captured loose precedence, provenance,
   atomic validation and run-long locking. Existing media model exports support
   `static-glb-v1`; that is **not** animated-model support. Extend the qualified
   resource/animation contract narrowly as required, without arbitrary scene
   scripts or a new mod runtime. Establish depth/clipping/FOV and world-before-
   HUD/menu composition policies. Full retro/post-processing remains IMP-024;
   preserve compatibility and state unqualified composition gates honestly.
4. **Settled feedback.** Consume actual retained owner results, not pre-hit damage
   estimates. Keep D0, modified delivered physical Dp, actual loss L, restoration,
   death and separate magical effects distinct. Default blood/pain requires actual
   physical loss; miss/zero/prevention/material rejection use explicit suitable
   feedback, including once-per-attack ineffective-material explanation. No new
   damage-number popup or active-block mechanic. Lethal hits may show eligible
   impact/blood but no ordinary surviving-actor pain or knockback.
5. **Classic sounds, accessibility and deduplication.** Use traced appropriate
   swing/impact/parry/injury sounds and explicit anatomy/material mappings.
   Eligible surviving humanoid pain voices default to optional 40%, heavy iff
   `4*L >= effective_max_health` for the settled intake. Isolate presentation RNG
   from gameplay and retain cue/voice decisions across duplicate delivery. Blood
   On and Flashing Normal are defaults; Off/Reduced apply to stock and mod cues,
   including active cues, independently of audio/camera/gameplay. Implement the
   relevant stock preference handlers, bounded priorities/overlap, attributable
   fallback/silence and optional failure without gameplay replay.
   Inspect existing classic enemy hurt frames for baked-in blood; accessibility
   needs declared compatible alternatives/treatment there too, not only in newly
   spawned effects. Preserve the existing enemy animation/attack priorities.
6. **Actual COMBAT-012 knockback.** This is authoritative movement, not a visual
   animation or optional audio observer. Add retained COMBAT→movement obligations
   and collision-safe NPC displacement through existing MOVE/NPC ownership.
   Current NPC movement merely accepts a `knockback` restriction input; an impulse
   pipeline is work to deliver. Use delivered positive Dp before saturation,
   valid explicit CHAR/body weight and declared resistance/eligibility. Retain
   DFU's approved damage/weight relationship with documented Godot-scale tuning,
   bounds and eligible-time decay. No invented mass or division by zero.
   Stronger replaces remaining force/direction; equal/weaker does not add or
   refresh. Grounded force is horizontal, with explicit degenerate-direction
   policy; supported flight/swim uses its owner mode. No default player force,
   upward launch, wall damage, teleport or actor shoving. Suppress voluntary
   movement/new attacks while preserving already-started attacks unless an
   independent interruption applies. Revalidate survival/relocation and use
   captured physical incoming direction, not later facing. Optional AV failure
   cannot suppress or duplicate force. Qualify actual supported modes and expose
   unavailable required integrations honestly. Native impulse SAVE remains an
   explicit gated contract, not a fabricated restore or silent force reset.

Full casting/released bow/projectile mechanics await MAGIC/IMP-041. Provide
compatible presentation bindings without inventing their authorization/release
or claiming unqualified bow/cast gameplay. Corpses/loot/quest death, full effect
families, complete room rendering/audio and WORLD entry are not added here.

## Existing visuals and implementation entry points

**Every new/modified rendered course containing enemies must use the delivered
classic enemy visual path.** Keep physical capsules authoritative and optional
debug overlays explicit. Do not build another enemy sprite renderer or silently
swap cached textures as a claimed mod replacement.

Paths below start at `main_project/`:

- `scripts/av/enemy_visuals.gd`, `enemy_visual_resources.gd`;
  `scripts/data/enemy_visuals.gd`; `content/npc/visuals.json`, `archetypes.json`.
  Reuse normal `session_shell.enemy_visuals`, NPC `visual_actor`, MOVE
  `sensory_pose`, enemy COMBAT `presentation`, and scoped `bind_cues/token/cue`.
  Existing classic `death:omit` means no corpse animation, not invisible loot.
- `scripts/combat/player_attacks.gd`, `physical_settlement.gd`,
  `enemy_attacks.gd`; `scripts/session/session_shell.gd`, `session_lifecycle.gd`;
  `scripts/input/view_cursor.gd`; `scripts/npc/movement.gd`,
  `enemy_construction.gd`; `scripts/move/actor_placement.gd` and existing motors.
- `scripts/char/actor_state.gd` (`enemy_properties` includes explicit classic
  body weight), `scripts/data/physical_combat.gd`, `content/combat/physical.json`.
  Extend narrow settled projections for contact/direction/intake context where
  needed, preserving original requests and recovery identities.
- `scripts/data/classic_access.gd`, `classic_image.gd`, `classic_sound.gd`,
  `media_replacements.gd`, `replacement_codec.gd`, `replacement_glb.gd`;
  `scripts/av/movement_audio.gd`, `death_audio.gd` for existing bounded PCM bridges.
  Mobile texture decoding is not a presumed first-person weapon-CIF adapter.
- `scripts/rule/session_randomness.gd`, `seed_derivation.gd` currently expose
  gameplay purposes, not a delivered presentation stream. Qualify isolated AV
  randomness without consuming/reseeding gameplay streams or silently changing
  their derivation/snapshot contracts. `scripts/mod/preferences.gd`,
  `preference_store.gd`, `preferences_view.gd` supply existing preference paths;
  combat Blood/Flashing controls are supporting work, not presumed delivered UI.
  Stock Controls configuration lives in `scripts/input/binding_configuration.gd`.
- `tests/physical_settlement_cases.gd`, `physical_settlement_inventory.json`,
  `player_attack_cases.gd`, `enemy_visual_cases.gd`, `player_contact_course.gd`;
  `tools/review_physical_settlement.ps1`, `review_enemy_visuals.ps1`.

Read-only DFU evidence under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`:
`Game/FPSWeapon.cs`, `Game/WeaponManager.cs`, `Utility/WeaponBasics.cs`,
`Game/EnemyBlood.cs`, `Game/EnemySounds.cs`, `Game/EnemyAttack.cs`,
`Game/EnemyMotor.cs`, `SoundClips.cs`, `Utility/AssetInjection/TextureReplacement.cs`.
Use the focused DFU-tracing skill when helpful. Approved specs govern intentional
differences; source behavior does not override settled-loss feedback or owner
timing. Preserve reference/base/external classic data, pin provenance/licenses,
and use PROJECT-DATA-D01 discretion for sensible replaceable baseline mappings.

## Verification, review and completion

Use proportionate maintained production-interface checks and exact inventories,
disposable storage, controlled clock/input and separate gameplay/presentation RNG.
Run independent focused headless and rendered commands for this increment and
directly affected callers. Existing valid selectors are `physical-settlement` /
`physical-settlement-v1`, `player-attacks` / `player-attacks-v1`, and
`enemy-visuals` / `enemy-visuals-v1` through `tools/verify_headless.ps1` and
`verify_rendered.ps1`; select affected scopes, not an automatic full matrix.

Verify real first-person art and enemy↔player outcomes together; representative
weapon/material/direction/hand and mod sprite/animated-3D replacements; shared
resource/lifetime behavior; skipped/duplicate/stale/cancelled visual delivery;
unchanged marker count, aim, health/cost/practice and gameplay draws under art,
sway, frame-rate and audio/accessibility changes. Exercise stock preference
handlers, application versus persistence failure and fresh-process relaunch.
Check actual-loss/prevention/lethal/strike-zero distinctions and voice thresholds;
knockback Dp basis, valid/invalid weights, stronger/equal/weaker retries, collision,
pause, attack-start restrictions and already-started attacks. Failure after
intake/impulse commitment must recover only outstanding work. Preserve scoped
retirement/layout/load-cancel fences and unsupported native SAVE gating.

Provide a **direct** review launcher with no preceding verification suite,
genuine classic first-person and enemy art, observable real outcomes, short
review instructions and inspected captures. Use fast-ui-polish for visual-only
iterations; do not repeatedly requalify unrelated systems for spacing tweaks.

This is the last planned increment, **not authorization for a comprehensive
checkpoint**. Carry the Increment-1/2/3 deferred ledger forward. Comprehensive
feature/project checks, broad regression/stress/platform sweeps and Windows
debug/release exports stay deferred, awaiting explicit user instruction and
authorization. Do not rename/split/delegate a broad matrix to evade that gate.

Update the task, affected contracts, execution/source/verification evidence,
mod/resource provenance, exact deferred gates and human review. Clean understood
inactive owned `.runs` copies/caches under standing authorization and
`design_docs/development/RUN_ARTIFACT_CLEANUP.md`, retaining compact reports,
source identities, unique inputs and reviewed captures. Leave changes uncommitted.
Report actual timing, changed scope, checks, controlled providers and remaining
integration limits. Do not self-accept Increment 4, parent IMP-019 or M2, or start
another chat as part of this assignment.
