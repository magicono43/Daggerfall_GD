# Privateer's Hold dungeon automap · DFU fidelity · 2026-12-19

[IMP-026](../tasks/IMP-026.md) · [Assignment](../handoffs/PH-DUNGEON-AUTOMAP-DFU-FIDELITY-PROMPT.md) · [Owner contract](../../../main_project/scripts/loc/AUTOMAP.md)

Started 18:04:38 EST and completed targeted work at 19:06 EST on December 19. Base `c16413c` with the existing IMP-026 handoff and task edits. Scoped follow-up to the [December 10 delivery](IMP-026-DUNGEON-AUTOMAP-2026-12-10.md) and [December 12 discovery changes](PH-AUTOMAP-DISCOVERY-2026-12-12.md). UI-019, LOC-018/019, UI-001–005, CORE-016 and GAD-01/02/03/04/07/11 govern this slice.

## Reference and comparison

Read-only DFU 1.1.1, `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets`, Daggerfall Workshop and contributors (MIT, automap by Michael Rauter and contributors). Source measurements below refer to that tree. Classic images, palette, glyphs, sounds and level textures come from the player's local data via the existing adapters. No classic assets or screenshots are redistributed. No original-executable or live Unity comparison is claimed.

| Pinned source | Finding and implementation |
| --- | --- |
| Scripts/Game/DaggerfallUI.cs, dfuiOpenAutomap, UserInterfaceWindows/DaggerfallAutomapWindow.cs, Setup, OnPush, OnPop and Update | Inside, pause and push. The Godot V action dispatches through session_shell.open_automap and the existing requester-scoped window stack. V or Back closes on a fresh press and release, Exit activates on press. The opening release is ignored. Preserve live play and independent holds. Children suspend map input. Camera and focus return with the child. |
| Window ResetCameraTransformView3D, ResetCameraTransformViewFromTop, ActionChangeAutomapGridMode, ActionResetView, SwitchFocusToGameObject | Dungeon reset uses Transparent, looking north from the gameplay eye offset by (0,8,20) m in Godot. The old Cutout view was pitched 55° at 18 m. DFU uses perspective 45° at 21.80°, near 0.3 m. Top is perspective 15°, 150 m above, near 100 m. Far 5,000 m. Independent view transforms and axes share a slice at eye +0.2 m. DFU ordinarily refocuses saved transforms on reopen and uses Cutout for buildings. UI-019 instead requires a fresh default on full close. No building changes. |
| Window Setup, CreateAutomapTextures, UpdateAutomapView, UserInterface/HUDCompass.cs DrawCompass | 320×200 with 1.2 vertical correction. AMAP00I0.IMG supplies frame and initial flat grid even on 3D entry. AMAP01I0.IMG appears returning from top. Map (1,1,318,169), compass dummy (3,172,76,17), 69×17 COMPBOX.IMG with a camera-bearing window on COMPASS.IMG (322×14, 258 columns per revolution). Grid wins x=78. Exit hit width 28 inside 39 pixels of art. No stock top buttons, persistent status readout, circular compass or overflow menu. |
| Window SetupHotkeySequences, ActionMove*, ActionRotate*, PanelAutomap_On*, DaggerfallShortcut.cs, DialogShortcuts.txt, Internal_Strings.csv 874–888 | Arrow pan 50 m/s, Ctrl moves the axis 10 m/s. Alt rotates around the pivot at 150°/s. Shift turns or tilts at 50°/s. Page keys change height, Ctrl changes slice, 25 m/s. Wheel moves 6% of the distance to the eye. Keypad +/- zoom, */÷ and grid wheel change 3D FOV (15–65°). Pan, rotation and slice drags are distinct. Double left edits, double right removes a note or sets axis at hit +1 m, double middle centers. One-second stationary hover uses FONT0003, unshadowed E6E6C8 over 404040D2. Frame activation uses resolved ButtonClick ordinal 360. No repeated hold or wheel clicks. |
| Automap.cs EditUserNote, GetRayCastNearestHitOnAutomapLayer and SwitchFocusToNextObject | DFU's “You note:” prompt uses 50 characters. Keep the published project limit, explicit multiline Save/Cancel, stable segment-local anchors and retained text. No empty Ctrl-double-click marker. Ctrl-click inspects. Tab/compass cycles valid arrival, pivot and player. Pick only earned front faces below the plane and visible pins. Upper context does not block editing below it. DFU raycasts enabled renderers separately from shader clipping. |
| Automap.cs UpdateMicroMapTexture, Window Setup / ResizeGUIelementsOnDemand, Resources/defaults.ini.txt 149–161 | DFU calls on push and debug teleport. Square transparent point raster, 2 texels per axis per block, side 2×max(7,span+2), block offset 1−minimum. B border FAB403FF, inner D487D0FF, optional yellow, green then red. Enabled, QoL on, remember/max slice off. Dummy native panel (0,52,28,28). See the measured parent placement below. Classic 2048 units ×0.025 m = 51.2 m. Godot north is −Z. The camera never rotates this raster. |
| Automap.cs SetupBeacons, AutomapModel.cs, NoFogCamera.cs and Shaders/DaggerfallAutomap.shader | Procedural unlit red player pointer and column, blue camera-facing pivot arcs, green disclosed arrival. Approximate the dimensions of model 99900 and DFU prefabs. Current textures have a white multiplier. The old 14% warm mix and 22% extra at every subdivision edge are gone. Preserve nearest atlas wrapping, cutouts and source color conversion. Below the slice, attenuate by height difference /20 capped at 60%. Above it, remove, show original wire edges or blend at 0.75. Prior exploration combines grayscale with hatching. PH is dry. No new water provider. |

