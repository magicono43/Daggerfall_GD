**P3 accepted, 2026-12-02:** See [acceptance](../evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md). Continue with the [P4 prompt](M2-PLAYABLE-INTEGRATION-4-PROMPT.md) when issued; this delivered P3 assignment is historical scope context.

**Superseded bookkeeping / delivered assignment:** This P3 prompt is retained for scope context, not permission to repeat its old history/compatibility method. Apply root AGENTS.md, [state lifetime policy](../STATE_LIFETIME_POLICY.md) and [current combat/impact contract](../COMBAT_IMPACT_STATE_CONTRACT.md). The later user explicitly rejected permanent action histories, checkpoint/hash compaction and preservation of older saves/history courses. Read current task/readiness status before starting any further increment.

# P3 assignment — one live melee encounter that still saves

**Prepared for another chat; preparation does not dispatch implementation.**
When the user issues this file as an implementation assignment, implement P3 of
[the playable-build plan](../PERSISTENT_PLAYABLE_BUILD_PLAN.md). P3 is an integration
label under existing owners, not a new IMP ID. Use the same maintained project and
ordinary **Start M2 Encounter** path. Do not start P4/P5/M3, create another chat or
agent, accept IMP-024/M2, or start comprehensive verification/exports.

## Objective and accepted starting point

Add one visible, autonomous, supported ground melee opponent to the existing
textured opening room. The player can approach, move, jump, receive and deal real
damage, pause/resume, save at a supported settled encounter boundary, quit
normally, launch a fresh process, Load Game and continue fighting the same living
opponent. Preserve its identity, assigned stats/gear, health, pose, sensing/motion
current observations, cooldown/cadence and genuinely unfinished outcomes. Completed
attack/receipt trees are not persistent gameplay state. Use real owners, not a stationary
player review, tuned guaranteed hit, simulated damage, or test success provider.

P1 and **P2, including both ordinary-play repairs, are explicitly user-accepted**:
[P1 acceptance](../evidence/M2-PLAYABLE-P1-ACCEPTANCE-2026-12-02.md),
[P2 acceptance](../evidence/M2-PLAYABLE-P2-ACCEPTANCE-2026-12-02.md),
[P2 execution/repairs](../evidence/M2-PLAYABLE-P2-2026-12-02.md), and
[walking persistence contract](../M2_WALKING_PERSISTENCE_CONTRACT.md).
The user reported saving/loading working, then accepted P2 after the jump repair.
Do not invent individual unreported physical-device/checklist passes.

Preparation HEAD is `4882e47acdae2101e7ba8af448c4be2c147c4bd2`; the worktree was
clean before acceptance/handoff documentation. Inspect actual HEAD/status and
preserve later user changes. Leave implementation uncommitted for GitHub Desktop.

## Required reading and dependency evidence

Read root `AGENTS.md`, this plan's P3 row, M2 in `MILESTONES.md`, the current
`IMPLEMENTATION_READINESS.md`, and `main_project/scripts/session/M2_ENTRY.md`.
Apply the repository `implement-increment` skill. Read relevant sections/callers;
do not load the whole historical design catalog or run old courses to reach hooks.

- [IMP-019](../tasks/IMP-019.md) and [IMP-020](../tasks/IMP-020.md), with accepted
  [combat contribution](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md) and
  [NPC contribution](../evidence/IMP-020-ACCEPTANCE-2026-11-29.md). Follow their linked
  increment/mod-repair evidence when consuming those interfaces. Their accepted
  component implementations do not establish this production encounter/native AI.
