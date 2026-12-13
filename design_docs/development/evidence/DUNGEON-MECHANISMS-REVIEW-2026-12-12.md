# Dungeon mechanisms and lifts · engineering review, 2026-12-12

Review of [IMP-042](../tasks/IMP-042.md) on
`b301605eddc003d56739e202c98641d97c45bce1`. No gameplay or runtime change.
**Keep the real mesh, rider and restore implementation. Rework how the game
decides which pieces must move together, which can collide and which need
work on a given tick.** Do this before adding more independent mechanisms.
The strongest reason is correctness under extension. The largest measured
costs occur during travel or contact. Evidence for a large general FPS gain
in today's Privateer's Hold (PH) is weak.

## Current behavior worth preserving

[The PH lift](IMP-042-PH-THRONE-LIFT-2026-12-10.md) uses a 0.9 s control
(301) linked to the slab (304) and throne (303), travelling 5.6 m in 5.2 s.
The original contact surfaces, supported jumps, nonlethal waits, separate
movement practice, positioned sound and actual mid-travel restore matter.
The current [LOC contract](../../../main_project/scripts/loc/MECHANISMS.md)
also covers the different bookshelf and ordinary door policies. Keep those
differences. The [prior idle optimization](PH-ACTIVE-ENEMY-PERFORMANCE-2026-12-11.md)
already avoids full proposals in the common untouched case. Its checks for
current scope, player support, collider identity and native pose remain
important. The [player pipeline measurements](PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md)
placed the later rendered chase mechanism stage at 148.13 µs per tick.
That is a different configuration from this review.

## Measurements

Godot 4.7.2 stable `ed1daf0bf`, Windows headless, 60 Hz, stock content,
read-only classic data and disposable storage. The current real PH source
run had 5 placements, 622 bindings, 63 mechanisms and 42 NPCs. It passed
209 source checks, then 331 checks in a separate reader with five saved
states. The small idle fixture passed 36 checks. Tests cover the stock
route and its supported recovery points. They don't cover all combinations
of authored mechanisms.

| Same source run | Idle window | Initial travel with rider |
| --- | ---: | ---: |
| Measured coordinator calls | 20 | 35 |
| Whole player movement mean | 1.708 ms | 3.241 ms |
| Whole player movement maximum | 2.038 ms | 3.464 ms |
| Source proposal mean | No proposals | 0.495 ms |
| Source proposal maximum | No proposals | 0.537 ms |

The provider timer is inside the coordinator timer. It excludes player
collision planning, final checks and commit. The idle proof still has a
cost. The 1.53 ms difference includes other movement work and different
inputs. It is not a recoverable-time estimate. These short windows do not
describe an entire ride, a rendered frame or the worst blocked interval.

**Where the collision cost comes from.** In a separate empty world,
[the production sweep](../../../main_project/scripts/move/source_mechanisms.gd)
used the actual decoded, hash-checked meshes and a 17.95 mm translation.
After 20 warmups, 200 repeated checks of the same path gave these results.

| Classic model | Prepared query geometry | Median | p95 |
| --- | --- | ---: | ---: |
| 72019 slab | 1 proven box | 14 µs | 14 µs |
| 41123 throne | 36 triangle prisms | 207 µs | 261 µs |

For clear translation each primitive receives a motion cast and an endpoint
query. The throne can therefore cost 72 queries in a single tick. A prebuilt
swept box emptiness query alone took 1 µs median in this empty scene. That
excludes construction, actual shaft occupancy, moving peers and same-tick
NPC poses. Measure the real rejection rate before claiming any saving.

**What scales with the entire layout.** Controlled real LOC and MOVE methods,
native triangle boxes, stub session and player inputs, 100 samples after 10
warmups per row. Each independent group has three linked translating bodies.
The active row moves only the first group. Times are medians in µs.

| Work | 3 bodies | 12 bodies |
| --- | ---: | ---: |
| Remote idle prepare | 55 | 144 |
| Near stationary prepare and commit | 296 | 798 |
| One group moving, prepare, one remote capsule overlap pass and commit | 397 | 1,027 |

These isolate synchronous calls in one physics callback. They omit the rest
of the player motor and ordinary world load. The active 12-body means were
592 µs preparing, 145 µs for that one overlap pass and 292 µs committing.
Support ID hashing alone averaged 13 / 51 µs for 3 / 12 members in isolation.
Only the final isolated run supplies these numbers.

## Four reproduced problems

These controlled cases use production methods on test geometry. They
establish limitations of the implementation. No stock PH overlap, missing
map knowledge or broken stock save was observed.

