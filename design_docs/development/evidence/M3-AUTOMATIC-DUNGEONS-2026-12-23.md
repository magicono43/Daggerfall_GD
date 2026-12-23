# Streaming classic dungeons

User follow-up on 2026-12-23 after [the exterior work](M3-AUTOMATIC-LOCATIONS-2026-12-23.md).
Base revision `19c0750`. Extend the normal interaction, visit and native restore
owners across classic dungeon locations before advancing M3.

## Cost plan

Index the current geographic area and physical entry plane using the existing
street worker. Retain only the published bindings and small immutable layout
projections. Build the selected RDB grid under the current gated transfer.
Generating the entire atlas at publication would retain thousands of unused
dungeons and multiply validation and decoding costs. Building only the entrance
block would expose unprepared collision and owner state. Compare a small
and larger real grid, counting placements, required bindings, first preparation
and repeated reads. Keep idle aiming local to the registered surface. Check
the existing PH transfer against a fresh stock probe. Preserve the active
source through staging, discard uncommitted work on failure and expire
departed transient state through its owners on a successful visit change.
Retain actual player property, location knowledge and scoped map data for
their approved lifetimes. No traversal history or permanent receipt set.

## Route and ownership

This is a follow-up to the [location assignment](../handoffs/M3-PLAYABLE-WORLD-LOCATIONS-PROMPT.md)
and [M3 plan](../M3_WORLD_LOCATIONS_AND_TRAVEL.md). No change to prior
acceptance, M3 status or travel authorization. Changed owners include
[DATA](../tasks/IMP-010.md), [LOC](../tasks/IMP-013.md),
[dungeon assembly](../tasks/IMP-061.md), [mechanisms](../tasks/IMP-042.md),
[WORLD](../tasks/IMP-025.md) and [native continuation](../tasks/IMP-023.md).

1. The existing exterior window locates the current RMB by world pixel
   and block. Only a registered entry triangle can accept an interaction.
   MOVE checks the current ray, session, physical occurrence, revision and
   distance again before WORLD accepts it. There is no every-frame dungeon
   search or per-site scene. Walking by a registered portal needs the
   starting block's binding, without building the dungeon.
2. [The route index](../../../main_project/scripts/data/dungeon_index.gd)
   joins the actual exterior gate to the location and its MAPDITEM layout.
   The original terrain frame and dungeon identity are distinct. Two
   exterior doors can share one interior exit. The selected entrance
   survives saving, unloading, returning outdoors and cold restore.
   Explicit routes take priority. The original Privateer's Hold opening
   and authored visit continue to use their existing rules.
3. [The layout provider](../../../main_project/scripts/data/classic_dungeon_layout.gd)
   prepares signed 2048-unit RDB placements, input guards, start and
   return markers, water and area information, palette, door relations,
   actor sources and treasure from the winning definitions. Existing
   authored fields win. Each block occurrence keeps its own record keys.
   A required asset, changed guard or ambiguous required start can still
   stop the destination before publication. The same original RMB name or
   DFU alternate is used by both sides of the crossing.
4. LOC builds the complete selected grid and geometry in the covered
   transition. MOVE projects the source marker to nearby support and
   tests the capsule. The position on a dry floor is the capsule centre.
   The original exterior face supplies the return direction. World
   translation applies only at the physical boundary. Registration,
   invalidation and input release use the existing arrival operation.
   See [the owner contract](../../../main_project/scripts/world/ARRIVALS.md).
5. The departing visit stays dormant until the next successful dungeon
   entry. WORLD and ITEM use those current facts for the pending reset,
   disposition of contents and retention of actual property. Drop
   retention and unfinished random choices are scoped to the original
   dungeon. A new site cannot inherit those drops. Failure preserves the
   prior assignment and control gates. Opening the map, loading a building
   or reloading the outdoor save cannot start a new dungeon visit.
   [SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits)
   validates the effective definitions, original entrance, door state,
   source mechanisms, encounters, piles and map context. The session
   releases staging, interaction targets and colliders when their
   assignment ends. No new completed-operation log is stored.