The user supplied both references in `Desktop/UI Polish Images Archive/Dungeon_Automap` (22-10 and 22-10_1 PNGs). The first shows a close north view and the second a westward overview. Their exact Unity player pose, history and camera parameters are unavailable. The initial PH cave and pillar room are different positions. The comparison uses the original dimensions and source-based estimates. No image was used as in-game artwork.

## Evidence boundaries and image coordinates

All runs below are disposable local roots under `main_project/tests/.runs/`. Paths below are relative to that folder. The launcher records git base, engine and effective file SHA-256 values alongside each fixture, logs, result and child exit. Engine 4.7.2 ed1daf0bf, Windows, Forward+ D3D12 on Intel UHD 630 where rendered. The launcher locks and verifies the classic PH sources. Separate app-data roots, DATA opening clock, fixed 32 zero seed bytes, 60 FPS cap. The Windows root certificate store warning was present on both builds and is the launcher's existing exception. No historic run was changed.

Both user images include the Windows title bar. Compare image 1 below y=30 with the 1276×800 capture, image 2 below y=33 with the westward render (7 pixels taller). The absolute reference landmarks include the NW junction near (438,318), the foreground column and the right stairs. The close camera looks north at the character, the overview orbits 76° towards west and pitches down to 39.8° with 30 normal outward steps. These are fitted estimates. PH's normal Explore entry is the cave. Two attempts at a longer approach stopped at the second stair near (40.5,7.31,−10.9). They cannot establish through traversal. The focused `room` case uses the existing DEV marker-only block to request a separately checked sole at (13.8,12.8,−28.8). No PH source, collision, actor, gameplay visibility or earned-state edits. The landing can affect which entrance is shown. Only the explicitly labeled prior/current preview alternates styles on a detached projection. No phantom visit is introduced.

The original screen in `ph-automap-rendered-e70d4684e6fd42dfbb72363a304736f8/automap-opening.png` shows the extra row, circle, steeper Cutout and warm tint. A visible old floor crop (544,267,21,22) has mean RGB 111.5/101.6/92.3. View and samples differ, so this is symptom evidence only. On the revised opening, a floor crop (553,369,27,10) is identical in Cutout and Transparent at 62.3/62.1/69.1. In the first comparison pass the undisturbed stone background averaged 100.3/100.5/113.5 versus the reference 99.6/99.8/112.8. At source scale the toolbar matched 73,112 of 81,016 RGB pixels and the compass 15,160 of 15,640. Differences include fractional raster edges and strip registration. The exact reference camera and sampling grid were inferred.

### Color and sampling audit

DFU's `Automap.cs:2012` creates a fresh solid-clear camera. The `Scenes/DaggerfallUnityGame.unity:1524` camera provides the reference clear value 49/77/121 with zero alpha. This is an inference about the new camera. `ProjectSettings.asset` selects linear color. `DaggerfallAutomapWindow.cs:1130–1133,1300` uses a RenderTexture and ARGB32 readback. `DaggerfallAutomap.shader:141,285` blends SrcAlpha and OneMinusSrcAlpha with .75 alpha above the plane. On clear this produces RGB at .75 of the source plus .25 of the clear color and **.5625** alpha before the final UI composite. The Godot pass models that result on a transparent black map target. Surface sampling uses AV's original atlas and source sizes, floor/fract wrapping and nearest texel centers. Standard and enhanced texture-array bindings follow the resolved material. There is no added scene lighting, tone filter or gameplay fog. Floor attenuation uses linear RGB. No opaque global tint compensates for transparency.

