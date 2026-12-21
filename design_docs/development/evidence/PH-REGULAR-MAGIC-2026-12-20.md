# PH-14 and PH-27 regular item powers, 2026-12-20

**Historical scope.** The [2026-12-21 user clarification and delivery](PH-27-QUICK-USE-2026-12-21.md)
supersede this report's Identify prerequisite for deliberate Used actions,
including the secondary candle power. Earlier results describe their original build.

This is supporting evidence for the [special loot handoff](../handoffs/PH-14-PH-27-SPECIAL-LOOT-AND-ITEM-USE-PROMPT.md). It covers the regular subset of [MAGIC-016](../../design/systems/MAGIC/MAGIC-016.md), [COMBAT-011](../../design/systems/COMBAT/COMBAT-011.md) and [ITEM condition](../ITEM_CONDITION_CONTRACT.md). Artifacts, crafting and general enchanting remain outside this increment.

## Source comparison

I read the pinned DFU 1.1.1 `Assets/Resources/MagicItemTemplates.txt` as comparison evidence. Runtime uses [item-spell.inputs](../../../main_project/scripts/data/ITEM_SPELL_INPUTS.md). SHA-256 digests of the input files used for this comparison were

| File | Digest |
|---|---|
| MagicItemTemplates.txt | `7f1c527af0c2e953aeb1a8a67a115cfc4f7f24753144ad5e1307b24d34a155d4` |
| MAGIC.DEF | `04ba8a529be11653e8d2bc66adaec2dfc3009f93ceec75f5c175cdeddab808ba` |
| SPELLS.STD | `d8b34e983a9c646c7e145f862f3c410a046ea889b429f84740c9ff3d3ec3dd47` |

Read-only comparison checked all 59 rows at byte offsets `4 + 62 * ordinal` against DFU template index, name, type, both group fields, all ten signed type/parameter pairs against the EnchantmentTypes enum, uses, value and material. All matched. Ordinals 000–009 are the ten ArtifactClass1 records, 046–058 the thirteen ArtifactClass2 records. Both ranges stay available to source queries and are excluded from regular generation. Every regular record has group index and material zero, initial uses 1500 and a single active slot followed by nine empty slots. The executable pool has 22 Used, nine Held, two Strikes, one vampiric, one absorption and one skill entry.

The ID columns abbreviate `classic-magic-NNN` and `classic-spell-NNN`. The parameter is a legacy spell index for casting triggers. Each link was checked against the actual SPELLS.STD index at byte 73 of the selected 89-byte record. Other parameters select the indicated non-spell behavior.

| Source | Group | Trigger | Parameter | Spell | Effect order | Value |
|---|---|---|---|---|---|---|
| 010 | 0 | used | 23 | 021 | silence | 1530 |
| 011 | 1 | held | 83 | 075 | fortify-intelligence | 1200 |
| 012 | 0 | used | 33 | 031 | damage-health-over-time | 1020 |
| 013 | 0 | used | 36 | 034 | damage-health + paralysis | 3030 |
| 014 | 0 | used | 5 | 004 | light | 250 |
| 015 | 0 | used | 19 | 018 | lock | 1740 |
| 016 | 0 | used | 18 | 017 | open | 900 |
| 017 | 0 | used | 15 | 014 | cure-poison | 1020 |
| 018 | 2 | vampiric | 1 | - | - | 1000 |
| 019 | 0 | used | 7 | 006 | damage-health | 480 |
| 020 | 1 | used | 4 | 003 | levitation | 330 |
| 021 | 1 | held | 41 | 039 | water-walking | 170 |
| 022 | 1 | absorption | -1 | - | - | 1500 |
| 023 | 0 | used | 40 | 038 | heal-fatigue | 130 |
| 024 | 0 | used | 37 | 035 | slow-fall | 240 |
| 025 | 0 | used | 17 | 016 | shield | 1040 |
| 026 | 0 | used | 8 | 007 | damage-health | 380 |
| 027 | 2 | strikes | 50 | 046 | paralysis | 1620 |
| 028 | 0 | used | 28 | 026 | silence | 2290 |
| 029 | 0 | skill | 7 | - | - | 900 |
| 030 | 0 | used | 14 | 013 | damage-health | 470 |
| 031 | 0 | used | 20 | 019 | damage-health | 1420 |
| 032 | 0 | used | 31 | 029 | damage-health | 760 |
| 033 | 0 | used | 25 | 023 | damage-health | 840 |
| 034 | 0 | used | 64 | 060 | heal-health | 360 |
| 035 | 1 | held | 82 | 074 | fortify-strength | 1020 |
| 036 | 0 | used | 10 | 009 | classic-cure-paralysis | 1650 |
| 037 | 1 | held | 84 | 076 | fortify-willpower | 1200 |
| 038 | 1 | held | 85 | 077 | fortify-agility | 1200 |
| 039 | 1 | held | 86 | 078 | fortify-speed | 1200 |
| 040 | 1 | held | 87 | 079 | fortify-endurance | 1200 |
| 041 | 1 | held | 88 | 080 | fortify-personality | 1200 |
| 042 | 1 | held | 89 | 081 | fortify-luck | 1200 |
| 043 | 2 | strikes | 55 | 051 | disintegrate | 4230 |
| 044 | 0 | used | 29 | 027 | damage-health | 1020 |
| 045 | 0 | used | 35 | 033 | paralysis | 2140 |

