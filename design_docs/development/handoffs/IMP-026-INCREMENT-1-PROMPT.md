# IMP-026 Increment 1 — Discovery facts

Implement [Discovery facts](../tasks/IMP-026.md#approved-discovery-increments)
in `C:\Godot\Projects\Daggerfall_GD` for Windows and Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. Deliver the gameplay integration, focused
verification, documentation and final mod support review with in-scope repairs.
Leave changes uncommitted.

## What must work in play

A character can learn about a place from a map, enter an eligible settlement,
inspect a building using **Info**, explore a local layout and remember what
they learned through departure, return and **Load Game**. Another character
can know different things about the same places. Reading Status, aiming at a
door or opening a map never earns knowledge.

**Ship through the normal game.** Trace **New Game → created character →
Privateer's Hold → exit** and the native load path. Wire character defaults,
existing inventory maps, notebook, Status, WORLD crossings, MOVE interaction,
LOC exploration and SAVE together. They must work with every test hook off.
Show a stock player action changing a real consumer, such as reading a map
and returning to the notebook after a cold load. Exercise actual walking
and Info through the ordinary installed-content path as well. A standalone
dictionary, signal observer or test-only scenario cannot establish delivery.

**Keep the route short for verification.** Start outside, at an eligible
boundary, facing a real entrance or just inside a layout using a compatible
save or DEV-014 setup through production owners. Cross the last few steps
under real input. Do not traverse all of PH, replay the creator routinely,
run `journey` or `corridor`, add player-facing test starts or write discovery
directly to make an integration test pass.

## Read first

The user accepted [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md),
[IMP-025](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#parent-acceptance-coverage)
and [IMP-057](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence).
These deliver native replacement, committed geography and terrain publication.
All direct prerequisites are satisfied. Preserve the [PH](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md)
and [M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) closures and the M2 runner
decision. [M3](../MILESTONES.md#m3) remains open. Recheck the working tree
and later fixes since terrain publication at `2c7054d`, including `47036ce`
and `ad3f523`. Preserve unrelated changes.

- Read [IMP-026](../tasks/IMP-026.md), its linked specifications and approved
  [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md). Apply
  [WORLD-012](../../design/systems/WORLD/WORLD-012.md),
  [WORLD-013](../../design/systems/WORLD/WORLD-013.md),
  [WORLD-014](../../design/systems/WORLD/WORLD-014.md),
  [WORLD-015](../../design/systems/WORLD/WORLD-015.md) and
  [LOC-018](../../design/systems/LOC/LOC-018.md). Use
  [DATA-004](../../design/systems/DATA/DATA-004.md) for identity and defaults,
  [WORLD-018](../../design/systems/WORLD/WORLD-018.md) for current restore
  limits and GAD-01/04/06/07/11 in the
  [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- Read [settlement presence](../../../main_project/scripts/world/ARRIVALS.md#settlement-presence-and-delivery),
  [town footprints](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#town-footprints),
  [doorways](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md) and the
  [automap contract](../../../main_project/scripts/loc/AUTOMAP.md).
  Paths below are relative to `main_project/scripts/` unless indicated.
- Before changing feedback follow **Default UI fidelity** in AGENTS.md.
  Trace the pinned DFU [PlayerGPS](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/PlayerGPS.cs)
  discovery methods, [PlayerActivate](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerActivate.cs)
  Info branch and [PlayerEnterExit](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerEnterExit.cs)
  through actual HUD text, timing, cues and dismissal. Check inventory map use
  and localization too. Compare the stock render at like scale. Preserve
  authorized names, anonymity, input and focus. Keep enhancements opt-in.
  Document differences such as independent same-pixel sites and building
  discovery without an automatic town reveal. Keep references and classic
  data read-only.

## Implement the following connections

1. **One character's knowledge.** DATA owns immutable geography and policy.
   WORLD owns current grants by character, canonical site and, where
   applicable, LOC-scoped building. Preserve distinct permanent and
   time-limited or revocable grants, source authority and effective
   precision. Removing a source withdraws only its contribution. Expire
   against the approved owner clock. Maintain detached, disclosure-limited
   reads for UI, map items and later map, travel and quest consumers. A
   partial clue gives no exact coordinates, hidden name or selectable exact
   destination. Never identify a place by pixel, name, table order, scene
   handle or floating-origin coordinates.

   Trace `session/m2_entry_provider.gd` and the
   [created entry](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md). Today the
   initial knowledge contains a PH flag, label and empty `map_records`.
   Apply validated new-character defaults exactly once through this path,
   preserving the opening identity and save label. Check
   `data/geography_formats.gd`, `data/geography_inputs.gd` and DFU
   [ContentReader](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/ContentReader.cs).
   The source bit is explicitly unverified. Check forgotten graveyards
   under DATA-004 and PROJECT-DATA-D01. Document the supported baseline,
   provenance, corrections and any unverified classic detail. Preserve
   intentional overrides. A changed default or newly installed town cannot
   silently grant an existing character discovery.

2. **Committed arrival.** Follow `world/location_context.gd::change`,
   `world/spatial_frame.gd::_publish` and the `discovery_entry` offer in
   `world/local_session.gd`. The offer currently reaches tests. Connect the
   real WORLD owner. Validate the current session, transition, content,
   site, policy and actual endpoint. Preserve coherent context, ordered
   exits then entries and protection from superseded callbacks. An offer
   alone is no authority to grant arbitrary knowledge.

   Grant a permanent exact mark on first qualifying ordinary settlement
   entry, respecting separate discovery rectangles, overlaps and restricted
   sites. Include committed eligible teleports through existing providers.
   Failed placement, initial hydration, repeated endpoints, proximity,
   prefetch, activation, rebase, querying, menu reads and rendering grant
   nothing. Keep host, town, region, law and ambience distinct. A valid gap
   differs from missing data. Route `world/local_session.gd::status_context`
   and `session/status_info.gd` through authorized public context, including
   regional fallback when a hidden name cannot be disclosed.

3. **Deliberate building inspection.** Trace the real ray, reach and current
   target in `move/world_interaction.gd`. Its entrance branch currently
   returns unavailable. Wire deliberate Info activation using
   `world/exterior_residency.gd::contact`, `loc/exterior_occurrence.gd`
   and `world/local_session.gd::containment`. Validate the live occurrence,
   obstruction, mode and LOC doorway binding at commitment. Key by site,
   layout, placement and building, keeping separate doors to one building
   consistent. Grant permanent exact knowledge where permitted and show
   authorized feedback. A discovered unnamed building is valid. Keep
   assigned names, aliases, personal labels and MOVE-020 lock history
   independent. Preserve existing names without extra name draws.

   Support a verified successful building entry as a second trigger through
   the same owner. The current exterior entrance supplies a binding but lacks
   a complete interior transfer. If that provider is still absent, test the
   commit boundary with controlled successful and aborted arrivals and flag
   live traversal as outstanding. Keep unsupported entry honest. A door hit,
   compass hint, lock attempt, blocked entry or detached containment read
   cannot count as successful entry. Inspecting a building cannot reveal
   its parent without independent WORLD-014 authorization.

4. **Existing inventory maps.** Integrate `world/readables.gd::_map`,
   `validate`, `notebook` and the `data/readables.gd` rules with the same
   grants. Preserve fixed and
   random uses, localized notes, bookmarks, reusable and consumed items.
   Reconcile DATA's `map-sites` and `map_eligible` filtering with the
   authorized source area and the character's current knowledge. Check
   the committed region for a current-region use. A readable's note must
   not become a second authority for discovery or be fabricated on entry.

   Select uniformly over the deterministic eligible stock set lacking an
   effective exact mark. Partial marks remain eligible. Use the existing
   `world-discovery` stream and [RNG contract](../RANDOMNESS_CONTRACT.md).
   Empty pools report exhaustion without a draw or charge. Keep the same
   choice on an exact retry, including failed ITEM consumption. Distinguish
   an unavailable retained target from a new roll. Revalidate before
   commitment. No partial grant, duplicate note, lost item or duplicate
   notice on failure. Release pending selection on completion or terminal
   cancellation and honor existing busy SAVE gates.

5. **Local exploration.** Reuse LOC's existing scanner and
   `loc/automap_memory.gd`. Audit site-only indexing against two layouts
   and reused local segment IDs. Scope by character, site, interior or
   dungeon, compatible layout and segment. Keep earned exploration
   separate from current-visit highlights. Occupancy and bounded direct
   sight work with the map closed. Respect walls, floors and closed doors.
   Preserve the complete dungeon micromap, discovery-limited 3D view,
   compatible carryover, five-dungeon LRU default, configurable/unlimited
   retention and dormant notes after eviction. Loading in place preserves
   the visit and order. New or incompatible segments stay hidden absent
   validated mapping. Reuse [PH geometry evidence](../evidence/PH-AUTOMAP-PIECES-2026-12-19.md)
   for unaffected behavior. Use actual available layouts and identify any
   controlled interior coverage explicitly.

6. **Save the facts players earn now.** Follow
   [native owner contracts](../SAVE_NATIVE_OWNER_CONTRACT.md) and
   [state lifetime](../STATE_LIFETIME_POLICY.md). Extend current versioned
   WORLD/LOC capture, validation, preflight and silent hydration narrowly.
   Check the strict knowledge shape in `world/local_session.gd`, exact-only
   readable validation, owner fingerprints, save labels and first ready
   callback. Keep existing supported knowledge and item notes coherent.
   Validate moved or renamed sites by stable identity independently of
   pose and layout. Respect content locks. Use only supported mappings or
   disclosed inactive map-only recovery. Fail unresolved required references
   before replacement where detectable. Never substitute a neighbor.

   Keep earned facts for their gameplay lifetime. Release expired grants,
   old highlights, derived caches and pending work when their purpose ends.
   Record each new record's owner, purpose, consumers, release and SAVE
   boundary. Rebuild derived visibility silently. No new-character seeding,
   entry, random draw, consumption, recency change or notice on restore.
   Keep no session-long receipt sets, event histories or replay journals.

## Boundaries and follow-up

The user approved the [M3 delivery order](../M3_WORLD_LOCATIONS_AND_TRAVEL.md)
on 2026-12-22. The next assignment after these facts is playable world
locations. Increment 2 pairs local maps and the World Map with IMP-059
destination selection. M3 Fast Travel follows before IMP-027. Keep this
assignment focused on discovery and its current consumers.

The [stock crossing](../../../main_project/content/scenarios/ph_crossing.json)
is a PH host. The [two-town installer](../../../main_project/tests/exterior_area_cases.gd)
adds real RMB occurrences through installed content for testing. Keep these
claims separate. Terrain and geographic records alone do not build towns.
Do not place Twin Falls in stock PH, move classic sites, add a free warp or
attempt general settlement generation in this assignment. Record exactly
what a first walkable stock settlement and usable interior still need from
[LOC assembly](../tasks/IMP-013.md), WORLD and MOVE for M3. Leave
[population and services](../tasks/IMP-027.md) with their owners.

Leave new map windows, projections, labeling and rename controls for
Increment 2, note and teleporter features for 3 and the full discovery and
loose-object restore package for 4. Preserve existing UI, notes, lock
history and outdoor expiry. Keep [IMP-038](../tasks/IMP-038.md) real
quest/world restore open. Give future [UI-019](../../design/systems/UI/UI-019.md)
and [travel](../tasks/IMP-059.md#m3-fast-travel) consumers safe
identity and precision reads. Destination search, quotes, elapsed time,
payment, interruptions and travel placement come later in M3. Do not
implement new QUEST, NPC or service gameplay to simulate those sources.

## Measure and verify the smallest useful routes

Before editing follow [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Trace per-step WORLD publication, LOC scans, repeated Status reads,
per-use map selection, character setup and SAVE cost. Compare indexed
current grants and change-driven updates with rebuilding from the catalog
on reads. Measure a matched idle and walking interval, grant counts,
read cost and time to playable with actual DATA composition. Separately
increase known sites and installed definitions while keeping the local
walk fixed. Check first use, invalidation and release. Idle frames
should do no catalog scans or unnecessary discovery work. Keep required
exploration and expiry active. No invented timing budget.

Use the [historical stock run 31](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#cost-and-scale)
at `main_project/tests/.checks/ph-crossing-headless-f4e3593f77e84c8bbf60f95c80e91f74/origin-stock-result.json`
only for comparable observations. It passed 62 checks on the terrain
publication work over `1230f1f`, before subsequent fixes. Windows Godot
4.7.2 `ed1daf0bf`, normal import cache, isolated storage, full adapters,
32 zero seed bytes, DATA opening clock, 60 Hz, 60 FPS cap, default probes.
Compare matching before/after result JSON offline, including walking delta
and `pile-1` hit. This launcher has no `-BaselineRun`. Capture a fresh
pre-edit baseline for changed dependencies and the new discovery workload.
Run measurements without competing workloads.

These are existing selectors from the repository root. Use applicable ones,
extend the shortest maintained cases and document any new selectors. The
reader copies the writer's outdoor generation into a new root. Use a
matching mode and isolated root for each independent run.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-areas-smoke
$writer = & ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-areas-presence
$writer
$presenceRoot = $writer | ForEach-Object {
    if ($_ -match '^PH crossing headless origin-areas-presence process [0-9]+: (.+)$') { $Matches[1] }
}
if (-not $presenceRoot) { throw 'Missing presence writer directory.' }
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus area-presence -ReadRun $presenceRoot
```

1. Smoke test DATA, grants, layout bindings, entrance reach, fixture pose
   and unknown starting state first. Stop dependent checks on setup failure.
   Extend [readable cases](../../../main_project/tests/readable_cases.gd)
   and small owner tests for permanent plus temporary grants, withdrawal,
   partial → exact, hidden policy, exhausted pool, retained target changes,
   failed consume then retry, stale callback and character isolation.
   Check exact RNG, ITEM and UI outcomes. Run
   `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
   if shipped DATA domains, resources or counts change and reconcile deltas.
2. Use the [presence route](../evidence/IMP-025-3-BOUNDS-2026-12-22.md#focused-checks)
   as a pattern. Revalidate terrain and save compatibility. Where practical
   use an already-outside reader with only the affected setup and steps.
   Reuse `_read_edge` for the short walk from the gap and the `a-front`
   target setup from `_routes` in the two-town installer. Check the first
   site's grant before walking into the second. Inspect one door, unload,
   return and confirm only the intended facts changed. Include two sites
   sharing pixel and display name, reused building IDs, an offset discovery
   area and a hidden or ineligible case. Prove the old door token fails
   after replacement. Repeated reads, render and locale changes earn
   nothing and draw no names. Exercise the existing eligible teleport path.
3. In separate **headless and rendered** runs use actual input, real
   consumers and independent evidence for the affected route. Check Info
   text against DFU, Status before/after authorized reveal and real Inventory
   map use and notebook. Verify two scoped layouts, closed-map exploration,
   occlusion and return. Reuse the [dungeon evidence](../evidence/PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md)
   where unchanged. For affected scans select the short `exploration`
   stage of [review_dungeon_automap.ps1](../../../main_project/tools/review_dungeon_automap.ps1).
4. Save through production and load in a fresh process. Compare authorized
   facts, undiscovered neighbor, local visit, item custody, notebook and
   absence of replay at first ready and after return. Check a supported
   content change and rejection of an incompatible required identity.
   Isolate new failures in short maintained cases. Reuse unaffected passes
   with original build, inputs, configuration, dependencies and limits.
   A new hash alone does not require repeating a route.

Update IMP-026, affected contracts and a compact ledger with changed files,
commands, revisions, seed, timings, outcomes, captures, invalidated evidence,
controlled versus real coverage, remaining risks and a short hands-on route.
Record exact output roots and follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
for this task's understood inactive outputs only. Preserve compact evidence
and unique inputs. No historical inventory. Leave acceptance to the user.
PH-25, comprehensive qualification, broad regression, stress, performance
or corpus sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. Do not close
IMP-026 or M3.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace the shipped defaults through DATA, validation, publication, the
actual consumer and SAVE. Check author-facing examples for site and
building eligibility, initial discovery, precision, duration, authorized
pools and weights, local retention and localized feedback. Keep stable
identities and deterministic precedence. Do not give mods raw grant writes.

In disposable roots install a package changing a reveal policy or adding
a site, apply a competing loose override and demonstrate the winner through
real walking, Info or map use. Verify new versus existing characters,
compatible restore and removal or replacement under current content locks.
Reject a bad binding, invalid weight or unauthorized hidden disclosure
with actionable diagnostics and keep the prior valid publication usable.
Check stale preparation, publication and consumer growth separately.
Verify stock and changed presentation independently where affected.

Fix in-scope defects, add focused coverage and rerun affected consumer,
render and restore checks. Finish the ledger and cleanup after those fixes.
Report findings, fixes, limitations and remaining real-provider obligations.
