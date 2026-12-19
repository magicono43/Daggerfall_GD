# Privateer's Hold enemy consistency · 2026-12-19

## Pre-edit inspection

Working tree at 70081cf with the supplied untracked handoff. Source is
the pinned DFU 1.1.1 tree under `reference_material`, paths below relative
to `Assets/Scripts`. DFU mappings are MIT (notices in the respective
content directories). Classic data stays in the external installation.
This is a source and data comparison, without original-executable claims.

* `Utility/EnemyBasics.cs` IDs 0, 1, 3, 7, 15, 21, 138, 141 and
  `Game/Entities/EnemyEntity.cs` SetEnemyCareer / SetEnemyEquipment /
  SetEnemySpells vs NPC construction. Missing Imp doors, Imp and skeleton
  illusion counters, D/C/U ordinary loot and Shaman equipment. Fixed
  armament and enemy-level loot bypass captured player quality. Armor
  incorrectly adds all equipment to the already capped base. All PH
  movement starts at 4 m/s despite EnemyMotor.TakeAction using live Speed.
* `Game/Formulas/FormulaHelper.cs` GetEnemyEntityEnemyGroup and
  CalculateWeaponAttackDamage vs physical models. Imp uses Daedra,
  skeleton has no weapon factors. MONSTER.BSA vs MAGIC has no rat / orc
  innate resistance. Soul records carry uniform 100 rather than SoulPts.
* EnemyEntity lines 63–65 vs casters.json gives two substituted Imp
  spells and fifteen Shaman grants, none exact. SPELLS.STD hash
  `d8b34e983a9c646c7e145f862f3c410a046ea889b429f84740c9ff3d3ec3dd47`.
  Checked slot 0 by index. Free Action needs the specific broker repair,
  normal illusions lack mappings and three timed effects use training
  costs. Protect unrelated spells and exercise actual area targeting.
* Targeted cost baseline, Godot 4.7.2, headless shaman-pair -AIDetails,
  seed 31 zero bytes then 83 hex, 60 Hz, fresh isolated process and
  user root, no intentional OS cache flush or additional capture.
  `main_project/tests/.runs/ph-population-headless-b5bec8fdad254ee59696b39984445ea3`
  passed 40 assertions. First synchronized selection and release on
  ticks 4 and 16 took 20,002 and 15,489 µs for the full physics ticks.
  Four choices per caster, Shield and Shock Touch, 5 each, one active
  Shield, 4 COMBAT, 5 MAGIC and 8 NPC tactics draws. Compare this controlled
  loadout separately from the corrected stock workload. Keep construction
  work at spawn and current target checks local to eligible opportunities.

## Which actors actually play

Read `content/npc` through `data/enemy_archetypes.gd` in contribution
order. In particular, caster_population extends the original three-way
profile and archer_capabilities amends Thief and its supplies. WORLD
`dungeon_population.gd` resolves the PH layout once and NPC constructs
residents after checked placement. There are 25 fixed slots (8 rats, 6
bats, 3 each Thief, skeleton and Imp, one each Orc and Archer). Seventeen
weighted slots use Rat/Thief/Orc/Imp/Shaman weights 4/3/2/1/1. The
`time/rest.json` supported encounter columns are Rat, Archer twice, Bat
and Shaman. The empty columns remain unimplemented. These tables and
the source marker guards were left intact.

`m2-opening-sentinel` uses the separate M2 rat. The old G1 opening rat
isn't a second PH spawn. `course-monster` is also the M2 physical model.
The synthetic archetypes `course-monster`, `course-class`, `course-watch`
and `course-custom` exercise construction, class/watch scaling and custom
input respectively. No shipped world or rest selector creates these four.
Additional classic sprite profiles, unused tiers, test replacements and
effect-only targets do not add live enemies.

## Character and combat comparison

Checked EnemyBasics mobile entries, EnemyEntity.SetEnemyCareer and
SetEnemyEquipment, CLASS10/13.CFG and ENEMY000/001/003/007/015/021.CFG
in MONSTER.BSA. Checked career HP at byte 52, attributes at 58, flags,
the resolved loadout, CHAR's actual pools and protection, and COMBAT's
selected models. Attributes below are Strength, Intelligence, Willpower,
Agility, Endurance, Personality, Speed, Luck. Armor is the upper bound
in native hit-calculation units. Body lists weight in classic units,
then project collision height/radius in metres. Speed is the ordinary
unmodified approach in m/s. All PH entries start hostile. Language
names indicate the eligible approach check, never automatic peace.

| Record / mobile | Level, HP, armor | Attributes | Weight, capsule, movement | Group, team, language |
|---|---|---|---|---|
| dungeon-rat / 0 | 1, 9–16, 30 | 40 10 70 80 55 50 45 50 | 2, .85/.30, ground 4.875 | animal, vermin, none |
| dungeon-imp / 1 | 2, 11–18, 15 | 40 65 70 80 55 50 70 50 | 40, 1.60/.40, flight 5.50 | humanoid, magic, Impish |
| dungeon-bat / 3 | 3, 12–26, 30 | 50 40 60 70 55 40 70 50 | 80, 1.60/.40, flight 5.50 | animal, vermin, none |
| dungeon-orc / 7 | 5, 13–34, 35 | 90 40 80 50 75 50 50 50 | 600, 1.85/.35, ground 5.00 | humanoid, orcs, Orcish |
| dungeon-skeleton / 15 | 9, 17–66, 10 | 50 65 40 80 55 50 70 50 | 80, 1.90/.32, ground 5.50 | undead, undead, none |
| dungeon-orc-shaman / 21 | 13, 18–74, 35 | 90 70 80 50 75 50 50 50 | 400, 1.85/.35, ground 5.00 | humanoid, orcs, Orcish |
| dungeon-thief / 138 | L, 10 + Ld10, 60 | 45 47 45 58 50 47 58 50 | 350, 1.80/.32, ground 5.20 | humanoid, criminals, Streetwise |
| dungeon-archer / 141 | L, 10 + Ld16, 60 | 55 43 45 60 50 44 53 50 | 350, 1.80/.32, ground 5.075 | humanoid, knights-and-mages, Etiquette |
| m2-rat / scenario | 1, 9–16, 30 | all 50 | 2, .85/.30, ground 4.00 | animal, m2-vermin, none |