## Original inputs and differences

Source trace uses the supplied DFU 1.1.1 tree in
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts`.
The [DFU license](../../../main_project/content/layouts/DFU_LICENSE.txt)
covers the MIT reference and adapted encounter tables. Bethesda's external
MAPS.BSA, BLOCKS.BSA, ARCH3D.BSA, textures and sounds remain read-only.
The project supplies definitions and runtime interpretation without
redistributing the classic assets. No dependency was added.

- `Game/PlayerActivate.cs` and `Game/PlayerEnterExit.cs` dispatch the
  dungeon transition. Ordinary arrival uses Start (199/10) and faces
  away from the nearest exit. The special new-game marker 199/8 stays
  separate. `Internal/DaggerfallStaticDoors.cs` supplies the transformed
  face normal. Model and texture roles are verified against source
  geometry at assembly. Other eligible exit planes return to the same
  selected gate.
- `API/MapsFile.ReadMapDItem` and `Internal/DaggerfallDungeon.cs` use the
  signed X,Z grid. Godot uses 0.025 metres per classic unit and reverses
  source Z. The Orsinium correction requires original exterior 50014,
  dungeon 50015, 16 placements, the two matching block codes at (-1,-1)
  and an empty destination. Occurrence 13 retains its original cell and
  uses (-1,-2) for placement. `Utility/RDBLayout.cs` omits model 70300
  outside the starting block. Its unlinked original source record
  remains available. Authored models and required links still bind.
- Door overlap selection follows DFU's 1.4 metre proximity rule for
  original action leaves. Suppression cannot remove a required link,
  action or owner binding. An extra correction leaves an unused door
  solid at the open edge of a stock border block lacking a neighbouring
  cell. Independent rooms on the other sides of that reusable block
  otherwise include doors opening into empty space. An explicit
  assembly disables that inference. This does not prove reachability
  of every room, enemy or treasure marker.
- `Internal/DaggerfallBillboard.cs` supplies the marker water and castle
  information. The local palette generator follows the classic table
  selection in `DungeonTextureTables` and the effective climate. It
  leaves the session RNG alone. Existing material, flat, light and
  environment owners still decide presentation.
- `Utility/RDBLayout.cs`, `Utility/RandomEncounters.cs` and
  `DaggerfallUnityEnums.MobileTypes` supply enemy 199/15 and 199/16
  interpretation and encounter slots. 199/19 uses the existing ordinary
  player-level treasure profile. WORLD uses the site's original ID with
  the active classic or alternate selection policy. The 19 type mappings
  reuse the human stronghold definition and add 18 profiles. The current
  stock provider supports 19 fixed mobile IDs. A missing random species
  uses the nearest supported slot of that table, earlier slot first.
  Original names are preserved in provenance. Unmapped fixed markers
  and unsupported underwater random placements are recorded as excluded.
  These differences limit encounter fidelity.
- [Source controls](../../../main_project/scripts/data/classic_dungeon_actions.gd)
  use complete guarded paths. `Internal/DaggerfallAction.cs` and
  `Utility/RDBLayout.cs` establish activation order, directional distances
  and duration. Direct activation includes the direct part of multi-trigger
  models. A complete path can link source translations and rotations,
  or a direct activator can operate linked ordinary door commands.
  Nonrectangular controls use the original bounded triangle queries.
  Preserve travel and endpoints, extending duration when necessary for
  MOVE's 2 m/s, π radians/s and 6.4 m/s corner limits. Door swings,
  occupancy and locking still use the active LOC policy.
  Unknown action bytes stay non-executing with original provenance.
  Exceptional axes, incomplete paths, unsupported walk/attack triggers,
  flat scripts, teleports, damage and spell traps, quest and story-specific
  behavior remain unqualified. A working door does not prove its attached
  script. A dungeon that depends on those actions may be only partly
  traversable.

## Mod surface

See the [authoring example](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#automatic-classic-dungeons).
The existing `data.dungeon-crossing-v1` capability controls the added
site rules. Global profiles, mobile mappings and per-site fields merge
by key. The candidate checks profile and site references across DATA
domains. Layout and mechanism admissions, effective blocks, NPC,
ITEM, movement and presentation definitions keep their existing owners.
The modified probe installs an encounter override for Castle Masterwing
and a 1.8 m return distance. A later loose file changes just the distance
to 2 m. The profile remains active and the other tested sites stay
unchanged. The full immutable defaults are never patched by gameplay.
The structural portal field `playable` remains false. Actual
availability requires a live physical binding, successful
destination preparation and a current session. No mod script, network
capability or new asset format was introduced.

## Work and scaling

The current candidate uses the stock adapter composition and original
files. The per-publication indexes keep up to eight route projections
and four generated layout inputs. Each resolves one requested site,
using the existing 32-plan and 24-street-unit read caches. Discard on
eviction or replacement of the publication. These caches hold no player
facts. Returned mutable projections are detached. Check the MAPS source
stamp on the prepared layout path and require the pinned digest again
when it changes. Discover nearby doors with a 1.4 m bin search. Sort
retained door bounds for the overlap check and index incoming action
references once during assembly. The automap preparation ceiling of
65,536 pieces now applies per original RDB occurrence. Authored layouts
retain the previous bound. Only observed map knowledge is durable.
LOC's scheduled slot grant uses the same 1,024-source bound as the
dungeon population schema. The 64-entry check remains for other grants.

- Stock launch audits 21 and 22 caught and reconciled the NPC profile
  addition. `npc.archetypes:catalog` changes from 74 to 92 records.
  Totals are 75 domains, 97 resources and 40,697 records, up from
  40,679. Other domains and resources did not change count. The new
  generator hash reflects the DATA code. Later changes to the shared
  RMB lookup do not add shipped records.
- On this machine, the initial headless PH trip (1) reported 14.347 s
  for preparation and 2.866 s for entry. The same setup and PH entry
  before travelling to Castle Masterwing (40) reported 14.293 s and
  2.664 s. Single observations only. No inferred speedup or budget.
- Probe 26 measured the five, eight and fourteen block inputs before
  the later border and motion work. Reading their gates took 18.8,
  23.3 and 32.6 ms. First layout derivation took 118, 170 and 217 ms.
  Repeated detached reads took 0.19, 0.83 and 1.65 ms. The probes
  found 16, 68 and 120 enemy markers and 1, 19 and 36 treasure markers.
  The larger cold read still performs substantial work under cover.
- Probe 38 used production LOC in isolated viewports, the corrected
  layout, local presentation provider and real collision. Times below
  are individual measured microseconds rounded to milliseconds, including
  staging waits for assembly. The later shared lookup uses the same
  exact RMB names in these fixtures. The costs are dominated by real
  model preparation and the number of map segments. A complete map of
  a heavily explored site, memory use and long-distance frame times
  have not been profiled.

| Site | RDBs | Operating doors | Solid unused edges | Duplicate leaves removed | Non-start 70300 omitted | Assembly ms | Map ms | Segments |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| The Hawkston Cemetery, 04131 | 5 | 10 | 12 | 0 | 0 | 339 | 215 | 15,016 |
| Castle Masterwing, 04311 | 8 | 80 | 14 | 0 | 1 | 908 | 1,176 | 71,434 |
| The Convocation of Elona, 04467 | 14 | 133 | 18 | 3 | 3 | 1,352 | 1,813 | 116,400 |
| Orsinium, 08437 | 16 | 150 | 20 | 8 | 4 | 1,486 | 2,156 | 147,674 |

Each of these sites had one active interior exit after filtering. There
were 0, 3, 23 and 18 bound action records and 0, 13, 21 and 75 pending
action bindings respectively. Pending counts are model and flat
bindings from LOC, separate from the retained unknown-byte diagnostics.
A registered path does not demonstrate that the player operated it.

## Human route and review

From the Privateer's Hold arch the tested site lies about 3.18 km
east in the local frame. For a short check start just west of the small
tan building at Castle Masterwing, pixel (113,158), near local X 3240,
Z -66 m in the original exterior frame. Face east toward the wooden
door on the west wall at X 3241.78. Stand within reach with gameplay
input active, no pending rest or transfer and the original gate in
view. Choose Grab (2) and click the door. The selected plane is
`placement-00000/record-00018/plane-10`. The entrance room faces a
stone wall at close range. Turn west to see the open passage, or turn
north and walk up to the exit door. Activate it to return outside the
same west-facing door. Test both saves from the pause menu while
stationary and clear of active door motion.

The course uses short production coordinate transfers through the
terrain window and origin shifts from the PH arch. It does not prove
an uninterrupted overland walk. It uses actual mouse interaction,
the normal gated owners and movement for the exit. The interior door
and lever checks use a controlled same-layout Recall to approach each
target. The actor, collision and reach checks are real. The captures
are ordinary 1152 × 648 stock frames on Intel UHD Graphics 630, D3D12
Forward+. `gate.png`, `start.png` and `returned.png` in 44 match 33.
In 45, `west.png` shows the route from Start and `closed.png` and
`opened.png` show the same leaf with the adjacent floor revealed.
`lever.png` shows the control. The normal compass, crosshair, HUD,
Grab input and covered transfer remain in place. No new UI was added.
The DFU source comparison establishes orientation, marker and trigger
rules. Same-site pixel equivalence, all light, sound and timing details
and playthroughs of the other sites remain unverified.

## Focused results

Windows Godot 4.7.2 stable ed1daf0bf, engine SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`,
base `19c0750968bbc596bdfc0f02afc41a1b6abaca36` with uncommitted
sources as pinned per run. See each crossing's `source-identity.json`,
fixture, process, engine log, `result.json` and saved expectations.
The headless Windows process can emit the existing certificate-store
diagnostic. No network data is required.

