# PH-08 / PH-14 • One-use poison on enemy weapons

2026-12-21 • Implemented for focused review under the [assignment](../handoffs/PH-08-PH-14-POISONED-ENEMY-WEAPONS-PROMPT.md).
The starting revision was `ed74ad690bf559ac493b260603b8ea60d224f031`.
The request covers ordinary Explore, its dry HumanStronghold arrivals and the
current Privateer's Hold return. No new equipment action, icon, feedback string,
brew, poison application UI, projectile effect, addiction or transformation.

## Source and decisions

The pinned [DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/)
are the MIT behavioral and values reference ([license](../../../main_project/content/items/DFU_LICENSE.txt)).
No change to classic assets, source files or distribution. See
[PROJECT-DATA-D01 and CHAR-022-D07](../../design/GAMEPLAY_DECISIONS.md),
[RULE-016-D01–D03](../../design/systems/RULE/RULE-016.md#weapon-poison),
[COMBAT-010](../../design/systems/COMBAT/COMBAT-010.md),
[COMBAT-011](../../design/systems/COMBAT/COMBAT-011.md) and
[MAGIC-020](../../design/systems/MAGIC/MAGIC-020.md).

* `Entities/EnemyEntity.cs` SetEnemyCareer / SetEnemyEquipment (248, 329–347,
  404) and `Items/ItemHelper.cs` AssignEnemyStartingEquipment (1377–1489)
  put the poison roll after equipment. DFU's right-hand test uses player
  level above one. The eligible PH assignments are Archer, Thief, Warrior,
  Rogue, Nightblade, Spellsword, Knight, Barbarian, Orc and Centaur at 5%.
  Orc shares outfit variant 0 with the excluded Shaman. Centaur uses 1.
  Warlord uses 2 and is excluded. Orc Sergeant at 5% and Assassin at 60%
  have no PH assignments here. [Effective loadouts](../../../main_project/content/npc/README.md)
  include the Archer capability file's later Thief edit and stronghold variants.
  A shared outfit, carried bow, off-hand item or ordinary treasure cannot opt in.
* `Utility/Dice100.cs` (15–17) gives success on 0 through 4. The second
  draw on success indexes eight positions from `Items/ItemEnums.cs`
  (155–171). IDs 128–135 in order give Nux Vomica, Arsenic, Moonseed,
  Drothweed, Somnalius, Pyrrhic Acid, Magebane and Thyrwort. The stable suffixes
  are `nux-vomica`, `arsenic`, `moonseed`, `drothweed`, `somnalius`,
  `pyrrhic-acid`, `magebane`, `thyrwort`. For each, the
  [inflict-poison model](../../../main_project/content/magic/condition_models.json)
  selects one [poison profile](../../../main_project/content/magic/condition_profiles.json).
  The shipped pool stops before 136–139. No onset, duration or payload draw
  at generation. No attempt-frequency or spell delivery draw on a coated hit.
* `Items/DaggerfallUnityItem.cs` (52, 808, 1667) carries poisonType with the
  instance. `EnemyDeath.cs` CompleteDeath (62, 123) transfers possessions.
  `EnemyAttack.cs` (253, 314) covers both kinds of opponent.
  `Formulas/FormulaHelper.cs` CalculateAttackDamage (538, 692–695) and
  InflictPoison (1371–1418) inform positive weapon damage, one attempt,
  defenses and clearing. Approved native rules use final D0 before health
  saturation. Level one restricts generation only. The target has no
  unconditional level-one protection. Native streams, typed identity and
  ordered owner settlement are intentional. No Unity RNG or original
  executable parity claim.
* `MagicAndEffects/Effects/Poisons/PoisonEffect.cs` AddState, CurePoison,
  UpdatePoison (150, 171, 183, Somnalius 249) inform waiting, onset,
  redundant exposure and cure. [Current MAGIC rules](../MAGIC_CONDITIONS_CONTRACT.md)
  govern knowledge, calendar, fatigue units, delayed and immediate payloads,
  repair and removal. Unsupported NPC fatigue depletion still reports
  `unsupported-npc-fatigue-depletion`. CHAR declines just the requested
  depleting change before mutation. The already admitted condition and
  the physical hit can finish. A later tick may still apply a smaller loss.
  Player depletion stays with the protected CHAR exhaustion handoff. No new NPC collapse behavior.

## Ownership and release

| Owner and fact | Consumers and lifetime |
| --- | --- |
| DATA coating map and typed policy | NPC reads the locked resolved loadout. ITEM validates the selected effect and policies. Active publication follows normal content lifetime. |
| NPC selection on current construction | Binds the actual right-hand equipped starting grant after successful ITEM setup. Keep a failed chance or selected effect through exact assignment recovery. Strip construction work before settled residency. |
| WORLD unpublished choices | Private branch confirms policy and selected effect or miss by stable source. Rollback discards items and candidate stream advances. Exclusive retry reconstructs from unchanged positions and checks the reserved decisions. No failed ID reuse. Release on publish, changed level or selection policy, or retirement. |
| ITEM unspent state | One optional typed field on the individual weapon. Equipment reads it only for the selected melee source. Transfer and SAVE use the possession's existing custody and identity. Erase on consumption or retirement with the item. No spent marker. |
| COMBAT component, ITEM reservation, MAGIC decision | One exact current attack, target, source, component and dose. Block conflicting changes and SAVE during outstanding work. Release the ITEM lock on acknowledgement, MAGIC receipt on physical target release and all on scope retirement. |
| MAGIC current condition | Keeps its recipient, original attribution, model signatures, phase, future deadline and knowledge independently of the weapon or caster. End with removal, cure, applicable repair or recipient retirement. No attack, chance history or RNG snapshot in SAVE. |

A separate item-indexed dose table would require paired cleanup, branch
isolation and additional identity and custody joins on every transfer and
load. The optional possession field follows existing copies and revisions.
The owner validates single-unit ordinary weapon structure, source identity,
live hand and custody. It updates possession, container and owner revisions
without rebinding unchanged slots or restarting powers. Wear reads the
new revision and retains its own breakage and equipment effects.

COMBAT captures the current weapon at numeric input. The melee payload
precedes wear, strike, physical intake and reaction. Revalidate at phase
boundaries. A missing provider, corrupt dose or lost acknowledgement never
becomes an ordinary rejection. MAGIC accepts only the current physical
dispatch paired with the ITEM reservation. Susceptibility and immunity
precede the compound poison ward, then one applicable binary save. Positive
retention admits the whole effect. Repeat exposure to the same stock
profile cannot reset it. Natural contacts retain the independent monster
frequency and strike rules. The empty-effect shortcut must account for a
selected coating. Details and a patch example are in the
[NPC mod guide](../../../main_project/content/npc/README.md).


## What ran through the game

* The [roll checks and owner fixture](../../../main_project/tests/ph_weapon_poison.gd)
  enumerate all ten loadout routes and exclusions including Shaman, L1/L2,
  a missing hand, zero chance, draws 4/5 and indices 0–7. An interrupted
  second draw resumes without a second chance. Actual PH construction
  checks the hand and single possession. Fresh L16 classic gave the five
  eligible fixed sources (three Thieves, one Archer, one Orc), ten random
  Archers and six Spellswords. The Vampire was excluded. The alternate
  retry in B7 had 15 eligible weapons. There is no expected success quota.
  B4's separate `outside` process restored the zero-seed exterior, then
  generated a stock success on Spellsword enemy-82, weapon 273, Thyrwort.
  Its generation stream finished at 625 logical draws.
* B8 exercised actual loiter arrival through the installed encounter and
  loose edits. The Thief's item 117 (`dfu-item-119`) kept Arsenic through
  lost delivery, with the same revisions and stream counts, denied SAVE
  and exactly one activation. B9 and B13 used the same timed rest seed
  (ba followed by 31 zero bytes), level 8 and Centaur. Its 5–15 natural
  range won over 1–12. The guaranteed Moonseed stayed on equipped item
  114 after positive natural contact. Fists and unarmed routes have no
  selected ITEM dose. Bow shots use captured arrow offense, bashes use
  the separate mechanism route and spells do not enter this melee phase.
* B26 starts with a controlled numerical result on actual equipment.
  Twenty repeated reads, miss, material failure and zero damage consumed
  no dose or exposure draws. A missing provider is technical. Lost MAGIC
  and ITEM acknowledgements held the exact request, refused interleaved
  SAVE/transfer and a changed target, then completed once. Only a save
  and a duration draw were needed. A second weapon with the same poison
  spent without refreshing the incumbent. Immunity prevented a ward roll,
  ward success prevented a save, and a successful save and a break both
  preserved physical damage. Repeat calls returned the same receipt,
  released on the real COMBAT owner boundary.
* B21 reproduced a blocked hit. An already admitted Somnalius condition
  had reached CHAR's explicit refusal at low NPC fatigue. Repeating the
  same intake could never advance the hit. B22 confirms that both the
  immediate and subsequent depleting requests leave 64 internal units
  untouched and report the refusal twice. The first hit still spent the
  admitted dose, dealt one physical point and released. A lethal Moonseed
  exposure against a different NPC at two health then ended the component
  at payload, before wear and physical loss. The supported nondepleting
  case is covered independently by the loose package.
* B12 and B19 used the real arch both ways after earned L16. The installed
  policy guaranteed Nux Vomica. Native ITEM preflights rejected a missing
  policy, incompatible exposure, altered signature or consumption, extra
  metadata and a signature transplanted from a second weapon. MAGIC
  rejected a changed original weapon number. A real incompatible-content
  load in B14 left the live game and its streams intact. No schema bump.
  The B0 reader also confirmed that earlier ordinary state loads without
  a generation roll.
* B12 `returned` restored 21 unused doses. The separate `reader` generation
  followed a controlled five-point strike, one point of wear and a
  controlled kill. Enemy-44 was dead. Its original weapon 155 stayed spent
  in the remains. The player retained one hidden waiting condition with
  zero replay draws. A bounded calendar activity isolated the actual first
  four-minute deadline from extra movement/attacks. Health fell by five.
  A test grant of the stock cure in this unsaved branch cleared the illness
  without refunding that loss. This exercised real casting and settlement.
* In the [duel](../../../main_project/tests/ph_weapon_duels.gd), an Orc
  died before using its coated Steel Saber 162. Grab, the loot pane and
  Equip moved that exact item with one cue. A stale click failed.
  Unequip, ground drop, pickup and left-hand equip retained the dose.
  The old captured right-hand source was invalid. Two prospective opponents
  were pacified through Etiquette. The fixture used the next hostile Archer.
  It controlled relative positioning, defense rolls, cosmetic RNG and
  movement stepping. Player health was replenished through CHAR between
  swings as needed. Attacks used actual AI melee and player ready, hand
  selection and swing admission with live numeric resolution.
  In B12's first successful reader the Archer (enemy-79, weapon 247)
  landed 3 then 15. The player landed 11 then 11, taking the Archer
  from 136 to 114 HP, Saber condition 1050 to 1048. In B19 the same
  attacks did 7 then 15 and 10 then 15 respectively, 136 to 111 HP and
  1050 to 1047. Each wielder applied one condition, spending the original
  dose on first positive weapon damage. Neither the next positive hit
  nor misses added an exposure. Admission bounds for those two exposures
  were 100, 8, 100, 8. Damage and ambient AI timing can vary independently.
* B19 saved again after carrying the unused Saber outside. A cold headless
  process found 19 unused doses in dormant custody and the carried one.
  Weapon 155 stayed spent. Escape after actual provisional assignments
  (including 298, 306 and 310) left no new weapons or stream changes
  visible. SAVE was denied during preparation. New IDs on retry had the
  same assigned effects. Reset retired old local items, kept Saber 162
  and preserved the current player condition with the retired caster.
  B7 separately changes selection inputs after a fault.

### Presentation

Reviewed B19's D3D12 stock controls at 1152 × 648 on Intel UHD 630.
The fixture changes coating frequency and uses the existing interface. The captures
`unused-weapon` and `equipped-weapon` show Steel Saber, new, 1050/1050.
The item and feedback do not name a hidden dose or display a countdown.
`before-onset` shows “You are healthy.” and `after-onset` shows the existing
generic “Poison symptoms: You feel unwell. Treatment may be needed.”
The Status health modal sits over the location panel. `enemy-swing`,
`enemy-impact` and `recovered-swing` show the attack and ordinary hit
feedback, including the red flash. Checked animation progression, impact
ordering and the equipment sound submission. The probabilistic grunt did
not fire. No listening test, new player-facing text, new cue or UI redesign.
Existing unrelated skill text is partly clipped at the top of `returned`
and HUD lines can overlap in the accelerated duel. No whole-UI fidelity
claim or human play acceptance.

## Mod support review

[Working package and loose winner](../../../main_project/content/npc/README.md)
and [review fixture](../../../main_project/tests/ph_weapon_review.gd).
Use normal NPC DATA capability and content discovery. This policy cannot
author a spell, grant application rights or introduce executable callbacks.
The owner still validates the chosen effective model and native signatures.
Those checks provide compatibility and consistency within the game's normal
trust boundary. They cannot authenticate a save from an untrusted author.
A full legacy replacement omitting the map receives no new behavior.

* B12/B19 lock the installed 100% single Nux Vomica override. B15/B28
  load it alongside a later loose field patch, keeping 100% and replacing
  the pool, trigger and spend rule. Nine weighted positions include Sursum
  (137). The resulting equipment spans three poisons. Sursum on enemy-64
  item 174 survives noncritical D0 1 and a resisted critical. A qualifying
  critical D0 5 admits and spends. Immediate Moonseed deals nine plus
  one physical (38 to 28). Somnalius on item 167 reduces another NPC's
  fatigue by 640 internal units without depletion. Enemy-68 item 188
  transfers directly with Sursum. B15 readers restored unused and spent
  states. B28 adds a missing provider on the ineligible hit and a forced
  incompatible Equip slot through the real loot control. The refusal
  preserves dose, custody, revisions, RNG and cue count. The next valid
  Equip succeeds.
* B20 uses actual discovery, candidate preparation, recovery and locking.
  Odds 100.1 fail. A's missing, disease and cure references plus an
  unsuitable Rat loadout and unknown policy fail with attribution to
  A's file despite B editing provenance. Omission recovers stock 5% and
  B's unrelated annotation. A stale ticket and stale omission both fail.
  Changing a referenced model to self-only and removing the Orc layout
  attribute the failures to `recipient.json` and `loadout.json`. Restoring
  that layout and omitting the unsupported model publishes disabled odds,
  with zero draws and no stale publication or rescan through the lock.
* Repairs covered target-field attribution, missing legacy map, typed
  per-unit validation, plain native source keys and the trigger test before
  provider lookup. No shared disease, spell, enchantment, loot template
  or unrelated loadout change. New behavior remains deliberately limited
  to supported recipients and specific poisons. Additional trigger or
  spend semantics need explicit owner support.

## Costs and changed outcomes

### Matched stock return

B0 preceded edits. B34 followed integration. Standalone Windows PowerShell 7
runs with Godot 4.7.2 stable ed1daf0bf, engine SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
These use the [B9 configuration](PH-21-RETURN-BATCHES-2026-12-21.md#matched-stock-measurements).
Use 60 FPS, cold disposable user storage, the same project import cache,
32 zero bytes, DATA opening clock, stock Explore, L1 alternate, earned
L16 classic, one ambient gate and actual arch both ways. No extra
capture or competing course. The existing bounded observer includes the
additional coating choices during preparation. All times below are
milliseconds. Single observations cannot establish a speedup.

| Return measure | B0 before | B34 after |
| --- | ---: | ---: |
| Actor work, sum of slices | 1082.128 | 1052.926 |
| Frames with slices | 20 | 18 |
| Longest slice | 75.655 | 89.910 |
| Longest slice frame | 105.736 | 106.830 |
| Publication frame | 200.373 | 185.161 |
| Owner qualification | 449.493 | 416.031 |
| Worst frame of return | 452.343 | 418.928 |
| First playable | 3010.768 | 2921.075 |
| Startup preparation, separate | 17083.785 | 13821.067 |

The worst frame still warrants separate work. No scheduler or startup
cache changes. Both reports show 42 sources, at most six per slice,
42 actors and slots, eight piles, 69 bodies, 134 targets, five callbacks,
one root and ordered publication. The longer individual slice is a
remaining variable cost. B33's complete stock launch reproduced 72
domains, 91 resources and 40,595 records. B2 had identified the sole
increase from 40,593, two records in `npc.archetypes:catalog` (72 to 74).
The reviewed count was updated and B3 confirmed it before final validation.

The returned generation 6 ZIPs matched their catalogs. All 42 assignments
and levels agree. In B34, 21 eligible rolls produced no successful dose.
The extra draws still shift subsequent health and outfit choices on
`npc-generation`. Health differs on 39 actors (sum 3125 to 3115).
The only changed MAGIC casting value was enemy-52's captured health,
17 to 16. Current conditions, active effects, arrows, movement, time
and automap were byte-identical. No coating draw uses marker, loot or
MAGIC RNG. Downstream ITEM generation still draws from loot when
constructing the changed gear. Inventory contents differed for 24 enemies,
including equipped items for 20. Possessions changed from 372 to 374,
with the same 37 containers, 36 loot source records and carried player
gear. All eight treasure records retain their sources, locations and
definitions. Contents and random appearances changed for all eight.
Existing settled items are never regenerated on load.

SHA-256 under each exact directory in the ledger, in order of
`source-identity.json`, `high-classic-fixture.json`, `high-classic-result.json`.

| Run | File | SHA-256 |
| --- | --- | --- |
| B0 | `source-identity.json` | `5EA0D096458521A6C20D5A1416D7612A20AF5D321E60B6C38867D07A8F148FA7` |
| B0 | `high-classic-fixture.json` | `7B1BD08115E814381864C292948195F3BF1E8D8D03F0741FE9F3C7183F816BFB` |
| B0 | `high-classic-result.json` | `38DB89BA4866F9B0BD6BA87CB8BEE5B31AE8F339B10F606EBE260BC1DF4D7F0B` |
| B34 | `source-identity.json` | `EDE2671EE440D59B9F6A8273AF93E8532209C8D35A3A2D496B2EA8C3FDB1ADC1` |
| B34 | `high-classic-fixture.json` | `FEF429F1B698227839E5188BE879C64348F9F16737BC0C291F890ED06A0BFD3C` |
| B34 | `high-classic-result.json` | `FD6A2AD262A958EF00A1908A15436486B583EC2B1C9115F167CE802111F280CD` |

### Recurring physical contact

B23 had unequal wear. B24's temporary probe localized most additional
time to revalidating ordinary encounter eligibility after the dose and
wear mutations. MAGIC dispatch itself took about 0.6 ms. The probe was
removed. B25 and B26 both use one attacker, weapon, target, D0 5, one
point of wear each and the same incumbent. First a redundant stock dose,
then the now plain weapon. B25 saw 12.689 / 7.892 ms and the assertion
for keeping the current proof failed. B26 passed at 5.280 / 4.999 ms.
HP went 44 to 39 to 34. The first contact spent the dose without
refreshing the condition. The second needed no exposure draw.

Only removal of a validated dose and successful nonbreaking ordinary
COMBAT wear can carry an existing current ITEM proof across those
specific mutations. Other writers, failure, a missing or stale proof
and breaks keep the invalidation path. The break case took 13.324 ms.
There is no new per-frame scan. Weapon lookup uses the chosen equipment
record and selected model. Twenty repeated inspections left no draws
or processing work. B12's final reader repeated both live attack outcomes
after this change. These timings cover individual fixture contacts.

## Evidence boundaries

B29 exercises the actual compound poison ward, uncanceled physical loss
and no residual contact work. B30 exercises a constructed Rat and both
creature components through COMBAT, with the correct level-one disease
exclusion and zero disease draws. B31 verifies a regular paid strike,
ordinary wear before strike, physical intake after strike, pre-strike
break and lost acknowledgement. B32 checks ordinary direct Equip.
These are separate adjacent paths. There is no stock requirement that
one PH weapon have both an enchantment and a dose.

The following older runs support **only the unchanged portions**.

* [Condition evidence](MAGIC-CONDITIONS-2026-12-10.md#focused-reports)
  `4fe60e1592cb471d9f87586005167828` (93) covers paid poison,
  cure, repair and Status. `f761a58a4044451fbbbcfd8652f2d7d2` (24) covers
  player exhaustion, the protected hour and pause after a strike. The new
  CHAR refusal exception is limited to an unsupported NPC change from
  weapon poison. No change to the paid, repair or player exhaustion paths.
* [Batched return evidence](PH-21-RETURN-BATCHES-2026-12-21.md#focused-run-ledger)
  B8 `69d7ca8e65074430af08f8e60be4e6bb` (564) and B9
  `cd830b10dd1644a081d523edc12662fd` (362 + 254) still cover the
  existing scheduler, MOVE placement and old guards. Current generation,
  recovery decisions, dormant ITEM and timing have their own runs above.
* [Loot refusal evidence](PH-LOOT-REFUSALS-2026-12-20.md)
  `dungeon-treasure-rendered-b4e2e64c5a8a464fbe730f33cc1d6cd4`
  (73 + 29) covers unchanged class and broken equipment feedback. The
  dose-specific refusal is B28. These earlier runs did not test coatings.

## Human route

Use disposable storage with the [guaranteed installed example](../../../main_project/content/npc/README.md).
Earn level two or more, exit by the real arch and come back for a fresh
population. Save before engaging. Let an eligible opponent land a
weapon hit. Check Status immediately and again after several game
minutes if exposed. A successful defense can prevent illness. A cure
does not refund lost health. Reload the earlier save, defeat an eligible
melee enemy before a hit, use Grab on its remains and Equip the weapon.
Save and reload. Hit a susceptible opponent twice with that hand.
Watch ordinary wear, combat cues and the absence of a poison label.
Use the reported owner checks for the exact exposure count. The stock
UI intentionally does not disclose that count.

## Focused run ledger

Run in PowerShell 7 at the repository root. For one crossing writer or
standalone fixture substitute its Focus from the ledger. Headless is the
default used here. The rendered writer and reader are B19. Run a cold
reader with the exact corresponding writer path, as in these examples.
For B14 use B12 as the read source. For B19's `outside` reader use headless
with B19's rendered writer. Use a fresh writer for new runs. The archived
user directories are retained for evidence.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus high-classic
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus high-poison
$writer = Read-Host 'Paste the exact high-poison writer directory printed above'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus reader -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun $writer
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-poison
& ./main_project/tools/verify_magic_conditions.ps1 -Mode headless -Stage contact-ward-poison
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus loot-equip
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

B8/9/13 are rest stages. B29/30 are MAGIC condition stages. B32 is a
population Focus. B2/3/33 are full-composition launch inventory checks.
Other selectors are crossing Focus values. Directories are relative to
`main_project/tests/`. Each has the source identity, stage fixture,
expected and actual assertions, and logs. Readers retain stage-specific
identities. Counts are passing checks in successful runs. Failed attempts
are separate and never credited.

| ID | Selector and checks | Run directory |
| --- | --- | --- |
| B0 | `high-classic` 362, `returned` 308 | `.checks/ph-crossing-headless-ab1a5342acc54e4c97bd1d0c2f8c8593` |
| B1 | `poison-inputs` 67 | `.checks/ph-crossing-headless-2330e987cefb48938c4e2b7afca86aa2` |
| B2 | `stock` failed | `.runs/launch-audit-headless-e17bb1871f804960bf67aac995219441` |
| B3 | `stock` 11 | `.runs/launch-audit-headless-8d009637d7ae408e932edf1251d282bc` |
| B4 | `high-classic` 363, `outside` 257 | `.checks/ph-crossing-headless-79ba5090e0c34972b5aade41d4614c46` |
| B5 | `poison-play` failed | `.checks/ph-crossing-headless-365db651ea4c425db48ddce3fb0dae4a` |
| B6 | `poison-play` 56 | `.checks/ph-crossing-headless-6c12ec6e0fef4397bb3856816726178d` |
| B7 | `high-retry` 566 | `.checks/ph-crossing-headless-50dce6d164ec42d786440b0d10c0b32f` |
| B8 | `encounter-mod` 74 | `.runs/ph-rest-headless-a46f6dca338d4161bdf335926c518d31` |
| B9 | `encounter-centaur` 114 | `.runs/ph-rest-headless-3758f646458a4df59c85c6fb6c0a5d26` |
| B10 | `high-poison` failed | `.checks/ph-crossing-headless-2c0c72684afe448aa80aac35844b90d2` |
| B11 | `poison-play` 81 | `.checks/ph-crossing-headless-0bfe10b7626a489f9e12fb1b2dc7d696` |
| B12 | `high-poison` 376, `returned` 53, `reader` 110 + 110 | `.checks/ph-crossing-headless-dc04393535664f8faf335ab27545f347` |
| B13 | `encounter-poison` 116 | `.runs/ph-rest-headless-247317bd64694a5d86b0f20e745ab33c` |
| B14 | `poison-changed` 16 | `.checks/ph-crossing-headless-ea4aef5367bb476c842de3a73e5af903` |
| B15 | `high-poison-loose` 390, `returned` 53, `reader` 56 | `.checks/ph-crossing-headless-7f536afe58c247c5a7ee1f2859ed571d` |
| B16 | `poison-review` failed | `.checks/ph-crossing-headless-d4cb5b71c3b340879fe79eeaefba03fe` |
| B17 | `poison-inputs` 67 | `.checks/ph-crossing-headless-b4f7df18f4424bb395b7ec0041d69b17` |
| B18 | `poison-review` failed | `.checks/ph-crossing-headless-3864fe45387d421c8114784478e65bda` |
| B19 | `high-poison` 417, `reader` 118, `outside` 349 | `.checks/ph-crossing-rendered-b323200cd3204deaabca00569c127146` |
| B20 | `poison-review` 22 | `.checks/ph-crossing-headless-569a7f1f290a43df9dc29ed2645df88c` |
| B21 | `poison-immediate` failed | `.checks/ph-crossing-headless-d34e4d3a877e4790b840152edc1fdf84` |
| B22 | `poison-immediate` 39 | `.checks/ph-crossing-headless-839e96b9d76846369092428568061ae6` |
| B23 | `poison-play` 81 | `.checks/ph-crossing-headless-9f6505c6406d408a86b936ba296b6897` |
| B24 | `poison-play` 81 | `.checks/ph-crossing-headless-76ead5ee57254c978e91b207e8c74864` |
| B25 | `poison-play` failed | `.checks/ph-crossing-headless-e833d0b66a67403599c1408075ff7d26` |
| B26 | `poison-play` 83 | `.checks/ph-crossing-headless-1a01f1d4863b4e5da3c2b0731a8b7b24` |
| B27 | `high-poison-loose` failed | `.checks/ph-crossing-headless-be1fda1ae0bb48388b0178cc6910fe9f` |
| B28 | `high-poison-loose` 393 | `.checks/ph-crossing-headless-fb727619a8f94551a6ef8c63e65ac0cc` |
| B29 | `contact-ward-poison` 26 | `.runs/magic-conditions-headless-c89fd8ecdf1c4b9c890286f61c5e75a7` |
| B30 | `contact` 12 | `.runs/magic-conditions-headless-ddd6b6b52ed3489da31e798905504913` |
| B31 | `special-powers` 282 | `.checks/ph-crossing-headless-23df9557e48648d79fb51674df779423` |
| B32 | `loot-equip` 359 | `.runs/ph-population-headless-a6b1749aa8d848038a8090fa1deaeb68` |
| B33 | `stock` 11 | `.runs/launch-audit-headless-4cfbcdda0a1c49e6a76ea32d8319250e` |
| B34 | `high-classic` 364 | `.checks/ph-crossing-headless-be983744db4f44e4a929f02c1740ad99` |

### Failures, repairs and evidence reuse

* B2 identified the intentional count delta. A misrouted launch argument
  was rejected by PowerShell before a run directory or engine existed.
  B5 used a wrong fixture field. B6 replaced it. B10 exposed non-plain
  keys on the native source. B11 checks plain representation, B12 and
  B19 include actual committed saves. B0's **writer** stayed unchanged.
  A later B0 `returned` process loaded that actual pre-edit save under the
  integrated code. No construction, generation, population or loot draws
  on restore. After play and another real reset, enemy-124 (Spellsword)
  received Thyrwort on item 421 with the stock 5% policy.
* B12 retains `reader-course1` through `reader-course9`. Early attempts
  ran into other hostile attacks at the deadline, a stale record read,
  loot view origin, pacification, extra landed hits, probabilistic audio,
  two ground recovery conflicts and player death during a long series
  of misses. The corrected fixture isolates calendar time, reads current
  state, restores the view, permits additional hits, checks real animation
  and physical feedback, and completes movement recovery before controlled
  health setup between swings. The first passing report is in
  `reader-passed10`. The final pass used the same generation. In B19
  `outside-course1` looked for already released construction work. The
  passing observer checks actual parked unpublished items instead.
* B16 attempted discovery of a new loose file after discovery froze.
  B18's Thief layout change also invalidated archery. B20 uses the
  discovered installation and an isolated Orc edit. B17 checks typed
  inputs independently. B21/B22 isolate the depleting NPC case. B23–26
  isolate ordinary proof costs. B27 attempted capture before rendering
  the inventory projection. B28 fixes the fixture and reaches the actual
  slot refusal.
* B4 and B7–9 support unchanged selection, ambient and interruption
  behavior. The final stock sample and B0 reader supersede preliminary
  stock timing and compatibility evidence. B15's cold readers exercise
  the expanded policy after the model digest implementation change.
  The later noncritical early exit and proof optimization do not change
  successful save structure, UI, Status or input. B26/B28, the second
  B12 reader and B29–32 cover affected hit and inventory behavior.
  B19 remains the independent rendered observation on its recorded build.
  B33/B34 provide final stock composition and matched return evidence.

## Changed files

The 55 files below include the four new Godot script UIDs. The supplied
handoff is unchanged. Each path starts at the repository root.

| Directory | Files |
| --- | --- |
| `design_docs/development/` | `CORPSE_PREPARATION_CONTRACT.md`, `DUNGEON_POPULATION_CONTRACT.md`, `ITEM_COLLECTIONS_CONTRACT.md`, `ITEM_CONDITION_CONTRACT.md`, `ITEM_CONSTRUCTION_CONTRACT.md`, `ITEM_EQUIPMENT_CONTRACT.md`, `ITEM_PERSISTENCE_CONTRACT.md`, `MAGIC_CONDITIONS_CONTRACT.md`, `NPC_CONSTRUCTION_CONTRACT.md`, `PHYSICAL_SETTLEMENT_CONTRACT.md`, `PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `SAVE_NATIVE_OWNER_CONTRACT.md` |
| `design_docs/development/evidence/` | `PH-08-14-WEAPON-POISON-2026-12-21.md` |
| `design_docs/development/tasks/` | `IMP-017.md`, `IMP-018.md`, `IMP-019.md`, `IMP-020.md`, `IMP-021.md`, `IMP-023.md`, `IMP-034.md` |
| `main_project/content/items/` | `LOOT_PROVENANCE.md` |
| `main_project/content/npc/` | `README.md`, `outfits.json` |
| `main_project/scripts/combat/` | `physical_settlement.gd` |
| `main_project/scripts/data/` | `condition_contact_capabilities.gd`, `enemy_archetypes.gd`, `item_collections.gd` |
| `main_project/scripts/item/` | `collections.gd`, `condition.gd`, `construction_owner.gd`, `equipment.gd`, `persistence.gd`, `visit_custody.gd`, `weapon_coatings.gd`, `weapon_coatings.gd.uid` |
| `main_project/scripts/magic/` | `condition_contacts.gd`, `conditions.gd`, `conditions_native.gd` |
| `main_project/scripts/npc/` | `enemy_construction.gd` |
| `main_project/scripts/world/` | `dungeon_visit.gd` |
| `main_project/tests/` | `ph_ambient_roster_cases.gd`, `ph_crossing_cases.gd`, `ph_rest_cases.gd`, `ph_return_cases.gd`, `ph_visit_checks.gd`, `ph_weapon_duels.gd`, `ph_weapon_duels.gd.uid`, `ph_weapon_poison.gd`, `ph_weapon_poison.gd.uid`, `ph_weapon_review.gd`, `ph_weapon_review.gd.uid`, `stock_composition.gd` |
| `main_project/tools/` | `verify_ph_crossing.ps1`, `verify_ph_rest.ps1` |

## Retention and limits

Only the 35 exact inactive directories above were checked. B3, B32 and
B33 used launcher compaction. In the other 32, 301 save, mod, settings
and log inputs were archived in `retained-inputs.zip` with per-entry
hash verification. The activity, containment and reparse checks passed.
Removed 64 disposable subdirectories containing 347 files. All 485
retained files verified after cleanup, totaling 27,765,847 logical bytes.
This includes the earlier failed reports and reviewed PNGs. No global
inventory, reference write, real save change, installed mod change or
export.

The focused implementation is ready for review. PH-25, comprehensive
qualification, broad regression, performance and platform sweeps, and
Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**. Whole-slice, parent and milestone
acceptance remain with the user.
