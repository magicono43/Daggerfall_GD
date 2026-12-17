# PH playtest note 18 — Enemy knockback and falls

**Later screenshot follow-up.** [The gallery and the hall floor](PH-GALLERY-AND-DEATH-MESSAGES-2026-12-16.md)
are the two levels from the reported 39 HP fall. The earlier 7 HP result
below applies to the ledge above the gallery.

2026-12-16, Windows, Godot 4.7.2.stable.official.ed1daf0bf. Focused work from
[the handoff](../handoffs/PH-POLISH-ENEMY-KNOCKBACK-AND-FALLS-PROMPT.md) on
`5a960b8` plus the uncommitted changes below. See [IMP-020](../tasks/IMP-020.md),
[IMP-019](../tasks/IMP-019.md), [IMP-012](../tasks/IMP-012.md),
[COMBAT-012](../../design/systems/COMBAT/COMBAT-012.md) and
[MOVE-010](../../design/systems/MOVE/MOVE-010.md). No shipped data edits.

## Modded airborne saves and running

**2026-12-16 follow-up review.** The [matched drops](#matched-drops-and-airborne-saves)
established the standing skeleton result. To test whether a longer arc
explains the player's reported 30+ HP loss, the same stock player walked
and ran west off the same marker without jumping. Both landings hit
`placement-00001/record-00174` at y 25.6. Travel is the sum of 60 Hz
position samples from approach through contact. It includes the run-up.

| Input | Landing x | Sampled travel | Peak feet | Vertical drop | HP |
| --- | ---: | ---: | ---: | ---: | --- |
| W | 41.059 | 7.972 m | 32.010 m | 6.406889 m | 45 → 38 |
| Shift + W | 38.940 | 9.295 m | 32.010 m | 6.406889 m | 45 → 38 |

Running carried the player 2.119 m farther horizontally. Only peak and
impact heights enter [the distance calculation](../../../main_project/scripts/move/air_history.gd).
Speed can carry the actor past a platform. Jumping can raise the peak.
Neither happened here. The original larger loss remains unexplained.

### Effect expiry and native restore

No further gameplay or persistence defect was reproduced in this review.
The [new test](../../../main_project/tests/ph_fall_effect_saves.gd) uses
loose patches to `move.air` and `magic.timed` with the existing custom
`rim-flier` skeleton and real ledge, dagger hit and recoil. The fixture
suppresses pursuit and gives the actor controlled timed contributions
through MAGIC after the push ends. It uses the published models and
ordinary clock, expiry, collision, landing, CHAR and Save/Load controls.
It does not exercise spell targeting or resistance rolls. The custom
paralysis model publishes `maximum_units` of 99999.
Levitation's speed is 5.25 m/s. The test checks its support while
paralyzed. It makes no claim about voluntary steering.

| Save at 60 Hz | Active sources | Centre y | Descent |
| --- | --- | ---: | --- |
| Tick 4 | Paralysis, Levitation, Slow Fall | 33.163441 | Hovering, no MOVE debt |
| Tick 29 | Paralysis, Slow Fall | 32.885353 | 1.375 m/s |
| Tick 71 | Paralysis | 30.674150 | 5.4 m/s |

After Slow Fall expired, downward speed went from 2.575 to 2.815 m/s
in one tick. This matches gravity 18 at 0.8 m per reference unit.
The terminal setting of 6.75 maps to 5.4 m/s. The protected drop was
excluded. From peak 31.591630 m to foot contact 25.600316 m the measured
distance was 7.489142 reference units. All three restores in each mode
matched the original pose, HP, clock, live timers and fall state before a
resumed tick. All landed once on course tick 117, for 12 damage and 50 → 38 HP.
MOVE released the fall. The save format and runtime costs are unchanged.

The first negative fixture edited files after startup had already
published the original content. That run incorrectly exercised compatible
settings (`headless-bbbe1350ec6640708437715741c308e6`, failed and excluded).
The harness now edits only the restored disposable copy before launch
and asserts that gravity 19 and Slow Fall speed 1.5 are active. The two
owners rejected the corresponding original records in
`headless-231f990b6f55488993cdd19411cf257d`. The final test uses two
ordinary loads. MAGIC rejects the active altered model with
`invalid_timed_native`. After Slow Fall has expired, MOVE independently
rejects incompatible gravity with `invalid_native_movement`. Neither load
enters gameplay. No production content lock or provider was changed.

### Review commands and reports

Run from the repo root. Use `-Mode rendered` for the independent rendered
course. The unmodified writer archive supplies both readers. Each one
extracts its own copy.

```powershell
$tool = './main_project/tools/verify_ph_population.ps1'
& $tool -Mode headless -Focus fall-player
& $tool -Mode headless -Focus fall-run
& $tool -Mode headless -Focus fall-effects
$writer = 'main_project/tests/.runs/ph-population-headless-384bad2cbc36410b9fd077c3d4f2591e'
& $tool -Mode headless -Focus fall-reader -SourceRun $writer
& $tool -Mode headless -Focus fall-changed -SourceRun $writer
```

Append each ID to `main_project/tests/.runs/ph-population-`. The reader
and changed-content cases in each mode used that mode's writer.

| Case | Assertions | Run ID |
| --- | --- | --- |
| Walk | 15 passed | `headless-63e2b4bb22c94cb49eab1c6c6eb201ed` |
| Run | 15 passed | `headless-2952a7992d444fa783ed874a11bb7ae3` |
| Run | 15 passed | `rendered-aa7e67fcae424e1f8970147039a8da5f` |
| Effect saves | 53 passed | `headless-384bad2cbc36410b9fd077c3d4f2591e` |
| Three restores | 34 passed | `headless-d2f0a487ccb74c17b54b03b0c426e6be` |
| Incompatible loads | 15 passed | `headless-c11c1903e082456cae4f57dbfb7691e3` |
| Effect saves | 52 passed | `rendered-7fb0e13890fe4dfba24bba878d789845` |
| Three restores | 37 passed | `rendered-72c11666b3f049d4bbc9aa0e84bb0d3c` |
| Incompatible loads | 17 passed | `rendered-b628627f2d614627a778b10ff0684a21` |

The headless writer included two direct owner validation checks. After
the startup fixture repair, two real incompatible loads cover that
boundary. The rendered writer replaces the direct checks with the
acceleration check. Unchanged save contents and matching-reader
semantics allow reuse of the headless generations. The rendered reader
also checks the three covered load frames. The gait checks use stock
inputs independently of the effect fixture. Earlier package precedence,
formula, corpse and remaining-force evidence still applies.

All 11 review roots above were compacted after exit. Retained 123 files
(4,009,972 logical bytes) including logs, reports, captures and verified
recoverable inputs. The headless Windows certificate-store diagnostic was
unchanged. No network services were required. Existing comprehensive,
platform and export gates remain deferred pending explicit authorization.

## Matched drops and airborne saves

**2026-12-16 follow-up.** The user asked to compare the player and skeleton
on the same ledge, correct any discrepancy and permit saving while an enemy
falls. This section supersedes the original damage measurement and capture
restriction in the earlier runs below. Same checkout, engine and geometry.

Both start at x 44.95, z −20 on the upper throne ledge. Both travel west
from the 32.0 m floor to the 25.6 m platform of
`placement-00001/record-00174`. The player walks off with W. The skeleton
is knocked off by the ordinary dagger hit. Their horizontal speeds differ.
The player lands at x 41.059, the stock skeleton at x 42.774 on that platform.

| Participant | Measured drop | HP before landing | HP after | Actual loss |
| --- | ---: | ---: | ---: | ---: |
| Player | 6.406889 m | 45 | 38 | 7 |
| Skeleton, original | 6.393309 m | 50 | 44 | 6 |
| Skeleton, corrected | 6.405001 m | 50 | 43 | 7 |

Both use the same published rule. The NPC support solver touches the
floor before separating the capsule by a small clearance. Measuring after
separation raised the apparent impact height by 0.011692 m and crossed
the truncation boundary at 6.4 m. MOVE now uses the lowest performed foot
position on that landing path. The final physical pose, player motor,
damage formula, thresholds and mod hooks are unchanged. The reported 30+
HP was not reproduced. With stock settings, 30 HP from fall damage alone
requires a measured drop of at least 11 m.

### Restoring a live fall

The [encounter contract](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md#supported-native-boundary)
defines the optional `npc-falls-v1` continuation. Preserving the actual
descent avoids guessing a floor beneath intervening platforms or silently
resolving death during load. An enemy in the air no longer blocks a save
between ticks. Existing gates for the player's ongoing attack and for
an already contacted but unsettled landing still apply. The ordinary Save
dialog committed both cases, then each writer resumed to establish the
uninterrupted result. Fresh processes loaded the same generations.

- After horizontal force ended, a skeleton with 4 HP was saved at centre
  y 29.355114, peak foot height 32.005116 and downward speed 12 m/s.
  It resumed there, landed once, took the remaining 4 HP of a 7 HP hit
  and left the same single corpse with the same item identities and counts.
- With loose decay 13 and speed cap 3.25, a skeleton with 50 HP was saved
  at centre (42.932774, 29.930115, −20), descending at 11 m/s with force
  1.676582 left. The rendered reader landed at x 42.824657, matching
  uninterrupted travel and 43 HP. Capture left the live fall unchanged.
- Invalid speeds, peaks below the feet, orphan rows, incompatible tuning
  and missing linked descent were rejected. The first reader predated
  disposal of the placement copy and a new check for a missing linked row.
  The second writer and reader exercised those changes. The airborne
  continuation adds one policy and two scalar values per affected actor,
  with no extra idle floor queries. The impact correction scans only the
  already performed landing path. In the stock lethal case, 21 gravity-only
  updates averaged 621 µs, maximum 774 µs, compared with 616 µs and 670 µs
  in the earlier surviving run. These samples include different outcomes
  and the save interruption. They establish neither a timing budget nor a
  regression trend. No separate SAVE latency benchmark was run.

### Follow-up commands and reports

```powershell
$tool = './main_project/tools/verify_ph_population.ps1'
& $tool -Mode headless -Focus fall-player
& $tool -Mode rendered -Focus fall-player
& $tool -Mode headless -Focus fall-airborne
& $tool -Mode headless -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-headless-82a8525330624a7c975a19eb258b56cf
& $tool -Mode headless -Focus fall-air-push
& $tool -Mode rendered -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-headless-1e3ef090cc9d47939476df8377f9243c
```

Use the stock ledge, control, flight and mod commands below as well.
For the settled reader use `-Mode headless -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-rendered-438913c8b2b94776b89601c1dd67b85c`.
The following suffixes use the same `main_project/tests/.runs/ph-population-`
prefix as the original ledger. The headless player baseline preceded
the added explicit 7 HP assertion. The rendered run includes it. The
headless ledge correction preceded the SAVE extension. The rendered
ledge run covers both changes.

| Follow-up check | Result | Root suffix |
| --- | --- | --- |
| Player walk-off baseline | 13 passed | `headless-21a943889cb444ba96681007985610c3` |
| Contact and separation control | 25 passed | `headless-1f5890f23c1f4b44abc4ea5c2992bf3f` |
| Repaired stock skeleton | 62 passed | `headless-ead43bc24672447b94b10a409969ebfa` |
| Gravity-only lethal writer | 75 passed | `headless-82a8525330624a7c975a19eb258b56cf` |
| Gravity-only reader | 21 passed | `headless-87419a6eff5d4e508733dc5fffc14ed8` |
| Remaining push writer | 63 passed | `headless-1e3ef090cc9d47939476df8377f9243c` |
| Remaining push reader | 21 passed | `rendered-422ac21208c34b48a996fb94ca72ff5a` |
| Player walk-off | 14 passed | `rendered-0390bc8868954f74a81c4c896460d69a` |
| Stock skeleton and settled writer | 62 passed | `rendered-438913c8b2b94776b89601c1dd67b85c` |
| Protected flight and second drop | 36 passed | `headless-230854096372422ea5a5332bafd91483` |
| Modded landing and interrupted delivery | 74 passed | `headless-4aaac7c94e814f5e9da7b1a7c44fdb17` |
| Settled reader of rendered stock save | 12 passed | `headless-83bf827ab97a4e43ac9e1a1b3912c021` |

The corrected modded landing still cost 19 HP exactly once, including the
busy CHAR retry. The active flyer course again yielded 5 HP then zero.
The settled stock reader preserved 43 HP and restarted no descent. No
separate mid-fall save with timed flight protection was exercised. The
12 follow-up roots retain 128 files and 2,233,532 logical bytes after
automatic compaction. No previous verification storage was changed.

## Original implementation evidence

The following sections preserve the original execution observations and
their inputs. See the follow-up above for the current damage and SAVE results.

## Reproduction and cause

The original ledge is unknown. The course adds only arrival and fixed enemy
markers to the assembled dungeon via disposable contributions. The throne
ledge above the banners has a real 32.0 m floor and a lower 25.6 m platform.
The skeleton starts at (44.95, 32.95512, −20), with the player 1.45 m to
its east facing west. The level control moves both 2.5 m east. The fixture
uses seed material byte 0x0c then 31 zero bytes, fixed initial enemy HP,
and suppresses ordinary acquisition during setup. A real hit provokes pursuit.
The inventory handler equips and draws the Daedric dagger (`dfu-item-113`).
The right mouse gesture goes through ordinary combat.

Both pre-fix hits dealt 16 physical damage and left the actor alive.
`physical_settlement.gd` handed positive Dp to `physical_impulse`.
`rule/knockback.gd` accepted strength 10.126582 using mass 80, predicting
2.175633 m of free travel. On the level the actor moved 2.175621 m.
At the edge it moved only 0.298168 m. The ordinary ground route in
`advance_actor` required supported travel even for a shove. Its
`unsafe_drop` rejection left the skeleton on top as the force decayed.

## Behavior and ownership

- NPC requests a separate forced segment. MOVE tries the existing ground
  route first. Only a drop refusal permits a horizontal departure sweep.
  Clearance, path occupancy including the player, loaded bounds, pose
  sequence and current layout still govern commitment. A wall grants no
  damage. Motion is split by capsule size and actual capped speed.
- MOVE continues gravity in metres even after horizontal force decays.
  A controlled innate flyer keeps 3D motion. MAGIC wakes an affected
  actor on paralysis changes. Free Action, Levitation, Slow Fall and recovery
  use effective state. Regaining control clears the unresolved fall.
  The first qualified support closes the segment. A fresh effect check
  on an already supported flyer gives no second landing.
- The selected `move.air:policy#player` supplies gravity, terminal speed,
  metres per reference unit and landing thresholds. Stock values are
  20 m/s², 40 m/s and 1 m/unit. Foot-height loss since the last
  unprotected peak is divided by the scale. Stock `move.landing-damage`
  truncates 5 times the excess above 5 units, clamped at zero.
  Protection cancels damage. A hard contact is a separate AV decision.
- See [motion and release conditions](../NPC_MOVEMENT_CONTRACT.md#forced-displacement-and-landing-2026-12-16),
  [feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md) and
  [native scope](../M2_ENCOUNTER_PERSISTENCE_CONTRACT.md#supported-native-boundary).
  One outstanding landing keeps the assigned result and CHAR request only
  until release. A failed handoff holds the interval. AV follows settlement.
  Existing attack admission, interruption, swimming and player motion are unchanged.

### Reference decision

The pinned MIT-licensed [DFU EnemyMotor.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyMotor.cs)
clears `flyerFalls` each update, sets it in `HandleParalysis` and
`KnockbackMovement`, applies gravity in `ApplyGravity` and uses the
last controlled altitude in `ApplyFallDamage` (approximately lines 162–173,
247–350 and 1384–1418). DFU uses a five-unit threshold with integer
damage and checks Levitation and Slow Fall. Per the user's preference,
knockback alone leaves a capable flyer in control. Paralysis can remove
that control independently. The existing rules permit this distinction.
DFU was read as behavioral evidence. No source or assets were copied and
no original executable parity is claimed.

## Focused mod review and repairs

The review traced `npc.archetypes:catalog`, `npc.movement:profiles` and
`move.air:policy` through startup, publication, activation, NPC selection,
MOVE, the trusted RULE hook and CHAR. No new permissions or script languages.

1. An eligible zero-mass body could pass publication and fail inside the
   strike. Reject that binding during reference validation. Disabled and
   fully resistant profiles keep their explicit opt-out. A missing movement
   profile, incompatible dry flight or bad mass now identifies the relevant
   field's source and omission token. The previous whole-record winner could
   blame a later, unrelated patch.
2. Remaining force formerly accepted a five-field object with an arbitrary
   policy. Motion now checks the exact fields, ticket, normalized direction,
   eligibility, bounded positive strength and completed interval marker.
   Joint native validation matches the body, profile and ground direction.
   This prevents injected motion coefficients or a vertical ground launch.
3. The admitted force's direction tolerance applies to the original vector.
   Reapplying it after normalization could cancel valid custom force. High
   speed caps use the lesser of remaining strength and the cap for segment
   sizing. Changed effect sources on an already supported paralyzed flyer
   cannot trigger a new landing. An unfinished delivery is retried ahead of
   new movement, including release after actor retirement.

`falls.review` adds `rim-motion` and selects it on the skeleton. Its initial
factor 22 and resistance 0.1 give way to the later loose knockback object
(factor 37 and resistance 0.25). The stable profile identity still belongs
to the package. At the same Dp 16, force becomes 7.493671 and free travel
1.352848 m. The skeleton landed at x 43.59716 and resumed pursuit.
The package supplies 7 HP/unit. Loose safe distance 4 replaces the package's
2. A separately staged trusted test callback adds 3 to stock truncation.
The initial 6.393309 m measurement cost 19 HP, leaving 31. A controlled CHAR busy
refusal after calculation kept the same interval, SAVE gate and exact
request. The hook ran once. Runtime replacement remained locked.

The custom `rim-flier` uses a new flying body and the published air policy.
No species list grants flight. The real 3D push ended at (42.77611, 33.16344,
−20) without gravity debt. Timed effects were controlled through MAGIC
publication with real effect models, outside spell targeting. Paralysis
without pursuit produced descent. Recovery interrupted it, Levitation held
altitude and Slow Fall limited travel. After protection expired the measured
6.160074 m cost 5 HP. A fresh 2.000269 m fall by the same actor cost zero.
The controlled second ascent used MOVE's ordinary flight operation.

The candidate rejection course includes a missing profile, conflicting
flight medium, zero eligible mass, negative safe distance and excessive
resistance. No candidate actors or definitions publish on rejection. Repair
managed files and explicitly omit the invalid loose mass with the current
ticket. The later valid body height survives. Loose files are sampled once
per startup. The fixture edits rescannable managed files during recovery.
An intermediate diagnostic case patched a custom profile before its addition in
sorted file order. The corrected case reaches the intended range validator.

## Measurements

Use the same headless fixture, 60 Hz and 500 ordinary 5 cm motor calls at
the same start and direction. Rim baseline 42,152 µs total, repaired 40,632 µs.
Level baseline 38,800 µs, repaired 42,153 µs and 39,755 µs on the final
level check after the fixture split. These are individual samples.
The regular grounded solver is unchanged and there is no unconditional
floor query for idle enemies. The opposite timing movements do not establish
a speedup or a sustained slowdown. One new service binds per session.
The shared air policy is read on first use and discarded on scope end.
The relevance additions depend on outstanding actors. Actor-keyed membership
avoids repeated linear searches when more fallers need service.

The opt-in per-actor timer brackets NPC movement including provider and
contact work. On the repaired stock ledge, samples 3–29 while pushed averaged
695 µs. The 21 gravity-only updates (30–50) averaged 616 µs, maximum 670 µs.
Landing took 1,775 µs including settlement. With one added profile, the
corresponding gravity-only samples 23–50 averaged 614 µs, maximum 667 µs,
and the 500 calls took 40,724 µs. The modded landing includes a deliberately
interrupted handoff and is excluded from the timing comparison. The observer
retains only the current update per scheduled actor. Fixture samples stop
at the outcome or a bounded tick count. These are focused observations,
without an inferred frame budget, startup benchmark or crowd scaling claim.
Shipped domains, resources and counts are unchanged.

## Repeatable checks

From the repository root, run the desired stage independently. The reader
commands below use exact writer roots from this review. To read a new
generation, substitute its printed writer root. The harness verifies the
archive before recovering the isolated input. It records engine, project,
script and fixture hashes and keeps the result JSON, logs and compact inputs.

```powershell
$tool = './main_project/tools/verify_ph_population.ps1'
& $tool -Mode headless -Focus fall-controls
& $tool -Mode headless -Focus fall-level
& $tool -Mode headless -Focus fall-ledge
& $tool -Mode rendered -Focus fall-ledge
& $tool -Mode headless -Focus fall-lethal
& $tool -Mode headless -Focus fall-force
& $tool -Mode headless -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-headless-2c5d4e22946045ad8ce531982d07388a
& $tool -Mode headless -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-headless-13cf23fd24f94a7495b485a295f74549
& $tool -Mode headless -Focus fall-reader -SourceRun main_project/tests/.runs/ph-population-headless-e28d7b66351a471e9341d3d43073441f
& $tool -Mode headless -Focus fall-flight
& $tool -Mode rendered -Focus fall-flight
& $tool -Mode headless -Focus fall-definitions
& $tool -Mode headless -Focus fall-mod
& $tool -Mode rendered -Focus fall-mod
```

Before the matched-drop correction the stock surviving run went from
66 to 50 HP on the hit, then 44 on
landing at (42.77438, 26.56181, −20). Travel was 2.175621 m horizontally
and 6.393309 m down, including the capsule's contact gap. The lethal
variant went from 20 to 4 to 0, with actual landing loss capped at 4.
One ready corpse and four loot entries appeared below. Both paused motion
and duplicate packets preserved the assigned work. Fresh readers confirmed
health, defeat, remains position, sole and item identities and quantities
without a second landing. Cold readers compare persistent coordinates and
item state across different session handles.

The original version refused SAVE throughout a fall. The follow-up above
narrows that restriction to unsettled landing delivery.
The stock push is shorter than the combined attack and SAVE wait. The
`fall-force` control extends its duration using decay 5 and speed cap
1 m/s on level ground. The stock picker committed after attack settlement
at x 46.850010 with strength 7.126582. A fresh process resumed at that
position and ended at x 45.524712 like the uninterrupted control.

## Evidence ledger

All local run roots have prefix `main_project/tests/.runs/ph-population-`.
Append the exact suffix below. These reports are local review artifacts.
Headless logs contain the harness-allowed Windows root certificate store
warning. Rendered runs used D3D12 Forward+ on Intel UHD Graphics 630.

| Course | Result | Root suffix |
| --- | --- | --- |
| Original ledge | Reproduced refusal | `headless-7fb34eee9ba64674bb7211859cad3252` |
| Original level | 16 passed | `headless-16927da5fde5494e9451fe449e7565eb` |
| Motor, occupancy, platform, protection and formula boundaries | 22 passed | `headless-a716ab714c74419d8308e6c24b07a29c` |
| Level, collision and force validation | 25 passed | `headless-d05bcb17791341d0806c708640e6d717` |
| Level after SAVE fixture split | 25 passed | `headless-3137c6636d2a40329d8aaf0bb86c6059` |
| Surviving ledge | 61 passed | `headless-2c5d4e22946045ad8ce531982d07388a` |
| Surviving ledge, rendered | 61 passed | `rendered-ec527ea1a7dd490da4b6d02592f9e814` |
| Living reader | 12 passed | `headless-5c202a0114da4d10a1c566212f17a509` |
| Lethal ledge | 61 passed | `headless-13cf23fd24f94a7495b485a295f74549` |
| Remains reader | 14 passed | `headless-0cd89c2b407a43fc93292ab8a7d6d532` |
| Slow-decay grounded SAVE | 33 passed | `headless-e28d7b66351a471e9341d3d43073441f` |
| Grounded impulse reader | 14 passed | `headless-ce88ff3f489044ddb5ba652944da3eac` |
| Flight control and second fall | 36 passed | `headless-70d8d6b13dc8473990a85509a97a6e07` |
| Flight control and second fall, rendered | 36 passed | `rendered-d28cf3b95a6d4672bf9241d99cce0bdb` |
| Mod rejection, omission, repair and lock | 16 passed | `headless-7820e5e288d84bf4a8683d27da8504c6` |
| Modded hit, interrupted landing and retry | 74 passed | `headless-83438a813c5e4395994fc997c37d3942` |
| Modded hit, interrupted landing and retry, rendered | 74 passed | `rendered-a781c46339f04d4d9ccb17e34e33090a` |

The stock ledge, lethal and settled reader observations predate the final
mod repairs. Their ordinary supported movement, stock coefficients,
successful CHAR handoff, settled snapshots with no live force, and loot
consumers are unchanged. The later segment bound computes the same 60 Hz
step at these speeds. The actor-keyed scheduler preserves membership and
order. Later checks specifically cover the new validation, grounded force
restore, flight control, effect reindexing, extra capsule, interruption and
modded settlement. These earlier observations are reused on that basis. The first 15-check
definition repair was extended to reject a flying body requiring water.
The rendered flight and modded runs exercise the final scheduling and
step sizing. There was no induced release failure after lethal retirement.
The lethal course covers actual successful release. The controlled busy
fault covers recovery before a nonlethal CHAR write.

Other owned roots below are intermediate checks and setup attempts. They
are excluded from the pass claims. They include invalid initial placement
and seed runs, a reader comparing session-local layout handles, an obstructed
flight start, an incorrect locomotion read from a dimensions-only projection,
diagnostic and recovery failures, short or capped force controls and the
stock attack wait that prompted the dedicated SAVE fixture.

- `headless-d9aba7d1b5d8485eb14d471264dd659d`
- `headless-51f592fa302141f482629ee3befb670f`
- `headless-648de7178b9144b6a523f510c637ba32`
- `headless-f5b1e6ef45054cb8800e452376dad711`
- `headless-6a9c3a9bca894e13ac5698587e2ea23a`
- `headless-6a2ce4cbd4b74945a91933949ad4c530`
- `headless-cd69f044456d42f6891fc28a2ab7f8b6`
- `headless-113fd8dab12041469c85c7a63ab0fefb`
- `headless-f7c21950a3384d65a7ef50792db5a0df`
- `headless-b0953829f4244bfab0a1ec2582ade683`
- `headless-626951526b88456aa89c7bef7e7cdfd8`
- `headless-5ddd026ec5434213920ac897d88c2499`
- `headless-859093560f284fdcb3b210215f4a6c5f`
- `headless-9985717bcd434df585744fb0b36f120d`
- `headless-eaf49df3c89841939cea5d0dc6efab3f`
- `headless-2663e3d86b524582a648797bc88cd773`
- `headless-1252afaf1e7441ff85e650785f98a156`
- `headless-14eb414a5645440481a2ddf38b4e292d`
- `headless-b9a3a110e10142fc91540d4dc552006a`

The 36 listed roots retain 5,342,686 logical bytes in reports, logs,
identities, receipts and verified input archives. Disposable storage and
caches were removed after child exit. No copied project, export or global
storage inventory was needed.

## Files and boundaries

Under `main_project/scripts/`, the change covers
`move/npc_kinematic_motor.gd`, `move/actor_placement.gd`,
`move/npc_falls.gd`, `move/native_persistence.gd`, `npc/movement.gd`,
`magic/timed_effects.gd`,
`data/enemy_archetypes.gd`, `combat/npc_native_links.gd`,
`session/session_lifecycle.gd`, `session/session_shell.gd`,
`av/combat_feedback.gd` and fixture routing in `startup/startup_shell.gd`.
The harness extends `main_project/tools/verify_ph_population.ps1`,
`tests/ph_population_cases.gd` and the new `tests/ph_enemy_fall_cases.gd`,
`tests/npc_fall_controls.gd` and `tests/ph_enemy_fall_mod.gd`.
Documentation covers the contracts linked above, IMP-020 and the
[PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

## Shortest human retest

Relaunch to load the scripts. On the upper ledge above the throne banners,
face west with a surviving skeleton between you and the drop, its feet
just inside the rim. Stand about 1.45 m away. Draw the Daedric dagger
and swing down. Watch it clear the rim, continue down as the push ends
and land on the lower floor. A survivor can pursue again. For a lethal
landing, look for one lootable body below. The automated fixture supplies
the controlled positions, HP and equipment. It does not add that spawn
or equipment to ordinary visits. No particular original save or ledge
was supplied.

Human feel, the reported 30+ HP loss and wider environmental
coverage remain open. Comprehensive qualification, broad regression and
performance sweeps, PH-25 and Windows debug/release exports are deferred,
awaiting explicit user instruction and authorization. No parent or milestone
acceptance changes.