In `ph-dfu-modes1` before the clear-color fix, changing the background to black at identical near camera reduced the upper crop by 25.4/25.3/28.7, one quarter of 100.9/101.1/114.1 bare stone. `ph-dfu-room3` showed the resulting brown upper wall. The first clear correction in `ph-dfu-room4` still multiplied linear color by coverage again. Retaining the final coverage and accounting for this multiplication on the transparent pass only corrects the residual loss. D3D12 uses an opaque clipped pass and a second blend pass without discard or depth writes. This avoids the reproduced device loss. Multiple overlapping translucent faces can still sort differently from DFU's depth-writing path. Wire uses the original edges in screen space with an opaque blended line. Remembered faces retain accessible hatching in addition to grayscale. Upper water coloring cannot be compared here. PH supplies no submerged map surface.

### Final comparison

Open the original user PNGs at native size. Use the following files under `ph-dfu-full-room` as counterparts. The earlier `ph-dfu-room6` measurements cover the same scene and 1,394 discovered leaves before the micromap adjustment.

| DFU state | Stock Godot capture | Observation |
| --- | --- | --- |
| 22-10, north, Transparent | [automap-pillar-north.png](../../../main_project/tests/.runs/ph-dfu-full-room/automap-pillar-north.png) | Fitted character at (13.803,13.71,−28.652), eye +.70, slice 14.61. The wall junction, floor, stair, red pointer and toolbar align closely. Disclosed fragments around the right pillar, stair and corners leave visible gaps. |
| 22-10_1, west, overview | [automap-pillar-overview.png](../../../main_project/tests/.runs/ph-dfu-full-room/automap-pillar-overview.png) | Distance 122.83 m. West strip and projected wall angles are comparable. Less of the room and no full lower loop are earned. The upper end of the red beacon clips at the panel edge. |
| Source-defined changes | `automap-pillar-{cutout,wireframe,transparent,raised,top}.png` and `automap-prior-current-controlled.png` | The map draws only compatible triangles. The wall disappears above the plane in Cutout and its source edges remain in Wireframe. Raise the plane to see the unblended surfaces. No matching Unity user captures for these states. |

Mean native RGB, rectangles (x,y,width,height) in the first user image. Use x+4 and y−30 for the fitted map crop. Do not shift the frame.

| Region | DFU | Godot |
| --- | --- | --- |
| Floor (446,483,474,175) | 54.6 / 56.0 / 60.2 | 54.8 / 56.2 / 60.4 |
| Lower wall (664,270,221,40) | 62.5 / 59.1 / 53.6 | 61.8 / 58.6 / 53.7 |
| Upper wall (664,72,221,162) | 80.9 / 81.9 / 93.7 | 80.6 / 81.7 / 93.5 |
| Upper correction probe (506,87,106,162) | 80.3 / 81.6 / 93.8 | 71.8 / 68.6 / 67.2 → 75.6 / 77 / 87.5 → 80.3 / 81.7 / 93.8 |

Both pointers span 60 px. The pivot spans 92 vs 93 px and remains slightly brighter (mean blue 149.8 vs 168.1). The first implementation showed only one cell near x117–130 y288–303. The player's follow-up supersedes that restriction. The full dungeon block outline is visible at first open. Walking from (12.75,.903,−41.8) toward (21.03,.91,−19.43) changes the half-block (0,1) to (0,0). The north-up raster remains separate from the rotating bearing strip. Only the physical arrival is eligible for a green marker. At opening it coincides with the red player, which draws on top. The raw DFU start/exit marker may differ.

### Full dungeon footprint · player clarification, 2026-12-19

LOC now collects coarse coordinates and a border flag once per placed block during dungeon assembly, before the model loop. This covers placements without visible or drawable surfaces and drops the per-source descriptor and the per-disclosed-triangle cell calculation. The matching layout index receives the cells on attachment for both fresh and restored entry. UI and replacement views receive a detached copy. Geometry, picking, note anchors, highlights and entrance checks still use compatible discovery. There is no additional discovery or SAVE field. The PH center is (0,0) with four B neighbors, giving 2×2 texels per cell on a transparent 14×14 raster. Rotated or free placements use the transformed block center and interior wins for stacked cells.

