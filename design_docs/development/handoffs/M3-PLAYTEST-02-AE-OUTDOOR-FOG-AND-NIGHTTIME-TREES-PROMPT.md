# M3 playtest 02 · Assignment AE · Outdoor fog and nighttime trees

## Assignment

Implement [reports 29 and 33](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#ae-outdoor-fog-and-nighttime-trees) in ordinary exterior play. The player finds distant haze too strong and oddly tinted by the sky or light. They checked DFU and confirmed that trees and other foliage lack the glow seen here at night. **Correct both while protecting performance and the D3D12 transparency fix.** Give separate verdicts for fog strength, color and foliage lighting. Keep fog fixed while isolating tree brightness, then verify the combined result.

Follow [AGENTS.md](../../../AGENTS.md), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md) and the [shared rules](M3-HUMAN-PLAYTEST-02-AGENT-TASKS.md#shared-rules-for-every-assignment). Recheck status, diffs and history against `61b2db76`. [AD is accepted](../evidence/M3-PLAYTEST-02-AD-2027-01-01.md#user-acceptance). Build on [IMP-035](../evidence/IMP-035-WORK-2026-12-28.md#user-acceptance) and [seasonal exteriors](../evidence/M3-SEASONAL-EXTERIOR-2026-12-28.md#user-acceptance). [M3](../MILESTONES.md#m3) stays open for human testing. M4 remains on hold.

## Establish the visual target

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md) with [pinned DFU 1.1.1](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/). The player’s DFU reference is `2027-01-01_16-42.png` on their Desktop. Inspect it read-only if available. A starry sky and dark ridge frame nearly black shrubs and a bare tree beyond a bright pool of light on snow. Preserve that separation. The exact time, weather, location, light source and settings are unknown. Use the image for nighttime contrast only. Establish daytime haze independently.

