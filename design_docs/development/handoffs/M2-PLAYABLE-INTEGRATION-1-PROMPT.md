# Proposed P1 assignment — normal launch to the maintained M2 walking room

**Prepared for review, not dispatched.** This prompt authorizes work only when
the user explicitly issues it as an implementation assignment. Do not start P2–P5,
accept IMP-024/M2, or run a comprehensive checkpoint/export from this preparation.
P1 is an integration label under the existing M2 owners, not a new approved IMP ID.

## Objective and delivered experience

Implement P1 from [the playable-build plan](../PERSISTENT_PLAYABLE_BUILD_PLAN.md).
Run `main_project/project.godot` normally, finish setup, choose a clearly labelled
**Start M2 Encounter** action and walk in the existing textured Privateer's Hold
opening-block area. Stock look, collision, pause/settings/resume, return to title,
fresh re-entry and safe recovery must work through the same application path.
This becomes the maintained build that later receives save/load, combat and loot.

Use an explicitly authored, validated M2 actor/session. Keep New Game's creator
and current full-entry limitation honest. Do not silently submit a default
character as completed CORE-011/012. Full grants/opening quests remain IMP-036/M3.
Do not add a standalone executable, worldless mode or alternate player controller.

## Required reading and delivered prerequisites

Read root `AGENTS.md`, the linked plan,
`design_docs/development/ROADMAP.md`, M2 in
`design_docs/development/MILESTONES.md`,
`design_docs/development/IMPLEMENTATION_READINESS.md` and applicable task scopes:

- Task cards in `design_docs/development/tasks/`:
  [IMP-002](../tasks/IMP-002.md), [IMP-012](../tasks/IMP-012.md),
  [IMP-013](../tasks/IMP-013.md), [IMP-014](../tasks/IMP-014.md),
  [IMP-016](../tasks/IMP-016.md), [IMP-061](../tasks/IMP-061.md),
  [IMP-024](../tasks/IMP-024.md) and [IMP-036's boundary](../tasks/IMP-036.md).
- `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`: GAD-01/02/03/05/
  06/07/10/11/12; `design_docs/design/systems/DEV/DEV-014.md`.
- Delivery evidence in `design_docs/development/evidence/`:
  [IMP-013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md),
  [IMP-012](../evidence/IMP-012-ACCEPTANCE-2026-11-25.md),
  [IMP-016](../evidence/IMP-016-ACCEPTANCE-2026-11-24.md),
  [IMP-014](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md),
  [IMP-061](../evidence/IMP-061-ACCEPTANCE-2026-11-23.md),
  [IMP-024 Increment 1](../evidence/IMP-024-INCREMENT-1-ACCEPTANCE-2026-12-01.md)
  and the latest [Increment-2 room repairs](../evidence/IMP-024-INCREMENT-2-2026-12-01.md).
- Existing owner contracts: `main_project/scripts/loc/DUNGEON_MARKERS.md`,
  `main_project/scripts/loc/LOCATION_ASSEMBLY.md`,
  `main_project/scripts/av/VIEW_COMPOSITION.md`, and the
  applicable movement/activity contracts referenced by IMP-012/016.

At preparation HEAD `0cbb11d`, the underlying component contributions are
delivered in their recorded scopes; IMP-024 Increment 1 is accepted and Increment
2/room repairs are available with recorded user review still open. Full IMP-024,
local audio, settled SAVE preview and M2 joint acceptance remain pending. Confirm
actual HEAD/worktree and source/input availability before editing. Preserve user
work. Planning READY or old test passes alone do not prove a prerequisite.
Use the repository's `implement-increment` workflow when this assignment is
issued, retaining the focused verification and explicit deferred ledger below.

## Entry points and necessary repairs

Start with these actual files/callers; all paths are repository-relative:

- `main_project/project.godot`, `main_project/scenes/startup.tscn`,
  `main_project/scripts/startup/startup_shell.gd`,
  `main_project/scripts/startup/startup_controller.gd`,
  `main_project/scripts/startup/provider_boundary.gd`.
- `main_project/scripts/session/session_shell.gd`: `synchronize_startup`, `request`,
  `render`, `native_gameplay_view`;
  `main_project/scripts/session/session_lifecycle.gd`: `request`, baseline,
  `complete_readiness`, placement requirement and cleanup.
- `main_project/scripts/session/session_provider.gd`,
  `main_project/scripts/session/native_local_provider.gd`,
  `main_project/scripts/session/native_local_motion.gd`;
  `main_project/scripts/time/calendar_clock.gd`.
- `main_project/scripts/world/local_session.gd`,
  `main_project/scripts/loc/location_assembly.gd`,
  `main_project/scripts/loc/dungeon_assembly.gd`,
  `main_project/scripts/move/placement_authority.gd`,
  `main_project/scripts/move/ground_coordinator.gd`.
- Diagnostic reference only: `main_project/tests/room_review_cases.gd`,
  `main_project/tests/player_attack_cases.gd`,
  `main_project/tests/physical_settlement_cases.gd`,
  `main_project/tests/room_review_resources.json`, and
  `main_project/tools/review_room.ps1`.

Implement a production entry coordinator and normal DATA-published scenario
definition/resource declarations. Reuse the source-block identity `packs/classic#block-1094`
(`S0000999.RDB`), source location `packs/classic#place-04310`, established marker,
placement policy, texture baseline and owner interfaces. Give the scenario its
own stable production definition key; the test package key is not a shipping API.
Retain source-record identities and the documented DFU north-facing baseline.
No claim of original-executable facing or complete Privateer's Hold is permitted.

Move only the required authored metadata/initial actor policy/resource inventory
into production publication, with validation, provenance and normal mod/loose
override precedence. Do not move test setup that writes packages, tunes hit
chances/damage, grants arbitrary possessions, injects controlled providers or
hides chrome. Runtime must start with no `--startup-fixture` and must not load
test scripts or `.runs` outputs. Classic/reference bytes stay read-only/external.
Retain unknown action codes and exceptional-axis provenance as non-executing or
pending-owner metadata under AGENTS policy. Do not delete source records to make
the room pass or qualify action execution from structural import.

Preflight the captured scenario/content before replacement. Use real CORE clean
baseline and TIME initialization, CHAR actor validation and current LOC/MOVE
preparation/placement. WORLD currently allows `initialize_local` only after
ready; add a checked fresh-entry operation boundary so context can initialize
while gameplay remains gated. Do not fake ready to initialize WORLD. P1 needs
an explicit bounded dungeon visit projection; dungeon native serialization and
restore dispatch remain P2. Fail missing required context instead of inferring
it from a rendered mesh.
Keep fresh-context validation distinct from native support: P1 must not make
unsupported dungeon snapshots appear loadable before P2's owner/dispatch work.

Bind walking to real CHAR traits/voluntary state and already-settled TIME through
the existing motion bridge. Preserve clock/proof custody and batching. Explicitly
reject required effects/other unsupported collaborators rather than returning
generic permissive defaults. UI/AV then prepare HUD/view and perform a checked
fresh reveal. Current native reveal uses `_native_reveal_scope`; reuse/refine
shared readiness without forging a native completion packet or hiding recovery.

CORE owns lifetime/gates, WORLD visit/access, LOC layout/collision, MOVE pose,
CHAR actor/vitals, ITEM any possessions, DATA definitions and AV/UI presentation.
Keep new orchestration small. No second stores, owner mutation via UI or copied
combat logic. No library, native adapter or toolchain change is expected.

## Player-visible acceptance

1. Normal project launch and configured source reach the same existing title.
   Start M2 Encounter is discoverable and identifies its limited authored scope.
2. Selection enters covered initialization and reveals the actual textured area
   only after required context, collision, capsule commitment, runtime and HUD/
   input/view readiness. No movement, falling, AI or gameplay time runs early.
3. Stock WASD/look and collision work. Pause/settings hide the gameplay HUD as
   already specified; resume accepts fresh input and keeps the actual pose.
4. Repeated redraw/settings changes never expose placeholder shell controls over
   live play; independent recovery holds still expose their controls.
5. Return to title retires the actor, geometry and scoped callbacks. Re-enter
   without duplicate bodies, stale input, old holds or extra initialization.
6. Missing scenario/resource, invalid placement and cancellation/stale completion
   fail through existing CORE preflight/cleanup/recovery rules. No arbitrary spawn
   or false ready state; failed preflight preserves a live session where applicable.
7. A bounded DATA override visibly changes an allowed scenario parameter and
   retains attribution; invalid required references reject publication/preflight.
8. Save, loot and live-opponent availability accurately state P1's limits.
   Existing static punch behavior may remain only with its real required bindings;
   P1 does not promise combat. Use the existing persistent development storage
   policy for ordinary play; test roots remain disposable and isolated.

## Proportionate verification and completion evidence

Implement maintained **focused** independent headless and rendered checks for this
production entry and directly affected callers, with disposable roots, fixed
inputs and explicit expected/actual assertions. These should select the real
menu/scenario provider, not replace it with a successful test provider. Inject
failures only at the boundary under test. Do not run an entire historical course
just to reach its review hook.

Headless: gated ordering, actual capsule/pose, ordinary TIME/CHAR walking,
pause/resume, re-entry retirement, missing inputs, placement failure and obsolete
callbacks. Rendered: actual title action, loading coverage/reveal, textures/HUD,
stock input/control handlers, recovery visibility and one reviewed capture.
Record a short ordinary-play human checklist separately from simulated input.

Because startup/publication changes, make one focused uncontended observation
with the complete current adapter composition and the selected block's real
resources. Measure preparation/entry and check narrowly that queries/preparation
are reused correctly. Small fixtures alone do not establish scaling; this is not
a full-catalog performance sweep or a new performance budget.

Existing diagnostic commands, inspected at preparation, are
`tools/review_room.ps1 -SmokeTest -Headless -ClassicSource C:/Games/Daggerfall/arena2`
and its rendered form without `-Headless`. They exercise the old review provider;
they cannot establish P1 acceptance. Add/document the new focused production
selection rather than claiming a nonexistent suite already exists. Run old
affected checks only when the actual changes warrant them.

Carry forward pending P2 dungeon native save/character allocation, P3 active AI/
native histories, P4 corpse retrieval/persistence, P5 spatial audio/settled preview,
M3 full creation/opening and M2 joint acceptance. Comprehensive checkpoints,
broad matrices/corpus sweeps and all Windows exports are **deferred, awaiting
explicit user instruction and authorization for their specific scope**.

Update the integration delivery evidence, affected task/owner contracts and
current loop record with actual implemented/verified/controlled/pending facts.
Record source/build/input identities, limitations, checks and reviewed captures.
Clean only understood inactive disposable outputs under the cleanup guide; retain
compact reports and necessary evidence. Report changed files and timing. Leave
changes uncommitted for GitHub Desktop review; do not commit/push/switch branches,
start another chat/agent or advance the next increment.
