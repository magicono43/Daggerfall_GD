# Privateer's Hold at level 1 · 2026-12-19

User scope is the playable fresh level 1 opening, default DFU selection,
plus a Nightblade available to mods. This follows the [earlier enemy
audit](PH-ENEMY-CONSISTENCY-2026-12-19.md) at 8659592. Its weighted
population and lone Archer describe the earlier build. Higher-level
returns, rest tables, water encounters, alternate selection, new world
tables and PH-21 are outside this change.

## How the 42 positions were checked

Read-only sources were the selected classic ARENA2 and
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets`.
DFU source and mappings are MIT, see [attribution](../../../main_project/content/npc/DFU_LICENSE.txt).
Classic bytes, images and sound remain external Bethesda data. The comparison
uses DFU source and the selected archives, with no Unity process or original
executable comparison.

* `Resources/defaults.ini.txt` defaults AlternateRandomEnemySelection to
  false. `Scripts/Utility/GameObjectHelper.cs` installs fixed then random
  markers. `Utility/RDBLayout.cs` lines 436–542 and 1364–1558 use 199/16
  low magnitude byte, 199/15 slot flags and SoundIndex for spawn distance.
  All opening sources are dry. The 25 fixed markers have zero gender
  flags and already had the correct mobile identities. The project keeps
  its declared male human art and equipment body. DFU can vary appearance.
* `API/MapsFile.cs` and MAPS.BSA element MAPDITEM.017 (ordinal 69)
  distinguish the **exterior key 50049** at directory index 30 from
  the **dungeon LocationId 50050**. The element starts at byte 10578,
  has two door records, and its header starts at 10594. Read little-endian
  u16 at header +33. `RDBLayout.AddRandomEnemies` seeds DFRandom with
  the latter value for each block. The earlier [P1 trace](PH-07-P1-DFU-TRACE-2026-12-06.md)
  used the wrong ID. The exterior seed would put Nightblades in the
  opening.
* `Utility/RandomEncounters.cs` HumanStronghold (type 2) starts with
  Warrior, Rogue, Rat, Grizzly Bear, Archer, Nightblade. At level 1 the
  inclusive 1–100 roll uses columns 0–3 above 95, 0–2 from 81 to 95, and
  0–5 otherwise. `API/DFRandom.cs` uses an inclusive column draw too.
  The first seven of 256 dry draws are Warrior (unused slot 0), Rogue,
  Rat, Rogue, Archer, Rat, Grizzly Bear. The 17 nonzero flags use slots
  1–6 respectively 3, 3, 1, 5, 3 and 2 times. The later water draws
  cannot affect those results. Project session seeds still affect
  health and gear.
* DATA ships just these six resolved bindings in `ground-melee-baseline`.
  A [maintained test](../../../main_project/tests/ph_stronghold_cases.gd)
  rederives all 256 land draws from the selected MAPS header, pairs
  each effective source with its WORLD selection and actual MOVE body,
  checks horizontal displacement below 1 mm, and checks unmodified
  flight centre or feet within 2 cm of the first static floor below
  the marker. Positive flag bindings avoid gameplay RNG calls, extra
  file reads on entry and permanent encounter tables.
* As a separate cross-check, read MAPS.BSA and BLOCKS.BSA directories
  and the raw objects at the writer's 42 addresses. Checked type 3,
  position at object +8, flat payload pointer at +21, texture, flags,
  magnitude and distance byte. For grid (gx, gz), raw (x, y, z) becomes
  (2048 gx + x, −y, −2048 gz − z) × 0.025 metres. All 42 saved X/Z
  pairs match to 0.00001 m. No local alternative was used. The table
  shows zero-based RDB record suffixes, not allocated actor IDs. Y at
  the marker is distinct from the grounded capsule centre.

| RDB | Record | Type or flag | Enemy | Marker X, Y, Z in metres | Body centre Y |
| --- | ---: | --- | --- | --- | ---: |
| S0000999.RDB | 001 | fixed 15 | Skeletal Warrior | 13.500, 45.825, -17.500 | 45.756 |
| S0000999.RDB | 002 | fixed 138 | Thief | 11.075, 33.025, -6.875 | 32.906 |
| S0000999.RDB | 003 | fixed 3 | Giant Bat | 3.225, 33.825, -19.025 | 33.825 |
| S0000999.RDB | 004 | fixed 7 | Orc | 20.425, 26.725, -5.075 | 26.531 |
| S0000999.RDB | 005 | fixed 141 | Archer | 19.225, 13.825, -5.675 | 13.706 |
| S0000999.RDB | 006 | fixed 3 | Giant Bat | 3.525, 8.225, -19.275 | 8.225 |
| S0000999.RDB | 103 | fixed 3 | Giant Bat | 31.675, 39.425, -25.475 | 39.425 |
| S0000999.RDB | 107 | fixed 0 | Rat | 47.750, 42.625, -11.250 | 42.031 |
| S0000999.RDB | 108 | fixed 0 | Rat | 37.825, 39.425, -15.300 | 38.831 |
| S0000999.RDB | 109 | fixed 1 | Imp | 41.725, 39.575, -12.850 | 39.575 |
| S0000999.RDB | 110 | fixed 0 | Rat | 33.850, 39.425, -3.175 | 38.831 |
| S0000999.RDB | 111 | fixed 3 | Giant Bat | 41.525, 13.825, -16.825 | 13.825 |
| S0000999.RDB | 112 | fixed 15 | Skeletal Warrior | 40.225, 26.175, -19.075 | 26.557 |
| S0000999.RDB | 113 | fixed 0 | Rat | 32.675, 13.825, -3.775 | 13.231 |
| S0000999.RDB | 114 | fixed 0 | Rat | 35.875, 13.825, -10.175 | 13.231 |
| S0000999.RDB | 115 | fixed 1 | Imp | 41.225, 7.425, -21.600 | 7.425 |
| S0000999.RDB | 116 | fixed 3 | Giant Bat | 48.425, 7.875, -12.725 | 7.875 |
| S0000999.RDB | 117 | fixed 0 | Rat | 26.000, 0.600, -12.775 | 0.431 |
| S0000999.RDB | 213 | fixed 1 | Imp | 18.775, 33.025, -47.325 | 33.025 |
| S0000999.RDB | 214 | fixed 0 | Rat | 15.275, 20.225, -43.075 | 19.631 |
| S0000999.RDB | 296 | fixed 15 | Skeletal Warrior | 33.075, 45.825, -45.250 | 45.756 |
| S0000999.RDB | 297 | fixed 138 | Thief | 31.725, 45.825, -33.400 | 45.706 |
| S0000999.RDB | 298 | fixed 3 | Giant Bat | 28.375, 14.625, -34.975 | 14.625 |
| S0000999.RDB | 299 | fixed 138 | Thief | 34.725, 1.025, -38.475 | 0.906 |
| S0000999.RDB | 300 | fixed 0 | Rat | 37.125, 7.425, -33.675 | 6.831 |
| B0000009.RDB | 000 | flag 2 | Rat | -29.775, 32.575, -10.725 | 32.432 |
| B0000009.RDB | 017 | flag 4 | Archer | -28.050, 29.000, -47.950 | 28.928 |
| B0000009.RDB | 027 | flag 6 | Grizzly Bear | -1.825, 13.350, -29.325 | 13.519 |
| B0000006.RDB | 000 | flag 1 | Rogue | 9.675, 13.350, 33.700 | 13.706 |
| B0000006.RDB | 014 | flag 5 | Rat | 48.050, 32.575, 43.350 | 32.432 |
| B0000006.RDB | 024 | flag 2 | Rat | 7.925, 19.750, 22.400 | 19.631 |
| B0000006.RDB | 025 | flag 6 | Grizzly Bear | 11.200, 32.575, 8.225 | 32.720 |
| B0000006.RDB | 054 | flag 3 | Rogue | 43.975, 13.400, 16.175 | 13.706 |
| B0000003.RDB | 000 | flag 4 | Archer | 60.825, 13.325, -17.700 | 13.705 |
| B0000003.RDB | 001 | flag 4 | Archer | 74.875, 13.350, -22.500 | 13.706 |
| B0000003.RDB | 016 | flag 1 | Rogue | 86.675, 13.375, -2.025 | 13.707 |
| B0000003.RDB | 028 | flag 4 | Archer | 58.900, 32.550, -40.275 | 32.906 |
| B0000003.RDB | 029 | flag 2 | Rat | 68.475, 16.625, -47.900 | 16.432 |
| B0000012.RDB | 000 | flag 5 | Rat | 22.825, 13.325, -75.525 | 13.230 |
| B0000012.RDB | 024 | flag 5 | Rat | 8.250, 13.350, -77.050 | 13.231 |
| B0000012.RDB | 056 | flag 4 | Archer | 44.275, 13.350, -83.625 | 13.706 |
| B0000012.RDB | 057 | flag 1 | Rogue | 28.400, 13.375, -92.150 | 13.707 |

## New playable definitions

The [catalog additions](../../../main_project/content/npc/stronghold.json)
record individual SHA-256 career identities. Values below use the career
order Strength, Intelligence, Willpower, Agility, Endurance, Personality,
Speed and Luck. Read each offset 58 as eight signed little-endian words.
The class hit die is at byte 52. Health, class scaling, combat skills,
gear and initial protection flow through existing owners.

| Mobile | Source | Attributes | Setup |
| --- | --- | --- | --- |
| Grizzly Bear 4 | MONSTER.BSA ENEMY004.CFG | 90 10 30 70 95 50 70 50 | Level 4, 13–34 HP, armor 6, weight 1000 |
| Rogue 136 | CLASS08.CFG | 58 40 48 62 50 48 50 44 | Player level, hit die 12, armor 12, weight 350 |
| Nightblade 133 | CLASS05.CFG | 45 55 60 65 40 40 50 45 | Player level, hit die 8, armor 12, weight 350 |

`EnemyBasics.cs` lines 364, 1818 and 1907, `EnemyEntity.cs`,
`ItemHelper.AssignEnemyStartingEquipment`, `FormulaHelper`,
`EnemyMotor`, `DaggerfallMobileUnit`, `SoundClips` and `SoulBound`
were used for the following mappings.

* Bears use the animal group, Bears team, no language, grounded Speed
  scaling, no door operation, no parry, no disease, no loot and soul
  strength zero. Active natural components are 1–8, 1–8 and 1–10 with
  independent eligibility and hit checks. Art 259, sounds 127–129,
  remains 401/2. Project capsule height 1.425 m uses the standing
  image height and the chosen 0.45 m radius fits both markers.
* Humans use Criminals, Streetwise, doors, human blade combinations,
  both player-quality outfit variants, parry, human remains 380/1 and
  the established human soul value 100. Rogue shares ordinary O loot
  with Thief, Nightblade shares U with Shaman. Bow and eight arrows
  follow the existing finite-supply adaptation. Special loot, weapon
  coatings and exact randomized gender and inventory parity remain open.
  Art uses 480 for Rogue, 490 for Nightblade. Bow directions use
  records 20–24 and 25–29 respectively. Nightblade casting uses 20–24.
* Nightblade gets tier zero only. The classic identifiers 0x10 and 0x14
  resolve to `classic-spell-015` (Ice Bolt) and `classic-spell-019`
  (Ice Storm). Existing executable MAGIC settings, costs and cold
  effects are reused. DFU EnemyMotor.DoRangedAttack lines 570–610
  checks bow eligibility first and prefers the bow when the mobile has
  both ranged animations. The project gives an eligible supplied bow
  priority and can fall back to spells once its ammunition runs out.
  Mods can change the order. No stock PH profile selects Nightblade.
* As in the [earlier combat analysis](PH-ENEMY-CONSISTENCY-2026-12-19.md),
  the natural monster route uses the mobile ranges. Strength 90
  contributes +8 to a qualifying weapon hit, never an automatic +8
  to each natural roll. The Orc Shaman normally prefers 2–20 natural
  damage over its supplied weapon. Its definition remains available
  for mods and the independent rest table.


The actual CHAR records in headless 8c39c4 matched the three career
attribute arrays. All 35 Bear skills were 50 at level 4. Rogue had
35 across its skills. Nightblade had 35 except for the six magic schools
at 80, matching the existing EnemyEntity skill setup. These are level-based
enemy skills, independent of the player's primary, major and minor progression
lists. Career defense masks were neutral for all three. The implementation
uses the existing protection and resistance paths. This check does not
establish every use of every attribute in unrelated systems.

## Performance and lifetime

Targeted comparison on Godot 4.7.2 ed1daf0bf, Windows headless, full
stock adapters, zero session seed, direct writer at 60 Hz. One run
per row, timings in milliseconds. 1680 queries cover 20 rounds of two
point reads for each of 42 residents. The 13 updates include weapon
preparation in a quiet starting room. These are comparable observations,
with no frame-rate guarantee or significance claim.

| Writer | Folder | Entry | Entry preparation | Point reads | 13 updates | Maximum update |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 14f349 earlier 42 | 13559.6 | 2881.5 | 1440.1 | 18.54 | 97.49 | 17.01 |
| e79aa7 six continuously active Archers | 13466.2 | 2872.4 | 1519.3 | 18.82 | 136.31 | 20.56 |
| 1906eb all on existing relevance bands | 13531.4 | 2755.9 | 1481.3 | 18.94 | 77.76 | 15.46 |
| 89899c final including classic spell preparation | 13488.6 | 2794.0 | 1496.8 | 19.61 | 88.60 | 15.66 |

The extra active Archers increased quiet movement, enemy combat and
spell decision work from 10.0 to 38.4 ms combined. Moving Archer into
the shared distance-or-sight list brought these phases to 1.78 ms.
Including spell preparation, the final combined cost was 2.13 ms.
The last run loaded 80077 spell pixels before combat. Entry preparation
rose by 57 ms against the earlier roster while observed total entry time
fell by 88 ms. The small point-read difference is unisolated. The change
adds no work in the point-query loop. The same source index, staggered band checks, sight probes, pursuit,
interrupt obligations and rest bands apply. The full-update option
remains available. The search over the small flag list runs on validation,
placement and restore only. WORLD retains current assignment and
guard until visit release. CHAR, MOVE, ITEM, MAGIC and NPC keep current
actor facts for their existing consumers. No completed construction,
choice or attack history is required. No new global scheduler or cache.


## Focused mod support review

The [sample folder](../../../main_project/tests/fixtures/StrongholdNightblade/mod.json)
uses `data.npc-archetypes-v1`, normal discovery and a patch on
`ground-melee-baseline`. It replaces the complete list in reverse order
and changes only flag 3. At B0000006.RDB record 054 the actual resident
became Nightblade, leaving three Rogues and both bears. No package was
installed in the user's profile. [Instructions and weighted example](../../../main_project/content/npc/README.md)
cover the two supported choices. Use named replacements for independent
tactics, loadout or loot. The O and U ordinary loot policies are shared.

* Headless 4361c2 passed 20 publication checks. Missing coverage, duplicate
  flags, mixed flag/weight forms, invalid references, bad weights and
  incompatible capabilities failed closed. A valid candidate recovered
  without actors. Headless 419655 passed 149 installed/loose assertions,
  including a weighted candidate replacement, fixed replacement, body,
  weapon, art, attribution and locked publication. The 41 rest checks
  in 070d3d include an explicit full-update Archer override with a
  separate rest band. No new scripting permission or engine API.
* Rendered 24a495 passed 544 checks including package attribution,
  three remaining Rogues, an equipped Nightblade, two spell grants
  and a real bow release. Headless 8c39c4 passed 518 checks with
  disposable loose tactics prioritizing ranged magic and forcing
  its opportunity. Both start by observing actual spawn positions.
  Only afterward is the actor brought into a controlled clear lane.
  The loose priority released Ice Bolt and spent 49 magicka.
* The Archer course exposed one defect in presentation. Selecting
  resident spells by querying only native MAGIC catalog records
  skipped converted classic spell art. f75c92 failed readiness even
  though the three arrow contacts and consumption passed. AV now
  asks MAGIC for each distinct assigned definition on entry and native
  reveal. It uses the existing one-megapixel preparation budget and
  session release. The read creates no spell grants or release cues.
  ddb074 passed all 310 headless assertions including initial art
  readiness, three releases, impacts and player contacts with ammunition
  12 → 11 → 10 → 9. Rendered 0b27d5 passed 550 including pre-cast
  fire and cold flight and impact frames (146273 total prepared
  spell pixels), and a 49-point Ice Bolt. Ice Storm was validated
  and assigned, with no separate observed release.
* This later AV correction affects preparation work. It leaves raw
  selection, positions, career checks, AI scheduling and the earlier
  package and precedence observations applicable. Stock 612157 passed
  11 checks, 70 domains / 88 resources / 40047 records. ac2a44 first
  recorded the expected +21 from nine NPC records, three physical
  models, three preparations, three souls, two spell purposes and
  one remains image. Other changes patch existing identities.
* Earlier trials 4af265 (test name shadowed Godot Window), 4e561a
  (assumed floor offset and an inside-minimum casting lane), and
  4522b4 (incorrect spell-first expectation) did not pass. The final
  geometry check uses first floor contact. Bow-first and controlled
  spell-first checks now exercise distinct policies.

## Entry and restore

Headless 1906eb passed 655 writer and 294 reader checks. Rendered
491796 passed 680 and 297, D3D12 Forward+, Intel UHD Graphics 630.
Independent fresh processes reported identical actor types and positions
at all 42 markers. The writer also rejects a forged but otherwise
permitted Rat at the singleton flag 3. Real cold reader checks cover
owner links, current state without duplicate activation, obstruction
and recovery. Visually inspected the two new stock actors in 491796 and
all three in 24a495 at 1152 × 648 using inspection cameras and a light.
They use their intended directional art at their own floor locations.
No traversal or DFU screenshot comparison is claimed. These writer
and reader runs precede the spell preparation correction.

After the AV correction, headless 89899c passed 658 writer and 297
separate reader checks. Rendered e51e26 reused the unchanged, verified
491796 writer generation and passed 300 reader checks. Readers prepared
the same 80077 spell pixels, including both fire resources, before play.
The current headless writer reported the same opening coordinates and
types as both earlier writers. The historical Shaman room uses a
test-only override with the old weights. Headless 184808 passed 30 checks
with both Shamans in that controlled room. Neither that profile nor the
Nightblade package enters stock selection.

The last test-only change shared the existing stationary corridor
fixture with the stock Rogue and Bear. The Nightblade target, pose,
event observations and decision checks remain the same. Headless
cd8256 passed 518 assertions and rendered e89d7b passed 542. In both
runs the Rogue fired an arrow. For the first bear melee attack the
first component dealt 6 HP and each subsequent component failed its
own reflex gate. All three came from the same attack. Neither test
forces a hit. The independent placement checks precede relocation.
No game code changed after the AV verification.

## Run record and limits

Commands use `main_project/tools/verify_ph_population.ps1` with the
mode from the directory name and the listed focus. AI denotes
`-AIDetails`. Launch uses `profile_launch.ps1 -Mode headless -Stage stock`
and rest uses `verify_ph_rest.ps1 -Mode headless -Stage mod`.
The root certificate store warning from sandboxed Godot is unrelated
to these local checks. Trials are failed runs retained for diagnosis.
Each root below is relative to `main_project/tests/.runs/`. Source and
fixture identities, compact results, logs and applicable captures stay
there. All 22 inactive roots have verified compaction receipts. The
last six released 43 disposable files (63712002 logical bytes) with 41
non-cache inputs archived. No copied build, active profile change,
reference edit or historical storage sweep. Global size unmeasured.

```text
ph-population-headless-14f34905f1ba4e55b03d9afb4aac51fd         writer                     pass
launch-audit-headless-ac2a44b409d24d8a8bd3a811eb310bcf          stock                      trial
ph-population-headless-e79aa705312a4704a4305b48a2650cc5         writer                     pass
ph-population-headless-4af2652c425c480f8e764f6b34936e3e         nightblade                 trial
ph-population-headless-4e561a72f5cf4b81bf14957c78e902a3         nightblade                 trial
ph-population-headless-4522b41ced5d4212993372dfbaa9bdaf         nightblade                 trial
ph-population-headless-8c39c47a50dd419fb55d8ff1d0ef3ad5         nightblade-spell           pass
ph-population-headless-1906eb99e27c4a6ea57b4d0681c0856f         native                     pass
ph-population-headless-4361c27ec6df41c697cff17be64086d0         definitions                pass
ph-population-rendered-24a495b85fae4d3fa89047a98e1620ca         nightblade                 pass
ph-population-rendered-491796c0760f47358ae83184615b0350         native                     pass
ph-population-headless-f75c9277942b4db380982655792a3a1c         shots                      trial
ph-population-headless-419655519b4b4b66ba8481fdc4bf6ad7         mod                        pass
ph-rest-headless-070d3d25e21844c5a65b061fdf7a71b5               mod                        pass
ph-population-headless-ddb0749def40464d8804c8c37ce62109         shots                      pass
ph-population-rendered-0b27d5fd2ffe4034b210df9e5d9d3eb0         nightblade-spell           pass
launch-audit-headless-61215734f9ef4a11977850dfacf18928          stock                      pass
ph-population-headless-89899c453f324f0e8859f9ac26f15c00         native                     pass
ph-population-rendered-e51e269022514859bff34b65ef942d80         reader from 491796         pass
ph-population-headless-184808d6d7c74632aa2e1ef06c0ea283         shaman-pair-stock AI       pass
ph-population-headless-cd82565b4df64734a3e908acbe031c54         stronghold                 pass
ph-population-rendered-e89d7be62e554d64bbc63911a0579944         stronghold                 pass
```

This qualifies the targeted opening checks only. Comprehensive PH and
project regression, stress and platform checkpoints and Windows debug
and release exports are deferred awaiting explicit user instruction and
authorization. No higher-level return, other dungeon distribution,
quest claim integration, PH-21 reset, old-save migration, parent IMP
acceptance or milestone sign-off follows. The adjusted shared Speed test
and renamed flight-mod assertion were inspected without a flight suite.
