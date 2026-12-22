# IMP-015 full-window character creator • 2026-12-21

The user requested the full screen throughout New Game, retaining original
proportions and checking different resolutions. This completes the display
work deferred at [IMP-015 acceptance](IMP-015-ACCEPTANCE-2026-11-27.md).
The [PH-22 entry contract](PH-22-CREATED-ENTRY-2026-12-21.md) and its
remaining [IMP-036 gates](../tasks/IMP-036.md) are unchanged.

## Reference and choices

The local read-only DFU 1.1.1 reference is under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`.
Compared the stock Godot renders against these source dimensions and the
resolved original art. No matching live DFU captures were available for a
pixel comparison.

- `UserInterfaceWindows/DaggerfallStartNewGameWizard.cs` opens race
  selection and pushes or cancels each successive step.
  `DaggerfallBaseWindow.cs` lines 34–49 and 82–88 and
  `UserInterface/BaseScreenComponent.cs` lines 1281–1310 specify a centered
  320×200 native panel, black surround and uniform ScaleToFit. The optional
  retro free-scaling path is outside this request.
- `CreateCharRaceSelect.cs` lines 30 and 61–110 uses the full TMAP00I0.IMG
  and TAMRIEL2.IMG lookup, a centered home province prompt at y=16 and
  confirmation. The prompt matches the pinned Internal_Strings.csv entry.
  Removed the lower 32 native pixel dead strip and the overlapping Next
  button. Named province choices remain available from the menu.
- Compared the CreateChar gender, class generation, question, picker,
  custom class, biography, name, portrait, bonus, reflex and summary
  windows with their existing Godot positions. The design canvas is twice
  native size. All imagery, type, hit surfaces, overlays and nested lists
  transform together. For example, `CreateCharSummary.cs` lines 71–97
  retains reflex selection at (246,95), Restart at (263,147) and OK at
  (263,172), each of the latter two 39×22 native pixels.
- Project-specific review disclosures, extra navigation and diagnostics
  live on classic SPOP.RCI parchment using the replaceable creation font
  (stock FONT0003). The extra menu button sits in unused space or just
  inside the top-left corner at exact fit. F1 opens or closes it. The title
  remains available there and in its tooltip. The setting mark follows the
  seven-pixel square in `UserInterface/Checkbox.cs` lines 127–152.
  Classic hard wraps are joined within narrative paragraphs only for display.
  The extra review pages and tab have no direct DFU wizard equivalent.
- Existing asset, font and text providers remain authoritative. Used
  local DFU source (MIT) for behavior and external user-supplied classic
  data through existing resolvers. No copied resources, new shipped
  records, display preference changes or new dependencies.

The [presentation contract](../../../main_project/scripts/char/CREATION.md#full-window-character-creation)
covers focus, input and lifetime. CORE keeps the window hold and submit
boundary. CHAR keeps the current draft. A replacement page retires its
controls and callbacks. Resize does no work on the providers or draft.
No additional processing history, native SAVE field or migration.

## Resize measurements

Used the same New Game stock map and four client changes in order with
the project canvas stretch enabled. Frame sizes below are approximate
display pixels derived from the recorded logical rectangles. Pixel rounding
depends on the final viewport transform.

| Windows client | Before | After | Unused space per edge |
| --- | --- | --- | --- |
| 640×480 | 552×345 | 640×400 | 40 above and below |
| 1280×800 | 640×400 | 1280×800 | None |
| 1366×768 | 640×400 | 1229×768 | About 69 left and right |
| 1920×1080 | 640×400 | 1728×1080 | 96 left and right |

The old page render generation increased once on each resize (four total).
The new generation stayed constant (zero rebuilds), with unchanged draft,
control identity and focus. The screen's resize signal updates the page,
menu and tab transforms. No idle pass or extra texture copy on resize.
Opening a new page constructs its small menu once. This is a work-count
comparison. No general frame time or startup budget is inferred.

## Focused checks

Godot 4.7.2 stable ed1daf0bf on Windows, stock locked data and real
New Game route, on base `b9cd5ad` plus the changes recorded per run.
Rendered runs used D3D12 Forward+ on Intel UHD Graphics 630. Headless
used a matching synthetic viewport at each client size. Disposable profile
directories, controlled generation material, injected key and pointer events.
The fixture fills a valid custom class and remaining allocations through
the owner between individual button checks. It does not introduce a player
shortcut. See the run-specific source identities, engine hashes, input
descriptions, observation rectangles and individual check results.

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\profile_launch.ps1' -Mode rendered -Stage created-fit
```

Use `-Mode headless` for the independent functional check. The same selector
launches a second process to read the saved setting. Rendered mode writes
`fit-*.png` to the exact run folder printed by the tool.