- 38 passed four isolated geometry and map builds with stock DATA and
  real provider resources. It checks the repeated border occurrences,
  original plane and landing, Orsinium grid, inactive exceptional axis,
  a direct door path and the lever, hinged trapdoor and linked lift in
  the larger layout. It does not operate that larger path.
- 39 passed installed/loose composition and isolation, detached layout
  reads and rejection of a forged gate. Subsequent fixture changes
  extend the same installed setup to a live trip.
- 40 and 44 passed stock entry, map, both native saves and the walk
  back out. The capsule landed at (3.2,13.71,-35.2) above the measured
  12.8 m floor, with 43 resident enemies and 19 piles. The return
  used the chosen one of the two gates. Forged site, serial, layout
  and doorway failed validation. 42 and 46 loaded the interior in
  independent headless and rendered processes, recovered current
  state without entry replay and exited. In 40 the two saves took
  2.76 and 1.69 seconds. Cold interior load in 42 took 5.39 seconds.
- 41 and 45 restored the outdoor generation and started a fresh
  dungeon visit. Actual input opened `placement-00003/record-00019`
  and walked 0.618 m beyond its original plane. The control at
  `placement-00006/record-00242` moved record 00345 by -3.2 m along
  Godot Z. Both reached their endpoint with no active chain.
  43 also forces a refusal after assignment, checks the unchanged
  outdoor dormant visit and absence of live enemies, retries the same
  gate, then verifies the reservation is gone.
