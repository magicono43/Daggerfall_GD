# Physical archery: focused DFU trace

Read-only evidence: `reference_material/daggerfall-unity-1.1.1-cve-2025/`.
This is the pinned DFU 1.1.1 snapshot, not original executable verification.
Gameplay authority is COMBAT-007/008/009/017 and NPC-016. PROJECT-DATA-D01
authorizes the documented, replaceable baseline choices below.

## Player release chain

`WeaponManager.Update` recognizes bow input without melee mouse direction,
holds StrikeUp at frame 3, consumes Activate/ten-second held timeout, and uses
`FormulaHelper.GetBowCooldownTime` after finish/cancellation. `FPSWeapon`
selects bow record 0 and its seven frames; `GetAnimTickTime` returns 0.0625 s
for bows independently of player Speed. `WeaponBasics` supplies the classic
bow attack frame 5. `WeaponManager` allocates ArrowMissile, selects nonquest
ammunition with summoned priority, removes one unit and updates `lastBowUsed`.
It awards Archery/Critical Strike practice and fatigue at release.

Native recreates the approved marker/cooldown rules, capturing mode, timing,
cooldown and original source per admitted attack. AV cannot advance gameplay.
The release cue is emitted with the committed shot rather than DFU's preceding
frame-4 sound observation. Current resolved camera aim is read at release.
Distinct unit IDs and exact outstanding consume/accounting stages prevent a
technical retry from releasing/paying again.

## Flight, impact and recovery

The **prefab**, not `DaggerfallMissile`'s class default (25), supplies arrow speed
35 and lifetime 8 seconds; its Rigidbody disables gravity. Prefab ColliderRadius
is 0.45 and ExplosionRadius 4, but those are not adopted as physical arrow
geometry. Native explicitly declares a 0.015 m sweep and checked 0.15 m forward
offset at the current one-reference-unit-per-metre native scale. Its narrow
shaft is a project procedural visual, with modifiable dimensions/color.

DFU `DaggerfallMissile` delegates arrow collisions to player/enemy damage paths.
`WeaponManager`/`EnemyAttack.BowDamage` can construct a fresh generic arrow in
the target, and enemy damage reads mutable `senses.Target` and current weapon.
Those are intentional differences: native stops at the actual nearest blocker,
uses the original captured full offense/bow, current contacted defender, shared
physical settlement and the exact spent unit's ITEM properties. A living
recipient receives recovery before damage; real death/corpse custody moves it.
Summoned arrows never recover. No world pickups or universal target switching
are added. Solid-world ties precede stable actor IDs; endpoint contact precedes
expiry. Geometry is a current discrete native snapshot, not continuous relative
motion prediction.

`FormulaHelper.CalculateWeaponMinDamage` maps ShortBow/LongBow to 4;
`CalculateWeaponMaxDamage` maps them to 16/18. Existing shared native material
accuracy/damage maps apply. No draw-strength bonus or parallel arrow formula
is introduced. Custom ammo material affects its existing ITEM properties;
new executable ammo damage/coating semantics need a qualified provider.

## Enemy selection, construction and media

`EnemyMotor.Start` derives bow capability from HasRangedAttack1 with casting/
HasRangedAttack2 checks. `DoRangedAttack` checks fresh sight/detection, strict
6 < distance < 51.2, yaw < 22.5 degrees, then a classic-update 1/32 bow start;
spells are an else route at 1/40. `EnemyAttack` consumes the mobile ranged marker,
creates ArrowMissile and plays ArrowShoot. Its COMBAT-015 timing depends on
permanent/live Speed; native captures that timing for the retained target.

`EnemyBasics` entries 138 (Thief) and 141 (Archer) have ranged attack 1 and no
spellcasting requirement. Their delivered native bodies are human males:
TEXTURE.484 and TEXTURE.482 respectively (female references 483/481 remain
source evidence). `Internal/DaggerfallMobileUnit` maps ranged attack 1 to
records 20..24 and `[3,2,0,0,0,-1,1,1,2,3]`; native strips the execution sentinel
from AV images and uses the corresponding owner marker. AV never emits a shot.
Other presently delivered ordinary archetypes do not require another new family.

Focused current capability inventory:

| Delivered archetype | DFU ID | Ranged 1 / Ranged 2 | Physical bow contribution |
| --- | --- | --- | --- |
| Rat, Imp, Giant Bat, Orc, Skeleton, Orc Shaman | 0, 1, 3, 7, 15, 21 | false / false | No source bow capability inferred; existing MAGIC remains separate |
| Thief | 138 | true / false | Existing identity, owned ShortBow and finite arrows |
| Archer | 141 | true / false | Original fixed PH source, owned LongBow and finite arrows |

The original PH `placement-00001 / record-00005`, guarded source
`S0000999.RDB/record-00005`, keeps its original transform/parameters/source
identity. Only its excluded selection becomes the fixed native Archer.
Thief's existing identity gains the pending physical bow capability.
Archer uses the actual external CLASS13.CFG attributes at byte 58 (8 UInt16):
Strength 55, Intelligence 43, Willpower 45, Agility 60, Endurance 50,
Personality 44, Speed 53, Luck 50; HP-per-level is read at byte offset 52 in
this file's format projection. CLASS13.CFG SHA-256 is
`1f519564f535cc74f17384639020a01bc3b2097b9654a6dd694d6ad1f0754bcf`.

Finite supply is an explicit project difference: Archer owns an iron LongBow
and 12 arrows, Thief an iron ShortBow and 8 arrows, with an actual sword fallback.
The shared tactical coordinator considers the carried owned bow while preserving
melee equipment, but admits one exclusive action. Loading restores possessions;
it does not rerun these loadouts. The fresh-entry Bow and arrows outfit supplies
a steel LongBow, 30 ordinary arrows and steel dagger for ordinary playtesting.
The one-off authoring input is preserved in
`main_project/tests/.runs/archery-cleanup/authoring-input.zip`, with its original
path/hash in `authoring-input.json`. The maintained authoritative baseline is
the named JSON content; game/owner/tool logic remains GDScript, with the existing
PowerShell verification-launcher convention. Source data was read without mutation.

## Source identities and license

Paths below are relative to the snapshot. SHA-256:

| File | SHA-256 |
| --- | --- |
| Assets/Scripts/Game/WeaponManager.cs | d6e41e04c8f96ad29f461c13c6fb8ee5456df7bd4ea0723ee2b2f2f60a428941 |
| Assets/Scripts/Game/FPSWeapon.cs | 9033325c4825648254f5046d01fec4ccd7dadc39d8600841181dc03e5dc9b42b |
| Assets/Scripts/Game/DaggerfallMissile.cs | efa3fe0b38f05d90c44949f94405d2d9f631d1fb25380689ad1a5c8dd71383fb |
| Assets/Scripts/Game/EnemyAttack.cs | 4ce3fe4ca93909f017a32aa6e600083f045e39192b8587f1a2b90dd5fae45b46 |
| Assets/Scripts/Game/EnemyMotor.cs | 7017a98e18cee8478cfd491cfe2b153c64b4d06c2f9384646e34773c69bafb51 |
| Assets/Scripts/Utility/WeaponBasics.cs | 086a75d850dc0404f1b35993bcddfa97607af5f85909477b0a8171efdfd3a6a4 |
| Assets/Scripts/Utility/EnemyBasics.cs | 743e92a606dccd7d32a491d5d93a3962cae8d7072c6d87e6763cc4bf145a967c |
| Assets/Scripts/Game/Formulas/FormulaHelper.cs | b559a3b665070a7808fe3de0849ab860ecf64c486e0aeab8eaf3e5767ee419dc |
| Assets/Scripts/Internal/DaggerfallMobileUnit.cs | 4455e19cfecc756cfaf25bda77a44e615c67c940d2683161ff9f5d69614d9d67 |
| Assets/Prefabs/Missiles/ArrowMissile.prefab | c1f590009b1fa9ac2b2acb9dd46449421b3cc34d43f8b911877b63914167cc10 |

DFU behavioral/data evidence is MIT; existing project NPC/ITEM DFU license files
remain referenced in the generated provenance. Classic art/audio is resolved
from the user's external classic installation at runtime, under its existing
source-use boundary. No classic/reference bytes are modified or newly bundled.
Stock arrow world impact uses the existing native environment-contact clip
route (433), not prefab ImpactSound 4; both are replaceable AV definitions.
