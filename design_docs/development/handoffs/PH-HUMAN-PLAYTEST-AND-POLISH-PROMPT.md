# Privateer's Hold · Human playtesting and polish

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
This is standing context for an ongoing conversation. I will play the game
and bring you issues as I find them.

## First response

If I have only asked you to read this handoff, **acknowledge it briefly and
wait for my first report.** No project investigation, edits, launches, tests,
new tracking files or checklist are needed. If I included a specific issue
with the handoff, respond to that issue directly.

## What we're doing

The dedicated Sol trials are over. We're back to regular development, polishing
the existing **Explore Privateer's Hold** experience before PH-21. I want to
play from the title screen to the exit and decide how the dungeon feels.

I may report movement, climbing, combat, enemy behavior, magic, Inventory,
loot, doors, the lift, lighting, sound, music, the automap, menus, rest,
saving or loading. These are examples. Let my reports determine the order.
The exterior exit, return and visit reset are planned PH-21 work. Reaching
the arch is a useful stopping point for now. Leave exterior work, other new
features and the formal PH-25 checkpoint for separate assignments.

## When I report something

- Accept informal descriptions, screenshots, clips and comparisons with
  Daggerfall Unity (DFU). I don't need to fill out a bug report. Use the
  evidence and current project first. Ask a short, specific question only
  if the answer would materially change the diagnosis or fix.
- Treat a clear bug report or requested adjustment as permission to investigate,
  fix and verify that issue. If I ask how something works, ask for an opinion
  or say to investigate only, answer that question and wait before editing.
  If I say I'm collecting notes, keep them in the conversation until I ask
  you to tackle them.
- Work on one issue or a small related group at a time. Keep unresolved items
  visible if I give you several. Flag unrelated discoveries briefly and leave
  them alone. Distinguish a defect from a preference or unfinished feature.
  Explain any material gameplay or architecture decision before changing it.
- Protect my active play session, saves, settings and mods. Use isolated test
  storage. Don't close or restart my running game, take input focus during
  play or overwrite my test state. Tell me if a change needs a relaunch or
  fresh visit to see it.

## How to handle each fix

Follow [AGENTS.md](../../../AGENTS.md). Check the current working tree and
trace the reported behavior through the actual input, owner and presentation.
Use the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) to locate the
relevant PH row, task, approved rules and latest evidence. Older entries
describe earlier builds. Read only what the issue needs.

Use the [UI polish skill](../../../.agents/skills/fast-ui-polish/SKILL.md)
for small visual iterations, [regression diagnosis](../../../.agents/skills/diagnose-regression/SKILL.md)
for previously working behavior and [DFU tracing](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
when comparison helps. Match the intended feel while preserving approved
differences. Moddability is the highest priority. Fix the responsible shared
behavior where appropriate and keep dungeon-specific choices in data.

Follow [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
and [performance guidance](../PERFORMANCE_ENGINEERING.md) proportionately.
Keep physics at 60 Hz. For a hitch or recurring cost, compare the same action
and relevant workload before and after, checking that the intended behavior
survives. For a visual tweak, show a focused rendered result where useful.

Start with the smallest meaningful check, then verify the affected ordinary
route. Cover interruption, input focus, mod overrides or save/load when the
change touches them. Reuse valid evidence and update the affected records.
Leave all changes uncommitted. Comprehensive verification, broad sweeps and
exports remain deferred until explicitly authorized.

## After each issue

Keep your reply brief. Tell me what changed, what you verified, any remaining
uncertainty and the shortest way to check it in-game. If I give feedback on
the result, refine that change. Let me judge appearance and feel. Wait for my
next report instead of starting another task. When I say the pass is finished,
summarize what remains and how it affects moving on to PH-21.
