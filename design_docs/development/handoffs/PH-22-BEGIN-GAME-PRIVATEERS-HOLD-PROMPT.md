# PH-22 / IMP-036 — Begin Game with the character the player created

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement this playable Privateer's Hold increment now.** From the normal
four-action title, choose New Game, complete the real creator and confirm
the summary. After any enabled intro clips, the player must take control
in the opening cave as that exact character, play, save, quit and continue
through Load Game in a fresh process. Finish with focused verification,
mod review and repairs, documentation and a short human check. Leave all
changes uncommitted for GitHub Desktop.

## Authorized boundary

**User decision, December 21, 2026.** Make this interim start playable with
the actual created character, real starting grants and native save/load.
For this PH increment specifically, release player control without waiting
for the main quest, tutorial, regional politics, bank/property initialization
or wider weather initialization. Keep working local dungeon and exterior
services. Leave those campaign systems uninitialized. Do not fake success,
show substitute opening popups, issue entitlements or set quest completion
flags. Record the interim scope in compatibility and delivery evidence.

This brings forward a bounded part of [IMP-036](../tasks/IMP-036.md).
Its full M3 start remains **not dispatchable**. [IMP-015](../evidence/IMP-015-ACCEPTANCE-2026-11-27.md)
and [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md) are accepted in
their scopes. IMP-033/058 have partial playable deliveries. IMP-029/030/032/
035/037/038/062 are still open. Preserve their full integration gates,
including the [QUEST-004](../../design/systems/QUEST/QUEST-004.md) opening
and [approved queue](../STARTUP_CONTENT_REVIEW.md#opening-trace).
Target the standard interior start. The separate outside-start preference,
alternate origins, campaign and wider world stay with their respective
tasks. Preserve ordinary cave exit and re-entry. Never fall back outside
when interior preparation fails.

Prepared on clean `main` at `21f3ecc`. Recheck HEAD, status and newer
evidence. Begin with IMP-036 and the [PH-22 planning note](../evidence/PH-22-MAIN-MENU-2026-12-21.md#next-planning-pass).
Follow [AGENTS.md](../../../AGENTS.md), including EST timing, read-only
sources, GDScript, Git and verification limits. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Check the [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions),
[CHAR-001](../../design/systems/CHAR/CHAR-001.md) through CHAR-011,
[UI-011](../../design/systems/UI/UI-011.md), [CORE-007](../../design/systems/CORE/CORE-007.md),
[CORE-010](../../design/systems/CORE/CORE-010.md), [CORE-011](../../design/systems/CORE/CORE-011.md)
and [CORE-012](../../design/systems/CORE/CORE-012.md). Apply the user’s
interim exception above only to the deferred systems.

## Connect the real path

Paths here start at `main_project/`. Trace callers before editing.

1. **Confirm the final choices.** The stock Overview uses the visible
   **OK** button, ID `summary/confirm`, in [creation_native_summary.gd](../../../main_project/scripts/ui/creation_native_summary.gd).
   It commits the current name and calls `creation_view.gd` action `begin`.
   The separate Begin Game button is hidden on this page. Test the visible
   control and the shared action. Keep final edits, IME handling, allocation
   checks, Back, Restart and Exit. Provide the
   [pre-character advancement choice](../SKILL_ADVANCEMENT_CONTRACT.md#player-route)
   before creation, default `vanilla-ranked-v1` with optional
   `live-ranked-v1`. Bind it to the new character through retry and restore.
   Preserve direct New Game access to the race page and the four title
   actions. If using a preference, check the stock handler, rejection,
   failed persistence and fresh launch. Keep Explore, Survey, preset outfits
   and test entry off every player surface.
2. **Keep a single CORE operation.** Follow `scripts/char/creation_navigation.gd`
   → [creation_draft.gd](../../../main_project/scripts/char/creation_draft.gd)
   `capture/submit/retry` → `scripts/session/session_lifecycle.gd`
   `request`. Validate the authentic immutable `selection.creation`
   (`creation-submission-v1`), active route, draft revision, owner proofs,
   content ticket and exact assigned outcomes. Reject forged or stale input.
   `m2_entry_provider.gd.prepare` currently delegates to `session_provider.gd`.
   [CreationCinematics](../../../main_project/scripts/session/creation_cinematics.gd)
   returns unavailable both when disabled and after `creation.intro.0`
   through `.2`. Continue the same live preflight exactly once after
   disabled, completed, skipped or failed optional playback and AV release.
   Check synchronous callbacks, stale tickets, cancellation, shutdown and
   held input. A video callback cannot publish readiness.
3. **Construct the actual player through CHAR.** Read the [career](../../../main_project/scripts/char/CREATION_CAREER.md),
   [starting rolls and biography](../../../main_project/scripts/char/CREATION_STARTING.md)
   and [identity](../../../main_project/scripts/char/CREATION_IDENTITY.md)
   contracts and their providers. Use the final validated name, race,
   gender, portrait set/face, reflexes, career, attributes and skills.
   Resolve list, questionnaire and legal custom classes. Preserve the
   actual name, tiers, HP, magery, advancement tradeoffs, restrictions
   and supported traits in gameplay. Audit `scripts/char/actor_state.gd`
   `fresh`, `_career`, derivation, progression and their callers.
   `_career` queries published `actor.inputs` classes. A draft-local custom
   ID cannot satisfy that lookup. Use one validated career interpretation
   across CHAR, ITEM, MAGIC, combat, level-up and native restore. Do not
   borrow Warrior mechanics, unlock DATA or paste cosmetics onto Explorer.
4. **Apply the [approved grants](../STARTUP_CONTENT_REVIEW.md#baseline-grants).**
   Use only active `draft.selections.biography.intent` and retained
   outcomes. Respect `represented_in_candidate`. The validated skill
   evaluation's `final` already includes biography adjustments. Apply each
   effect once, including ordered signed gold with a zero floor, resolved
   rewards and supported modifiers. Preserve AE/AF as non-executing metadata.
   Keep deferred standing facts with stable targets, without inventing live
   politics. Preserve `draft.validated.biography.provenance.resolved_history`
   for the [Character Sheet](../CHARACTER_SHEET_CONTRACT.md) History control
   and SAVE. Never reroll history, rewards or starting allocations on redraw,
   retry or load.

   Then give the approved spellbook, equipped race/gender-appropriate
   shirt and pants with their assigned variants, 100 base gold, class
   weapons, ammunition and learned spells. Check custom primary/major
   magic eligibility. Five torches and two candles depend on item-based
   lighting. Verify that setting and its default before wiring grants.
   Use `scripts/item/construction_owner.gd`, `scripts/item/equipment.gd` and
   `scripts/magic/spellbook.gd` through real owner interfaces. Validate
   capacity, custody, spell references and legitimate empty spell sets.
   Exclude the preset’s 150 gold, weapon collection and spell list.
   Finalize progression from the completed starting skill values with
   zero earned practice. Use [owned RNG](../RANDOMNESS_CONTRACT.md).
   Fail explicitly on unresolved required inputs. If a real owner cannot
   support an approved choice, address that boundary within scope or
   report the exact dependency. Never silently strip a choice or reward.
5. **Enter the real dungeon.** Reuse [M2EntryProvider](../../../main_project/scripts/session/m2_entry_provider.gd)
   assembly, `prepare_visit`, baseline, initialization and retirement
   services. Keep `m2-scenario-selection-v1`, `Scenario.captured_actor`
   and the outfit definitions for existing fixtures and compatible saves.
   Separate the reusable location requirements from preset actor, grants
   and identity. The created path must never invoke a test helper. Follow
   [ph_geometry_layout.json](../../../main_project/content/scenarios/ph_geometry_layout.json)
   `new-game-opening` → `opening` → `placement-00001/record-00216`.
   Validate the intended floor and real capsule through LOC, WORLD and
   MOVE. Use the published north-facing baseline, unverified against the
   original executable. No literal teleport or ordinary doorway spawn.
   Initialize the DATA opening clock and player tracking, actual inventory,
   enemies, loot, doors, map, lighting, audio, HUD and input. Keep the
   world covered and simulation, AI, input, time and saving gated through
   `SessionShell.prepare_fresh_entry` and all required owner readiness.
   Release only entry-owned gates. Check movement, interaction, combat,
   the sheet, portrait, paper doll, inventory and spellbook in play.
6. **Recover and persist.** Preflight before destructive replacement.
   Preserve cancellation and the original session until commitment.
   On failure retain actionable feedback and usable Retry, Restart and
   Exit as appropriate. After replacement clean up first, then revalidate
   the same character under a new attempt ID. Prevent duplicate actors,
   grants, reservations and callbacks. Audit draft captures, CORE receipts
   and `last_intent`, CHAR fresh results and provider state against
   [state lifetime](../STATE_LIFETIME_POLICY.md). Specify consumers and
   release on delivery, cancellation or retirement. Retain only current
   facts and genuinely unfinished work. Never accumulate receipt histories.

   Follow [native owners](../SAVE_NATIVE_OWNER_CONTRACT.md) and
   [completion](../SAVE_COMPLETION_CONTRACT.md). Keep durable character
   allocation, `save_target_context`, `save_complete` and native UI/input
   and presentation joins. Check `scripts/char/native_persistence.gd`
   career fingerprints, `scripts/world/local_session.gd` scenario identity,
   `scripts/session/native_local_provider.gd` outfit-derived construction
   pools and `scripts/item/native_state.gd`. Validate the created character
   independently of the preset. Preserve existing compatible PH saves.
   No blanket compatibility bypass, migration, saved draft, fresh grants,
   movies or progression reset on load.

## Verification and delivery

* Follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
  The prior title-only waiver does not apply. Trace the pinned read-only
  DFU `Assets/Scripts/Game/` sources through `UserInterfaceWindows/CreateCharSummary.cs`,
  `DaggerfallStartNewGameWizard.cs` (`SummaryWindow_OnClose`, `StartNewGame`,
  `TriggerGame`), `Utility/StartGameBehaviour.cs`, `Items/ItemHelper.cs`
  and `PlayerEnterExit.cs`. Match stock controls, text, sounds and timing.
  Compare focused Godot renders with corresponding DFU states and available
  measurements. Record the approved differences and unverified details.
* First smoke-test locked publication, real final validation, owner inputs,
  grants and placement. Add short selectors using `tests/launch_audit.gd`,
  `tests/title_cases.gd` and `tests/creation_identity_ui_cases.gd`.
  Update obsolete unavailable-only expectations in `tests/creation_cases.gd`,
  `creation_identity_ui_cases.gd`, `creation_cinematic_cases.gd` and
  `creation_review.gd`. Keep explicit unavailable-provider negatives.
  The presentation review launcher's SmokeTest includes broader preparation.
  Avoid using it as a shortcut to a full creator run.
* Exercise real controls in independent headless and rendered processes.
  Use a distinctive name, nondefault portrait, edited summary allocation
  and identifiable biography reward. Compare captured expectations with
  actual CHAR, ITEM, MAGIC, pose and displayed results. Cover list,
  questionnaire and custom choices with small cases, including magic and
  nonmagic eligibility, both advancement modes, clips off and enabled,
  skip, optional clip failure, stale and repeated submission, failed
  required grant or landing and clean retry. Batch fixes before the real
  route. Stop dependent checks when setup fails.
* Save through Pause, quit, then use Load Game in a **separate process**.
  Compare the same character, changed possessions, history, equipment,
  spells, progression, pose and visit. Return to title and start a different
  character to check isolation. Retain a focused existing PH save check.
  [Title evidence](../evidence/PH-22-MAIN-MENU-2026-12-21.md#focused-evidence)
  covers the picker and preset only. Reuse unaffected observations.
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage title`
  is a title and fixture check, never proof of created entry.
* Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
  Before editing, compare sharing the existing PH preparation with a
  separate created-character preparation. Avoid duplicate assembly or
  idle scans. Measure a first entry and a second after retirement, with
  clips off and fixed inputs. Record submit-to-ready and first playable
  frame, retained state and work as the grant count increases. Separate
  cinematic time. The [rendered pair](../evidence/PH-22-MAIN-MENU-2026-12-21.md#matched-launch-measurements)
  root `main_project/tests/.runs/launch-audit-rendered-a05fc67ff8b14759a40136fe127f60ad/`
  used warm imports, 60 fps, stock DATA opening clock, 32 zero seed bytes,
  fresh misses then saved hits, no extra capture. If shared startup changes,
  use `& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair`.
  Compare each root’s `fresh-result.json` and `saved-result.json` offline
  against the corresponding prior state. Check that New Game is visible,
  enabled and focused. Later dispatch in that course measures the preset.
  For shipped DATA domain/resource/count changes run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
  reconcile the reviewed inventory and repeat after corrections.
* Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
  Exercise an installed contribution and a later loose override through
  character creation, actual grants and compatible reload. Verify stable
  IDs, source attribution, atomic rejection, correction preserving later
  edits and locked publication. Fix in-scope findings and repeat affected
  checks. Keep definitions replaceable, document provenance and licensing.
* Update task, contracts, player instructions and delivery evidence with
  exact changed files, commands, roots, source and fixture identities,
  captures, costs, remaining gaps and a short New Game → summary → cave →
  Save → cold Load Game check. [Compact](../RUN_ARTIFACT_CLEANUP.md) only
  owned inactive outputs. PH-25, comprehensive qualification, broad
  regression, performance and platform sweeps and Windows debug/release
  exports remain **deferred, awaiting explicit user instruction and
  authorization**. No human, parent or milestone acceptance is implied.
