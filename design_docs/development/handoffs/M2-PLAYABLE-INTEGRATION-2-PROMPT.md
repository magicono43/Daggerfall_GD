# P2 assignment — persist the maintained M2 walking room

**Prepared for another chat; implementation is not dispatched by preparation.**
When the user issues this file as an implementation assignment, implement P2
from [the playable-build plan](../PERSISTENT_PLAYABLE_BUILD_PLAN.md). P2 is an
integration label under existing owners, not a new IMP ID. Do not start P3–P5,
create another chat/agent, accept IMP-024/M2 or run a comprehensive checkpoint/export.

## Objective and delivered experience

Extend the same normal project/title/**Start M2 Encounter** path delivered in P1:
enter the textured opening block, walk and turn, save through the stock UI, quit
normally, launch a fresh process, choose Load Game and continue at the saved pose
with the same actor, pools, possessions/custody and calendar/activity clocks.
A rejected load preserves the outgoing session; a failed overwrite preserves
the committed slot. Durable progress must work in ordinary persistent development
storage, without fixture flags, generated test packages or `.runs` dependencies.

P1 is explicitly user-accepted on 2026-12-02; see
[acceptance](../evidence/M2-PLAYABLE-P1-ACCEPTANCE-2026-12-02.md) and
[delivery](../evidence/M2-PLAYABLE-P1-2026-12-02.md). This acceptance does not invent
individual physical-device/checklist results or accept parent IMP-024/M2.
At handoff preparation HEAD is `5bf238047161d0487214694933a12eb58f20dc3f`;
the worktree was clean before this acceptance/handoff documentation. Confirm
actual HEAD/worktree and preserve user work before editing.

## Required reading and delivered prerequisites

Read root `AGENTS.md`, the linked plan's P2 scope, M2 in
`design_docs/development/MILESTONES.md`, current
`IMPLEMENTATION_READINESS.md`, and `main_project/scripts/session/M2_ENTRY.md`.
Use the repository `implement-increment` skill. Read relevant sections rather
than loading the entire historical design catalog.

- Task cards: `design_docs/development/tasks/IMP-017.md`, `IMP-018.md`,
  `IMP-022.md`, `IMP-023.md`; P1's IMP-013/061 placement and IMP-024 view contracts
  remain applicable. IMP-036/M3 still owns full creation/grants/opening quests.
- Accepted prerequisite contributions:
  [IMP-017](../evidence/IMP-017-ACCEPTANCE-2026-11-28.md),
  [IMP-018](../evidence/IMP-018-ACCEPTANCE-2026-11-28.md),
  [IMP-022](../evidence/IMP-022-ACCEPTANCE-2026-12-01.md),
  [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md).
  The [IMP-023 repair evidence](../evidence/IMP-023-MOD-SUPPORT-REPAIR-2026-12-01.md)
  is important: native inventory capability and saved physical-policy/provenance
  consistency were repaired before teardown. Preserve both protections.
- Governing contracts in `design_docs/development/`:
  `SAVE_CAPTURE_FORMAT_CONTRACT.md`, `SAVE_PUBLICATION_RECOVERY_CONTRACT.md`,
  `SAVE_SLOT_WORKFLOW_CONTRACT.md`, `SAVE_PREFLIGHT_CONTRACT.md`,
  `SAVE_RECONSTRUCTION_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`,
  `SAVE_COMPLETION_CONTRACT.md`, `ITEM_PERSISTENCE_CONTRACT.md` and applicable
  `ITEM_CONSTRUCTION_CONTRACT.md` / `ITEM_EQUIPMENT_CONTRACT.md` sections.
- Approved GAD-01/02/03/04/05/06/07/10/11/12 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`; relevant
  linked SAVE/CORE/ITEM specifications in the task cards, especially native
  identity, settled capture, exact-generation preflight, reconstruction and final
  readiness. `design_docs/design/systems/DEV/DEV-014.md` governs focused checks.
- Existing `main_project/scripts/move/PLACEMENT.md`, `time/README.md`,
  `loc/LOCATION_ASSEMBLY.md`, `loc/DUNGEON_MARKERS.md` and
  `av/VIEW_COMPOSITION.md` describe the real physical, clock and view boundaries.

P1 evidence is 67 headless /69 rendered assertions plus a two-assertion invalid
reference publication check, an agent-operated normal-launch smoke and reviewed
captures. Those passes establish their recorded source/input scope, not P2 native
support. Accepted inventory/SAVE/native exterior components supply reusable
interfaces; fresh dungeon context, fresh character allocation and the P2 round-trip
are the work to deliver, not prerequisites to assume already complete.

## Actual entry points and necessary integration

All paths below are repository-relative; `res://` begins at `main_project/`.

- `main_project/project.godot`, `scenes/startup.tscn`,
  `scripts/startup/startup_shell.gd`, `startup_controller.gd`,
  `provider_boundary.gd`: maintain normal launch, full adapter composition,
  content lock and persistent development storage policy.
- `main_project/content/scenarios/m2.json`, `m2_layout.json`,
  `m2_resources.json`; `scripts/data/m2_scenarios.gd`, `m2_layout_inputs.gd`:
  production DATA definitions, normal MOD/loose attribution and validation.
- `main_project/scripts/session/m2_entry_provider.gd`: fresh actor/geometry,
  scope/lighting lifetime and current capture rejection. `session_shell.gd`:
  `m2_walking`, Save/Quicksave restrictions, picker, fresh/native UI/input/reveal.
- `main_project/scripts/session/native_local_provider.gd`:
  `save_target_context`, capture/restore profiles, completion validation/runtime,
  inventory and presentation preparation. `native_local_motion.gd` retains
  the actual CHAR/TIME/MOVE proof bridge. `session_lifecycle.gd` retains CORE
  operation/gate authority and one terminal outcome.
- `main_project/scripts/world/local_session.gd`: `initialize_fresh`,
  `validate_fresh`, `save_validate`, owner capture/reconstruction and
  `_build_geometry`. `scripts/loc/location_assembly.gd` selects RMB by an `area`
  field; the RDB dungeon branch currently uses its absence. Do not accidentally
  route a dungeon through RMB assembly.
- `main_project/scripts/char/actor_state.gd`, `char/native_persistence.gd`;
  `scripts/item/construction_owner.gd`, `item/persistence.gd`, `item/native_state.gd`;
  `scripts/move/native_persistence.gd`, `placement_authority.gd`,
  `ground_coordinator.gd`; `scripts/time/calendar_clock.gd`.
- `main_project/scripts/save/capture_coordinator.gd`,
  `publication_catalog.gd`, `publication_job.gd`, `restore_preflight.gd`,
  `reconstruction.gd`, `completion.gd`, `slot_picker.gd`, `slot_picker_view.gd`;
  `scripts/ui/inventory_views.gd` and the selected stock inventory view.
- Diagnostic reference only: `main_project/tests/m2_entry_cases.gd`,
  `native_room_cases.gd`, `native_completion_cases.gd`,
  `native_restore_mod_cases.gd`. Reuse qualified owner APIs; do not turn test
  actors, generated packages, controlled providers or fixed character `1` into
  the normal game path.

### 1. Stable fresh character identity and real ITEM baseline

Establish CHAR-owned stable save-character allocation under the existing leased
storage and identity contracts. Distinguish the durable save character's canonical
nonzero uint64 string from actor key `player`, CORE session scope and SAVE's slot/
generation IDs. `publication_catalog.allocate(character, label, overwrite)`
currently allocates slot/generation for an already known character; it does not
allocate that character. Do not pass a constant, label, timestamp or transient
session ID as the persistent character identity, or add a second save catalog.

Choose/document the minimal owner allocation/storage contract needed for distinct
fresh characters across relaunches, failures and existing saved characters.
Revalidate actual authority/lease; retain admitted outcomes on retry. Load and
later saves preserve the same character instead of allocating a replacement.
Define and verify the failure/nonreuse policy; do not derive it from UI row order.

Compose real ITEM requester contexts, an explicit empty initial inventory and
the required stock inventory/equipment bindings so capture/UI/native restoration
have real owners. P1 grants no possessions: empty custody is a valid starting
case, not permission to import review gear or run M3 grants. ITEM owns IDs,
collections, arrangements and receipts; CHAR owns actor/pools and UI projects them.

### 2. Qualified dungeon snapshot and reconstruction

P1 intentionally uses `world-dungeon-visit-v1` for fresh entry, while native
`world-local-native-v1` validates exterior only. Implement the bounded dungeon
native context and correct LOC restore dispatch together. Save explicit original
visit/reset/access/discovery/static environment facts and stable layout/content
references. Restore saved MOVE position/facing/capsule and qualified motion
history against reconstructed geometry; never choose a fresh opening marker,
repeat discovery/grants or infer context from a visible mesh.

Keep old supported exterior saves loadable through their real path. Record schema,
capability and compatibility/migration policy explicitly. Missing/changed required
definitions reject before teardown or use an existing owner-approved migration;
do not silently substitute another layout. Retain ordinary required inventory
factory checks and exact physical-policy/provenance validation.

The opening remains `packs/m2#opening-room`, source block
`packs/classic#block-1094` (S0000999.RDB), source location
`packs/classic#place-04310`. Preserve source-record identity, unknown action and
exceptional-axis provenance under AGENTS policy. Structural metadata is not action
execution/state readiness. P2 does not enable mechanisms, doors or more areas.

### 3. Complete settled capture and walking-only load completion

Enable Save/Quicksave through existing policy, picker, capture, bundle, publication
and recovery interfaces only after the required composition works. Keep truthful
availability while developing; changing a disabled label or `requirements.save`
alone does not establish capture. Use the same real owners for fresh and loaded
sessions and re-save/load continuation.

SAVE requires `base/character`, `base/movement`, `base/world`, `base/rules`, TIME
and ITEM, plus every actually enabled durable owner. It supplies TIME/ITEM itself.
P1 has no combat binding, while the current native completion provider assumes a
physical/player rules configuration and inventory. Qualify an explicit bounded
walking-only capture/completion composition through the responsible owners.
Do not omit mandatory rules, forge combat configuration/history, inject a
successful provider or enable combat just to satisfy a saved-payload assumption.
Reject unsupported required effects/AI/quest/property/other extensions precisely.

Capture only a real settled boundary: reconcile actual performed MOVE/CHAR work
through its owner before capture, preserving proofs, costs, clocks and retry
custody. Reject unsupported unresolved work. Do not clear activity histories,
drop debt, fake settlement, advance time to manufacture readiness or save mutable
live references. Preserve detached snapshots and exact-generation publication.

Retain and validate the stable scenario/capability identity needed to select this
walking-only composition on cold load through owner-defined saved records and
preflight. Do not infer it from a rendered mesh, current menu choice, an empty
enemy list or a filename. Scope presentation/runtime capabilities to the restored
session and actual resolved content before permitting reveal.

P1 fixed an absolute-calendar/activity-domain integration defect: TIME's checked
`fresh_actor_clock` supplies elapsed milliseconds; the actual year-405 world
calendar remains absolute. Native load must preserve saved CHAR/MOVE endpoints,
sub-microsecond remainder and serial, and rebind to already-settled TIME without
resetting/rebasing clocks or re-running the fresh baseline.

Restore ordinary inventory/HUD, actual view/input and the bounded presentation
lighting as well as geometry. Lighting currently belongs to fresh P1 entry;
loaded sessions need a checked presentation lifetime too. Reuse shared view/
recovery logic, real completion attestations and source-published scenario
presentation; no forged native packets, blanket hold/window clearing or hidden
recovery. A loaded P2 session must support walking, menus, save-again and retirement
with the same capability limits as fresh P2.

## Player-visible acceptance

1. Normal launch/setup/title/M2 entry retains P1 walking/look/collision and honest
   New Game behavior. Stock Save is available for the qualified P2 session.
2. Walk and turn away from the opening, allow/obtain a genuinely settled capture,
   save a named slot, then quit through normal controls. In a fresh process using
   that same storage/content, Load Game shows the slot and restores the saved
   body pose and view facing, actor/name/pools, inventory/custody, calendar,
   performed clocks and retained identity. Actual walking resumes.
3. Save the loaded session again and reload it; no new actor/character identity,
   grants, inventory, clock baseline, visit or duplicate geometry is created.
   Independent fresh M2 sessions receive distinct valid character identities.
4. Pause/settings/resume, return/title/re-entry, HUD/view modes and recovery remain
   usable. Save/overwrite cancellation leaves the current session/slot unchanged.
   Manual and quick operations follow the existing current-character policies.
5. Missing/incompatible required payloads/content, unsupported collaborators,
   obsolete callbacks and unqualified native inventory factories reject through
   real preflight without outgoing teardown. A late geometry/placement/completion
   failure stays covered and cleans safely. Failed overwrite/publication preserves
   the last committed generation and supports the existing recovery policy.
6. Old supported exterior snapshots still load, walk and re-save. Data-only
   scenario/allowed presentation overrides retain stable identity/attribution;
   invalid required references reject. Document the allowed compatibility cases.
7. Preview may use the approved unavailable-preview placeholder. No P3 opponent/
   combat, P4 loot, P5 spatial audio/settled world preview or full M3 opening is
   claimed from this persistence integration.

## Focused verification and delivery evidence

Add maintained **focused independent headless and rendered** production-selection
checks with disposable roots, fixed inputs, explicit expected/actual assertions
and a real separate writer → process exit → cold reader. Select the stock M2
action, Save/Load controls and owner provider; do not prebuild the successful
generation with a test provider or bypass publication/preflight/completion.
Drive failures only at the boundary under test.

Cover the acceptance above proportionately: fresh character allocation/retry and
distinct entries; empty ITEM baseline; exact-generation round-trip; walking/view/
TIME/CHAR continuation; save-again; failed overwrite and rejected-load preservation;
stale work and late placement recovery; and one directly affected exterior
compatibility route. Independently render the real save/load UI, covered loading,
restored textures/lighting/HUD/input and recovery; review one useful capture.
Provide a short ordinary-play human checklist separate from simulated controls.

Current P1 commands exist:

```powershell
& ./main_project/tools/verify_m2_entry.ps1 -Mode headless
& ./main_project/tools/verify_m2_entry.ps1 -Mode rendered
& ./main_project/tools/verify_m2_entry.ps1 -Mode headless -InvalidReference
```

These assert P1's current save-unavailable boundary and are not P2 acceptance.
Update/add the actual production persistence selection and document its real
command. Preserve historical P1 evidence. Do not run an entire historical course
just to reach its review hook; reuse fresh evidence where inputs still match and
add narrow affected-boundary selections when necessary.

If shared startup/publication/query paths change, make one focused uncontended
observation with the complete current adapter composition and selected block's
real resources; verify narrow preparation/query reuse. Do not infer scaling from
small fixtures, invent a new performance budget or perform a corpus sweep.

Comprehensive feature/project checkpoints, broad regression/integration/stress/
performance/platform matrices, corpus sweeps and **all Windows debug/release
exports are deferred, awaiting explicit user instruction and authorization for
their specific scope**. Assignment acceptance criteria, historical exports and
the increment skill do not authorize them.

Update P2 integration evidence, affected SAVE/CHAR/ITEM/WORLD/MOVE/session/data/view
contracts and current loop/backlog/readiness records with actual source/build/
input identities, real/controlled providers, results, reviewed capture, remaining
limitations and the existing deferred ledger. P1 is accepted; do not reopen its
human acceptance as a prerequisite or claim new individual human passes. Preserve
IMP-017/018/022/023 acceptance and IMP-024/M2 joint gates. Clean understood inactive
isolated outputs under `RUN_ARTIFACT_CLEANUP.md`, retaining compact evidence and
unique inputs. Report changed files/timing and leave changes uncommitted for
GitHub Desktop review. Do not start P3 or another agent/chat.
