# Privateer's Hold • Rest and loiter encounters • 2026-12-15

The user requested DFU-style dungeon encounters during rest and loitering
with enemy alerts and mod support. This delivers the dry PH portion of
[IMP-049](../tasks/IMP-049.md) through the existing
[rest owner](../REST_ACTIVITY_CONTRACT.md#random-dungeon-encounters).
The [sight and proximity rule](PH-REST-SIGHT-2026-12-15.md) still gates
admission. Alert can outlast sight and permit an ambush during safe rest.

## Source and scope

Reviewed local Daggerfall Unity 1.1.1 (`daggerfall-unity-1.1.1-cve-2025`,
MIT). Paths below start at `Assets/Scripts/`. The game implements the
rules in GDScript and data. The classic installation and DFU stay read-only.

- `Game/Entities/PlayerEntity.cs` lines 296–302, 381–384, 479–492 and
  547–615 supply the alert clock, minute iteration, schedule and dungeon
  branch. `Game/Formulas/FormulaHelper.cs` line 1804 supplies the 1/36
  alert gate. DFU explicitly allows loitering. Each eligible minute is a
  separate chance, including across the wrap of a 144-minute cycle.
- `Game/EnemySenses.cs` line 531, `Game/EnemyDeath.cs` line 131,
  `Game/DaggerfallUI.cs` line 652 and
  `Game/UserInterfaceWindows/DaggerfallRestWindow.cs` lines 264, 348,
  403 and 793 explain sight, death, denial and the common rest window.
  As approved in NPC-011-D03/D04, this game keeps a clock for each
  contributing hostile in the visit. DFU has a shared flag. Death clears
  that enemy's contribution immediately. Exact age 480 minutes still
  qualifies. Passive menu checks neither set nor extend an alert.
- `Utility/RandomEncounters.cs` lines 88–115, 1334–1346 and 1471–1526
  supply the Human Stronghold level table and inclusive windows.
  The shipped type 2 table retains the original zero-based positions
  2 Rat, 4 Archer, 6 Giant Bat, 14 Archer and 17 Orc Shaman. Unavailable
  foes leave empty slots. RULE samples only available entries within
  the selected window. The repeated Archer retains its weight.
- `Game/Utility/FoeSpawner.cs` lines 47–79 and 119–228 and
  `Utility/GameObjectHelper.cs` line 1314 inform the directional search,
  wall setback, floor probe, flight lift and visibility exception while
  resting. MOVE checks the actual capsule, movement support, horizontal
  8–20 m band and occupancy. NPC-006/007 limit the visit to three living
  ambient enemies by default and one request at a time. A search gets
  48 directions. Exhaustion consumes the opportunity. Only activation
  interrupts, even if the new actor is over 12 m away. There is no
  indefinite pending spawner or separate 25.6 m pending-object veto.

## Owner boundaries

The existing rest segment supplies the time cursor. TIME delivers only
newly crossed minutes from committed sleep or loiter time, splitting at
the last eligible alert minute if necessary. No encounter runs for walking
or unrelated calendar skips. Each batch stops on its first selected foe.
The current WORLD visit supplies dungeon type. CHAR supplies player level.
RULE uses the bound NPC population stream. The [policy and patch example](../REST_ACTIVITY_CONTRACT.md#modding-encounters)
cover the thresholds, filters, placement and table. The complete production
composition validates hostile archetypes and dry ground or flight bodies.
Compositions without M2 content omit the bundled encounter block.

NPC uses the existing resident serial, placement, generation, gear and
activation path with its own scoped requester. The 42 authored assignments
remain intact. Unsettled work survives a technical retry only until
construction and relevance registration settle. The rest gate prevents
capture mid-request. A new activation interrupts before coincident hourly
recovery. Completed prior hours stay credited.

Native capture retains current residents, deaths, visit membership and
the contributing alert state. WORLD checks the layout and resolved table
on load. The living limit is derived from residents. A restored actor
publishes availability once with restoration origin. No historical chance
rolls, failed searches, replay notifications or calendar backlogs are saved.
RULE-003 starts a fresh random stream on load.

## Focused checks

Godot 4.7.2 stable ed1daf0bf on Windows, working tree over `740bd61`.
Each PH course uses isolated user storage, the real Explore Privateer's
Hold entry, classic sources, the DATA opening (13:30), fixed 32 zero
seed bytes and the regular rest window. The harness controls enemy poses,
advances time through TIME, and explicitly drives selected failure and
policy cases. It never fabricates the random resident or its activation.
This is deterministic integration evidence. It does not measure the
frequency in human play.

The maintained selector is `main_project/tools/verify_ph_rest.ps1`.
The writer automatically launches a cold reader against the same slot.

| Stage | Headless | Rendered | Observed result |
| --- | ---: | ---: | --- |
| `threat` | 60 | 63 | With denial alerts disabled, the real hostile's sight raised alert. Sight loss retained it and allowed rest beyond 12 m. Death removed it. |
| `encounter-writer` | 56 | 59 | Stock timed sleep interrupted at 14:40. A Rat arrived 13.20 m away as enemy-43. One prior hour credited, one activation, 17 population draws. Immediate save succeeded. |
| `encounter-reader` | 18 | 19 | Cold load restored identity, position, level, pools, capacity and alert. The foe entered combat simulation and presentation without fresh draws or activation. |
| `encounter-mod` | 60 | 63 | Installed Thief table and cap of one survived a loose 1/1 override. Quiet loiter spent zero draws. Denied rest triggered alert. Loiter interrupted after ten minutes with a Thief at 9.15 m. Technical retry after physics kept the same request. Defeat reopened capacity and clearing the last contributor cleared alert. |
| `encounter-edges` | 53 | 55 | Six two-direction failures left no actor, request or event. At zero odds 420 eligible minutes used 420 draws. Alert survived hour eight and then expired. With the alert prerequisite off, twelve hours gave 60 checks. Heal-only mode excluded loiter and a Giant Bat interrupted partial-hour recovery. |
| `encounter-invalid` | 3 | — | A missing hostile reference blocked publication. Correcting the package recovered the candidate. |

The initial immediate save exposed an actor missing from the relevance
roster before the first simulation tick. NPC now prepares that roster before
TIME releases rest. A second run exposed an invalid test expectation that
a past RNG count would carry across a load. The reader now verifies a fresh
stream, actor continuity and absence of any new draw separately.

The complete stock startup check first flagged missing test coverage for
the new `time.rest` reference projection. Adding the missing-catalog case
brought coverage to 16 declarations. The focused
`verify_setup_preparation.ps1 -Mode headless -Stage rest-projection`
passed 5 assertions for full and narrow acceptance and rejection parity.
`profile_launch.ps1 -Mode headless -Stage stock` then passed 11 assertions
with the existing 70 domains, 87 resources and 39,646 records. The change
adds fields to one existing policy. Inventory counts did not change.

The first rendered writer stopped at the initial R press. In the reproduced
background-window case a focus hold was active on startup and again at
entry. The noninteractive fixture now sends the ordinary focus-return
notification before the injected input. This changes no game focus policy.
The rendered writer showed “There are enemies nearby.” with eight hours
remaining. The final sight-only test and the rendered focus preparation
did not change the headless encounter course or runtime.

## Cost and boundaries

There is no per-frame encounter search. Sensing retires expired
contributions once on a changed minute. A denied action collects actual
blockers in an additional roster pass. A rest batch crosses at most ten
minutes, resolves eligible opportunities once and checks capacity from
the resident set. A new placement alone runs bounded geometry probes.
The full stock candidate spent 462 µs copying the rest validator's inputs,
27 µs validating and 95 µs releasing them. The new projection requests
archetype values. Other domains remain outside this read.

| Observation in PH | Headless | Rendered |
| --- | ---: | ---: |
| 20 unchanged successful queries at 12.01 m, previous delivery | 133.654 ms | 130.916 ms |
| Same 20 queries with encounters | 135.885 ms | 129.640 ms |
| Six quiet loiter segments | 194.224 ms | 195.377 ms |
| Six segments with deliberately blocked placement | 216.492 ms | 211.321 ms |
| Seven sleep segments, one recovered hour and a Rat | 241.035 ms | 255.089 ms |

These are individual controlled runs. The loiter pair used the same
course, with six failed requests and twelve blocked directions in the
second case. Durations include the normal rest, calendar and guard work.
They do not isolate worst-case search cost or establish a timing budget.
The tests cover the 42-resident PH visit and incremental activation.
Very dense modded populations and extreme placement budgets remain
unmeasured.

Human play frequency, additional dungeon tables and enemies, wilderness,
towns, swimming, ships, travel, quest spawners and wider IMP-049 integration
remain open. Full projection and gameplay regression suites, broad
performance and platform checks and Windows debug and release exports
are deferred awaiting explicit user instruction and authorization.
Parent task and milestone status are unchanged.

## Local evidence

Exact directories inside `main_project/tests/.runs/` follow in execution
order. Results, fixtures, logs, native inputs and reviewed images remain
local. The headless engine's certificate-store warning is unrelated to
the local content paths. Failed runs are included for diagnosis only.

```text
ph-rest-headless-6d809401a15a4dea94b8f631b2ad7b22  earlier rest mod
ph-rest-headless-f5f5abb9798847529127b909a6f8ab0e  initial threat
ph-rest-headless-6c9a1561a2934873a97d11f697d94c18  first mod
ph-rest-headless-4c8755f4602440b9811b769c979fdb58  initial stock encounter
ph-rest-headless-3b724c9d449449f2950ab2a9007f9054  failed immediate save
ph-rest-headless-2ea0165f2a5a45b1b63f34f96928ed00  writer passed, failed reader expectation
ph-rest-headless-f19897dd8c694069b7bd1550165ede26  missing enemy and recovery
ph-rest-headless-dcf2bf0cf97a4078b8decacc0b919e88  retry and cap
ph-rest-headless-9d568b1ceaae4e778bdb35f3f108e7f7  initial expiry
ph-rest-headless-8dd645fbe0764c5eaec7b64fc45f4eea  first cold pass
ph-rest-headless-76083afd3dc74915801c214fa316d738  edges
ph-rest-headless-637fa0238a474fdaad7939580ab6ce56  mod and last contributor
launch-audit-headless-c05b7f496e7446fc91d71b4f5948bb20  failed coverage guard
setup-preparation-headless-f3e068c6b97b414cafb3afd26640422f  rest projection
launch-audit-headless-7b26cf5001b54250a513cf92b09d3986  stock counts
ph-rest-headless-750ac552c97d4792be2b9b7689b4cafb  stock writer and cold reader
ph-rest-headless-8545b3cd23c94ca8a1e1368dcfcd36d2  sight and threat
ph-rest-rendered-bdc866d252344269b30bd0915fe28ab1  failed R input
ph-rest-rendered-e7a0e14fa6d24482a3f340b89c2f5cbc  stock writer and cold reader
ph-rest-rendered-12be149823154be4bdd03bdff5449bdb  mod and last contributor
ph-rest-rendered-f007ef47233a486ab9a1be9f474485cd  edges
ph-rest-rendered-631af1e8b0b14fd0ad943648d4d6ddea  sight and threat
```

After process exit, the stock launch tool compacted its own passing run.
Cleanup removed 42 more verified cache files (68,490,120 bytes) from the
failed launch and rendered runs. The 22 named roots retain 361 files
(11,899,764 logical bytes). Hashes of all retained evidence matched.
