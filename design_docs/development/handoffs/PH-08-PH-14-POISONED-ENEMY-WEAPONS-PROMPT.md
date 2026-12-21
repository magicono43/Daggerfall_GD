# PH-08 / PH-14 — Poisoned enemy weapons in Privateer's Hold

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement one-use poison coatings on eligible enemy weapons in ordinary
Explore Privateer's Hold. Deliver working generation, combat, loot, native
continuation and maintained checks. Finish with a focused mod support review,
fix in-scope findings and retest.**

An enemy can arrive with a poisoned melee weapon. Its first qualifying hit
attempts exposure once. Kill the enemy before that hit and the player can
take the same weapon, equip it and deliver the poison. After a valid attempt
the coating is spent even if the target resisted. Saving, changing hands,
retrying and revisiting cannot give it another dose.

## Scope and starting point

* Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI
  fidelity, read-only inputs, Git and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Prepared at `ed74ad6` on 2026-12-21. Recheck HEAD, local changes, effective
  data, callers and newer evidence first. Preserve user work, active mods
  and real saves. Take the section 4 baseline **before edits**.
* Start with [IMP-019](../tasks/IMP-019.md), [IMP-020](../tasks/IMP-020.md),
  [IMP-021](../tasks/IMP-021.md) and [IMP-034](../tasks/IMP-034.md).
  Follow [PH-08/13](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#population-and-combat),
  [PH-14/16](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery)
  and the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  Use [IMP-017](../tasks/IMP-017.md), [IMP-018](../tasks/IMP-018.md) and
  [IMP-023](../tasks/IMP-023.md) at ITEM and SAVE boundaries.
* Apply [RULE-016-D01–D03](../../design/systems/RULE/RULE-016.md#weapon-poison),
  [COMBAT-010](../../design/systems/COMBAT/COMBAT-010.md),
  [COMBAT-011](../../design/systems/COMBAT/COMBAT-011.md),
  [MAGIC-020](../../design/systems/MAGIC/MAGIC-020.md), NPC-005,
  RULE-003/012–014/017 and the [approved decisions](../../design/GAMEPLAY_DECISIONS.md)
  including PROJECT-DATA-D01 and CHAR-022-D07. Follow the
  [approved GADs](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
* [Higher-level returns](../evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md#real-crossings-and-continuation)
  and [ambient arrivals](../evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#integration)
  now supply real eligible actors. [Batched returns](../evidence/PH-21-RETURN-BATCHES-2026-12-21.md#scheduling-and-lifetime)
  change when ITEM work must finish. [Ordinary poison](../MAGIC_CONDITIONS_CONTRACT.md)
  and [weapon enchantment strikes](../evidence/PH-REGULAR-MAGIC-2026-12-20.md#ownership-and-deliberate-baselines)
  have focused evidence. The [missing step](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
  is the coating on an individual weapon and its settlement on a hit.
  Human review and parent acceptance remain open.

## 1. Establish the stock roll and data

Trace the read-only [DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Follow `Game/Entities/EnemyEntity.cs` SetEnemyCareer / SetEnemyEquipment,
`Game/Items/ItemHelper.cs` AssignEnemyStartingEquipment (1377–1489),
`Game/Utility/Dice100.cs`, `Game/Items/ItemEnums.cs` Poisons,
`Game/Items/DaggerfallUnityItem.cs` poisonType, `Game/EnemyAttack.cs`,
`Game/Formulas/FormulaHelper.cs` CalculateAttackDamage / InflictPoison,
`Game/MagicAndEffects/Effects/Poisons/PoisonEffect.cs` and
`Game/EnemyDeath.cs` CompleteDeath. Record source versions, licensing,
mappings and intentional differences. Keep classic assets external.

After equipping the starting gear, check the **captured player level > 1**
and the actual equipped right-hand melee weapon, including a qualifying
two-handed weapon. Enemy level and item quality do not determine eligibility.
Apply these rules at construction to fixed and random markers in both
selection modes and to real rest and loiter arrivals.

| Stock PH actor | Chance per eligible starting weapon |
| --- | --- |
| Archer, Thief, Warrior, Rogue, Nightblade, Spellsword, Knight, Barbarian | 5% |
| Orc, Centaur | 5% |
| Orc Shaman, Orc Warlord and all other current types | None |

Orc shares [outfit](../../../main_project/content/npc/outfits.json) variant 0
with Shaman. Keep eligibility on the resolved actor/loadout. Trace the
[Thief patch](../../../main_project/content/npc/archer_capabilities.json)
and [stronghold loadouts](../../../main_project/content/npc/stronghold.json).
Leave DFU's absent Orc Sergeant and 60% Assassin case documented for later.
Exclude off-hand items, unequipped gear, carried bows, arrows, ordinary
treasure rolls, replacement weapons and starting player gear.

Use one bounded 0–99 draw, success below 5. Only success draws one
uniform index from eight positions. Cross-check these stable suffixes against
[condition models](../../../main_project/content/magic/condition_models.json)
and [profiles](../../../main_project/content/magic/condition_profiles.json).
Stock `inflict-poison-<suffix>` resolves to `poison-<suffix>`.

| Classic ID | Suffix | Classic ID | Suffix |
| --- | --- | --- | --- |
| 128 | nux-vomica | 132 | somnalius |
| 129 | arsenic | 133 | pyrrhic-acid |
| 130 | moonseed | 134 | magebane |
| 131 | drothweed | 135 | thyrwort |

IDs 136–139 are outside this pool. Select the specific exposure once.
Keep onset, duration and payload draws with MAGIC at their proper times.
Provide replaceable, typed defaults for eligibility, level gate, chance,
ordered pool and supported trigger/consumption policies. Use stable
references, validated bounds and deterministic precedence. Preserve
unmodified loadouts and support opting out. Reject invalid references,
non-poison bindings and unsupported combinations before publication.

## 2. Keep the dose with its weapon

Paths beginning `scripts/` and `tests/` are under `main_project/`.

* Follow [NPC construction](../NPC_CONSTRUCTION_CONTRACT.md) through
  `scripts/data/enemy_archetypes.gd`, `scripts/npc/enemy_construction.gd`
  (`_outfit`, `_advance`, `register_return`) and
  `scripts/session/session_lifecycle.gd` (`enemy_random_source`).
  Use the authorized `npc-generation` source, including its covered branch.
  No coating draws on ineligible actors, inspection, rejected equipment,
  re-equip, death or load. Retain a failed chance or selection only until
  assignment and acknowledgement finish. Account for shifted downstream
  generation draws. Keep marker selection, loot and MAGIC streams distinct.
* ITEM owns the unspent dose on the exact typed possession. Compare a
  validated per-item state extension with a separate owner lookup and
  choose the smallest coherent design. Bind the resolved exposure and
  compatibility information. No shared template mutation, actor-wide buff,
  arbitrary metadata bypass or boolean that picks a poison later. Only
  authorized construction may attach it. Validate identity, custody,
  current hand and revision before mutation. Invalidate affected projections
  and keep item/equipment revisions coherent with wear, breakage and powers.
* Trace [construction](../ITEM_CONSTRUCTION_CONTRACT.md),
  [collections](../ITEM_COLLECTIONS_CONTRACT.md),
  [equipment](../ITEM_EQUIPMENT_CONTRACT.md) and [persistence](../ITEM_PERSISTENCE_CONTRACT.md).
  Check `scripts/data/item_collections.gd`, `scripts/item/construction_owner.gd`
  (including ordinary encounter eligibility), `scripts/item/equipment.gd`,
  `scripts/item/condition.gd`, `scripts/item/persistence.gd`,
  `scripts/item/native_state.gd` and `scripts/item/visit_custody.gd`.
  Preserve an unspent dose through
  [corpse preparation](../CORPSE_PREPARATION_CONTRACT.md), Take,
  [direct Equip](../evidence/PH-LOOT-EQUIP-2026-12-20.md#operation-and-lifetime),
  unequip, drop and pickup. Check [refused equipment](../evidence/PH-LOOT-REFUSALS-2026-12-20.md),
  stacking, stale requests and reset. Removal retires the dose with the item.
  Keep enchantment state independent. Reject unsupported combinations explicitly.
* On [PH-21 return](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
  finish each actor's ITEM delivery before `settle_enemy_construction` and
  the next yield. Keep provisional items and RNG private across pauses.
  Exercise `scripts/world/dungeon_visit.gd` rollback, exact retry, changed
  inputs and retirement. No exposed provisional dose, new roll on identical
  recovery, live stream advance on rollback or reuse of failed item IDs.
  A genuinely new assignment can roll again. Carried weapons keep their state.

## 3. Settle exposure and consumption together

1. Trace actual enemy melee, player melee with the recovered weapon and
   supported infighting into [physical settlement](../PHYSICAL_SETTLEMENT_CONTRACT.md#owner-mutations-and-commitment-order).
   Inspect `scripts/combat/physical_settlement.gd` `capture_source`,
   `_numeric_context`, `_component`, `_effect`, `_wear` and `release_target`, plus
   ITEM `equipment.combat_sources`. Check the **selected weapon route**
   and original live source. The right-hand restriction applies at generation.
   After looting, follow the weapon in either legal attack hand.
   A Centaur can prefer its natural attack.
   Misses, material failure, zero damage, fists, natural attacks, arrows,
   spells, door bashes, previews and canceled contacts leave the dose intact.
2. Use positive final resolved physical damage **D0** before health
   saturation. Settle coating during payload, then wear, applicable
   [enchantment strike](../../../main_project/scripts/item/enchantments.gd),
   primary physical intake and reaction. Overkill or a later Dp change
   cannot revise eligibility. Recheck validity between phases. Handle
   immediate incapacitation, death and breakage without repeating earlier
   work. A critical hit, several contacts or a cleave cannot multiply doses.
3. Reuse [MAGIC contact admission](../MAGIC_CONDITIONS_CONTRACT.md#creature-contacts)
   via `scripts/magic/condition_contacts.gd`, `scripts/magic/conditions.gd`
   and `scripts/magic/conditions_native.gd`. The current
   `scripts/data/condition_contact_capabilities.gd`
   qualifies monster strikes. Provide a narrow, validated weapon payload
   path without broadening unrelated permissions or moving rat/bat disease.
   Check `scripts/data/condition_rules.gd` and the [contact bindings](../../../main_project/content/magic/condition_contacts.json).
   Preserve exact dispatch and release proofs. Guard the empty-payload
   optimization in `_component`. No extra hit-time 5% roll, creature
   frequency draw, synthetic cast or spell interception.
4. Apply susceptibility, immunity and compound poison ward in owner order,
   then one applicable RULE-017 binary save. Zero retained rejects exposure.
   Any positive result admits the full effect. No blanket level-one target
   immunity. Redundant same-profile exposure cannot reset or reroll the
   incumbent. Preserve independent types, hidden onset, calendar ticks,
   repair, cure and attribution after the source leaves. Respect the
   existing NPC fatigue-depletion refusal for Somnalius under CHAR-022-D07.
   Preserve nondepleting NPC fatigue effects. Surface unsupported delivery
   explicitly. Preserve player exhaustion and its physical handoff.
5. A settled accepted, resisted, immune or redundant attempt spends the
   original dose once. A missing provider, stale identity or technical
   failure cannot count as resistance. Bind attack, component, target,
   possession and dose. If MAGIC commits before ITEM acknowledgement,
   resume only the outstanding step. Prevent reuse, transfer or SAVE across
   a half-settled attempt. Never clear a replacement, even of the same type.
   Release pending work after the last required consumer or safe retirement.
6. Follow [state lifetime](../STATE_LIFETIME_POLICY.md). Specify owner,
   purpose, consumers and release for new records. Save settled ITEM state
   and current MAGIC effects independently. Validate content, ownership and
   source signatures before publication. Preserve supported attack recovery
   and dormant custody. No replay, spent-dose history, RNG snapshot or
   legacy migration. Failed loads leave the live session intact.

Keep brewing, player-applied coatings, poisoned ammunition, new enemies,
new status or inventory indicators, addiction and transformations outside
this assignment. Preserve existing stock disclosure and cure behavior.

## 4. Measure and verify

Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
From the repository root in PowerShell 7 take a matched pre-edit and
post-integration sample using the [crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1).

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus high-classic
```

Match [B9](../evidence/PH-21-RETURN-BATCHES-2026-12-21.md#matched-stock-measurements).
Use Godot 4.7.2, 60 FPS, disposable cold user storage, same import cache,
32 zero seed bytes, DATA opening clock, stock L1 alternate → earned L16
classic, one ambient gate, actual arch both ways, normal observers and
no extra capture or competing workload. Record each exact
`main_project/tests/.checks/ph-crossing-headless-<guid>/`,
`source-identity.json`, `high-classic-fixture.json` and
`high-classic-result.json`. Compare actor work, worst frame and time to
playable separately. Keep 42 sources, eight piles and ordered publication.
Investigate shifted gear and health draws separately from timing.

Generation runs once per new actor. Hits and ITEM projections recur.
Keep checks proportional to the selected weapon and current operation.
Compare uncoated and coated contacts with fixed inputs and useful outcomes.
Check idle inspection for zero draws and no growing pending work. Avoid
inventory or catalog scans per contact. Check full-composition startup
when changing shared publication. For changed shipped domains, resources
or record counts run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile the reviewed inventory under AGENTS.md.

### Focused acceptance

Start with small selectable setup, schema and owner checks. Stop dependent
assertions on fixture failure. Add maintained selectors and input identities
where needed. These existing checks cover adjacent behavior only.

```powershell
& ./main_project/tools/verify_magic_conditions.ps1 -Mode headless -Stage contact-ward-poison
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-centaur
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus loot-equip
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus high-retry
```

* Independently verify the ten eligible PH types, L1/L2 boundary, absent
  hand, shared variant, chance draws 4/5, all eight indices and exact draw
  counts. Extend [the return fixture](../../../main_project/tests/ph_return_cases.gd).
  In stock L16 classic expect **21 eligible rolls** with intact outfits.
  The [fixed sources](../../../main_project/content/scenarios/ph_geometry_layout.json)
  include three Thieves, one Orc and one Archer. The random markers add
  ten Archers and six Spellswords. The Vampire is ineligible. A 5% chance
  promises no particular number of successful rolls. Demonstrate one
  reproducible stock success. Use deterministic fixtures for rare branches.
* Exercise actual higher-level re-entry, a real ambient arrival and a
  landed enemy hit. In a separate encounter kill before use, retrieve
  through the loot UI, equip and hit a susceptible NPC. Check identities,
  HP, wear, one exposure and a second unpoisoned hit. Include natural
  preference, source swap, immunity/ward, redundancy, breakage and an
  immediate payload. Verify that an ordinary enchantment strike and a
  rat or bat contact still follow their own paths. Check hidden onset
  through a real tick and cure.
  Use [condition cases](../../../main_project/tests/magic_conditions_cases.gd)
  and [loot cases](../../../main_project/tests/ph_population_loot_cases.gd).
* Inject lost acknowledgements after assignment, MAGIC admission and ITEM
  consumption. Repeat callbacks, cancel a paused return, retry, and check
  release without extra exposure, damage, costs or draws. In a fresh
  process restore an unused dose on a weapon, then separately restore
  a spent weapon with pending onset or active poison on the target.
  Include a source that has died or retired. Check an
  incompatible binding and corrupt ITEM state. Crossing `-Focus returned`
  and `-Focus outside` take `-ReadRun` with the exact writer directory
  containing `crossing.json`. The outside reader also re-enters.
* Run independent headless and rendered commands for affected play.
  Inspect loot, actual combat cues and [Status](../STATUS_INFO_CONTRACT.md).
  For any UI or text change first trace DFU inventory, HUD and status
  behavior, localized resources and dismissal. Compare stock renders at
  like scale, input, focus, timing and sound. Do not reveal a hidden
  poison name or countdown through an item tooltip or feedback.

## 5. Finish with a mod support review

Run [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after implementation. **Repair in-scope issues and rerun affected checks.**

* In disposable roots exercise an installed override with a guaranteed
  eligible weapon and one distinctive supported poison. Then change the
  winner with a loose override. Trace discovery, precedence, validation,
  atomic publication, content locking, actual equipment, admission,
  consumption, looting and cold restore. Check disabling, reordered or
  expanded pools, supported trigger/consumption edits and an unrelated
  loadout. Verify actual changes without altering the underlying spell,
  disease or enchantment definitions for other users.
* Reject malformed odds, broken references, incompatible sources and
  unsupported recipient or effect contracts. Break a reference in A and
  patch an unrelated field in B. Check attribution, recovery retaining B,
  prior publication integrity and stale preparation invalidation. Check
  a supported expansion at publication and consumption. Document a
  working example, trust boundaries and limitations.
* Update affected PH, IMP and owner records, NPC mod guidance and loot
  provenance. Report changed files, source decisions, commands, fixture
  identities, expected/actual results, costs, findings, repairs, remaining
  risks and a short human route. Reuse unaffected [condition evidence](../evidence/MAGIC-CONDITIONS-2026-12-10.md#focused-reports)
  and [return evidence](../evidence/PH-21-RETURN-BATCHES-2026-12-21.md#focused-run-ledger)
  with original identities and limits. Identify invalidated observations,
  batch fixes and repeat only affected checks. Preserve compact evidence
  and unique inputs. [Clean](../RUN_ARTIFACT_CLEANUP.md) only this task's
  exact inactive output roots. Leave changes uncommitted.
* PH-25, comprehensive qualification, broad regression, performance and
  platform sweeps, and Windows debug/release exports remain **deferred,
  awaiting explicit user instruction and authorization**. Leave whole-slice,
  parent and milestone acceptance to the user.
