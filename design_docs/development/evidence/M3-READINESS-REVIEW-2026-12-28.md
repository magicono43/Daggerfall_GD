# M3 readiness review · December 28, 2026

At `78e94440`, [IMP-035 acceptance](IMP-035-WORK-2026-12-28.md#user-acceptance)
brings all 18 [backlog](../TASK_BACKLOG.md) entries to user acceptance for
their M3 scope. This review compares existing evidence and source with the
[M3 milestone](../MILESTONES.md#m3). No new play runs, milestone sign-off,
scope changes or M4 start.

## Remaining joint evidence

The main open question is whether the same populated place keeps its
persistent actors and quest state across walking, Fast Travel and reload
with the current opening and environment. The following are checks against
existing criteria. Credit prior results wherever the path is unchanged.

| Scenario | Evidence to reuse | What to confirm together |
| --- | --- | --- |
| Created character, places and maps | [Terrain seams and restore](IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence), [playable locations](M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance), [discovery and maps](IMP-026-2-MAPS-2026-12-23.md#user-acceptance) | Real PH exit, approach a settlement on foot, inspect a building, use paired doors and traverse a dungeon entrance. Confirm rendered terrain continuity, earned local knowledge and World Map region, filter, search and selection. Browsing must preserve discovery and protect hidden or partial information. |
| Populated round trip | [Gothway walk and Burgley travel](IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance), [fare and failure tests](IMP-059-FAST-TRAVEL-2026-12-23.md#focused-verification), [timed quest travel](IMP-038-3-RECOVERY-2026-12-27.md#acceptance-map-and-limits), [weather and indoor restore](IMP-035-WORK-2026-12-28.md#connected-play-and-defects-found) | Compare the same settlement on foot and after return by Fast Travel. Check the relevant service or quest actor, deadlines, time, fare, effects and actual arrival after reload. Account for free and paid trips, declined or changed terms, insufficient funds, interruption and late placement failure. Retries must charge or apply consequences only once. |
| Both openings through quest settlement | [Starting grants and placement](IMP-036-1-STARTS-2026-12-27.md#criteria-and-reuse), [tutorial and main opening](IMP-036-2-OPENING-2026-12-27.md#ownership-and-coverage), [fault recovery and rewards](IMP-038-3-RECOVERY-2026-12-27.md#acceptance-map-and-limits) | Account for both starts and missing placement or opening records. Connect a settlement, Talk, a quest site, combat or resource acquisition, supported actions and reward to a fresh-process restore of quest, standing and discovered world. Reconcile [IMP-003](../tasks/IMP-003.md) with the real lost salary reply, Check and Retry cases. Confirm committed results occur once. |

If a gap needs a run, use a fresh current-format character placed near the
relevant transition, with the ordinary action and actual owners. The
[weather save contract](../tasks/IMP-035.md) now requires current intervals.
Avoid relying on old saves, a full PH walkthrough or the legacy runner.
Resolve any failures and present the remaining evidence for user acceptance.
PH-25, comprehensive qualification, broad sweeps and Windows exports remain
deferred pending explicit user instruction and authorization.

[Wider Fast Travel](../tasks/IMP-059.md#m4-integrations) stays in M4,
including full progression, transport, banking, threats and related services.
[IMP-039](../tasks/IMP-039.md) is a natural first assignment in the
[first M4 wave](../PRE_IMPLEMENTATION_AUDIT_2.md#verified-implementation-order).

## Seasonal exterior art

The observations below describe the review baseline. See the subsequent
[implementation and focused evidence](M3-SEASONAL-EXTERIOR-2026-12-28.md)
for the connected follow-up. The review and acceptance scope is unchanged.

[Snowfall](../../../main_project/scripts/av/precipitation.gd) and
[seasonal skies](../../../main_project/scripts/av/classic_sky.gd) work
independently of ground imagery. [Generated terrain](../../../main_project/scripts/av/terrain_display.gd)
loads the host ground and nature archives. Its season callback tints trees
in fall and winter. [WORLD](../../../main_project/scripts/world/terrain_window.gd)
can refresh season-dependent decoration, but both [stock plant profiles](../../../main_project/content/geography/terrain.json)
remain eligible year-round.

[Classic location setup](../../../main_project/scripts/data/classic_locations.gd)
selects climate palettes. [Placed ground](../../../main_project/scripts/loc/location_assembly.gd)
and [nature](../../../main_project/scripts/loc/dungeon_traversal.gd) use
the declared archives. [PH](../../../main_project/content/scenarios/ph_geometry_layout.json)
uses ground 302 and nature 504 outside. No stock winter switch to 303 and
505 was found. In pinned DFU, `Terrain/TerrainMaterialProvider.cs`
(`GetClimateInfo`) selects winter terrain outside desert climates.
`Utility/ClimateSwaps.cs` (`GetNatureArchive`) selects winter nature for
temperate woodland, woodland hills, haunted woodlands and mountains.
This is seasonal art selection, independent of falling snow or accumulation.

[WORLD-010](../../design/systems/WORLD/WORLD-010.md) and
[WORLD-011](../../design/systems/WORLD/WORLD-011.md) belong to IMP-057.
[AV-001](../../design/systems/AV/AV-001.md) covers material variants in
IMP-024. No dedicated later assignment was found. A focused follow-up
before M3 sign-off is recommended, outside the current milestone checklist.
Cover wilderness, PH and towns across season changes, travel and reload.
Keep placements, collision and mod overrides intact. Compare a winter
woodland on a clear day with its summer appearance and a desert control.
