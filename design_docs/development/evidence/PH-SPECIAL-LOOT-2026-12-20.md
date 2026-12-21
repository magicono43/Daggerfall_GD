# PH-14 / PH-27 special loot and item actions, 2026-12-20

**Historical scope.** The [2026-12-21 user clarification and delivery](PH-27-QUICK-USE-2026-12-21.md)
supersede this report's Identify prerequisite for deliberate Used actions,
including the secondary candle power. Earlier results describe their original build.

[Assignment](../handoffs/PH-14-PH-27-SPECIAL-LOOT-AND-ITEM-USE-PROMPT.md) implemented for review against `05f4117`.
The seven families are live in ordinary Explore Privateer's Hold. Earlier
ordinary equipment, coins, archery supplies, no-key cases, player appearance
and authored additions retain their own rules. No new reward on death.
No PH-specific special-item dispatch. The later parent tasks and acceptance
decisions stay open.

## Playable review

1. Start a fresh Explore Privateer's Hold. Search treasure with Grab and
   inspect a fallen enemy. Use the Ingredients, Magic Items and Clothing &
   Misc filters. Drops vary by seed. A single visit need not yield every family.
2. Use a book from the open pile, turn the page, then Back. Grab a copy
   and use it again. Use a carried map once and check the note with J.
   Reading the paper shows ingredients but grants none.
3. Grab a bottle from a corpse, press B and Use the bottle. An unknown
   potion is drinkable. Check its count and current effect. Light a Holy
   Candle with Use, close Inventory and watch nearby stone brighten.
4. Inspect an unknown item before casting Identify on that exact copy.
   Equip Held gear or Use a disclosed Cast When Used item. For a candle
   with both actions, Use controls the flame and right-click in Use selects
   its power. Cancel before release to keep the charge.
5. Leave another enchanted item in a pile. Save inside, leave by the exit,
   save outside, reload and come back. Compare the remaining dose, worn
   item, condition, light and remembered passage. Old visit piles retire
   only at successful reset. The selectors below supply rare items with
   disposable packages without changing stock probabilities.

## Implementation and source boundaries

The [live tables, source memberships, corrections, licensing and patch examples](../../../main_project/content/items/LOOT_PROVENANCE.md)
compare `LootTables`, `DaggerfallLoot`, `EnemyEntity`, `EnemyBasics`,
`ItemBuilder`, `ItemHelper`, `ItemEnums` and the classic inputs. The first
47 source records remain identical to extraction. All eight N markers
and nine keyed mobile profiles participate, including alternate and rest
bindings. O and U each have distinct per-mobile map stages. N uses 2/4/2%,
keyed enemies use their own map rate then 3/2%. No-key animals receive
none. Only the amount of gold and the four specified ingredient chances
scale. The existing RULE repeat/truncation test precedes the ordered
supplements. Count profiles retain count semantics.

The existing typed DATA adapters already validate overrides and publish
locked definitions to both assignment and restore. A separate UI resolver
would duplicate content precedence, release and validation. The chosen
extension validates finite lists, reachable forms, group weights and
consumer references up front. The locked template membership and resolved
power models avoid rescanning a catalog per roll. Work headers support
cheap title lookup. Only an authorized open lays out a body. WORLD or NPC
holds the assigned source, including a real empty result. ITEM keeps
unpublished choices through failed admission, then only undelivered work
until acknowledgement. Death, inspection and restore consume no loot draws.

* [Ingredients, recipe papers and potions](PH-SPECIAL-ALCHEMY.md) records
  68 memberships over 59 ingredients, 20 explicit paper and 20 explicit
  bottle recipes, their ordered effects, doses and defenses. It covers
  interruption, hard rejection, split, no-benefit and protected outcomes,
  cold active effects, actual rendering and mod attribution. Ingredients
  are inert. Possession of a compatible paper is checked at query time.
* [Books, maps, notebook and paper UI](PH-SPECIAL-READING-2026-12-20.md)
  covers 90 eligible works and prices, locale and media, current custody,
  bookmarks across copies, map exclusions, fixed targets, retry and
  consumption. One durable discovery includes its note. No automatic
  travel or inventory-transfer discovery. The two excluded quest books,
  explicit map action and readable recipes are intentional differences.
