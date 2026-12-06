# PH-07 P1 — reusable dungeon enemies, ground/melee baseline

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md` first. Apply the repository's
`implement-increment` workflow, `trace-dfu-behavior` for the focused reference trace,
and `review-mod-support` for the new population interfaces. Follow EST timing rules.

## Assignment and user decisions

Add real enemies to ordinary **Explore Privateer's Hold**, replacing its single
authored opponent with reusable dungeon population. Support both **fixed/static
enemy markers** (authored type, not stationary AI) and **random enemy markers**.
Another dungeon, another placement of the same block, or a supported authored/mod
layout must use the same production interfaces through data.

On **2026-12-06**, the user requested reusable enemies for this vertical slice and
future locations, including both marker kinds, and selected **ground/melee baseline
first** over full selected population with flying, ranged and spellcasting.

Deliver the population path, qualified ground/melee definitions, multiple live
enemies, current-state native continuation and focused mod review/repairs. This is
a bounded **PH-07/08 P1** contribution, including necessary ground PH-10 integration
and ordinary per-type custody. It does not complete those rows, all LOC-013,
IMP-061 or any parent/milestone. Preparation starts no implementation, agent/chat
or runtime tests. Issuing this prompt authorizes its bounded work and targeted
verification, not comprehensive checks, exports or commits.

### Exact population boundary

The pinned five-block inventory has **25 fixed markers**: 8 rats, 6 giant bats,
3 imps, 3 skeletal warriors, 3 thieves, 1 orc and 1 archer. It has **17 random
markers** in the four border blocks; MAPS dungeon type is **HumanStronghold (2)**.
Verify effective bindings against current resolved content.

- Qualify the **15 ground/melee fixed slots**: rats, skeletal warriors, thieves
  and the orc, with appropriate actual definitions and support checks.
- Keep the **10 bat/imp/archer slots** identified with original type, source and
  provenance, explicitly excluded from this baseline with capability pending.
  Do not publish ground bats, melee-only imps/archers, substitute rats, or count
  those slots as delivered live encounters. Preserve bindings for later work.
- Bind all **17 random markers** to a separately named, explicit, replaceable
  **ground/melee baseline profile**. Choose a coherent small pool of multiple
  source-backed noncasting ground types. Qualify its entire candidate closure,
  not just the types drawn by one seed. Routine candidate/weight choices within
  this baseline are implementation decisions to document.
- Preserve/document the source HumanStronghold table/policy separately as pending
  full-population work. The baseline is an intentional project profile, not full
  classic selection. No silent full-table filtering by available providers,
  reroll-until-supported, unsupported-type substitution or unreported lost slots.

Counts describe the pinned source, not production constants. Distinguish explicit
baseline exclusions, optional placement exhaustion, disabled mod sources, quest
claims and invalid required bindings. An enabled required slot fails preparation
when its selected type cannot be placed; an enabled optional slot may settle
unfilled under its declared policy. Do not make inconvenient slots optional.

## Prerequisites and authority

Preparation inspected clean HEAD `372e61949c8b40364495c3ac7213272bb0e1e6de`.
Recheck current HEAD/status and preserve later user changes. Planning READY and
component acceptance do not establish population integration.

Read [IMP-020](../tasks/IMP-020.md) and its linked NPC-005/007/008/009/010/011/013/
014/015, COMBAT-015/016 and RULE-019 specifications.
[LOC-013](../../design/systems/LOC/LOC-013.md) governs fixed/random assignment,
suitability, visits and reset. Consult [IMP-013](../tasks/IMP-013.md),
[IMP-019](../tasks/IMP-019.md), [IMP-021](../tasks/IMP-021.md),
[IMP-023](../tasks/IMP-023.md) and [IMP-061](../tasks/IMP-061.md) for affected
interfaces. Read applicable approved GAD-01/02/03/06/07/08/09/10/11 in
[architecture decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and relevant approvals/PROJECT-DATA-D01 in
[gameplay decisions](../../design/GAMEPLAY_DECISIONS.md).

Delivered foundations and current contracts:

- [IMP-020 acceptance](../evidence/IMP-020-ACCEPTANCE-2026-11-29.md) covers its
  component contribution. Reuse [construction](../NPC_CONSTRUCTION_CONTRACT.md),
  [sensing](../NPC_SENSING_CONTRACT.md), [movement](../NPC_MOVEMENT_CONTRACT.md)
  and [attack commitment](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md).
- [PH-01](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md) supplies actual five-block
  geometry; [D1](../evidence/IMP-042-D1-2026-12-03.md) supplies bounded real
  nonmagical doors/mechanisms. Real NPC door composition is still required here.
- [Classic visual catalog](../evidence/ENEMY-VISUAL-CATALOG-2026-11-30.md) and
  [presentation contract](../ENEMY_PRESENTATION_CONTRACT.md) already map all seven
  fixed species. Art does not supply their gameplay properties.
- [P4 acceptance](../evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md),
  [ordinary custody/native](../M2_CUSTODY_PERSISTENCE_CONTRACT.md),
  [loot assignment](../LOOT_ASSIGNMENT_CONTRACT.md),
  [corpse preparation](../CORPSE_PREPARATION_CONTRACT.md),
  [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md) and
  [SAVE reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) supply real ordinary
  owner paths. Historical single-room commands are not current entry evidence.
- [PH-14 G1](../evidence/PH-14-G1-2026-12-05.md) and
  [G2](../evidence/PH-14-G2-2026-12-06.md) supply real coins, rat corpse custody,
  source-backed piles and eight dungeon treasure sources. Preserve current loot
  UI/audio, actual 150-gold starting purse, eight treasure assignments/contents,
  player drops and native continuation. Reuse
  [dungeon treasure](../DUNGEON_TREASURE_CONTRACT.md)'s authorized visit boundary
  where applicable; do not create another visit or contents store.
- Read the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
  [dependency guide](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md),
  [source assessment](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.md) and
  [inventory](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.inventory.json).
  Current [state lifetime](../STATE_LIFETIME_POLICY.md) overrides older retained
  operation/history examples in documents, code and fixtures.

## Focused trace and implementation entry points

Use the read-only DFU tree
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`:

