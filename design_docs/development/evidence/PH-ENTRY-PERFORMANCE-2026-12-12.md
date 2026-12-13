# Privateer's Hold entry performance · December 12, 2026

The saved-settings launch reached the first PH draw in **15.130 s**. Selecting
**Explore Privateer's Hold** took **3.372 s** to that draw, down 4.338 s
(56.3%). Startup through that draw improved by 4.089 s (21.3%).
The menu itself took 0.260 s longer in this sample. No work starts while
the player considers the menu. This is a fresh character in the vertical
slice. Loading a saved game is a separate path.

## Rendered timings

One Windows process per row, Godot 4.7.2 ed1daf0bf, D3D12 Forward+ on
Intel UHD 630, 12 logical processors, 60 Hz. Seconds, excluding the editor,
imports and user think time. The [prior run](LAUNCH-PERFORMANCE-PASS-2-2026-12-12.md)
used the first two cases of the same launcher. All root names refer to
`main_project/tests/.runs/`. Current work began at clean
`4c7592d28569d5562e16ec723622bf4298c5715b`.

| Route | First draw | Menu ready | Click to ready | Click to draw | Launch to PH |
| --- | ---: | ---: | ---: | ---: | ---: |
| Saved settings, cache hit, before | 2.363 | 11.401 | 7.676 | 7.710 | 19.219 |
| Saved settings, cache hit, after | 2.411 | 11.660 | 3.315 | 3.372 | 15.130 |
| First setup, cache miss, before | 2.549 | 22.426 | 8.993 | 9.048 | 31.608 |
| First setup, cache miss, after | 2.554 | 22.965 | 4.933 | 4.997 | 28.084 |

The process clock polls markers every 50 ms. The two click columns use
engine ticks from the stock button handler through the first observed ready
update and the subsequent gameplay draw. The fixture samples the menu before
pressing the button, so the click interval excludes about 0.13 s. These are
individual observations. Cache hits describe the shipped DATA cache. They
do not establish cold OS disk performance or a menu regression or improvement.

* Before `launch-audit-rendered-3803112a47934c2084216dac63f287ef` (read-only).
* After `launch-audit-rendered-be4fe817ee354f3d9aabb0caefb48dbe`, 20 setup and 17 saved checks.
  Run `& ./main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360 -Stage pair`.
  Each root has source, engine, configuration, fixture, wall and engine timing
  records. Full stock composition, 68 domains, 84 resources, 39,630 records,
  32 zero seed bytes and DATA opening clock. Read-only `C:/Games/Daggerfall/arena2`.
  Each case retired the session and released the index and textures.

## What changed

The [entry provider](../../../main_project/scripts/session/m2_entry_provider.gd)
records cumulative stage times with `--profile-launch`. Original entry timing
ended before CORE completed readiness. The first eligible map update was
outside that timer. On the final saved route, geometry assembly used 1.079 s,
appearance preflight 0.638 s, population initialization 0.610 s, view binding
0.065 s and the remaining wait for map indexing 0.288 s. CORE returned at
3.251 s from provider start. Readiness, service checks and first draw all
remain on the measured route.

* [AV](../../../main_project/scripts/av/WORLD_PRESENTATION.md) checks required
  appearances without touching the outgoing session. Of 520 checked images,
  the active roster used 450, all reused. No second decode at binding.
  Replacements still pass through the selected media provider. The shared
  [classic decoder](../../../main_project/scripts/data/classic_image.gd)
  converts a palette into 256 packed pixels for each image, retaining the
  transparent entry's RGB. The conversion uses a temporary four-byte word
  per pixel before producing the output byte array.
* [LOC](../../../main_project/scripts/loc/AUTOMAP.md) shares serialized parts
  of the existing v1 segment IDs and compatibility hashes. After placement,
  one worker builds the immutable index during synchronous setup. It joins
  before CORE readiness. The final saved run overlapped about 0.83 s of its
  1.119 s build. First use still validates current geometry and attaches
  live resources. Failed starts, custom assemblies, fewer than four logical
  processors and native restore use the synchronous path. Discovery and
  entrance support still require a committed visit and actual collision.
* The dungeon already shares 137 prototypes and 99 image resources across
  365 instances in five blocks (9,263 triangles, 69 physics bodies).
  No additional disk cache or speculative menu build was needed. Layout
  choice, mod winners, actual activation, RNG, actor allocation, lighting
  and SAVE remain with the existing owners. No content or schema changes.
  If another pass is requested, profile the remaining geometry work by
  phase, especially the 2.620 s assembly on first setup. Do not infer the
  benefit of a persistent cache from the difference between two launches.

## Isolation and equivalence

Diagnostic launch roots used `profile_launch.ps1` with stage `pair` for
rendered or `setup` for headless. The sandbox reported a Windows root
certificate store error. These runs isolate internal durations only. The
standard rendered pair and rendered restore above and below had no such
diagnostic.

