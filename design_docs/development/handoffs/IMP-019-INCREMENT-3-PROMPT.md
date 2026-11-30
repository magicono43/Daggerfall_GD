# IMP-019 Increment 3 — Ordered physical-hit settlement

Work in `C:/Godot/Projects/Daggerfall_GD` on Windows with **Godot 4.7.2**.
This issued assignment authorizes implementing **IMP-019 Increment 3**, including
narrowly necessary RULE/DATA/CHAR/ITEM/NPC/CORE interfaces and real melee encounter
integration. Implement it, not just a plan. It does not authorize Increment 4,
full IMP-024, a comprehensive checkpoint, exports or a new chat/subagent.

## Current state and prerequisite evidence

At preparation, HEAD is `55a0c21a2aeda79174091ff9d7f0b8de9bb2fc23`. The tree has
the delivered enemy-presentation follow-up uncommitted. Inspect actual HEAD/status
and preserve that work and any subsequent user/agent changes. Do not check out an
old delivery commit, discard work, commit/push, switch branches or change remotes.
The user handles Git through GitHub Desktop. Do not start another chat/subagent
or send messages to other agents/chats as part of this assignment.

Delivered prerequisites, **not merely planning READY**:

- IMP-019 Increments 1/2 are implemented, targeted-verified and user-accepted:
  `design_docs/development/evidence/IMP-019-INCREMENT-1-ACCEPTANCE-2026-11-29.md`
  and `IMP-019-INCREMENT-2-ACCEPTANCE-2026-11-29.md` in that same directory.
  Their delivery/deferred-check ledgers are the corresponding
  `IMP-019-INCREMENT-1-2026-11-29.md` and `IMP-019-INCREMENT-2-2026-11-29.md`.
- Formal IMP-011/012/018 prerequisites are accepted in their recorded scopes;
  see `design_docs/development/evidence/IMP-020-ACCEPTANCE-2026-11-29.md` and
  `IMP-012-ACCEPTANCE-2026-11-25.md`, `IMP-018-ACCEPTANCE-2026-11-28.md` there.
- Original IMP-020 and all four increments are complete/user-accepted in their
  documented scope. Its current resolver is still controlled; acceptance does
  not establish real physical hit/damage settlement.
- The **additional enemy visuals** are implemented, mod-reviewed/repaired and
  targeted-verified (67 headless / 76 rendered, construction compatibility
  106 / 108, direct preview smoke). See
  `design_docs/development/ENEMY_PRESENTATION_CONTRACT.md` and
  `design_docs/development/evidence/IMP-020-ENEMY-PRESENTATION-2026-11-29.md`.
  Human appearance acceptance remains open; this assignment does not invent it.

Increment 3 is next because timing and ordered contact are delivered, while
actual material/accuracy/damage/cost/practice/wear/health settlement remains open.
The supporting interfaces below are work to deliver, not presumed prerequisites.
Real MAGIC/strike/door/corpse/SAVE integrations remain conditional as specified.

## Read the relevant authority

Read `AGENTS.md`, `.agents/skills/implement-increment/SKILL.md`, and:

- `design_docs/development/tasks/IMP-019.md` (approved four-increment breakdown).
- `design_docs/development/PLAYER_ATTACK_TIMING_CONTRACT.md`,
  `PLAYER_CONTACT_CONTRACT.md`, `ENEMY_ATTACK_COMMITMENT_CONTRACT.md`,
  `NPC_CONSTRUCTION_CONTRACT.md`, `ITEM_CONDITION_CONTRACT.md`,
  `ITEM_PROTECTION_POWERS_CONTRACT.md` in that directory.
- `main_project/scripts/char/VITAL_INTAKE.md`, `ACTIVITY.md`, `DEATH.md` and
  `README.md` in that CHAR directory; current extensions supersede their explicitly
  historical unavailable-provider paragraphs.
- Approved specifications under `design_docs/design/systems/`:
  `COMBAT/COMBAT-004.md`, `COMBAT-005.md`, `COMBAT-010.md`, `COMBAT-011.md`,
  `COMBAT-012.md`, `COMBAT-013.md` (the latter three for phase/boundary constraints);
  `RULE/RULE-001.md`, `RULE-003.md`, `RULE-004.md`, `RULE-012.md`, `RULE-013.md`,
  `RULE-014.md`, `RULE-015.md`, `RULE-016.md`;
  `CHAR/CHAR-012.md`, `CHAR-018.md`, `CHAR-022.md`, `CHAR-023.md`;
  `ITEM/ITEM-013.md`.
