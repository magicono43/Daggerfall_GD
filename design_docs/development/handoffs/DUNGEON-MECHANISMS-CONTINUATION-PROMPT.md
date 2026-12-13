# Dungeon mechanisms and lifts · six-point continuation prompt

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md), including EST timing and evidence
reuse, and use the [implement-increment workflow](../../../.agents/skills/implement-increment/SKILL.md)
when implementing. Keep 60 Hz. This is a bounded follow-up to
[IMP-042](../tasks/IMP-042.md).

## Assignment and resumption

When asked to carry out this handoff, implement and verify the six points
below in order. Honor any narrower instruction for one point, a review or a
prompt only. Preparing this file starts no work. **At handoff, point 1 is
next.** The [December 12 review](../evidence/DUNGEON-MECHANISMS-REVIEW-2026-12-12.md)
diagnosed four problems. No fixes from this list were delivered by the review.

Before editing, check Git status, task notes, current code and later evidence.
Resume at the first unfinished point, including any outstanding verification
that affects the next step. Keep a short progress table in a new or existing
continuation ledger under `design_docs/development/evidence/` linked from
IMP-042. For each point record implementation, checks and results, evidence
still valid, unresolved issues and the next action. Continue through the
requested scope without pausing for routine approval between points. Resolve
ordinary engineering details. Ask about material conflicts with approved
behavior or architecture. Preserve unrelated changes.

The goal is reliable operation with more mechanisms and mods, plus less
CPU work during contact and travel. Retain working physics and native
reconstruction. Limit changes to these systems and directly affected callers.
General NPC lift travel, new traps, quests, puzzles, weapons, world travel,
extra dungeon content and unrelated performance work are outside this pass.

## Authority and delivered foundations

Read the review first, then the relevant parts of the following sources.

