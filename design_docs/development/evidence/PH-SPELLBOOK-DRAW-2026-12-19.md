# Opening the spellbook during a bow draw · 2026-12-19

The direct, pausing spellbook suspends an existing bow draw. The user
clarified the [COMBAT-001-D13 decision](../../design/GAMEPLAY_DECISIONS.md)
for this case. Keep holding while the button stays down. Fire after a real
release, including a release while the book is open. This extends the
[bow casting work](PH-BOW-CASTING-2026-12-19.md).

## What DFU does

Pinned Daggerfall Unity 1.1.1, MIT, read-only, relative to
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game`.

* `GameManager.cs` 550–552 posts the CastSpell action on completion.
  `DaggerfallUI.cs` 572–579 opens the book. `UserInterface/UserInterfaceWindow.cs`
  43 and 139–142 default to pausing. `UserInterface/UserInterfaceManager.cs`
  179–215 and `GameManager.cs` 600–621 pause scaled time and gameplay
  input until return to the HUD.
* `UserInterfaceWindows/DaggerfallSpellBookWindow.cs` 96–105, 159–184,
  205–214 and 770–786 use SPBK00I0.IMG, OpenBook and PageTurn, toggle
  dismissal and readying before returning to the HUD. The project keeps
  its existing F shortcut on press, stock controls, art and sounds.
* `FPSWeapon.cs` 123–135 omits the weapon while paused. Its scaled wait
  at 492–545 stops the draw frame and hold ticks. The cooldown deadline
  in `WeaponManager.cs` 205–259 also stops during the menu. Readied spells
  and playing hands continue to take priority after closing.
* `InputManager.cs` 49, 460–515 and 618–620 clear current actions through
  the pause and a short return delay. `WeaponManager.cs` 349–365 can
  consequently see SwingWeapon absent at frame 3. `FPSWeapon.cs` 220–264
  permits StrikeUp to become StrikeDown without resetting that frame.
  This can arm a shot even with Attack still down. That edge is inferred
  from source, sensitive to polling order, and intentionally excluded by
  the user's choice. No Unity runtime or original executable comparison.

## Implementation and lifetime

[Session](../../../main_project/scripts/session/session_shell.gd) asks
[MOVE](../../../main_project/scripts/input/action_input.gd) to detach one
delivered Attack hold before the direct book's gate invalidates input.
The record retains its original contributors, hold identity, start edge
for cancellation reporting and active layer. MOVE observes physical ups
even over the GUI. After closure and its input handoffs the first gameplay
observation or delivery reinstates the same hold or delivers its final
observed release once. A new button press inside the menu cannot join it.
All other input follows ordinary invalidation. A failed opening that leaves
gameplay eligible returns the original hold. An unrelated input gate,
contributing controller loss, focus loss, setting change, owner reset or
retirement removes the suspension. Other menus keep ordinary cancellation.

[Player input](../../../main_project/scripts/input/player_combat_input.gd)
preserves only that suspended draw. COMBAT keeps the existing attack and
timeout until ordinary release, interruption or cancellation. MAGIC still
owns targeting and casting. No new SAVE state, spells, control settings or
assets. Loading continues to cancel unfinished bows into captured cooldown.
The ordinary spellbook route works with the resolved view provider.
Custom view packages and physical devices were not independently exercised.

Before the repair F at 125 ms discarded the draw and began cooldown.
Preserving the draw exposed a second issue. The empty startup Control
captured the held right mouse button, preventing native spell selection.
[The shell](../../../main_project/scripts/startup/startup_shell.gd) now
ignores blank space for GUI hit testing. Child controls still get first
refusal. The first render then showed a bow behind the book.
[First-person art](../../../main_project/scripts/av/first_person_visuals.gd)
now skips the hidden weapon sample while continuing pending frame publication.

No per-frame physical input poll, new timer or catalog traversal. The
ordinary path checks an empty suspension record. Input boundary checks
run on gate and window changes. The retained hold is bounded by the
original physical contributors. While open, the same 125 ms draw now
survives with zero pending gameplay edges and zero cooldown starts.
The book has zero sampled weapon textures in the final capture, down
from one. Costs here measure retained work and visible output, not latency.

## Focused checks and retention

Windows, Godot 4.7.2 stable `ed1daf0bf`, base `9210149` plus the uncommitted
melee and bow casting changes, stock PH bow kit, zeroed 32-byte seed,
opening clock and simulated input. Use `main_project/tools/verify_archery.ps1`
with `-Stage spellbook` independently in headless and rendered modes.

* F and Escape restored the same attack at 125 ms. The five 1152×648
  screenshots in the final rendered root show the early draw, paused book,
  resumed draw, casting hands and full hold. All BGRA pixels in
  `book-before.png` and `book-resume.png` matched. Only `book-open.png`
  changed between the two renders, removing the paused weapon.
* Reopening F and double-clicking Lesser Healing with Attack down kept
  62.5 ms of full-draw time across the cast. Another 500 ms advanced
  the hold without firing. A real release then fired one arrow.
* Releasing inside F, pressing again over the UI and selecting Fire Dart
  gave one deliberate release. After 300 ms aiming and 280 ms of casting,
  no arrow fired at 311.5 ms of bow time. At 312.5 ms one release cost
  one arrow, 11 fatigue and awarded one practice point each for Archery
  and Critical Strike. The UI press started no new shot.
* Focus loss after a release in the book discarded that intent. Inventory
  still canceled an uncommitted draw. Releasing just the mouse in a shared
  mouse and controller hold preserved the controller through F toggle.
  Disconnecting it during the next book canceled without firing.
* The separate headless `casting` check includes the shared input changes.
  The later weapon visibility edit affects the open book only. The final
  spellbook runs checked that presentation and subsequent casting. The
  previous [fresh-process evidence](PH-BOW-CASTING-2026-12-19.md) covers
  unchanged native state and restore. No suspended input is serialized.

Each exact root under `main_project/tests/.runs/` retains source and engine
identities, logs, results, fixtures and applicable captures. The failed
click also left the initial run in the book at teardown. The subsequent
runs closed normally. Windows reported a root certificate store diagnostic
during local startup. All checks used local files.

| Run root | Result |
| --- | --- |
| `physical-archery-headless-d785534dd68e4415a943031ad4fde31a` | Reproduced immediate cancellation and cooldown |
| `physical-archery-headless-fc6355cc91fc49b88cc3161438fdb34a` | Draw preserved, double-click failed with Attack down |
| `physical-archery-headless-ddd999cf7a27438ba2c64ff8e7b5edec` | 245 passed after blank-space mouse fix |
| `physical-archery-headless-af8b5efed6674739a8a648f8eb350070` | 308 passed with controller cases |
| `physical-archery-rendered-fd78470fe1954fd5a8ebc2cbc6b77e56` | 313 passed, inspection found the bow behind the book |
| `physical-archery-headless-5b5c17708e674f92876c9511ac40290a` | 291 passed for casting, targeting, cooldown and retry |
| `physical-archery-headless-42607b75907e4b42842792eab653f468` | 311 passed with explicit art checks |
| `physical-archery-rendered-8c9d50434bc84ae7a37039b26c2b1a27` | 316 passed with five reviewed captures |

After the child processes exited, verified the eight inactive roots, archived
non-cache inputs with verification and released the disposable storage and
caches. Each retains `disposable-inputs.zip` and `direct-compaction.json`.
No historical cleanup. Comprehensive input, archery and casting qualification,
wider regression and platform checks, and Windows debug and release exports
remain deferred awaiting explicit user instruction and authorization.
Parent readiness and milestone acceptance are unchanged.
