# PH-29 focused execution and mod review

December 16, 2026 EST. The [user assignment](../handoffs/PH-SKILL-ADVANCEMENT-AND-LEVELING-PROMPT.md)
authorizes ordinary player skill advancement and leveling, the corresponding
sleep and settled SAVE boundaries, and a focused mod review with repairs.
[Implementation contract and working mod example](../SKILL_ADVANCEMENT_CONTRACT.md).
The [task](../tasks/IMP-039.md) remains separately gated.

## Skill parchment spacing, December 17, 2026

The user's three-row and two-column DFU captures informed the stock
six-pixel pitch and ten-pixel top and bottom margins. Primary is now
38 logical pixels tall and Miscellaneous is 92. The sheet retains its
font, approved tint, column widths and other popup sizes. Only skill list
geometry changed. The earlier CHAR, SAVE and mod behavior evidence still
applies to those unchanged paths.

Rendered Godot 4.7.2 on Windows, base `fcdf7b2`, controlled Explore PH
practice and simulated input using the preview command below. Inspected
both captures. Roots under `main_project/tests/.runs/` were
`ph-rest-rendered-b061c3dba7934a6a86f673a4e38aa1c2` (progress-skills, 23 passed,
`recent-miscellaneous.png`, full last row, no scrollbar, Tab, bottom click
and reopen) and `ph-rest-rendered-7b575f4ac7fc4862afefe4a18dd712bb`
(progress-stock, 76 passed, `recent-skills.png`, Primary before and after
ordinary exit). Both include source identities. Check-only log in
`skill-spacing-1110`. After child exit, activity, containment and reparse
checks, removed 18 shader caches from these roots and verified 35 retained
files by hash. Visual acceptance, broader checks and exports remain pending.

## Skill popups and recent rows, December 17, 2026

UI-012-D05 supersedes the earlier grouped summary. Pinned DFU 1.1.1
(MIT) evidence is under `Assets/Scripts`. `Game/Entities/PlayerEntity.cs`
lines 1359–1389 mark and announce each actual improvement in index order.
`Game/DaggerfallUI.cs` lines 820–823 feed the top HUD `PopupText`.
`Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`
row 109 supplies the English `skillImprove` wording. `Utility/TextProvider.cs`
line 489 formats all three cells alike. `DaggerfallCharacterSheetWindow.cs`
lines 287–320 and 432–455 apply the color from `DaggerfallUI.cs` line 66 and
clear marks on ordinary exit. `Game/Serialization/SerializablePlayer.cs`
lines 125 and 292 carry the flags through saves. This is a static trace.
The Godot fixture uses the project's existing art and fonts.

**Review and repairs.** The old HUD emitted one mid-screen summary, cut
the list after four names and superseded the whole group. Merely looping
would have merged unrelated skills or left only the final gain. The new
routine rows use stable per-skill contexts, resolved labels and the existing
localized template reader. Rest shows vitals only and the sheet hides the HUD.
Starting expiry there could consume the feedback before play resumed.
One pending flag per changed ID waits for drawable text. Already submitted
notices keep their normal real-time expiry and queue limits. CHAR keeps only
the unacknowledged set, keyed by stable ID instead of DFU's fixed bit mask.
Mastery retains separate nonmodal feedback. DFU's additional mastery dialog
and fanfare remain outside this change.

The HUD reuses its window read and existing pooled labels. Idle and covered
frames perform no skill name or template lookups. A drawable batch reads the
career policy once and renders per changed ID. Stock and package checks
observed three and five distinct rows respectively, then zero undelivered
IDs. A normal exit removed the marks. The selected color applies while
building existing dialogs. No extra refresh loop, catalog rebuild, practice
scan, artwork or shipped DATA records were introduced. No timing claims.

**Focused verification.** Godot 4.7.2 Windows, working tree based on
`8e02b5f4575daa7d7368ca60eba25a8fef722105`. Disposable
`main_project/tests/.runs/` roots below have individual source identities,
logs and controlled Explore PH results. The fixture seeds eligible practice
and uses actual Rest, CHAR, HUD, sheet and native save/load paths. Input is
simulated. The later `progress-skills` selector only adds a separate test
branch and launcher option. It leaves the preceding stages and production
inputs unchanged.

