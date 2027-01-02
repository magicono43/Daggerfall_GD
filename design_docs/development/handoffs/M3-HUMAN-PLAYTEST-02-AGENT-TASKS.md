# M3 human playtest 02 · Agent assignments

**Open · Updated January 1, 2027 EST.** These 24 assignments cover the player’s 19 numbered observations (19–37). P2 follows up on report 31. Letters continue the [completed A–M list](M3-HUMAN-PLAYTEST-01-AGENT-TASKS.md). The review used `360051b3` plus local first-pass documentation updates. [M3 stays open](../MILESTONES.md#m3) for human testing. M4 is on hold.

**AH is ready for player review.** The user confirmed N through `260c9c25` and O through `c82e1d2e` complete on December 30, 2026 EST, followed by P through `2c4bebc4`, P2 through `f72505d2`, Q through `f5333037`, R through `fd649b1e`, S through `0703bbf0` and T through `5138a17e` on December 31. The user confirmed U through `9ed1601a`, V through `4633ea01`, W through `c28c1c68`, X through `3e61f5e6`, Y through `049b209e`, Z through `07c251fb`, AA through `d73a142d`, AB through `195a19c5`, AC through `6bed5b6d`, AD through `61b2db76`, AE through `743793c2`, AF through `1d093b1e` and AG through `126be280` on January 1, 2027 EST.

## Assignment queue

Priorities are recommendations. Each row links to one agent assignment. Suffixes split a report across symptoms so evidence for one cannot close the others. **First** covers the crash and blocked movement. **High** covers costly stalls, traversal and gameplay. **Check** means establish the behavior before deciding on a fix. **Polish** covers presentation and interaction.

| Status | Priority | Assignment | Reports | Expected result |
| --- | --- | --- | --- | --- |
| Complete | First | [N · Nighttime town crash](#n-nighttime-town-crash) | 37 | [Accepted repair and limits](../evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md#user-acceptance) |
| Complete | First | [O · Blocked stair descent](#o-blocked-stair-descent) | 20 | [Accepted movement fix and measured flights](../evidence/M3-PLAYTEST-02-O-2026-12-30.md#user-acceptance) |
| Complete | High | [P · Town arrival and walking hitches](#p-town-arrival-and-walking-hitches) | 31a, 31b | [Accepted arrival and repeat walk results](../evidence/M3-PLAYTEST-02-P-2026-12-31.md#user-acceptance) |
| Complete | High | [P2 · Background World Construction and Streaming](#p2-background-world-construction-and-streaming) | 31a, 31b follow-up | [Accepted background construction and follow-up](../evidence/M3-PLAYTEST-02-P2-2026-12-31.md#user-acceptance) |
| Complete | High | [Q · Inn exit and tree pop-in](#q-inn-exit-and-tree-pop-in) | 36 | [Accepted inn return and foliage results](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#user-acceptance) |
| Complete | High | [R · Save time and size](#r-save-time-and-size) | 27 | [Accepted investigation and R2–R6 save improvements](../evidence/M3-PLAYTEST-02-R-2026-12-31.md#user-acceptance) |
| Complete | High | [S · Outdoor water and shorelines](#s-outdoor-water-and-shorelines) | 19 | [Accepted coast and settlement water fixes](../evidence/M3-PLAYTEST-02-S-2026-12-31.md#user-acceptance) |
| Complete | High | [T · Potion identity and remote use](#t-potion-identity-and-remote-use) | 21a | [Accepted potion identity and direct drinking](../evidence/M3-PLAYTEST-02-T-2026-12-31.md#user-acceptance) |
| Complete | High | [U · Contextual loot actions](#u-contextual-loot-actions) | 22 | [Accepted pickup, gear and Use](../evidence/M3-PLAYTEST-02-U-2026-12-31.md#user-acceptance) |
| Complete | High | [V · Levitation controls](#v-levitation-controls) | 21b | [Accepted pitch, Float bindings and posture fixes](../evidence/M3-PLAYTEST-02-V-2027-01-01.md#user-acceptance) |
| Complete | Check | [W · Potion loot odds](#w-potion-loot-odds) | 21c | [Accepted stock rates and corpse checks](../evidence/M3-PLAYTEST-02-W-2027-01-01.md#user-acceptance) |
| Complete | High | [X · Armed enemy damage](#x-armed-enemy-damage) | 26 | [Accepted per-strike HP and hand selection](../evidence/M3-PLAYTEST-02-X-2027-01-01.md#user-acceptance) |
| Complete | High | [Y · Status always opens the messages](#y-status-always-opens-the-messages) | 25a | [Accepted Status on H and Vitals on I](../evidence/M3-PLAYTEST-02-Y-2027-01-01.md#user-acceptance) |
| Complete | High | [Z · Disease visibility and spell icons](#z-disease-visibility-and-spell-icons) | 25b, 25c | [Accepted condition visibility and active art](../evidence/M3-PLAYTEST-02-Z-2027-01-01.md#user-acceptance) |
| Complete | High | [AA · Stomach Rot](#aa-stomach-rot) | 25d | [Daily damage matches DFU. Maximum HP stays unchanged.](../evidence/M3-PLAYTEST-02-AA-2027-01-01.md#user-acceptance) |
| Complete | Polish | [AB · Use Magic Item window](#ab-use-magic-item-window) | 24 | [Accepted plain list and HUD notice](../evidence/M3-PLAYTEST-02-AB-2027-01-01.md#user-acceptance) |
| Complete | Check | [AC · Swing and miss audio](#ac-swing-and-miss-audio) | 23 | [Removed extra free swing on contact. End pop unresolved.](../evidence/M3-PLAYTEST-02-AC-2027-01-01.md#user-acceptance) |
| Complete | Check | [AD · Exterior music and loop timing](#ad-exterior-music-and-loop-timing) | 28a, 28b | [Entrance selection, shared pixels and measured repeats](../evidence/M3-PLAYTEST-02-AD-2027-01-01.md#user-acceptance) |
| Complete | Polish | [AE · Outdoor fog and nighttime trees](#ae-outdoor-fog-and-nighttime-trees) | 29, 33 | [Player acceptance and evidence](../evidence/M3-PLAYTEST-02-AE-2027-01-01.md#user-acceptance) |
| Complete | Polish | [AF · World Map opening and controls](#af-world-map-opening-and-controls) | 30a, 30b, 32a | [Player acceptance and evidence](../evidence/M3-PLAYTEST-02-AF-2027-01-01.md#user-acceptance) |
| Complete | Polish | [AG · Settlement Local Map tiles](#ag-settlement-local-map-tiles) | 32b | [Player acceptance and evidence](../evidence/M3-PLAYTEST-02-AG-2027-01-01.md#user-acceptance) |
| Player review | Polish | [AH · Fast travel quote and blackout](#ah-fast-travel-quote-and-blackout) | 30c, 30d | [Classic quote, countdown and plain black loading](../evidence/M3-PLAYTEST-02-AH-2027-01-01.md) |
| Open | Check | [AI · Tavern NPC animation](#ai-tavern-npc-animation) | 34 | Establish which placed people should animate. |
| Open | Check | [AJ · Innkeeper interaction](#aj-innkeeper-interaction) | 35 | Make current service availability clear and keep rentals in M4. |

## How to assign the work

For AH, use this request.

> Read AGENTS.md and carry out Assignment AH from `design_docs/development/handoffs/M3-PLAYTEST-02-AH-FAST-TRAVEL-QUOTE-AND-BLACKOUT-PROMPT.md`. Match DFU’s three Fast Travel totals and brief day countdown on the quote, then show plain black while loading. Keep the detailed breakdown and progress text opt-in for mods. Preserve departure checks and recovery. Verify a real trip and targeted failure paths with short disposable setups and no full PH walkthrough. Finish with the mod support review.

For other assignments, replace AH with the chosen letter in this request.

> Review the current repository and handle Assignment AH from `design_docs/development/handoffs/M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md`. Follow the shared rules, address each listed observation, verify the result through normal gameplay, and finish with a mod support review. Report evidence, limitations and a short player retest. Keep the work scoped to that assignment.

- **Town work.** Keep the independent N, P, P2 and Q results for the crash, arrival, walking and inn return. Use the recorded town, date, camera and hardware for matched comparisons if AE or AH changes shared presentation. Do not overlap measurements.
- **Shared code.** Preserve the accepted O and S fixes when changing movement. Preserve T’s potion identity and direct drinking, U’s contextual pickup and V’s flight controls. Keep W’s stock loot separate from the equipment selected for X. Preserve Y’s Status (H) and Vitals (I) routes and Z’s condition visibility rules in AA. Preserve AF’s controls and pointer feedback while working on AG or AH. AI and AJ can share one tavern fixture.
- **Player decisions.** H always opens the Status messages. Stock disease and poison icons stay hidden, including poison from enemy weapons. Mods may show disclosed conditions. Cure availability (25e), paid temple treatment and room rentals stay in M4. The default World Map gets outlined location pixels. Both settlement Local Map views omit road tint by default under [amended WORLD-016-D01](../../design/systems/WORLD/WORLD-016.md#confirmed-requirements). Preserve these decisions even where older evidence or DFU settings differ.

## Shared rules for every assignment

1. **Review current work first.** Check Git status, diffs, history, [AGENTS.md](../../../AGENTS.md), relevant [specifications](../../indexes/README.md), [decisions](../../design/GAMEPLAY_DECISIONS.md), owner contracts and later fixes. Use the relevant repository skills for [regressions](../../../.agents/skills/diagnose-regression/SKILL.md), [performance](../../../.agents/skills/review-performance/SKILL.md), [DFU traces](../../../.agents/skills/trace-dfu-behavior/SKILL.md) and [UI comparisons](../../../.agents/skills/fast-ui-polish/SKILL.md). Paths like `move/…` start under `main_project/scripts/`, case files under `main_project/tests/`, and runner names under `main_project/tools/`. DFU refers to the [pinned source](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/). Keep references and classic data read-only.
2. **Trace before changing behavior.** Reproduce the observation, check the real trigger, owner, consumer and rejection path, and compare the applicable DFU source, assets and approved differences. Investigations may conclude “matches” or “inconclusive.” Give evidence and the smallest missing check. Fix demonstrated defects. For requested changes implement the specified default, keep optional behavior replaceable and update affected decisions, tests and contracts with history intact. Ask before changing material gameplay or milestone scope beyond direction.
3. **Integrate into play.** Use Godot 4.7.2 on Windows first. Build a short disposable setup at the stair, corpse, shore, town or inn as needed. Exercise normal input and production owners from there. **No full PH walkthrough.** Fixtures can arrange state, but the repaired route must work in ordinary play. Never use the player’s live saves or settings as test targets. Preserve [state lifetime](../STATE_LIFETIME_POLICY.md), owner boundaries, validation, RNG, save coherence and release.
4. **Keep checks targeted.** Follow [verification and evidence](../TARGETED_VERIFICATION.md). Named cases and selectors below are suggestions for finding a small test. Bare `town-*` and `quick-*` selectors refer to `verify_ph_crossing.ps1 -Focus`. Check current parameters and setup first. Reuse still-valid evidence with its limits. Run independent headless and rendered checks as applicable and separate-process restores for persistence. Add focused coverage for escaped regressions, including failure or retry where relevant. Comprehensive qualification, broad sweeps, PH-25 and Windows exports remain deferred, awaiting explicit user instruction and authorization.
5. **Measure costs where relevant.** For recurring or expensive work, establish a matched baseline before edits. Compare identical state, workload, settings, cache warmth and content. Report attempts, frame times in ms including spikes, work counts, resource growth, readiness and time until input works. Separate worker, main-thread, rendering and waiting costs where measurable. Verify the fix with probes off and check for costs shifted to startup or first use. Keep gameplay, visibility and interactions intact. For a [play hitch](../PERFORMANCE_ENGINEERING.md#investigate-a-hitch-in-ordinary-play), the optional `--profile-play` path uses ordinary settings and saves. Isolate the profile first. F6 marks the hitch, then allow four draws and use F5 to write if available. A crash may leave no profile.
6. **Check player-facing results.** Trace DFU entry through dismissal, actual resources, wording, sounds, timing, commands and focus. Compare settled stock renders at like scale with available references and source measurements. Test pointer, keyboard and controller paths where applicable. State what remains visually or audibly unverified.
7. **Finish with a [mod support review](../../../.agents/skills/review-mod-support/SKILL.md).** Keep public IDs stable, defaults localized and policies replaceable. Follow a relevant installed override and loose winner through validation, actual use, rejection, fallback and restore where applicable. Repair in-scope gaps. Report each observation separately with reproduction, evidence, before/after outcome, residual risks, mod findings and a short player retest. Link the evidence here, check documentation and follow [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) for exact new output roots. Leave changes uncommitted and acceptance to the player.

## N Nighttime town crash

[Standalone implementation prompt for Assignment N](M3-PLAYTEST-02-N-NIGHTTIME-TOWN-CRASH-PROMPT.md)

[Investigation and reusable Burgley route for P/Q](../evidence/M3-PLAYTEST-02-N-2026-12-30.md) · [Foliage and town batch follow-up](../evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md) · **User confirmed complete on December 30, 2026 EST through `260c9c25`.** The reproduced device loss occurred in a different view. Two fresh stock crossings passed after the near foliage repair. The exact original trigger remains uncertain. Avoid the old rendered variants.

- [x] **37 · Investigate.** While facing a lamp post during the nighttime town visit, the player saw about 15 seconds of intermittent hangs, then the game closed. Preserve the first error and inspect resource lifetime before changing anything. The settlement and exact lamp are unknown.

**Incident evidence.** The local Windows log closest to the report starts at 22:37:54 UTC on December 30 with official Godot 4.7.2 and an empty enabled-mod list. At **7:32:19 PM EST on December 30, 2026** (00:32:19 UTC, December 31), D3D12 `texture_create` reports `CreateResource failed with error 0x887a0005` at `rendering_device_driver_d3d12.cpp:1404`. Invalid texture/RID errors and signal 11 follow in that second. The first script stack runs through `startup/startup_shell.gd:438`, `session/session_shell.gd:2464` and `show_language_settings` at `startup/startup_shell.gd:714`.

At that line the current code creates an `OptionButton`. The session renderer can append language controls whenever a presentation provider exists. Check what triggered the redraw and whether the device had already failed before that request. The stack does not establish that the player opened Settings or that the lamp caused the crash.

A private, ignored copy survives log rotation at `main_project/tests/.checks/m3-playtest-02-37-20261230-193219/Player.log` (SHA-256 `10C65C21053E2A060CD307474DA6CAB788C774D09540857AD7A8032A05A35CB7`). Preserve it as unique evidence. Do not commit it or depend on it being present on another machine.

**Check.** Start from a disposable night arrival. Compare standing still facing toward/away from an active lamp, crossing the same boundary, and a daylight control. Inspect `loc/location_assembly.gd::_placed_flats` (archive 210 lights), `time/exterior_climate.gd`, UI rebuilds, resource creation/retirement and CPU/render waits. The logged session lasted nearly two hours. Check for growth over a few representative transitions against a fresh session, without forcing repeated crashes or changing drivers. Distinguish a game-side defect from an unresolved engine/device failure. If unresolved, document the first error, the shortest route tried and which measurement would distinguish the remaining causes. A clean short run alone cannot close this.

## O Blocked stair descent

[Standalone implementation prompt for Assignment O](M3-PLAYTEST-02-O-BLOCKED-STAIR-DESCENT-PROMPT.md)

[Accepted movement fix, measured flights and player retest](../evidence/M3-PLAYTEST-02-O-2026-12-30.md#user-acceptance). The connected branch and its east turn are covered. The exact pair in the report remains uncertain.

- [x] **20 · Repair.** Reproduce from the top of the first rat-room stairs, the descent toward the first thief and both flights by the branch with two humans in adjacent rooms. Record actual block, pose, lane and direction for each. Verify the first tread and every subsequent tread without jumping, then reverse the route.

**Trace.** Follow `move/ground_coordinator.gd::physics_step` into `move/placement_authority.gd` ground following and step routes. Capture the first rejected sweep, contact normal, clearance, floor support and resulting motion. Compare low and high ceilings. Check history around [the outdoor slope work](../evidence/M3-PLAYTEST-01-D-2026-12-29.md) before attributing a regression.

**Check.** Extend `ph_stair_feel_cases.gd` and `source_stair_cases.gd` using real stair geometry (`verify_ph_stair_feel.ps1 -Route stairs`). Cover walk/run, centered and offset approaches, ascent, a genuine drop, a blocked ceiling and an outdoor descent control. Keep headroom, wall, ledge, landing and slope protections. Reject a per-stair exception or global snap increase.

## P Town arrival and walking hitches

[Standalone implementation prompt for Assignment P](M3-PLAYTEST-02-P-TOWN-ARRIVAL-AND-WALKING-HITCHES-PROMPT.md)

**December 31, 2026 EST.** [P measurements, repair and retest](../evidence/M3-PLAYTEST-02-P-2026-12-31.md). Both reports reproduced with current N shaders during optional street admission. The repair reduced the gaps. Short spikes remain. The user [confirmed P complete](../evidence/M3-PLAYTEST-02-P-2026-12-31.md#user-acceptance) through `2c4bebc4`.

**Player clarification.** N’s rendering changes may already have resolved some FPS drops. Measure each symptom independently on the current build. If it no longer reproduces, record the tested conditions and leave that path alone unless there is evidence of a remaining defect.

- [x] **31a · Arrival.** Recreate a medium-sized town at night through real fast travel. Measure the reported 3–4 seconds of low FPS after the loading screen. Timestamp travel commitment, exterior readiness, first visible draw, first accepted movement and stable play.
- [x] **31b · Walking.** Start already settled in that town. Trace the reported roughly two-second drops along a short repeatable walk. Mark the actual block, terrain cell and map-pixel crossings. Include a stationary turn and the same stretch again. Report occurrences per attempt and whether new content or a timed update coincided.

**Trace and check.** Start with `world/arrival_crossing.gd`, `world/exterior_residency.gd`, `world/terrain_window.gd`, `loc/location_assembly.gd`, `npc/civilian_population.gd` and `av/civilian_visuals.gd`. Separate job waits, scene attachment, texture uploads, collisions, lights and population even at night. Adapt `fast_travel_cases.gd`, `settlement_cases.gd` and `town_night_cases.gd` for short, measured routes. `town-fast-live` changes UI pause and `town-walk` includes a long approach. Compare cold and warm passes and one matched day control. Preserve arrivals, doors, residents and interactions. Share the route and measurements with Q. [Earlier location evidence](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md) predates this session.

## P2 Background World Construction and Streaming

[Standalone implementation prompt for Assignment P2](M3-PLAYTEST-02-P2-BACKGROUND-WORLD-CONSTRUCTION-AND-STREAMING-PROMPT.md)

**December 31, 2026 EST · User-directed follow-up to P.** Start from [P’s remaining construction costs](../evidence/M3-PLAYTEST-02-P-2026-12-31.md#why-the-frame-costs-changed). Measure the current build first. Move detached street preparation to a bounded background worker and stage installation on the main thread. Preserve required collision, deterministic publication, mod winners and a safe fallback.

[Implementation and original comparison](../evidence/M3-PLAYTEST-02-P2-2026-12-31.md) · [Frame spikes and daylight follow-up](../evidence/M3-PLAYTEST-02-P2-2026-12-31.md#frame-spikes-and-daylight-follow-up) · [User confirmed P2 complete](../evidence/M3-PLAYTEST-02-P2-2026-12-31.md#user-acceptance) through `f72505d2`. No Q entry or exit work.

- [x] **31a · Arrival.** Reduce slow frames as optional streets fill in after Fast Travel. Verify first movement, time to full detail and unchanged travel settlement.
- [x] **31b · Walking.** Reduce spikes on repeat street admission. Verify promotion, retirement, stale results, interaction and resource release. Give Q a fresh settled Arkhope comparison.

## Q Inn exit and tree pop-in

[Standalone implementation prompt for Assignment Q](M3-PLAYTEST-02-Q-INN-EXIT-AND-TREE-POP-IN-PROMPT.md)

[User confirmed Q complete](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#user-acceptance) on December 31, 2026 EST through `f5333037`. The player had flagged that P or P2 might already have resolved the slowdown.

The investigation used the [refreshed exterior comparison](../evidence/M3-PLAYTEST-02-P2-2026-12-31.md#follow-up-results) and [P’s original inn approach](../evidence/M3-PLAYTEST-02-P-2026-12-31.md#walking-and-inn-control).

- [x] **36 · [Inn return and foliage](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md).** At The Devil's Barbarian in Arkhope the sustained slowdown did not reproduce on the current build. Distant street trees and generated canopy appeared late at a fixed pose. The return now uses existing covered waits for nearby foliage. The original inn remains unidentified. The measurements do not attribute the timing change to P or P2.

**Trace and check.** Compare the already-resident route with indoor retirement, `world/exterior_residency.gd`, `av/terrain_display.gd`, `av/terrain_foliage.gd` and billboard publication. Count retained, rebuilt and late resources, including lights and civilians. Distinguish a valid distance cutoff from missing or late trees. Adapt `town_pace_cases.gd` and `town_night_cases.gd` for an actual inn door. Use `exterior_retirement_cases.gd` for isolated cancellation checks. Check placement, collision, clock, seasonal selection, restored interaction and bounded resources on another crossing. Verify both stall duration and visible pop-in again after any shared repair.

## R Save time and size

[Standalone implementation prompt for Assignment R](M3-PLAYTEST-02-R-SAVE-TIME-AND-SIZE-PROMPT.md)

[User confirmed R complete](../evidence/M3-PLAYTEST-02-R-2026-12-31.md#user-acceptance) on December 31, 2026 EST through `fd649b1e`, including R2–R6.
The first fix reused DATA’s locked ITEM resource signatures. The fixed wait improved.
Current remains account for most of the measured growth. A distinct fourth-save slowdown did not reproduce.

[R2](../evidence/M3-PLAYTEST-02-R2-2026-12-31.md) reduces copying during
capture and preflight and repeated work in the bounded reader and encoder.
It also measures 2,048 current notes, fresh restore and deletion.

[R3](../evidence/M3-PLAYTEST-02-R3-2026-12-31.md) separates gathering from
standalone checkpoint validation and reduces repeated ITEM lookups.

[R4](../evidence/M3-PLAYTEST-02-R4-2026-12-31.md) removes the redundant
stock actor derivation during gathering and reduces bounded value checks'
per-scalar cost while retaining both held validation passes.

[R5](../evidence/M3-PLAYTEST-02-R5-2026-12-31.md) reduces repeated
copies and inventory scans during capture and restore link checks.

[R6](../evidence/M3-PLAYTEST-02-R6-2026-12-31.md) reduces repeated
WORLD block decoding, CHAR archetype work and ITEM validation scans.

- [x] **27 · Investigate.** The fourth save for “World Map Tester” felt slow after many PH kills and a disease. Use a disposable equivalent. Compare saves one through four of the same state in new slots versus one reused slot. Then vary kills and remaining loot, disease, and both together at a matched slot count.

**Trace and check.** Time request, thumbnail, owner capture, validation, encoding, disk publication, slot probing and return to input separately in `save/capture_coordinator.gd`, `save/generation_bundle.gd` and `save/bundle_probe.gd`. Compare bytes and counts by owner, current generation, retained recovery files and transient work. Check [payload evidence](../evidence/IMP-038-1-PAYLOADS-2026-12-27.md), `save_slot_cases.gd` and `save_generation_cases.gd`. Restore an affected generation in a fresh process. Verify unique corpses, loot, illness and deadlines, and that failed publication leaves the prior save usable. Preserve valid facts and atomic recovery. Identify excess retained work before proposing any format change.

## S Outdoor water and shorelines

[Standalone implementation prompt for Assignment S](M3-PLAYTEST-02-S-OUTDOOR-WATER-AND-SHORELINES-PROMPT.md)

[Implementation, targeted checks and mod review](../evidence/M3-PLAYTEST-02-S-2026-12-31.md) · **User confirmed complete on December 31, 2026 EST through `0703bbf0`.** Coast entry lost immersion on resize. The town pond had a flat dry bed. Both now support wading, swimming and exit.

- [x] **19 · Investigate.** The player could walk across apparent exterior water. Locate a reproducible example in the open world and check a settlement water tile separately. Identify terrain data, ground height, water plane, depth, visual tile and any bridge, shallow ford or decorative wet surface first.

**Trace and check.** Follow `world/terrain_cell.gd`, the RMB ground in `loc/location_assembly.gd`, `move/placement_authority.gd::traversal_water_context` and `move/traversal_motor.gd::inspect` through the actual body. Compare the [existing lake check](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md) with `player_water_policy_cases.gd` and `magic_water_cases.gd`. Verify dry → shallow → deep → shore, a seam or rebase, water walking on/off and restore in water. Fix missing data, publication, detection or presentation at its source. Preserve supported surface swimming, dry roads and bridges. Document any deeper swimming feature outside the current contract.

## T Potion identity and remote use

[Standalone implementation prompt for Assignment T](M3-PLAYTEST-02-T-POTION-IDENTITY-AND-REMOTE-USE-PROMPT.md)

[Implementation, mod review and player retest](../evidence/M3-PLAYTEST-02-T-2026-12-31.md) · **User confirmed complete on December 31, 2026 EST through `5138a17e`.**

- [x] **21a · Change.** Start with a potion on an archer corpse. Stock ordinary potions should show their proper localized identity without identification and work from an eligible remote inventory. Check found, bought or created and already-held examples, including an existing unknown potion after load. Keep identification rules replaceable. Preserve separate enchanted-item rules, including use while unidentified, and ingredient, recipe and drug behavior.

**Trace and check.** Compare DFU `DaggerfallInventoryWindow` remote selection, `UseItem` and `DrinkPotion` with `item/construction_owner.gd::resolve_use`, `data/alchemy.gd`, `magic/potion_use.gd`, inventory and quick-use eligibility. The remote allowlist and dose policy are separate checks. Follow the [retrieval contract](../WORLD_RETRIEVAL_CONTRACT.md) and `move/world_interaction.gd`. Apply the effect once and consume one dose from its true owner, including the last dose, with correct empty-pile cleanup. Check stale/closed access, reserved or forbidden stock, failed effect, retry, refresh and restore. No free purchases, implicit transfer through a full pack or extra consumption. Compare the same carried dose via inventory and quick use.

## U Contextual loot actions

[Standalone implementation prompt for Assignment U](M3-PLAYTEST-02-U-CONTEXTUAL-LOOT-ACTIONS-PROMPT.md)

[Action table, checks and player retest](../evidence/M3-PLAYTEST-02-U-2026-12-31.md) · **User confirmed complete on January 1, 2027 EST through `9ed1601a`.**

- [x] **22 · Change.** The player reported that Equip on corpse gold said “Take this item before equipping it.” Match the normal gold pickup result in Equip and Remove. Trace DFU remote action ordering, including gold before equipment checks, and write a small action table for gold, real gear, consumables and non-equippable goods under Equip, Remove, Use and Info. Correct demonstrated mismatches.

**Trace and check.** Work from `ui/inventory_view.gd` through `move/world_interaction.gd` (`equip_from_loot`, `retrieve_before_equip`), ITEM custody and the normal currency owner. Reuse T’s remote guards. Verify one stack, last stack, failed or stale request, restricted source, real equipment with slot constraints and an Info click. Count value, transfer, message and pickup cue once, refresh both panes and verify persistence. Keep modded restrictions effective and unrelated equipment failures informative.

## V Levitation controls

[Standalone implementation prompt for Assignment V](M3-PLAYTEST-02-V-LEVITATION-CONTROLS-PROMPT.md)

[Reproduction, fixes and player retest](../evidence/M3-PLAYTEST-02-V-2027-01-01.md) · **User confirmed complete on January 1, 2027 EST through `4633ea01`.**

- [x] **21b · Investigate.** The player thinks the drink caused continuous ascent. Confirm the actual effect before changing movement. Use a known levitation potion and the same effect from a cast. Inspect input held across the inventory closing frame, camera pitch, Jump/Crouch release and any inherited velocity.

**Trace and check.** Compare pinned `LevitateMotor.cs` with `magic/traversal.gd` and `move/traversal_motor.gd::intent`. In a short room with floor and ceiling, measure no-input height, forward speed looking level/up/down, strafe, intentional ascent/descent, release, obstruction and expiry back to gravity. Extend `magic_traversal_cases.gd` (`verify_magic_traversal.ps1 -Stage basic`). Preserve intentional pitch control, duration, collision, fall handling and replaceable speed. Exercise remote drinking after T if available.

## W Potion loot odds

[Standalone implementation prompt for Assignment W](M3-PLAYTEST-02-W-POTION-LOOT-ODDS-PROMPT.md)

[Audit and player retest](../evidence/M3-PLAYTEST-02-W-2027-01-01.md#user-acceptance) · **User confirmed complete on January 1, 2027 EST through `c28c1c68`.** Imps and keyed humans each have one 3% chance for one dose. Stock rates unchanged.
The player accepted the [inventory bottle correction](../evidence/M3-PLAYTEST-02-W-2027-01-01.md#inventory-bottle-follow-up) separately.

- [x] **21c · Audit.** Two humans and one imp in one PH run had potions. Identify the actual enemy loot keys and distinguish carried equipment, guaranteed items, generated treasure and extra rolls. Compare DFU eligibility and per-roll odds with the resolved stock tables, including whether an imp can drop a potion at all.

**Trace and check.** Use `item/loot_assignment.gd`, `data/magic_loot.gd`, `rule/loot_formulas.gd`, `ph_population_loot_cases.gd`, `ph_loot_samples.gd` and `loot_assignment_cases.gd`. Report expected chance per enemy and doses conditional on a drop, with a bounded matched-seed check and a real corpse inspection. Check duplicate generation on revisit/load and a table override. Preserve deterministic draw order. Three finds alone justify no rate reduction.

## X Armed enemy damage

[Standalone implementation prompt for Assignment X](M3-PLAYTEST-02-X-ARMED-ENEMY-DAMAGE-PROMPT.md)

**User confirmed complete on January 1, 2027 EST through `3e61f5e6`.** [Evidence and limits](../evidence/M3-PLAYTEST-02-X-2027-01-01.md#user-acceptance) · [Short retest](../evidence/M3-PLAYTEST-02-X-2027-01-01.md#player-retest).
The regular Orc dealt 11 and 18 HP 200 ms apart in one animation. Each
marker used only the sword. Fixed the shared right-hand choice for two
usable weapons. Balance stays unchanged.

- [x] **26 · Investigate.** Stage a regular orc against a fixed defender. Compare the same orc with no weapon, a weaker one and a stronger one, another weapon user and a natural-only control. Trace the shared path for all eligible enemy families. Record the exact type, weapon, stats, difficulty, target armor, hit and applied HP change.

**Trace and check.** `combat/physical_settlement.gd` calls `Rule.prefer_natural`. Inspect `combat/physical_numeric.gd`, `combat/enemy_attacks.gd` and their DFU equivalents. Distinguish source selection from added damage, legitimate multiple strikes, attack frequency, bonuses, mitigation and poison ticks. Prove one settlement per legitimate hit with fixed rolls in `physical_settlement_cases.gd` and a live attack. Check a modded source preference. Correct only demonstrated errors, preserving approved multi-hit cases and balance.

## Y Status always opens the messages

[Standalone implementation prompt for Assignment Y](M3-PLAYTEST-02-Y-STATUS-ALWAYS-OPENS-THE-MESSAGES-PROMPT.md)

- [x] **25a · Change.** With Stomach Rot active the player got Vitals. Before Y, `session/session_shell.gd::open_status` chose `vitals_details` when there were disclosed groups. Stock Status must always open the normal DFU summary → health → dismiss chain, including H, a remap and controller. Preserve the character sheet Health shortcut and named symptoms when known.

**Trace and check.** Update [Status](../STATUS_INFO_CONTRACT.md), [input defaults](../INPUT_DEFAULTS.md), [HUD](../../../main_project/scripts/ui/GAMEPLAY_HUD.md), [Vitals](../../../main_project/scripts/char/VITALS_VIEW.md) and affected checks to reflect the change to [M’s accepted routing](../evidence/M3-PLAYTEST-01-M-2026-12-30.md). Keep Pause free of Vitals. Keep exact values and full effect details reachable in both Labeled and Minimal through a separate accessible route. Preserve passive indicators, selected providers and an opt-in details-first path. Resolve any new binding or UI decision against current contracts before adding it.

**User confirmed complete on January 1, 2027 EST through `049b209e`.** [Evidence and limits](../evidence/M3-PLAYTEST-02-Y-2027-01-01.md#user-acceptance) · [Short retest](../evidence/M3-PLAYTEST-02-Y-2027-01-01.md#player-retest). Stock H opens summary and health with or without disclosed effects. Remappable I reaches exact values in either HUD layout. The old shortcut is an explicit stock-view opt-in.

Use `session/status_info.gd`, `ui/status_view.gd`, `ph_status_cases.gd`, `magic_seven_cases.gd` and affected HUD/resource checks. Exercise empty, incubating, disclosed disease, ordinary spell and mixed states. Check input echo, long health text, closing, focus, token release and no action leaking into play. Z must not determine which screen H opens.

## Z Disease visibility and spell icons

[Standalone implementation prompt for Assignment Z](M3-PLAYTEST-02-Z-DISEASE-VISIBILITY-AND-SPELL-ICONS-PROMPT.md)

**User confirmed complete on January 1, 2027 EST through `07c251fb`.** See [25b · illness and weapon poison](../evidence/M3-PLAYTEST-02-Z-2027-01-01.md#25b-condition-visibility)
and [25c · spell and item art](../evidence/M3-PLAYTEST-02-Z-2027-01-01.md#25c-active-art).

- [x] **25b · Confirmed default, expanded January 1, 2027 EST.** Hide both disease and poison icons on the stock HUD, explicitly including poison from coated enemy weapons. Pinned DFU sets `ShowSpellIcon = false` in `StomachRot.SetProperties` and `PoisonEffect.SetVariantProperties`. Let mods opt disclosed diseases and poisons into the HUD independently. Preserve symptom notices, Status, Vitals, character sheet Health, progression and cure. Never reveal incubation or waiting poison through icons, tooltips, warnings or overflow. Keep protective magic such as Resist Poison eligible for spell art.
- [x] **25c · Repair.** Trace the yellow diamonds to their sources. Resolve proper icons for eligible active spells and item effects from actual definitions and approved assets. Use an appropriate fallback for genuinely unavailable art and distinguish expiry highlighting from placeholder art.

**Trace and check.** Follow `magic/conditions.gd::disclosed_effects` (including empty icon keys), `char/vitals_view.gd` and `ui/gameplay_hud.gd`. Compare DFU `HUDActiveSpells` and [existing icon evidence](../evidence/IMP-058-DELIVERY-2026-12-28.md). Extend `ph_hud_cases.gd` and `magic_seven_cases.gd` with a real cast, mixed effects, opt-in disease, missing/overridden icon, overflow, expiry, cure and restore. Check both HUD layouts and Y’s routing independently. Keep visuals separate from live effect lifetime.

<a id="aa-stomach-rot-and-available-cures"></a>

## AA Stomach Rot

[Standalone implementation prompt for Assignment AA](M3-PLAYTEST-02-AA-STOMACH-ROT-PROMPT.md)

- [x] **25d · Verified against pinned DFU. User confirmed complete on January 1, 2027 EST through `d73a142d`.** Current health fell by 4, 4, 1 and 5 across four midnights with maximum HP fixed at 63. The unshielded course included Loiter, a fresh-process restore and a TIME retry. Gameplay unchanged. [Evidence, mod review and player retest](../evidence/M3-PLAYTEST-02-AA-2027-01-01.md#user-acceptance)

**25e · Deferred to M4 by user direction on January 1, 2027 EST.** This supersedes the earlier Y and Z handoffs. Skip the disease and poison cure search, acquisition, use and service work. Paid temple treatment remains with [IMP-046](../tasks/IMP-046.md).

## AB Use Magic Item window

[Standalone implementation prompt for Assignment AB](M3-PLAYTEST-02-AB-USE-MAGIC-ITEM-WINDOW-PROMPT.md)

[Implementation, captures, targeted checks and mod review](../evidence/M3-PLAYTEST-02-AB-2027-01-01.md) · **User confirmed complete on January 1, 2027 EST through `195a19c5`.**

- [x] **24 · User direction, January 1, 2027 EST.** Match DFU’s plain Use Magic Item list with no initial selection. Omit the Use/Back buttons and detail strip. Select with a single click and activate with double-click or explicit confirmation. When no items qualify, show “You have no usable magic item” on the HUD and stay in play. Let mods independently restore the previous populated layout and empty window. See [UI-014-D02](../../design/systems/UI/UI-014.md).

**Trace and check.** Inspect `ui/quick_use_picker.gd`, `ui/quick_use_surface.gd`, `data/quick_use_profile.gd` and [quick-use evidence](../evidence/PH-27-QUICK-USE-2026-12-21.md). Use `quick_use_cases.gd` and `quick-play` with T’s known potion, a still-usable unidentified enchanted item, long localized rows and a replacement view. Test one real dose, targeted item use and cancellation, focus return and no double use. Keep inventory and magic authoritative.

## AC Swing and miss audio

[Standalone implementation prompt for Assignment AC](M3-PLAYTEST-02-AC-SWING-AND-MISS-AUDIO-PROMPT.md)

[Audio comparison, gameplay checks and mod review](../evidence/M3-PLAYTEST-02-AC-2027-01-01.md) · **User confirmed complete on January 1, 2027 EST through `6bed5b6d`.**

- [x] **23 · Investigate.** The player hears a slightly rougher longsword swing and a faint end pop even in DFU, with more static throughout and a stronger pop here. Prioritize a single enemy, where the noise may be most noticeable. Compare dagger, shortsword and longsword individually. DFU groups the shortsword with the longsword for art and the dagger for sound. Check actual pitch, source and mixer output across an air swing, a geometric miss, a failed hit roll and a landed strike. Make a small correction only if evidence supports it. An explained no-change result is acceptable.

**Trace and check.** Follow `av/combat_feedback.gd`, `av/audio_clip.gd` and `av/local_audio.gd` against pinned DFU selection and source format. Compare the decoded cue with one and then overlapping normal plays. Inspect sample rate, gain, clipping, duplicate submissions, voice cutoff and tails. Use `combat_feedback_cases.gd` and `local_audio_clip_cases.gd` plus a short listening comparison if available. Preserve C’s swing timing, cleave, event counts, volume controls and replacement cues. If the original contains the same noise, document it and avoid speculative filtering.

## AD Exterior music and loop timing

[Standalone implementation prompt for Assignment AD](M3-PLAYTEST-02-AD-EXTERIOR-MUSIC-AND-LOOP-TIMING-PROMPT.md)

[Entrance selection, repeat measurements and mod review](../evidence/M3-PLAYTEST-02-AD-2027-01-01.md#user-acceptance) · **User confirmed complete on January 1, 2027 EST through `61b2db76`.**

- [x] **28a · Selection.** The player confirmed a change near the dungeon entrance in DFU and wants that behavior for vanilla locations. Match DFU’s expanded location rectangle and daytime `NightSongs` there. Walk out and back within the same pixel, then compare wilderness and village music. Resolve shared pixels by committed position, authored bounds and validated priority. Keep music eligibility separate from settlement membership and discovery.
- [x] **28b · Gap.** Separate a repeat of the same track, a playlist change and a location change. Measure end of scheduled events, intended tail, stream end, queued restart and next output. Inspect `av/music_playback.gd` for extra waits, scheduling or preparation delays. Preserve intended rests, fades and valid replacement behavior.

Use `ph_dungeon_music_cases.gd` and `ph_music_fixtures.gd` with timing metadata and synthetic test signals. Check pause, resume, context churn and a replacement provider. Report the actual category and gap in milliseconds. Fix confirmed routing or added delays without reconstructing, sourcing or redistributing music.

## AE Outdoor fog and nighttime trees

[Standalone implementation prompt for Assignment AE](M3-PLAYTEST-02-AE-OUTDOOR-FOG-AND-NIGHTTIME-TREES-PROMPT.md)

[Implementation and measurements](../evidence/M3-PLAYTEST-02-AE-2027-01-01.md) · [Short player retest](../evidence/M3-PLAYTEST-02-AE-2027-01-01.md#short-player-retest). [User confirmed complete](../evidence/M3-PLAYTEST-02-AE-2027-01-01.md#user-acceptance) through `743793c2` on January 1, 2027 EST.

- [x] **29 · Fog.** Compare a fixed landmark at several measured distances against pinned DFU under matched clear daylight and a relevant weather change. Trace `av/exterior_lighting.gd::_fog` and `av/classic_sky.gd`. Separate fog curve/density, sky contribution, tint, exposure and visibility distance. Check horizons while turning toward and away from the light.
- [x] **33 · Trees.** The player confirmed in DFU that foliage beyond the light pool lacks the glow seen here. At the same night hour, compare trees near and far, inside and outside lamp influence, against ground, walls and other flats. Follow `av/terrain_foliage.gd` and `av/world_billboards.gd` through material, shading, tint and distance changes. Hold fog fixed while testing the tree path.

Use [seasonal evidence](../evidence/M3-SEASONAL-EXTERIOR-2026-12-28.md), `seasonal_cases.gd` and `climate_cases.gd`. Keep matched stills and sample brightness at identifiable points. Preserve regional and seasonal variants, weather changes, day/night transitions, light sources and modded palettes. Avoid global darkening to compensate for one material. Preserve [N’s cutout mitigation](../evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md). Compare matched frame costs and [Q’s tree visibility](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#trees-and-frame-comparisons) before and after.

## AF World Map opening and controls

[Standalone implementation prompt for Assignment AF](M3-PLAYTEST-02-AF-WORLD-MAP-OPENING-AND-CONTROLS-PROMPT.md)

[AF results and mod review](../evidence/M3-PLAYTEST-02-AF-2027-01-01.md) · [User confirmed complete](../evidence/M3-PLAYTEST-02-AF-2027-01-01.md#user-acceptance) through `1d093b1e` on January 1, 2027 EST. Outside in Gothway Garden, press M, watch the red region, then use I'm At and Enter. Check the red cross, outlined dots and right-click zoom. Find Burgley, pick it, wait for the flashes, choose Yes and cancel the quote. Use M twice and reopen. Hover and click Towns here and Detail on V, then try Tab or controller X. Only navigation should show a border. Leave the quote breakdown and arrival screen to AH.

- [x] **30a · Change.** Ordinary World Map opening starts on the full region-selection overview. Flash the current region red, then support normal selection and return. Use red “You are here” bars in the region view. Enable DFU’s optional thin black outline around location pixels by default and keep it configurable. Keep start-in-region behavior available to mods.
- [x] **30b · Change.** Compare the extra World Map controls with DFU, preserve needed access and move extras behind replaceable opt-ins. Remove the yellow pointer focus borders from stock buttons. Verify both hover and post-click paint.
- [x] **32a · Change.** Apply the same pointer rule to the settlement Local Map. Check keyboard/controller focus stays visible and follows the last actual input method on both maps, including after closing a child window.

**Trace and check.** Compare DFU `DaggerfallTravelMapWindow` opening, identification and region close, palette 244 (RGB 163, 39, 15), half-second cadence, current versus selected counts and `TravelMapLocationsOutline`. Inspect `ui/place_map_view.gd::open`, `ui/place_surface.gd::paint`, `ui/place_map_input.gd` and `data/place_map_profile.gd`. Trace both focus and hover artwork with [G’s input rules](../evidence/M3-PLAYTEST-01-G-2026-12-29.md).

Use [map evidence](../evidence/IMP-026-2-MAPS-2026-12-23.md), `map_cases.gd` and `map_mod_cases.gd` (`town-map`, `town-auto`). Capture flash on/off and settled states. Verify pan, zoom, search, filters, crowded markers, selection, routing to travel, cancellation and return. Preserve explicit destination links, public discovery limits and F’s stock indoor refusal with opt-in browsing. AG owns tile colors. AH owns the travel popup.

## AG Settlement Local Map tiles

[Standalone implementation prompt for Assignment AG](M3-PLAYTEST-02-AG-SETTLEMENT-LOCAL-MAP-TILES-PROMPT.md)

[AG results and mod review](../evidence/M3-PLAYTEST-02-AG-2027-01-01.md) · [User confirmed complete](../evidence/M3-PLAYTEST-02-AG-2027-01-01.md#user-acceptance) through `126be280` on January 1, 2027 EST. In Gothway Garden open V and pan northwest from First Class Supply Store to the blue guild by the pond. Check both Detail states and zoom, then close and reopen.

- [x] **32b · Investigate and repair.** Pin a wet-looking patch to the exact town, block, ground index, rotation/flip and map pixel. Compare dry and rainy views with the same location in DFU `DaggerfallExteriorAutomapWindow`. Determine whether the display comes from water, rain state, roads, footprints or a palette fallback.

**Trace and check.** `ui/place_tiles.gd` treats records 4 and 19–22 as roads. Records 20 and 21 overlap stock shallows. Compare [S’s Gothway Garden pond](../evidence/M3-PLAYTEST-02-S-2026-12-31.md#two-different-failures) with road and corner records 46, 47 and 55, plus a building and water edge at two zoom levels. Reuse [AF’s short town setup](../evidence/M3-PLAYTEST-02-AF-2027-01-01.md#reproduction-and-boundaries) for V. `town-auto` visits Burgley. Match DFU with no separate road tint in either stock view and keep an opt-in for mods. Preserve coordinate alignment, building colors, player marker and S’s physical water behavior.

## AH Fast travel quote and blackout

[Standalone implementation prompt for Assignment AH](M3-PLAYTEST-02-AH-FAST-TRAVEL-QUOTE-AND-BLACKOUT-PROMPT.md)

[AH results and mod review](../evidence/M3-PLAYTEST-02-AH-2027-01-01.md) · Implemented for player review. Try the paid trip to Burgley and a free return. Check the countdown, cancellation and first steps after arrival. Acceptance remains open.

- [ ] **30c · Change.** Under the January 1 [TIME-014 amendment](../../design/systems/TIME/TIME-014.md#confirmation-and-commitment-handoff), show DFU’s carried gold, total fare and rounded days. No lower parchment, detail inspector or breakdown prompt in stock. Keep exact terms, waiver, tender, waits and extra risk information available to mods. Preserve disease or poison confirmation for disclosed conditions, refusals and owner revalidation.
- [ ] **30d · Change.** Follow [amended UI-020](../../design/systems/UI/UI-020.md#detailed-rules-and-behaviors). Count down days on the quote as in DFU, then show plain black for ordinary loading. Keep timing replaceable and progress text opt-in. Preserve visible interruptions, actionable failures and recovery. Show the destination when ready and release input exactly once.

**Trace and check.** Follow `ui/travel_popup.gd`, `time/fast_travel.gd` and `session/session_shell.gd::travel_progress` against [travel evidence](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md). Use `fast_travel_cases.gd` with one short real trip from the map, a multi-day countdown, changed terms, refusal, cancellation before debit and a failed arrival. Capture the quote, transition frames and first controllable draw. Verify one charge and time advance on success. Time the countdown separately to keep P’s timings comparable and avoid extending the blackout to disguise a stall.

## AI Tavern NPC animation

- [ ] **34 · Investigate.** The precise tavern flat is unknown. Identify representative people in an actual inn by town, building, placement, archive and record. Verify frame counts and whether DFU actually animates each one. Distinguish an authored static pose from an animated sequence or directional frames.

**Trace and check.** Inspect `loc/location_assembly.gd::_placed_flats`, `npc/placed_people.gd` and `av/world_billboards.gd` against [placed-person evidence](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md). Separate placed service NPCs from roaming civilians. Compare a known animated record with a static control over a full cycle. Check cadence, pause, interaction target, return visit, resource release and a replacement flat. Avoid frame work for static or retired records. Document tested identities and leave the exact sighting unverified if it cannot be identified.

## AJ Innkeeper interaction

- [ ] **35 · Audit and repair the existing menu.** The player saw Talk and Inn, then “That interaction is unavailable.” Compare the occupied tavern’s actual innkeeper and a regular patron against DFU `DaggerfallTavernWindow` (Talk, Room, Food and Drink). Identify what each currently delivered capability can really do, including hours and refusal. Explain which differences are pending features.

**Trace and check.** Follow `npc/placed_people.gd::_offer`, `data/placed_policy.gd` and `ui/dungeon_message.gd::_service_menu` through the selected provider. Correct misleading generic or dead options using the established unavailable-service convention. Keep Talk, working routes and authorized mod providers reachable. Verify open, cancel, return to play, off-hours and a missing provider with `placed_cases.gd` and `town-placed-hours`. No charge or claimed benefit on failure.

**Boundary.** The user accepts unfinished services for now. Leave property and room entitlements to [IMP-060](../tasks/IMP-060.md) and paid service routing to [IMP-046](../tasks/IMP-046.md). Record missing food/drink support for later scoping. Do not invent meals, beds or paid services, or treat travel lodging costs as room ownership.
