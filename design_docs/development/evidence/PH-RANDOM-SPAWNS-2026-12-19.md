# Variable opening enemies in Privateer's Hold · 2026-12-19

This records the initial implementation of the alternate table. The
[subsequent preference](PH-ENEMY-SELECTION-SETTING-2026-12-19.md) makes
this branch opt-in and restores the [earlier opening](PH-LEVEL-ONE-POPULATION-2026-12-19.md)
as the default. The results below describe the earlier alternate-only build.
The 25 fixed markers, coordinates, dry environment and 17 random source
addresses from that audit still apply. The [owner contract](../DUNGEON_POPULATION_CONTRACT.md)
and [mod examples](../../../main_project/content/npc/README.md) describe the current interface.

## Why the same dungeon can produce different results

The installed DFU settings had `AlternateRandomEnemySelection = True`.
The pinned `Resources/defaults.ini.txt` sets it to false. Only the relevant
settings were read. No player settings, classic data or reference files
were changed. Source paths below are relative to
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets`.
See the [DFU MIT notice](../../../main_project/content/npc/DFU_LICENSE.txt).
Classic career, layout, textures and audio remain external Bethesda data.
This comparison uses local source and configuration, without running
Unity or the original executable.

* `Scripts/Utility/GameObjectHelper.cs` and `RDBLayout.cs` lines 436–542
  separate fixed 199/16 from random 199/15 flats. Fixed types use the
  low magnitude byte. All 25 are in S0000999.RDB. They include eight Rats,
  six Giant Bats, three Thieves, three Imps, three Skeletal Warriors,
  one Orc and one Archer.
* With alternate selection off, DFU seeds its classic tables from the
  dungeon LocationId 50050. Positive marker flags reuse those slots.
  That explains the earlier fixed level 1 occupants. The exterior key
  50049 is a different identifier.
* With alternate selection on, `Scripts/Internal/DaggerfallDungeon.cs`
  lines 41 and 296–317 supply variance 4, clamped level / 20 power and
  a time seed per block. `Utility/RDBLayout.cs` lines 1290–1356 choose
  the land table for these dry markers, truncate the power times the
  table length, clamp both ends and roll the inclusive range on each
  marker. For level 1, 20 entries give base 1 and indices 0 through 5.
  `Utility/RandomEncounters.cs` lines 91–99 name Warrior, Rogue, Rat,
  Grizzly Bear, Archer and Nightblade in that order. Each has probability
  1/6 at each marker. A game may repeat types or omit one entirely.
* The [shipped table](../../../main_project/content/npc/caster_population.json)
  uses six weights of 1 and `source`. WORLD uses the authorized session
  stream in stable source order. Normal new games obtain 32 bytes of OS
  entropy. This preserves the distribution without copying Unity's exact
  PRNG or clock timing. No level-dependent regeneration, higher-level
  return, water distribution or new preference control was introduced.
  Ambient rest rules and tables are separate. They share the population
  stream, so a fixed seed advances by 17 more logical draws before rest.

## Warrior

[Stronghold](../../../main_project/content/npc/stronghold.json) adds mobile
144 using CLASS16.CFG (SHA-256
`0bcc15434b887eae2f1f209a7cd6f9eb6779cff5052f532072ce84f52dce78ff`).
The career supplies the eight attributes and 20 HP per level. DFU
`EnemyBasics.cs` lines 2136–2163, `EnemyEntity.cs` lines 291–347,
`DaggerfallMobileUnit.cs` lines 218–242, `FormulaHelper.cs` lines
2814–2827 and 2895, and `ItemHelper.cs` lines 1377–1476 inform class
behavior, team, equipment variants 0/1, weight, language, melee and
ranged attacks. The new visual profile uses existing archive 488 images.
Each of the three melee sequences has one damage opportunity.

The project uses the existing male human and dry ground policies, a
representative male voice, a short bow with eight finite arrows, ordinary
human remains and the class soul metadata convention. It does not grant
class Soul Trap eligibility. `LootTables.cs` key T supplies 20–80 gold and
weapon and armor chances. The ordinary subset omits the unsupported 1%
magic-item chance and special supplements. The original T row remains
available unchanged. The new archetype participates in ordinary relevance
scheduling. No new runtime provider or dependency was needed.

## Current state and release

LOC keeps stable placed-source identities and resolves all possible bodies
for preflight. WORLD stores the chosen type, source and actor association
for the visit. It retains the outstanding choice only until delivery or
retirement. NPC, CHAR, ITEM and MOVE keep the actual actors, stats, gear
and bodies. AV prepares distinct assigned spells for the session. Native
restore checks source, profile, membership and NPC links and hydrates those
facts with no new selection. Independent assignments have slot index −1.
Save schemas are unchanged. Previous saves under the old resolved profile
can fail the content and population guards. No migration or reroll fallback
was added.

## In-game observations

Godot 4.7.2 stable ed1daf0bf on Windows, source base 4cd4d65 plus these
edits. Each launcher records its source, configuration and fixture identities
under its own run root. The selected MAPS.BSA and BLOCKS.BSA hashes start
with 8b5550bf and 6f5a4c8d. Tests use the regular Explore entry and
controlled initialization material. The
[Stronghold checks](../../../main_project/tests/ph_stronghold_cases.gd)
read MAPDITEM.017, derive expected types independently from sorted effective
records and the labeled stream, then inspect WORLD, CHAR, MOVE, ITEM and AV.

| Seed material | Warrior | Rogue | Rat | Bear | Archer | Nightblade |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 zero bytes | 3 | 1 | 3 | 2 | 3 | 5 |
| 01 then 31 zero bytes | 5 | 3 | 2 | 2 | 3 | 2 |

These counts cover the 17 random positions only. Fourteen changed type.
Placement 00003 record 00000 changed from Bear to Warrior. On the first
seed the two flag 4 markers at placement 00004 records 00000 and 00001
became Rogue and Nightblade. All 25 fixed types and all 42 source locations
matched their raw markers on both seeds. The tests check horizontal error
below 1 mm and feet within 2 cm of the first floor, or unchanged flying
height. Counts are observations of these seeds, never quotas.

* The retry stage called MOVE's full grounding check for every one of
  six possible bodies at each of 17 original markers before the selected
  actor was committed. All 102 checks passed. The real occupant was
  committed once. Interrupting construction after physics on the first
  random marker retained its choice through recovery. Exactly 17 logical
  draws were consumed. Fixed physics and ITEM recovery checks still passed.
* The native writer and an independent reader agreed on current actor and
  owner state. The reader consumed zero population rolls and emitted no
  activation, availability or death replay. Rejected changes included an
  out-of-pool occupant and another legal type paired with the original NPC.
  Fire and cold spell resources were ready before combat.
* The second seed gave identical types and positions headless and rendered.
  Inspected Warrior, Rogue, Nightblade and Bear at their actual markers with
  the review camera and light at 1152 × 648, D3D12 Forward+, Intel UHD 630.
  No traversal or screenshot comparison to a running Unity instance is
  claimed. In the subsequent controlled corridor, the Rogue shot after
  30 ticks. The first Warrior was pacified on contact and made no tactical
  choice. A hostile Warrior shot after 120 ticks. The Bear resolved three
  components from one attack (3, 7 and 1 HP). The earlier six- and
  twelve-second checks expected the peaceful Warrior to attack and failed.
  The corrected test respects pacification and still requires a real shot.
  This fixture-only change does not affect the writer or reader.
* With 17 opening draws, a zero seed no longer exercises the original rest
  interruption. The encounter fixture now supplies 0b0f then 30 zero bytes.
  One Rat appeared at 13.238 m, after 70 minutes and one credited hour,
  leaving all authored positions intact. No rest policy changed.

## Mod support review

The same profile ID, `data.npc-archetypes-v1` capability and marker IDs
remain available to shipped, installed and loose content. The resolved
candidate list supplies preflight requirements and actual NPC construction.

1. The legacy Nightblade package used to inherit flag correlation. Its
   mapped array alone would become invalid under the new independent
   default. The adapter now infers `classic-flags` for mapped patches
   omitting that field and attributes both fields to that file. The
   unchanged package passed the original location-seeded oracle with
   its flag 3 substitution, all 42 positions, zero population draws and
   a real Nightblade bow release. An explicit incompatible policy rejects.
2. A missing candidate could blame the last contributor even when it only
   annotated the record. A focused rejection now traces the array
   contributor. Explicitly omitting that installed file restored stock
   candidates while keeping the loose provenance edit. Zero weights,
   duplicate types, wrong kinds, missing, mixed and duplicate flags and
   unsupported body, weapon and loot inputs failed publication. The
   following valid rebuild succeeded. The later diagnostic change
   affects invalid references only, so the earlier fit evidence applies.
3. A second profile test published installed weights and a higher-priority
   loose 3:1 Orc/Thief array. The resolved independent sources produced
   12 Orcs and five Thieves. The modded fixed type, disabled source, body
   radius, loadout and visual scale reached the game. Editing the loose
   file after publication did not alter the active profile. Weight-only
   patches inherit the current correlation. Authors relying on a shared
   weighted result should request `classic-flags` explicitly.
4. The controlled Shaman fixture now explicitly requests shared weighted
   rolls. Both flag 6 sources received Shamans as before. This historical
   fixture does not add Shamans to the opening pool.

## Cost observations

One headless writer per row using the same Godot executable, full adapter
composition, seed zero, 42 actors and 60 Hz cap. Times in milliseconds.
The earlier 89899c run is retained evidence from the previous audit.
Builds also differ in automap work, so the comparison does not isolate
a single cause.

| Writer | Folder | Entry total | Entry preparation | 1,680 point reads | 13 updates | Max update |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Earlier fixed flag table | 13488.6 | 2794.0 | 1496.8 | 19.61 | 88.60 | 15.66 |
| Independent opening | 13713.0 | 3381.1 | 1802.4 | 18.71 | 81.96 | 15.58 |

Entry grew by 587 ms, including 306 ms more preparation. The current
mapped Nightblade package took 3015 ms total and 1658 ms preparation
with the same seed, and the second stock seed took 3360 and 1742 ms.
Package publication here took 15655 ms with that package and 15820 ms
with the installed and loose Orc/Thief edits. These are single-run
observations with different rosters. The latter test disables one fixed
source and entered in 2670 ms with 41 residents.

Preflight prepares the complete reachable visual set once per type,
now up to eleven distinct types instead of nine. Fresh AV binding
reuses compatible prepared classic images. The first seed prepared
146273 assigned spell pixels versus 80077 before. The extra bodies,
gear and cold media are supported without skipping required checks.
Independent selection avoids walking previous sources (otherwise
561 previous rows across 17 choices here). Correlated weights stop at
the first matching assignment. No per-frame selection or persistent
draw history was added. Combined movement, enemy combat and spell AI
time in the 13 quiet updates measured 1.84 ms versus 2.13 ms previously.
Entry cost remains sensitive to roster and media. No worst-case or
frame-rate guarantee is inferred.

## Stock inventory and coverage

The first stock audit reported exactly ten new records, no added domains
or resources. Three NPC records cover archetype, body and loadout. One
each covers AV profile, melee attack, physical model, remains and soul.
Two more cover the ordinary loot table and profile. Feedback and relevance
patch existing records. Reviewed counts are now 70 domains, 88 resources
and 40057 records. The audit also exposed a pre-existing missing
`loc.automap` case in the catalog projection test registry. Added a
missing-frame fault to that registry. The stock check verifies registration.
No automap runtime changed. The full projection suite was not run.

The negative publication stage exercises the real registry and startup
controller. The gameplay checks use isolated profiles, classic source
guards, actual providers, direct source launch and controlled clocks.
The local certificate store warning and stock launch ObjectDB exit
warning were already present in the earlier stock audit 612157.
No script failure is counted as a pass.

The table below lists exact roots relative to `main_project/tests/.runs/`.
Use `main_project/tools/verify_ph_population.ps1` with the listed focus and
mode from the name. The Shaman check adds `-AIDetails`. Use
`profile_launch.ps1 -Mode headless -Stage stock` for the launch rows and
`verify_ph_rest.ps1 -Mode headless -Stage encounter` for rest. Each run
keeps source identities, configuration, logs, results and applicable
captures in place. Trials are failed runs. The rendered cold reader
uses the verified headless writer generation from a1b55e.

```text
launch-audit-headless-fc0390b21af449ae939ec951f64d0bd5     stock              trial
launch-audit-headless-8ce92d8937a64694a81c55b1ffb358c2     stock              pass 11
ph-population-headless-354a6b42f6924b4289fd08962a2e0edb    retry              pass 431
ph-population-headless-6207fc5077094536ad07b65cdd608e16    definitions        pass 29
ph-population-headless-a1b55ec6a05f490bbf88587757a37a81    native             pass 697 + 308
ph-population-rendered-958bb6ccc2c345e794bed4111d17ffe7    stronghold         trial
ph-population-headless-1b94339b1a744dfb83347f8262b11e77    stronghold         trial
ph-population-headless-3e85c288d2f240e192787269fcb901a0    stronghold         pass 576
ph-population-rendered-4275869e3a484dcb983632bb9de171c5    stronghold         pass 603
ph-population-headless-d24c7260702e41cca34c9a0e69eb71e7    nightblade         pass 529
ph-population-headless-e9d26a53054b44c7b2dba198374a2932    mod                pass 173
ph-rest-headless-93c2487c860f405bb5c7325ee4acc0b1          encounter          pass 60
ph-population-headless-1c1696dd8b21456ab51e54a7f63ae436    shaman-pair-stock  pass 30
ph-population-rendered-59b824fd60c74d79806e513389ac53d6    reader             pass 311
launch-audit-headless-ae82710f427449cf9bf37a0824ecd64f     stock              pass 11
```

Verified compaction receipts and archive digests for these 15 inactive
roots. The launchers and task cleanup released 150 disposable files
(196592527 logical bytes), preserving 120 non-cache inputs in verified
archives, plus reports and applicable captures. No copied build was
created and no historical storage was swept. Global size unmeasured.

## Limits

The older standalone archery assertion now counts the single fixed
Archer even if others are rolled. Updated the flight trait expectations
for Warrior Speed and Bear door behavior and the flight mod label.
These adjacent courses were inspected without running the archery or
flight suites. Historical back-room and distant Orc door fixtures assume
random border Orcs that were already absent from the previous level 1
pool. They remain separate fixture work. No gameplay Orc was added to
the DFU table to satisfy those assumptions.

Comprehensive PH and project regression, broad performance and platform
checkpoints, and Windows debug and release exports remain **deferred,
awaiting explicit user instruction and authorization**. No PH-21 reset,
quest claims, older save migration, parent IMP or milestone acceptance
is inferred.
