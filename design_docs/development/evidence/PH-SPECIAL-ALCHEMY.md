# PH special loot • ingredients, recipe papers and potions

Scope covers the [PH-14/PH-27 assignment](../handoffs/PH-14-PH-27-SPECIAL-LOOT-AND-ITEM-USE-PROMPT.md), [ITEM-017](../../design/systems/ITEM/ITEM-017.md), [MAGIC-013](../../design/systems/MAGIC/MAGIC-013.md) possessed paper access and [MAGIC-014](../../design/systems/MAGIC/MAGIC-014.md) immediate consumption. Player mixing, station UI, learned recipe collections and drugs remain with their parent tasks.

## Compared inputs

Read-only DFU 1.1.1 sources in `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts`, relative paths below. Profiles derive from the pinned item templates, item enums, effect constructors and English labels in `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`. The [DFU license](../../../main_project/content/items/DFU_LICENSE.txt) applies to those adapted defaults. The runtime uses the existing resolved `item-spell.inputs` records. No classic resources were copied.

* `Game/Items/ItemEnums.cs`, `ItemHelper.GetEnumArray`, `ItemBuilder.CreateRandomIngredient` and `LootTables.GenerateRandomLoot` give independent draws of one eligible object. [Seven explicit pools](../../../main_project/content/items/alchemy_loot.json) have 68 memberships across 59 distinct templates. C1/C2/P1/P2 follow source level scaling, C3/M1/M2 use the fixed chance. Ranges below include both endpoints. The nine shared plant IDs remain eligible under both separate draws.
* `ItemBuilder.CreateRandomPotion` uses the registered recipe keys. `EntityEffectBroker.IndexEffectRecipes` includes eligible PotionMaker effects. The PH paper path uses the 20 keys in `Game/MagicAndEffects/PotionRecipe.cs` and `MiscItems` index 4 (278). The actual bottle uses `UselessItems1` index 1 (083). The registered and classic sets match one for one. Each has its own opt-in list in classic key order. No new mod definition becomes loot by registration alone.
* I compared each `SetPotionProperties` constructor under `Game/MagicAndEffects/Effects`, converted ingredient enums to template IDs, sorted repeated IDs and recomputed each legacy key from seed 17, multiplying by 23 and adding the next ID in 32 bits. Stock uses one of each listed ingredient. Twenty keys yield eighteen primary effect definitions. `PotionRecipeKey` overrides bottle and paper value with the recipe price. Existing template weight and condition still apply. Texture column is a record in TEXTURE.205 with default 11.
* `EntityEffectManager.DrinkPotion` passes one shared recipe settings structure to the primary and each secondary. The [checked item definitions](../../../main_project/content/items/alchemy.json) retain each component's applicable settings independently. D means base duration 1 plus 1 per level. M gives magnitude, C gives chance. Every increment below applies once per level. Resistances use chance as power capped at 100%. Cures bypass the on-cast chance roll. Free Action uses duration and ignores the extra chance fields because the registered effect has no chance component.

| Pool | Count | Eligible template numbers |
| --- | ---: | --- |
| C1 | 15 | 33, 35, 38–45, 50, 51, 53, 54, 61 |
| C2 | 5 | 46–49, 52 |
| C3 | 3 | 34, 36, 37 |
| P1 | 15 | 8–20, 23, 25 |
| P2 | 19 | 8–13, 15–17, 21, 22, 24, 26–32 |
| M1 | 9 | 55–60, 62–64 |
| M2 | 2 | 76, 77 |

The additional templates 065–075 remain available as substances. Plain accessory gems supply recipe inputs 003, 005, 006 and 007. No gap in an enum introduces extra candidates. The [focused checks](../../../main_project/tests/dungeon_treasure_alchemy.gd) compare exact candidate arrays and independently recompute the paper keys. The direct read-only comparison also checked all 110 profiles, nine pools, 20 recipe identities and the 18 primary bindings. Source and output hashes are retained in `main_project/tests/.checks/alchemy-2601221/source-comparison.json`.

