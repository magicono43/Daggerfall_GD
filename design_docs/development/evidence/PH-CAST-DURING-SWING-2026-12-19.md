# Casting during a player melee swing · 2026-12-19

The user reported a weapon warning during a swing and described DFU
hiding the swing, playing the casting hands and resuming the weapon.
This repair joins [player timing](../PLAYER_ATTACK_TIMING_CONTRACT.md#player-spells-during-a-swing)
and [spell casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md) under COMBAT-001,
COMBAT-003/004, RULE-015 and MAGIC-003/004. Only the player melee
timeline and its spell admission check change.

The [subsequent bow follow-up](PH-BOW-CASTING-2026-12-19.md) extends
the same rule to archery and supersedes the bow exclusion below.

## Source and reproduction

Read-only pinned Daggerfall Unity 1.1.1, MIT, under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game`.

* `DaggerfallUI.cs` and `UserInterfaceWindows/DaggerfallSpellBookWindow.cs`
  ready a selection and return to the HUD. `MagicAndEffects/EntityEffectManager.cs`
  handles self-casting, aiming, Recast and abort. No melee warning is
  required when an otherwise valid player spell is requested.
* `WeaponManager.cs` lines 205–286 and 377–433 hide both weapons and
  return early for a ready spell or active casting animation, keeping
  attack and hit state. `FPSWeapon.cs` lines 492–555 only steps a visible
  weapon. An uncommitted swing waits for its hit frame. A committed
  one retains its completed damage flag.
* `FPSSpellCasting.cs` lines 46–52 and 273–292 step 0,1,2,3,4,5,0
  at 40 ms per frame. The existing project defaults match release at
  200 ms and the end of recovery at 280 ms. The exact fractional
  polling phase of Unity's hidden coroutine is uncertain. Godot
  preserves even the fractional weapon frame. It resumes on the first
  eligible simulation interval after recovery. No wall time or extra
  time from the packet completing recovery goes into the swing.
* The stock bindings here include F for the book, Q for Recast, C
  to abort, and left click for activation. Existing spell, weapon,
  material, audio and input mappings remain replaceable. The test uses
  the existing classic dagger `WEAPON02.CIF` and spell hand assets
  through the selected external installation. No new content or media.

On base `9210149`, the player guard from `45e5b89` treated any unfinished
swing as busy. Through the stock book, double-clicking Lesser Healing
207 ms into a left swing raised `physical_action_busy` and emitted
“Finish the current weapon action/recovery before casting.” The spell
remained readied, the weapon stayed hidden, and another 240 ms advanced
the swing to 447 ms. Its marker had already fired. The separate NPC
check remains unchanged.

## Ownership and cost

[COMBAT](../../../main_project/scripts/combat/player_attacks.gd) now
permits MAGIC to take over between settled melee steps. Readiness
still reconciles forced restrictions and source changes. A readied
spell or active cast suspends new melee elapsed time, preflight and
contact sampling. The same attack retains its ID, captured direction,
Speed, source, timing and cursor through aiming, release and recovery.
An aborted selection releases the weapon immediately. Removing it while
aiming cancels the swing. The bow action, cooldown, technical settlement,
interruptions and own-depletion continuation keep their rules.

The normal order is player COMBAT before MAGIC. Actor-boundary prediction
checks the same live MAGIC flags as progression, so an omitted flag in a
custom restriction read cannot let the swing run after the movement flush
was skipped. Provider restrictions may still prevent progress. Unfinished
deliveries preserve their flush. A fresh packet spanning the marker requested
one movement flush before selection. The same probe requested none across
four hand intervals and four aiming intervals. Ordinary preparation and
other actors keep advancing. No additional idle timer, catalog scan,
collision query, input queue or saved state. The cost comparison measures
requested flushes, not frame latency or modded population scaling.

MAGIC owns the selection and actual cast, including other rejection
reasons, cost, release, audio and spell recovery. AV reads the existing
clocks. COMBAT releases its swing on completion or cancellation after
required settlement. Rest and native capture still reject a live melee
attack. No new restore path is needed for a paused swing. No old-save
conversion or new processing history.

## Focused verification

Windows, Godot 4.7.2 stable ed1daf0bf, fixed 32 zero bytes, isolated
storage, stock PH equipment and learned spells. Commands use
`main_project/tools/verify_spell_presentation.ps1 -Mode <mode> -Stage swing`.
The [maintained test](../../../main_project/tests/swing_casting_cases.gd)
runs in the spell presentation fixture, with its laboratory service
available. This selector uses real payment, casting, contact and AV
owners. It sends simulated control events and explicitly advances
`SessionShell.advance_calendar` in place of automatic physics timing.

The opening attack uses COMBAT's directional admission. The second uses a
right mouse drag. Actual Inventory equips the carried dagger. F and a
double click select Lesser Healing. During the first 120, 200 and 260 ms
samples, the hand frames were 3, 5 and 0 without a weapon. At 280 ms the
hands disappeared and the dagger returned at the same 207,000,000 ns.
Marker time was 397,959,184 ns. Another 190 ms left it pending. The next
1 ms committed it once, charging 11 internal fatigue units.

Q successfully recast during recovery. Fire Dart stayed readied through
800 ms of aiming. C restored the swing without cost or catch-up, and the
next 20 ms added exactly 20 ms. Selecting Fire Dart again and clicking
started one ordinary cast without activating the environment. The three
paid releases spent 15 magicka in total. No extra swing, attack settlement
or swing sound identity appeared. The subsequent right drag and Q
released the gesture hold. Removing the dagger via Inventory during
aiming canceled this second swing without fatigue. The final unarmed
case injected lost acknowledgement after the real cost write. The
attack still blocked casting during technical recovery and retry
finished with exactly one debit.

Reviewed five 1152×648 captures in the rendered run. The complete files
were identical between the two rendered runs for each corresponding
frame. In `swing-before.png` and `swing-return.png`, the dagger area
(x 690, y 225, width 462, height 423) matched exactly, using SHA-256
`e1e6258213c8d38b2c656d73ba50147ab3b63d249767f223371b2496e2f5f38e`
on top-down 32-bit BGRA pixels. `swing-casting.png`, `swing-release.png`
and `swing-contact.png` each showed the expected distinct frame. The
magicka bar correctly changed elsewhere. No comparable Unity capture
was supplied for this interaction. The timing and image comparison
uses DFU source and project renders. The test did not measure physical
input latency, listen to audio, or count damage on a live enemy. Bow,
NPC and replacement provider behavior received source review only.

Run roots under `main_project/tests/.runs/` follow. Only the final
two runs include the payment retry and the extra live MAGIC check.
The first two are failure evidence. The launcher recorded the source,
input and engine identities. Windows reported the root certificate
store diagnostic on these local checks.

| Run root | Result |
| --- | --- |
| `spell-presentation-headless-b7ff67d560b24c5fa2b455731af728dc` | Reproduced rejection and hidden progression |
| `spell-presentation-headless-5e9e7d1d63ae4c2d8d8da051956a11c6` | Reproduced both and captured exact warning signal |
| `spell-presentation-headless-5b461cf9f247447f96384615dcad1176` | 97 passed, first repair |
| `spell-presentation-headless-f2ad735d6d6f4f4184f75a625424bf2c` | 108 passed with held gesture and cancellation |
| `spell-presentation-rendered-1be1181c09244ef98f4cc085b4b7e99c` | 117 passed, independent renders |
| `spell-presentation-headless-ecbbe100e0d44c8db1ce288f631791fc` | 115 passed, final guard and payment retry |
| `spell-presentation-rendered-7c05bd00130b45cd8f3d87640daf8ef1` | 124 passed, final rendered checks |

All children exited. Checked the exact inactive roots, archived
and verified the non-cache disposable inputs, and released the storage
copies and caches. Each root retains logs, reports, source identities,
`disposable-inputs.zip`, `direct-compaction.json` and applicable captures.
No historical roots were included. Comprehensive combat and casting
qualification, broader regression and platform checks, and Windows
debug and release exports remain deferred, awaiting explicit user
instruction and authorization. Parent acceptance is unchanged.