- Task-linked approved NPC-005/007/008/009/010/011/013/015, LOC-013,
  COMBAT-001/002/003/004/005/010/012/013/015/016 and RULE-012–016/019 as relevant.
  Authority lives in `design_docs/design/systems/<SYSTEM>/<FEATURE>.md` and
  `design_docs/design/GAMEPLAY_DECISIONS.md`. NPC-014's actual door work is excluded.
  Use approved GAD-01–07/09–12 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md` and DEV-014.
- Contracts in `design_docs/development/`: `NPC_CONSTRUCTION_CONTRACT.md`,
  `NPC_SENSING_CONTRACT.md`, `NPC_MOVEMENT_CONTRACT.md`,
  `ENEMY_ATTACK_COMMITMENT_CONTRACT.md`, `PLAYER_ATTACK_TIMING_CONTRACT.md`,
  `PLAYER_CONTACT_CONTRACT.md`, `PHYSICAL_SETTLEMENT_CONTRACT.md`,
  `FIRST_PERSON_FEEDBACK_CONTRACT.md`, `ENEMY_PRESENTATION_CONTRACT.md` and
  `CLASSIC_ENEMY_VISUAL_INVENTORY.md`.
- Retain the P2 SAVE/ITEM contracts: `SAVE_CAPTURE_FORMAT_CONTRACT.md`,
  `SAVE_PREFLIGHT_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`,
  `SAVE_RECONSTRUCTION_CONTRACT.md`, `SAVE_COMPLETION_CONTRACT.md`,
  `SAVE_PUBLICATION_RECOVERY_CONTRACT.md`, `SAVE_SLOT_WORKFLOW_CONTRACT.md`,
  `ITEM_PERSISTENCE_CONTRACT.md`, and relevant equipment/condition/construction
  contracts. Retain `main_project/scripts/move/PLACEMENT.md`, `time/README.md`,
  `loc/LOCATION_ASSEMBLY.md` and `av/VIEW_COMPOSITION.md`.
- For required death acknowledgements, use existing accepted
  [IMP-021 contribution](../evidence/IMP-021-ACCEPTANCE-2026-11-30.md) and
  `CORPSE_PREPARATION_CONTRACT.md`; ordinary retrieval/loot integration stays P4.

## Concrete source entry points and gaps

Repository paths below start at this root; `res://` starts at `main_project/`.
For compactness, `scripts/`, `content/`, `tests/` and `tools/` in the table and
implementation sections are relative to `main_project/`.

| Boundary | Existing files and necessary work |
| --- | --- |
| Normal entry/content | `scripts/startup/startup_shell.gd`, `scripts/startup/provider_boundary.gd`; `scripts/data/m2_scenarios.gd`, `scripts/data/m2_layout_inputs.gd`; `content/scenarios/m2.json`, `content/scenarios/m2_layout.json`, `content/scenarios/m2_resources.json`; `scripts/session/m2_entry_provider.gd`. Current scenario validation fixes opponents/effects/possessions to empty and declares the walking capability. Extend explicit DATA content, references and gated initialization together. |
| Runtime/completion | `scripts/session/session_lifecycle.gd`, `scripts/session/session_shell.gd`, `scripts/session/native_local_provider.gd`, `scripts/session/native_local_motion.gd`. Actual readiness service inventory, TIME ordering, recovery and presentation exist. Native runtime currently binds walking/ITEM/WORLD and enabled physical/player combat when qualified, but does not restore the complete live NPC sensing/movement/enemy-resolution composition. |
| Construction/identity | `scripts/npc/enemy_construction.gd`, `scripts/npc/native_persistence.gd`; `scripts/move/actor_placement.gd`, `scripts/move/actor_motor.gd`; `scripts/char/actor_state.gd`, `scripts/char/native_persistence.gd`; ITEM construction/equipment. Reuse authored slot/archetype requests and retained assignments; do not manually instantiate a gameplay actor or rerun construction/grants on load. Check necessary fresh-operation requester support before reveal. |
| Sensing/movement | `scripts/npc/sensing.gd`, `scripts/npc/movement.gd`; `scripts/data/sensing_policy.gd`, `scripts/data/npc_movement.gd`; `content/npc/sensing.json`, `content/npc/movement.json`, `content/npc/archetypes.json`. Sensing's `sensing-native-idle-v1` rejects all populated tracking/target/retaliation/outcome/alert/practice/reassessment ledgers. Motion's `npc-motion-native-idle-v1` rejects populated states/bash. Real historical AI data is currently unsupported, not automatically transient. |
| Combat/native aggregate | `scripts/combat/enemy_attacks.gd`, `scripts/combat/player_attacks.gd`, `scripts/combat/player_contacts.gd`, `scripts/combat/player_contact_world.gd`, `scripts/combat/melee_contact.gd`, `scripts/combat/physical_settlement.gd`, `scripts/combat/native_persistence.gd`. `enemy-attacks-native-idle-v1` rejects states/outcomes. The native aggregate owns validation/hydration of physical/player/enemy/sensing/motion records; it does not own their domain facts. Preserve real CHAR/ITEM ordered settlement and exact physical-policy/provenance checks. |
| Physical continuation | `scripts/move/native_persistence.gd` currently rejects NPC bodies with nonzero sequence or nonempty last-motion state. Extend actual NPC MOVE continuation with AI serialization; a saved position alone is insufficient. Keep player proof clocks, jump IDs, motion margin and capsule validation. |
| Saved context | `scripts/world/local_session.gd` verifies the saved walking scenario against current DATA, requires disabled combat, no NPC operations and no possessions. Introduce a qualified encounter context/capability without making walking-only records silently combat-enabled. |
| AV | `scripts/av/enemy_visuals.gd`, `scripts/av/enemy_visual_resources.gd`, `scripts/av/first_person_visuals.gd`, `scripts/av/combat_feedback.gd` and the existing DATA visual/first-person/feedback profiles. Reuse actual mobile art and owner-timed cues; a debug capsule or fixture hurt/death flag is not production appearance or settlement. |

