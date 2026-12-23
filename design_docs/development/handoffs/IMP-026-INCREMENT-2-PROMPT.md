# IMP-026 Increment 2 — Local maps, building labels and the World Map

Implement [Map projections and labels](../tasks/IMP-026.md#approved-discovery-increments)
together with **TIME-012, the destination selection portion of IMP-059
Increment 1**, as [approved for M3](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#local-maps-and-world-map).
Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. Deliver the feature, focused evidence,
documentation and the final mod support review with in-scope repairs.
Leave changes uncommitted.

## What the player must be able to do

With the same character who left Privateer's Hold, walk into Gothway
Garden and open the town map. Match the street, position and facing.
Inspect a shop door in gameplay, see the earned name on the map, give
the shop a personal label, enter it and find the matching entrance on
the town map from indoors. Return to the street. Load that character
in a new process, find the label again and clear it to see the same
underlying name. Check a second known town while away from it.

Open the World Map in normal play. Browse the world and its regions,
filter and find places by name, distinguish ambiguous matches and pick
an exact known destination. Show the selected place in a real, cancellable
preview. Back out to the map and resume the same game. Preserve the
existing interior and dungeon maps, notes and learned connections.

Ship this through ordinary **New Game → created character → PH → exterior**
and **Load Game** with test hooks off. The maps must use the same places,
knowledge, names and doors as walking, inspection, entry and restore.
A test-only scene, standalone renderer, catalog browser or mock destination
callback cannot establish delivery. Work in smaller passes as useful and
continue through the live connections and review.

**Test from the nearest useful state.** Start outside, beside a shop,
already inside, or in an appropriate dungeon with a compatible native
save or short DEV-014 setup through real owners. Use ordinary input for
the behavior under test. Skip character creation, the PH walkthrough,
`journey`, `corridor` and the full walk to town. Keep fixture shortcuts
out of the player menus.

## Starting point and authority

Recheck HEAD, working changes, current consumers and evidence before editing.
Preserve user work. The user accepted [discovery facts](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md)
at `2ac8d03e` after IMP-023, IMP-025 and IMP-057, then
[Playable World Locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
through `a061f857`. Read the linked automatic location, generated dungeon
and mechanics follow-ups. Earlier limits on stock traversal have changed.
Individual unresolved bindings and unsupported visits still exist.
PH and M2 remain closed. Leave the old verification runner alone.

- Read [IMP-026](../tasks/IMP-026.md), [IMP-059's M3 split](../tasks/IMP-059.md#m3-fast-travel)
  and [scoped prerequisites](../DEPENDENCY_GRAPH.md#m3-delivery-order).
  Apply the [approved decisions](../../design/GAMEPLAY_DECISIONS.md) and
  [architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  especially GAD-01/03/04/05/06/07/11.
- Follow [WORLD-014](../../design/systems/WORLD/WORLD-014.md),
  [WORLD-015](../../design/systems/WORLD/WORLD-015.md),
  [WORLD-016](../../design/systems/WORLD/WORLD-016.md),
  [RULE-027](../../design/systems/RULE/RULE-027.md),
  [UI-019](../../design/systems/UI/UI-019.md) and
  [TIME-012](../../design/systems/TIME/TIME-012.md).
  Apply WORLD-012/018, LOC-018/019 and UI-007 at their touched boundaries.
  Keep [state lifetimes](../STATE_LIFETIME_POLICY.md),
  [randomness](../RANDOMNESS_CONTRACT.md) and
  [native discovery](../SAVE_NATIVE_OWNER_CONTRACT.md#discovery-facts-imp-026-increment-1)
  explicit. Resolve routine implementation choices within those contracts.

## Trace before editing

Follow **Default UI fidelity** in AGENTS.md. Inspect the read-only
[pinned DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
from `Game/InputManager.cs` and `Game/DaggerfallUI.cs` through feedback,
children and dismissal. Under `Game/UserInterfaceWindows/` trace
`DaggerfallExteriorAutomapWindow.cs`, `DaggerfallAutomapWindow.cs` and
`DaggerfallTravelMapWindow.cs` including dots, region offsets, Find,
picker, filters and `HandleLocationPickEvent`. Stop at the handoff to
`DaggerfallTravelPopUp.cs`. Check `Game/ExteriorAutomap.cs` layout,
nameplates, offsets and player marker. Inspect `AMAP00I0.IMG`,
`TOWN00I0.IMG`, `TRAV0I00.IMG`, `TRAV0I01.IMG`, regional `FMAP*` sheets,
`FMAP_PAL.COL`, fonts, cues and actual localized keys such as
`findLocationPrompt` and `switchToRegion`. Trace building naming through
`Utility/BuildingNames.cs` and `Game/Formulas/FormulaHelper.cs`.

Match stock layout, controls, timing and text from the first pass. Follow
approved differences including current-region opening, stable-ID choices,
concealment and personal labels. Fit additions to the closest stock
interaction. Keep other enhancements opt-in. Preserve read-only reference,
base and external classic data. Document provenance, corrections, licenses,
assumptions and unverified details. Use the approved data and media paths.

## Connect the existing owners

Paths below are under [main_project/scripts](../../../main_project/scripts/).

### 1. Route the real controls

`input/action_bindings.gd` already binds **V** to `automap` and **M** to
`travel`. `session/window_stack.gd` prioritizes both. The shortcut dispatch
in `session/session_shell.gd` currently opens Automap and leaves Travel
unsupported. Wire the existing remappable actions, window stack, Back,
focus restoration, stock pause, supported live profiles, recovery and
teardown. Respect CORE gates and covered input. Preserve `open_automap`,
the [LOC map contract](../../../main_project/scripts/loc/AUTOMAP.md),
`ui/automap_view.gd`, its replacement path and micromap behavior.

Use committed context. Open the current interior or dungeon on V there,
and give players in a building an ordinary way to see the parent town and
return to their interior map. Preserve discovered 3D geometry, height,
rotation, notes and camera jumps for learned directed links with both
endpoints disclosed. Never use map camera movement to drive exploration.

Share Pan, Zoom, Recenter, Inspect and Back where applicable, with visible
controls, pointer, keyboard and controller focus. Keep transforms and hit
testing aligned through resizing, scaling and input changes. Fresh local
views center on the player where applicable. Recenter returns to the
appropriate current default. Return from a child to the
valid viewport, focus and selection. Revalidate after changes to context,
eligibility or content. Drop invalid targets and reject stale callbacks.
Full close resets transient state. Preserve owner-supported filters and
preferences. Respect UI-007 notice lifetime and HUD restoration.

### 2. Project the settlement the player actually knows

Start at `world/local_session.gd` (`presence`, `automap_context`,
`map_region`, `status_context`), `world/location_context.gd` and
`world/discovery.gd` (`site`, `building`, `disclosure`). The current
automap context covers buildings and dungeons. Add narrow read-only
projections joining WORLD membership and effective grants to LOC geometry
and MOVE's committed pose. Select by stable site, even across a direct
same-pixel change. Offer explicit selection of other known settlements
including unloaded ones. Give a clear, safe unavailable outcome for
missing layouts or no eligible map.

Use [authored and automatic settlements](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#geographic-settlements),
`data/settlement_index.gd`, `data/classic_locations.gd`,
`data/classic_buildings.gd`, effective RMB ground, automap and layout
records and `loc/location_assembly.gd`. Check orientation, bounds,
repeated placements, custom origins, seams and floating-origin shifts
against actual streets. Retain authored precedence and placed building
identity across multiple doors. Prepare remote map geometry without
streaming a destination, activating rooms, reading live scene nodes
as authority, creating actors or changing residency.

- Basic shows roads and ordinary outlines. Detailed adds authorized
  geometry and landmarks. Conceal restricted geometry at the required
  precision in both. A visible shape need not expose an identity.
- Show the live arrow and facing only on the matching exterior. Indoors,
  distinguish a known associated entrance from the player. Indicate indoor
  context if the entrance is unknown, and indicate when the player is
  elsewhere. Never guess a door or expose a pending transition.
- Favor selected and authorized active quest marks when labels compete.
  Thin lower-priority text at low zoom. Inspect gives the full authorized
  label. Refresh on layout, membership, grant, name, language and view
  changes. Obsolete results cannot replace another map or restore hidden
  data. Map inspection never invokes gameplay Info or door activation.

### 3. Keep names and player edits stable

Trace Info in `move/world_interaction.gd`, actual entry in
`world/arrival_crossing.gd` and `world/discovery.gd` through public text
and native validation. Today `_building_record` copies a policy string
and `_remove` deletes a row with no grants. A label kept solely on that
row would be lost. Preserve current knowledge, including explicit empty
names, and keep dormant labels independent of temporary visibility.

- Extend `data/classic_building_policy.gd` and `rule/classic_random.gd`
  where needed. Pin RULE-027 fixtures before changing generation. Resolve
  type, site, region, culture, faction and ruler explicitly for the
  building, including remote sites. Verify unsigned seed conversion,
  private draw order (tavern B then A, shop B then StoresA), macro and
  proprietor draws, fixed bank/guild/temple/palace cases, explicit unnamed
  types and authored names. Audit [current type and Regent fallbacks](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md).
  Use validated mappings. Distinguish unsupported required inputs from
  intentionally unnamed buildings. Leave absent live FACT/QUEST providers
  explicit. Avoid global RNG, localized identity tests and uniqueness rolls.
- LOC commits one assignment at the authorized lifecycle point. Retain
  components, proprietor, context, versions and compatible localized
  recipe or literal fallback. Preserve established assignments across
  bank changes. Opening, rendering, resizing, translating, searching,
  loading and revisiting cannot assign or reroll. Make the map and existing
  door feedback agree on the authorized underlying name. Keep a temporary
  for-sale or quest label separate from the assigned identity.
- WORLD validates set, edit and clear on visible discovered buildings for
  this character, site, layout, placement and building. Show personal
  text first, then applicable authorized alias, then authorized authored
  or derived name. Validate literal input, cancel safely, reject stale
  edits and retain independent grants. A building reveal cannot grant
  its parent site. Preserve access, ownership and lock attempt state.
  Keep a personal label invisible after the last grant expires and
  restore it when that same building becomes visible again.
- Extend the current native owner joins, coherence checks and preflight for
  these facts now. Follow the [occupied building boundary](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street)
  and `world/readables.gd`. Restore silently, without reseeding defaults,
  replaying notices, edits or disclosure, or rebinding by name or pixel.
  Reject incompatible required identities before replacing the live session.
  Retire labels on clear, assignments with their owning identity and
  expired grants independently. Keep drafts, queries, camera, selected
  destination, cached geometry and completed operation history out of SAVE.

### 4. Build one World Map and selection path for Fast Travel

Use the locked `data/geography_inputs.gd` publication, authorized WORLD
reads and TIME-012 selection. The `map-sites` pool is for map-item reveals.
It cannot define the complete set of destinations. Include current exact
starting and earned knowledge, independently valid temporary sources and
supported additions. Keep stock and restored characters distinct.

1. Open the applicable current regional view by default, support the world
   overview, region changes and return. Map region sheets, coordinates,
   edges, offsets and zoom to accurate marks and hits. Show active type
   filters consistently on pins, results and the manual picker.
2. Search the open region in the active language using localized names
   and approved aliases. Rank exact before prefix and near matches, with
   deterministic visible-label and stable-ID ties. Keep work bounded.
   Show caps and how to narrow results. Handle empty and no-match cases.
   Keep duplicate names and shared pixels selectable individually. Offer
   a deliberate choice with authorized region, type and other available
   distinctions. Never select the first match on ambiguity.
3. Have pin, picker, search and authorized journal requests resolve through
   one validated TIME selection interface. A journal reference uses its
   stable ID directly and focuses the relevant map at authorized precision.
   It may show an authorized exact selection outside
   a manual filter without changing saved filters. Exercise that boundary
   with an attested provider until the real journal owner exists.
4. Give a player-visible preview using the actual selected site ID and
   current authorized context, ready for the next trip setup to consume.
   Distinguish known from travel-ready. Allow browsing independently of
   departure. Show a truthful localized reason for unavailable travel.
   Do not invent estimates, offer a working confirmation or teleport.
   Recheck on selection, preview, return and relevant changes. Expiration
   or withdrawal invalidates a choice unless another exact grant survives.
   Never redirect to a namesake.
5. Apply disclosure **before** UI and mod consumption. Partial clues show
   only authorized names or areas, with no precise pin, distance, selectable
   result or exact preview. Hidden places cannot leak via geometry, hits,
   metadata, hints, errors, counts, ranking, autocomplete or search side
   channels. Browsing and preview never grant discovery, consume RNG,
   charge money, advance game time or move actors. Preserve independent
   simulation obligations in supported live modes.

Leave TIME-013–015, quotes, confirmation, departure, payment, elapsed
consequences and arrival to [Fast Travel](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#fast-travel).
Keep IMP-027 population, wider quest and journal integration, new LOC-019
work in Increment 3, full world and loose-object restore in Increment 4
and the IMP-038 participant bundle open. Keep all existing behavior usable.

## Cost and evidence

Before coding, follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Trace startup, first open, each keystroke, view changes, idle frames and
release. Compare scanning and rebuilding on demand with reusable regional
indexes and lazy placed geometry. Use the full adapter composition and
[real volumes](../../../main_project/content/geography/DISCOVERY.md)
(15,251 classic sites). Avoid per-frame catalog queries, scene construction
and new closed-map polling. Preserve closed-map exploration and expiry.
Define cache keys, invalidation, cancellation and release on change or
retirement. Discard stale work across sessions, tickets and characters.

For shared startup or idle changes, the December 23 [automatic location
run 34](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md) at
`main_project/tests/.checks/ph-crossing-headless-324f58612a66462d978ebd1f78597a68/origin-stock-result.json`
passed 62 checks. It predates dungeon changes and covers the PH exterior
only. Take a fresh pre-edit baseline for affected paths. Match Windows
4.7.2 `ed1daf0bf`, headless `origin-stock`, normal import cache, full DATA,
external edition, disposable saves, DATA opening clock, 32 zero seed bytes,
60 Hz, 60 FPS cap and standard probes. Compare matching result JSON files
offline for first play, idle × 32, walk × 29, settled × 16, movement and
`pile-1` hit. This launcher has no `-BaselineRun`.

Measure new map costs separately. Compare closed, first open, pan, repeat
search and reopen on the same build. Record peak time, units touched,
retained resources after close and the correct visible results. Compare
two-block Burgley with 64-block Daggerfall and one representative mod
addition. Check publication and real consumption separately. Keep probes
bounded and opt-in, isolate timings, investigate hitches and avoid new
budgets. If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile each delta before updating the inventory and repeat after fixes.

## Focused verification and delivery

Use [DEV-014](../../design/systems/DEV/DEV-014.md) and disposable storage.
Choose only relevant selectors from the examples below. Check current
launchers. Add small selectable map stages sharing setup and
assertions in [the crossing cases](../../../main_project/tests/ph_crossing_cases.gd)
and [settlement cases](../../../main_project/tests/settlement_cases.gd)
or an equally direct maintained harness. Document exact new commands.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus origin-stock
& $tool -Mode headless -Focus town-auto-inputs
& $tool -Mode headless -Focus town-door
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage controls
```

1. Smoke-test the loaded edition, locale, art, membership, disclosure,
   geometry and bindings first. Stop dependent checks on setup failure.
   Run the smallest owner checks for name vectors, expiry, rejected edits,
   stale layout, failed return, duplicate choices and mod validation.
   Reuse the [two-town fixtures](../../../main_project/tests/exterior_area_cases.gd)
   for same-pixel transitions, repeated building keys and independent
   grants. Test a hidden site, partial clue, temporary exact grant and its
   removal with and without independent exact knowledge. Verify state,
   screen, search, hit tests and preview agree after each relevant change.
2. Prove the short stock loop through real actions. Use [Gothway Garden](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#how-to-try-the-route),
   `packs/classic#place-04328`, `placement-00003/building-0014`,
   `shop-east`. Start facing west at the east door during public hours
   (06:00 to before 23:00, outside Sun's Rest). Seed 2609 gives “The
   Adventurer's Trading Post” in stock English. Check before/after Info
   and actual entry independently. Compare the map with the H Status name,
   show the street and indoor views and return. Use [Burgley](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md#trying-the-generated-route),
   `place-04329`, first placement, building 0010, seed 24961 for the
   generated case. Keep example IDs out of production logic.
3. Open M, switch regions, filter, search and pick through each relevant
   control. Verify the stable preview and safe dismissal. Compare knowledge,
   name draws, pose, time, gold, lock history and session state. Close,
   reopen and exercise a late result after switching maps or characters.
   Include a known destination with no usable visit. Check the existing
   dungeon map where shared routing changed.
4. Verify independent targeted headless and rendered runs. Compare stock
   captures of the town, selected label, overview, regional pins, Find
   and ambiguous picker with corresponding DFU states at comparable scale.
   Use screenshots where available and source measurements otherwise.
   Check focus, resizing, text fit, cues and input timing separately.
   Fix discrepancies in scope and recheck. Identify inferred details.
5. Write a settled native save and read it in a separate process. Check
   retained and dormant labels, underlying assignment after clear, scoped
   interior knowledge, exit and reopening with no stale selection or
   disclosure replay. Test incompatible required references. For existing
   generated-room coverage, `town-auto-read` takes `-ReadRun` pointing to
   the compatible `town-auto` writer directory containing `crossing.json`.
   [Runs 32/33/36](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md)
   cover earlier entry and continuation only. For archived inputs follow
   the [isolated writer instructions](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md#reproduction-and-exact-run-roots).
   Verify dependencies before reuse. Use a new writer for changed facts.

Keep a compact ledger of code, build, inputs, mode, run roots, expected
and actual outcomes, failures, fixes and remaining risks. Separate
controlled setup from real provider and ordinary entry evidence. Reuse
unaffected passes with their original identities and explain invalidation.
Batch repairs and rerun only affected checks. Add a short human route,
update contracts, task cards and M3 evidence. Leave acceptance to the user.

PH-25, comprehensive checkpoints, broad regression, integration, atlas,
performance, stress or platform sweeps and Windows debug/release exports
remain **deferred, awaiting explicit user instruction and authorization**.
Leave both parent tasks and M3 open.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Follow winning definitions from [geography and discovery](../../../main_project/content/geography/DISCOVERY.md),
settlement and naming policy through WORLD, LOC, TIME, localized controls,
actual rendering, edits and SAVE. Check [automap customization](../../../main_project/scripts/loc/AUTOMAP.md#publication-and-customization),
`data/automap_profile.gd` and `ui/automap_views.gd`. Preserve trusted
registration, recovery, content locks and the existing script boundaries.
Support validated symbols, layers, bindings, text, name recipes, aliases,
filters, matching, ranking, search scope and view replacements under the
same owner permissions. Document supported interfaces and a working example.

In isolated roots publish a real installed addition or override and a
competing loose change. Show the winner in the live map and after compatible
restore. The existing Burgley example lets a loose name win while retaining
the installed lock. Check it on a fresh assignment and preserve an existing
personal label. Exercise opt-in cross-region search with same-name sites, long
translated labels and a changed symbol or name. Verify stock regional scope
separately. Reject malformed references and stale or incompatible providers
with actionable source diagnostics. Keep the prior valid publication usable.
Check that winning changes invalidate stale projections and no replacement
can disclose hidden data, grant knowledge or bypass selection checks.

Repair in-scope gaps, add maintained coverage and recheck changed consumers,
rendering and restore. Report findings, fixes, actual coverage and remaining
limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) for this task's exact
inactive disposable roots. Keep compact evidence and unique inputs. Leave
older runs, live mods, player saves and repository-wide storage alone.
