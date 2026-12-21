# PH-21 / PH-14 — Outdoor dropped-item expiry

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement game-time cleanup of ordinary player drops in the exterior
clearing reached through Explore Privateer's Hold.** A player can return
before expiry, including after a cold load, and retrieve the actual
possessions. Expired unprotected contents disappear even if the player
is inside the dungeon. Preserve protected contents and committed transfers.
Deliver the gameplay, native continuation, focused checks and documentation.
**Finish with a mod support review, fix in-scope findings and retest.**

## Scope and authority

* Follow [AGENTS.md](../../../AGENTS.md), including timing, read-only
  inputs, Default UI fidelity, Git and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared on clean `main` at `3cec84d`. Recheck HEAD, local changes,
  callers and newer evidence before editing.
* Start with [IMP-026](../tasks/IMP-026.md) world persistence and
  [IMP-021](../tasks/IMP-021.md) dropped-item access. Integrate only
  the bounded [PH-21 clearing](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance)
  and [PH-14 custody](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery)
  through [IMP-025](../tasks/IMP-025.md), [IMP-017](../tasks/IMP-017.md),
  [IMP-014](../tasks/IMP-014.md), [IMP-039](../tasks/IMP-039.md) and
  [IMP-023](../tasks/IMP-023.md). See [PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  These are delivered contributions to wider tasks with their own gates.
* Apply [WORLD-007-D01–D03](../../design/systems/WORLD/WORLD-007.md),
  [ITEM-022-D01–D09](../../design/systems/ITEM/ITEM-022.md),
  [ITEM-007](../../design/systems/ITEM/ITEM-007.md), ITEM-005/006/008,
  [ITEM-023](../../design/systems/ITEM/ITEM-023.md) protections,
  [ITEM-024](../../design/systems/ITEM/ITEM-024.md) intrinsic expiry,
  MOVE-022, [TIME-002](../../design/systems/TIME/TIME-002.md) and
  [TIME-004](../../design/systems/TIME/TIME-004.md). Follow
  [approved decisions](../../design/GAMEPLAY_DECISIONS.md#world-007-interview-decisions),
  PROJECT-DATA-D01, [GAD-05](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-05--game-time-and-catch-up)
  and [state lifetime](../STATE_LIFETIME_POLICY.md).
* Reuse the [crossing](../evidence/PH-21-CROSSING.md#delivered-boundary),
  [WORLD arrival interface](../../../main_project/scripts/world/ARRIVALS.md),
  [treasure and reset contract](../DUNGEON_TREASURE_CONTRACT.md#native-boundary-and-later-reset),
  [collection contract](../ITEM_COLLECTIONS_CONTRACT.md#requests-planning-and-commitment)
  and [portable lights](../evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md#implementation-and-lifetime).
  The [earlier limit](../evidence/PH-21-CROSSING.md#evidence-boundaries)
  explicitly left outdoor expiry open. Keep the actual doorway, normal
  movement, remote Inventory and game clock. No new location, general
  streaming, travel, outdoor rest, quest engine, weather or campaign work.

## Reference and existing behavior

Trace the read-only [pinned DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Follow `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` droppedItems
and `Game/PlayerActivate.cs` ActivateLootContainer. In
`Utility/GameObjectHelper.cs`, CreateDroppedLootContainer assigns a load
ID, marks custom player loot and tracks it outdoors. Compare RemoveLootContainer,
`Terrain/StreamingWorld.cs` TrackLooseObject / CollectLooseObjects /
ClearStatefulLooseObjects and `Game/Serialization/SaveLoadManager.cs`,
`Game/Serialization/SerializableStateManager.cs` and
`Game/Serialization/SerializableLootContainer.cs`. Distinguish scene
retirement from saved loot. Verify these source findings before editing.

* Outside, TrackLooseObject remembers the map pixel. IsInRange tests
  distance on either axis against TerrainDistance. Going beyond that
  range can remove the live drop. The fast-travel route in
  `Game/UserInterfaceWindows/DaggerfallTravelPopUp.cs` teleports and
  reinitializes streaming, including CollectLooseObjects(true).
* Compare `Game/PlayerEnterExit.cs`. Normal dungeon entry switches parents.
  Its doorway alone does not perform that full cleanup. The building
  path separately caches the exterior and clears stateful objects.
  `Internal/PlayerGPS.cs` normally clears nonpermanent scene caches on
  pixel change. Serialization can restore custom drops by ID.
* This static trace yields no fixed game-day lifetime. Record the
  PROJECT-DATA-D01 rationale and intentional difference. WORLD-007
  requires an ITEM game-time rule independent of residency. Never use
  distance, scene removal, visit change, real time or offline time to
  delete an otherwise eligible drop.

Code paths below start at `main_project/`. In `scripts/world/ground_piles.gd`,
`drop` stamps `dropped_at_ms` only on new exterior piles after ITEM commits.
WORLD owns pile ID, placement, support, appearance and container link.
ITEM owns contents. In `scripts/item/visit_custody.gd`, `plan` excludes
timestamped piles from dungeon disposition. `scripts/world/dungeon_visit.gd`
rebinds retained visit IDs. Keep original outdoor identity and elapsed
time across those changes. The [route retention option](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#change-the-landing-and-abandoned-drops)
controls abandoned dungeon drops independently. Check both values.

## Lifetime and acceptance rules

The user chose the duration, whole-pile renewal and protection rules
on December 21, 2026. Use these acceptance criteria.

* The stock lifetime is **24 game hours** (86,400,000 game milliseconds)
  from the last committed deposit. Use a replaceable, validated DATA
  policy with explicit units. Count elapsed game time across midnight.
  Expiry is due at `now >= deadline`. Settle that boundary before
  admitting a fresh operation at the same instant. Preserve operations
  already committed.
* A successful addition to an existing outdoor pile restarts the timer
  for the **whole pile**.
  Begin on the original committed drop. Refresh once at each later
  committed positive deposit, including coins, split quantities and
  merges that consume the incoming ID. Preserve original `dropped_at_ms`.
  No refresh for proximity, viewing, opening, partial removal, closing,
  failed or zero moves, cancellation, duplicate delivery, protection
  changes, return or load. A new ground drop makes a separate pile.
* Time keeps counting through explicit protection. Remove ordinary
  contents at expiry. Recheck each protected item immediately when its
  last protection ends, even without another tick. If time remains, keep
  the current deadline. If overdue, remove it without a grace period.
  A valid deposit into a surviving pile renews it for all remaining
  contents. Respect overlapping protections and owner refusals.
  Preserve existing limits on whether an item may be dropped or moved.
* Example with a 60-game-minute test policy. Drop A and protected C at
  minute 0, add B at 45. All survive minute 60. At 105 remove A and B.
  C remains alone until its protection ends at 120, when the pile
  disappears. Test a rejected addition at 45 separately. In that case
  A expires at 60. Verify an independent neighbouring pile in both cases.

## Implementation boundaries

1. **Commit the clock with custody.** Trace
   `scripts/ui/inventory_view.gd` from B → Remove through `_drop_ground`,
   the new remote Inventory, `_transfer` and `_gold_transfer`.
   `dropped_inventory` opens the new pile. Later additions bypass
   `ground_piles.drop`. Follow
   `scripts/move/world_interaction.gd` through `_move`, permits, guards,
   required deliveries, `close_world` and lease release. In
   `scripts/item/collections.gd` examine `_move_plan`, coin selection and
   `_commit`. Preflight exact scope, item, container, revisions, quantities,
   policy and representable deadline. Couple actual ITEM commitment and
   clock publication without a callback gap. A pending follow-up must
   never repeat a move or restart a timer. Keep direct equip, Take
   fallback, fitting transfers, split/merge rules and capacity intact.
2. **Give ITEM one current clock per live outdoor pile.** Key it to
   stable exterior scope, pile and container. Keep the last committed
   deposit instant and necessary locked policy identity. Derive the
   deadline consistently. WORLD consumes ITEM's result for retention
   and retirement. TIME needs the next actionable deadline. Maintain
   a bounded, rebuildable index, releasing displaced entries on refresh,
   pickup, expiry and session retirement. Preserve the clock for overdue
   protected survivors but wake them on protection changes. Release the
   clock when the pile is gone. Retain only genuinely unfinished work
   through its last required consumer. No action histories or tombstones.
3. **Use authoritative game time.** Read the [TIME scheduler](../../../main_project/scripts/time/SCHEDULER.md)
   and [rest ordering](../REST_ACTIVITY_CONTRACT.md#gates-clock-and-ordering).
   In `scripts/time/calendar_clock.gd`, ordinary time can commit directly
   after `before_time` and `calendar_next_due`. `bind_activities` currently
   qualifies continuous progression and native continuation only with
   the single built-in timed provider. Simply adding a second provider
   can break capture, restore and MOVE reconciliation. Prefer extending
   the qualified dispatch in `scripts/magic/timed_calendar.gd` to consult
   ITEM. Keep eligibility decisions with ITEM. Preserve spells, conditions,
   souls and intrinsic object expiry order. Specify deterministic ties
   and revalidate after callbacks.

   Follow `scripts/time/due_work.gd` through current, apply, outcome and
   release for ordinary play and accelerated time. Process each reached
   boundary once, including large jumps and interrupted rest or loiter.
   Only committed time counts. Respect the scheduler's open start and
   inclusive endpoint. Never keep returning a settled, protected or
   deferred past deadline. Resolve deferrals on the relevant release.
   Preserve exact retries, capture gates and bounded work. Never mutate
   during a query, UI refresh, calendar observer or scene teardown.
4. **Resolve contention before retirement.** Recheck current custody
   and claims per affected item. Keep `scripts/item/magic_utility.gd`
   intrinsic expiry separate. Avoid double removal if deadlines coincide.
   Preserve the owner locks for active use, pending moves and delivery.
   Revalidate or invalidate stale selections and prompts at expiry,
   resolve the active lease safely and finish cleanup on release. Opening
   a pane must neither grant unlimited storage nor stall the calendar.
   Prevent late pickups of expired contents and stale callbacks after
   close, load, teardown or replacement. Honor current unsupported-claim
   guards in `scripts/world/arrival_crossing.gd` and dungeon visit.
   Defer safely or use CORE recovery for missing required owners.

   Retire only eligible ITEM records through validated owner operations.
   Keep membership, ordering, revisions, identity allocation and caches
   coherent. Preserve mixed piles and their pose. Coordinate last-content
   removal with `scripts/item/construction_owner.gd`
   (`release_ground_pile`) and WORLD's `collect_empty`, which already
   guards leases and moves. Remove empty bindings and targets exactly once.
   Keep player inventory, dungeon piles, corpses, treasure, projectiles,
   independent placements and other scopes untouched. No pickup effects,
   transfers, rewards, LAW events, rerolls or discovery on cleanup.
5. **Preserve native continuation.** Follow [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md#preflight-and-publication)
   and [exact native transport](../SAVE_NATIVE_OWNER_CONTRACT.md#exact-numeric-transport).
   Trace `scripts/item/persistence.gd`, `scripts/item/native_state.gd`,
   `scripts/move/interaction_persistence.gd` and
   `scripts/world/local_session.gd` through `save_validate_links` and
   ground pile validation. Reconcile the existing 2^53−1 timestamp check
   with TIME's exact integer transport. Prevent rounding, overflow and
   collisions with the no-due sentinel `Calendar.MAX`.

   Capture coherent settled indoor and exterior states only. Validate
   chronology against saved TIME, locked content, protection, unique
   custody, location, support and IDs before publication. Rebuild the
   index and check eligibility before exposure. Preserve genuine overdue
   protected contents. Reject inconsistent or incompatible state through
   supported recovery without changing the running session. No fresh
   timers on restore, replay, invented legacy values or new mid-operation
   save support.
6. **Keep the visible world current.** Follow target synchronization in
   `scripts/move/interaction_targets.gd` and `scripts/av/world_billboards.gd`.
   Prove exactly one reachable representation when resident and eligible,
   none when retired. Check stale collisions, prompts, billboards and
   Inventory focus even with UI pause disabled. Trace stock DFU controls,
   strings, art, feedback and dismissal before changing presentation.
   Compare same-scale stock renders of the pile, open Inventory and
   cleared ground with available DFU evidence. Check input and cue timing
   independently. Localize any needed feedback and keep enhancements
   opt-in. Document assumptions where DFU has no timed equivalent.

## Cost and focused verification

Before editing, trace per-interval queries, physics synchronization,
commit and cold restore. Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
From the repository root run this existing baseline before and after
integration, after confirming fixture setup.

`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus installed`

Use the same Windows Godot 4.7.2, warmed imports, 60 fps cap, DATA
opening clock, 32 zero seed bytes, five-block Explore, controlled arch
approach, woodland-gate landing at 0.8 m, indoor and outdoor drops and
real return. Use fresh isolated storage, standard observers, no extra
capture and no competing workload. Record each exact
`main_project/tests/.checks/ph-crossing-headless-<guid>/` root,
`source-identity.json`, `installed-fixture.json` and `installed-result.json`.
Compare the successful return's `observations.samples` fields `worst_frame` and
`playable` times in microseconds offline. Require the same
`observations.visit_return` results for `outdoor_drop` and
`old_drop_retained == false`.
This measures the return path. It cannot establish expiry.

Separately compare indexed scheduling with a direct scan before choosing
the implementation. Measure identical no-due calendar probes with 0, 1
and 64 dormant piles and bounded work on simultaneous deadlines. Record
time, visits and successful removals. Include protected survivors, repeated
renewals and an active light changing ITEM revisions. Avoid growing stale
entries, unrelated inventory scans and additional per-frame world walks.
Check for shifted startup, load and first-use costs. For shipped DATA
domain, resource or record-count changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile deltas with the reviewed inventory and repeat after corrections.

1. Add small selectable checks to the existing crossing harness. Smoke
   test publication, clock, placement, policy and custody first. Verify
   stock at 24 hours minus 1 ms, exactly 24 hours and plus 1 ms, then
   the shortened example above. Cover renewal, partial and final pickup,
   redrop, mixed protection, early and overdue release, same-time expiry,
   lost acknowledgements, failure before commitment and exact retry.
   Exercise scope isolation even in one pixel with controlled fixtures.
   Label stand-ins for undelivered quest, property or streaming owners.
2. Extend `tests/ph_crossing_cases.gd` and `tests/ph_visit_checks.gd`.
   The existing owner drop bypasses Inventory. Also use real Explore,
   arch and Inventory input to create, add, reopen, take and expire
   outdoors. Include coins and a partly used oil bottle from
   `tests/portable_light_cases.gd`. Verify remaining oil, identity and
   custody before expiry. Exercise an open quantity prompt, delayed
   transfer and stale confirmation as time advances. Check a failed
   crossing and successful reset, then actual indoor rest or loiter
   spanning an outdoor deadline, interruption and return. Protect
   visit RNG, map knowledge, dungeon disposition and carried goods.
   Run independent focused headless and rendered checks for affected
   behavior. Keep failures reproducible without repeating the whole walk.
3. Use fresh native writers and separate-process readers. Verify the
   exact remaining interval after renewal, indoor dormant state, outdoor
   pickup before expiry, permanent absence after expiry, protected
   overdue state where supported and failed-load rollback. Reject
   malformed clocks, duplicate or orphan links, future deposits and
   incompatible definitions. Test save admission at a contested boundary.
   Existing adjacent checks include
   `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun $writer`
   with the exact compatible installed writer root containing
   `crossing.json`, and
   `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus loose`
   for the other dungeon retention setting. Add named expiry stages and
   document their commands. Preserve the original assertions.
4. The [installed crossing](../evidence/PH-21-CROSSING.md#mod-review-and-corrective-work)
   headless run `b17e211f10f44c6396cfdd835b2991b4` passed 160 + 53 checks
   on the earlier route and outside reader. The [lights writer](../evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md#evidence-ledger)
   `573b42be4dfa48fbb6cfe80f1625e586` passed 141 + 23 headless checks
   on visit retirement and cold load. Recheck affected timing, transfers,
   visibility and native links. Reuse unaffected evidence with its original
   identities and dependency limits. Neither result tested this timer.

## Finish with a mod support review and delivery

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after implementation. **Fix in-scope findings and repeat affected checks.**

* Prove the stock 24-hour policy through DATA, ITEM, TIME and WORLD.
  Install a real mod with a short lifetime and a supported protection
  rule. Override the duration again with a later loose edit. Demonstrate
  the winning values in actual renewal, expiry, protection release,
  re-entry and compatible cold restore. Preserve mandatory protections
  and owner validation. Document supported policy choices, units, stable
  IDs, precedence, limits and a working example.
* Test malformed, zero, negative and overflowing durations, unknown
  policies, missing owners and changed content. Require precise source
  attribution, atomic rejection, stale ticket invalidation and safe
  compatibility handling. Remove only the faulty input, retain a valid
  later edit and prove the corrected winner in gameplay. Check for
  hidden stock constants, hardcoded PH identities and unauthorized
  mutation through UI or mods.
* Record the December 21 decisions in the relevant WORLD-007 and ITEM
  documentation and decision log, preserving prior approval history.
  Update affected tasks, contracts, PH status and evidence. Report files,
  findings, repairs, retained run roots, costs, checks, remaining gates
  and a short human route. Include Grab (2) at the arch, B → Remove,
  adding to the same pile, saving, returning before expiry and checking
  the clearing again after the deadline. Give a disposable short-duration
  example. Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md) only for
  current-task inactive outputs. Keep compact evidence. Leave changes
  uncommitted for user review.
* PH-25, comprehensive qualification, broad regression, performance
  and platform sweeps and Windows debug/release exports remain **deferred,
  awaiting explicit user instruction and authorization**. Keep wider
  WORLD, IMP, milestone and human acceptance open.
