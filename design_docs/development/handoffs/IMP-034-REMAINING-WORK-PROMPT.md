# IMP-034 · Remaining core effect families and held/passive sources

Implement all remaining [IMP-034](../tasks/IMP-034.md) work as **one
integrated M3 assignment** in `C:\Godot\Projects\Daggerfall_GD`, Windows
first on Godot 4.7.2. Follow [AGENTS.md](../../../AGENTS.md) and the
repository [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
workflow. Deliver production code and replaceable content, focused
maintained checks, documentation, evidence and a final mod support review
with in-scope repairs. Script paths below start at `main_project/scripts/`.

**Playable result.** A created character can equip overlapping sources,
use a multi-power item from Inventory or G, fight a real enemy, drink a
potion or take a drug, inspect the consequences and see the correct
effects survive removal, waiting, travel and native load. A summoned
weapon expires in use. Its released effects keep their own lifetimes.
Each dedicated artifact works through the appropriate real game systems.
Use separate short scenarios for mutually exclusive states.

## Start from the accepted game

The user accepted [IMP-033](../evidence/IMP-033-DELIVERY-2026-12-28.md#user-acceptance)
through `0ecff3dd` and [IMP-058](../evidence/IMP-058-DELIVERY-2026-12-28.md#user-acceptance)
through `c83a6181` on December 28. Both direct prerequisites are met.
Recheck HEAD, status, local changes, the [dependency graph](../DEPENDENCY_GRAPH.md),
[readiness](../IMPLEMENTATION_READINESS.md), [backlog](../TASK_BACKLOG.md),
[roadmap](../ROADMAP.md), [M3 gates](../MILESTONES.md#m3) and
[second audit](../PRE_IMPLEMENTATION_AUDIT_2.md) before editing.

Read the [twelve approved specs](../tasks/IMP-034.md#approved-specifications-and-expected-functionality),
their [decisions and amendments](../../design/GAMEPLAY_DECISIONS.md),
[owner decisions](../tasks/IMP-034.md#prerequisites-and-proposed-integration)
and applicable GAD-06/07/11. Use the [four approved groups](../tasks/IMP-034.md#approved-effect-family-increments)
as one coverage checklist. Map each criterion to current behavior, a gap
to close here, or an explicitly named later dependency. Trace actual
consumers before reusing evidence. Preserve [IMP-058's integration](../evidence/IMP-058-DELIVERY-2026-12-28.md#acceptance-and-direct-evidence)
including defense budgets, lifetime and phase, current equipment bindings,
local delivery, HUD and restoration. Prior PH subset limits describe
earlier deliveries.

Use the [DFU trace workflow](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
on the pinned 1.1.1 tree before changing behavior and UI. Start under
`Assets/Scripts/Game/` with `Items/ItemBuilder.cs`,
`MagicAndEffects/EntityEffectManager.cs` (DoItemEnchantmentPayloads,
DrinkPotion, held and periodic callers), `Effects/Enchanting/` and
`Effects/Special/` under MagicAndEffects, `Entities/EnemyEntity.cs`,
`Utility/FoeSpawner.cs` and the Inventory and Character Sheet windows in
`UserInterfaceWindows/`. Follow real activation, effects, strings, cues,
controls and dismissal. Document approved differences, source mappings
and corrections. Keep the references read-only.

## Finish vitals and conditions through their actual callers

Start with the [resource and condition ledger](../evidence/MAGIC-RESOURCES-CONDITIONS-2026-12-10.md),
[monster contacts](../evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md)
and [weapon exposures](../MAGIC_CONDITIONS_CONTRACT.md#weapon-exposures).
Extend the same MAGIC-017–022 handlers for the missing sources.

- Follow `magic/health_effects.gd`, `magic/paired_transfer.gd` and
  `magic/attribute_damage.gd` through CHAR, prevention, death, exhaustion,
  derived values and enemy usefulness. Pin requested, modified and actual
  results. Preserve inclusive rolls, captured power and retained defenses
  across pulses. Convert displayed fatigue ×64 once where specified.
  Keep disease's internal units and CHAR-022-D07 refusal of unsupported
  NPC fatigue depletion. Distinguish healing, regeneration, temporary
  fortification and [repair of eligible damage](../MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md#admission-conservation-and-repair).
  Respect floors, oldest eligible repair order, caps and source removal.
- [Paired transfers](../MAGIC_RESOURCE_EFFECTS_CONTRACT.md#paired-resource-transfer)
  validate both endpoints before harm. Base gain on actual settled loss
  and receiver capacity. A full receiver does not shrink valid victim
  damage. Keep explicit conversion and missing-receiver policies.
  Close approved variant gaps. Keep optional links mod-only with declared
  endpoints, range, clock, interruption, cleanup and conservation.
- Follow `magic/conditions.gd`, `magic/condition_contacts.gd` and
  `item/weapon_coatings.gd` through [chronological progression](../MAGIC_CONDITIONS_CONTRACT.md#calendar-and-source-lifecycle).
  Preserve separate exposure gates, single applicable save, onset,
  same-type rejection without reroll, independent types and explicit
  refresh/stack alternatives. Cover the existing 12 poison/drug and 17
  disease profiles by mapping stock inputs and extending missing behavior.
  Natural poison expiry removes benefits and retains specified negative
  residue. Selective cure handles waiting, active and residual contributions.
  Preserve ordinary player disease eligibility from level two, calendar
  boundaries, first daily disclosure and source-specific cure. Healing
  leaves illness intact.
  Curing does not refund lost vitals.
- Check paralysis, aging under Free Action, release and cure without
  permanent immunity, Silence and actual Shield, resistance and elemental
  defense interactions. Preserve distinct permissions by origin, periodic
  versus continuous effects and the existing interruption rules. Exercise
  an actual hostile contact and a cure through normal item or spell use.

## Finish equipment, passive grants and live identity

[Regular magic](../evidence/PH-REGULAR-MAGIC-2026-12-20.md#ownership-and-deliberate-baselines)
already executes 36 regular profiles. `data/item_spell_inputs.gd` also
validates artifact input. Structural acceptance alone proves no power.
Trace `data/magic_loot.gd`, `item/enchantments.gd` and
`magic/equipment_powers.gd` through equipment, ready/release, TIME,
CHAR and SAVE.

- Replace the single-Used publication restriction and first-Used return
  with validated ordered MAGIC-016 groups. Support explicit Equipped,
  Held, Used, Strikes, periodic, reroll, Unequipped and Breaks behavior.
  Declare mixed immediate/aimed timing. Share one deliberate aim, keep
  each power's target, admission, cost and result, and reject ambiguous
  groups before spend. Revalidate original unit, actor, session, access,
  provider and restrictions at commitment and after mutations. Cancellation
  before release is free. Later failure, miss or resistance preserves
  earlier commitments. No ordinary magicka debit, practice or last-spell
  change. Silence blocks deliberate Used by default. Continuous and
  automatic triggers keep their own rules.
- Standard Used/Strikes cost ten condition per committed power by default.
  Require full cost unless explicitly configured. Keep charges distinct.
  In `combat/physical_settlement.gd` preserve poison → ordinary wear →
  strikes → primary physical resolution → applicable reactions. Distinguish
  positive original physical damage D0, remaining physical damage Dp and
  actual loss. Count per declared component/target for player and NPC.
  Ordinary break can prevent a strike power. Last-condition power payment
  finishes that payload, then removes continuous grants and settles one
  bounded break before later live-source work. Preserve released arrows,
  explicit absent-source policy and original bow identity.
- Reconcile whole slot changes coherently. Preserve skill-based equip
  costs, ordinary versus simulated wear phase, six-hour rerolls, charge,
  cooldown and suppression across refresh, swaps and restore. Separate
  source-dependent and independently released effects. Test a stronger
  source leaving while a weaker one remains.
- Extend [career passives](../evidence/PH-22-CAREER-TRAITS-2026-12-21.md#ownership-timing-and-replacement)
  in `magic/career_passives.gd` through actual MOVE, WORLD/LOC and TIME.
  Respect distinct light, dungeon, indoor and swimming predicates.
  Per four qualifying game minutes regenerate one HP and apply 12 HP per
  distinct sun/holy hazard as applicable. Coalesce duplicate vulnerability.
  Recompute reduced magery from raw maximum or set genuine zero capacity.
  Clamp without refill and keep free actions independently eligible.
- Deliver [CHAR-019](../../design/systems/CHAR/CHAR-019.md#acceptance-criteria)
  now. Keep birth race, portrait and gender, active condition and actual
  form distinct. Supply validated vampire, werewolf and wereboar appearance
  and grant definitions. Connect source changes to real traits, abilities,
  defenses, form-sensitive movement/combat and character presentation.
  Check the existing [FACT contract](../../../main_project/scripts/fact/STANDING.md)
  for ordinary versus vampire membership context and change notification.
  Respect each consumer's approved identity layer.
  Inherit birth traits unless explicitly overridden. Reject incompatible
  second conditions unchanged. Compatible mod combinations require
  deterministic precedence and one effective form. Reversion removes
  form-only grants. Cure removes that condition's contributions while
  preserving learned and other-source access. Prove this through the
  production transition with controlled admission pending IMP-048.

## Deliver all nine dedicated MAGIC-030 artifacts

Follow the [individual rules and costs](../../design/systems/MAGIC/MAGIC-030.md#ring-of-namira).
Bind stable definitions to real constructible items, eligible targets,
trigger phases, checked commitments, feedback and native lifetimes.
Special costs replace standard activation costs. Ordinary physical wear
remains separate. Pin a positive and an adverse result for each power.
Never grant artifacts to every new game or put them in ordinary random loot.

| Artifact | Required observable result |
| --- | --- |
| Ring of Namira | After a qualifying hit on a surviving wearer, select one eligible equipped copy deterministically. Retaliation costs its calculated amount. Use zero for the six excluded teams, floor(D0/2) for Daedra, double D0 for Undead and D0 otherwise. Route through protection and death without repeating attack phases or default chaining. |
| Oghma Infinium | Atomically consume one book and enqueue a durable 30-point [CHAR-015](../../design/systems/CHAR/CHAR-015.md) reward. Extend `char/level_rewards.gd` and the real allocation UI. Preserve claim order, safe entry, caps, remainder confirmation and any permitted deferral. Grant no level or ordinary HP. Failed presentation preserves entitlement. |
| Mace of Molag Bal | On positive D0 resolve the applicable save once. Preflight both actors. Accepted transfer costs D0 and drains up to D0 magicka if any, otherwise 1–6 Strength. Accumulate only actual supported loss with explicit temporary over-cap rules. Expire wielder benefits 12 game minutes after the last successful transfer. Keep victim drain. |
| Masque of Clavicus | Supply trunc(live Personality/5) through the existing MAGIC `reaction_group` hook in `fact/standing.gd`. Prove a supported group changes in Talk, updates and reverts without permanent standing changes. |
| Mehrunes' Razor | For an eligible positive-D0 strike resolve the applicable save. Charge captured current victim HP for an accepted lethal attempt. Respect protection, quest rules, prevention and death settlement. No charge on resistance, no refund on later prevention. Resolve remaining physical work once. |
| Sanguine Rose | Require a non-allied enemy strictly within 12 reference units, including through walls. Prepare safe full-shape placement before paying 100 condition for one allied Daedroth. |
| Skull of Corruption | Same eligibility, placement and cost. Copy the nearest eligible enemy's type with stable ties. Generate a fresh ally and stats once. Never clone unique identity, possessions or quest state. |
| Wabbajack | Once per eligible encounter on positive D0, uniformly select a different monster from the approved 17-entry pool. Retain the choice and validate form and placement. Preserve encounter identity, custody, attribution, quest protection and absolute HP deficit. Settle any lethal result and Dp once. No default extra save, cost or reversion. |
| Azura's Star | Integrate equipped automatic capture with `magic/soul_trap.gd`, `item/magic_utility.gd` and [one-soul death arbitration](../MAGIC_OBJECT_UTILITY_CONTRACT.md#soul-claims-and-death-ordering). Document stable order against marks. Prefer an empty carried Star within the marking caster's accessible containers. Used releases only its stored soul, leaves a reusable empty Star and reports empty use. No extra cost, creature or reward. |

Rose and Skull allies participate in real combat with truthful attribution.
Allow repeated paid uses. Retain allies after item loss and across loads
in that gameplay location. End them on caster departure without following,
ordinary loot, capturable souls or kill rewards. Use actual NPC profiles,
teams, AI, collision, LOC scope, death cleanup and SAVE. Resolve missing
in-scope bindings. Never silently shrink a pool, substitute a monster,
charge for failed preparation or call a placeholder a working actor.

## Finish constructed items, consumables and summoned possessions

- Follow [special loot](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries),
  `item/construction_owner.gd`, `data/alchemy.gd` and the real ITEM-004
  constructors. Complete explicit and random compatible selections for
  magic items, potions, recipes, ingredients and filled traps. Preserve
  quantity, weights, exclusions, price, identity, ordered powers, condition,
  soul, bottle contents, potency and knowledge through custody and restore.
  Leave grants, equipping, activation and consumption to their owners.
- Preserve [G and Inventory](../evidence/PH-27-QUICK-USE-2026-12-21.md#binding-commitment-and-release).
  **Unidentified magic items and potions remain usable by default.**
  Keep true names and hidden details private and retain the stricter mod
  option. Use actual selected carried units. Revalidate at commitment.
  Extend `magic/potion_use.gd` and `magic/conditions.gd` under ITEM-017.
  Apply the retained bottle payload with its independent origin permissions
  or one explicitly mapped drug dose with its own exposure, timing and
  eligibility. Consume one on valid no-benefit outcomes including immunity
  or redundancy. Preserve the unit on blocked or technically invalid use.
  Resume only outstanding phases on partial failure. No template offsets,
  implicit addiction, ordinary practice or recast history. Read known recipe
  instructions via the real reader. Keep reusable possession-based access
  without brewing or permanent learning.
- Reconcile [created possessions](../MAGIC_OBJECT_UTILITY_CONTRACT.md#created-possessions-and-expiry)
  with [ITEM-024](../../design/systems/ITEM/ITEM-024.md#deadline-and-eligibility).
  In `item/magic_utility.gd` follow create, next_due and expire through
  collections, equipment, service and quest guards, `item/ammunition.gd`,
  `item/outdoor_drops.gd` and `item/magic_utility_native.gd`. Enforce the
  original absolute game deadline at query, commitment and before exposing
  unloaded custody. At equality the item is unusable even pending cleanup.
  Default deny voluntary drop, stash, gift and sale. Permitted transfers,
  splits and compatible merges preserve provenance and deadline. Keep
  ordinary outdoor pile expiry independent.
- Retire the exact possession once. Clear all occupied slots and dependent
  powers coherently, interrupt applicable unfinished attacks, preserve
  committed outcomes and nonrecoverable released arrows. Respect protected
  custody and resume failed cleanup without restoring eligibility.
  Ordinary expiry produces no Breaks payload or repairable remnant.
  Respect item knowledge when showing remaining time. Issue one removal
  notice per completed player-carried or equipped expiry.

## Shared state and scope boundaries

Follow [state lifetime](../STATE_LIFETIME_POLICY.md). DATA publishes stable
definitions. ITEM owns identity, custody, condition and units. MAGIC owns
admission, power state and effects. CHAR owns grants, pools and rewards.
Use COMBAT, NPC, FACT, QUEST, TIME, CORE and SAVE at their actual boundaries.
Keep queries detached and side-effect free. Advance every due event in
order during ordinary play, rest, loiter and travel to the actual stop.
Respect each approved clock. Pause, loading and time outside the game
add no ticks. Preserve assigned outcomes across retries.
Document purpose, consumers, release and capture for each new fact. Release
acknowledged work. No cumulative histories.

Validate complete current owner links before native publication. Persist
only current facts and supported unfinished work. Gate unsafe capture
until settled. Restore without new activations, charges, rolls, rewards,
wear or notices. Reject stale callbacks. Keep [timer conversion](../SAVE_PREFLIGHT_CONTRACT.md#active-effect-clocks)
separate and preserve fresh-session RNG policy. No migrations.

Respect [later integrations](../evidence/IMP-058-DELIVERY-2026-12-28.md#integration-boundaries-and-freshness).
Leave wider progression/rest to IMP-039, paid services to IMP-046,
spell/potion authoring, enchanting capacity and additional COMBAT-011
work to [IMP-047](../tasks/IMP-047.md), curse acquisition, feeding, clan
and mixed mobile-28 infection mechanics to [IMP-048](../tasks/IMP-048.md)
and wider utility, Recall and dispelling to IMP-064. No artifact quest
distribution, civilian combat, new starting gifts or PH reopening.
If an essential provider truly needs an unapproved mechanic, identify
the exact gap, keep that path safely unavailable and ask with options.
Continue independent work and report any unmet criterion.

## Focused proof in the connected game

Use [matched cost checks](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Before editing compare indexed source changes and due deadlines with
repeated scans. Measure relevant existing selectors below before and
after, serially with the same full adapters, isolated fresh caches, 32
zero seed bytes, opening clock, actions and standard capture. Record
fixture, roots, behavior, timing, peak gaps, scans, allocations and
retained counts. Separate first use, idle, one hit, due work, cleanup
and load. Compare small and representative larger active sets separately
including additional powers or allies. Fix avoidable regressions.
For shipped DATA changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta against [75 domains, 97 resources and 41,174 records](../evidence/IMP-058-DELIVERY-2026-12-28.md#closing-mod-support-review)
and repeat after corrections.

Select only affected DEV-014 stages from the repo root in PowerShell 7.
Extend maintained cases where coverage is missing. Smoke-test setup,
the smallest owner cases and failures first. Batch fixes before repeating
affected real routes.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus quick-smoke
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-powers
& ./main_project/tools/verify_magic_resource.ps1 -Mode headless -Stage transfer
& ./main_project/tools/verify_magic_conditions.ps1 -Mode headless -Stage calendar
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage items
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage souls
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage native
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus quick-play
& ./main_project/tools/verify_magic_utility.ps1 -Mode rendered -Stage seven-book
```

- For [each enabled family](../tasks/IMP-034.md#acceptance) pin success,
  rejection and end/removal, expected state and draw/time inputs. Include
  stale identity, partial failure, duplicate callback, exact retry and
  release. Reuse unchanged evidence with explicit limits.
- **No full PH walkthrough.** Start outside, in the relevant room, beside
  the enemy or near the due instant. Use disposable storage and installed
  fixtures for rare sources. Label controlled grants, poses, rolls and
  clock setup. End setup authority before real input. Do not add test-only
  gameplay branches or count recording doubles as integration. Extend
  [enchanted inventory](../../../main_project/tests/enchanted_inventory_cases.gd),
  [quick use](../../../main_project/tests/quick_use_cases.gd) and
  [object cases](../../../main_project/tests/magic_object_cases.gd).
  Injected D0 isolates ordering. Also prove an actual attack through
  hit generation, settlement and observable results.
- Use the [accepted New Game opening](../evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance).
  Extend the [created route](../evidence/IMP-058-DELIVERY-2026-12-28.md#playable-route)
  using [effect gear](../../../main_project/tests/effect_gear.gd) and
  [created entry](../../../main_project/tests/created_entry_cases.gd).
  Run `profile_launch.ps1` under `main_project/tools/` with
  `-Mode headless -Stage created-outside`. Pass its exact absolute writer
  root as `$outside` to `-Mode headless -Stage created-travel -TitleSeed $outside`.
  Exercise Inventory, G, F and H and compare active and expired sources
  around actual Fast Travel to Burgley. Include an interrupted wait.
- Extend the separate-process `native` reader for relevant active,
  suppressed, queued and equipped states, a transformed actor or ally,
  stored soul and imminent deadline. Compare the next deterministic
  result with uninterrupted play. Test changed required content, invalid
  links, repaired retry on the preserved generation, outgoing session
  safety and applicable CORE recovery. Distinguish optional art loss.
- Run independent rendered checks. Compare settled stock Inventory,
  active effects, allocation, character sheet and changed feedback against
  equivalent DFU references and measurements at comparable scale. Check
  input, focus, localization, concealment, clipping, cues, timing and
  dismissal separately. Repair discrepancies. Record intentional differences,
  unverified details and a short human route with exact item setup.

## Finish with a mod support review

After integration perform [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Use disposable installed folder, dependent ZIP and loose overrides through
real discovery, precedence, atomic publication, content lock, play, SAVE
and restore. Update [authoring guidance](../../../main_project/content/magic/README.md)
and affected owner contracts.

- Demonstrate reordered or added powers, changed cost or clock, a modified
  artifact, compatible grants, condition or dose policy, strict identification
  and permitted temporary-item transfer. Follow winners to gameplay,
  translated feedback, expiry and reload. Check stable identity after
  relabeling and supported additions without hardcoded counts.
- Reject invalid references, incompatible forms, impossible targeting,
  unsafe arithmetic, recursive breaks and ambiguous lifetimes. Attribute
  a bad field to its actual provider when a later mod edits another field.
  Preserve prior publication, user saves and valid patches. Prove repair
  and clean retry. Fix in-scope findings and repeat affected checks.

Report findings, repairs and limits. Update IMP-034, linked contracts,
progress and indexes. Run `& ./tools/validate_documentation_indexes.ps1`
and inspect changes. Record files, commands, versions, exact roots, costs,
direct versus controlled evidence, [reuse and invalidation](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and open joint checks. Track `main_project/tests/.runs/<harness>-<mode>-<id>`
and `main_project/tests/.checks/ph-crossing-<mode>-<id>` from creation.
Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive current-task outputs. Preserve unique evidence.

Leave changes uncommitted for user review. No automatic IMP-034 or M3
acceptance. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release export builds and qualification are **deferred, awaiting
explicit user instruction and authorization**.
