**Climbing handoff prepared, 2026-12-03:** The user selects bounded PH-28 /
IMP-040 C1 advanced-style climbing and rappelling, including project-specific
connected-wall and pillar traversal. See the [implementation prompt](handoffs/IMP-040-C1-ADVANCED-CLIMBING-PROMPT.md).
This brings the chosen contribution forward from the full M4 package without
starting implementation or changing the full task's dependency/acceptance gates.

**User acceptance, 2026-12-03:** P5 is accepted and the Persistent Playable Build Plan is complete by user instruction. See [acceptance](evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md). The user requests a [full Privateer's Hold recreation review](PRIVATEERS_HOLD_RECREATION_REVIEW.md) before further milestone progression because the current vertical slice is not yet satisfactory. That list is proposed work for review, not implementation dispatch. Individual unreported device results, parent IMP-024/formal M2 joint gates, comprehensive checks/exports and M3 authorization remain separate. Earlier P5 acceptance-pending and plan-incomplete statements retain their dated scope.

**P3 user-accepted / P4 handoff prepared, 2026-12-02:** The user accepts delivered P3 and its subsequent lifetime simplifications. See [acceptance](evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md) and the [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). P4 extends the same ordinary encounter through defeat, corpse retrieval and persisted ITEM custody, using current state and temporary unfinished work only. Preparation starts no implementation, new chat/agent or runtime checks. P4/P5, M3 and IMP-024/M2 joint gates remain open; comprehensive checks and exports await explicit scope authorization. Older pending-acceptance and history/compatibility wording records its original version.

# RPG development roadmap

The proposed build order targets Godot 4.7.2. Gameplay authority comes from the [approved feature specifications](../design/GAMEPLAY_DECISIONS.md). Architecture approval and engineering readiness are tracked in the [architecture register](../analysis/architecture/ARCHITECTURAL_DECISIONS.md) and [implementation readiness](IMPLEMENTATION_READINESS.md). The [dependency ledger](../analysis/04_DETAILED_DEPENDENCIES.md) supplies runtime context from the static DFU analysis.

| Order | Milestone | Demonstration |
| --- | --- | --- |
| 1 | [M1 foundation](MILESTONES.md#m1) | Start through setup with validated content, recover from invalid inputs, and reproduce a fixture failure. |
| 2 | [M2 playable room](MILESTONES.md#m2) | Enter a small test encounter through the normal session and placement seams, move, fight, loot, save and reload. |
| 3 | [M3 new character and quest](MILESTONES.md#m3) | Create a character, finish approved opening presentations, walk between a settlement and dungeon, complete a supported quest and restore it from a save. |
| 4 | [M4 wider loops](MILESTONES.md#m4) | Exercise progression/rest, traversal and travel, magic crafting, trade services and law through connected workflows. |
| 5 | [M5 extensibility](MILESTONES.md#m5) | Exercise permitted mod execution, extension compatibility and authoring workflows in an exported candidate. |

## Critical path

All 12 architecture policies are approved. Current integration follows the
[persistent playable-build plan](PERSISTENT_PLAYABLE_BUILD_PLAN.md): P1 connects
ordinary launch/title to the bounded textured walking room; P2 adds dungeon native
save/load, P3 an active opponent with current native state, P4 corpse retrieval/custody, and
P5 spatial audio/settled preview. P1's [delivery ledger](evidence/M2-PLAYABLE-P1-2026-12-02.md)
distinguishes implementation, focused checks and pending human review. Later
increments are not started by that delivery. Component acceptances retain their
scopes; M2 joint acceptance remains open. The full new-character gate still needs
M3's starting grants, opening quests and regional state. Comprehensive checkpoints
and Windows exports await explicit user instruction and authorization.

M2 is a development checkpoint. Use a bounded authored fixture with controlled actor, time and content through production entry points under DEV-014. Its first pass needs one entry route, one melee exchange, one loot transfer and one native save/restore path. Settle the fixture entry seam and certify the enabled consumers at M2. M3 supplies fresh-character startup. CORE-009 and DEV-007 remain deferred under their recorded scope. Expand content families after their smallest production path has passed integration.

## Conditional concurrency

- Once identity and fixture inputs settle, assign format decoding, localization and media to separate owners. Integrate them at resolved content publication.
- After session/input contracts settle, develop isolated input, actor rules, inventory rules and representative geometry fixtures concurrently. Combat integration waits on all applicable providers.
- Once save envelope and snapshot contracts settle, exercise publication/recovery with synthetic owner snapshots while gameplay owners implement their real projections.
- Once time, identity and operation contracts settle, work concurrently on quest parsing, dialogue projections, faction rules and world assembly with fixtures. Integrate each declared provider before enabling the corresponding verb.
- After feature-owner outcomes stabilize, authoring and inspection tools can reuse the same loaders and validators. Executable mod activation needs its own exported feasibility gate before dependent extension work.

The [task graph](DEPENDENCY_GRAPH.md) defines implementation precedence. The [second pre-implementation audit](PRE_IMPLEMENTATION_AUDIT_2.md) confirms the revised planning status and implementation order. Implementation requires explicit authorization and delivered prerequisites.
