# PH-22 H1 — DFU scrolling notices and reserve animation follow-up

User requested accumulated upward-scrolling popups, backlog acceleration,
transparent missing reserve amounts with gain/loss animation, and only native
DFU popup event classes. The separate startup-delay investigation is recorded in
[the launch audit](LAUNCH-DELAY-AUDIT-2026-12-05.md). Changes remain uncommitted.
Baseline HEAD: `7b212f542053d24d139ab0267d59aedf3a9a646e`.
Session started **2026-12-05 13:01:41 EST**; initial estimate 45–90 minutes.

## DFU source evidence and adaptation

Read-only source: `reference_material/daggerfall-unity-1.1.1-cve-2025`.

| Source / trigger | Observed behavior / project mapping |
| --- | --- |
| `Assets/Scripts/Game/UserInterface/PopupText.cs`, AddText/Update/Draw | 1s hold/scroll, spacing1, maxRows7 plus outgoing row; speed `1 + .8 * max(0,count-7)`. Arrival extends a hold or next-row delay. Project integrates elapsed time across row boundaries, preallocates 17 passive labels and clips at frame top. |
| `Game/DaggerfallUI.cs`, AddHUDText/PopupMessage | Both feed PopupText. This is separate from SetMidScreenText. |
| `Game/WeaponManager.cs`, ToggleSheath/SwitchHand | No ToggleSheath popup; SwitchHand calls PopupMessage. Stock ready-state notices are filtered, hand changes accumulate. |
| `Game/PlayerActivate.cs`, ChangeInteractionMode, LookAtInteriorLock, activation reach | Mode, dungeon lock inspection and too-far feedback use SetMidScreenText. Project uses the separate 1.5s announcement channel and explicit current-interaction supersession. |
| `Game/Internal/DaggerfallActionDoor.cs`, AttemptLockpicking | Success/failure uses PopupMessage. Unlocked dungeon-door Info does not invent a message. |
| `Game/Serialization/SaveLoadManager.cs` | Successful load/save uses PopupMessage. Required failures remain durable owner surfaces. |
| `Game/UserInterface/HUDVitals.cs`, `VerticalProgressSmoother.cs`, `VerticalProgress.cs` | .5s initial hold, .25s interrupted hold, .4s interpolation. Dark loss trail; bright gain layer. Destination height follows amount; missing area has no permanent background. Project keeps the bright texture cap at the moving top and all three reserves use one coherent animation algorithm. |

DFU fatigue's handler appears to subtract the delta after assigning the new
amount; that apparent double subtraction is not copied. All project animation
is detached presentation; CHAR remains authoritative. No original-executable
parity is claimed. Original assets remain external/read-only; this follow-up
adds no copied classic resources. DFU behavior evidence retains the existing
reference snapshot/license provenance; new implementation is project GDScript.

Approved UI-007 differences remain explicit: semantic merging, bounded 32 waiting
rows, 30s maximum relevance and no DFU notebook/history retention. Temporary
metadata expires even when HUD-hidden/paused and is absent from SAVE. Current
reserve comparison and only unfinished interpolation are retained; interpolation
metadata is removed on completion and all state on retirement. Maximum changes
reset presentation instead of manufacturing a gain. Zero maxima clear all layers.

## Mod interfaces

`hud-profiles-v1` preserves legacy complete profiles. Optional fields normalize in
a detached UI profile; source DATA/provenance remains intact. Scroll timings,
rows, spacing, acceleration, channel routes and reserve animation timings/colors
are checked and replaceable through existing shipped → mod → loose precedence.
Unknown fields still reject. Whole-view `hud-view-v1` keeps its old strings and
adds bounded rows/scroll/layers. See the maintained
[contract](../../../main_project/scripts/ui/GAMEPLAY_HUD.md).

## Focused evidence

All roots below are under `main_project/tests/.runs/`. Source identities include
engine SHA256, current HEAD and runtime input hashes; classic PH sources are
held read-only and checked by the normal focused launcher. No copied build/export.

