**2026-12-28 · [M3 playtesting and fixes](MILESTONES.md#m3).**
The user [accepted the seasonal exterior follow-up](evidence/M3-SEASONAL-EXTERIOR-2026-12-28.md#user-acceptance).
Hold M3 sign-off and the start of M4 until the user confirms satisfaction
with M3 and directs progression.

**2026-12-22 · M3 order approved.** The user moved the World Map and
playable Fast Travel into M3. Follow the [five-step sequence](#m3-world-and-travel)
before continuing the wider quest and opening work.

**2026-12-22 · M2 complete.** Following [Privateer's Hold acceptance](evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md),
the user [confirmed IMP-024 and M2 as verified and complete](evidence/M2-ACCEPTANCE-2026-12-22.md).
M2 requires no further work on the old runner.

**2026-12-22 · IMP-025 complete.** The user accepted [Increment 3 and IMP-025](tasks/IMP-025.md)
following [Increment 1](evidence/IMP-025-1-ORIGIN-2026-12-22.md) and
[Increment 2](evidence/IMP-025-2-RESIDENCY-2026-12-22.md).
The [acceptance record](evidence/IMP-025-3-BOUNDS-2026-12-22.md#parent-acceptance-coverage)
identifies the remaining integrations for M3. M3 remains open.
Earlier pending statuses reflect the scope at the time.

**Climbing handoff prepared, 2026-12-03:** The user selects bounded PH-28 /
IMP-040 C1 advanced-style climbing and rappelling, including project-specific
connected-wall and pillar traversal. See the [implementation prompt](handoffs/IMP-040-C1-ADVANCED-CLIMBING-PROMPT.md).
This brings the chosen contribution forward from the full M4 package without
starting implementation or changing the full task's dependency/acceptance gates.

**2026-12-03.** The user [accepted P5 and closed the Persistent Playable Build Plan](evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md)
and requested a [Privateer's Hold review](PRIVATEERS_HOLD_RECREATION_REVIEW.md)
before further milestone progression.

**P3 user-accepted / P4 handoff prepared, 2026-12-02:** The user accepts delivered P3 and its subsequent lifetime simplifications. See [acceptance](evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). P4 extends the same ordinary encounter through defeat, corpse retrieval and persisted ITEM custody, using current state and temporary unfinished work only. Preparation starts no implementation, new chat/agent or runtime checks. P4/P5, M3 and IMP-024/M2 joint gates remain open; comprehensive checks and exports await explicit scope authorization. Older pending-acceptance and history/compatibility wording records its original version.

# RPG development roadmap

The proposed build order targets Godot 4.7.2. Gameplay authority comes from the [approved feature specifications](../design/GAMEPLAY_DECISIONS.md). Architecture approval and engineering readiness are tracked in the [architecture register](../analysis/architecture/ARCHITECTURAL_DECISIONS.md) and [implementation readiness](IMPLEMENTATION_READINESS.md). The [dependency ledger](../analysis/04_DETAILED_DEPENDENCIES.md) supplies runtime context from the static DFU analysis.

| Order | Milestone | Demonstration |
| --- | --- | --- |
| 1 | [M1 foundation](MILESTONES.md#m1) | Start through setup with validated content, recover from invalid inputs, and reproduce a fixture failure. |
| 2 | [M2 playable room](MILESTONES.md#m2) · [Complete](evidence/M2-ACCEPTANCE-2026-12-22.md) | Enter a small test encounter through the normal session and placement seams, move, fight, loot, save and reload. |
| 3 | [M3 new character, world travel and quest](MILESTONES.md#m3) | Create a character, finish the opening, explore settlements and dungeons, walk and use the World Map to Fast Travel, complete a quest and resume from a save. |
| 4 | [M4 wider loops](MILESTONES.md#m4) | Extend travel with transport, banking, encounters and services. Exercise progression, rest, traversal, magic crafting, trade and law. |
| 5 | [M5 extensibility](MILESTONES.md#m5) | Exercise permitted mod execution, extension compatibility and authoring workflows in an exported candidate. |

## Critical path

All 12 architecture policies are approved. [M1](evidence/M1-ACCEPTANCE-FOLLOWUP-91f6898-2026-11-22.md)
and [M2](evidence/M2-ACCEPTANCE-2026-12-22.md) are accepted. The [playable plan](PERSISTENT_PLAYABLE_BUILD_PLAN.md)
connected entry, movement, combat, loot, audio and native continuation.
New Game now starts the player's created character in Privateer's Hold.

The user accepted [IMP-025](tasks/IMP-025.md) and all of [IMP-057](tasks/IMP-057.md),
including [terrain publication](evidence/IMP-057-3-PUBLICATION-2026-12-22.md).

## M3 world and travel

Follow the [M3 delivery plan](M3_WORLD_LOCATIONS_AND_TRAVEL.md) in this order.

1. The user accepted [IMP-026 Increment 1](evidence/IMP-026-1-DISCOVERY-2026-12-22.md) on 2026-12-22. Discovery facts now connect to gameplay and native saves.
2. The user accepted [playable world locations](evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance) on 2026-12-23. Settlements, building interiors and dungeon entrances connect to the walkable exterior.
3. The user accepted [IMP-026 Increment 2](evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance) on 2026-12-23, including regional search and TIME-012 destination selection.
4. The user accepted [IMP-059 Fast Travel for M3](evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance) on 2026-12-23, including quotes, fares, elapsed consequences, interruption, arrival and native continuation.
5. The user accepted [IMP-027 Increment 1, outdoor civilians](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance) on 2026-12-23. On 2026-12-24 the user accepted [Increment 2, placed people and services](evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance), then [Increment 3, names and property, and IMP-027 as a whole](evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance).
6. The user accepted [IMP-026 Increment 3, notes and teleporter markers](evidence/IMP-026-3-NOTES-2026-12-24.md#user-acceptance) on 2026-12-24.
7. The user accepted [Increment 4, world persistence, and IMP-026 as a whole](evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance) on 2026-12-24 through `2eeae8da`.

The user accepted [IMP-028 Increment 4 and parent](evidence/IMP-028-4-QUEST-2026-12-24.md#user-acceptance)
on 2026-12-24 through `a3c543cf`, clearing the remaining prerequisite for
[quest resource binding](tasks/IMP-029.md). The user accepted
[IMP-029 Increment 1, sites and markers](evidence/IMP-029-1-SITES-2026-12-24.md#user-acceptance)
through `aefd4d49` and [Increment 2, resources and owners](evidence/IMP-029-2-RESOURCES-2026-12-24.md#user-acceptance)
through `bf9e5ffd` on the same day. On 2026-12-25 the user accepted
[Increment 3, death and cleanup, and parent IMP-029](evidence/IMP-029-3-DEATH-2026-12-24.md#user-acceptance)
through `8370db61` and [IMP-032 Increment 1, identity and standing](evidence/IMP-032-1-STANDING-2026-12-25.md#user-acceptance)
through `ab3fc2b7`. The user also accepted [Increment 2, membership](evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#user-acceptance)
through `16563406` that day. On 2026-12-26 the user accepted
[Increment 3 and parent IMP-032](evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
through `7eeaff85` and [IMP-030 Increment 1, context](evidence/IMP-030-1-CONTEXT-2026-12-26.md#user-acceptance)
through `08052584`. The user accepted [Increment 2, text and choices](evidence/IMP-030-2-TEXT-2026-12-26.md#user-acceptance)
through `b4400318` and [Increment 3, offers and authored dialogue](evidence/IMP-030-3-OFFERS-2026-12-26.md#user-acceptance)
through `87c46474` that day. The user accepted [Increment 4 and parent IMP-030](evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance)
through `378836e2` on December 26. The user accepted
[IMP-062 Increment 1, relationships and propagation](evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#user-acceptance)
through `83d8b304` and [Increment 2, political updates](evidence/IMP-062-2-POLITICS-2026-12-26.md#user-acceptance)
through `36366e4a` that day. The user accepted [Increment 3 and parent IMP-062](evidence/IMP-062-3-REGIONS-2026-12-26.md#user-acceptance)
through `5bc50efe` on December 26. The user accepted [IMP-037 Increment 1, initial state](evidence/IMP-037-1-ACCOUNTS-2026-12-26.md#user-acceptance)
through `c1bafe1c` and [Increment 2, merchant access and stock](evidence/IMP-037-2-MERCHANTS-2026-12-26.md#user-acceptance)
through `387c11a0` that day. The user accepted [Increment 3, quotes](evidence/IMP-037-3-QUOTES-2026-12-27.md#user-acceptance)
through `e2f0fb19` on December 27 and [Increment 4, settlement, and parent IMP-037](evidence/IMP-037-4-SETTLEMENT-2026-12-27.md#user-acceptance)
through `b1376b30` that day. The user accepted [IMP-031 Increment 1, guild offers](evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#user-acceptance)
through `bf64aff9` on December 27 and [Increment 2, rewards](evidence/IMP-031-2-REWARDS-2026-12-27.md#user-acceptance)
through `b5dbaced` that day. The user accepted [Increment 3, cross-owner actions, and parent IMP-031](evidence/IMP-031-3-ACTIONS-2026-12-27.md#user-acceptance)
through `d75cd726` on December 27. The user accepted [IMP-038 Increment 1, payloads](evidence/IMP-038-1-PAYLOADS-2026-12-27.md#user-acceptance)
through `326fe0e6` and [Increment 2, references](evidence/IMP-038-2-REFERENCES-2026-12-27.md#user-acceptance)
through `e24dcac2` that day. The user accepted
[Increment 3, recovery and UI, and parent IMP-038](evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)
through `426e6c3b` on December 27. Unsupported custody and unsafe interactions
remain blocked. The user accepted [IMP-036 Increment 1, both starting locations](evidence/IMP-036-1-STARTS-2026-12-27.md#user-acceptance)
through `c9161ecf` and [Increment 2 and parent IMP-036](evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance)
through `2335bf4c` that day. Both fresh starts now run the
[opening quests](handoffs/IMP-036-INCREMENT-2-PROMPT.md) before releasing
control. M3 remains open.
On December 28 the user [accepted IMP-033](evidence/IMP-033-DELIVERY-2026-12-28.md#user-acceptance)
through `0ecff3dd` and [IMP-058](evidence/IMP-058-DELIVERY-2026-12-28.md#user-acceptance)
through `c83a6181`. The user also [accepted IMP-034](evidence/IMP-034-WORK-2026-12-28.md#user-acceptance)
through `d2ae6b80` and [accepted IMP-035](evidence/IMP-035-WORK-2026-12-28.md#user-acceptance)
through `78e94440`. All 18 assignments are accepted for M3. See the
[M3 readiness review](evidence/M3-READINESS-REVIEW-2026-12-28.md) for evidence and gaps against the
[joint milestone checks](MILESTONES.md#m3). M3 remains open.
[M4](MILESTONES.md#m4) retains the wider
travel integrations. CORE-009 and DEV-007 retain their existing deferrals.
Comprehensive checkpoints and Windows exports require explicit authorization.

## Conditional concurrency

- Once identity and fixture inputs settle, assign format decoding, localization and media to separate owners. Integrate them at resolved content publication.
- After session/input contracts settle, develop isolated input, actor rules, inventory rules and representative geometry fixtures concurrently. Combat integration waits on all applicable providers.
- Once save envelope and snapshot contracts settle, exercise publication/recovery with synthetic owner snapshots while gameplay owners implement their real projections.
- Once time, identity and operation contracts settle, work concurrently on quest parsing, dialogue projections, faction rules and world assembly with fixtures. Integrate each declared provider before enabling the corresponding verb.
- After feature-owner outcomes stabilize, authoring and inspection tools can reuse the same loaders and validators. Executable mod activation needs its own exported feasibility gate before dependent extension work.

The [task graph](DEPENDENCY_GRAPH.md) defines implementation precedence. The [second pre-implementation audit](PRE_IMPLEMENTATION_AUDIT_2.md) confirms the revised planning status and implementation order. Implementation requires explicit authorization and delivered prerequisites.