- The small axis check passed 44 assertions on original and JSON
  integral axes, rejected values, directions and changed guards.
  No full qualification, historical RDB sweep or export was run.

### Corrections and evidence reuse

The ledger includes setup probes and failed attempts. Counts on earlier
runs describe those inputs only. 2–6 and 9 inspected the available
gates and declarations. 7 initially checked the wrong RMB readiness
field. 8 exposed an attached action preventing an independent swing.
10 exposed a duplicate leaf. 11 found the actual elevated marker and
12 the 64-slot grant. 13 lacked the RDB actor environment. 14 exposed
a nonportable site key during capture. 15–16 isolated the whole-map
segment ceiling. 17 saved the dungeon and attempted to click the
exit beyond reach. 18 independently loaded that interior and walked
to the exit. 19–20 exercised the corrected geometry and overrides.
21 caught the shipped counts before their review in 22. 23–26
then included the generated path field, visit and input probes.
27 exposed integer versus JSON float direction comparison. 28–29
passed assembly and travel with non-box controls. 30 waited fewer
ticks than the stock door duration. 31–34 used endpoint checks.
35 isolated the unused edge in an otherwise disconnected border
corridor. 36 proved its solid leaf and exposed 70300 in secondary
blocks. 37 failed parsing an untyped sorted list. 38 supersedes
the geometry figures and checks from those stages. 40–46 supersede
the earlier travel and restored interaction evidence for the changed
source layout. Fixture additions and documentation leave those
production dependencies unchanged.