Useful diagnostic examples: `main_project/tests/physical_settlement_cases.gd`,
`attack_cases.gd`, `movement_cases.gd`, `sensing_cases.gd`,
`enemy_construction_cases.gd`, `native_completion_cases.gd` and
`native_restore_mod_cases.gd`. These include controlled effect/relationship/route/
source-selection providers and generated content. Read them for interfaces and
failure examples; do not promote their providers, review gear, tuning, fixed IDs
or generated packages into normal play, or execute their entire inherited matrix.

## Required implementation boundaries

### 1. Explicit moddable encounter and real owner facts

Select one supported existing ground melee archetype with valid physical model,
loadout and visible art. Publish its scenario/slot/placement and required source
resources through normal DATA/MOD/loose attribution and content locking. Keep
stable originating identities, explicit units, provenance and licensing. Add only
the selected resources needed for this slice; do not sweep/import every enemy.
Prove the actual player and enemy capsules can approach and fight in this opening
room without doors, actions or a separate arena. Source remains
`packs/m2#opening-room`, `packs/classic#block-1094` (S0000999.RDB), location
`packs/classic#place-04310`. Keep classic/reference data read-only and exceptional
action/axis records non-executing under AGENTS policy.

Keep the authored M2 Explorer and existing player inventory semantics. Use actual
unarmed/melee source selection if supported. Any narrowly necessary authored
ordinary loadout must be explicit, replaceable scenario content initialized once
through ITEM, distinct from M3 grants; do not copy the review's equipment bundle.
Enemy equipment/natural sources must come from real ITEM/archetype projections.
Do not infer combat properties from sprite, capsule size or display name.
New Game remains the full character creator with its honest current opening/grant
limitation; this explicit authored encounter does not complete IMP-036/M3.

Compose checked perception/relationship, movement/media/route/contact, attack
restriction/source and settlement callbacks from CHAR/ITEM/WORLD/LOC/MOVE and
approved NPC/RULE facts. Explicit scenario hostility and no-effects constraints
must be validated against actual required sources, possessions and owner state.
An absent MAGIC/QUEST/LAW/FACT collaborator is not an unconditional permissive or
false answer. Unsupported required semantics reject precisely. Do not introduce
full magic, law, quest, faction simulation or fake their success. Ordinary obstacle
collision/contact remains real; unsupported door requests must stay unavailable.

CORE owns covered initialization, service admission, lifetime, gates and one
terminal outcome. If fresh NPC requester/registration needs initialization support,
extend its checked operation-scoped interface; never set ready early or hide a
post-ready test setup. Preserve TIME → sensing → enemy/player combat → movement
ordering, actual player movement and independent pause/recovery holds.

### 2. Real combat with safe outcomes

Use existing player input/admission/contact and enemy intent/admission/commitment
through real physical settlement, RULE formulas, CHAR health/fatigue/practice and
ITEM condition/equipment. Both actors must actually move and be hittable under
approved reach/facing/obstruction rules. No direct health edits, guaranteed-hit
policy, stationary substitute player or second controller/resolver.