- Applicable approvals in `design_docs/design/GAMEPLAY_DECISIONS.md`, especially
  PROJECT-DATA-D01, and approved GAD-01/02/06/09/10/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- Recheck the relevant IMP-019 entries in `TASK_BACKLOG.md`, `DEPENDENCY_GRAPH.md`
  and `IMPLEMENTATION_READINESS.md` under `design_docs/development/`.

Keep reference material, base data and `C:/Games/Daggerfall/arena2` read-only.
Use source selection/correction discretion under PROJECT-DATA-D01; record
provenance/licenses, units and intentional differences. Do not ask permission
merely to use sensible DFU data/corrections. Specifications/approved decisions
govern mechanics; source behavior alone cannot redesign them.

## Deliverable and phase boundaries

1. **Real, reusable physical resolution.** Deliver pure validated RULE helpers,
   replaceable DATA definitions and a COMBAT settlement owner over the existing
   admitted player contacts and captured enemy commitments. Distinguish invalid
   context, ineffective material, failed natural gate, accuracy miss, hit with
   zero resolved damage, positive damage, interruption and technical recovery.
   Use explicit weapon / humanoid hand-to-hand / monster-natural models. Supply
   coherent current owner inputs; do not infer models/stats/anatomy from art,
   labels, source-list position or capsule dimensions. `char.damage` is a Strength
   primitive, not a delivered complete physical-hit resolver.
2. **Route/material/part/critical/hit/damage.** Follow RULE-012–015 exactly,
   including strict first-natural-average enemy preference (ties keep weapon),
   no fallback after selected-weapon material rejection, active/inactive natural
   slots, shared/default versus modded per-component body selection, declared
   critical/gate/hit/damage draw order and toward-zero versus floor arithmetic.
   Resolve the enemy source-selection seam before the existing owner captures
   its source; never silently switch the admitted source at the hit marker.
   Player source remains the selected captured hand, not enemy preference.
   Include the approved critical accuracy-only / damage-replacement / both
   extension, retained critical result, backstab stages and final successful-hit
   minimum. Implement RULE-015 pass-through hit/damage adjustment hooks at their
   declared stages, with captured eligible elapsed units and truthful failure.
3. **Ordered components/owner mutations.** Per reached target/component retain
   numeric D0, then applicable poison/monster payloads, ITEM wear, reserved
   COMBAT-011 strike phase, primary CHAR physical intake, eligible reactions.
   Initial pending physical amount Dp=D0; later qualified strike modifiers may
   change Dp, without rewriting D0 trigger/wear bases or merging magical loss.
   Fully settle a component before rereading current valid state for the next.
   A diagnostic total never applies aggregate health/effects a second time.
   Keep initial target order/purpose/captured aim and all Increment-2 skips,
   geometry fences, source revalidation and contact deduplication intact.
4. **Actual unenchanted/uncoated melee settlement.** Deliver real player and NPC
   CHAR health changes and actual ITEM wear/break lifecycle through owner APIs,
   with retained source identities/revisions and independent fallback wear draws.
   Use the existing pure `rule/item_wear.gd`; covering shield replaces selected
   armor, and natural/unarmed causes no baseline equipment wear. Preserve the
   current target's committed physical outcome if its weapon breaks, finish ITEM
   cleanup, skip now-ineligible live-source enchantments, then stop later cleave
   strikes. Do not select a replacement weapon or replay that target.
5. **Committed player fatigue/practice/exhaustion.** Apply the captured policy:
   default 11 internal fatigue units once per committed melee swing, including
   empty/missed swings, with saturating drain; +1 captured weapon/Hand-to-Hand
   and +1 Critical Strike per distinct qualifying living combat actor reached,
   independent of hit/material/positive damage. No awards for skipped targets,
   corpses, scenery/doors or ordinary civilian placeholders. Deduplicate actor,
   not collider or natural-component count. CHAR owns capped raw counters.
   Settle this exhausting attack's strike and eligible practice before its own
   depletion consequences; unrelated death/interruption still matters. Document
   fatigue application/continuation/exhaustion ordering explicitly, including
   retained work under an owner-created hold. Do not globally release pause or
   recovery gates to make continuation run.
