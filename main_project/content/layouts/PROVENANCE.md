# Layout metadata provenance — IMP-010 increment 2

**PH-21, 2026-12-20.** The [bounded crossing](../scenarios/DUNGEON_CROSSINGS.md)
uses original CUSTAA30.RMB and S0000999.RDB records. The
[geometry evidence](../../../design_docs/development/evidence/PH-21-DOORWAY-GEOMETRY-2026-12-20.md)
records source hashes, transforms and the replaceable Start policy. The
temporary playable extent, authored site pairing and reset rules are project
data. Exterior layout coordinates use DFU's 1×1 CUST block origin under
the [DFU MIT license](DFU_LICENSE.txt). Original assets remain external.

**PH texture correction, 2026-12-03:** PH's fixed raw-archive identity palette
is replaced with the location-seeded table 119→23,120→22,122→19,123→22,124→20,
168→368 and temperate mesh 74→374 through existing DATA context fields. Dungeon-header seed 50050 (exterior ID 50049),
woodland 231 and exact classic/DFU source hashes are recorded in the
[observer output](../../tests/ph_texture_observation.json) and
[focused ledger](../../../design_docs/development/evidence/PRIVATEERS-HOLD-TEXTURE-POLISH-2026-12-03.md).
Original assets remain external/read-only; DFU 1.1.1 interpretation is MIT.
All bindings stay replaceable through the normal MOD/loose pipeline. Geometry,
collision, source record identities and gameplay are unchanged.

**IMP-042 D1, 2026-12-03:** `content/loc/mechanism_profiles.json` and
`mechanism_layouts.json` add replaceable DFU 1.1.1 MIT interpretations and project
policy without changing classic/reference bytes. The [D1 ledger](../../../design_docs/development/evidence/IMP-042-D1-2026-12-03.md)
pins source hashes, 58 independent DOR bindings, raw0x10→difficulty 2 at 284,
Direct231→Rotate230 and deferred lift301→304→303. Exact record/model-payload
guards admit 230's authored sweep through fixed bookcases 232/233; other solids
still obstruct. Static peer/player collision is retained. `DAGGER.SND` source
hash joins the selected PH resource manifest for actual door/control cues.
The upper-hall survey now uses actual source decorative flat 274, outside the
concealed closet; a separate guarded flat 218 lock-review landing uses explicit
validated full-capsule offsets. Stock Explore's source arrival is unchanged.

**PH-01, 2026-12-03:** The new authored composition in
`content/scenarios/ph_geometry_layout.json` preserves the five pinned
`place-04310` placement/block/record identities under a distinct review layout.
The source profile and classic layout remain unchanged. Its explicit socket
associations and guarded review flats use the independent matching source
observation; no new classic importer or conversion is introduced. Resource
manifest and decorative profiles preserve file hashes, header dimensions/scales
and DFU MIT interpretation; original game bytes stay external under their own
license. DFU north-facing opening is authorized, not original-executable verified.
Doors/actions/population remain deferred. See the
[source/region/route register](../../../design_docs/development/evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md).

Selected source: explicit `C:/Games/Daggerfall/arena2` BLOCKS.BSA and MAPS.BSA.
Source lengths/hashes, complete archive directories and independent structural
pins are in `tests/layout_source_observation.json`. No classic block/map payload
is shipped or modified. `profile.json` contains explicit edition identities,
source addresses/hashes and qualification metadata, generated once by the
GDScript authoring tool, which refuses an existing output. Unknown editions do
not receive inferred mappings. This profile was user-accepted with increment 2 at `e324d54` on 2026-11-22.
The increment-2 profile SHA-256 was
`a2e629e5d085b3d0ed58f3c17958f4accec4910e9204b6967203ab55af717b75`.
It preserves all 1,295 initial block, 615,448 reserved object-record and 85,690
placement keys, adds 9,005 explicit building keys, and records stricter unsupported
axis qualification without deleting their reserved keys. Deterministic rebuilding
uses the existing pinned identity ledger rather than reallocating by source order.

