# M3 follow-up · Seasonal exterior presentation

Implement **one connected assignment** in `C:\Godot\Projects\Daggerfall_GD`,
Windows first on Godot 4.7.2. Follow [AGENTS.md](../../../AGENTS.md)
and the repository [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
workflow. Deliver production changes, replaceable defaults, maintained
focused checks, evidence, authoring guidance and a final mod support review
with in-scope repairs. Script paths below start at `main_project/scripts/`.

**Playable result.** A character starting outside Privateer's Hold on
4 Morning Star sees the appropriate winter ground and vegetation even
under a clear sky. Walk from the clearing onto streamed terrain. Visit a
settlement, enter a building and come back out across a season change.
Travel to a desert town in winter and see its own dry ground, plants and
buildings. Return, save and reload. Each place must look right from the
first uncovered frame. A calendar mod can move winter to other dates and
the same gameplay paths must honor it.

Use the post-PH policy. Short fixtures can set up a location and date.
The shipped game must do the selection, publication, travel, door
transitions, loading and recovery through real owners and normal controls.
A selector demo, debug scene or screenshot of a manually assigned texture
cannot establish delivery.

## Authority and starting point

Recheck Git status, history, live callers and evidence before edits.
Preparation reviewed `78e94440` and the working-tree [IMP-035 acceptance](../evidence/IMP-035-WORK-2026-12-28.md#user-acceptance).
All 18 M3 assignments are accepted for their M3 scope. This user-requested
follow-up addresses the [seasonal art gap](../evidence/M3-READINESS-REVIEW-2026-12-28.md#seasonal-exterior-art).
Preserve those acceptances. The [joint M3 checks](../MILESTONES.md#m3)
remain separate. No M4 work or new milestone gate.

Read the applicable requirements and amendments in the
[decision log](../../design/GAMEPLAY_DECISIONS.md) and the linked features.

- [IMP-014](../tasks/IMP-014.md) owns [TIME-001](../../design/systems/TIME/TIME-001.md)
  and [TIME-003](../../design/systems/TIME/TIME-003.md). Preserve
  [IMP-035](../tasks/IMP-035.md) weather, sky, daylight and restoration.
- [DATA-006](../../design/systems/DATA/DATA-006.md) and
  [WORLD-012](../../design/systems/WORLD/WORLD-012.md) govern geography.
  Use [IMP-057](../tasks/IMP-057.md) terrain, especially
  [WORLD-010](../../design/systems/WORLD/WORLD-010.md) and
  [WORLD-011](../../design/systems/WORLD/WORLD-011.md), and the
  [playable locations and travel plan](../M3_WORLD_LOCATIONS_AND_TRAVEL.md).
- [IMP-024](../tasks/IMP-024.md) supplies [AV-001](../../design/systems/AV/AV-001.md)
  and [AV-002](../../design/systems/AV/AV-002.md). Follow
  [DATA-003](../../design/systems/DATA/DATA-003.md), [DATA-021](../../design/systems/DATA/DATA-021.md),
  [DATA-022](../../design/systems/DATA/DATA-022.md), [media profiles](../MEDIA_FORMAT_CONTRACT.md#replacement-profiles),
  [approved GADs](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions)
  01–07 and 10–12 as applicable, and [SAVE contracts](../../indexes/CONTRACTS.md#native-save-and-restore).

## Stock selection and calendar

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
before editing. These are source findings from pinned
[DFU 1.1.1](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Verify live callers and representative assets. Keep all references, base
data and external classic files read-only. Credit sources, licenses and
deliberate differences under PROJECT-DATA-D01.

**One clock.** `Utility/DaggerfallDateTime.cs` → `GetSeasonValue` groups
zero-based months. The [shipped calendar](../../../main_project/content/time/calendar.json)
already matches it. In the fixed 360-day year each start is inclusive
at midnight. Winter starts day 331 (month 12 day 1), spring 61 (3/1),
summer 151 (6/1) and fall 241 (9/1). Winter wraps through day 60.

Use the resolved `time.calendar` resource `policy`, record `world`.
[Validation](../../../main_project/scripts/data/calendar_policy.gd)
already accepts four distinct whole days 1–360. A patch replaces the
whole `seasons` field. [Calendar.context](../../../main_project/scripts/time/calendar.gd)
uses the most recent start around the year. Keep non-month starts,
unequal durations and wraparound. Drive all affected consumers from
committed TIME or the matching staged destination/restore snapshot.
Never duplicate the month test in AV, infer winter from precipitation,
or use a second clock. Keep the four IDs and calendar units. Regional
art overrides may vary the response to that shared season.

**Stock archive choices.** Trace [MapsFile.GetWorldClimateSettings](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/API/MapsFile.cs),
[TerrainMaterialProvider.GetClimateInfo](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/TerrainMaterialProvider.cs),
`API/DFLocation.cs`, [ClimateSwaps.GetNatureArchive](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/ClimateSwaps.cs)
and `Terrain/StreamingWorld.cs` for location and terrain nature.
Each pair below is **spring/summer/fall → winter**. The building base
selects a family. Each model surface still has its own eligibility.

| Classic code | Resolved category | Building base | Ground | Nature |
| --- | --- | --- | --- | --- |
| 223 | Ocean | Swamp | 402 → 403 | 504 → 505 |
| 224 | Desert | Desert | 2 → 2 | 503 → 503 |
| 225 | Desert2 | Desert | 2 → 2 | 503 → 503 |
| 226 | Mountain | Mountain | 102 → 103 | 510 → 511 |
| 227 | Rainforest | Swamp | 402 → 403 | 500 → 500 |
| 228 | Swamp | Swamp | 402 → 403 | 502 → 502 |
| 229 | Subtropical | Desert | 2 → 2 | 501 → 501 |
| 230 | MountainWoods | Temperate | 102 → 103 | 506 → 507 |
| 231 | Woodlands | Temperate | 302 → 303 | 504 → 505 |
| 232 | HauntedWoodlands | Temperate | 302 → 303 | 508 → 509 |

- Use the streamed world as the baseline. `DaggerfallTerrain` and
  `TerrainHelper.SetLocationTiles` include settlement tiles in terrain.
  `StreamingWorld` passes `addGroundPlane=false` to
  `GameObjectHelper.CreateRMBBlockGameObject`. The separate
  `DaggerfallGroundPlane` helper can increment a desert archive.
  Keep desert-base ground dry in both of our rendering paths.
- Use the resolved climate of each pixel or authored site. The table
  describes resource selection where a surface or plant is eligible.
  Ocean does not authorize trees on water, ice or traversable seabeds.
  Respect existing shore treatment and [source geography](../../../main_project/content/geography/PROVENANCE.md).
  DFU dilates coastal climate bytes at runtime. Preserve our published
  data and overrides. Document that difference.
- For eligible façades, roofs, walls, props and entrances follow
  `Internal/DaggerfallLocation.ApplyTimeAndSpace` → `DaggerfallMesh.SetClimate`
  → `MaterialReader.ChangeClimate` → `ClimateSwaps.ApplyClimate` and
  `GetClimateTextureInfo`. Check exact source archive **and record**,
  winter eligibility, the desert exclusion, fixed climate sets, door
  record 3, swamp guild, castle and 77/82 exceptions. Preserve window
  styles, emission and lamps. Keep unsupported surfaces unchanged.
  Do not increment every texture or add a rain variant merely because
  a helper exposes one. Preserve season-independent stock art where DFU
  reuses it. Remove the blanket fall/winter tint from stock nature
  where DFU uses the source colors. Keep tinting available to mods.

## Weather eligibility is separate from the artwork

Preserve [TIME-005](../../design/systems/TIME/TIME-005.md). At preparation
all 24 seasonal rows in [travel_policy.gd](../../../main_project/scripts/data/travel_policy.gd)
matched [DFU WeatherTable.json](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Resources/WeatherTable.json).
Use the approved daily group path in `Game/WeatherManager.cs` and
`Game/Utility/TravelTimeCalculator.climateIndices`. The separate direct
poll assigns Ocean and MountainWoods differently.

| Weather group | Stock categories | Winter Snow weight / row total |
| --- | --- | --- |
| Desert | Ocean, Desert, Desert2 | 0 / 100 |
| Mountains | Mountain | 35 / 100 |
| Jungle | Rainforest | 0 / 100 |
| Swamp | Swamp | 15 / 100 |
| Subtropical | Subtropical | 0 / 100 |
| Woodlands | MountainWoods, Woodlands, HauntedWoodlands | 25 / 90 |

Stock Snow is absent outside winter. For both deserts it is absent
year-round. Desert summer admits only Sunny (85) and Cloudy (15).
Rainforest illustrates why these lookups differ. Its winter terrain
uses 403 while its nature stays 500 and the Jungle row excludes Snow.
A change of art cannot start or cancel a weather interval. Preserve
zero and omitted weights, normalized totals, shared outcomes and
the [mod weather policy](../../../main_project/scripts/time/ENVIRONMENT.md).
Keep restrictions in replaceable data. No hardcoded ban in AV.

## Connect all exterior paths

1. **Resolve the art once from real inputs.** Use
   [geography](../../../main_project/scripts/data/geography_inputs.gd)
   and WORLD's versioned pixel, climate reference, category and applicable
   region/site. Keep the classic west-column alignment in DATA. Handle
   valid absence of a region. Reject broken required references. Never use
   a political name, player climate, opening host, weather group or PH
   archive as a universal default. Nearby pixels with different climates
   must render together correctly, including after a rebase. An origin
   shift alone changes no context.
2. **Make choices replaceable.** Extend the narrowest appropriate locked
   DATA definitions and queries. Separate ground, nature, eligible model
   mappings, exceptions and any authored overrides. Support validated
   combinations by climate and season and explicit regional or site
   differences. Document deterministic precedence, inheritance, explicit
   unchanged choices and invalid combinations. Use stable references,
   bounded indexed reads and existing package capabilities where applicable.
   Preserve climate remaps, intentional custom layouts, appearance
   overrides, terrain transitions and existing `av.world-presentation`
   and media winners. Distinguish shipped PH/Gothway defaults from an
   author's deliberate fixed selection. Preserve unmodified v1 inputs.
3. **Generated landscape.** Trace `world/exterior_residency.gd` →
   [terrain window](../../../main_project/scripts/world/terrain_window.gd)
   → `terrain_coverage.gd` and `terrain_surface.gd` →
   [terrain display](../../../main_project/scripts/av/terrain_display.gd).
   Today one host supplies four ground images and a `nature_border`
   palette to the whole window. `season()` retints meshes. The seasonal
   flag in `data/terrain_inputs.gd` tracks plant eligibility. Stock
   [plant definitions](../../../main_project/content/geography/terrain.json)
   have no season restrictions. Refresh actual images even when no
   placements change. Cover generated beds, shore, land, rock, street
   patches and distant decoration, with stable cell seams. Provide
   appropriate stock plant artwork beyond hosts that specify a border.
   Preserve deliberate suppression on custom hosts, repeated weighted
   choices, authored clearances and shoreline rules. Inspect DFU's
   `Terrain/TerrainNature.cs` for valid records. Retain our deterministic
   anchors, IDs, variants, density, batching and no gameplay RNG.
4. **Locations and buildings.** Follow
   [automatic palettes](../../../main_project/scripts/data/classic_locations.gd)
   and authored [PH](../../../main_project/content/scenarios/ph_geometry_layout.json)
   and [Gothway](../../../main_project/content/scenarios/gothway_layout.json)
   through `loc/location_assembly.gd` (`_stage_block`, `_ground`, flats),
   `loc/dungeon_traversal.gd` (`nature`, `terrain_art`), `loc/dungeon_assembly.gd`,
   `loc/dungeon_materials.gd` and AV. Fix the `palette.base+2` assumption
   for MountainWoods. Preserve original tile records, rotation, flip,
   UVs, transparency, sprite sizes and pivots. Include ground scenery
   and eligible exterior nature flats as in `Utility/RMBLayout.cs`.
   Keep people, lights, markers, doors and unrelated flats distinct.
   Preserve interior and dungeon materials and existing exterior-facing
   views. Respect dry floor fitting, linked doors and action state.
5. **Actual images and materials.** Check [world presentation](../../../main_project/scripts/av/WORLD_PRESENTATION.md),
   [woodland profiles](../../../main_project/content/av/woodland_scenery.json),
   `data/world_presentation.gd`, `av/world_materials.gd` and
   `av/world_billboards.gd`. Current surface variants select normal
   and emission settings. Passing a season string alone cannot swap
   diffuse art. Resolve from original source keys on every change.
   Preserve Classic, Enhanced, replacements and preset switching.
   Audit `classic_access.gd`'s active readers versus bounded
   `location_texture()` and both authored and automatic image paths.
   Make selected archives readable without eagerly decoding every
   climate or silently falling back to flat colors. Validate actual
   records, frames, palette, cutout, dimensions and UV compatibility.
   Keep independently mutable placements isolated.

## Time, publication and recovery

- Trace [clock commitment](../../../main_project/scripts/time/calendar_clock.gd),
  [environment](../../../main_project/scripts/time/exterior_climate.gd)
  and [Fast Travel](../../../main_project/scripts/time/fast_travel.gd).
  Cover initial outside play, the real PH exit, streamed neighbors,
  standing still across midnight, waiting indoors, re-entry, travel,
  interrupted travel and native restore. Weather, sky and daylight must
  continue using the same authoritative calendar. Keep gameplay timing,
  weather draws and interval expiry intact. Coalesce skipped visual
  states to the actual endpoint without skipping owner consequences.
- Stage new imagery privately and publish coherent visible groups.
  Retain the last valid view during live preparation. Discard stale
  results after content, session, area, cell assignment, target,
  context or preset changes. Handle a second transition during loading.
  Resolve required views under existing cover before reveal. Preserve
  explicit optional decoration scheduling and avoid any flash of the
  previous season or destination. Required failures use existing
  readiness and retry paths. Diagnose optional omissions or declared
  fallbacks. Invalid selected replacements require explicit recovery.
- Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and
  [SAVE ownership](../SAVE_NATIVE_OWNER_CONTRACT.md). Document each
  retained fact, purpose, consumers and release. Reconstruct visuals
  from current compatible content, restored place and exact time.
  No saved art, plant lists, seasonal cursor, replay or migration.
  `calendar_clock.gd`'s compatibility check already includes the four starts.
  Keep changed boundaries incompatible with prior saves, test explicit
  refusal and retry with compatible policy. Cosmetic changes alone
  must not invalidate terrain support. Do not weaken other preflight
  checks or recalculate saved dates.
- Appearance alone must preserve body identity, contact, water, surface
  IDs, movement, rays, actor and pile support, interaction, discovery,
  weather, quest state and gameplay randomness. Prove this separately
  from a mod that legitimately changes plant eligibility. No simulated
  snow buildup, ice physics, new biomes, calendar units, weather mechanics,
  seasonal UI, asset format, script privileges or unrelated redesign.

## Focused verification and costs

Use [targeted verification](../TARGETED_VERIFICATION.md) and
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling). **No
full PH walkthrough.** Use disposable current-format characters, fresh
writers and short fixtures already outside, beside a door or border, or
just before midnight. Stage only setup. Keep production controls and
actual services. No debug switches in production. Smoke-test fixture
admission, selectors and failures first. Batch repairs before repeating
affected gameplay. Keep independent headless and rendered evidence and
separate-process restores.

From the root in PowerShell 7 these are existing starting points.
Extend the shortest applicable DEV-014 cases. Add focused selectors
for missing coverage and document them. Avoid running every route.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-reader -ReadRun $writer
```

Use the new writer's absolute root for `$writer`. For the created character,
paired doors, indoor loiter and cold return, adapt
[the existing course](../../../main_project/tests/climate_course.gd)
and [launch sequence](../evidence/IMP-035-WORK-2026-12-28.md#reproduction-and-evidence-boundaries).
Its `-Climate` option installs overrides. Keep its rain assertions distinct
from clean stock art comparisons. Existing `area-winter` is a reader
checking a mod's meadow tint. It does not establish winter texture selection.

1. **Cheap coverage.** Table-test all ten resolved categories across
   the four seasons including unchanged selections, model exceptions,
   valid region absence, overridden climate IDs and unsupported inputs.
   Check one millisecond before and at each start, year wrap, duplicate
   notification and a multi-day jump versus small steps. Check all six
   groups' seasonal eligibility and cumulative boundaries through the
   live policy and selector with controlled draws. Include both deserts,
   winter woodland and summer desert. Check for lingering snow particles
   after arrival and normal weather handoff. Exercise the
   real source reader on representative records from each distinct bank.
   Use controlled climate inputs where a stock site is unavailable.
   Identify what is synthetic. No map-wide sweep.
2. **Rendered stock.** Compare the same clear woodland view in winter
   and summer, then a real desert location in winter. Include a
   contrasting mixed rule such as MountainWoods or Swamp and neighboring
   climates in one view. Prove both the generated surface and actual
   placed street, nature and building choices. Inspect effective image
   provenance and sampled output as well as settled, comparable renders
   against pinned DFU references and source measurements. Check seams,
   pivots, orientation, cutouts, shade, no blanket recoloring, first reveal
   and a preset change. Follow [UI fidelity](../../../AGENTS.md#default-ui-fidelity)
   for any changed feedback. Label unavailable comparisons.
3. **Play and reload.** Use the [short PH edge route](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md#hands-on-route-from-outside)
   and [Fast Travel cases](../../../main_project/tests/fast_travel_cases.gd)
   as useful. Exercise an outdoor rollover without moving, indoor wait
   across a boundary, paired return and cross-climate trip. Check the
   actual stop on interruption. Restore outside and inside in fresh
   processes, including a saved boundary. Verify current imagery before
   reveal, no second payment, weather roll, entry or clock replay, and
   preserved gameplay. Inject a delayed obsolete candidate, required
   failure and repair. Retry the same generation.
4. **Cost.** Before edits compare shared immutable variants with eager
   host or cell rebuilds. Measure the rendered writer above before and
   after serially with full adapters, matched opening, seed, hardware,
   resolution, 60 FPS cap, capture settings and fresh isolated caches.
   Compare warm reuse separately. For new work compare a same-season
   day with a rollover and a single climate with mixed visible cells.
   Measure first reveal, worst frame, uploads, bindings, cache growth
   and release on departure. Check idle and hidden work. Avoid per-frame
   scans, repeated decoding, per-tree nodes and physics rebuilds.
   Fix avoidable regressions. For shipped DATA inventory changes run
   `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
   Reconcile deltas against [75 domains, 98 resources, 41,231 records](../evidence/IMP-035-WORK-2026-12-28.md#cost-design-and-inventory)
   before updating expectations. Repeat after corrections.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Trace installed folder, dependent ZIP and loose inputs
from discovery through validation, precedence, atomic publication,
content lock, rendered gameplay and cold reload. Use isolated profiles.

- Supply a working `data.calendar-clock-v1` patch. For example use
  `"seasons":{"winter":355,"spring":80,"summer":160,"fall":250}`.
  At day 340 stock is winter and this mod is still in fall. Cross day
  355 and show the actual swap. Check day 79 → 80 and year wrap. Verify
  existing weather, sky and daylight consumers honor resolved TIME,
  even when today's retained weather does not change. Use separate
  compatible writers for the stock and altered calendars.
- In a disposable profile give desert winter a positive or exclusive
  Snow weight. Show it reaches the real weather owner and falling flakes,
  while dry ground remains until a separate visual override changes it.
  Restore stock eligibility with a clean publication and new selection.
- Exercise a climate-specific ground and nature override, a regional
  exception with an unaffected neighbor, a model surface replacement
  and an existing season-limited plant. Prove independent fields and
  loose winners survive, including across restart. Preserve explicit
  modded tint, eligible placement changes and unaffected scenery.
- Check duplicate, missing, fractional and out-of-range starts, unknown
  references, ambiguous rules, missing required records, malformed
  selected media, optional absence and stale caches. Attribute a broken
  reference to its contributing package even if another patches an
  unrelated field. Retain prior good publication and saves. Repair,
  retry and repeat affected checks. Fix in-scope findings.

Update affected contracts, examples, documentation and indexes. Record
versions, paths, commands, run identities, findings, repairs, measured
costs, a short human route, [reused evidence and limits](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and unverified details. Track new `main_project/tests/.checks/ph-crossing-*`
and `main_project/tests/.runs/launch-audit-*` roots from creation.
Follow [cleanup policy](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
only for understood inactive current-task outputs. Preserve unique
inputs and evidence. Run `& ./tools/validate_documentation_indexes.ps1`
and inspect diffs.

Leave changes uncommitted for user review. No automatic acceptance,
M3 closeout or M4 start. PH-25, comprehensive qualification, broad
regression, integration, corpus, stress, performance or platform sweeps
and Windows debug/release exports and qualification are **deferred,
awaiting explicit user instruction and authorization**.