The dummy in `DaggerfallAutomapWindow.cs` lines 383–392 uses (0,52). DFU copies its rectangle to the parent. Lines 1091–1096 resize the overlay but the custom-screen branch assigns position to the main panel again. Both supplied images place the cross at a different effective inset. Use (32,60,28,28) on the fitted Godot 320×200 canvas, measured from the reference pixels. Keep the position customizable. Explicit mod rectangles remain unchanged.

The 40×48 px cross in the first DFU image spans x224–263, y318–365 including the 30 px title bar. In the second image it spans x223–262, y321–368 with a one-pixel horizontal crop and 33 px above the game. The current Godot views both span x224–263, y288–335 in the 1276×800 client. Both match the normalized extents. Nearest sampling differs by one pixel at an internal edge. The Godot border uses the pinned FAB403. The captured DFU border reads FAB401. The reference's separate green square is absent where the permitted arrival coincides with the player.

[Opening](../../../main_project/tests/.runs/ph-dfu-full-cave/automap-opening.png) and [cave walk](../../../main_project/tests/.runs/ph-dfu-full-cave/automap-closed-cave-3d.png) show the complete outline at the two player locations. The rendered cave course recorded 61 → 426 → 475 earned triangles while the footprint stayed at five cells. Each idle sample requested 0/32 viewport draws and each active pass 32/32. The median owner poll was .045 ms at opening and .044 ms after exploration. First draw took 314.415 ms and warm reopens 36.230, 35.539 and 35.144 ms. The previous `ph-dfu-cost3` observation was 272.108 ms cold. The two additional discovered leaves at each stop change the population hashes, so these observations do not establish a timing trend. The fixed workload comparison is five placement inserts for 365 geometry sources, zero per-triangle cell lookups during projection and zero footprint copies while idle.

### Workload and measurement method

`startup_shell` continues `core.automap.advance` when gameplay is eligible. No extra scans or frame-by-frame mesh copies when closed. One viewport per opening, released on close. Continuous redraw or a fixed lower refresh rate would still redraw static frames. The chosen view requests one draw on changes and checks live state every 150 ms. Stable LOC knowledge, visit and mechanism revisions permit a pose-only read. Untracked providers continue reading transforms. A changed knowledge revision returns one complete projection. Disclosed leaves are grouped by placed part and visit style. Only changed group membership rebuilds a mesh. Programs are shared by sampler within the opening. Marker meshes move independently. The coarse raster is keyed by the visible cells and half-cell markers. Moving the camera does not rerasterize it.

Use `review_dungeon_automap.ps1 -Mode rendered -Stage cave -CapturePerformance -TimeoutSeconds 310`. The opt-in observer samples 24 consecutive explicit polls, then 32 frames per idle and rotating/slicing case after eight warm-up frames. Same 858×547 SubViewport, eye-independent pivot at MOVE position, 18 m, 55° pitch and 55° vertical FOV, one degree and .02 m per step. Compare Cutout to Cutout separately from the changed default. In `ph-dfu-cost1` the observer mistook the retained UPDATE_ONCE node property for a new request after the server consumed it. Its stale constant GPU samples and failed idle assertions are excluded. The corrected observer acknowledges an already drawn one-shot at frame_post_draw and counts subsequent requests. It never suppresses a continuous update. No observer in stock play. V to frame_post_draw includes scheduling and rendering, excludes screenshot readback, and is separate from key submission and measured viewport work. It is not a GPU-present timestamp. Warm reopens hold the same population. Timers use milliseconds. No whole-frame speedup is inferred.

### Matched runs

Before `ph-automap-rendered-e70d4684e6fd42dfbb72363a304736f8` and after `ph-dfu-cost2`. Exact disclosed ID digests match at each measured pose, 59 (`2dd1cdb360c5…`) at (12.75,0.903045,−41.8) and 473 (`218825e79ef3…`) at (21.03356,0.91,−19.43178). Both walked through 424 at the closed cave door. Both used 365 placed sources and 43,675 leaves. Two and seven groups/materials respectively. Each cell lists median / nearest-rank p95 / maximum ms where applicable.

