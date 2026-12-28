# Seasonal exterior presentation · December 28

## User acceptance

On December 28, 2026 the user confirmed the seasonal exterior presentation
follow-up complete through `c6947f8d`. This records acceptance on the
existing evidence. No new runs. [M3](../MILESTONES.md#m3) remains open
for the user's playtesting and fixes.

## Before implementation

Working tree on 78e94440 plus the IMP-035 acceptance and M3 review.
Rendered town-fast-writer at ph-crossing-rendered-32599eec1b52448c9cfe6197fae8f038
passed 120 assertions. Godot 4.7.2 ed1daf0bf, D3D12 Forward+, Intel UHD 630,
60 FPS limit, normal captures, isolated profile, DATA opening, fixed seed.
Entry 4,682,509 µs, preparation 15,550,304 µs, peak 93,804 µs.

Compare the same writer after integration. Rebuilding a host per season would
repeat geometry, collision registration, settlement placement and validation
for every resident, also risking contact loss. Instead keep support and UVs,
share decoded variants by current content and source, and stage visual changes
only at placement and committed season changes. Compare one and multiple bank
selections, repeat use, idle work, retirement and failed updates. No full
qualification or exports.

## Scope and sources

[Assignment](../handoffs/M3-SEASONAL-EXTERIOR-PRESENTATION-PROMPT.md) ·
[Authoring guide](../../../main_project/scripts/av/WORLD_PRESENTATION.md#seasonal-exterior-art) ·
[Cases](../../../main_project/tests/seasonal_cases.gd) ·
[Stock selections](../../../main_project/content/av/exterior.json)

This post-PH follow-up leaves all eighteen M3 acceptances intact. No
change to physics, geography, calendar units, weather draws, gameplay
permissions or SAVE schema. No automatic acceptance or M4 work.
PH-25, joint M3 checks, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps, Windows
debug/release exports and qualification remain **deferred, awaiting
explicit user instruction and authorization**.

Under PROJECT-DATA-D01 use the pinned DFU 1.1.1 source interpretation
([MIT](../../../main_project/content/geography/DFU_LICENSE.txt)).
Images come from the user's external classic TEXTURE files and PAL.PAL,
read only at runtime. No classic images ship in this change. Source paths
below are relative to `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/`.

- `Scripts/Utility/DaggerfallDateTime.cs` groups months. The corresponding
  stock starts are 331, 61, 151 and 241 in winter-first order. Use the
  most recent inclusive resolved TIME start around a 360-day year, including
  arbitrary distinct day numbers. The calendar owns the date even indoors.
- `Scripts/API/MapsFile.cs`, `API/DFLocation.cs`, `Terrain/TerrainMaterialProvider.cs`,
  `Terrain/StreamingWorld.cs`, `Utility/RMBLayout.cs` and
  `Utility/ClimateSwaps.cs` give the ten combinations tabulated in the
  assignment. Follow the streamed terrain and its embedded settlement tiles.
  The separate DFU ground-plane increment is inappropriate in the desert.
  MountainWoods has mountain terrain and temperate buildings. Preserve DATA's
  west-column correction, published coastal samples and missing political
  regions. No DFU runtime dilation. Keep project terrain fitting, shore rules,
  deterministic anchors and weighted repeats. DFU `TerrainNature` uses
  records 1 through 31. We retain host record weights where present.
- `Internal/DaggerfallLocation` → `DaggerfallMesh.SetClimate` →
  `MaterialReader.ChangeClimate` → `ClimateSwaps.ApplyClimate` uses the
  original key. Remap only eligible sets. Keep exact fixed city archives
  separate from the corresponding suffixed families. Preserve 74/3, swamp
  marble, dry door sets, dry castle records above 3, swamp guild, 77 and
  82 records above 1. No new rain or accumulation path. Interiors and
  dungeons retain their own material paths. Existing window, emission,
  light and daylight owners remain authoritative.
- Comparing the resolved stock constants in `data/travel_policy.gd`
  against `Resources/WeatherTable.json` by group, case-normalized
  season, exact key count and each weight gave 24/24. Preserve
  `Game/WeatherManager.cs` daily groups and `Game/Utility/TravelTimeCalculator`
  indices, including Ocean in Desert and MountainWoods in Woodlands.
  Winter Snow weights are 0/100, 35/100, 0/100, 15/100, 0/100 and 25/90
  in table order. All other seasons exclude stock Snow. Jungle winter
  ground still uses 403. The controlled draw test checks both ends of
  every positive interval against the live selector.

## Integration and lifetime

DATA validates the existing presentation catalog with a narrow geography
projection. A locked ticket supplies detached art choices. Each generated
bank reads its pixel's climate reference, category and optional region.
LOC additionally uses the site's identity and geography. A position
rebase does not invalidate a selection. Explicitly fixed v1 authors keep
their slots. Seasonal meshes retain original keys and UV dimensions.
The classic frame-zero path uses the bounded location reader, including
archives outside the active set. Other frames and media keep their existing
readers. Placed scenery retains independent instances, original anchors
and alpha. Generated trees share static materials and use MultiMeshes.

WORLD owns live and private coverage. Last user releases a bank and its
unneeded ground images. Each LOC root holds only its own current bindings
and anchors. A weak view registration ends on departure. AV stages changed
palettes, floor materials and scenery before publishing one synchronous
group. Unchanged palettes without seasonal normal or emission rules keep
their materials. A preset or content mismatch cancels staged work.
Optional decoration is scheduled per distinct record. A missing classic
decoration has a bank-local omission and zero-area quad. An invalid selected
profile or required surface follows the failure path. No fallback flat
color. Terrain support and body identity survive the change.

TIME still processes every chronological boundary. Mounted terrain listens
for settled activity endpoints. Covered overland legs defer the visual
refresh until the actual landing request. No progress history is kept.
An indoor wait reconstructs the exterior with the resulting date. SAVE
retains clock compatibility, world facts and support with no presentation
cursor. Active publications and saves survive failed candidates. No
migration or recalculation of an incompatible date.


## Play and reproduce

For a quick visual check, leave Privateer's Hold on 4 Morning Star.
Look across the clearing, walk over its east edge and look back at the
entrance. Travel to Gothway Garden and look up at the roofs and eaves.
Compare the stonework, roof, paving and trees after spring starts. A
short way to see the door change is to start near the end of day 60,
enter the shop, loiter across midnight and return through its exit.
Save and reload outdoors. With the calendar example the same comparison
belongs at days 79 and 80. A winter desert town should have sand, dry
roofs and its own plants, regardless of a modded Snow forecast.

PowerShell 7 from the repository root, one case per invocation. For a
reader, use the absolute root printed by the corresponding writer.
Read `result.json`, phase observations, engine log and PNGs in that root.
The observations include measurements in microseconds. The profile
launcher writes to `main_project/tests/.runs/`. Crossing evidence is under
`main_project/tests/.checks/`. Use a fresh writer for a new run.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-reader -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-interrupt
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-writer -Seasonal room
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-reader -Seasonal room -ReadRun $room
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./tools/validate_documentation_indexes.ps1
```

The optional `-Seasonal` argument on that writer/reader pair selects
the following isolated profile. The unqualified pair retains the existing
stock course. The short cases use the actual PH exit, installed terrain
samples and MOVE for positioning. The rest and return steps adapt the
climate course without installing its storm, window and audio overrides.
The room case uses creation controls, the short approach to the arch,
the shop door, the normal rest owner and a one-hour loiter. A separate
fixture advances to the last twenty minutes before the boundary.

| Writer | Reader | Purpose |
| --- | --- | --- |
| edge or summer | — | Same clearing, day 4 or 151, Sunny, physical walk, ray and contact. Edge also switches Enhanced then Classic. |
| mixed | — | Climate 231 remapped to MountainWoods. Face the neighboring Ocean cell at the north edge. |
| room | room or return | Day 60 to 61. Load inside and use the paired exit, or load the outside generation. |
| room | incompatible or fault, headless | Replace the four starts, or require absent ground 499. Then use return on the same writer. |
| art | repair | Move all four starts, change visuals and limit woodland to fall. Repeat the winning inputs on restore. |
| shift | shift | Calendar-only version of the day 340 to 355 path. |
| boundary | boundary | Stand in town through the shifted day 79 to 80 change. Save at midnight. |
| desert or snow | matching selector | Actual south approach, travel home, save. Snow replaces just the winter Desert weather row. |
| invalid, headless | — | Broken selector and absent media with later unrelated edits. Repair the inputs, publish and exercise the lock. |

For both desert fixtures the current foot-only planner cannot take a
ship across the bay. A test-only geography remap treats code 223 as
Desert2 along the crossing, with faster walking and a 23:30 departure.
This is a synthetic route. Neither endpoint uses 223. Both visits use
the actual map selection, preview, Begin control, charged trip, TIME,
landing and settlement. No production travel or water rule changed.
The destination is Anteljinis in Myrkwasa, classic place 11927, region 46,
pixel (322,427).
Woodland Sunny is controlled for the seasonal comparisons. The ordinary
desert case uses the stock Desert weather row. Stock graphics comparisons
do not rely on the tint fixture or storm course.

## Mod support review

Stable catalog selectors use the existing presentation capability.
Calendar, geography, terrain and travel remain separate contributions.
Folder Calendar supplies the shifted policy, ground, provisional plants
and a fall-only woodland placement. The dependent Woods ZIP adds a
regional roof rule and patches generated tint. The loose override wins
only nature. The effective values and field owners are checked after
normal startup publication. The modified winter uses 103, 507, RGB
(0.6, 1, 0.9) and a deliberate 369 roof at the garden. The no-region
Ocean neighbor retains 403/505. Scenery selection tries the exact profile,
then an authored original-family winner, then the selected classic record.
Content replacement is locked during play. There is no new script API.

For rejection the folder supplies a nonexistent region and a missing
export. The dependent ZIP changes tint and size on those same records.
The diagnostics name `missing.json` and `broken.json` in Calendar. Both
defects stay private. Correcting those files and rescanning produces
a fresh ticket. The obsolete ticket cannot reserve publication.
The repaired frame survives and a locked retry leaves the active
publication available. The damaged save-reader profile instead names
TEXTURE.499/2 during WORLD reconstruction. Separately, TIME returns
`invalid_time_payload` for the altered starts. Both stop before play.


## Focused observations

These are individual Windows observations, with the lowercase GUID
suffixes of `ph-crossing-rendered-` roots unless marked H for
`ph-crossing-headless-`. Each has its own source identity, isolated
storage and runner diagnostics. A Windows certificate-store read warning
was present in the baseline and repeated without affecting local media.
No network source was used.

| Case | Run suffix | Finding |
| --- | --- | --- |
| Selector and route H | 28dda8d345f14771ba5cd5ec2ca2f8a3 | 313 checks, actual representative reads from every selected ground and nature archive, all 31 automatic desert plants, 252 controlled weather draws, both calendars, invalid days, wrong references, ambiguity, absent records/frames, stale ticket and release. |
| Edge, summer | 95364481f0264164b56a0ab5ac11b568 and 11899b27334642d69004d47730fb14b3 | 46 and 40 checks. Matched clearing views, same walked transition. Compare clearing.png, enhanced.png and the Classic rebind. |
| Mixed | 8f58fc84882d430b901b4348e82684a5 | 51 checks. MountainWoods 103/507 alongside no-region Ocean 403/505. Inspect border.png and the individual cell samples. |
| Desert, forced Snow | 4731c0c1fdf84a129b85960dedf8c605 and 65de158deeb9456399d4ef29a234ea6c | 81 checks each. Compare desert.png. Both use 2/503 and roof 69/0. Flakes only in the override, no emitter on the clear return. |
| Created room | 2fd0dea49ce441cda12e52e9e02861a7 | 228 checks. Daytime ground and roof 303/370. Day 61 at 00:40 gives 302/369. Independent 64×64 samples matched uploaded roof regions byte for byte. |
| Room and return readers | 39bdc7cb714b49268732df10041c4e79 and 02a1afce9f2e4e9e94cf6184d1d79c23 | 66 and 47 checks. Reload inside, use same door, independently reload outside. Compare coins, calendar fraction, daily weather, placement, world visit, residents, carried state, no repeated arrival event. |
| Calendar refusal H | 899a8bb3ff3a4f49959dad458ee69454 | 9 checks. First room fixture e08e5d1841bc4beeb8accbaca941d582. Compatible outside reader 0429bd2af99542bb927d1bf0ecaf7941. |
| Image failure H | fd15682c458f4e029948aa471e580959 | 9 checks on the created writer. Same outside generation succeeded with return above. |
| Invalid inputs H | 4b401aa1898144cda1fb31d23f760445 | 9 checks. Attribution, repair, obsolete ticket and content lock. |
| Art | 787974fb001641fa9403dd86f7ea1bd5 | 90 checks. One day in fall costs 6,343 µs with no AV changes. Fourteen-day endpoint including all owner work costs 136,354 µs. One visual swap, eight ground and fourteen vegetation uploads and bindings. Delayed candidate rejected. Woodland count 3,560 to 0, stable player, contact, attack ray, terrain body and revision. |
| Art and desert reloads | f73e4aa125094291ae30685ed8ac8e32 and bb79bf5249724c9396f27560f1330470 | 48 and 47 checks. The required roof already used 369 under the override and 370 after the desert return at restore readiness. Same effective images at the settled street. |
| Shifted spring | 89606fe73a704cdda006380994986c84 | 66 checks. Same town position at the exact start of day 80. Inspect street.png, changed.png and sampled atlas regions. One swap, seven location views, 25 atlas and 18 floor uploads, 139 surface bindings plus four ground and seven vegetation changes. |

### Cost and interpretation

The rendered mixed fixture observed 4,161 µs to acquire one bank and
its three distinct tree records, then 11 µs for the same selector.
Adding Ocean took 1,931 µs, another identical acquisition 9 µs. Adding
Mountains cost 2,358 µs and used the same ground as MountainWoods.
Totals for three selectors were eight ground uploads, twelve bindings
and nine trees. The stock headless case separately observed reuse of
the three tree materials between Woodlands and Ocean despite a different
ground. Last release left zero banks, pending records, ground sets and
tree entries. These short probes run after initial image access, separate
from cold launch. The display does no scans at idle. Equal seasons return
before staging. The same-season day did not issue a texture upload.

An initial town day-80 rollover in 8ea5305953bf4f579bc7f214fdbff773
took 212,088 µs for a full calendar day including all due work. Sharing
atlas and floor uploads across the simultaneous street group reduced the
repeat observation to 187,105 µs. The scratch cache lasts only to the
exchange. Material instances remain independent. This is a synchronous
activity cost, not a rendering-only timing or a frame-rate guarantee.
A visible hitch remains possible at a busy midnight, particularly with
large mod assets. No background catch-up or physics replacement was added.


### Findings and limits

- The first superficially green travel run d0743770eb994e1890282c1cf645b1fa
  still had brown roofs. JSON arrays supplied floating-point values, so
  type-sensitive integer membership skipped all eligible model families.
  The failed model vectors in H 83933fd3cba74149b610273864e97d79 caught
  it. Normalize to packed integers. The corrected writer
  b24c48178dd24d989bad20cf6ecdd605 shows snow and icicles with windows
  preserved. Its preparation, entry, fade start, peak sampled gap and
  save were 15,480,521 / 4,610,088 / 752,899 / 91,777 / 2,156,759 µs.
  The corresponding baseline values were 15,550,304 / 4,682,509 /
  767,243 / 93,804 / 2,154,567 µs. Single observations include capture
  and OS noise. They do not establish a general speedup.
- Rendered interruption 868bea116a654d9a8ba739919589640a passed 79
  assertions. The harness now waits for an actual pending operation before
  applying the independent pause. It retains the suspension assertion.
  First exposure showed climate 231 at (110,159), ground 303, nature 505,
  with 30 minutes committed, no destination entry or arrival benefits.
- A test-only setup tried a remote general teleport and a travel rate
  below the policy minimum. Both were refused correctly. The successful
  fixture uses checked travel with foot rate 8. The first valid night
  arrival in 92d9751624054f5f86b4351c4f30e2f5 was repeated in daylight.
  The created-character adapter needed to capture its terminal clock
  and terminal outcome and compare the selected opening during the
  dialogs. Stock creation retains the classic instant assertion.
- Settled 1152×648 captures show the clearing's snow/grass change,
  clear silhouettes, upright base-pivot flats, street, dry desert
  masonry and palms, and separate flakes. The steep snowy coast has
  little contrast. The per-cell readings distinguish the two archives
  better than the image alone. Source checks cover record, frame, classic
  scale, cutout, tile orientation and original atlas UV sizes. Sampled
  Classic ground textures, nature frames, floor and roof regions match
  their decoded pixels. Enhanced switching was checked separately.
  No matching live DFU framebuffer or pixel-perfect comparison, all-site
  sweep, dense-town benchmark or independent full-platform claim.
  No UI, music or audio change. Existing IMP-035 storm observations
  apply only to its unchanged providers.


- Boundary reader d561a2db2b0147e1a69a2ee09659cf88 passed 48 checks,
  including the exact timestamp, minute zero and spring ground and roof
  already present at readiness. For a separate compatibility check use
  `-Seasonal shift` on a reader of the art writer. Reader
  4026d3570a0a4c9f81ca29ebd448f209 passed 48 checks with the same saved
  time and support, still using the shifted calendar, but restoring the
  original visual policy. Both at readiness and on the settled street
  the roof used 370, with ground 303, nature 505 and neutral color.
- Some runners flagged edits made during execution. The early mixed view
  was superseded by 8f58fc84882d430b901b4348e82684a5. Its concurrent
  change concerned the unrelated travel fade probe. During desert play,
  separate test branches and the failure diagnostics for missing optional
  trees changed. The observed banks were available. The later model
  policy refinement affects dry interior-family surfaces on exterior
  models and exact versus suffixed fixed sets. It does not change roof 69,
  floor 2 or nature 503. During room play and cold reads the added tests
  covered other stages, the atlas sharing change concerned live outdoor
  exchanges and the last DATA change concerned attribution of missing
  required category fields. The subsequent boundary writer exercises
  the final sharing logic. No old run is taken as proof of a later fix.


- Calendar-only shift bff439a9eebf4c9f8d6e76c082d810f8 passed 96
  assertions. A listener mounted before WORLD captured the settled
  endpoint so presentation could be checked separately from calendar
  consequences. Weather, RNG sources, quest snapshot, knowledge, piles
  and position matched across the swap. The same dropped-item interaction
  target, terrain body, ray and contact survived. The ordinary 86,400,000
  ms lifetime in `content/items/collections.json` expired the original
  test drop during a fourteen-day advance in 36c97183f82f497f981a8d932ab2ce54.
  The corrected fixture drops one minute before the transition.
  The 3,560 eligible woodland placements persisted. A same-season day
  cost 6,598 µs with no changes. The final minute cost 53,681 µs with
  one change, eight ground uploads/bindings, seven tree uploads for
  fourteen bindings, one model atlas, one floor upload and two bound
  surfaces. These include test observation overhead.


## Final stock comparison

The matched writer 43b8df4223ac467aa7eb637940b5e0ba passed 121
assertions including the additional presentation check. The first
uncovered frame had ground 303, nature 505, neutral tint and clear
ownership of pixel (111,159). Inspect reveal.png and arrival.png.
Times are µs. The peak is the largest sampled frame gap in the trip
loop. Fade is the first observed fade phase after Begin.

| Matched writer | Preparation | Entry | Fade | Peak | Outside save |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before | 15,550,304 | 4,682,509 | 767,243 | 93,804 | 2,154,567 |
| Final | 15,548,216 | 4,598,078 | 750,308 | 91,995 | 2,202,342 |

Both reached fade on loop index 35. The final outside save was 47,775 µs
slower (2.2%). No art entered the save path. The resulting ZIP decreased
from 836,325 bytes to 829,948 bytes. The earlier corrected run measured
2,156,759 µs. These short samples do not identify a repeatable save
regression or isolate storage and preview compression variability.

Headless `launch-audit-headless-78215b92146d40c0be9a9a1cc8b9fc78`
reported the sole inventory delta of 136 to 147 in
`av.world-presentation:catalog`. Reconciled the ten category rules and
single model policy in exterior.json and supplied the missing geography
projection fault. Updated the reviewed record count only. Both
`launch-audit-headless-064a6fbecccd4d7d9f9460d6aa5c9954` and the final
`launch-audit-headless-0fcd7ad7dc124951ae65719a2f1ef46a` passed eleven
checks at **75 domains, 98 resources, 41,242 records**.


The separate stock reader 2423093bf060457a8a7e9a3ce05f012d
passed 232 assertions, including the market and return trip.

## Retention

After all owned children exited, the dry run and applied cleanup
checked 54 exact task roots, including the isolated parse root. Removed
154 disposable cache, runtime and lease paths. Sources, fixture identities,
profiles, generation inputs, reviewed images, logs and results remain.
The launch auditor also compacted its successful audit inputs directly.
See `main_project/tests/.runs/seasonal-parse-1228/roots.json` and
`cleanup.json`. No completed game builds, unrelated runs or global storage
inventory. Documentation index validation passed with 437 features,
64 tasks, 64 contracts and zero issues.

