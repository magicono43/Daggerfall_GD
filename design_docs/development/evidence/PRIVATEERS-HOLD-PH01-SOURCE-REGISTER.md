**Climbing feedback source treatment, 2026-12-04:** The qualified original thin-banner family now retains all source/model/visual identities while contributing no collision or support. The actual stuck-edge reproduction uses `placement-00001/record-00163` (model42510); both throne-side banner approaches and front/side pillar collar routes passed ordinary player checks. The DATA policy matches exact original model hashes and preserves doors, actions, graph targets, changed bytes and replacement geometry. See [feedback evidence](IMP-040-C1-FEEDBACK-2026-12-04.md) and [LOC contract](../../../main_project/scripts/loc/SOLIDITY.md). Earlier solidity statements below describe their recorded versions.

# Privateer's Hold — PH-01 source, regions and review routes

This register accompanies the [issued PH-01 assignment](../handoffs/PH-01-PRIVATEERS-HOLD-GEOMETRY-PROMPT.md)
and [delivery ledger](PRIVATEERS-HOLD-PH01-2026-12-03.md). Labels are review aids;
DATA/LOC source identities remain authoritative. User feel review remains open.

## Source and composition

Location `packs/classic#place-04310`: region17 /ordinal179 /location ID50049 /
map ID187853213. The published review layout is `packs/ph#privateers-hold`;
the title selects `session.scenarios:catalog#privateers-hold-geometry`, capability
`dungeon-geometry-native-v1`. It uses the normal main scene, CORE entry provider,
DATA definitions, LOC assembler, MOVE capsule and AV consumers.

| Placement | Source definition | Native grid | Models / flats / lights |
| --- | --- | --- | --- |
| placement-00001 | block-1094 / S0000999.RDB | (0,0) | 209 / 133 / 39 |
| placement-00002 | block-0917 / B0000009.RDB | (-1,0) | 21 / 8 / 5 |
| placement-00003 | block-0914 / B0000006.RDB | (0,-1) | 42 / 12 / 7 |
| placement-00004 | block-0911 / B0000003.RDB | (1,0) | 49 / 16 / 11 |
| placement-00005 | block-0920 / B0000012.RDB | (0,1) | 44 / 17 / 9 |

All 365 models use the original placed poses and shared prototypes for 137 unique
selectors. All 186 flats and 71 source lights retain their LOC bindings. The 130
non-editor flats use real decorative AV billboards; the 56 archive 199 editor
markers stay data-only. Of these, 25 are fixed-enemy, 17 random-enemy and eight
treasure markers. No source population/treasure is spawned. No rat, rat loot,
corpse or combat service is composed for this scenario.

The [pinned inventory](PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.inventory.json)
retains individual door/action/enemy/treasure/editor record addresses, parameters
and poses. The [resource manifest](../../../main_project/content/scenarios/ph_geometry_resources.json)
pins all five block payloads, the external source files and 30 texture archives.
The prior independent all-five-block bounds/normal observation is reused only
against matching MAPS/BLOCKS/ARCH3D hashes. No corpus observation is repeated.

The sole conversion remains `dungeon-geometry-metres-v1`: 0.025 m/classic unit,
2,048 units /51.2 m per block; classic +Z becomes Godot -Z. Source north-facing
opening is the explicitly authorized DFU baseline. Original-executable facing
was not verified. No source, classic installation or reference file is modified.

## Review landings and actual route status

**Explore Privateer's Hold** is the normal title action. Survey buttons on that
same title request fresh sessions through the same preparation, original arrival
intent, full capsule support/clearance, bounded correction and CORE readiness.
They are review entries, not working teleports or gameplay entrances. Return to
Title before choosing another survey. No noclip or direct actor assignment exists.

Coordinates below are the converted source anchors, **not capsule centres**.
MOVE tries exact placement, then the published bounded downward corrections.
The existing capsule is radius 0.30 m /height 1.80 m, support0.08 m, slope45°;
the published maximum correction is 0.65 m. Its actual source-floor result is
checked afresh on every entry. A failed source marker never selects another room.

