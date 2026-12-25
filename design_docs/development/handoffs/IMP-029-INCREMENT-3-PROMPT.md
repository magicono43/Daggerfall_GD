# IMP-029 Increment 3 · Death and cleanup

Implement **only [IMP-029 Increment 3](../tasks/IMP-029.md#approved-quest-resource-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript in `main_project/`, maintained focused tests,
owner and mod author documentation and evidence. Finish with a mod support
review and in-scope repairs. Preserve user work and read-only sources.
Leave changes uncommitted.

## What must work in the game

The player kills a specific quest foe while another enemy lives. The dead
foe immediately stops fighting. Even if QUEST is delayed or fails, the
survivor can still threaten the player and incomplete remains cannot be
looted. Recover the same death. The first opening contains the required
evidence and the enemy's actual possessions. Take something, leave, return
and find a later quest delivery on the same body. The taken item stays
gone. Ending the quest preserves unrelated loot.

**Keep the post-PH integration policy.** Wire this into ordinary New Game
and Load Game sessions using the created character, locked DATA, real
`core.quests`, streamed locations, normal combat input, interactions,
inventory and recovery. A fixture may install authored content, start
near the fight, submit a trusted quest start or delay a specific reply.
The feature must work with test controls off. No automatic quest on load,
test-only death path, debug menu, simulated kill counter or hardcoded site.
A controlled acknowledgment test alone cannot establish this integration.

## Establish the baseline

Check current status, history, diffs, callers and evidence before editing.
On December 24 the user accepted [Increment 1 through `aefd4d49`](../evidence/IMP-029-1-SITES-2026-12-24.md#user-acceptance)
and [Increment 2 through `bf9e5ffd`](../evidence/IMP-029-2-RESOURCES-2026-12-24.md#user-acceptance).
Keep site selection, claims, people, item custody, live foe placement,
replacement, interrupted construction and blocked-member recovery. Read
[the limits of that evidence](../evidence/IMP-029-2-RESOURCES-2026-12-24.md#evidence-reuse-and-remaining-gates).
The listed prerequisites are accepted. See [IMP-021](../evidence/IMP-021-ACCEPTANCE-2026-11-30.md),
[IMP-026](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance),
[IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
and [IMP-028](../evidence/IMP-028-4-QUEST-2026-12-24.md#user-acceptance).

Read [the task, December 15 ruling and handoff](../tasks/IMP-029.md#resource-and-death-fixture),
[QUEST-017](../../design/systems/QUEST/QUEST-017.md),
[COMBAT-020](../../design/systems/COMBAT/COMBAT-020.md),
[COMBAT-021](../../design/systems/COMBAT/COMBAT-021.md),
[QUEST-016](../../design/systems/QUEST/QUEST-016.md) and
[ITEM-023](../../design/systems/ITEM/ITEM-023.md). Follow the approved
[quest](../../design/GAMEPLAY_DECISIONS.md#quest-017-interview-decisions),
[death](../../design/GAMEPLAY_DECISIONS.md#combat-020-interview-decisions)
and [corpse decisions](../../design/GAMEPLAY_DECISIONS.md#combat-021-interview-decisions),
[GAD-01/07/09 and applicable publication, execution and SAVE decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and [state lifetime policy](../STATE_LIFETIME_POLICY.md). Apply QUEST-009/011/013/022,
NPC-007, ITEM-022 and MOVE-022/023 at their boundaries.

Trace the pinned read-only DFU 1.1.1 under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Follow `Game/EnemyDeath.cs`, `Game/Questing/Components/QuestResourceBehaviour.cs`,
`Game/Questing/Foe.cs`, `Game/Questing/Actions/InjuredFoe.cs`,
`Game/Questing/Actions/KilledFoe.cs`, `Game/Questing/Actions/GiveItem.cs`
and `Internal/DaggerfallLoot.cs`. Document provenance, licenses and
intentional differences under PROJECT-DATA-D01. Preserve applicable injury
ordering and late delivery. Avoid frame polling, cloning, global alert
clearing and automatic destruction when a quest ends.

## Connect the existing owners

Paths below start at `main_project/scripts/`.

### 1. Capture the actual injury and death

- Trace `combat/physical_settlement.gd`, `char/actor_state.gd` and
  `char/lethal_events.gd` through `session/session_lifecycle.gd`
  (`confirm_actor_death`), `npc/enemy_construction.gd` (`confirm_defeat`)
  and `combat/corpse_preparation.gd` (`capture` then deferred `resume`).
  CHAR confirms death. COMBAT coordinates the handoff. NPC retires living
  behavior and only this actor's threat immediately. Preserve interrupted
  attacks, independent released projectiles and other actors' alert/rest
  rules. Neither an animation nor an observer signal acknowledges a kill.
- At confirmation secure the binding, committed order, source, cause,
  component, actor, death operation, location, support and corpse identity
  before callbacks, detachment or cleanup can change them. CHAR's initial
  dead key contains caller and operation. Check the live lethal result
  and compact `lethal-state-v2` attribution across release. Never infer
  player credit from proximity, last selection or the current weapon.
  Cover other real damage producers at the shared intake. Avoid executing
  quest scripts reentrantly inside busy CHAR or combat work.
- A committed first injury can precede a later lethal strike. A lethal
  first hit orders applicable injury work before killed work while the
  actor is already dead. Use actual health loss. Include shielded,
  missed and prevented cases. Prevention can leave injury without death.
  Follow [impact settlement](../COMBAT_IMPACT_STATE_CONTRACT.md) and
  [physical settlement](../PHYSICAL_SETTLEMENT_CONTRACT.md).

### 2. Give QUEST the right credit

- Extend [bound resources](../../../main_project/scripts/quest/DEFINITIONS.md#bound-resources),
  `quest/resource_spec.gd`, `quest/definition_parser.gd`,
  `quest/command_registry.gd` and `quest/definition_catalog.gd` only as
  needed. Validate typed references, distinct members, feasible positive
  integer targets, credit mode, milestone, reactions, original drops,
  later grants, alternatives and dispositions against resolved winners.
  Reject unsupported required forms or missing capabilities before any
  executable prefix. Preserve source, pack, quest, symbol and line diagnostics.
- Join the actor → `[instance, place, member]` index in `npc/quest_foes.gd` and
  `loc/quest_members.gd` to the correct resource in `quest/runtime.gd`,
  `quest/execution_ports.gd` and `quest/task_pass.gd`. Preserve existing
  single-foe quests. Prove one group with distinct actors. Two independent
  roles alone don't exercise a shared threshold. Blocked siblings retain
  their original requirements without respawning a defeated member.
- Count each qualifying bound actor once from binding commit, even before
  objective activation. An authored milestone requires strictly later
  committed death, including equal clock times and delayed replies.
  Distinguish any confirmed death from player credit. An ally or hazard
  may satisfy only the former. Honor authored alternative or failure for
  ineligible deaths. Keep physical defeat and loot independent of credit.
  Scripted actual death follows the same rule. Removal, escape, unloading,
  pacification and banishment alone give no credit.

### 3. Make acknowledgment bounded and recoverable

- Follow [corpse preparation](../CORPSE_PREPARATION_CONTRACT.md).
  Today `bind_services` admits only controlled `corpse-work-v1`,
  `bind_work` checks the candidate, and `_advance` walks the static policy
  from `data/corpses.gd`. Connect the authenticated session QUEST provider
  via CORE. Derive obligations from actual bindings even with ordinary
  empty `work`. Preserve explicit ordered phases, their validation and the
  unbound fast path. Avoid double dispatch or imposing quest work on every
  enemy of that archetype. Keep controlled bindings isolated.
- Define **pending / acknowledged / failed** for the exact session,
  character, content, instance, resource/member, actor, death, source,
  corpse, operation and phase. Check provider authority, revisions and
  lifetime. Acknowledge only committed results for that request. An opaque
  receipt, observer delivery or successful queue insertion is insufficient.
  Reject malformed, changed, conflicting or obsolete replies without
  advancing. Duplicate delivery and lost replies after commit reconcile
  with the original owner. Resume only unfulfilled work.
- Before registering any asynchronous provider declare and document a
  finite production wait/retry budget, units, progress and failure signal,
  wakeup, cancellation and scope retirement. Keep explicit failure
  immediately actionable. Missing required providers or exhausted waits
  enter explicit recovery. No indefinite polling, silent success, repeated
  script runs or resetting the budget on every click. Retire stale callbacks.
  Prove exhaustion using a configurable small test budget.
- Check `quest/recovery.gd`, `recovery_preparations`,
  `retry_preparations` and `session/session_shell.gd`. Ensure the correct
  outstanding operation can progress even if a modal pauses quest ticks.
  Keep safe gameplay available during ordinary pending work. Give a
  player-usable explanation and scoped recovery path for failures. A
  different corpse or quest must never consume the retry.

### 4. Deliver the original and later items exactly once

- Today `_advance` waits for work before creating the destination and
  `intake_route` caches an unavailable route. Resolve this ordering
  explicitly. Use narrowly authorized ITEM intake into the held source
  before transfer or an inaccessible prepared destination. Require
  committed custody before acknowledging the original grant. Avoid a
  circular wait on first readiness. Never acknowledge a route as delivery.
- Connect `item/quest_custody.gd`, `item/collections.gd`,
  [ITEM collections](../ITEM_COLLECTIONS_CONTRACT.md) and
  [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md). Preserve exact units,
  quantity, condition, enchantments, spent properties, legal ownership,
  linked restrictions, checked unequipping, effect cleanup and existing
  `no_stack` transfer. Preserve `combat/archery.gd`'s [arrow recovery](../PHYSICAL_ARCHERY_CONTRACT.md)
  before damage. One eligible spent lethal arrow reaches the body once.
  Summoned arrows stay unrecoverable. No fresh loot draw or replay of
  strikes, effects or equipment work on retry.
- Publish one ready result after all required work, placement and custody
  settle. Before then gate every loot route. Keep ordinary MOVE targeting,
  capacity, pickup, disclosure and ownership checks. A later authorized
  grant has its own identity and updates the same ready corpse even after
  partial or complete looting. Refresh empty state, views, open inventory
  and target revisions safely. Never recreate old contents, revoke earlier
  readiness or route to a nearby body or the player.

### 5. Survive departure, cleanup and recovery

- Inspect `world/dungeon_visit.gd`, `item/visit_custody.gd` and
  [visit persistence](../M2_CUSTODY_PERSISTENCE_CONTRACT.md). NPC's
  `visit_actors` currently refuses defeated bound actors. Departure parks
  living members, clears defeat state and calls corpse `_release_deaths`.
  Check `npc/quest_foes.gd`'s `release` too. A detached body cannot rely
  on a live NPC instance. Supply a checked disposition before allowing
  departure. Protect unsettled work. Retain needed defeat, support,
  custody and association through
  detachment. Reattach against fresh tickets without resurrection, duplicate
  bodies, refreshed loot or replacement-slot collisions. Defer supported
  offsite grants. Permanently unavailable remains require an authored
  alternative or explicit recovery. Preserve ordinary visit reset, empty
  markers, bounded placement and moving-lift attachment and access.
- Follow [resource ownership and release](../../../main_project/scripts/quest/EXECUTION.md#resource-ownership-and-release).
  Commit outcome and Journal state before fallible cleanup for completion,
  failure or abandonment. Reconcile an interrupted cleanup from its actual
  owner. Release only the ending instance's claims, people, suppression,
  reservations and obligations when safe. Respect exact reclamation,
  permanent conversion and protected or in-use custody. Ending a quest
  cannot erase a corpse, unrelated possessions or another quest's work.
- Document purpose, consumers and release point for each record. Retain
  current gameplay facts while needed and only genuinely outstanding
  delivery work. Release settled requests, receipts, routes and retries.
  No accumulating histories, permanent dedup sets or replay journals.
- Extend controlled `quest/reconstruction.gd` (`quest-execution-4` today)
  with coherent versioning and owner validation. Reject inconsistent links
  before mutation. Resume only supported unfinished work. Keep
  `combat/corpse_persistence.gd` and [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md)
  guards for active QUEST and unsupported history, custody and pending work.
  Verify actionable refusal without replacing the last valid generation.
  Preserve supported settled saves and lift restoration. No silent omission,
  migration or claim of native quest persistence. IMP-038 owns that gate.

## Focused verification and performance

Before editing, trace frequency, idle cost, growth and the longest
synchronous path. Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare indexed event delivery with alternatives for scheduling and
retention. Establish a matched baseline with the current full adapters,
installed classic data, Windows Godot 4.7.2, 32 zero seed bytes, controlled
clock/input, DATA opening and normal capture. Record cache state and exact
roots. Select the smallest relevant existing starting points from repo root.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-gate -QuestResources
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-gate -QuestResources
```

1. **Start small.** Smoke-check publication, actor and item references,
   binding, pose, attack range and recovery setup. Extend
   [controlled corpse cases](../../../main_project/tests/corpse_preparation_cases.gd)
   and focused QUEST checks. Keep provider rejection coverage. Test
   pending → acknowledgment, failed → retry, budget exhaustion, lost
   post-commit reply, stale instance, reentrancy, duplicate death and
   cancellation. Assert exact before/after counts, custody, progress,
   consumer receipts and eventual release. Include early and milestone
   deaths in both orders, nonplayer attribution and group threshold.
2. **Require a real kill.** Extend [the Castle course](../../../main_project/tests/classic_dungeon_cases.gd)
   with a short selectable branch. The existing swing checks “no false
   kill”. It need not hit. Preserve that check. Reuse
   [Tower](../../../main_project/tests/fixtures/quest/tower.txt) or a
   companion program at Castle Masterwing `packs/classic#place-04311`,
   block-0950, placement-00003. Thessa and the guard share record-00037,
   the parcel uses record-00144 and the sentry replaces record-00003.
   Take the book to move the guide and free the guard's position.
   Leave the letter undelivered until the death checks finish.
   Rebuild the person, item and foes across unload and reject old handles.
   Verify a player strike actually hits the intended actor, confirmed
   death, a surviving threat, pending access refusal, failed reply and
   recovery through stock controls. Also run a clean real-provider path.
   Prove first-open contents, partial loot, offsite grant, return, empty
   then replenished remains, missing remains, ending and interrupted
   cleanup. Use small separate cases for the failure branches. Include
   one unbound enemy on the same archetype, a lethal arrow and a
   controlled reconstruction of the outstanding delivery. Verify stale
   loot access fails and the last consumed operation releases its state.
3. **Check presentation.** Follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
   Before editing trace `Game/PlayerActivate.cs`,
   `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` and death
   feedback through dismissal. Compare a focused stock render at matching
   scale. Check localized wording, input, focus, timing and cues separately.
   Preserve the December 16 default **death messages off** and explicit
   saved preferences. When enabled, show one message after finalization
   for a visible enemy with public name or anonymous fallback. Preserve
   generic art fallback. No hidden information, repeated text or sound,
   or gameplay dependence on optional feedback.
4. **Measure the change.** Compare idle, ordinary unbound death, first
   bound death, several relevant members, recovery and post-release
   state. Measure calls, retained work and peak time through first
   readiness with opt-in bounded instrumentation. Separate waiting from
   owner cost. Check for work shifted to startup, crossing or first use.
   [H c76d and R 2f89](../evidence/IMP-029-2-RESOURCES-2026-12-24.md#costs-and-growth)
   measured placement, excluding task-pass recovery. Establish fresh
   death measurements. Avoid scanning all quests, actors or corpses per tick.

Use disposable storage and independent DEV-014 headless and rendered
commands for the new gameplay branch. Document its exact selectors.
Run affected supported native restores in a separate process.
**No full PH walkthrough, creator replay or long approach.** Start by the
fight, door or remains. Stop on setup failure, isolate a short reproducer,
batch fixes and rerun only invalidated observations. Record dependencies
when reusing evidence. If shipped DATA domains, resources or counts change,
run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta before inventory updates and repeat after corrections.

Leave IMP-030 offers and broader Journal, IMP-031 rewards, IMP-032 faction
work, IMP-036 integration, IMP-038 native bindings and pending restore,
and IMP-050/051 executable mod providers to their assignments. PH-25,
comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Fix in-scope defects and recheck affected consumers.**

- Extend the [author guide](../../../main_project/scripts/mod/README.md#connect-a-role-to-a-real-owner).
  Trace a Lantern folder → dependent Night ZIP → loose override through
  final publication to actual combat, quest credit, corpse contents and
  cleanup. Demonstrate a changed credit rule or milestone, original and
  later grants, disposition and localized feedback. Verify stable identity
  under reordering and duplicate labels. Publish useful validated defaults.
- Break a reference, patch an unrelated field later and verify the
  responsible source, atomic rejection and repair preserving other edits.
  Test disabled dependencies, invalid counts, provider impersonation,
  stale replies and conflicting grant identities. Check content locks,
  controlled reconstruction and release. Preserve restricted Luau and
  trusted GDScript boundaries. Report limitations and measured mod costs.
- Update the task, affected contracts, examples and compact evidence.
  Map [every IMP-029 acceptance row](../tasks/IMP-029.md#acceptance) to
  current, reused, controlled, real or outstanding evidence. Report files,
  findings and repairs, build and fixture IDs, exact commands and roots,
  expected and observed results, a short human route and open gates.
  Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) only for exact task-owned,
  inactive outputs. Preserve compact reports, reviewed captures and unique
  inputs. Leave historical roots, global storage inventories, user saves
  and mods alone. Return for user review. Leave Increment 3, parent IMP-029
  and M3 acceptance to the user.