DFU MIT source references are under the pinned `Assets/Scripts/Game` tree. [The normalized profiles](../../../main_project/content/items/magic_loot.json) use `Items/ItemBuilder.CreateRegularMagicItem` and `Formulas/FormulaHelper.GetSpellEnchantPtCost`. Casting value uses ten times CalculateCastingCost with enchanting skill 50, coefficient tables, integer truncation, target multiplier and minimum. The remaining three values use ItemBuilder's non-spell arrays. These are explicit replaceable profile prices. Changing spell settings does not implicitly recompute the price of an existing blade. The raw value and material stay in the structural input, with material chosen by the actual base constructor. External classic binary resources and DFU's template file remain external.

The nineteen new class/subtype mappings correspond to ClassicKey declarations in `MagicAndEffects/Effects`. They cover Paralyze, ContinuousDamageHealth, CurePoison, CureParalyzation, the eight Fortify attributes, HealFatigue, Levitate, LightNormal, Silence, Slowfall, WaterWalking and Shield. The source named Free Action on 036 has key 3/2, a chance-based cure. Its separate classic cure definition preserves that chance alongside the native guaranteed cure. Key 26/255 remains the separate timed Free Action family. Compound Force Bolt preserves damage then paralysis.

## Ownership and deliberate baselines

* [ITEM-015](../../design/systems/ITEM/ITEM-015.md) and [ITEM-019](../../design/systems/ITEM/ITEM-019.md) guide disclosure. PH deliberately requires prior Identify for selecting a Used power. The DFU picker can enumerate an unknown item. Held and strike behavior remains effective without prior identification. Physical Info shows condition and weight, with exact power and price withheld until Identify. The baseline English trigger descriptions are fixed strings. Spell and item names follow resolved content.
* The explicit candidate pool first selects a source. Weighted group 0 contains armor, weapon, clothing, religious, clothing, gems and jewelry. Group 1 contains armor, weapon, clothing, clothing and jewelry. Group 2 admits weapons alone. Both clothing weights use current player appearance. Armor, weapons and clothing delegate to existing constructors. The weapon list excludes arrows up front. `ItemEquipTable.GetEquipSlot` provides two slots per accessory family. DFU can roll an unwearable wand or religious item with an equip-only power. The additional wearable groups keep both clothing entries while removing those unusable combinations. A wand remains eligible for a Used spell.
* ITEM keeps the unit identity, current condition, separate knowledge, stable profile ID and resolved content fingerprint. The immutable published definition and original signed data pin its settings. An equipped held source belongs to MAGIC until it leaves the arrangement or breaks. Remaining timers, level and magnitude live on the unequipped unit and return on re-equip. A released effect instead owns its lifetime independently of the originating item. No trigger is dispatched by generation, disclosure or reconstruction.
* `DaggerfallUseMagicItemWindow.UpdateUsableMagicItems` scans the player collection for Used spells and potions. Picking plays a click, closes the picker and dispatches Used or DrinkPotion. The PH entry is Inventory Use. The session returns control to the existing cast handoff. Source selection and pre-release cancellation are free. The item path enforces silence, debits condition at release and leaves learned entries, practice, magicka and last ordinary spell unchanged. Used and Strikes each require the configured full cost, ten points in stock. Physical wear uses its own approved policy. The stock profile uses no separate charge store.
* `Effects/Enchanting/CastWhenHeld.cs` and `EntityEffectManager` inform equip cost, round wear and six-hour reroll. Stock equip uses a per-spell coefficient and current wearer school skill, minimum five, and requires a positive remaining condition. Held upkeep uses four one-minute rounds per debit, sixty for simulated time. The per-item remaining phase follows equipped calendar time. There is no startup-wide modulo or offline progression. Suppression and independent contributions use MAGIC's existing winner rules. The explicit skill parameter 7 grants 15 Dragonish, independent of template wording. Absorption uses the qualified ward and defense eligibility checks.
* For a positive D0, COMBAT settles payload, ordinary wear, ordered strikes, physical damage and reaction. Spell strikes use the original recipient and the normal MAGIC defenses. `VampiricEffect.cs` parameter 1 heals the attacker by D0. This trigger uses the approved paid-strike rule. A break before strike suppresses it. A final paid strike delivers before cleanup. An absent original bow cannot pay or transfer the charge to a replacement. The released physical flight retains its captured offense.
* Unfinished work belongs to the corresponding equipment, condition, casting or physical operation until the next required acknowledgement. A source/revision mismatch cannot debit a different possession. Completed payment/receiver work is released. Native validation joins active effects and readied selections to the correct equipped or carried unit, checks power fingerprints and current clocks, and preserves independently released flights. Outstanding operations outside the supported native boundary remain gated.

