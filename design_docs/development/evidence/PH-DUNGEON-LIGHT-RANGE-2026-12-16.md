# PH-18 playtest note 2 — Distant fixed lights, December 16

[IMP-035](../tasks/IMP-035.md) · [AV-004](../../design/systems/AV/AV-004.md) · [lighting and authoring contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md)

Focused Windows work at `01ac6d8229ccc2808b0e25cd6e9c75776a430d34` plus
these uncommitted changes. Godot 4.7.2 stable ed1daf0bf, 60 Hz physics,
isolated APPDATA, local test mods and classic source guards. Each lighting
root records source, engine, BLOCKS.BSA, MAPS.BSA and TEXTURE.210 hashes
in `source-identity.json`, plus fixture, log, process exit and result per
stage. Reproduce with `& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage range`
or use the headless selector for the same owner checks without pixels.
The headless sandbox's root-certificate warning is allowed by the runner.

Changes under `main_project/` cover the profile in `content/av/dungeon_lighting.json`,
`scripts/av/dungeon_lighting.gd` and its contract, `scripts/input/view_cursor.gd`,
`scripts/session/m2_entry_provider.gd`, and DATA's `dungeon_lighting.gd`,
`m2_scenarios.gd` and `definition_registry.gd`. The runner adds
`tests/lighting_range_cases.gd` alongside updated `ph_lighting_cases.gd`
and lighting cost, view, walk and reference cases. IMP-035 and the PH review
link here.

## Cause and decision

The old 22 m sphere started fading at 16.25 m, reached zero at 21.25 m
and also lost lights to eight nearer volumes. The flame is a separate
animated flat. In the throne gallery, RDB `placement-00001/record-00202`
at (42.65, 28.15, −2.25) styles from flat 00106 (210/6). Its radius is
4.99375 m. At x 40, y 27.20334, z −19 → −20 looking at (42.575, 27.25, −2.125),
its distance changes from 16.98 to 17.97 m. It lost its slot while still
inside the fade. Reinstating that single prior light at the latter pose
recovered 106/46,656 samples above a 0.04 luminance difference. The sprite
remained visible. Extending the **view** range leaves radius, color, energy,
attenuation, ambient floor and stock zero shadows intact.

The [source trace](PH-18-DUNGEON-LIGHTING-2026-12-13.md) still governs
provenance. Rechecked the pinned MIT DFU 1.1.1 DungeonLightHandler, dungeon
prefab and RDBLayout. Use its 2060 × 0.025 = 51.5 m reach as a tuning point.
Keep 3D admission since horizontal distance alone admitted 3,588 versus
3,306 candidates across the same 78 anchors (medians 57 versus 51), including
unrelated floors. DFU checks XZ about every 0.4 s without this cap. Its
separate 3× converted radius would extend spill. Keep 2.35× and the existing
clamps. No reference assets or external data were modified.

Before editing production, a survey-only floor/ray search found the line.
A marker-only test arrival then used normal checked MOVE entry at (40,
27.20334, −32) facing −180°, 0°. At z −36 and yaw 175.653°, pitch −0.079°,
the torch is 33.87 m away. Against a test-only all-eligible pixel control
the old pool missed 279 bright samples. At 51.5 m, nearest-volume 8/12/16
missed 279/245/220 and still excluded 00202. These exploratory 16 and
uncapped controls were isolated AV probes, never published profiles.
[Trial report](../../../main_project/tests/.checks/ph-lighting-rendered-range-02b2218086d54d1b8ce7eab657ca4068/range-result.json)
GPU medians for 8/12/16 were 8.29/9.11/11.87 ms with p95 values
10.48/11.08/12.34 ms. These short sequential blocks indicate why adding
slots alone was unattractive. Timing varied across runs.
Multiplying height by five in the rank helped along the gallery but missed
256 bright samples looking down the steps at both 12 and 16. That comparison
motivated view priority. With the new ranking, eight still misses far-wall
00221 at the steps. Keep 12, the smallest successful tested tier. Leave
13 invalid. Allow 12–64 m for mod tuning and a measured wider control.

The rig now caches only local candidates at 0.75 m position samples and
ranks at most 12 winners with stable source-ID ties and a 1 m retention
margin. Aim events use actual facing, also when stopped. A continuous
direction weight on positive distance outside a light volume favors the
view while protecting nearby offscreen illumination. A strict facing cutoff
would drop that illumination. The range fade runs from 45.75 to 50.75 m.
A preliminary trace exposed eviction on a 32° pan, so gradual swaps fade
down then up in one slot over 0.16 s. Fast discontinuities and first reveal
apply immediately. AV releases the current target set and stops processing
at settlement. No per-frame scan, ray cast, SAVE field or action log.
Fresh and native entry use current DATA, activated LOC and the committed
view. Session teardown frees the rig and subscriptions. MAGIC Light,
scenery audio, stealth and detection use their unchanged separate owners.

## Targeted observations

