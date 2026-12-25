# IMP-029 Increment 2 · Resources and owners

Implement **only [IMP-029 Increment 2](../tasks/IMP-029.md#approved-quest-resource-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript in `main_project/`, maintained focused tests,
owner and author documentation and evidence. Finish with a mod support
review and in-scope repairs. Preserve user changes and read-only inputs.
Leave work uncommitted.

## What must work in the game

At one real quest site the player can find a specific person, retrieve a
linked item and encounter a live quest foe. Leave and return. The person
remembers their assignment, the carried item stays with the player and
the foe keeps its actual state. No second letter appears at the marker.
A lookalike NPC cannot accept the letter. The correct recipient accepts
the original once, even if the quest faults immediately after the transfer.

**Keep the post-PH integration policy.** Connect normal New Game and Load
Game sessions with the created character, locked DATA, `core.quests`,
streamed locations, collision, NPC, CHAR, ITEM, inventory and actual
player input. The fixture can install authored content, start at a nearby
door or in a shop, submit a trusted start and inject a particular fault.
All targeting, binding, pickup, confirmation, transfer and recovery must
use the production owners and work with test controls off. No test-only
resource manager, automatic quest on load, new menu shortcut, cheat or
hardcoded fixture identities.

## Establish the baseline

Check status, recent commits, local changes, callers and delivery evidence
before editing. The user accepted [Increment 1 through `aefd4d49`](../evidence/IMP-029-1-SITES-2026-12-24.md#user-acceptance)
on December 24. Its site selection, marker claims, crossing events,
disclosure and clocks are live. Its occupation tests use a controlled
participant. [The remaining gates](../evidence/IMP-029-1-SITES-2026-12-24.md#retention-and-remaining-gates)
identify exactly what this increment must replace.

The [listed prerequisites](../tasks/IMP-029.md#prerequisites-and-proposed-integration)
are accepted. See [loot and corpses](../evidence/IMP-021-ACCEPTANCE-2026-11-30.md),
[world persistence](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance),
[placed people](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance),
[population](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
and [quest recovery](../evidence/IMP-028-4-QUEST-2026-12-24.md#user-acceptance).

Read [the task and December 15 ruling](../tasks/IMP-029.md#required-quest-foes-and-blocked-placement),
[QUEST-015](../../design/systems/QUEST/QUEST-015.md),
[QUEST-016](../../design/systems/QUEST/QUEST-016.md),
[QUEST-017](../../design/systems/QUEST/QUEST-017.md) for actor bindings,
[ITEM-023](../../design/systems/ITEM/ITEM-023.md) and the actor interaction
parts of [MOVE-023](../../design/systems/MOVE/MOVE-023.md). Follow their
[approved quest](../../design/GAMEPLAY_DECISIONS.md#quest-015-interview-decisions)
and [item decisions](../../design/GAMEPLAY_DECISIONS.md#item-023-interview-decisions),
[GAD-01/02/04/07/08/09](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and [state lifetime](../STATE_LIFETIME_POLICY.md). Keep review proposals
in their recorded status. Resolve routine choices within the contracts.
Raise material conflicts with the specific options.

Trace pinned read-only DFU 1.1.1 under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Start with `Game/Questing/Person.cs`, `Game/Questing/Item.cs`,
`Game/Questing/Foe.cs`, `Game/Questing/Components/QuestResourceBehaviour.cs`,
`Game/PlayerActivate.cs`, `Game/Items/DaggerfallUnityItem.cs`,
`Game/Items/ItemCollection.cs` and the matching place, hide, mute, take,
drop and permanence actions. Record provenance, licensing and intentional
differences under PROJECT-DATA-D01. Approved owner rules take precedence
over last-click lookup and automatic orphan removal.

## Connect the real owners

Paths below start at `main_project/scripts/`.

### 1. Bind authored resources to the accepted site model

- Follow [definitions](../../../main_project/scripts/quest/DEFINITIONS.md#places-and-crossings),
  `quest/definition_parser.gd`, `quest/command_registry.gd`,
  `quest/definition_catalog.gd`, `quest/place_spec.gd` and
  `data/quest_site_inputs.gd`. Today a link reserves a role and slot.
  Make the relationship to an actual resource explicit. Preserve valid
  logical-only declarations. Never spawn from a matching label alone.
- Validate stable references, role and slot compatibility, selectors,
  group members, quantities, actor and item policies, destinations and
  dispositions against final DATA winners. Preserve package, quest,
  symbol, line and cause on failure. Validate before publication without
  spawning, reserving inventory or drawing RNG. Document supported native
  grammar and verified imports. Keep unsupported required forms closed.
- Extend `quest/execution_ports.gd`, `quest/runtime.gd` and
  `quest/task_pass.gd`. Currently the only admitted person selector is
  giver, ordinary item checks are reads, and a declared Give has no live
  ITEM delivery port. Validate real capabilities across reachable starts
  before any effect. Enable only resource operations supported here.
  Preserve the ordered executor, scoped quest RNG, one-time eligibility,
  clocks, observer order and immediate and scheduled starts. Stage required
  bindings atomically. A rejected start leaves no actor, item, reservation,
  suppression, history or notification. Retain settled selections on retry.
- In `session/session_lifecycle.gd` and the existing session composition,
  give the [placement participant](../../../main_project/scripts/quest/EXECUTION.md#logical-sites-and-placement)
  a real lifetime. `quest/site_bindings.gd` stores a weak reference via
  `bind_placement`. Connect inspect, compare-and-commit, supply, relocation
  and release to actual readiness, occupation, return and retirement.
  `relocate` currently rejects a bound participant. Secure the new placement
  before giving up the old. Failure leaves the old member intact.
- QUEST owns instance, place, resource, distinct member, relationships and
  progress. NPC owns actors, CHAR their vitals, ITEM exact possessions and
  custody, LOC placement, WORLD residency and MOVE physical validation.
  Keep durable IDs separate from transient handles. Recheck session, ticket,
  activation, incarnation, slot and revision at commit. Reject late callbacks
  against a reused pool slot. Detach visuals and targets on unload. Reattach
  each current owner identity once without replaying construction or grants.

### 2. Resolve the right person and interaction

- Build on [NPC-004](../../design/systems/NPC/NPC-004.md),
  `npc/placed_people.gd`, `npc/placed_native.gd`, `loc/room_population.gd`
  and `move/world_interaction.gd`. Bind the captured giver, a stable named
  actor, one retained eligible selection, a generated actor or an explicitly
  authorized replacement. Preserve identity across movement and appearance
  changes. Validate replacement, original disposition and service assignment
  together. Keep personal history with the original and establishment
  obligations with their owner. Failure preserves the current occupant.
- The runner currently indexes interactions by giver/action and a clicked
  condition tests a Boolean. Carry the resolved role and actor through
  reservation, matching, observation, choice, confirmation, reconstruction
  and release. A click on one actor cannot satisfy another role by name,
  faction or most recent selection. Preserve QUEST-009 order, shared
  observers, replacement of only the intended action, player choice between
  competing consumers, safe Info and unrelated service routes. Recheck ray,
  range, context, permissions and revision after a modal. Cancel or stale
  selection commits nothing.
- Track each owner's hide and mute scopes independently. Unloading defers
  attachment. True unavailability uses authored wait, alternative, failure or
  recovery. A substitute requires authorization and their own identity.
  Update current directions only through authorized disclosure. Preserve
  prior Journal facts. Demonstrate service routing within delivered provider
  limits. Full conversation, boards, new services and economic settlement
  are outside this increment.

### 3. Make the physical item and delivery authoritative

- Trace `item/construction_owner.gd`, `item/collections.gd`,
  `item/equipment.gd`, `item/condition.gd`, `item/visit_custody.gd`,
  `item/outdoor_drops.gd` and live loot and inventory callers. Bind the
  exact existing or newly constructed possession. Retain its ID, owner,
  custody, quantity and state. A quest flag alone cannot establish a link.
  Keep linked items separate from ordinary stacks by default. Check pickup,
  allowed movement, use, drop, sale, storage, consumption and removal at
  ITEM commitment. Deny voluntary drop, sale, ordinary consumption and
  unrelated storage unless expressly permitted. Enforce the same decisions
  through shortcuts, transfer-all, split/merge and scripted operations.
- `quest_units` currently reads carried units and excludes bound records.
  Distinguish a unique linked instance from ordinary exact-definition or
  validated category/tag matches. Count distinct qualifying units once,
  including equipped possessions by default. Only explicitly included,
  currently accessible wagon or storage custody qualifies. Keep checks
  read-only. Multiple objectives can see the same units. A read grants
  no transfer permission and cannot turn ordinary items into quest items.
  Reserve only the actual linked object or units needed by an admitted
  operation. Release provisional reservations on cancellation or rejection.
- For ordinary hand-ins show the proposed units and quantities, let the
  player select among eligible alternatives and cancel safely. Use
  `ui/inventory_view.gd` and `ui/inventory_input.gd` where applicable.
  On confirmation revalidate objective, exact recipient, selection,
  quantities, permissions, equipment removal, access, destination and
  capacity. Stale proposals return for review without substitutions.
  Commit all outstanding units across stacks atomically by default.
  Allow partial quantities only when authored. Advance from actual ITEM
  results, track the remainder and prevent competing reuse of any unit.
- Apply [ITEM-015](../../design/systems/ITEM/ITEM-015.md) interception
  explicitly. Block, consume, retain pending work or allow the selected
  continuation. Only committed use, recovery and qualifying drop report
  the actual item and location once. Wagon storage cannot satisfy a drop.
  Preserve outdoor expiry while protected, including overdue release checks.
  Distinguish known retrievable custody, unloaded or unresolved protected
  items and confirmed loss. Only authored loss policy can replace, redirect
  or fail. Replacement gets a new identity and leaves one valid unique role.
- Permanent conversion removes quest restrictions and reclamation eligibility
  in place while preserving quantity, condition, enchantments, learned
  facts and ordinary restrictions. Reclaim only exact linked items under
  accepted dispositions, including unloaded custody. Preserve unrelated
  contents, containers, corpses and outstanding obligations. No implicit
  deletion or conversion when references break.

### 4. Supply real foes and preserve ordinary play

- Follow [QUEST-013](../../design/systems/QUEST/QUEST-013.md),
  [NPC-007](../../design/systems/NPC/NPC-007.md), `world/dungeon_population.gd`,
  `loc/dungeon_population.gd`, `npc/enemy_construction.gd` and
  `move/actor_placement.gd`. Use the real construction, senses, collision,
  equipment, combat and visibility paths. Assign each group member a stable
  actor. Recheck support, final shape, separation, visibility policy and
  registration before publishing. Logical marker sharing gives no exemption
  from clearance. Respect authored fallback order and bounded room limits.
- Block one required member with no authorized alternative. Exhaust and
  release the search. Preserve siblings and the exact outstanding member
  and placement requirement. No ambient discard, polling, free credit,
  automatic failure or rest hold from this pending work. Clear the obstacle,
  trigger a real owner retry and verify one actor after repeated delivery,
  detach and supported reconstruction. Report permanent impossibility
  through scoped recovery.
- Replace an eligible enemy only by atomic comparison of slot, occupant,
  revision, ownership, reservation, defeat and loot state. A conflict or
  failed spawn leaves the original unchanged. Respect explicit original
  disposition on release. Check later visits against defeat, suppression
  and current loot. No revival, extra loot or second occupant. Unload,
  banishment, escape or removal cannot grant a kill.
- Check `world/local_session.gd`, `world/dungeon_visit.gd`,
  `session/m2_encounter_facts.gd` and ITEM's `ordinary_encounter_state`.
  Current unclaimed-world and ordinary-possession checks can reject entire
  encounters or departures. Qualify supported cases through narrow owner
  checks. Keep unsupported claims protected. Verify sensing, combat,
  ordinary loot, departure and return while carrying the linked item.
  Review reset, pacification and banishment paths for false assumptions
  about unclaimed actors. Preserve existing gameplay and authority.

### 5. Settle, release and reconstruct safely

Follow [the executor contract](../../../main_project/scripts/quest/EXECUTION.md),
[QUEST-011](../../design/systems/QUEST/QUEST-011.md) and
`quest/reconstruction.gd`. Document the owner, purpose, consumers and release
of every new fact and unfinished operation.

- Distinguish rejection, pending work, uncertain delivery and committed
  results. Verify the exact owner, operation, instance, role, actor or item,
  quantity and destination. Lose a reply after ITEM commits. Reconcile
  before retry and finish only the outstanding quest update. Reject altered
  replays. Release consumed results and obsolete controls. Keep current
  progress and links without permanent receipt sets or action histories.
- Today `release_members` has no checked disposition result and terminal
  processing drops the instance before authored cleanup. Keep the minimal
  owner obligations needed for safe release, abandonment, replacement and
  cleanup. Retire stale interactions on ending. After an ending commits,
  preserve it and its Journal through cleanup failure. Retry only unresolved
  steps. One quest's release cannot erase another's restrictions or claims.
- Extend controlled `quest-execution-4` reconstruction as needed. Reconcile
  NPC and ITEM facts, compatible content, exact links and pending work
  before attachment. Reject contradictory identities safely. Rebuild
  representations without replaying clicks, spawns, RNG draws, transfers
  or completed cleanup. Discard stale modals. Preserve quest-free native
  saves, WORLD knowledge and [existing owner boundaries](../SAVE_NATIVE_OWNER_CONTRACT.md).
  Guard unsupported capture before mutation. Never drop facts to pass SAVE.

**Leave Increment 3 open.** Preserve real defeat, corpse and loot state
and the stable member association needed by [COMBAT-020](../../design/systems/COMBAT/COMBAT-020.md).
Confirmed death delivery, attribution, injury/kill ordering, acknowledgment
budgets, kill objectives and required corpse drops belong there. Do not
simulate successful acknowledgment. Keep broader offers and Journal with
IMP-030, reward bundles with IMP-031, faction qualification with IMP-032,
durable quest SAVE with IMP-038 and executable providers with IMP-050/051.

## Focused verification and performance

Before editing follow [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare indexed, change-driven binding with polling or rebuilding on every
frame. Trace activation, idle sensing, custody changes, confirmation and
re-entry. Use full adapters, installed classic data, fixed 32 zero bytes,
DATA opening and normal capture settings. In the [Increment 1 ledger](../evidence/IMP-029-1-SITES-2026-12-24.md#commands-and-run-roots),
headless shop H 9316 used the copied pre-quest save. Sixty settled intervals
gave ten QUEST passes, zero idle tasks and 105 µs total idle QUEST time.
H 4f48 and R 3eb5 exercised real geometry with controlled occupancy.
These are historical comparisons. Capture matched pre-edit observations,
then compare idle, one and several active members, obstruction and release.
Count attempts, live representations, relevant callbacks and peak attachment
or transfer cost. Check cold publication separately. Avoid unrelated scans
and work shifted to first use.

Start with small selectable owner checks for validation, failed attachment,
stale revision, denied transfer and retry. The [existing timing cases](../../../main_project/tests/quest_time_cases.gd)
expect unavailable item cleanup and inject a hand-in participant. Test
genuinely missing providers explicitly once real ones register. Keep the
no-partial-execution assertions and add a live success case. A controlled
receipt cannot qualify real custody. Then exercise the real routes.

1. **Castle Masterwing.** Extend [Gate](../../../main_project/tests/fixtures/quest/gate.txt)
   and [Member](../../../main_project/tests/fixtures/quest/member.txt) or
   add a companion program. At `packs/classic#place-04311` verify
   `placement-00003`, block-0950, `record-00037` (guide and guard),
   `record-00144` (item) and `record-00003` (random enemy). The item
   alternative is `placement-00006/record-00001`. Check geometry first. If the shared
   marker cannot fit both bodies use an explicitly authored legal option.
   Exercise blocked siblings, actual replacement, pickup, departure, return
   and an expired handle. Keep [controlled failure tests](../../../main_project/tests/quest_link_cases.gd)
   separate. They currently bind their own participant and expect initial
   replacement refusal. Preserve those assertions at the correct boundary.
2. **Gothway Garden.** Extend [the occupied reader](../../../main_project/tests/quest_play_cases.gd)
   at `packs/classic#place-04328`, `placement-00003/building-0014`.
   Use the two alike clerks, a competing observer, stale choice, exact item
   and an ordinary mixed-stack delivery. Check cancel, capacity rejection,
   partial progress, duplicate confirmation, fault after transfer and
   reconstruction. Verify a blocked voluntary move and allowed use or drop
   through stock controls. Include unloaded disposition and permanent conversion.
3. **Presentation.** Before changing UI trace
   `Game/Questing/Actions/TotingItemAndClickedNpc.cs` and
   `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` including
   `cannotRemoveItem`, transfer and quantity prompts. Follow AGENTS.md
   Default UI fidelity. Use the closest DFU pattern for added selection.
   Check localization, stock render at comparable scale, input, focus,
   scrolling, clipping, dismissal, cues and timing. Record intentional
   differences. Keep enhancements opt-in.

Current selectors from the root are alternatives. Extend or add focused
stages and report the exact commands. Verify writer compatibility first.
Use a fresh isolated writer only if invalidated. Do not combine
`-QuestSites` with `-QuestReview` or `-QuestRecovery`.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-owner
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-gate -QuestSites
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-gate -QuestSites
$writer = 'main_project/tests/.checks/ph-crossing-headless-52e671e02e0d4f2da61009790bc94e24'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer -QuestSites
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer -QuestSites
```

Use disposable storage, independent headless and rendered evidence and
separate processes for affected native restore cases. **No full PH walkthrough,
creator replay or long approach.** Start at the relevant door, outside or
in the room. Stop on failed setup. Isolate failures, batch fixes and repeat
only invalidated checks. Record dependencies and limits when reusing
evidence. If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile deltas before inventory updates and repeat after corrections.
PH-25, comprehensive qualification, broad integration, regression, corpus,
stress, performance or platform sweeps and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on the delivered scope. **Fix in-scope defects and rerun affected checks.**

- Extend the [pack guide](../../../main_project/scripts/mod/README.md#bind-a-destination).
  Trace Lantern folder → dependent Night ZIP → loose override through
  winning definitions, locked publication and the live player interaction.
  Change a person selector, foe or fallback, permission and item disposition.
  Verify actual owner effects and a localized control. Exercise an added
  resource with a duplicate label and stable identity across reordering.
- Break a reference, then patch an unrelated field in a later package.
  Distinguish a bad reference from a broken target. Check source attribution,
  atomic rejection, stale callbacks, disabled dependencies, repair preserving
  valid edits, controlled restore and release. Preserve restricted Luau and
  trusted GDScript boundaries. Compare added content and live member costs.
- Update the task, contracts, author examples and compact evidence ledger.
  Report files, findings, repairs, measured tradeoffs, build and fixture IDs,
  expected and actual outcomes, exact run roots, reusable observations,
  a short human route and remaining gates. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
  only for exact task-owned inactive outputs. Preserve compact reports,
  reviewed captures and unique inputs. Leave historical runs, global storage
  inventories, user mods and saves alone. Return for user review. Leave
  Increment 2, parent IMP-029 and M3 acceptance to the user.