* [Regular enchantments and combat](PH-REGULAR-MAGIC-2026-12-20.md)
  accounts for 36 regular and 23 excluded artifact records. Exact
  MAGIC.DEF and SPELLS.STD inputs drive effects. Uses are condition-backed
  for these items. Used and Strikes pay ten on commitment. Held, ward,
  skill and vampiric participants use their own policies. A deliberate
  activation requires prior identification. Equipped powers use explicitly
  wearable bases. Both clothing weights remain. See the detailed schedule,
  release order, skill and break checks there.
* The 13 religious templates skip 266. The only physical light is 269.
  ITEM owns one active carried ID, its policy and last eligible interval.
  Douse, switch, transfer, exhaustion and session retirement release the
  active reference. The unit retains exact nanosecond progress between
  burns, including across SAVE. Fuel is distinct from condition. The stock
  20 units cost 20 active seconds each. The breathing point is the carried
  source's water sample. A single view light needs no hand or gameplay
  RNG. Low fuel changes presentation. The controlled wet LOC point used
  real MOVE queries. This did not exercise a whole swimming course.

[Construction and Use](../ITEM_CONSTRUCTION_CONTRACT.md) checks the selected
unit, access, lease, actor, layer, generation and revision. Unsupported
quest/binding states fail closed. The synchronous guard prevents a second
activation. The reader owns its layer until Back. The selected map result
and dose work survive only the remaining consumers. A spell handoff
leaves Inventory and rechecks its exact source before payment. There is
no parallel quick-use picker in this slice.

[Native capture](../SAVE_NATIVE_OWNER_CONTRACT.md) stores current possessions,
per-work passages, marks and notes, and active effects with their sources.
A live reader, pending map delivery, unsettled drink, equipment transition,
unfinished payment or incompatible content blocks capture or admission.
Only supported release phases can persist. A missing package failed the
generation preflight before replacing the live visit. Compatible text can
fall back to the beginning when an anchor moves. Incompatible old gameplay
fingerprints have no migration. No completed roll, grant or use history
is needed for this work.

## Determinism and cost

Windows, Godot 4.7.2 stable `ed1daf0bf`, external `C:/Games/Daggerfall/arena2`.
The PH fixtures used the fixed 32-zero-byte seed, opening DATA clock
(assignment fixture clock 0), 60 FPS cap and direct project processes with
separate disposable settings/cache roots. Normal report observations only.
No warm-up pass or OS file-cache flush. Within a Samples process stock
precedes alternate. The source offset observation for the new draws is
outside the assignment timer. These are single local readings, not a
distribution or an assertion about frame budgets.

| Headless Samples | Grants | Items | Assignment total µs | Peak µs | µs/item | NPC / pile µs | Entry µs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Stock control | 28 | 41 | 64,915 | 6,934 | 1,583.3 | 50,722 / 14,193 | 3,167,083 |
| Stock enabled | 28 | 64 | 92,346 | 6,499 | 1,442.9 | 61,366 / 30,980 | 2,875,541 |
| Alternate control | 31 | 56 | 90,821 | 8,489 | 1,621.8 | 70,544 / 20,277 | 3,215,744 |
| Alternate enabled | 31 | 78 | 109,377 | 7,254 | 1,402.3 | 84,655 / 24,722 | 3,127,702 |

Stock NPC items grew 32 to 40 over 20 grants, pile items 9 to 24 over
eight. Alternate NPC items grew 45 to 60 over 23 grants, piles 11 to 18.
Total assignment grew with item count while peak and mean per item fell
in these samples. The separate room control and retest both passed 828.
Population took 699,879 → 726,082 µs, treasure 35,690 → 33,336,
reset through assignment 743,587 → 770,044, worst frame 827,342 →
853,868 and playable return 2,263,101 → 2,274,224. The reset hitch
remains. The single observation cannot separate timing noise from the
added content and grant validation.