| Source | Trace before adopting |
| --- | --- |
| `Utility/RDBLayout.cs::AddFixedEnemies`, `AddFixedRDBEnemy`, `AddEnemy` | 199/16, original/custom mobile-ID interpretation, ignored types, gender/reaction, marker height/grounding and spawn-distance activation |
| `RDBLayout.cs::AddRandomEnemies`, `AddRandomRDBEnemyClassic`, `ChooseRandomEnemyType`, alternate `AddRandomRDBEnemy` | 199/15, location seed, flags/index coupling, zero-slot draw, captured player level, land/water context and selection closure |
| `Utility/RandomEncounters.cs` | HumanStronghold index 2 includes extra classes/creatures beyond fixed PH species; level affects candidate closure |
| `Utility/EnemyBasics.cs`, `Game/Entities/EnemyEntity.cs`, `Game/Items/ItemHelper.cs` | Per-type stats, defenses, natural/equipped attacks, progression, gear and ordinary loot |
| `Game/EnemyMotor.cs` and relevant sensing/attack/serialization callers | Ground pursuit, activation, door intent and living/dead restoration as needed |

Do not copy Unity global randomness, coordinate-based LoadIDs or destructive item
replacement. Keep reference/classic/external data read-only. Record versions/hashes,
licensing/provenance, guarded corrections and intentional differences; exact
vanilla values are not goals. Disease/effect attacks, material immunity and special
attacks cannot disappear implicitly: document the limited ordinary baseline,
preserve relevant metadata and keep unavailable capabilities pending. Do not
fabricate successful MAGIC/effect collaborators.

Inspect current paths/callers (short `scripts/` paths are within `main_project/`):

