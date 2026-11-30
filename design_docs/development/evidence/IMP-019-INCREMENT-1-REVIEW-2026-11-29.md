# IMP-019 Increment 1 — short human review

From any PowerShell prompt, using the installed PowerShell 7 executable:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -ExecutionPolicy Bypass -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_player_attacks.ps1' -ClassicSource 'C:\Games\Daggerfall\arena2'
```

This rebuilds only the focused player admission/timing rendered selection, then
opens a fresh isolated course. Complete composition preparation can take about
a minute. Keep the terminal open until the review closes and automatic compaction
finishes. Logs, reports and a source archive are preserved; failed or still-active
reviews retain their builds for diagnosis. It uses the polished IMP-017 stock
inventory and real stock controls, with controlled WORLD/MAGIC
restriction facts and timing acknowledgements. **No damage, fatigue or practice
is settled.** The course has no stock New Game/world-entry claim.

1. Press **X** to draw and **Z** to switch hands. Check the source/readiness text.
   Empty and shield-selected hands should show natural/unarmed. Open Inventory
   with **I**, equip the supplied dagger/mace/shield and close it. Preparation
   should hide/block the selected source; both timers should progress when play
   resumes. Shield equip selects the opposite hand once; Z can select it again.
2. Press **Esc** for Pause and open **Controls**. Try Gesture, Press-once and
   Hold-to-repeat, applying each.
   Return to play and use right mouse. Gesture needs fresh net motion; backtracking
   alone must not attack. Press-once permits one swing per fresh press. Repeat
   continues only with the eligible hold. Controls/menu/focus transitions require
   fresh input. Use Enter to toggle the gameplay cursor when clicking the course's
   controlled restriction checkboxes.
3. Observe wind-up, one crossed timing marker, recovery and a retained result.
   Changing a mode during a swing must preserve that swing's direction/timing.
   Try a brief tap in Press-once and taps during recovery: rejected taps must not
   fire later. Gesture mouse motion must not rotate the view or replay on release.
4. Toggle controlled paralysis or climbing before a marker. Observe cancellation
   and no later timing acknowledgement from that swing. Clear it and provide
   fresh input. Readied-spell Ready Weapon should abort the uncast state and draw;
   actual casting hides weapons and ignores Ready Weapon.
5. Pause or remove focus during a swing. Eligible time should freeze; returning
   must not create another attack from an old hold. Finish the course or use
   ordinary Quit. Bow-hand preference must reject changes during a character
   session, including pause; it is editable from Controls without a session.

Optional physical controller review: after selecting the controller, Gesture
requires neutral before the initial deflection and each subsequent swing; holding
the stick tilted cannot repeat. The captured stick must not rotate the view.
Automated controller events do not establish this physical-device result.

For reproducible automation, independently callable targeted commands are:

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite player-attacks -Fixture player-attacks-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
& ./main_project/tools/verify_rendered.ps1 -Suite player-attacks -Fixture player-attacks-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
```

Each selection includes a real fresh-process settings check. The review launcher
can reuse an uncompacted matching rendered report with `-VerifiedReport`; it
checks source/build freshness first. It retains an active human build with a
24-hour expiry and receipt. After automated evidence is compacted, omit that
argument to rebuild. Acceptance, real settlement/encounter/native SAVE/M2 and
comprehensive checks/exports remain separate.
