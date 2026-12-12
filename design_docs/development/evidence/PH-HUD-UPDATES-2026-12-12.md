# Privateer's Hold HUD update cost, 2026-12-12

[Point 5](../handoffs/PH-POLISH-HUD-UPDATE-PERFORMANCE-PROMPT.md) on
`ad087e6`, after [the validation changes](PH-VALIDATION-POLICY-2026-12-12.md).
Implemented and targeted-verified. Prior acceptances stand. The handoff and
its IMP-024 preparation note were present at start.

## What changed

- [Vitals](../../../main_project/scripts/char/vitals_view.gd) reads detached
  CHAR metadata on every refresh. It compares current and maximum pools,
  fatigue scale and breath before writing individual bars and labels. The
  four native exact rows survive effect churn. The view still checks MAGIC
  every refresh and validates every new snapshot. It compares availability
  and disclosed groups separately from the provider revision, updates text
  in place, resizes control lists at their ends and retains warning-first
  order. Icon keys are scoped to current configured slots. No gameplay,
  disclosure, clock, AI, physics, world, asset, FPS overlay or SAVE changes.
- [HUD](../../../main_project/scripts/ui/gameplay_hud.gd) consumes those
  compact facts in the same frame. The old presenter mutated an array shared
  with its previous packet. New arrays preserve comparison even for changes
  to a single warning. Custom packet copies and all real-time work continue.
  Animation, frame geometry, aim and moving content still run at display cadence.
  [HUD contract](../../../main_project/scripts/ui/GAMEPLAY_HUD.md) and
  [composition contract](../../../main_project/scripts/av/VIEW_COMPOSITION.md)
  document the inputs, consumers, invalidation, callback checks and release.
- [HUD cases](../../../main_project/tests/ph_hud_cases.gd), [controlled reader](../../../main_project/tests/controlled_disclosed_effects.gd)
  and [launcher](../../../main_project/tools/review_ph_hud.ps1) add selectable
  stages and track the disclosure fixture's source. Counters in a test subclass
  stay out of ordinary play. The original passive-only loop and its assertions
  remain, alongside a separate loop calling both actual presenters.

## Configuration and reproduction