The stable gallery course uses seed material 0c followed by 31 zeros,
the active 1152×648 WorldTarget, 75° vertical FOV, D3D12 Forward+ on
Intel UHD 630, 60 fps cap and VSync. The camera samples are controlled
through the real view under a simulation hold. They do not move the player.
The ordinary walk is recorded separately. Compare these local captures.

| View | Previous | New | Observation |
| --- | --- | --- | --- |
| Gallery, 59 eligible | [22 m](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/gallery-old.png) | [51.5 m](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/gallery-stock.png) | 110/46,656 samples brighter, none darker. [Suppressing only 00202](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/gallery-without-far-light.png) isolates 51 of them. |
| Steps, 57 eligible | [22 m](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/stairs-old.png) | [51.5 m](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/stairs-stock.png) | 329 samples brighter, none darker, both pillars and both far corners lit. |
| Prior eviction, 17.97 m | [Lost](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/evicted.png) | [Prior light reinstated](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/retained.png) | Skeleton partially occludes the torch, with the masonry still visible. Both use the old fade. |

A clear sightline check and the isolated contribution establish the distant
effect at 33.87 m. Selection persisted at 41.84 m on the way out and back.
No obvious new wall or floor spill in these views. Thin surfaces, occluded
emitters and dense mods can still show spill or budget changes.

**Stock rendering.** [Headless range](../../../main_project/tests/.checks/ph-lighting-headless-range-4ea881bb3ac743688a3a09a0acb2e43f/range-result.json) passed 54 and
[rendered range](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/range-result.json) 81. Matched gallery blocks in order,
16 warmup draws then 48 distinct completed frames each, 195 visible draws
per frame, no shadow draws. Values are median / p95 / maximum, milliseconds.

| Block | World GPU | Render CPU | Draw interval |
| --- | --- | --- | --- |
| Previous | 9.87 / 10.89 / 11.53 | 0.51 / 0.89 / 1.57 | 16.66 / 17.30 / 17.41 |
| Stock | 9.67 / 10.05 / 10.14 | 0.47 / 0.54 / 1.51 | 16.66 / 17.43 / 26.33 |
| Stock repeat | 10.51 / 10.75 / 10.91 | 0.48 / 0.65 / 1.25 | 16.65 / 17.13 / 25.53 |
| Previous repeat | 10.87 / 10.99 / 11.25 | 0.50 / 0.76 / 1.25 | 16.63 / 20.50 / 25.13 |

The [earlier pair](../../../main_project/tests/.checks/ph-lighting-rendered-range-ecfaef9c6fe44152b981967ab702ad46/range-result.json) measured GPU medians of 7.31 and 9.56 ms.
The variation and cap preclude a speedup claim. Isolated long intervals also
occur at a stationary pose without any swaps. In the final 25 turn intervals,
16.62 / 17.08 / 26.41 ms, the full facing callback (including input
invalidation) took 0.27 / 0.80 / 1.08 ms over 26 calls. No repeatable
selection stall isolated. The ±1° probe retained all bindings. A quick 180°
turn and return restored the far light while the nearby 00305 stayed.
A slow 28° → 36° crossing gave 1.40 → 1.11 → 0.82 → 0.53 → 0.23 → 0
energy and recovered 1.40 on return. Processing stopped after settlement.

[Rendered held](../../../main_project/tests/.checks/ph-lighting-rendered-held-64b9434d4e0641e9bca1e06b1aa6cb9d/held-result.json) passed 63 opening checks. Twelve active lights,
43% of samples lifted over ambient, stock GPU 9.58 / 10.43 / 10.44 ms,
render CPU 0.37 / 0.51 / 0.58 ms, intervals 16.68 / 17.56 / 20.30 ms.
Control, ambient and both shadow budgets exercised. [Rendered walk](../../../main_project/tests/.checks/ph-lighting-rendered-walk-9d4c4598e5b54e6c8287394fa6ffed8b/walk-result.json)
passed 43 with one shadow, 489 intervals at 16.67 / 17.39 / 21.71 ms,
peak draw 4. Across 54 observations, 48 replacements including abrupt
fixture turns. Largest interval at replacement or shadow change 17.18 ms.
Both same-camera witnesses changed zero of 46,656 samples over threshold.
This earlier walk used the same 3°/30° policy before the angles became
profile fields. Exposing the same values, repairing invalid-input diagnostics
and changing other fixture stages leave those motion observations applicable.

**Local costs.** [Original costs](../../../main_project/tests/.checks/ph-lighting-headless-costs-88701ef087a943c190867a9172c2349b/costs-result.json) passed 58, [final costs](../../../main_project/tests/.checks/ph-lighting-headless-costs-aef8bcf11a2e42ee87fb859cb44b2065/costs-result.json)
59. Same 78 source positions. Medians for counts, median / p95 / max in µs
for 20 warmed fresh prepares and 780 detached anchor updates. Detached updates
price selection and immediate binding. Live fades are covered above.

