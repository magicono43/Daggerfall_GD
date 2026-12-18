# Player Shield hits in Privateer's Hold · December 18, 2026

**Correction.** Enemy melee attacks that took points from magical Shield
without reducing player health produced the enemy swing sound and no red
flash or pain voice. The observed loss of hit cues had a cause independent
of the hit probability. The user asked for DFU feedback with an opt-out and
replaceable impact. [COMBAT-012-D13](../../design/systems/COMBAT/COMBAT-012.md)
narrows the actual-loss rule for those player cues.

## Trigger and ownership

- DFU 1.1.1, Daggerfall Workshop MIT, [Game sources](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/).
  `EnemyAttack.ApplyDamageToPlayer` sends a positive hit through
  `SendDamageToPlayer`. `PlayerHealth.RemoveHealth` flashes before
  `DaggerfallEntity.DecreaseHealth` applies `Shield.DamageShield`.
  `PlayerFootsteps` uses Hit1–5 (108–112) for weapons and Hit3–4 (110–111)
  otherwise. Its optional 40% pain roll uses the incoming amount.
- In GD, [physical settlement](../../../main_project/scripts/combat/physical_settlement.gd)
  passes the committed CHAR result into one AV component. Its positive
  Shield debit and `physical-melee` attribution are sufficient even when
  the hit exhausted the spell. No active-effect scan, hit recalculation,
  settlement edit or additional gameplay draw. A real miss while Shield
  is active still swings. The response excludes arrows, magical and fall
  damage, NPC targets and ordinary equipment.
- [Combat feedback](../../../main_project/scripts/av/combat_feedback.gd)
  uses the player contact point, normal impact or natural alternatives,
  the existing screen overlay and an eligible survivor's pain roll. In
  place of DFU integer division, COMBAT-012's exact quarter still applies
  to the incoming amount. The stock GD flash retains its configured 150 ms
  fade (normal alpha 0.35, reduced steady 0.10), HUD
  layering and Off choice. DFU `ShowPlayerDamage` starts at alpha 0.4 and
  subtracts 0.7 times delta on GUI updates. Player Pain Voices remains
  off by default. Enabling it permits the existing appearance-based voice.
- AV decisions last through operation release. The existing cue cursor
  prevents replay. Playback owns active voices and the settled clock drives
  the flash. Retirement clears them. No new SAVE state or effect lifetime.

## Mod support and cost

[Patch examples and provenance](../../../main_project/content/combat/PROVENANCE.md#player-shield-feedback)
cover `shield_melee` in the existing stock feedback record. Authored
alternatives can use classic ordinals or package audio. The existing
bounded local cache prepares them with the other sounds. No new DATA
domain, resource, record, script privilege, asset bundle or idle poll.

The test installed a package with the opt-out and a PCM WAV export, then
used a loose override to select that export and suppress the extra flash
and voice. The playback node's PCM matched the export. The adapter accepted a full policy
without the new field. Validation rejected bad switches, unknown
fields, bad clip values and missing or wrong-type exports in isolated
adapter checks. The review also caught a type-check bug when audio and
image lists had identical contents. The adapter now checks array identity
so an audio export cannot satisfy a blood image requirement.

In the same loaded encounter, local clip counts were 32 before the fix,
32 with the stock correction and 33 with the mod. None decoded a new
clip on the first hit. Under the chosen AV seed the stock case adds one
pain playback to the single impact. All audio follows the same voice
budget. Large mod packs exceeding the existing preparation budget may
still decode on demand. These counts do not measure timing across packs.

## Verification

Windows Godot 4.7.2 stable ed1daf0bf. Rendered checks used Intel UHD 630,
D3D12 Forward+ at 1152 × 648. Starting Git revision
`2c5977cf8cb15a17e805c88648e4ee74f4bb08c3` plus each run's source
manifest. Use `& ./main_project/tools/verify_magic_defenses.ps1 -Mode <mode> -Stage <stage>`.
[Maintained cases](../../../main_project/tests/shield_feedback_cases.gd)
use the ordinary PH entry, isolated orc shaman, fixed gameplay seed and
opening clock, a real paid Shield cast and controlled contact into the
physical owner. The production numeric roll, health, absorption, cue,
playback and overlay run together. This does not simulate AI pursuit.

The third contact spent 14 of 25 Shield points at 45 maximum health,
leaving health unchanged. The original swing clip 106 at the attacker's
origin became impact 110 at the player. A fixed presentation seed selected
heavy voice 50. Inspected the stock frame before and during the hit and
the custom frame with no flash. Retrying the resolved contact did not replay the hit.
Controlled extra AV inputs covered an armed partial hit, a regular hit,
an arrow, opt-out, silence, disabled voices, flash Off and reduced alpha.
The AV-only inputs did not advance gameplay RNG.

Local directories are relative to `main_project/tests/.runs/`. Each
mode ran separately. The final rows supersede earlier observations.

| Directory | Stage | Result |
| --- | --- | --- |
| `magic-defense-headless-d55deda4431c4e97b20894b18815c88a` | feedback | Baseline reproduced the missing impact, contact position and flash. |
| `magic-defense-headless-8ff75a38fa79448a8d6e6e5d89f157f5` | feedback | Impact 111 and a 150 ms timer observed. Fixture failed on floating point clip identity and sampled the overlay before a process frame. Corrected both checks. |
| `magic-defense-rendered-95e69f682b894b1aba81a6ca33ad79be` | feedback | 26 passed, first visual check. |
| `magic-defense-headless-99d17624c50a445dac137b45afbf8f53` | feedback-mod | 37 passed, package and loose playback. |
| `magic-defense-headless-b643472f269a4a569e888ee025d8e2ea` | feedback | 38 passed, final stock. |
| `magic-defense-rendered-068ea28617d84d4cbc6f7fa9503d2c7c` | feedback-mod | 45 passed, final custom WAV. |
| `magic-defense-rendered-441be764d7f94ec6a15a07e79738c53d` | feedback | 43 passed, final stock. |
| `magic-defense-headless-226fe49537404ec2b89ab695adede789` | feedback-mod | 40 passed, final custom WAV. |
| `launch-audit-headless-5de38c0c79694a0ba1452ef83f52d123` | stock | 11 passed, unchanged inventory of 70 domains, 88 resources and 40,008 records. |

The inventory check used `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
The stock frames before and during the hit differ. The modded frame
during the hit matches the before frame byte for byte. The checks confirm
audio source selection, stream data for the WAV and playback start. There
was no physical listening test or live Unity side-by-side comparison.

After confirmed exits, removed 27 reproducible shader files (3,497,940
logical bytes) from the eight defense roots. Retained 2,725,818 logical
bytes of reports, source identities, screenshots and fixture data.
The launch wrapper compacted its own directory. No copied build or
global inventory. No commit. Comprehensive combat and mod regression
checks and Windows exports remain **deferred, awaiting explicit user
instruction and authorization**. IMP-019 and milestone status are unchanged.
