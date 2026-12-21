# PH-22 — DFU consistency for encounter and combat feedback

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement a focused consistency pass on mechanics already playable in
Explore Privateer's Hold.** Start with language pacification. Fix confirmed
differences in the related HUD messages below. Check what the player sees,
when they see it and when the game stays quiet. Deliver working changes,
focused evidence and a final mod support review with repairs and retests.

## Authority and scope

* Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI
  fidelity, read-only sources and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Preparation inspected clean `main` at `4678f21`, including the
  [outdoor drop work](../evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
  Recheck HEAD, local changes, actual callers and newer evidence.
* Start with [IMP-064](../tasks/IMP-064.md) for NPC-012 and the delivered
  UI-007 part of [IMP-026](../tasks/IMP-026.md). Follow
  [PH-22 and PH-24](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance)
  and the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  Use [IMP-020](../tasks/IMP-020.md) for sensing, [IMP-021](../tasks/IMP-021.md)
  for retrieval, [IMP-019](../tasks/IMP-019.md) and [IMP-041](../tasks/IMP-041.md)
  for combat. Keep the existing [HUD contract](../../../main_project/scripts/ui/GAMEPLAY_HUD.md),
  [UI-007](../../design/systems/UI/UI-007.md), UI-004/006, AV-005/006,
  [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions),
  PROJECT-DATA-D01 and [state lifetime](../STATE_LIFETIME_POLICY.md).
* **User decision, December 21, 2026.** Match DFU on every successful
  language check. Show the public enemy type and mapped language skill
  even when the enemy detected the player without sight. Keep the old
  behavior available to mods. This supersedes only the hidden-enemy
  default of [NPC-012-D03](../../design/GAMEPLAY_DECISIONS.md#npc-012-interview-decisions).
  Record the dated change there and in [NPC-012](../../design/systems/NPC/NPC-012.md),
  preserving approval history, silent failures and mod suppression.
  It grants no general permission to disclose hidden actors or effects.

## 1. Fix the language encounter end to end

Trace [DFU 1.1.1](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
from `Game/EnemySenses.cs` FixedUpdate, first detected player, through
`Game/Entities/EnemyEntity.cs` GetLanguageSkill and
`Game/Formulas/FormulaHelper.cs` CalculateEnemyPacification. On success
DFU uses `Game/TextManager.cs` GetLocalizedEnemyName, `Utility/TextProvider.cs`
GetSkillName and `languagePacified` in
[Internal_Strings.csv](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv).
The call is `AddHUDText(..., 5)` even without sight. Compare actual
substitutions, capitalization, punctuation, default font, channel and delay.

**Expected stock wording for accepted detections**

| Successful encounter | Exact English top popup |
| --- | --- |
| Orc Shaman hears the player | Pacified Orc Shaman using Orcish skill. |
| Imp sees the player | Pacified Imp using Impish skill. |
| Archer detects the player via a stealth clue | Pacified Archer using Etiquette skill. |
| Thief sees the player | Pacified Thief using Streetwise skill. |

Stock `noise_acquisition` is false and `alternate` is none. Hearing needs
prior contact or supported noise acquisition. Use a controlled override
where necessary to isolate first detection by sound. Prove the ordinary
nonvisual path through an accepted stealth clue. Staying undetected never
triggers the attempt. Leave detection rules unchanged.

Paths below are relative to `main_project/`. The named English template
already matches. Trace the branch that selects it.

1. In `scripts/npc/sensing.gd`, the first accepted observation passes
   `accepted.sense == "sight"` into `_first_detection`.
   `_settle_encounters` currently requests the subject only for sight.
   Other successes send an empty subject. In `scripts/ui/gameplay_hud.gd`
   that selects `encounter.unseen` (“You have pacified an enemy.”).
   Reproduce the nonvisual case through the real detector before editing.
2. Use a validated, replaceable disclosure policy at the NPC boundary.
   Preserve `language.enabled` and `language.feedback` in
   `content/npc/sensing.json`. `scripts/data/sensing_policy.gd` checks
   exact fields. Support existing valid records and document defaults
   when an optional field is absent. The previous option uses named text
   for sight and generic feedback otherwise. With feedback disabled,
   deliver no popup. Resolve what may be shown before crossing into UI.
3. Use the public type from `scripts/npc/enemy_construction.gd`
   (`encounter_language`, `interaction_subject`) and the mapped skill
   label from `content/char/career.json`. Respect localized and authored
   replacements, including multiword names. Check the archetype → body
   links in `content/npc/dungeon_enemies.json`, `content/npc/casters.json`,
   `content/npc/archers.json` and `content/npc/stronghold.json`.
   `public_name` is optional
   in `scripts/data/enemy_archetypes.gd`. For a legitimate unnamed
   mod type use a safe localized fallback. Never fabricate names from
   sprites, IDs or private actor data. Keep stale sessions silent.
   Do not grant sight, targets, positions, map marks or loot knowledge.
4. Preserve [sensing](../NPC_SENSING_CONTRACT.md), [RULE-019](../../design/systems/RULE/RULE-019.md),
   [MAGIC-026](../../design/systems/MAGIC/MAGIC-026.md) and CHAR-012.
   Keep `scripts/rule/language_pacification.gd`, eligibility, exclusions,
   one bounded 200-outcome draw, weapon and Tongues modifiers and practice
   intact. Success gives three uses, creature-language failure one and
   social failure zero under stock rules. Failed, excluded and unmapped
   encounters stay silent. Preserve initial attack and alert ordering,
   cancellation, other observers, released attacks and the hostility
   break rule. Casting Tongues or magical Charm/Pacify alone must never
   print a language success.
5. Publish each committed success once after required settlement. Handle
   retry, two same-type actors in the same interval and re-entry into
   callbacks. A second actor is a distinct success. Follow the scoped
   notice sequence pattern in `scripts/move/world_interaction.gd` to
   distinguish the two without exposing actor IDs.
   Preserve UI-007 merging of repeats for one outcome. Keep only current
   NPC encounter facts and genuinely pending deliveries. Release transient
   work after use. No new receipt history, persisted HUD queue, reroll or
   replay on restore, reacquisition, effect expiry or broken peace.

## 2. Bring related mechanics into line

For each family below, record the trigger, DFU caller and text key,
current output, expected output, timing and evidence. Fix discrepancies
in this scope. Retain correct behavior and explain deliberate differences.
Use the same pinned scripts and localization data as above.

* **Bow without ammunition.** `scripts/input/player_combat_input.gd`
  currently hardcodes “No eligible arrows.” Use DFU's `youHaveNoArrows`
  (“You have no arrows.”) as a replaceable, localized mid-screen
  announcement on a fresh stock `no_ammunition` refusal. Trace
  `Game/FPSWeapon.cs` and `scripts/combat/player_attacks.gd`.
  [COMBAT-007-D10/D15](../../design/GAMEPLAY_DECISIONS.md#combat-007-interview-decisions)
  deliberately retain drawn intent. Preserve [bow admission and release](../PHYSICAL_ARCHERY_CONTRACT.md#player-ordering-and-release-commitment).
  No attack, cooldown, cost or practice on refused start, no repeat per
  frame or held button. Replenishment still requires fresh input.
  Distinguish last-arrow release, loss during draw and NPC ammunition.
* **Enemy and corpse interaction.** Compare `Game/PlayerActivate.cs`
  ActivateMobileEnemy, ActivateLootContainer and ChangeInteractionMode
  with `scripts/move/world_interaction.gd`, `content/move/interactions.json`
  and the [interaction evidence](../evidence/PH-CONTEXT-INTERACTIONS-2026-12-16.md#why-descriptions-appeared-to-be-missing).
  Verify the same public names in Grab, Talk and Info, English a/an,
  unnamed class corpses versus named dead creatures, empty-body feedback
  once, arrow retrieval, too-far warnings and actual mode changes.
  Check the documented quiet Steal case against `mode_unavailable` and
  its HUD route. Separate internal refusal from player feedback. Preserve
  required refusals on other targets. Keep [retrieval](../WORLD_RETRIEVAL_CONTRACT.md),
  occlusion, range, ownership, partial capacity, spells and controls
  unchanged. No pickpocket or dialogue implementation.
* **Weapon feedback.** Compare `Game/WeaponManager.cs` SwitchHand and
  ToggleSheath and FormulaHelper's `materialIneffective` with
  `scripts/session/session_shell.gd`, combat input and the HUD.
  Hand changes and actual material immunity use top popups.
  Successful draw/sheath stays quiet. Check for duplicate, stale or
  wrongly attributed feedback. Preserve hit rules and owner recovery.
* **Skill gains.** Compare `Game/Entities/PlayerEntity.cs` and
  `skillImprove` with `scripts/char/skill_advancement.gd` and
  `_show_skill_gains`. Verify the mapped label, order and first drawable
  frame after Rest. A practice award alone never announces an improvement.
  Preserve [PH-29](../evidence/PH-29-PROGRESSION.md#skill-popups-and-recent-rows-december-17-2026),
  [IMP-039](../tasks/IMP-039.md), [UI-012-D05](../../design/systems/UI/UI-012.md)
  and [CHAR-013](../../design/systems/CHAR/CHAR-013.md). Keep the separate
  mastery dialog and fanfare deferred. No progression or balance changes.

## 3. Match text, channels and timing

* Trace `Game/DaggerfallUI.cs` AddHUDText and PopupMessage into
  `Game/UserInterface/PopupText.cs`. Pacification requests a **five-second
  initial delay** in the scrolling top stack. Check an isolated row, an
  arrival during a hold, one during scrolling and a burst. DFU normally
  uses a one-second hold and scroll, seven rows and backlog acceleration.
  Mid-screen text uses `Game/UserInterfaceWindows/DaggerfallHUD.cs`
  SetMidScreenText with a 1.5-second default. Preserve the
  [approved adaptations](../evidence/PH-22-H1-DFU-FOLLOWUP-2026-12-05.md#dfu-source-evidence-and-adaptation)
  for finite retention, expiry while hidden, merging and supersession.
  Never replace owner prompts or durable recovery with temporary text.
* Inspect `scripts/ui/hud_notices.gd`, `scripts/ui/minimal_hud_canvas.gd`,
  `scripts/data/hud_profiles.gd` and `content/ui/hud.json`. Pacification
  currently shares `magic.ready`, group `magic`, context `language`.
  Make its routing independently configurable without breaking existing
  profiles. Verify disabling spell-ready feedback independently, and
  ensure aim cancellation cannot discard a language result.
* Reuse `scripts/save/presentation.gd`, `content/text/spellbook.csv`,
  `content/text/hud.csv`, `content/text/character.csv` and
  `content/text/recovery.csv`. Preserve the existing `encounter.pacified`
  and `encounter.unseen` keys, typed substitutions, translated
  order, locale fallback and authored profile overrides. Check existing
  additions such as the `skill.improved` test mod before introducing new
  shipped keys. No parallel hardcoded translations, raw identifiers or
  extra stock notifications. Record provenance and licensing.
* Inspect actual stock renders at comparable scale using available DFU
  captures and source measurements. Check centering, font, case, color,
  shadow, wrapping, clipping, scrolling, overlap and read time. Verify
  audio, silence, focus, input and dismissal separately. Include a long
  translated name and a simultaneous announcement. Report any unverified
  visual or audio details. Avoid a general HUD redesign.

## 4. Verify the changed paths

Before editing and after integration, follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
For the shared HUD use the same repository-root command each time.

`& ./main_project/tools/review_ph_hud.ps1 -Mode headless -Stage settled`

Use Windows Godot 4.7.2, warmed imports, 60 fps cap, 32 zero seed bytes,
DATA opening clock, ordinary five-block Explore entry and fresh disposable
storage. No extra observers, profiling or competing workload. Record both
`main_project/tests/.runs/ph-hud-headless-<guid>/` roots, `source-identity.json`,
`settled-fixture.json` and `settled-result.json`. Compare
`observations.both_1000_usec` offline for 1,000 refresh pairs. Protect
zero redundant layout/input applications and no empty effect rebuilds.
Measure a separate short burst and compare idle against actual notice
delivery. Keep formatting and subject reads tied to new events. No new
per-frame catalog scans, actor walks, tracking histories or polling.
For changed shipped DATA domains, resources or record counts run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile the reviewed inventory and repeat after corrections.

1. Smoke test policy publication, labels, HUD readiness and the first
   observation. Isolate the previous generic result in a short maintained
   case. Add selectable cases where needed. Use exact text, message count,
   channel, visible row, time and dismissal assertions. Inspect rendered
   frames too. Keep controlled inputs distinct from ordinary play.
2. In `tests/magic_seven_cases.gd`, `language` currently searches the
   stringified queue for two fragments. Strengthen it. Use the existing
   maintained commands as appropriate.
   * `& ./main_project/tools/verify_magic_utility.ps1 -Mode headless -Stage seven-language`
     covers failure and late casting.
   * `& ./main_project/tools/verify_magic_utility.ps1 -Mode rendered -Stage seven-save`
     forces success through a controlled bonus and starts a fresh
     `seven-reader`. Check for one named line before saving. Neither
     reacquisition nor a cold load may replay it or repeat the draw,
     practice or initial attack/alert decisions.
   * Verify the new nonvisual behavior independently headless and
     rendered. Include an ordinary successful approach without relying
     solely on an injected signal or the guaranteed spell. Test false
     positives, two rapid successes, pending practice retry, stale
     callbacks and suppression. Separate perception draws for detection
     from the one language draw.
3. For changed neighboring consumers use the smallest relevant selectors.
   Extend the real input assertions in `tests/archery_cases.gd`,
   `tests/ph_interaction_cases.gd`, `tests/hud_dfu_checks.gd` and
   `tests/ph_progression_cases.gd` where they miss the boundary.
   * `& ./main_project/tools/verify_archery.ps1 -Mode headless -Stage ammo`
   * `& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage subjects`
   * `& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage dfu`
   * `& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-skills`
4. Reuse valid observations with their source and fixture identities.
   [Earlier magic checks](../evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md#exact-run-ledger)
   include rendered `13878a543f1943ed8ce93a85521cfe97` (60 + 24, named
   success and restore) and headless `62a0e20aad744b9b9927289b18715587`
   (70, failure and related effects). [Earlier HUD checks](../evidence/PH-HUD-UPDATES-2026-12-12.md#ordinary-hud-checks)
   include rendered `b5576a8f31d24afebded498e9f19f55e` (58, DFU behavior).
   These leave the new disclosure rule, exact routing and visual evidence
   open. Record which results each fix invalidates. Avoid unrelated reruns.

## 5. Finish with a mod support review and delivery

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope defects and rerun affected checks.**

* Install a real package selecting the former sight-only naming rule,
  change an enemy name and skill label and translate the message with
  reordered placeholders. Verify named and generic results through
  actual encounters. Apply a later loose override restoring all-success
  naming. Prove precedence, independent routing and suppression, a custom
  no-arrow line and a detached replacement HUD. Respect complete nested
  field replacement in the [HUD data contract](../../../main_project/scripts/ui/GAMEPLAY_HUD.md#published-data-and-media-contract).
  No view may grant disclosure or alter committed gameplay.
* Exercise invalid policy values, mismatched placeholders, invalid routes
  and missing optional labels. Check documented fallback versus rejection,
  contributor attribution, atomic publication, stale tickets, content
  compatibility on restore and recovery by removing just the bad edit.
  Preserve subsequent valid overrides. Document working mod examples.
* Update affected tasks, decisions, contracts and PH evidence. Report
  changed files, before/after messages, checked differences, captures,
  costs, repairs, skipped checks, exact run roots and remaining issues.
  Supply a short human route for a fresh encounter with and without
  Tongues, a reproducible nonvisual success, enemy Info and an empty bow.
  Explain chance versus controlled setup. Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md)
  for current-task inactive outputs only. Leave changes uncommitted.
* Keep unrelated mechanics and further consistency findings in a short
  prioritized follow-up list. PH-25, comprehensive qualification, broad
  regression, performance or platform sweeps and Windows debug/release
  exports remain **deferred, awaiting explicit user instruction and
  authorization**. Keep parent, milestone and human acceptance open.
