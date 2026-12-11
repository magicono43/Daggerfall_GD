# IMP-042 — PH throne mechanism and rideable lift

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Implement the
Privateer's Hold throne mechanism and rideable lift through ordinary gameplay,
then perform a focused **mod support review and repair the issues found**.
This is the bounded PH-05/06 contribution of IMP-042, with necessary MOVE,
DATA, interaction, presentation and native SAVE integration.

Issuing this file as the implementation assignment authorizes that scope and
proportionate targeted checks. Preparing it starts no implementation, runtime
verification, other agent/chat, acceptance or export. Leave changes uncommitted
for the user's GitHub Desktop workflow.

Read root `AGENTS.md` and use `.agents/skills/implement-increment/SKILL.md`,
`.agents/skills/trace-dfu-behavior/SKILL.md` for the focused source trace, and
`.agents/skills/review-mod-support/SKILL.md` for the concluding review/repairs.
Report reliable EST start/end times and a scope-based estimate. Keep reference,
base and external classic inputs read-only. Main game/UI/tools remain GDScript;
preserve the approved C++ native adapter boundaries and existing toolchain.

## Starting state, authority and prerequisites

Prepared **2026-12-10** against initially clean HEAD
`521a54b5e2e9c456018bf2a5629be12a4c252a34`. Inspect current HEAD/status and interfaces
before editing; preserve later user work. No commit, push, branch switch,
merge/rebase or remote change is authorized.

Start with [IMP-042](../tasks/IMP-042.md), relevant
[IMP-012](../tasks/IMP-012.md) platform delivery and these approved specifications:

- [LOC-015](../../design/systems/LOC/LOC-015.md): triggers, link milestones,
  required-path failure, busy/repeat and bounded chain execution.
- [LOC-016](../../design/systems/LOC/LOC-016.md): authored motion, obstruction,
  endpoint completion and owner-coordinated restoration.
- [MOVE-008](../../design/systems/MOVE/MOVE-008.md) and
  [MOVE-021](../../design/systems/MOVE/MOVE-021.md): carriage/push/crush,
  activation, ordinary-door separation, pause and SAVE.
- Read MOVE-003/004/006/009/010/018/027 as their actual facing, physics,
  posture, detach/fall, interaction and placement boundaries are affected.
  Their roots are `design_docs/design/systems/MOVE/`.
