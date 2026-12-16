# Privateer's Hold — Status wording and hover text

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
Please **implement and verify both changes** from my first playtest (notes 5
and 6). Start now. Leave other playtest issues and PH-21 for separate work.

Follow [AGENTS.md](../../../AGENTS.md) and the
[human playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). Use
[fast UI polish](../../../.agents/skills/fast-ui-polish/SKILL.md) and
[DFU tracing](../../../.agents/skills/trace-dfu-behavior/SKILL.md) for the
hover comparison. Recheck the working tree and callers. The starting points
below were present at `b4cbfa2`. Paths beginning with `res://` are under
`main_project/`.

## 1. Second Status popup

Change the stock English line **“You have no known symptoms.”** to
**“You are healthy.”** Show it when the player has no disease or poison, or
when all present conditions are still hidden, including silent incubation.

- Follow [Status](../STATUS_INFO_CONTRACT.md) and the
  [condition knowledge rules](../MAGIC_CONDITIONS_CONTRACT.md).
  `res://scripts/magic/conditions.gd` already filters hidden conditions in
  `status_read()`. `res://scripts/session/status_info.gd` selects the message.
  Use the existing player-visible result. Opening Status must reveal nothing
  new or change a condition.
- Update the `healthy` entry in both `res://content/text/status.csv` and
  `res://content/ui/status.json`. Preserve token IDs, localization and mod
  precedence. Keep disclosed symptoms visible even alongside hidden conditions.
  Keep `unknown_health` for missing or unavailable information. Leave the
  first page and the two-page navigation unchanged.
- Update the old wording assertion in `res://tests/magic_conditions_cases.gd`.
  Keep its real incubation and subsequent symptom checks. Check
  `res://tests/ph_status_cases.gd` for a healthy player, provider absence
  and text overrides. Don't treat the existing custom text fixture as proof
  of the stock wording.

## 2. Remove redundant hover text

Start with the **Gold and Level** buttons on the Character Sheet. Hovering
should no longer produce a tooltip that just repeats the caption. Keep the
displayed values and the banking and level dialogs working.

- Compare the stock sheet and similar buttons in the other in-game menus
  available during this playtest with local DFU. Include Inventory, Spellbook
  and Rest where relevant. Remove redundant stock hints using DFU as a guide.
  Preserve useful information such as item details, icon meanings, clipped
  text, disabled reasons and validation feedback. Avoid a global tooltip
  switch. Briefly record which hints changed and which you deliberately kept.
- Start with `res://scripts/ui/character_sheet_view.gd`. Check both button
  and overlapping value-label tooltips. The button currently derives
  `accessible_label` from `tooltip_text`. Keep the resolved accessible name
  independent of the visible hint. Preserve focus, keyboard activation,
  hit areas and click actions.
- Follow the [Character Sheet contract](../CHARACTER_SHEET_CONTRACT.md)
  and [mod review](../evidence/CHARACTER-SHEET-MOD-SUPPORT-2026-12-08.md).
  Preserve existing profile, translation and replacement-view support.
  Keep intentional mod hints possible. Don't blank required labels or match
  English strings to decide which controls lose a tooltip.

## Focused verification and delivery

Start with the smallest affected assertions. Current launchers under
`main_project/tools/` include `verify_magic_conditions.ps1 -Stage basic`,
`verify_ph_status.ps1` and `verify_ph_character_sheet.ps1` (both offer
`logic`, `preview` and `mod`). Select relevant stages, use isolated storage
and reuse unaffected evidence. Check the changed logic headlessly and the
actual stock UI in a focused rendered run. Advance to the second Status page,
wait past the hover delay on Gold and Level, activate both, and check a
retained useful hint and a mod override. Cover equivalent changes in any
other touched menu. Keep this presentation work off recurring gameplay paths.

Update affected evidence, clean up only this task's generated outputs per
AGENTS.md and leave changes uncommitted. Comprehensive checks and exports
remain deferred pending explicit authorization. Report changed files, focused
results, any uncertainty and a short in-game retest for each change.