6. **Death/prevention and intake.** Report requested/resolved amount, CHAR actual
   physical loss, restoration/prevention and final death separately. Revalidate
   after early payloads and prevention. Stop invalid target components without
   undoing earlier outcomes; continue later cleave targets only when the attacker
   and source remain eligible. Integrate the existing player death coordinator,
   not a second one. A killed NPC must **not** mark the player's session dead.
   Add/qualify narrow actor-scoped NPC defeat and prevention/terminal interfaces
   where required; do not create corpse/loot/quest-death systems.
7. **Real enemy↔player encounter.** Connect accepted enemy `attack_resolve` and
   player contact settlement to the same authoritative physical path where
   applicable, preserving each caller's cadence, captured target/source and
   interruption rules. Show genuine player→NPC and NPC→player mutations in a
   bounded encounter. This closes only the encounter cases actually verified,
   not every IMP-019/020/M2 integration gate.

### Delivered gaps that require narrow supporting work

- `scripts/combat/player_attacks.gd` currently demands `controlled:true` and
  `timing-only` / `contact-commitment-v1` / `contact-only-v1` receipts. Add a
  deliberately validated/versioned real-settlement capability/receipt contract;
  retain intentionally controlled historical fixtures honestly. Changing a flag
  alone is not real settlement. Preserve issued obligations on cancellation.
- `scripts/char/equipment_protection.gd` explicitly returns
  `enemy_combat_mapping_pending` for NPCs. Qualify NPC base-armor/equipment/body-part
  defense inputs explicitly; do not reuse player base-100 policy as enemy stats
  or mix source armor units without a documented replaceable mapping.
- CHAR vital COMBAT grants currently allow health damage only; generic combat
  fatigue/practice settlement is not already supplied. Add appropriately scoped
  CHAR requests/attestation/receipts rather than editing private actor records,
  abusing sensing practice or masquerading as MAGIC/CHAR for broader permission.
- Existing `char/lethal_events.gd` selects death policy `player`, and
  `session_lifecycle.gd:confirm_actor_death` marks the session dead. These are not
  automatically a qualified NPC lethal pipeline. Separate NPC terminal facts
  from player session death while preserving CHAR authority and existing recovery.
- ITEM condition needs a real qualified requester/outcome binding. Preserve
  custody/condition/protection/timing/Breaks recovery; don't bypass it with direct
  condition writes. Add only the narrow combat participant/projection needed.

### Missing effect providers stay honest

Full MAGIC disease/poison/paralysis/resistance families, strike enchantments and
reactive artifacts are later integrations (including IMP-033/034/047/064).
Deliver typed, scoped, idempotent phase seams and controlled tests for their
ordering/early death/prevention/lost acknowledgements. Real ordinary melee must
work with explicit no-payload/no-strike/no-reaction definitions. A configured
required payload without its provider is unavailable/recovery, not immunity or
successful omission. Never silently consume a coating/charge on technical failure
or charge a different/newly equipped source. Define supported creature frequency
count/chance/cooldown/every-Nth semantics before exposing them; do not promise a
complete vanilla effect catalog or implement an arbitrary effect interpreter.

## Mandatory reuse of the enemy visuals from this chat

**Whenever a new or modified rendered fixture/review contains enemies, use the
delivered classic enemy visual path.** Do not present neutral diagnostic capsules
as the normal enemies, create a parallel sprite renderer, or privately swap a
cached texture and claim publication integration. Physical MOVE capsules remain
authoritative and can appear in the explicit debug overlay.

Read `design_docs/development/ENEMY_PRESENTATION_CONTRACT.md`. Reuse:

- `main_project/scripts/av/enemy_visuals.gd`, `enemy_visual_resources.gd` there;
  normal `session_shell.enemy_visuals` composition and packet advancement.
- `main_project/scripts/data/enemy_visuals.gd`,
  `main_project/content/npc/visuals.json`, explicit archetype `visual` bindings.
- NPC `visual_actor`, MOVE live `sensory_pose`, COMBAT enemy `presentation`;
  no construction/projection histories copied per rendered frame.
- `main_project/tests/enemy_visual_cases.gd` and
  `main_project/tools/review_enemy_visuals.ps1` as composition/preview examples.

Course archetypes have synthetic stats and representative rat/knight/watch art;
that art does not establish canonical stats or attack species. Explicit legacy
`visual` omission means no art, not an implicit fallback species. Missing required
art produces attributable AV recovery, never a successful-looking capsule.

