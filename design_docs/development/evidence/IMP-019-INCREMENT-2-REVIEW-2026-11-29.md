# IMP-019 Increment 2 — human contact review

Implemented reach/contact is ready for this focused review after the recorded
targeted checks. User acceptance remains pending. This course uses real native
collision, MOVE aim/placement, CORE/TIME/DATA and the polished ITEM inventory;
scenario actor/door state and contact acknowledgements are controlled. No damage,
fatigue/practice/wear, environmental effects or first-person weapon/fist animation
is delivered here. Those remain later increments/owners.

Run from **any PowerShell prompt**:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -ExecutionPolicy Bypass -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_player_attacks.ps1' -ClassicSource 'C:\Games\Daggerfall\arena2'
```

Leave the terminal open until you close the course window. The launcher verifies
a fresh isolated rendered build, waits for its owned window, then compacts the
successful copied build while preserving evidence. It uses invocation-local
execution policy, so neither `pwsh` on PATH nor a permanent policy change is needed.

Use **X** to ready, right mouse to attack, **Z** to choose hand, **Enter** to toggle
the gameplay cursor, **I** for inventory and **Esc** for the normal menu. In Controls,
Press-once is convenient for review; Gesture remains the default. Enter cursor
mode to click arrangement buttons. The right panel scrolls in a smaller window;
keyboard focus follows Finish course into view. Scenario changes explicitly cancel an unfinished
fixture attack. This is a stationary contact room, not full New Game or a movement
course. The human fixture uses stock contact behavior; automated tests separately
qualify authored cap/direction/sweep/wall-stop variants.

1. **Clear cleave:** select Cleave, ready and attack. Purpose stays `enemy`;
   initial order is near enemy then far enemy. The near enemy has two native
   colliders but receives one handoff. An acknowledged contact is not damage.
2. **Reach:** select Reach. Only `inside-surface` qualifies; the farther surface
   remains outside reach. Reach is to collider surface, not its centre.
3. **Gap/wall:** Bars places a bar across the target centre; a reachable waist
   surface can still qualify through the real gap. Wall blocks that enemy and
   selects only deliberate central wall contact. Neither arrangement performs
   a wall/trigger action.
4. **Door policy:** Closed blocks enemies and selects deliberate central door
   contact. Open and Moving allow enemy contacts while retaining interaction
   targetability. Translucency only illustrates the controlled state; explicit
   provider policy decides blocking. This does not demonstrate actual door motion,
   player traversal, bashing or activation.
5. **Deliberate civilian:** Civilian selects one central actor, with no default
   cleave/practice or legal effect. In enemy scenarios, enemy purpose cannot
   fall through to an incidental environment handler.
6. **Aim:** turn with mouse/keyboard before the marker and observe the new forward
   direction. In cursor mode, move the cursor away from centre: stock attacks
   remain camera-forward. Look vertically to move the volume. Aim captured at
   the marker remains fixed for that swing.
7. **Equipment:** open I and use the existing stock inventory to equip/unequip the
   dagger or select an empty/shield hand. Confirm the published portrait and paper
   doll still compose and preparation/source identity update. Close inventory
   and require fresh attack input. Weapon/fist HUD art belongs to Increment 4.
8. **Menus/finish:** Esc/Controls/inventory should show stock UI and hide the
   contact panel. Return to the course, then close its window or choose Finish
   course. Confirm the terminal reports compaction instead of returning early
   while leaving a full build behind.

Automated synthetic input and captured rendered frames are separate from these
human observations and physical-device qualification. Report any discrepancy
with its arrangement, hand/source, selected input mode and attack ID. See the
[delivery ledger](IMP-019-INCREMENT-2-2026-11-29.md) and
[contact contract](../PLAYER_CONTACT_CONTRACT.md) for exact coverage and limits.
Parent IMP-019, real physical settlement/encounter, native SAVE and M2 remain open;
comprehensive checks and exports await explicit user instruction and authorization.