| Command / exact root | Result and evidence |
| --- | --- |
| `review_ph_hud.ps1 -Mode headless -Stage dfu`; `ph-hud-headless-dfbd80e17b004fa48d7f3cfa5001792b` | 44 assertions passed: timings, accumulation/acceleration, retention, routing, interpolation and legacy-profile validation. |
| Rendered DFU first attempt; `ph-hud-rendered-b3e5406206054673a04293e1d17640b8` | Exposed a zero-height label rectangle and incorrect partial texture crop in reviewed captures; corrected. Pixel check also needed an always-updating isolated viewport; owner check needed already-performed work to settle before baseline sampling. Original failure retained. |
| `review_ph_hud.ps1 -Mode rendered -Stage dfu`; `ph-hud-rendered-dc18be0207734498928db7e9f62ba3a5` | 57 assertions passed, captures reviewed: real stock draw/sheath, hand/mode input, accumulated scrolling/clipping, transparent pixels, loss/gain presentation, owner pools unchanged, TIME unchanged, retirement. |
| `review_ph_hud.ps1 -Mode headless -Stage check`; `ph-hud-headless-da6e07d4da064437ba9188f337c08acf` | 130 check assertions +15 fresh-process native-reader assertions passed. Actual stock settings/remapping, owner changes, pause, save/load, current-state rebind and recovery paths. |
| `review_ph_hud.ps1 -Mode headless -Stage mod`; `ph-hud-headless-072e55cf8bf1440f90d183c4eb7a02b5` | 19 valid mod/loose/replacement assertions +2 invalid-publication assertions passed after the final generic-Info filtering correction. |
| Final `review_ph_hud.ps1 -Mode rendered -Stage dfu`; `ph-hud-rendered-17443c2ec4454740901111fb35d4b2ee` | 58 assertions passed on final runtime inputs, including generic Info diagnostics filtered. Actual hand stack and controlled reserve captures reviewed. Startup diagnostic flags are off in this normal launch path. |

Current reviewed captures are in the **final** successful rendered root:
`dfu-native-hand-stack.png`, `dfu-burst-start.png`, `dfu-burst-scroll.png`,
`dfu-reserve-loss.png`, `dfu-reserve-settled.png`, `dfu-reserve-gain.png`.
Reserve captures deliberately use a detached controlled animation packet;
the real CHAR values are checked independently unchanged.

Generic project descriptions (`A container`, `A person or creature`) are filtered
as diagnostics: admitting DFU named-NPC/body feedback later requires an actual
disclosed name projection. This follow-up does not manufacture that missing
provider or silently expand gameplay disclosure.

## Cleanup and final inspection

Compacted eight exact owned inactive roots across HUD and launch audit after all
owned launchers returned; ordinary non-elevated engine/decoder inventory was
empty. Archived and hash-verified82 unique runtime entries before removing82
isolated runtime files /4,242,815 logical bytes. Independent verification checked
82 archive entries,110 retained evidence hashes and431 final runtime input
hashes. Reports, source identities, fixtures, original failures and captures stay
at their paths. No copied build/export or full runtime is retained; old roots,
reference/classic data and user storage were excluded. No global artifact scan
or allocated-space claim. Receipts:
`main_project/tests/.runs/ph-hud-followup-cleanup/cleanup.json`, per-root deletion
plans and `verification.json`. `git diff --check` passed. Changes are uncommitted.

## Review and remaining gates

Direct interactive preview from any PowerShell working directory:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage review -Interactive'
```

User visual/feel acceptance remains open. Comprehensive presentation/project
qualification, broader integration matrices and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**. Existing
missing real MAGIC/breath/detection integrations, full IMP-026, whole PH-22 and
parent/milestone obligations retain their prior status. Simulated keyboard input
does not certify physical devices. No gameplay or SAVE format changes.