- `main_project/scripts/data/layout_formats.gd::marker` recognizes treasure but
  classifies enemy 199/15 and 199/16 as `editor-other`.
  `scripts/loc/dungeon_assembly.gd` supplies effective bindings/transforms.
  `scripts/data/enemy_archetypes.gd` owns `npc.archetypes`. Extend ordinary DATA/LOC
  publication rather than hardcoded PH iteration or a parallel source registry.
- `main_project/content/scenarios/ph_geometry.json`, `ph_geometry_layout.json`
  and `main_project/content/npc/m2_encounter.json` declare the current scenario
  and rat. The authored rat uses placement-00001/record-00216; reconcile it with
  the true fixed source so there is one occupant. Preserve its actual possessions
  during continuation. The G1 dagger/arrows/12-gold example is not universal loot.
- `main_project/scripts/session/m2_entry_provider.gd` loops opponents but reuses
  `m2-opening-opponent` for construction. CORE's exact initialization ticket
  grants construction; strings alone do not authorize new actors/visits.
  `scripts/session/m2_encounter_facts.gd` supplies bounded dry/no-effects facts,
  reports no door and selects only natural sources. Replace those limits where
  population requires actual owner facts and equipped attack sources.
- `scripts/npc/enemy_construction.gd`, `sensing.gd`, `movement.gd`,
  `native_persistence.gd`, `sensing_native.gd`; `scripts/move/actor_placement.gd`;
  `scripts/combat/enemy_attacks.gd`, `enemy_attack_native.gd`, `npc_native_links.gd`;
  `scripts/loc/mechanisms.gd`, `mechanism_persistence.gd` and actual door APIs.
- `scripts/world/local_session.gd::save_validate_links` checks scenario opponent
  counts and only the first slot/archetype in one branch; another requires one
  NPC. `scripts/session/native_local_provider.gd` composes native providers.
  Replace assumptions with complete checked source/actor links, not count-only
  validation. Inspect actual payload semantics and their consumers.

## Required behavior

### Reusable bindings and once-assigned population

LOC owns source declarations/effective bindings; DATA owns definitions; WORLD owns
the authorized visit; NPC owns construction/behavior; CHAR owns stats/vitals;
MOVE owns bodies/poses; ITEM owns gear/loot/custody; COMBAT owns attacks/death;
AV presents projections; SAVE coordinates snapshots. Give the assignment fact one
explicit owner and use narrow checked requests/read-only projections.

Use stable location/layout + placed-block + local-record + role identity, separate
from visit/type assignment, actor/death/item IDs and compatibility guards. Repeated
blocks and distinct layouts must not collide. Guard source role/type, original
parameters and composed transforms. Preserve quest claims/markers and unknown
action/exceptional-axis metadata; enemy decoding never enables unknown actions.
Claimed sources cannot also publish ordinary occupants. Do not turn unavailable
quest integration into an unrestricted successful empty-claims provider.

Resolve selection and fresh setup once under authorized population with explicit
policy/context and purpose-owned RNG. Capture level, location/dungeon type, flags
and environmental inputs as applicable. Preserve source slot correlations where
adopted; document baseline differences. Inspection, frames, activation, traversal,
retry, level changes and native load cannot reroll type, health, gear or loot.
Changing a generation string is not new-visit authority. Separate population RNG
from loot, combat and unrelated decisions.

### Actual bodies and recognizable enemies

Use effective source poses and real MOVE support, full-body clearance,
locomotion/media, occupancy and final commitment checks for each selected body.
Account for staged enemies/player, physics registration timing, stairs, ceilings,
ledges, doors and bounded authored alternatives. No convenient arena relocation,
forced support success or type reroll on failed placement. Resolve imported
activation-distance semantics; authored slots are not the five-foe ambient cap.

For every enabled fixed type and random candidate, bind appropriate source-backed
level/health/stats/skills/armor, physical/defense model, dimensions, team/reaction,
sensing/movement, attack source/cadence/reach, visuals, ordinary loadout/loot and
corpse presentation. Skeleton/thief/orc cannot be rat mechanics with different art.
Use actual ITEM equipment/source eligibility for armed attacks, damage/defense and
death transfer; weapons cannot be decorative inventory. Keep stats, gear and art
independently replaceable through DATA/MOD. Qualify visual scale/feet against the
body without making images authoritative for collision.

