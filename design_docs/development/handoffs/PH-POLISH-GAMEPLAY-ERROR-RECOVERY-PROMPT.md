# Privateer's Hold — Keep recoverable errors from trapping the player

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Investigate, implement and verify a shared fix for in-game error handling.**
When something goes wrong and play can safely continue, show a short, temporary
HUD text message and let me keep playing immediately. I shouldn't have to press
a key, dismiss a dialog or reload. If continuing really is unsafe, explain
why and give me a usable way to recover.

Follow [AGENTS.md](../../../AGENTS.md) and the
[human playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). This is a
functional change to the shared live session UI. Use the repository's regression
diagnosis and implementation workflows proportionately. Check current history
and local edits first. Preparation saw `6465d2d`. Paths below beginning with
`res://` are relative to `main_project/`.

## Start from the failure I saw

After a rat died, “Some remains are not ready to inspect.” appeared with a
pause-like interface. The world kept running, but I couldn't get rid of the
interface. The [December 15 fix](../evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md)
already addresses this specific case. In `res://scripts/session/session_shell.gd`,
`_corpse_changed()` sends a timed HUD notice and `render_remains_recovery()`
offers Retry in the real pause menu. Keep that working. The assignment is to
prevent the same experience across other gameplay failures.

Trace `native_gameplay_view()`, `render()`, deferred renders, error callbacks,
window state, cursor capture, focus and CORE gates together. The shell can
show its “Active session” panel even with an empty window stack. Check for
both a visible panel over live gameplay and an invisible hold with no usable
controls. Don't assume every false return or every `message` is an error.

Start with pending item handoffs in `res://scripts/move/world_interaction.gd`
after a transfer commits and the inventory closes. Check the other routes
that can expose or strand this panel, including ground failures, required
visuals, combat, arrows, spellcasting and calendar settlement. For each
relevant path, establish what has already committed, which owner still needs
work, whether play or SAVE must wait, and what releases that restriction.
Fix shared routing and any affected callers. Leave unrelated gameplay,
startup, ordinary menus and the save format alone.

## How the interface should behave

| Situation | Player experience |
| --- | --- |
| A request fails safely and nothing is owed | Show brief, understandable popup text. Keep the live view, controls and simulation available. Let the text expire automatically. |
| An operation needs follow-up but play is safe | Say what is unavailable and where to retry. Keep Retry accessible in the real pause menu or relevant existing screen after the text expires. Restrict only the affected actions and any required SAVE boundary. |
| An owner cannot safely continue | Respect its hold. Present a real recovery screen with working focus, cursor and UI input. Explain what happened and offer the owner's valid actions, such as Retry, Cancel or safe return to title. If retry fails again, keep a usable recovery path. |

Use [IMP-002](../tasks/IMP-002.md), [CORE-016](../../design/systems/CORE/CORE-016.md)
and [UI-007](../../design/systems/UI/UI-007.md). For transfers see
[IMP-021](../tasks/IMP-021.md) and [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md).
Consult the relevant owner's contract before changing a blocking path.

- Reuse `res://scripts/ui/gameplay_hud.gd` (`notify`),
  `res://scripts/ui/hud_notices.gd` and `res://content/ui/hud.json`. Verify
  each intended stock route actually displays. Preserve localization, mod
  overrides, HUD visibility and bounded repeat handling. Keep technical
  details in diagnostics. Avoid per-frame submissions or repeated panel rebuilds.
- A notice must never steal focus, open Pause, displace an existing menu or
  release someone else's hold. Preserve normal Escape and controller behavior.
  Prevent the action that closes a window from triggering gameplay too.
- Expiring or filtering text cannot acknowledge work. Retry only unfinished
  steps through the responsible owner. Never replay a committed transfer,
  cost or outcome, silently drop pending work, or force-enable play or saving.
  Retire stale notices and callbacks with their session. If a genuine blocker
  has no safe exit under current rules, identify the exact constraint and
  proposed remedy. Continue with independent fixes.

## Prove the fix

1. Start with a small maintained reproducer for a path beyond the rat.
   `res://tests/custody_delivery_cases.gd` has lost acknowledgement and failed
   release fixtures. Extend coverage through the real shell and input. Capture
   the pre-fix behavior and verify a single committed result after retries.
2. Check a nonblocking failure, a deferred retry and a genuine hold. For live
   play, verify visible text, expiry, repeated failure without spam, movement,
   interaction and Escape opening and closing the real pause menu. For a hold,
   check suspension, reachable controls, failed retry and successful recovery.
   Verify an unrelated pause or focus hold survives. Check stale-session cleanup.
3. Use isolated, focused headless and rendered checks. Inspect the rendered
   popup, panel visibility, focus and mouse capture. Useful existing cases are
   `res://tests/ph_corner_cases.gd` and `res://tests/magic_casting_cases.gd`.
   The existing remains route is
   `& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus corner`.
   Reuse unaffected evidence. The rat case alone cannot prove the general fix.

Update affected contracts and evidence. Report which errors now allow play,
which still block and why, how to recover, changed files, focused results and
the shortest in-game retest. Leave changes uncommitted. Clean only this task's
outputs per AGENTS.md. Comprehensive verification, broad sweeps and exports
remain deferred pending explicit authorization.
