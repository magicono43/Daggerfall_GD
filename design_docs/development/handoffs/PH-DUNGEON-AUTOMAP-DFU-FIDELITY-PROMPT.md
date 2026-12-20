# Privateer’s Hold — Dungeon Automap fidelity to DFU

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Research the pinned Daggerfall Unity dungeon automap, reproduce its look and
behavior in the playable game, measure and fix performance, then review mod
support and repair the issues you find.** Carry the work through verification.
This is a follow-up to the delivered PH-17 portion of [IMP-026](../tasks/IMP-026.md).

## Player direction · 2026-12-19

- The current map looks washed in yellow, the added buttons have blurry
  lettering, and a strange round compass sits where DFU has a **micromap**.
  Fix all three and examine the whole screen and interaction for other differences.
- **You may revise, replace or delete any part of the current Dungeon Automap
  implementation and rebuild it.** Remove superseded paths.
  Preserve unrelated user work and the approved behavior, data ownership
  and supported mod and save contracts.
- **Use DFU's controls by default.** Remove the extra top row and any unneeded
  stock labels, readouts or buttons. Prefer the original gestures, hotkeys,
  artwork and tooltips. If extra actions really need a visible home, put them
  together behind **one small ☰ button at the top right**. Omit even that if
  unnecessary. Keep optional added controls available to mods. Remove stale
  hit boxes, tooltips and focus stops along with visible buttons.

Follow [AGENTS.md](../../../AGENTS.md), especially Default UI fidelity, timing,
targeted verification and cleanup. Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
You may enlist sub-agents. Useful parallel assignments are **DFU controls, art,
fonts and screenshots**, **DFU rendering, micromap and coordinate conversion**,
and **Godot fixtures and performance baseline**. Give each the player direction
and relevant sections below. Ask for source locations, observations and unresolved
differences. Assign disjoint edits, nominate one person to run demanding tests
and keep timing runs uncontended. The lead integrates the work, judges the
rendered comparison and owns final fixes and evidence.

## Starting point and boundaries

Prepared at `c16413c`. Check current status, callers and launcher first. Read the
[original delivery and mod findings](../evidence/IMP-026-DUNGEON-AUTOMAP-2026-12-10.md),
[discovery follow-up](../evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md) and
[LOC owner and view contract](../../../main_project/scripts/loc/AUTOMAP.md).
Explore Privateer's Hold already supports closed-map exploration, V to open,
moving geometry, notes, native knowledge restore and replacement views. Earlier
functional checks leave visual acceptance open. This assignment supersedes
earlier suggestions about keeping extra controls visible.