1. **Two independent lifts can pass their checks and overlap.**
   [Source sampling](../../../main_project/scripts/move/source_mechanisms.gd)
   checks each group against the current world. Two 2 m boxes started 25 mm
   apart and travelled toward each other at 1 m/s each for 1/60 s. Each saw
   the peer's old pose. Both committed and the resulting gap was **−8.33 mm**
   in both registration orders. A 45 mm start left 11.67 mm clear. An 8 mm
   gap to a stationary peer correctly stopped the moving box. Separately,
   the bridge derives undirected collision groups from trigger links and
   excludes all members of the same group. A logical link alone cannot
   establish that two surfaces can safely ignore one another.
2. **A full player overlap query can report false clearance.**
   [member_overlap](../../../main_project/scripts/move/source_mechanism_collision.gd)
   searches up to 128 results for a specific collider, returning false if
   absent. With one capsule touching 65 overlapping test meshes the wider
   query returned 130 hits on 65 bodies. The bounded query saw 64 bodies
   and missed one genuine overlap. This deliberately dense test exercises
   truncation. NPC and world checks already handle saturation conservatively.
3. **Unchanged blockage invalidates unrelated work.** A blocked lift stayed
   at zero progress and unchanged pose for five commits. LOC revision went
   2, 3, 4, 5, 6. [Dungeon assembly](../../../main_project/scripts/loc/dungeon_assembly.gd)
   exposes this as its automap revision. [Automap](../../../main_project/scripts/loc/automap.gd)
   clears accumulated fan candidates on a mismatch and discards a pending
   survey. This can repeatedly interrupt refinement. Previously earned hits
   remain. The invalidation path is from source inspection. The probe
   measured revisions, not lost in-game discoveries.
4. **The lever can say “moving” while the lift is blocked.** After a short
   control finished rotating, a linked slab met an obstruction. Inspecting
   the control returned “Test lever — moving.” Inspecting the slab returned
   “lift — blocked; waiting for clearance.” [LOC inspect](../../../main_project/scripts/loc/mechanisms.gd)
   checks motion along the path but only the selected node's blocked flag.

## Recommended implementation order

### 1. Close the small safety and feedback gaps and establish coverage

Promote the four cases above into focused, selectable tests as their fixes
land. First make a saturated player query explicitly indeterminate unless
the member is found. Retry narrowly or hold the affected motion at the last
valid pose. Treating every truncated result as a confirmed push could move
the player incorrectly. Report a blocked active descendant from its control
and retain a single notification on each actual stop/resume transition.
Add low-cost counters for query counts, candidate groups, rider planning,
retries, blocked ticks, acknowledgement and commit before performance work.
The crossing case should guard step 3.

### 2. Separate action links, physical assemblies and runtime state

The current three-node example bundles three distinct relationships.
A lever **triggers** a lift. The slab and throne **travel together**.
The player is **supported by** whichever surface is actually underfoot.
A second call button should require a link to the same drive. It should
neither become part of the moving mass nor give the linked bodies permission
to pass through it.

Build one immutable, validated plan per layout incarnation from resolved
[DATA](../../../main_project/scripts/data/mechanisms.gd) and guarded source
bindings. Represent directed dispatch and timing, shared actuation and
explicit collision exclusions separately. Preserve the current stock groups'
timing and waits until equivalence is demonstrated. Check mixed policies,
shared targets, missing links and cycles before activating anything. Reuse
pure binding, path and fingerprint logic in live preparation and
[native preflight](../../../main_project/scripts/loc/mechanism_persistence.gd).
Preflight must still independently resolve the current locked inputs without
trusting a live scene. Precompute member indices, support IDs and group
membership here. Release them with the layout.

Keep runtime poses, progress, direction and outstanding dispatch in LOC.
Let MOVE return a checked movement result for LOC to apply. Today the
bridge directly edits LOC state dictionaries and chain clocks, and both
`mechanism_commit` and LOC's physics loop call `finish_chains`. Give each
milestone one responsible dispatch point across those clocks. Preserve
successor-first classic activation, explicit completion, busy rejection,
scope checks, retry without another movement or cue and exact pause behavior.

### 3. Resolve simultaneous movement before committing geometry

Prepare all moving groups against one tick's starting state. Use conservative
swept bounds to find possible conflicts, then test both proposed paths
relative to each other. For pure translation the relative displacement is
the difference of the two proposals. Retain qualified angular checks for
rotation. Where a pair cannot move together, the conservative proposal is
to hold both at the last valid pose while unrelated groups continue.
Revalidate changed plans after a player obstruction clamps one group.
Bound retries and define deadlock handling before enabling opposing routes.
Keep the current nonlethal policy. Check reversed order, clearance, NPCs,
rider between groups, pause, independent motion and save/load while blocked.

### 4. Make ordinary work proportional to activity

- LOC currently walks `_states.values()` each physics tick. Track active
  door/panel motion, pending clearance, pending interaction delivery and
  unfinished links. Register on activation and hydrate. Remove only when
  the work settles. Measure this separately since the idle loop may be cheap.