| Key | Label | Ingredient template numbers | Gold | Texture | Ordered MAGIC settings |
| ---: | --- | --- | ---: | ---: | --- |
| 221871 | Stamina | 027, 030, 059 | 25 | 11 | heal-fatigue M 5+4 |
| 239524 | Orc Strength | 059, 061, 071 | 50 | 13 | fortify-strength D M 1+14 |
| 4975678 | Healing | 016, 042, 062, 065 | 50 | 15 | heal-health M 5+9 |
| 5017404 | Water Walking | 020, 029, 059, 069 | 50 | 32 | water-walking D |
| 5188896 | Restore Power | 033, 054, 063, 073 | 75 | 12 | heal-magicka M 5+4 |
| 111516185 | Resist Fire | 007, 010, 032, 035, 064 | 75 | 34 | resist-fire D C 100+1 |
| 4826108 | Resist Frost | 005, 014, 022, 064 | 75 | 34 | resist-cold D C 100+1 |
| 216843 | Resist Shock | 016, 064, 068 | 75 | 34 | resist-shock D C 100+1 |
| 224588 | Cure Disease | 031, 056, 062 | 100 | 35 | cure-disease C 1+10 |
| 220192 | Slow Falling | 024, 026, 059 | 100 | 11 | slow-fall D |
| 240081 | Water Breathing | 060, 062, 076 | 100 | 32 | water-breathing D |
| 4937012 | Heal True | 014, 016, 037, 062 | 100 | 16 | heal-health M 5+19 |
| 228890 | Levitation | 039, 059, 063 | 125 | 11 | levitation D |
| 221117 | Resist Poison | 025, 043, 064 | 125 | 14 | resist-poison D C 5+19 |
| 4870452 | Free Action | 008, 028, 041, 064 | 125 | 14 | free-action D |
| 5361377 | Cure Poison | 047, 058, 064, 077 | 200 | 35 | cure-poison C 5+19 |
| 112080144 | Chameleon Form | 009, 011, 016, 060, 063 | 200 | 33 | chameleon-normal D |
| 4842851 | Shadow Form | 006, 021, 060, 063 | 200 | 33 | shadow-normal D |
| 4815872 | Invisibility | 003, 039, 060, 063 | 250 | 33 | invisibility-normal D |
| 2031019196 | Purification | 003, 031, 039, 049, 056, 060, 062, 063 | 500 | 35 | cure-disease C 1+10, heal-health M 5+19, invisibility-normal D |

## Current state and execution

* [DATA](../../../main_project/scripts/data/alchemy.gd) validates referenced templates, recipe ingredient counts, duplicate substance combinations, both directions of each paper/bottle pair, matching [MAGIC recipe index](../../../main_project/content/magic/potion_recipes.json) and [effect providers](../../../main_project/content/magic/potion_providers.json). The resolved profile ID remains stable after a mod changes instructions. Legacy numbers are source evidence only.
* ITEM keeps stack substance identity, a physical paper's recipe key, or the homogeneous bottle's recipe, version, exact canonical ordered settings, provider versions, defense flags and potency, plus identification. Independent presentation labels do not enter the dose. Split preserves contents and knowledge. `Alchemy.possessed_recipe` checks actual current custody, access, exact revision and recipient. A retained result cannot authorize another selection. Reading grants no durable entitlement.
* Inventory and quick-use callers submit the current carried selection to `core.items.use_item`. [MAGIC](../../../main_project/scripts/magic/potion_use.gd) admits a living actor, reads the saved dose and captures either drinker level or a fixed positive potency once. No learned spell, casting restrictions, wind-up, debit, recast or practice call is used. Self delivery runs through the existing health receiver, condition owner, CHAR and timed-effect owner. Ordinary no-benefit results still expend one. Default on-cast chance, effect save, absorption, reflection and spell resistance each opt out individually. Applicable hard immunity remains in the receiver before those branches. Enabling an interception path does not override the counter owner's ordinary self-target and zero-refund restrictions.
* One interrupted drink keeps the exact session, actor, container, typed item ID and revision with the receiver's current delivery ticket and component cursor. Capture and a competing unit are blocked. Resumption completes only outstanding work. ITEM removes one unit synchronously after acceptance, then the transient request is released. Session retirement releases incomplete work. A settled native save keeps remaining stock and active timed contributions until expiry or removal. A potion contribution preserves the captured origin, component index, source identity, level, power and original expiry. Restore checks the required current content and supported component identity. No old-form migration or replay is introduced.
* DFU `DaggerfallInventoryWindow`, `DaggerfallUnityItemMCP`, `ItemHelper.GetPotionRecipeTokens` and local TEXT.RSC 1008 guide the paper title/weight, follow-up ingredients and known bottle total worth and weight. Explicit Read replaces DFU's refusal. The approved unknown state masks the name, distinctive price and art. Deliberate drinking requires no identification. `EntityEffectManager.PlayCastSound` calls the unsigned sound-ID overload in `DaggerfallAudioSource`. Classic ID 349 belongs to successful post-commit playback. The same ordinal would select thunder.