L captures player level for the two classes. The other PH records use
monster rolls, inclusive endpoints. RULE-019 uses 30 + 5 per level capped
at 100, with all six schools set to 80 for assigned casters. Their pools
are 100 + 10 per level. Others have empty grants and zero casting pools,
including both bow users. EnemyEntity only grants class tiers with magic
enabled. The PH human bindings select male art and corpse variants. The
approved M2 exercise keeps its neutral attributes, separate sensing/team,
fixed locomotion, ordinary scavenged loot and 1–4 course attack without
the PH disease hook. The scenario remains intentionally isolated.

| Actor | Physical and special outcomes | Possessions, soul and disposition of findings |
|---|---|---|
| Rat | Single 1–4. Rat disease hook. Corrected innate poison and disease resistance from flag 68. | No starting gear or treasure, zero soul points. Preserved no door use. |
| Imp | Single 2–15, minimum weapon rank 1. Corrected group via FormulaHelper.GetEnemyEntityEnemyGroup. Sees through concealment and can use doors in flight. | Added D ordinary loot, soul 1000, four corrected spells. |
| Giant Bat | Single 2–12. Bat disease hook. No doors or ledge-fall logic in flight. | No gear/treasure. Corrected soul to zero. |
| Orc | Natural 1–6 or stronger equipped weapon. Disease resistance from flag 64. Single/double 50/50. | Restored outfit 0, A ordinary loot at player quality, soul 1000. |
| Skeletal Warrior | Single 5–15. Sees through concealment. Corrected nonblunt weapon damage and silver interaction below. No inferred blanket undead immunity. | No equipped weapon despite sprite. H ordinary loot includes weapon roll. Zero soul. |
| Orc Shaman | Natural 2–20 wins against the stock outfit. Five equal melee choices with 1/2/2/2/1 contacts. Corrected parry profile. | Restored outfit 0, U ordinary loot, soul 3000 and five spells. No assigned heal. |
| Thief | Class weapon or hand-to-hand. Single/triple/double 33/33/34. Short Bow, 8 arrows. | Equipment variant 0 or 1, O ordinary loot. Ineligible for monster soul capture. |
| Archer | Class weapon or hand-to-hand. Single/double 50/50. Long Bow, 12 arrows. | Equipment variant 0 or 1, C ordinary loot. Ineligible for monster soul capture. |
| M2 Rat | Course model as above. No new spells, gear rolls or PH flags. | Retains M2 custody and retrieval. Its separate scenario soul data is outside the PH grant set. |


### Movement, perception and attack details

* EnemyMotor.TakeAction, EnemySenses and EnemyAttack drive the comparison.
  The ordinary pace is (150 + live Speed) × .025. Stock dry movement
  uses it for each eligible mover, including waypoint lifetime in air.
  Enhanced reduced one-shot movement applies the COMBAT half once.
  Enhanced positioning (strafe .25, backstep .5) remains decision-driven.
  Stock Rat and Bat cannot operate doors. Imp, Orc, skeleton, Shaman and
  the two classes can open within 2 m. Bash additionally needs Enhanced,
  a locked eligible door, the target out of view and actual COMBAT cadence.
  There is no teleport past a blocked door.
* Preserved stock NPC-008–011 perception, the 102.4 m 180° sight sector,
  25 m hearing configuration (noise acquisition off), .0625 s checks,
  25.6 m Stealth fallback, 12.5 s source memory and separate prediction.
  The [Stealth trace](PH-STEALTH-2026-12-17.md) applies to the same
  sensor and calendar path. Stealth may renew an expired clue through a
  wall. It cannot authorize an attack through it. Language uses weapon
  readiness, skill and personality. Peace suppresses attack until broken.
  Team, retaliation, hostility, visibility, distance, target contention and
  relevance still constrain selection and activation. Both Imp and skeleton
  now counter invisibility, Chameleon and shadow. Spell usefulness and
  physical sight remain separate checks.
* MOVE owns capsules, resizing, contact, blocked-flight detours, gravity
  and recoil. Ground pursuit respects the existing support/edge probes.
  A shove can cause a physical fall and landing consequences. Living
  flight and downward corpse settlement stay distinct. See the
  [flight comparison](PH-07-P2-DFU-TRACE-2026-12-07.md) and
  [fall cases](PH-ENEMY-FALLS-2026-12-16.md) for unchanged mechanics.
  These references do not measure the new pace or requalify every ledge.
* Stock reaches 2.25 m with a 22.5° start and 35.156° contact test.
  The level-adjusted interval (1500–3000, 50 per level relative to 10,
  divisor 980) and speed gate run on opportunities, not render frames.
  A monster's active first natural component competes with the equipped
  weapon by integer average. The other two components are inactive here.
  COMBAT draws and settles contacts separately, with real equipment,
  material rank, skill, protection by part, strength and hit modifiers.
  Skeleton uses RULE-014-D08, halving edged/missile damage then doubling
  silver, both before strength/material additions. Blunt skips halving.
  Rat and Bat positive physical contacts use 5% / 2% and the corrected
  plague, stomach rot, brain fever list followed by MAGIC saves.
