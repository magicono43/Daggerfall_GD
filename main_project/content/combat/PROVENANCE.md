# Combat profile provenance

## PH-07/08 P2 bat contribution

`physical.json` adds mobile 3's ordinary natural 2..12 melee model, without a
fabricated disease/effect provider. `m2_corpses.json` adds the ordinary bat
preparation policy and source-backed 16 m downward search bound;
`corpse_images.json` maps CorpseTexture(401,0). The native implementation sweeps
the full remains box from the captured flying actor centre at exact death X/Z,
with real first-support validation. Cosmetic sprite extents do not define the
physical corpse support volume. DFU mappings use existing MIT attribution;
classic career/media remain external Bethesda content. See
[the trace](../../../design_docs/development/evidence/PH-07-P2-DFU-TRACE-2026-12-07.md).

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
# Player reach/contact profile extension — IMP-019 Increment 2

`player_attacks.json` now declares `player-attacks-v2` and nested
`player-contact-v1`. Stock reach 2.25 and radius 0.25 follow the pinned MIT DFU
`Assets/Scripts/Game/WeaponManager.cs` reference constants, with the same explicit
1-reference-unit/1-Godot-metre baseline as IMP-020. Original executable parity
is unverified. The forward cylinder intersected with a reach sphere, conservative
one-micrometre exclusion, deterministic primitive witnesses, enemy-first cleave,
uncapped default and nearest stable ordering are project-authored engineering
choices under COMBAT-005-A01/PROJECT-DATA-D01. Open/moving ordinary-door attack
nonblocking follows MOVE-021; this does not implement door effects.

Profiles/mappings/eligibility/door policy/sampled sweeps are replaceable DATA,
not constants baked into the selector. Continuous visual sweeps and solid-wall
bypass are unsupported authored semantics. See
`design_docs/development/PLAYER_CONTACT_CONTRACT.md` at repository root for exact
geometry, scheduling, provider and recovery limits. DFU attribution remains
in the read-only snapshot and third-party notices; no classic/reference file
was edited. This profile contains no copied original game asset bytes.

## Corpse preparation, IMP-021 Increment 2

`corpses.json` contains project-authored, replaceable ordinary/rat/human preparation
policies: explicit no-quest work, static dry-ground placement dimensions/bounds,
retained cleanup and generic fallback. `corpse_images.json` maps DFU EnemyBasics
Rat CorpseTexture(401,1) and Knight/City Watch CorpseTexture(380,1). DFU mapping
attribution is MIT / Daggerfall Workshop under existing notices. Classic imagery
remains Bethesda content supplied externally; no pixels are bundled.

`tools/build_corpse_baseline.py` reads source headers only and pins SHA-256 of both
archives and the read-only EnemyBasics source. Metre extents use the existing
(width + trunc(width*scale/256))*0.025 mapping. Policy support volume is separate
from cosmetic sprite size. Representative course appearance, generic fallback,
exact-horizontal bounded downward placement, and retained empty/quest-end remains
are explicit native choices, not original-executable parity claims. Body/female
selection is explicit DATA; images never select possessions, stats or death.
