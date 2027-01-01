# SAVE — Saving, loading and persistence

[Systems](README.md#systems) · [Tasks](TASKS.md) · [DFU analysis](../analysis/systems/SAVE_FEATURE_CATALOG.md) · [Architecture review](../analysis/architecture/SAVE_ARCHITECTURE_REVIEW.md)

Open the feature ID for its full record. Check the [decision log](../design/GAMEPLAY_DECISIONS.md)
for amendments and cross-references. The IMP identifies the backlog owner.

[M3 playtest R6 · WORLD, CHAR and ITEM validation](../development/evidence/M3-PLAYTEST-02-R6-2026-12-31.md)

[M3 playtest R5 · Cross-owner validation](../development/evidence/M3-PLAYTEST-02-R5-2026-12-31.md)

[M3 playtest R4 · Character formulas and bounded validation](../development/evidence/M3-PLAYTEST-02-R4-2026-12-31.md)

[M3 playtest R3 · Live save capture](../development/evidence/M3-PLAYTEST-02-R3-2026-12-31.md)

[M3 playtest R2 · Save latency and growth](../development/evidence/M3-PLAYTEST-02-R2-2026-12-31.md)

[M3 playtest R · Save time, size, recovery and ITEM compatibility](../development/evidence/M3-PLAYTEST-02-R-2026-12-31.md)

[IMP-036 Increment 1 · Pre-visit native continuation](../development/evidence/IMP-036-1-STARTS-2026-12-27.md#construction-lifetime-and-restore)

[IMP-038 approved increments](../development/tasks/IMP-038.md#approved-owner-restore-increments) · [Native quest and world payloads assignment](../development/handoffs/IMP-038-INCREMENT-1-PROMPT.md) · [Schema](../development/SAVE_NATIVE_OWNER_CONTRACT.md#imp-038-native-quest-payload) · [Payload acceptance](../development/evidence/IMP-038-1-PAYLOADS-2026-12-27.md#user-acceptance) · [References assignment](../development/handoffs/IMP-038-INCREMENT-2-PROMPT.md) · [References acceptance](../development/evidence/IMP-038-2-REFERENCES-2026-12-27.md#user-acceptance) · [Recovery and UI assignment](../development/handoffs/IMP-038-INCREMENT-3-PROMPT.md) · [Increment 3 and parent acceptance](../development/evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)

| Feature | Subject | Decision log | Task or exclusion |
| --- | --- | --- | --- |
| [SAVE-001](../design/systems/SAVE/SAVE-001.md) | Save path and slot enumeration | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-001-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-002](../design/systems/SAVE/SAVE-002.md) | Slot metadata and preview | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-002-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-003](../design/systems/SAVE/SAVE-003.md) | Rename, deletion and backup | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-003-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-004](../design/systems/SAVE/SAVE-004.md) | Save gating and quicksave | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-004-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-005](../design/systems/SAVE/SAVE-005.md) | Load selection and quickload confirmation | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-005-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-006](../design/systems/SAVE/SAVE-006.md) | Snapshot and multi-file writing | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-006-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-007](../design/systems/SAVE/SAVE-007.md) | Serialization and compatibility | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-007-interview-decisions) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-008](../design/systems/SAVE/SAVE-008.md) | Stateful object registration and identity | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-008-interview-decisions) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-009](../design/systems/SAVE/SAVE-009.md) | Scene cache and permanent scenes | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-009-interview-decisions) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-010](../design/systems/SAVE/SAVE-010.md) | Player snapshot and inventory references | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-010-review-decision) | [IMP-022](../development/tasks/IMP-022.md) |
| [SAVE-011](../design/systems/SAVE/SAVE-011.md) | Reset and early contextual restore | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-011-review-decision) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-012](../design/systems/SAVE/SAVE-012.md) | World placement and registration wait | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-012-review-decision) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-013](../design/systems/SAVE/SAVE-013.md) | Door and action state restore | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-013-review-decision) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-014](../design/systems/SAVE/SAVE-014.md) | Enemy and loot reconstruction | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-014-review-decision) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-015](../design/systems/SAVE/SAVE-015.md) | Quest, faction and exploration sidecars | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-015-review-decision) | [IMP-038](../development/tasks/IMP-038.md) |
| [SAVE-016](../design/systems/SAVE/SAVE-016.md) | Post-load cleanup and completion | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-016-review-decision) | [IMP-023](../development/tasks/IMP-023.md) |
| [SAVE-017](../design/systems/SAVE/SAVE-017.md) | Mod save payloads | [Decisions](../design/GAMEPLAY_DECISIONS.md#save-017-interview-decisions) | [IMP-051](../development/tasks/IMP-051.md) |
| [SAVE-018](../design/systems/SAVE/SAVE-018.md) | Classic save import | [CORE-013 scope](../design/GAMEPLAY_DECISIONS.md#core-013-interview-decisions) | [Outside current scope](../development/TASK_BACKLOG.md#recorded-exclusions) |