* EnemyEntity builds equipped armor from 100 then caps each part at
  mobile armor × 5 or class 60. A second failure was visible only at live
  startup. An early ITEM commitment could precede physical binding,
  leaving the player's 100 base on armed enemies. CHAR now waits for the
  first qualified projection to derive these values once. In the failing
  seed Orc and Shaman included 100 on unprotected parts. In the fixed
  writer all observed Orc parts are 35 and the Archer has 55 and 60.
  No grant replays or late per-swing gear scans are necessary.

### Possessions, effects and presentation

`Game/Items/ItemHelper.cs` AssignEnemyStartingEquipment and
EnemyEntity lines 329–350 supply the variants. Human selection is
equiprobable. Variant 0 draws 118–120, a 50% 109–110 shield or conditional
50% 113–116 alternative (25% overall), and six independent 50% armor
rolls. Variant 1 draws 122–127 with 75% armor. No gauntlet roll. A
two-handed off-hand choice remains carried where the native slot would
conflict. ITEM draws quality using captured player level and mapped
race/sex body. The mandatory carried bows and ammunition retain the
[approved finite supply](IMP-041-ARCHERY-SOURCE-2026-12-10.md).
Body selection for ordinary table drops still uses the explicit loot
body. The shipped table subsets below use the player's level and
repeat-truncated WP/AM rolls. Raw DFU keys remain available.

| Key | Gold interval | WP/AM initial % | Other nonzero DFU columns still outside the ordinary pools |
|---|---|---|---|
| A | 1–10 | 5/5 | M2 2, MI 2, CL 4 |
| H | 2–10 | 100/0 | MI 1, CL 2 |
| O | 5–20 | 15/10 | C1–3, P1–2 and M1 each 1, MI 2 |
| D | 1–4 | 0/0 | C1–3, P1–2 and M1 each 6, RL 4 |
| U | 7–30 | 10/10 | C1–3 and P1–2 each 5, M1 10, M2 2, MI 2, BK 2, RL 10 |
| C | 2–20 | 25/5 | C1–3 each 5, P1–2 each 10, M1 5, M2 2, MI 3, BK and RL each 2 |

Only ordinary weapons, armor and ammo have PH generation pools.
Special categories and supplemental drops need real ITEM templates,
category selectors and custody handlers before enabling those chances.
ItemHelper lines 1471–1485 also roll a coated weapon (5% for eligible
higher-level classes and Orc, excluding Shaman). There is no ordinary
ITEM weapon-coating field, application/consumption contract or saved
COMBAT hit handoff. Add those together with the MAGIC poison profile
mapping before rolling it. Disease-on-contact is a different mechanic.
These gaps affect drops and potential poison damage. No simulated
poison or successful placeholder was inserted.

Checked EnemyDeath and EnemyEntity.AttemptSoulTrap against CORPSE
and `magic/soul_trap.gd`. Corpse identity, container and available
current possessions outlive the defeated actor's behavior, including
empty remains. Retrieval uses the ordinary ray/inventory. Soul strength
comes from EnemyBasics.SoulPts as consumed by ItemBuilder. Class
exclusion is authoritative even with a dormant body row. M2 retains its
separate strength 100. No claim of a new trap-to-gem end-to-end test.


### Art and audio

Compared EnemyBasics, EnemyAttack, EnemySounds and the
[earlier direction and voice trace](PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md)
to resolved classic_visuals, caster and archer overrides, enemy_attacks,
enemy_visuals, combat feedback and spell_presentation. Labels are Rat,
Imp, Giant Bat, Orc, Skeletal Warrior, Orc Shaman, Thief and Archer.
Stock directional strips use eight views, including reflected side views.
The ordinary walk uses four frames and hurt one. The simple attack
strike indices are Rat 3, Imp 3, Bat 2 and skeleton 4. COMBAT maps the
weighted sequences through explicit zero-based markers for the others.

| Mobile | Ordered marker sets | Move / bark / attack clips |
|---|---|---|
| Rat (including M2) | 3 | 115 / 116 / 117 |
| Imp | 3 | 118 / 119 / 120 |
| Bat | 2 | 124 / 125 / 126 |
| Orc | 1 · 3,5 | 136 / 137 / 138 |
| Skeleton | 4 | 160 / 161 / 162 |
| Shaman | 1 · 2,6 · 2,4 · 1,3 · 2 | 178 / 179 / 138 |
| Thief | 2 · 1,5,8 · 2,5 | silent / silent / 390 |
| Archer | 2 · 2,5 | silent / silent / 390 |

Attack voice chance is half for monsters and one fifth for the classes. Nearby idle attraction uses 3–9 s
and 20/80 move/bark where supplied. The physical impact pool is 108–112.
Creature profiles have no humanoid hurt voice. Bone fragments remain
distinct. Shaman now uses the Orc metal parry pool 428–436. BodyFall 15
is at ready remains. No HUD, text, input, trigger or dismissal change.
Existing voice timing evidence applies to the same voice/feedback
consumers, excluding new Shaman deflection playback.

In the 1152 × 648 Forward+ captures with unmodified sprites and AV,
the 100 ms wind-up samples show the front-facing Imp's primary-attack
fallback (TEXTURE.256 record 5, frame 1, order 01231) and the raised
Shaman staff/hand sequence (TEXTURE.276 record 20, frame 1, order
0012333). The caster-centred impact stays at the actor, green poison or
orange fire. These are source-strip comparisons at 2.45 / 2.50 m with
stock scale 1. The lab controls placement, cast choice and player HP.
No matching live DFU video, waveform comparison or all-direction visual
sign-off. Cue checks were separate. NPC release / impact clips are fire
84/89, poison 82/87 and shock 83/88. Self magic uses 81 and omits
the impact sound. Area release and contact occur in the same owner
interval (22 Imp, 28 Shaman), while the projectiles arrive two test
intervals after release. At the area samples the audio submission
counters were 3/2 and 4/2 respectively. Duplicate cue notification
produced no second audio or impact. Audible mix and parry timing in an
actual Shaman deflection remain unmeasured.