| Profile | Prepare | Visited / eligible / active | Over budget | Admissions / swaps | Update |
| --- | --- | --- | --- | --- | --- |
| 22 m, 8 | 1648 / 1814 / 2136 | 27.5 / 7 / 7 | 33 | 288 / 229 | 58 / 98 / 138 |
| 51.5 m, 12 | 1648 / 1685 / 1688 | 78 / 51 / 12 | 70 | 466 / 432 | 185 / 225 / 249 |
| 64 m, 12 | 1599 / 1698 / 1832 | 78 / 62 / 12 | 78 | 470 / 458 | 196 / 228 / 250 |
| 51.5 m plus four distant copies | 7656 / 7839 / 8191 | 78 / 51 / 12 | 70 | 466 / 432 | 177 / 215 / 329 |

LOC projection 1250 → 1356 µs. One thousand stationary calls 348 → 298 µs
total. Wider cells visit most of PH. The index still excludes 312 additional
emitters at 256 m spacing and matches full-scan selections. Turns use cached
candidates. [Headless stock](../../../main_project/tests/.checks/ph-lighting-headless-stock-b2734b16a106416580c6ba723006efb7/stock-result.json) passed 29, including ordinary
movement and all 78 sources represented at a peak of 12. The
[stock launch check](../../../main_project/tests/.runs/launch-audit-headless-1fe04b4130b349dbb3e2cf744deb7564/stock-result.json)
passed 11 with unchanged 70 domains, 88 resources and 39,743 records.

## Mod review and repairs

- The selected-value projection lost replacement provenance for missing
  records. A whole-profile replacement could remove the shipped selection,
  blame the shipped scenario and prevent explicit omission. [Reproducer](../../../main_project/tests/.checks/ph-lighting-headless-invalid-a6379b4c574545029be60d1a119c9ed7/invalid-result.json)
  failed that assertion. DATA now projects replacement provenance on a missing
  target. Scenario validation uses it for a shipped reference and preserves the
  selecting field provider for an authored bad reference. [Invalid](../../../main_project/tests/.checks/ph-lighting-headless-invalid-7f1f7f263f6642e8848f0bb8e2b9c969/invalid-result.json)
  passed 6, distinguishing the bad budget, reference and replacement. Omitting
  the replacement preserved a later add while unrelated failures still blocked
  publication.
- Exposed turn and snap angles alongside direction weight and swap duration.
  Complete old v1 records remain distance-only and immediate.
  [Selectors](../../../main_project/tests/.checks/ph-lighting-headless-selectors-3886dd501aaa4467b48821cda8399ed7/selectors-result.json) passed 50 including malformed, nonfinite, range,
  shadow and selector cases. [References](../../../main_project/tests/.checks/ph-lighting-headless-references-64bfe0c27633412a9b74133e90924bdd/references-result.json) passed 48 through
  packages A/B, atomic rejection, specific omission and stale ticket,
  loose precedence, locked menu, field ownership and the live five-slot
  renderer. A 4° turn stayed below the custom 6° threshold and 8° crossed it.
- Native restore used separate [headless writer](../../../main_project/tests/.checks/ph-lighting-headless-restore-345269a7c20c42858b0a06a7d01e2a57/writer-result.json) /
  [reader](../../../main_project/tests/.checks/ph-lighting-headless-restore-345269a7c20c42858b0a06a7d01e2a57/reader-result.json) (45/32) and
  [rendered writer](../../../main_project/tests/.checks/ph-lighting-rendered-restore-824c553c1ab14d0386b71745b9ca7d0c/writer-result.json) /
  [reader](../../../main_project/tests/.checks/ph-lighting-rendered-restore-824c553c1ab14d0386b71745b9ca7d0c/reader-result.json) (47/33). The full legacy replacement
  delivered 22 m / eight slots. A fresh loose addition selected through a
  scenario patch delivered 60 m / five slots / one shadow, bias 3 and
  ambient 0.46 on load. The saved pose, separate Light spell, canceled
  replacement and title retirement passed. The final measurement-only changes
  to costs and gallery sampling do not affect these outcomes.

The [retention record](../../../main_project/tests/.checks/ph-lighting-rendered-range-6a54b52ec0d743e68c8418c03cc76f13/retention.json) lists the exact 23
lighting roots plus the launch root. Includes discovery, control trials,
an early test type-inference failure fixed before qualification and the
expected failed mod reproducer. Archived and verified 196 input files,
removed those copies, 64 caches and 46 redundant captures after process exit.
Lighting evidence retained 203 files / 9,243,046 logical bytes before the
receipt. Launch retained 11 files / 6,564,836 bytes after direct compaction.
No copied build. No global inventory.

**Human retest.** Relaunch, load a visit at the throne, look along the banner
gallery toward the torch under the stair opening, back away, pan and turn
back. Then look down the central stairs at the two far corners. Human visual
acceptance, the PH-20 continuation and PH-25 checkpoints, parent IMP-024 /
IMP-035 and AV-004 joint gates remain open. Comprehensive verification and
Windows debug/release exports are deferred awaiting explicit user instruction
and authorization.