| Stage | Assertions and observations | Root |
| --- | --- | --- |
| Headless progress-stock | 68 passed, automatic allocation, Exit, skill dialog close, ordinary exit and reopen | `ph-rest-headless-ed0831d7925f4ec69306c4887310f0f2` |
| Rendered progress-stock | 74 passed, inspected `skill-gains.png` and `recent-skills.png` after allocation | `ph-rest-rendered-26f9cce27dde409c9b280aa1ca77bb2b` |
| Headless progress-sheet | 37 passed, two levels, package wording, Hatchets name, custom tint, invalid color rejection and loose precedence | `ph-rest-headless-824924c004234702b9f619fd1d95fc50` |
| Headless progress-writer and separate progress-reader | 88 and 32 passed, malformed and impossible flags rejected, pending and acknowledged state restored without gain replay | `ph-rest-headless-a123e86168dc4c91b0dfb758c0bccf95` |
| Headless progress-skills | First attempt inspected the old packet after physics ticks, before HUD processing. The fixture now waits for a full UI frame after clicking the Rest result. All 17 checks passed, including a second rest before opening the sheet and clearing the marks with Escape. | First `ph-rest-headless-f56b94a1f7b84408aed2fdf0b2706e7f`, corrected `ph-rest-headless-f6d05476fa8b476e9d466a8dded18ed8` |
| Rendered progress-skills | 18 passed, inspected `skill-popups.png` with Destruction, Restoration and Alteration in that order, no level earned | `ph-rest-rendered-ba996dd01aec4fe1bd84ffb74f6e7783` |

To preview from PowerShell, dismiss the Rest result, then press N and
select Miscellaneous. Use `progress-stock` instead to allocate points,
confirm with Exit, then check Primary.

```powershell
& "C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe" -NoProfile -ExecutionPolicy Bypass -File "C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_rest.ps1" -Mode rendered -Stage progress-skills -Interactive
```

