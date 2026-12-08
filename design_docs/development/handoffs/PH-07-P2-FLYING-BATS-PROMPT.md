# PH-07/08 P2 — flying giant bats and reliable doorway passage

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md`. Apply
`implement-increment`, `trace-dfu-behavior` for the focused flight trace, and
`review-mod-support` for the flight interfaces introduced here. Follow EST timing,
state lifetime, focused verification, cleanup and user-managed Git instructions.

## Authorized assignment and user decisions

Implement **giant bats now**, extending the reusable NPC population/movement path
with genuine flying locomotion. Enable the six preserved fixed bat sources in
ordinary **Explore Privateer's Hold**. Make flyers reliably traverse physically
open doorways, including changes of flight height around headers/frames.

On **2026-12-07**, the user accepted current performance as sufficient for this
vertical slice, observing that five enemies pursuing simultaneously up stairs is
uncommon in unmodded play. This accepts the present performance tradeoff, not a
60 FPS guarantee, comprehensive qualification or parent/milestone completion.
Do not reopen general rat-crowd optimization as this increment's objective.

The user explicitly clarified: **keep stock DFU behavior: bats must not open doors
themselves.** Stock bats also gain no bash ability. The doorway requirement means
reliable physical passage through an open aperture, not permission to open,
unlock, bash, ignore collision, teleport or squeeze through a closed door.

Deliver a playable, source-backed ordinary flying/melee bat contribution, its
doorway routing, death/custody and native continuation, and focused mod checks.
This is PH-07/08 P2 with the necessary PH-10 doorway integration; it completes no
whole PH row, IMP-020/024/061, parent or milestone. Issuing this prompt authorizes
its bounded implementation and targeted checks, not comprehensive verification,
exports, commits, pushes or unrelated features. This preparation itself starts
no implementation, runtime test, agent or chat.

## Starting state and prerequisites

Preparation inspected clean HEAD `74c8c4828c2ae3155ef00e531a33d0131c299838`.
Recheck Git/status and actual interfaces; preserve subsequent user work.

Read these current roots and follow relevant links rather than the full catalog:

- [IMP-020](../tasks/IMP-020.md), especially approved NPC-007/008/010/011/013/014/015
  and COMBAT-015/016. [NPC-013](../../design/systems/NPC/NPC-013.md) authorizes
  capability-appropriate free-space flight and bounded local detours;
  [NPC-014](../../design/systems/NPC/NPC-014.md) separates door capabilities from
  traversal clearance. [LOC-013](../../design/systems/LOC/LOC-013.md) owns population
  source/visit policy. Consult IMP-013/019/021/023/024/061 for affected owners.
- [Population contract](../DUNGEON_POPULATION_CONTRACT.md),
  [construction](../NPC_CONSTRUCTION_CONTRACT.md),
  [sensing](../NPC_SENSING_CONTRACT.md),
  [movement](../NPC_MOVEMENT_CONTRACT.md),
  [relevance](../NPC_RELEVANCE_CONTRACT.md),
  [enemy attacks](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) and
  [presentation](../ENEMY_PRESENTATION_CONTRACT.md).
- [P1 execution](../evidence/PH-07-P1-2026-12-06.md),
  [source trace](../evidence/PH-07-P1-DFU-TRACE-2026-12-06.md) and
  [mod review](../evidence/PH-07-P1-MOD-REVIEW-2026-12-06.md) establish the delivered
  ground/melee composition. Earlier P1 prompt descriptions of single-enemy or
  absent door support are historical, not current implementation facts.
- Preserve the later [relevance work](../evidence/PH-NPC-RELEVANCE-2026-12-06.md),
  [engine pursuit](../evidence/PH-ENGINE-PURSUIT-2026-12-07.md),
  [stair repairs](../evidence/PH-STAIR-CROWD-2026-12-07.md),
  [owner preparation](../evidence/PH-OWNER-PREPARATION-2026-12-07.md) and
  [player preparation](../evidence/PH-PLAYER-PREPARATION-2026-12-07.md).
  These contain focused evidence and remaining limits, not comprehensive passes.
- [Corpse preparation](../CORPSE_PREPARATION_CONTRACT.md),
  [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md),
  [ordinary custody](../M2_CUSTODY_PERSISTENCE_CONTRACT.md),
  [SAVE reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and
  [state lifetime](../STATE_LIFETIME_POLICY.md). Read applicable approved GAD and
  PROJECT-DATA-D01 decisions through root AGENTS.md.
- [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
  [dependency guide](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md) retain
  parent/joint readiness limits. Existing performance acceptance does not accept
  new flight, old unsupported effects, or all P1 functionality on the user's behalf.

### Exact source scope

The pinned layout has 25 fixed and 17 random enemy markers. Currently 15 fixed
ground enemies plus 17 random ground/melee assignments yield 32 fresh residents;
six bats, three imps and one archer remain explicit capability exclusions.

All six bat declarations are in `main_project/content/scenarios/ph_geometry_layout.json`,
placement **`placement-00001`**, records **`record-00003`, `record-00006`,
`record-00103`, `record-00111`, `record-00116`, `record-00298`**. They currently
retain `selection.kind=excluded`, `selection.id=classic-giant-bat`, pending
`flying`, and are required sources. Recheck effective publication, not only JSON.

Enable these through normal definitions and guarded source declarations, retaining
original identities, transforms, parameters and provenance. Do not make a difficult
slot optional, move it to a convenient arena, spawn substitutes or reroll setup.
If all required sources commit, the fresh baseline becomes 21 enabled fixed plus
17 random residents (**38 total**), with four explicit imp/archer exclusions.
Counts are inventory observations, not constants to bake into owners.

Keep stock `ground-melee-baseline` and its 17 random declarations/weights intact.
Qualify a small explicit authored/mod population profile that can select a bat,
so reusable flight works for fixed and random sources without expanding the stock
HumanStronghold table or silently filtering unsupported candidates.

## Focused DFU trace and actual implementation gaps

Use read-only `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`:

- `Utility/EnemyBasics.cs` giant-bat record (preliminary inspection: mobile ID 3,
  `Flying`, texture 258, corpse 401/0; no `CanOpenDoors` assignment). Confirm the
  relevant defaults/callers, stats, sounds and ordinary attack/loot behavior.
- `Utility/RDBLayout.cs` fixed spawning/height handling and actor creation.
- `Game/EnemyMotor.cs`: initialization, flying detection, destination/target-height
  choice, `AttemptMove`, `FindDetour`, `ObstacleCheck`, altitude/gravity behavior,
  `HeightAdjust` and `OpenDoors`. Separate continuous physical/sensory checks from
  timed prediction/route decisions. Trace sensing/attack and death/serialization
  callers through `EnemySenses.cs`, `EnemyAttack.cs`, `Entities/EnemyEntity.cs` and
  `Serialization/SerializableEnemy.cs` as needed.

Record source versions/hashes, licensing, unit conversions and intentional project
differences. Use the standing source/correction authority; do not ask permission
for ordinary source-backed data choices. Do not import Unity global state/RNG or
copy its physics architecture. Keep reference/classic/base files read-only.

Important current gaps (short paths below are under `main_project/`):

| Boundary | Inspect and extend |
| --- | --- |
| Publication | `scripts/data/enemy_archetypes.gd::population_archetype_reason` currently requires dry ground/noncasting ordinary candidates. `scripts/data/dungeon_population.gd` requires a vertical grounding policy. Extend qualified locomotion/placement semantics, not blanket acceptance of all unsupported species. |
| Definitions | `content/npc/dungeon_enemies.json`, movement/sensing/relevance and combat/corpse catalogs; bat visual resources already exist. Art is not physics or attack authority. |
| Construction | `scripts/world/dungeon_population.gd`, `scripts/npc/enemy_construction.gd`, `scripts/loc/dungeon_assembly.gd`, `scripts/move/actor_placement.gd::ground_source/validate/commit`. Current placement requires ground support. |
| Active movement | `scripts/session/m2_encounter_facts.gd::_movement_facts` currently forces `ground`. `scripts/npc/movement.gd` contains ground-specific atomic/clearance/detour paths. `scripts/move/npc_kinematic_motor.gd` has an airborne sweep primitive, not a qualified complete flying system. |
| Door passage | `scripts/loc/mechanisms.gd::npc_route_door/npc_open`, NPC `_doors`, current geometry and capsule sweeps. First-solid door observation is not doorway navigation. |
| Current occupancy | `scripts/move/actor_placement.gd` spatial cells/current capsule registry, player/air occupancy and presentation generations. Vertical commits must update these synchronously. |
| Death/remains | `scripts/combat/corpse_preparation.gd`, `scripts/combat/corpse_persistence.gd`, `scripts/move/actor_placement.gd::capture_death/place_corpse/native_validate_corpse`. Current `place_corpse` rejects flying source bodies. |
| SAVE | `scripts/move/native_persistence.gd` currently requires ground NPC bodies and `motion.last.request.mode=ground`; inspect capture/link/placement, not just parsing. Also NPC `native_persistence.gd`, `sensing_native.gd`, movement's inline native codec, `scripts/combat/npc_native_links.gd` and the real native provider composition. |

Verify paths/callers before editing. Extend one production system; no bat-ID
exceptions, duplicate actor registry or old/new motor preference.

## Required behavior

### Actual reusable flight

Publish a complete bat archetype: body/locomotion, source-backed stats, natural
melee, physical defenses, sensing, movement, visuals/audio, ordinary loadout/loot
and corpse references. Reuse current ordinary owners. Any unimplemented disease
or special effect must remain explicitly documented pending under the bounded
ordinary baseline; never fabricate successful MAGIC/effect providers.

Use genuine free-space movement with vertical pursuit and bounded local obstacle
avoidance. Qualify floor/ceiling/wall/corner clearance, gaps, stairs and different
target elevations. Flight must not require a floor below each segment, force a
ground Y, or reuse the player's jump/fall/stamina state as innate NPC flight.
Derive movement mode from authoritative capabilities/profile, not sprite identity.
Validate capability/profile/media consistency through ordinary DATA publication.

Resolve initial marker height/pose semantics explicitly from the source and frame
contract. Supported free-space placement and in-flight native restore require
full-body bounds, geometry and current/staged occupancy, not fake ground support.
Preserve exact source guards and bounded authored alternatives. No unbounded
search, arbitrary lateral relocation or shape shrinking to make a slot succeed.

Keep observation/pursuit ownership: route planning consumes an authorized clue or
prediction, does not sample hidden player positions or refresh awareness on a
blocked probe. Exercise vertical acquisition, sight loss and reacquisition.
Integrate the existing relevance scheduler, stepped facing, prediction/tactical
cadences, pause and Enhanced AI preference. Flight does not justify full updates
for every distant resident or reducing continuous active checks.

### Doorways — a delivery gate

Stock bats have **opening=false and bashing=false** in resolved data. Preserve
independent moddable door capabilities for other supported authored flyers, but
do not enable either capability to make the stock doorway test pass.

An open doorway must be traversable when the configured full body fits. Include
local vertical alignment/avoidance needed to get below a lintel and through the
frame, then resume the useful pursuit route. A horizontal-only detour loop that
leaves a bat repeatedly hitting the header is incomplete. Keep the normal stock
bat base collision dimensions; no teleport, wall/ceiling clipping, disabled layer,
endpoint-only test, hidden ground snap or doorway-specific bat-size cheat. Any
legitimate NPC-014 temporary clearance must use the existing validated generic
DATA policy and restoration/SAVE boundaries, rather than permanently undersizing
the bat or replacing the required height-aware route.

Respect actual moving/closed/locked geometry. A closed unlocked door still blocks
a stock bat. When the player opens it, the bat can reevaluate and pass. A closing
door uses existing occupant/collision rules; neither owner teleports or embeds
the bat. Oversized modded flyers may legitimately remain blocked. Preserve
existing ground opening/bash/clearance behavior and unsupported magical barriers.

### Combat, death and current-state native continuation

Qualify real bat melee/contact against the player at appropriate 3D distance;
horizontal proximity alone does not authorize a hit through height or geometry.
Preserve hurt, death, remaining enemies, current cooldowns and owned RNG streams.

Handle death while actually flying. Retire the living capsule once, preserve the
confirmed death identity and assigned possessions, and settle ordinary remains
through CORPSE/MOVE with bounded real geometry. Extend the current flying-body
rejection rather than leaving normal bat death in permanent preparation recovery.
Trace/document the source-backed downward settlement policy; do not teleport a
corpse through a wall or invent floor support over a void. Empty bat loot is a
normal policy outcome, not an error. Existing retrieval/depletion behavior and
player possessions remain intact.

New bat-enabled saves must support a living full-height bat in clear free space,
including active pursuit and a doorway encounter. Restore original source/actor
IDs, pose, necessary current flight state, vitals, sensing memory, cooldown and
loot/corpse links without construction, rerolls, duplicate activation or damage.
Validate real loaded geometry/current occupancy without grounding an airborne
pose. Rebuild transient routes/runtime handles. Keep unsupported unfinished work
and temporary reduced-shape SAVE boundaries explicit; do not make all flight
permanently unsaveable. No old-format/history migration is requested. Changed
locked definitions may reject older incompatible saves through normal preflight,
preserving the outgoing live session rather than silently rebuilding its roster.

Every new retained fact needs an owner, purpose, consumers and release condition.
Keep current gameplay state and genuinely unfinished delivery only; no completed
roll/request/phase histories, cumulative receipts or permanent authorization cache.

## Focused verification and finish line

Use maintained checks through normal owner/publication/entry interfaces, isolated
storage, deterministic seeds/clocks and pinned inputs. Add focused regression
coverage where new flight crosses existing ground-only gates. Use independent
headless and rendered commands; run demanding/timing jobs without competition.

Required focused evidence:

1. All six actual bat source bindings construct through ordinary Explore PH, with
   complete effective inventory/dispositions and four remaining exclusions. Keep
   required-source failure semantics and existing ground/random setup intact.
2. Real vertical pursuit/free-space collision and a controlled thin-wall, ceiling,
   gap and current-occupancy check. Ground locomotion stays supported.
3. **Actual source-dungeon open-doorway pursuit**, both directions and repeated
   passes; a bat initially above header height must navigate into the opening.
   Include an elevation-changing approach, two nearby flyers/mixed ground traffic,
   and full capsule validity/progress assertions. Do not prove passage solely in
   a spacious authored room or by relocating an active bat into the opening.
4. Stock closed/locked-door refusal, player-opened resumption, moving/closing
   geometry and an oversized mod body that correctly cannot fit. No stock bat
   open/bash request or door mutation occurs.
5. Real hit/hurt and airborne death/remains, ordinary empty/nonempty custody paths,
   repeated delivery/retrieval, and living/dead current-state native continuation
   in an independent cold process. Saving a clear in-flight bat must work.
6. A focused installed-package plus captured-loose override example exercises
   body/speed/flight policy and repeated-block/source identity. Include an explicit
   random profile containing a qualified bat, atomic rejection of mismatched or
   unsupported candidates, stable precedence/content locking and native links.
   Complete closure validation cannot filter/reroll inconvenient species.
7. Small matched before/after measurements of a representative bat/mixed pursuit
   and affected ground control, with phase costs, input identities and collision/
   doorway validity. Preserve the FPS toggle. No new universal 60 FPS budget or
   extended five-rat-stair optimization campaign is required. An unchanged ground-
   only fixture can compare behavior exactly; new bats legitimately change total
   population and RNG consumption, so do not claim the old whole-scene trace must
   remain byte-identical after enabling them.

Current `main_project/tools/verify_ph_population.ps1` exposes `inventory`, `doors`,
`native`, `mod`, `boundaries`, `frames-crowd` and other focuses. Confirm its current
interface before reuse; add maintained flight/doorway/cold-reader checks as needed.
There is no existing flying-bat focus to pretend has already passed. Reuse fresh
evidence by matching scope/input hashes. Do not run the whole historical suite or
restore obsolete action histories just to satisfy old fixtures.

An existing inventory entry point is below; update its roster assertions from
effective declarations when adding bats. This command was inspected, not run
during prompt preparation:

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus inventory -TimeoutSeconds 300
```

**Comprehensive feature/project verification, broad mod/SAVE/traversal/performance/
platform matrices, release comparisons and all Windows exports stay deferred,
awaiting explicit user instruction and authorization.** Targeted native and
doorway checks above are in scope; parent/milestone acceptance is not.

Update population/movement/native/corpse contracts, relevant IMP/PH progress and a
compact execution/mod-review ledger with sources, schemas, actual before/after
results, remaining limits and a short human bat/doorway review route. Keep earlier
approval history and deferred gates accurate. Compact only understood inactive
owned outputs under the cleanup guide, retaining necessary evidence/unique inputs.
Leave changes uncommitted for the user's GitHub Desktop review. Report what works,
what passed, remaining obligations and the actual EST end/stop time.