## Live mod continuation

Run 47 passed the same site with the installed encounter and competing
loose return distance. The current population included an assigned
`classic-dungeon-1` source, 47 residents and 19 piles. The exterior
landing measured 2.000 m from the actual plane. Run 48 reinstalled the
same winners before restoring that interior and using its exit.
Run 49 changed only the loose distance to 2.25 m before attempting
restore from a different live session. WORLD refused the saved binding
with `invalid_local_world`. The live tree, session, paused pose, visit
facts and random streams remained unchanged.

## Reproduction and scope

Run at repository root with the pinned external edition. The following
commands give the exact selector forms for the ledger. Replace the writer
argument with the corresponding newly created root. Each reader copies the
writer's saves and expected facts before use. The stock and modded writers
must stay separate. The `rdb-outside` headless reader includes the late
refusal and retry. These selectors are independent.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-inputs
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-geometry
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-play
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-read -ReadRun $stockWriter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-outside -ReadRun $stockWriter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-play
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-outside -ReadRun $renderedWriter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus rdb-read -ReadRun $renderedWriter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-mod-play
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-read -ReadRun $modWriter
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus rdb-changed -ReadRun $modWriter
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

The small headless parser and axis probes used
`main_project/tests/.checks/m3-rdb-1134` for APPDATA, LOCALAPPDATA
and the engine log. Use the same isolated environment with Godot
`--headless --path main_project --script res://tests/mechanism_action_axis_cases.gd`.
Run 1 used `-Mode headless -Focus trip` with the same crossing launcher.

### Remaining gates

The sampled geometry and playable visit establish the general runtime
path. No exhaustive site count, complete dungeon route, combat balance,
all mobile species, all quests, dungeon-specific scripts, arbitrary
mod interoperability or full SAVE envelope is claimed. Missing or
ambiguous required assets and bindings still reject. Unverified cases
include other special dungeons, alternate source editions, full
underwater play, repeated large-map discovery, unsupported pressure
and collision triggers, action-dependent objectives, long travel and
later campaign and service providers. No new World Map selection,
Fast Travel, general population or campaign authority was added.
User play review remains open. Comprehensive dungeon and atlas
qualification, the broader M3 and regression checkpoints, stress and
platform sweeps and Windows debug and release exports are **deferred,
awaiting explicit user instruction and authorization**.

## Disposable evidence