The [independent PCG expectation](../../../tools/special_loot_expectations.py)
checks the extracted prefix and external MAGIC.DEF hash. It computes
1,000 seeds at levels 1 and 10 for each of ten source profiles outside
the game. The [checked fixture](../../../main_project/tests/special_loot_expectations.json)
includes repeats, truncation, arrows and categories. Replaying each new
zero-seed source from its reported start offset checks gold and explains
the changed later draws. Stock WP is six Skeleton and two Archer weapons.
Two AM plus an MI armor explain three random armor pieces. Five CL and
one MI garment explain six clothing items. Four MI rolls include two in
piles. Alternate WP has 18 successes including one Warrior arrow stack,
and nine AM plus enchanted Archer armor. Updating the independent base
widths for continuous powers left the expected file byte-identical.

Stock launch now has 72 domains / 91 resources / 40,524 records, previously
71 / 90 / 40,102. Reconciliation of all 422 additions follows.

| Owner | Delta | Composition |
| --- | ---: | --- |
| readables.works | 92 | 90 works, map rule, reader |
| item.capacity-tender / collections | 1 / 4 | Map exemption, map, recipe, religious and accessory policies |
| item.construction | 230 | 70 ingredients, 20 papers, 20 doses, 91 books/maps, 13 religious, 16 accessories |
| item.equipment | 16 | Gem and jewelry mappings |
| item.loot | 56 | Religious, two mobile profiles, nine alchemy, two readable and 42 regular magic records |
| magic.casting / counter / definitions | 1 / 1 / 21 | Cure-paralysis models and definition, 20 potion providers |

The first stock audit exposed the missing work projection and a generator
fingerprint mismatch. Recomputed the UTF-8 generator input, registered the
adapter and repeated the stock guard. Geography and layout content pins
did not change. Full fresh preparation reported 14.589 s including 2.166 s
for identity, 12.386 s prepare. Construction validation took 3.760 s,
loot 5.46 ms and works 60.35 ms. Classic appearances are checked once
per distinct archive and frame tuple in a validation pass. Validation
remains material. No isolated pre-change full startup timing is claimed.
At 10 versus 100 added books over the 90 stock works, validation was
60.9 / 63.1 ms and 1,000 fixed title reads 4.42 / 4.48 ms. The late
media repair affects content binding, leaving these inventory counts
unchanged. The mod publication and reader checks below cover that path.

On the headless `special` writer the first remote open cost 36.15 ms and
another copy 21.86 ms. On rendered `special` they took 31.85 and 27.76 ms.
Four idle frames kept the inventory generation unchanged. An explicit
render with 25 carried entries and 56 controls cost 53.4 ms. This is a
synchronous redraw cost, not a frame average. One hundred controlled 1 ms
intervals measured 675 / 4,390 µs off/on headless and 687 / 6,867 µs
rendered. Inactive light work exits immediately. Active work uses one
indexed source and at most one water query per interval. The later
enchanted-candle fix adds a readiness check only on an enchanted flame.
Its timing was not isolated. Current Held effects use the existing MAGIC
schedule. The power course advances a maintenance deadline explicitly.
There is no sustained GPU, long-play or high-population timing claim.

## Mod review and repairs

The [fixture definitions and control route](../../../main_project/tests/special_loot_visit.gd)
install `special.loot`, add named pools and a guaranteed Thief supplement,
then apply loose replacements. Additional registrations leave every other
pool unchanged. The actual session checked installed and `@loose` field
provenance and rejected publication while locked. A zeroed Archer yielded
no random gifts and retained its outfit and ammunition. The replacement
plant was 009. The Thief's two Stamina bottles reached the actual corpse,
merged only with matching unknown contents and left one dose after Use.
The loose Holy Candle held 24 units, consumed one every 25 active seconds
and remained waterproof. The Shining power cost seven. The illustrated
edition and fixed Lantern Harbor location used the selected provider and
exact site even at a shared pixel. See the three family reports for
package layouts, omissions, invalid late patches and test identities.

The first mod crossing found that early readable setup could fall back to
the stock edition when MEDIA arrived later. Binding the resolved media
adapter before publication repaired the missing illustration. The 360
owner checks and rendered mod crossing then passed. The alchemy checks
also caught a numeric-versus-String potency error, protected the unknown
bottle appearance and confirmed a bad package is blamed even after an
unrelated loose edit. Missing regular references, wrong bases, invalid
fuel intervals and an unavailable late stage fail validation without
publishing earlier rewards. The live content remains usable.