The headless logs include the known Windows certificate-store warning.
The seven runs used the same production changes and engine. After child
exit, the [cleanup procedure](../RUN_ARTIFACT_CLEANUP.md) covered only
these roots and the `level-skills-1049` check-only directory. Verified
containment, no reparse points and no active Godot processes. Removed
18 shader caches (2,331,960 bytes) and verified hashes for all 117
preserved files (2,978,656 bytes), including screenshots, native
generations, overrides and reports. No historical cleanup or global
size measurement. User visual acceptance, broader checks and exports
remain open as listed under [remaining gates](#remaining-gates).

## Interrupted Rest and LevelUp sound, December 17, 2026

The user clarified the default trigger after testing the stock sheet.
CHAR-015-D10 and UI-012-D04 supersede the safe-only dismissal rule below.
The reference is the pinned DFU 1.1.1 source, MIT, under
`Assets/Scripts`. In `Game/UserInterfaceWindows/DaggerfallRestWindow.cs`,
`EndRest` routes the enemy interruption message through the same
`RestFinishedPopup_OnClose` as normal completion. In
`Game/Entities/PlayerEntity.cs`, `RaiseSkills` requires more than 360
minutes and opens the sheet when `CheckForLevelUp` succeeds.
`DaggerfallCharacterSheetWindow.UpdatePlayerValues` plays
`SoundClips.LevelUp` once on entry. `SoundClips.cs`, `Game/DaggerfallUI.cs`,
`Internal/DaggerfallAudioSource.cs` and `SoundReader.cs` establish spatial
blend zero and ordinal 96. The mastery fanfare uses ordinal 32.

The Godot [Rest handoff](../REST_ACTIVITY_CONTRACT.md) keeps settlement
before dismissal. TIME makes the endpoint available during one synchronous
callback. CHAR matches the actor, session, mode, last check, automatic
policy and pending unprepared reward before allowing entry in the presence
of threats. Ordinary openings, active locks and live-mode guards remain.
The hold is still mandatory once allocation begins. No SAVE field changes.
The [sheet](../CHARACTER_SHEET_CONTRACT.md) submits the new reward's
interface cue once. The normal audio resolver handles replacement, effects
volume, mute, playback and release. This adds no idle gameplay polling,
per-frame media resolution or new shipped DATA records.

**Focused evidence.** Windows Godot 4.7.2 ed1daf0bf, base `d9d1326` plus
the changes in this delivery. The zero-pattern seed, DATA opening time,
normal Explore PH entry, disposable storage and runner identities described
below apply. `DAGGER.SND` SHA-256 starts `FBB6195BA72F9B27`. Reproduce with
`& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-interrupt`
or select the mode and stage in the table. Exact roots under
`main_project/tests/.runs/` include `level-rest-1017` for script parsing.

| Mode and stage | Passing checks and directory |
| --- | --- |
| Headless progress-interrupt | 20 in `ph-rest-headless-9315556e12f04930a8c086a989f45fdc` |
| Rendered progress-interrupt | 23 in `ph-rest-rendered-677b784d403d4270a1ec0405bacddc4f` |
| Headless progress-safe | 19 in `ph-rest-headless-fced932aa96444c8aa41ae13379b6731` |
| Headless progress-live-interrupt | 24 in `ph-rest-headless-80d50e236c06431999288dfea017213d` |
| Headless progress-mod and progress-deferred | 52 and 24 in `ph-rest-headless-84f6ce6c767148f5a00d1ea7bb4ffc38` |
| Headless progress-stop | 20 in `ph-rest-headless-b3facaf2c90540f28b35aa3cb6d6b1b1` |
| Rendered progress-stock | 54 in `ph-rest-rendered-8907a7a27e904eda99e54c8ca3cd1857` |
| Headless progress-writer and progress-reader | 81 and 28 in `ph-rest-headless-3ecff69eb18f4bc2807e47a654617687` |

The writer exercised an unrelated simulation hold at dismissal, ordinary
enemy refusal, retry and confirmation. A fresh reader loaded pending and
confirmed saves without replay. In total 345 focused assertions passed.
Headless logs included the existing root certificate store warning.
After process exits, activity, containment and reparse checks, removed
18 generated shader caches (2,331,960 logical bytes) from these nine
roots and verified all 144 retained files by SHA-256 (3,380,772 logical
bytes). Comprehensive qualification and Windows exports remain deferred
awaiting explicit user instruction and authorization.

The Stop case ended sleep with the stock control and moved the hostile
nearby before dismissal. The additional fixture branch did not change
the already exercised enemy interruption or its production dependencies.
The interruption used seeded practice and controlled placement of a real
hostile two metres away after seven of eight requested hours. TIME ended
with `interrupted` and `threat`. No roll occurred until the result was
dismissed. The hostile still blocked ordinary safety while the stock
sheet held allocation. The rendered check compared all 41,428 mono PCM
samples with ordinal 96 (classic ID 364, 11,025 Hz, 3.758 seconds).
The isolated Godot mixer measured 4,608 frames at 48 kHz and peak 0.545
while gameplay was paused. The player was released after the clip finished.
No second submission on edits or Exit. Inspected `level-interrupted.png`.
The completed sleep route delivered identical source samples on pointer
dismissal. Its allocation and distribution captures retained the same
layout, control focus and previews. The earlier revision had no level cue.
The new route uses one first-use decode cached by the session audio owner.
No startup preload, new per-frame producer or measured hitch budget.
Mixer evidence does not establish physical speaker output.

**Mod review.** A loose policy requiring safety and a separate silent
profile suppressed immediate entry and playback. A live-mode character
with a one-point step retained the pending level until safe manual opening.
Malformed switch types failed validation. The trusted detailed view and
manual-claim package replaced the audio target with a 22,050 Hz 16-bit
verification WAV. The real interface player received its eight PCM bytes.
Deferral and cold resume preserved edits without a repeat draw or cue.
Caps, conflict reconciliation and the next ordered reward passed. No
regression was found within this scope. The prior popup, SAVE and layout
evidence remains historical and applies only to unchanged behavior.

## Stock Level and Rest revision, December 17, 2026

The user's three reference images and UI-012-D03 supersede the earlier
manual-opening route and detailed default. In the read-only local DFU 1.1.1
MIT reference under `Assets/Scripts/Game`, `UserInterfaceWindows/DaggerfallRestWindow.cs`
calls `RaiseSkills` on result dismissal. `Entities/PlayerEntity.cs` posts the
sheet when `CheckForLevelUp` succeeds. `DaggerfallCharacterSheetWindow.cs`
truncates Level progress, handles an incomplete Exit and previews secondary
stats. `UserInterface/StatsRollout.cs` and `UpDownSpinner.cs` select a row,
move the counter and spend or refund a point. The implementation reuses
the external `CHAR02I1.IMG` through the existing creation media target.
No new shipped records or copied assets. The user screenshots describe
DFU's presentation. CHAR still settles gains before dismissal and commits
the level, attributes and maximum health together on confirmation.

**Current verification.** Windows Godot 4.7.2 ed1daf0bf, base `45a4d84`
plus these changes. The same disposable seed, calendar and arena2 source
as below apply. The Rest runner now pins `CHAR02I1.IMG` (SHA-256 prefix
`52F78F0B509EA36C`). Source identities, fixtures and results live under
`main_project/tests/.runs/` in the following exact directories.

| Check | Result and root |
| --- | --- |
| Script parse | Passed in `level-sheet-0942` |
| Early progress-stock | 44 headless in `ph-rest-headless-fb817ae4f6e14b1ab4204db7e60f3726` and 48 rendered in `ph-rest-rendered-16b01e74d3b34ef28cab648ab8e89239`. Both exposed a deferred focus warning. The sheet now yields initial focus to the spinner or popup. |
| progress-stock rendered | 50 passed in `ph-rest-rendered-764225f7cff84eacbb437effc9fcb8ef`. No focus warning. Inspected progress, allocation, split allocation and committed captures. |
| progress-sheet headless | 23 passed in `ph-rest-headless-f9174810feb84826a75fe4faf576fafe`. Earlier `ph-rest-headless-133e27f8e92f47029339155432c08666` failed during fixture recovery because rewriting a locked loose file does not change that launch. Use the exact omission token. |
| progress-writer and progress-reader headless | 81 and 28 passed in `ph-rest-headless-de9e679e290345b59f3b74fdc4aa0782`. Earlier `ph-rest-headless-1fa735a8a2c9452db4431ac6f6471f77` assumed full fatigue after unpaused play. The fixture now checks the current pool against CHAR before and after the preview, plus the exact new maximum. This assertion-only change leaves the rendered observations valid. |
| progress-mod and progress-deferred rendered | 49 and 24 passed in `ph-rest-rendered-173ddd0201ec481ea88d470a77f92bbb`. Inspected the opt-in requirements view. |
| Character Sheet popup rendered | 43 passed in `ph-character-rendered-2453d29293b6405e9faa0115e38ba3f2`. All four margins dismiss Level. Long-page scrolling, native clicks, focus and rename remained functional. |

After owned processes exited, checked activity, containment and reparse
points for these ten roots. Removed 36 generated D3D12 shader caches
(4,663,920 logical bytes). Verified 172 retained files by SHA-256
(5,416,049 logical bytes), including failure evidence, reports, source
identities, inputs, saves and captures. No exports or broad checks ran.

The rendered fixture entered Explore PH and seeded near-threshold practice
only. Seven real in-game hours produced Axe and Medical increases. Pointer
dismissal opened level 2 with HP 45/63 and four points. The first distribution
raised STR, INT and WIL (51, 51, 52), previewed fatigue 100/101 and load
28/76 and left all authoritative values intact. Refund restored the original
values and colors. The test then assigned all four to END and confirmed with
Exit. The sheet reopened with level 2, no draft and 0% progress. Current HP
remained 45. The normal Level read uses the current sum and threshold instead
of enumerating skill costs. Draft previews run at preparation and after edits,
never in the frame poll. The sheet generation and baseline decode counters
stayed at 3 and 2 over selection, edits and idle refresh. Two arrow controls
are replaced per edit or selection so obsolete callbacks cannot spend again.
No wall-time budget or high-volume mod performance claim follows from this.

**Mod review.** `progress-sheet` adds an opt-in package, reversed attribute
order, a localized percentage and a one-point level step. A string-valued
switch failed before publication with the correct loose file named. Omitting
that file retained a valid loose false over package true. The review caught
the need to pass the percentage as a plain string for catalog interpolation.
The selected first row raised Luck, and the second queued level drew only
after a separate claim. The stock Rest view uses the selected sheet factory.
Authors replacing the entire Rest view control their own dismissal path.
The rendered package verified manual opening with no earlier RNG draws, the
detailed pages on a trusted factory, selected costs, deferral, reconciliation,
capped discard and a second process loading the same prepared reward. The
headless writer exercised an unsafe dismissal, a real nearby hostile, safe
retry with normal UI pause disabled and keyboard Exit. The independent
reader loaded both pending and confirmed states without replay.
No change to practice, reward RNG, content precedence or native SAVE schema.
The older rule, live-mode and provider results below remain scoped to those
unchanged behaviors. They are historical runs.

## Character Sheet parchment clicks, December 17, 2026

On `e82af77` the full panel rectangle reserved clicks for GUI controls.
The 14-unit padding had no such controls. Clicks on all four margins of
Primary and Level and on plain requirements text failed to dismiss, while
the attribute popup worked. The new hit test passes native left clicks only
to visible buttons and scrollbar within the scroll clip. The sheet consumes
dismissal before the underlying controls receive it. Allocation and Rename
keep their existing explicit actions. Work is limited to a fresh button
press on an open popup, with no change to drawing, layout or idle processing.

Run `& ./main_project/tools/verify_ph_character_sheet.ps1 -Mode rendered -Stage popup`
or use `-Mode headless`. Adding `-Interactive` to the rendered command leaves
the Primary list open for manual testing. Automated checks use ordinary PH
entry, N and simulated viewport input under a separate simulation hold.
Under `main_project/tests/.runs/` the exact roots were

- `ph-character-headless-7b578df986c449a19fa3cd3f677e695d` reproduced the failure.
- `ph-character-headless-190f9531421d40e5aec916aa79223f3e` passed 42 checks.
- `ph-character-rendered-d1249aacecf340f587e3fa5e758e5e32` passed 43 checks
  with Godot 4.7.2 D3D12. Inspected `parchment-skills.png`.

Covered all margins, text, corner, outside click without activating Name,
native skill row and requirements button, scrolling, keyboard focus after
reopening, rename cancellation and unchanged owner facts. The existing
allocation and SAVE evidence remains applicable because their routes and
owners are unchanged. Broader checks and exports remain deferred awaiting
explicit user instruction and authorization. After process exit and path
and reparse checks, removed nine generated shader caches. Verified 40
retained files by SHA-256, totaling 413,137 logical bytes.

## Short human retest

Run the following from the repository root for a disposable near-threshold
explorer. It performs the seven-hour rest with real Medical recovery and
leaves control with the player on the automatically opened sheet. It does not use normal save
storage. Close that game normally at the end of the review.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-stock -Interactive
```

1. Listen for one gong as the sheet opens. Check the level 2 proposal and
   four points beside Strength. Select a row,
   click above the counter to increase it and below to refund. Try Exit early,
   dismiss the reminder and spend all four points. Changed values stay green
   with zero left. Press Exit to confirm.
2. Expect +18 maximum HP for this fixed seed and unchanged current HP.
   Reopen with N. Level should show 0% now. Save and reload. N must not
   offer that same reward.
3. For ordinary play, relaunch with a **fresh character**. On the title screen
   choose Skill gains on rest or Live skill gains, then Explore Privateer's Hold.
   Check N → Level before and after practice. In the default mode sleep
   strictly more than six game hours for the first check. In live mode no
   sleep checkpoint is needed. The delivered creator is still a preview.

The automated checks exercise the same entry, actual rest, screen, controls
and reload. The interactive handback is provided for human review. No human
acceptance is claimed.

## Verification scope and identities

Windows Godot 4.7.2 stable ed1daf0bf, stock classic path
`C:/Games/Daggerfall/arena2`, repository base
`bd0424e3c0311ea63d5e34d2469ce49e195b2c84` plus the work in this delivery.
The runner holds the zero-byte-pattern 32-byte fixture seed, authored opening
clock, isolated storage and separate process logs. Each root is
`main_project/tests/.runs/ph-rest-headless-<id>` unless labeled rendered, which
uses `ph-rest-rendered-<id>`. Each source-identity.json records engine, native
libraries, scripts, content, fixture and applicable classic source hashes.
The later runner also pins the class file and sheet-factory fixture. The
engine SHA-256 starts `C8F0A6BC45A19B33`, CLASS16.CFG `0BCC15434B887EAE`.
Headless runs logged the existing Windows root certificate store warning.
The runner permits that specific warning. No script or engine failure counted
as a pass.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-cost
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-rules
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-live
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-stock
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-stock
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-sheet
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-mod
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-writer
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-invalid
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-mod
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-hook
```

The writer and live stages start a new process for progress-reader. The mod
stage starts progress-deferred with the writer's saved package configuration.
Reader stages require that matching storage. Counts below include fixture
preconditions. Cold preparation is independent of the fixed simulation clock.

| Observation | Result | Run ID |
| --- | --- | --- |
| RULE, missing career attribution, real TIME endpoint and controlled interruption | 36 passed | `9094687795fd4575b7579ee82f25ab48` |
| Stock headless with hostile, input and suspension | 39 passed | `20586b6544af4724a3ebdd7057f29525` |
| Stock rendered D3D12 Intel UHD 630 | 42 passed, three captures inspected | `666ff32c6228450f9b898ff4a26f281e` |
| Malformed loose override, independent invalid inputs and omission | 19 passed | `f6a19cf2405e43f7bf2448fbfb0c347d` |
| Package plus loose, trusted replacement and deferred cold restore | 40 + 23 passed | `b5fc8be57abc4e61ac8a6dbe3db9e083` |
| Live practice with independent native reader | 36 + 16 passed | `4e0e4cd64dc14d5aa9b502517ac0d409` |
| Pending and claimed, independent reader before growth hook repair | 69 + 28 passed | `5c9c402adee241c5a2b1b6fe592d18f9` |
| Trusted growth replacement and allocation | 45 passed | `f08df132731b47c3bfa6124e1dfd1fa1` |
| Resolved growth parameters with a second-process deferred reader | 45 + 23 passed | `1d08df42f48149439c62a22d58ff72f5` |
| Final stock writer and independent pending/claimed reader | 69 + 28 passed | `449bceac303046bb9e803f88326716d0` |
| Final stock rendered, three images identical to the reviewed captures above | 42 passed | `ce9326a831524a2aa160d91bffd3d512` |

The rendered root contains `level-allocation.png`, `level-confirmed.png` and
`skill-requirements.png`. The launcher checks game/fixture hashes at process
exit. The first two images show the proposed and committed values. The last
shows the recalculated level 2 costs and scrollable list.

### What the checks establish

- Stock Warrior uses CLASS16.CFG advancement 48,896 / 65,536, HP 20, average
  reflex 1.0, permanent skills 10 and S0 60. The near-threshold fixture
  preloads **counters only** after ordinary R opens and settles MOVE.
  Axe 9 qualifies at 7, Long Blade 6 remains short, Medical 31 reaches 38
  through seven real hourly recoveries. At 25,200,000 ms both qualified
  skills become 11. Current sum 62 earns level 2. A notice follows commitment.
  The ordinary path never calls a direct test award or changes tuning.
- Exact 360 minutes leaves the timestamp and Axe untouched. A controlled
  guard interrupts real TIME one millisecond later. That positive endpoint
  advances Axe. Positive Stop after the next interval advances the timestamp
  without a gain. Loiter skips it. TIME's living and positive-elapsed filter
  excludes death and zero duration. Its existing guard/refusal and lost-reply
  paths were inspected. The controlled interruption is separate from the
  actual NPC safety check.
- Pure checks cover mathematical negative floor, exact products and reflex
  ceiling, arithmetic rejection, below/at/above threshold, raw cap, retained
  earnings on loss/recovery, tied 99 to 100 in either order, blocked reset,
  preservation, carryover, single blocked charge and unrestricted multipoint
  limits. The synthetic missing-career reference checks actor-field attribution.
- The hostile test relocates one actual active resident to 2 m for the
  synchronous query and restores its pose. Real sensing prevents both auto
  claim and retry. A separate foreign hold, passive refresh and no-UI-pause
  opening exercise suspension. Two progression draws prepare four points
  and an 18 HP gain. Escape, forced close, return to game, active save,
  incomplete confirmation, unsupported deferral and stale controls fail.
  Mouse input, refund, focus, covered confirmation and Enter retry succeed
  without rerolls. Permanent Endurance reaches 54, maximum fatigue 6,656
  internal units and current HP stays unchanged. Enemy assignment records
  remain identical. The requirements view shows the new costs without
  exposing current counters.
- Live entry uses the title selector. A recovery hour provides use 38.
  Subsequent sleep never processes a different untouched counter. The
  cold reader preserves live mode, Medical 11 and that untouched counter.
  Separate stock native generations cover unprepared and already claimed
  rewards. The reader compares the complete progression payload, skills,
  attributes, HP and assignments, checks for zero restore draws and no
  opening or gain replay, then deliberately opens N. Only the pending case
  prepares a reward. Corrupt practice, policy, queue, draft, sum and base HP
  are rejected by CHAR. A future timestamp fails the scenario/TIME join.
- Existing activity, climbing, combat, casting, prepared object use, lockpick
  and Stealth paths were traced through their admission and release rules.
  There is one conversion per committed batch. The focused real producers
  exercised here are running and sleep recovery. The remaining producer
  journeys were not rerun as a broad combat or dungeon regression.

### Targeted cost

Five batches of 240 fixed 1/60-second PH calendar and ground steps alternate
W/S every 12 steps with Shift held. Each batch ends with normal settlement.
Measured headlessly in separate runs with full ordinary content preparation.
Times include input, movement and calendar. They are not isolated RULE timings.

| Run | Preparation (s) | 240-step samples (ms, rounded) | Median ms/step |
| --- | ---: | --- | ---: |
| Before `8f6d5b6067b1488a9fbe497c6e3919b0` | 13.250 | 1384, 1156, 1168, 1165, 1150 | 4.853 |
| Default `656497ba607c46eabcb910466a59afad` | 13.343 | 1208, 1143, 1142, 1185, 1196 | 4.939 |
| Live `4e0e4cd64dc14d5aa9b502517ac0d409` | 13.220 | 1215, 1158, 1172, 1188, 1157 | 4.882 |

All three had 21 CHAR revisions, 80 raw Running, unchanged Running 10 and
352 internal fatigue spent. The default median increased about 1.8% and
live about 0.6% against baseline. Both differences were within sample spread.
The highest first batch was on the baseline. No sustained slowdown was
distinguishable here. This does not measure every-frame hitches, large mod
profiles or full-character level commits under unusual timed effects.
Default credit avoids cloning every counter per movement batch. Live checks
only changed counters, reuses career/reflex inputs, ranks only after gains
and adjusts affected signed projections. No idle advancement polling, extra
physics work or frequency change. Shipped domains, resources and record
counts are unchanged. The baseline policy and existing label changed in place.

### Mod review and repairs

- Missing or invalid careers originally reported a general scenario winner.
  The adapter now validates stable typed IDs and reports the selecting actor
  or affected provider, with the candidate omission token where available.
  A bad loose factor, invalid switches, unsupported counts, inverted pool,
  arithmetic, zero career factor and overlapping tiers have focused coverage.
  The invalid loose candidate retains the original bytes until restart. Its
  explicit omission exposes the package factor 4, free of failed fields.
- The valid package changes class factor to 1.0, average reflex to 0.75,
  Medical factor to 4, and a loose full member replaces that factor with 3.
  The resulting T 13 and Q 18 appear in the detached projection. Only
  the best Minor contributes. Two Medical points and one Axe point cross
  the configured mastery boundary together. Medical retains 64 raw after
  two charges, including the preserved blocked remainder at cap 12. S0 10
  becomes 12 with step and offset 1. The two pending levels are distinct.
- The original sheet assumed every added skill had a classic governing
  attribute. Extra skills now display a dash where no mapping exists.
  HUD notices use resolved skill names with a bounded summary. The trusted
  factory contract now requires the eight Level actions in addition to the
  main controls. Review used a real staged factory returning a stock-based
  view, a package-selected reversed attribute order and manual claim.
  Independent third-party layouts and new skill-specific gameplay remain
  outside this evidence.
- An interrupted hold could otherwise leave a valid confirmation callback
  usable while covered. Allocation now guards admission, input, simulation
  and capture and checks exact hold ownership after acquisition and on
  edits. The retained draft survives rejection. Live Medical recovery also
  preserves the pre-gain Medical value that actually determined that hour.
- The first implementation calculated reward HP separately from the displayed
  Endurance modifier. The shared resolution now respects both published
  reward parameters and the existing trusted char.growth replacement.
  The mod fixture verifies the actual creation preview owner, displayed
  modifier, selected reward, carryover explanation and the next reward
  after committed Endurance. Data supplied +10 then +11 for gains of 30
  and 31. The staged provider supplied +11 then +12 for gains of 31 and
  32. The creation check does not finalize a character.
- With deferral enabled, a partially edited five-point reward grants nothing
  before confirmation. Cold restore resumes the exact draft without new draws.
  A controlled permanent change forces explicit reconciliation. Two spendable
  points and explicit discard of three consume only the first level. The next
  claim uses Endurance 100 and requires explicit discard of all five. These
  checks cover CHAR, the sheet, the actual native provider and the same
  package and loose content after process restart.

## Iterations and evidence reuse

The following are additional headless roots unless explicitly rendered.
These reports explain repairs. They do not stand in for subsequent passes.

- `c5332fddc41f41b5889a8ad3270c0fd2` stopped at a fixture revision introduced
  before movement settlement. Seed after R. Sheet admission now settles
  outstanding activity before checking. Initial corrected passes were
  `5412540c93dc4897b0855b935ecc0aa5` and rendered
  `3baf15fe0f1947a0a181606cde4f69cf`.
- `72c3587dd354409a9e7f798872ebee8d` exposed a StringName key in the native
  compatibility record. Use a portable String key and validate the captured
  mode. First corrected writer/reader `62c94916ebe94f858ea240799038a959`
  passed 60 + 27 checks. Later runs exercise stricter HP and gate checks.
- `89d3334861a045679bd26b70c7c7a801` and
  `de822ab75d7c4cd2baa59285c1b8b269` rejected the bad loose contribution
  but expected a live loose-file edit to take effect. The corrected fixture
  follows DATA's immutable process snapshot and explicit omission protocol.
- `49c272508ebc468da3b4a854efcad9ec` passed the mod writer but failed
  cold restore. The fixture staged the required view after the registry was
  sealed and used a run-only package selection. Register before startup,
  persist the selected package in the disposable profile and reuse the same
  bytes. Both processes subsequently passed.
- Initial live `82ad916db5784d4b827ab4b68ab2c6f3` and rules
  `d49ea0ce172646eaa905999752dec88d` passed 20 and 32 checks. Expanded
  results above add actual live continuation, earned retention, attribution
  and cap cases. Reused motion evidence covers unchanged input, batching,
  60 Hz settlement and thresholds. The later growth correction affects
  attribute derivation and HP validation, outside the timed movement loop.
  It prompted targeted reward, preview and restore reruns. The changed
  formulas leave the previously verified rest clock, movement behavior and
  malformed loose-file recovery intact. The earlier controlled actor fixture
  was updated for explicit factors and ordered claims. Its full suite was
  not run.

## Files and retention

- `main_project/content/` updates the actor baseline, character text and
  sheet profile. `scripts/data/` validates actor policy, progression and
  scenario references. `scripts/rule/progression.gd` supplies pure arithmetic.
- `scripts/char/` changes actor initialization, projection, activity,
  combat, native validation, skill conversion, reward ownership, matching
  creation growth previews and the owner README. `scripts/magic/timed_effects.gd`
  validates the potential source envelope.
- `scripts/session/` connects authored entry, mode selection, lifecycle,
  window admission and native joins. `scripts/time/rest_activity.gd`
  reports its active checkpoint. `scripts/ui/` changes the stock sheet,
  progression controls, trusted view contract and gameplay HUD.
- `scripts/startup/startup_shell.gd`, `tests/ph_progression_cases.gd`,
  `tests/actor_state_cases.gd` and `tools/verify_ph_rest.ps1` supply the
  selectable verification. `ph29-parse-2246` under the same .runs parent
  contains isolated Godot check-only logs, including the updated actor
  fixture. The supplied handoff was left unchanged.
- Updated PH-29, IMP-039, ordinary activity, rest, sheet and progression
  contracts and this execution record. No backlog or milestone status changed.

The [cleanup procedure](../RUN_ARTIFACT_CLEANUP.md) used precisely these
23 launcher roots and the parse root. After owned child exits, no active
Godot processes and containment/reparse checks, removed 27 D3D12 shader
cache files (3,497,940 logical bytes). Verified 432 preserved files
(10,259,775 logical bytes) by SHA-256, excluding the two small audit files
`cleanup-plan.json` and `cleanup-result.json` under the parse root. This
includes logs, failures, reports, settings, reviewed images, unique mod inputs
and native generations. No copied projects or exports. Historical roots
and global allocated storage were outside the check.

## Remaining gates

User playtest acceptance remains open. The full IMP-039 dependencies and
joint checks remain separately gated, including the wider TIME, QUEST,
MAGIC and timed-effect composition (IMP-014/033/058), full SAVE integration
(IMP-023), broader threat/encounter joins (IMP-049), travel (IMP-059/040)
and actual ECON training, lodging and valid/invalid bed entitlement
(IMP-060/046). The authored PH player does not certify a playable
creator-to-entry grant pipeline. The ITEM/MAGIC artifact-use transaction
and its distinct reward type remain pending. No claim of PH-25, full PH-16,
M4 or project readiness. Comprehensive checks, broad regression, platform
and stress sweeps, and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**.
