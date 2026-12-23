# M3 automatic locations

The 2026-12-23 follow-up over `57d4719` asks for classic locations,
building interiors and their door connections from original data, retaining
mod support, before advancing M3. The [previous implementation](M3-PLAYABLE-LOCATIONS-2026-12-23.md)
qualified a real route but needed individual settlement declarations.
The existing gates on approval, access, unavailable providers and
comprehensive verification remain.

## Cost plan

The production path is geographic lookup → terrain cell construction →
nearby placed blocks → deliberate inspection / admission → scoped room →
matched return. A full generated catalog at launch would pay for every
site, block, building and link on every content rebuild, even when only
one pixel is visited. Choose indexed pixel lookups, compact on-demand
layouts and placement-scoped links. Keep scene nodes with the existing
residency and LOC owners. Keep bounded reconstructible DATA reads scoped
to the current content ticket. Reading a door must not assemble every
interior. Compare the full stock startup and PH probes against the fresh
62-check baseline, and look at a single block, multi-block towns and
authored changes. Check first use and steady work independently.
The published generation and source guards fence any reuse. Never cache
play decisions, visits or historical receipts in the layout index.

## Implementation and authority

The [existing identity profile](../../../main_project/scripts/data/LAYOUT_INPUTS.md#source-edition-and-identity)
covers 15,251 accepted locations and 85,690 placements. The reader
uses those identities as its input domain. Those are mapping counts,
not counts of locations tested or guaranteed playable.

- [Classic locations](../../../main_project/scripts/data/classic_locations.gd)
  uses the effective geographic and layout winners, the edition's placed
  identities and the selected MAPS region exterior. The atlas is owned by
  the published layout ticket. A geographic pixel query drives both
  [terrain](../../../main_project/scripts/data/terrain_inputs.gd) and
  [districts](../../../main_project/scripts/data/settlement_index.gd).
  The existing PH host supplies the world reference frame and keeps its
  paired original dungeon. Explicit areas own their footprints. No automatic
  duplicate of PH, Gothway or an authored district is placed.
- The local collision limit still applies to scene poses. WORLD keeps
  accumulated quarter-metre horizontal translations separately, bounded
  at 1,048,576 m to span the classic grid. Geographic support, required
  cells and the actual movement envelope still have to be available.
  An 8×8 city can consume the full terrain pixel. Non-lattice custom
  origins use a split visual patch over one continuous physics bed.
- [Building joins](../../../main_project/scripts/data/classic_buildings.gd)
  use southwest-first MAPS counts by type and the original RMB building
  subrecord. Templates, doors, people and discovery all include placement.
  Only the selected room receives live collision and interactive doors.
  A link joins actual model planes in building space, choosing the nearest
  source entry marker when present, then the nearest exit. Additional
  entrances can share a return. A remaining exit has a return destination
  but never becomes an extra entrance on the same exterior hit.
- LOC checks the published block and model fingerprints, transforms and
  physical polygons, then derives the landing from the real sill and
  horizontal normal. The 0.9 m aisle offset matches the established shop
  clearance. MOVE retains final authority over support, obstructions and
  actual placement. Authored marker and sill guards remain strict.
- Real swinging RMB leaves use the ordinary LOC mechanism profile. The
  initial unlocked state follows the DFU prefab baseline. The raw
  open-rotation field remains source metadata. Ordinary interaction,
  collision and current-state restore use the existing mechanism owner.
  The occupied child has a separate visit and current door set. A gated
  native capture nests this set beside the dormant dungeon. Hydration
  checks the corresponding child visit, binding count and live definitions.
  Leaving releases the child's transient state. This does not create a
  permanent log of rooms, uses or arrivals. Persistent discovery and map
  knowledge have their own lifetime.


## Replaceable defaults and source limits

The stock [world arrival](../../../main_project/content/scenarios/ph_crossing.json)
enables classic locations and carries the access and English name lists.
[Building rules](../../../main_project/scripts/data/classic_building_policy.gd)
use a private seed expansion with DFU's suffix-before-prefix order and the
published Breton or Redguard first-name parts. Shops, taverns, the bank
region, opening hours, holiday closures, quality and name seeds come from
these rules and the joined source records. Guild, palace and religious
labels can use type names. Regent title defaults to “Regent” until a
qualified ruler lookup exists. These are deliberate presentation limits.
Daytime residence access uses 06–18. Secret faction houses need a permission
override. Ownership, quest exceptions, trespass, crime, services and
schedules requiring further gameplay providers remain separate.

An installed package with the existing `data.dungeon-crossing-v1`
capability can patch one building. The same operation works in the loose
override root. Omitted siblings and fields survive. Use both hours together.

```json
{
  "domain": "world.arrivals",
  "path": "packs/ph",
  "operation": "patch",
  "entries": [{
    "id": "entrance",
    "value": {
      "building_rules": {
        "overrides": {
          "place-04329/placement-00000/building-0010": {
            "name": "Burgley Exchange",
            "locked": true
          }
        }
      }
    }
  }]
}
```

The same rules support per-type patches and individual permission,
inspection and entry-discovery switches. Physical door links are defined
by the effective occupied block and its source transforms. An explicit
layout declaration for a placed building owns that building's links.
The pre-existing Gothway general store keeps its stable IDs and guarded
marker. Existing authored layout and area packages can supply independent
towns. Original data remains external. Pinned DFU 1.1.1 (MIT) references
are TerrainHelper, RMBLayout, PlayerEnterExit, DaggerfallInterior,
MeshReader, PlayerActivate, DaggerfallDateTime, MapsFile, FormulaHelper,
NameHelper, DFRandom and the English lists in Internal_Strings.csv. The
project supplies the Godot implementation and guarded projections.


## Trying the generated route

Burgley is in region 17 at [111,159], two map pixels east of the
[original Gothway Garden example](M3-PLAYABLE-LOCATIONS-2026-12-23.md#how-to-try-the-route).
Approach from the west during the day, outside Sun's Rest. In the
southern block, look for the west-facing general store near the
southeast corner, about 78 m east and 26 m north of that block's
southwest corner. Face east. Use Info on the door for **Lady Perane's
Market**, then Grab to enter during [06,23). Look back at the exit
to return. A local terrain reference measured at the threshold was
[1614.4,837.775] m in the initial PH exterior's X,Z frame. Positions
after the moving origin shifts will differ. These are directions for
review. No route coordinates, shop names or example locations are
required in gameplay code.

## Coverage and boundaries

- The loaded MAPS layout supplies `place-04329` and two RMB placements.
  The published projection yields 12 linked buildings and 15 entrance
  links on each block. First placement building 0010 has type 9, seed
  24961, quality 10, faction 510 and quality text 268. Record 00498
  plane 16 pairs with 00499 plane 8. The generated room has one map
  scope, placed people and eight ordinary swinging leaves. Its original
  exit, the exterior after return and open leaf 00609 all have separate
  assertions. The route fixture uses four short coordinate placements
  and a final approach under the real movement and terrain owners to
  isolate residency. It then aims and interacts through normal inputs.
  This is separate from the previously verified continuous walk to
  Gothway. No continuous PH-to-Burgley walk is claimed.
- Daggerfall at [207,213] resolves 64 blocks, with 00063 requested
  first. Block 00000 has four exterior links into one building. The
  1089-sample fit, mesh and live collision probe cover the full pixel.
  The Hawkston Cemetery at [233,131] has a single exterior and five
  mapped dungeon placements. Its record 00038 plane 13 connects to
  placement 00003, start record 00016, and exit record 00020 on
  model 58051 plane 8. The [portal reader](../../../main_project/scripts/data/classic_dungeon_portals.gd)
  preserves additional candidates and marks non-unique starts or
  returns unresolved. The authoritative active/dormant dungeon pair
  still belongs to PH. General RDB gameplay needs matching action,
  encounter, visit, reset, custody and native restore providers before
  those portals can transfer the player. The exterior surface remains
  solid, with blocked feedback and no admission to an unrelated visit.
- An isolated synthetic asymmetric building checks shared entrances,
  additional return links and rejection of a return-only entrance.
  A custom-origin fixture reuses the cemetery cell for partition
  checks only. Its [72,55] placement makes a 102.4 m square patch with
  6192 collision indices across the split bed. It does not qualify
  the climate or terrain fit of an arbitrary custom site.
- The installed patch makes the Burgley shop physically locked and
  changes its name. A competing loose name produces Burgley Mercantile
  while retaining that lock and The Odd Trading Post next door. Refusal
  produces no transition or discovery grant. The separate installed
  Crossroads package and loose edits still support entry and return.
  See the [authored instructions](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#authored-settlements).
  A declared building keeps all its required occupant guards. A
  missing occupant fails the room check. Declared or authored guards take precedence.
  The installed access example needs no script capability.


## Measurement and reproduction

Windows, Godot 4.7.2 stable official ed1daf0bf, full stock composition
and project Jolt settings. Engine SHA-256 from the crossing fixtures
was `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Rendered runs used D3D12 Forward+ on Intel UHD Graphics 630. The data
lists use the existing [DFU license](../../../main_project/content/layouts/DFU_LICENSE.txt).
Classic archives are read-only. Each crossing root contains its exact
fixture, source identity, results, logs and process evidence. The launch
audits have their own stock reports. The separate checks each used a new
process. The known headless Windows certificate-store diagnostic appeared
in the logs. There is no network dependency on this path.

| Same stock PH probe | 1 before | 31 before avoiding the repeat digest | 34 after |
| --- | ---: | ---: | ---: |
| Prepare / entry (ms) | 13895 / 2613 | 14309 / 2687 | 14314 / 2799 |
| First playable sample (ms) | 1746 | 1772 | 1762 |
| Idle coverage mean / max (μs, 32) | 993 / 2138 | 1012 / 2382 | 994 / 2394 |
| Walking coverage mean / max (μs, 29) | 1114 / 2194 | 4927 / 99933 | 1302 / 5677 |
| Walking physics mean / max (μs, 29) | 3940 / 8103 | 8450 / 103173 | 4476 / 9181 |
| Settled coverage mean / max (μs, 16) | 139 / 241 | 118 / 132 | 111 / 147 |

All three passed the 62 checks with matching displacement and a hit on
the same pile. The first implementation also spent 99519 μs in one
walking coverage sample in run 3. It verified the entire MAPS archive
twice. Reuse the exact publication's checked timestamp on that ticket.
A missing file fails and a changed timestamp requires the original digest
again. Classic sources remain immutable during play. Replacing bytes
without changing the timestamp is outside this source contract. The
matched samples suggest a remaining first-use cost. They do not establish
a timing budget or explain every variation across launches. Runs 30
and 35 both observed exactly 75 domains, 97 resources and 40679 records.
The world host gained fields and the shipped generator eligibility pin
changed. The size of the reviewed launch inventory did not change.

The opposite-edge query in run 29 took 10.7 ms for the Daggerfall grid
and 25.6 ms for placement 63, including the ordered header join. The
single-block cemetery grid took 3.1 ms. The index holds up to 32 site
plans and 24 units plus per-source model plane summaries on the active
ticket. The lazy texture reader pool holds up to 24 archives. These DATA
caches are separate from scene residency. An evicted projection can be
reconstructed from published data. No cold process loads a generated
list of all buildings.

Run 39 prepared real private LOC scenes in the running session without
moving the player out of PH. The cemetery had 3215 triangles and a bound
portal surface, the first city block 192 triangles and four entrances,
and its single interior 1012 triangles and four distinct registered
returns. The respective elapsed assembly measurements were 160.3, 86.0
and 128.2 ms, one decoded block each. This does not bypass the type 23
building's permission check in gameplay. Run 32's two-block settle window
after approach was 216.6 ms with a 16.7 ms maximum sample. The rendered
run 19 measured 165.6 / 39.7 ms in that window. These are not full trip
timings. Complex sites, very dense simultaneous approaches and cold
texture loads remain hitch risks. No atlas-scale timing claim is made.


## Test history and evidence reuse

- Runs 2 and 11–12 established unlisted source joins. Runs 14, 16,
  24 and 25 added distant frames, full-cell terrain, dungeon gates
  and opposite-side ordering. Run 29 adds the asymmetric and fractional
  fixtures and live physics. Run 37 adds actual exterior models and
  registration. Run 39 adds the paired city interior. These LOC probes
  have independent viewports and deliberately leave WORLD in its live PH
  visit. They do not assert access, travel to Daggerfall or dungeon play.
- Run 4 exposed an invalid setup jump. Shorter movement-owner placements
  respect the local limit. Run 5 found an unprofiled source flat.
  Prefer a winning presentation profile before the guarded static flat
  fallback. Runs 6 and 7 exposed the distinction between moving doors
  and static exits. Run 8 rejected a non-portable key in the current
  room payload. Runs 9 and 10 passed the initial crossing and restore.
  Run 20 sampled the opening leaf too early. Wait for actual motion to
  end under a timeout. Runs 21–22 and 32–33 verified the selected open
  leaf, continued occupancy and return. The writer separately rejected
  forged placement, entrance, return, instance, host and visit fields.
- Run 13 expected the neighbouring door to remain unlinked. Run 15
  wrongly assumed it was locked. Runs 17, 26 and 38 check its generated
  Info result and the existing declared shop. The actual forced-lock
  negative case is separate in 18 and 40. Run 40 also introduces a
  bad override. Publication rejected `z-unknown.json` naming
  `place-99999`, preserved the original private boundary, accepted
  omission of only that source and rejected a stale correction. The
  remaining package and loose name won together on the physical door.
  Run 27 checks the independent authored layout and loose winner.
- Run 23 exposed a different valid dungeon exit model. Match the
  source doorway texture and verified plane. Run 28 caught large-coordinate
  truncation on a custom patch. Run 29 checks the exact 4096 m anchor
  composition and patch dimensions. It measured 102.3999 by 102.4 m.
- The captures reviewed in 19 show the street, shop name, quality
  message, room and exterior. Their existing UI and input path did
  not change in the later guard, door-state and origin fixes. The
  current-room continuation from 32 was read in independent headless
  (33) and rendered (36) processes. The latter shows the open leaf,
  restored room and corresponding street. See the prior
  [DFU presentation comparison](M3-PLAYABLE-LOCATIONS-2026-12-23.md#rendering-and-interaction)
  for the unchanged greeting, modes and stock controls. Precise
  visual parity for every generated site and name remains unverified.
- After 32, the publication stamp reuse affected first-read cost.
  Runs 34–35 cover the cost and inventory. It preserves the mapping
  and the save contract. The final reference check affects declared
  automatic overrides and conflicting enabled hosts. Run 40 covers the
  changed validation and the downstream result. None of the other
  fixtures declare conflicting defaults or that invalid patch. Their
  earlier observations are retained for unchanged behavior only.

## Reproduction and exact run roots

The [maintained cases](../../../main_project/tests/settlement_cases.gd)
run via [the focused launcher](../../../main_project/tools/verify_ph_crossing.ps1).
The command forms below use a new disposable writer's absolute path
as `$writer` for the readers. To reuse run 32 after cleanup, copy
`crossing.json` and expand its verified `fixture-user.zip` into
`user/` under a new isolated writer folder in `main_project/tests/.checks/`.
Set `$writer` to that folder. Recommended checks are selective.
Comprehensive verification and Windows exports remain deferred,
awaiting explicit user instruction and authorization.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus origin-stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-auto-inputs
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-auto
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-auto-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-auto-mod
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-auto
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-loose
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-auto-read -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-auto-geometry
```

H denotes headless and R denotes rendered. Crossing roots are
`main_project/tests/.checks/ph-crossing-<mode>-<suffix>`. The two
launch roots are `main_project/tests/.runs/launch-audit-headless-<suffix>`.
The final column counts passing assertions for successful processes.
Failed processes remain failed. They contribute no passing credit.

| Run | Mode | Selector | Writer | Suffix | Result |
| ---: | :---: | --- | ---: | --- | ---: |
| 1 | H | origin-stock | — | `e92d3d19737c4c09b0233958897cccd4` | 62 |
| 2 | H | town-auto-inputs | — | `4baa358f73c44d109394c5c490e8a0d9` | 32 |
| 3 | H | origin-stock | — | `78e24c149eb844c5b4feea966954529c` | 62 |
| 4 | H | town-auto | — | `e81568714ec74faf88f8a4e2c2c7cb5d` | failed |
| 5 | H | town-auto | — | `f68115675f804bd3ba5ea1b39f2149af` | failed |
| 6 | H | town-auto | — | `ba86ff49c3b645f8af9244156dd2144b` | failed |
| 7 | H | town-auto | — | `58b212f96d19424fb266cfc74aa4adcd` | failed |
| 8 | H | town-auto | — | `a3fa47b7117c4453b0548467c99d1519` | failed |
| 9 | H | town-auto | — | `efb0907050be44cf81e31c99c3a25028` | 103 |
| 10 | H | town-auto-read | 9 | `5b19437e5b0e45c5b0bf3c8f6ef2cd84` | 56 |
| 11 | H | town-auto-inputs | — | `06c768273140410caf719046ddbcb912` | 32 |
| 12 | H | town-auto-inputs | — | `44795612a5074dc5ac8771f3b16561bd` | 32 |
| 13 | H | town-door | — | `156f912e3bca418e86e77410c27a650d` | failed |
| 14 | H | town-auto-inputs | — | `f0ca87bf82404a4a871d54f33bdfc57b` | 45 |
| 15 | H | town-door | — | `be76d1df03de422cb7755bceb2c68223` | failed |
| 16 | H | town-auto-inputs | — | `c89f50e356bb41a88630a2a84685f646` | 47 |
| 17 | H | town-door | — | `67fa480c22514635aa73edfd982a0bd5` | 88 |
| 18 | H | town-auto-mod | — | `6bca614e0d3249dc9cc81ae8df540094` | 58 |
| 19 | R | town-auto | — | `11b8cdf3c2b94eacaff17112a06112fd` | 125 |
| 20 | H | town-auto | — | `f09e8c8761ee46f59e2532540bfa1a64` | failed |
| 21 | H | town-auto | — | `4607aab9ceaf490c8984e4ac1cf88c12` | 117 |
| 22 | H | town-auto-read | 21 | `43eabcad1442443089f341613d968c76` | 67 |
| 23 | H | town-auto-inputs | — | `59096cf6ea9742368a4a8caa5447fb98` | failed |
| 24 | H | town-auto-inputs | — | `a5ff4a82f64b4332a6fae8363c81e311` | 48 |
| 25 | H | town-auto-inputs | — | `a365d076f93d4d8a821cf3ed7f4720c3` | 51 |
| 26 | H | town-door | — | `cf32097f6a774e4cb0e5828e97659162` | 88 |
| 27 | H | town-loose | — | `26f101665abd4375b20a7b44f4d9d724` | 117 |
| 28 | H | town-auto-inputs | — | `00e4a42b8d7d4235b5a4940f8589b206` | failed |
| 29 | H | town-auto-inputs | — | `7548bc1abc2e40dfacd8112f2be87a7f` | 63 |
| 30 | H | stock launch | — | `b761774b03a94eddace8af4014df68c4` | 11 |
| 31 | H | origin-stock | — | `8d5b63255a6f4e8fa862e8166ddac2e5` | 62 |
| 32 | H | town-auto | — | `9693421c128649349f8856bf3a8acdb2` | 117 |
| 33 | H | town-auto-read | 32 | `2b335bfb925c40d9bf091d4d2d8f9fb5` | 67 |
| 34 | H | origin-stock | — | `324f58612a66462d978ebd1f78597a68` | 62 |
| 35 | H | stock launch | — | `4095ebe52893456f8a186498714932ec` | 11 |
| 36 | R | town-auto-read | 32 | `28b6bd669c1a4b5b8e1df3e933fa5908` | 73 |
| 37 | H | town-auto-geometry | — | `40ceeaf4a5b8494bbe8ee9f0606cb291` | 15 |
| 38 | H | town-door | — | `4e9582b3c4464c94af5fa41a0098f7ad` | 88 |
| 39 | H | town-auto-geometry | — | `1a85176487c74c0398f134b87d9e4c6c` | 18 |
| 40 | H | town-auto-mod | — | `d80afd26e9d1458a94439c8761f14166` | 64 |

All 40 roots are accounted for under
`main_project/tests/.checks/m3-auto-0940/owned.json` with the parse
log and cleanup script. Source identities all use HEAD
`57d47194a7b5962e234c633681219bfd6153d5e6` plus the per-run working
tree hashes. Confirmed child exit and exact fixture roots before
compaction. Retained logs, reports, nine captures, 38 checked fixture
archives and two launch input archives, about 23.4 MiB logical total
in the listed run roots. No historical roots inventoried or cleaned.

## Review boundary

The changes cover the DATA readers, classic rules, crossing and
terrain indexes, LOC rooms and mechanisms, MOVE feedback, WORLD
residency, origin, discovery, return and native continuation.
See the linked contract sections, task cards and test selectors.
The supplied reference tree, original data and live player saves
were left alone. No new package, native dependency or export is needed
for these checks.

This follow-up awaits user review. There is no all-sites or all-doors
qualification. Unknown or missing required bindings, ambiguous portals,
unsupported actors, incompatible terrain and absent gameplay providers
remain unavailable. Explicit beds must be disjoint. The full classic
corpus, dense-site and long-distance route coverage, general dungeon
visits, full access and service systems, map selection, fast travel,
comprehensive qualification, PH-25 and Windows debug/release exports
remain open. No parent IMP or M3 status changes.