## Spell crosswalk

DFU `Game/Entities/EnemyEntity.cs` SetEnemySpells → spell index →
`Utility/DaggerfallSpellReader.cs` → `Game/MagicAndEffects/EntityEffectBroker.cs`
RebuildClassicSpellsDict and ClassicSpellRecordDataToEffectBundleSettings.
Checked the 89-byte layout, including index byte 73, independent of
ordinal, name and icon. No applicable SpellRecords.json replacement in
the pinned inputs. DFU merges replacement records by index and keeps the
first duplicate on dictionary construction. Duplicate Holy Word/Touch
records elsewhere do not change either list. The only relevant repair
is the exact 0A slot-zero pair. DATA applies it once to the detached
fingerprinted input and records the old and new pair. Mod replacements
and patches resolve afterward. No source file was altered.

Stable suffix means `classic-spell-NNN`. L is actual caster level. All
eight use exactly one slot, default effect variant and per-level divisor
one. Slots 1 and 2 are absent. Only the listed axes are active. D is
duration in rounds, C is chance in percentage points, M is the inclusive
base draw plus an independently drawn inclusive increment times L.
Costs show stored classic value then actual computed spell points at
school 80. Numbers in the index column are hexadecimal.

| Index / suffix | Spell and raw effect | Delivery and element | Active settings | Stored → charged |
|---|---|---|---|---|
| 06 / 005 | Invisibility 13/0, normal | self magic | D 3 + 2L | 145 → 27 |
| 07 / 006 | Wizard's Fire 4/0, damage-health | projectile fire | M 1–15 + L × (1–4) | 125 → 24 |
| 0A / 009 | Free Action 3/2 → 26/−1 | self magic | D 1 + L | 260 → 5 |
| 16 / 020 | Spell Shield 22/−1, spell-resistance | self magic | D 1 + L, C 50 + 2L | 660 → 99 |
| 19 / 023 | Fire Storm 4/0, damage-health | area-self fire | M 1–20 + L × (1–5) | 245 → 42 |
| 1D / 027 | Toxic Cloud 4/0, damage-health | area-self poison | M 1–25 + L × (1–5) | 175 → 50 |
| 1F / 029 | Lightning 4/0, damage-health | projectile shock | M 1–25 + L × (1–5) | 195 → 37 |
| 2C / 041 | Chameleon 23/0, normal | self magic | D 3 + L | 50 → 10 |

Free Action ignores obsolete chance bytes 20 + 5L. It grants the
existing timed paralysis suppression and prevention, preserving the
approved project effect lifetime. Spell Shield gives a 76% spell ward
at L13, with no pool of physical armor. Normal concealment uses the
existing break-on-hostile-action policy. Checked the DFU effect
properties, EntityEffect.GetMagnitude and FormulaHelper cost stages
against `rule/spell_cost.gd` and live quotes. Component rates (base,
increment) are damage 20/28 on truncated mean endpoints, Invisibility
40/120, Chameleon 20/80, Free Action 20/8 and Spell Resistance 20/100
on each axis. Apply (110 − skill)/400 and truncate, then target
multipliers 1, 1.5 or 2 and minimum 5. Distinct classic rates prevent
unrelated training recipes acquiring classic prices.

Imp previously had Magic Dart and Shock Touch. The Shaman demonstration
book was Fire Dart, Shock Touch, Lesser Heal, Fortify Strength, physical
Shield, Resist Fire, Spell Absorption, Spell Reflection, Cure Paralysis,
starter normal Invisibility and Chameleon, Paralysis, Silence, Regeneration
and Lingering Flame. None was an exact grant match. All reusable IDs
remain. The new orders are 07/0A/1D/2C and 06/07/16/19/1F respectively.
The old pair book is an explicit test override in `ph_shaman_mod.gd`.


### Choosing, paying and releasing

* DFU EnemyMotor.cs 759–830 samples a ranged entry from single and
  area projectiles before checking repetition and a clear path. Classic
  close selection considers touch and caster only. Enhanced considers
  touch and area around caster, with caster-only still marked TODO.
  The project keeps NPC-016-D01–D05, including useful self casts and
  actual caster-centred attacks in both modes. Classic and explicit
  uniform policies use uniform choice within the eligible category.
  Enhanced retains its authored urgency below half health, critical
  self-heal weighting below one quarter, near/defensive preferences
  and 35% physical option when actually in melee. Explicit weighted
  policies remain selectable. No one receives an extra heal.
* Read `npc/spellcasting.gd` from _candidates through _consider,
  `rule/npc_spell_choice.gd`, MAGIC usefulness, affordability,
  admission, _release and `combat/magic_contact_world.gd`. At 62.5 ms
  opportunities a viable bow comes first (1/32), then ranged (1/40),
  close and self before melee. Ranged and bow lanes require >6 and
  <51.2 m, facing within 22.5°, sight and a clear path. Enhanced lead
  and visible ally checks remain. Real released projectiles can still
  meet an unseen or moving blocker. Close and self starts consume the
  [shared melee interval](PH-SHAMAN-COOLDOWN-2026-12-18.md). Ranged
  is independent. Bindings now protect the seven-point balance only
  if a self-heal is assigned and its category reachable. An inactive
  buff, immunity, range or affordability can exclude a known spell.
