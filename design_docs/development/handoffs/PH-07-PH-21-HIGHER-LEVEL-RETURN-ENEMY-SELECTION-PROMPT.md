# PH-07 / PH-21 — Higher-level enemies on return to Privateer's Hold

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement level-aware selection for all 17 dry random markers on a new
visit through the real exit arch. Deliver both the default classic mode
and opt-in Alternate Random Enemy Selection. Finish with a mod support
review, in-scope fixes and focused retesting.**

A player who earns levels inside the dungeon keeps the current encounters.
After walking out to the clearing and back, they meet a fresh population
appropriate to their level. The 25 fixed markers keep their authored types.
Changing the option never replaces a living enemy, revives a corpse or
spends a roll. Loading a settled visit preserves its assignments.

## Starting point and authority

* Follow [AGENTS.md](../../../AGENTS.md), including timing, Git, read-only
  sources, Default UI fidelity and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared at `72a9069`. Recheck HEAD, worktree, callers, actual inputs and
  newer evidence first. Preserve user changes, saves and active mods.
  Take the section 4 baseline **before editing**.
* Start with [IMP-020](../tasks/IMP-020.md), the bounded crossing in
  [IMP-025](../tasks/IMP-025.md), [PH-07/08](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#population-and-combat),
  [PH-21/24](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance)
  and [dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  Apply [LOC-013-D01–04](../../design/systems/LOC/LOC-013.md),
  [NPC-005](../../design/systems/NPC/NPC-005.md), NPC-007, RULE-002/003/019,
  [approved decisions](../../design/GAMEPLAY_DECISIONS.md) including
  PROJECT-DATA-D01 and [approved GADs](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
  Follow [IMP-061](../tasks/IMP-061.md) for layout, [IMP-023](../tasks/IMP-023.md)
  for restore, [IMP-039](../tasks/IMP-039.md) for progression and
  [IMP-041](../tasks/IMP-041.md) for caster integration.
* [Opening assignments](../DUNGEON_POPULATION_CONTRACT.md#opening-assignments-2026-12-19)
  and [the setting](../evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md)
  cover both level-one policies. [PH-21](../evidence/PH-21-CROSSING.md#delivered-boundary)
  already captures the new level for construction and loot. WORLD's
  `_select` still reads the same opening candidates at every level.
  The [completed ambient roster](../evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#integration)
  supplies all 15 types and 20 positions. Reuse those actors. Their rest
  checks leave marker placement, selection and higher-level returns open.
  These records establish focused delivery. Human and parent acceptance remain open.

## 1. Verify the two selection rules

Trace the pinned [DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
through `Internal/DaggerfallDungeon.cs` (variance and power),
`Utility/RDBLayout.cs` (AddRandomEnemies, AddRandomRDBEnemyClassic,
ChooseRandomEnemyType and AddRandomRDBEnemy), `API/DFRandom.cs` and
`Utility/RandomEncounters.cs`. Confirm the [42 source positions](../evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md#how-the-42-positions-were-checked)
against effective MAPS.BSA and BLOCKS.BSA. Record source identities,
licensing, corrections and project differences. Keep classic assets external.

Use the following **zero-based** HumanStronghold table (type 2). Cross-check
[rest.json](../../../main_project/content/time/rest.json) for the stock IDs.
Preserve duplicate positions as weights. Keep marker policy and overrides
independent of [rest and loiter](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters).

| Columns | In source order |
| --- | --- |
| 0–4 | Warrior, Rogue, Rat, Grizzly Bear, Archer |
| 5–9 | Nightblade, Giant Bat, Spellsword, Centaur, Knight |
| 10–14 | Warrior, Rogue, Barbarian, Orc Warlord, Archer |
| 15–19 | Wraith, Spellsword, Orc Shaman, Warrior, Vampire |

Let L be the player level captured once for the authorized new visit.
All endpoints below are inclusive.

**Classic, setting off.** MAPDITEM.017 directory key 50049 resolves to
dungeon header LocationId **50050**. Check `scripts/data/layout_placements.gd`.
Bind the verified dungeon seed through guarded, replaceable DATA.
DFU starts the same local sequence per block. Use
`scripts/rule/classic_random.gd` in slot order 0–255 including unused zero.
For each slot draw r in 1–100, then draw one column in the resulting range.

1. If r > 95 and L ≤ 5 use [0, L+2]. Otherwise if r > 80 use [0, L+1].
   Otherwise use [L−3, L+3].
2. If the lower bound is negative replace **both** bounds with [0, 5].
   Otherwise if the upper bound exceeds 19 use [14, 19]. Keep 19 itself.
   At L6, r=96 gives [0, 7]. Ambient `scripts/rule/dungeon_encounter.gd`
   gives the whole table here. Keep that behavior separate.
3. Read the resulting slot directly by 199/15 flag. Equal flags across
   blocks agree. Stock flags 1–6 occur 3, 3, 1, 5, 3, 2 times and cost
   **zero session draws for type selection**. Preserve the zero-flag fallback
   (one bounded `npc-population` index in 1–6). Identical classic inputs
   can repeat types on later visits with fresh actors and possessions.

**Alternate, setting on.** Compute B = truncate(20 × clamp(L / 20, 0, 1))
using real division. Pick uniformly by position from
[max(0, B−4), min(19, B+4)]. B reaches 20. Ignore flags, including zero.
Make exactly one bounded logical `npc-population` draw per random source
in canonical placement/record order, **17 additional draws** on stock PH.
Use the existing session stream at its current position. Preserve the
project's deliberate difference from Unity's tick seed and random sequence.

Use these source-derived checks to catch boundary and indexing mistakes.
Independently reproduce them in tests. The middle column lists table
positions for flags 1–6 in order. Level two alone cannot prove classic scaling.

| L | Classic columns | Alternate window |
| --- | --- | --- |
| 1 | 1, 2, 1, 4, 2, 3 | 0–5 |
| 2 | 1, 2, 1, 4, 2, 3 | 0–6 |
| 5 | 5, 5, 8, 3, 5, 3 | 1–9 |
| 6 | 6, 6, 9, 4, 6, 4 | 2–10 |
| 16 | 16, 14, 19, 14, 16, 14 | 12–19 |
| 17 | 15, 11, 15, 18, 16, 17 | 13–19 |
| 19 | 15, 16, 15, 18, 16, 17 | 15–19 |
| 20+ | 15, 16, 15, 18, 16, 17 | 16–19 |

## 2. Connect DATA, placement and actual residents

Paths starting with `scripts/` or `tests/` are under `main_project/`.

* Extend [ground-melee-baseline](../../../main_project/content/npc/caster_population.json)
  via `scripts/data/enemy_archetypes.gd` and `scripts/data/dungeon_population.gd`.
  Compare an explicit ordered profile with published level bands. Choose
  the smallest validated representation that preserves weights, supports
  replacements and resolves both modes. Avoid hardcoded PH branches,
  per-marker archive reads and per-level copies of actor definitions.
  Preserve [v1 patches](../../../main_project/content/npc/README.md),
  including unique weighted pools, mapped or correlated flags, inferred
  correlation, switchable profiles and explicit clearing. A legacy
  selection override must remain effective above L1. Document precedence
  when replacing one branch or the full policy. Reject ambiguous inputs.
* Validate all references before publication, including types reachable
  only at high levels.
  In `scripts/loc/dungeon_population.gd` and WORLD preflight, cover every
  reachable body per source across levels and both modes. Keep actual
  selection restricted to the active window. Preserve source IDs, guards,
  transforms and all 25 fixed 199/16 low-byte bindings. Check all 17 × 15
  stock combinations with a small geometry fixture using the real
  [layout](../../../main_project/content/scenarios/ph_geometry_layout.json)
  and `scripts/move/actor_placement.gd`. Include Centaur clearance, Bat
  and Wraith flight, support, neighbors and blocked poses. Use only
  eligible authored alternatives within the slot. Exhaustion fails a
  required assignment or records optional absence. Never reroll or
  silently shrink the pool to fit.
* Trace `scripts/npc/enemy_construction.gd`, [construction](../NPC_CONSTRUCTION_CONTRACT.md)
  and [loot](../LOOT_ASSIGNMENT_CONTRACT.md). Keep class level, fixed monster
  level, player-aware equipment and treasure, health, bow supply, spells,
  art, corpses and custody through their owners. Qualify higher-level
  Nightblades in [stronghold.json](../../../main_project/content/npc/stronghold.json).
  Verify `Game/Entities/EnemyEntity.cs` and reuse the [seven class tiers](../evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#spells)
  already supported for Spellsword. Use assigned level, tier
  min(6, floor(level / 3)). Preserve opening spells, bow priority, monster
  lists and shorter mod tier lists. Check immediate MAGIC grants, actual use
  and restore. Update the stock single-tier assertion in `tests/ph_rest_cases.gd`
  and keep last-tier clamping coverage with an explicit short override.

## 3. Settle each visit once and restore current facts

Follow [WORLD arrivals](../../../main_project/scripts/world/ARRIVALS.md),
[bounded return](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
and [state lifetime](../STATE_LIFETIME_POLICY.md).

* In `scripts/world/dungeon_population.gd` follow preflight, begin,
  initialize, `_select`, `_profile_guard`, validate and `validate_links`.
  Use the captured CHAR context and accepted `npc/alternate_random_enemy_selection`
  from `scripts/startup/startup_controller.gd` and `scripts/startup/startup_shell.gd`.
  Keep both level-one openings intact. Preserve the entry edit gate.
  A later level or preference change applies to the next fresh assignment.
  Inspection, movement, rest, rebind and native load never repopulate markers.
* In `scripts/world/dungeon_visit.gd` preserve committed departure,
  dormant obligations and reset due until **successful return**. Retain
  current progress, carried items, compatible map knowledge, notes and
  outdoor drops. Keep ordinary reset, ambient retirement and refusals for
  unsupported quest claims. A failed exit keeps the active visit. A failed
  return leaves the exterior usable and advances none of the live
  `npc-generation`, `npc-population` or `loot` streams. Respect monotonic IDs.
* Reuse the exclusive unfinished reservation for identical retries,
  including partial selections, presence, empty results and appearances.
  Block capture while reserved. Verify before publication and release on
  success, superseding inputs or retirement. A changed level or policy
  starts new work. Name owner, purpose, consumers and release for each new
  record. No permanent roll lists, receipts, RNG snapshots or replay.
* Validate settled active and dormant assignments with the original
  captured level, locked sources/profile, seed and branch. Keep
  `slot_index` as the classic flag or independent −1, distinct from table
  column. Recompute deterministic classic bindings locally. For alternate,
  check legal membership without a new draw. Check consistent branch,
  same-flag agreement where applicable, fixed types, absence, defeated
  actors, assigned levels and `scripts/npc/native_persistence.gd` links.
  Never reinterpret an old assignment with today's preference or level.
  Preserve content compatibility checks and the native boundary. No migration.
  Settled outside saves restore reset due with fresh session streams under
  RULE-003-D04. Inside saves restore residents without new construction.

Exclude water, other locations, new species, a new settings UI, unrelated
AI, loot or encounter rule changes, weapon coatings and the [deferred
Vampire exposure branch](../evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#open-boundaries).
Leave full QUEST, teleport, general streaming and PH-20 continuation open.

## 4. Measure and verify the changed path

From the repository root use PowerShell 7 and the
[crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1).
Before edits and after integration run the same short course per
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus room
```

Use stock Explore, five blocks, 42 markers, classic L1, 32 zero seed bytes,
DATA opening clock, 60 FPS cap, fresh disposable user storage, same import
cache, normal observers and no extra capture or competing timings. Record
each exact `main_project/tests/.checks/ph-crossing-headless-<guid>/`,
`source-identity.json`, `room-fixture.json` and `room-result.json`.
Compare population time, worst return frame and time to playable separately.
Confirm all assignments and the exit-room walk out and back pass.
[Older measurements](../evidence/PH-21-CROSSING.md#geometry-and-population-initialization)
predate subsequent changes. Separately measure a higher-level return and
the growth from six to fifteen candidates. Check full-composition publication,
first entry and restore for shifted costs. Resolve once per distinct input
where practical. Avoid 256 rolls per marker or any idle selection work.
If shipped domains, resources or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile every inventory delta before updating the reviewed counts.

After the baseline, start with small maintained checks. Stop dependent
assertions if setup fails. Batch fixes before exercising the real route.
These existing entry points cover different boundaries. Extend only what's
needed and include new fixture files in the launchers' source identities.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus inventory
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus stronghold
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus disposition
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-writer -Nightblade
```

1. Smoke-test resources, source identities, settings and progression setup.
   Extend [the independent oracle](../../../main_project/tests/ph_stronghold_cases.gd).
   Test the table above, r=80/81/95/96, L18/19 overflow, repeated positions,
   zero flag and highest supported flag, with independent expected ranges
   and draws. Check all 42 source-to-actor outcomes and stream deltas.
   Include a prior ambient draw. Preserve separate rest expectations.
2. Extend [crossing cases](../../../main_project/tests/ph_crossing_cases.gd)
   with short selectable elevated returns. [Disposition](../../../main_project/tests/ph_visit_checks.gd)
   injects level two. Use [accelerated earned progression](../../../main_project/tests/ph_ambient_roster_cases.gd)
   (`advance`) for saveable play. Exercise the actual setting via
   [settings checks](../../../main_project/tests/ph_population_setting_cases.gd),
   including a mid-visit change. Cross the arch in both modes. Demonstrate
   a classic Wraith or Vampire and independent alternate outcomes
   for equal flags. Verify combat, death, surviving loot and a second reset.
   Test cancellation, partial failure, `after_assignment`, exact retry and
   changed inputs with no duplicate delivery.
3. Exercise separate-process continuation for the changed branches.
   The crossing `-Focus writer` produces pre-exit, outside and returned
   generations. Invoke the applicable `-Focus reader`, `-Focus outside`
   and `-Focus returned` separately with `-ReadRun` pointing to that exact
   writer directory containing `crossing.json`. Extend this setup for higher
   levels and switch settings before loading. Check unchanged current facts
   and zero selection on load. The outside reader also crosses back in.
   Verify that fresh selection occurs only at that crossing. Reject wrong level links,
   an otherwise valid type outside the window, forged flag or mixed branch,
   stale profile and mismatched actor without disturbing the live session.
4. Run independent headless and rendered commands on the affected scope.
   Inspect an actual higher-level return, placement and caster feedback.
   Before any UI or text edit trace DFU actions, resources and strings per
   AGENTS.md. Compare a focused stock render at matching scale, localization,
   focus, timing, cues and dismissal. Preserve [documented settings differences](../evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md#stock-behavior).
   Record exact selectors, fixture controls and remaining visual limits.

## 5. Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after implementation. **Fix in-scope defects and repeat affected checks.**

* Trace an installed replacement and a later loose override through real
  discovery, validation, publication, locked queries, both return modes,
  retry and cold restore. Change a high column or weight observably and
  prove the winner at the actual marker. Check [StrongholdNightblade](../../../main_project/tests/fixtures/StrongholdNightblade/population.json)
  and weighted legacy overrides above L1. Ensure rest-only edits stay local.
* Exercise malformed ranges or tables, a broken reference in column 19, an
  incompatible body and changed content on load. Verify attribution to the
  responsible package despite a later unrelated patch, atomic rejection,
  recovery retaining valid edits, and invalidation of stale preparation.
  Compare one supported expansion at publication and return. Publish a
  working example with limits in the NPC README.
* Update the population contract, affected task and PH records and compact
  evidence. Include decisions, changed files, baseline and results, exact
  run roots, a short human route for both options, findings, repairs and
  open gates. Reuse unaffected [roster evidence](../evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#verification-ledger)
  with original identities and limits. Record invalidations and rerun
  affected consumers. Preserve compact evidence and unique inputs. Apply
  [cleanup](../RUN_ARTIFACT_CLEANUP.md) only to this task's known inactive
  roots. Leave changes uncommitted for user review.
* PH-25, comprehensive qualification, broad regression, performance or
  platform sweeps and Windows debug/release exports remain **deferred,
  awaiting explicit user instruction and authorization**. No parent or
  milestone completion claim.
