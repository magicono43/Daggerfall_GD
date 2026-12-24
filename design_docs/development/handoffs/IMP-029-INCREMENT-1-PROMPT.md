# IMP-029 Increment 1 · Sites and markers

Implement **only [IMP-029 Increment 1](../tasks/IMP-029.md#approved-quest-resource-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript in `main_project/`, focused checks, contracts
and evidence. Finish with the mod support review and in-scope repairs
below. Preserve user changes and read-only inputs. Leave work uncommitted.

## What must work in the game

A quest issued in Gothway can bind a real destination. The player can
learn a clue, travel, cross the right threshold and see the objective
advance once through the existing quest runner. Starting inside the shop
can satisfy presence. An entry objective waits for the player to leave
and come back. Crossing the shop door does not re-enter Gothway.
A dungeon objective keeps the same site and placed marker across unload,
return and technical retry. Losing a required marker must never quietly
send the player to another dungeon.

**Keep the post-PH integration policy.** Wire this into ordinary New Game
and Load Game sessions with the created character, locked DATA, real WORLD,
LOC, MOVE, TIME, discovery, maps and `core.quests`. Tests may start close by,
install authored content, submit a trusted start and inject a specific
failure. All selection, claims, traversal, task execution, recovery and
disclosure must work with test controls off. No parallel quest runner,
automatic quest on load, new title option, cheat, hardcoded test sites
or fixture-only success path.

## Authority and current delivery

Check Git status, history, local changes, callers and latest evidence first.
On December 24 the user accepted [IMP-028 Increment 4 and parent](../evidence/IMP-028-4-QUEST-2026-12-24.md#user-acceptance)
through `a3c543cf`. That clears the last [listed prerequisite](../tasks/IMP-029.md#prerequisites-and-proposed-integration)
after [IMP-021](../evidence/IMP-021-ACCEPTANCE-2026-11-30.md),
[IMP-026](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance) and
[IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance).
Build on [playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
including generated dungeons, and [M3 fast travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance).
IMP-032 is independent. Keep faction-dependent features gated.

Read [IMP-029](../tasks/IMP-029.md), [QUEST-012](../../design/systems/QUEST/QUEST-012.md),
[QUEST-013](../../design/systems/QUEST/QUEST-013.md),
[QUEST-014](../../design/systems/QUEST/QUEST-014.md), their
[approved decisions](../../design/GAMEPLAY_DECISIONS.md#quest-012-interview-decisions)
and [GAD-01/07/09](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
Follow DATA-003/004, [DATA-005](../../design/systems/DATA/DATA-005.md),
[RULE-003](../../design/systems/RULE/RULE-003.md), QUEST-005/006/008–011/022,
[MOVE-026](../../design/systems/MOVE/MOVE-026.md) and
[state lifetime](../STATE_LIFETIME_POLICY.md) at their boundaries.
Preserve the status of review proposals. Resolve routine details within
these contracts and raise concrete material conflicts.

Trace the read-only DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Check `Game/Questing/Place.cs` selection, GetSiteMarker, AssignQuestResource
and IsPlayerHere, `Game/Questing/QuestMachine.cs` CreateSiteLink,
`Game/Questing/Actions/WhenPcEntersExits.cs` and
`Game/Questing/Actions/RevealLocation.cs`. Record source, licensing and
approved differences under PROJECT-DATA-D01. For changed UI or text,
trace the actual DFU controls, resources, localized wording, cues, focus
and dismissal before editing. Compare a focused stock render at matching
scale and check interaction and timing. Keep enhancements opt-in.

## Implementation

Paths here start at `main_project/scripts/`.

### 1. Make declared places executable

- Follow [definitions](../../../main_project/scripts/quest/DEFINITIONS.md)
  through `quest/definition_parser.gd`, `quest/command_registry.gd` and
  `quest/definition_catalog.gd`. Today Place accepts local/remote classes
  from [Quests-Places](../../../main_project/content/faction_quest/Tables/Quests-Places.txt).
  Reveal is declared. `quest/execution_ports.gd` admits the giver, variables,
  globals, clocks and recurrences and exposes Say. Extend the real resource,
  condition, effect, cleanup and capability checks. Preserve refusal before
  any prefix runs if a required provider anywhere in the chain is absent.
- Support validated native selectors, placement requirements, predicates,
  disclosure and cleanup. Map only verified import forms. Document examples,
  unsupported forms and explicit legacy fallback tiers. Check fixed references,
  kinds, capacity, scopes, links and command signatures against final winners.
  Invalid required content blocks publication with package, quest, symbol,
  source span and reason. Preserve atomic publication, content locks and
  detached reads. Validation cannot consume RNG, claim a site or disclose it.
- In `quest/runtime.gd` capture the authorized geographic origin at generation.
  The current request's `origin` is an operation string. Resolve the issuing
  settlement and region from the actual giver and establishment via
  `npc/placed_people.gd`. Scripted or giverless selectors needing origin
  require authorized context. Keep it through waits and scheduled activation.
  Recheck the same identities, eligibility, character and ticket. Do not
  infer a town from the player's later position or admit unverified offers.

### 2. Select once and publish the complete binding

- Local stays in the issuing settlement. Default remote excludes that location
  within its region. Support narrower, wider and required cross-region scopes,
  fixed stable sites or sets, settlement, building, dungeon and exterior
  objectives. Use `data/geography_inputs.gd` region and pixel indexes,
  `data/m2_layout_inputs.gd`, `data/classic_locations.gd` and the effective
  authored or generated layout. Hidden sites can qualify. A map display
  list, label, pixel alone or currently loaded scene cannot identify a site.
- Apply type, purpose, capacity and exclusivity before drawing. Try only
  declared tiers in order. In the first viable tier default to a uniform
  selection among distinct eligible sites in stable order via the existing
  quest stream. Bound work. Distinguish invalid content, verified exhaustion,
  unresolved search and temporary blockage. Retain assigned decisions through
  technical retry. No prefix bias, duplicate weighting or retry reroll.
- Revalidate provisional claims before settling. At `_activate`, stage logical
  links with giver attachment, clock setup and one-time eligibility. Publish
  instance, bindings, activation time and history together before the single
  start notification. Roll back provisional work on rejection, cancellation or
  late failure. Exercise the same contract for immediate and scheduled starts.
  For a site-based clock use the resolved endpoints with `quest/clock_book.gd`
  and `time/travel_route.gd` at clock start. Preserve explicit routes and
  running deadlines. Estimation cannot grant knowledge or charge a fare.
  Confirm the destination used for estimation matches the bound objective.

### 3. Bind markers without taking over resource owners

- Trace `data/layout_formats.gd`, `data/layout_inputs.gd`,
  `data/classic_dungeon_layout.gd`, `loc/location_assembly.gd` and
  `loc/dungeon_assembly.gd`. Classic 199/11 is a quest marker and 199/18
  a quest item marker. Preserve purpose, source guards, coordinate frame
  and the stable site, layout, placed block, interior or area, record and
  resource identities. Repeated copies of a block are distinct. Keep these
  separate from arrival, automap, treasure and enemy markers.
- Sites share by default subject to capacity and declared exclusivity.
  Markers default to one claim. Try the authored marker first, then only
  authorized alternatives in order inside the allowed room or area.
  Reserve only necessary capacity. Support explicit sharing, site-only
  objectives, validated bounded markerless placement and an eligible
  existing slot. Retain a resolved markerless position in its local frame.
  For enemy replacement verify ownership, occupant, prior defeat or loot,
  conflicts and atomic suppression through the owner contract. Prove that
  contract with a controlled participant where real replacement awaits
  Increment 2. Never reset or suppress a live foe just to reserve a link.
- Pin a person, item and foe as **logical requirements** at one site.
  Validate against real layout records and follow at least one link through
  ready geometry, detach and re-entry. Use a fresh scene handle, reject
  stale callbacks, retain the same logical identity and prevent duplicates.
  Secure the new slot before retiring the old on relocation. Failure leaves
  the old binding intact. Release unused or cancelled claims and required
  site cleanup through the existing closing and recovery path.
- Remove a required marker after selection. Report the retained site,
  resource, requirement and reason to diagnostics. Surface actionable
  recovery without leaking a hidden destination. Use an explicit compatible
  mapping or recover against the same binding. Never guess by proximity.
  Distinguish this from a malformed definition and failed initial generation.
- Follow [the December 15 blocked-foe rule](../tasks/IMP-029.md#required-quest-foes-and-blocked-placement)
  and [NPC-007](../../design/systems/NPC/NPC-007.md). Exhaust a bounded
  search with no authorized fallback, release the search and keep only the
  outstanding member and requirement. Preserve placed siblings and ordinary
  rest eligibility. Clear the blockage and retry against the same member
  once, including after detach and controlled restore. Show explicit
  recovery for an unsatisfiable site. No free credit, automatic failure,
  indefinite polling or silent wait for an impossible kill.

### 4. Advance objectives and disclose only what was earned

- Follow [WORLD arrivals](../../../main_project/scripts/world/ARRIVALS.md),
  `world/spatial_frame.gd`, `world/location_context.gd`,
  `world/arrival_crossing.gd`, `time/fast_travel.gd` and the real LOC
  containment and teleport paths. Use committed endpoints. Follow the
  verified delivery pattern in `npc/civilian_population.gd`. Detached
  signals alone grant no authority. Extend the narrow handoff for missing
  room, dungeon or entrance facts. Check same-layout room changes that
  the current geographic change filter can skip.
- Presence reads current containment, including nested interiors. Entry
  and exit compare outside/inside in the requested scope. Support exact
  settlement, building interior, dungeon, room and validated type checks.
  Any valid entrance qualifies unless a specific verified entrance is
  required. Count actual walking, door, fast-travel and teleport crossings.
  Test same-scope movement, denied or interrupted travel, preparation,
  rebase, restore and duplicate delivery. None creates a fictitious crossing.
- In `quest/task_pass.gd` route qualifying transitions to the appropriate
  objectives at the next eligible ordered pass. Keep task activation
  distinct from entering a place. Preserve shared observers, event versus
  rising/continuous semantics, authored ordering and retry. Exercise a
  quick in/out before the next pass and an interruption after one effect.
  Release each pending event when its actual consumers finish. Avoid
  transition histories, replay logs and permanent deduplication sets.
- Keep binding, rendering, preview and predicates free of disclosure.
  `world/discovery.gd` currently requires the exact CORE provider and
  `authorizes_disclosure`. Add a real scoped QUEST authorization path
  through WORLD. Verify session, character, instance, operation, target,
  policy and permitted precision. Preserve existing source checks. Text
  only gives a hint, partial gives the region and exact grants the correct
  map mark. Verify Find and travel eligibility through normal map rules.
  Keep hidden identities out of player projections and previews.
- Reconcile an uncertain reveal or withdrawal through its actual owner
  before retry. The existing `disposition` and `compatible_work` assumptions
  in the production ports cover a narrower command set. Check them before
  admitting site cleanup or abandonment. Simulate a lost response after
  commit. No repeated grant, timer extension or duplicate message.
  Two quests using the same policy must not erase each other's marks.
  Withdraw only the eligible temporary contribution. Preserve independent
  exploration, permanent knowledge and Journal history. Moving a target
  needs fresh disclosure authority.

### 5. Preserve recovery and SAVE limits

Use the [executor contract](../../../main_project/scripts/quest/EXECUTION.md),
`quest/recovery.gd` and `quest/reconstruction.gd`. Document owner, purpose,
consumers and release for each new fact or pending operation. Restore
current selections, compatible claims, predicate baselines and supported
unfinished work before attachment. Validate incompatible layouts, orphaned
or conflicting claims and stale sessions before publishing. No new draw,
entry, reward, recovery notice or completed action on restore.

Keep native capture guarded for unsupported QUEST state. Preserve ordinary
quest-free saves, WORLD knowledge, existing dungeon flags and restore
without new traversal. Separate controlled reconstruction from native proof.
[Increment 2](../tasks/IMP-029.md#approved-quest-resource-increments) owns
live people, item custody and foe representation. Increment 3 owns confirmed
death, acknowledgment and corpse cleanup. Record the real blocked-member
and replacement checks owed there. Leave conversation and full Journal to
IMP-030, further actions and rewards to IMP-031, durable bindings to IMP-038
and executable providers to IMP-050/051. No parent or milestone acceptance.

## Focused verification and performance

Before editing, trace startup, generation, idle updates, crossings and
attachment. Follow [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare indexed queries and active objective subscriptions with eager
layout construction and polling. Use the full adapter composition and
installed data. The [accepted recovery sample](../evidence/IMP-028-4-QUEST-2026-12-24.md#costs-and-behavior)
used the copied occupied save, fixed 32 zero bytes, no performance switch
and 60 settled idle intervals. Its headless idle QUEST total was 141 µs
over ten passes. Use it as historical context. Capture a matched pre-edit
reader baseline, then compare idle, one and several simultaneous objectives,
candidate and decoded block counts, first use, transition cost and release.
Separate cold publication from warm reads. Avoid full-catalog scans per
frame, decoding every dungeon to bind one place or waking unrelated tasks.

Smoke-test the smallest selector and claim cases first. Extend the existing
[owner](../../../main_project/tests/quest_owner_cases.gd),
[occupied quest](../../../main_project/tests/quest_play_cases.gd),
[travel](../../../main_project/tests/fast_travel_cases.gd),
[map](../../../main_project/tests/map_mod_cases.gd) and
[dungeon](../../../main_project/tests/classic_dungeon_cases.gd) cases
where relevant. Add small selectable stages for the new behavior.

1. Start with the two similar clerks at Gothway `packs/classic#place-04328`,
   `placement-00003/building-0014`. Bind the right giver. Start inside,
   exit and return through normal input. Assert the enclosing town, scoped
   objective and visible result. Add one short remote route with an
   authorized clue, map check and real arrival. Compare with cancellation.
2. Use a ready nearby dungeon fixture, e.g. the
   [Castle Masterwing approach](../evidence/M3-AUTOMATIC-DUNGEONS-2026-12-23.md#human-route-and-review).
   Inspect actual source purposes before choosing a site. Pin the selected
   layout, placement and records. Use a compatible authored layout for
   missing roles or markerless tests. Never recast an arrival as a quest
   marker. Test competing claims, failed relocation and return after unload.
3. Reproduce failures at the smallest owner boundary, then check the affected
   real course. Stop dependent assertions on broken setup. Use independent
   headless and rendered commands and separate processes for affected native
   boundaries. **No full PH walkthrough, creator replay or long approach.**
   Use disposable storage and start in the shop, outside or at the relevant
   doorway. Record a short human review route.

Choose **only the relevant launchers** below. Extend their assertions to
cover the new behavior. Verify writer compatibility first. The retained writer
predates quest activation. If inputs change, make a matching writer and
substitute its printed root. Record exact new commands and run roots.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest
$writer = 'main_project/tests/.checks/ph-crossing-headless-52e671e02e0d4f2da61009790bc94e24'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest
```

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Explain each delta before updating the reviewed inventory and repeat after
corrections. Reuse unaffected evidence only after checking dependencies.
Identify exactly what each change invalidated. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on this increment. **Fix in-scope findings and repeat affected checks.**

- Extend the [quest pack example](../../../main_project/scripts/mod/README.md#author-a-quest-pack).
  Exercise an installed folder, dependent ZIP and loose override. Change
  the selector or fallback, marker capacity or placement and disclosure
  precision. Follow winners from validation and publication to an actual
  quest, occupied geometry and map. Check stable IDs with duplicate or
  localized names, repeated blocks, cross-region sites and a new markerless
  location. Keep default rules replaceable without executable scripts.
- Test invalid fixed references, missing markers, conflicts, stale tickets,
  disabled dependencies and an explicit repair. Check source attribution,
  atomic rejection, content locks, unaffected records, controlled restore
  and cleanup. Preserve restricted Luau and trusted GDScript boundaries.
- Update the task, owner contracts, author guidance and compact evidence
  ledger. Report changed files, findings, fixes, measured costs, build,
  inputs, expected and actual results, reused evidence, outstanding real
  providers and deferred checks. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
  for this task's exact inactive output roots. Preserve compact evidence,
  reviewed captures and unique inputs. Leave historical roots, global
  inventories, user mods and saves alone. Return the work for user review.
