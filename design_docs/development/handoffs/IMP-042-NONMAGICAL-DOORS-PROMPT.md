# IMP-042 D1 — Production nonmagical doors and Privateer's Hold secret passages

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**.
Issuing this file as the implementation prompt authorizes the bounded scope and
necessary focused framework/integration changes below. Preparing it starts no
implementation, other agent/chat, runtime verification or export. Leave changes
uncommitted for the user's GitHub Desktop workflow.

## User direction and objective

The user generally likes PH-01's visible geometry but cannot explore much because
the review landings are confined by closed doors. The user now chooses a
**bounded nonmagical door increment under IMP-042, including the secret doors
needed to explore Privateer's Hold, with magic explicitly deferred**.

**Deliver a production capability through the ordinary game.** Privateer's Hold
is its first real content consumer and review environment. This must not end as
an independent test implementation, special door-demo scene, debug activation
button, fixture-only provider or implementation usable only by this dungeon.
Build at the established domain boundaries, with shared current-state interfaces
that later NPC, COMBAT, MAGIC, QUEST and SAVE integrations can consume where
applicable. Synthetic fixtures supplement the real game; they do not replace it.

The user is judging the vertical slice by feel, increment by increment. Current
feedback and this assignment control scope. Mostly ignore historical M2 room/rat
checklists. Reuse their delivered methods and real owners without restoring the
rat or its old gameplay loop. Positive PH-01 feedback is not a recorded formal
acceptance or proof of full traversal readiness.

Keep the normal project/main-scene/title/session entry. **Explore Privateer's
Hold** must let the player operate actual source doors and reach more real
geometry on foot. Existing survey entries may remain useful review aids; they
cannot substitute for functioning doors or be the only way to demonstrate them.

## Scope authorization and prerequisites

Read [IMP-042](../tasks/IMP-042.md). Its full scope remains blocked by unfinished
**IMP-033** (casting/delivery) and **IMP-058** (effect defense/lifetime/restore).
**The user explicitly authorizes bringing this bounded nonmagical contribution
forward without implementing those tasks first.** This is a scoped sequencing
decision, not removal of their formal dependency edges or permission to claim
full IMP-042 complete. Do not ask again merely because those two remain missing.

Delivered prerequisites are accepted in their documented scopes:

- [IMP-013 acceptance](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md): LOC assembly,
  stable bindings and actual MOVE placement.
- [IMP-019 acceptance](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md): player physical
  combat/contact/settlement and feedback foundations.
- [IMP-023 acceptance](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md): native owner
  reconstruction/completion. New door/action state is a required extension here,
  not already delivered by that acceptance.
- [PH-01 delivery](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md) and
  [source/region/route register](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md):
  ordinary five-block composition, source resources, eight socket envelopes,
  full-capsule review landings and bounded native geometry continuation.

Preparation HEAD is `f11c571948f662fdeafc7a4c44608a446d3635bf`, initially clean.
Inspect current HEAD/status and preserve later user work. No commit, push, branch
switch, merge/rebase or remote change is authorized.

## Required authority and targeted source reading

Read root `AGENTS.md` and `.agents/skills/implement-increment/SKILL.md`. Report
reliable start/end times in EST and a scope-based estimate. Follow current state
lifetime and targeted verification policies. Expand reading only for actual
dependencies or failures; do not audit the whole catalog or generated history.

- IMP-042's linked approved specifications: **LOC-015/016/017, MOVE-021,
  COMBAT-006 and RULE-009**. Read MOVE-018/019 dispatch and mode rules as needed
  for the production target integration. Their roots are
  `design_docs/design/systems/<SYSTEM>/<FEATURE>.md`.