Format and consumer evidence: read-only DFU 1.1.1 snapshot API/BlocksFile.cs,
DFBlock.cs, MapsFile.cs, DFLocation.cs, Utility/RMBLayout.cs, RDBLayout.cs,
Internal/DaggerfallInterior.cs (door-resource IDs) and API/TextureFile.cs
(transparent/literal-run frame encoding).
DFU's MIT license is included as DFU_LICENSE.txt. Code is a separate GDScript
implementation. PROJECT-DATA-D01 authorizes this source choice. No source
correction, Unity motor scale, door placement offset, Orsinium overlap adjustment,
smaller-dungeon generation, action execution or runtime state is adopted.

Recognized structural door tags follow DFU's explicit tags and 72100 exception.
RMB door styles 0–4 map explicitly to model IDs 9000–9004; invalid styles reject
instead of using DFU's modulo fallback. No model-origin correction is adopted.
Unresearched required action kinds reject; unsupported RDI/FOO entries remain
inventory records. Raw unused fields are retained instead of guessed gameplay.
Unknown required action axes also reject; DFU's special TRP/LID/WHE runtime
rotation hacks are not applied. MAPS named-building pools remain separate raw
inputs, not automatically assigned by type/enumeration order to durable buildings.

The user explicitly authorized the required media decoder extension on 2026-11-22.
`classic-texture-transparent-runs-v1` is qualified against TEXTURE.210's 30 records /
83 frames using independent pixel hashes/extents. Raw offsets, dimensions, flags,
scale and unused bytes remain preserved. No classic texture image is shipped;
only source metadata/hash/numeric observations and project-authored PNG fixtures
are used. The rendered index-grayscale preview is diagnostic, not original color
or animation timing qualification. See scripts/data/LAYOUT_INPUTS.md and
MEDIA_DECODERS.md for format boundaries and named real-owner gates.

## IMP-061 increment-1 geometry annotations

`dungeon_assembly.json` is project-authored structural metadata for the exact
observed `place-00032` (Ruins of Cyeghtan Manor) edition. It contains fourteen
explicit connection declarations and input guards, not classic geometry bytes.
`tests/dungeon_source_observation.json` records source file/block/model hashes,
stable placements/records and independently computed transformed dimensions and
plane vectors. The read-only observer is `tools/observe_dungeon_assembly.py`.
Source edition is identified by hashes, not an unverified retail-version claim.

The shared geometry scale is now deliberately 0.025 metre per source layout unit,
with explicit Godot frame/angle/winding rules in `scripts/loc/DUNGEON_ASSEMBLY.md`.
This supersedes the earlier DATA-only absence of engine conversion; it adopts no
motor size, placement correction, world rebase threshold or source-file mutation.
DFU's MIT-licensed `RDBLayout.GetModelMatrix`/`MeshReader` remain behavioral evidence;
the included DFU license is retained. No new third-party code/library is introduced.

All source doors in the fixture remain present. No DFU 1.4-unit or enumeration
order duplicate rule is adopted. Synthetic authored duplicate relationships and
project-authored GLB stair geometry qualify owner interfaces, not a universal
classic correction. Actual action/QUEST/SAVE state and actor placement remain
unavailable. Initial candidate `place-00016` was explicitly rejected for a solid
proposed seam; its failed evidence is retained rather than substituted at runtime.

## IMP-061 increment-2 palette/environment annotations

`dungeon_context.json` is project-authored, source-guarded metadata for the same
place-00032 edition. Baseline slots 119/120/122/123/124/168 and explicit climate
archive groups follow DFU DaggerfallDungeon/DungeonTextureTables/MapsFile (MIT;
DFU_LICENSE.txt retained). Slot 74 climate bindings are explicit data. Default
classic six-slot mapping is retained; opt-in selection deliberately uses stable
SHA-256 of destination identity/climate/configuration/definition, rather than
DFU's historic site seed algorithm or exact vanilla values. Pools and overrides
remain replaceable through normal layout contributions. No source file changes
or classic pixel payloads are shipped.