## Mod review

The published [loot policy](../../../main_project/scripts/data/magic_loot.gd) accepts explicit stable candidate IDs and group arrays. Existing package and loose add, patch and replace operations control profiles, base mappings, effect settings, price, equip coefficient and per-trigger cost. Adding a definition alone cannot add an outcome. Validation checks exact source type, spell context, power order, full cost, compatible base and executable conversion. Unsupported powers and ambiguous additional Used timing/targeting fail publication. There is no implicit custom script dispatch. Profiles are indexed lazily for the current content ticket and registry. Only selected items and actual active MAGIC sources incur work. The equipment lifecycle uses the existing scheduler and coherent CHAR projection, with no second frame scan.

The focused `special-mod` fixture installs a regular selector, then applies this loose patch to the existing stock power. It preserves its stable source, price and condition policy.

```json
{
  "domain": "item.loot",
  "path": "catalog",
  "operation": "patch",
  "entries": [{
    "id": "regular-014",
    "value": {"powers": [{"trigger": "used", "spell": "classic-spell-004", "cost": 7}]}
  }]
}
```

The supported stock spell targets comprise ten self, two touch, six projectile, two area-self and two area-range Used spells. Both stock door spells are prepared self powers. Arbitrary custom combinations, extra Used or Held schedules, separate charge models and alternate door-projectile behavior are outside this profile. Replacing a source with nonzero material or group index also requires another supported mapping. The equipment profiles keep both paired placements. Moving an active source between placements preserves its roll and duration. First-roll sampling follows successful equipment commitment so a refused transition cannot consume activation entropy.

The reference comparison used these shipped inputs from `main_project/content/items` in addition to the external digests above.

| File | Records | SHA-256 |
|---|---|---|
| magic_loot.json | 42 | `e76f3f167ad96b4413a631a8dd9072b0b498d2c2c722eec5c077edb796990b7e` |
| accessories.json | 16 | `6f97a273192b1a22eca2ca98efd362232f4c384623d50c5d57a29faff1ba6e02` |
| accessory_equipment.json | 16 | `9c8f44dc7f85b441ffb79f230b95948e8871af2c32ec79cfda6f4c6df7f20212` |

## Focused checks

