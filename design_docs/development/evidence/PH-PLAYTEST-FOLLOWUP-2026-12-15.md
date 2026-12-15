# Privateer's Hold playtest follow-up · 2026-12-15

[Assignment](../handoffs/PH-PLAYTEST-DFU-FOLLOWUP-PROMPT.md) · [Review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) · [Gameplay decisions](../../design/GAMEPLAY_DECISIONS.md)

Windows source at 7124a85 plus local changes, Godot 4.7.2 ed1daf0bf, 60 Hz.
Rendered checks used Forward+ D3D12 on Intel UHD 630. Test writers used their
own storage. Player logs were read only. Source references below are under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/` (DFU MIT).
Classic geometry, sounds and game data remain external. All new tuning is
project-authored. No new library, data domain, resource or record count.

## 1 · Junction remains and recovery

The December 14 and 15 player logs record a defeated rat, then
`corpse_unsupported` at first contact with normal (0.57735, 0.577351, −0.57735).
They do not identify the precise death pose. On upper PH placement 00001 we
reproduced this normal at two adjoining bevels near records 00027 and 00226.
The real rat fits. Full-box downward sweeps produced these results in metres.

| Captured centre | Surface | Up component | Old 45° | New 55° |
| --- | --- | ---: | --- | --- |
| (16, 39.11, −19.2) | Open floor | 1 | Accept | Accept |
| (16.08, 39.11, −17.6) | Single bevel | 0.577352 | Reject | Accept |
| (14.48, 39.11, −19.18) | Junction | 0.577351 | Reject | Accept |

CHAR confirmed death, NPC captured the pose and deferred preparation, and MOVE
rejected the 54.736° first support before equipment or transfer work. The live
shell also exposed recovery controls without owning a pause. The eight dungeon
profiles now admit up to 55° for nonblocking remains. No horizontal relocation,
second support search, walking change or resource bypass. Static identity,
clearance, 16 m search and native revalidation still apply. Legacy 45° choices
remain available. See the [corpse contract](../CORPSE_PREPARATION_CONTRACT.md).

Two Explore cases hold a real rat at the junction and use a test-only lethal
weapon profile and one possession to expose loss or duplication. One prepares
immediately. The other independently interrupts after custody, before readiness.
A timed HUD notice leaves gameplay live. Escape opens, closes and reopens the
actual menu with matching simulation, input and rendered mouse modes. Retry
and repeated resume produce one death, container, ready transition and unchanged
gameplay RNG. Inspection through the ordinary ray and inventory takes the one
original ID once. The empty marker stays empty. Outstanding work still blocks
inspection and SAVE, preserves diagnostics, and releases through preparation.
Blocking technical holds keep their own paths.

## 2 · Player casting

The follow-up supersedes the two player defaults in MAGIC-004-D04.
DFU `Game/WeaponManager.cs` gates weapon operation separately from
`Game/MagicAndEffects/EntityEffectManager.cs` ready and cast processing.
The stock policy now permits player climbing and paralysis in the shared
selection, admission and wind-up checks. Optional `npc_paralyzed` preserves
NPC behavior. Omission inherits the existing shared flag. See the
[casting contract](../MAGIC_CASTING_PIPELINE_CONTRACT.md).

Under real active paralysis in a controlled encounter, F readied Fortify
Strength and a test touch Free Action spell. C cancelled without payment.
A deliberate click targeted the other actor. Resistance consumed a normal
paid attempt. A fresh attempt applied the effect to the target. The player
remained paralyzed, unable to move horizontally. Quoted debits, recovery,
suppression and expiry, silence, Cure Paralysis and legacy interruption
settings were checked separately. On a real PH wall X stayed silent and
weapons unavailable. F, Fortify Strength, payment, effect, climbing movement
and release to ordinary input passed. Costs, recovery, death, source loss
and unrelated action restrictions remain with their owners.

## 3 · Menu playback

Ordinary pausing windows now gate simulation and identify a menu pause.
With only those holds, the score runs, existing fixture beds keep their
cursors and admitted enemy sounds finish. A separate simulation hold pauses
the voices again. No paused one-shots are queued. No per-event history,
new gameplay clock or saved audio state. Only current voices (budget 16)
need the additional eligibility check. See [local presentation](../M2_LOCAL_PRESENTATION_CONTRACT.md).

Inventory, Character Sheet, message and Escape each held the game clock and
enemy timers still through the end of clip 161. No late call, duplicate fire
source, replay or replacement song. A real looping MIDI fixture crossed a
boundary during Escape. A 3.18 s, 48 kHz capture of the game's own mix
(7,168 to 132,608 of 152,576 samples paused) was reviewed by ear. One call
decayed over the continuing bed, with no audible burst at resume. The mixer
check cannot establish the player's speaker balance. No general intermittent
dungeon ambience producer was found. That soundscape remains open.

## 4 · Distance, swings and parries

The visual owner sends the current actor centre as a world point. Local audio
uses the resolved camera, disables built-in attenuation and applies the
published quadratic curve once. One-shots keep the emission point. The same
classic rat bark (ordinal 116), directly in front of the listener, same gain,
55,808 stereo mixer frames per sample, gave the following final comparison.

| Distance | Effective gain | Summed stereo energy | Relative to 2 m |
| ---: | ---: | ---: | ---: |
| 2 m | 0.732 | 408.749 | 0 dB |
| 8 m | 0.387 | 114.353 | −5.53 dB |
| 15 m | 0.122 | 11.448 | −15.53 dB |

Range and cadence stay unchanged. Room masking and subjective loudness are
still listening questions.

DFU `Game/EnemyAttack.cs` MeleeDamage and ApplyDamageToPlayer call
`EnemySounds.PlayMissSound` when contact fails or damage is zero. The
source supplies its swing sound. The combat voice draw is 20% for enemy
classes. `Game/WeaponManager.cs` near 607 and `EnemySounds.PlayParrySound`
select a defender parry on an armed zero-damage contact with ParrySounds.
Our player swing into empty air already has no defender event. A real armed
miss against the Thief selected 428–436, injuries 108–112 and non-damaging
enemy shortsword contacts 106. Those assignments remain data-driven.

A geometric miss previously skipped all physical results and lost its swing.
An evaded or obstructed actor marker now signals AV once. Resolved enemy melee
misses use the original attacker's position. The existing human male voice
mapping (390, one in five melee starts, no ambient bark) now includes the
Archer. The one representative voice and start edge are project choices.
No extra roll for each render, bow shot or retry. A controlled cosmetic seed
exercised playback while combat RNG stayed live. See the
[marker contract](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md).

## 5 · Consecutive human attacks

DFU `Game/EnemyAttack.cs` checks live Speed, a classic update opportunity,
melee eligibility and a separate timer for starting an attack. On entering
PrimaryAttack, `Internal/DaggerfallMobileUnit.cs` ApplyEnemyState rolls once
across the authored alternatives. AnimateEnemy advances at the animation
frame rate adjusted by Speed. Each −1 in a melee sequence raises DoMeleeDamage
and selects the following image. EnemyAttack consumes each flag and rechecks
contact. For example, the ordinary Thief attempts damage on images 2 and 5,
three displayed frame intervals apart. These are opportunities, not guaranteed
health loss. The ranged flag uses the separate arrow sequence.

| DFU class IDs and names from Utility/EnemyBasics.cs | Melee markers in primary and alternatives |
| --- | --- |
| 128 Mage, 132 Healer | 2, 1, 1 |
| 130 Battlemage, 133 Nightblade, 134 Bard, 135 Burglar, 136 Rogue, 137 Acrobat, 138 Thief, 139 Assassin | 2, 1, 3. Thief weights 34%, 33%, 33% |
| 141 Archer, 142 Ranger | 2, 1. Archer weights 50%, 50% |
| 129 Spellsword, 131 Sorcerer, 140 Monk, 143 Barbarian, 144 Warrior, 145 Knight, 146 City Watch | 1 throughout |

The stock Godot profile uses 62.5 ms opportunities, its existing level,
reflex and Speed rules and 375 ms each for wind-up and recovery at the
tested Speed. It samples the primary sequence around strike index 2.
With poses controlled, the Archer started on ticks 2, 159 and 306 and
committed on 24, 182 and 328. Thief starts were 336, 497 and 666 with markers
358, 519 and 688. Six Archer and seven Thief images advanced on full
attacks. In each set the first two markers each settled once. Evading the
third produced a single swing with no physical settlement. Headless and
rendered results agree. These measurements refer to the six sampled
60 Hz attacks. Subsequent inventory and gesture steps are outside that trace.

[COMBAT-015](../../design/systems/COMBAT/COMBAT-015.md) requires one gameplay
marker per admitted attack. No repeated damage, manufactured attack starts
or new combo system were introduced. Matching the multi-marker sequences
needs a separate change to COMBAT-015-D01 and rules for cancellation,
individual contacts, settlement and restore. The Thief and Archer are the
fixed human types observed in this PH population.

## 5 · Archer hitch and apparent ammunition loss

Each focused course enters Explore with 42 fixed enemies. The comparison
holds the Archer at (22.4, 38.4, −12.8) on a clear line from (16, 38.4, −19.2),
with actual decisions, animation, ownership, shots, effects and collision.
The movement case drives ordinary W/S input. A test-only bounded trace in
`shot-samples.json` records tick, total physics µs, NPC tactics µs including
release, arrow µs including impact, live flights, wall µs through post-draw,
pipeline counter delta and (in the movement comparison) player position.
Wall time includes frame pacing. It is not isolated GPU time. Headless
samples wait for a physics frame and are used for behavior.

| Rendered run | Release frames in ms | First release physics in ms | Impact frames in ms | Pipeline increments on releases |
| --- | --- | ---: | --- | --- |
| Still, before | 83.52 / 22.21 / 23.24 | 19.45 | 22.92 / 16.86 / 22.06 | 1 / 1 / 1 |
| Still, after | 22.60 / 20.44 / 21.61 | 18.39 | 20.16 / 16.69 / 22.13 | 1 / 0 / 0 |
| Moving, before | 71.31 / 23.48 / 24.12 | 18.65 | 20.84 / 18.89 / 24.28 | 1 / 1 / 1 |
| Moving, geometry change alone | 25.88 / 21.76 / 25.60 | 18.71 | 22.62 / 18.56 / 31.17 | 1 / 0 / 0 |
| Moving, final | 23.89 / 21.59 / 23.13 | 19.50 | 21.04 / 18.96 / 24.60 | 1 / 0 / 0 |

First-shot excess was after physics and well before impact. All three
release cues reached local audio. First moving tactics including release
and cue submission took 8.15 ms before, 8.34 ms with only the geometry
change, 9.25 ms final. Flight-only arrow steps averaged 0.91 / 0.99 / 1.00 ms.
The trace points to first rendering of the shaft and fins. It does not
identify an individual driver function or implicate caster delivery.
[AV now binds one unit box](../PHYSICAL_ARCHERY_CONTRACT.md) with the
unshaded material, then scales and tints three instances per flight.
No hidden projectile or second gameplay path. The comparison isolates this
change without moving release, media submission, or any collision work.

All three moving traces matched on 436 player positions, flight presence
each tick, exact release and impact points, actors, damage and visible part
dimensions, tint and orientation. Each released at ticks 54 / 234 / 414,
hit the player capsule 16 ticks later and settled for 4 / miss / 16.
The stationary pair matched its shots and contacts at 15 ticks in flight.
All motion runs observed 12 → 11 → 10 → 9 owned arrows. The final moving
maximum was 25.72 ms. Some frames still exceed a 60 Hz interval. Moving
entry took 4.576 / 4.563 / 4.834 s, content preparation 13.37 / 13.26 /
13.69 s. Physics away from active flights averaged 9.44 / 9.51 / 10.00 ms
including impacts. There is run variability. Entry and steady costs did
not show the large first-draw spike in the isolated comparison. Cold
driver behavior, the exact cost at view binding and other GPUs are unmeasured.

In a separate free pursuit the Archer released at 7.96 m on tick 54 as
the player backed up. By tick 120 he had closed to 5.05 m and used the sword
on tick 182 with 11 arrows left. Stock tactics require a fresh visual target,
a clear lane, yaw under 22.5°, strict 6–51.2 m range and a 1/32 start roll per
eligible 62.5 ms. A single shot followed by melee is plausible. No evidence
establishes the original player's exact range, ammunition or interruption.
No AI, ammo, projectile, physics rate or damage rules changed.

## In-game checks

Relaunch and choose a fresh **Explore Privateer's Hold** visit. Published
data changed. The content lock can reject an older save. There is no migration,
automatic repair of an existing failed visit or reason to delete player data.

1. Finish a rat where two bevels meet. Activate the remains, then press
   Escape twice. Expect contents or an ordinary empty message and normal control.
2. While paralyzed, use F for a self buff, then ready a targeted spell.
   Cancel with C or click a target. On a wall use F for Fortify Strength,
   climb further, then release. X should remain silent on the wall.
3. Open Inventory near a torch during an enemy call. Wait through the call
   and resume. Try Character Sheet, a pausing message and Escape. Check the
   score and fire continue without another call.
4. Compare the same call from near and far. Step back during a human swing,
   then compare an armed miss in reach with swinging at empty air.
5. Move along a clear corridor as the Archer first shoots. Keep over 6 m
   away for further shots, then close and watch him switch to melee.

## Execution ledger

Each local report links to an exact disposable root under `main_project/tests`.
The sibling fixture and source identity files specify input/build details.
Invoke `main_project/tools/verify_<course>.ps1 -Mode <mode>` with the selector
shown last. Use `-Focus` for ph_population, `-Route` for ph_climbing and
`-Stage` otherwise. Counts include setup assertions. Failed attempts are
diagnostics only. Headless logs include the known Windows root-certificate
store warning. The stock conditions, wall and music runs predate the unrelated
melee and arrow view edits. The repeated runs target the affected boundaries.
The ordinary opening rat returned a selectable empty marker, no invented item
and no empty inventory pane.

| Course, mode and selector | Result | Observation | Run ID and local report |
| --- | --- | --- | --- |
| ph_population headless corner | Pass 298 | Geometry discovery only | [6aab45b9377a447ba2c61a27a2ba78bf](../../../main_project/tests/.runs/ph-population-headless-6aab45b9377a447ba2c61a27a2ba78bf/result.json) |
| ph_population headless corner | Failed | Original slope rejection and inconclusive weapon | [66ad9243614c40a793f55063d682125d](../../../main_project/tests/.runs/ph-population-headless-66ad9243614c40a793f55063d682125d/result.json) |
| ph_population headless corner | Failed | Support passed, attack setup missed | [6acecd801bc24f638fd5a088cfd13bc3](../../../main_project/tests/.runs/ph-population-headless-6acecd801bc24f638fd5a088cfd13bc3/result.json) |
| ph_population headless corner | Pass 334 | Injected recovery | [c6dabaa3dedd4c6e9780a01cc9a7cf6b](../../../main_project/tests/.runs/ph-population-headless-c6dabaa3dedd4c6e9780a01cc9a7cf6b/result.json) |
| ph_population rendered corner | Pass 360 | Timed HUD and actual cursor | [b4310c3d469c4bba96787d16fefcdee4](../../../main_project/tests/.runs/ph-population-rendered-b4310c3d469c4bba96787d16fefcdee4/result.json) |
| ph_population headless corner-ready | Pass 325 | No injected fault | [93e5cae85f87417da7c3c2b759e401ef](../../../main_project/tests/.runs/ph-population-headless-93e5cae85f87417da7c3c2b759e401ef/result.json) |
| ph_population rendered corner | Pass 361 | Final retry and custody | [871a32d9ed7c438687f21666c349e89c](../../../main_project/tests/.runs/ph-population-rendered-871a32d9ed7c438687f21666c349e89c/result.json) |
| ph_population headless opening | Pass 337 | Unmodified empty rat | [0fa11816b0694c4e952b8c85cf3ae6fa](../../../main_project/tests/.runs/ph-population-headless-0fa11816b0694c4e952b8c85cf3ae6fa/result.json) |
| magic_timed headless conditions | Failed | Recipient resisted an otherwise valid cast | [4639447753d7437bb8d928e246b1d2a7](../../../main_project/tests/.runs/magic-timed-headless-4639447753d7437bb8d928e246b1d2a7/result.json) |
| magic_timed headless conditions | Pass 110 | Paid retry and target | [da1dcc05e96a490b9f3948b7fe60fe0f](../../../main_project/tests/.runs/magic-timed-headless-da1dcc05e96a490b9f3948b7fe60fe0f/result.json) |
| magic_timed rendered conditions | Pass 121 | Focused playback or casting | [8af08d23adb4424d87095a50bc44e258](../../../main_project/tests/.runs/magic-timed-rendered-8af08d23adb4424d87095a50bc44e258/result.json) |
| ph_climbing headless casting | Failed | Sampled before deferred control release | [c17071388dee4b86b0deca5b3eb5d21e](../../../main_project/tests/.checks/ph-climb-casting-headless-c17071388dee4b86b0deca5b3eb5d21e/result.json) |
| ph_climbing headless casting | Pass 21 | Focused playback or casting | [7fa2b66b7e9f4d78ac4db14a56ef26a5](../../../main_project/tests/.checks/ph-climb-casting-headless-7fa2b66b7e9f4d78ac4db14a56ef26a5/result.json) |
| ph_climbing rendered casting | Pass 21 | Focused playback or casting | [b9314d92a7b442939f929430020edd47](../../../main_project/tests/.checks/ph-climb-casting-rendered-b9314d92a7b442939f929430020edd47/result.json) |
| magic_casting headless logic | Pass 158 | Legacy replacement | [b5bdb344946a43f49af2b05f76b1b40c](../../../main_project/tests/.runs/magic-casting-headless-b5bdb344946a43f49af2b05f76b1b40c/result.json) |
| magic_counter headless basic | Pass 111 | Cure Paralysis | [161e44f7c06e42158cdd9fa871ed537d](../../../main_project/tests/.runs/magic-counter-headless-161e44f7c06e42158cdd9fa871ed537d/result.json) |
| ph_dungeon_music headless stock | Pass 71 | Focused playback or casting | [43cef1e97994421dbfd465224653f1ed](../../../main_project/tests/.checks/ph-dungeon-music-headless-stock-43cef1e97994421dbfd465224653f1ed/result.json) |
| ph_dungeon_music rendered mod | Pass 31 | Focused playback or casting | [c778183b8b4142819daf151b2fad937e](../../../main_project/tests/.checks/ph-dungeon-music-rendered-mod-c778183b8b4142819daf151b2fad937e/result.json) |
| ph_scenery_audio headless stock | Failed | Sampled before asynchronous score readiness | [8e81a681cd484a81b269fef256a7c766](../../../main_project/tests/.checks/ph-scenery-audio-headless-stock-8e81a681cd484a81b269fef256a7c766/result.json) |
| ph_scenery_audio headless stock | Pass 82 | Focused playback or casting | [aa3e63711b6b4eec9425fd6a791ab182](../../../main_project/tests/.checks/ph-scenery-audio-headless-stock-aa3e63711b6b4eec9425fd6a791ab182/result.json) |
| ph_scenery_audio rendered stock | Pass 93 | Initial mixer comparison | [8fa4fe6780e94b409dc2f95a90b91ff4](../../../main_project/tests/.checks/ph-scenery-audio-rendered-stock-8fa4fe6780e94b409dc2f95a90b91ff4/result.json) |
| ph_scenery_audio rendered stock | Pass 97 | Concurrent technical hold and reviewed mix | [a7b766e9083440e48f8ca553fbd0f3e3](../../../main_project/tests/.checks/ph-scenery-audio-rendered-stock-a7b766e9083440e48f8ca553fbd0f3e3/result.json) |
| ph_population headless human | Pass 302 | Original attack timing | [21d2d41961a34f699f0ad1b9e9a30b76](../../../main_project/tests/.runs/ph-population-headless-21d2d41961a34f699f0ad1b9e9a30b76/result.json) |
| ph_population headless human | Failed | Float clip IDs compared against integer arrays | [2a8a40756d6640cb874347845da54f46](../../../main_project/tests/.runs/ph-population-headless-2a8a40756d6640cb874347845da54f46/result.json) |
| ph_population headless human | Pass 340 | Corrected ID comparisons and tested grunt playback | [0a588046d3ca4667ba3d1e2da5dbbc8c](../../../main_project/tests/.runs/ph-population-headless-0a588046d3ca4667ba3d1e2da5dbbc8c/result.json) |
| ph_population rendered human | Pass 340 | Final melee and playback | [ff12281fd5a54117a3623d4ca504d6c0](../../../main_project/tests/.runs/ph-population-rendered-ff12281fd5a54117a3623d4ca504d6c0/result.json) |
| ph_population headless shots | Failed | Fixture supplied an untyped RID array | [e423040aa53342668912ab86c5a27ed1](../../../main_project/tests/.runs/ph-population-headless-e423040aa53342668912ab86c5a27ed1/result.json) |
| ph_population headless shots | Pass 302 | Original stationary logic | [2d9e269e30f04527b5c03484f5ef5dad](../../../main_project/tests/.runs/ph-population-headless-2d9e269e30f04527b5c03484f5ef5dad/result.json) |
| ph_population rendered shots | Pass 302 | Original stationary draw | [56c27d1c05954948a3e55a58adeb5994](../../../main_project/tests/.runs/ph-population-rendered-56c27d1c05954948a3e55a58adeb5994/result.json) |
| ph_population rendered shots | Pass 305 | Final stationary draw | [682c29451e414206b2f0029eb9c2108c](../../../main_project/tests/.runs/ph-population-rendered-682c29451e414206b2f0029eb9c2108c/result.json) |
| ph_population rendered moving-shots | Failed | Compared position before MOVE ran | [3889627d6a494eacaf9967e80ef9c401](../../../main_project/tests/.runs/ph-population-rendered-3889627d6a494eacaf9967e80ef9c401/result.json) |
| ph_population rendered moving-shots | Pass 306 | Matched moving baseline | [f911bf87cba642bd9403e64c9f1d7cc2](../../../main_project/tests/.runs/ph-population-rendered-f911bf87cba642bd9403e64c9f1d7cc2/result.json) |
| ph_population rendered moving-shots | Pass 306 | Geometry change only | [a6bd5d5ec959447490f7504311e819b8](../../../main_project/tests/.runs/ph-population-rendered-a6bd5d5ec959447490f7504311e819b8/result.json) |
| ph_population headless moving-shots | Pass 305 | Final moving logic | [0fcab7208ad7476287e5724c8b352945](../../../main_project/tests/.runs/ph-population-headless-0fcab7208ad7476287e5724c8b352945/result.json) |
| ph_population rendered moving-shots | Pass 306 | Final moving draw | [ffebb3ecab1e460392b6929f4ce0a2e0](../../../main_project/tests/.runs/ph-population-rendered-ffebb3ecab1e460392b6929f4ce0a2e0/result.json) |
| ph_population headless archer-pursuit | Pass 302 | Free NPC movement | [fd8d5a414a70437a967b0420f7f90925](../../../main_project/tests/.runs/ph-population-headless-fd8d5a414a70437a967b0420f7f90925/result.json) |

All 36 children exited. Seventeen direct reviews compacted their disposable
payloads through the existing verified archive helper. After checking activity,
containment and reparse points, removed 45 shader cache files (5,502,696 bytes)
from the other six affected roots and verified all 112 retained file hashes
there. Across these 36 roots 566 files remain (63,301,659 logical bytes)
including reports, local logs, traces, fixture inputs and captures. No copied
project or export. No global inventory or player storage cleanup.

Comprehensive qualification, broad regression and performance sweeps and
Windows debug/release exports are deferred, awaiting explicit user instruction
and authorization. No fresh-process SAVE qualification, wider NPC roster,
unrelated first-run work, PH-21, formal PH-25 or milestone acceptance is claimed.

## Changed files

- `design_docs/design/` — `GAMEPLAY_DECISIONS.md`
- `design_docs/design/systems/MAGIC/` — `MAGIC-004.md`
- `design_docs/development/` — `CORPSE_PREPARATION_CONTRACT.md`, `ENEMY_ATTACK_COMMITMENT_CONTRACT.md`, `M2_LOCAL_PRESENTATION_CONTRACT.md`, `MAGIC_CASTING_PIPELINE_CONTRACT.md`, `PHYSICAL_ARCHERY_CONTRACT.md`, `PRIVATEERS_HOLD_RECREATION_REVIEW.md`
- `design_docs/development/evidence/` — `PH-PLAYTEST-FOLLOWUP-2026-12-15.md`
- `main_project/content/combat/` — `archer_corpses.json`, `caster_corpses.json`, `m2_corpses.json`
- `main_project/content/magic/` — `casting.json`
- `main_project/content/npc/` — `archer_visuals.json`
- `main_project/content/ui/` — `hud.json`
- `main_project/scripts/av/` — `arrow_visuals.gd`, `combat_feedback.gd`, `enemy_visuals.gd`, `local_audio.gd`
- `main_project/scripts/combat/` — `enemy_attacks.gd`, `physical_settlement.gd`
- `main_project/scripts/data/` — `casting_rules.gd`, `corpses.gd`
- `main_project/scripts/magic/` — `casting.gd`
- `main_project/scripts/session/` — `session_gates.gd`, `session_shell.gd`, `window_stack.gd`
- `main_project/scripts/startup/` — `startup_shell.gd`
- `main_project/tests/` — `enemy_audio_preparation_cases.gd`, `magic_casting_cases.gd`, `magic_counter_cases.gd`, `magic_timed_cases.gd`, `ph_climbing_cases.gd`, `ph_corner_cases.gd`, `ph_dungeon_music_cases.gd`, `ph_human_combat_cases.gd`, `ph_population_flight_play_cases.gd`, `ph_population_type_cases.gd`, `ph_scenery_audio_cases.gd`, `ph_stairs_death_cases.gd`
- `main_project/tools/` — `verify_ph_climbing.ps1`, `verify_ph_population.ps1`
