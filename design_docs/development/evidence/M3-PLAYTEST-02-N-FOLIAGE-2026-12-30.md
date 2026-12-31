# M3 playtest 02 · N · Terrain and vegetation isolation

Follow-up to [report 37](M3-PLAYTEST-02-N-2026-12-30.md#device-loss-on-a-different-view), December 30, 2026 EST, starting from clean `a63f2c1d`. Same private single-slot copy, engine, adapter, driver, 1152×648, 60 FPS cap and stock content unless noted. Original and prior logs preserved. No change to terrain generation, placement, streaming, collision, settings or rendering backend.

**Near foliage is the strongest lead.** The stalled process had not yet requested the next terrain cells. Terrain alone and terrain with distant trees completed. After replacing the near cutout path, two fresh stock processes crossed the same seam with the full scene. This is a targeted mitigation. No faulting GPU instruction or exact original player route is known. Keep report 37 open for human confirmation.

## What stalled

In the first alternative, [Godot's built-in alpha scissor](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html) still rejects individual fragments. Switched to engine projection and explicit texture LOD. Arkhope street `63f16235e34842dfb5017546d9f4cc33` passed 31. The west edge **failed**, rendered `a431073934714af3bddfffa6c468f864`. Stopped this variant. New private Player.log SHA-256 `4DE658224625FE7ED3403455DD7134882F3EC2FA094078901D3C23714E50BD00`. No result.json.

- 21:01:06 walk phase starts at draw 567, physics tick 769. `night-phase.json` survived. The 3691.79 ms gap ends at draw 571, tick 772 (+3), one tick with 4.06 ms host physics. At +15, x=6093.693, pixel (117,165), serial 10, revision 9, no pending terrain. First observed change of pixel, assignment and coverage at +26 **in the failing process**. The three replacement uploads came too late to start this stall. Last post-draw 680, max eight ticks per draw, 734.64 ms total host physics over 113 intervals, no locale editor and native input live at both boundaries. A post-draw is not a GPU completion fence.
- Display 4101 at 21:01:10, D3DDRED2 at :11 with the same bucket, Intel 31.0.101.2140, reason 0x887A0006, watchdog 141 at :12. First logged error at :11 on a 21,792-byte terrain buffer, device already lost. Same eventual language control failure on harness return and exit −1073741819 as the [earlier walk](M3-PLAYTEST-02-N-2026-12-30.md#device-loss-on-a-different-view).

## Controlled comparison

One process per row. Kept the same native save, clock, nine physical terrain cells, walk, seed, window, cap, hardware and winter Overcast. Loaded under fresh isolated storage with the existing driver cache. 390 northbound physics ticks in town, checked west placement, settle, face west, W for 4 m and wait for all three replacement cells. Start near x=6094.8, z=5683.849. Streamed 42,363 → 42,609 foliage sites. Post-walk captures after 16 warm and 48 measured draws, outside crossing and hold intervals. No readback forced during the walk by the observer. Engine and source hashes live with each run.

- [Controls](../../../main_project/tests/town_foliage_probe.gd) intervene after street load. Ground hides both draws, far removes the near node's mesh reference while its child retains the shared buffer. Check existing and newly added sectors. All cases keep terrain, buffer creation, sky, weather and ordinary owner work. Headless layer-control smoke `f5ef343ac94a43b9a7eb37017d5e7917` (30). Rendered `b7b43ec368fb49bda1c1122037146d95` completed without device loss but failed the launcher on two renderer light unpairing errors after changing layers. Retired the layer approach and repeated without those errors.
- Both corrected controls completed on the original shaders. 564 sector pairs at either end, 756 encountered in total. Verified 0/0 and 0/564 eligible near/far draws and the bare ground versus distant tree line. At the start a 17.75×23.125 m record 15 stood 2 m ahead, 7.05 m to the side. Existing rejection depth 2.13 m already excludes that particular quad on this bearing.

Rendered approaches. Crossing worst gap in ms, host physics total in ms, median visible draw calls, median GPU / render CPU in ms during the following hold, worst hold interval in ms. Last observed draw includes the separate capture.

| Case | Run | Checks | Crossing | Physics | Calls | GPU / CPU | Hold | Last |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Terrain, no generated foliage draws | `8847d32a4b57431287d5195d1c7b09ed` | 33 | 21.44 | 610 | 6 | 8.73 / 0.14 | 18.37 | 737 |
| Terrain and far | `14093313ed7247968b0451cef63dfb9c` | 33 | 29.54 | 619 | 101 | 7.63 / 0.25 | 19.59 | 730 |
| Fixed, stock 1 | `df98cda466db4e718f79cbf04d46b98e` | 40 | 30.24 | 636 | 117 | 9.43 / 0.43 | 22.69 | 736 |
| Fixed, stock 2 | `bfcb99cbeec24342b2228c0ec5a2ea0c` | 40 | 22.09 | 575 | 117 | 9.72 / 0.34 | 18.30 | 735 |

All four took 47 movement ticks, 103 crossing intervals including settlement, at most one physics tick per drawn frame, same serial change at +26 and peak 1,332 nodes / 43,565,056 texture bytes during crossing. The fixed runs showed 564 near and 564 far sectors enabled before and after, no masks, identical west.png with near trees and distant vegetation. Stock 1/2 post-load phase maxima were 198/212 ms, placement 74/74 ms, north 32/32 ms. Both exited normally. No stock timing at the failed endpoint exists before repair.

Same restored Arkhope town street before → after, `4c3c3c70ed394ca2b68677dc9c0fc677` → `ceedc69fe5fb4d4e8bb9c797ba5900db` (31 each). Camera away/toward/back, GPU medians 8.76/9.44/9.70 → 9.91/9.45/10.55 ms, render CPU 0.76/0.81/0.75 → 1.09/0.64/0.74, max hold gaps 25.52/31.14/35.20 → 27.54/35.07/27.30 ms. Same 327/277/327 visible calls. Toward capture identical, saved/away/back differ by at most one color level on 8/6/6 pixels of 746,496. Both away medians rose, with single samples and ordinary run variation. Even the far-only control measured below bare ground. No claim of faster rendering or precision attribution.

## Near pass

[Terrain foliage](../../../main_project/scripts/av/terrain_foliage.gd) still uses a single instance buffer per sector and a shared atlas. Keep rejection distances, fixed-Y facing, authored size and pivot, LOD 0 nearest, range and density. Use vertex offsets as in the far pass. Instead of discard or scissor, turn the same half-alpha threshold into binary coverage. Use an early transparent draw with depth writes, ahead of the default-priority distant sprites, water and effects. In [Godot reverse Z](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html), covered pixels write their fragment depth, holes contribute zero alpha and far depth so nearer depth survives. No CPU sorting or new per-frame work. [Godot documents depth_draw_always and DEPTH](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html).

The new pass can cost extra blending and late depth testing. Effects that sample opaque-only depth or color before transparency can see a difference. Unchanged custom profile fallback batches, water and weather shaders. No claims for different renderers, GPUs, extreme mod art or equal priority third-party passes.

The [128×128 direct test](../../../main_project/tests/terrain_cutout_render.gd) uses a two-pixel synthetic atlas, both sides of alpha 0.5, sky, opaque geometry, later transparency in front and behind, near rejection, the 200/201 m split and reversed overlap. First attempt `m3-n-depth-unit1` failed only the test's linear vs sRGB expectation for the far blend. After correcting that and adding overlap, `m3-n-depth-unit2` passed all nine views. No original game art in that test.

## Mod support review

[Published exterior tint](../../../main_project/scripts/av/WORLD_PRESENTATION.md) through a disposable Grove manifest, `data.world-presentation-v1`, patch `av.world-presentation:catalog#exterior-woodlands`, winter only. [Validation and resolution](../../../main_project/scripts/data/exterior_art.gd) → [bank preparation and publication](../../../main_project/scripts/av/terrain_display.gd) → both real draws. Resolved record and sheet checks on each side of the seam, locked publication and failed live preparation, fresh processes for changes.

- Loose [3,0,0] failed before publication with "Invalid foliage multiplier", tint.json and exterior-woodlands. Omitting its token rebuilt the private candidate. Stale token refused, ticket 2 then selected installed green [0,1,0] with archive 505 and shared sheet. Headless `dae29a310f3441529e82f505515932d1` (41), rendered `87386fcd1a7845cea817543b124f91a4` (44). West capture shows green near and far, crossing worst 26.65 ms, median GPU 10.26 ms, last draw 732.
- Valid loose [1,0,0] won over installed green. Rendered `199fe91d2f234b2488b14d1fb96faec4` (40). Both passes showed red, same snow ground and HUD. Crossing worst 27.72 ms, median GPU 10.19 ms, last draw 732. Both modded runs had 117 visible draws, 47 walking ticks and matching peak nodes and texture bytes. Initial preparation 15.39/15.33 s stock, 15.98 s on the successful recovery preparation and 17.55 s loose. These samples do not isolate validation or include all recovery work. No supported tint gap observed. No DATA inventory, content API or SAVE change.

Kept compact reports, mod inputs, reviewed captures, hashes and failure logs. Removed only isolated caches, settings, storage leases and duplicate saves from the twelve closed crossing roots and caches from the two direct tests. Verified all three crash logs, phase records and original generation against the preserved hashes. No completed builds retained or global inventory.

## Reuse and commands

PowerShell 7, repository root. IDs are suffixes under `main_project/tests/.checks/ph-crossing-<mode>-`. Use only the private, compatible single-slot copy described in the earlier report. Same selector names trace different builds via source-identity.json. Do not restore or repeat either failing shader. The current full-scene edge case checks the replacement material priority before moving. Stop on a renewed hang or device loss.

```powershell
$copy = Resolve-Path main_project/tests/.checks/m3-n-arkhope-af588ff051b14895a9e1def419c5a348
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-night -NightCase snapshot-ground -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot-ground -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot-far -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-night -NightCase snapshot-invalid -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot-edge -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot-invalid -ReadRun $copy -TimeoutSeconds 115
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-night -NightCase snapshot-tint -ReadRun $copy -TimeoutSeconds 115
```

The direct check used the same Godot 4.7.2 console with isolated APPDATA and LOCALAPPDATA and `--path main_project --max-fps 60 --log-file "$d/engine.log" --script res://tests/terrain_cutout_render.gd`, where `$d` is a fresh absolute test root.

## Limits and safe human check

Try ordinary play from a disposable nighttime town slot. Walk a short stretch near snowy trees and a lamp. Turn through the tree line and back. If responsive, try a nearby inn once. Watch for hangs, holes that obscure distant objects or transparent effects drawn through trunks. Stop at a renewed stall. Before another launch, retain Player.log, the local time, last input, direction and any matching Display/WER events. No need to force a seam crossing. If it recurs, correlate the last completed GPU pass with the recorded physical frame and terrain assignment.

This covers one Windows device and short views. Session age, exact incident inputs and underlying driver/engine fault remain unresolved. No broad qualification, performance or platform sweeps, exports or PH-25. Those remain deferred awaiting explicit user instruction and authorization. M3 stays under review and M4 on hold.
