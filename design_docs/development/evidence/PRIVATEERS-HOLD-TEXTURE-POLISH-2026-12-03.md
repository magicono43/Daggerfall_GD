# Privateer's Hold — source texture-table correction

User-requested appearance pass, 2026-12-03. Started **17:06:48 EST (UTC−05:00)**
at clean HEAD `0e0c44c` after D1 was committed by the user. The user reported
incorrect wall/door/floor/ceiling imagery. Investigation and focused repair are
authorized; comprehensive checkpoints and exports remain deferred. Estimate was
20–40 minutes. Changes remain uncommitted for user review.

## Finding and source trace

PH-01 authored an identity mapping for dungeon texture slots 119/120/122/123/124/
168. That selected raw model archives instead of Privateer's Hold's resolved
dungeon table. This predates D1 door operation. The existing DATA→LOC→AV path
already supported the correct substitutions; no shader, mesh or climate-owner
repair was needed.

Pinned DFU 1.1.1, MIT:
`DaggerfallDungeon.UseLocationDungeonTextureTable` identifies PH as a main-story
dungeon (`187853213`) and normally calls `RandomTextureTableClassic` with its
dungeon header `LocationId`, even when general climate variation is enabled.
Forced climate/alternate modes 2/4 are separate explicit DFU choices. This pass
adopts its normal main-story baseline rather than adding those settings.

`DungeonTextureTables.RandomTextureTableClassic` combines that seed with the
local climate to choose five archives, plus the sewer family. PH's pinned
`MAPS.BSA` location is region 17 /ordinal 179 /stable `place-04310`, seed 50050,
pixel [109,158]. Aligned `CLIMATE.PAK` sample [110,158] is woodland 231. The
independent observer reproduces DFRandom draws 29809/1548/11675/10363/3991,
using the classic offset selection (including its invalid-offset 2→4 rule when applicable). The six effective archives are:

| Original model slot | Previous | Correct baseline |
| --- | --- | --- |
|119|119|23|
|120|120|22|
|122|122|19|
|123|123|22|
|124|124|20|
|168|168|368|

`DaggerfallMesh.SetDungeonTextures` applies the table to standalone meshes,
including action doors; it preserves each material record. The same
`ApplyTextureTable` maps mesh archive 74 to 374 for PH's temperate base type 300.
That explicit additional binding is also adopted. Other archive/record bindings
retain their source assignments. There is no unique PH-only bitmap library:
these are ordinary classic archives selected by PH's location-derived table.

The read-only [observer](../../../main_project/tools/observe_ph_textures.py) and
[pinned observation](../../../main_project/tests/ph_texture_observation.json)
record the source-file hashes and exact DFU file hashes/functions, seed, pixel,
climate, draws and mapping. Source/reference files remain untouched; original
assets remain external under their existing license. No gameplay RNG is used
by this observation or presentation selection. No original-executable/runtime
DFU comparison or exact-vanilla parity is claimed.

The offset directory is keyed by **exterior ID 50049**. The seed is the distinct
embedded **dungeon RecordElement.Header.LocationId 50050**, at payload-relative record offset 10578,
header offset 10594 +33. Header+41 independently links back to exterior 50049.
An initial development observer incorrectly reused the directory/exterior ID;
its first two courses passed against that mistaken expected table. Final source
review exposed the error before delivery. Those reports/captures remain
superseded development evidence; they do not qualify the corrected table. The
observer now reads/checks both fields explicitly and maintained runtime checks
pin their distinct roles. Corrected source data and both focused courses were
rerun; final evidence below supersedes the first seed attempt.

## Repair and mod support

Only `content/scenarios/ph_geometry_layout.json` changes production selection:
the six-slot `context.baseline` and additional `context.override[74]`.
The story palette remains fixed/variation-ineligible. Values stay in the
existing replaceable DATA definition with shipped→MOD→loose precedence; there
is no new PH-name branch in LOC/AV or runtime random algorithm. The source
resource manifest pins new selected archives 019/020/022/023/368/374 and climate input.

Stable layouts, placements, records, model resources, UVs, geometry/collision,
doors/locks and gameplay owners are unchanged. Current appearance/context
identity is rebuilt normally; existing native compatibility checks remain in
force. A fresh save/cold-load course checks the corrected current context,
rather than migrating or overriding an incompatible older content definition.

The maintained `ph-textures-v1` course enters the ordinary game, checks actual
model-atlas regions against the selected decoded-archive receipts and original
UV dimensions, reviews the cave/hall/door areas, exercises real door Info, and
publishes/cold-loads one current native generation. It records complete
five-block composition and does not launch the broader geometry/door courses.
The existing geometry runner gains only an explicit `-Focus textures` path;
its default geometry course remains available. Startup's fixture routing selects
the new cases only for that fixture. No production fixture/provider is substituted.

## Headless focused check

`& ./main_project/tools/verify_ph_geometry.ps1 -Mode headless -Focus textures -TimeoutSeconds 180`
passed **59 writer / 35 independent cold-reader assertions**. Evidence:
[writer](../../../main_project/tests/.checks/ph-textures-headless-c2390f04e9ef4a0687075907f175933d/texture-review-result.json),
[reader](../../../main_project/tests/.checks/ph-textures-headless-c2390f04e9ef4a0687075907f175933d/reader-result.json),
[source identity](../../../main_project/tests/.checks/ph-textures-headless-c2390f04e9ef4a0687075907f175933d/source-identity.json).