| Route / title label | Source anchor | Anchor XYZ (Godot metres) | Classification |
| --- | --- | --- | --- |
| new-game-opening / Explore Privateer's Hold | placement-00001 / record-00216, source 32814, 199/8 | (12.750,0.625,-41.800) | Ordinary opening; focused actual WALK/look/cave collision course. Brick-wall/door route beyond the cave remains deferred. |
| survey-1 / Upper central hall | placement-00001 / record-00228 | (7.950,32.550,-49.125) | Checked survey landing in the source hall, facing east; further branch traversal remains unqualified. Not the source Start marker. |
| survey-2 / West galleries — B0000009 | placement-00002 / record-00027 | (-1.825,13.350,-29.325) | Checked near-socket survey; lower west geometric seam is unconditioned, but its full player route is not claimed walked. |
| survey-3 / South galleries — B0000006 | placement-00003 / record-00024 | (7.925,19.750,22.400) | Checked east-facing survey in separated source geometry; no invented route to the main dungeon. |
| survey-4 / East galleries — B0000003 | placement-00004 / record-00028 | (58.900,32.550,-40.275) | Checked east-facing survey in a detached source region; no claim that the entire block is one reachable region. |
| survey-5 / North galleries — B0000012 | placement-00005 / record-00000 | (22.825,13.325,-75.525) | Checked survey in separated source geometry; no invented connector. |

North/south labels refer to the adopted source frame, not the sign of Godot Z.
The original central 199/10 Start marker, record-00118 at
(28.375,38.975,-12.400), remains metadata. It failed the tested capsule review
landing and is **not offered** as an ordinary entry. The first west random marker
record-00000 likewise failed full capsule placement; its source role is retained.
Selecting different explicit survey anchors does not change source spawn choices.

## Separate regions preserved

The [region inventory](PRIVATEERS-HOLD-PH01-REGIONS.json) lists stable model-record
membership and bounds for **19 source model-bounds contact groups**, including
isolated decoration. This is a conservative separation register, not a navigation
graph or a room count. Groups use actual transformed model bounds and 1 mm contact
tolerance. Absence of bound contact establishes geometric separation; overlapping
bounds within a group cannot establish a usable passage.

| Review label | Stable bounds-group reference | Models | Treatment |
| --- | --- | --- | --- |
| Main source complex | bounds-group-placement-00001-record-00010 | 246 | Contains opening and central/west survey anchors. No assertion that all internal rooms connect or that closed leaves can be crossed. |
| South detached galleries | bounds-group-placement-00003-record-00002 | 19 | Survey-3; preserved source placement and separation. Not repaired or linked to the main socket routes. |
| East detached galleries | bounds-group-placement-00004-record-00013 | 20 | Survey-4; separate from the block's main socket branch. Source placement and separation are preserved. |
| North detached galleries | bounds-group-placement-00005-record-00002 | 16 | Survey-5; preserved source placement and separation. Not repaired or linked to the main socket routes. |
| Other source groups | Remaining explicit groups in the region inventory | 64 | Unwalked source geometry, including small border rooms/caps and isolated pieces. Membership and identities retained; no invented player/non-player function. Further classification is PH-02 work. |

The user's direction explicitly permits deliberately disconnected regions. No
block moves, new connectors, wall carving or one-connected-map requirement is
introduced. A border block contains more than its socket branch; grid adjacency
does not make its detached portions traversable. Checked survey access is kept
distinct from ordinary walked routes and intended door-blocked connections.

## Explicit intended seam register

Eight socket pairs are selected from matching **source corridor models and their
observed bounds**, not merely placement adjacency. Endpoint paths extend64 source
units into each side. Published envelopes are24×72×24 source units
(0.60×1.80×0.60 m), support depth 8 units (0.20 m). LOC checks matched end poses,
opposed normals, continuous triangle coverage and actual swept Jolt clearance.
This qualifies the declared envelope, not stairs elsewhere or a full motor route.

