# Enemy attract/attack cues, death silence and door pursuit

Bounded user-requested correction, started **2026-12-08 00:18:35 EST (UTC−05:00)**
from clean commit `3cefc18`. The later instruction adds immediate cessation of
sounds emitted by a defeated enemy. No comprehensive checkpoint, export, commit,
branch change or parent acceptance is authorized. This supersedes the stock audio
shortcuts and deliberate unmuted-thief choice in the
[previous follow-up](PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

## 1. Idle and attack audio

The previous implementation played movement clips every three seconds while
moving, bark on target acquisition and attack on every new attack phase. That
omitted ordinary stationary attract sounds and made attacks too repetitive.

Pinned DFU 1.1.1 `Game/EnemySounds.cs` starts a random 3–9 second attract timer,
continues timing outside radius and, within radius, chooses move 20% /bark 80%.
This timer does not depend on movement or awareness. `PlayAttackSound` admits
about half of attack cues, invoked from `EnemyAttack` when melee animation starts.
`MuteHumanSounds` suppresses ordinary class enemies' generic creature sounds.
Their separate `EnemyAttack.MeleeDamage` combat grunt uses a 20% chance;
`DaggerfallEntity.GetRaceGenderAttackSound` maps the retained male Breton baseline
to 390. Existing settled pain policy remains separate.

Stock rat, bat, orc and skeletal-warrior profiles now declare:

```json
"attract": {
  "delay_seconds": [3, 9],
  "radius_metres": 16,
  "move_chance": {"numerator": 1, "denominator": 5}
},
"attack_chance": {"numerator": 1, "denominator": 2}
```

The 16 native-metre attract radius is explicit AV tuning informed by DFU's 16
Unity-unit default, not a claim of identical dungeon scale. Existing local audio
distance/muffling/Voices/budget routing applies. Skeleton idle uses source bark
161, with occasional move clip 160 as in DFU; attack remains 162. Stock thief
move/bark are -1, so walking and idle are silent. Its separate combat grunt is
390 with chance 1/5. This reuses the existing fixed human pain/race baseline;
DFU's random cosmetic race selection is not introduced. All values are replaceable.

`enemy_audio_schedule.gd` supplies cosmetic scheduling with an isolated RNG. Each
visual retains one current countdown and current attack cursor; the target cursor
is used by legacy profiles only. Attract timing has no awareness authority and
reads the presentation listener's distance. Expired distant timers stay at zero
until eligible; one current cue is considered, without accumulated catch-up.
Repeated sampling of the same attack cannot reroll an omitted cue. Initial binding
seeds a current attack silently, and native reconstruction starts a fresh timer.
Ordinary settled eligible time advances it; pause adds no time. Voices Off consumes
current cue edges without postponing a burst until re-enabled.

The DATA adapter accepts optional complete `attract` and `attack_chance` fields.
Delay endpoints are ordered integer seconds in 1..60, radius is 0.1..64 metres,
and chances use integer 0≤numerator≤denominator≤1000. Existing authored profiles
without these fields retain their declared legacy schedule and always-on attack
default. Clip ordinals, provider/key exports and -1 silence remain supported.
No species inference is embedded in the scheduler.

## 2. Immediate death silence

NPC's confirmed `actor_defeated` fact immediately stops that actor's current
ambient/attack sources. Pending or rebuilt death visuals cannot attach a new
creature scheduler. Combat feedback associates active pain and NPC-emitted contact
sounds with their current actor and stops those sources on the same fact. New
owned cues are rejected for an already confirmed dead actor. Another living
actor's audio remains active.

Body fall retains its independent ready-corpse source and Effects routing. It can
play after required preparation finishes and is not cut by the defeat callback.
The test deliberately blocks preparation before readiness: active enemy sounds
stop on real death, body fall remains absent until recovery, retry emits it once,
pause/resume preserves playback and cold native load emits none.

| Current record / owner | Purpose and consumers | Release |
| --- | --- | --- |
| Timer and attack cursor / AV visual | Choose current optional cue once | Defeat, visual/scope retirement or rebinding; never SAVE |
| Cosmetic RNG / AV view | Independent presentation choices | View lifetime; never gameplay RNG or SAVE |
| Actor tag on active playback / AV feedback | Interrupt this actor's pain/contact audio at death | Playback expiry, defeat or scope retirement |
| Ready corpse association / CORPSE, existing | Current remains, custody, interaction and native restoration | Existing corpse/visit lifetime; no new audio receipt |

No completed-attempt/death journal, dedup history or new native payload is added.
Human weapon effects, surviving pain feedback and non-blood bone fragments retain
their existing owners. DFU code/mappings are MIT, Daggerfall Workshop; classic
sounds remain external and read-only. No original-executable parity is claimed.

## 3. Orc door pursuit

The old near-door course passed 296 headless assertions, including actual opening
and deliberate locked-door bashing. A farther original orc reproduced a real
failure: placement-00001/record-00004, actor enemy-4, begins about 5.44 m from
unlocked original door record-00199. With a single controlled historical clue,
it stays aware but slides along the panel. Near `(25.100,26.531,-2.386)`, the route
ray instead hits frame wall record-00086 and `_doors` reports `no_door`.

Successful partial wall sliding had not been treated as a door obstruction.
NPC now consults the existing door owner on a deflected approach after performed
media work settles, and before choosing local detours on a completely blocked
approach. Existing first-solid route query, current identity/revision, 2 m reach,
opening/bash capability, lock, hold, motion and pursuit checks remain. There is
no nearest-door search, wall skipping, awareness refresh or new retained route
record. Ordinary open/closing collision and shared COMBAT bash cadence remain.

The maintained course exercises the original failing pair and an original orc in
the adjacent back-room block. Each starts unaware, receives one explicitly labelled
historical clue, autonomously opens and crosses the original doorway at its real
capsule size. No enemy, player or door is relocated or unlocked. The clue isolates
opening from detection; it does not claim live sight/hearing or identify the exact
rooms in the user's report. Idle sound alone does not establish an active pursuit.

## Targeted verification

| Check | Result and report under `main_project/tests/.runs/` |
| --- | --- |
| Isolated schedule through the production scheduler | 277 assertions; `ph-enemy-audio-doors-dev/audio-schedule-result.json` |
| Real source death + independent native cold reader, headless | 420 +267 assertions; `ph-population-headless-d0665f591148463ca8c344e07c3a9674` |
| Real source death + independent native cold reader, rendered | 441 +273 assertions; `ph-population-rendered-09b7c4a6eff945fa8f54080d7687a363` |
| Original far orc and adjacent-block orc, rendered | 306 assertions; `ph-population-rendered-efc12824535845f2bc997f4d904eabdf` |
| Existing opening + locked bash/lost-ack recovery, headless | 296 assertions; `ph-population-headless-77491a2fbac4479aaddbe8099138d5cd` |
| Bat closed/locked refusal, repeated open passage and closing occupancy | 307 assertions; `ph-population-headless-104046513ce5440aa7d7cd28ea7161ab` |
| Installed + captured loose audio/cadence/chance/media, rejected closure | 296 assertions; `ph-population-headless-2a127471c34543329b81f97a4d15562a` |
| Complete 38-resident composition, retained gameplay/RNG trace | 713 assertions; `ph-population-headless-8fab3cfc64d44dd0981a1caadfa0406a` |

Schedule seed 8021208 produced 65 voiced /128 creature attempts, 20 /128 human
combat grunts and 24 move /104 bark attract choices. These are reproducible
observations, not balancing budgets; the actual configured probabilities remain
50%, 20% and move/bark 20/80. Duplicate attempts preserve cosmetic RNG, distant
timers stay bounded, stationary unalerted actors emit timed cues, and explicit
data can enable otherwise silent human move/bark clips. Real composition checks
independently verify unchanged gameplay RNG and actual engine clip submission.

The death fixture uses the original stair skeleton and actual player input /
COMBAT /CHAR terminal commitment. Controlled high-priority looped bark, attack and
pain sources ensure sounds are active at death; a second living actor has its
own controlled source. Death immediately clears only the defeated actor's cues.
The original stock enemy stats/health/body/spawn remain unchanged. The existing
labelled review weapon isolates a first positive hit. Actual remains, custody,
recovery, body fall, pause and native load stay real.

The final rendered door captures were inspected: record-00004 in placement 1
opens/crosses door-00199; record-00027 in placement 2 opens/crosses door-00032.
Inspection cameras are presentation-only; they do not relocate the player or
supply NPC awareness. The original player's exact far-room location/detection
remains unknown. The real reproduced routing failure is repaired without claiming
that idle audio proves detection.

The single complete-composition comparison reuses the prior 38-resident control
`ph-population-headless-45906c48e3724e24a30af69fe60834dc`. All 32 fixed eligible
ticks match exactly for current poses/vitals, sensing, movement, combat cadence
and gameplay RNG; trace SHA-256 is
`e2660e3794a9bb8247df1e913a843b9159b39412f540418ba7b9ee02213c167e`.
Mean owner update was 4.110 ms before /3.777 ms after; presentation subtotal was
0.453 /0.457 ms per tick. Preparation was 15.448 /15.819 s, and 1,520 point queries
took 15.265 /15.078 ms. These individual observations do not attribute timing
variation to one change or establish an FPS budget. The control has no near
scheduled actors; the actual active door/combat checks above provide their own
behavioral evidence. No wider performance campaign was opened.

Passing reports have no script errors. The existing Windows root-certificate
warning is recorded and filtered by the maintained launchers. Original failed
orc runs (`b9b916...`, `b5b7d4...`) preserve the valid-clue/frame-contact failure.
An early death fixture used a Node3D for the typed Camera3D listener, then was
corrected; that run is not passing evidence. An early rendered door fixture put
its inspection camera outside the active child viewport; its physical assertions
passed but its cave images do not qualify the door presentation. Corrected
captures and final reports replace those visual claims.

The final headless death check also verifies pending remains retain no creature
scheduler. The earlier rendered death and mod reports precede only that extra
dead-binding guard; their living-cue and terminal-cutoff paths are unchanged.
Later headless death and rendered door checks use the final runtime. Reused
evidence is limited to those unchanged paths.

## Cleanup and delivery state

All owned launchers returned. Ordinary non-elevated engine/decoder inventory was
empty before and during compaction of **14 exact owned run roots**. Removed 136
disposable files /5,124,912 logical bytes; 116 unique-input archive members were
verified. Run roots retain 234 files /43,316,147 logical bytes; allocated storage
was not measured. Original failures, source/input hashes, recovery archives,
reports and reviewed captures remain. No copied project/full build/export was
created. No owned user/roaming/local runtime tree remains. Exact containment,
no-reparse checks, evidence manifests and verified archives guarded deletion.
Earlier baselines, unrelated roots, real player storage, installed tools and
classic/reference/base inputs were excluded. No historical subtree sweep occurred.
Compact records live in `ph-enemy-audio-doors-dev/`; six pinned DFU source hashes
and the exact changed-file manifest accompany final input/evidence freshness.

Changes cover the optional audio schema/defaults, isolated scheduler, actor-scoped
AV cutoff, NPC obstruction handling, maintained focused fixtures/launcher and
linked contracts/IMP-020 evidence. Changes remain uncommitted. Bounded
implementation and targeted qualification are complete; human playtest remains
open. Ordinary full-composition fixtures used disposable storage and guarded
classic inputs. Broader feature/project/mod/SAVE/traversal/performance/
platform matrices, release comparisons and all Windows exports remain
**deferred, awaiting explicit user instruction and authorization**. Human playtest,
parent IMP/PH/milestone acceptance and unavailable real provider gates stay open.