A final check combined a targeted power and a burning candle. Previously
the first fuel tick made the selection stale. MAGIC now follows the exact
successive ITEM revisions only for that burning unit's unchanged power
during aim and wind-up. Fuel exhaustion cancels an unpaid selection.
The longer fixture also exposed a strike that paralyzed a living defender.
COMBAT had applied the attacker's interruption check to the recipient.
[COMBAT-010](../../design/systems/COMBAT/COMBAT-010.md) distinguishes
attacker interruption from target invalidation. The fix preserves all
other checks. Actual health remained 60 before the fix, then went
60 → 55 → 50 → 45 under paralysis. The fixture also checks the reversed
role. It preserves the pre-strike break, paid strike break and lost
acknowledgement assertions.

## Focused verification and run ledger

Commands are relative to the repository root. Each row gives the exact
suffix below the indicated prefix. The [power](PH-REGULAR-MAGIC-2026-12-20.md),
[reading](PH-SPECIAL-READING-2026-12-20.md) and [alchemy](PH-SPECIAL-ALCHEMY.md)
reports list the independent owner selectors and their earlier limits.
Console headless launches can emit the sandbox certificate-store warning.
The wrappers reject script errors and failed assertions.

```powershell
& ./main_project/tools/review_loot_assignment.ps1 -Headless -Samples
& ./main_project/tools/review_loot_assignment.ps1 -Headless -Special
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_magic_selection.ps1 -Mode headless -Stage item-use-opening
& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus retry
python -B tools/special_loot_expectations.py C:/Games/Daggerfall/arena2
python -B tools/special_loot_expectations.py C:/Games/Daggerfall/arena2 main_project/tests/.runs/loot-assignment-cc87926b653c4542b16ddddcd353ed80/result.json
```

The two Python lines use the local runtime executable. The first
regenerates only the finite expectation file. Under `main_project/tests/.runs/`:

| Prefix | Suffix and result |
| --- | --- |
| loot-assignment- | Samples control `a9de1444dc9c4196b05189285c68c6c6` 753 passed. `56aded1fc1264da2ab96202b263f7387` stale ordinary counts. `cc87926b653c4542b16ddddcd353ed80` 769 passed with independent expectations. |
| loot-assignment- | Special `9bd409aa0bcf47669574f467b4a668b7` 32 passed. `ed385297735e4cc98d252d7eb2e5711c` test-local parse failure. `c35c8cc993084e47874f09157ddd2a6a` 36 passed including missing provider, refusal, exact retry, release, empty award, classic gem pixel hash and damaged 0x101 headers. |
| launch-audit-headless- | `1ef3e2ef5c9a4c058f5ca72c8ea837be` reconciliation failure. `ae18d577cf3b479f8e54df000f72fdf0` 11 passed. |
| magic-selection-headless- | `ef4b29bcea3c4e08b51936f99b02b2d3` 48 passed including physical spellbook reopening. |
| dungeon-treasure-headless- | `0f0c2b3eedf540d6bd1e5453a89d7b85` 148 passed including existing assignment recovery. |
| special-owner-parse- | `05f4117` isolated script checks and current-root maintenance record. |

Use `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus`
followed by the named selector below. The root prefix is
`main_project/tests/.checks/ph-crossing-headless-`. The crossing fixture
records exact source identities, stage result, process status, opening
clock and seed. A reader uses the stage-specific report alongside the writer.