Apply [UI-019](../../design/systems/UI/UI-019.md), [LOC-018](../../design/systems/LOC/LOC-018.md),
[LOC-019](../../design/systems/LOC/LOC-019.md), their [approved decisions](../../design/GAMEPLAY_DECISIONS.md)
and [GAD-01/02/03/04/07/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
Consult UI-001–005 and CORE-016 for input, scaling, text, customization and pause.
Keep the pinned tree, `base_data_files/` and external classic data read-only.
Use the existing project media adapters. Keep the assignment to the dungeon
map. Exterior/travel maps, full PH-21 reentry, new teleporter providers, quest
markers, parent tasks and milestone acceptance stay outside it.

## 1. Establish the reference and baseline before changing the game

Trace trigger through dismissal in
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/`. Read actual
implementations, resources, default settings and localized strings. Record
a short source-to-Godot comparison with file/function, measured values,
provenance, licensing, current differences and intended corrections.
Check these leads against the pinned code.

| DFU source | What to follow |
| --- | --- |
| `Scripts/Game/DaggerfallUI.cs` and `Scripts/Game/UserInterfaceWindows/DaggerfallAutomapWindow.cs` | `dfuiOpenAutomap`, Setup, OnPush/OnPop, hotkeys, camera resets, resize, UpdateAutomapView, panel stacking, cursor, focus, click sounds, drag/hold/release, double-click, wheel, left/right actions, tooltips and children. Distinguish dungeon entry, ordinary reopen and building defaults. |
| `Scripts/Game/Automap.cs`, `AutomapModel.cs`, `NoFogCamera.cs` and `Shaders/DaggerfallAutomap.shader` | Follow the active camera and material paths through the final composite. Compare framing, slice plane, surface textures, depth, alpha, water, distance attenuation, current/prior treatment, beacons, picking and notes. Trace discovery separately from display. |
| `Scripts/Game/UserInterface/HUDCompass.cs` and `DaggerfallShortcut.cs`, `Resources/defaults.ini.txt`, `StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv` | Check the compass strip, shortcut defaults, slice and micromap settings, `automapToolTip*` strings, one-second delay, classic glyph metrics, cue timing and input feedback. |

Use available DFU screenshots or a matching local DFU capture where practical.
The older ledger mentions `2026-12-10_22-10` screenshots. Confirm any files
actually available. If a matching DFU image is missing, use pinned art and
source measurements, label the visual comparison limits and keep working.
Compare the same pose, view, mode, slice, UI scale and aspect ratio. Save a
fresh **before** render and timing baseline using the course below. Historical
Godot images are useful for reproduction only.

## 2. Reproduce the stock view and operation

Paths here are relative to `main_project/`. Start with
`scripts/session/session_shell.gd::open_automap`, `scripts/ui/automap_view.gd`,
`automap_overlay.gd`, `automap_compass.gd`, `automap_material.gd` in that UI
directory, and `scripts/av/automap_art.gd`.

**Geometry and color.** Check the real surface and background separately in
all three modes. The current shader mixes `map_tint` into every triangle and
emphasizes edges even in cutout. The profile uses `e1c69c` for current geometry.
Isolate tint, artificial subdivision seams, material conversion, filtering,
color space, fog and transparent compositing before deciding the cause.
DFU's initial view is 3D and its dungeon reset selects Transparent. Verify
camera/FOV, clipping and when each default applies. Match DFU's texture detail,
contrast, slice and depth cues without a global counter-tint. Keep remembered
and current visits distinguishable without relying on hue alone.

**Micromap and compass.** Replace the circle and “N” drawn at `(14,75)` in
`automap_overlay.gd` with a working micromap. DFU has two distinct elements
in a 320×200 layout, over a map panel at `(1,1,318,169)`.

- The overlay is `(0,52,28,28)`. Trace both `UpdateMicroMapTexture` overloads
  and their callers. Check padded square bounds, seven-block minimum, 2×2
  texels per block, point sampling, transparent space, border/inner colors,
  optional yellow style, green entrance and red player order. Check
  `AutomapDisableMicroMap`, `DungeonMicMapQoL` and `DunMicMap*Color` defaults.
  Test a known PH position, movement across a cell, rotation, overlap, resize
  and reopening. Verify signs, origin, half-block rounding and orientation with
  `scripts/data/layout_geometry_frame.gd` and `content/scenarios/ph_geometry_layout.json`.
- Keep the separate camera-driven compass strip in the lower frame.
  DFU's dummy panel is `(3,172,76,17)`. Check actual box, strip, grid, arrows,
  height, rotation and Exit art and hit regions, including shared edges.
  Verify focus cycling and reset against the real handlers. Use `AMAP00I0.IMG`,
  `AMAP01I0.IMG`, `COMPBOX.IMG` and `COMPASS.IMG` through resolved resources.

**Text and operation.** Inspect actual rendered pixels at normal and a second
supported scale. Check the 320×200 fit, aspect correction, pixel alignment,
font selection, sampling, localized fallback, tooltip clipping, notes and any
overflow menu. Trace `scripts/ui/status_view.gd` and `rest_view.gd` for existing
classic font/fallback patterns. Retain accessible pan, zoom, top/3D, pivot,
orbit, height/slice, modes, recenter, inspect, notes, help and Back via mouse,
remappable keyboard and controller. Test child return, multiline note editing,
explicit Save/Cancel, rejected edits, focus and full close. Keep fresh player
centering, approved reset on full close, normal pause and menu audio,
independent holds and supported live play.

**Disclosure.** LOC owns earned geometry, highlights and pins. WORLD supplies
the committed visit and MOVE the player pose. Trace `projection` in
`scripts/loc/automap.gd`, plus `automap_index.gd` and `automap_memory.gd`.
DFU iterates dungeon blocks for its coarse overview. Resolve the footprint through LOC
and keep it separate from detailed exploration. Project only authorized cells
and the valid arrival cue if full coverage would disclose hidden layout.
Document any difference. Never pass undiscovered geometry or raw exit markers
to UI, picking or mods. Opening, rotating and annotating cannot discover,
move the player, advance time or draw gameplay RNG. Preserve note identity and
text, retention, compatibility, stale-request rejection and current SAVE
boundaries. Keep presentation resources transient and release them on close
or retirement under the [lifetime policy](../STATE_LIFETIME_POLICY.md).

## 3. Verify, measure and fix performance

Use [review-performance](../../../.agents/skills/review-performance/SKILL.md)
and [Performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Collect the baseline in step 1. Run PowerShell 7 from the repo root with
disposable storage. Start small and stop dependent checks on failed setup.

```powershell
& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage smoke
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage cave -TimeoutSeconds 310
```

The second command follows ordinary **Explore Privateer's Hold → V → close →
walk → closed and opened cave door**. Check the earned segments, occlusion,
opening purity and closed viewport release. Earlier rendered root
`main_project/tests/.runs/ph-automap-rendered-6a5bf60aaf30411d89e0d9575fe4dc18/`
has `automap-opening.png`, `automap-closed-cave.png`, `automap-open-cave.png`
and 35 passing checks recorded against base `5d6b123`. Keep that root read-only.
Its old `open_usec` times an awaited key press including frame waits.

- Extend `tests/ph_automap_cases.gd` and `tests/automap_ph_route.gd` with
  small selectable coverage as needed. Use the same launcher and separate
  headless/rendered invocations. Select `controls` for real interaction,
  `modes` for all three renders, `reopen` or `child-reopen` for lifetime.
  Inspect captures and check input and sound separately. Compare the first
  opening, a more explored room, top/3D, slice, micromap and a text child.
  Compare full screens and native-size crops of textures, lettering, controls
  and both orientation aids. Correct discrepancies and repeat affected captures
  before delivery. Protect real outcomes when replacing assertions tied to old widgets.
- Compare matched before/after runs with the same engine, renderer, resolution,
  scale, seed, cache state, disclosed set, camera path and sampling. Record
  actual segment counts and compare identical modes separately from any change
  to the default mode. The cave walk can earn different counts across runs.
  Separate cold first-visible latency, warm reopen, open idle, active orbit/slice,
  and closed exploration. Report milliseconds, sample counts, median, tail
  and worst spikes where meaningful, plus draw/mesh or rebuild counts. Time
  actual work separately from the 60 FPS limit, capture and input waits.
  This launcher lacks `-CapturePerformance` and `-BaselineRun`. Add bounded
  opt-in measurements if needed and compare the saved results offline.
- Inspect `scripts/startup/startup_shell.gd` → `core.automap.advance`,
  the always-updating SubViewport, 0.15 s polling, projection copies, material
  compilation, batching and texture churn. Compare sparse and more explored
  states. Keep closed discovery running and live doors/lifts and markers
  current. Avoid redrawing unchanged maps or rebuilding the micromap per
  frame. Fix measured regressions and avoidable costs, then remeasure.
  Retest mode switches and reopen on the actual renderer. Earlier D3D12
  wireframe caused device removal on the transparent path.
- Target any changed owner or restore boundary. `writer` automatically runs a
  separate `reader`. `styles` and `reader` require compatible saved inputs.
  Reuse verified unaffected evidence and record why. If shipped DATA domains,
  resources or counts change, run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
  and reconcile deltas.

## 4. Review mod support and repair it last

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after performance fixes. Trace `content/ui/automap.json` →
`scripts/data/automap_profile.gd` → actual stock consumers and
`scripts/ui/automap_views.gd`. Protect `loc.automap:profiles#default`,
`automap-profile-v1`, `stock.automap-v1` and trusted `automap-view-v1`.
Check existing full profiles and patches, installed and later loose precedence,
localized labels and help, effective bindings, optional controls, relocated art
and hits, camera, color, micromap and replacement view behavior. Keep new
defaults replaceable. Verify malformed settings, unavailable art, stale callbacks,
failed-view recovery and disclosure bounds. Use focused `mod-preview` or `mod`
and relevant `invalid` or `invalid-assets` cases through the same launcher.
Fix problems, add regression coverage and recheck affected stock, mod, visual
and performance results.

## Delivery

Update the IMP-026 evidence and affected contracts. Supply matched,
clearly labeled DFU/Godot comparisons, unresolved differences, before/after
timings and costs, mod findings and repairs, exact run identities and a
quick player review route. Keep human appearance acceptance open. Follow
[task-owned cleanup](../RUN_ARTIFACT_CLEANUP.md) for new exact roots only.
Leave changes uncommitted for GitHub Desktop review. Comprehensive verification,
broad sweeps and Windows exports remain **deferred pending explicit user
instruction and authorization**, including for sub-agents.
