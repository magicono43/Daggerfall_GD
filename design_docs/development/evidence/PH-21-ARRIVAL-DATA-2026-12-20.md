# PH-21 arrival definitions, geographic projection and mod review

This is the DATA and WORLD binding evidence for [PH-21](PH-21-CROSSING.md).
See the [authoring guide](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md)
for the installed and loose examples, geographic formula, guard fields,
compatibility and provider limits. [Geometry qualification](PH-21-DOORWAY-GEOMETRY-2026-12-20.md)
covers the source records and playable support.

## Ownership and cost

* DATA registers [world.arrivals](../../../main_project/scripts/data/dungeon_crossings.gd)
  with the Explore composition in `startup/provider_boundary.gd`.
  Full published stock comes through the normal source, mod, override and
  main-menu lock. Final validation projects the exact geographic locations,
  layouts, endpoint blocks and the Start block only. Classic payload guards
  are checked here. LOC checks decoded records, transforms and planes at
  assembly. Source bytes stay external. The [stock crossing](../../../main_project/content/scenarios/ph_crossing.json)
  and [layout declarations](../../../main_project/content/scenarios/ph_geometry_layout.json)
  are project-authored, with a landing-only exception in
  `data/dungeon_marker_schema.gd` for a guarded Start sole policy.
* Re-reading a full candidate to resolve one hit would scale with unrelated
  mods. Instead build two dictionaries after successful validation. Key
  exact destinations by site and named doorway. Group doors for assembly
  by side and layout, ordered by doorway. Compute each selected definition
  digest once during index construction. Keep one resolved record per
  binding, shared internally by both indexes. New preparation and invalid
  finalization discard the previous indexes. Point results are detached,
  require the matching published content ticket and contain no scene or
  operation state. The indexes have no per-frame maintenance.
* [WORLD](../../../main_project/scripts/world/arrival_routes.gd) supplies
  direction and continuous geography. The initial cave and returned arch
  both retain the site anchor. An outdoor pose retains pixel, east/south
  metres and height in the named frame. The inverse validates the extent
  and precision against the current frame. SAVE compares the route set
  and the selected binding version during preflight. No per-crossing
  history, random draws, installation paths or active origin required.

## Review and repairs

The [mod installer](../../../main_project/tests/ph_crossing_mods.gd) creates
real enabled packages under disposable storage. `woodland.gate` changes
the named doorway, matching return route, refusal and outward distance
from 0.4 m to 0.8 m. The loose contribution changes only distance to
1.2 m and ordinary abandoned-drop retention. The original record identity
and installed door text survive. The [publication checks](../../../main_project/tests/ph_arrival_data.gd)
inspect field winners, content lock, detached reads, atomic multi-row
failure and the forward/inverse position. They run after trip sampling
through `tests/ph_crossing_cases.gd`. Owner behavior and cold readers are
covered by the [play evidence](PH-21-CROSSING.md).

Review found three gaps between authoring and activation. Conflicting
exterior arrival IDs and overlap with a building doorway were visible
only at LOC preparation. A stale Start block or payload could also
reach that point. Finally a shared exterior linked to separate dungeons
would exceed the one retained visit supported by this WORLD and SAVE
provider. Final validation now rejects those cases. Multiple doors for
one layout pair and multiple sites per pixel remain supported. For
independent pending resets across a shared exterior, extend the visit
provider and native owner links before accepting a wider binding schema.
The schema checks the occurrence object type before invoking the shared
typed transform validator, so malformed primitive input gets a normal
validation failure.

## Focused headless checks

Windows, 2026-12-20, base `1f88ccbd6ad2533efd2cb84dfa994f6c4052cc59`,
uncommitted work, Godot 4.7.2 stable `ed1daf0bf` console SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
The classic source was read-only `C:/Games/Daggerfall/arena2`.
Each process used isolated storage, the startup fixture, zero seed and
60 FPS cap. Root names here are relative to `main_project/tests/.runs/`.
Each fixture preserves the selected source hashes, stage inputs and logs.
Sandbox certificate-store warnings appeared independently of these local
paths.

| Command | Root | Result |
| --- | --- | --- |
| `& ./main_project/tools/verify_ph_arrival_data.ps1 -Mode headless -Stage delayed` | `ph-arrival-data-headless-86d1d8ec20df40379cc4d0f43455df19` | 64 passed |
| `& ./main_project/tools/verify_ph_arrival_data.ps1 -Mode headless -Stage invalid` | `ph-arrival-data-headless-a2eb41b98c8f41e89397c32a828c4960` | 9 passed |

[Delayed](../../../main_project/tests/ph_neighbor_crossing.gd) installs
`ridge.example` with a separate site, dungeon, exterior, RMB placement,
tile origin, return route and named door in PH's own pixel [109,158].
Only data and the preparation provider change. A controlled Recall
approach isolates the crossing. Both interactions use the gameplay input
path and actual prepared geometry. WORLD required `ridge-gate`, refused
that key at PH, and selected `ridge-approach` then `ridge-hold`. The
provider delayed each destination six frames. Input, simulation and
saving stayed covered throughout. Assignments 1 and 2 each released once,
committed. Checked poses were (65.004, 0.898, −70.360) outside and
(28.375, 39.310, −12.400) inside. Walking covered 1.551 m outside.
One settled root, three outdoor bodies, 69 indoor bodies and five
callbacks returned from a peak of two roots and 72 bodies. The synthetic
site lacks a classic music selector. Its optional music diagnostics were
expected. This run predates the rejection of conflicting layout pairs.
Both sites already used distinct coherent pairs. No version, preparation
or activation logic changed in that rejection.

