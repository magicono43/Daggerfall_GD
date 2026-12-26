# Planning, evidence and verification

[Systems](README.md#systems) · [Tasks](TASKS.md) · [Architecture and contracts](CONTRACTS.md)

Start with the assigned task and its opening updates. Use section links for
specific questions. Check the top of each record for later decisions, especially
when reading older plans. Planning readiness, implementation, verification and
user acceptance are separate.

## Planning and gates

| Question | Where to look |
| --- | --- |
| Which slice comes next? | [Roadmap](../development/ROADMAP.md) · [Critical path](../development/ROADMAP.md#critical-path) · [Implementation sequence](../development/IMPLEMENTATION_READINESS.md#implementation-sequence) |
| What does this task cover? | [Backlog](../development/TASK_BACKLOG.md) · [Scope and handoff](../development/TASK_BACKLOG.md#scope-and-task-handoff) · [Exclusions](../development/TASK_BACKLOG.md#recorded-exclusions) |
| How should delegated work be coordinated? | [Agent delegation](../development/AGENT_DELEGATION.md) |
| What must already work? | [Dependency graph](../development/DEPENDENCY_GRAPH.md) · [Direct prerequisites](../development/DEPENDENCY_GRAPH.md#direct-task-prerequisites) · [Cycles and staged checks](../development/DEPENDENCY_GRAPH.md#runtime-cycles-and-staged-checks) |
| Which gates remain? | [Readiness](../development/IMPLEMENTATION_READINESS.md) · [Per-task review](../development/IMPLEMENTATION_READINESS.md#per-task-review) · [Acceptance and execution gates](../development/IMPLEMENTATION_READINESS.md#acceptance-and-execution-gates) |
| Which milestone applies? | [Milestones](../development/MILESTONES.md) · [M1](../development/MILESTONES.md#m1) · [M2](../development/MILESTONES.md#m2) · [M3](../development/MILESTONES.md#m3) · [M4](../development/MILESTONES.md#m4) · [M5](../development/MILESTONES.md#m5) |
| What did the planning audit establish? | [Second audit](../development/PRE_IMPLEMENTATION_AUDIT_2.md) · [Per-task planning and execution distinction](../development/PRE_IMPLEMENTATION_AUDIT_2.md#per-task-planning-and-execution-distinction) |

## World and travel

- [M3 plan and opening updates](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md) · [Assignment order](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#delivery-order) · [M3 dependencies](../development/DEPENDENCY_GRAPH.md#m3-delivery-order)
- [Playable locations](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#playable-world-locations) · [Local maps and World Map](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#local-maps-and-world-map) · [Fast Travel](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#fast-travel) · [Later providers](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#providers-and-later-work)
- [Outdoor civilians](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#outdoor-civilians) · [Placed people and services](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#placed-people-and-services) · [Names and property](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#names-and-property)
- [Evidence for each assignment](../development/M3_WORLD_LOCATIONS_AND_TRAVEL.md#evidence-for-each-assignment) · [Native continuation](CONTRACTS.md#native-save-and-restore)

## Privateer's Hold

- [Review and updates](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md) · [Dungeon data](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#what-the-dungeon-data-actually-contains) · [Work packages](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#reviewable-work-packages)
- [Layout and doors](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#layout-doors-and-secrets) · [Population and combat](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#population-and-combat) · [Items and recovery](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery) · [Continuation and acceptance](../development/PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance)
- [Dependency review](../development/PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md) · [Playable build plan](../development/PERSISTENT_PLAYABLE_BUILD_PLAN.md) · [Startup trace](../development/PERSISTENT_PLAYABLE_BUILD_PLAN.md#normal-startup-and-session-trace) · [Player loop](../development/PERSISTENT_PLAYABLE_BUILD_PLAN.md#player-loop-map)

## Finding evidence

Follow the links in the relevant task and delivery records first. For a known
ID, filter [evidence](../development/evidence/) and [handoff](../development/handoffs/)
filenames from the repository root. Some work is named by topic or PH number.
Check the linked report's inputs, limits and acceptance record before reuse.
A handoff describes an assignment and cannot prove its outcome.

```powershell
Get-ChildItem -Path design_docs/development/evidence,design_docs/development/handoffs `
    -Filter '*IMP-026*' -File -Name
```

## Verification and profiling

Check [authorized scope](../../AGENTS.md#explicit-user-authorization-for-comprehensive-verification)
before running anything. These links grant no additional permissions.

| Need | Where to look |
| --- | --- |
| Choose focused checks | [Targeted verification](../development/TARGETED_VERIFICATION.md) · [Fixtures and launchers](../../main_project/tests/README.md) |
| Inspect an existing run | [Read verification output](../development/TARGETED_VERIFICATION.md#read-verification-output) · [Saved report examples](../../main_project/tests/README.md#inspect-saved-verification-output) · [Evidence reuse](../development/TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10) |
| Plan a performance check | [Cost levels](../development/PERFORMANCE_ENGINEERING.md#choose-the-smallest-useful-check) · [Local profiling](../development/PERFORMANCE_ENGINEERING.md#local-profiling) · [Pick a comparison](../development/PERFORMANCE_ENGINEERING.md#pick-a-comparison) |
| Investigate a specific cost | [Rendering and pools](../development/PERFORMANCE_ENGINEERING.md#check-rendering-and-bounded-pools) · [DATA publication](../development/PERFORMANCE_ENGINEERING.md#inspect-data-publication) · [Hitches](../development/PERFORMANCE_ENGINEERING.md#investigate-a-hitch-in-ordinary-play) · [Fixed courses](../development/PERFORMANCE_ENGINEERING.md#compare-a-fixed-course) · [Growth](../development/PERFORMANCE_ENGINEERING.md#growth-and-work-guards) |
| Preserve evidence and clean up | [Isolated runs](../development/TARGETED_VERIFICATION.md#isolate-runs-and-retain-evidence) · [Default retention policy](../development/RUN_ARTIFACT_CLEANUP.md#default-retention-policy) |