Central source socket axes: upper floor 32.0 m /native Y-1281 at lateral640;
lower floor 12.8 m /native Y-513 at lateral1408. The 0.025 m source path offset
above each floor is within the declared support depth. Both endpoint local paths
and retained door conditions are in the replaceable review layout.

| Connection | Source boundary | Required inactive door condition |
| --- | --- | --- |
| seam-2-upper | central X0 ↔ placement-00002 X2048 | placement-00001/record-00072 |
| seam-2-lower | central X0 ↔ placement-00002 X2048 | None; envelope clear, full motor course pending |
| seam-3-upper | central Z0 ↔ placement-00003 Z2048 | placement-00001/record-00039 |
| seam-3-lower | central Z0 ↔ placement-00003 Z2048 | placement-00001/record-00183 |
| seam-4-upper | central X2048 ↔ placement-00004 X0 | placement-00004/record-00005 |
| seam-4-lower | central X2048 ↔ placement-00004 X0 | placement-00004/record-00042 |
| seam-5-upper | central Z2048 ↔ placement-00005 Z0 | placement-00005/record-00001 |
| seam-5-lower | central Z2048 ↔ placement-00005 Z0 | placement-00005/record-00014 |

Conditions exclude only the named door from the **preparation probe**. All 58 door
leaves remain rendered and solid in play. There is no duplicate suppression or
open-looking door policy. No overlapping candidate-door conflict was detected in
this composition. Deliberate separation is valid; an authored malformed required
edge/resource still rejects the candidate and preserves current geometry.

## Deferred doors, mechanisms, exit and markers

All 58 DOR records retain their individual source identities in the pinned inventory
and LOC `pending_door_bindings`. They are static/closed, not unlocked or operating.
Central record-00284 /source 17128 /model 55005 retains raw lock0x10; the documented
DFU lookup interprets that as2, but no lock owner or gameplay interpretation is
enabled here. Ordinary/secret doors, lockpicking and bashing remain PH-03/04.

| Stable record (placement-00001) | Model / selector | Raw action | Source target | Current treatment |
| --- | --- | --- | --- | --- |
| record-00102 /12767 | 58008 /R1X | 0 | -2 | Source no-action metadata |
| record-00230 /27861 | 41042 /XXX | 8, axis 4, duration 34, magnitude 472 | -2 | Rotation-node binding, inactive |
| record-00231 /27790 | 41020 /XXX | 30 | record-00230 | Activation-node binding, inactive |
| record-00301 /32273 | 61027 /C0Z | 8, axis 5, duration 18, magnitude 144 | record-00304 | Rotation-node binding, inactive |
| record-00303 /32131 | 41123 /XXX | 1, axis 4, duration 104, magnitude 224 | -2 | Translation-node binding, inactive |
| record-00304 /32083 | 72019 /LXG | 1, axis 4, duration 104, magnitude 224 | record-00303 | Translation-node binding, inactive |
| record-00371 /19568 | flat206/2 | **unknown27**, flags3, magnitude 4, sound31 | raw -2 | Non-executing `unused_action`; no executable outgoing link |

Known graph edges remain validated and unchanged. This source has no exceptional
known motion axes; the existing exceptional-axis retention policy is unchanged.
Appearance of flat206/2 does not execute its unknown action. Exact visible
lever/throne/moving-wall correspondence, timing, rideable support, interruption
and owner state are PH-05/06 work, not guessed from a model name.