* The close range shortcut had tested only touch, suppressing otherwise
  legal area attacks. It now considers witnesses within the 4 m area.
  An eligible direct release still needs its intended victim in the
  new, unobstructed contact set before payment. All in-range visible
  recipients except the caster can take damage, including allies.
  The ordered recipient list freezes at release. Recheck each recipient
  from current poses, including occlusion, without adding newcomers.
  Custom providers retain their ordinary independent calls. No new
  clock, recipient history, permanent receipt or SAVE journal.
* The controlled books below use the same combat consumers.
  The maintained [Enhanced tactics comparison](PH-SHAMAN-TACTICS-2026-12-19.md)
  explains weighting and thresholds. This session observed the uniform
  override, Enhanced selection and the actual Classic setting. Both
  settings admit the sole close attack at the stock pair distance.
  No claim that every spell will be chosen
  by autonomous tactics in a single room.

## Verification

All checks used disposable direct launches with the installed classic
inputs, Windows Godot 4.7.2.stable.official.ed1daf0bf. Each short key
below identifies a full run root in the ledger. No installed mods changed.

* `930936` headless stock passed 11 checks. Resolved composition is 70
  domains, 88 resources and 40,026 records. The +18 consists of eight
  spell purposes, two movement profiles, two outfit variants and six
  ordinary loot records. The new outfit file contributes to an existing
  catalogue. The initial +10 and final +18 were inspected before the
  inventory change. The repeat found no unexplained delta.
* `e8456d` headless types passed 482 checks with all eight PH enemies.
  Tested actual CHAR, loadout, equipment, physical contacts, grounded
  skeleton, visibility through a blocked interval and reopening, an
  approach after recoil, activation, retrieval and depletion. The fixture
  previously assumed no new Stealth clue on the expiry tick and no
  separation after knockback. It now tests lost sight and no attack
  separately from legal renewed memory, then walks back into reach.
  `d59e36` rendered flight passed 362 checks, including six bats,
  real body, speed, door, counter and defense projections. `ddf6ff`
  headless NPC archery passed 219 checks including finite supply,
  interception and stale sight. The controlled sensor and its relevance
  binding now refer to the same provider and restore together.
* `621498` rendered human passed 389. A fixed Archer and Thief
  each made two real attacks and a third the player dodged. Both
  equipped 118 in this seed. Compared the cue and every reached
  contact with the live ITEM weapon. Verified markers, grunts,
  impact playback, empty air and parry. The first two exercises
  together exhausted the original 45 HP. Now settle outstanding
  movement before controlled CHAR recovery between opponents.
  This preserves individual damage and keeps the parry case live.
* `90c487` headless basic passed 57 checks. Uniform choice and an
  explicit demonstration library preserve the earlier touch, cooldown
  and recovery exercise. Its empty equipment and fixed pace are controls.
  `31d20f` headless blocked pair passed 37. A new blocker during wind-up
  cancels the touch without retargeting, damage or payment. Shield pays
  once and the shared waits remain.
* Forced library tests use the ordinary learned-spell request. Their
  survival control is a 525-HP player, and competing autonomous casts
  are suppressed. Shaman `afa30f` headless 83 and `0e396a` rendered
  100, Imp `21ea14` headless 70 and `35736a` rendered 85 passed.
  In source order Shaman mana went 230 → 203 → 179 → 80 → 38 → 1.
  Fire, storm and lightning cost the player 17, 54 and 28 HP. Imp
  mana went 120 → 96 → 91 → 41 → 31, with 5 and 15 HP lost. Verified
  timed effects on the caster, damage on the victim, settled recovery,
  one payment per cast and duplicate rejection. Later rendered checks
  additionally cover effect power, recipient, cue, sphere membership,
  impact retirement and captures `library-windup.png` / `library-area.png`.
* Autonomous Enhanced, seed 31 zero bytes then 83 hex. Verified both
  original weighted Shaman markers before moving them into the same
  clear room. For stock use offsets (±0.8, 3.05) m to keep the opening
  outside physical reach. `bb3c6b` headless and `b51b6d` rendered each
  passed 29. Both choose Fire Storm on tick 4. On tick 16 the first
  spends 42, retains 188 and kills the 45-HP player before a second
  payment. A separate nearby Shaman is also exposed. For `332e4a`
  (26 checks) replace one opponent with a real fixed Imp and control
  the two starting mana values at 50 and zero. On the same ticks the
  Imp chooses Toxic Cloud, spends its last 50, brings the player to
  10 HP and kills the 20-HP Shaman while sparing itself. Orcish is
  inspected on first contact, before defeat releases language state.
  Rechecked in `cae450` after sharing the fixture's pool setup.
  `69411a` passed 31 with Enhanced disabled via the settings owner.
  The two stock Shamans still start Fire Storm on 4 with one eligible
  close option apiece. Payment, target death and ordering on 16 match.
* `57a105` single-Shaman headless control passed 63. At stock 5 m/s
  with the old book, changed movement draws moved the first physical
  choice to 203. The single-actor controls now use the original 4 m/s
  via a loose patch. This restores starts 4 / 203, Invisibility and
  Shock Touch payments on 16 / 215, the swing at 327 and markers on
  333 / 345. Draws are 14 combat, 15 tactics and 3 magic. Custom
  providers, cooling, revision changes and index retirement also pass.
  The pair controls and interactive room do not apply this pace patch.
* `e5e135` PH native writer 442 and independent reader 292 passed for
  42 residents, current assignments, equipped state, settings and
  rejected invalid joins without rerolling construction. `414884`
  casting writer 108 and reader 30 passed. Loading an unpaid wind-up
  cancels it. A paid Wizard's Fire (24) continues in flight through
  contact without a second debit, draw, release or cue replay. These
  generations belong to their original content locks. No migration
  or pre-change save compatibility is claimed.