- Applicable approvals in [GAMEPLAY_DECISIONS](../../design/GAMEPLAY_DECISIONS.md),
  especially LOC-015-D01–03, LOC-016-D01–03, MOVE-008-D01–09 and MOVE-021-D02/06/09.
  Use approved GAD-01/02/03/04/07/09/11 in
  [ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  rather than unapproved architecture-review proposals.

Delivered prerequisites are evidence, not blanket new-provider readiness:

- Accepted [IMP-012 platforms](../evidence/IMP-012-ACCEPTANCE-2026-11-25.md),
  [IMP-013 assembly/placement](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md),
  [IMP-019 physical combat](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md) and
  [IMP-023 native reconstruction](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md)
  supply reusable foundations. Actual classic lift composition, compound-motion
  integration and native rider support are **implementation work here**.
- [PH-01 delivery](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md) and
  [source/region/route register](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md)
  supply the real five-block layout, original resources and stable bindings.
- [IMP-042 D1](../evidence/IMP-042-D1-2026-12-03.md) delivers all 58 independent
  ordinary source doors and the separate **231 → 230 bookshelf passage**.
  Preserve those working paths, their guarded authored contacts and native state.
- Later [object utility delivery](../evidence/MAGIC-OBJECTS-2026-12-10.md) supplies
  actual Open/Lock through MOVE/LOC; [archery](../evidence/IMP-041-ARCHERY-2026-12-10.md)
  supplies physical arrows and the original Archer in the current 42-source
  population. These current contributions supersede older blanket missing-magic,
  missing-population and missing-archer descriptions. Recheck relevant callers;
  do not reimplement them or qualify the whole MAGIC/ranged task.

Planning READY does not establish execution completion. Full IMP-042 and its
formal prerequisite/joint gates remain open; this assignment brings forward the
specified mechanism using delivered providers and authorizes narrowly missing
interfaces. Do not wait for unrelated completion of all IMP-033/058, or claim
their parents complete. The user judges the evolving PH slice by ordinary-play
feel; historical M2 room/rat checklists are not this assignment's acceptance scope.

Read the current [LOC mechanism contract](../../../main_project/scripts/loc/MECHANISMS.md),
[platform contract](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md),
[state lifetime policy](../STATE_LIFETIME_POLICY.md),
[combat/impact contract](../COMBAT_IMPACT_STATE_CONTRACT.md), and
[native owners](../SAVE_NATIVE_OWNER_CONTRACT.md),
[reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and
[completion](../SAVE_COMPLETION_CONTRACT.md) contracts. Current lifetime rules
supersede historical completed-chain/receipt retention wording.

## Exact source scope and trace

Enable the remaining graph in **S0000999.RDB / placement-00001**. The existing
source register records these raw inputs; verify them against current bindings:

| Stable record / source address | Model / selector | Raw action | Required next record |
| --- | --- | --- | --- |
| `record-00301 / 32273` | `61027 / C0Z` | Rotation8, axis5, duration18, magnitude144 | `record-00304` |
| `record-00304 / 32083` | `72019 / LXG` | Translation1, axis4, duration104, magnitude224 | `record-00303` |
| `record-00303 / 32131` | `41123 / XXX` | Translation1, axis4, duration104, magnitude224 | Terminal raw target `-2` |

Preserve original placement/record identities, transforms, parameters, target
addresses and provenance. Do not drop 303 to move only 304, replace the chain
with a duplicate debug lift, or conflate it with the bookshelf control.

Trace the actual control, throne/connected object, platform and landing geometry
before naming or animating them. Pin raw trigger flags, local/world axes, pivot,
translation/rotation signs and scale, duration, link dispatch order, busy state
across the whole chain, and forward/return behavior. In the read-only DFU snapshot
`reference_material/daggerfall-unity-1.1.1-cve-2025/`, start with:

- `Assets/Scripts/Utility/RDBLayout.cs`: action construction, rotation/translation
  vectors and `LinkActionNodes`.
- `Assets/Scripts/Internal/DaggerfallAction.cs`: `Receive`, `Play`, `IsPlaying`,
  `Move`, `Duration`, forward/reverse tween and restoration behavior.
- `Assets/Scripts/Game/Player/PlayerGroundMotor.cs`, `Game/PlayerMotor.cs` and
  `Game/PlayerCrush.cs`: support attachment and the limits of source crush evidence.

Use `scripts/data/layout_geometry_frame.gd` as the existing conversion boundary.
DFU duration/20 and rotation magnitude/2048 turns are evidence; establish the
actual translation frame and physical endpoint from current resources, not a
second guessed conversion. The current Y-only bookshelf rotation is insufficient
for 301's different axis. Do not copy recursive unguarded DFU busy traversal.

PROJECT-DATA-D01 allows coherent DFU/project baseline choices and sensible
corrections, with explicit provenance, licensing, replaceability and matching
input guards. Exact vanilla parity is not required. Source/code inspection is
not runtime or original-executable verification. Keep unknown27 and other
unqualified actions/exceptional axes retained and non-executing; this is not a
corpus sweep or authorization to guess their semantics.

## Concrete implementation entry points

Paths in this table are relative to `main_project/`:

| Concern | Current paths / boundary |
| --- | --- |
| DATA admission and motion policy | `scripts/data/mechanisms.gd`, `mechanism_policy.gd`; `content/loc/mechanism_layouts.json`, `mechanism_profiles.json`; `content/move/mechanisms.json` |
| LOC graph, actual geometry and state | `scripts/loc/mechanisms.gd`, `mechanism_persistence.gd`, `dungeon_assembly.gd`, `dungeon_geometry.gd`, `dungeon_support.gd`; `scripts/data/layout_inputs.gd`, `layout_formats.gd` |
| Actual target/activation | `scripts/move/world_interaction.gd`, `interaction_targets.gd`, `placement_authority.gd`; current MAGIC object-door consumer |
| Player carriage and collision | `scripts/move/ground_coordinator.gd`, `mechanism_motion.gd`, `mechanism_collision.gd`, `air_history.gd`, `traversal_motor.gd`; actual view and CHAR activity callers |
| Native physical state | `scripts/move/native_persistence.gd`, `native_history.gd`; `scripts/session/native_local_provider.gd`, `native_local_motion.gd` |
| Runtime scheduling/presentation | `scripts/session/session_shell.gd`, `session_lifecycle.gd`, `scripts/startup/startup_shell.gd`; current local audio and source-mesh presentation |
| Maintained examples | `tests/ph_door_cases.gd`, `platform_cases.gd`, `platform_boundary_cases.gd`, `controlled_mechanism.gd`; `tools/verify_ph_doors.ps1` |

Preparation inspection confirms concrete gaps, not a ready-made lift:

- LOC currently admits selected actions8/30, axis4 terminal rotation and a direct
  Activate30 → rotation pair. It rejects 301's mapping and translations. Its
  `_physics_process` advances selected geometry independently of player carriage.
- MOVE's `bind_mechanism` contract currently accepts one scoped RefCounted
  provider and a single actual upright `StaticBody3D` box with exact shape/transform
  attestation. Its in-memory ground checkpoint reports `native_save_ready=false`.
  The real linked geometry and LOC Node owner need a narrow qualified bridge or
  extension; a controlled fixture is not that production provider.
- `mechanisms-native-v1` stores settled endpoint facts and rejects active motion.
  Current `movement-native-v5` rejects **any bound mechanism provider**, even a
  settled one. Extend both actual native consumers and their joins; removing
  one guard or serializing runtime handles cannot establish rider restoration.
- Some support/climb/target projections are prepared from source geometry.
  Assess affected caches and consumers so moved objects leave no stale support,
  phantom floor, target, sight/projectile obstruction or climb grip behind.

## Required playable result

### 1. Validated action chain through ordinary Explore PH

Use the existing project/title/session path and actual source control through
stock reach, mode and Activate dispatch. Info remains pure; wrong mode, stale
target/scope or blocked access cannot start a chain. No developer console,
special demo scene or test-only activation is the delivered entry point.

Publish replaceable definitions/admission for all three nodes and required links.
Declare source-backed link timing explicitly: DFU dispatches ordinary successor
actions at activation; do not accidentally serialize the three animations by
treating every edge as endpoint completion. Native completion links, if exposed,
must wait for genuine endpoint arrival. Preserve stable independent placement state.

Implement declared repeat/forward/return behavior and chain-wide busy rejection
without implicit queued toggles. In particular, 301 finishing its shorter rotation
must not allow a new conflicting activation while its required translations are
still busy. Duplicate delivery does not start another occurrence. A later genuine
activation remains possible when the authored repeat policy permits it.
Validate required targets/parameters before initial mutation; if a required path
becomes unavailable later, stop/report the affected work while preserving already
committed facts. Bound traversal and reject unsupported cycles/schedules rather
than making this a general scripting or every-action implementation.

### 2. Actual lift physics, carriage and feedback

Coordinate LOC motion and MOVE's single authoritative player capsule using the
existing platform/collision foundations. One eligible interval must advance each
object and rider once. Do not run an independent LOC tween plus a second MOVE
trajectory, parent the player to AV, or write player transforms from the mechanism.
The lift must advance while the player stands still, is elsewhere or detaches;
normal voluntary input is not its clock.

Keep actual source geometry, visuals, support and collision coherent throughout
the path. Preserve both translating records and their authored relationship;
qualify any necessary compound-shape/provider extension rather than replacing
unqualified geometry with a permissive box or disabling shaft collision.
Use bounded swept/substepped motion for the real speed and dimensions.

The player can board, ride, walk relative to the platform, leave at the landing,
jump/walk off and reboard when physically valid. Preserve relative support,
upright pose and resolved facing; apply existing MOVE-009 takeoff inheritance once
and keep fall/landing history correct. Passive carriage supplies no Running
practice/voluntary stride distance; ordinary elapsed CHAR costs still apply.

Apply explicit validated carry/push/crush/obstruction policy under LOC-016 and
MOVE-008. Ordinary blocked geometry stops at its last valid pose and waits for
revalidated clearance; it does not complete early or accumulate catch-up travel.
Distinguish collision-valid carriage/push from actual compression. No universal
all-elevator pass-through, stop-on-contact or lethal rule follows from a model
name or DFU's `BOX` exception. Use representative source tests to qualify the
baseline. Any enabled crush hazard needs the existing full-shape forced-crouch,
CHAR prevention/death and recovery contracts; unsupported lethal mode policies
reject. Return a concrete material gameplay conflict for review rather than
silently redesigning approved mechanics.

Honor real NPC/rigid occupancy and static ceiling/shaft clearance. This assignment
does not require autonomous NPC elevator navigation, but cannot ignore their
solid bodies. Preserve current climb, levitation/Slow Fall and current-location
placement boundaries: support changes detach/revalidate through their owners,
never retain a stale grip or run two player motors. Qualify directly affected
existing modes; report unprovided combinations explicitly.

Freeze eligible motion/timers under pause/focus/load holds, with no resume catch-up.
Check actual calendar/rest entry so time skips cannot bypass an unqualified
moving-geometry boundary; use truthful owner guards where needed. Technical
recovery must preserve independent holds. Present recognizable control/motion,
busy/blocked feedback and source-appropriate positioned sound through existing
AV/UI services; playback callbacks cannot commit motion or links.

### 3. Current-state lifetime and supported native saves

Document each new record's owner, purpose, required consumers and release condition:

| Record | Purpose / consumers | Lifetime |
| --- | --- | --- |
| Validated graph, policy and source compatibility | DATA/LOC; activation, MOVE, AV and SAVE | Locked content/layout incarnation |
| Current pose, endpoint/direction, progress and obstruction | LOC; actual geometry, MOVE and SAVE | Until replaced by current state or visit retirement |
| Relative rider support and point velocity | MOVE; carriage, detach and SAVE | While actual support remains valid; preserve only useful post-detach physical facts |
| Activation/link cursor or uncertain motion acknowledgement | LOC/MOVE; finish only outstanding dispatch/commit consumers | Release once those consumers finish; current one-shot state may remain if gameplay needs it |
| Runtime collider/target/audio bindings | MOVE/AV; current queries and playback | Incarnation/voice retirement; no durable Node/RID |

Do not create cumulative activation/effect receipts, session-long dedup sets,
completed phase trees, arithmetic replay journals or hash-chain compaction.
Use current state, scoped sequence cursors and minimal unfinished work. Lost
acknowledgement after motion commits retries acknowledgement, not elapsed travel.
Old-scope callbacks cannot move or ungate a replacement session.

Extend native SAVE for settled endpoints **and a supported mid-travel lift with
the player riding**, including coherent blocked/waiting motion. Capture current
states of all required nodes, remaining progress/timing, genuinely pending link
work and MOVE's stable relative attachment/physical history. A bound but idle
lift must not disable saving for the whole session. Truly uncertain partial
commit, crush or other unsupported technical work may gate capture with a clear
owner reason until it settles; this is distinct from ordinary ongoing travel.

Preflight validates complete graph/policy/resource compatibility, feasible progress,
pose/attachment consistency and required cross-owner layout/visit/support joins
before replacing the outgoing session. Version changed owner formats explicitly;
no old-save migration or historical receipt reconstruction is required.
Restore LOC geometry/state before MOVE validates exact support/placement, then
rebuild runtime provider/target/AV bindings behind CORE's holds before readiness.
Load emits no fresh activation, link, sound, travel, cost, practice or consequence.
Resume remaining motion only through new eligible simulation. Missing/changed
support cannot attach to a nearby object, choose a fresh arrival or silently
flatten saved state to an endpoint. Rejected preflight preserves the live session.

## Focused verification

Create/extend maintained scoped fixtures and a focused launcher using current
interfaces. Use real owners/input/physics, disposable storage, controlled time/seed
and exact engine/scripts/content/classic/native identities. Recheck existing
fixtures against current lifetimes and scene counts; do not resurrect obsolete
history assertions. Controlled obstructions/fault suppliers supplement actual
PH content and normal entry; they cannot replace the production mechanism.

Current `verify_ph_doors.ps1` declares `-Mode headless|rendered`,
`-Focus doors|mechanism`, `-TimeoutSeconds` (default300). Its existing mechanism
focus is the **bookshelf probe**, not throne/lift qualification. Inspect and
adapt current launchers; do not invent an already-existing lift stage. Record
the exact final commands and input identities. Independent headless and rendered
commands are required for this scope, plus actual separate-process native reading.

Batch compatible assertions around these acceptance cases:

1. Actual source control/links, all three motions/endpoints and declared return
   behavior through ordinary input. Wrong mode/Info/stale activation rejects;
   chain-wide busy and duplicate delivery do not queue or replay. A missing
   required link, unsupported axis/policy or cycle fails before partial readiness.
2. Board/ride/relative walk/landing exit, jump/walk-off/reboard and off-platform
   continuation. Full capsule and source collision remain valid; no phantom
   support, duplicate carriage, passive Running practice or view snapback.
3. Real shaft/ceiling and a controlled solid obstruction: last valid pose, safe
   waiting, no premature completion, and revalidated continuation after clearance.
   Include actual NPC occupancy. Exercise selected policy's push/compression
   boundary without claiming unsupported hazards or mode combinations.
4. Pause/focus/eligible-rate and affected rest/calendar boundaries; no motion or
   time duplication. Inject a lost acknowledgement/required-path failure after
   a committed prefix; retry finishes outstanding work only. Scope retirement
   and duplicate/late callbacks cannot change replacement state or its holds.
5. Stock save/load at endpoints and mid-travel with a rider, plus a blocked state
   and relevant detached physical state. Separate-process cold restore compares
   all required poses, remaining motion, support, player history and current costs/
   practice. Resume without fresh dispatch or offline travel. Incompatible graph,
   missing support or corrupt progress rejects while preserving outgoing play.
6. Rendered actual mechanism/rider/landing, normal prompts and positioned cues.
   Demonstrate the usable upper landing through normal play, without requiring
   climbing/levitation or a survey teleport to substitute for the lift.
7. Focused affected-caller checks preserve the existing 231→230 bookshelf,
   ordinary-door collision/activation and actual Open/Lock consumers. Inspect
   current sight/projectile/support/climb callers and exercise a representative
   changed moving-geometry boundary. Do not expand into all combat/MAGIC suites.

For shared preparation/query changes, assess cost in the complete current PH
composition (five placements, current selected population and door bindings),
using a focused approach/activation/travel course. Keep indexes current without
per-frame catalog copies or rebuilding a full action graph per query. Record
observed before/after costs where a defect is repaired; do not invent a budget
or launch a broad crowd/stress/performance matrix. Reuse evidence only with an
explicit freshness/affected-path assessment.

## Concluding mod support review and repairs

**After implementation, perform the requested focused review and fix findings.**
Trace definitions → schema/references → package/loose precedence → atomic
publication/content lock → real activation/LOC/MOVE/collision/AV/native consumers.
Report it under its own heading with concrete findings, repairs and evidence.

Exercise a valid mechanically different installed override and later loose
override (for example motion timing/travel or declared link milestone within the
supported model), and supported visible/audio customization. Test stable-ID
reorder/addition and independent repeated placement with bounded fixtures; do
not key execution on PH's name, list order, model description or the three stock
record numbers. New content using qualified action/provider families should work
through the same contracts. Arbitrary new executable actions are not implied.

Cover invalid/missing links or resources, nonfinite/out-of-range motion, changed
source/collision guards, unsupported shape/axis/crush policies and unsafe cycles.
Invalid required contributions publish no partial usable catalog and no silent
stock substitute. Source corrections match intended input and preserve later
mod/loose winners. Pure inspection does not activate, advance time or mutate RNG.
Locked content remains captured for the session. Native compatibility uses the
actual effective policy, graph, geometry and support facts; incompatible overrides
reject without silently resetting the lift/rider. Add maintained coverage at any
missed boundary, recheck repaired behavior and prove completed work is released
over repeated legitimate uses rather than retained to an eventual cap.

## Limits and completion evidence

No general trap/damage/teleport/puzzle engine, unknown-action execution, global
RDB requalification, universal compound-body framework, autonomous NPC lift-route
planner, full exterior/exit/reset, automap, lighting/music system, whole-dungeon
route qualification, campaign opening or unrelated MAGIC work is assigned.
Keep current layout/visit retirement correct and declare the ordinary fresh-state
contract for the future reset owner; do not fabricate delivery of PH-21.

**Comprehensive feature/project checkpoints, broad regression/integration,
stress/performance/platform/corpus sweeps and Windows debug/release exports remain
deferred, awaiting explicit user instruction and authorization of that scope.**
The implementation, mod review and its repairs do not authorize those checks.
No whole IMP-042, PH row, milestone or user acceptance follows automatically.

Update IMP-042 execution evidence, the actual LOC/MOVE/SAVE contracts and affected
prerequisite/PH links. Change backlog/readiness only if their status really changes;
preserve approval history and prior deferred gates. Distinguish implemented,
targeted-verified, source-inspected, unavailable and user-accepted work. Deliver
changed files, exact checks/source identities, source trace/provenance, mod-review
findings/fixes, supported SAVE inventory and remaining integration limits.

Give a short human route identifying the real control, approach, boarding surface,
upper landing and return behavior, with reviewed captures where helpful. Survey
entries may aid diagnosis, but are not the only demonstration. Clean understood
inactive reproducible outputs under [RUN_ARTIFACT_CLEANUP](../RUN_ARTIFACT_CLEANUP.md),
preserving compact reports, unique inputs, reviewed captures and active/unrelated
roots. Record cleanup. Leave all changes uncommitted for user review.
