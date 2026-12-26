# RULE — Shared formulas and randomness

[Systems](README.md#systems) · [Tasks](TASKS.md) · [DFU analysis](../analysis/systems/RULE_FEATURE_CATALOG.md) · [Architecture review](../analysis/architecture/RULE_ARCHITECTURE_REVIEW.md)

Open the feature ID for its full record. Check the [decision log](../design/GAMEPLAY_DECISIONS.md)
for amendments and cross-references. The IMP identifies the backlog owner.

| Feature | Subject | Decision log | Task or exclusion |
| --- | --- | --- | --- |
| [RULE-001](../design/systems/RULE/RULE-001.md) | Percentile checks | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-001-interview-decisions) | [IMP-006](../development/tasks/IMP-006.md) |
| [RULE-002](../design/systems/RULE/RULE-002.md) | Classic seeded sequence | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-002-interview-decisions) | [IMP-006](../development/tasks/IMP-006.md) |
| [RULE-003](../design/systems/RULE/RULE-003.md) | Shared state and reseeding | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-003-interview-decisions) | [IMP-006](../development/tasks/IMP-006.md) |
| [RULE-004](../design/systems/RULE/RULE-004.md) | Formula override priority | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-004-interview-decisions) | [IMP-006](../development/tasks/IMP-006.md) |
| [RULE-005](../design/systems/RULE/RULE-005.md) | Derived attributes | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-005-interview-decisions) | [IMP-016](../development/tasks/IMP-016.md) |
| [RULE-006](../design/systems/RULE/RULE-006.md) | Health growth and bonus pool | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-006-interview-decisions) | [IMP-016](../development/tasks/IMP-016.md) |
| [RULE-007](../design/systems/RULE/RULE-007.md) | Skill threshold and level conversion | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-007-interview-decisions) | [IMP-039](../development/tasks/IMP-039.md) |
| [RULE-008](../design/systems/RULE/RULE-008.md) | Recovery rates | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-008-interview-decisions) | [IMP-039](../development/tasks/IMP-039.md) |
| [RULE-009](../design/systems/RULE/RULE-009.md) | Lockpicking | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-009-interview-decisions) | [IMP-042](../development/tasks/IMP-042.md) |
| [RULE-010](../design/systems/RULE/RULE-010.md) | Theft | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-010-interview-decisions) | [IMP-043](../development/tasks/IMP-043.md) |
| [RULE-011](../design/systems/RULE/RULE-011.md) | Stealth and climbing | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-011-interview-decisions) | [IMP-040](../development/tasks/IMP-040.md) |
| [RULE-012](../design/systems/RULE/RULE-012.md) | Attack eligibility and route | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-012-interview-decisions) | [IMP-019](../development/tasks/IMP-019.md) |
| [RULE-013](../design/systems/RULE/RULE-013.md) | Hit chance and body part | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-013-interview-decisions) | [IMP-019](../development/tasks/IMP-019.md) |
| [RULE-014](../design/systems/RULE/RULE-014.md) | Damage amount and bonuses | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-014-interview-decisions) | [IMP-019](../development/tasks/IMP-019.md) |
| [RULE-015](../design/systems/RULE/RULE-015.md) | Timing and adjustment hooks | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-015-interview-decisions) | [IMP-019](../development/tasks/IMP-019.md) |
| [RULE-016](../design/systems/RULE/RULE-016.md) | Physical-hit mutations | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-016-interview-decisions) | [IMP-019](../development/tasks/IMP-019.md) |
| [RULE-017](../design/systems/RULE/RULE-017.md) | Saving throws | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-017-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [RULE-018](../design/systems/RULE/RULE-018.md) | Spell costs and enchantment capacity | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-018-interview-decisions) | [IMP-033](../development/tasks/IMP-033.md) |
| [RULE-019](../design/systems/RULE/RULE-019.md) | Enemy properties and pacification | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-019-interview-decisions) | [IMP-020](../development/tasks/IMP-020.md) |
| [RULE-020](../design/systems/RULE/RULE-020.md) | Ambient spawn checks | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-020-interview-decisions) | [IMP-049](../development/tasks/IMP-049.md) |
| [RULE-021](../design/systems/RULE/RULE-021.md) | Trade price | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-021-interview-decisions) | [IMP-037](../development/tasks/IMP-037.md) |
| [RULE-022](../design/systems/RULE/RULE-022.md) | Regional price changes | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-022-interview-decisions) | [IMP-037](../development/tasks/IMP-037.md) |
| [RULE-023](../design/systems/RULE/RULE-023.md) | Repair and identification | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-023-interview-decisions) | [IMP-046](../development/tasks/IMP-046.md) |
| [RULE-024](../design/systems/RULE/RULE-024.md) | Credit and other service formulas | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-024-interview-decisions) | [IMP-045](../development/tasks/IMP-045.md) |
| [RULE-025](../design/systems/RULE/RULE-025.md) | Stack eligibility | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-025-interview-decisions) | [IMP-017](../development/tasks/IMP-017.md) |
| [RULE-026](../design/systems/RULE/RULE-026.md) | Material weighting | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-026-interview-decisions) | [IMP-017](../development/tasks/IMP-017.md) |
| [RULE-027](../design/systems/RULE/RULE-027.md) | Seeded building names | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-027-interview-decisions) | [IMP-026](../development/tasks/IMP-026.md) |
| [RULE-028](../design/systems/RULE/RULE-028.md) | Regional holiday and clan mappings | [Decisions](../design/GAMEPLAY_DECISIONS.md#rule-028-interview-decisions) | [IMP-014](../development/tasks/IMP-014.md) |
