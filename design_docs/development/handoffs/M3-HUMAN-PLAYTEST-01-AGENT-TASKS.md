# M3 human playtest 01 · Agent assignments

December 28, 2026 · Repository reviewed at `db48f667` · **13 assignments covering 18 player observations. Assignments A through L are complete. M awaits player review.** The numbers refer to the original report. Item 14 is split into entrance (a), focus (b), note editor (c), camera (d) and door visibility (e). [M3 stays open for playtesting](../MILESTONES.md#m3) and M4 is on hold.

## How to assign the work

Give one agent one letter and the shared rules below. Use the original item numbers in results. Each checkbox is independently reviewable. Copy this instruction and substitute the letter you want.

```text
Read design_docs/development/handoffs/M3-HUMAN-PLAYTEST-01-AGENT-TASKS.md. Follow the shared rules and carry out assignment M only. Check current code and evidence first. Fix confirmed in-scope defects and implement the requested changes for that assignment. Preserve investigation-only limits. End with focused verification, a mod support review and a short manual retest.
```

| Order | Assignment | Reports | First decision |
| --- | --- | --- | --- |
| Complete | [A · Enemy frame drops](#a-enemy-frame-drops) | 2, 17 | Matched baselines available |
| Complete | [B · Ground pursuit](#b-ground-pursuit) | 18 | See the room and hit response traces |
| Complete | [C · Melee continuity and cleave](#c-melee-continuity-and-cleave) | 1, 3 | See held input and updated cleave dimensions |
| Complete | [D · Outdoor slopes](#d-outdoor-slopes) | 4 | See walking, descent and terrain grip checks |
| Complete | [E · Stealth practice](#e-stealth-practice) | 16 | Seven uses earned, one point on qualifying sleep |
| Complete | [F · Indoor World Map](#f-indoor-world-map) | 13 | Stock indoor refusal and optional browsing |
| Complete | [G · Pointer focus](#g-pointer-focus) | 5, 14b | Mouse, keyboard and controller feedback |
| Complete | [H · Dungeon automap](#h-dungeon-automap) | 14a, c, d, e | Start, note editor and camera accepted. Door display unchanged. |
| Complete | [I · Journal and notebook](#i-journal-and-notebook) | 8, 9 | [Four views, dated notes and HUD messages](../evidence/M3-PLAYTEST-01-I-2026-12-29.md) |
| Complete | [J · Parchment and skill text](#j-parchment-and-skill-text) | 6, 7 | [Fitting Info and seven-pixel skill rows](../evidence/M3-PLAYTEST-01-J-2026-12-30.md) |
| Complete | [K · Book reader](#k-book-reader) | 10 | [Continuous stock reader, illustrated flow and optional pages](../evidence/M3-PLAYTEST-01-K-2026-12-30.md) |
| Complete | [L · Paperdoll background](#l-paperdoll-background) | 12 | [Geographic default and doorway comparison](../evidence/M3-PLAYTEST-01-L-2026-12-30.md) |
| Review | [M · Two UI removals](#m-two-ui-removals) | 11, 15 | [Targeted checks and player retests](../evidence/M3-PLAYTEST-01-M-2026-12-30.md) |

**Coordination.** M is the last assignment in this list. Preserve L’s geographic backgrounds, K’s reader, G’s focus behavior and F’s shortcut handling. Serialize timing, desktop focus and rendered input.

### Shared rules for every assignment

- Recheck current status, [AGENTS.md](../../../AGENTS.md), affected [specifications](../../indexes/README.md), [decisions](../../design/GAMEPLAY_DECISIONS.md) and real callers. Use the relevant repository skills, including [diagnose-regression](../../../.agents/skills/diagnose-regression/SKILL.md), [review-performance](../../../.agents/skills/review-performance/SKILL.md), [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) and [fast-ui-polish](../../../.agents/skills/fast-ui-polish/SKILL.md) where applicable. Windows first, Godot 4.7.2. Paths like `ui/…` are under `main_project/scripts/`, test filenames under `main_project/tests/`. DFU paths start at [pinned Assets/Scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
- **Investigate** means reproduce, isolate the first divergence, fix confirmed defects and add coverage. If it matches the approved rule or remains inconclusive, report the evidence and smallest next check. Leave balance and unrequested policy unchanged. **Change** means implement the player's specified default and update directly affected contracts, decisions and tests, preserving approval history. Keep previous behavior available where requested. Hold only material unresolved product choices.
- Use ordinary owners, controls and committed state. Start with a short disposable fixture at the room, slope, menu or boundary. **No full PH walkthrough.** Keep setup separate from observed behavior. Follow [targeted verification](../TARGETED_VERIFICATION.md) with independent headless and rendered checks as applicable and fresh-process restores for persistence. Preserve unaffected assertions. For shared or recurring costs use [matched measurements](../PERFORMANCE_ENGINEERING.md#local-profiling).
- For UI, trace the DFU trigger, resources, strings and dismissal. Compare settled stock renders at matching scale and test actual clicks, shortcuts, keyboard/controller navigation and return focus. The report mentions additional pictures for 9–12 and 14. Only the text was attached. Use available references and add those pictures when provided. State what remains visually unverified.
- Finish with a scoped [mod support review](../../../.agents/skills/review-mod-support/SKILL.md). Keep localized, replaceable defaults and stable IDs. Follow a representative installed override and loose winner through actual play, validation, rejection and restore where relevant. Repair in-scope failures. Follow [state lifetime](../STATE_LIFETIME_POLICY.md), retain only useful state and preserve SAVE boundaries.
- Report each number, reproduction, cause or uncertainty, changes, short player retest, evidence, mod findings and remaining risks. Track only your own output roots and follow [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy). Validate changed docs and leave edits uncommitted. No automatic sign-off. PH-25, comprehensive qualification, broad sweeps and Windows exports remain deferred pending explicit authorization.

## A Enemy frame drops

[Investigation, matched results and player retests](../evidence/M3-PLAYTEST-01-A-2026-12-28.md) · [Follow-up on four possible causes](../evidence/M3-PLAYTEST-01-A-2026-12-28.md#four-follow-up-checks) · **User confirmed complete on December 28, 2026 EST through `a99d7277`.**

[Standalone implementation prompt for Assignment A](M3-PLAYTEST-01-A-ENEMY-PERFORMANCE-PROMPT.md)

**Investigate separately, then compare.** The player also had DFU open during the early fight. Capture Godot alone first. Prior [bear stairs](../evidence/PH-BEAR-STAIRS-2026-12-20.md) and [local flight](../evidence/PH-LOCAL-FLIGHT-2026-12-20.md) evidence found a blocked bat retrying elsewhere. Check whether that finding still applies to this build.

- [x] **2 · Bear closet.** Start at the foot of the climb in `B0000006.RDB`, placement 3. Compare first climb, repeat climb and opening door 51. Record pursuing and blocked actors, including out-of-view flyers. Extend `ph_bear_stairs.gd`.
- [x] **17 · First aggro.** Stage the first rat, bat and imp. Compare a quiet approach, single acquisition and group acquisition on the same route. Identify who actually heard or saw the player. Separate wake-up, pursuit, new attacks, casting and steady pursuit. Use `ph_population_performance_cases.gd` and the normal sensing and movement owners.

Both cases now have short selectors. See [A’s repeat instructions](../evidence/M3-PLAYTEST-01-A-2026-12-28.md#player-retests) for B. Run each mode independently from the repository root.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus bear-stairs -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus bear-stairs -AIDetails
```

Compare matched seed, pose, population, render settings and cache state. Capture F6 around the hitch. Report typical, slow and worst frame times in ms, physics ticks per draw, actor counts, retries, sensing, pathfinding, collision queries and rendering costs. Verify with probes off too. Show equivalent detection, pursuit, melee opportunities, door crossing and RNG. Do not mask a hitch by reducing awareness, disabling actors or skipping updates.

## B Ground pursuit

[Standalone implementation prompt for Assignment B](M3-PLAYTEST-01-B-GROUND-PURSUIT-PROMPT.md)

[Room traces, repair and player retest](../evidence/M3-PLAYTEST-01-B-2026-12-28.md) · **User confirmed complete on December 28, 2026 EST through `d1497331`.**

- [x] **18 · Investigate enemies stopping at props.** Reproduce a rat pressing into the first room's pedestals and an enemy navigating the archer room tables. Compare a small and larger ground actor, reachable paths around either side, a truly impassable gap and the player moving clear again. Distinguish intentional waiting, attack range, loss of target, blocked movement and repeated failed steering.
- Trace `npc/movement.gd` and `move/npc_kinematic_motor.gd`. Compare [ground detours](../evidence/PH-MELEE-DETOURS-2026-12-17.md) and [doorway steering](../evidence/PH-DOORWAY-STEERING-2026-12-20.md). Record movement intent, displacement, blocker, retry cost and attack eligibility. A reachable enemy should resume progress or attack. An unreachable one must stay responsive without tunnelling, swinging through cover or retrying expensively every tick.

## C Melee continuity and cleave

[Standalone implementation prompt for Assignment C](M3-PLAYTEST-01-C-MELEE-CONTINUITY-AND-CLEAVE-PROMPT.md)

[December 29 investigation, fixes and player retests](../evidence/M3-PLAYTEST-01-C-2026-12-29.md) · **User confirmed Assignment C complete on December 29, 2026 EST through `3899f1fd`, including the cleave follow-up.**

[Cleave dimensions and mod compatibility](../evidence/M3-PLAYTEST-01-C-CLEAVE-WIDTH-2026-12-29.md) · Follow-up for the wider swing.

- [x] **1 · Investigate kill interrupting the next swing.** With identical weapon, timing and mouse motion, vary only the target's remaining health. Compare miss, surviving hit, lethal hit and a kill with another eligible enemy. Hold Attack, then repeat with release and repress during recovery. Capture animation frame, strike marker, look reservation, camera delta, input reset reason, recovery end and first fresh gesture. Check corpse creation and any frame spike alongside combat cancellation.
- Start at [attack capture](../evidence/PH-ATTACK-LOOK-CAPTURE-2026-12-08.md), `input/player_combat_input.gd`, `combat/player_attacks.gd` and `ph_attack_look_cases.gd`. Run `& ./main_project/tools/verify_ph_attack_look.ps1 -Mode headless -Stage stock` and its rendered counterpart as applicable. [COMBAT-003](../../design/systems/COMBAT/COMBAT-003.md) keeps gesture look reserved while held, discards early motion and accepts fresh motion after recovery. Preserve hold-to-repeat separately. A kill alone should neither cancel the swing nor release look. Do not introduce buffered attacks.
- [x] **3 · Verify actual cleave.** The original investigation used 2.25 m reach and 0.25 m radius. [Current stock contact](../../../main_project/content/combat/player_attacks.json) uses 0.50 m horizontal and 0.375 m vertical radii, unchanged reach and cap 0 (uncapped) under the December 29 follow-up. Stage two genuinely qualifying enemies and one just outside it. Verify both enter `combat/player_contacts.gd` acquisition and follow each through revalidation, hit roll, damage and feedback. Include first-target death, miss, a wall, a protected civilian and a modded cap of one.
- Use `player_contact_cases.gd` plus a real PH encounter. Check [COMBAT-005](../../design/systems/COMBAT/COMBAT-005.md) ordering, one fatigue charge, practice per reached enemy and legitimate interruption on weapon break. If hits already work, report whether presentation hides them. The user approved widening separately under COMBAT-005-D21. HUD effects are unchanged.

## D Outdoor slopes

[Standalone implementation prompt for Assignment D](M3-PLAYTEST-01-D-OUTDOOR-SLOPE-TRAVERSAL-PROMPT.md)

[Report 4 investigation, checks and player retest](../evidence/M3-PLAYTEST-01-D-2026-12-29.md) · **User confirmed Assignment D complete on December 29, 2026 EST through `13888ba8`.**

- [x] **4 · Investigate uphill and downhill movement independently.** Start outdoors. Identify a reproducible generated bank and record pixel, local pose, slope, direction and speed. Compare straight and diagonal ascent, descent, stopping, crest, hollow and cell seam. Check both sides of the configured walkable threshold with a controlled slope.
- Compare rendered mesh, collision triangle normal, capsule support, step and snap decisions, vertical displacement and camera motion in `world/terrain_surface.gd`, `move/placement_authority.gd` and `move/ground_coordinator.gd`. Extend `terrain_play_cases.gd`. [MOVE-007](../../design/systems/MOVE/MOVE-007.md) separates uphill permission from physical support. Require smooth legal travel, stable footing, ordinary falling on genuine support loss and no diagonal bypass. Preserve climb, water and authored stairs.

## E Stealth practice

[Measured pace, Rest and reload checks](../evidence/M3-PLAYTEST-01-E-2026-12-29.md) · **User confirmed Assignment E complete on December 29, 2026 EST through `46afb46b`.** No excess stock credit found. Gameplay and balance unchanged.

[Standalone implementation prompt for Assignment E](M3-PLAYTEST-01-E-STEALTH-PRACTICE-PROMPT.md)

- [x] **16 · Investigate possibly fast Stealth gains.** The player used advancement on rest. Test that mode only. A measured finding of normal progression is a valid result. Measure elapsed real seconds, game minutes, actual Stealth rolls, accepted practice uses and displayed skill increases separately. Trace `npc/sensing.gd` → `char/skill_advancement.gd` and DFU `Game/EnemySenses.cs` → `StealthCheck`. Compare [previous evidence](../evidence/PH-STEALTH-2026-12-17.md), `stealth_lifetime_cases.gd` and `m2_stealth_cases.gd`.
- [NPC-010](../../design/systems/NPC/NPC-010.md) grants one stock use per eligible game minute across observers after a genuine roll, including failure. Compare no observer, one and several, slow even/odd minutes, prior detection, reused checks, bypasses and same-minute reload. Sneak input alone grants nothing. Check the clock rate and advancement threshold before proposing any balance change.

## F Indoor World Map

[Standalone implementation prompt for Assignment F](M3-PLAYTEST-01-F-INDOOR-WORLD-MAP-PROMPT.md)

[Implementation, targeted checks and retest](../evidence/M3-PLAYTEST-01-F-2026-12-29.md) · **User confirmed Assignment F complete on December 29, 2026 EST through `79991aca`.**

- [x] **13 · Change the default entry rule.** From a dungeon or building, ordinary World Map requests keep the current view and issue **“You cannot travel while indoors.”** once through localized feedback. Cover the Travel binding, map navigation and journal links that target the world view. Check that returning to the journal preserves the selection. Keep valid local, town and dungeon maps available.
- Trace `session/session_shell.gd` → `ui/place_map_view.gd` → `ui/travel_popup.gd`. The string already exists in `data/place_map_profile.gd`. Gate before creating the window or changing focus. Retain travel authorization independently. Expose indoor browsing as a validated mod option. Test dungeon, shop, outdoors, denied link, modded access and no incidental travel or discovery in `map_cases.gd` and `fast_travel_cases.gd`.
- DFU `Game/DaggerfallUI.cs` checks ordinary map entry. The guild service in `DaggerfallGuildServicePopupWindow.cs` activates teleport mode directly. Preserve a verified service-owned exception where supported. No generic indoor bypass, free Fast Travel or implementation of later guild services.

## G Pointer focus

[Standalone implementation prompt for Assignment G](M3-PLAYTEST-01-G-POINTER-FOCUS-PROMPT.md)

[Implementation, targeted checks and retest](../evidence/M3-PLAYTEST-01-G-2026-12-29.md) · **User confirmed Assignment G complete on December 29, 2026 EST through `647098e5`.**

- [x] **5 · Remove yellow keyboard focus frames after mouse use on tutorial and quest choices.** Check opening and restored prompts, Yes/No and a multi-choice case. Follow `quest/message_delivery.gd` → `ui/dungeon_message.gd`, including deferred focus and sprite styles. Cover `opening_cases.gd`.
- [x] **14b · Apply the same rule to dungeon map controls** in `ui/automap_view.gd` and its child dialogs. Include the explicit mouse `grab_focus()` in `ui/automap_controls.gd`. Extend `automap_controls_cases.gd`.
- Reuse the [pointer versus navigation precedent](../evidence/PH-14-STARTING-GOLD-FOCUS-2026-12-06.md). Inspect the first settled frame after a click **without moving the mouse**. Keyboard or controller navigation must restore visible focus, then mouse use hides it again. Preserve hover, pressed state, focus order, caret, keyboard confirmation, cancellation and exactly one choice. Avoid disabling focus globally.

## H Dungeon automap

[Screenshot follow-up for 14b/c](../evidence/M3-PLAYTEST-01-H-2026-12-29.md#screenshot-follow-up) · Confirm inline notes with Enter. Recheck mouse hover and clicks over Exit, compass and arrows. The separate hover outline is now opt-in. Preserve G’s accepted navigation behavior.

[Evidence, captures and short retest](../evidence/M3-PLAYTEST-01-H-2026-12-29.md) · **User confirmed Assignment H complete on December 29, 2026 EST through `99c01296`.** This includes the screenshot follow-up and the investigation for 14e. Any change to door display remains a separate player decision.

[Standalone implementation prompt for Assignment H](M3-PLAYTEST-01-H-DUNGEON-AUTOMAP-PROMPT.md)

Use [prior comparison](../evidence/PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md), [notes evidence](../evidence/IMP-026-3-NOTES-2026-12-24.md), `automap_micro_cases.gd` and `automap_marker_input.gd`. Preserve [G’s accepted focus behavior](../evidence/M3-PLAYTEST-01-G-2026-12-29.md).

- [x] **14a · Correct the entrance pixel.** In PH the player reports green at upper left versus lower right within the corresponding DFU block. Move the red player marker clear first. DFU `Game/Automap.cs` → `UpdateMicroMapTexture` uses `dungeon.StartMarker`. Our `loc/automap.gd` records a ray below the arrival pose. Compare those coordinates before changing `loc/automap_index.gd` half-block flooring or the Y flip in `ui/automap_overlay.gd`. Fix the first mismatch. Keep [LOC-018](../../design/systems/LOC/LOC-018.md) discovery and the full outline. Correct only the displayed anchor or projection. Preserve the actual entry, player overlay and return routing. Test a second layout and negative coordinates. No PH-specific offset or global flip based on one example.
- [x] **14c · Match the map note editor.** Compare DFU's input box to `ui/automap_view.gd` and `ui/parchment_entry.gd`. Match frame, text, caret, actions and dismissal. Preserve multiline text, map anchors, edit/delete, cancellation, teleporter notes and native reload.
- [x] **14d · Remember the view on close and reopen.** The view clears `_saved_camera` at open and close. Trace DFU `DaggerfallAutomapWindow.OnPush/OnPop`, including per-mode backup, recentering, slice and reset conditions. Test pan, rotate, zoom, both modes, close, move and reopen in the same visit. Keep compatible view state only for its useful life. Verify explicit reset and no stale camera across incompatible maps, visits or sessions. Keep this view state transient unless an approved persistence rule applies.
- [x] **14e · Investigate door rendering only.** Compare an ordinary closed and open leaf, a secret door and the exit arch with DFU's automap geometry and `Utility/RDBLayout.cs`. Report visibility and tradeoffs. Leave the default unchanged pending the player's choice. Keep obstruction, discovery and targeting independent of display.

## I Journal and notebook

[Checks, screenshots and retest](../evidence/M3-PLAYTEST-01-I-2026-12-29.md) · **User confirmed Assignment I complete on December 30, 2026 EST through `6d258a69`.**
The user supplied nine DFU screenshots with this assignment. The new native
notebook rejects declared text-only v1 saves.

[Standalone implementation prompt for Assignment I](M3-PLAYTEST-01-I-JOURNAL-AND-NOTEBOOK-PROMPT.md)

**Change the stock defaults together.** Use [UI-016](../../design/systems/UI/UI-016.md), [IMP-030 journal evidence](../evidence/IMP-030-4-JOURNAL-2026-12-26.md) and DFU `DaggerfallQuestJournalWindow.cs`, `Game/Player/PlayerNotebook.cs`, `PopupText.cs` and `DaggerfallHUD.cs`. Record the user's change to UI-016-D01. Preserve quest recovery, earned disclosures, read-only quest records, map links and stable identities.

- [x] **8 · Active Quests.** Show normal body text in classic yellow even when the first record is selected. The previous `ui/journal_view.gd` forced selected lines white. Keep intentional highlights distinct. Disable Search and related controls, slash shortcut, result entry and focus targets by default. Retain working search as a mod option covering only disclosed text.
- [x] **9 · Four actual views.** The Dialog Notes button must cycle **Active Quests → Finished Quests → Notebook → Messages → Active Quests**. Replace the three-entry cycle and hardcoded modulus. Present existing completed outcomes under the localized Finished Quests label without renaming durable keys. Keep alternative navigation configurable.
- [x] **9 · Notes.** Remove the stock Add button. Existing blank-area input in `_point` already starts an entry. Ensure empty and populated pages work, including a full page and accessible non-pointer input. Preserve an opt-in Add control. Match DFU's list, dated headers and input parchment. Capture creation date, time and applicable place from committed owners when adding the note. Never invent a creation date on reopen. Preserve stable IDs, literal text, edit/cancel/delete and duplicate notes. The previous `char/notebook.gd` stored only text per ID. Update validation and [SAVE contract](../SAVE_NATIVE_OWNER_CONTRACT.md#personal-notebook) together. Verify in a fresh process and disclose compatibility limits.
- [x] **9 · Messages.** Trace actual HUD publications through `ui/hud_notices.gd` into the recent, player-readable list. DFU keeps up to 50 recent messages. Define the session boundary and release on replacement or retirement. Keep only text needed by this view, with no processing receipts, hidden quest data, replay or automatic journal writes. Verify real notices, order, empty state, rollover, no duplicate redraw or load delivery and no leakage between characters. Update stock and opt-in tests in `quest_play_cases.gd` and affected journal callers.

## J Parchment and skill text

[Standalone implementation prompt for Assignment J](M3-PLAYTEST-01-J-PARCHMENT-AND-SKILL-TEXT-PROMPT.md)

[Measurements, captures and retests](../evidence/M3-PLAYTEST-01-J-2026-12-30.md) · **User confirmed Assignment J complete on December 30, 2026 EST through `a4151669`.**

- [x] **6 · Fit book Info to its text.** Exercise Inventory → Info on a short book, a long title/author and a long localized case. Trace `ui/inventory_info.gd` → `ui/inventory_feedback.gd` → `ui/creation_popup.gd`. Compare measured paragraph, actual wrapped label, padding, scale and scrollbar width after layout. Resize parchment in the supported increments, use its available area and scroll only on real overflow. Preserve the full text. Check an ordinary item and a creation popup sharing that helper. Use `reading_inventory_cases.gd`.
- [x] **7 · Improve skill-row legibility.** In `ui/character_sheet_view.gd`, `skills()` previously subtracted two from line height. Inspect FONT0003 percent glyphs, shadow, baseline, row pitch and clipping at native scale and a noninteger display scale. Compare Primary, Major and Minor with DFU. Correct spacing or glyph rendering where measured. Preserve aligned columns, three-digit values, recent/modified colors, Miscellaneous scrolling and hit targets. Check `verify_ph_character_sheet.ps1 -Mode rendered -Stage popup` under `main_project/tools/`.

## K Book reader

[Standalone implementation prompt for Assignment K](M3-PLAYTEST-01-K-BOOK-READER-PROMPT.md)

**User confirmed Assignment K complete on December 30, 2026 EST through `4572dba5`.** [Report 10 evidence and retest](../evidence/M3-PLAYTEST-01-K-2026-12-30.md) cover the eight supplied DFU views, bounded 24-unit steps, mouse focus, publication and fresh-process restores.

- [x] **10 · Make continuous scrolling the stock reader.** DFU `DaggerfallBookReaderWindow.cs` clips one continuous document. Its arrows call `ScrollBook` with a 24-unit increment. Match direction, wheel, keys, repeat behavior, limits and sound timing. Keep paged reading as a validated mod option. Record the player's change to [UI-014-D01](../../design/systems/UI/UI-014.md).
- Trace `ui/reading_view.gd` pagination, painting, input and resume through `world/readables.gd` and `data/readables.gd`. Preserve custom images, aspect ratios, inline placement, passage anchors, localization, access rules and return to the originating inventory. Test a long stock book, short book and illustrated mod spanning a former page boundary. Scroll both ways, resize, close, reopen and cold-load. Use `readable_cases.gd` and `reading_inventory_cases.gd`. Check bounded rendering cost and ensure journal controls stay independent.

## L Paperdoll background

[Standalone implementation prompt for Assignment L](M3-PLAYTEST-01-L-PAPERDOLL-BACKGROUND-PROMPT.md)

**User confirmed Assignment L complete on December 30, 2026 EST through `0652ca2c`.** The user supplied four DFU Inventory screenshots and explicitly requested Geographic Background on by default. This supersedes the prompt's race-default and proposal-only instructions below. [Report 12 evidence and retest](../evidence/M3-PLAYTEST-01-L-2026-12-30.md) cover the forest outside, stairs inside, shared Character Sheet, overrides and restore.

- [x] **12 · Investigate the PH backdrop with matched settings.** DFU `Game/UserInterface/PaperDoll.cs` → `GetPaperDollBackground` consults `EnableGeographicBackgrounds`, **false** in [pinned defaults](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Resources/defaults.ini.txt). Normally the race template supplies the image. The enabled branch checks region validity, town, dungeon (`SCBG07I0.IMG`), graveyard and region. A transformation can override the background first.
- Compare the same race, form, equipment, screen and crop in PH and outside. Check `av/inventory_art.gd` → `appearance_sources`, `av/paperdoll_compositor.gd` and [paperdoll data](../../../main_project/content/items/paperdoll.json). Verify character sheet and inventory, including equipment changes. Extend the shared compositor check in `ph_character_sheet_cases.gd`. Fix a proven source, crop or refresh mismatch. If this is the optional DFU setting, report the comparison and propose the option separately. Avoid forcing the dungeon image globally.

## M Two UI removals

[Standalone implementation prompt for Assignment M](M3-PLAYTEST-01-M-TWO-UI-REMOVALS-PROMPT.md)

[Implementation and focused evidence](../evidence/M3-PLAYTEST-01-M-2026-12-30.md) are ready for player review. Both checkboxes below await user acceptance.

- [ ] **11 · Blank empty spellbook.** `ui/spellbook_view.gd` draws `messages.empty` for an empty list. Leave that area blank in stock. Preserve the localization key for overrides, nonempty selection, real cost and error text. Open with zero, then one learned spell. Check keyboard focus and dismissal in `physical_spellbook_cases.gd`.
- [ ] **15 · Remove “Vitals and effects” from Pause.** Remove its button and obsolete navigation slot from the pause branch in `session/session_shell.gd`. Preserve the vitals service, HUD, active-effect detail and status paths. Check Pause and Resume, save/load access and focus order with and without an active effect. Extend `ph_status_cases.gd` where appropriate.
