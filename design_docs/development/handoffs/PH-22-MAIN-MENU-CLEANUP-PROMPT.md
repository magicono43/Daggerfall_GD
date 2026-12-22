# PH-22 — Clean up the main menu after Continue

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement the player-facing menu cleanup now.** Connecting a created
character to Privateer's Hold is the next assignment. Finish
with focused verification, documentation and a mod support review.
Leave the changes uncommitted for the user's GitHub Desktop workflow.

## What players should see

The user selected these four actions on December 21, 2026. Show them
in this order on a normal, idle title screen, with New Game focused
on fresh entry. Keep the current English spelling of Settings / Setup.

| Action | Destination |
| --- | --- |
| New Game | Open the real character creator. |
| Load Game | Open the existing native load picker. |
| Settings / Setup | Reopen settings, including access to Controls, language, mod preferences and translation tools. |
| Quit | Use the existing orderly application shutdown. |

Use a compact, visually balanced group with a clear heading, aligned
buttons, consistent spacing and visible keyboard/controller focus. Fit
the four choices without scrolling at the usual supported size. Provide
safe overflow for large text or small windows. Keep setup details,
diagnostics and tools off the idle title. No dummy controls, disabled
placeholders, extra Continue, test submenus, hidden shortcuts or console
work. Do not auto-start a character or select a save.

**Important interim limitation.** Removing Explore removes the current
fresh playable shortcut. Existing compatible saves must still load.
New Game opens the accepted creator, whose Begin Game path currently
stops before world entry. Preserve truthful failure, retained choices,
retry and exit until the next assignment. Never silently substitute the
preset Explorer or present a creator submission as playable.

## Scope and starting point

* Follow [AGENTS.md](../../../AGENTS.md), including timing, read-only inputs,
  Git and verification limits. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
  **The user explicitly waived a DFU trace for this menu on December 21,
  2026.** Use the current Godot flow, theme, controls and input conventions.
  Compare stock before/after renders at the same scale. Keep text localizable
  and access to supported replacements intact. This exception is specific
  to the menu assignment.
