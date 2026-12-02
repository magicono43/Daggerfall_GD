# P1 ordinary-play review — 2026-12-02

Run `main_project/project.godot` normally in Godot 4.7.2 with the existing
development storage. Configure the classic source if requested, then continue
to the normal title. No fixture file or diagnostic launcher is required.

This checklist is **pending human review**, separate from simulated checks.

1. Find **Start M2 Encounter** and read its authored-actor/bounded-area limits.
   New Game should still open the character creator.
2. Select the M2 action. Check covered initialization, then textured cave geometry
   and the actual player's vitals. No falling or movement should occur while
   covered. The north-facing opening is the documented DFU baseline.
3. Use WASD and mouse look. Walk into a wall and around the reachable opening
   area. Check collision and that the camera follows the same player capsule.
4. Press Escape, open Settings and change a view/HUD option. Check HUD hiding,
   readable controls, frozen world and pose. Resume, look and move again; normal
   gameplay should have no placeholder shell controls over it.
5. Return to Title and confirm discarding this unsaved session. Start again;
   check a fresh actor/opening pose and no duplicated bodies or stale input.
6. Confirm the P1 labels are honest: combat/opponents, loot and dungeon save/load
   are pending. New Game's full-entry limitation remains separate.
7. Quit through the stock controls. Relaunch normally and confirm persistent
   source/preferences reach the same title and M2 action. There is no durable
   P1 gameplay progress yet.

Record any failed step and observed behavior before accepting the increment.