`tests/observe_dungeon_context.gd` independently reads raw source bytes for
model67019 UVs/planes, texture120/123 record3 RGBA hashes, PAL.PAL and complete
file hashes, source environmental markers and transformed geometry/probes.
Flat199/10 sound/magnitude interpretation follows DFU DaggerfallBillboard.Start;
source sound zero is absence10000, otherwise native height=-8*sound. Treasury
role S0000161 follows DFU PlayerEnterExit.SpecialAreaCheck and is guarded by exact
block SHA. Its metadata also declares water7.2m; W0000000 declares12.4m.
S0000040 declares castle and dry sentinel. These are deliberately isolated
supported real-block test layouts, not automatic extents for the full corpus.
Native extents/anchors/consumer-use declarations and test PNG/bridge are project
authored. Classic UV pixel units and opaque model palette-index-zero handling
follow DFU MeshReader/DaggerfallMesh. No new library or copied implementation
source is introduced. See the increment-2 evidence for editions and limits.

## IMP-061 increment-3 marker and unknown-action metadata

User-authorized PROJECT-DATA-D02 preserves all unknown vanilla action bytes as
non-executing `unused_action` metadata, with pending gameplay-owner readiness.
The full independent corpus observes 13 records: 27x6,32x4,100x2,50x1. No behavior
is guessed and no source payload is changed. Known actions retain required-link
validation; malformed extents, required axes and resource failures still reject.
The DFU enum names these Unknown 27/32/50/100 and its inspected dispatcher has no
handlers for them. Existing retained DFU MIT licensing applies to that read-only
source evidence; implementation is separate GDScript.

The first unknown-action extension's layout profile SHA-256 was
`fd562348b60af17df54ddbe33b393fcd239aeb3e9b6e2bd1d1aaa844ac9ff00f`.
All previous identities/buildings/placements are unchanged. Twelve newly supported
blocks receive 3,350 explicit new record keys (618,798 total reserved object keys).
The one-time authoring flag `--allocate-newly-supported-actions` permits allocation
only for previously empty ledgers rejected for unknown action interpretation,
under the exact pinned source edition; other missing identities still reject.
At that stage qualification was 920 RMB/178 RDB, with nine RDB axis rejections.
The following user-authorized axis extension supersedes those rejections.

### Exceptional motion axes — 2026-11-23 follow-up

All 187 original RDB blocks now structurally decode. Independent source inventory
finds 11 exceptional rotation/translation axes across the nine formerly rejected
blocks. DFU `RDBLayout.GetRotationActionVector` special-cases TRP/axis-13 to
NegativeX, magnitude 400 (raw magnitude 392 retained); both generic vector helpers
leave unrecognized axes at zero motion. These are interpretation annotations,
not running actions. Known action kinds/links remain intact and gameplay-owner
readiness remains pending. No blanket axis masking or invented motion is used.
The same retained DFU MIT license covers source evidence; recreation code is
separate GDScript. Source data is unchanged and annotations follow the resolved
classic definition; externally replaced authored records retain their own rules.

Current profile SHA-256:
`1856fd83d96f96505091b540e9c3d78ffb9e5be8b9fa96a670860770f1f86b23`.
All 618,798 prior object keys and all building/location/placement identities are
preserved. Only N0000007's formerly empty ledger receives 307 new record keys
(619,105 total). `--allocate-newly-supported-axes` permits this only for an empty
ledger whose prior diagnostic was the specific unsupported-axis rejection, under
the exact source hashes. Eight other blocks already had reserved record keys.
Qualification is now 920 RMB/187 RDB; RDI auxiliary entries and the extensionless
entry remain non-layout data. Full RDB corpus coverage is maintained by
`classic_action_axes_audit.gd` and `classic_unknown_action_audit.gd`.

`dungeon_arrivals.json` contains explicit project-authored, replaceable route,
landing/facing and exterior-context annotations for Cyeghtan and Privateer's Hold.
It ships numeric metadata, IDs/hashes and provenance, not classic payload bytes.
The existing 0.025-metre frame is reused. Independent complete marker observations,
Privateer's Hold's five original placements/365 model bounds and cave model60200
floor witness qualify the source geometry inspection. They do not certify full
story connections, actor clearance, exterior geometry or gameplay entry.

