# Privateer's Hold · Dungeon automap discovery · 2026-12-19

[IMP-026](../tasks/IMP-026.md) · [LOC-018](../../design/systems/LOC/LOC-018.md) · [Owner contract](../../../main_project/scripts/loc/AUTOMAP.md) · [Prior fidelity work](PH-DUNGEON-AUTOMAP-DFU-2026-12-19.md)

Started at 19:25:48 EST on clean `7dc6a95`. The player asked why the 3D map broke pillars and stairs into fragments, and for discovery closer to DFU. The full five-block micromap is unchanged. Only eligible gameplay exploration can add geometry to the 3D map.

## What the reference does

Read-only pinned `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`, Daggerfall Workshop and contributors, MIT. Automap by Michael Rauter and contributors. Checked the two player-supplied DFU images from December 10. Source and image comparison only. The engine still obtains the player's classic data through its own decoders. No Unity or classic assets added.

* `Game/Automap.cs` 1930–1977 disables RDB combining for the map. `Utility/RDBLayout.cs` constructs separate objects. `Game/AutomapModel.cs` initializes disabled renderers. A successful hit enables a placed renderer and clears grayscale for all its materials. Repeated placements of one mesh are independent. The old Godot scanner could reveal a single subdivision of one face.
* `Automap.cs` 168–172, 978–1002, 1020–1195 and 1280–1290 check from the player's head at setup and at 5 Hz while the map is closed. It casts 3 m down and 30 m forward, with two 10 cm protection offsets. A successful forward ray leads to downward samples at metre steps before the hit. Three map rays must hit the same collider. Each ray must agree with the nearest corresponding world hit within 1 cm. DFU compares hits along each ray independently.
* `Automap.cs` 1840–1855 and 2131–2401 limit selection to enabled renderers and persist model discovery and current-visit styling. The Godot implementation retains v1 segment identifiers, compatibility, pins, scoped visits and the established save format.

## Choice of discovery unit

A single classic model may include a ground floor, an upper landing, stairs and passages behind walls. PH model 58050 (record 335) is an example. Turning that entire model on would reveal those passages from below. Increasing the ray count alone would still miss the back of a pillar and the narrow tops of stairs viewed from below.

The new `classic-pieces` profile uses original static RDB placement, model bounds, CLM tags and source planes. It joins small props, columns and continuous stair flights within their individual instances. The pure preparation worker recognizes alternating risers and upward treads sharing full-width edges. PH examples include 11.5 m wide stairs and slightly sloping treads. Recognition requires three risers. Ambiguous joins, terminal floors and trim stay separate. IDs and model numbers are fixture checks only. Other static surfaces use the original ARCH3D plane. Moving pieces and unclassified, replacement or authored records stay on individual leaves. Details and opt-out are in the owner contract.

The stock scan distances, interval and offsets now match DFU. Godot retains the scheduled view fan, three fractional floor probes per bearing with direct sight from the eye, and the bounded surface survey. These use real collision for the map and witnesses. A piece must fit the sight radius. A hit outside that margin earns just the witnessed triangle. These differences protect the closed-door, other-storey, live-map and replacement-provider contracts. Existing saves do not expand during load or map opening. Fresh eligible hits can complete partial surfaces. Unchanged data domains, resources and record counts. No new native participant, library or persistent processing state.

## Matched pillar room

The baseline was a closed-map walk from the separate review landing, three stops and nine final bearings. The player walked and turned with the map closed. No fixture added discoveries. Fitted 1276×800 with camera looking north, position (13.80252,13.71,−28.65231), eye y14.41, slice y14.61. The ordinary Explore entry starts in the cave. The screenshots are local review evidence under `main_project/tests/.runs/`.