H and R indicate headless and rendered. For each crossing row append
the suffix to `main_project/tests/.checks/ph-crossing-headless-` or
`main_project/tests/.checks/ph-crossing-rendered-`. For stock launch
append it to `main_project/tests/.runs/launch-audit-headless-`.
The writer column identifies the exact input root. Each result is a
passing assertion count for that run or a failed attempt.

| Run | Mode | Selector | Writer | Root suffix | Result |
| ---: | --- | --- | ---: | --- | ---: |
| 1 | H | trip | — | `20c1c23642bf41c697eabee7bd6fc669` | 164 |
| 2 | H | rdb-inputs | — | `46affb757c304cea8ee0ae8d156c92c2` | 4 |
| 3 | H | rdb-inputs | — | `05223b7c51c5474b8f5048fe68442c54` | 4 |
| 4 | H | rdb-inputs | — | `418b512619fd4896b42e89a6f0fe224f` | 4 |
| 5 | H | rdb-inputs | — | `364d4618304a405a95487f2381c1402d` | 4 |
| 6 | H | rdb-inputs | — | `5eef1f68b93a47a8bdfb89af7e405c7b` | 25 |
| 7 | H | rdb-geometry | — | `285d1c7dadb44a268b0736a6ecee86a2` | failed |
| 8 | H | rdb-geometry | — | `4b43e5d476be48209711d2e70de5cd47` | failed |
| 9 | H | rdb-inputs | — | `afba3ce6522d4ffcb8c72d62ff75dba1` | 25 |
| 10 | H | rdb-geometry | — | `b5b636e92ea14d92be50b15bdd4dc3ee` | failed |
| 11 | H | rdb-play | — | `fcd264c50524425bbe00da62d80b06aa` | failed |
| 12 | H | rdb-play | — | `ba892d1bae9347cc8ed88d414c163eb0` | failed |
| 13 | H | rdb-play | — | `0d6f0892ba42498880b5f08d4589f506` | failed |
| 14 | H | rdb-play | — | `055a322bd46c4112a584473fd90e9381` | failed |
| 15 | H | rdb-play | — | `72a9c5843e0942d6b5d2e2ed429f5a34` | failed |
| 16 | H | rdb-geometry | — | `2e59ce290521428995623628da0afbb4` | failed |
| 17 | H | rdb-play | — | `3d11193eded24a708c000e452d06f36f` | failed |
| 18 | H | rdb-read | 17 | `5151ae9df95d41c2b57d1dae1d1a010c` | 36 |
| 19 | H | rdb-geometry | — | `4656edff2794400eb9bf8c34133c09f6` | 26 |
| 20 | H | rdb-mod | — | `cb58e0e8bbda473982641579b25281cc` | 34 |
| 21 | H | stock launch | — | `962249ff2edc43328af22628105b4bbb` | failed |
| 22 | H | stock launch | — | `b22c78e3c1b14cd2ac0fb13ad8e54bdb` | 11 |
| 23 | H | rdb-geometry | — | `a374b6a10f0c481b93e97662ce8243c5` | 26 |
| 24 | H | rdb-play | — | `07136db2d33f446eb367bfda0de64161` | 113 |
| 25 | H | rdb-outside | 24 | `132d1ac9fda04c10976ba7fe1ea01e49` | 38 |
| 26 | H | rdb-inputs | — | `65d97c13f9094030aca3d4156150e7fb` | 25 |
| 27 | H | rdb-geometry | — | `8741747507164a2d8695ea261d8ab6a4` | failed |
| 28 | H | rdb-geometry | — | `88206ba59be74e2588c31811df4b863e` | 28 |
| 29 | H | rdb-play | — | `ccb6e2f2e0624a0d960ce7512f5d57ba` | 113 |
| 30 | H | rdb-outside | 29 | `9a637953762e4d9bbf84a0bf6a7257a9` | failed |
| 31 | H | rdb-outside | 29 | `5012764754e2484d8d42d26ca30aa2eb` | 42 |
| 32 | H | rdb-read | 29 | `5eff353e5291476c9ee8b21d1047b9ee` | 36 |
| 33 | R | rdb-play | — | `ce4cd856e65a4615a8edf1781c00ff00` | 117 |
| 34 | R | rdb-outside | 33 | `e055ee6e8aef42eca9f279bf9a6617b8` | 48 |
| 35 | H | rdb-geometry | — | `8a6ef648f4a14e5c9493929419ad5bb0` | 37 |
| 36 | H | rdb-geometry | — | `69269b49fdbb465b9ce4d0e0aae61865` | 39 |
| 37 | H | rdb-geometry | — | `497c7782b1524370b99d7aae905e5478` | failed |
| 38 | H | rdb-geometry | — | `b7a1fd8cbde348a8b605328995dc90ac` | 42 |
| 39 | H | rdb-mod | — | `8f10d99bc815456bab1e68532a18f094` | 34 |
| 40 | H | rdb-play | — | `75f26c669b144ec4bbfd19f87bb9b9f0` | 113 |
| 41 | H | rdb-outside | 40 | `b01e90ca027748239ae7165a379e829f` | 43 |
| 42 | H | rdb-read | 40 | `373bf2feb17f48928c9d08b67d074a67` | 36 |
| 43 | H | rdb-outside | 40 | `a71b471b1bb14dc685c59775dba8d49b` | 51 |
| 44 | R | rdb-play | — | `c012051438a94a558345cad1cb36bd0b` | 117 |
| 45 | R | rdb-outside | 44 | `6010632427a44d5c9987daf9b043ebdd` | 50 |
| 46 | R | rdb-read | 44 | `29dc13dbc16642939d51d79fa35503bb` | 37 |
| 47 | H | rdb-mod-play | — | `7136d168553c4ef98fcd5e226b1caa50` | 116 |
| 48 | H | rdb-read | 47 | `fb2114195c044a4faf289660c6646050` | 37 |
| 49 | H | rdb-changed | 47 | `60a04d654a844130ade23237cd9ae83b` | 17 |
| 50 | H | stock launch | — | `8648de22bd114f44b8abe26ec65442bb` | 11 |

