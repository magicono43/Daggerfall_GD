# IMP-033 · Remaining spellcasting and spellbook work

Implement the remaining [IMP-033](../tasks/IMP-033.md) work as **one M3
assignment** in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot
4.7.2. Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable definitions, integrated gameplay,
maintained targeted checks, contracts, evidence and a final mod support
review with repairs. Script paths below start at `main_project/scripts/`.

A created character must be able to acquire a supported spell, find it in
the ordinary book, ready and cast it in a populated location and resume
its independent delivery after loading. An installed mod must be able to
change recipients, flight, area behavior and book organization through
those same paths. Demonstrate an actual effect on an eligible actor and
why a nearby excluded actor was spared. Keep stock play unchanged except
where the approved rules require a correction.

## Start from the working game

Prepared against `2335bf4c`. Recheck HEAD, local edits and actual callers.
[M2](../evidence/M2-ACCEPTANCE-2026-12-22.md) satisfied IMP-007/014/018/019.
[Native recovery](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)
and [both New Game starts](../evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance)
are accepted. Opening quests already consume the delivered systems.
IMP-033 remains open and feeds IMP-058, then IMP-034.

Read the [ten specifications and approvals](../tasks/IMP-033.md#approved-specifications-and-expected-functionality),
[applicable GADs](../tasks/IMP-033.md#prerequisites-and-proposed-integration),
[original four increments](../tasks/IMP-033.md#approved-casting-increments)
and [acceptance criteria](../tasks/IMP-033.md#acceptance). Use the increments
as a coverage checklist. Apply GAD-03/07/08 for
[session gates](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-03--session-operations-and-eligibility),
[world placement](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
and [payment boundaries](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-08--payments-transfers-and-rewards).
Reconcile each criterion against current
production code and focused evidence, fill remaining in-scope gaps and
preserve verified behavior. No separate handoffs between parts.

- Start with [definitions and selection](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md#knowledge-source-access-and-intent)
  and [casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md#checked-delivery-and-controlled-receiver-boundary).
  The [early ledger](../evidence/IMP-033-CASTING-2026-12-09.md#remaining-obligations)
  predates real player grants, enemy casters, defenses, immediate, periodic,
  timed and utility effects, hands, missiles and impacts. Follow the later
  task amendments and [PH corrections](../evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md).
  Retain the controlled receiver for isolated fault tests only.
- Keep MAGIC-001/002 complete conversion, ordered repeated components,
  supported variants, secondary indexes, edition-guarded corrections,
  provenance and all-or-nothing publication. Validate affected mappings
  and real runtime providers before entry. Registration, service eligibility
  and learned access are separate decisions. Preserve external winners
  and the main-menu content lock.
- Keep MAGIC-003/004 free inspection, readiness and cancellation, current
  RULE-018 quotes, automatic self-cast and per-spell overrides, NPC cost
  hierarchy, explicit silence exceptions, interruption, recovery and fresh
  input. Preserve casting during melee/bow activity, F, Inventory Use,
  Recast and [G quick use](../evidence/PH-27-QUICK-USE-2026-12-21.md#binding-commitment-and-release).
  Unidentified usable items still work with concealed details.

## Make targeting depend on the actual spell and people present

Use [MAGIC-005](../../design/systems/MAGIC/MAGIC-005.md) and
[COMBAT-014](../../design/systems/COMBAT/COMBAT-014.md), especially
[D04–D16](../../design/GAMEPLAY_DECISIONS.md#combat-014-interview-decisions).

1. Trace `input/player_magic_input.gd`, `magic/casting.gd::attempt`,
   `_contact`, `_release`, `combat/magic_contact_world.gd::_prepare` and
   `magic/health_effects.gd::delivery_prepare`. The caster checks in
   `actor_eligibility` alone cannot decide contact. At touch admission
   and again at release before debit, require current forward, unobstructed
   contact with a noncaster that at least one active effect can potentially
   address. Use current aim each time. Keep MOVE-018 interaction fallback
   for a genuine `no_touch_target` only. Never search through a blocker,
   activate twice, reveal hidden actors/immunities, draw RNG or start effects
   during acquisition or optional mod indicators.
2. `combat/magic_contact_world.gd::_gather_context` currently draws from
   the player and `npc/enemy_construction.gd::sensory_roster`, including
   pacified enemies. Extend the actual queries to
   [outdoor civilians](../SAVE_NATIVE_OWNER_CONTRACT.md#outdoor-civilians)
   and [placed people](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people).
   Check `npc/civilian_population.gd::subject`, `move/civilian_motion.gd`,
   `npc/placed_people.gd::target` and `move/placed_clearance.gd`.
   Resolve owner identity, lifetime, location ticket, current shape and
   pose. Distinguish bodies from art, talk zones and service prompts.
   Reject stale or recycled bindings. Preserve protected and quest actors.
3. Ordinary areas consider enemies, allies, peaceful actors and civilians.
   Support explicit inclusion/exclusion per spell and applicability per
   effect. Separate beneficial and harmful rules, collision and pass-through.
   At application recheck current relationships, life, relevant protection
   and support through the real owners. One resisted/inapplicable effect
   leaves independently eligible effects and targets intact. Exercise a
   positive supported path and a refusal with real people. Where an actor
   lacks an essential adapter, implement the authorized integration or
   identify the exact missing contract and keep that case closed. Do not
   invent HP, corpse effects, civilian kills, hostility or crime rules.
4. Keep `npc/spellcasting.gd` aim, tactical checks and actual cast in
   agreement with the resolved profile. Preserve explicit NPC eye/aim,
   ally safety and independent flight. Check shared geometry consumers,
   especially `combat/archery.gd`, doors and flying enemies.

## Resolve delivery profiles and lingering areas end to end

`data/casting_rules.gd::validate_record` currently gives spells automatic
and NPC modes alongside a shared flight block. Extend validated DATA and
`magic/casting.gd::delivery_policy` through planning, release, `_fly`,
`combat/magic_contact_world.gd::flight`, real effect resolution, AV and
SAVE. Define precedence, dimensions, native scale, numeric bounds,
compatible modes and failure diagnostics. Capture the resolved profile,
caster/source, settings, level, relevant skills and power modifiers at
release. Use current recipient defenses under RULE-017.

- Preserve stock touch reach 3 and acquisition radius 0.25, missile speed
  25 reference units per eligible second, radius 0.45, lifetime 8 eligible
  seconds and area radius 4. Width cannot extend reach. Check close overlap,
  origin to visual offset and every traveled segment. Nearest blocker wins,
  solid world first at effective ties, then stable identity. Keep closed
  doors solid, exposed contacts valid and impacts on the correct wall face.
  Ordinary flight stops even on resistance. Empty ranged casts and empty
  caster areas are legal paid releases.
- Support per-spell range, shape, collision, obstruction, caster and ally
  policies, explicit pass-through, bounded piercing and opt-in lock-on or homing.
  Define acquisition, steering limits and target loss. Process multiple
  ordered contacts within one step without hitting the same body repeatedly,
  skipping a nearer wall or losing remaining travel. Validate conflicting
  combinations before publication. No implicit tracking or stock rebalance.
- Caster area uses release position and excludes self by default. Ranged
  explosions can include self. Freeze each impact's complete candidate set,
  qualify unobstructed contacts, sort nearest then stable ID, revalidate
  before each delivery and skip departures without adding late arrivals.
  Deduplicate direct plus area and multiple colliders. No silent truncation.
  Keep full strength per recipient. Implement explicit mod falloff and
  distribution with documented distance, denominator, rounding and order
  relative to defenses. Verify actual magnitudes.
- Implement **mod-only lingering impact areas**. Existing
  `magic/periodic_payload.gd` ticks on a recipient. A field remains in the
  world and can catch a newcomer. Require finite lifetime, shape, fixed
  or following anchor and loss policy, cadence and/or entry, reentry and
  cooldown rules, eligibility and supported stack/refresh/replace behavior.
  Specify first pulse, entry plus pulse ties, expiry and bounded backlog
  ordering. Use eligible simulation time, freeze during pause/load and
  honor existing rest, travel and interruption boundaries. No per-frame
  damage from overlap callbacks.
- Give each impact, pulse or eligible entry its own scoped delivery identity
  under the original cast. Reacquire for each event. Deliver once per
  actor per event, permitting later pulses. Extend receiver tickets,
  pending work and cleanup beyond a cast-only key where needed. On
  technical failure retain exact outstanding work, frozen recipients,
  decisions and completion position. Resume without repeating earlier
  effects, draws, costs, practice, source wear, AV or notifications.
  Preserve `magic/casting.gd::_observe_player` and
  [`@quest:cast@1`](../../../main_project/scripts/quest/COMMANDS.md)
  once after learned or item release cleanup, never per hit or pulse.

Honor the December 16 [MAGIC-005-D02](../../design/GAMEPLAY_DECISIONS.md#magic-005-interview-decisions)
and [MAGIC-004-D08](../../design/GAMEPLAY_DECISIONS.md#magic-004-interview-decisions)
exceptions. Direct door attempts require a stationary, accessible,
unprotected opposite state. Invalid or expired door shots refund once
through CHAR up to actual debit and current capacity. Roll once before
checking captured power. A failed valid attempt stays paid. Preserve
direct practice on attempt, prepared practice on first valid use per
contributing cast and Identify practice on first valid paid nonempty
batch. Ordinary misses stay paid.

## Finish learning, offer validation and book options

Apply [MAGIC-011](../../design/systems/MAGIC/MAGIC-011.md) and
[D01–D09](../../design/GAMEPLAY_DECISIONS.md#magic-011-interview-decisions).

1. Give MAGIC one checked learning operation shared by real grant and
   acquisition callers. Trace `session/m2_entry_provider.gd::plan_grants`,
   `data/creation_grants.gd`, `magic/definitions.gd` and
   `magic/spellbook.gd::_initialize`. Preserve malformed-input rejection.
   Default repeated stable spell ID means already known, no entry or
   charge. Different IDs with identical names remain distinct. Support
   a validated alternate duplicate policy with explicit entry and charge
   semantics. Address `magic/spellbook.gd::_book_index`, identity allocation,
   personalized icons, order, protection and `magic/native_persistence.gd`
   together. Confirmed forgetting clears only matching uncast readiness
   and history. Relearning cannot revive stale intent or erase a flight.
2. Publish explicit supported offers by usage, source and service. Connect
   the MAGIC side to existing access and real callers. Check `mage-spells`
   and `spells` in `data/faction_guild_policy.gd`, `npc/guild_visit.gd`
   and [the guarded provider contract](../../../main_project/scripts/fact/STANDING.md#services-and-earned-claims).
   Retain exact offer/version, service/visit, variant/settings, price and
   confirmation identity. Separate price from cast cost. Recheck access,
   availability, definitions, possession policy, funds, duplicate and
   current terms. Require fresh consent for changed quotes. Stale, declined,
   missing-provider and rejected operations leave money and knowledge
   untouched. Coordinate once-only payment and learning with the owner,
   including exact recovery after a partial failure.
3. [IMP-046](../tasks/IMP-046.md#approved-paid-service-increments) owns
   M4 magic commerce, pricing, stock and final paid settlement. Exercise
   supported acquisition through a real grant into the playable book and
   real service discovery/refusal. Use a clearly labeled controlled owner
   only for unavailable transaction cases. No invented prices, free shop,
   test-only learning implementation or claim of a working paid service.
4. Extend `data/spellbook_profile.gd` and `ui/spellbook_view.gd::rebuild_rows`
   with validated opt-in sort, filter and display options using supported
   metadata. Preserve manual order, name and current-cost sorts, selection
   by entry, blocked explanations and the default moddable spellbook check
   for learned use, Recast and purchase. Keep innate/item permissions
   separate. Inspecting or reorganizing is pure. Revalidate exact use,
   delete and purchase intent after refresh. Store view preferences in
   their declared scope separately from knowledge.

## Persistence, UI and boundaries

Follow the [native contract](../MAGIC_CASTING_PIPELINE_CONTRACT.md#native-boundary),
[PH corrections](../evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md#state-lifetime-and-save)
and [state lifetime policy](../STATE_LIFETIME_POLICY.md). Save current
knowledge and supported same-location missiles and fields with compatible
bindings, remaining travel, anchor, next event and only needed contact or
reentry state. Block unsafe partial saves explicitly. Restore after world,
actors and collision are ready. Rebind scope, cancel unpaid wind-up,
restore recovery and ready intent without held input or automatic retry.
Reject incompatible content before publication and preserve the original
save. Never regrant knowledge or replay a release on load.

Trace `flight_demand`, `translate_frame` and `leave_geometry`. Preserve
same-location delivery across streaming and rebase. Missing geometry
cannot become a miss. Different-location exit normally discards local
delivery objects. Preserve applied lasting effects and settle unfinished
obligations. Release spent tickets, contacts, timers, UI callbacks and
indexes at last use. No cumulative hit histories, permanent dedup sets or
migrations. Keep wider effect admission and families, AI expansion, law,
crafting, general readable books and unrelated travel work with their
assigned owners. Report material blockers and continue independent work.

Apply [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity) and
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Before changing feedback trace pinned [missile contact](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/DaggerfallMissile.cs)
from `GetEntityTargetInTouchRange` through `DoTouch`, `DoMissile`,
`DoAreaOfEffect` and `AssignPayloadToTargets`. For the
[book](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallSpellBookWindow.cs)
trace `PopulateSpellsList`, sort, delete and trade confirmation, resources,
text, cues and dismissal. Preserve approved forward-only touch, shielding
and stable confirmations. Keep double-click, keyboard/controller readiness
and the user's removal of the extra Ready button. Localize all new text.

## Verify the shortest meaningful routes

Before editing, compare indexed nearby candidates and event scheduling
against repeated roster scans or frame polling. Follow
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling),
[matched costs](../TARGETED_VERIFICATION.md#compare-costs) and
[prior measurements](../evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md#cost-and-scaling).
Take serial headless before/after controls with the same full adapters,
32 zero seed bytes, DATA opening clock, inputs, fresh isolated caches and
normal capture. Use the casting logic control below for quote and aim
comparisons. For live population costs use
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-cost`
or a shorter equivalent beside the same crowd. Compare idle and walking
windows separately. Measure first book open, touch, flight and impact,
then active field versus no field and representative growth in nearby
actors and entries. Track query counts, poses, spikes, allocation, load
and retirement. Fix regressions without weakening collision or ordering.
If shipped DATA changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile [75 domains, 97 resources, 41,146 records](../evidence/IMP-036-2-OPENING-2026-12-27.md#verification-ledger)
against source and repeat after corrections.

Use disposable DEV-014 storage. Select the smallest relevant controls
below from the root in PowerShell 7. Extend maintained
[casting](../../../main_project/tests/magic_casting_cases.gd),
[contact](../../../main_project/tests/magic_contact_query_cases.gd),
[book](../../../main_project/tests/magic_selection_cases.gd) and
[created entry](../../../main_project/tests/created_entry_cases.gd)
cases where needed. Existing commands alone cannot prove new behavior.

```powershell
& ./main_project/tools/verify_magic_casting.ps1 -Mode headless -Stage logic
& ./main_project/tools/verify_magic_health.ps1 -Mode headless -Stage basic
& ./main_project/tools/verify_magic_casting.ps1 -Mode headless -Stage native
& ./main_project/tools/verify_magic_selection.ps1 -Mode rendered -Stage polish
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-outside
# Set $outside to that writer's absolute run directory for the town route.
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-travel -TitleSeed $outside
```

- Smoke-test setup and the smallest owner success, rejection and retry
  first. Batch fixes before the affected play route. Check a changed quote
  or restriction in wind-up, interrupted and repeated commitment, moved
  aim, an ineligible blocker, mixed resistance, fast near-wall impact,
  direct plus area overlap, a late arrival and failure after one recipient.
  Assert actual owner deltas, attribution and retirement.
- **No full PH walkthrough.** Use Settings / Setup → clear Start In
  Dungeon → New Game → Overview → OK, answer the opening and use F.
  Reuse [Burgley](../evidence/IMP-036-1-STARTS-2026-12-27.md#stock-headless-routes)
  for live pedestrians or start beside the relevant resident, eligible
  visit, door or encounter using lawful owner setup. Drive ordinary input
  and shared player, item and NPC consumers. Prove a field admits a
  newcomer, permits a later pulse, respects reentry and expires.
- `native` pairs a writer and separate reader. Extend cold checks to
  readied intent, independent release after source loss, flight, mid-field
  resume, departure, incompatible content and repaired retry through actual
  SAVE. Compare the next outcome with uninterrupted play. Check no duplicate
  payment, practice, result, quest signal or stale input.
- Run independent rendered checks. Compare settled stock book, details,
  confirmation, refusal and impact to comparable DFU states and
  [prior measurements](../evidence/PH-SPELL-EFFECTS-DFU-FOLLOWUP-2026-12-17.md#focused-verification)
  (259 × 164 frame, FONT0003, 16 rows). Check clipping, focus, controller,
  mouse, keyboard, cue timing and return to play. Record deliberate
  differences and unverified details. Provide a short human route.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
and update [spell authoring](../../../main_project/content/magic/README.md).
Use isolated installed folder, dependent ZIP and loose overrides through
normal discovery, resolution, locked publication, play and cold restore.

- Demonstrate a new spell and explicit offer, a changed delivery profile,
  ally exclusion versus pass-through, a lingering field, duplicate policy
  and a book extension. Show visible and authoritative results, stable
  selection across filtering, forgetting one copy, and compatible reload.
- Reject missing or conflicting references, invalid cadence/numbers,
  unsupported effect combinations and stale confirmations. Attribute the
  faulty field even after another package patches a different one. Check
  the prior publication and save survive, correct the input and retry.
  Repair in-scope findings and repeat affected checks.

Update IMP-033, relevant DATA, MAGIC, COMBAT, UI, SAVE and mod contracts,
progress and indexes. Run `& ./tools/validate_documentation_indexes.ps1`
and inspect the diff. Map criteria to direct, controlled,
[reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10) and open
evidence. Report files, commands, inputs, exact output roots, results,
costs, mod findings, unresolved providers and gates. Track
`main_project/tests/.runs/` roots for magic-casting, magic-selection,
magic-health and launch-audit and any
`main_project/tests/.checks/ph-crossing-<mode>-<id>` from creation. Restrict
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to understood
inactive current-task outputs. Preserve unique evidence.

Leave changes uncommitted for review. No automatic IMP-033 or M3 acceptance.
PH-25, comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release export
builds and qualification are **deferred, awaiting explicit user instruction
and authorization**.
