# Enemy NPCs — DFU consistency audit, corrections and mod support review

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Audit every implemented enemy NPC against the pinned Daggerfall Unity
1.1.1 source and data, correct confirmed inconsistencies, and verify the
repairs.** Give spell libraries the same scrutiny as physical combat and
character setup. Finish with a mod support review, fix the issues it finds
within scope and recheck those fixes. Deliver both the changes and a concise
per-enemy report. Proceed from investigation into implementation without
waiting for a second request.

## Scope and authority

Follow [AGENTS.md](../../../AGENTS.md), including timing and Default UI
fidelity. Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Check Git status, recent changes and actual callers. Preparation inspected
`70081cf`. Keep reference material, base data and external classic files
read-only. Use disposable storage. A fresh play session is fine. Preserve
user work and leave changes uncommitted.

Start with the delivered portions of [IMP-020](../tasks/IMP-020.md),
[IMP-041](../tasks/IMP-041.md), [IMP-019](../tasks/IMP-019.md),
[IMP-021](../tasks/IMP-021.md), [IMP-033](../tasks/IMP-033.md) and
[IMP-034](../tasks/IMP-034.md). Apply [NPC-005](../../design/systems/NPC/NPC-005.md),
[NPC-016](../../design/systems/NPC/NPC-016.md), [RULE-019](../../design/systems/RULE/RULE-019.md),
the [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md) and
[approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
Follow related contracts where an actual finding crosses an owner boundary.

Use DFU as the stock baseline. Preserve explicit user choices and approved
differences. Earlier notes calling something a bounded placeholder, unsupported
or authored tuning are leads to revisit. Correct differences that can now be
resolved, including missing connections to delivered systems. If a specific
fix needs a material design change or an unavailable subsystem, document the
precise gap, impact and recommended next step. Ask only about a genuine
decision conflict and continue independent repairs. Stay with implemented
enemies. Leave new species, the full world encounter tables and PH-21 separate.

## Establish the roster

Reconcile the resolved [NPC catalogue](../../../main_project/content/npc/README.md)
and its patches against actual construction, fixed and weighted dungeon
sources, rest encounters and other shipped scenarios. Include enemies absent
from a particular seed. At preparation these are the playable records to check.

| Enemy | DFU mobile ID | Godot archetype |
| --- | ---: | --- |
| Rat | 0 | `dungeon-rat` and separately `m2-rat` |
| Imp | 1 | `dungeon-imp` |
| Giant Bat | 3 | `dungeon-bat` |
| Orc | 7 | `dungeon-orc` |
| Skeletal Warrior | 15 | `dungeon-skeleton` |
| Orc Shaman | 21 | `dungeon-orc-shaman` |
| Thief | 138 | `dungeon-thief` |
| Archer | 141 | `dungeon-archer` |

Check `course-monster`, `course-class`, `course-watch` and `course-custom`
for real consumers. Account for synthetic examples separately and preserve
their test purposes. Include any further playable records found. Distinguish
visual-only catalogue entries, dormant data and mod-only examples from
implemented enemies. Preserve intentional scenario differences and check
shared records used by the M2 encounter.

## Compare definitions and live behavior

Under the [pinned DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
start with `Utility/EnemyBasics.cs`, `Game/Entities/EnemyEntity.cs`
(`SetEnemyCareer`, equipment and spell setup), `Game/Formulas/FormulaHelper.cs`,
the relevant MONSTER.BSA and CLASS career inputs, and actual consumers.
Check applicable settings and overrides. Follow `Game/EnemySenses.cs`,
`EnemyMotor.cs`, `EnemyAttack.cs`, `EnemyDeath.cs`, `EnemySounds.cs`,
`Game/Items/ItemHelper.cs` and `LootTables.cs` where relevant.

In Godot, paths below start at `main_project/`. Join `content/npc/`,
`content/combat/`, item and magic data by stable ID through
`scripts/data/enemy_archetypes.gd`, `scripts/npc/enemy_construction.gd`
and `scripts/world/dungeon_population.gd`. Check the values and outcomes
the real CHAR, ITEM, MOVE, NPC, COMBAT, MAGIC and AV consumers receive.
For each enemy cover the following, marking genuinely inapplicable items.

* **Identity and construction.** Check type, class versus monster, variants,
  level scaling, attributes, skills, health ranges and roll bounds, armor,
  weight and body, creature group, team, reaction, language and pacification.
* **Movement and perception.** Check speed and scale, flight, pursuit,
  sight, hearing, stealth, illusion counters, door use, activation, target
  choice, hostility, ability to cross edges and fall behavior.
* **Combat and defenses.** Compare natural versus equipped attacks, ranges,
  damage, number of strikes, combinations, attack timing, ranged capability,
  ammunition, material thresholds, resistances, immunities, vulnerabilities,
  disease or other contact effects, knockback and death. Trace real armor,
  weapon and damage calculations. Check conditional special cases by mobile.
* **Possessions and presentation.** Compare starting equipment and quality,
  loot tables and chances, corpse, retrieval and soul behavior. Check names,
  sprites and directions, animation and strike frames, movement, cast,
  attack, hurt and death sounds, and applicable feedback. For changed
  presentation compare focused stock renders at like scale with available
  DFU captures or source measurements. Check audio and timing separately.

Useful starting evidence includes [ground enemies](../evidence/PH-07-P1-DFU-TRACE-2026-12-06.md),
[flight](../evidence/PH-07-P2-DFU-TRACE-2026-12-07.md),
[archery](../evidence/IMP-041-ARCHERY-SOURCE-2026-12-10.md),
[attacks and audio](../evidence/PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md),
[falls](../evidence/PH-ENEMY-FALLS-2026-12-16.md) and
[Stealth](../evidence/PH-STEALTH-2026-12-17.md). Reconcile these with the current build.

## Reconstruct the actual spell libraries

[EnemyEntity.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Entities/EnemyEntity.cs)
and the pinned local `SPELLS.STD` give these starting matches. Numbers below
are hexadecimal **spell indices**. Verify the effective bundles in DFU.

| Caster | DFU list in source order | Current [Godot grants](../../../main_project/content/npc/casters.json) |
| --- | --- | --- |
| Imp | `07` Wizard’s Fire, `0A` Free Action, `1D` Toxic Cloud, `2C` Chameleon | 2 entries |
| Orc Shaman | `06` Invisibility, `07` Wizard’s Fire, `16` Spell Shield, `19` Fire Storm, `1F` Lightning | 15 entries |

1. Follow `SetEnemySpells`, `Utility/DaggerfallSpellReader.cs` and
   `Game/MagicAndEffects/EntityEffectBroker.cs` through record merges,
   duplicate handling, conversion and effect settings. Join by the record’s
   index field. File order, similar names and effect keys can mislead.
   Verify DFU’s specific Free Action repair at index 10, slot 0, from
   type/subtype 3/2 to 26/−1. Check Spell Shield’s Spell Resistance effect
   separately from physical Shield. Check the caster-centered area delivery
   of Toxic Cloud and Fire Storm, including targets and actual damage.
2. Compare every entry with the [magic catalogue](../../../main_project/content/magic/README.md),
   [conversion contract](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md),
   `scripts/data/item_spell_formats.gd` and `scripts/magic/definitions.gd`.
   Record missing, extra, substituted and mismatched spells, with exact
   target, element, all components, effect variant, chance, duration,
   magnitude, level scaling and cost. Verify noncasters too. Class tiers
   apply only when enabled. Check magicka, school skills, affordability,
   ability to select, pay, release and apply each spell.
3. **Correct the stock grants and recipes** under NPC-005-D03. Reuse
   matching records or provide faithful, replaceable definitions and the
   necessary NPC support. Keep unrelated player spells, mod references and
   reusable effects intact. Removing a non-DFU stock grant need not delete
   its spell definition. Never silently omit a component or substitute a
   lookalike. Apply source corrections only to matching inputs before
   package and loose overrides. Record provenance and licensing.
4. Preserve [enemy casting](../ENEMY_SPELLCASTING_CONTRACT.md) and
   NPC-016-D01–D05. Compare Classic and Enhanced AI separately. Retain
   approved self-casting, [shared close/self timing](../evidence/PH-SHAMAN-COOLDOWN-2026-12-18.md),
   [Enhanced tactics](../evidence/PH-SHAMAN-TACTICS-2026-12-19.md), viable
   bow preference, finite ammo, ally checks, release revalidation and
   uniform choice where configured. Trace `scripts/npc/spellcasting.gd`,
   `scripts/rule/npc_spell_choice.gd`, MAGIC utility, casting and delivery.
   Check that a corrected list without healing doesn't reserve magicka for
   an unavailable heal. Separate knowing a spell from using it in a given
   situation. Keep the broader capabilities testable with explicit modded
   loadouts. Avoid granting extra spells simply to demonstrate the AI.

## Verify the repairs and protect performance

* Before editing, record discrepancies, supporting source locations and
  a focused baseline for changed paths. Start with small data and owner
  checks, then representative real encounters. Use short fixtures that
  start near the relevant enemy. Confirm the actual actor, equipment,
  awareness, target, range and resources. Test changed spell deliveries
  deterministically and show autonomous use in the live game. Distinguish
  forced cases from stock observations. Include failure or interruption,
  duplicate delivery and independent fresh-process restore where affected.
  Preserve current-state ownership, release, content locks and SAVE
  validation under the [state lifetime policy](../STATE_LIFETIME_POLICY.md).
* Run independent focused headless and rendered checks. Select relevant
  cases from `tools/verify_ph_population.ps1` (e.g. `-Focus types`, `human`,
  `combo`, `flight`, `shaman`), `tools/verify_archery.ps1 -Stage npc` and
  `tools/verify_enemy_spellcasting.ps1 -Stage basic`. Inspect fixture
  overrides before interpreting results. Update stale stock expectations
  from source evidence. Retain the former two-caster Shield/Shock Touch
  coverage in a controlled loadout if necessary. Keep a separate corrected
  stock encounter. Preserve existing assertions about timing, recovery,
  costs, targeting, effects, presentation and RNG for equivalent inputs.
* Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
  Protect the [Shaman selection](../evidence/PH-SHAMAN-PAIR-2026-12-19.md)
  and [release improvements](../evidence/PH-SHAMAN-RELEASE-RULES-2026-12-19.md).
  For example, capture a fresh pre-edit baseline with
  `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-pair -AIDetails`.
  The [room fixture](../../../main_project/tests/ph_shaman_cases.gd) uses
  a seed ending in `83` after 31 zero bytes. Record exact run roots, cache
  state, inputs and flags. Compare like-for-like decisions, releases, active
  effects and frame times. Measure the new stock workload separately.
  A shorter spell list alone cannot show a faster implementation. Keep
  60 Hz physics. Check for new recurring scans, first-use costs and idle
  work. When shipped records change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
  reconcile every delta before updating the inventory and recheck.

## Finish with mod support and evidence

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after repairs. Check each changed interface with real package and loose
overrides. Include alternate grants, purpose and cost, a noncaster and
custom policies where relevant. Check patch versus replacement, precedence,
stable IDs, required references, validation failures, atomic publication,
session retirement and native compatibility. Confirm stock corrections
leave external edits intact. Fix in-scope findings, update affected mod
examples and rerun the checks those fixes invalidate.

Write a dated report in [evidence](../evidence/) with a per-enemy comparison,
spell crosswalk, before/after findings, decisions and verification. Distinguish
matches, repaired defects, approved differences and unresolved gaps. Cite
actual sources, distinguish inspection from runtime evidence and state the
limits of reused results. Update affected contracts and task records. Report
changed files, remaining risks, mod findings and short in-game retest steps.
Follow [cleanup guidance](../RUN_ARTIFACT_CLEANUP.md) for task-owned outputs.
Comprehensive verification, broad regression or performance sweeps and
Windows exports remain deferred pending explicit authorization.