## Cost and lifetime

Matched isolated runs, 60 Hz, stock Enhanced AI, same seed and room,
`-AIDetails`, no other profiler, fresh fixture storage and processes.
OS file/driver caches were uncontrolled. Full ticks and phase samples
from `room.json`, in µs. These are single observations. Control offsets
are ±0.8 / 2.01 m with both 15-entry books, the original stats and
spell settings. The corrected gear and movement still apply after
the change. Compare area separately from the control.

| Evidence | Tick 1 | Selection tick 4 | Release tick 16 | AI on 4 | MAGIC on 16 |
|---|---:|---:|---:|---:|---:|
| b5bec8 original headless | 29044 | 20002 | 15489 | 13054 | 8556 |
| 8b0191 intermediate control | 29838 | 20341 | 20674 | 13365 | 12903 |
| da590e repaired control | 28829 | 19418 | 16164 | 12753 | 8927 |
| b96b73 stock diagnostic, full contexts | 27904 | 21664 | 18833 | 14796 | 15439 |
| bb3c6b stock bounded | 28650 | 17577 | 14066 | 10372 | 10027 |
| b51b6d stock rendered | 27159 | 18691 | 30395 | 11761 | 26367 |
| 332e4a mixed pair headless | 30164 | 18089 | 23084 | 8704 | 16290 |

All three control runs passed 40 checks with four candidates per actor,
one grouped book read, four utility/cost checks, two aims, identical
starts, releases and cues, both 230 → 225, Shield 85 and player 45 → 41.
Release rules had four calls, four hits, zero reads and two defenses.
One bounded sweep, 43 exclusions, 11 poses, zero full contexts. Logical
draws stayed 4 combat, 5 magic, 2 perception, 8 tactics, 6 population.
See [selection](PH-SHAMAN-PAIR-2026-12-19.md) and
[release rules](PH-SHAMAN-RELEASE-RULES-2026-12-19.md) for prior
mechanisms. This control preserves their workload.

Control medians for other ticks through 16 were 6639 / 7031 / 7675.
Across 32 ticks excluding 1, 4 and 16, medians were 459 / 460 / 504
for tactics, 75 / 77 / 75 MAGIC, 729 / 1140 / 977 movement and
1963 / 2001 / 1987 sensing. Folder preparation was 13.611 / 14.027 /
13.935 s and entry 2.822 / 3.184 / 3.117 s. The added work includes
real outfits and loot at construction (NPC generation draws 42 → 307,
loot 120 → 274). ITEM uses a singleton authorized pool for each chosen
profile. A pending slot and choices survive retries only to publication.
Motion samples Speed on the existing CHAR read after idle, hold and
retry exits. Routes expire using that pace. No new idle catalogue or
actor scan. The slower movement samples and entry cost warrant watching.
The data do not isolate their individual causes.

The full-context diagnostic ended at tick 16 with the expected death
while its then-32-tick fixture still expected play. Only the recorded
first 16 ticks inform the geometry comparison. Same starts, payment
and death after bounding. Four full builds / 175 poses became three
bounded builds / 13 poses including revalidation. All live RIDs still
participate in validation and exclusion. Close bystanders still scale
recipient work. No retained spatial snapshot. Expensive first ticks
and rendered lethal contacts remain over a 60 Hz interval. These samples
do not establish a frame-rate guarantee, a speedup across different
books or the cost of a crowded room.

## Concluding mod support review

Three defects affected authoring beyond the stock corrections.

* A changed grant could lack a cost model and fail only on tactical
  use. DATA now checks assigned effect prices in the actual candidate,
  including unused class tiers, and uses contributing field identities
  for broken purpose/grant diagnostics. Classic cost overrides must
  cover exactly the supported axes. Native rates stay independent.
* A low-probability item choice could pass and later leave construction
  unable to equip. Check all linked variants, playable race/sex mappings,
  template bodies, ordinary profiles, layout and conflicting reservations
  at publication. ITEM still enforces context and ownership at generation.
* A pre-existing speed-only patch inherited the new per-point term.
  A patch specifying speed alone now requests a fixed pace. Authors can
  explicitly supply both fields for scaling.

`a803c5` passed 89 checks in the real EnemySpells package plus loose
overrides. The policies are a reordered whole-resource replacement.
A patch changes only the named record fields. Seven alternative class
tiers, a renamed offensive bolt with its own art/AV mapping, a converted
heal, an unsafe mixed bundle skipped by utility, custom order and no
melee fallback exercise selection through the cast and feedback. The
package removes Imp casting. Its modified index-ten source remains
normal Invisibility (duration base 6 after loose patch) instead of
receiving the stock repair. The classic duration offset 40 → 80 gives
a real 42-point quote, while native training stays 5. Verified loose
equipment 119 over 118 and 77 gold over 66 in actual custody. Verified
armor ceiling 35, fixed speed 4 over 3.5 + .04 × Speed, and soul strength
333 over 222. The noncaster, pace and soul overrides are resolved-data
checks. The stock noncaster and speeds also have live owner checks.
Full preparation took 16.032 s vs 15.815 s for basic on the same entry
harness. The inputs differ in more than package size. No scaling
inference from this pair.

`dbfca7` passed 16 pre-entry checks. Incomplete rates, missing alternate
equipment, missing purpose, zero odds denominator, mismatched purpose
and an unknown spell in tier seven all rejected. Failed candidates
exposed no partial MAGIC index. Repaired inputs published. An early
negative tried changing loose input after capture. The maintained
negative now changes a real unshadowed package contribution. Active
loose edits stay locked. Missing tactical or MAGIC partners fail native
link validation. Removing an actor in the start callback releases the
decision, hold and grants. Session retirement drops the derived index.
No script permission or trust change. A full modded native save journey
and changes of profile across generations are outside this evidence.

