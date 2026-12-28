# MAGIC — Magic and effects

[Systems](README.md#systems) · [Tasks](TASKS.md) · [DFU analysis](../analysis/systems/MAGIC_FEATURE_CATALOG.md) · [Architecture review](../analysis/architecture/MAGIC_ARCHITECTURE_REVIEW.md)

Open the feature ID for its full record. Check the [decision log](../design/GAMEPLAY_DECISIONS.md)
for amendments and cross-references. The IMP identifies the backlog owner.

[IMP-033 acceptance and evidence](../development/evidence/IMP-033-DELIVERY-2026-12-28.md#user-acceptance)
cover spell learning, targeting and delivery. [IMP-058 acceptance and evidence](../development/evidence/IMP-058-DELIVERY-2026-12-28.md#user-acceptance)
cover effect defense, lifetime, restoration and the HUD. See the
[IMP-034 assignment](../development/handoffs/IMP-034-REMAINING-WORK-PROMPT.md) for remaining effect families and sources.
See the [implementation and verification ledger](../development/evidence/IMP-034-WORK-2026-12-28.md)
and its [artifact rules and authoring guide](../development/evidence/IMP-034-WORK-2026-12-28.md#dedicated-artifacts).

| Feature | Subject | Decision log | Task or exclusion |
| --- | --- | --- | --- |
| [MAGIC-001](../design/systems/MAGIC/MAGIC-001.md) | Effect registration and discovery | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-001-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-002](../design/systems/MAGIC/MAGIC-002.md) | Classic spell conversion | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-002-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-003](../design/systems/MAGIC/MAGIC-003.md) | Ready spell and affordability | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-003-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-004](../design/systems/MAGIC/MAGIC-004.md) | Cast execution and history | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-004-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-005](../design/systems/MAGIC/MAGIC-005.md) | Touch, projectile and area targeting | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-005-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-006](../design/systems/MAGIC/MAGIC-006.md) | Bundle admission and chance | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-006-interview-decisions) | [IMP-058](../development/tasks/IMP-058.md) |
| [MAGIC-007](../design/systems/MAGIC/MAGIC-007.md) | Absorption, reflection and resistance | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-007-interview-decisions) | [IMP-058](../development/tasks/IMP-058.md) |
| [MAGIC-008](../design/systems/MAGIC/MAGIC-008.md) | Magic rounds and elapsed time | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-008-interview-decisions) | [IMP-058](../development/tasks/IMP-058.md) |
| [MAGIC-009](../design/systems/MAGIC/MAGIC-009.md) | Incumbents, constant effects and expiration | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-009-interview-decisions) | [IMP-058](../development/tasks/IMP-058.md) |
| [MAGIC-010](../design/systems/MAGIC/MAGIC-010.md) | Effect persistence and HUD state | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-010-interview-decisions) | [IMP-058](../development/tasks/IMP-058.md) |
| [MAGIC-011](../design/systems/MAGIC/MAGIC-011.md) | Spellbook and spell offers | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-011-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [MAGIC-012](../design/systems/MAGIC/MAGIC-012.md) | Spellmaking | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-012-interview-decisions) | [IMP-047](../development/tasks/IMP-047.md) |
| [MAGIC-013](../design/systems/MAGIC/MAGIC-013.md) | Potion recipes and mixing | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-013-interview-decisions) | [IMP-047](../development/tasks/IMP-047.md) |
| [MAGIC-014](../design/systems/MAGIC/MAGIC-014.md) | Potion consumption | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-014-interview-decisions) | [IMP-047](../development/tasks/IMP-047.md) |
| [MAGIC-015](../design/systems/MAGIC/MAGIC-015.md) | Enchantment creation and capacity | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-015-interview-decisions) | [IMP-047](../development/tasks/IMP-047.md) |
| [MAGIC-016](../design/systems/MAGIC/MAGIC-016.md) | Enchanted item triggers | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-016-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-017](../design/systems/MAGIC/MAGIC-017.md) | Immediate and ongoing damage | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-017-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-018](../design/systems/MAGIC/MAGIC-018.md) | Healing, regeneration and fortification | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-018-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-019](../design/systems/MAGIC/MAGIC-019.md) | Drain and transfer | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-019-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-020](../design/systems/MAGIC/MAGIC-020.md) | Poison lifecycle | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-020-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-021](../design/systems/MAGIC/MAGIC-021.md) | Disease and cure lifecycle | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-021-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-022](../design/systems/MAGIC/MAGIC-022.md) | Paralysis, silence and magical defense | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-022-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
| [MAGIC-023](../design/systems/MAGIC/MAGIC-023.md) | Magical traversal | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-023-interview-decisions) | [IMP-040](../development/tasks/IMP-040.md) |
| [MAGIC-024](../design/systems/MAGIC/MAGIC-024.md) | Recall anchor and teleport | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-024-interview-decisions) | [IMP-040](../development/tasks/IMP-040.md) |
| [MAGIC-025](../design/systems/MAGIC/MAGIC-025.md) | Concealment, detection and light | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-025-interview-decisions) | [IMP-064](../development/tasks/IMP-064.md) |
| [MAGIC-026](../design/systems/MAGIC/MAGIC-026.md) | Charm, pacification and language | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-026-interview-decisions) | [IMP-064](../development/tasks/IMP-064.md) |
| [MAGIC-027](../design/systems/MAGIC/MAGIC-027.md) | Object utility, soul capture and dispelling | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-027-interview-decisions) | [IMP-064](../development/tasks/IMP-064.md) |
| [MAGIC-028](../design/systems/MAGIC/MAGIC-028.md) | Vampirism infection and curse | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-028-interview-decisions) | [IMP-048](../development/tasks/IMP-048.md) |
| [MAGIC-029](../design/systems/MAGIC/MAGIC-029.md) | Lycanthropy infection and transformation | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-029-interview-decisions) | [IMP-048](../development/tasks/IMP-048.md) |
| [MAGIC-030](../design/systems/MAGIC/MAGIC-030.md) | Career passives and artifacts | [Decisions](../design/GAMEPLAY_DECISIONS.md#magic-030-interview-decisions) | [IMP-034](../development/tasks/IMP-034.md) |
