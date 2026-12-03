# P4 assignment — defeat, retrieve and persist custody

Prepared for another chat on 2026-12-02. Issuing this file as the implementation
prompt authorizes **P4 only** of `design_docs/development/PERSISTENT_PLAYABLE_BUILD_PLAN.md`,
including necessary repairs to its directly affected owners. Preparation starts
no implementation, agent/chat, runtime verification or exports. P4 is an integration
label, not a new IMP task. Leave changes uncommitted for GitHub Desktop.

## Objective and accepted prerequisites

Extend the same ordinary **Start M2 Encounter** session: fight and defeat its rat,
target the corpse with stock Activate/Grab, retrieve ordinary loot into the existing
inventory, save, quit normally, cold Load Game and continue. The enemy stays dead;
corpse, container, items, remaining quantities and player custody restore exactly.
A pre-death save restores its own living branch. Reopening, retrying and loading
must never reroll loot, respawn the defeated actor or duplicate possessions.

The user explicitly accepted P3, including its delivered follow-up simplifications:
`design_docs/development/evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md`.
P1/P2 and the contributing IMP-017/018/019/020/021/022/023 component scopes retain
their recorded acceptances. IMP-021's parent acceptance is in
`design_docs/development/evidence/IMP-021-ACCEPTANCE-2026-11-30.md`.
Those contributions supply interfaces; they do not establish this P4 production
loop. Current code intentionally rejects post-defeat native saves and nonempty
possessions in several P3-specific fact/native guards. Extending those guards with
real owner proofs is part of P4, not a missing prerequisite to hide.

Preparation HEAD: `07dc3b011a0e2a8c72e798fad922677385704f2a`, initially clean.
Inspect actual status/HEAD and preserve subsequent user work. No individual human
checklist/device result is inferred from acceptance.

## User decisions that govern this increment

- Apply root `AGENTS.md` and `.agents/skills/implement-increment/SKILL.md`.
  State reliable start/end EST times and estimate substantial work.
- Keep processing records only until their actual purpose finishes, then remove
  them and auxiliary indexes. No accumulating action receipts, permanent dedup
  sets, replay journals, checkpoint/hash-chain compaction or lifetime action caps.
  A fixed cap that eventually fills is not cleanup.
- Preserve current gameplay facts for their purpose: confirmed death/corpse/source
  identity, actual items/custody/condition, current equipment and a minimal
  already-assigned loot marker, including an empty assignment. These prevent
  rerolls/duplication; raw rolls, construction choices and fulfilled transfers are
  not required historical proof. Pending work retains only the exact decisions
  still necessary to finish safely, then releases them.
- No old-save compatibility, migrations or preservation of historical sustained
  tests is required. Advance relevant schemas/registrations explicitly and build
  targeted current tests. Never revive history to satisfy an old fixture.
- Keep verification focused. No comprehensive checkpoint, broad regression/stress/
  platform matrix, corpus sweep or debug/release exports without separate explicit
  user instruction authorizing that scope. Acceptance criteria do not grant it.
- Do not inspect `.runs`, including its contents or artifact inventory. Avoid
  generated caches, reference corpora and similarly large directories. Use current
  source, compact named evidence and isolated `main_project/tests/.checks/` roots.
- Resolve routine engineering/source choices autonomously. Ask the user when a
  concrete material gameplay/architecture choice is otherwise being assumed;
  explain the choice and continue independent work while awaiting the answer.

## Required reading — scoped current authority

Read the P4 row in `PERSISTENT_PLAYABLE_BUILD_PLAN.md`, current M2 section of
`MILESTONES.md`, `IMPLEMENTATION_READINESS.md`, and
`main_project/scripts/session/M2_ENTRY.md`. Development paths in this section are
under `design_docs/development/` unless an explicit prefix is given.

- `STATE_LIFETIME_POLICY.md`, `ORDINARY_ACTIVITY_STATE_CONTRACT.md`,
  `COMBAT_IMPACT_STATE_CONTRACT.md`, `STEALTH_PRACTICE_STATE_CONTRACT.md`, and
  `M2_ENCOUNTER_PERSISTENCE_CONTRACT.md`. These supersede older bookkeeping.
  Current envelopes: CHAR `char-native-v4`, MOVE `movement-native-v3`, combat
  `combat-native-v2`; sensing native v2, physical/player native v2 and compact
  `lethal-state-v2`. Inspect current constants before changing interfaces.