| Focus | Suffix and observations |
| --- | --- |
| room | `25529598c77649f295b54182dfa8b9df` control and `ae94fadc93ac46e68cbf657b12735ec9` enabled, each 828 passed. |
| smoke | `16b24582378b42ef9cce69a9b243999e` failed setup, `ae765a6c582f4e459bc33c7f0dddfa76` isolated TEXTURE.254 and `51ae52ceac564393a1facbe30d586a63` missing spell bindings. `b18b118b598944d3abe17c167a2a4c9b` passed 9 before live rates. DFU TextureFile's 256-byte-stride single frame applies to all 72 flagged records. Unsupported multi-frame layouts remain rejected. |
| special-items | `c05bc481971f490aa9c8381bc330d38e` first transfer rejected a non-plain knowledge key. Explicit String and assignment preflight, then `91769b87480a4789b2065fe86fcba9d8` passed 123. |
| special-stock | `30a766f550294471b7cd8047d3589b01` assumed a free equip. Correct expectation for Held 011 is exactly 200. `010d942dbe464aff978a342356a98b76` passed 42. |
| special | `854e093bf54a486ab40b838104e1565a` first save rejected non-plain bookmark keys. Fixed at write. `317fbfb7800f49a2bb53febd5ca4f1ae` passed 396, with inside, exterior and returned saves. |
| special-mod | `1462747ff0c14e7489e14dfaadce1c26` failed on edition media, 310/311. Replaced by the rendered mod run. |
| special-powers | `38594266cfa5452396cea0b89443e3ed` during cure-definition correction failed publication. `1c0b4443b90849228415830130d00366` 195 and `3dcb7cb8b49246f197cf25bec41459bc` 227 earlier focused checks. |
| special-powers | `a16c1b6eb10645c998e6bf85f303a12c` correctly rejected a fixture offering a religious base in group 1. `6867779d0b05437fb057b4eca89ec2fa` reproduced burning source failure. `0c05864f947e4f05ba16d13ea4ac1f5d` and `b1ae2adfa8594b9ca223ea4392858299` reproduced and isolated interrupted physical damage. `0fe18ffbb89f4a248aa87e76a4319b71` passed 279 after both repairs. |

In unmodified stock, `treasure-71799a…` supplied book 83, `2fd2dc…`
a map and `54029b…` an ingredient and enchanted accessory. Actual Archer
`enemy-5` left `recipe-112080144` and armor 104 with `regular-011`. Direct
Equip kept identity hidden, debited once and produced one Held source.
The control used real acquisition, death settlement and corpus bindings
with controlled approach and lethal input. The other selectors deliberately
force rare draws and Identify success. They use actual actors, power
delivery and inventory controls. Strike checks enter at controlled numeric
D0. They do not prove the whole melee or archery course.