- The fit selector uses the province map at all four sizes including a
  southern click through the mask, refusal and selection. It alternates
  sizes on later screens. Checked gender, generation method, question
  keyboard input and a single ignition/answer during animation, direct
  class route, confirmation, wheel, End and double-click, skill selection,
  both trait lists, reputation and Help. The menu blocks underlying
  keyboard commands and Back cancels the active nested window.
- Automatic report, manual biography, answer review, portrait changes,
  name and caret through resize, allocation rejection and dismissal, stat
  and skill increments, reflexes, Overview, Career details, History and its
  independent scrolling, editing a face and returning, final focus,
  admitted Begin Game, real PH character and retirement of creator controls.
  The entry check uses the stock OK signal and verifies the existing
  pending and release assertions. The intro preference uses actual GUI
  keypresses, refusal, failed saving, retry and fresh-process application.
  The second process also checks a fresh draft on Restart and title focus
  on Exit. No personal profile or saved character is touched.
- Fixed a lost programmatic paste notification exposed by the new name
  check. Validated pasted text now reaches the same draft editor as typing.
  The fixture injects the paste candidate directly and checks its visible text.
- Stock source comparisons and focused visual inspection cover page framing,
  native control placement, uncut labels and dialog boundaries. The first
  review renders revealed the default theme enlarged some buttons to 30
  native pixels before the control joined the tree. Attaching them before
  styling and sizing fixed the overlap. The test now rejects overlap between
  each review control, its neighbors and the text area, including at 640×480.

The final headless run passed 405 fit and 28 fresh-launch assertions.
The final rendered run passed the same 405 and 28 independently. The
rendered `created-recovery` selector passed 92 checks exercising preflight
cancellation, stale submission, a controlled grant refusal, the visible
reason and focused Retry, then entry with identical decisions. Source
identity rechecks matched the current creator, name, shell and test inputs
recorded by each runner (49, 49 and 48 matching entries respectively).

## Evidence and retention

Each root below is relative to `main_project/tests/.runs/`. Rows are in
execution order. Earlier results are diagnostic and excluded from final
totals. The last fit run has 20 images, including `fit-race.png`,
`fit-custom.png`, `fit-history.png` and `fit-summary.png`. The recovery
run has `retry.png`. The separate `creator-fit-b9cd5ad` directory contains
the small script load probe, log and local retention helpers. A temporary
test type inference error was fixed before the final probe passed.

| Run directory | Observation |
| --- | --- |
| `launch-audit-rendered-c745d1ece3b94b75a01dc99701139e9f` | Before changes, 19 baseline checks and map captures |
| `launch-audit-rendered-8a6d72a573734253997a04df83c09e66` | Initial map fit, 44 passed. Corrected the Close button's minimum height after inspection |
| `launch-audit-headless-729671fc90a24e11b9952d81dc7de626` | Stopped at the name field. The displayed paste had no draft value |
| `launch-audit-headless-ca5f2f720a4b433c90af8f68e183527b` | 340 passed after the paste and menu fixes |
| `launch-audit-rendered-a9d1312cfbfa4edf96e94d6902cb3cfc` | 340 passed. Inspection prompted a smaller tab at exact fit and parchment review pages |
| `launch-audit-headless-51be5d904bf74c13aea2d5eae0f5f4f0` | 375 plus 28 passed with scroll, setting and fresh launch checks |
| `launch-audit-rendered-01444c2549ab4655a749436c088b117b` | 375 plus 28 passed. Inspection showed overlapping secondary buttons |
| `launch-audit-headless-4dfb9c01bb2d4b73a9dd3e500492e51f` | 405 plus 28 passed with new overlap and portrait edit checks |
| `launch-audit-rendered-159c340265494ff2a85f029b2fe93e6f` | 405 plus 28 passed. Final full-window captures |
| `launch-audit-rendered-4e8ca63cc6c14a438c4f68640312df7f` | 92 passed in created-recovery including successful retry |

After the children exited, checked exact paths and activity and verified
the retained archives and member hashes. Removed the two reproducible
geography and layout caches per run. Kept compact reports, logs, screenshots
and disposable profile evidence, including the failed run. The 11 scoped
roots retain 215 files, 61 archive members and 6,909,685 logical bytes
as measured after cleanup. No copied project or export was created.

## Limits

Tested client resizing with the Godot project stretch mode. No change to
the user's OS display mode or fullscreen setting. No separate hardware
controller, IME, high-DPI multi-monitor, alternate font pack or live DFU
comparison. Existing playback and narration providers were preserved.
The cue count check covers question input and a single ignition through
resize. No new listening or clip playback qualification.

The sandboxed headless launcher allows the Windows root certificate store
diagnostic. The one ObjectDB instance reported at shutdown also occurs on
the pre-edit baseline and earlier [PH-22 checks](PH-22-CREATED-ENTRY-2026-12-21.md).
Its origin is still unresolved. Comprehensive creator/project regression,
joint milestone checks and Windows debug and release export qualification
are deferred, awaiting explicit user instruction and authorization.
The historical acceptance and wider opening dependencies remain as recorded.