## Mod author example

Patch the complete `special` field under `item.construction:profiles` with the `data.item-construction-v1` capability. For example, retain the other fields from the resolved Healing paper and set `ingredients` to `{"dfu-item-016":2,"dfu-item-042":1,"dfu-item-062":1,"dfu-item-065":1}`. The stock key remains `recipe-4975678`. Set a bottle's `potency` to `2` for fixed power or `"drinker-level"` for current-level scaling. A later loose patch replacing that whole field wins. Translated label dictionaries include `en` fallback. Ingredient names use resolved template names.

A new paired paper and potion need mutual links, a matching MAGIC recipe entry and primary effect's explicit `recipes` membership, and supported effects with `services.potions`, self target, magic element and matching component versions. Add the desired IDs to the corresponding loot pools separately. Omitting a new pair from those pools leaves existing draws unchanged. No unsupported provider or format is accepted as a consumable no-op.

## Focused verification

Godot 4.7.2 stable official ed1daf0bf, Windows, 60 FPS cap, fixed 32 zero bytes, controlled course clock and production PH survey-lock placement. Each command creates isolated settings and mod storage, captures the executable and source hashes, and uses the existing Explore PH lifecycle. An installed package replaces only the pile's assignment to guarantee samples. This course makes no inference about stock frequencies. The test validates all 20 published bottle definitions, every component at level one and all seven arrays without changing live RNG. Three bottles of Healing, a Resist Poison bottle, Purification, two Twigs and one paper pass through pile 218. The MOD/loose writer variant uses the two-berry paper and a level-three ward overriding a package level of two.

The mod review found ambiguous recipe aliases, attribution to a referring item when its referenced provider was changed, and possible publication of a dose that would always overflow. Validation now compares normalized substance counts and resolves the field that changed a provider, variant, settings or model. Static numeric checks use the effect owner's supported duration and resource domains, with another check at actual use. The first fixed-potency writer exposed a mixed String/number comparison in GDScript. A typed policy check corrected it in publication, intake and restore. The review also removed per-hover ingredient expansion, protected the bottle's hidden worth, corrected filters and blocked forged native power or spell origin for an existing dose.

### Final headless writer and cold reader

`& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus alchemy-writer` passed **174 writer and 27 separate-process reader checks** under `main_project/tests/.runs/dungeon-treasure-headless-8b9db5e375bf4202a58da608d4fd4f5a`. Both processes exited zero. The wrapper confirmed all required game and course inputs stayed stable. The engine emitted the known sandbox root-certificate-store warning. This run supersedes the early headless development observations below.

* The actual filter showed the extra plain Diamond. A detached copy tested unknown versus identified gem eligibility. A split preserved both doses' complete state. Detached knowledge and potency changes produced distinct compatibility keys. The classic icon reader returned the same record 11 and texture for unknown Healing and Resist Poison, then record 15 for known Healing.
* Full-health Healing still spent one despite a reentrant request. A controlled outstanding Identify selection blocked a drink without spending, and the real eligibility rule blocked Identify while the ward receiver awaited retry. That controlled conflict test made no magicka charge. The ward remained available through the fault and only its outstanding delivery resumed. The normal activation submitted sound ID 349 after acceptance while Inventory was paused.
* This writer's disposable mod also added registered paralysis and silence after Stamina and paralysis after Free Action. No such additional components ship. Both zero-chance secondaries applied through the ordinary potion chance bypass. While both real restrictions were active, Purification delivered cure, heal and invisibility in order. The shared ITEM call accepted Free Action, which suppressed paralysis and protected against the following component. One dose was consumed. Magicka and recast state were unchanged.
* The reader restored exact active contributions, suppression, silence, both single unspent doses, the original world, corpse, NPC and ITEM snapshots and no spent bottles or unfinished work. Native preflight rejected a dose relabeled as a spell or given a different power. The protected-component check exercises the Free Action gate. The parallel racial and career hard-immunity branch was inspected in the receiver but not separately forced on a different character.