Use [Q’s Arkhope comparison](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#trees-and-frame-comparisons) for a reproducible Godot control. In the final `inn-visual` and `inn-day` [retained views](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#commands-and-retained-evidence), compare `before.png` at night and noon. At 16.9 m, the nearby canopy stays bright while snowy ground dims. In the 1152×648 frames, median display luma was **110 at night versus 130 by day** on the canopy and **54 versus 209** on the ground. The canopy sample used x=635–765, y=23–176, retaining pixels different from `before-no-street.png` at both times. Ground used x=419–559, y=362–375. Values use rounded 0.2126 R + 0.7152 G + 0.0722 B on 8-bit RGB. These historical comparisons guide reproduction. Recheck current visible masks, light reach and poses before edits. Avoid tuning to those numbers.

## 29 · Match outdoor haze and color

Trace `WeatherManager.SetWeather` through its helpers and `SetFog`. Use the serialized WeatherManager in `Scenes/DaggerfallUnityGame.unity` over field initializers and initial RenderSettings. Compare these exponential settings with [exterior-daylight](../../../main_project/content/av/woodland_scenery.json) and [exterior_lighting.gd](../../../main_project/scripts/av/exterior_lighting.gd) at handoff. The latter starts with `mist = 0.006` and multiplies by `WEATHER[effect][1]` unless overridden.

| Weather | DFU density | Current Godot input |
| --- | ---: | ---: |
| Sunny / Cloudy | 0.0005 | 0.006 / 0.0069 |
| Overcast | 0.0008 | 0.009 |
| Rain / Thunder | 0.003 | 0.0114 / 0.0132 |
| Snow | 0.003 | 0.0126 |
| Fog | 0.05 | 0.0216 |

- Check effective attenuation with a fixed landmark at known distances, for example 50, 200 and 400 m on an open sightline. Use clear daylight and one supported weather change. Include actual heavy fog as a distinct control. Compare contrast against the same unfogged geometry in a diagnostic view. Check the sunset tint facing toward and away from the light. Match units, projection, time, sky frame, exposure and output color space. Both projects use 0.025 m per classic unit. Establish equivalent rendering by visible contrast and report any missing matched DFU views. A uniform reduction would also weaken heavy fog.
- `DaggerfallSky.SetSkyFogColor` normally uses `west[0]` after `BaseImageFile.GetColor32` flips the rows. Exponential density above rainy uses gray. The scene excludes the skybox except in heavy fog. Compare [classic source](../../../main_project/scripts/data/classic_access.gd), [panorama](../../../main_project/scripts/av/classic_sky.gd), overrides and procedural fallback. Check actual horizon sampling, fog light color, sun contribution, sky exclusion and any double application. Preserve intentional sky color. Document any rendering difference.
- Follow [TIME’s committed view](../../../main_project/scripts/time/exterior_climate.gd) → `apply`, `_channel` and `_fog`. Keep [AV-003](../../design/systems/AV/AV-003.md) and [AV-004](../../design/systems/AV/AV-004.md) precedence, interrupted blends, zero-time snaps, depth versus density, covered reveal and [surfacing to current weather](../../../main_project/scripts/av/immersion.gd). Inspect hills and the edge of the resident 3×3 terrain window with clearer air. Avoid seams without widening residency, changing the camera range or hiding geometry.

## 33 · Light foliage without reintroducing the crash

Trace `PlayerAmbientLight.CalcDaytimeAmbientLight`, `SunlightManager.Update`, `RMBLayout.AddNatureFlats`, `DefaultTerrainNature.LayoutNature` and `DaggerfallBillboardBatch.SetMaterial`. In DFU, `NatureBillboardShadows=False` still selects a Lambert-lit shader. Check both batch shaders and `DaggerfallBillboard.shader`. Use `PlayerAdvanced.prefab` ambient values and the active night scale as reference. Shadow casting and light response are separate. In Godot, ground responds to lighting while these foliage paths currently bypass it.

- **Generated plants.** Follow [terrain_display.gd](../../../main_project/scripts/av/terrain_display.gd) through `_tree`, `decorate` and [terrain_foliage.gd](../../../main_project/scripts/av/terrain_foliage.gd). Cover near cutouts, the blended distant pass and separate profile batches. Keep the shared MultiMesh, atlas, 200 m handoff, height-based fade and [range limits](../evidence/M3-TERRAIN-RANGE-2026-12-29.md#defaults-and-differences). Check a tall visible tree on both sides of the split.
- **Placed plants.** Trace [exterior_view.gd](../../../main_project/scripts/av/exterior_view.gd) `_boards` through [world_billboards.gd](../../../main_project/scripts/av/world_billboards.gd), including preview, full street, independent sprites, seasonal swaps and preset changes. Explicitly scope the response to exterior nature. Shared callers include unrelated decorations and indoor objects. Preserve [AV-002](../../design/systems/AV/AV-002.md) identity, facing, phase, filtering, tints, emission and authored shadows.
- Compare lit and unlit foliage patches at night against adjacent walls, ground and other flats. Verify a real lamp or carried light can illuminate nearby leaves while distant trees remain dark. Check dusk, daylight, turning and a snowy versus non-snowy view. Avoid a fixed black tint, global exposure reduction, abrupt clock switches, camera-dependent flashes and bright fringes. Leave [TIME-007](../../design/systems/TIME/TIME-007.md), detection, weather, placement, collision and lamp activation unchanged.

**Preserve [N’s mitigation](../evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md) and [cutout contract](../../../main_project/scripts/av/billboard_cutout.gd).** Keep minimum material priority, binary coverage at 0.5, fragment depth for covered pixels, zero alpha and reverse-Z far depth for holes. Preserve separate far blending without depth writes. Never reintroduce discard or alpha scissor on protected paths or enable new shadow passes to get light response. Check holes, opaque and translucent overlaps, water, both filters and ordering in [terrain_cutout_render.gd](../../../main_project/tests/terrain_cutout_render.gd). Keep existing coverage assertions under controlled neutral lighting and add a distinct lit comparison.

## Focused integration, performance and delivery

Apply [review-performance](../../../.agents/skills/review-performance/SKILL.md). Compare the cost and visual limits of a shared lighting response against full per-fragment lighting before choosing. Start with a shared light factor updated during environment changes and blends, and compare a lit material where local light response requires it. Choose the least expensive approach that passes the visual checks. Avoid per-tree updates, new passes, per-frame material creation or atlas rebuilds when the clock changes. Keep shader cache variants isolated, release stale bindings on replacement and retirement, and keep visual state out of [SAVE](../STATE_LIFETIME_POLICY.md).

Use Godot 4.7.2 on Windows with isolated storage. Start outdoors. Use normal input for a short walk, turn and inn return. **No full PH walkthrough.** Extend [climate checks](../../../main_project/tests/climate_cases.gd) and [inn views](../../../main_project/tests/inn_exit_cases.gd) or add a shorter focused case with launcher identity. From PowerShell 7 at repository root, these are existing entry points. Run only relevant controls, separately.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
$source = 'main_project/tests/.checks/ph-crossing-headless-7fa698fefa934b8bb5712fec367cf5e6'
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-pace -PaceCase inn-visual -ReadRun $source
```

The first reaches climate assertions. The second uses Q’s disposable settled Arkhope input. Use `inn-day` for noon. If incompatible or missing, follow [Q’s writer and retry instructions](../evidence/M3-PLAYTEST-02-Q-2026-12-31.md#commands-and-retained-evidence). Use fresh processes for restore. Keep setup shortcuts distinct from evidence of real movement, lights, weather changes and correct trees on first reveal.

- Separate image capture from timing. Match adapter, renderer, cache warmth, settings, scene, vegetation counts and camera. Compare pre-edit and final warm views facing away and toward the canopy with [held_view_sampler.gd](../../../main_project/tests/held_view_sampler.gd), then moving frame intervals and spikes. Record valid GPU and render CPU times, draw calls, first-use stalls, uploads and input readiness. Include first use after restore and a short normal walk with probes off. Investigate reproducible slowdowns and simplify or revert the costly part before delivery. Mark missing timings explicitly.
- Follow [N’s safety limits](../evidence/M3-PLAYTEST-02-N-FOLIAGE-2026-12-30.md#limits-and-safe-human-check). Use a short stable street and tree-line check. Avoid deliberately provoking a driver hang. Stop on instability, retain diagnostics and report the last view and input. No forced seam crossing or repeated crash trials. A short pass cannot certify device stability.

Link AE evidence in the queue with matched views, measurements, commands, identities, limitations and a short player retest. [Reuse unaffected evidence](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10). Update affected authoring contracts. Apply [launch cache rules](../TARGETED_VERIFICATION.md#launch-cache-requalification) for generator changes or pin mismatch and run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock` for shipped DATA domain, resource or count changes. Run `& ./tools/validate_documentation_indexes.ps1` and `git diff --check`. [Clean eligible task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy). Leave work uncommitted and acceptance to the user. PH-25, comprehensive qualification, broad sweeps and Windows debug/release exports remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md). Follow installed packages and a loose winner through validation, locked publication and actual rendered pixels. Keep defaults replaceable through existing owners.

- Exercise [atmosphere overrides](../../../main_project/scripts/time/ENVIRONMENT.md#art-and-local-sound) on `world.arrivals`, including custom weather mapped to a stock profile, explicit fog color, zero density, depth range, blend and ambient/sun scales. Preserve `av.world-presentation` daylight overrides in [world_presentation.gd](../../../main_project/scripts/data/world_presentation.gd). Check [travel policy](../../../main_project/scripts/data/travel_policy.gd) merge boundaries. Stock calibration must preserve explicit values.
- Use [Grove](../../../main_project/tests/town_foliage_probe.gd) and [seasonal cases](../../../main_project/tests/seasonal_cases.gd) for a visible nature substitution, loose winner, tint and profile fallback. Verify both town and generated foliage, including the cost when one replacement changes batching. Keep an intentionally unlit appearance available to mods through a narrow validated option and verify its effect. Keep unrelated billboards unchanged.

Check invalid ranges or references, correct provider attribution after a later patch, rejection without partial publication, repair and clean retirement. Fix in-scope defects, repeat affected checks and finish with findings and remaining limits.