| Work | Before Cutout | After Cutout | After Transparent |
| --- | --- | --- | --- |
| Idle draws, sparse / explored | 32 of 32 each, GPU 1.000 / 1.226 median | 0 of 32 each | 0 of 32 each |
| Poll, sparse (24) | .510 / .849 / .871 | — | .045 / .057 / .134 |
| Poll, explored (24) | 3.542 / 4.451 / 4.724 | — | .045 / .058 / .106 |
| Commands, sparse (32) | .138 / .389 / .420 | .098 / .129 / .195 | .093 / .269 / .278 |
| Commands, explored (32) | .170 / .551 / .571 | .099 / .295 / .299 | .131 / .324 / .348 |
| Render CPU, sparse (32) | .057 / .109 / .166 | .066 / .103 / .106 | .069 / .156 / .264 |
| Render CPU, explored (32) | .073 / .186 / .186 | .074 / .281 / .293 | .079 / .217 / .304 |
| GPU active, sparse (32) | 1.049 / 1.091 / 1.092 | 1.051 / 1.169 / 1.198 | 1.222 / 1.352 / 1.414 |
| GPU active, explored (32) | 1.295 / 1.345 / 1.346 | 1.358 / 1.474 / 1.506 | 1.581 / 2.634 / 3.068 |
| Visible active draws, sparse / explored | 2 / 6 | 4 / 9 | 6 / 15 |
| Closed LOC advance (561) | .590 / 1.151 / 2.252 | — | .574 / 1.009 / 2.146 |

Poll and closed work are mode-independent. Paused stable reads scale independently of the disclosed list. Live revision changes still cost a walk over the visible entries. Closed rendering resources were absent on all 553 and 554 observed walk frames. Fresh index preparation 1210.272 → 1179.318 ms, lookup 73.419 → 74.114 ms and main-thread join .576 → .430 ms are individual observations of nested and overlapping tasks. The two or three marker meshes and visible upper passes cost extra draws while moving. No new per-leaf draw or global renderer setting.

The first V to draw increased from 202.557 to 321.450 ms (one cold application process per build, key submission .188 and .172 ms). Three warm reopens were 39.739, 32.207, 32.194 vs 35.152, 36.441, 58.049 ms. Cave door before/after opening 33.192/24.701 vs 27.292/27.374 ms. The new first view uses two independent passes and new marker materials. Shader creation is shared by sampler during an opening. There is no hidden viewport or prewarm at startup. Process and shader caches are isolated per root, OS/driver warmth is uncontrolled. These first-use observations include waits and cannot isolate compilation.

**Post-repair repeat, `ph-dfu-cost3`.** Same two population hashes, poses and draw counts. Zero idle requests in each 32-frame sample. Active draws in all 32 frames. Closed viewport absent on 553/553 frames. Cold default Transparent V to draw 272.108 ms including .163 ms key submission. Warm 36.649, 36.947, 36.069 ms. Closed/open cave 27.923/27.165 ms. Prepare 1195.318 ms, grid 71.675 ms, join .610 ms. The first visible frame remains slower than the old Cutout opening, about 70 ms on this repeat. This is the main outstanding performance cost. Reintroducing a single mixed discard/alpha pass risks the reproduced device failure. Keeping a dormant scene or shifting shader creation to dungeon entry would add work for players who never open the map. Retain the independently tested split, per-opening shader sharing and one-shot draws. First-use driver/compilation cost is not isolated.

| Final repeat | Sparse | Explored |
| --- | --- | --- |
| Stable poll (24) | .045 / .055 / .136 | .045 / .068 / .105 |
| Cutout commands (32) | .213 / .359 / .361 | .306 / .423 / .473 |
| Transparent commands (32) | .121 / .352 / .385 | .193 / .455 / .465 |
| Cutout GPU (32) | 1.056 / 1.167 / 2.181 | 1.337 / 1.401 / 1.412 |
| Transparent GPU (32) | 1.134 / 1.280 / 2.659 | 1.575 / 2.875 / 2.911 |
| Cutout render CPU (32) | .064 / .250 / .256 | .071 / .083 / .111 |
| Transparent render CPU (32) | .069 / .264 / .267 | .084 / .218 / .218 |

Closed LOC updates (561) were .542 / .971 / 1.947 ms. Command times fluctuate across both repeats. The strongest verified improvement is the absence of idle map submission and population-independent stable polls. The two discrete timing runs give no guaranteed latency bound.