Preserve captured target/source, committed marker, assigned draws, cadence,
interruptions, retries and once-only acknowledgements. AV observes those facts;
animation cannot apply damage. Use real opponent appearance and ordinary fist/
weapon presentation, with scoped teardown and current rendering preferences.

Player/enemy death must settle safely through existing authoritative paths, with
no immortal opponent, still-active dead body, duplicate death or hidden recovery.
P4 owns user retrieval/loot and complete post-death custody round-trip. Reuse
required existing corpse acknowledgements without turning P3 into that increment.
Report any unqualified death-boundary save explicitly; never resurrect an enemy,
weaken an already-qualified corpse path or claim P4 from living-enemy persistence.

### 3. Owner-defined live AI native persistence

Extend sensing, NPC motion, enemy attack and physical MOVE native records and
runtime rebinding coherently. Declare versions/capabilities, required definitions,
portable identities, cross-owner references, supported phases and compatibility.
Retain authoritative target knowledge/uncertainty, retaliation, reassessment,
elapsed eligible clocks, remaining intervals/opportunity phase, assigned outcomes,
required operation serials/receipts, motion/impulse state and settled consequences.
Validate owner semantics and links before teardown; plain JSON shape alone is
insufficient. Fresh geometry/provider/session capabilities must replace runtime
handles without rewriting durable identities or replaying side effects.

At minimum, save a **living enemy after real sensing, movement and committed
combat**, with current state after completed work has been released, then cold-load and continue its sensing/movement/
attacks and the moving player's attacks. Merely saving an untouched idle spawn,
waiting for empty dictionaries or killing/removing the enemy does not meet P3.
Pausing freezes eligible time; genuinely unfinished work remains recoverable. Hostile proximity or combat
alone cannot prohibit saving. Unsupported unfinished/issued technical work can
reject capture with its precise owner/phase and a usable recovery/resume route.
Do not advance gameplay to manufacture settlement or erase current cooldowns/debt
to fit idle schemas. Release processing records when their required purpose ends,
with current cursors/owner acknowledgements preserving duplicate/retry/load safety.
Do not preserve completed histories merely to satisfy this earlier assignment.

Restore the same actor/character IDs, assigned health/gear, pools/condition/custody,
positions/facing, visit and clocks. Do not reroll assignment or already assigned
attack results, re-grant items, replay damage/wear/practice, reset cadence or award
offline catch-up. Future randomness follows approved CORE/RULE policy; do not
serialize generator objects or invent a new stream. Restore all actual live
services before readiness/reveal; UI, queries and callbacks must not advance AI.

### 4. Preserve accepted P2 saves and repairs

Existing P2 saves must remain loadable as **walking-only sessions**, without an
enemy spawning just because the current new-entry menu now offers P3. Preserve
the meanings of `m2-walking-native-v1`, required legacy scenario/layout/actor
definitions and disabled-owner records. Use an explicit new encounter capability/
version and retained legacy definitions, or an owner-approved documented migration;
do not just change the current scenario requirements and invalidate old saves.
Dispatch from saved validated capability, never mesh, filename, current menu choice
or empty roster. Preserve existing supported exterior records and native factory/
physical-policy guards. Invalid required content must reject before outgoing
teardown; late failure stays covered and exposes independent recovery.

Carry the two accepted P2 repairs forward:

- Standing on flat ground can still retain prior walk-off history. Native MOVE
  transports bounded gait/inherited velocity vectors; actual performed poses use
  published motion clearance while retaining placement policy/provenance checks.
- Durable `ground.jump_sequence` is independent of transient input ordering.
  A cold-loaded first standing jump works without walking/running; held Space
  stays quarantined until release/fresh press. Preserve costs/receipts and serial
  high-waters rather than reusing input counters as persistent operation IDs.

## Observable acceptance and focused verification

1. Ordinary launch/setup/title/Start M2 Encounter enters the same textured area
   with one visible correctly placed living opponent. Player walking/look/jump,
   inventory/HUD/view, pause/settings, return/title/re-entry and clean retirement
   remain usable. No fixture flags, `.runs` inputs or generated mods are required.
