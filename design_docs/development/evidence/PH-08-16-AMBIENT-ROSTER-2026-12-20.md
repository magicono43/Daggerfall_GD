# PH-08 / PH-16 · Human Stronghold ambient residents

[Assignment](../handoffs/PH-08-PH-16-REMAINING-HUMAN-STRONGHOLD-ENEMIES-PROMPT.md)
on `c6edee6d078d2c801329cacb7d846d0e715e2018`. Windows, PowerShell 7.6.9,
Godot 4.7.2 stable ed1daf0bf, 60 FPS limit. Started 2026-12-20 at 21:47:24 EST.
The supplied handoff was untracked. No other initial changes.

[Table 2](../../../main_project/content/time/rest.json) now has 20 occupied
positions and 15 distinct types. The [12 existing positions](PH-16-REST-ROSTER-2026-12-20.md)
retain order and weight. The two Spellsword positions point to one archetype.
Only the eight empty values changed. The 25 fixed and 17 random opening
markers, both opening options, single Nightblade tier, return and wet tables
are untouched. No player progression or spawn odds were changed.

The [integration results](#integration), [mod and restore review](#save-and-mod-support-review),
[cost comparison](#costs-and-shipped-inventory), [human route](#reproduction-and-inputs)
and [run ledger](#verification-ledger) distinguish stock outcomes from
controlled checks. See [open boundaries](#open-boundaries) for deferred work.

## Source and construction

DFU 1.1.1 `Utility/RandomEncounters.cs` HumanStronghold / ChooseRandomEnemy,
`EnemyBasics`, `EnemyEntity`, `FormulaHelper` and `ItemHelper` supply the
selection, mobile, outfit, combat and grant rules. The local external CLASS
files and named records of MONSTER.BSA supply the eight attributes in
Strength, Intelligence, Willpower, Agility, Endurance, Personality, Speed,
Luck order. Use class health dice only for ordinary classes. Monsters use
the inclusive mobile HP range. Multiply raw armor by five before applying
actual equipped protection to each part. L is the assigned player level.

| Slot | ID after `dungeon-` | Mobile / career | Level · HP · raw armor | Attributes |
| --- | --- | --- | --- | --- |
| 7, 16 | spellsword | 129 / CLASS01 | L · 10 + Ld12 · 12 | 60 50 55 50 50 40 45 50 |
| 8 | centaur | 8 / ENEMY008 | 5 · 14–46 · 6 | 80 80 30 80 95 50 70 50 |
| 9 | knight | 145 / CLASS17 | L · 10 + Ld18 · 12 | 60 45 48 50 49 58 45 45 |
| 12 | barbarian | 143 / CLASS15 | L · 10 + Ld25 · 12 | 65 40 45 50 58 42 50 50 |
| 13 | orc-warlord | 24 / ENEMY024 | 16 · 20–90 · 0 | 100 70 80 50 75 50 50 50 |
| 15 | wraith | 23 / ENEMY023 | 15 · 30–90 · 0 | 100 10 30 80 95 50 85 50 |
| 19 | vampire | 28 / ENEMY028 | 19 · 28–154 · −2 | 100 90 80 100 95 100 100 50 |

[Archetypes](../../../main_project/content/npc/stronghold.json) keep the
stock hostile reaction, stock sight, Speed-derived locomotion, dry medium,
door opening and bashing. Skills use min(100, 30 + 5 × assigned level).
Casters use 80 for the six schools and 100 + 10 × level magicka. The project
uses explicit metre capsules and the delivered male human form. Knight has
ordinary class level and no Watch bonus. Mobile 28 has its own assignment,
independent of Vampire Ancient. These mappings preserve the existing public
names, identification and remains disclosure rules.

| Actor | Team / language | Classic weight · height / radius (m) | Outfit | Loot / map % |
| --- | --- | --- | --- | --- |
| Spellsword | Knights and Mages / Etiquette | 350 · 1.80 / .32 | 0 or 1 | P / 1 |
| Centaur | Centaurs / Centaurian | 1200 · 2.05 / .45 | 1 | C / 1 |
| Knight | Knights and Mages / Etiquette | 350 · 1.80 / .32 | 0 or 1, bow | T / 1 |
| Barbarian | Criminals / Etiquette | 350 · 1.80 / .32 | 0 or 1, bow | T / 0 |
| Orc Warlord | Orcs / Orcish | 700 · 1.95 / .39 | 2 | T / 2 |
| Wraith | Undead / none | 0 · 1.75 / .35 | none | I / 1 |
| Vampire | Undead / Etiquette | 400 · 1.80 / .32 | none | Q / 3 |

[Outfits](../../../main_project/content/npc/outfits.json) preserve the actual
hand reservations, player-level quality and 122–127 weapon pool for 1 and 2.
The armor rolls are 75% and 90% per piece respectively. The two archers
carry finite ammunition. The Spellsword uses a casting animation.
[Keyed loot](../../../main_project/content/items/LOOT_PROVENANCE.md#enemy-assignments)
retains all first 47 source rows, C/T compatibility and existing pool providers.
P has 10% books, Q 35% clothes, I zero gold, MI 2% and RL 5%. Each actor
has a separate map rate, 3% potion and 2% recipe. A valid empty result stays
empty. The checks verify policies and sampled outcomes. Frequencies were not estimated.

The four new monster soul strengths are 3000, 1000, 30000 and 70000 in table
order. Career saving throw bytes give Centaur and Wraith resistance mask 2,
Vampire immunity 68, Barbarian immunity 4 and Knight immunity 1. Others keep
neutral defaults. The two undead counter invisibility, chameleon and shadow.
Neither inherits Skeleton weapon modifiers. Both require rank 2 on the
applicable weapon route. The ordinary unarmed route bypasses that threshold.
Natural ranges are 5–15, 5–50, 20–45 and 20–50 in monster order.
COMBAT compares truncated averages from the actual weapon and first active
natural component before a material check. The Centaur's 124 (1–12) and
Warlord's 123 (3–21) both lost to the natural component. No second attack
is substituted when a selected weapon is ineffective.

Wraith alone uses the new dry air policy. Base weight stays zero, with
knockback explicitly ineligible before division. Other flyers retain force.
The resumed Wraith had 1.5 m floor clearance. A noncommitting short probe
cleared, downward travel was blocked and a controlled sweep could not cross
the closed PH door at placement 1, record 94. The fixture restores the arrival
transform before play. Pursuit moved from (13.04233, 2.385, −33.23845) to
(13.00612, 2.201399, −34.29916) in R38. This uses ordinary MOVE collision.

## Spells

`EnemyEntity.cs` 62–76, 352–386 and SetEnemySpells give indices.
`DaggerfallSpellReader` and `EntityEffectBroker` convert the selected edition.
Suffixes below belong to `classic-spell-NNN`. Wraith gets indices 0x1C and
0x1F (026, 029), Vampire 0x33 (047). Spellsword uses the assigned class
level and min(floor(L / 3), 6). The seven ordered lists are

| Levels | Suffixes |
| --- | --- |
| 1–2 | 015, 019 |
| 3–5 | 020, 021, 029 |
| 6–8 | 005, 006, 020, 023, 029 |
| 9–11 | 007, 046 |
| 12–14 | 007, 009, 013, 057, 062 |
| 15–17 | 007, 009, 013, 032, 057 |
| 18+ | 007, 009, 013, 027, 029, 032, 057 |

The independent recipe check quotes RULE-018 at school skill 80. AI uses
`buff-self` for self and `harm` for hostile entries. Rows 025, 049 and 067
exercise shared bindings only. They grant no new stock AI choice.

| Index | Suffix | Source name | Target, element | Components in order | Cost |
| --- | --- | --- | --- | --- | ---: |
| 6 | 005 | Invisibility | self, magic | invisibility-normal | 27 |
| 7 | 006 | Wizard's Fire | projectile, fire | damage-health | 24 |
| 8 | 007 | Shock | touch, shock | damage-health | 19 |
| 10 | 009 | Free Action | self, magic | free-action | 5 |
| 14 | 013 | Fireball | area-range, fire | damage-health | 22 |
| 16 | 015 | Ice Bolt | projectile, cold | damage-health | 49 |
| 20 | 019 | Ice Storm | area-range, cold | damage-health | 70 |
| 22 | 020 | Spell Shield | self, magic | spell-resistance | 99 |
| 23 | 021 | Silence | touch, magic | silence | 76 |
| 25 | 023 | Fire Storm | area-self, fire | damage-health | 42 |
| 27 | 025 | Spell Drain | projectile, magic | damage-magicka | 64 |
| 28 | 026 | Far Silence | projectile, magic | silence | 114 |
| 29 | 027 | Toxic Cloud | area-self, poison | damage-health | 50 |
| 31 | 029 | Lightning | projectile, shock | damage-health | 37 |
| 34 | 032 | Wizard Rend | touch, magic | damage-magicka → paralysis | 80 |
| 50 | 046 | Paralysis | touch, magic | paralysis | 81 |
| 51 | 047 | Sleep | projectile, magic | damage-fatigue-over-time | 58 |
| 53 | 049 | Hand of Sleep | touch, magic | damage-fatigue-over-time | 39 |
| 60 | 057 | Balyna's Antidote | self, magic | cure-poison | 46 |
| 67 | 062 | Energy Leech | touch, magic | transfer-fatigue | 63 |
| 75 | 067 | !Somnalius | touch, magic | damage-fatigue-over-time | 37 |

[Resource bindings](../../../main_project/content/magic/resource_spells.json)
cover 1/1, 4/2 and 11/9. Record 071 (index 79) still fails as a whole at
slot 1 because the second component has invalid magnitude progression. Preserve the existing exact-input Free Action correction and apply
later winners normally. Six effect-specific classic schedules follow the
DFU SetProperties coefficients for continuous fatigue damage, spell point
damage, fatigue transfer, paralysis, silence and cure poison. Native training
rates stay separate. Project effect schools remain thaumaturgy and illusion
for paralysis and silence (DFU Alteration and Mysticism). The NPC school
skills here are equal. No unrelated school change was made.

The five element profiles use flight record 0 and impact record 1 of
TEXTURE.375–379 for fire, cold, poison, shock and magic. Cast / impact
DAGGER.SND pairs are 84/89, 85/90, 82/87, 83/88 and 81/86 respectively.
Only ranged modes need the flight. Self casts have no impact clip.

## Combat and presentation

These are displayed image slots per animation, in draw order. A digit is
one 100 ms frame at unmodified Speed. The positions after @ are zero-based
contact times in frame units. The first marker ends windup. The remaining
time through sequence end is recovery, including later markers. COMBAT
scales the frame interval by permanent / live Speed with the existing
floor and clamps. AV reads its committed slot. The [existing cursor](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md#multiple-contacts-in-an-animation-2026-12-15)
retains a selected variant and only the next unfinished contact during
skips or technical retry. Interruption cancels future work.

| Actor | Secondary | Tertiary | Primary |
| --- | --- | --- | --- |
| Knight, Barbarian | 33% 012345 @2 | 33% 553210 @3 | 34% 0012210 @3 |
| Centaur | 50% 01112332112334 @5,10 | — | 50% 01112334 @5 |
| Orc Warlord | 33% 450 @1 | 33% 0123350450 @2,8 | 34% 012345 @2,5 |
| Spellsword | 33% 543210 @3 | 33% 012210 @2 | 34% 012345 @2 |
| Wraith | — | — | 100% 0123 @3 |
| Vampire | — | — | 100% 012345 @4 |

The [extractor](../../../main_project/tools/build_enemy_visual_catalog.gd)
had treated the C# token `4 -1` as 41. For mobile 24, sequence 3 only,
the matching token now yields one 3. A literal 41 remains 41. Only that
inventory cell changed. The two actual −1 tokens give two contacts.
Centaur has attack images 0–4. Its fallback strike uses the first hit
image 3, separate from COMBAT's elapsed marker 5. The source checks
select the first and last draw of every variant and compare images,
marker positions and total duration. Live play sampled the primary
Centaur and two-contact Warlord. Other variants use the same unchanged
[commitment implementation](../../../main_project/scripts/combat/enemy_attacks.gd).

* DaggerfallMobileUnit and local records give eight sectors, reflected
  sides and bottom-centre pivots. The Wraith reverses lateral sectors 2
  and 6. Knight and Barbarian share TEXTURE.488 with Warrior. Spellsword
  uses 476 and cast records 20–24 (EnemyMotor 132–137). Centaur uses
  263, Warlord 279, Wraith 278 and Vampire 283. The last two cast from
  records 5–9. Human remains reuse the ordinary human profile. Monster
  remains use archive / record 406/0, 096/2, 306/0 and 096/3.
* SetupDemoEnemy 132–138, TextureReader 235–238 and 397–411, and
  BaseImageFile 260–261 give the Wraith palette. Index zero stays clear.
  Map 14 to 247 and other nonzero indices to (96 − index) modulo 256.
  Alpha is 180 except clear mapped zero and opaque 247. Sprite blending
  preserves it. Vampire and Wraith suppress shadows. Classic spectral
  and ordinary textures have separate keys per locked ticket. Replacing
  external images retains authored color. Retire both caches with the
  existing visual owner. No claim of DFU emissive shader equivalence.
* Human, Centaur and Warlord feedback includes metal parry 428–436.
  The undead use no parry. Wraith impact uses 380/2, other blood 380/0.
  Body fall uses 15. Monster move / bark / attack ordinals begin at
  139, 186, 183 and 198 respectively in table order. Within 16 m, the
  attract timer chooses move or bark at 3–9 seconds. Attack chance is
  1/2 on an attack edge. Humans have no move or bark, and retain the
  project male 390 sample with 1/5 melee chance. Controlled scheduling
  checks use cosmetic RNG seed 13, verifying expiry and no repeats on
  the same edge. Bow and spell cues use their own release events.
* FormulaHelper 574–581 and Internal_Strings.csv's materialIneffective
  lead to the player-only `play.material_ineffective` HUD route in
  [recovery.csv](../../../main_project/content/text/recovery.csv).
  Against Vampire, steel generated one ineffective result, zero loss
  and one “The material of the weapon you are using is ineffective.”
  Silver and bare hands reached ordinary resolution (both missed).
  No fallback or repeated explanation. The notice wraps and expires on
  the normal passive HUD. It takes no input focus.

## Integration

[Rest](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters) reads current
WORLD type and CHAR level. Rule checks independently exercised all ordered
picks and RNG bounds for L1 rolls 80/81/95/96 (0–5, 0–2, 0–2, 0–3),
L4/80 (1–7), L5/96 (0–7), L6/96 (0–19), L10/80 (7–13), L25/1 (14–19)
and shortened, repeated and empty replacement windows. Holes are skipped
after window selection. No draw for an empty pick. A level-one seed cannot
produce any new actor.

The [rest fixture](../../../main_project/tests/ph_rest_cases.gd) enters
Explore Privateer's Hold normally at 13:30. The [roster helper](../../../main_project/tests/ph_ambient_roster_cases.gd)
supplies threshold practice on the six selected skills, runs CHAR advancement
and confirms each reward and attribute allocation through the open sheet.
This accelerates earning levels without editing the level or bypassing entry
validation. The Vampire and effects duels also start at controlled full
player health in unsaved sessions. A nearby source Archer triggers an actual
denial after three non-alerting queries. Its transform is restored before
submission. Each seed below is a hex byte followed by 31 zero bytes. Stock
1/36 per eligible minute within the first 12 minutes of each 144-minute
period. Up to 48 placement attempts in the horizontal 8–20 m band.

| Stage after `encounter-` | L, seed | Activity | Gate minute / percentile / slot | Distance m | Total / placement draws | Headless / rendered |
| --- | --- | --- | --- | ---: | --- | --- |
| spellsword | 6, 25 | timed | 58 / 4 / 7 | 8.027 | 24 / 17 | R13 / R50 |
| centaur | 8, ba | timed | 60 / 33 / 8 | 14.516 | 53 / 44 | R44 / R46 |
| knight | 9, 19 | loiter | 54 / 73 / 9 | 8.690 | 27 / 24 | R17 / R48 |
| barbarian | 12, b7 | heal until well | 54 / 7 / 12 | 15.616 | 12 / 9 | R19 / R49 |
| warlord | 13, 19 | loiter | 54 / 73 / 13 | 8.690 | 27 / 24 | R45 / R47 |
| wraith | 15, 70 | timed | 60 / 8 / 15 | 8.567 | 26 / 17 | R38 / R51 |
| effects (Spellsword) | 18, 10 | timed | 56 / 27 / 16 | 13.394 | 8 / 3 | R52, component checks |
| vampire | 16, 1a | timed | 54 / 66 / 19 | 14.092 | 31 / 28 | R35 / R42 |

The stock R → L → 2 → Enter course ran for Knight. Other runs opened R,
then submitted the same owner request (nine hours, two loiter hours or
heal-until with a one-point deficit). All interrupted once at +60 minutes.
No coincident recovery or Medical practice. Loiter never healed. Every
opening assignment survived unchanged. The actor entered the live sensory,
combat and visual rosters. The matched level-one control kept one earned
hour. The override-only edge course exercised exhausted placement batches,
the inclusive 480-minute alert limit, expiry, skipped loiter and partial
heal interruption. The uncapped course inherited all 20 entries, admitted
four living actors at 9.15–17.38 m and checked refresh and release of a
shared alert. Neither course changes the shipped policy.

### Observed delivery

After verifying ordinary placement, the fixture holds a PH lane and
camera at controlled positions for reproducible targeting. Real tactics,
weapon and spell payment, defenses, collision, feedback and opponent
actions continue at 60 steps per second. The numbers are local fixture
ticks. Different initial simulation phases can shift a cue by a few ticks.

* Rendered Centaur settled 13 damage at tick 32. Warlord delivered 35
  at 14 and failed its second hit gate at 32. The primary variant
  advanced through all six images. Headless attack voices were observed
  for both. A random voice is not required on every rendered swing.
* Rendered Knight released at 167 and hit at 180. Barbarian released at
  148 and hit at 161. Both spent exactly one arrow for 10 damage.
  Their bows used 488/20 frames 3, 2, 0, 1, 2. Shared male art is expected.
* The two cold readers released Lightning for 37 at 215 and applied
  it at 232. Spellsword showed 476/20 frames 0–3. Wraith holds 278/5/0
  and barked at 229. Vampire showed 283/5 frames 1 and 5. It paid 58
  at 44 and the player resisted Sleep at 61. The headless outcomes agree.
* R52's [isolated spell checks](../../../main_project/tests/ph_ambient_effect_cases.gd)
  used a temporary book on a real Imp with 120 magicka for the 18
  independent release admission, utility, media and clip checks. Admission
  caused no payment. Only Antidote was unnecessary against clean state.
  The book was released before combat. These checks cover every grant's
  input conditions. They do not stage all 18 as autonomous selections.
* In that unsaved duel the slot-16 Spellsword retained its actual seven
  spells. The opposing Imp received three additional grants. Pool amounts,
  positions and designated coordinator requests were controlled. Real
  paid delivery applied Nux Vomica after resistance. Antidote then removed
  it for 46. Energy Leech transferred 704 internal fatigue units, capped
  at recipient capacity. Repeating against 1 fatigue left 1 and returned
  `unsupported-npc-fatigue-depletion` before mutation. Sleep was resisted,
  then installed a timed contribution and dealt 704 (11 × 64) in a pulse.
  The Spellsword's Shock killed the first Imp. Against a second living
  Imp, each paid Rend (80) resolved magicka then paralysis under one cast
  ID. Three resisted drains preceded 26 actual magicka damage. The target's
  Free Action protected it from paralysis. No pending transfer or stuck cast.
  R55 independently checks the same periodic owner through actual player
  depletion, protected-hour recovery and release with controlled source
  settings. [CHAR-022-D07 remains in force](../MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md).
* A controlled lethal COMBAT intake ends each combat sample. Remains
  retained the original inventory, cleared equipped flags and were read
  twice without a loot draw. Remaining record counts in table order for
  Spellsword, Centaur, Knight, Barbarian, Warlord, Wraith and Vampire were
  9, 9, 9, 12, 10, 0 and 10. Original weapon item 102 from the restored
  Spellsword and 114 from the Warlord entered player custody. Retrying
  corpse preparation did not regenerate them.

### Review captures

The rendered runs use Forward+ D3D12 on Intel UHD Graphics 630 at
1152×648. Reviewed R46/47 `ambient-centaur-attack.png` and
`ambient-orc-warlord-attack.png`, R48/49 `ambient-knight-bow.png` and
`ambient-barbarian-bow.png`, R50/51 `ambient-spellsword-cast.png`,
`ambient-wraith-pursuit.png` and `ambient-wraith-cast.png`, R42
`ambient-vampire-cast.png` and `ambient-material.png`. The Wraith is
translucent against the stonework after restore. The close melee view
crops the lower body. The earlier Vampire capture retains skill notices
from accelerated progression above the action. Later fixtures advance those
notices only after returning to play. No HUD behavior was changed for tests.

Compared `rest-ambient-encounter.png` (R28, R48) and the five
`rest-ambient-visible.png` arrivals in R42 and R46–49 with the [DFU measurements and control trace](PH-16-REST-ROSTER-2026-12-20.md#presentation-comparison)
and [earlier screenshot comparison](PH-16-R1-UI-POLISH-2026-12-08.md).
DaggerfallRestWindow 264, 348, 453 and 793 subscribe, set abort, interrupt
and show TEXT.RSC 354. REST00I0–02I0 retain the 105×41 counter at y=50
(about x=435, y=162 here). The yellow readout shows 8 hours left on the
timed route or 1 for loiter. The centred parchment covers Stop, retains
the vitals and discloses only “There are enemies nearby.” The full message
button owns focus. R dismisses it with one dialog click (ordinal 360) and
no attack or reopen. The HUD resumes over the same foe. The stock view,
input dialog and ten-minute update timing are unchanged. This checks
rendered stock frames and cue dispatch against source measurements.
There was no live DFU side-by-side run or physical sound-device assessment.

## SAVE and mod support review

TIME gates SAVE through settlement. During a technical hold,
[NPC](../../../main_project/scripts/npc/rest_encounters.gd) keeps the
selected request, visit, gate, minute and batch for the construction
consumer. After activation it keeps the same actor through relevance
and `prepare_ambient`. Completion, exhausted placement, cancellation or
retirement release the corresponding work. R58 and R59 submit a released
batch again and require stale rejection without time or draws. Keep the
current actor, pose, assigned level, vital pools, custody, spell entries,
cadence, active effects and remains with their actual owners. No new
processing journal, save format or migration. Existing [PH-21 retirement
and reset](../DUNGEON_POPULATION_CONTRACT.md#bounded-departure-and-return)
still govern successful departure and return.

* The equipped level-six Spellsword and airborne Wraith saved immediately
  on settlement. Separate readers compared actor and operation IDs, visit,
  current level, generation, pose and facing, clock, alert and deadline,
  spell IDs and learned IDs, native cadence, pools, loot, item IDs and
  equipment before resuming. One restoration notification, no activation,
  no pending request or repeat generation, loot or population draws.
  Both continued in actual combat. NPC rejected a different slot and WORLD
  rejected a different layout or an actor outside the locked table on
  detached captures. Neither changed the playable session.
* The post-implementation review used only run-local disposable roots.
  The installed `rest.encounters` package contributes `rest.json` with
  `["dungeon-spellsword","","dungeon-spellsword"]`, a second table,
  living limit one and numerator zero. `actors.json` replaces the first
  tier with Sleep and supplies a fixed silver claymore (122). Loose
  `Overrides/rest.json` supplies 1/1 and `names.json` supplies Sentinel.
  This is a level-one override demonstration. The installed table and
  equipped item 114 survived the loose patches. A separate steel weapon
  112 remained carried. Recovery from a held body, two equipment
  acknowledgements and a busy spell owner kept time, RNG, grants, body
  and ID stable. Only one actor became available. Saving stayed blocked
  until preparation completed.
* Menu publication locked the winners. A separate process replaced only
  table 2 with Warrior / Rogue, retaining table 3 and the odds, and refused
  the incompatible arrival before activation. Removing that competing
  table on the next restart restored the compatible arrival. The saved
  Spellsword then paid 58 for Sleep, which was resisted. Original item
  112 was retrieved. R57 independently preserved the older Nightblade
  package, fault injection, table precedence, recovery and finite arrow.
  R58 retained contributor mode and the one-foe cap, suppression of
  capped draws, release on defeat and a new identity on the next arrival.
* R21 reproduced misleading attribution. An installed bad attack reference
  could blame the loose author, a sequence with image 41 could blame the
  shipped actor, and a ground policy on Wraith could blame its stock body.
  [Reference validation](../../../main_project/scripts/data/enemy_archetypes.gd)
  now follows the actual field winner. R23 attributed the missing attack
  at `catalog#dungeon-knight`, both motion failures at
  `catalog#dungeon-wraith`, missing loot at `catalog#dungeon-vampire-loadout`
  and incomplete tier at `catalog#dungeon-spellsword` to `actors.json`.
  The out-of-range sequence points to `frames.json` at
  `profiles#orc-warlord` despite a later reach change. A malformed marker
  list instead failed definition validation in that file. No candidate
  leaked into live DATA. Fixing A retained B's provenance and reach 2.5.
  R56 independently checked missing hostile, wrong-kind body and unknown
  alert mode under the subsequent odds patch. Rest's reference projection
  did not change.

## Costs and shipped inventory

The reused pre-edit comparison is the [last passing writer](PH-16-REST-ROSTER-2026-12-20.md#cost-and-evidence-boundaries)
at `ph-rest-headless-6cf4110aadc54561bc104cc51f47d317`. Checked its
source identity, fixture and result. The engine, 716 recorded project
files and 12 recorded classic inputs matched before edits. R0 confirmed
the preceding rule expectations. R14 recorded 719 project inputs
(29 changed, three additional), the same engine and expanded classic
hashes. Both had an empty disposable user path, the project import
cache, no competing test, no extra capture and no OS cache flush.

| Headless control | Before | R14 | Change |
| --- | ---: | ---: | ---: |
| Folder preparation, µs | 13,770,379 | 13,838,042 | +0.49% |
| Synchronous drive, µs | 286,805 | 289,165 | +0.82% |
| Gate + window + pick + placement draws | 10 + 1 + 1 + 7 | 10 + 1 + 1 + 7 | 0 |

Both started with 42 assigned residents, no population draws on opening
and seed 0c. The nine-hour request selected Archer at position 4 on
percentile 12 at +63 minutes. Interruption at +70 retained one recovered
hour. The 8.039 m placement and 19 total draws match. This comparison
precedes the later material notice and diagnostic repair. Those changes
do not alter selection or the matched drive. The single folder measurement describes R14.

* R53's unalerted loiter took 213,036 µs with zero population draws.
  Four later separate placements took 34,120 / 90,331 / 106,836 / 40,306
  µs, with 11 / 12 / 20 / 22 draws. These controlled odds show growth
  beyond three living foes. They are different placements. Placement
  draws include directions and distances. Physics calls were not counted separately.
* At unmodified odds R35 Vampire spent 235,798 µs in the drive and
  R52's seven-spell Spellsword 271,497 µs. Their first three observations
  waited on cadence. The fourth took 8,213 / 8,297 µs for the whole step,
  3,067 / 3,266 µs in tactics and 2,813 / 3,003 µs preparing the choice.
  Each built one book view, checked one aim and considered only the
  applicable one / two ranged entries. Centaur's first observed update
  did no spell queries. The Knight's 913,295 µs rendered control drive
  includes UI delays and is unsuitable for synchronous cost comparison.
* Rendered new profile decode counts were 55 Centaur, 60 Warlord, 80 each
  Knight, Barbarian and Spellsword, 45 Wraith and 60 Vampire. First-step
  counts stayed flat, including the resumed full presentations at
  660 / 625 decodes in R50 / R51. The extra palette is built only for a
  requested spectral classic frame. Separating keys avoids tinting a
  shared ordinary texture. Recoloring every render or preloading the
  candidate catalog would perform unnecessary work. No new scheduler,
  idle traversal, speculative spawning or per-frame content reads.
  These observations do not isolate GPU cost or establish a budget.
* Installed and loose first use R59 took 16,248,478 µs to prepare,
  206,797 µs for the unalerted loiter, and 109,226 µs for a ten-minute
  encounter drive including injected retries. The mod has different
  gates and work from the stock control. The restart reader is separate.

[Stock composition](../../../main_project/tests/stock_composition.gd)
retains 72 domains and 91 resources. Before changing expected counts the
first audit exposed a Centaur strike beyond the five-image fallback. R2
then reported nine changes (+68). The later notice accounted for one
more in R25. R26 confirmed 40,593 records, up from 40,524.

| Domain / resource | Before | After | Cause |
| --- | ---: | ---: | --- |
| `av.enemy-visuals` / catalog | 4045 | 4051 | Four corpse images and two human profiles |
| `combat.corpses` / profiles | 16 | 23 | Seven preparations |
| `combat.enemy-attacks` / profiles | 7 | 12 | Knight and Barbarian reuse Warrior |
| `combat.physical` / profiles | 35 | 42 | Seven combat models |
| `item.loot` / catalog | 131 | 138 | Seven profiles |
| `magic.objects` / profiles | 49 | 53 | Four monster souls |
| `npc.archetypes` / catalog | 50 | 72 | Seven actors, bodies and loadouts plus outfit 2 |
| `npc.movement` / profiles | 5 | 6 | Air policy without knockback |
| `npc.spellcasting` / profiles | 31 | 40 | Nine additional purposes |
| `text.catalogs` / recovery | 59 | 60 | Player material notice |

`classic_access.gd` participates in the ten-file shipped generator digest.
R3 compared canonical and generated geography and layout inputs.
The eligibility pin changed from `2a3fc7c7bfb66247` to
`90a3656929ac20af6c36ca5d95bc06f2a64908ce289e21db48e0c89728cf7ce5`.
Geography (23,931,464 bytes) and layout (39,703,376 bytes) retained
their original byte and content pins. R5 covered cache population, hit,
corruption and recovery. No baseline payload was committed.

## Reproduction and inputs

Run one selector at a time from the repository root. The stage names
below use the [rest launcher](../../../main_project/tools/verify_ph_rest.ps1).
Use `-Mode rendered` for the matching rendered rows. Writers automatically
start the reader, and packages insert the competing loose process first.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-sources
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-rules
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-writer
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage encounter-knight
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage encounter-wraith
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage encounter-roster-package
& ./main_project/tools/verify_magic_exhaustion.ps1 -Mode headless -Stage periodic
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

**Human route.** In Explore Privateer's Hold with an earned level of
at least 4, have an enemy see you or receive an actual R denial. Get
clear of immediate threats while the shared alert is active. Try R,
F, 9, Enter, or L and 2 from the rest window. At level 6+ an upper
percentile roll can reach the entire list. Ordinary play may be quiet.
Dismiss the warning, look around, save and reload the living encounter
or defeat the foe and take a surviving possession. Bring Silver or
better for the undead. The rendered Knight selector above is an
automated reproduction at a controlled earned level, independent of
personal saves.

Project code and DATA are local changes. DFU 1.1.1 source and derived
mappings use the existing [MIT attribution](../../../main_project/content/npc/DFU_LICENSE.txt).
Bethesda files stayed external and read-only. No new library, asset
distribution or original executable comparison. Godot console SHA-256
`c8f0a6bc45a19b33541501e57f6f7cd972ab18453743266339d495cbbe846643`.
Each run records project inputs in `source-identity.json` beside the
fixture and result, except the parser check. R52 and later rest manifests
record 721 project files and 31 external inputs, including the five
element archives added to capture then. The following are SHA-256
prefixes for the selected local edition, individual career bytes and the
pinned DFU files relative to Assets/Scripts. Full career digests are in
the corresponding archetypes.

```text
7f4bec7fa54cf633  REST00I0.IMG
8d9f0c27b38393ec  REST01I0.IMG
a5f49e72a85093e2  REST02I0.IMG
52f78f0b509ea36c  CHAR02I1.IMG
8744e48e64017a94  ART_PAL.COL
53d4b92cfcd0d215  FONT0003.FNT
61451b004fab69c6  CLASS01.CFG
88ffd4f642aea3fa  CLASS15.CFG
a136c8d540f265d6  CLASS17.CFG
d8b34e983a9c646c  SPELLS.STD
63538968d94c63a2  TEXTURE.096
17b4e6c9614766f3  TEXTURE.306
96f59d7192d9c5c8  TEXTURE.406
5f7255f09d942e86  TEXTURE.380
f977ba88b8e131c2  TEXTURE.263
47ac259544af6e24  TEXTURE.278
26b2bb8c987b3478  TEXTURE.279
b1ff26e76caaf8b9  TEXTURE.283
2fd1e27994cb6073  TEXTURE.476
f9df038100494f4a  TEXTURE.488
fcb88bf1bea98456  MONSTER.BSA
fbb6195ba72f9b27  DAGGER.SND
cdbf1d8caced2888  TEXT.RSC
6a5b6ced31a523e9  TEXTURE.375
6cab982934692ae8  TEXTURE.376
e2e61974c8b881ec  TEXTURE.377
35a1aa638fcbd5f9  TEXTURE.378
5356e58e98a4b513  TEXTURE.379
9908b4f1a7d3e3aa  MONSTER.BSA / ENEMY008.CFG
d7d3ecad73d0ce78  MONSTER.BSA / ENEMY023.CFG
ad1291530a5e437a  MONSTER.BSA / ENEMY028.CFG
55805c4ab8e7a84d  MONSTER.BSA / ENEMY024.CFG
743e92a606dccd7d  Utility/EnemyBasics.cs
4ce3fe4ca93909f0  Game/EnemyAttack.cs
b559a3b665070a78  Game/Formulas/FormulaHelper.cs
d6e41e04c8f96ad2  Game/WeaponManager.cs
05925fac13123c67  Utility/TextureReader.cs
6472c74fa7565567  Game/Entities/EnemyEntity.cs
3946a056c99ae87a  Game/MagicAndEffects/Effects/Restoration/CurePoison.cs
6696f9b4ff46fa28  Game/MagicAndEffects/Effects/Mysticism/Silence.cs
3d95b6f312bba2cf  Game/MagicAndEffects/Effects/Destruction/ContinuousDamageFatigue.cs
4455e19cfecc756c  Internal/DaggerfallMobileUnit.cs
107f6373093df905  Game/SetupDemoEnemy.cs
c1957011722383d3  Game/UserInterfaceWindows/DaggerfallRestWindow.cs
93d1dfa0332a6be2  Game/MagicAndEffects/Effects/Alteration/Paralyze.cs
7cccef934cc5b780  Game/Items/LootTables.cs
7017a98e18cee847  Game/EnemyMotor.cs
4428a80493be9cb6  Game/MagicAndEffects/EntityEffectBroker.cs
cfe1f7aa17dd136b  Utility/RandomEncounters.cs
119cc251b5461faf  API/BaseImageFile.cs
c63bdafb69deb9f4  Game/MagicAndEffects/Effects/Destruction/DamageSpellPoints.cs
5045637f39e15027  Game/Items/ItemHelper.cs
2e638435b7bfc21e  Utility/DaggerfallSpellReader.cs
5dc184efc2fe32af  Game/MagicAndEffects/Effects/Destruction/TransferFatigue.cs
```

## Verification ledger

All paths below are exact directories under `main_project/tests/.runs/`.
For PH runs prepend `encounter-` to the selector. Plus signs between
counts separate the writer, optional competing loose process and reader.
Numbers are passing assertions except where marked failed or as a count
mismatch. The launcher rejects script errors even if a partial report
looks successful. Godot logged the known Windows certificate-store warning.

| ID | Root | Stage and result |
| --- | --- | --- |
| R0 | `ph-rest-headless-99c36f30be9649beb85ca0e0aa6abbca` | rules 77 before edits |
| R1 | `launch-audit-headless-d589d5dce44141d8846ecfdb9a1df132` | stock failed, Centaur fallback strike |
| R2 | `launch-audit-headless-cb348a513c2948fe94935f4e588dae42` | stock inventory mismatch +68 |
| R3 | `launch-audit-headless-cb23eb9699e94cb4b4f0aa25aa231efb` | baselines 36 |
| R4 | `launch-audit-headless-117a58d40fc1450b997f73f51982836e` | stock 11 at +68 |
| R5 | `launch-audit-headless-91d6b8acd8d44f04a427fdca6c892fe3` | cache seed 15, hit/fault/recover 14 each |
| R6 | `ph-rest-headless-c062648d132345259d2b584b6fd77dc3` | sources failed, extractor parse |
| R7 | `ph-rest-headless-2022bc3466b24f9685d82ed29bb5eb34` | sources failed, fixture types, audio ordinal and C/T keys |
| R8 | `ph-rest-headless-1d8c3f76b7894456882831ecce4935a8` | sources failed, invalid conversion callable |
| R9 | `ph-rest-parse-8b7d8ef28f094c88bc414f2b841bbf37` | parser check, no gameplay result |
| R10 | `ph-rest-headless-abbee2e68a4d4c59a664fe322eb5f0b9` | sources 323 before AV additions |
| R11 | `ph-rest-headless-354d9f37e8e64dc6856953d2f0111d2b` | rules 102 |
| R12 | `ph-rest-headless-79206a0726ec4058aa1edd9da8ed2b2f` | spellsword failed, sheet not open |
| R13 | `ph-rest-headless-21c4ee61ac0f4ffba8ff317afb8f011d` | spellsword 85 + 42 |
| R14 | `ph-rest-headless-1adbf96ccb0348c6958e14c08c21f34e` | writer 62 + 20 |
| R15 | `ph-rest-headless-41b373d89e87430f94d1cb5f56893e4f` | vampire 128 |
| R16 | `ph-rest-headless-3ca070b995d04b91925a810cbf48cda0` | centaur 110 |
| R17 | `ph-rest-headless-478821dedf654c63ad0ec35998a4ab01` | knight 113 |
| R18 | `ph-rest-headless-492a520f4bcc42de86a2cfb54647e152` | wraith 113 + 39 |
| R19 | `ph-rest-headless-65bfae93afb5461b8637a5ac96157312` | barbarian 120 |
| R20 | `ph-rest-headless-2a369c0574c34a5e82e777e4a89111fe` | warlord failed, invalid nine-hour loiter |
| R21 | `ph-rest-headless-4bb4395d191a49cab3da36ce5984dcc9` | roster-invalid failed, misattribution |
| R22 | `ph-rest-headless-ed0880d58a98476888e745a6cb3efa22` | warlord 132 |
| R23 | `ph-rest-headless-33b96d26580b482e8620a2754e151e04` | roster-invalid 17 |
| R24 | `ph-rest-headless-0e7ec3de208b4465b40083da8eb485bd` | roster-package 92 + 12 + 49 |
| R25 | `launch-audit-headless-35503de6f3494cc0b10e614c6b7c3bc0` | stock mismatch +1 text |
| R26 | `launch-audit-headless-0a6026dcb64d41b995075fb5eba98798` | stock 11 at +69 |
| R27 | `ph-rest-headless-f2c0f27569794a60860bbda02a3ec5c4` | vampire failed, unarmed kit setup |
| R28 | `ph-rest-rendered-e9f1d4b0d7f24e98868371a8ce2d66ad` | centaur 115, close camera aim needed work |
| R29 | `ph-rest-headless-e1dddf4233b148af9c5a74d9c87fa968` | effects failed, zero-magicka partner |
| R30 | `ph-rest-headless-2130f1c63fea45869f224f52e6d2228a` | vampire failed, recovery fixture |
| R31 | `ph-rest-headless-b1f980f999544d6fa9c9771be716784c` | effects failed, absent Shaman |
| R32 | `ph-rest-headless-8cfc2ce8165a4f4d9100d5aa81ad8b9d` | vampire failed, unsettled hand |
| R33 | `ph-rest-headless-423dfbf871ea4d0a83c85be85a9ec8ce` | effects failed, busy Imp |
| R34 | `ph-rest-headless-c30cfe6531464ad4a012807861b46d51` | vampire failed, weapon draw setup |
| R35 | `ph-rest-headless-45ab88b8fd7c47579bd50dc50175797d` | vampire 147 |
| R36 | `ph-rest-headless-6a6ab8b222bc4566ae2f2015bcebc164` | effects failed, first opponent died |
| R37 | `ph-rest-headless-c50a0825532a40248de93c2a40517aca` | effects failed, interleaved cast attribution |
| R38 | `ph-rest-headless-927771cc082b483b929730851e8fe162` | wraith 115 + 41 |
| R39 | `ph-rest-headless-3e8c59cac0ce450babc81c528bcae08f` | effects 168 before all-tier probes |
| R40 | `ph-rest-rendered-43854a2ec9d64adc942f8b7f468492d0` | centaur failed, wrong test provider |
| R41 | `ph-rest-rendered-fde8564e20fc44a7829301d38a5bd09a` | warlord failed, wrong test provider |
| R42 | `ph-rest-rendered-a9a01dbaa1f44eeb8b6fda98c6242518` | vampire 155 |
| R43 | `ph-rest-headless-87c3d60551b1440886f687e7d85e90c2` | sources 359 |
| R44 | `ph-rest-headless-f7709c73688a47bf8f0024f8744197eb` | centaur 114 |
| R45 | `ph-rest-headless-bac4dea0dd4d460497fa1fb8a44c18aa` | warlord 136 |
| R46 | `ph-rest-rendered-a9ae9aa77b3347b9b632dd7f803f3238` | centaur 119 |
| R47 | `ph-rest-rendered-edd834845313458982facddc341ac6ed` | warlord 141 |
| R48 | `ph-rest-rendered-e42a48c82cb940729abc397c8119d76f` | knight 120 |
| R49 | `ph-rest-rendered-611ba978825a4f748adb5a07cf74738d` | barbarian 127 |
| R50 | `ph-rest-rendered-3f58047142a045108cb44934daffcb97` | spellsword 92 + 45 |
| R51 | `ph-rest-rendered-472944f840c0433d9a5efd4ab5ac3a6c` | wraith 118 + 44 |
| R52 | `ph-rest-headless-cfc1a9d4532e4c21a719e6908b6fb14e` | effects 315 |
| R53 | `ph-rest-headless-1695c084a5df44a9945ca07ac45251dd` | uncapped 71 |
| R54 | `ph-rest-headless-bf9836f9721748518dfd7852f9385a50` | edges 56 |
| R55 | `magic-exhaustion-headless-de01dbee102442ff8cc17f271641e162` | periodic 34 |
| R56 | `ph-rest-headless-a21c496a41f54a278c3b290e906d0fc6` | invalid 14 |
| R57 | `ph-rest-headless-b71c839852b44369b867d72bd461b148` | package 93 + 6 + 38 |
| R58 | `ph-rest-headless-75c37771dcf84a07850eb573d4144092` | mod 69 |
| R59 | `ph-rest-headless-d3480b8f47af43a6b695fd153c6ebb66` | roster-package 96 + 12 + 49 |

### Repairs and evidence reuse

* R6–R9 isolated GDScript token typing, JSON number conversion,
  C/T display keys and sound ordinals. R10 and R43 replaced those
  failed attempts. The level setup now opens the real sheet before
  reward allocation and respects the two-hour loiter limit. No
  production admission rule was weakened.
* The duel fixtures were corrected for starting health, a drawable
  kit and settled hand state. The effects check selects a real caster
  with magicka, waits for independent actions, uses another living
  opponent after the first dies and correlates resolutions to the
  exact cast. R52 also isolates fatigue damage after Sleep from earlier
  transfer damage. R40–41 incorrectly called the entry coordinator.
  R44–47 use the bound encounter provider and supersede those attempts.
* R13, R14, R17 and R19 precede the reference attribution and HUD
  correction. Compared identities with R51. Those runtime deltas are
  confined to failure attribution, player material feedback and one
  recovery string. These successful stock inputs trigger neither
  failure case. R35 and R42 cover the changed material route. R23
  retested attribution. R26 and R35 onward have the same production
  inputs as the final rest course. Later changes added fixture and
  observer checks, improved capture framing, separated released TIME
  work and added five external hashes. R58 and R59 exercise the final
  stale replay assertion. No replay of unaffected routes was needed.
* Reuse [prior level-one evidence](PH-16-REST-ROSTER-2026-12-20.md#verification-ledger)
  for individual Warrior, Rogue and Bear behavior. The entry settings,
  their definitions, gate arithmetic, TIME settlement, ordinary melee,
  marker and return owners are unchanged. The expanded table, current
  window assertions, grants, consumers, faults and media have new
  evidence above. The earlier run roots were left alone.
* After process exits, verified exact direct-child paths, fixtures,
  no reparse points, inactive files and no running Godot process.
  Preserved 363 settings, player logs, saves, mods and unique fixture
  inputs in 57 SHA-256 checked `retained-inputs.zip` files. Removed
  114 disposable storage and cache directories including four reproducible
  baseline files. Rechecked all 638 retained files (28,630,282 logical
  bytes) across these 60 roots. No older-root inventory or cleanup.

## Files for review

The change set contains 61 modified files and three additions. The new
files are this report and the two `ph_ambient_*` test helpers. The
user-supplied handoff remains separate.

| Directory | Changed files |
| --- | --- |
| `design_docs/development` | `DUNGEON_POPULATION_CONTRACT.md`, `ENEMY_ATTACK_COMMITMENT_CONTRACT.md`, `ENEMY_PRESENTATION_CONTRACT.md`, `ENEMY_SPELLCASTING_CONTRACT.md`, `MAGIC_CONDITIONS_CONTRACT.md`, `MAGIC_RESOURCE_EFFECTS_CONTRACT.md`, `NPC_CONSTRUCTION_CONTRACT.md`, `NPC_MOVEMENT_CONTRACT.md`, `PHYSICAL_ARCHERY_CONTRACT.md`, `PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`, `REST_ACTIVITY_CONTRACT.md` |
| `design_docs/development/tasks` | `IMP-019.md`, `IMP-020.md`, `IMP-021.md`, `IMP-024.md`, `IMP-033.md`, `IMP-034.md`, `IMP-039.md`, `IMP-041.md`, `IMP-048.md`, `IMP-049.md`, `IMP-058.md` |
| `main_project/content/combat` | `corpse_images.json`, `enemy_attacks.json`, `m2_corpses.json`, `m2_feedback.json`, `physical.json` |
| `main_project/content/items` | `LOOT_PROVENANCE.md`, `loot.json` |
| `main_project/content/magic` | `README.md`, `condition_costs.json`, `health.json`, `object_models.json`, `resource_costs.json`, `resource_spells.json`, `timed_costs.json` |
| `main_project/content/npc` | `README.md`, `classic_visual_inventory.json`, `movement.json`, `outfits.json`, `relevance.json`, `spellcasting.json`, `stronghold.json`, `stronghold_visuals.json`, `warrior_visuals.json` |
| `main_project/content/text` | `recovery.csv` |
| `main_project/content/time` | `rest.json` |
| `main_project/scripts/av` | `combat_feedback.gd`, `enemy_visual_resources.gd`, `enemy_visuals.gd` |
| `main_project/scripts/data` | `classic_access.gd`, `classic_image.gd`, `enemy_archetypes.gd`, `enemy_visuals.gd`, `shipped_cache.gd` |
| `main_project/scripts/session` | `session_shell.gd` |
| `main_project/tests` | `ph_ambient_effect_cases.gd`, `ph_ambient_roster_cases.gd`, `ph_rest_cases.gd`, `stock_composition.gd` |
| `main_project/tools` | `build_enemy_visual_catalog.gd`, `verify_ph_rest.ps1` |
| `design_docs/development/evidence` | `PH-08-16-AMBIENT-ROSTER-2026-12-20.md` |

## Open boundaries

DFU FormulaHelper.OnMonsterHit 1340–1354 uses **one** 0–100 roll.
At ≤0.6 the player receives special vampirism exposure. Otherwise ≤2
takes the Plague path. Mobile 28's combat and Sleep are present. Defer
this mixed branch with [IMP-048](../tasks/IMP-048.md) and
[MAGIC-028](../../design/systems/MAGIC/MAGIC-028.md) until infection,
transformation, immunity, treatment and native continuation are supported.
No standalone Plague roll, inert infection or transformation. Weapon
poison coatings for Spellsword, Knight, Barbarian and Centaur (5% above
level one in the applicable equipment branch) remain separate.

Higher-level marker assignment, water, other locations, full PH-20
continuation, human acceptance, parent tasks and milestone readiness
remain open. PH-25, comprehensive qualification, broad regression,
performance and platform sweeps and Windows debug/release exports are
deferred, awaiting explicit user instruction and authorization.
