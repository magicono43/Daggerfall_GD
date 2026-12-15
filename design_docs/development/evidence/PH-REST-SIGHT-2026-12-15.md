# PH rest after losing sight, 2026-12-15

The user authorized the DFU rest rule and mod controls following the
[initial inspection](PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md).
[CORE-019-D10](../../design/systems/CORE/CORE-019.md) supersedes the earlier
occlusion rule for rest. See the [policy and mod example](../REST_ACTIVITY_CONTRACT.md#changing-the-rest-rule)
and [NPC band contract](../NPC_RELEVANCE_CONTRACT.md#policy-and-mod-publication).
The scope is the current Privateer's Hold resident population.

## Basis and ownership

Read-only DFU 1.1.1 CVE-2025 tree, MIT, paths relative to `Assets/Scripts`.
These are source observations. No source data, audio or Unity components
were copied or modified.

- `Game/GameManager.cs:684`, `AreEnemiesNearby(true)`, checks active hostile
  enemies outside the player ally team. A player target in sight bypasses the
  rest distance and classic spawn tests. Otherwise, distance greater than 12
  is skipped and `WouldBeSpawnedInClassic` must be true. At 12 exactly, a
  qualifying enemy still blocks.
- `Game/DaggerfallUI.cs:652` and `Game/UserInterfaceWindows/DaggerfallRestWindow.cs:403` request the resting version on entry and during rest.
- `Game/EnemySenses.cs:225,258–310` uses classic updates, the strict
  1094-unit cap and indexed horizontal and relative vertical thresholds
  with different entry and retention limits. `Utility/RDBLayout.cs:1353,1413,1485`
  supplies the source index. The seven existing bands already use the
  0.025 m scale, including the 27.35 m cap. The rest radius is 12 native metres.
- DFU also tests active foe spawners strictly inside 25.6 m. This project
  currently has no live equivalent. Source markers alone cannot stand in
  for active eligible spawners. Wider encounter handling remains open.

TIME reuses the rule at admission and before further calendar advancement.
NPC checks current activation, life, hostility, protection, alliance, target
and accepted current visual observation. A current categorical invisibility
barrier, a changed facing or a closed line of sight can invalidate the sample.
Rest makes no perception rolls. Near enemies use the current MOVE displacement
and NPC's entry/retention fact. The band remains sampled on the existing
staggered clock. An on-demand position check can reflect a moved actor before
the next sample, without advancing that clock or writing a new latch.

The Archer previously ran continuously without a band. The optional
`npc.relevance` field `full_updates` keeps continuous AI and associates the
same marker data used by the other residents. It adds a band calculation per
due Archer on the existing 62.5 ms cadence and no far visibility probes.
Each rest check still visits the current roster. Only qualifying recent sight
needs a fresh visibility check. No second resident directory or decision
history is retained. NPC releases band membership on exit or removal.
Native saves use current relevance membership and resolved policy identity.
Older content fingerprints may be incompatible. There is no new save format
or migration, and active rest capture remains outside this change.

Default rest previously used 6 m proximity, 24 m awareness and any continuing
pursuit. A complete legacy safety override is still accepted. Modded unbound
and always-active NPCs qualify for proximity without indexed filtering.
Unfinished combat, recovery, required guards, ordinary pursuit and the separate
exhaustion rule are preserved.

## Focused checks

Godot 4.7.2 stable Windows, base `bad7cf4` plus these edits, ordinary Explore
Privateer's Hold, disposable per-run storage, fixed zero seed and DATA opening
clock. Rest runs include `source-identity.json`, fixture, engine and result
files. The headless runner permits its pre-existing Windows certificate-store
diagnostic. Rendered runs used D3D12 Forward+.

| Script under `main_project/tools` | Headless checks passed | Rendered checks passed |
| --- | ---: | ---: |
| `verify_ph_rest.ps1 -Stage threat` | 56 | 59 |
| `verify_ph_rest.ps1 -Stage mod` | 41 | 44 |
| `verify_ph_rest.ps1 -Stage threat-writer` | 27 | 30 |
| Its independent `reader` process | 30 | 34 |
| `verify_ph_population.ps1 -Focus strafe` | 306 | 306 |

- Stock opening had 42 residents. The original 29-check course passed before
  edits but missed pursuit beyond the cutoff. A pre-change reproducer showed
  all modes blocked at 12.01 m. Its first sight assertion had not refreshed
  the observation after moving the enemy. The corrected fixture takes a new
  perception sample down a clear 13 m lane before checking targeting.
- With real PH geometry and controlled enemy positioning, enemy-20 targeted
  the player in that lane. It blocked. The obstructed 18.94 m placement and
  facing away at 13 m both permitted rest. At 11.99 and 12 m it still
  blocked. At 12.01 m it permitted all three modes with pursuit still active.
  The retained 5 m vertical offset counted and a 10 m offset did not. Entering
  the radius interrupted rest with no further calendar credit. No query
  consumed a random draw, changed band membership or aged pursuit. Verified
  inactivity, death, priority and independent exhaustion. The rendered
  interruption capture shows only the generic nearby enemies message.
- The package supplied 9 m. A loose patch changed only the radius and won
  attribution. The Archer blocked at 8.5 m and allowed at 8.51 m. Checked
  both switches, invalid fields, nonfinite and out-of-range inputs and a
  complete legacy override. Headless mod results predate added writer and
  threat assertions. Verified identical runtime and content inputs for the
  rendered mod run. Only the fixture and selector changed, outside that stage.
- The first writer found an empty band at the landing. This was a fixture
  failure. The focused selector now makes the scheduler enter the Archer
  band before restoring the actual pose and saving. Stopped and completed
  rest generations preserve the binding and membership through a fresh
  process. The reader checks retained height before any simulation update,
  no resumed rest or duplicate benefit and a fresh ordinary rest hour.
- Twenty full TIME queries at 12.01 m took 118.034 ms in the pre-change
  reproducer, 133.654 ms headless and 130.916 ms rendered after the change.
  The earlier denial skipped recovery inspection. The new allowed result
  includes it and checks current visibility. These are different outcomes,
  so the difference cannot isolate the new check. No extrapolation to
  larger rosters or target frame rates.
- The Archer still fired at ticks 54, 234 and 414 while the player was
  moving. Its supply fell from 12 to 9. Against the
  [previous strafe runs](PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md),
  cumulative sensing time over the same 32 opening updates changed from
  92.116 to 93.063 ms headless and 102.951 to 95.385 ms rendered. Total
  opening update time changed from 233.034 to 233.251 ms headless and
  267.802 to 245.746 ms rendered. This small comparison does not establish
  a speedup or a consistent regression. The rendered maximum update rose
  from 21.509 to 23.378 ms, headless fell from 22.881 to 22.472 ms.
  The fixture attributes cumulative sensing cost but cannot isolate one peak.

Shipped policy values changed within the same DATA resources and record counts.
No new dependency or content domain. Comprehensive integration, stress, platform
qualification and Windows debug/release exports remain deferred pending
explicit user authorization. No parent IMP or milestone status changes.

## Run evidence

Current task roots under `main_project/tests/.runs/`, in execution order.
The two failed development runs are diagnostic only. Direct population
compaction retained its reports and archived inputs. After process exit,
scoped cleanup removed 24 reproducible shader cache files (2,913,168 bytes).
All 213 remaining files verified unchanged by SHA-256, 10,124,887 logical
bytes including logs, screenshots, retained generations and inputs. No global
inventory or cleanup.

```text
ph-rest-headless-f8f356b019fd45019b6052146197a4ac  baseline
ph-rest-headless-832ec81e24a94fcb85f535c68f0f72a0  pre-change reproducer, failed
ph-rest-headless-120597427a8949cca46112bc9659a74a  initial correction
ph-rest-headless-be9c7c252f0346eba21f0e24335d48d4  expanded checks
ph-rest-headless-61d1eef64775409f81a1feab6d3a5659  mod
ph-rest-headless-e9af31ad9fa641dbab1fc67f38acf87a  empty band fixture, failed
ph-rest-headless-b2cb023e349e4e25a54ccec842b10b9e  writer and reader
ph-rest-headless-54a308b9f9da41be8c19d6a224f00b92  threat
ph-rest-rendered-ee55445d444f43278d46f5a63e6fe50d  threat
ph-rest-rendered-c8d361831bba4038be119ea6da43122c  mod
ph-rest-rendered-8d82fcceeed54cb094ffdfecf09e1cac  writer and reader
ph-population-headless-2c93308cc73241b7988ed72ff1118d36  strafe
ph-population-rendered-46ccc34a45e74913bce5735f5e03b39d  strafe
```