- `tasks/IMP-021.md` and relevant approved ITEM-020/022, COMBAT-020/021,
  MOVE-018/019/022 and LOC-014 sections under `design_docs/design/systems/`.
  Read their applicable decision IDs in `design_docs/design/GAMEPLAY_DECISIONS.md`.
  Use approved GAD-01/03/04/09/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md` as relevant.
- `LOOT_ASSIGNMENT_CONTRACT.md`, `CORPSE_PREPARATION_CONTRACT.md`,
  `WORLD_RETRIEVAL_CONTRACT.md`, `ITEM_PERSISTENCE_CONTRACT.md`,
  `ITEM_CONSTRUCTION_CONTRACT.md`, `ITEM_EQUIPMENT_CONTRACT.md`,
  `SAVE_NATIVE_OWNER_CONTRACT.md`, `SAVE_CAPTURE_FORMAT_CONTRACT.md`,
  `SAVE_PREFLIGHT_CONTRACT.md`, `SAVE_RECONSTRUCTION_CONTRACT.md`,
  `SAVE_COMPLETION_CONTRACT.md` and `SAVE_SLOT_WORKFLOW_CONTRACT.md`.
  Read adjacent source/details only when an actual dependency requires them.
- P3 delivery is recorded in `evidence/M2-PLAYABLE-P3-2026-12-02.md`.
  That earlier delivery predates the current lifetime simplifications. Its
  historical history/compatibility claims and old commands are not requirements.
  Current simplification contracts carry their scoped verification/deferred ledger.

## Concrete entry points and known work

Paths in this table are relative to `main_project/`. Extend existing owners and
the existing normal entry/load path; do not introduce a second inventory, combat
resolver, save catalog, actor controller or demonstration room.

| Boundary | Current source and P4 responsibility |
| --- | --- |
| Scenario and assignment | `scripts/data/m2_scenarios.gd`, `scripts/data/loot.gd`, `content/scenarios/m2_melee.json`, `content/npc/m2_encounter.json`, `content/items/loot.json`, `content/combat/m2_corpses.json`, `scripts/session/m2_entry_provider.gd`: declare a small nonempty ordinary loot selection through real DATA/ITEM assignment. Keep this authored encounter's additions explicit; do not imply a universal vanilla rat drop table. |
| NPC inventory and death | `scripts/npc/enemy_construction.gd`, `scripts/npc/native_persistence.gd`, `scripts/char/actor_state.gd`, `scripts/combat/corpse_preparation.gd`, `scripts/combat/corpse_persistence.gd`: preserve actual construction, compact confirmed death, one remains/container identity, readiness, support and custody. Death/rebuild/inspection must not generate loot. |
| Loot and transfers | `scripts/item/loot_assignment.gd`, `scripts/item/construction_owner.gd`, `scripts/item/collections.gd`, `scripts/item/native_state.gd`, `scripts/item/persistence.gd`: reuse validated ITEM plans, capacity, identity/provenance and callback-free commitment. Existing assignment `_states`/`_source_keys` and collection/construction receipts include legacy retention; simplify the paths activated by P4 and their native dependencies instead of persisting completed processing trees. |
| Stock interaction | `scripts/move/world_interaction.gd`, `scripts/move/interaction_persistence.gd`, `scripts/world/local_session.gd`, `scripts/ui/inventory_view.gd`, `scripts/ui/inventory_input.gd`: bind actual WORLD access facts and existing player ITEM requester. Resolve the real target/reach/obstruction, open the stock remote pane and move exact quantities. Interaction `_moves` currently retains committed requests/results/follow-up; release fulfilled entries and corresponding ITEM receipts. |
| Real encounter facts | `scripts/session/m2_encounter_facts.gd`, `scripts/char/actor_state.gd` (`lethal_sources`), `scripts/world/local_session.gd`: replace P3's blanket empty-possession proof with narrowly validated ordinary possessions. Picking up loot must not disable sensing/movement/combat or permanently strand the no-effects death directory. Do not replace unavailable MAGIC/QUEST/LAW facts with generic success. |
| Native capture/completion | `scripts/session/native_local_provider.gd` explicitly blocks defeated NPCs during preflight and capture. `scripts/world/local_session.gd` also assumes no grants/possessions. Extend supported current death/corpse/ITEM/interaction state, required references, source compatibility, participant registration and reconstruction. Removing rejection strings alone is insufficient. |
| Physical/AV reconstruction | `scripts/session/native_local_motion.gd`, `scripts/move/native_persistence.gd`, `scripts/combat/native_persistence.gd`, `scripts/combat/npc_native_links.gd`, `scripts/av/corpse_visuals.gd`, `scripts/av/enemy_visuals.gd`: restore nonblocking dead bodies/real corpse support and target Areas, omit defeated AI, rebind current owner identities and preserve independent input/view/recovery holds. |
| Maintained checks | `tests/m2_stealth_cases.gd`, `tests/m2_consequence_cases.gd`, `tools/verify_m2_persistence.ps1` show current stock entry, separate-process native checks and `.checks` confinement. Older `tests/world_retrieval_cases.gd` / `tests/loot_assignment_cases.gd` are interface examples with controlled providers; inspect actual names before reuse and do not execute inherited broad matrices. |

Check every named file/interface against the checkout. Repair direct dependency
defects within scope and document them. Do not copy controlled law/quest/spell
providers, generated packages, fixed successful transfers or review gear into play.

## Implementation obligations

1. **Assign ordinary loot once through its owner.** Use the existing authorized
   NPC/ITEM construction/loot boundary, before defeat where required. Choose a
   coherent small supported mundane baseline using standing data-source authority;
   record provenance and keep tables/profiles/amounts replaceable through normal
   shipped → MOD → loose precedence and locked publication. If extra classic icon/
   corpse resources are actually needed, extend `content/scenarios/m2_resources.json`
   only for the selected inputs, with provenance/licensing; do not sweep the corpus. Do not grant directly
   to the player, reroll on death, or manufacture a second loot store. Preserve the
   current Explorer, room, rat AI/accuracy/health and natural combat path.
2. **Prepare actual remains and retrieve through stock input.** Confirm death
   through CHAR; finish required cleanup/transfer before making contents accessible.
   Bind actual unclaimed hostile-room WORLD access, no selected spell where proved,
   ready corpse identity and the existing player requester. Targeting is blocked
   by geometry/out-of-reach/stale incarnations. Info/refresh are query-only. Opening
   inventory must pause/hold through existing owners and release its lease on close.
3. **Give each activated record a lifetime.** List owner, purpose, consumer and
   release condition for loot assignment, corpse work, ITEM transfer and interaction
   follow-up. Keep a compact once-assigned source fact even when its container is
   empty/taken, and actual resulting item/corpse state. Release fulfilled raw draws,
   request/results, cleanup/transfer receipts and auxiliary indexes. Pending errors
   preserve committed effects and only still-required recovery. A deferred full
   ITEM audit is not permission to add a new permanent P4 action history.
4. **Persist the resulting branch, not action replay.** Qualify supported settled
   boundaries before death, after death with contents untouched, after partial
   retrieval and after emptying/closing. Restore source assignment, corpse/current
   contents and player custody directly, without death callbacks, grants or loot
   draws. Require matching CHAR/NPC/corpse/ITEM/WORLD/MOVE links before teardown.
   Transient rays, prompts, leases and UI holds are rebuilt/cleared safely. Reject
   unsupported pending states explicitly; never erase debt to make Save pass.
5. **Handle normal continuation.** After cold Load, walking, interaction, inventory
   and supported combat inputs remain usable; dead actors do not attack, block,
   respawn or reacquire the player. Loading a pre-death branch restores that branch's
   living actor and assigned inventory. Repeat Load must not multiply remains/items.
   Preserve supported empty-corpse policy and real support checks at stair/edge poses.

## Focused verification and observable acceptance

Add maintained P4 courses through production interfaces with disposable `.checks`
storage and fixed seed/clock/input. Run independent headless and rendered commands
for the changed paths, including separate writer/cold-reader processes. Use a new
explicit P4 selector in `tools/verify_m2_persistence.ps1` or an equally narrow
maintained runner. Existing `-Encounter`, `-EncounterDeaths`, `-LegacyWalking` and
old review defaults are intentionally rejected; do not remove those guards or
restore old histories to obtain a convenient course.

Verify the real ordinary entry and player-input kill/retrieval/save/load loop,
including identity/quantity conservation, no RNG/grants on queries/retry/restore,
and continued operation with nonempty ordinary inventory. Controlled callbacks
may separately isolate rejection/failure boundaries; label them explicitly.
Do not tune combat to guarantee hits or substitute a fake kill for the end-to-end
claim. Reuse accepted setup/evidence where inputs still match; no full requalification.

Target negative cases at the changed boundaries: obstruction/reach/stale target,
closed lease, exact versus Fit/capacity rejection, repeated activation/transfer,
lost acknowledgement or required-follow-up failure, malformed cross-owner identity,
and capture while required work is pending. Verify released records/indexes do not
accumulate across repeated successful transfers/reopens. Preserve current activity,
combat/impact and Stealth lifetime behavior with directly affected checks only.

Supply a short human checklist using ordinary **Start M2 Encounter**: real kill,
loot, inspect player inventory, save/quit/cold Load, remaining/empty corpse and
pre-death branch. Distinguish automated results, unreported physical-device results
and user acceptance. Update the P4 execution ledger, affected current contracts,
planning/dependency/prerequisite status and exact deferred gates. Preserve compact
logs/reports and necessary reviewed captures; remove understood inactive disposable
storage/build/cache copies without inspecting the old `.runs` tree.

## Exclusions and completion limits

Do not implement P5 positional/local audio or matching world-only save previews,
new pickup sounds without an actual suitable contract, M3 fresh-character grants/
quests, new areas/doors/actions, projectile recovery, LAW/property/shop/quest loot,
enchanted/effect-bearing content or a whole ITEM/progression rewrite. Unsupported
providers stay explicit. Fix directly related integration/lifetime defects; ask
before a material scope/mechanic change. Keep classic/reference inputs read-only.

P4 produces the first complete candidate room loop. It does not accept itself,
complete P5, close IMP-024/M2 joint gates, authorize exports or start the separately
authorized comprehensive M2 checkpoint. Report implemented scope, actual targeted
results, remaining limits and the user's review steps; leave all changes uncommitted.
