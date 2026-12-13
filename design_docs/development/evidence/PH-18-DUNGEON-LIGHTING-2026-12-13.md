# PH-18 — Authored dungeon lighting

The playable Privateer's Hold composition selects a DATA-published environment
and fixed lights at covered entry and native restore. This is a bounded
AV-004/IMP-035 contribution through the existing IMP-024 view. Player
torches/fuel, exterior or underwater presentation, soundscape/music, and
authoritative visibility stay outside this delivery. See the
[runtime and authoring contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md).

## Source trace and adopted behavior

- DFU 1.1.1 builds a dungeon by invoking
  `GameObjectHelper.CreateRDBBlockGameObject` for each placed block.
  `RDBLayout.AddLights` walks the object roots for type-2 records when
  light prefab import is enabled. `BlocksFile.ReadRdbLightResource` reads
  two unknown unsigned words and an unsigned 16-bit radius. The light
  anchor uses the transformed object position. DFU multiplies the converted
  radius by three. Its dungeon prefab starts with a white point light at
  intensity 0.8. [Dungeon builder](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallDungeon.cs),
  [RDB layout](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs),
  [decoder](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/API/BlocksFile.cs),
  [prefab](<../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Prefabs/Scene/DaggerfallLight [Dungeon].prefab>).
- DFU's indoor prefab animates radius toward changing targets at 14 Hz.
  `DungeonLightHandler` checks horizontal player distance every 0.4
  seconds against about one block. The published defaults disable dungeon
  shadows. `PlayerAmbientLight` scales a 0.12 neutral dungeon floor and
  blends it over three seconds when changing dungeon context. Castle and
  special areas can target 0.58 ambient. DFU selects dungeon fog separately
  in `WeatherManager`. [Light animation](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Internal/DaggerfallLight.cs),
  [light handler](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/DungeonLightHandler.cs),
  [ambient owner](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/PlayerAmbientLight.cs),
  [weather/fog](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/WeatherManager.cs),
  [defaults](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Resources/defaults.ini.txt).
- DFU's `RDBLayout.AddFlat` attaches burning audio to the eight
  `IsTorchFlat` selectors in `TEXTURE.210` (0, 1, 6, 16–20). This is a
  different read from RDB light creation. An independent read of the five
  pinned blocks found 53 such placements. Decoding classic archive 210
  frame zero with `ART_PAL.COL` also shows candles (2–4), a cool brazier
  (8), a lit chandelier (9), and hanging fixtures (11, 13, 22).
  All 16 placements of the dark housing with a small lit centre (11) are
  within 0.8 m of an RDB light. The cold hanging sphere (12) is styled as
  decoration. The stock AV definitions use these placements and pixels to
  distinguish fixture roles. [DFU flat path](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs),
  [lighting definitions](../../../main_project/content/av/dungeon_lighting.json),
  [prior audio delivery](PH-19-SCENERY-AUDIO-2026-12-13.md).

The DFU observations come from static inspection of the pinned MIT-licensed
snapshot. The archive count and sprites come from the read-only classic data.
The implementation uses local GDScript and the existing classic asset adapter.
The rendered observations below measure the Godot tuning.
[DFU license](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/LICENSE).

| Occurrence | Pinned RDB | Type-2 lights |
| --- | --- | ---: |
| 00001 | S0000999.RDB | 39 |
| 00002 | B0000009.RDB | 5 |
| 00003 | B0000006.RDB | 7 |
| 00004 | B0000003.RDB | 11 |
| 00005 | B0000012.RDB | 9 |

All 71 lights have positive radii (40–200 source units). The shipped
profile uses classic metres at 0.025 m/unit and applies a replaceable
2.35 range scale with 2–11.5 m clamps. 93 eligible flats share nearby RDB
sources and seven add compact standalone lights. This keeps authored room
illumination wherever the source does not have a visible flame. The warm
fixtures and cool 0.34-energy ambient floor create contrast while preserving
geometry visibility. Animated flats supply flame motion. Fixed lights avoid
continuous radius animation and shadow submission in the stock profile.

## Ownership and cost model

LOC gives AV a detached list once per covered activation. It does not infer
gameplay exposure or query physics. AV qualifies positions and fixture matches
per occurrence, indexes the resulting lights by cell and constructs at most
eight stock pool nodes. Gameplay eye movement or a committed placement
discontinuity can update their selection. The view excludes cosmetic offsets.
At rest there is no scheduler. Light updates do no definition queries and the
renderer sees only the selected nearby lights. The 22 m distance limit and
1 m ranking margin help limit pool churn. Optional shadows have their own
bounded budget. The numbers are authored engineering choices, with actual
renderer costs checked below.

SAVE stores the existing gameplay facts, including active MAGIC Light when
present. AV rebuilds its fixed lights and ambient from the restored pose,
layout, and current published profile before reveal. A canceled replacement
keeps the active rig. Normal retirement frees its environment, renderer pool,
cell index and eye-position subscription. MAGIC and PH-19 positional audio
retain their own lifetimes and presentation.

## Focused verification

The final inventory and movement check passed 29 headless assertions on
Godot 4.7.2 using the real menu, pinned source data and full provider
composition. A controlled walk over each source anchor selected all 78
emitters at least once and reached eight simultaneous lights. The sweep
took 4.35 ms total of sample and light-node updates on this host. That is
a diagnostic, separate from actual frame time. The ordinary input portion
also exercised eye movement, while the controlled discontinuity and cosmetic
offset cases verified their view boundary.
[Headless report](../../../main_project/tests/.checks/ph-lighting-headless-stock-7c940804549543d9ac11a58d8040e46b/stock-result.json).