Run from the repository root. Windows Godot 4.7.2 stable ed1daf0bf console
SHA-256 `c8f0a6bc45a19b33`, D3D12 Forward+ Intel UHD 630. Stock HUD, complete
adapter composition, DATA opening, zero gameplay seed, cosmetic seed 241216,
flat running/look driver, five pursuing rats, all AI, 45 bodies and sprites.
20 seconds, 1152 × 648, 60 Hz, VSync 1, max FPS 0. The separate HUD launcher
uses its 60 FPS cap. Input was simulated. No export or editor project copy.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
& ./main_project/tests/.runs/ph-hud-5/profile.ps1 -PopulationFocus frames-crowd -CrowdCount 5 -AIDetails -Label <unique-label>
& ./main_project/tools/review_ph_hud.ps1 -Mode <mode> -Stage <stage>
```

The setup smoke appended `-SetupOnly` to the first command. The second uses
copies of point 4's listener and launcher under the new `ph-hud-5` root.
Use fresh labels. Root IDs below are relative to `main_project/tests/.runs/`.
Full inputs and checks are in each source identity, fixture, result and log.
Classic manifest `cc94fd2116ccd2c6`, effective sources `d56d9665c2ba8088`,
original block `a60f8307660bc6d0`. Population launcher `2bdfa586fc6f6353`,
frame fixture `1fb1a95626f385f2`, crowd `7329d27464aeaea9`.
Vitals / HUD SHA-256 prefixes were `1c4d34661c15288f` / `d5cb820caba0715e`
before and `f8397178422bfd15` / `881f9508857cea34` after.

## Ordinary HUD checks

The following roots use `ph-hud-<mode>-<ID>`. All passed. The Godot system
certificate-store diagnostic occurred before and after and is already
excepted by the launchers. No external download was needed.

| Mode and stage | Assertions | ID |
| --- | ---: | --- |
| rendered updates before | 65 | `abee3b8678e94e92bc502720e5141969` |
| headless boundaries before | 17 | `56fa04fac4fe4c6d9a1c3742772f28f5` |
| rendered interaction before | 32 | `029d0478320349f6aeb729427f3143f2` |
| rendered settled layout | 11 | `0b63dd355c054cbebd0142ecbe759a27` |
| rendered settled + input | 11 | `ec1dc234f5424dcab51fc86c8d36f10f` |
| headless boundaries first content | 17 | `31816ed20c854f21838c8ad4c9d17631` |
| headless boundaries expanded | 38 | `34c3e0fa664543ca838e75e1d8340839` |
| rendered updates first content | 105 | `11aae16818bb4a04963388595a3b19f3` |
| headless boundaries | 39 | `4de5b9ab30664907ae7ae97d8bd1e655` |
| rendered updates | 106 | `67070da82f684f9cb6a74a9038db1cc6` |
| rendered mod → invalid | 27 + 2 | `3c9820f5fb474a0883fca22b945cd113` |
| headless settled | 19 | `d82e794c42bc46c4946afbb5dccd9586` |
| rendered interaction | 33 | `0232bdedb910422493868f94aee91fbf` |
| rendered check → reader | 153 + 18 | `7fd50b87e49f464788e81d2e18445e44` |
| headless updates | 80 | `8b6a76855af2413ba149026013d59906` |
| rendered dfu | 58 | `b5576a8f31d24afebded498e9f19f55e` |

Rendered 1,000 synchronous settled calls, ms total, vitals / both presenters,
were 54.951 / 120.264 before, 45.812 / 108.709 after layout,
45.481 / 109.671 with input, 51.702 / 100.310 with content and
38.273 / 100.735 final. Input by itself was within noise. The final writer's
original second-presenter-only loop measured 53.112 ms and both together
99.673 ms. No gameplay tick occurs inside the synchronous loops. In 30 ordinary rendered
frames with real MAGIC reporting zero groups, seven new revisions caused
seven rebuild passes before and zero after. Final headless updates saw five
changes and zero rebuilds. The existing rebuild diagnostic now counts changes
to each child list's length, including initial creation. The settled delta isolates
revision churn from initial construction. A synchronous test subclass with real owners
counted initial layout and input, **0 / 0** applications over 1,000 further
refreshes, one immediate layout on style reveal and one input application
each on modal entry and exit. Twenty covered refreshes added none.

- Actual entry, jump and fatigue trail, heading, cursor, mode, preferences,
  requester hide/reveal, pause expiry, Status priority, world interaction,
  sampled pointer hit, native Close, Back, font size, reparent focus, no
  activation behind the HUD and no stale chrome passed. At 800 × 600 docked
  the sampled HUD was 420 × 306 canvas units at (27,531), scroll 20, Status
  (0,265) size 412 × 41. Geometry and scroll matched with constant pools.
- Controlled disclosure exercised unavailable → empty → populated, a fresh
  equal snapshot, stable nodes and icon, changed lifetime, warning order,
  suppression, expiry, overflow, invalid snapshot, recovery, creation under
  pause and retirement inside a read. Zero capacity and breath used a detached
  presentation packet. These do not qualify additional MAGIC or MOVE mechanics.
- Actual factory/override and invalid mod checks included a controlled
  metadata-only view change, independent packet mutation and Rest window
  suppression. Native writer committed character 1, slot 1, generation 2,
  restored into a different scope, rejected the old callback and launched
  a fresh reader. Both read current CHAR. The reader restored labeled style,
  crosshair off, Talk, east, one current load notice and no queued replay.
- Baseline and final interaction PNGs matched byte for byte (4/4). Of eight
  matched updates captures, seven matched exactly. All 860 differing pixels
  of `hud-effect-details.png` were within the fatigue digits (446–553,
  260–274). 99.6875 → 99.671875 was one internal unit after extra interaction
  frames. The final exact label matched CHAR. Reviewed Minimal, Info, labeled,
  resized dock, scrolled dock, controlled overflow/details, modded cue and
  cold restoration. Reviewed the DFU stage's controlled scrolling stack
  and temporary loss trail through settlement as well. The final test-only addition of the synchronous counter
  in `settled` did not change previously checked stages or production.
  Final HUD cases `a8bed86da05c559b`, prior `1086f67238db6714`,
  controlled provider `c7290b8d996d1734`, launcher `a14a34452652c70f`.

## Direct attribution

Separate five-rat function profiles. Numbers are self / inclusive ms per call.
The wrapper now delegates to `_refresh_current`, so the former monolithic self
time is split across methods. The two presenter totals include their callees.
The canvas draw occurs separately. No inclusive child time is counted twice.

| Function | Before | After |
| --- | --- | --- |
| Vitals refresh | 0.54448 / 0.72527 | 0.00096 / 0.12589 |
| ↳ Current binding | inline | 0.00851 / 0.12361 |
| ↳ Visibility | inline | 0.01146 / 0.01553 |
| ↳ CHAR presentation | 0.00601 / 0.02159 | 0.00582 / 0.02129 |
| ↳ MAGIC snapshot | 0.00838 / 0.04966 | 0.00785 / 0.04872 |
| HUD process | 0.04900 / 0.19449 | 0.03435 / 0.18628 |
| ↳ Canvas present | 0.01780 / 0.06690 | 0.02521 / 0.07633 |
| Canvas draw | 0.00603 / 0.08018 | 0.00547 / 0.07967 |

Before / after counts were 320 / 371 for each of refreshes, CHAR reads,
HUD processes, canvas submissions and actual canvas draws. Separate profile
totals recorded 234 / 240 MAGIC snapshot reads and validations. MAGIC checks
its own revision again inside each read. Baseline layout and input ran inline
all 320 times. The original control branch always rebuilt on a changed
revision, even with zero groups. Final layout, input, compact preparation and
detail reconstruction calls were absent from the 2,048-function report.
The direct counts above cover the settled case independently.
The final profile made 21 vital-update passes.

Both presenters together fell from 0.91976 to 0.31217 ms/draw. Including
the separate canvas draw gives **0.99994 → 0.39184 ms/draw** (60.8% lower).
Canvas present rose 0.00943 ms within the second presenter. The profiled
script process averaged 4.124 → 3.485 ms over 319 → 370 complete intervals
(1,205 → 1,201 ticks). The first draw opens an interval. Profiling changes
cadence and costs. Use the unprofiled table for natural comparisons.

The first content profile measured 0.12623 ms refresh and 0.18825 ms HUD
process, 362 draws, 241 snapshots and 21 vital updates. It preceded the
theme and window observer refinements and final scope checks. Every moving
frame still needed a packet. No extra packet cache or sampling rate change
was justified. Layout can still cost work on reveal and after deferred
container sizing. Focus, hit and settled checks cover those boundaries.
No separate reveal latency or GPU speedup is claimed. Captures
`before`, `content`, `final` under `ph-hud-5` have SHA-256 prefixes
`270b18ecd6d50069`, `a5c164467dde4fcc`, `50b9d2079da92927`.

## Natural frame timing

No profiler, extra counters or competing jobs. Of 704 recorded inputs,
only the two HUD scripts changed. All three data hashes matched. Values in
ms are mean / median / nearest-rank p95. FPS is 1,000 / mean frame ms.
Each draw interval consumes the recorded number of physics steps in order.
A due tick runs 44 band checks. A quiet tick runs none. One or more due ticks
make a due frame. Two ticks outside complete draw intervals in each run
remain in physics statistics. See `ph-hud-5/analyze.ps1 -Ids <ID>`.

| Sample | Frames / FPS | Frame | Script process per draw | 1 / 2 / 3 physics steps |
| --- | ---: | --- | --- | ---: |
| Before | 792 / 39.63 | 25.231 / 23.016 / 36.039 | 3.322 / 3.154 / 4.223 | 403 / 371 / 18 |
| After | 895 / 44.76 | 22.342 / 19.357 / 33.491 | 2.973 / 2.925 / 3.442 | 597 / 292 / 6 |
| Before quiet | 472 / 43.67 | 22.898 / 18.587 / 32.413 | 3.319 / 3.184 / 4.213 | 274 / 194 / 4 |
| After quiet | 576 / 48.92 | 20.443 / 17.069 / 30.703 | 2.996 / 2.962 / 3.452 | 419 / 157 / 0 |
| Before due | 320 / 34.88 | 28.672 / 30.919 / 42.619 | 3.326 / 3.112 / 4.246 | 129 / 177 / 14 |
| After due | 319 / 38.80 | 25.773 / 21.858 / 36.293 | 2.931 / 2.859 / 3.442 | 178 / 135 / 6 |

| Ticks | Count | Before physics | After physics | Over 16.67 ms before / after |
| --- | ---: | --- | --- | ---: |
| All | 1,201 | 12.910 / 12.204 / 16.621 | 12.783 / 11.960 / 16.591 | 59 / 59 |
| Quiet | 881 | 12.095 / 11.685 / 15.531 | 11.947 / 11.589 / 15.418 | 20 / 16 |
| Due | 320 | 15.154 / 14.761 / 18.574 | 15.085 / 14.665 / 18.539 | 39 / 43 |

Script processing fell 0.349 ms/draw (10.5%). Multi-step intervals fell
from 389 to 298. Mean physics presentation was 0.953 → 0.945 ms, NPC
movement 3.382 → 3.324, sensing 3.028 → 3.015 and player motion 2.661 →
2.639. Preparation took 19.629 → 19.260 s. Both had 21 activity commits
and 70.945 m travel. Probes differed by one (12,103 → 12,102). Natural
pacing samples input at different moments. One pair cannot isolate the
2.889 ms frame difference or establish a repeatable FPS improvement.
Due physics p95 remains above one step. The historical point 4 samples
(3.359 / 3.329 script ms, 38.40 / 40.57 FPS) are context only.

| Population stage | Assertions | `ph-population-rendered-` ID |
| --- | ---: | --- |
| Setup only | 75 | `4cb3fcfa1a6d41bb8202e0d5acb2c9f4` |
| Natural before | 85 | `5f77af8b9b7c49aaac8f10be7fcc039b` |
| Profile before | 85 | `fd30a36328ae42b1a2d7759c2fbc9341` |
| Profile content | 85 | `c38ccbc88f9d4fdabde3eb4b7244695a` |
| Natural after | 85 | `faec482ecd414b978cbf160cba0c6938` |
| Profile final | 85 | `c5d3b38f729d46619c425249375c048f` |

## Retention

`ph-hud-5/roots.json` lists only the 23 roots created here. After all child
exits and the activity check, direct population cleanup and the scoped
`compact.ps1` preserved logs, profiles, manifests, reports, captures and
entry-hash-verified input archives. Removed disposable runtime directories
and caches. Retained 407 files, 102,075,055 logical bytes, zero builds.
No global inventory or allocated-space measurement.

## Player review and remaining gates

Enter Explore Privateer's Hold. Turn, jump, change mode with 3 and check
the compass, reserve and notice. Open Pause → Settings → View and HUD,
switch Minimal to labeled, enable HUD sampling, enlarge the UI and try
docked mode in a smaller window. Scroll, open Vitals and effects details,
then use Back. Check Pause hides the HUD and resuming or reloading shows
current values without old notices. Switch back to Minimal.

Human PH review, parent IMP-016/024/026 acceptance, remaining real-provider
and joint gates (including full MAGIC/breath coverage, formal settled SAVE
preview and environmental presentation) and M2 remain open. Comprehensive
verification, broader regression, performance and platform sweeps, and
Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**. No unrelated NPC or historical sweep.
