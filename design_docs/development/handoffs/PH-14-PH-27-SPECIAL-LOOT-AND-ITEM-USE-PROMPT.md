# PH-14 / PH-27 — Finish special loot generation and item use

Work in `C:\Godot\Projects\Daggerfall_GD`, Windows, Godot **4.7.2**.
**Implement the seven missing loot families through ordinary Explore
Privateer's Hold. Finish their player actions, verify them, then do a mod
support review, repair findings and retest.** Deliver the working changes
and evidence in this assignment. Continue through the sections below
without waiting for separate approval after each family.

A player should be able to find a real book in treasure, read it, take a
potion from a corpse, use one dose, discover a place from a map, identify
and use enchanted gear, then leave, save, load and return with the right
possessions, knowledge and remaining resources. Prove rare cases with
controlled draws through the same owners. Keep ordinary drop rates intact.

## Scope and authority

* Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI
  fidelity, read-only sources, performance, verification and user-controlled
  Git. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared against `05f4117` on 2026-12-20. Recheck HEAD, local edits and
  production callers. Use disposable storage and preserve user saves.
* Start with [IMP-021](../tasks/IMP-021.md), [PH-14](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery),
  [PH-27](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#additional-scope-choices-to-review)
  and [the deferred categories](../../../main_project/content/items/LOOT_PROVENANCE.md#eligible-pools-and-state).
  The previous ordinary-loot assignment deliberately deferred these items.
  This assignment includes their missing templates, providers, gameplay,
  UI, native persistence and mod bindings. Use ordinary definitions and
  reusable owner interfaces without PH-specific gameplay branches.
* Read the relevant portions of [IMP-018](../tasks/IMP-018.md),
  [IMP-034](../tasks/IMP-034.md), [IMP-064](../tasks/IMP-064.md),
  [IMP-047](../tasks/IMP-047.md) and [IMP-026](../tasks/IMP-026.md).
  Apply [approved decisions](../../design/GAMEPLAY_DECISIONS.md),
  PROJECT-DATA-D01 and [GAD-01–12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  at the affected joins. Preserve accepted delivery scopes. Later parent
  tasks remain open. Check actual prerequisites, especially MAGIC effects,
  readable editions, discovery, equipment powers and item actions.
* Implement the bounded providers needed here. Leave shops, services,
  artifact and quest rewards, new enemy types, weapon poison coatings,
  player enchanting, potion mixing stations, unrelated lights/refuelling,
  full travel maps and campaign systems for their own tasks. Provide real
  recipe and ingredient identities usable later by alchemy. No new crafting
  station in the dungeon. If a genuine dependency or decision blocks an
  item, identify it precisely, continue independent work and report the
  remaining gap. A partial pool must never be reported as finished.

## 1. Account for the sources before enabling drops

Take the section 5 baseline first. Trace the [ordinary assignment](../LOOT_ASSIGNMENT_CONTRACT.md),
[population](../DUNGEON_POPULATION_CONTRACT.md), [treasure](../DUNGEON_TREASURE_CONTRACT.md)
and [corpse](../CORPSE_PREPARATION_CONTRACT.md) paths. Compare the **resolved**
stock records with the pinned DFU 1.1.1 source under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.

* Check `Game/Items/LootTables.cs`, `Internal/DaggerfallLoot.cs`,
  `Game/Entities/EnemyEntity.cs`, `Game/Items/ItemBuilder.cs`,
  `Game/Items/ItemHelper.cs` and `Game/Items/ItemEnums.cs`. Produce a compact
  source-to-runtime table of eligible entries, stage odds, required providers,
  initial condition, identification, quantity, value and intentional differences.
  Preserve the first 47 extracted records in
  [loot.json](../../../main_project/content/items/loot.json) as the reference.
  Update the live profiles. Document provenance, licensing and corrections.
  Keep classic books, art, MAGIC.DEF and SPELLS.STD external.
* Cover all eight Human Stronghold N piles and all applicable enemy keys
  in [the source table](../../../main_project/content/items/LOOT_PROVENANCE.md#ordinary-loot-in-privateers-hold--2026-12-20),
  including alternate selection and rest spawns. After the matrix, N adds
  independent map/potion/recipe chances of 2%/4%/2%. Keyed enemies use
  their own mobile’s map chance plus 3%/2% potion/recipe. Thief and Rogue
  share O, Nightblade and Orc Shaman share U. Their map chances differ
  within each pair. Never apply dungeon O supplements to an O enemy.
  Preserve no-key creatures, existing gear, ammo, coins and player-body rules.
* Keep [ITEM-020](../../design/systems/ITEM/ITEM-020.md), RULE-003/026 and
  the existing draw order. Gold → WP → AM → C1/C2/C3/P1/P2/M1/M2 → MI →
  CL → BK → RL → supplemental stages. Only gold quantity and C1/C2/P1/P2
  chances scale with baseline level. Truncate and cap the tested percent,
  halve the raw chance after success, stop at zero without drawing.
  Preserve existing count profiles and ordered authored additions.
  Settle all selections before construction. Inspection, death, retries
  and load must never reroll. New legitimate draws can change later seeded
  results. Explain differences against a separate deterministic expectation.

## 2. Build real possessions and shared Use routing

Under `main_project/scripts/`, start with `data/loot.gd` (seven
`pending.*` kinds), `data/item_construction.gd`, `data/enemy_archetypes.gd`,
`data/dungeon_treasure.gd`, `rule/loot_formulas.gd` and
`item/loot_assignment.gd` (`required_templates`, `_resolve`, `_pick`,
`_advance`, `diagnose`). Follow grant authority through WORLD and NPC.
Replace pending-only behavior with validated, finite, explicitly selected
pools and real [ITEM-004](../../design/systems/ITEM/ITEM-004.md) constructors.
Keep the missing-provider failure case testable. Validate complete results
before additive publication. Retain assigned results only for outstanding
recovery. No substituted rewards, free grants, partial publication or
hidden capacity filtering.

Follow [construction](../ITEM_CONSTRUCTION_CONTRACT.md), [collections](../ITEM_COLLECTIONS_CONTRACT.md),
ITEM-005–008 and [ITEM-019](../../design/systems/ITEM/ITEM-019.md).
Separate actual contents from knowledge. Check payload, potency, resources
and knowledge when stacking. Follow ITEM-006 when splitting. Preserve the
selected unit across transfer and use. Check weight, filters, art, names,
Info, actions and drop/reopening. Exercise the [real Identify path](../MAGIC_OBJECT_UTILITY_CONTRACT.md).
Disclose only authorized properties, including through icons, sorting,
tooltips, failure strings and diagnostics exposed to the player.

Generalize the existing physical spellbook path from
`ui/inventory_view.gd` → `session/session_shell.gd::use_inventory_item` →
`item/construction_owner.gd::resolve_use`. Follow [ITEM-002](../../design/systems/ITEM/ITEM-002.md)
and [ITEM-015](../../design/systems/ITEM/ITEM-015.md). One checked item
action owns access, quest interception, explicit default or choice, pending
state and result. Only an explicitly inapplicable handler permits the next
declared behavior. No accidental style cycling or double-firing magical
powers. Prevent reentrant callbacks from opening a second picker or
applying another dose. Honor partial commitments on recovery. Revalidate
the actor, unit, custody, revision, source lease and target after yielding.
Honor stay/close/yield behavior and restore the
originating mode, focus and scroll. Preserve [spellbook recovery](../evidence/PH-27-PHYSICAL-SPELLBOOK-FOLLOWUP-2026-12-13.md).

## 3. Finish each family end to end

Implement in dependency order. Wire the owner, UI and persistence for each
family, run its small checks, then enable the stock pool. Shared definitions
must be reusable by future dungeons, alchemy, services and mods.

1. **Ingredients.** Preserve the seven distinct creature, plant and
   miscellaneous groups and exact eligible identities. Check enum gaps,
   stack quantities, weight and ingredient filter. Expose resolvable
   ingredients to recipes. Do not invent eating, healing or crafting
   effects for inert objects.
2. **Religious items.** Compare all 13 candidates, including the skipped
   index in the source range. Respect actual capabilities. The Holy Candle
   (269) exercises [ITEM-018](../../design/systems/ITEM/ITEM-018.md).
   Light/douse one carried unit with visible illumination and no occupied
   hand. Switch, transfer, submerge, exhaust and restore correctly. Preserve
   fractional fuel at one unit per 20 active unpaused seconds. Keep fuel
   separate from durability and enchantment resources.
3. **Books.** Resolve actual eligible works, covers, price and content.
   Implement [ITEM-016](../../design/systems/ITEM/ITEM-016.md),
   [DATA-018](../../design/systems/DATA/DATA-018.md) and
   [UI-014](../../design/systems/UI/UI-014.md). Read with authorized access
   including an accessible remote copy, without taking or consuming it.
   Support full-edition locale fallback, images and page navigation.
   Reopen another copy at the character’s remembered passage, with a
   beginning-and-notice fallback for incompatible anchors. Missing content
   must fail honestly. No implicit time charge, skill or spell grant.
4. **Discovery maps.** Use the correct map identity (287, including source
   aliases). Deliberate Use requests one uniform eligible current-region
   location without an exact mark using [WORLD-014](../../design/systems/WORLD/WORLD-014.md).
   Honor hidden sites and retain the selected target across technical retry.
   Coordinate the durable mark, visible location name and map availability,
   one [notebook entry](../../design/systems/UI/UI-016.md) the player can
   revisit, and one consumed unit. Acquisition and inspection cannot reveal
   or consume. Known fixed target, exhausted pool or failed validation keeps
   the map. Retry only unfinished delivery if a later consumer fails.
   No implicit travel, quest credit or automap disclosure.
5. **Recipe papers.** Check MiscItems index 4 (278) and the 20 classic
   keys in `Game/MagicAndEffects/PotionRecipe.cs`. Resolve real instructions,
   exact ingredient identities and multiplicities. Provide Info and explicit
   Read per [ITEM-017](../../design/systems/ITEM/ITEM-017.md). Expose the
   possessed recipe to [MAGIC-013](../../design/systems/MAGIC/MAGIC-013.md)
   while accessible. Never consume, brew, grant supplies or permanently
   teach on read.
6. **Potions.** Compare the registered bottle pool with the classic paper
   pool using `Game/MagicAndEffects/EntityEffectBroker.cs` and actual effect
   recipes. Declare both pools explicitly. Store ordered contents, settings,
   versions and potency policy on construction. [MAGIC-014](../../design/systems/MAGIC/MAGIC-014.md)
   governs drinking. Share one checked operation across Inventory and any
   quick-use caller. A living player can deliberately drink an unidentified
   carried dose. Capture drinker level at use where declared. Honor immediate
   timing, silence/paralysis allowances, hard immunity and potion-specific
   defenses. No spellbook, magicka, practice or recast changes by default.
   Consume exactly one even if already healed or immune. Preserve it on
   technical rejection. Prove immediate and lasting effects with real owners.
7. **Regular magic items.** Reconcile the [published inputs](../../../main_project/scripts/data/ITEM_SPELL_INPUTS.md)
   and [source policy](../../../main_project/content/items/PROVENANCE.md)
   with DFU’s `Assets/Resources/MagicItemTemplates.txt`. Account for all
   59 rows, including 36 regular and 23 excluded artifacts. Use the existing
   `item-spell.inputs` registry. Treat packaged templates as comparison
   evidence. Check groups 0/1/2, both clothing weights and all eligible
   bases (weapons excluding arrows, armor, clothing, gems, jewelry and
   religious items). Keep the applicable player appearance,
   styles, material, paper doll and direct loot Equip behavior. Preserve
   resolved powers and separate physical, charge and cost rules. No free
   triggers on creation, inspection or load.

   Implement the eligible Cast When Used, Held and Strikes powers, absorption,
   skill and vampiric effects through [MAGIC-016](../../design/systems/MAGIC/MAGIC-016.md),
   [COMBAT-011](../../design/systems/COMBAT/COMBAT-011.md),
   [equipment power participants](../ITEM_PROTECTION_POWERS_CONTRACT.md)
   and [condition](../ITEM_CONDITION_CONTRACT.md). Respect silence for
   deliberate activation, group order, target selection, original source,
   suppression and break cleanup. Selection/cancel is free. Stock Used
   and Strikes spend ten condition points per committed power, even on a
   later miss or resistance. Preserve strike order and test breakage both before
   and during a paid strike. Do not charge a replacement weapon. Remove only
   source-bound effects on unequip or break. Preserve independently released
   effects. Include actual NPC and player contexts where eligible.

Trace DFU’s `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`,
`Game/UserInterfaceWindows/DaggerfallBookReaderWindow.cs`,
`Game/UserInterfaceWindows/DaggerfallUseMagicItemWindow.cs` and
`Game/UserInterfaceWindows/DaggerfallQuestJournalWindow.cs`. Follow
`Game/LocalizedBook.cs`, `Game/Items/DaggerfallUnityItem.cs` and
`Game/MagicAndEffects/EntityEffectManager.cs`. Check classic controls,
`BOOK00I0.IMG`, localized text, map messages and cues. Approved rules take
precedence over DFU’s transfer-time map reading, failed map consumption
and refused recipe Use. Compare focused stock Godot renders with corresponding
DFU states using available screenshots and source measurements. Verify
navigation, focus, Back, clipping, pauses, cue timing and dismissal separately.

## 4. Check the whole life of an item

Follow [state lifetime](../STATE_LIFETIME_POLICY.md),
[native ownership](../SAVE_NATIVE_OWNER_CONTRACT.md), [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md)
and [PH-21](../evidence/PH-21-CROSSING.md). Audit every ordinary-only gate
between live inventory, NPC death, corpse and pile custody, direct equip,
combat, drops, saved state and reset. In particular inspect
`item/construction_owner.gd::ordinary_encounter_record`,
`item/magic_utility.gd`, `item/visit_custody.gd::disposition`,
`item/equipment.gd`, `world/local_session.gd` and
`session/native_local_provider.gd`. Validate exact supported special states
through their owners. Keep quest, binding and unsupported-state protections.

**An untouched enchanted drop must not strand the player outside PH.**
Retain dormant contents after departure. Test failed return and successful
reset with unclaimed loot, a partially spent carried item and a mixed
dropped pile. Retire or retain each unit under its policy. No duplicated
IDs, recycled resources, repeated discoveries, stale contributions or
silent loss. Capture settled facts on both sides. Explain and block
unsupported in-flight saves. Retain only outstanding delivery work until
its consumers finish. Preflight incompatible editions, definitions and
effect references. Report save compatibility explicitly.

## 5. Measure and verify in small stages

Use [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Before changing shared dispatch or publication, compare extending typed
providers with adding a separate resolver. Choose one source of truth.
Account for startup validation, per-spawn grants, first reader open,
inventory refresh, active light/effects and reset. Index validated pools,
avoid repeated registry copies and book decoding on hover, and measure
idle versus active work. Vary one relevant quantity such as added mod books
at fixed visible inventory. Check the selected work and effect stay correct.

* Before editing, capture a matched entry/assignment control with
  `& ./main_project/tools/review_loot_assignment.ps1 -Headless -Samples`.
  [Earlier evidence](../evidence/PH-LOOT-SAMPLES-2026-12-20.md#matched-headless-cost)
  in `main_project/tests/.runs/loot-assignment-e9b7e37baee6422696b263b5c5dca84e`
  predates later changes. Record current roots, build, cache, seed, 60 FPS
  cap and observer settings. Compare total, peak and per-item cost for the
  same stock workload. Separate intended item count and RNG changes from
  overhead. Adapt stale fixture assumptions with independent expectations.
* For a short PH-21 control use
  `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus room`.
  [The prior room](../evidence/PH-21-CROSSING.md#geometry-and-population-initialization)
  in `main_project/tests/.checks/ph-crossing-headless-e163a67c91ee44729df72680708b3923`
  passed 828 checks with the fixed zero seed. Compare population and
  treasure cost and a successful return. Use the same mode and capture.
  These selectors have their own reports. Reconcile shipped DATA changes
  with `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
  before updating reviewed counts and repeat after corrections.

Add maintained, selectable checks under IMP-003/DEV-014. Smoke-test inputs
first. Use independent headless and rendered processes and fresh-process
readers. Batch compatible fixes. Keep real and controlled evidence distinct.

1. Test small owner cases for every family, including forced rare draws,
   repeat and zero chances, empty outcomes, missing references, invalid
   late additions, rejected publication, interruption and exact retry.
   Confirm diagnostics consume no live RNG. Account for each stock recipe,
   regular enchantment, ingredient group and eligible readable source.
2. Prove stock pile and actual enemy → corpse → Grab → Inventory paths,
   using recorded seeds. Supplement with deterministic fixtures. Exercise
   the real controls, cancellation, stale callbacks, hidden Info versus
   Identify, split stacks, depleted resources, resisted/no-benefit use,
   reader reopen, map exhaustion, trigger costs and source cleanup.
3. Cold-load collected, equipped, partly spent and active examples.
   Verify the PH-21 cases above. Repeat only invalidated coverage. Use
   `verify_magic_selection.ps1 -Mode headless -Stage item-use-opening`,
   `review_dungeon_treasure.ps1 -Mode headless -Focus retry` or
   `verify_ph_population.ps1 -Mode headless -Focus loot-equip` under
   `main_project/tools/` for the relevant neighboring behavior.
   [Previous gear checks](../evidence/PH-LOOT-REFUSALS-2026-12-20.md#focused-verification)
   cover ordinary equipment only. Preserve them and document reuse limits.

## 6. Finish with a mod support review, repairs and retests

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after the features work. Trace shipped → installed mod → loose override
through resolved DATA, actual generation, presentation, action, resource
commit and native restore. Check stable IDs, attribution, content locks,
source-matched corrections, ordered providers, omissions and atomic
rejection. Keep pools opt-in. Registering a new spell, recipe or item
must not silently change loot odds. Exercise additions and replacements.
Include an altered enemy supplement, item pool, readable edition, recipe/potion,
power cost or trigger, candle policy and map reveal rule. Show that mods
can opt out without introducing placeholder rewards. Check failure and
removal of required content without damaging a live session.

**Repair in-scope issues, add maintained regressions and repeat the affected
stock and mod checks.** Update contracts, mod examples, loot provenance,
PH review and task evidence. Report changed files, coverage by family,
source differences, exact commands and run identities, performance results,
mod findings and repairs, remaining gaps and a short playable review route.
[Clean only new task-owned inactive outputs](../RUN_ARTIFACT_CLEANUP.md).
Leave changes uncommitted. Parent, milestone and human acceptance stay open.
PH-25, comprehensive verification, broad sweeps and Windows exports remain
deferred, awaiting explicit user instruction and authorization.