The rendered opening passed 40 assertions. With the same camera and ambient
floor, fixed lighting lifted the sampled luminance by over 0.04 for 43.1% of
pixels. All sampled ambient-only pixels exceeded 0.04. The capture shows warm
contribution on the rock and floor around the fire. The separate upper hall
arrival passed 22 assertions and rendered the candles, passage features and
nearby Imp. The Light spell used the existing MAGIC intake and an independent
rendered light while fixed lights remained active.
[Opening report](../../../main_project/tests/.checks/ph-lighting-rendered-stock-783347e574aa4d849ac7212337de9e14/stock-result.json),
[opening fire](../../../main_project/tests/.checks/ph-lighting-rendered-stock-783347e574aa4d849ac7212337de9e14/opening-fire.png),
[ambient control](../../../main_project/tests/.checks/ph-lighting-rendered-stock-783347e574aa4d849ac7212337de9e14/opening-ambient-control.png),
[upper hall report](../../../main_project/tests/.checks/ph-lighting-rendered-survey-6fe5208f3810446b95cbcd279ed007df/survey-result.json),
[upper hall view](../../../main_project/tests/.checks/ph-lighting-rendered-survey-6fe5208f3810446b95cbcd279ed007df/upper-central-hall.png).

Native SAVE used separate writer and reader processes in rendered mode
(46 and 32 assertions) and headless mode (44 and 31). The writer cast
Light, moved, used the stock Save UI, and
canceled a subsequent replacement while its environment remained active.
The reader restored that generation at its saved pose, including the active
spell, with the freshly published loose ambient/pool/shadow settings.
The fixed-light rig was present at the first ready notification and retired
on title return. The existing MAGIC presentation loop produced its light
after restore. The focused invalid-input check passed all three assertions for
a broken budget, a missing profile reference, and DATA's contribution
attribution. [Rendered writer](../../../main_project/tests/.checks/ph-lighting-rendered-restore-27877f5e55554c81907747907f6a3812/writer-result.json),
[rendered reader](../../../main_project/tests/.checks/ph-lighting-rendered-restore-27877f5e55554c81907747907f6a3812/reader-result.json),
[headless writer](../../../main_project/tests/.checks/ph-lighting-headless-restore-dfdd22f619044cf5b6c29f59e36274cf/writer-result.json),
[headless reader](../../../main_project/tests/.checks/ph-lighting-headless-restore-dfdd22f619044cf5b6c29f59e36274cf/reader-result.json),
[invalid-input report](../../../main_project/tests/.checks/ph-lighting-headless-invalid-43b1b810d7d64888aa24b127432e1b04/invalid-result.json).

The current rendered PH-19 stock course passed all 49 assertions, including
opening positional playback, cancellation, movement, pause/resume, volume
handling and retirement. [Audio report](../../../main_project/tests/.checks/ph-scenery-audio-rendered-stock-481134b4ea0543b09c9904d9f5fc3f22/stock-result.json).

The matched 256-tick rendered combat course passed 823 assertions per run.
The gameplay trace, including poses, vitals, combat contacts and
RNG, matched byte-for-byte. D3D12 Forward+ on Intel UHD 630, 1152×648 and 42
population entries. Frame median was 25.16 ms with the inspection light
and 25.31 ms with authored lights. Frame p95 was 61.41 ms and 60.65 ms.
The reported interval includes waiting and GPU/CPU work. Full-composition
preparation observed 13.67 s and 13.31 s. Covered entry observed 5.08 s and
4.93 s. The one pair provides a matched observation with no significance
or frame-rate guarantee.
[Before](../../../main_project/tests/.runs/ph-population-rendered-f78a98a8c82643a3980d68d9396319cb/performance-combat-profile.json),
[after](../../../main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0/performance-combat-profile.json),
[behavior comparison](../../../main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0/trace-comparison.json).

The inspection-light run supplies the pre-edit timing control. The current
stock, survey, performance, invalid-input and audio reports use the delivered
production inputs. The final native reader and writer checks also verify
automatic MAGIC presentation through the ordinary update loop. The earlier
stock capture's direct presentation check and the later native observation
cover the same installed MAGIC owner. Early fixture diagnostics for startup
registration, late override installation and a sampled-eye assertion are
retained in their original runs.

Both performance runs used the direct runner's compaction. After the owned
engine processes exited, retention checks found and removed 76 reproducible
shader-cache files (9,278,288 logical bytes). Retained evidence and unique
inputs were SHA-256 checked in 20 exact roots, with 42,642,378 logical file
bytes retained before the retention manifest. [Exact roots and verification](../../../main_project/tests/.checks/ph-lighting-source-atlas-4aa61b1d96b94d92942adca057f353cd/retention.json).

## Manual review and remaining gates

- Turn toward the opening campfire, then move into the darker passage.
  Check that floor edges and steps are easy to read at your normal display
  settings. Listen for the fire as you move away.
- In the upper hall and west galleries, check enemy silhouettes, stair
  landings and door frames while moving and turning. Stock lights use short
  unshadowed volumes. Thin walls and stacked rooms can show light spill,
  and a heavily overlapping scene can expose a light-budget transition.
- Cast Light in a dark passage, save while it is still active, and load the
  slot. Check the fixed lights and the spell together.

Human visual acceptance, the parent IMP-024/IMP-035 and AV-004 joint gates,
the broader Privateer's Hold native continuation checkpoint and Windows
debug/release export qualification remain open. Comprehensive checkpoints
and exports await explicit scope authorization.
