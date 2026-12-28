# IMP-036 Increment 1 · Both starting locations and world setup

Implement [IMP-036 Increment 1](../tasks/IMP-036.md#delivery-sequence) for M3
in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, localized settings and feedback, focused
maintained checks, contracts, evidence and a closing mod support review
with in-scope repairs. Script paths below start at `main_project/scripts/`.

**Make both starts playable through ordinary New Game.** By default the
player starts in the deep cave. A saved Settings / Setup choice places
the created character immediately outside Privateer's Hold, facing away
from the entrance. From there the player can turn and enter, walk away,
travel or save immediately and reload. Until first entry, the dungeon
remains unvisited.

## Agreed boundary

On December 27 the user explicitly chose to play **both** routes now,
with the tutorial and main-story opening next. Finish steps 1–2 of the
[approved plan](../tasks/IMP-036.md#approved-fresh-start-plan). Keep all
required placement, owner and presentation gates. The interim exception
permits releasing control without the opening quests on these two routes.
Document where Increment 2 will insert its queue before CORE reports
success. Keep fresh startup distinct from native restore.

Leave [QUEST-004](../../design/systems/QUEST/QUEST-004.md) startup registration,
the [immediate queue and exterior adaptation](../STARTUP_CONTENT_REVIEW.md#opening-trace)
and required story versus optional tutorial failure handling to Increment 2.
The [source inventory](../../../main_project/content/faction_quest/profile.json)
includes `_BRISIEN` and `_TUTOR__`. Source availability alone establishes
no activation. Preserve ordinary quest use. No opening history, clocks,
letters, dummy prompts, retroactive starts on load, alternate origins,
worldless path, new test menus or autosave.

Read [CORE-011](../../design/systems/CORE/CORE-011.md) and
[D01–09](../../design/GAMEPLAY_DECISIONS.md#core-011-interview-decisions),
[CORE-012](../../design/systems/CORE/CORE-012.md) and
[D01–09](../../design/GAMEPLAY_DECISIONS.md#core-012-interview-decisions),
the [approved grants](../STARTUP_CONTENT_REVIEW.md#baseline-grants),
[task prerequisites and GAD-02/03/07/09/11](../tasks/IMP-036.md#prerequisites-and-proposed-integration),
[CORE-007](../../design/systems/CORE/CORE-007.md) and
[CORE-010](../../design/systems/CORE/CORE-010.md). Check the current tree
and real callers before editing.

- Reuse [IMP-015](../evidence/IMP-015-ACCEPTANCE-2026-11-27.md),
  [PH-22 entry](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md#ownership-and-lifetime),
  [career effects](../evidence/PH-22-CAREER-TRAITS-2026-12-21.md#ownership-timing-and-replacement)
  and [current entry bindings](../../../main_project/scripts/session/M2_ENTRY.md).
  The creator, cave landing, class grants and native continuation already
  work. Close gaps found against the approved table. Preserve existing
  character creation, optional introductions and ordinary title flow.
- Use the accepted [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md)
  and [IMP-038 through `426e6c3b`](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)
  for restore, including IMP-029/030 owner links. The [recorded limits](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#acceptance-map-and-limits)
  still apply. Verify the delivered IMP-033/058 starting spells and effect
  services and [IMP-035 travel climate](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#what-runs)
  for this entry path. Their wider scopes stay open. If a required
  provider is genuinely missing, identify the exact dependency, keep that
  path closed and continue independent work. Never substitute a fixture.

## Capture the player's choice

1. Follow [CORE-003](../../design/systems/CORE/CORE-003.md) and
   [After Continue](../../../main_project/scripts/startup/README.md#after-continue).
   Use the existing creator settings at `startup/startup_controller.gd::start_settings`
   and `startup/startup_shell.gd::_creation_setting`. Support a default
   **inside** choice. Match DFU's checked **Start In Dungeon** and its
   explanation, with one explicit conversion if storing an outside flag.
   Keep defaults, localized copy, focus and application/save feedback
   consistent. A missing preference on an existing profile starts inside.
2. Trace `session/session_shell.gd::open_creation` through
   `char/creation_view.gd::action` (Overview → OK), navigation capture and
   `char/creation_draft.gd` capture, submit, authentic and retry.
   `configure_entry` currently samples advancement and lights on open.
   Capture the effective start choice **at finalized submission** under
   the same immutable character, revision, content ticket and provider
   checks. Guard cached captures, repeats, cancellation, retry, delayed
   video callbacks and edits made after submission. Do not re-read a
   live preference during placement or restore. Keep other option
   semantics intact.
3. Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
   and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
   before editing. In pinned DFU inspect [AdvancedSettingsWindow](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallAdvancedSettingsWindow.cs)
   Gameplay, AddCheckbox and SaveSettings, [GameSettings.txt](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/GameSettings.txt)
   keys `startInDungeon` and `startInDungeonInfo` and
   [defaults](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Resources/defaults.ini.txt).
   [StartNewCharacter](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Utility/StartGameBehaviour.cs)
   requests Origin outdoors. Our approved start requires the verified
   doorstep. Compare [StreamingWorld.PositionPlayerToDungeonExit](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/StreamingWorld.cs)
   for its door-normal offset and facing. No fallback to origin.

## Build the selected start under cover

**One character and one set of grants.** Trace
`session/m2_entry_provider.gd::_prepare_created`, `_prepare_m2`,
`initialize_baseline` and `_initialize_m2`. Preflight the actual selected
site, layout, route, definitions, services and UI before replacing a
session. Today the provider always prepares a dungeon and its opponents.
Separate common work from context-specific work. Avoid generating an
entire dungeon, enemies, loot and automap merely to teleport out or
simulate an exit.

- Preserve `char/created_player.gd`, `item/starting_inventory.gd::prepare`,
  [grant DATA](../../../main_project/content/scenarios/ph_grants.json)
  and MAGIC's real definitions. Apply active biography effects once.
  Respect already reflected skills and ordered gold changes. Check the
  advancement baseline after starting adjustments, with no earned practice
  or advancement. Distinguish legitimate zero spells from missing required
  content. Preserve assigned clothing, equipment, spells and conditional
  supplies across repeat callbacks.
- Reuse CHAR reservation, `world/discovery.gd::begin`,
  [initial standing](../../../main_project/scripts/fact/STANDING.md#creation-and-queries),
  `fact/standing.gd::initialize_created`, bind and
  [regional politics](../../../main_project/scripts/fact/STANDING.md#regional-conditions).
  Verify the actual region and character against committed geography.
  Use [IMP-037's initializer](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#ownership-and-compatibility)
  after ITEM and MAGIC grants. Verify the same identity, coverage, zero
  debt/deposits and no property. No copied balances or duplicate starting
  items. Preserve real combat, inventory, spell, movement, journal, NPC,
  conversation and travel services outdoors even without dungeon actors.

**Resolve the actual marker.**

- Inside, preserve `new-game-opening` → `opening` →
  `placement-00001/record-00216` and the approved north-facing baseline.
  Original-executable facing remains unverified. Keep ordinary return
  placement separate.
- Outside, resolve the [published entrance](../../../main_project/content/scenarios/ph_crossing.json)
  at `world.arrivals` / `packs/ph#entrance`. Stock is
  `packs/classic#place-04310`, pixel [109,158], `main-entrance`,
  `packs/ph#exterior`, `placement-00000/record-00000`, plane 17.
  Use these as assertions, never array positions or baked coordinates.
  Use the effective route, paired return, guarded geometry, authored offset
  and outward normal. Check actual camera heading and capsule pose.
  Reject changed required identities, ambiguous bindings or unsafe footing.
- Follow `world/arrival_routes.gd`, `loc/dungeon_traversal.gd::candidate`
  and `world/arrival_crossing.gd::complete` for the existing destination
  checks. Reuse them under fresh CORE authority. Keep a real crossing
  dependent on a real hit. Prepare [terrain](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#ordinary-route-and-owner-boundaries),
  `world/exterior_residency.gd::destination`, LOC collision, active
  origin and `world/spatial_frame.gd::prepare`. Recheck ticket and
  generation after waits. Apply [MOVE-027](../../design/systems/MOVE/MOVE-027.md)
  to the standing player, exact first then bounded local correction onto
  that floor. Check support, clearance, velocity, fall state, interactions
  and `world/local_session.gd::playable`. No silent switch of start.

**Resolve clock, weather and readiness.** Use the
[calendar](../../../main_project/content/time/calendar.json) and
[TIME-001](../../design/systems/TIME/TIME-001.md). Both stock starts use
13:30:00.000 on 4 Morning Star, 3E 405 with elapsed tracking synchronized.
Verify zero initialization delta and no phantom catch-up on first update.
Preserve [daily selection](../../design/systems/TIME/TIME-005.md#base-daily-schedule),
[exposure](../../design/systems/TIME/TIME-006.md),
[sunlight](../../design/systems/TIME/TIME-007.md) and
[restoration](../../design/systems/TIME/TIME-018.md).

`time/exterior_climate.gd::initial` starts indoors with empty groups.
Respect lazy offscreen selection and local indoor lighting. Outside,
`arrival_lighting` calls `establish`, whose first selection normally uses
`rule/session_randomness.gd::_check` requiring ready play. Provide a
narrowly authorized TIME/RULE initialization path. Keep general draws
gated. Commit the right group once, bind daylight, sky, fog, precipitation
and career exposure before reveal. Verify same-day continuity through
saving, entering and leaving. No AV roll, forced tick or ready-frame gap.

Coordinate `session/session_shell.gd::prepare_fresh_entry` and
`session/session_lifecycle.gd::complete_readiness`. Hold simulation,
movement, falling, AI, gameplay input, SAVE and reveal until required work
agrees. Recheck placement and bindings at release. Preserve independent
holds, consume triggering input and publish one New Game result. A missing
required input leaves the old session intact where detectable in preflight.
Later failure stays covered through cleanup. Surface an actionable reason.
Retry Begin Game revalidates the same submitted character and choice in a
clean replacement. Retire failed work, subscriptions, workers and claims.
No duplicate effects on retry. Follow [state lifetime](../STATE_LIFETIME_POLICY.md).

## Represent an unvisited dungeon truthfully

A fresh exterior is a distinct situation from standing outside after an
exit. Trace all three states through real consumers.

- `data/m2_scenarios.gd::created_identity` describes
  `ph-created-interior-v1`. `world/local_session.gd::_validate_context`
  admits only a dungeon for fresh setup, and saved scenario exteriors
  normally require traversal, reset and a dormant visit. Check
  `_validate_traversal`, `world/dungeon_visit.gd::preflight`, `validate`,
  `world/building_routes.gd::settled`, population, treasure, custody,
  `loc/automap.gd::save_validate_links`, `loc/mechanism_persistence.gd`
  and `session/native_local_provider.gd::_validate_local`.
- Define a validated pre-first-visit state with the real exterior,
  scenario, route, geography, clock, identity, compatible versions and
  actual discovery. Preserve [native owner joins](../SAVE_NATIVE_OWNER_CONTRACT.md#world-continuation-imp-026-increment-4).
  No invented departure, reset debt, corpse, dormant roster, explored
  interior, grant of map knowledge or exit event. Missing required
  departed-visit data must still fail. Keep existing supported cave,
  travelled and returned saves usable. No migration or weaker checks.
- Allow normal outdoor activity before first entry, including settlement
  and building access. First real entry uses the linked ordinary Start
  and creates exactly one visit, population, treasure, mechanisms,
  automap and required services. On real departure and return follow
  [existing visit rules](../../../main_project/scripts/world/ARRIVALS.md#publication-and-release).
  Failed arrival leaves the valid source and its obligations intact.
  Use [preflight](../SAVE_PREFLIGHT_CONTRACT.md), [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md)
  and [completion](../SAVE_COMPLETION_CONTRACT.md) to restore the saved
  pose and world independently of today's preference. Never rerun creation,
  intro, biography, grants, account initialization or opening content.

## Focused verification and cost

Use short DEV-014 fixtures, actual title actions and production providers.
**No full Privateer's Hold walkthrough.** Use
[created entry cases](../../../main_project/tests/created_entry_cases.gd)
and [crossing helpers](../../../main_project/tests/ph_crossing_cases.gd).
Extend [profile_launch.ps1](../../../main_project/tools/profile_launch.ps1)
with selectable exterior writer, reader and failure coverage. Choose
nearby setup for later travel or a door approach only after asserting the
real spawn. Never move the player into the expected starting pose, seed
a previous visit or supply a fake success. Keep the old `created-exit`
approach as a crossing control.

These existing PowerShell 7 controls run from the repo root. Select the
smallest applicable stages. Smoke-test setup first, isolate faults, batch
repairs, then run the affected real routes. Record new commands separately.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-smoke
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-recovery
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-write
```

`created-write` and `created-mod` launch a separate `created-read` process.
Use `-TitleSeed` with an absolute writer directory for a standalone reader.
The reader copies settings and saves. Verify the persisted checkbox on
relaunch, then toggle it through the real control before loading the
saved character. The saved pose must win. Submit another New Game to
prove the new choice takes effect only there.

1. Exercise the stock setting handler, default and both values, validation
   rejection, applied but unsaved change, Retry saving preferences,
   relaunch, altered input after submission, cancellation and duplicate or
   stale intro completion. Verify each start through the creator with
   the final reviewed identity. Check no entry-time gameplay or autosave.
2. Use a compact independent expected table through production grant
   planning for 18 careers plus qualifying and nonqualifying custom classes.
   Include both lighting policies, active versus deselected biography,
   100 base gold, equipped clothing, spellbook, Archer ammunition, real
   learned spells and valid empty lists. Use representative playable
   characters across both routes. Avoid repeated full creator journeys.
3. Save outside **before any dungeon visit**, quit and title-load in
   another process as above. Verify the same character, owners,
   placement, heading, weather and knowledge. Use inventory and a granted
   spell where eligible. Turn and enter PH, then exit and save again.
   Compare the next cold load and real return. In a short independent
   branch use the World Map, travel to a known populated location and
   enter a working building before visiting PH. Check regional context
   and an ordinary NPC interaction. Preserve a cave save control with
   opposite preference. Use real manual and quick paths where affected.
4. Cover missing or incompatible route/grant, actual obstructed landing,
   retired terrain response, failed economy or climate initialization,
   failed cleanup and retry, stale saves and contradictory visit records.
   Assert the responsible owner, preserved slot and one clean success
   after correction. No partial world, extra allocation to the same
   attempt, lost custody or duplicate activation.
5. Run an independent rendered command and a short human check through
   Continue → Settings / Setup → New Game → Overview → OK. Compare
   settled stock UI with pinned DFU at comparable scale. Inspect the
   loading transition, first stable outdoor view, turn toward the door,
   cave view, failure, focus and clipping. Check keyboard, controller,
   mouse, cues and input timing separately. Fix differences in scope.
   Record approved deviations and anything unverified.

Before coding compare direct exterior construction with the cost and
unwanted effects of staging a dungeon first. Use [matched controls](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Measure the current headless `created-write` pair before and after, one
at a time with full adapters, identical draft, DATA clock, 32 zero seed
bytes, fresh isolated cache and default captures. Compare new outdoor
entry separately. Record submission to ready and first playable frame,
largest gap, terrain jobs, owner work, memory, load and retirement.
Check idle work, repeated starts and relevant growth using the existing
`-ExtraRegions` writer or additional exterior content separately.
Fix avoidable regressions. If shipped DATA changes, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile against [75 domains, 97 resources, 41,145 records](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#stock-inventory)
and repeat after corrections.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Use disposable profiles. Follow discovery, validation, ordered publication,
field provenance and content lock through actual creation, placement,
interaction and a fresh-process reload.

- Use [WoodlandGate](../../../main_project/tests/ph_crossing_mods.gd)
  and the [landing recipe](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#change-the-landing-and-abandoned-drops).
  The installed fixture renames the doorway and paired return. Verify
  stock 0.40 m, installed 0.80 m and loose 1.20 m along the resolved
  normal with safe footing, working entry and retained compatible pose.
  No hardcoded `main-entrance` lookup or first-door selection. Check
  missing return and changed winner on load. Retain the valid publication
  or original slot, restore matching inputs and retry.
- Reuse the `created-mod` Mage fixture. Verify the silver weapon,
  installed 120 → loose 163 base gold plus biography, Lake Walker spell
  override and regional accounts at real consumers. Preserve attribution of the invalid spell
  despite the later gold patch. Override localized setting text and use
  the same control. Check clipping and keyboard focus. Keep archive
  extraction limited to identified fixture inputs when adding new files.
  No arbitrary spawn scripting, validation bypass or mod authority over
  startup readiness. Fix in-scope gaps with focused regressions and
  repeat affected checks.

Update IMP-036, startup review, entry, world, SAVE, mod guidance, progress
and indexes. Run `& ./tools/validate_documentation_indexes.ps1` and
check the diff. Map task and feature criteria to direct, controlled,
[reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10) and
open evidence. Refer to the [creator ledger](../evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#verification-ledger).
Record grouped commands, builds, inputs, content and generation identities,
costs, outcomes, repairs, reuse limits and exact roots under
`main_project/tests/.runs/launch-audit-<mode>-<id>` or the selected
harness. Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive current-task outputs. Preserve prior writers and
unique evidence.

Report files, a short player route, mod findings, limitations and the
remaining handoff to Increment 2. Leave changes uncommitted for user
review. Increment 1, parent IMP-036 and M3 await separate acceptance.
PH-25, comprehensive qualification, broad regression, integration,
corpus, stress, performance and platform sweeps and Windows debug/release
export builds and qualification are **deferred, awaiting explicit user
instruction and authorization**.