- [IMP-042](../tasks/IMP-042.md), [LOC-015](../../design/systems/LOC/LOC-015.md),
  [LOC-016](../../design/systems/LOC/LOC-016.md), [LOC-017](../../design/systems/LOC/LOC-017.md),
  [MOVE-008](../../design/systems/MOVE/MOVE-008.md), [MOVE-009](../../design/systems/MOVE/MOVE-009.md),
  [MOVE-021](../../design/systems/MOVE/MOVE-021.md) and applicable
  [approved architecture decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  particularly GAD-04/07/09.
- [Lift delivery and mod review](../evidence/IMP-042-PH-THRONE-LIFT-2026-12-10.md),
  [doors and bookshelf](../evidence/IMP-042-D1-2026-12-03.md),
  [Open/Lock](../evidence/MAGIC-OBJECTS-2026-12-10.md),
  [idle proof](../evidence/PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md)
  and [player movement pipeline](../evidence/PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md).
  The actual PH lift and rider saves are already implemented. Earlier
  preparation prompts predate that delivery.
- [LOC mechanisms](../../../main_project/scripts/loc/MECHANISMS.md),
  [platforms](../../../main_project/scripts/move/PLATFORMS_FEEDBACK.md),
  [state lifetime](../STATE_LIFETIME_POLICY.md),
  [native owners](../SAVE_NATIVE_OWNER_CONTRACT.md),
  [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and
  [completion](../SAVE_COMPLETION_CONTRACT.md).

Preserve ordinary Explore Privateer's Hold (PH), the 301 lever → 304 slab
→ 303 throne, 0.9 s lever and 5.6 m travel over 5.2 s on stock data.
Keep exact source surfaces, nonlethal wait and resume, passive carriage,
jump inheritance once, no free Running practice, moving sound anchors and
pause without catch-up. Protect the separate 231 → 230 bookshelf and 58
ordinary doors. Treat stock values as test expectations. Keep them replaceable
through DATA, packages and loose overrides. Classic and reference inputs
stay read-only. Preserve source guards, unknown non-executing actions and
exceptional-axis metadata.

## Work in this order

Paths below start at `main_project/`. The review contains the full measurements
and exact local run roots. Its ignored probes are optional reference material.
Build maintained tests that work without those directories.

### 1. Fix collision-query truncation and misleading lever feedback

Start with [the small idle fixture](../../../main_project/tests/source_mechanism_idle_cases.gd).
Add selectable, maintained regressions using real LOC and MOVE methods with
controlled bindings and native shapes. Reproduce the failures first.

- In [source_mechanism_collision.gd](../../../main_project/scripts/move/source_mechanism_collision.gd),
  `member_overlap` looks for one collider in up to 128 hits. Touch 65 overlapping
  2 m triangle-box meshes with one upright capsule. Use a wider query to identify
  a genuinely touching member absent from the truncated set. The review saw
  130 hits on 65 bodies versus 128 on 64. Avoid relying on hit order. Distinguish
  uncertain results from clear paths and confirmed contact throughout overlap,
  push and intermediate probes. Retry narrowly or safely hold the affected
  movement. Never push a player solely because a query filled up. Check actual
  overlap, clear space and recovery after the obstruction disappears.
- In [loc/mechanisms.gd](../../../main_project/scripts/loc/mechanisms.gd)
  let a short lever finish before its linked slab hits an obstacle. Inspect
  both. The control currently says moving while the slab says blocked.
  Project the active path's blockage, retain the selected label, and test
  release, unrelated groups, endpoint and one notification per transition.
- Add opt-in aggregate timings and counts around proposal, candidate groups,
  exact queries, rider planning, retries, blocked ticks and commit. Separate
  nested costs and disable diagnostics during ordinary play. Carry the two
  other reproductions into points 3 and 4.

### 2. Separate action links, physical assemblies and rider support

Trace `scripts/data/mechanisms.gd`, `mechanism_actions.gd`, `mechanism_policy.gd`,
`scripts/loc/mechanisms.gd`, `mechanism_persistence.gd` and
[the MOVE bridge](../../../main_project/scripts/move/source_mechanisms.gd).
Currently `prepare_geometry` turns trigger links into undirected groups and
`_obstructed` excludes every peer in a group. A button linked to a platform
does not automatically travel with it or permit interpenetration.

Prepare one validated plan for the locked layout incarnation. Separate
directed dispatch and timing from coordinated motion, allowed contact pairs
and MOVE's observed support. Precompute paths, indices and stable support IDs.
Share pure binding and fingerprint logic with native preflight, which must
still resolve the locked inputs independently of the live scene. Reject
missing links, unsupported cycles, incompatible policies and incoherent
travel. Keep existing input semantics and test two controls for one drive.

LOC owns poses, progress, obstruction and outstanding dispatch. MOVE validates
physical consequences. Replace direct writes from the bridge into LOC's
private dictionaries with a checked owner operation. Give each milestone
one dispatch point across LOC physics and MOVE commit. Preserve successor-first
classic activation, completion gates, busy rejection, scope retirement and
lost-acknowledgement recovery without replaying motion or effects.

### 3. Resolve simultaneous motion before committing

Use two independent upright 2 m boxes separated vertically by 25 mm. Move
each toward the other at 1 m/s for 1/60 s. They previously overlapped by
8.33 mm in both registration orders. Assert no overlap and identical outcomes
in either order. A 45 mm start permits travel with about 11.67 mm remaining.
An 8 mm gap to a stationary peer must stop the approaching box.

Prepare interacting groups from the same starting state. Use conservative
swept bounds and relative motion for translating peers, retaining qualified
angular checks. Revalidate conflicts after clamping a group for the player.
Bound retries. A conservative option is to hold conflicting groups at their
last valid poses while unrelated ones continue. Specify clearance, deadlock
and recovery behavior within approved rules. Check a rider between groups,
current NPC poses, pause, independent travel, retry and blocked restore.

### 4. Make work follow activity and separate map invalidation

Measure LOC's `_physics_process` scan and MOVE's all-member preparation,
group filtering, hashing, nested copies and repeated checks. Use the plan
from point 2. Track active motion, pending closure, unfinished links,
attachment, nearby contact and recovery. Include possible moving peers from
point 3. Preserve stationary solids, native/scene pose and shape checks, and
full validation on uncertain or custom paths. Reduce redundant copying through
`scripts/move/mechanism_motion.gd`, `ground_coordinator.gd` and
`placement_authority.gd` without exposing mutable owner state.

Hold a slab against a solid for five commits at zero progress. LOC revision
previously advanced 2 through 6. Trace `scripts/loc/dungeon_assembly.gd`
`automap_revision` into `scripts/loc/automap.gd` fan and survey checks.
Prove an unchanged wait allows refinement and a lock-only edit leaves geometry
valid. Pose, blocking, shape and incarnation changes must invalidate stale
work. Preserve SAVE, interaction and acknowledgement freshness independently.
Test clearing the obstruction, pending door reblocking and hydration.

### 5. Reduce collision work while retaining exact surfaces

Reject impossible player/member pairs using conservative bounds including
the entire capsule path, posture, angular reach and margins. Reuse query
objects locally. Measure the 22-iteration push branch. In `_obstructed`
try an empty-space test before checking the throne's 36 triangle prisms.
Keep exact tests for occupied or uncertain space. Never replace the throne
with a solid bounding box. Retain current NPC occupancy via
`scripts/move/actor_placement.gd`, independent peer checks and thin-obstacle
protection. Measure the skip rate in the real shaft. Keep only demonstrated
improvements. Verify seat and arm gaps, ceiling waits, boarding, step-off,
jump, return and no false pushes.

### 6. Make interaction and mod extensions composable

Trace `scripts/move/interaction_targets.gd`, `world_interaction.gd` and
`scripts/magic/object_spells.gd`. Replace blanket door routing with validated
target capabilities for inspect, activate and applicable door operations.
Preserve ordinary Open/Lock, access, picking, bashing and stale-request
rejection. Prove two controls can share one lift, a completion-gated target
waits for the endpoint, and no link or cue repeats after retry or restore.
Use controlled content for these examples. Avoid a general script engine.

The current shallow layout patch replaces the entire `secrets` array.
Support stable keyed edits using the existing DATA and MOD publication rules.
Test separate lever and bookshelf edits, conflicting edits, installed and
loose precedence, invalid references and atomic rejection. Preserve legacy
whole-record inputs, provenance, deterministic diagnostics, locked candidate
identity and compatibility checks. Keep existing motion qualification limits.

## Lifetimes, tests and delivery

- Retire derived plans, geometry and indices with their layout. Rebuild them
  during reconstruction. Keep only current visit facts, real support while
  attached and the minimum outstanding dispatch or uncertain commitment until
  consumed or retired. No completed action history. Preserve
  `mechanisms-native-v2` and `movement-native-v6` where semantics still match.
  Check `scripts/move/source_support_native.gd` and `native_persistence.gd`.
  Validate before teardown, hydrate LOC before rider placement and never
  replay motion, sound, cost or practice. Keep unsupported capture gated.
- Baseline at `b301605eddc003d56739e202c98641d97c45bce1`, Godot
  `ed1daf0bf`, stock Windows headless. Idle fixture 36 checks, PH source
  209 and separate reader 331 with five saves passed. The controlled
  probe's 39 checks confirmed setup and execution only. Full coordinator
  means were 1.708 ms idle and 3.241 ms riding, including a 0.495 ms active
  proposal. Controlled one-active-group medians were 397 µs with three
  bodies and 1,027 µs with twelve. Use comparable isolated runs and real
  composition. Compare remote idle, stationary rider, travel, block and
  release. Report counts, means and tails with sample sizes. These are
  historical observations, not promised gains or acceptance budgets.
- Start with the smallest maintained owner cases. Stop on fixture failure,
  batch related fixes, then run only affected integration routes. The
  following are **selectable examples** from repository root. Check current
  launcher options before use.

```powershell
& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus source -TimeoutSeconds 300
& ./main_project/tools/verify_ph_lift.ps1 -Mode rendered -Focus source -TimeoutSeconds 300
& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus mods -TimeoutSeconds 300
& ./main_project/tools/verify_ph_doors.ps1 -Mode headless -Focus mechanism
& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage exploration
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage doors
```

The lift source and mods routes include an independent reader. Use
`-Focus lift` for ordinary approach when affected. The `reader` and
`incompatible` focuses require `-ReadRun` with a compatible prepared
generation. Use isolated owned inputs. Never overwrite the review roots.
Reuse valid observations after checking fixture, code, data and configuration
dependencies. Identify which observations each change invalidates. Retain
separate headless, rendered and real-provider evidence for affected behavior.
A focused feel review covers ordinary boarding, motion, obstruction feedback,
sound and upper exit. Leave user acceptance to the user.

Update affected contracts, task notes and the progress ledger. Record exact
owned run roots, keep compact evidence and follow [cleanup rules](../RUN_ARTIFACT_CLEANUP.md)
only for those inactive outputs. Report files changed, measured tradeoffs,
test results, unresolved issues and the next unfinished point. Leave changes
uncommitted for GitHub Desktop review. Full IMP-042, IMP-033/058 dependencies,
joint PH and milestone gates remain open. Comprehensive verification, broad
sweeps and Windows exports remain deferred awaiting explicit user instruction
and authorization.