### Multiple live enemies and real doors

Support the selected roster throughout session updates/facts, not only its first
actor. Exercise simultaneous senses, hearing, acquisition/loss/reacquisition,
physical pursuit, melee, hurt/death, remaining living enemies and multiple corpses.
Preserve Enhanced Combat AI default On and explicit saved Off; honor real clocks,
pause and input gates.

Connect selected existing nonmagical doors to NPC detection/opening and explicit
bash intent through LOC/COMBAT as required by profiles. Closed, locked, moving,
open, rejected and stale outcomes must reflect current owner facts. Ordinary
missed actor attacks cannot become door bashes. Do not keep `found:false` for an
actual blocking door, mutate mechanisms from NPC, or invent omniscient senses to
compensate for paths. Reuse bounded route interfaces and physical motor; this does
not authorize a global navigation rewrite.

Bound scheduling/query work for the actual roster. Avoid repeated whole-catalog
copies or per-actor graph rebuilding. Check startup/publication and representative
update cost with the complete current adapter composition, all five blocks and
selected population, treasure and doors; no broad benchmark matrix.

### Record lifetimes and native continuation

Document each new/changed record's owner, purpose, consumers and release condition:

| Record | Useful lifetime and consumers |
| --- | --- |
| Source definitions/guards | Resolved content/layout; LOC, population, diagnostics and native compatibility |
| Assigned type or explicit absent/excluded fact, source-to-actor/death association | Current authorized visit while preventing respawn/reroll; NPC/CHAR/MOVE/ITEM/AV/SAVE and later reset |
| Living actor, vitals/pose/gear, cooldowns and applicable memory | Current gameplay facts through owning domains; expire memory/cooldowns through owners |
| Death/corpse identity and contents | Current visit defeat, retrieval and protected obligations; no death/load loot regeneration |
| Construction/placement/item/callback processing | Only until consumers finish or cancel recovery; release completed request/result/roll/phase trees and indexes |
| Handles/tickets/subscriptions | Current runtime scope; rebuild current bindings on load, reject stale delivery |

Audit touched construction/native code: `_operations` and its 4,096 retention
guard are not a lifetime policy. Separate current actor/source facts from completed
construction processing and remove obsolete bookkeeping within scope. No completed
request sets, receipt histories, replay journals, hash chains or compaction. Keep
genuine current facts and unfinished obligations until their purpose ends.

Extend real native composition and complete cross-owner validation. Fresh-process
load restores all assignments, living/dead IDs, current poses/vitals/gear and
partially/fully retrieved corpses without construction, new draws, duplicate loot,
activation/kill/acquisition replay. Loading inside and scene/block rebinding keep
the visit. Reject SAVE until unsupported work settles, or explicitly support only
genuinely unfinished owner work; completed construction trees are not native state.

Reject missing/changed required profiles, incompatible bindings, duplicate actor
ownership, missing/extra associations and wrong custody/body/death links at their
proper validation boundary. Verify outgoing-session preservation on preflight
failure and truthful failure/recovery after replacement. No old-save migration or
restoration of historical processing courses is required.

Full departure/reentry reset and quest persistence remain later LOC-013 work.
Define owner dispositions for that future boundary; do not reset on menu/title,
destroy acquired items, or treat native load as fresh population.

## Targeted verification and mod support

Add maintained focused population selectors/launcher using production interfaces,
independent headless/rendered commands, isolated storage and controlled seed/clock/
input. `main_project/tools/verify_ph_geometry.ps1` and `verify_ph_combat.ps1` show
current entry/cold-reader patterns but have no population selector yet.
`verify_m2_persistence.ps1` unconditionally rejects retired selections. Do not copy
its old commands or run an export checkpoint script. Document actual new commands.