Where real settled hit/terminal facts now exist, connect hurt/death cues through
`bind_cues` / `token` / `cue` with the actual scoped owner, retained cue identity
and honest controlled flag. Do not use animation callbacks to damage, stun,
cancel or replay an attack. Cosmetic cue failure cannot repeat gameplay.
Baseline classic `death:"omit"` is deliberate: traced mobile art has no death
animation; DFU's corpse path is outside scope. Optional mod death cues do not
authorize corpses/loot or recreating retired actors. Unavailable cues remain
explicitly controlled preview inputs. Keep pause, generation/content/layout
checks, resource sharing and post-attachment retirement safeguards intact.

First-person player weapon/fist art and full impact/audio/knockback presentation
remain Increment 4/later owners. A simple labelled timing diagnostic is allowed;
do not substitute a fake capsule enemy because player weapon art is still pending.

## Owner, mod and lifecycle constraints

COMBAT authorizes/order/co-ordinates; RULE calculates; DATA resolves definitions;
CHAR owns stats/pools/practice/prevention/death; ITEM owns custody/equipment/wear;
MAGIC owns effects; MOVE owns physical pose/aim/capsules; NPC owns identity/intent;
CORE owns session/gates; AV/UI observe. Never let images, rendering frequency,
cue availability or visual replacement alter reach, contacts, RNG or actor counts.

Use stable attack/target/component/phase/item/owner-outcome identities and bounded
indexed retained progress. At technical failure retain assigned draws, exact
issued request and completed phases; recover only outstanding work, with no
whole-attack replay, new equipment, new target or fallback formula. Retirement,
scope replacement, lost acknowledgement and callbacks must not mutate a newer
session. Support actual owner continuation holds, not private deferred-damage
queues. Native SAVE remains pending: gate unsupported snapshots or use existing
qualified owner boundaries; in-memory retry/restore seams are not native SAVE.

New numeric/source/model/trigger/phase policies must follow normal DATA/MOD
add/replace/patch, package order, captured loose precedence, provenance, atomic
failure and run-long locking. Use explicit stable material ranks/body mappings,
finite checked arithmetic and supported domains before conversion. No vanilla
values baked into owners, silent stock-reference dependencies, expression engine,
new mod runtime or speculative general framework. Existing RULE hook registry and
owned combat randomness remain the integration paths; diagnostics/previews draw
nothing. Distinguish staged callable tests from delivered executable script mods.

## Useful current entry points

Paths below are relative to `main_project/`:

- `scripts/combat/player_attacks.gd`, `player_contacts.gd`,
  `player_contact_world.gd`, `enemy_attacks.gd`, `melee_contact.gd`.
- `scripts/npc/enemy_construction.gd`, `movement.gd`;
  `scripts/move/actor_placement.gd` (real current component/pose custody).
- `scripts/data/player_attacks.gd`, `player_contact_profile.gd`,
  `enemy_archetypes.gd`, `item_construction.gd`, `item_condition.gd`;
  `content/combat/player_attacks.json`, `content/npc/archetypes.json`.
- `scripts/rule/item_wear.gd`, `actor_formulas.gd`, `formula_registry.gd`,
  `session_randomness.gd`, `player_timing.gd`.
- `scripts/char/actor_state.gd`, `equipment_protection.gd`, `vital_records.gd`,
  `activity_owner.gd`, `lethal_events.gd`.
- `scripts/item/equipment.gd`, `condition.gd`, `construction_owner.gd`;
  `scripts/session/session_lifecycle.gd`, `session_shell.gd`;
  `scripts/startup/provider_boundary.gd`.
- `tests/player_attack_cases.gd`, `player_contact_course.gd`,
  `attack_cases.gd`, `item_condition_cases.gd`, `player_attack_inventory.json`.
- Read-only DFU evidence under
  `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/` at repo root:
  `Game/Formulas/FormulaHelper.cs`, `Game/WeaponManager.cs`, `Game/EnemyAttack.cs`,
  `Game/Entities/EnemyEntity.cs`, `Game/Items/DaggerfallUnityItem.cs`.

Inspect actual callers/contracts and source mappings before extending them.
There is no presumed delivered generic physical-hit resolver hiding behind the
timing/contact APIs. Keep additions focused rather than rewriting accepted owners.

## Observable acceptance and targeted verification

Use maintained production-interface fixtures, real owner mutations and disposable
storage with controlled seed/clock/input. Extend/version the exact assertion
inventory; don't weaken existing assertions or count controlled receipts as real.

