# PH-07 P1 focused population mod-support review

Scope: new resolved source declarations, population definitions/selection,
construction/ordinary custody and their native consumers. This is not a general
mod audit, comprehensive checkpoint or parent acceptance.

| Surface | Owner / consumers | Finding and disposition |
| --- | --- | --- |
| Fixed/random discovery | DATA layout inputs → LOC effective bindings | Explicit 199/15 and 199/16 roles; every pinned source has an original role/parameter/transform guard. No PH conditionals in population owners. |
| Stable identity | LOC → WORLD/NPC/MOVE/ITEM/SAVE | Originating package layout + placed block + local record + role; selected type, visit and actor/death/item IDs are separate. Installed additions require their actual package namespace. |
| Selection/profile | DATA `npc.archetypes` → WORLD | Explicit weighted ground/melee profile, captured context, independent RNG and declared flags correlation. Entire candidate closure is validated; no availability filtering or reroll to fit. |
| Optional/disabled sources | LOC declarations → WORLD/NPC | Disable is explicit; optional exhaustion records absence. Required exhaustion fails and retires preparation. Disabled profiles are not queried for executable construction. |
| Body/art/loadout | DATA/MOD → MOVE/AV/ITEM/COMBAT | Independent replaceable definitions reach actual physics, rendering and equipped sources. Installed then captured-loose precedence and publication locking are exercised. |
| Unsupported equipment/loot | DATA reference validation | Review found that an undrawn candidate could reference a bow or pending special-loot provider. Shared population closure validation now rejects unsupported equipped capability and every loot pool/stage provider before publication. Optional absent ITEM entries retain the existing declared optional semantics. |
| Publication | MOD/DATA → all consumers | Missing/wrong-kind/zero-weight candidates and unsupported body/equipment/loot reject atomically, with no active DATA or actors; valid content can recover. |
| Current state and native | WORLD/NPC/CHAR/MOVE/ITEM/COMBAT/SAVE | Complete unordered associations replace first-opponent/count-only assumptions. Construction and acknowledgment records expire after their purpose. Current assignments, living/dead identities, equipment and corpse contents remain. |
| Future dungeon | Same production interfaces | `tests/fixtures/population_two_blocks.json` installs two placements of one border block under `packs/population.review#two-blocks`; five required actual enemies, one explicit disabled landing source. Rooms are separated; no connecting route is claimed. |

Source/provenance and intentional baseline differences are recorded in
[the trace](PH-07-P1-DFU-TRACE-2026-12-06.md). Lifetime/SAVE and later reset
dispositions are in [the contract](../DUNGEON_POPULATION_CONTRACT.md). Actual
commands/results and reviewed captures are linked from
[execution evidence](PH-07-P1-2026-12-06.md). Full biome/quest/ambient/ranged/
casting/special-loot support and full HumanStronghold selection remain pending.
