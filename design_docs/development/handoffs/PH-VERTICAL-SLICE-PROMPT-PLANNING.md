# Privateer’s Hold — completed vertical slice and prompt history

**Closed on 2026-12-22.** The user [accepted the playable vertical slice and lifted the PH hold](../evidence/PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md).
The December 20 assignments and prompt order below are historical. Do not
queue another PH assignment from this list. For any requested follow-up,
recheck the current repository and use [New Game with the created character](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md)
as the ordinary start. Explore, Survey and outfits are test fixtures.
PH-25 and exports still need separate authorization. M3 awaits user direction.

## Original planning instructions · December 20

I want to use this chat to prepare assignments for other agents working on
the **Explore Privateer's Hold** vertical slice in Daggerfall_GD. Work in
`C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.

## How to work with me

**If I only ask you to read this briefing, acknowledge it briefly, suggest
the next prompt and wait for my direction.** If I name a topic, prepare
that handoff right away. If I ask for “the next prompt”, check what has
landed and pick the highest useful unfinished item below. Explain the
choice briefly. My latest request takes priority over this suggested order.

By default your deliverable is a standalone Markdown prompt for a fresh
implementation chat. Keep planning work to source and documentation review,
writing the requested handoff and checking its references. Leave game code,
launches, verification runs, dispatching agents and Git commits for separate
instructions. A prompt being written or issued is never evidence of delivery.

## Where the slice stands

This is a **December 20, 2026 snapshot at `ae1d4b4`**. Recheck HEAD, local
changes, recent commits and the relevant execution records before writing
each prompt. Follow [AGENTS.md](../../../AGENTS.md). Use the
[PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#reviewable-work-packages)
for stable PH IDs and the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md)
for ownership. Several early proposals and prompts describe features that
later shipped. Prefer the current code, approved decisions and newer
evidence. Distinguish implemented, verified in focused cases, human-accepted
and still open.

The main loop is playable. The five blocks, ordinary and secret doors,
locks, picking, bashing, throne lift, climbing, melee, archery, flying
enemies, spellcasting, rat/bat diseases, progression, rest, automap,
inventory, equipment, lighting, audio and HUD all have implementations.
The current opening has 25 fixed and 17 random enemy positions. A final
whole-slice review remains open.

* [PH-21](../evidence/PH-21-CROSSING.md#delivered-boundary) added the real
  exit arch, wooded clearing, return near the arch, visit reset and settled
  indoor/outdoor native saves. Leaving makes a reset due. Only successful
  re-entry commits it. A failed crossing or load cannot reroll the visit.
  Preserve carried items, character progress, compatible map knowledge and
  notes. Reuse the [WORLD arrival interface](../../../main_project/scripts/world/ARRIVALS.md).
  A [headless journey](../evidence/PH-21-CROSSING.md#isolating-the-navigation-failures)
  passed 77 checks from the cave via the lift to the clearing and back
  **before** the special-loot changes. This establishes route connectivity
  on that build. It leaves optional branches and full integration open.
* [PH-14 / PH-27](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries)
  added all seven special families to dungeon piles and eligible enemies.
  They include 59 ingredients, 13 religious items including the working
  Holy Candle, 90 readable works with bookmarks, discovery maps with
  notebook entries, 20 recipe papers, 20 potion recipes and 36 regular
  magic item templates. The 23 artifact records are excluded. Inventory
  Use, Identify, held/used/strike effects, custody, persistence and reset
  have focused evidence. Preserve player-aware gear drops, paper-doll art
  and [direct loot equipment and refusals](../evidence/PH-LOOT-REFUSALS-2026-12-20.md).
  Both the [crossing](../evidence/PH-21-CROSSING.md#mod-review-and-corrective-work)
  and [special loot](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#mod-review-and-repairs)
  assignments included mod reviews and repairs.

## Recommended prompt order

These are candidates for future prompts. Choose a coherent scope for
the topic I request. Explain dependencies if splitting a larger feature.

### 1. Enemy selection, higher-level visits and rest encounters

This is the first recommendation at this revision. Check
[IMP-020](../tasks/IMP-020.md), [IMP-049](../tasks/IMP-049.md),
[population](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
and [rest](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters).
Higher-level returns already use the current character level for scaling
and loot quality, but reuse the opening roster. Preserve both classic
flag selection and opt-in alternate selection. Check higher-level caster
tiers as part of expanding the roster.

Compare the [active rest table](../../../main_project/content/time/rest.json)
with HumanStronghold in the pinned
[DFU RandomEncounters.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RandomEncounters.cs).
The 20 entries are weighted positions. Repetitions matter.

| Positions at the snapshot | Entries |
| --- | --- |
| 5 populated | Rat, Archer twice, Giant Bat, Orc Shaman |
| 7 more with [existing enemy definitions](../../../main_project/content/npc/stronghold.json) | Warrior three times, Rogue twice, Grizzly Bear, Nightblade |
| 8 needing additional enemy types | Spellsword twice, Centaur, Knight, Barbarian, Orc Warlord, Wraith, Vampire |

One practical first prompt is to qualify the existing four types through
actual rest and loiter, then cover missing species and higher-level
selection in dependency order. Verify the level windows, real enemy
capabilities, loot, placement, saved assignments and failed/successful
returns. Keep resting, fresh entry and re-entry distinct. Avoid silently
filling unsupported slots with substitutes.

### 2. Poisoned enemy weapons

The [enemy loot notes](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
flag a missing coating on the weapon itself. Trace DFU's 5% chance above
level 1 for qualifying human classes and Orc, outside the Shaman branch.
Check [RULE-016](../../design/systems/RULE/RULE-016.md), COMBAT-011 and
MAGIC-020. Distinguish a coating from the existing poison condition and
magic strikes. Follow the original weapon from generation through equip,
hit, exposure, consumption, looting, retry and restore. Prevent duplicate
doses and transfers to replacement weapons.

### 3. Quick use for magic items and potions

Inventory Use already works. The dedicated picker is a separate gap.
Compare [UI-014](../../design/systems/UI/UI-014.md), ITEM-017, MAGIC-014/016,
[existing powers](../evidence/PH-REGULAR-MAGIC-2026-12-20.md#ownership-and-deliberate-baselines)
and [DFU's use window](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallUseMagicItemWindow.cs).
Trace the binding, list, disclosure, selection, refusal, targeting and
dismissal. Route activation through the existing owners. Highlighting or
cancelling must spend nothing. Check a final dose and final paid use.

### 4. Portable lights and outdoor drops

These can be separate assignments.

* Extend the [Holy Candle implementation](../../../main_project/scripts/item/portable_light.gd)
  to ordinary torches, lanterns, oil and partial refuelling under
  [ITEM-018](../../design/systems/ITEM/ITEM-018.md). Check fuel, immersion,
  extinguishing, source changes, held effects and persistence.
* [Outdoor drops](../evidence/PH-21-CROSSING.md#evidence-boundaries)
  persist with creation times. Check [WORLD-007](../../design/systems/WORLD/WORLD-007.md)
  before specifying mod-adjustable game-time expiry. Protect in-use items,
  supported saves and transitions. Keep cleanup independent of dungeon
  reset and verify the approved time rule before choosing a deadline.

### 5. Performance, polish and optional scope

The [special-loot observations](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#determinism-and-cost)
give three leads. The headless room return had a worst frame near 854 ms.
One rendered inventory redraw took 53.4 ms with 25 carried entries and
56 controls. Item construction validation took 3.760 s at stock startup.
These are individual observations. Establish a comparable baseline before
optimizing and keep reset, redraw and startup measurements separate.
Some power, condition and fuel labels still need localization.

PH-26 is an optional, skippable tutorial covering the cave, door, modes,
map, rest, gear, lift and exit. Keep normal play available without it.
Leave full alchemy, player enchanting, services, creator-to-opening flow,
shipwreck and campaign, towns, travel and the wider world for their
own later work unless I select them. Keep PH-21 usable by future WORLD.

### 6. What still needs acceptance

* **PH-02** still needs route and collision coverage for all intended
  branches. **PH-20** needs a combined native continuation course across
  combat, enemies, loot, doors, lift, map, rest, effects and re-entry.
  Include failed loads and separate-process restores without replay.
* **PH-22/23** need human review of menus, controls, movement, climbing,
  combat feel, balance, AI, feedback, lighting, audio and the exterior.
  Apply **PH-24** mod and performance checks to each affected feature.
* **PH-25** is the separately authorized whole-dungeon checkpoint and
  human acceptance. Cover the cave, secret door, branches, throne, upper
  rooms, exit and return, plus exploration, combat, looting, rest, map,
  save failures, cold loads, defeat and recovery. Keep parent tasks and
  milestone decisions separate. This list grants no checkpoint permission.

## What each new handoff should contain

Use [prepare-increment-handoff](../../../.agents/skills/prepare-increment-handoff/SKILL.md).
See the [crossing prompt](PH-21-EXTERIOR-LANDING-EXIT-RETURN-AND-RESET-PROMPT.md)
and [special-loot prompt](PH-14-PH-27-SPECIAL-LOOT-AND-ITEM-USE-PROMPT.md)
for format. Check their assumptions against today's tree.

1. State the playable outcome, scope, exclusions and acceptance criteria.
   Link current PH and IMP records, approved decisions, contracts, delivered
   prerequisites, actual callers and pinned DFU sources. Flag remaining
   dependencies and distinguish optional work from required work.
2. Preserve domain ownership, stable IDs and supported SAVE boundaries.
   Specify each new record's purpose, consumers and release point. Keep
   current facts and genuinely unfinished work only. Leave reference
   material and classic data read-only.
3. For UI, require the AGENTS.md DFU trace before editing, localized text,
   stock rendered comparison, input, focus, cues and timing. Keep
   enhancements opt-in and document deliberate differences.
4. Factor in performance before editing. Name frequency, idle work, scale,
   one cost and a behavior to protect. Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
   for relevant paths. Provide a compatible baseline or a measurement plan
   with exact command, run root, mode, workload, cache and capture options.
   For architectural changes compare designs and a representative growth case.
5. Verify command names and selectors against current launchers. Require
   small setup and owner checks first, then affected real gameplay,
   rejection, retry and restore cases with disposable storage. Distinguish
   controlled fixtures from real providers. Use independent headless and
   rendered evidence as applicable. Reuse unaffected results with their limits.
6. **Finish each implementation with a [mod support review](../../../.agents/skills/review-mod-support/SKILL.md).**
   Test replaceable defaults through real consumers, including installed
   mods, loose overrides, validation, failure recovery and persistence as
   relevant. Fix in-scope findings and repeat affected checks. Document
   evidence, remaining issues, a short human route and cleanup of the
   task's own output roots. Leave changes uncommitted.
7. PH-25, comprehensive qualification, broad sweeps and Windows debug or
   release exports stay deferred until I explicitly authorize the specific
   scope. A handoff or a mod review grants no such authorization.

Save each requested prompt under `design_docs/development/handoffs/`.
Check its links and instructions. Return a link, a short scope summary
and a copyable message with the actual filename substituted below.

```text
Read `design_docs/development/handoffs/<filename>.md` and carry out the assignment in full.
```