* The 2026-12-20 Windows Godot 4.7.2 stable (ed1daf0bf) headless `verify_ph_crossing.ps1 -Mode headless -Focus special-powers` run in `main_project/tests/.checks/ph-crossing-headless-1c0b4443b90849228415830130d00366` passed 195 checks on its then-current fixture. The run exercised all 36 source profiles, model costs, ordinary Grab, actual Identify with deterministic chance, cancellation and release of a Light wand, coherent remove/re-equip, current timed native validation, zero D0, strike ordering, exact retry and both break paths. The fixture injects condition and a retained post-numeric D0 on actual equipment to isolate the production settlement phases. It does not qualify aim or melee contact generation.
* The same headless selector in `main_project/tests/.checks/ph-crossing-headless-3dcb7cb8b49246f197cf25bec41459bc` passed 227 checks. Added coverage included Dragonish 10 → 25 → 10, eligible ward 100 and self ward 0, controlled silence, a staged last maintenance deadline, cleanup with an independent Light and a surviving ward, and an actual Thief bow (1500 → 1489). The NPC fixture attaches the selected power to the existing NPC bow, captures offense through COMBAT and resumes at the controlled positive numeric boundary. The later omission, disclosure, slot adjustment, activation-roll and projectile changes need separate evidence.
* `verify_ph_crossing.ps1 -Mode headless -Focus special` in `main_project/tests/.checks/ph-crossing-headless-317fbfb7800f49a2bb53febd5ca4f1ae` passed the 396-check writer and 70-check separate outside reader. The fixture uses the fixed 32-zero-byte seed, DATA opening clock, PH crossing v1 with the Special Loot package and deterministic Identify override. The writer recorded 1490/1500 after one paid Light use and 1160/1500 after the second actual equip of ring `item:111`. The reader compared the live contribution, including its original Strength +3 roll and next deadline, against `base/active-effects.json` in the committed native generation, then checked its ITEM source and CHAR modifier. The later admission change postpones fresh activation sampling only. Active reconstruction does not call that code. The later material-name correction is presentation-only. The writer and reader have separate source identities under the same root.
* Godot `--headless --check-only` used `main_project/tests/.runs/mi-1220-control`. It produced no files and the empty directories were removed after the owned children exited. Full project or feature verification and Windows exports remain deferred, awaiting explicit user instruction and authorization.

## Final focused retest and reuse

The [subsequent integrated retest](PH-SPECIAL-LOOT-2026-12-20.md#rendered-checks-and-cold-readers)
captures the actual popup, tests a burning enchanted candle through release
and exhaustion, and checks physical damage on a paralyzed recipient. Its
279 headless and 284 rendered assertions extend the earlier results below.

`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-powers -TimeoutSeconds 160` passed 265 checks under `main_project/tests/.checks/ph-crossing-rendered-a7790901cc524dc5a7a8b08209b48525` on Windows. Same fixed seed and opening clock, two separate wands, a paired ring, Amulet, Bracelet and two weapons. The profile omission checks used detached resolved rows. They confirmed assignment to the actual broken powers or source field, no unrelated price override, no substitution, no publication and no live entropy use. The UI checked a hidden base name, the identified localized Staff material format and a separate still-unknown unit. The controlled Identify batch used distinct IDs for otherwise identical wands.

Release of a real targeted Force Bolt on its last ten points destroyed its wand, preserved a single flight and validated the two ordered terms, damage then paralysis. Native rejection of changed cost and preservation of the other wand at 1490 were observed. The ring retained Strength +11 through re-equip and a direct paired-slot change, which charged and rolled nothing. An injected lost strike acknowledgement recovered the paid result on retry. All 36 profiles resolved again. The NPC, ward, skill, scheduled cleanup, paid independent Light, silence and physical break checks also passed. The encounter phases start from controlled numeric amounts described above. This evidence does not establish every possible spell impact or the six-hour clock through live waiting.

Source comparison used the run-specific `source-identity.json` and `outside-source-identity.json` files. Across the 227-check headless run, writer, outside reader and rendered run, SHA-256 prefixes remained `68c0f3dfc` for casting, `ab9110d38` for timed effects, `eff4e9e25` for timed native and `541bbbdee` for MAGIC native persistence. The three shipped profile digests above were unchanged. The displayed rendered scope includes the new activation ordering (`equipment_powers.gd` at `a56c9de09`), field validation (`magic_loot.gd` at `bd79ce362`) and material projection (`inventory_names.gd` at `0dad31792`). DFU ItemHelper.ResolveItemLongName suppresses material before identification and uses the localized format on disclosed weapon/armor names.

The initial `power-info.png` in the 265-check run caught the previous 1152 × 648 Inventory frame before the deferred popup draw. Its pixel content provides no evidence of popup fidelity. The check now awaits the regular rendered capture and verifies a visible dismissal control. That change affects the rendered observation alone. The writer and physical, MAGIC and persistence assertions above are independent of this image. Separate headless reader command for the recorded writer was `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun main_project/tests/.checks/ph-crossing-headless-317fbfb7800f49a2bb53febd5ca4f1ae`.