### Earlier development runs

The initial commands used the following runner from the repository root.

```powershell
& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus alchemy-writer
& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus alchemy-reader -SourceRun main_project/tests/.runs/dungeon-treasure-headless-3e46f3ef6b214eb8a402ccc0a9108c78
```

Roots below are under `main_project/tests/.runs/dungeon-treasure-headless-`. The separate process results and the wrapper checks are distinct.

| Suffix | Result |
| --- | --- |
| `b8720821bc5741d7a2a1884e43eadba7` | Initial `-Focus alchemy` wrapper failed after 112 reported checks. The original runner did not preserve the child exit code. Excluded. |
| `619f6a85bfb6464ba45aa83895d9e14e` | Second `-Focus alchemy` reached 142 assertions with exit 0. Shared loot validation changed during execution. Excluded. |
| `e3494cf3a1b24457bf30f543838cc457` | Writer preparation rejected fixed potency because of the String/number defect. Exit 1, repaired. |
| `3e46f3ef6b214eb8a402ccc0a9108c78` | Writer process reported 156 passing checks, exit 0. Includes package/loose precedence, direct Grab, actual split, no-benefit consumption, reentry, stale callbacks, post-commit playback during pause, ward interruption and recovery, current-state tampering guards, Purification order, no magicka or casting history change and native save. |
| `51a2526b96704a5999af667f0031a66e` | Cold reader process reported 26 passing checks, exit 0. Exact saved item, world, NPC, corpse and active effects, both unspent single doses, both spent bottles absent and no pending drink. |

Both early save **wrappers** flagged unrelated fixture edits after the processes exited. The reader's `input-comparison.json` compares all 1,171 pinned inputs at writer start, reader start and reader completion. Changes were confined to `tests/readable_cases.gd`, `tests/reading_inventory_cases.gd` and `tests/ph_loot_samples.gd`. None belongs to this course's transitive fixture dependencies. The focused wrapper now pins its transitive fixture set, including loaded JSON and project inputs, while retaining all script hashes for diagnosis. It still checks all game and content files. No failed wrapper is claimed as a completed wrapper pass.

All seven exact inactive run roots retained reports, logs, source identities and entry-hash-verified ZIPs containing 84 recoverable inputs. Cleanup removed 94 disposable files, including shader caches. Retention in the seven roots totals 3,550,345 logical bytes. Cleanup records are in each `direct-compaction.json`. The audit script, aggregate verification and script-check logs are under `main_project/tests/.checks/alchemy-2601221`. No export, copied project or global cache scan.

### Rendered inventory and negative publication

`& ./main_project/tools/review_dungeon_treasure.ps1 -Mode rendered -Focus alchemy` passed 152 assertions in `main_project/tests/.runs/dungeon-treasure-rendered-afd317359514496c9bbe6ab4829df929` on D3D12 Forward+ Intel UHD Graphics 630. A package override with a magnitude outside the receiver domain and a later valid loose provenance change rejected the candidate atomically. The diagnostic identified the package settings file. Omitting only that file let the candidate prepare with both correct magnitude and the loose note. This is an actual full-composition rejection and recovery. A separate detached check exercises wrong service versus later provenance attribution.

I inspected `alchemy-ingredient.png`, `alchemy-unknown.png` and `alchemy-bottles.png` at 1152×648. The established 320×200 inventory uses pixel-aspect correction, with a 2.7× horizontal and 3.24× vertical content scale in this capture. DFU `DaggerfallInventoryWindow` places its carried list at (163,48) in a 59×152 rectangle. The existing nine-pixel scroll strip and two 25-pixel cells occupy that width. The real Ingredients tab shows Twigs with count two. Clothing & Misc shows the neutral bottle image across three different unknown contents and the split count two. The centered two-line Info showed the unknown label and 0.75 kilograms without clipping or disclosing price. After dismissal and split, Use was selected and the hover showed the remaining 0.50 kg. The cue check observes one live voice after acceptance and none before commitment. No independent listening, original-executable test or pixel-perfect DFU comparison is claimed. Existing unrelated survey supplies such as the starting spellbook and semantic soul gem still use text fallback in this capture. The rendered course predates extra fixture checks for ingredient-gem disclosure and Identify interruption. The earlier bottle and Twigs paths remain the same. Its wrapper verified and compacted 21 disposable files in this root.