## Published customization and recovery

The shipped singleton remains `loc.automap:profiles#default`, `automap-profile-v1`. No shipped DATA domain, logical resource or record was added or removed. The launch inventory gate was therefore unchanged. The earlier record is preserved as a test input. Replacement operates by record and patch by top-level field. The profile, targets, classic art and content lock resolve through DATA, media and the existing trusted package boundary. The player-facing contract remains `stock.automap-v1` and `automap-view-v1`.

* The first replacement path disposed the prior view before finding out if the new one could open. An unsuccessful view could leave a pause hold and a stale recovery choice could affect later play. The shell now tests the candidate via the window stack's provisional layer, withdraws the failed hold, preserves the previous view, and fences built-in recovery by the current prompt. Cancel, failure after acquiring a layer, one-opening fallback and retry go through the actual shell. This is a trusted registration fixture. No unrestricted code loading or new script capability was added.
* A missing image originally carried only a domain-level failure. Bind the issue to the declaring field and its contribution token. The installed package with an invalid frame followed by a valid loose scan patch is rejected. Explicit test omission rebuilds the required frame and retains the loose value. A negative numeric scan fails before the menu. Existing locks reject late registration.
* The legacy full profile retains authored camera, controls, tint, plain keys and Shift alternates. Old key and seven-color patches still validate. New optional sections carry navigation, tooltip style and timing, localized prompts and shortcut captions, micromap and extra control visibility. The installed patch sets cap 7 and range 12 m. A later loose scan wins at 10 m. The actual view uses the moved grid/hit near (8,145), 19 m and 49°, Z to rotate, custom solid background, clear and micromap palette, and a 35×35 micromap at (32,55). The built-in fallback retains the owner's published policy.
* Godot inherited button and label minimums initially enlarged mod hits and clipped the Exit replacement. Apply the declared geometry after styling and tree insertion. The revised capture checks all 15 rectangles and the centered translated caption. Stock creates only 11 frame controls. Localized help, placeholder expansion, visible rejection and editable drafts were checked independently. Optional controls do not intercept stock input. Controllers other than the selected device cannot confirm a draft. Modifier changes and controller disconnects release camera commands.
* The art requirement checks target type and the media candidate, including successful decoding. Arbitrary third-party artwork, additional languages, alternate drivers, physical gamepad hardware and live sound perception were not exhaustively qualified. Cue submissions, held-repeat behavior and input events are distinct from visual comparison. The complete block footprint, earned triangles and permitted pins reach the projection. Testing a replacement does not make trusted GDScript a sandbox. No authored teleport traversal was claimed.
* The original profile adapter listed only its own domain. A package could declare a valid new image and still receive “target unavailable” because the automap validator never saw it. Use the registry’s existing selected-values projection for up to four canonical targets. The media owner validates export bytes and provider joins. Authored winners never fall back to a stock decode. Baselines still require a successful image read. The focused mod loads a new 54×38 two-color grid PNG at `asset.automap.fixture.grid` and displays it in a relocated 27×19 control after returning from top. See [the packaged grid](../../../main_project/tests/.runs/ph-dfu-grid/automap-mod-grid.png). This last fix affects candidate selection only. The stock media dictionary contains no package target rows. Runtime surface shaders, controls, saved state and the two measured cave populations are unchanged.

The complete composition's reference counters observed one profile row, one resource and zero package requests in stock. The registry invokes a selector only when the candidate includes that domain. In the package run four canonical targets were requested and one authored winner supplied. Validation saw two records in two resources, including the profile. Detached input copy / validation / release took .154 / 4.524 / .032 ms stock and .211 / 4.126 / .050 ms with the package (one headless observation each). These are validator costs, not overall load times or a trend. File decoding and dependency checking remain with media. No full-catalog copy or change to runtime polling.

## Verification ledger

All paths in this table are under `main_project/tests/.runs`. Counts are focused assertions. The early runs establish the baseline, intermediate observations and failures. Use the final runs for the indicated corrected paths.