1. Inventory every fixed/random binding; independently assert pinned 15 enabled
   fixed, 10 capability exclusions and 17 baseline-random sources. Report actual
   live/pending/unfilled outcomes and causes; no duplicate opening rat. Render
   representative central/border routes and source art/body/pose agreement.
2. Qualify the entire random pool and every enabled type's real construction,
   contact/defense, gear/loot and retrieval. Prove captured level/context and no
   rerolls after inspection, retry, level changes and reload.
3. Block required/optional slots and exhaust only eligible alternatives. Interrupt
   construction/placement/ITEM delivery; retry/cancel/retire. Check no leaked bodies,
   duplicate actors/grants or completed processing growth, and reject stale tickets
   and unauthorized fresh-population requests.
4. Exercise multiple living enemies, actual occlusion/hearing, blocked routes and
   eligible door opening/bashing, including owner rejection/staleness. Kill/loot
   more than one while others remain active; verify pause/menu behavior.
5. Write/cold-load settled living, mixed living/dead, partial and depleted-corpse
   states. Compare exact identities/current facts, including multiple same-type
   sources. Negative omitted/extra/misbound cross-links must defeat count-only
   or first-entry validation without rejecting valid order-independent state.
6. Demonstrate reuse with a second small authored layout and repeated block
   placements. Through installed MOD and captured loose overrides change source
   enable/required policy, fixed type, random pool/weights and supported archetype/
   body/art/loadout. Verify actual consumers, stable identities, locked publication,
   installed → loose precedence and atomic malformed/missing/wrong-kind/unsupported
   candidate rejection. No PH-ID conditionals in reusable owners.
7. Check directly affected kit/gold, eight treasure sources/current contents,
   drops/coins, doors, loot UI and corpse retrieval/native behavior. Reuse fresh
   evidence only where source/inputs/consumers remain applicable; this is not the
   whole historical regression matrix.
8. Record representative startup, roster update/query and native costs with
   source identity/actual population. Diagnose regressions without invented
   budgets, weakened assertions or competing heavy jobs distorting measurements.

Perform focused `review-mod-support` across definitions, source discovery,
identities, selection, publication, consumers and native compatibility. Implement
scoped findings and maintain regression coverage at failed boundaries. Routine
contract-preserving repairs are authorized here; material gameplay/architecture
conflicts require clarification.

## Exclusions, deferred gates and completion evidence

Keep flying/swimming, ranged/projectile combat, imp/human casting, disease/effects,
full HumanStronghold selection, special loot, whole quest/guard/faction/ecology/
ambient systems and actual exit/reentry reset pending. Do not tune player accuracy/
health, enemy strength or global difficulty to hide missing capability or pass
checks. Reuse does not require speculative frameworks or every future biome.

Comprehensive PH/project qualification, broad integration/regression/stress/corpus/
platform matrices and Windows debug/release exports are **deferred, awaiting
explicit user instruction and authorization** for the specific scope. Assignment,
completion and mod review do not supply it. Whole PH-07/08/09/10/11/12/13/14/20/24
and parent/milestone acceptance retain their remaining gates.

Update PH review/dependency progress, affected task/owner contracts and execution
evidence. Report profile/candidate closure, source trace/provenance/differences;
owner/consumer/release and SAVE boundaries; changed files, actual commands,
source/engine identities/results; mod findings/repairs; captures and a short
ordinary Explore human route; outstanding dependencies/deferred checks. Supply
data examples showing a future dungeon/mod using the same interfaces.

Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md): after jobs finish, retain compact
reports/logs/reviewed captures and unique inputs, remove only understood inactive
task-owned reproducible outputs using exact path/activity/reparse checks, and
record cleanup. No unnecessary copied builds or cleanup of unrelated roots.

Leave changes **uncommitted** for user review in GitHub Desktop. No commit, push,
branch switch, merge, new chat or agent launch. Report actual end/stop time in
EST and unfinished work; ground/melee baseline delivery is not full population
or parent acceptance.
