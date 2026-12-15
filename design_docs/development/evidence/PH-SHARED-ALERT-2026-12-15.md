# Privateer's Hold • Shared player alert and ambient population • 2026-12-15

The user approved the shared DFU alert and removal of the default
living cap while retaining bounded placement. This amends
[earlier PH encounters](PH-REST-ENCOUNTERS-2026-12-15.md) under
[NPC-011](../../design/systems/NPC/NPC-011.md) and
[NPC-007](../../design/systems/NPC/NPC-007.md). See the
[policy and patch example](../REST_ACTIVITY_CONTRACT.md#modding-encounters).

## Source and decisions

Read-only DFU 1.1.1 (`daggerfall-unity-1.1.1-cve-2025`, MIT), under
`Assets/Scripts/`. These are source observations. No original engine
comparison or DFU runtime measurement is claimed.

- `Game/Entities/PlayerEntity.cs` lines 131–132, 297–302 and 381–384
  hold one player flag and game-minute timestamp. Decay is strictly
  after eight hours. `Game/EnemySenses.cs` lines 531–535 and
  `Game/DaggerfallUI.cs` lines 652–655 refresh on sight of the player
  as target or an actual nearby-enemy denial. `Game/EnemyDeath.cs`
  lines 131–136 check the victim's current target when clearing alert.
  A surviving observer may raise it again. A separate proximity rule
  still controls whether the player can begin resting.
- `PlayerEntity.cs` lines 482–492 and 605–611 end the batch on one
  successful request for one foe. `Utility/GameObjectHelper.cs` lines
  1243–1248 limit the quantity in one creation call. The dungeon path
  does not test a limit on the accumulated living population.
  `Game/Utility/FoeSpawner.cs` lines 53–79 describe pending placement.
  The project retains a finite search by explicit request.
- The stock `time.rest` policy now selects `alert_mode: shared`
  and `living_limit: 0`. An explicit positive cap counts only living
  ambient residents in this visit. Uncapped opportunities skip the
  population scan at both selection and activation. The independent
  placement budget remains 48 candidates per request, configurable
  from 1 to 256. Existing chance, level selection, distance, clearance,
  hour settlement and one-request scheduling are unchanged.

## State and persistence

NPC stores a single start minute and duration for the player. TIME uses
the resulting deadline when splitting a batch near expiry. A later
refresh replaces the clock. Simultaneous modded profiles take the longest
duration for that game minute to avoid dependence on iteration order.
Repeated sight at the same duration and minute leaves it untouched.
Confirmed death reads the target before NPC removes the actor's target
binding. Death of a non-targeting foe, geometry retirement or banishment
does not clear this timer. Expiry, qualifying death and session retirement
release it. There is no actor history in shared mode.

The optional `contributors` mode keeps the pre-amendment timer per
visit and actor. A complete old encounter block without the mode retains
that interpretation. Patches inherit the resolved mode. Native validation
uses the locked content before rest binds. An active shared clock must
have a valid minute and duration from a captured sensing policy. The
reader preserves the original deadline without refreshing it. An active
contributor map cannot be loaded as a shared timer. No migration of
older or incompatible content generations was added.

## Focused Privateer's Hold verification

Godot 4.7.2 stable ed1daf0bf, Windows, working tree over `60effe3`.
Each `verify_ph_rest.ps1` stage uses isolated storage, ordinary Explore
Privateer's Hold entry, stock R input, the DATA opening clock, fixed
32 zero bytes and the existing production owners. The harness controls
poses, passes elapsed time to TIME and uses controlled damage through
CHAR. The writer and reader run in separate processes.

| Stage | Headless | Rendered | Observations |
| --- | ---: | ---: | --- |
| `threat` | 61 | — | Sight alone set the player alert, including a second visit lookup. Sight loss preserved it. A targeting death cleared it. Admission still respected the 12 m boundary. |
| `encounter-uncapped` | 70 | 72 | A package made every minute eligible and a loose patch set odds to 1/1. Four real interruptions added four distinct living foes to the 42 authored residents. A 73-minute sensing override applied both at denial and on sight. An unrelated death retained the deadline. Two real observers acquired the player, one died, the shared timer cleared, and renewed sight by the other set it again. |
| `encounter-writer` | 69 | 72 | Stock Rat at 13.20 m after 70 game minutes, one full hour credited and 17 population draws. Immediate save succeeded. Mismatched mode, negative minute and unsupported duration rejected. |
| `encounter-reader` | 18 | 19 | Same deadline, shared alert with no contributor IDs and same resident, pools, pose and timestamp. No reactivation or encounter draws. |
| `encounter-mod` | 62 | 65 | A package selected contributor mode and a cap of one. A loose odds patch preserved both. A full cap suppressed draws, death reopened capacity and losing one contributor preserved the other. |
| `encounter-edges` | 55 | 57 | Two directions per blocked request across six batches. No leaked actor or work. Shared alert lasted through minute 480 and expired after it. Heal-until, loiter and timed sleep retained the previous scheduling and interruption checks. |
| `encounter-invalid` | 4 | — | Missing enemy and unknown alert mode each prevented publication even with a loose odds override. Correcting the package recovered publication. |

The four-encounter stage moved already spawned actors beyond the ordinary
proximity and sight vetoes between attempts. Their identities and bodies
remained live. Positions at activation were 9.15, 13.20, 14.67 and 11.38 m
from the player. These controlled escapes and accelerated rolls isolate
the living limit. They do not estimate frequency under stock play.
The previous independent-contributor sensing and corpse fixtures now
patch their intended mode explicitly. Both passed Godot `--check-only`.
Their full courses were not run. The preceding PH checks used the same
production scripts and data. Later fixture edits added separate stages or
changed only the custom timer and invalid-mode cases. The first 68-check
headless four-foe run used the stock duration and is excluded from the
624 checks above.

## Cost and limits

This change affects repeated sight, denial, eligibility and activation.
The old three-foe cap scanned residents even for a permitted stock
opportunity. The new zero setting short-circuits before that scan.
Positive limits retain the original checks and current living identities.
The new player clock is constant size regardless of observer count.
Increasing live population still increases ordinary NPC, placement,
combat and presentation work.

| Controlled operation | Earlier headless / rendered | Current headless / rendered |
| --- | --- | --- |
| Six quiet loiter segments | 194.224 / 195.377 ms | 234.101 / 197.106 ms |
| Six blocked placement segments | 216.492 / 211.321 ms | 231.667 / 215.008 ms |
| Stock interruption after seven segments | 241.035 / 255.089 ms | 231.735 / 237.375 ms |
| Forced loiter with 42 existing actors | — | 50.488 / 51.787 ms |
| Forced loiter with 45 existing actors | — | 33.222 / 34.186 ms |

Earlier observations are from the linked PH encounter report. Twenty
successful proximity queries at 12.01 m took 148.200 ms headless versus
135.885 ms earlier. The passive eligibility path is unchanged and
neither polls the shared timer nor performs a cap scan. The quiet
headless sample was slower, but the rendered counterpart stayed close.
The forced first and fourth requests used different numbers of candidate
draws. Single samples include guard and TIME work and cannot establish
a speedup or a sustained regression. Larger populations are unmeasured.

`profile_launch.ps1 -Mode headless -Stage stock` passed 11 checks with
70 domains, 87 resources and 39,646 records. Only values and fields
changed in the shipped rest record. The validator copied inputs in
472 µs, validated in 26 µs and released them in 101 µs. The headless
certificate-store warning did not affect local data or gameplay checks.
Broader sensing, death and gameplay regression courses, stress and
platform checks and Windows debug and release exports remain deferred
awaiting explicit user instruction and authorization. Human frequency
checks, other dungeons and broader encounter contexts remain open.
Parent readiness is unchanged.

## Local evidence

Exact directories under `main_project/tests/.runs/` in execution order.

```text
ph-rest-headless-956d361242ba47c7927c163f9725e672  sight / targeting death
ph-rest-headless-1cd43e7556be48dc941f7be1ed16090a  four foes before changing fixture duration
ph-rest-headless-367c8b43d7504cf18f445ea58d45f0ad  stock save and cold reader
ph-rest-headless-38ec5b6ca3dd4a11a790e52ebea71bcb  contributors and cap
ph-rest-headless-048b98363bd742de83d6544507c85972  expiry and bounded search
ph-rest-headless-6620b85b4da84d6fa0a47846f5a02716  four foes and mod timer
ph-rest-headless-27b6a97010a94a0c8a667dfcf90ec1dc  invalid and corrected package
ph-rest-rendered-00f005422730474ebdeb7ac74a16ff89  four foes and mod timer
ph-rest-rendered-04d4ae3ab23447378c0a66f9741d549c  stock save and cold reader
ph-rest-rendered-bef34851869146ed9511a95dc6bd9402  contributors and cap
ph-rest-rendered-054d7e7fd8914d7baa084fa33b661535  expiry and bounded search
ph-alert-parse-3b4c848bad43445c93664083ba8d7b72  two fixture parse checks
launch-audit-headless-5953458137d3464fa44c8065a2a20bad  stock launch audit
```

The passing stock audit compacted its own disposable inputs. After process
exit, cleanup removed 32 reproducible shader caches (3,884,224 bytes)
from the four rendered roots. All 215 retained files across these 13 roots
matched their pre-cleanup hashes (9,292,930 logical bytes).