## Rendered focused check

`& ./main_project/tools/verify_ph_geometry.ps1 -Mode rendered -Focus textures -TimeoutSeconds 180`
passed **63 writer / 37 independent cold-reader assertions**, on Godot
`4.7.2.stable.official.ed1daf0bf`, D3D12 Forward+ / Intel UHD630. Evidence:
[writer](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/texture-review-result.json),
[reader](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/reader-result.json),
[source identity](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/source-identity.json).
Both modes use the same immutable source-identity SHA-256
`fea4bf3848429976208887838a7b24ffd9921c6382254bec821d48ef9c9339f0`.
Only the existing host root-certificate-store diagnostic is excluded by the
runner; no script or other engine errors occurred.

Actual rendered opening, upper-hall and locked-door views were inspected. Walls
now use tan masonry, the hall has dark stone flooring, and door imagery follows
the same resolved table. The source-cave rock imagery/remaining source materials
retain their intended bindings. Test labels identify the view; ordinary game UI
is unchanged. Reviewed captures:

| View | Before | Corrected |
| --- | --- | --- |
| Opening | [D1 opening](../../../main_project/tests/.checks/ph-doors-rendered-d7026d63522b4586907592c71f68bafb/ph-opening.png) | [Opening](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/textures-opening.png) |
| Upper hall | [D1 hall](../../../main_project/tests/.checks/ph-doors-rendered-d7026d63522b4586907592c71f68bafb/ph-survey-1.png) | [Hall](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/textures-hall.png) |
| Physical door | [D1 source-door area](../../../main_project/tests/.checks/ph-doors-rendered-d7026d63522b4586907592c71f68bafb/ph-survey-lock.png) | [Door](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/textures-door.png) |
| Native preview | Different prior appearance is historical | [Current generation preview](../../../main_project/tests/.checks/ph-textures-rendered-9a297b8b211a4bf4b72bcf781282a3ed/ph-saved-preview.png) |

The before and corrected opening/hall retain their source landing definitions;
the door views have different camera directions and are area/theme comparisons.
For direct review, use ordinary **Explore Privateer's Hold**, or the labelled
**Upper central hall** / **Physical lock** survey entries. The fast command above
reproduces the scoped previews without running the full door or geometry course. Restart the ordinary game before judging this DATA baseline; an already-published running session retains its locked content generation.

Each live context checks 478 unique real model-atlas bindings against resolved
pixel receipts and original UV sizes. All 365 model instances, 137 prototypes,
69 physics bodies and 9263 triangles remain. Actual source image reads are 99
(previous D1 identity-palette observations were 81); the existing per-preparation
cache handles the additional selected images. Headless assembly measured 0.822560 s. Initial rendered assembly measured 2.831698 s; subsequent hall/door preparations measured 1.118603 /1.099586 s. Full-layout content preparation measured 24.668261 s headless /24.996636 s rendered.
These are scoped full-layout observations, not a new budget or broad benchmark.

## Scope and retention

The existing D1 captures preserve the original reported appearance, especially
the opening cave and upper hall. They are before evidence, not rerun or relabelled
as corrected images. Only the four completed task-owned `.checks/ph-textures-*`
roots were cleaned after both owned launchers returned and their PIDs were absent.
Absolute contained/no-reparse paths were checked. Unique native/settings/override
inputs were archived and every entry verified by size/SHA-256 before deletion;
292,400 logical bytes of isolated runtime storage/cache were removed. Allocated
bytes were not measured and this is not a claimed disk-savings figure.
Reports, logs, source/fixture identities, captures, native expectations and
verified recovery archives remain. The [cleanup record](../../../main_project/tests/.checks/ph-textures-cleanup.json)
and per-root `CLEANUP.json` document the exact inputs/removals. No copied build,
export, source corpus or `.runs` inventory was created or traversed.
Comprehensive/broad regression/integration/platform sweeps, exports, other polish
passes, full PH/task acceptance and future gameplay integrations remain deferred.
User approval of the appearance remains separate from these technical checks.

## Changed files

- Production DATA: main_project/content/scenarios/ph_geometry_layout.json and ph_geometry_resources.json.
- Source observation: main_project/tools/observe_ph_textures.py and main_project/tests/ph_texture_observation.json.
- Focused cases/launching: main_project/tests/ph_texture_cases.gd; the small hook in tests/ph_geometry_cases.gd; fixture selection in scripts/startup/startup_shell.gd; and tools/verify_ph_geometry.ps1 (last three relative to main_project/).
- Documentation: this record, PH recreation review, IMP-024 progress, layout provenance and AV world-presentation notes. No dependency, toolchain or native adapter changed.

## Delivery

Corrected-source observation, focused headless/rendered and independent cold-load
checks, visual review and task-owned cleanup are complete. All 413 executed
runtime/test input hashes still match the delivered source. `git diff --check`
and all21 added/changed local document links pass. A full-file link scan also
noticed the pre-existing missing `IMP-024-INCREMENT-2-PROMPT.md` historical link;
that unrelated historical text was not rewritten. Changes remain uncommitted.
User appearance acceptance, other polish and broader/export gates remain open.

Completed **2026-12-03 17:29:55 EST (UTC−05:00)**, from17:06:48 EST.