| Exact root | Evidence |
| --- | --- |
| ph-automap-headless-11ac9c8f80bf4426862b843ddab13548 | Before, smoke 16 passed |
| ph-automap-rendered-6fce4e8198194df5b45b174d7af66280 | Before, original shader lost D3D12 device 0x887a0005 on the Transparent and reopen course. Access violation. No passing report. |
| ph-automap-rendered-e70d4684e6fd42dfbb72363a304736f8 | Before, stable Cutout baseline, cave 47 passed |
| ph-dfu-owner, ph-dfu-disclosure | Focused headless owner 165 and disclosure 24 passed |
| ph-dfu-smoke1, ph-dfu-modes1 | Headless 40 and rendered 51 passed. Intermediate surfaces before the upper blend and marker corrections |
| ph-dfu-controls1, ph-dfu-controls2 | Rendered 133 then 144 passed. Visual inspection of first pass exposed child button sizing. Second checks panel containment, one-second tooltips, click counts, holds, pointer and keyboard, simulated controller, remap priority, drafts and stack return. |
| ph-dfu-room1, ph-dfu-room2 | Incomplete original approaches at stair. 48/49 and 31/32. Do not count the pillar comparison. |
| ph-dfu-room3, ph-dfu-room4 | Stationary landing 32 and short loop 41 passed. Used to isolate the two stages of upper blending |
| ph-dfu-room5 | Longer comparison course lost player and attempted an aim after death. Added fixture stop. No valid render. Returned to the short loop. |
| ph-dfu-cost1 | 71/75. Incorrect idle observer, excluded |
| ph-dfu-room6 | Rendered 41 passed. Matched lower-hall route, 122 → 1,394 earned leaves |
| ph-dfu-cost2 | Rendered cave 75 passed, matched populations and device-safe switches |
| ph-dfu-mod-owner | Headless owner 205 passed, includes the c16413c full profile and legacy key/alternate handling |
| ph-dfu-art | Headless missing-art rejection 3 passed, before the new explicit-omission assertions |
| ph-dfu-art2, ph-dfu-invalid | Headless 7 and 3 passed, offending reference, omission and unrelated loose winner, invalid range |
| ph-dfu-mod1, ph-dfu-mod2 | Rendered preview 75 passed, oversized optional buttons found by inspection. After correction rendered mod 128 passed including the actual 15 hit bounds, caption, partial open, Cancel, recovery, retry and mod controls |
| ph-dfu-input, ph-dfu-controls3 | Headless 140 and rendered 147 passed. Stock controls and input ownership after final mod and sizing repairs |
| ph-dfu-modes2 | Rendered 56 passed. Source art, three modes, raised and alternate backgrounds, top, marker hover, shutdown and reopen, no device loss |
| ph-dfu-live | Rendered 40 passed including real movement of a disclosed cave-door part while live |
| ph-dfu-save | Headless writer 43 and independent reader 14 passed with the real local generation. Old callbacks rejected. Replaced session and cold process restore the exact map state including the note |
| ph-dfu-restore | Rendered reader 16 passed with the same generation. Eight input files verified against the writer, fresh app-data root. `automap-cold-native.png` shows the retained pin. No discovery or replay on opening |
| ph-dfu-cost3 | Post-repair rendered cave 75 passed at the matched population |
| ph-dfu-art-before-owner | Short headless registration reproducer failed the two dependency checks. Missing package art from the candidate projection |
| ph-dfu-art-after-owner, ph-dfu-final-owner | Headless 210 then 218 passed with real projection, wrong-type rejection, remap conflict and tooltip validations |
| ph-dfu-grid | Rendered mod-preview 94 passed including a package PNG through the published media path after toggling the moved grid twice |
| ph-dfu-final-smoke | First dependency count fixture expected four package requests even without an authored media domain. 40/41. Corrected to check the registry's actual stock path |
| ph-dfu-stock, ph-dfu-final-grid | Independent headless 41 and 91 passed including exact projection counts and the selected package grid |
| ph-dfu-final-art | Headless 8 passed. Missing art and recovery retain their prior behavior with the final selection rules |
| ph-dfu-full-prepared_queries, ph-dfu-full-owner, ph-dfu-full-disclosure | Headless 421, 218 and 24 passed after separating cells from private node and prototype storage. Prepared ray behavior, profile validation, closed-door and stacked-floor disclosure remain intact |
| ph-dfu-full-smoke | Headless 45 passed. The unvisited four borders appear at first V, with only compatible center-block discoveries in the draw and pick set. Includes detached cells, negative coordinates, free and stacked placements and live reads |
| ph-dfu-full-cave | Rendered 77 passed including player movement, marker overlap and separation, door exploration, reopening, idle and active work |
| ph-dfu-full-room | Rendered 41 passed at the same guarded lower-hall landing. 122 → 1,394 leaves. Both 1276×800 comparisons above use the new footprint |
| ph-dfu-full-restore | Rendered independent reader 16 passed. Verified eight inputs from ph-dfu-save against the retained manifest. Restored [the existing note and 46 discovered leaves with the full footprint](../../../main_project/tests/.runs/ph-dfu-full-restore/automap-cold-native.png) before the first exploration frame |
| ph-dfu-full-mod | Rendered mod-preview 99 passed with [a relocated, resized and recolored cross](../../../main_project/tests/.runs/ph-dfu-full-mod/automap-mod-overrides.png) in the replacement view |
| ph-dfu-full-controls | Rendered 151 passed including the stable full cross and texture across real rotation and resize, live updates, selection, note editing, focus and close |

