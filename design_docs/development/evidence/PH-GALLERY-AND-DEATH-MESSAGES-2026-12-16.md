# Privateer's Hold gallery and death messages

2026-12-16 on Windows, Godot 4.7.2.stable.official.ed1daf0bf. Focused
follow-up on `337737a` plus the working changes. This resolves the location
question in the [earlier tests](PH-ENEMY-FALLS-2026-12-16.md#modded-airborne-saves-and-running).
No balance, enemy AI, movement, loot, or save format change.

## Two drops beside the throne

The user's four screenshots show 45/45 and 6/45 health, 99/100 fatigue
in both, a westward approach between torches, the staircase on the left
above, and a pillar beside the stairs below. The earlier fixture started
**above** the throne platform. It measured a different drop. The rendered
gallery test reproduced the same landmarks and loss. The test starts
closer to a torch, so its camera framing differs. No user screenshots or
personal saves were copied into the project.

| Route | Start and landing floor y | Measured drop | Landings | HP |
| --- | --- | ---: | ---: | --- |
| Earlier upper ledge onto platform | 32.0 → 25.6 m | 6.407 m | 1 | 45 → 38 |
| Walk off platform beside stairs | 25.6 → 12.8 m | 12.805615 m | 1 | 45 → 6 |
| Skeleton pushed from same spot | 25.6 → 12.8 m | 12.804407 m | 1 | 50 → 11 |
| Back over edge, secure grip, release with Crouch | 24.36 m feet at release → 12.8 m floor | 11.556698 m | 1 | 45 → 13 |

All new courses use the collision geometry of `placement-00001/record-00174`
at z −15. The marker aligns the player or skeleton at x 38.95 and leaves
clearance for the fractional-height surface probe. The player walks west or
backs west under game input. For the skeleton the player stands 1.45 m away
and uses the ordinary dagger attack. The separate hit costs 16 of 66 HP
before the 39 HP landing. Performed contact and the air policy give
`floor(5 × max(0, distance − 5))`. The apparent discrepancy follows from
the second drop being twice as high. Rappel positioning protects the
descent into grip. An earlier release can leave more distance. The test
does not establish the exact release moment of the user's earlier attempt.

## Visible enemy deaths

Per the user revision of [COMBAT-020-D11](../../design/GAMEPLAY_DECISIONS.md),
new or unset profiles start with **Enemy death messages** off. Existing
`combat/death_text` values survive. The user's saved value was true and
was left intact. Only an enabled, visible, unobstructed, finalized death
gets one alert. The camera check is made once, which can suppress a
particular kill. The player's original bat visibility is unknown. This
path existed before the fall change. The separate manual recovery window
still reports whether remains are ready.

In the pinned MIT-licensed DFU 1.1.1 reference,
[EnemyDeath.CompleteDeath](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/EnemyDeath.cs)
uses `thingJustDied` from
`Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`,
the localized enemy name and the DisableEnemyDeathAlert preference.
We adopted the wording using our existing typed text catalog and disclosed
public name. We retain this project's visibility and finalization rules.
No DFU code, art or new library was imported.

The [corpse contract](../CORPSE_PREPARATION_CONTRACT.md) covers the two
replaceable rows and the existing HUD route. The skeleton showed
“Skeletal Warrior just died.” using the stock text with messages enabled.
A loose archetype patch and CSV override yielded “Defeated Ash {Guardian}!”
on the rendered HUD. After 30 further synchronizations the message count
remained one. The enabled checks use the stock toggle, verify disk
persistence, a failed save with the live choice retained, and invalid
type rejection. The silent bat case verifies finalized remains with a
fresh default. The controlled marker, HP and suppression of pursuit keep
the first contact reproducible. The normal game handles death and custody.

An added skeleton archetype with no public name showed “An enemy just
died.” without an internal ID. The saved opt-in returned in a fresh
process on the stock Settings control.

## First-hit hitch

In one fresh rendered bat kill the player combat phase cost 27.802 ms.
A separate first remains visual synchronization, including its HUD check,
took 1.534 ms. The costly combat interval can exceed a 60 Hz frame even
without the notice. Deferred corpse preparation and the HUD have distinct
lifetimes. The whole time between the defeat and ready signals includes
other simulation work and cannot be charged to corpse preparation.

The first classic blood effect decoded frame zero twice, first to get
metadata and again to populate the animation. [Combat feedback](../../../main_project/scripts/av/combat_feedback.gd)
now uses the first read as the first image. The other frames still load
in order with the existing error checks, preference and session cache.
There is no new preloading, background work or change to media mods.
The observer in [the test](../../../main_project/tests/ph_death_notice.gd)
delegates image reads to the real provider and times one lethal swing in
a focused session. The test drives first visual synchronization explicitly
to separate it from the combat update. Each row is one sample on this host.

| Bat course | Frame reads, archive 380 record 0 | Image reads total | Player combat | First visual sync |
| --- | --- | ---: | ---: | ---: |
| Headless before | 0, 0, 1, 2, 3, 4 | 3.994 ms | 19.744 ms | 1.503 ms |
| Headless after | 0, 1, 2, 3, 4 | 3.597 ms | 19.335 ms | 0.556 ms |
| Rendered before | No frame observer yet | — | 27.802 ms | 1.534 ms |
| Rendered after | 0, 1, 2, 3, 4 | 3.597 ms | 26.039 ms | 0.895 ms |

The initial rendered run predates instrumentation. Both baselines showed
the old text. Both follow-ups used the new default off. All created one
ready visual with one corpse decode, including after 30 refreshes.
Only the removal of the duplicate decode is established. The single samples
do not establish a frame-time improvement or eliminate the larger hitch.
The original player's frame trace is unavailable.

## Focused verification

Use `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus fall-gallery-player`
and substitute the selectors and modes below. For `fall-reader` pass
`-SourceRun main_project/tests/.runs/ph-population-headless-5e07a0f4d34f4ea89207658b80a89ade`
or an equivalent `fall-death` writer. IDs below follow the prefix
`main_project/tests/.runs/ph-population-`. Each root includes its build,
fixture and configuration identities.

| Selector | Purpose | Assertions | Run ID |
| --- | --- | --- | --- |
| `fall-player` | Geometry probe | 15 passed | `headless-6a52390aaf574c958f6ad505b96fa717` |
| `fall-gallery-player` | Arrival rejected | Excluded | `headless-96acbc1619604836852a00c154eae164` |
| `fall-gallery-player` | Arrival rejected | Excluded | `headless-d806dcb1fb664832a86e0c0da7d7a51e` |
| `fall-gallery-player` | Walk | 15 passed | `headless-ffe75fa3ce094a568368f75ba30f3fb3` |
| `fall-rappel` | Rappel | 17 passed | `headless-2d9180d4307b48248263dfaeea87bbaa` |
| `fall-gallery` | Route probe too short | Excluded | `headless-ec40040ce56a41c3bc4c6584279edac4` |
| `fall-gallery` | Skeleton | 85 passed | `headless-6505ea76f692416fb656aa228f5dca18` |
| `fall-death-bat` | Before, bat | 13 passed | `rendered-edc142ad10d94f679d4cfbc2d4443a69` |
| `fall-death-bat` | Before, bat | 13 passed | `headless-fbcda5a9f1994060b4a00bcd400923a4` |
| `fall-gallery-player` | Walk and captures | 17 passed | `rendered-9ced4b37d48348cf901fe035c63265a8` |
| `fall-death` | Named | 19 passed | `headless-5e07a0f4d34f4ea89207658b80a89ade` |
| `fall-death-bat` | Default off | 16 passed | `headless-996810eab8cf4a2f83a1f5e56de24fc5` |
| `fall-reader` | Incomplete reader | Excluded | `headless-13c795a58efd4a2ea9f6169cb844aae3` |
| `fall-death-mod` | Modded | 20 passed | `rendered-793ba11ec63043dea800b17b59684745` |
| `fall-reader` | Fresh settings | 7 passed | `headless-7cd8821551fd400c9ac6ba297382a02d` |
| `fall-level` | Level control | 25 passed | `headless-5d7f72fc16ec461c8b5f37fc978fab1a` |
| `fall-death-bat` | Default off | 16 passed | `rendered-3596265a796d4895a25a5cbe3022c547` |
| `fall-death-unknown` | Invalid test override | Excluded | `headless-5ad956162ade4b3399c7641c52d1d331` |
| `fall-death-unknown` | Unnamed | 19 passed | `headless-1991512050544b09bdf4aad02f89ef13` |

The first two gallery arrivals lacked contact clearance. The third used
a 0.075 m higher player marker, settled before the walk and verified actual
support. The skeleton's first voluntary probe did not extend beyond the
edge. The 1 m probe now checks refusal before the attack. The initial
reader passed two checks but fell below the harness minimum. The final
reader also enters gameplay and opens Settings. The first unknown-name
fixture replaced a whole catalog and failed reference validation. It now
adds one archetype instead. Excluded runs count for no passing evidence.
The later fixture edits leave the tested gallery positions, damage rule
and alert behavior intact. The level control separately checks its longer
approach. The original inspection of nearby floors was diagnostic only.

`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
first found only the two new recovery rows, 57 → 59, in
`launch-audit-headless-45598f2397cb4a4baffdd5fdbbe4b186`. After reconciling the
reviewed inventory, `launch-audit-headless-558521fa6a9842a3a7f6d35683ceb0e1`
passed 11 checks on 70 domains, 88 resources and 39,743 records.

All 19 PH runs and both stock runs were compacted after exit. Reports,
captures and verified recoverable inputs remain under
`main_project/tests/.runs/` (221 files, 16,358,628 logical bytes).
The headless engine logged the known Windows certificate-store warning.
No network functionality was needed. Broader corpse/PH regression,
performance and platform sweeps and Windows debug/release export checks
remain deferred pending explicit user authorization. No milestone
or acceptance status changed.