The cave199/8 binding remains an opening/entrance candidate with its original
source purpose. The exterior return projection still names
`packs/classic#place-04310 /placement-00000`, with the exact exterior doorway
binding and traversal pending. The explicit exit candidate **PH-EXIT-01** is
`placement-00001/record-00172`, source address 22663, model 70300 /`EXT`, source
position `[1113,-1538,457]`, rotation `[0,-768,0]`; converted origin
`[27.825,38.450,-11.425]`. The matching independent observation pins its 1.25×2.25 m
face and model hash. DFU `RDBLayout` names70300 as `exitDoorModelID` and gathers
its static-door metadata. This establishes a source exit-surface candidate, not
an operating exterior transition or a qualified player route in PH-01. The exact
visible stone arch/frame association and exterior landing remain deferred. No
replacement exterior destination is invented. Other199/8, /10, /11, /18, /19, /20 roles remain individually recorded;
their images do not create quest/item/population authority.

## Presentation and provenance policy

All materials use existing DATA classic resources and LOC palette resolution,
then the normal AV Classic/Enhanced paths. The 130 decorative flats use explicit
frame sequences, source header size/scales and centre pivots. The 32 additional
profiles supplement the existing210/0 profile; archive 199 is never a scenery
selector. DFU `MeshReader.GetBillboardMesh`/`BlocksFile.ScaleDivisor` support the
size adjustment, and `DaggerfallBillboard` supports12 fps for archive 210 and 5 fps
for other animated flats. Single-frame records remain static. These are
replaceable appearance definitions under shipped→MOD→loose precedence.

Classic bytes remain external under the installed game's source license. The
reference interpretation comes from pinned DFU1.1.1 (MIT); per-file hashes,
source header dimensions/scale and attribution are included with each profile.
No new native adapter, library, decoder or toolchain is introduced.

Lighting is the existing bounded ambient plus carried inspection light, with a
DATA lighting override checked through the real consumer. The 71 source lights
remain records; PH-01 does not turn them into71 dynamic lights, hazards or torches.
No source action, NPC attack/pain, loot or rat audio is activated. Existing MOVE
feedback, HUD, camera, pause/settings and return/load use their normal consumers.

## Human review route

1. Open the normal project and choose **Explore Privateer's Hold**. Look around
   the textured cave, walk into its solid boundaries, and judge scale and feel.
2. Pause; open Settings, Resume, then Save. Return to Title and Load that fresh
   geometry save. Review the matching preview when a renderer is available.
3. Return to Title and use **Survey: Upper central hall** and each border survey.
   South/North samples intentionally inspect detached geometry. Each starts a
   new review session and validates the actual capsule before revealing it.
4. Use Pause to see route identity and current physical coordinates. Judge the
   spaces, textures and movement. Closed doors and inactive mechanisms are
   expected; report any unexpected wall, seam, missing face or unusable landing.

Representative captures and exact focused results are linked from the delivery
ledger. User acceptance, broader PH-02 traversal, later dungeon systems and M3
remain separate. Comprehensive verification, corpus sweeps and Windows exports
are deferred awaiting explicit instruction and authorization for their scope.

## PH-28 climbing source witnesses, 2026-12-03

The ordinary passage/door route reaches the giant staircase room without a survey spawn. Its two tested solid shaft records are `placement-00001/record-00043` and `placement-00001/record-00244`, model74009. Their source bounds are respectively P(22.28066,13.69727,-18.77363) S(2.794336,18.95547,2.398634), and P(22.88066,13.74727,-34.79863) S(2.794336,18.95547,2.398632), in Godot metres. Player courses climb from their actual plinths to Y20, release and re-grab in air, then wrap both ways around Y19.0 (with diagonal excursions), reverse, idle, descend and walk off the plinths. A detached contact probe alone is not player qualification.

The first shaft's separate plinth `record-00044`, model72019, has bounds P(22.1,12.85,-19.1) S(3,0.8,3). Its bevel and 0.04727m base-height separation require actual support-strip and complete up/in capsule witnesses; no per-record climb path or source mutation is used. The maintained course records the actual admitted transition points. The real rappel ledge is around (36.15791,24.5354,-31.91358), backward departure axis(0,0,-1), with lower source floor around Y12.8. See [C1 execution](IMP-040-C1-2026-12-03.md) for final code/input hashes, results and limits.