Invalid combines a missing installed route, unrelated later loose
offset and retention, duplicate doorway, arrival and both planes,
a stale Start guard and a stale exit block payload. The registry
gave no partial ticket. The missing route diagnostic retained
`woodland.gate/arrival.json`, field `arrival`, as its omittable source.
The two-door package independently produced its six expected diagnostics.

## Inventory reconciliation

The reviewed [stock composition](../../../main_project/tests/stock_composition.gd)
counts domains, resources and records. The new selected projection also
registers the missing-geography case in
[catalog_projection_faults.gd](../../../main_project/tests/catalog_projection_faults.gd).
Every following launch used
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.

| Root | Observation |
| --- | --- |
| `launch-audit-headless-2eda0efa52e84a518fcd722c1167b634` | 70/89/40065 → 71/90/40067. Added one `world.arrivals` domain, its resource `packs/ph` and `entrance` record. The existing `layout.inputs:packs/ph` gained `exterior`. |
| `launch-audit-headless-d7d5a06aa9ac4a15907aca1c0043345c` | 71/90/40067 → 71/90/40101. [Woodland scenery](../../../main_project/content/av/woodland_scenery.json) added 17 billboard profiles and 17 image selectors to `av.world-presentation:catalog`. |
| `launch-audit-headless-bc0f51ee88f64353a97dcf48a6bd24fa` | 71/90/40101 observed. Launcher rejected a concurrent change to dungeon assembly. Excluded from passing evidence. |
| `launch-audit-headless-4b895dc1295e4064a6f392f5a0fa33dd` | 71/90/40101 → 71/90/40102. Added the woodland `exterior-daylight` profile to the same catalog, bringing it to 126. |
| `launch-audit-headless-381088e3d86f4f3da8583ca9c863f0f7` | **11 passed**. 71/90/40102 expected and observed. No composition delta, projection coverage problem or cache generator mismatch. |

The delta reports deliberately fail the old count checks. Only the
inventory is used from them. In-place scenario and marker edits,
environment, texture registrations and other field changes contribute
zero extra records.

The successful control observed cache misses for geography and layout
with generator `296cfd16589b16b73554e9e9726dfa0d9bc22a5a980ef31a0675615fce0378e0`.
Its single-route reference check reported 1,019 μs to project, 115 μs
to validate and 304 μs to release. These are observations from the
inventory run. The [crossing evidence](PH-21-CROSSING.md) separates
matched performance measurements and the growth comparison. The
lookup probe runs after play, comparing 1,024 selections at the same
door, requiring the same destination and binding version on every read.

## Development runs and retention

These earlier results are excluded from final pass counts. Exact
DATA roots used `& ./main_project/tools/verify_ph_arrival_data.ps1 -Mode headless -Stage <stage>`.

| Root | Stage | Observation and correction |
| --- | --- | --- |
| `ph-arrival-data-headless-7f5fd9178bde47d8a02e51d317c4d385` | `neighbors` | Fixture compared integer and decoded JSON pixel arrays directly. Use the shared numeric equality helper. |
| `ph-arrival-data-headless-0b5bbda69c4d4010bfe45c660d7221fc` | `loose` | Lighting inputs were mid-edit. Excluded. |
| `ph-arrival-data-headless-cc9868b6870a4feaaed5a1d32e51f657` | `loose` | Detached negative fixture omitted resource metadata required by the registry. Supplied the same structure as the production resource. |
| `ph-arrival-data-headless-03947488b1cc4d5d8616545a63391174` | `delayed` | A LOC edit invalidated the launch identity. Reran on stable inputs. |
| `ph-arrival-data-headless-c17d7fb8ddc64155a04e964f73ac49ab` | `invalid` | Earlier 5-check version passed and was superseded by the expanded 9-check case. |

`arrival-data-development-e4e7bf2f` retains early syntax logs plus
`cleanup.json` and `retention.json`. After the owned children and
launchers exited, activity, exact descendant and no-reparse checks
protected the 11 development, DATA and delta roots. Deleted eight reproducible cache files
(254,539,360 logical bytes). Preserved and SHA-256 verified 93 isolated
runtime files (1,428,512 bytes) in their roots' `disposable-inputs.zip`
before removing the originals. Rechecked the archives after cleanup.
The successful stock launcher separately compacted seven files
(63,647,714 logical bytes). The 13 named roots retain 107 reports, logs
and archives (7,879,608 logical bytes). No copied project or export
was created. Global storage was unmeasured.

These focused checks leave full terrain and seams, other-world
arrivals, live QUEST obligations, campaign routes and human
acceptance open. PH-25, comprehensive verification and Windows
exports remain deferred pending explicit user instruction and
authorization. This work does not change IMP-025 dispatch or
milestone status.