| Root | Observation |
| --- | --- |
| `launch-audit-rendered-3958619c02c5463d938998a0271e998b` | Instrumented baseline, 16 and 13 checks. Saved appearance 1.523 s, view 1.325 s, another 2.822 s between CORE return and observed readiness. |
| `launch-audit-headless-5e79f9d6863048bf84a892416d737f0f` | 16 checks. Headless gap also precedes the next physics signal. |
| `launch-audit-headless-61359d32157f4456af824444672e4737` | 16 checks. Temporary probes placed 2.628 s inside the first automap advance. Removed the probes. |
| `launch-audit-headless-d40ccc550d0b4780bde503fff78f37ea` | Before, 16 checks. Click 7.071 s, index 2.534 s, art 1.424 s, view 1.205 s. |
| `launch-audit-headless-d91efbcd4eae4ed9b759c697a0d0e5ea` | Synchronous optimizations, 19 checks. Click 3.663 s, index 1.026 s, art 0.608 s, view 0.049 s. |
| `launch-audit-headless-e21d3eadbac241d6ba65e729933d67b7` | With worker, 19 checks. Click 2.923 s, index 1.125 s, join 0.290 s. |

After the timed marker the last three builds compared the ordered sequence
of all 43,675 segment IDs and signatures (SHA-256
`9421e9cab052ab29a38b46d348990cf34d53fea9600050c4b4f123f12a294086`)
and the sorted image ID to frame-byte digest map for all 450 active images
(`b632251b07213f29116b2644640566fd93bf8db3748527d81bd6748b103cf378`).
Both matched across all three. Removed temporary readback before final timing.
Later candidate release and validation changes did not change encoding, vertex
or pixel math. Final checks cover attachment, cleanup and actual gameplay entry.

## Focused verification

Standalone checks use the same Godot executable with isolated APPDATA,
LOCALAPPDATA, `--path main_project --max-fps 60 --script res://tests/<name>.gd`,
per-process logs and `--headless` only for headless. The final owner and
disclosure cases include the original canonical arrays, escaped keys,
different poses, stale shapes/collision, cancellation, retirement, fallback,
closed doors and hidden storeys. Resource cases compare every palette index
at all 257 alpha settings and cover release, changed tickets, failed custom
sources, selected exports and retry.

* `ph-entry-headless-301be843a2c54bc5a15ed3185b423ae0` passed 159 initial owner checks.
  `ph-entry-headless-0489a80ce8464988ba81a1c02ed618e2` passed 275 resource and 625 hit checks.
* `ph-entry-headless-1f36ea40fdde49f59c2540e26a2a1894` passed 159 owner, 625 hit and
  19 disclosure checks after the worker split. The headless hit evidence
  still applies to the unchanged lookup and subdivision behavior.
* `ph-entry-headless-2c4e35d0f12b4e2aa031435c78bfac48` passed 165 `automap_owner_cases`,
  24 `automap_disclosure_cases` and 275 `ph_entry_resources_cases` checks.
  `ph-entry-rendered-8b4661fe221b482887141004033562ff` independently passed those three
  and 625 `automap_hit_query_cases` checks.
* `ph-automap-headless-fdb61a9e016642f091044e50cfc4d4a5` ran
  `& ./main_project/tools/review_dungeon_automap.ps1 -Mode headless -Stage writer -TimeoutSeconds 240`.
  Passed 32 writer and 14 separate reader checks. Same-process replacement
  and cold restore kept discovery, highlights, recency and the entrance note.
* `ph-automap-rendered-0a0e5512af054f5b9099aaa0021e512e` passed 16 rendered reader checks using
  `-Mode rendered -Stage reader -RunRoot <isolated-root>` with hash-checked
  copies of that generation, settings and expected state. The cold restore
  rebuilt the index synchronously. Opening the map took 10.4 ms with 46
  disclosed segments. Reviewed `automap-cold-native.png` for the entrance
  marker and visible surfaces.

All 14 current roots were inactive. After containment, reparse and process
checks, removed 52 reproducible cache and transient files (448,146,733
logical bytes). SHA-256 verified 246 retained files (4,381,801 logical bytes
before cleanup journals), including the native generation, fixtures, logs,
manifests and captures. The rendered reader root holds `cleanup-plan.json`
and `cleanup-result.json`. No historical inventory or cleanup.

This pass leaves in-game PH performance point 14 parked. No broad mod,
gameplay, platform, frame pacing or performance matrix, human acceptance or
milestone decision. Comprehensive checks and Windows debug/release export
qualification remain deferred pending explicit user instruction and authorization.

## Files for review

* Fresh entry and timing use [m2_entry_provider.gd](../../../main_project/scripts/session/m2_entry_provider.gd),
  [session_shell.gd](../../../main_project/scripts/session/session_shell.gd)
  and [launch_audit.gd](../../../main_project/tests/launch_audit.gd).
* Appearance handling changes [classic_image.gd](../../../main_project/scripts/data/classic_image.gd),
  [enemy_visual_resources.gd](../../../main_project/scripts/av/enemy_visual_resources.gd),
  [enemy_visuals.gd](../../../main_project/scripts/av/enemy_visuals.gd) and
  [WORLD_PRESENTATION.md](../../../main_project/scripts/av/WORLD_PRESENTATION.md).
  [ph_entry_resources_cases.gd](../../../main_project/tests/ph_entry_resources_cases.gd)
  contains the new standalone tests.
* Map changes are in [automap.gd](../../../main_project/scripts/loc/automap.gd),
  [automap_index.gd](../../../main_project/scripts/loc/automap_index.gd),
  [AUTOMAP.md](../../../main_project/scripts/loc/AUTOMAP.md),
  [automap_owner_cases.gd](../../../main_project/tests/automap_owner_cases.gd)
  and [automap_disclosure_cases.gd](../../../main_project/tests/automap_disclosure_cases.gd).
* [IMP-001](../tasks/IMP-001.md), [IMP-024](../tasks/IMP-024.md) and
  [IMP-026](../tasks/IMP-026.md) link to this record.