Privateer's Hold's cave anchor is source199/8 at [510,-25,1672] in S0000999.RDB,
placement-00001/record-00216, converted [12.75,0.625,-41.8]. The user specifically
allowed DFU north-facing as a documented baseline difference. No original-executable
facing/behavior verification is claimed; source flats contain no orientation.
Ordinary baseline north-facing is explicit authored policy. Exterior mappings
currently resolve only the verified MAPS exterior layout/placement context;
static-door association/geometry/traversal remain pending IMP-013/025.

## IMP-013 increment-1 location assembly, 2026-11-23

`location_assembly.json` is a project-authored replaceable annotation, guarded by
the pinned BLOCKS/MAPS/ARCH3D edition. It selects `place-00001` / `TVRNBS04.RMB`,
its original scoped buildings/records, and explicit desert terrain archive 2.
No classic/reference files or identity ledger are modified. The independent
observer is `tools/observe_location_assembly.py`; complete hashes/vectors are
`tests/location_source_observation.json`.

Read-only DFU evidence: `RMBLayout.AddModels/AddProps/AddBlockFlats`,
`MeshReader.GetSimpleGroundPlaneMesh`, `TextureReader.GetTerrainTilesetTexture`,
`ImageProcessing.RotateColors/FlipColors`, `DaggerfallInterior.AddModels` and
`Arch3dFile.UVunpack`. The existing adjacent DFU MIT license applies. The generic
pre-905 first-three packed-UV correction retains encoded source tuples and exposes
its named profile. Misc-prop offsets and type-3 interior bottom alignment are
documented baseline interpretations. This adopts no new library/toolchain.

Full WORLD terrain/climate, source named-service/door-pool pairing, entry/exit
mappings, MOVE placement, actor/action state and SAVE compatibility remain pending.

User visual review follow-up: the ground image orientation now explicitly composes
`BaseImageFile.GetColor32` bottom-up upload with the tile shader flag matrices,
while DATA retains top-left-first images. Source bytes, tile positions, identities
and collision are unchanged. See the IMP-013 ground-UV follow-up evidence.

## IMP-013 increment-2 doorway annotations, 2026-11-23

`location_assembly.json` includes four source-guarded explicit doorway pairs
for place-00001 / TVRNBS04.RMB. The complete schema, independent source vectors,
model/record/payload guards, 0.15 m panel separation, marker roles and authored
inward-facing/outward-anchor interpretation are documented in
[LOCATION_DOORWAYS.md](../../scripts/loc/LOCATION_DOORWAYS.md). The maintained
observer is `tools/observe_location_doorways.py`; its separate observation file
preserves the accepted increment-1 observation unchanged. Existing DFU MIT
licensing and classic-data provenance apply; no source/reference bytes changed.
The 2026-11-24 tavern follow-up adds the front/rear pairs and an entry-only alias
from courtyard plane41 to rear landing00271 / exit00203 / exterior plane46.
The alias follows the user's observed DFU entry and immediate return at door #3;
it is an explicit replaceable compatibility choice, not a source geometry repair
or original-executable claim. Exact source model/payload/pose guards still apply.
Geometry and original marker positions/roles are unchanged. There is no runtime
nearest-marker fallback or invented MAPS association. Marker/door anchors do not certify actor
clearance, committed placement, gameplay readiness or original executable facing.

## IMP-013 increment 3 placement profile

`placement.json` is project-authored, replaceable engineering data for the
standing doorway slice. Its 0.30 m radius/1.80 m capsule fits the independently
observed 1.25 × 2.25 m classic aperture. Units are metres/degrees; the 0.025 m
step follows the common classic unit. No DFU controller offsets, third-party
code or original-executable gameplay policy were copied. Complete layout
`placement_policy` replacements use existing MOD/loose precedence. Source
markers and accepted source geometry/UV conversion remain unchanged. See
`scripts/move/PLACEMENT.md` and increment-3 execution evidence for qualification.