### Coverage and limits

The footprint follow-up began at 19:07:41 EST. Use the `ph-dfu-full-` rows for the changed layout projection, inset and raster. The earlier one-cell captures are superseded. Cold restore reads the unchanged native format. The original media registration, invalid-content and view-recovery evidence still covers those unchanged boundaries. No new domain, resource or record was added.

Use the stage names in the ledger with `& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage controls` or the corresponding headless mode. The focused owner/disclosure scripts run as Godot headless scripts under `main_project/tests`. Each run has its own identities. `writer` starts a new process for `reader`. The native record is still `base/automap` / `automap-native-v1`. Save character knowledge, current compatible highlights, order and durable annotations. No camera, input holds, transient pose revisions, shader handles or scan cursor. Old history formats were not reintroduced.

The final palette publishes the same camera clear RGB previously used directly. Optional controls are absent in stock. The later changes to Help, child labels, control sizing and replacement handling leave the room geometry, atlas, two-pass blend, camera and earned-state comparison unchanged. The fixture and world data for that comparison did not change. Reuse the reviewed hall images. Use the new modes and controls runs for actual stock input, text, camera, cue, hover, backdrop and resize behavior after these changes. See `ph-dfu-controls3/automap-note.png`, `automap-note-resized.png`, `automap-help.png` and `automap-compass-tooltip.png`, and `ph-dfu-mod2/automap-mod-overrides.png`. The text child uses a clipped parchment, classic glyphs, explicit multiline Save and Cancel and controller focus. Tested 1152×648, 1100×650 and reference fit. The second note window checks resizing. The handoff supplies no DFU text child capture.

## Quick player review

1. Choose **Explore Privateer's Hold**, look around the cave with the map closed, then press **V**. The first view is intentionally sparse and faces north. The yellow cross at left shows the full five-block layout. Its red dot tracks the player. Move north toward the cave door and reopen to separate the red and green dots.
2. Hover the compass for a second. Try the wheel, drag with each mouse button, try **Space**, then **F2**, **F3**, **F4**. Right-click the compass to reset the camera. Tab cycles authorized focus targets. The strip follows the camera and the micromap stays north-up.
3. Double-click a known floor, type two lines, save and reopen. Double right-click the pin to delete it. **H** shows shortcuts. Exit, Escape or V closes the map. Full close resets the camera. For the matched hall view use the reviewed `room` captures, since ordinary Explore starts in a different area.

Human appearance acceptance remains open. The unsuccessful stair approach remains unqualified. No full PH-21 leave/reentry, real authored teleporter, exterior/travel map, quest marker, broader PH-17, parent IMP-025/026/057, joint-provider or milestone acceptance is claimed. Comprehensive dungeon, gameplay, regression, performance/stress and Windows debug/release export checks are **deferred, awaiting explicit user instruction and authorization**.

## Retention

The initial 38 exact roots in the ledger were created for this task. After process exit, checked containment and reparse points, archived 241 non-cache runtime files under their respective `runtime-inputs.zip` and verified them against the sources by SHA-256. Removed the temporary user, roaming and local directories including reproducible shader caches. Kept the reviewed captures, reports, times, logs, identities and recoverable fixtures locally. The 659 retained files total 29,286,682 logical bytes. No copied project or exported build. No older roots changed or global storage inventory taken. Source edits remain uncommitted for GitHub Desktop.

The nine additional `ph-dfu-full-` roots above retained 136 files totaling 7,819,738 logical bytes. Checked exit, location and links, archived and verified 49 runtime files by SHA-256, then removed inactive runtime directories and caches. Preserved the earlier writer and reader evidence unchanged.
