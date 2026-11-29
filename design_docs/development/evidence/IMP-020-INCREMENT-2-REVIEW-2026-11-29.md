# IMP-020 Increment 2 — focused human review

Execution status and final report/capture links are in the
[increment evidence](IMP-020-INCREMENT-2-2026-11-29.md). This review does not accept
the increment or parent task on the user's behalf.

## View the rendered course

Open the retained, reviewed capture in your default image viewer from PowerShell:

```powershell
Invoke-Item -LiteralPath 'C:\Godot\Projects\Daggerfall_GD\main_project\tests\.runs\verification-rendered-f08effd2b76e43279c2f1dea5018fa43\project\tests\.runs\scenario-1\sensing-course.png'
```

This opens the six-stage diagnostic image for the review points below. The
automated verification command in the next section uses a hidden Godot window
and exits after saving its capture; it does not leave a game window open.

## Reproduce automated verification

From PowerShell, including a terminal opened outside the repository:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_rendered.ps1' -Suite npc-sensing -Fixture npc-sensing-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
```

The maintained launcher creates disposable storage, runs the bounded course,
saves `sensing-course.png` alongside its result, and starts a fresh preference
verification process. It prints the exact report path. The headless command is
the same with `verify_headless.ps1`. Run heavy checks one at a time.

This is a reproducible settled trace and capture, not an interactive pursuit or
combat demonstration. The exact roster and source/input identities are retained
by the report. No exports are required merely to inspect this increment.

## Review points

1. All diagnostic rows and the limitation note should be readable, with no live
   vitals HUD overlapping them. Two green NPC capsules and the blue actual player
   capsule should be visible on the right. Neutral art is intentional.
2. Accepted sight supplies an exact position. The wall stage retains the previous
   sight history with a reduced pursuit budget and no fresh contact. Door hearing
   supplies an approximate area and preserves exact visual history separately.
3. Local retaliation retains an impact area rather than copying a hidden live
   attacker position. A higher score switches target without changing teams or
   authorizing a hit. The final pursuit row has no destination, zero remaining
   budget and `prior true`.
4. The report's stock-handler checks separately cover live infighting application,
   rejection, failed saving, Save retry and fresh-process application. These use
   actual control signals/owner interfaces; they are not a physical mouse,
   keyboard or controller qualification claim.
5. Treat real CHAR/MOVE/LOC/TIME/RULE geometry and clocks separately from controlled
   concealment, relationship, marker and hostile-outcome inputs. No real MAGIC,
   movement toward intent, attack, kill/loot/rest outcome, native NPC SAVE, full
   gameplay entry or M2 readiness follows from this review.

User review/acceptance remains open. Report any incorrect stage, unreadable row,
unexpected target/precision or preference behavior against this specific course.