- Distinct material/gate/miss/zero/positive results, exact allowed draw order,
  signed arithmetic/edge values, body-part policies, critical modes, backstab,
  D0/Dp/actual loss and overkill; pure queries consume no draws or mutations.
- Real player→NPC and NPC→player melee, multiple natural components with current
  state after each, per-target independent defense/results and fixed cleave order.
- Once-only attack fatigue and per-distinct-reached-target raw practice, including
  misses/material immunity/zero damage; precommit cancellation/empty swing and
  low-fatigue final strike/practice before exhaustion, without overdraft.
- Actual weapon plus shield-or-armor wear, independent fallback draws, break at
  the first target, no replacement-source continuation and no skipped awards.
- Controlled early payload death, successful/failed/pending prevention, reaction
  interruption and absent required provider; real authoritative NPC defeat must
  not trigger player death/menu. Preserve player CHAR/CORE death behavior.
- Fail after numeric resolution and after each actual owner commitment/lost ack;
  retry exactly outstanding phases without rerolls, duplicate wear/health/cost/
  practice, context recapture or applying a diagnostic total.
- Pause, cancellation, source replacement, target removal, layout/session change,
  restore-cancel seams and stale callback/visual delivery. Pending native SAVE
  and unqualified actual effect providers remain explicitly gated.
- Real publication→owner→outcome for a meaningful valid replacement and invalid
  atomic rejection; finite/rank/part/reference/phase validation and provenance.
- Rendered enemies use the existing visuals and actual health/outcome diagnostics;
  frame skipping, visuals off/replaced and cue failure preserve combat/contact/
  RNG. Exercise hurt/terminal hooks honestly; don't claim a corpse from omission.

Current maintained command selections (verify against your actual tree):

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_headless.ps1' -Suite player-attacks -Fixture player-attacks-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_rendered.ps1' -Suite player-attacks -Fixture player-attacks-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
```

The player contact course is within `player-attacks`, not a separate selector.
Other existing pairs include `enemy-attacks/enemy-attacks-v1` and
`enemy-visuals/enemy-visuals-v1`. Run affected owner checks only when the changed
interface/boundary warrants them; no automatic suite matrix. If adding a focused
settlement selector, register/qualify it before documenting a command. Assess
shared publication/query cost using current complete composition/real volumes,
and bounded encounter counts; no invented performance budget/full-population claim.

**No comprehensive feature/project checkpoint, broad regression/integration/
stress/performance/platform/corpus sweep or Windows debug/release export is
authorized.** Carry the existing deferred ledger forward. A final increment,
acceptance criterion or skill default is not permission. Independent lightweight
work may overlap with isolated output roots; prefer one demanding job at a time
and protect rendered input focus and uncontended measurements.

## Delivery, review and cleanup

Use `implement-increment`. Record the settlement/source/mod/interface contract,
explicit phase/continuation order, source provenance, actual versus controlled
providers, input identities, targeted commands/results and unchanged/deferred
gates. Update IMP-019 progress and only actual readiness changes; preserve earlier
acceptance history. Do not self-accept the increment or mark parent IMP-019/M2
complete. Increment 4 and later owner obligations remain open.

Provide authentic current captures and a direct reproducible human preview with
the existing enemy visuals and clear controls/outcome labels. Inspect current
launchers: `review_player_attacks.ps1` runs verification before preview by default;
do not call it a fast launcher unchanged. Adapt/add a direct focused path when
needed, preserving normal suite entry points. Use `fast-ui-polish` only after
the functional settlement boundary works; no broad suite before every cosmetic
iteration. Do not fabricate a new acceptance or mandatory full mod-review/export
checkpoint; qualify this increment's actual extension points proportionately.

Follow `design_docs/development/RUN_ARTIFACT_CLEANUP.md` and standing authorization:
compact understood inactive copied builds/caches, preserve reports/logs/unique
inputs/reviewed captures/source identities, and protect active/shared/unqualified
roots. Don't repeat expensive historical allocation/content scans just to clean
this increment's exact owned outputs. Report any storage measurement limits.
Leave changes uncommitted and report implemented, verified, controlled and
deferred scope with actual EST end time under AGENTS.md.

Preparing this assignment starts no implementation, verification suite, export,
agent/chat or acceptance. Preparation identity: **2026-11-29 22:49:53 EST**;
the current working-tree enemy-presentation delivery is an input to preserve.
