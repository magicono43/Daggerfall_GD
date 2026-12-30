# M3 playtest 01 · Assignment H · Dungeon automap

Implement [Assignment H, report #14](M3-HUMAN-PLAYTEST-01-AGENT-TASKS.md#h-dungeon-automap) in `C:\Godot\Projects\Daggerfall_GD`, Windows, Godot 4.7.2. Deliver **14a, 14c and 14d** through the real dungeon map. **Investigate 14e and report the options. Leave door visibility unchanged.** Preserve [G’s accepted pointer focus work](../evidence/M3-PLAYTEST-01-G-2026-12-29.md) for 14b, including editor focus, and [F’s indoor World Map rule](../evidence/M3-PLAYTEST-01-F-2026-12-29.md). [M3 remains open for human playtesting and M4 stays on hold](../MILESTONES.md#m3).

## Starting point

Follow [AGENTS.md and Default UI fidelity](../../../AGENTS.md#default-ui-fidelity), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md) and the shared playtest rules. Recheck HEAD and local changes against `647098e5`. Read [IMP-026](../tasks/IMP-026.md), [LOC-018](../../design/systems/LOC/LOC-018.md), [LOC-019](../../design/systems/LOC/LOC-019.md), [UI-019](../../design/systems/UI/UI-019.md), [UI-004](../../design/systems/UI/UI-004.md), [UI-005](../../design/systems/UI/UI-005.md) and the [decision history](../../design/GAMEPLAY_DECISIONS.md#ui-019-interview-decisions). Start from the [automap contract](../../../main_project/scripts/loc/AUTOMAP.md), [December 19 comparison](../evidence/PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md#reference-and-comparison) and [accepted note and teleporter behavior](../evidence/IMP-026-3-NOTES-2026-12-24.md#stock-comparison-and-differences).

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) and [fast-ui-polish](../../../.agents/skills/fast-ui-polish/SKILL.md) before editing. DFU paths start at [pinned Assets/Scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/), Godot paths at `main_project/scripts/`. Trace the remappable V action through `session/session_shell.gd::open_automap`, the active provider, [automap_view.gd](../../../main_project/scripts/ui/automap_view.gd), controls, LOC projections and teardown. Keep building, town and travel maps working. No full PH walkthrough, debug-only implementation or unrelated redesign.

## 14a · Correct the green micromap pixel

The player saw green at upper left where DFU showed lower right within the same block. There are two markers. Compare `Game/PlayerEnterExit.StartDungeonInterior`, `Internal/DaggerfallDungeon.FindMarkers`, `Utility/RDBLayout` and `Game/Automap.UpdateMicroMapTexture`. DFU can spawn at EnterMarker (flat 8) while green uses StartMarker (flat 10) in the starting block.

These **source-derived predictions** use [PH’s authored layout](../../../main_project/content/scenarios/ph_geometry_layout.json), placement 00001, a 2048-unit block and the current five-block footprint. Verify independently in the running game. Pixels are zero-based from the top left of the 14×14 source image.

| Landing | Record | Classic X, Z | Half-block | Pixel |
| --- | --- | --- | --- | --- |
| New Game opening | 00216 | 510, 1672 | (0, 1) | (4, 8) |
| Ordinary dungeon start | 00118 | 1135, 496 | (1, 0) | (5, 9) |

[LOC ensure and projection](../../../main_project/scripts/loc/automap.gd) currently use the downward ray at physical arrival for both the 3D arrival and green pixel. Follow `loc/dungeon_markers.gd`, `dungeon_assembly.gd::automap_sources`, generated `data/classic_dungeon_layout.gd`, `loc/automap_index.gd::half_block` and `ui/automap_overlay.gd::micro_image`. Resolve the validated effective start through LOC. Respect placed transforms, floating origin, negative flooring, padding and the single Y flip. Expose only the permitted coarse cue. Keep raw marker details private and retain current disclosure gates. Define deterministic behavior for missing or ambiguous starts using the existing permitted arrival where available. Never retarget a bound arrival request to obtain a display position.

Preserve physical entry, 3D arrival and beacon targeting, return routes, SAVE, full footprint, point sampling, border colors and red precedence on overlap. No PH-specific offsets or global flip. Verify with red clear of green, on ordinary return, in another real layout and with negative/boundary coordinates. Keep incremental and idle reads cheap.

## 14c · Match the note editor

Trace `Game/Automap.EditUserNote` and `UserNote_OnGotUserInput`, `DaggerfallInputMessageBox.Setup/UpdatePanelSizes/Update`, `TextBox`, cursor, parchment, and localized `youNote`. The 306 width override rounds to 308 in 22-pixel steps, with text panel distances 5 and 8. Verify actual bounds, line placement, glyphs, caret, click and dismissal at comparable scale. The report supplied no dedicated note screenshot. Use available references and source measurements, documenting unverified details.

Replace the generic 304×154 treatment for editing with a compact, centered DFU-style parchment. Inspect `child`, `_text_area`, `edit_selection`, `_child_route`, `submit_note`, delete, rejection and dismissal. Reuse suitable `ui/parchment_entry.gd` styling without importing quantity semantics. Keep help, archive and inspection independent. Fit short text cleanly and allow long or multiline input to wrap and scroll. Preserve the established 500-character stock limit and profile overrides, literal text, IME, Enter for newline, explicit Save/Cancel/Delete, Escape, visible rejection with the draft intact, and G’s `navigation_frame.gd`. Document these differences from DFU’s 50-character field and Return submission.

Keep LOC’s validated segment-local anchors, compatibility, recall and hidden pins. Preserve learned teleporter links, hover, inspection, camera follow, and exact child return. No empty marker from cancellation, implicit discovery, character truncation or movement.

## 14d · Remember the view within a dungeon visit

Implement the player’s DFU-style reopen request as a narrow amendment to UI-019-D02 and rules 3–4. Keep a fresh first open and explicit reset. Reopening the same compatible dungeon should keep the player’s viewing direction and zoom behavior while refocusing on the current player. A child return still restores the exact valid parent view.

- Trace `DaggerfallAutomapWindow.OnPush/OnPop`, per-mode save/restore, `SwitchFocusToGameObject`, reset actions and `Automap.InitWhenInInteriorOrDungeon`. DFU saves the active camera on pop and refocuses both on push. Top view retains orientation and height while replacing horizontal position. 3D uses the previous camera’s distance to the current player along the retained viewing direction. Preserve the active top/3D choice, independent transforms, applicable FOV and render mode. Check stationary and moved-player cases including prior pan. Reset pivots to the player. [Stock settings](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Resources/defaults.ini.txt) set `AutomapRememberSliceLevel=False`. Restore the configured eye-relative slice on reopen. Verify active-view reset and grid/pivot commands independently.
- Godot’s `_saved_camera` only backs up the other mode and is cleared on open, clear and recenter. Trace `_switch_grid`, `_reset_camera`, `recenter`, `command`, `update_camera`, `poll` and close versus forced retirement. Restore before the first visible frame, including compass, grid, slice and picking. Keep one minimal pair of camera values for the current compatible session, dungeon, visit, layout and effective view/profile. Handle origin changes correctly. Use explicit invalidation at committed departure, incompatible replacement, load and retirement, including when the view is already closed. A failed open, stale poll or rejected crossing must not overwrite a good view.
- Follow [state lifetime](../STATE_LIFETIME_POLICY.md). Release the viewport, meshes, holds, drafts, selection, navigation frame, hover, callbacks and unfinished camera motion on close. No SAVE changes, per-dungeon history, retained scene references or closed-map rendering. Preserve ordinary discovery while closed and live simulation under the existing no-pause option.

## 14e · Investigate door rendering only

Compare an ordinary closed and open leaf, a concealed panel and the exit arch in both implementations. Trace `Automap.CreateDungeonGeometryForAutomap` → `Utility/RDBLayout.CreateBaseGameObject`, `AddModels`, `IsActionDoor` and exit handling versus gameplay’s separate `GameObjectHelper.CreateRDBBlockGameObject` → `AddActionDoors`. Check model exceptions and secret geometry individually. In Godot follow source classification, actual disclosure, transforms, materials and picking. Use the cave door (00091), a short landing by panel 00230 with control 00231 and a separate arch fixture. Report what is visible, why, leaks or misleading gaps, and the tradeoffs of retaining or filtering specific kinds. Keep current rendering, obstruction, collision, discovery, interaction and targeting intact. No new door toggle or default change pending player direction.

## Focused verification and delivery

Follow [targeted verification](../TARGETED_VERIFICATION.md) and [reuse unaffected evidence](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10). Use disposable direct starts or short native saves. Keep controlled setup separate from ordinary viewport input, committed owners and results. Extend maintained tests under `main_project/tests/`.

- Replace the old coincidence and cave-green expectations in `automap_micro_cases.gd` with independently calculated pixels. Check texture and final rendered placement. Adapt full-reset assumptions in `ph_automap_cases.gd` while retaining cleanup, scaling, fresh-open and stale-control checks. Test switching both cameras, pan, zoom, pitch, yaw, slice, close, move, reopen, explicit reset and a new visit. Check first draw and settled state.
- Extend `automap_controls_cases.gd`, `automap_marker_input.gd` and `automap_crossing.gd` where needed. Verify mouse, keyboard and selected controller, caret and composition, short/long/localized notes, edit/delete, rejection, cancel, native reload and an actual directed teleporter. Include a shared building-editor check. Compare settled stock renders with DFU at like scale and record timing, cues, focus and evidence limits separately.
- Use the shortest applicable PowerShell 7 entry points below. Run independent headless and rendered checks. Before and after editing use [matched costs](../PERFORMANCE_ENGINEERING.md#local-profiling) on the same rendered cave stage with identical cache, viewport and capture settings. Compare first draw, reopen, idle work, closed walking and released resources. Avoid added per-frame scans, geometry copies or texture rebuilds.

```powershell
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage cave -CapturePerformance
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage controls
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage controls
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-gate
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-markers -ReadRun $gate
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-markers-read -ReadRun $markers
```

Use each preceding crossing writer’s full directory for `$gate` then `$markers` in separate processes. These use the short Castle Masterwing setup. Automap stages `live-door`, `mod` and `writer` (includes a cold reader) are available for affected checks. Add narrow selectors if needed. Serialize desktop focus and timing. Track exact new `main_project/tests/.runs/ph-automap-*` and `main_project/tests/.checks/ph-crossing-*` roots. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).

Update H’s tracker, IMP-026, affected specifications, decisions, contracts and [player/mod guide](../../../main_project/content/geography/MAPS.md#indoor-notes-and-connections). Preserve approval history. Record findings per subitem, changes, commands, IDs, captures, measurements, reuse limits, remaining questions and a short human retest. Leave changes uncommitted for review. No automatic acceptance or gate changes. PH-25, comprehensive qualification, broad integration, regression, performance, stress and platform sweeps and Windows debug/release exports remain deferred pending explicit user instruction and authorization.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md). Trace [stock data](../../../main_project/content/ui/automap.json), [profile resolution](../../../main_project/scripts/data/automap_profile.gd) and `ph_automap_cases.gd::install_automap_mod` through actual consumers. Keep defaults replaceable through validated, backwards-compatible inputs. Support the previous physical-arrival cue and full-reset behavior as opt-ins. Preserve `automap-view-v1` replacement and recovery. Check missing optional fields and strict validation, including nested groups.

Demonstrate an installed `data.automap-profile-v1` contribution to `loc.automap` (`profiles/default`) and a winning loose override. Verify marker source, color and visibility, camera defaults and reopen policy, localized editor text, note limits, controls and artwork. Check changed layout bindings, stable IDs, precedence, provenance, locks, invalid input rejection without partial publication, corrected retry and compatible reload. Fix in-scope findings and repeat affected checks. Report any limits. If shipped DATA domains, resources or counts change, run and reconcile `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`. Check links, `git diff --check` and `& ./tools/validate_documentation_indexes.ps1` for navigation changes.
