# M3 playable locations, World Map and Fast Travel

**2026-12-24 · [IMP-026 Increment 4 and IMP-026 accepted](evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance) through `2eeae8da`.**
Gothway Garden now joins occupied-room notes, the parent map and exterior
drops across native saves. Missing map-only records can remain inactive.
Live quest marks, [IMP-038](tasks/IMP-038.md) and M3 remain open.

**2026-12-24 · [IMP-026 Increment 3 accepted](evidence/IMP-026-3-NOTES-2026-12-24.md#user-acceptance) at `cf7b9993`.**
The Gothway Garden and Burgley shops exercise placed notes. Castle
Masterwing exercises committed teleportation, on-demand connections,
forgetting and relearning. The [Increment 4 prompt](handoffs/IMP-026-INCREMENT-4-PROMPT.md)
connects these saves with world knowledge, changes of residency and
dropped possessions.

**2026-12-24 · [IMP-026 Increment 3 prompt prepared](handoffs/IMP-026-INCREMENT-3-PROMPT.md).**
Use the occupied shops and Castle Masterwing to check note editing,
successful teleportation, disclosure and retention through normal play.

**2026-12-24 · [IMP-027 accepted through names and property](#names-and-property).**
The first five assignments below have user acceptance in their stated scopes.

**2026-12-23 · [Outdoor civilians accepted](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance).**

**2026-12-23 · [Fast Travel accepted for M3](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance).**
The paid walk from Gothway Garden to Burgley and free camp return include
native continuation, an accessible market and the M3 environment and
progression contributions. Later service, quest and M4 checks remain open.

**2026-12-23 · [Local maps and World Map selection accepted](evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance).**
The [M3 Fast Travel prompt](handoffs/IMP-059-FAST-TRAVEL-PROMPT.md) takes
the selected destination through a playable trip and native continuation.

**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
The generated dungeon work now includes conditional action chains,
exceptional-axis handling, additional creature strikes and a saved
Seducer transformation. The same parent gates and review limits apply.

**User direction, 2026-12-22.** Bring the World Map and usable Fast Travel
into [M3](MILESTONES.md#m3) before civilian and service population. These
are delivery and acceptance changes. The approved
[gameplay rules](../design/GAMEPLAY_DECISIONS.md), [architecture](../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and feature owners still apply. M3 is open. This plan starts no implementation.

## Delivery order

| Order | Assignment | Required result before moving on |
| --- | --- | --- |
| 1 | [IMP-026 Increment 1](handoffs/IMP-026-INCREMENT-1-PROMPT.md) · [Accepted](evidence/IMP-026-1-DISCOVERY-2026-12-22.md) | The player's discoveries drive ordinary map items, Status, inspection, local exploration and native continuation. |
| 2 | [Playable world locations](#playable-world-locations) · [Accepted](evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance) | Walk from the PH exterior to a real settlement, enter and leave a building, and reach a working dungeon entrance through the same world. |
| 3 | [Local maps and World Map](#local-maps-and-world-map) · [Accepted](evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance) | IMP-026 Increment 2 and the destination selection part of IMP-059 Increment 1 let the player browse regions and select a known site. |
| 4 | [Fast Travel](#fast-travel) · [Accepted for M3](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance) | The quote in IMP-059 Increment 1 and M3 portions of Increments 2 and 3 cover confirmation, elapsed time and costs, playable arrival and reload. |
| 5 | [IMP-027](tasks/IMP-027.md) · [Accepted](#names-and-property) | [Outdoor civilians](#outdoor-civilians), [placed people and services](#placed-people-and-services), names and property share the locations reached on foot and by Fast Travel. |
| 6 | [IMP-026 Increment 3](evidence/IMP-026-3-NOTES-2026-12-24.md#user-acceptance) · accepted | Occupied buildings and generated dungeons retain scoped notes and learned teleporter connections. |
| 7 | [IMP-026 Increment 4 and parent](evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance) · accepted | World knowledge and dropped items survive changes of residency and native restore under their owner rules. |

On 2026-12-22 the user accepted discovery facts at `2ac8d03` following
[IMP-025](tasks/IMP-025.md) and [IMP-057](tasks/IMP-057.md). The accepted
[PH crossing](evidence/IMP-057-3-PUBLICATION-2026-12-22.md#acceptance-evidence)
proves terrain traversal and restore. The [two-town package](../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#town-footprints)
exercises installed content on that host. Walking and [travel by map](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#try-the-trip)
now reach the same stock streets.

Each step uses the same created character, stable sites, live owner state
and ordinary controls. Split the work into focused increments as necessary.
Keep the end-to-end result as the gate. Follow the [scoped prerequisites](DEPENDENCY_GRAPH.md#m3-delivery-order)
before dispatch. Supporting work can proceed alongside the selected sequence.

## Playable world locations

The [assignment](handoffs/M3-PLAYABLE-WORLD-LOCATIONS-PROMPT.md) now has a
[connected Gothway Garden route and focused checks](evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md).
The [automatic location follow-up](evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md)
extends that route to classic sites by map pixel. Individual building
bindings and room data are derived on demand. The [dungeon follow-up](evidence/M3-AUTOMATIC-DUNGEONS-2026-12-23.md)
extends ordinary crossing and restore to source-derived dungeon visits.
The [mechanics follow-up](evidence/M3-DUNGEON-MECHANICS-2026-12-23.md)
adds occurrence-based actions, traps, teleporters and additional enemies.
It includes a narrow story flag writer for original actions. General quest
execution stays with IMP-028.
Unresolved bindings, unsupported gameplay and atlas verification remain open.
WORLD coordinates activation with DATA, LOC, MOVE,
CORE and SAVE. Build on [classic inputs](tasks/IMP-010.md),
[location assembly](tasks/IMP-013.md), [dungeons](tasks/IMP-061.md),
[residency](tasks/IMP-025.md), [terrain](tasks/IMP-057.md) and
[native session entry](tasks/IMP-023.md). Keep their accepted scopes intact.

- Resolve classic settlements, buildings, interiors and dungeon entrances
  from published geography, layouts and placement records at their actual
  coordinates. Support ordinary travel beyond the bounded PH host. Keep
  site, layout, placement, building, door and marker identities distinct,
  including multiple sites per pixel. Support authored replacements and
  additions through the same path. Keep the test towns out of stock data.
- Start with a reachable stock settlement and dungeon pair connected to
  PH. Choose and record the actual sites, path, blocks, access conditions
  and arrival markers from validated inputs. PH can supply the dungeon
  endpoint. Prove a real intercell route for travel. Extend normal location
  loading so adding a supported location needs no special-case code.
  Record any remaining coverage limits and unavailable destinations.
- Walk through streamed terrain into the settlement, inspect a door, enter
  an accessible building, leave by its matched exit and cross a working
  dungeon entrance in both directions. Verify collision, support, gates,
  interaction, local exploration and discovery on actual committed entry.
  Unload, revisit and cold-load supported exterior and interior saves.
  Preserve the source or enter covered recovery on failure. Respect
  [WORLD-006](../design/systems/WORLD/WORLD-006.md),
  [LOC-004](../design/systems/LOC/LOC-004.md) and
  [MOVE-026](../design/systems/MOVE/MOVE-026.md) readiness. Keep required
  actors, triggers or bindings that lack providers explicitly unavailable.
  Choose a route that can actually be used before general population.
  Use the same activation, doorway and placement path with test hooks off.

## Local maps and World Map

The [joint implementation evidence](evidence/IMP-026-2-MAPS-2026-12-23.md) covers earned signs,
personal labels, local and regional maps, exact choice and cold continuation.
See [controls and customization](../../main_project/content/geography/MAPS.md).
The [prompt](handoffs/IMP-026-INCREMENT-2-PROMPT.md) records the assigned
boundary. The later DFU naming clarification controls the stock seed example.

[IMP-026 Increment 2](tasks/IMP-026.md#approved-discovery-increments)
owns local geometry, names, labels and [UI-019](../design/systems/UI/UI-019.md)
map interaction. Under [amended WORLD-016-D01](../design/systems/WORLD/WORLD-016.md#confirmed-requirements)
both stock town views omit separate road tint. The optional ground layer
stays below the authorized structure raster. Integrate [TIME-012](../design/systems/TIME/TIME-012.md)
from [IMP-059](tasks/IMP-059.md#approved-travel-increments) here. The first
World Map must open from outdoor gameplay on the full overview under
[UI-019-D04](../design/systems/UI/UI-019.md#confirmed-requirements), show regional views,
support region changes, browsing, type filters, region-scoped localized
search and deliberate destination selection. Keep same-name and same-pixel
sites distinct. Preserve approved local and dungeon map behavior.

Use WORLD's effective discovery precision. Hide undisclosed sites and
limit partial clues to their authorized information. Exact selection passes
the stable site ID to the trip setup. Known places can still be temporarily
unavailable. Give a safe reason where appropriate. Browsing, filtering,
previewing and dismissal cannot grant discovery, advance time, spend money,
move the player or confirm travel. Recheck expiring grants. Connect journal
shortcuts through [the journal owner](tasks/IMP-030.md). Under
[UI-019-D03](../design/systems/UI/UI-019.md#confirmed-requirements),
ordinary indoor travel requests keep the current view and give one
localized notice. A mod can allow inspection indoors. Reuse this selection path in step 4.

## Fast Travel

[IMP-059](tasks/IMP-059.md) delivers a usable stock trip between supported
locations before IMP-027. The first acceptance case is an overland trip on
foot between distinct cells, including a return trip. Choose a verified
pair with eligible exact destinations. Exercise a valid camp option and
a paid inn option under the approved rules. This sets a minimum example,
leaving supported destinations data-driven. A debug teleport or travel
preview cannot satisfy this gate.

1. **Quote and confirm.** Use the actual committed origin, selected site,
   route options, terrain, climate, transport and entitlements. Apply
   [TIME-013](../design/systems/TIME/TIME-013.md) to one deterministic
   timeline and [TIME-014](../design/systems/TIME/TIME-014.md) to duration,
   charges, warnings and departure eligibility. Under the [AH amendment](handoffs/M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#ah-fast-travel-quote-and-blackout),
   [UI-020](../design/systems/UI/UI-020.md) shows carried gold, total fare and
   rounded days. Keep exact details opt-in. After confirmation and initial
   checks, count down days on the quote before committing travel.
   Revalidate the quote, disclosure, tender, risks and placement prerequisites.
   Decline, stale terms and insufficient funds preserve position, time
   and money. Require renewed consent for material changes.
2. **Depart and advance.** TIME coordinates [TIME-015](../design/systems/TIME/TIME-015.md)
   with [IMP-014](tasks/IMP-014.md). ECON settles the agreed fare once
   using real [ITEM tender](ITEM_CAPACITY_TENDER_CONTRACT.md) and
   [carried gold](evidence/PH-14-G1-2026-12-05.md). Apply only actual elapsed
   consequences through the chronological owners, including active conditions,
   exposure and supported deadlines. Loading consumes no game time. Stock
   travel skips ordinary ambient encounter catch-up. An interruption stops
   the timeline, preserves costs and elapsed effects, and uses the reached
   route context for safe placement or the appropriate owner handoff.
3. **Arrive and resume.** Prepare the destination under plain black CORE cover.
   Keep progress text opt-in and recovery visible. Use
   [WORLD-003](../design/systems/WORLD/WORLD-003.md) and
   [MOVE-027](../design/systems/MOVE/MOVE-027.md) for eligible markers,
   collision, validated pose and ordered backups. Publish committed
   geography, weather, light, discovery and arrival effects before returning
   control. Apply only eligible cautious recovery and one applicable
   [skill checkpoint](SKILL_ADVANCEMENT_CONTRACT.md) on successful living
   arrival. A late failure retains settled consequences. Retry only
   outstanding work. No duplicate fare, time, recovery or arrival.
4. **Continue from a save.** Use settled native saves by default. Load in a
   fresh process and compare site, pose, discovery, clock, effects, custody
   and funds. Keep unsafe saves gated. Retain only genuinely unfinished
   work at supported recovery boundaries under the [lifetime policy](STATE_LIFETIME_POLICY.md).
   Restoring or redrawing UI cannot initiate or replay a trip.

### Providers and later work

Bring forward the required [IMP-035](tasks/IMP-035.md) climate, sunlight
and destination presentation and the [IMP-039](tasks/IMP-039.md) travel
dialog, recovery and checkpoint calls with this route. Use the actual
owner interfaces and preserve character restrictions. Enable only options
with all required providers. Surface unsupported alternatives honestly.
The land fare uses carried coin. Virtual inn pricing creates no booking.
Avoid a dependency on merchant population, full [IMP-037](tasks/IMP-037.md)
or banking and never construct a separate travel wallet or clock.

The remaining [M3 requirements](MILESTONES.md#m3) include quest, opening
and restore integration. Revisit the populated route with the
[quest/world bundle](tasks/IMP-038.md). Check
service identity, timed quest consequences, rewards, persistence and
the [opening](tasks/IMP-036.md). Keep the original walking route playable.

[M4](MILESTONES.md#m4) closes remaining IMP-059 integrations with full
progression and rest, transport and ship origins, banking and credit,
encounter policies, legal consequences and specialized ECON-018 services.
Verify each with its real provider before closing that scope. Retain the
full provider requirements for [IMP-051](tasks/IMP-051.md).

## Outdoor civilians

**2026-12-23 · [Increment 1 accepted](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance).**
The ordinary street owner now serves the walk into Gothway Garden, occupied
building returns, the paid trip to Burgley, cold continuation and return
by daylight or after dark. See the [short route](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#try-the-streets)
and [installed package](../../main_project/content/geography/MAPS.md#outdoor-civilian-package).
Conversation and committed civilian outcomes have checked boundaries
with controlled providers. The later live integrations remain open.

The [Increment 1 assignment](handoffs/IMP-027-INCREMENT-1-PROMPT.md)
covers NPC-001 through NPC-003 on real settlement streets. Approach the
same town on foot and by daylight Fast Travel, meet pedestrians, return
from a building and reload. Check quiet streets after dark, visit
vacancies and actor identity across scene reuse. Keep the later service
and quest travel checks open.

## Placed people and services

**2026-12-24 · [Increment 2 accepted](evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance) at `cc214a2b`.**

[Implementation evidence and the player route](evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md)
cover Gothway Garden, the generated market and an installed independent
provider at a Burgley inn. The [native record](SAVE_NATIVE_OWNER_CONTRACT.md#placed-people)
keeps staff assignments separate from [outdoor civilians](#outdoor-civilians).
[The package example](../../main_project/content/geography/MAPS.md#placed-people-package)
shows how to move, dress, name and authorize providers. Pending services
explain their status without granting a transaction.

The [Increment 2 assignment](handoffs/IMP-027-INCREMENT-2-PROMPT.md)
connects NPC-004 and LOC-007 to real buildings. Check the same clerk and
establishment after a return trip and an indoor load. Reevaluate individual
presence and current service access separately. A change of staff must
preserve establishment obligations and invalidate the previous interaction.
Live quests, conversation, trade and world restore follow with IMP-029,
IMP-030, IMP-037 and IMP-038.

## Names and property

**2026-12-24 · [Increment 3 and IMP-027 accepted](evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance) at `7a6a51b2`.**

The [Increment 3 assignment](handoffs/IMP-027-INCREMENT-3-PROMPT.md)
connects DATA-017 to the existing name consumers and LOC-008 to actual
furniture in the occupied rooms. Check retained names and distinct
fixtures across a return trip and native load. Resolve the exact reading,
stock or storage context before asking its owner for access. Later trade,
law and property acquisition still need their live owners. See the
[implementation, route and mod review](evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md).

## Evidence for each assignment

Use [AGENTS.md](../../AGENTS.md) and the existing [profiling guidance](PERFORMANCE_ENGINEERING.md#local-profiling).
Keep ordinary New Game and Load Game connected. For targeted checks use
owner-prepared starts beside the boundary, door or destination, or a
compatible outside save. Avoid replaying PH or character creation to reach
a single assertion. Start with setup, rejection and retry cases, then use
focused independent headless and rendered checks and separate-process
restore where affected. Match stock UI to pinned DFU. Measure streaming,
search and route work against representative content and preserve valid
evidence. Record supported sites and limits. Finish each implementation
with a [mod support review](../../.agents/skills/review-mod-support/SKILL.md),
including real installed and loose overrides, invalid data, in-scope
repairs and affected rechecks. Comprehensive verification and Windows
exports await explicit user instruction and authorization.