The final stock check (50) included the refreshed generator pin and
matched 75 domains, 97 resources and 40,697 records with all eleven
assertions passing. `git diff --check`, the two changed JSON files, the
mod example and the 39 affected local documentation links passed.

For these exact 50 roots, verified exited children, fixture sandbox
identities, containment, absence of links and storage release before
cleanup. The stock audit compacted 22 and 50 directly. For the other
48, preserved the disposable user inputs in `fixture-user.zip` and
verified archived entries by SHA-256 before removing reproducible
cache and working copies. Kept 582 report, log, screenshot and archive
files (28.434 MiB logical in the 50 run roots). The separate parser
root retains its 266-byte axis log, cleanup script and owned-root
manifest. No other run roots were inventoried or modified. To reuse
a compatible archived writer, extract its verified fixture archive
to its original disposable `user` folder before running a cold reader.
No project copy or export is needed.

### Review entry points

- [Stock rules](../../../main_project/content/scenarios/ph_crossing.json)
  and [encounter definitions](../../../main_project/content/npc/classic_dungeons.json)
- [Effective layout](../../../main_project/scripts/data/m2_layout_inputs.gd),
  [source placement](../../../main_project/scripts/data/layout_placements.gd)
  and [door and mechanism bindings](../../../main_project/scripts/loc/mechanisms.gd)
- [Crossing](../../../main_project/scripts/world/arrival_crossing.gd),
  [visit lifetime](../../../main_project/scripts/world/dungeon_visit.gd)
  and [physical placement](../../../main_project/scripts/move/placement_authority.gd)
- [Maintained cases](../../../main_project/tests/classic_dungeon_cases.gd)
  and [selector](../../../main_project/tools/verify_ph_crossing.ps1)