### Rendered checks and cold readers

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus room
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus smoke -TimeoutSeconds 100
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-items
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-powers -TimeoutSeconds 160
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special -TimeoutSeconds 160
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-items -TimeoutSeconds 145
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-powers -TimeoutSeconds 160
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-mod -TimeoutSeconds 200
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special -TimeoutSeconds 205
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun main_project/tests/.checks/ph-crossing-headless-317fbfb7800f49a2bb53febd5ca4f1ae
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus reader -ReadRun main_project/tests/.checks/ph-crossing-rendered-2d676bac1be547c59dd42106dba01db8
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus missing-items -ReadRun main_project/tests/.checks/ph-crossing-rendered-2d676bac1be547c59dd42106dba01db8
```

Windows D3D12 Forward+, Intel UHD Graphics 630. Suffixes under
`main_project/tests/.checks/ph-crossing-rendered-` follow.

| Focus | Suffix | Passing checks |
| --- | --- | ---: |
| special-items | `54d22a290b5b4a0da1197918ff119bee` | 154 |
| special-powers | `a7790901cc524dc5a7a8b08209b48525` | 265 before popup timing, dual-use and paralysis fixes |
| special-mod | `2d676bac1be547c59dd42106dba01db8` | 424 |
| special | `09d7273183214484a270057785604e91` | 414 |
| special-powers | `d0f1766eec3d44e193a2790441785698` | 284 with the new power, exhaustion, combat and rendered popup checks |

`outside` passed 70 reusing the headless writer's unchanged generation.
The initial reader failed on a JSON number in the comparison fixture.
`reader` passed 46 on the rendered mod writer's unchanged generation.
The first comparison expected 42 active bodies. The settled dead Thief
retains no live collision on reconstruction, so the check now requires
41 living bodies plus one settled corpse, explicitly excluding a revived
capsule. These processes compare collected and spent resources, exact
discovery and bookmark, the worn ring's original roll, phase and next
deadline, and the original carried light. Outside, unclaimed contents
and the reopened mixed pile remain dormant through a failed return.
Successful reset retires both without duplicating carried units.

`missing-items` used an isolated copy under the headless prefix. The first
attempt `29f2165df9764d50acb557778e48cf60` expected a later ITEM error.
The actual earlier generation-bundle error was `unavailable_content`.
`e680a0f1e7184f02bf804249e0144945` confirmed that precise boundary with
17 passing checks, unchanged live session, dungeon and random streams.

The last power changes apply only while burning a magical source or
settling an attack against a paralyzed actor. They do not change the
saved data shape, stock membership, ordinary light or reader. The
expanded power fixture and diagnostics run only in `special-powers`.
Reused reader evidence belongs to the writers named above. The 414
checks use controlled selections with stock actions and presentation.
Only `special-stock` asserts the naturally selected contents.

### Visual inspection and review limits

At 1152 × 648 the centered 320 × 200 stock region occupied 864 × 648.
The reader showed The First Scroll of Baan Dar at page 1/15 with intact
title, text, arrows and Exit. The notebook showed the single Moorfield
Cemetery note. Compare `readable-open.png`, `readable-next.png`,
`readable-map.png` and `readable-notebook.png` in the 414-check root.
`before-candle.png` and `holy-candle.png` show warmer stone and weapon
lighting at the same camera. The repaired draw wait captured the actual
centered Shining Wand popup in `power-info.png`. Name, 1500/1500,
250 gold, 0.25 kilograms and Cast When Used – Light fit without clipping.
The independent alchemy and reader reports record control positions,
scale, navigation, Back, focus, pauses, cue timing and mod layouts.

Comparison used the pinned DFU 1.1.1 inventory, reader, Use Magic Item
and quest journal window sources, text, original art and available
captures. No simultaneous Unity run, original executable comparison,
listening test or exact pixel match is claimed. The notebook is scoped
to earned map entries. Some power, condition and fuel labels are still
English. There is no new crafting station, quest interception provider,
service, artifact, coating, travel map, refuelling or campaign expansion.
Racial/career immunity had source review only. The controlled checks
do not certify every resistance, projectile, immersion or content
combination. Human review, the parent and milestone gates stay open.
PH-25, comprehensive feature/project checks, broad regression, stress
and platform sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**.

### Files and retention

The following inventory includes the existing PH and IMP-021 notes
updated in place. It excludes the original, untouched handoff prompt.
All 706 input hashes recorded by the last rendered power run matched
the reviewed game, data and selector inputs. The independent recovery
fixture lost a trailing blank line after its last run. No behavior changed.
The shipped JSON and new JSON examples parse. No stock loot pool names
a `pending.*` provider. Those names remain available for unavailable-provider
tests, including the legacy map failure case.

| Folder | Changed or new files |
| --- | --- |
| `design_docs/development` | `CORPSE_PREPARATION_CONTRACT.md`, `DUNGEON_POPULATION_CONTRACT.md`, `DUNGEON_TREASURE_CONTRACT.md`, `INPUT_DEFAULTS.md`, `ITEM_CAPACITY_TENDER_CONTRACT.md`, `ITEM_COLLECTIONS_CONTRACT.md`, `ITEM_CONDITION_CONTRACT.md`, `ITEM_CONSTRUCTION_CONTRACT.md`, `ITEM_PERSISTENCE_CONTRACT.md`, `ITEM_PROTECTION_POWERS_CONTRACT.md`, `LOOT_ASSIGNMENT_CONTRACT.md`, `MAGIC_OBJECT_UTILITY_CONTRACT.md`, `PHYSICAL_SETTLEMENT_CONTRACT.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `RANDOMNESS_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`, `WORLD_RETRIEVAL_CONTRACT.md` |
| `design_docs/development/evidence` | `PH-REGULAR-MAGIC-2026-12-20.md`, `PH-SPECIAL-ALCHEMY.md`, `PH-SPECIAL-LOOT-2026-12-20.md`, `PH-SPECIAL-READING-2026-12-20.md` |
| `design_docs/development/tasks` | `IMP-021.md` |
| `main_project/content/geography` | `PROVENANCE.md` |
| `main_project/content/items` | `LOOT_PROVENANCE.md`, `PROVENANCE.md`, `accessories.json`, `accessory_equipment.json`, `alchemy.json`, `alchemy_loot.json`, `capacity_tender.json`, `collections.json`, `loot.json`, `magic_loot.json`, `readable_loot.json`, `readables.json`, `religious.json`, `works.json` |
| `main_project/content/magic` | `condition_spells.json`, `counter_costs.json`, `counter_policy.json`, `counter_spells.json`, `defense_spells.json`, `movement_spells.json`, `object_models.json`, `potion_providers.json`, `potion_recipes.json`, `resource_spells.json`, `timed_spells.json`, `utility_spells.json` |
| `main_project/content/move` | `interactions.json` |
| `main_project/content/npc` | `stronghold.json` |
| `main_project/scripts/av` | `creation_art.gd`, `inventory_art.gd` |
| `main_project/scripts/char` | `magic_modifiers.gd` |
| `main_project/scripts/combat` | `archery_native.gd`, `physical_settlement.gd` |
| `main_project/scripts/data` | `alchemy.gd`, `classic_access.gd`, `classic_image.gd`, `counter_rules.gd`, `definition_registry.gd`, `enemy_archetypes.gd`, `geography_inputs.gd`, `interactions.gd`, `item_collections.gd`, `item_construction.gd`, `item_equipment.gd`, `loot.gd`, `magic_loot.gd`, `readables.gd`, `shipped_cache.gd` |
| `main_project/scripts/item` | `collections.gd`, `condition.gd`, `construction_owner.gd`, `enchantments.gd`, `equipment.gd`, `loot_assignment.gd`, `magic_utility.gd`, `persistence.gd`, `portable_light.gd`, `visit_custody.gd` |
| `main_project/scripts/magic` | `casting.gd`, `definitions.gd`, `equipment_powers.gd`, `health_effects.gd`, `native_persistence.gd`, `potion_use.gd`, `timed_effects.gd`, `timed_native.gd` |
| `main_project/scripts/move` | `placement_authority.gd`, `world_interaction.gd` |
| `main_project/scripts/rule` | `seed_derivation.gd` |
| `main_project/scripts/session` | `native_local_provider.gd`, `session_shell.gd` |
| `main_project/scripts/startup` | `provider_boundary.gd`, `startup_shell.gd` |
| `main_project/scripts/ui` | `inventory_classic.gd`, `inventory_info.gd`, `inventory_names.gd`, `inventory_view.gd`, `reading_view.gd` |
| `main_project/scripts/world` | `local_session.gd`, `readables.gd` |
| `main_project/tests` | `catalog_projection_faults.gd`, `dungeon_treasure_alchemy.gd`, `dungeon_treasure_cases.gd`, `enchanted_inventory_cases.gd`, `loot_assignment_cases.gd`, `ph_crossing_cases.gd`, `ph_loot_samples.gd`, `ph_visit_checks.gd`, `readable_cases.gd`, `reading_inventory_cases.gd`, `special_loot_expectations.json`, `special_loot_recovery.gd`, `special_loot_visit.gd`, `stock_composition.gd` |
| `main_project/tools` | `review_dungeon_treasure.ps1`, `review_loot_assignment.ps1`, `verify_ph_crossing.ps1` |
| `tools` | `special_loot_expectations.py` |

The 39 exact roots above are listed in
`main_project/tests/.runs/special-owner-parse-05f4117/retained.json`.
After process exit, activity, path and reparse checks, removed 55 shader
cache files (7,125,128 bytes). The retention marker itself stopped the
last inline audit. A separate read-only verification confirmed all 669
retained hashes (32,987,389 logical bytes before the manifest) and all
55 absences. Kept compact reports, logs, reviewed images, source identities,
mod inputs and native generations in place or existing verified archives.
The separate owner reports account for their own additional roots.
No copied project, export or installed tool was removed. No global run
inventory or size calculation was performed.
