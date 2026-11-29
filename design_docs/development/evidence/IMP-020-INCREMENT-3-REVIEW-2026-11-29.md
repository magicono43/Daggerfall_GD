# IMP-020 Increment 3 — visible movement review

Machine results, source versions and controlled-provider limits belong to the
[execution evidence](IMP-020-INCREMENT-3-2026-11-29.md). Human acceptance remains
open. This course uses neutral capsules and actual registered MOVE bodies.

## Launch from any directory

Use PowerShell 7; its full bundled executable path avoids relying on PATH:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_npc_movement.ps1' -ClassicSource 'C:\Games\Daggerfall\arena2'
```

This first verifies a fresh rendered build, then opens a **visible, persistent**
review window with disposable storage. Allow a few minutes for verification and
course preparation. The movement course stays open until closed. Its explicit Pause control governs
course time; desktop focus changes are intentionally ignored in this disposable
review so background preparation cannot invalidate controlled intervals. Normal
gameplay retains its focus pause/input gates. It is different
from `verify_rendered.ps1`, whose automated window is hidden and exits.

`-VerifiedReport 'C:\...\report.json'` can reuse an existing un-compacted, passed
rendered movement build. The launcher checks recorded source and native/build
hashes before reuse; a changed or compacted build requires the default rebuild.
It records the actual native window handle, process ID and a 24-hour retention
expiry in that run's `ACTIVE-HUMAN-REVIEW.json`. Close the window before cleanup.
The copied build is retained for this concrete review only, not as a release.

## Review points

1. Read the panel and the **Enemy**, **Target** and **Held NPC** labels. Green
   capsules are actual registered bodies. White bars show their physical facing.
   The blue controlled target marker relocates every eight active seconds; this
   relocation is explicitly fixture input, not player locomotion. The enemy
   physically travels, faces, detours or waits against the orange collision wall.
2. Toggle **Enhanced Combat AI**. The actual stock settings handler applies the
   change through the settings owner in disposable review storage. Off uses
   classic approach/facing; On permits enhanced strafe/backstep/retreat. Relative
   levels and valid current observations still constrain the selected tactic.
   Automated fresh-process checks separately verify default On and saved Off.
3. **Pause course** suspends eligible course time and movement. Resume revalidates
   the next physical step. **Controlled paralysis** discards voluntary maneuvers;
   clearing it permits reassessment from actual pose. This is a controlled effect
   flag, not a demonstrated real spell or hit. The second actor is deliberately
   held so the moving enemy remains easy to inspect.
4. Inspect the diagnostic elapsed time, travelled distance and tactic. A blocked
   route must not teleport, cross the wall or grant new awareness. The automated
   headless/rendered course also checks steps/slopes/drops, submerged floor walking,
   actual vertical aquatic/air movement, retained hazard contact, temporary
   clearance and door-request rejection/retry. Those checks use real collision
   and explicit controlled media/effect/door facts; they do not demonstrate live
   MAGIC, lock/motion mutation, bash damage, attack cadence or authored door links.
5. Use **Close movement review** to end the disposable course. Report a specific
   incorrect movement, unreadable label or setting outcome against this build.
   Automated signals are not physical-device testing or user acceptance.

The review grants no attack/hit, native SAVE, full WORLD population/streaming or
full game-entry claim. Increment 4, real owners, parent IMP-020 acceptance and M2
remain open.
