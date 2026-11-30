# Combat profile provenance

`player_attacks.json` is project-authored replaceable DATA under COMBAT-001/002/
003/004, RULE-015 and PROJECT-DATA-D01. Stock source durations are the approved
COMBAT-002 weapon table, explicitly mapped to ITEM identities 113–130 at 980
ticks/second. No arbitrary template-index timing lookup is used. Practice source mappings use
the corresponding approved weapon-family CHAR skills, Hand-to-Hand for natural/
shield-selected unarmed, and Critical Strike; they are explicit replaceable data.
No actual practice or fatigue is applied by this timing increment.

The read-only pinned Daggerfall Unity snapshot supplies directional partition and
five-frame melee/two-frame marker evidence: `Game/WeaponManager.cs` (812–866),
`Game/FPSWeapon.cs#GetHitFrame` and `Utility/WeaponBasics.cs` under its
`Assets/Scripts/` root. DFU is MIT, copyright Daggerfall Workshop; its existing
license and notices remain authoritative. No reference source was changed.

Approved differences include net-vector recognition, equal selection over
distinct supported directions, eligible owner time and one crossed marker,
shield-hand unarmed choice and no switch penalty. Stock recognition threshold
48 logical pixels and controller hysteresis 0.2/0.65 are replaceable project
engineering defaults. Natural/shield preparation zero is explicit baseline
data. Source parity with the original executable is unverified. RULE-015's
positive minima and Speed capture govern timing rather than DFU visual FPS.

`enemy_attacks.json` retains its existing separate IMP-020 provenance and cadence;
player timing does not replace its durations, formulas or random derivation.
See [player contract](../../../design_docs/development/PLAYER_ATTACK_TIMING_CONTRACT.md)
and [enemy contract](../../../design_docs/development/ENEMY_ATTACK_COMMITMENT_CONTRACT.md).