2. Enemy acquires/pursues using real facts, respects actual obstruction and performs
   owner-timed melee. Player and enemy both deal real damage while the player can
   move; miss/blocked/ineffective/interrupt/technical failure remain distinct.
   Confirm readable appearance/timing/reach and no stale hit after retirement.
3. After actual live combat/sensing/motion and required delivery release, stock Save commits at a
   documented supported boundary. Normal quit → separate cold process → stock
   Load restores the same living enemy and owner state. It resumes sensing,
   movement and attacks with retained health/equipment/pose/cadence; player can
   immediately jump, move, fight, save again and reload without duplicates.
4. Exercise a precise unsupported unfinished operation/retry where applicable,
   failed overwrite preserving the prior generation, invalid required content
   preserving outgoing facts, stale callbacks and covered late placement/runtime
   failure with visible recovery. Never clear independent holds or windows.
5. An actual P2-produced generation still cold-loads without opponents/enabled
   combat. Old-format compatibility is not required; select only an affected current fresh-save
   route if changed dispatch/policy requires it. Record exact source/input reuse.
6. A valid data-only encounter/appearance override reaches real consumers with
   attribution; invalid slot/archetype/required-policy references fail publication
   or preflight. Preserve mod precedence, stable identities and deterministic
   publication; do not silently replace external modifications.

Add maintained **independently callable headless and rendered P3 selections**
through production entry/capture/preflight/completion and an actual separate
writer → normal process exit → cold reader. Fixed seed, eligible clock/input and
isolated storage must yield explicit expected/actual owner assertions. Successful
generations come from real play/setup requests, not fabricated native payloads.
Label controlled failure boundaries and source fixtures. Capture retained
assignment/attack/settlement/restore identities so duplicate damage, cost, RNG
draw, gear or clock reset would fail, rather than checking only `ready == true`.
Render actual reach, player/enemy motion/attack presentation, load cover and
recovery; review at least one useful capture. Supply a short ordinary-play human
checklist separate from simulated inputs.

Existing verified launcher names (diagnostic/affected-boundary reuse, not P3 passes):

```powershell
& ./main_project/tools/verify_m2_entry.ps1 -Mode headless
& ./main_project/tools/verify_m2_entry.ps1 -Mode rendered
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -SaveRegression
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -SaveRegression
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -BoundaryFailures
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -ExteriorCompatibility
```

Choose proportionate checks for changed behavior and directly affected callers;
do not execute every command or inherited historical course automatically. Keep
previous pass counts attributed to their source versions. If shared startup/
publication/query paths change, make one focused uncontended observation using
complete adapters and realistic selected content; check indexed/narrow lookup and
preparation reuse. Small fake rosters alone prove neither scaling nor a new budget.
Follow AGENTS bounded concurrency; prefer one demanding job at a time.

**Comprehensive feature/project checkpoints, broad regression/integration/stress/
performance/platform matrices, corpus sweeps and all Windows debug/release exports
remain deferred, awaiting explicit user instruction and authorization for their
specific scope.** This prompt, acceptance criteria, accepted component checkpoints
and skill defaults do not grant that permission. No P4/P5 or full M2 closure.

## Delivery

Update P3 execution/progress evidence, affected owner/compatibility contracts,
`scripts/session/M2_ENTRY.md`, test commands, relevant IMP-019/020/022/023/024 links
and current plan/backlog/dependency/readiness/M2 loop. Preserve accepted component
history and P1/P2 acceptance. Record exact runtime/input/build identity, real versus
controlled providers, source/mod provenance, failed and passing targeted runs,
reviewed captures and remaining real integrations/deferred gates. Explain the
supported save boundary and migration/legacy handling in player-usable terms.

Clean understood inactive task-owned `.runs` outputs under
`RUN_ARTIFACT_CLEANUP.md`, retaining compact reports and unique inputs. Never remove
ordinary player storage or unrelated/active roots. Report changed files, actual
start/end EST timing, checks and limitations. Leave changes uncommitted; the user
reviews, commits and pushes through GitHub Desktop. P3 acceptance, P4/P5, M3,
IMP-024/M2 joint acceptance and separately authorized comprehensive/export gates
remain with the user and their named owners.