Final PH mod case `6508c3` passed 32. The real package failed its
invalid cooldown check before corrected publication. With a custom
weighted purpose and a loose policy and price, two autonomous
`review-strength` casts paid 110 each (230 → 120 → 10). The +11 source
extended once, expired normally and yielded to a physical attack.

## Scope of the evidence and quick retest

The initial catalogue, trial runs and diagnostics are separate from the
passing checks. Stale launch identities, parser failures, fixture setup
errors, overlong encounter expectations, unretired AV samples and the
earlier equipment, relevance, timing and contact failures are excluded
from passes. A result belongs to the engine, inputs, fixture and settings
of that run. Each direct root keeps its identity and logs where created.
Corrections to publication were checked with stock composition and
mod candidates. Geometry changes were checked against full membership,
targeted live contact and blocked release. Later changes to scenario
selectors, controlled recovery, capture assertions, the control pace and
provenance wording leave already measured stock combat, save mechanics,
catalogue counts and price data unchanged. Changed fixture behavior
has its own later evidence. No old save generation or capture is claimed
as a rerun of the final tree.

1. From the repository root run
   `& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -Interactive`.
   This starts near an actual Shaman with its corrected stock book.
   Leave the approach clear and contrast the self effect, ranged shot
   and close area risk at different distances. A hostile cast may be
   interrupted. No spell or outcome is guaranteed each approach.
2. In a fresh PH visit use an equipped weapon, approach an Imp, then
   withdraw behind solid cover during wind-up. Watch for loss of sight
   and whether a projectile has already launched. A close area can also
   hit a nearby enemy. Check the defeated actor's inventory, move one
   item and reopen it. Empty bodies remain valid.
3. For repeatable lethal contact use `-Mode rendered -Focus shaman-pair-stock -AIDetails`
   on the same verifier without `-Interactive`. For spell-by-spell
   inspection use `verify_enemy_spellcasting.ps1` with `-Stage library`
   or `-Stage library-imp` and `-Mode rendered`.

The next gameplay gaps are the ITEM coating handoff and additional loot
categories described above. Exact audio mix, every animation angle,
all material/weapon combinations, full room and rest traversal, broader
SAVE and mod permutations, PH-21, new species, full encounter tables
and parent milestone acceptance remain outside this comparison.
Comprehensive feature and integration qualification, broad regression,
stress, performance and platform sweeps and Windows debug/release
exports are deferred awaiting explicit user instruction and authorization.

## Changed files

The 67 files below include this report. The supplied handoff remains
untouched and outside the change list.

| Directory | Files |
|---|---|
| `design_docs/development` | `ENEMY_SPELLCASTING_CONTRACT.md`, `MAGIC_DEFINITIONS_SELECTION_CONTRACT.md`, `NPC_CONSTRUCTION_CONTRACT.md`, `NPC_MOVEMENT_CONTRACT.md`, `PHYSICAL_SETTLEMENT_CONTRACT.md` |
| `design_docs/development/evidence` | `PH-ENEMY-CONSISTENCY-2026-12-19.md` |
| `design_docs/development/tasks` | `IMP-019.md`, `IMP-020.md`, `IMP-021.md`, `IMP-033.md`, `IMP-034.md`, `IMP-041.md` |
| `main_project/content/combat` | `archer_physical.json`, `caster_physical.json`, `m2_feedback.json`, `physical.json` |
| `main_project/content/items` | `loot.json` |
| `main_project/content/magic` | `README.md`, `additional_costs.json`, `health.json`, `object_models.json`, `utility_costs.json`, `utility_spells.json` |
| `main_project/content/npc` | `README.md`, `archer_capabilities.json`, `archers.json`, `caster_population.json`, `casters.json`, `dungeon_enemies.json`, `movement.json`, `outfits.json`, `spellcasting.json` |
| `main_project/scripts/char` | `actor_state.gd`, `equipment_protection.gd` |
| `main_project/scripts/combat` | `magic_contact_world.gd`, `physical_settlement.gd` |
| `main_project/scripts/data` | `casting_rules.gd`, `creation_career.gd`, `enemy_archetypes.gd`, `equipment_protection.gd`, `item_spell_inputs.gd`, `npc_movement.gd`, `npc_spellcasting.gd`, `physical_combat.gd` |
| `main_project/scripts/item` | `construction_owner.gd` |
| `main_project/scripts/magic` | `casting.gd` |
| `main_project/scripts/npc` | `enemy_construction.gd`, `movement.gd`, `spellcasting.gd` |
| `main_project/scripts/rule` | `spell_cost.gd` |
| `main_project/scripts/startup` | `startup_shell.gd` |
| `main_project/tests` | `archery_cases.gd`, `enemy_library.gd`, `enemy_spellcasting_cases.gd`, `enemy_spellcasting_mod_cases.gd`, `ph_corner_cases.gd`, `ph_human_combat_cases.gd`, `ph_population_cases.gd`, `ph_population_flight_cases.gd`, `ph_population_flight_play_cases.gd`, `ph_population_mod_cases.gd`, `ph_population_type_cases.gd`, `ph_shaman_cases.gd`, `ph_shaman_mod.gd`, `stock_composition.gd` |
| `main_project/tools` | `verify_enemy_spellcasting.ps1`, `verify_ph_population.ps1` |

## Run roots and retention