- MOVE currently builds every member, filters the full list per group and
  copies nested packets multiple times through the [motion protocol](../../../main_project/scripts/move/mechanism_motion.gd).
  Select moving, attached, nearby and recovery-relevant groups once. Retain
  ordinary solid collision for stationary geometry. Preserve full checks
  on uncertain or custom paths and current scene/native pose attestation.
  Use a private per-step proposal and compact previous continuity data where
  sufficient. Keep detached external inputs and the exact outstanding retry
  until acknowledged. Verify checkpoints before reducing retained fields.
- Give the map a geometry revision covering actual pose, blocking, shape
  and incarnation changes. Preserve separate target, SAVE and acknowledgement
  revisions. A lock-only update or identical blocked pose need not invalidate
  a survey. Test real movement, restored state and closing-door reblocking.
  A stable wait must still notice when an actor or ceiling clears.

### 5. Reduce exact queries without changing contact surfaces

First reject impossible player/member pairs by conservative swept bounds
covering the full capsule, posture change, margins and rotation. Reuse
query objects within a call. The push solver can repeat an all-member
overlap scan 22 times. Measure that branch before changing its tolerance.
For the throne try a conservative empty-space check ahead of the prism
loop. Include all relevant solids, query skins and angular reach. Keep
the independent current NPC pose check and step 3's peer checks. Fall
back to exact surfaces for every uncertain/occupied case. Measure how often
the real shaft allows skipping the detailed sweep. If rare, index small
clusters of triangles instead. Preserve arm/seat gaps, thin obstacles,
ceiling waits, jumping, step-off and no free movement practice.
Consider native acceleration only if profiling still warrants it within
the approved platform boundaries.

### 6. Open extension points when there is a real consumer

[Interaction routing](../../../main_project/scripts/move/world_interaction.gd)
currently registers mechanisms as doors and asks the door spell owner
before activation. That owner filters ordinary doors today. Introduce
explicit target capabilities so a lever can expose inspect/activate without
door access or spell behavior. Keep validated, scoped requests. Let future
actions consume committed start, success or completion through their owners
under [LOC-015](../../design/systems/LOC/LOC-015.md) and
[LOC-016](../../design/systems/LOC/LOC-016.md). Prove the separation with
two controls for one lift and a completion-gated independent target before
generalizing to traps, puzzles, NPC travel or quests.

For mods, the current shallow layout patch replaces the entire `secrets`
array. Provide stable keyed edits so independent mods can change a lever
and a bookshelf without replacing each other's entries. Preserve existing
input compatibility, deterministic precedence, conflict diagnostics,
provenance, exact correction guards and inert unknown records. Keep the
current vertical/rotation and policy limits until newly supported cases
have their own behavior and tests. No generic script interpreter is needed.

## Verification boundaries and evidence

Preserve [MOVE-008](../../design/systems/MOVE/MOVE-008.md), [MOVE-021](../../design/systems/MOVE/MOVE-021.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md). Keep
`mechanisms-native-v2`, `movement-native-v6` and their stable relative
rider join compatible where semantics remain unchanged. Rebuild derived
indices on restore. Reject incompatible changes before teardown. Keep only
current facts and unfinished dispatch or acknowledgement, with no replay
of finished motion, sound, practice or prior links.

For a future implementation start with small cases, then rerun the affected
real route and independent reader. Check rendered feel and audio when the
corresponding behavior changes. Compare remote idle, stationary rider,
travel, blocked wait and release separately. Keep mod and door checks
focused on affected interfaces. No comprehensive checkpoint, exports,
new gameplay, parent readiness or user feel acceptance in this review.

Current real run from repository root used
`& ./main_project/tools/verify_ph_lift.ps1 -Mode headless -Focus source -TimeoutSeconds 300`.
Only this review's two local roots were used.

- `main_project/tests/.checks/ph-lift-headless-5272a74ffb974df79c7ac91fa2561f80`
  retains 16 files / 1,216,913 logical bytes, including source identity,
  fixtures, writer and reader results, logs, expected states and
  `native-inputs.zip`. Verified hashes and lengths of all 15 archived
  files before removing disposable runtime directories.
- `main_project/tests/.runs/mechanism-review-d69af5af919945318b6f75bd10c93902`
  retains 12 files / 33,607 logical bytes. `controlled.gd` extends
  [the idle fixture](../../../main_project/tests/source_mechanism_idle_cases.gd)
  and uses production LOC with controlled scope. Its 39 checks confirm
  setup and execution. The observed defects above are recorded outputs,
  not passing acceptance assertions. `meshes.gd` uses the classic reader,
  dungeon geometry and production sweep in isolation. See `controlled-result.log`,
  `mesh-result.log`, `idle-result.log` and `probe-identity.json`.
  Earlier exploratory `probe.gd` overlapped the reader and counted hits
  before deduplication. Its timings and hit counts are excluded.

All children exited. The known headless root certificate diagnostic remained.
Only verified inactive task-owned outputs were cleaned after containment
and reparse checks. No historical inventory or global cleanup.
