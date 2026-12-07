# Optional FPS counter — 2026-12-06

User-requested playtest aid following the [rat-kiting repairs](PH-RAT-KITING-2026-12-06.md).
The user reports much better single-enemy framerate, with a notable remaining drop
when two nearby enemies pursue. This increment adds measurement presentation only;
it does not change AI or claim another performance improvement.

Started **21:35:09 EST (UTC−05:00)**. Clean starting HEAD
`bdfb16f3bdbfd3bb8462e55b092d138e58da23cc`; preceding repairs were user-committed.
Godot 4.7.2 stable official `ed1daf0bf`, Windows, complete ordinary adapter
composition, disposable storage and read-only classic data. Applied the repository
`implement-increment` workflow. Changes remain uncommitted.

## Delivered behavior and ownership

**Escape → Settings → Show FPS counter** toggles a small white, black-outlined
top-right display immediately. Default off; the choice persists across launches.
It remains visible in pause/settings and at the title, independently of gameplay
HUD hiding, world pixelation or HUD sampling. It uses the current application font
at display resolution, ignores mouse events and takes no keyboard focus.

`presentation/show_fps` is declared as an ordinary live bool through the existing
settings owner. Existing compatible INI files acquire the declared default without
a format change. The stock handler submits the setting and updates feedback from
the owner's result. Application and persistence are distinct: a failed write
keeps the live choice with Retry Save feedback; invalid input or consumer rejection
retains the previous accepted/effective choice. Startup recovery without settings
keeps the counter disabled. No player storage was changed during verification.

`ui/framerate_counter.gd` reads `Engine.get_frames_per_second()` on the render-loop
callback and refreshes text at most four times per second using monotonic real
time. This is engine FPS, not NPC update milliseconds or a promised steady rate.
No simulation clocks, gameplay owners, Data definitions or native SAVE schemas
change. Off hides/clears the label, disables processing and resets its sole
deadline. No frame histories/profiler logs are retained; application teardown
releases the node. Existing settings own the persisted user choice.

Changed surfaces: startup declaration/composition and live toggle, the session's
existing Settings page, the new passive label, a focused maintained HUD course and
its existing launcher. [HUD contract](../../../main_project/scripts/ui/GAMEPLAY_HUD.md)
documents the application lifetime and settings/SAVE boundary.

## Focused checks

Commands: `main_project/tools/review_ph_hud.ps1 -Mode rendered|headless -Stage framerate`.
Each command runs only the counter course plus a separate process settings reader.
It does not invoke the full HUD `check` course, regressions or exports.

The course enters ordinary Explore Privateer's Hold and opens stock Pause/Settings.
It checks default-off/no processing, immediate enable/disable, actual presentation
independently of accepted/persisted values, save failure/disk preservation/retry,
invalid type and consumer rejection. The rendered run clicks the displayed control
through viewport mouse input. After resuming, it checks the actual engine FPS text,
positive sampling, minimum-window containment and unchanged normal input ownership.
The separate reader restores the saved choice into a new application counter.

All roots below are under `main_project/tests/.runs/`:

| Scope | Root / result |
| --- | --- |
| Initial headless development | `ph-hud-headless-d4de8e1e2d0f4323beb349e3008216f4`: 34 counter + 4 cold-reader assertions pass; predates the explicit null-settings recovery check |
| Final rendered | `ph-hud-rendered-7f1a833dd5e546aabb762876fd4ef0a0`: 40 counter + 4 independent reader assertions pass, actual pointer toggle and reviewed gameplay/settings/640×480 captures |
| Final headless | `ph-hud-headless-ac15b9b317e94b8bb55bc0969f571f54`: 35 counter + 4 independent reader assertions pass |

Rendered captures show the FPS at the top right without obscuring the stock
lower-corner HUD; Settings exposes the toggle and saved feedback. Their FPS value
is a sample during this focused course, not a gameplay performance benchmark.
No script errors occurred; the existing Windows root-certificate-store startup
warning remains unchanged and outside this feature.

## Deferred work and cleanup

The remaining two-pursuer slowdown is still open. User playtest acceptance,
comprehensive feature/project qualification, broad regressions/performance/platform
matrices and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**. No parent, milestone or PH acceptance changes.
Final source/artifact hashes and cleanup receipts are retained under
`main_project/tests/.runs/fps-counter-dev/`.

All **83 final-source assertions** pass. Independent audit verifies all 451
runtime source inputs against both final runs, their result/error logs and 21
recovery members. After launchers returned and ordinary engine/decoder inventory
was empty, containment/no-reparse checks and verified archives preceded removal
of **28 disposable files /1,080,961 logical bytes** from the three exact owned
roots. Forty retained evidence hashes were preserved. No copied project/export,
unrelated historical root or external data was changed. Captures, reports,
fixtures and native settings recovery inputs remain; allocated savings are
unmeasured. See `final-verification.json` and `cleanup-verification.json`.

Completed **2026-12-06 21:43:58 EST (UTC−05:00)**. User playtest review remains open.