- Approved **GAD-01/02/03/04/07/09/11** decisions in
  [ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- [State lifetime policy](../STATE_LIFETIME_POLICY.md),
  [native owner contract](../SAVE_NATIVE_OWNER_CONTRACT.md),
  [completion contract](../SAVE_COMPLETION_CONTRACT.md), and
  [combat/impact state contract](../COMBAT_IMPACT_STATE_CONTRACT.md).
  Current-state policy supersedes older wording about keeping completed chains,
  action histories or permanent receipts. It does not erase useful door facts.
- Current [PH review list](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
  [dependency matrix](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md),
  PH-01 register and its linked pinned numeric/source/region inventories.

Use the pinned read-only DFU source to establish actual door pivots, direction,
duration/angle, lock interpretation, secret-panel classification and trigger/link
semantics. Useful paths under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/` are
`Internal/DaggerfallActionDoor.cs`, `Internal/DaggerfallAction.cs`,
`Utility/RDBLayout.cs`, `Game/PlayerActivate.cs` and the action/door serialization
classes. Apply the repository trace-dfu-behavior skill for a focused investigation
if needed. Routine source/correction choices are authorized under standing policy;
record exact provenance, licensing, guarded inputs and intentional differences.
Do not copy Unity world vectors or treat DFU mechanics as automatic design approval.

## Current implementation and seams to extend

Paths in this table are repository-relative. Inspect actual callers/interfaces.

| Responsibility | Existing paths and current limitation |
| --- | --- |
| Ordinary entry and scenario requirements | `main_project/scripts/session/session_shell.gd`, `m2_entry_provider.gd`, `native_local_provider.gd`; `main_project/scripts/data/m2_scenarios.gd`; `main_project/content/scenarios/ph_geometry*.json`. Current geometry capability has no combat or opponents. |
| Shared geometry/bindings/readiness | `main_project/scripts/loc/dungeon_assembly.gd`, `dungeon_geometry.gd`, `dungeon_markers.gd`; `DUNGEON_ASSEMBLY.md`, `DUNGEON_MARKERS.md` in that directory. Doors/actions have separate bodies where required; current projections are primarily static. |
| DATA/source and overrides | `main_project/scripts/data/layout_inputs.gd`, `layout_formats.gd`, `layout_geometry_frame.gd`, `interactions.gd`; `main_project/content/layouts/PROVENANCE.md`. Reuse the actual import/publication and shipped→MOD→loose pipeline. |
| Actual Activate/modes/targeting | `main_project/scripts/move/world_interaction.gd`, `interaction_targets.gd`, `interaction_persistence.gd`; `main_project/scripts/world/local_session.gd`. Current registration/access primarily handles corpses/containers/NPCs. Target freshness currently rejects moved colliders; extend this deliberately for owner-managed door poses. |
| Physical player, support and occupancy | `main_project/scripts/move/placement_authority.gd`, `actor_placement.gd`, `ground_coordinator.gd`, `ground_gait.gd`; `PLACEMENT.md`, `GROUND.md`, `PLATFORMS_FEEDBACK.md` in that directory. Use real full shapes in the actual LOC physics space. |
| Existing player strike/contact/settlement | `main_project/scripts/combat/player_contact_world.gd`, `player_contacts.gd`, `physical_settlement.gd`; current player-attack owner/callers. LOC `attack_surface` presently classifies door/action records as owner-required. |
| Existing bounded combat facts | `main_project/scripts/session/m2_encounter_facts.gd` and `main_project/scripts/world/local_session.gd`. These currently depend on the old melee encounter capability and explicitly reject door mutation; do not blindly reuse those restrictions or fabricate an opponent. |
| Presentation and matching preview | `main_project/scripts/av/world_materials.gd`, `world_billboards.gd`, `local_audio.gd`, `view_composition.gd`; existing session combat/first-person feedback consumers. |
| Native reconstruction | `main_project/scripts/world/local_session.gd`, `main_project/scripts/session/native_local_provider.gd`, `main_project/scripts/save/reconstruction.gd`, `completion.gd`; owner-native participants and MOVE restored placement. |
| Maintained bounded verification | `main_project/tests/ph_geometry_cases.gd`, `main_project/tools/verify_ph_geometry.ps1`. Its existing mode arguments are `-Mode headless` and `-Mode rendered`; it currently asserts the static/no-combat composition. Old `verify_m2_entry.ps1`/`verify_m2_persistence.ps1` integration selections are explicitly retired. |

Correct framework limitations at their owners. For example, add typed door target
registration/access, live owner projections and a door native participant rather
than making the PH shell directly toggle nodes. Keep point queries indexed and
narrow. No whole-layout copying, mesh rebuilding or content re-publication per
activation/frame. Separate immutable geometry/resource identity from current door
pose/state revisions and capture-coherence checks.

## Authorized deliverables

### 1. Production ordinary doors, physical locks and feedback

Bind the relevant ordinary source doors across the five placements. PH-01 retains
58 DOR-tagged candidates; this is a raw candidate count, not permission to assume
58 distinct working doors. Preserve intentional pairs. Suppress a duplicate only
through explicit verified declarations and affected-reference checks. Explain
exclusions with identities rather than operating only one demonstration door.

- LOC owns authored/current lock state, door pose/motion and pending blocking.
  MOVE routes current stable target/mode requests. UI/AV present owner outcomes.
- Stock unlocked stationary activation toggles. Locked activation reports the
  lock; eligible Steal/pick and deliberate bash use their approved owners.
  Info describes without opening, picking or bashing. Busy ordinary toggles are
  ignored/rejected, never secretly queued for a later reversal.
- Include the normal nonmagical physical-lock paths needed by the selected
  source: RULE-009 interior picking and COMBAT-006 deliberate player bashing.
  Use actual CHAR skill/level/practice, RULE/RNG and COMBAT cost/contact facts.
  Do not unlock everything, boost skills, guarantee success or add door health.
  Failed picking retains the failed live skill; retry needs strictly higher skill.
  Blocked attempts consume no draw/practice. Successful unlock persists despite
  a later motion/feedback failure; retries cannot roll or charge again.
- Keep source raw lock fields separate from interpretation. The register records
  central `placement-00001/record-00284`, raw `0x10`, whose DFU lookup yields **2**.
  Pin the adopted replaceable mapping and guard its intended source input;
  never overwrite a mod-authored changed lock by applying a blanket correction.
- Ordinary open/moving doors are nonblocking for player/applicable projectile
  queries while retaining interaction targetability. Fully closed blocking returns
  only after actual solid-occupant clearance. No pushing, teleporting, crush
  damage or arbitrary timeout. Choose/document an honest pending-close visual
  policy within the approved rules; material gameplay changes need clarification.
- Extend actual query masks/classification so a nonblocking open door can still
  be deliberately closed or struck without blocking later projectile travel.
  A nearer wall/closed barrier must not be skipped to select a door behind it.
  Dynamic target freshness must revalidate current owner pose/revision, not
  globally disable stale-target checks or register permanent collider IDs.
- Use source-backed replaceable timing, pivot, angle, sound and collision policy
  through DATA. Preserve the single 0.025 m conversion and simulation/pause timing.
  Motion and gameplay progress cannot be owned by an AV tween callback.

Bashing may require enabling the existing real player physical-combat path in the
ordinary no-population scenario. Make focused schema/composition/native changes
with truthful capability identity. Factor reusable no-effects/unclaimed-context
proofs where necessary. Do not restore the rat, require a fake opponent, enable
NPC AI merely to bind player attacks, or substitute a fixture combat provider.
No new starting kit is required merely to support the real unarmed path.

### 2. Actual source secret doors needed for exploration

Identify and implement the secret door/wall passages necessary to leave the
opening confines and inspect the intended PH branches. Preserve concealed source
appearance and use the normal deliberate activation/strike semantics actually
authorized for each source object. No global reveal, noclip, door-leaf omission,
wall carving, debug opening button or survey teleport as a substitute.

Use the source register's action identities as investigation anchors, not guessed
classifications. It records `placement-00001/record-00231 → record-00230`
(Activate30 → Rotate8), and the separate
`record-00301 → record-00304 → record-00303` graph (rotation/translation work).
Verify which visible parts/triggers are secret doors, controls or lift machinery
before enabling them. Not every rotating model is a hinged ordinary door.

Implement the smallest real LOC-015/016 trigger/link/motion contribution required
by those selected secret passages, shared with the door owner and normal dispatch.
Preserve exact source links, accepted trigger types, explicit timing/milestones,
busy/repeat policy and frame/axis semantics. Missing required targets reject
preparation. Door-specific and generic routes must not execute a link twice.
General moving panels use the approved mechanism obstruction policy where
applicable; do not relabel all moving geometry as ordinary nonblocking doors.

Rideable throne/lift operation, general traps/puzzles/teleports and unrelated
mechanisms remain deferred. Do not silently drop required edges or execute their
effects to make the subset look complete. If a selected route genuinely requires
that deferred owner, identify the exact record/route and limit truthfully what
can be explored. Ask only for a concrete material scope/design conflict; continue
independent door work. Preserve deliberately disconnected regions unchanged.

Unknown action27 remains raw, explicitly non-executing metadata with no executable
outgoing edge. Preserve exceptional-axis annotations and required known links;
do not guess unsupported semantics or mark all pending action owners ready.

### 3. Shared interfaces and later-system usability

The current consumers are ordinary player interaction, picking/bashing, physical
clearance, AV, real source bindings and SAVE. Implement their actual integration.
Keep domain requests/projections scoped by session/visit/layout/placement/record,
current revision and admitted source authority. Future NPC/MAGIC callers should
be able to use these same owner operations and facts through their own validated
adapters rather than require a replacement door implementation.

This does not require building speculative future providers or implementing all
NPC door pursuit, spell effects, quests or law. No unrestricted `open(id)` bypass,
caller-supplied success flag, PH-name branch in a domain owner, duplicate truth
for collision/UI/save, or permanent request journal. Use real required collaborators
where applicable. The bounded review may declare no magic/quest/property claims
only from its actual supported context; missing required owners elsewhere fail
explicitly rather than receiving fake favorable facts.

### 4. Native state and lifetime as part of the delivered feature

Keep stock Save/Load/preview useful for the new capability. Extend actual owner
snapshots, link validation, reconstruction ordering and runtime rebinding.
At minimum support settled open/closed/locked/unlocked doors, failed-pick skill,
selected secret-panel state and **pending closed blocking with an occupant**.
Restore their actual current state without fresh activation, random rolls,
practice/costs, sounds or action-chain replay.

Apply restored door/secret geometry and collision at the correct point before
MOVE validates a saved player pose in an open passage. Recheck closed blocking
after required restored occupants exist. Do not temporarily open every door,
choose a fresh arrival, teleport the player out, or let imported closed collision
invalidate a valid save merely because door hydration ran too late.

Support in-motion snapshots only with a qualified exact progress/direction/target
and ordering contract. A short genuinely unsupported active transition may have
a visible requester-owned save restriction until it settles. This cannot become
an indefinite save ban for occupied pending closure or a successful save that
silently omits required door state. Use a truthful new/extended capability and
native format where needed; no old-save migration project is required.

For each state record document owner, purpose, required consumers and release.
Current lock/pose, failed skill, consumed applicable first-use state and genuine
pending motion/closure are useful facts. Keep only unfinished trigger/link/roll/
settlement delivery work until its consumers finish, then release it. No completed
activation trees, session-long dedup sets, permanent receipts, replay journals or
hash/checkpoint compaction. Retire old-scope targets/audio/callbacks safely.
Fresh review sessions initialize authored defaults; native load preserves the
saved visit. Full exterior reentry/reset integration remains deferred.

## Explicit exclusions and readiness limits

- **Magic is deferred:** no IMP-033/058 implementation, spell casting, magical
  holds/bypasses, Lock/Open/Dispel effects, enchantments or fake MAGIC service.
  Unsupported required magical state/requests report unavailable at the exact
  boundary. Shared physical door interfaces remain suitable for later admission.
- No source enemy/treasure population, NPC pursuit overhaul, quest campaign,
  crime/guards, exterior travel, exit activation or whole IMP-025/034/040/064.
  Source exit candidate `placement-00001/record-00172` /model 70300 remains an
  exterior-transition obligation, not an ordinary door unlock that enters outside.
- No full IMP-042/PH-02/PH-04–06/PH-20 or M2/M3 closure. This contributes ordinary
  doors/physical locks, the selected secret-passage machinery and their supported
  native state; keep remaining integrations named explicitly.
- Reference material, base data and external classic files remain read-only.
  No native adapter/toolchain replacement is requested.

## Focused acceptance and verification

Maintain independent headless and rendered checks under `.checks`, controlled
seed/input, disposable storage and the ordinary adapter composition. Extend the
current PH runner/cases or add a narrow successor; check current arguments before
using commands. Update obsolete static-door/no-combat assertions to meaningful
new capability checks. Preserve geometry/source invariants and unrelated owner
behavior; do not revive retired M2 rat courses. Do not inspect/inventory `.runs`.

1. Normal title entry reaches the same five-block dungeon. Walk out of the
   opening confines through the actual operating secret/ordinary passages needed
   by this increment; show source-labelled routes and representative captures.
   Survey-only and intentionally detached content remain labelled separately.
2. Exercise representative ordinary doors across placements, a real source
   physical lock and required secret passages through stock controls. Check
   reach/modes, Info safety, busy input, separate interaction/blocking masks,
   actual capsule passage and occupied closure. Use controlled witnesses for
   applicable projectile-query masks without claiming to implement archery.
3. Picking/bash success, failure and stale/repeated delivery obey real owner
   eligibility, RNG, costs/practice and target rules. Repeated callbacks cannot
   unlock, charge, practice, dispatch or play feedback twice. Blocked attempts
   consume no roll/practice. A later legitimate activation remains possible.
4. Wrong secret triggers, malformed/missing required links/resources, stale
   candidates and cancellation fail at their actual boundary. Preserve current
   geometry/pose where preparation can roll back; no partial destination becomes
   playable and no other requester's hold is released.
5. Pause freezes motion/timers. Return/title and repeated entry remove old nodes,
   registrations, transient work and audio. Exercise enough repeated operations
   to show stable retained-state size after delivery, not a growing receipt log.
6. Save closed/open/unlocked/failed-pick/selected-secret states and pending closed
   occupancy; cold-load from a separate process. Include a saved player pose in
   an open passage. Verify correct owner ordering, pose/state, current input and
   generation-matched preview, with no replay. Test exact in-flight save gating
   or implemented progress restore, plus rejection of missing required door data.
7. Check validated shipped→MOD→loose door/motion/lock overrides, source guards and
   independent repeated placements. A changed required binding must not inherit
   another door's state. Source choices stay explicit and replaceable.
8. Assess changed startup/preparation, live target/state-query and capture cost
   with the actual five-block layout and current adapters. Record observations;
   avoid per-frame whole-catalog copies/rebuilds and invented performance budgets.

These are proportionate changed-boundary checks, not authorization for a broad
matrix. **Comprehensive feature/project checkpoints, corpus sweeps, broad
regression/integration/stress/performance/platform matrices and Windows debug/
release exports remain deferred, awaiting explicit user instruction and specific
scope authorization.** Do not split or rename them to evade that boundary.

## Completion package

Provide implemented scope and reusable interface decisions, changed files,
source door/secret mapping and provenance, exact ordinary-play review route,
representative captures, independent focused results and source/engine identity.
Document current/pending native states, per-record lifetime, real missing owners,
magic deferral and remaining full-task obligations. Update IMP-042's progress,
affected contracts and PH-03/04/05 review/dependency notes without altering approval
history or marking the full task accepted. Reuse the existing evidence ledger
and add a compact increment record if needed.

Give the user a short feel-based review: ordinary Explore entry, leave the cave,
operate doors/secret passage, try the locked-door paths, stand in a closing door,
pause, save/load in an open doorway, and return/re-enter. Explain unavailable
routes plainly; do not impose an old M2 acceptance ceremony.

Keep compact reports, reviewed captures and unique recovery inputs. Remove
understood inactive reproducible payloads under the cleanup guide with exact
contained/no-reparse paths and adequate activity/evidence checks. Keep no copied
full build for an unspecified future review. Leave changes uncommitted and
report reliable actual end time in EST. User acceptance and the next increment
remain separate.