| State | Before | After |
| --- | --- | --- |
| North view | [Fragmented column and steps](../../../main_project/tests/.runs/ph-dfu-full-room/automap-pillar-north.png) | [Continuous pillar, plinth and staircase](../../../main_project/tests/.runs/ph-dfu-discover-hall/automap-pillar-north.png) |
| West overview | [Partial columns](../../../main_project/tests/.runs/ph-dfu-full-room/automap-pillar-overview.png) | [Both pillars](../../../main_project/tests/.runs/ph-dfu-discover-hall/automap-pillar-overview.png) |
| Top view | [Intermediate gap](../../../main_project/tests/.runs/ph-dfu-discover-room/automap-pillar-top.png) | [Ground alongside steps](../../../main_project/tests/.runs/ph-dfu-discover-hall/automap-pillar-top.png) |

| Placed model or plane | Before | After |
| --- | ---: | ---: |
| Column 43 | 44 / 348 | 348 / 348 |
| Column 244 | 96 / 348 | 348 / 348 |
| Plinths 44 and 245 | 15 / 48 | 48 / 48 |
| Staircase model 378 including trim | 277 / 1,516 | 1,388 / 1,516 |
| Main flight, 32 risers and 31 treads | At most 277 | 1,134 / 1,134 |
| Lower floor, model 335 plane 50 | Missing in first revised render | 117 / 117 |
| Hidden passages, model 335 planes 41 and 67 | Separate witness required | 0 / 81 |

Counts are v1 subdivisions. The first revision left a hole behind the plinth. The old six-offset distance cutoff dropped legitimate sight along the floor. In the small Jolt reproduction, parallel rays 10 cm apart hit the same floor nearly a metre apart at 15 m. The revised witness check handles this grazing case. Different levels and intervening colliders still fail. The room test checks the actual floor separately from hidden upper planes. It also compares the displayed selection set with current knowledge.

The visible hall is closer to both DFU images. The player's DFU overview includes other areas beyond this route. The rear loop, some side surfaces and stair trim remain absent where no eligible piece was reached. The camera and shader are unchanged. No appearance sign-off or whole-game parity is claimed.

## Cost and evidence reuse

Targeted comparison on Godot 4.7.2 ed1daf0bf for Windows, Forward+ D3D12, Intel UHD 630, 60 FPS cap, default DATA clock and a seed of 32 zero bytes. The launcher locks the PH sources and records source, engine, fixture, mode, process and result identities. Reused `ph-dfu-full-cave` and `ph-dfu-full-room` after checking that the engine, game and content hashes matched the baseline. The sole launcher inventory difference in `ph-dfu-discover-base` was the new offline coverage observation in the hall fixture. Earlier runs were read-only. The usual Windows certificate store diagnostic occurred without a test failure.

| Cave route measure | Previous | Grouped | Final |
| --- | ---: | ---: | ---: |
| Opening / closed door / open door subdivisions | 61 / 426 / 475 | 145 / 612 / 744 | 145 / 612 / 744 |
| Worker preparation, ms | 1166.733 | 1225.918 | 1204.116 |
| Main thread wait for worker, ms | 0.414 | 21.872 | 8.449 |
| Closed walk median / p95 / max, ms | 0.567 / 0.913 / 1.947 | 0.570 / 1.039 / 1.586 | 0.568 / 1.038 / 2.097 |
| First V to draw, ms | 314.415 | 287.448 | 256.404 |
| Warm reopen, median of three, ms | 35.539 | 36.396 | 37.658 |
| Explored polling median, ms | 0.044 | 0.044 | 0.045 |
| Active explored Transparent median GPU, ms | 1.676 | 1.793 | 1.605 |

All walks had 561 samples at the same poses. Each active mode requested 32/32 draws and each idle mode 0/32 at opening and after exploration. The opening retained two batches and the explored view seven. The two revised runs matched the complete discovered-set hashes at both measured poses. The extra sight and grouping work increases walk p95 by about 0.125 ms in these observations. First draw and worker wait vary with scheduling and driver state. Larger populations increase mesh construction, native knowledge size and picking work. This comparison does not establish full-dungeon scaling.