* Prepared on clean `main` at `57f76ac`, after the
  [encounter feedback pass](../evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md#what-the-player-sees).
  Recheck HEAD, status, callers and any newer evidence. Start with
  [IMP-001](../tasks/IMP-001.md) and [IMP-002](../tasks/IMP-002.md).
  Follow [PH-22/24](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance),
  [CORE-004](../../design/systems/CORE/CORE-004.md),
  [CORE-021](../../design/systems/CORE/CORE-021.md),
  [UI-008](../../design/systems/UI/UI-008.md), UI-001–004,
  [IMP-011](../tasks/IMP-011.md), [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions),
  [DATA publication](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md)
  and [state lifetime](../STATE_LIFETIME_POLICY.md).

## Find the right screen

Code paths below start at `main_project/`.

1. Trace [startup](../../../main_project/scripts/startup/README.md#entry-and-preparation)
   through `scripts/startup/launch_sequence.gd`,
   `scripts/startup/startup_controller.gd` and
   `scripts/startup/startup_shell.gd`. Optional setup → Continue and
   successful direct launch both reach the committed `main_menu`.
   That is the target. Leave the early Settings / Setup and Quit controls,
   classic source selection, pre-menu mod profiles, content checks,
   startup preference, retry and error recovery working.
2. `StartupShell.render` delegates to `scripts/session/session_shell.gd`
   before the later startup match on `"main_menu"`. Change the live
   session-empty title branch in `SessionShell.render`. Check the shared
   footer below it, optional controller selection above it, pending
   messages and the separate controls, creation, picker, recovery and quit
   branches. Remove the “Main menu ready.” label, the long scenario
   explanation, developer terminology and test widgets from the idle title.
   Keep genuine warnings, controller reconnection and required decisions
   visible when applicable. Avoid changes leaking into Pause or recovery.
3. The current preset lives in `content/scenarios/ph_geometry.json` as
   `session.scenarios` / `catalog` / `privateers-hold-geometry`.
   It supplies six review routes and fourteen optional outfits in
   addition to the default kit. The live controls are `FreshAdvancement`,
   `FreshEntryOutfit` and `Survey: …`. Trace `start_m2`,
   `scripts/session/m2_entry_provider.gd` selection/prepare and
   `scripts/data/m2_scenarios.gd`. Preserve validated IDs, mod additions,
   current content tickets, scenario compatibility, route selection and
   item grants. No hardcoded catalog or selection by translated label.

## Implement the four routes

* **New Game.** Use `open_creation` and `scripts/char/creation_view.gd`.
  Preserve [IMP-015 acceptance](../evidence/IMP-015-ACCEPTANCE-2026-11-27.md),
  [UI-011](../../design/systems/UI/UI-011.md), draft ownership, navigation,
  safe cancellation and focus. Exit creation returns to the four actions.
  Keep fresh-start choices separate from the removed PH outfit and skill
  controls. Preserve [advancement](../SKILL_ADVANCEMENT_CONTRACT.md)
  rules and existing saved modes. Carry the genuine pre-character mode
  decision forward to the next prompt.
* **Load Game.** Preserve `open_save_picker("load")`,
  [IMP-022](../tasks/IMP-022.md), [native selection](../SAVE_SLOT_WORKFLOW_CONTRACT.md#native-selection-and-core-confirmation)
  and [IMP-023](../tasks/IMP-023.md). Empty, invalid, unavailable and
  cancelled selections must remain recoverable. Reuse a compatible PH
  save or create one in disposable storage before removing Explore, then
  test it after the cleanup. Do not require removed widgets or fresh
  scenario selection to restore it. Keep SAVE identity, possession and
  progression checks intact. No migrations, grant replay or weakening
  content compatibility to make the menu work.
* **Settings / Setup.** Preserve the real setup route. After menu
  commitment it already offers language, Mod Preferences, Translation
  Import / Export, NPC preferences and FPS controls. Retain them there,
  including conditional availability, Apply, Cancel and save recovery.
  Keep controller selection accessible away from the idle title. Move
  Controls here using the existing binding owner and
  `scripts/input/binding_editor.gd`. A button wired only to
  `open_controls` is insufficient. The editor renders through SessionShell
  while optional setup normally renders through StartupShell. Make the
  active editor visible and exclusive, route input and Back correctly,
  and restore the originating settings page and focus on close. Preserve
  Pause → Settings → Controls and unsaved edits. Do not unlock pre-menu
  mod activation or change the active classic source after commitment.
* **Quit and return.** Retain the localized essential Quit action,
  `request_quit`, OS-close handling and preference-save retry. No
  character-loss prompt at an idle title. Preserve living-session
  confirmation, cancellation, death and recovery behavior. Ensure all
  normal title returns use the same four actions.
* **Input and lifetime.** Respect `render_generation`, `restore_focus`,
  deferred focus, window ownership and stale callbacks. Use stable action
  identities independent of label or position. Rebuild only for relevant
  changes. Keep the focused action through appropriate redraws and restore
  it after Back. A held Continue, key repeat, button release or device
  reconnect must never launch New Game or quit. Release obsolete controls,
  callbacks and page-local state when replaced. Nothing here belongs in SAVE.

## Preserve focused development checks without a player-facing test menu

Before editing, inventory the actual consumers under `main_project/tests/`
and `main_project/tools/`. At preparation, 67 test scripts mention
`Explore Privateer`, 19 mention `Survey: `, seven mention `FreshEntryOutfit`
and one mentions `FreshAdvancement`. These searches overlap. Distinguish
real menu assertions, fixture setup and historical text.

* Remove the Explore action, Survey buttons and PH outfit and progression
  selectors from normal play. Remove unused title-only selection state,
  including `_m2_outfit` and `_advancement` once their callers migrate.
  Keep the underlying checked scenario data and services needed by saves,
  mods and maintained tests. Do not move these options into Settings,
  create an ordinary debug route or implement future console commands.
* Give existing tests a shared, explicit **test-only** setup operation.
  Invoke it only after genuine menu readiness with the current provider's
  validated `selection(route, outfit, advancement)` and normal session
  request. Keep CORE preflight, actual world assembly, lifecycle gates,
  content validation, cancellation, failure and retirement observable.
  Use stable IDs. Do not silently redirect a missing button in a generic
  click helper, fall back to another route or add test logic to player UI.
* Trace `tests/m2_entry_cases.gd`, `tests/m2_persistence_cases.gd`,
  `tests/ph_geometry_cases.gd` (including the old Start M2 Encounter
  translation) and `tests/launch_audit.gd`. Migrate maintained callers
  deliberately. Check direct widget lookups in `tests/archery_cases.gd`,
  `tests/portable_light_cases.gd`, `tests/ph_armor_cases.gd` and
  `tests/ph_progression_cases.gd`. Preserve modded route, kit, save,
  progression and failure assertions. Keep fixture hashes and workload
  descriptions accurate. Never count preset entry as player New Game.
* Maintain separate tests of the actual four actions. Update affected
  `tests/startup_cases.gd`, `tests/session_cases.gd`,
  `tests/binding_config_cases.gd`, `tests/locale_font_cases.gd`,
  `tests/creation_cases.gd` and `tests/ph_population_setting_cases.gd`.
  Do not weaken a control assertion by replacing it with a direct
  callback when the player still has that action.

## Focused checks and cost

Before changing startup, read [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Use this matched repository-root comparison before and after the change.

`& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair`

Use the same Windows Godot 4.7.2 installation, warmed engine imports,
60 fps cap, fixed 32 zero seed bytes, DATA opening clock and full stock
composition, with no extra capture or competing workload. Use a fresh
disposable root for each pair. Compare fresh setup with cache misses
against fresh setup, saved direct title with cache hits against saved
direct title. Record exact `main_project/tests/.runs/launch-audit-rendered-<guid>/`
roots, `source-identity.json` and each fresh/saved fixture, result and wall
report. Compare `observations.menu_frame_tick_usec` and
`process_to_marker_ms.menu` offline with a usable, focused title as the
outcome. Report any workload changes. Preserve separate fixture PH timing
with accurate attribution in `tests/performance_profiles.gd`. Never
compare that altered dispatch as an unchanged title-to-game action.

The [earlier pair](../evidence/PH-ENTRY-PERFORMANCE-2026-12-12.md#rendered-timings)
`be4fe817ee354f3d9aabb0caefb48dbe` passed 20 setup and 17 saved checks.
It predates this change. Reuse unaffected evidence only after checking
dependencies. Avoid startup loading for unused editors, new per-frame
work, repeated catalog reads, extra preparation or accumulating controls
after round trips. If shipped DATA domains, resources or counts change,
run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile the reviewed inventory. Repeat after corrections.

1. Start with a small setup and title smoke check. Prove the exact
   visible, focusable action list and order through real Continue,
   saved direct startup and Return to Title. Check that the public
   title contains no inaccessible or hidden test controls. Check
   keyboard, mouse, selected controller, Back, held input, repeat,
   resizing, long labels, large UI, focus loss and stale activation.
   Compare rendered frames for the title, Settings and return focus.
2. Add a short selectable title course if needed. Verify independent
   headless and rendered results through production handlers. Open and
   exit creation, open and cancel the picker, load a compatible save in
   a fresh process, return to title, exercise Controls and Quit. Check
   blocked setup, retry and preference failure without weakening the
   input or readiness gates. Verify affected preference application,
   cancellation, failed saving, retry and fresh-process persistence.
3. Prove the test helper still reaches the normal cave, a specific
   Survey start and a nondefault outfit and mode. Check invalid or stale
   selection rejection. Use short cases with real providers. Adjacent
   selectors include
   `& ./main_project/tools/verify_archery.ps1 -Mode headless -Stage ammo-text`
   and `& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-live`.
   Select only affected coverage. `verify_m2_entry.ps1` is retired.
   Reuse valid unrelated evidence. No broad fixture sweep.

## Prepare for the next assignment

Leave a short, concrete note in the delivery evidence for the next
planning pass. Follow the real Begin Game path from
`scripts/char/creation_draft.gd` and its immutable
`creation-submission-v1` through `scripts/session/session_lifecycle.gd`,
`scripts/session/session_provider.gd` and
`scripts/session/creation_cinematics.gd`. The optional clips currently
finish with the unavailable result. The PH preset has a different
`m2-scenario-selection-v1` contract. Identify which PH assembly, placement,
presentation and native restore services the next increment can reuse,
where the created actor replaces the preset and which fresh-start
obligations are unresolved. See [IMP-036](../tasks/IMP-036.md#approved-fresh-start-plan),
[CORE-012](../../design/systems/CORE/CORE-012.md) and the
[starting-content review](../STARTUP_CONTENT_REVIEW.md). Do not implement
that bridge, grants, campaign, tutorial, console or new SAVE formats here.

## Finish with a mod support review and delivery

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope issues and rerun affected checks.**

* Exercise installed customization and a later loose override through
  actual title or settings text and an existing supported mod preference.
  Verify stable IDs, focus and activation after a language change, proper
  fallback and no accidental exposure of test entries. Check valid modded
  PH route/outfit selection through the fixture interface and compatible
  saved content through Load Game. Retain the menu-entry content lock.
* Check invalid input attribution, atomic rejection, correction of the
  bad contribution while retaining later valid changes, and recovery.
  Keep independent essential recovery and Quit usable. Document the
  supported edit points and limits. Avoid a new plugin framework.
* Update affected task records, current player instructions, PH entry
  and test documentation. Preserve historical evidence with its scope.
  Report changed files, exact checks, fixture identities, screenshots,
  measurements, fixes, remaining issues and the interim fresh-start
  limitation. Include a short human route from Continue through each
  action and back, ending with Quit. Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md)
  only for this task's inactive outputs. Keep compact evidence.
* PH-25, comprehensive qualification, broad regression, performance and
  platform sweeps and Windows debug/release exports remain **deferred,
  awaiting explicit user instruction and authorization**. No parent,
  milestone or human acceptance is implied.
