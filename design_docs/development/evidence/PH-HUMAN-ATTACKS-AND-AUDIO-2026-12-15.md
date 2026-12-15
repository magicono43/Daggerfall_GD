# Privateer's Hold attacks and sound, 2026-12-15

Follow-up to the [five playtest groups](PH-PLAYTEST-FOLLOWUP-2026-12-15.md)
on `fa00b83`. The user revised COMBAT-015 after describing short flurries
of attacks and requested investigation only for rest. This record supersedes
the previous single-marker conclusion, creature attenuation and lateral
shot findings. No changes to source data, player settings or saves.

## What counts as a combo

Checked the pinned DFU 1.1.1 scripts under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Compared the [upstream sequences](https://github.com/Interkarma/daggerfall-unity/blob/master/Assets/Scripts/Utility/EnemyBasics.cs)
and [animation dispatch](https://github.com/Interkarma/daggerfall-unity/blob/master/Assets/Scripts/Internal/DaggerfallMobileUnit.cs).
DFU code and mappings are MIT, with the existing attribution retained.
Image and sound assets remain external Bethesda data. The pinned mappings
are the source for this delivery. No original executable timing claim.

1. `Utility/EnemyBasics.cs` defines primary and weighted alternative lists.
   `Internal/DaggerfallMobileUnit.cs` selects a list with one roll, starting
   with attack 2, and displays the first frame immediately. On reaching
   a -1 sentinel, the iterator signals melee damage and takes the next
   image in the same step. The sentinel consumes no frame time.
2. `Game/EnemyAttack.cs` separates admission and cooldown from consuming
   that signal. A later swing can miss. It does not pay for a new start.
3. `Game/Formulas/FormulaHelper.cs` separately resolves natural components.
   Grizzly Bear (4) has ranges 1–8, 1–8 and 1–10 and just one marker.
   Assigning three animations to those rolls would multiply attacks.
4. [COMBAT-015-D13](../../design/GAMEPLAY_DECISIONS.md#combat-015-interview-decisions)
   keeps the actual interval, protective restrictions and captured target.
   [Mod contract and example](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md).
   COMBAT uses fixed eligible time and explicit contacts, independent of
   coroutine phase and skipped visual frames. Base 10 fps means the Thief
   triple contacts occur at 100, 500 and 800 ms, with one second total
   duration. Live Speed at admission scales those values.

| Attack profile | Mobile IDs whose attack art was checked | Weights and contact counts in choice order |
| --- | --- | --- |
| human-blade | Battlemage 130, Nightblade 133, Bard 134, Burglar 135, Rogue 136, Acrobat 137, Thief 138, Assassin 139 | 33% single, 33% triple, 34% double |
| human-bow | Archer 141, Ranger 142 | 50% single, 50% double |
| human-caster | Mage 128, Healer 132 | 33% single, 33% single, 34% double |
| orc | Orc 7 | 50% single, 50% double |
| orc-shaman | Orc Shaman 21 | five at 20% each, single/double/double/double/single |

Thief and Archer are the human archetypes present in PH. The other ten
classes have classic art and matching reusable profiles. They need the
corresponding `attack` binding when authored as actors. No new spawns
or classes were introduced. The two other supported humanoid foes with
DFU multi-marker sequences also opt in. The Shaman uses two additional
existing texture frames in each attack direction. Its fourth and fifth
sequences are DFU choices, including the source's documented differences
from classic. A comparison caught and removed an extra trailing idle
frame in the fourth sequence. Rats, bats, skeletons and Imps keep single
contacts. Bow, spell and bash markers are independent.

The stock 60 Hz course started Archer attacks on ticks 2, 159 and 328.
They struck on 14/32, 171/189 and 340. The third was dodged. Thief starts
on 354, 564 and 737 produced contacts on 366, 576 and three misses on
743/767/785. Each miss has its own spatial swing. A previous run allowed
the Archer to return during the Thief test, killed the player and exposed
a stale subsequent actor query. Combat now stops processing new decisions
on death. The focused mod course independently forces a lethal end.

In disposable Overrides, compress the Thief triple to 10 ms frames and
cross all three contacts in a 120 ms packet. A lost numerical acknowledgement
pauses on the first operation. Real retry delivers 4, 1 and 4 health loss
under the same attack ID and distinct operations. No replay RNG, duplicate
delivery, completed target or attack receipt remains. Pause, in-flight
SAVE rejection, settled capture and pacification after contact one are
checked separately. A controlled three-component rat uses one operation
for all three attempted rolls. This demonstrates the bear rule without
adding a bear to PH. The art check decodes every direction of both human
variants and both Orc profiles, including repeated images. It compares
the DATA sequence against independently transcribed DFU marker positions.

## Archer movement

DFU `Game/EnemySenses.cs` predicts a future target and
`Game/EnemyMotor.cs` tests toward the projected position. Here the
quadratic lead already used measured visual velocity and actual arrow
speed. The earlier check extended beyond the point, and any solid on
the predicted line cancelled even with a clear current target. The
[bow rule](../PHYSICAL_ARCHERY_CONTRACT.md) requires current clear sight
and range, keeps actor blockers, checks to the intercept and tries half
lead once if a solid blocks prediction. A further solid permits only
the already-clear present target. Real flight still sweeps the world.
This fallback is a project choice. Full obstacle-aware path prediction,
new spell behavior and guaranteed hits are outside this fix.

With a held shooter in the upper corridor and live movement, the earlier
build dropped the first draw at tick 54. The new build fires at 54, 234
and 414 while the target is moving. The second release measured 7.09 m/s
across the lane and used half lead into the open area before a wall.
The third at 4.43 m/s matched the full intercept. Flight direction errors
against those expected vectors were below 0.001 rad. Ammunition went
12 → 11 → 10 → 9. Running out on the first shot was not reproduced.
The earlier [pursuit course](PH-PLAYTEST-FOLLOWUP-2026-12-15.md) also
shows how closing to melee can explain a single release.

## Distance, calls and falls

The saved DFU `SoundVolume` was 0.71 and the development build's
`effects_percent` was 100 with world muffling off. These were read only.
The settings contribute to perceived loudness. There was also a separate
distance difference. DFU `Game/EnemySounds.cs` and the game prefab use
a 1 m minimum, linear rolloff and the 16 m attract radius. Eligible
obstruction reduces volume to 25%. This game keeps obstruction optional
under AV-009. The 0.7 source trim is an explicit project choice. Personal
levels, impact/door/step profiles and music are independent. No claim of
absolute loudness parity between mixers.

The isolated rendered comparison uses the same test clip and listener
orientation at each distance. Gain is before the user's effects slider.
Energy is the fixture's summed squared bus samples over similar windows.

| Metres | Old gain | New gain | Old energy | New energy |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 0.732 | 0.653 | 408.75 | 325.66 |
| 8 | 0.387 | 0.373 | 114.35 | 106.34 |
| 15 | 0.123 | 0.047 | 11.45 | 1.66 |

The former quadratic profile reached 24 m. The new curve reaches zero at
16 m. At intermediate ranges the two curves are close. The original and
repaired runs measure the same sound at the same stock gain setting.

The caster visual overrides lacked audio. `EnemyBasics`, `SoundClips.cs`
and `EnemySounds` supply Imp 118/119/120 and Orc Shaman 178/179/138
(move/bark/attack). Nearby stationary creatures choose 20% move or 80%
bark after 3–9 eligible seconds. Melee voice probability is 50% per
attack start. The controlled AV clock/seed exercises both idle choices
on real actors and confirms no immediate retrigger.

The three missing model mappings now select body fall 15. All eight
supported dungeon models have explicit fall bindings. The live cue comes
from the single CORPSE remains-ready edge, after defeat at the remains
position. Reconstruction remains silent. The focused course uses a
disposable fixed Orc → Shaman layout patch and lethal player weapon
values. The Imp, Shaman and Archer each produced one admitted voice.
No added permanent audio receipts or gameplay RNG.

## Rest, inspection only

DFU `GameManager.AreEnemiesNearby(true)` blocks on a hostile enemy outside
the player's team that targets and sees the player, regardless of distance.
Otherwise the creature must be within 12 m and satisfy
`EnemySenses.WouldBeSpawnedInClassic`. Foe spawners have a separate
1024 × global-scale radius (25.6 m). The rest window and UI request
the resting version of the check.

Here `time/rest_activity.gd` also checks quiet player/enemy combat and
arrows. `npc/sensing.gd` checks living, activated, eligible hostile or
retaliating enemies. The stock `time/rest.json` thresholds are 6 m for
proximity and 24 m for awareness. A positive pursuit timer can block at
any distance. Accepted non-presence observations refresh up to 12.5
simulation seconds under `npc/sensing.json`. Breaking sight does not
immediately clear pursuit and pausing does not run down its clock.
This can keep rest blocked longer after aggro. No tuning was requested.

## Torch crackle and the wrap click

Pinned Burning ordinal 420, classic ID 242, is 27,476 mono frames at
11,025 Hz. The source jump was 1,280 in signed PCM units. The stock
[AV profile](../../../main_project/content/av/local_audio.json) hashes
the decoded mono PCM before touching a private copy. It bridges seven
short impulse spans and applies a 22-frame smooth taper per edge, once
per active profile/clip pair. The raw resource, other decodes and mod
replacement data stay intact. See [AV scope](../M2_LOCAL_PRESENTATION_CONTRACT.md).

A zero source jump alone did not solve this. Offline inspection of the
first repaired 48 kHz mixer capture found a repeated spike 2.492 seconds
apart. The [Godot 4.7.2 WAV mixer](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/resources/audio_stream_wav.cpp#L287-L343)
can decode the limit frame before wrapping. The local player had passed
a frame count as the endpoint. Set the private voice to the last valid
index (27,475) instead. Over 5.248 seconds on the isolated right channel,
the original, intermediate and final largest successive PCM steps were
605, 2,071 and 321. RMS was 519.19, 519.95 and 518.78 respectively. The
maintained 48 kHz test checks both the valid endpoint and the recorded
peak step over more than two periods. The final join is zero. Listening
to the capture confirmed that the natural fire crackle remains. This
does not rule out unrelated system/device noise.

## Verification and cost

Windows Godot 4.7.2 stable, disposable storage and pinned classic sources.
Run the named scripts in `main_project/tools` with separate `-Mode headless`
and `-Mode rendered`. Rendered used D3D12 Forward+ on Intel UHD 630.
The ordinary Explore fixture drives real providers and 60 Hz input, with
fixed poses, test-only sampling, compressed packets and overrides as
specified above. Reports keep per-run source identities and fixtures.
The sandbox's headless certificate-store message is unrelated to local
playback. Parse failures in two draft test scripts were stopped, corrected
and rerun. Neither stopped run counts as passing.

| Focused selector | Headless assertions | Rendered assertions |
| --- | ---: | ---: |
| verify_ph_population.ps1 -Focus human | 368 | 368 |
| verify_ph_population.ps1 -Focus combo | 389 | 389 |
| verify_ph_population.ps1 -Focus voices | 330 | 330 |
| verify_ph_population.ps1 -Focus strafe | 306 | 306 |
| verify_ph_scenery_audio.ps1 -Stage stock | 92 | 108 |
| verify_ph_scenery_audio.ps1 -Stage mod | 25 | 25 |

The first human and voice headless passes predate additional Orc options
and the exact nominal marker time passed to formula hooks. Their tested
human art and contacts, sound profiles and remains bindings are unchanged.
The rendered courses include those additions. The final local WAV endpoint
change only affects ongoing loops. The two stock and two mod scenery checks
supersede the earlier endpoint evidence. Earlier checks of one-shots,
spell/arrow targeting and contact decisions are independent of that edit.
The final Archer provenance text was aligned with the Thief description
after these runs. Only descriptive text changed. Sequence slots, weights
and bindings are identical. Only settled capture and in-flight rejection
were exercised for melee.
No change to native save schema or claim of loading an older content lock.

- Full adapter stock audit via `profile_launch.ps1 -Mode headless -Stage stock`
  passed 11 checks. Counts moved from 70/87/39,641 to 70/87/39,644 on
  adding three human profiles and to 70/87/39,646 on adding two Orc profiles.
  Both mismatches were reconciled to only `combat.enemy-attacks:profiles`
  before updating the reviewed inventory. No other domain/resource delta.
  Folder selection took 11.59, 11.65 and 11.49 seconds in those three
  runs. These are individual observations, not a launch budget.
- At 42 residents the first 50 matched pre-release headless ticks averaged
  1.25 ms for enemy tactics before the bow change and 1.24 ms immediately
  after. Tick 54 changed from a cancelled draw at 5.49 ms to a real release
  at 7.71 ms. An obstructed lead adds at most one extra sweep over the old
  two-lane check. Later test instrumentation also queries the geometry
  inside the callback and is unsuitable for an equivalent timing claim.
- Selection and validation are bounded. One additional draw only at a
  qualifying multi-option admission. Zero extra checks for markers on an
  idle actor. Live attack state keeps one cursor and at most one issued
  contact. Over six stock attacks the former six markers became ten,
  with six physical contacts and four geometric misses. Extra successful
  crossings incur real settlement cost. The deliberately forced three-hit
  packet is a correctness check, not a stress estimate. Audio correction
  is cached before loop playback, with no per-frame PCM scan.

## Short in-game review

Relaunch to publish the changed content. Use a fresh Explore visit.
No user settings were changed. A prior generation with a different
content fingerprint may be ineligible for restore.

- Stay by the entry torch for 6–10 seconds. Walk away from an audible
  enemy and listen near 8, 15 and 16 metres. Compare at matched effects
  levels before judging the relative mix.
- Wait near an Imp for a few 3–9 second intervals. The bark is more
  frequent than the flap. Listen for a single thud at remains readiness
  after killing an Imp, Archer or Shaman where encountered.
- Give the Archer an open lane beyond 6 metres and strafe during the draw.
  Watch the next draw too. Close in on a Thief and step away after the
  first slash. A short sequence can stop at one, or continue with misses.

Human listening, subjective timing and broader acceptance remain open.
Comprehensive regression, stress, Windows debug/release exports, formal
PH-25 and milestone qualification are deferred pending explicit user
instruction and authorization. No parent status change.

## Review files

- DATA and tuning in `content/combat/{enemy_attacks,m2_feedback}.json`,
  `content/npc/{archer_visuals,archers,casters,casting_visuals,dungeon_enemies}.json`
  and `content/av/local_audio.json`.
- Runtime in `scripts/combat/{enemy_attacks,physical_settlement}.gd`,
  `scripts/rule/enemy_melee_policy.gd`, `scripts/npc/spellcasting.gd`,
  `scripts/data/{enemy_archetypes,enemy_attacks,local_audio_policy}.gd`
  and `scripts/av/{audio_clip,local_audio,enemy_visuals}.gd`.
- Selectors in `scripts/startup/startup_shell.gd` and
  `tools/verify_ph_population.ps1`. Cases in
  `tests/{ph_combo_cases,ph_enemy_voice_cases,ph_human_combat_cases,ph_scenery_audio_cases,stock_composition}.gd`.
- Decision ledger, COMBAT-015, IMP-020, attack commitment, physical archery,
  local presentation contracts, PH review and this record.

## Local evidence retention

Exact roots relative to `main_project/tests/`. All child processes exited.
After direct-run compaction, path, reparse, activity and retention checks,
removed 36 reproducible shader or launch-cache files (131,153,904 logical
bytes). Verified 389 retained hashes across 28 roots, 46,693,313 logical
bytes including logs, fixtures, captures, reports and archived inputs.
No copied builds. No global inventory.

```text
.checks/ph-scenery-audio-rendered-stock-5d2ce64a82884b7a95a2fac49e1b1715  original fire capture
.runs/ph-population-headless-4fb083f12bfc47bd86e9f92d6ac019a5  original sprint cancellation
.checks/ph-scenery-audio-headless-stock-d81d6b813c99401b9f7223c4fa6431d0  raw-cache fixture error
.runs/ph-population-headless-eebf17709904491b871fc1980c0abf75  first lateral release
.checks/ph-scenery-audio-rendered-stock-883592fc2b03449e8b9e7fd4c436120b  PCM-only repair, mixer spike
.runs/launch-audit-headless-56294ab2323c444c973a4e0bc068932e  three human additions
.runs/ph-population-headless-02d571d65da148fcbf7fb5142671b507  stale query after death
.runs/ph-population-headless-a965ec4b7cdd446fa7f39d6735bb9f82  voice fixture parse stop
.runs/ph-population-headless-babdbcabd5f74d53aea302bb9f4f29a5  voices
.runs/ph-population-headless-4c031baec0c7401bb847d59aad9bc17c  human melee
.runs/ph-population-headless-344dc830a4a54dd18eff30532955e5b6  numeric marker comparison
.runs/launch-audit-headless-6aba07b5a85a4617aebea7c059310304  two Orc additions
.runs/ph-population-headless-f028d97dffeb48d9adc5248c2d8b06f7  extra Shaman frame
.runs/ph-population-headless-6e3c70d6d5f34be88d63d940ac7f1a62  sprint fixture parse stop
.runs/ph-population-headless-4ece6ee4530044cfabc02f4f65c086eb  second lead also obstructed
.runs/ph-population-headless-0a3cf81b889a47e6a7ef91b468acdc26  third route obstructed
.runs/ph-population-headless-322d1df8d785488892a63d78a5ef2404  strafe
.runs/ph-population-headless-796c43c42beb4549a31b54683fe6c9d6  combo
.runs/launch-audit-headless-03be74c7d02545fdbf72e8b85cb012ce  final inventory
.checks/ph-scenery-audio-headless-stock-d8ef9f56b73f43068aa4ad9039dfbd07  pre-endpoint PCM
.runs/ph-population-rendered-8fd162ea0c174753b8b5277d504f9f24  human melee
.runs/ph-population-rendered-843f9fe440d34044babd69bd6f417116  combo
.runs/ph-population-rendered-9a229aba86d64fa7b7315c26eeab7f0e  voices
.runs/ph-population-rendered-8f69c3d5bd8b4d48ac6ce7b7905822bd  strafe
.checks/ph-scenery-audio-headless-stock-9d364aad11014378864588ed0ece116a  stock fire
.checks/ph-scenery-audio-rendered-stock-30a2ac4a02794ba6a21b4a59915b03d3  stock fire
.checks/ph-scenery-audio-headless-mod-8b7fc63bb0cf4af6baeb2b31937a0088  mod fire
.checks/ph-scenery-audio-rendered-mod-82b85cf3ea3949848b05e42c3e0c5b61  mod fire
```