The original grouping pass built a redundant table indexed by leaf ID. The final worker binds the shared piece reference while building the existing segment index. It avoids a second hash table and second per-leaf insertion across 43,675 subdivisions / 365 sources. Only the matching visible piece is expanded during exploration. The survey skips already earned targets within a sweep. The closed map owns no viewport and there is no new idle render or save-time discovery.

## Focused verification

All new roots are directly under `main_project/tests/.runs/` with the prefix `ph-dfu-discover-` followed by the exact suffix below. Use `& ./main_project/tools/review_dungeon_automap.ps1 -Mode rendered -Stage room` for the matched view. The measured route uses `-Stage cave -CapturePerformance`. Headless scripts run via `--script res://tests/automap_<name>_cases.gd` with isolated user directories.

| Suffix | Result |
| --- | --- |
| `base` | Headless room 31 passed, measured previous model coverage and 122 → 1,394 leaves |
| `steps` | Headless 6 passed. Continuous 32-rise flight, two separate flights, inclined and yawed treads, reversed facing, short disconnected details and missing provenance |
| `owner`, `prepared_queries` | Initial headless 223 and 411 passed |
| `disclosure`, `fix-disclosure` | First partial-save reproducer failed one of 37. A known hit prevented further discovery. Check completeness after the hit. Repeat passed 37 |
| `smoke`, `room` | Headless opening 45 and rendered lower hall 48 passed. Inspection exposed the remaining lower-floor gap |
| `grazing-before-disclosure` | One of 42 failed. Distant coplanar floor incorrectly missing |
| `grazing-disclosure`, `grazing-prepared_queries` | Headless 42 and 411 passed after grazing fix |
| `final-disclosure`, `final-prepared_queries` | Headless 42 and 411 passed after skipping redundant survey candidates |
| `floor`, `cost` | Rendered 49 lower hall and 77 measured cave passed after floor assertion. First grouped timing column |
| `bound-owner`, `bound-disclosure`, `bound-prepared_queries` | Final headless 228, 45 and 411 passed. Includes versioned identities, unsupported units, short mod range, private membership, real Jolt shared-record occlusion and shared prototype isolation, protection and interrupted scans |
| `repeat`, `hall` | Final rendered 77 cave and 49 hall passed. All eight hall PNGs match the `floor` captures byte for byte after the index optimization. The hall route now earns 488 → 4,393 leaves |
| `save` | Headless writer 44 and independent reader 14 passed. The new generation restored 145 compatible subdivisions, current highlights, ordering and the entrance note. Old-scope callbacks rejected |
| `prior` | Rendered independent reader 16 passed with the previous generation from `ph-dfu-save`. Eight inputs matched the manifest. The [46-leaf map and pin](../../../main_project/tests/.runs/ph-dfu-discover-prior/automap-cold-native.png) match the previous build's cold capture byte for byte before the first exploration frame |
| `mod` | Headless mod-preview 95 passed. Installed and loose scan overrides still reach LOC with the replaced view, art and controls |

After all child processes exited, checked containment and reparse points on these 23 roots. Retained 263 files totaling 17,011,717 logical bytes. Verified 89 runtime inputs by SHA-256 in per-run archives and removed inactive runtime directories and shader caches. The intermediate `room` root keeps `result.json` in place of two byte-identical report copies. No older roots were changed.

## Player review and limits

In **Explore Privateer's Hold**, walk toward the cave door with the map closed and press **V** before and after opening the door. For existing saves, look around with the map closed to fill out previously seen surfaces. Compare the pillar hall near view and the overhead view above. The small map retains the full footprint in all cases.

Human appearance review, expanded dungeon coverage, PH-21 departure and reentry, real authored teleporters and parent milestone acceptance remain open. Comprehensive verification, broad regression and performance sweeps, and Windows debug and release exports remain **deferred, awaiting explicit user instruction and authorization**.