All entries are exact children of `main_project/tests/.runs/`.
The middle field is `-Focus` for `verify_ph_population.ps1` and
`-Stage` for `verify_enemy_spellcasting.ps1`, `verify_archery.ps1`
and `profile_launch.ps1`. The root gives `-Mode`, AI denotes
`-AIDetails`, t denotes `-TimeoutSeconds`. Trial marks an intermediate
diagnostic, failed or invalidated run, excluded from passing evidence.

After process exit and containment checks, verified the 49 compaction
receipts and recoverable source archives. Released 671 disposable files
(210,706,763 logical bytes). Retained 545 files (52,856,951 logical
bytes) of logs, identities, reports, captures and compressed inputs.
No copied project or export. No historical inventory or cleanup.

```text
ph-population-headless-b5bec8fdad254ee59696b39984445ea3         shaman-pair AI             pass
launch-audit-headless-f8c1772901424d589729f71bd49910b0          stock                      trial
launch-audit-headless-b08b23d015ab48a99b5510f81c75aae3          stock                      trial
ph-population-headless-ad054d9e853e4e0eac4b39458262cf70         types                      trial
ph-population-headless-d1a6a58687e747b6990027f2d272656d         shaman-pair-stock AI       trial
ph-population-headless-b96b73f27086437abb014f2d5660469e         shaman-pair-stock AI       trial
ph-population-headless-819ef5d0b54443eba30cdac9ee73176f         types                      trial
ph-population-headless-8b01919bdc4f4db7b392dccba6e5a4e1         shaman-pair AI             pass
ph-population-headless-bb32f92e0c9c4c36993d19f821b8fa4e         shaman-pair-stock AI       trial
ph-population-headless-afb21dc0f56846608262dca8f85efee5         shaman-pair-stock AI       trial
enemy-spellcasting-headless-da39700a149045758d4ca8ced9031f85    library                    trial
enemy-spellcasting-headless-7aa049cb262a4e2e9b79fa4330dabb37    library t=100              trial
enemy-spellcasting-headless-afa30f78668f469e91f4c609be1ca619    library                    pass
enemy-spellcasting-headless-21ea14bf8c254fddb4dfa7fead3d229d    library-imp                pass
ph-population-headless-bb3c6b7794d84de692a780b0675a3717         shaman-pair-stock AI       pass
enemy-spellcasting-headless-5ae4009569594955b793c06abe2c0012    basic                      trial
ph-population-headless-03e1da5590f34abcbe1c709582c5314a         types                      trial
enemy-spellcasting-headless-c33b9298bd5241b18fa2a16edae56053    basic                      trial
enemy-spellcasting-rendered-416a503170bb406a90a95249ab8d2404    library                    trial
enemy-spellcasting-headless-9932d40ecd6a4fb79824a0f64c7c8dc0    basic                      trial
ph-population-headless-e5e1354b03ca42b187ff1b5f5d257ce0         native                     pass
enemy-spellcasting-headless-a803c539defb400ca57a53edc287bb37    mod-review t=105           pass
enemy-spellcasting-headless-90c487adefc2436eab5045392e8947dc    basic                      pass
physical-archery-headless-abb3a0060ceb42abb0fed27634805dbf      npc                        trial
enemy-spellcasting-headless-41e493f5960b43f585df93f6d22728d1    mod-invalid t=420          trial
physical-archery-headless-7b65cf0b99404e46a037b41e69a052c5      npc                        trial
physical-archery-headless-ddf6ffeb3b9c43dab264add3bac1c7d3      npc                        pass
enemy-spellcasting-rendered-334aa7b9e474462f9cf9bb52d4782fe8    library                    trial
enemy-spellcasting-rendered-e07b9f158aa24609830204eb06a8b8da    library-imp                trial
launch-audit-headless-9309363871a74910b2fca9441ea2c88b          stock                      pass
enemy-spellcasting-rendered-0e396a47379047d49f6c766493a38c54    library                    pass
enemy-spellcasting-rendered-35736a85eabe435da51ca793e1d61339    library-imp                pass
ph-population-headless-e8456da5d59a48c899477a116d1ca580         types                      pass
enemy-spellcasting-headless-41488468d1764ef3acb5f7d7bba725ae    native                     pass
enemy-spellcasting-headless-dbfca7c933c6452d8254600c8b39c6c8    mod-invalid t=420          pass
ph-population-headless-410540ae4e02414b93f45636cccea8c4         shaman-pair-imp AI         trial
ph-population-headless-da590e74e7e74f059867edf7be19b5a0         shaman-pair AI             pass
ph-population-rendered-d59e3691341f46ee8f781a133e0861d9         flight                     pass
ph-population-headless-332e4abb46af408f9a28b945613b4c69         shaman-pair-imp AI         pass
ph-population-rendered-b51b6dd6aaf84932ab670233e781328c         shaman-pair-stock AI       pass
ph-population-headless-31d20fd6c05b468aa1e33a71aa58cf44         shaman-pair-blocked AI     pass
ph-population-rendered-b97ac45f547c471eaf2a1b5253462a60         human                      trial
ph-population-rendered-955f1fdc66614d40ad630209822bbccb         human                      trial
ph-population-headless-cae450dec0f4498ab92ab5256fabc099         shaman-pair-imp AI         pass
ph-population-rendered-621498adfd614e68a5a887253a9dd6fa         human                      pass
ph-population-headless-69411acd25774668936c03456c78c444         shaman-pair-classic AI     pass
ph-population-headless-5c86482a6dac46329a8c1e8f314e828f         shaman AI                  trial
ph-population-headless-57a105ec360c43538abcc367c7fb5aa9         shaman AI                  pass
ph-population-headless-6508c30a80cd40a092f1e0141c49a3b3         shaman-mod AI              pass
```
