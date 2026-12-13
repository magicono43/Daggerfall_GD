# PH-18 performance workflow follow-up

Windows, Godot 4.7.2 stable ed1daf0bf, starting at clean `1de2e1d`.
The [assignment](../handoffs/PH-18-PERFORMANCE-WORKFLOW-FOLLOWUP-PROMPT.md)
follows the [review](PH-18-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md)
of [Sol's delivery](PH-18-DUNGEON-LIGHTING-2026-12-13.md).
The later commit added the review, handoff and task note only.
Commands below use PowerShell 7 at the repository root. Run names are
relative to `main_project/tests/`. Each launcher records its own inputs.

## 1. MAGIC and stock

Godot `--headless --path main_project --check-only --script res://tests/magic_casting_cases.gd`
with disposable APPDATA, LOCALAPPDATA and log reproduced both parse errors
at 69–70. Fresh and native entry call the same three-argument preparation
before publishing services. No narrower existing service hook at that point.
One test-only LaboratoryEntry now propagates the result and installs once
on first success. Health precedes condition or defense services, including
defense's replacement of prevention. No spell or session code changed.

`& ./main_project/tools/verify_magic_casting.ps1 -Mode headless -Stage logic`
passed 158 in `.runs/magic-casting-headless-bdf103d84f4d4e219263cdc075ce5541`,
including rejection without services followed by ordinary entry and a
single laboratory registration.

Rechecked the reviewer's failed stock result `53414c0d` and all content
changes since `51c0abd`. The existing scenario changed its lighting and
provenance in place. The only addition is one privateers-hold record in
av.dungeon-lighting:profiles. Added just that independent expectation.
Both launch paths still reject unexpected domains, paths and record counts.

All 23 casting and transitive fixture entry scripts passed independent
`--check-only` invocations after repair, including HealthEntry's subclasses,
timed, spell presentation, enemy spellcasting, hands and archery.
Logs by script in `.checks/ph18-followup-1232`. These are parse checks only.

`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock -CountInputs`
passed 11 in `.runs/launch-audit-headless-b3f9c7c3af91410da90ed53d016f13f8`.
With that directory as `$run`, `& ./main_project/tools/show_publication.ps1 "$run/stock-result.json"`
confirmed 69 / 86 / 39,640 and scenario input of 16 domains, four
targets, 22 resources, 1,076 records. These are supplied counts only.
This diagnostic overlapped individual parses. No timing inference.

`& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`
completed with workload data `2EE9EF45` and 39,640 records in
`.runs/launch-audit-rendered-21a08f6ef7d442c19fab0fbf8415ea85`.
Keep fresh-profile.json (21 checks, geography/layout misses, process
draw/menu/PH 2.591/23.038/28.058 s) and saved-profile.json (18 checks,
both hits, 2.504/11.454/14.949 s) as separate baselines. One launch each,
50 ms polling. Compare only like stages with matching workload and content.

## 2. Lighting selectors and recovery

One integer range check per contributed fixture during DATA preparation.
The unsigned 16-bit texture decodes as nine archive and seven record bits.
No new dependencies or per-frame validation. Test both ends and preserve
the exact selector key, whole nested groups and cross-dungeon support.

Use `& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage <stage>`.
Lighting IDs below expand to `.checks/ph-lighting-<mode>-<stage>-<id>`.
Selectors `0899e172b1604f53abb9e5ab32f95e50` reproduced acceptance of 512
and 999. Changed only the upper bound to 511. Selectors
`4c63014f422545148c287752feed4666` passed 17 (including 0/511, 127/128,
negatives, key mismatch and top-level patch). Invalid
`7bc656852e204ddf910ca53aa9cdbe9c` passed three loose negatives.
References `30ab6ae3ecc84d02b1c310b2cd10dd61` passed 44 with two
disposable packages through the complete startup composition. Both
file-specific errors stayed with A after B changed the same records.
Omitting A's profile file still blocked the missing scenario reference.
Rejected stale token, omitted on the current ticket, rebuilt and locked.
A's other change vanished with its invalid file. B's scenario provenance
and shadow survived. AV used one shadow and the loose five-slot budget.
Shipped bytes, selectors, adapter dependencies and valid value paths are
unchanged. Reuse point 1 counts and cache outcomes, with its original timings.

## 3. Held world measurement

Measure the active world SubViewport at the opening fire. Keep the camera,
layout, presentation settings and other lights fixed. Warm each state and
sample completed draws, with a disabled control and pixel readback outside
the measured window. Test-only, no gameplay scheduling or persistence.

Run `& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage sampler`
for unavailable, zero, stale, gap, incomplete and valid controls.
`b7dd3e5c0b84453d96ceefc1cbd73f7b` passed seven. After adding the gap
guard `f1c68886f44f45e3b65e5c2daadd7913` passed eight.
`& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage held`
writes held-result.json and held-{ambient,stock,one,two}.png in the printed
directory. Initial runs `cb26f7f503b943038bd7c2396b2c5ac2` (54) and
`40427faaf15f4f04b01be9ae78fcb1f1` (61 with explicit delay and draw-work
checks) found a 7 mm variation in initial height before ground settlement.
Use only within-run comparisons. Added a settle period and eye check.

The [sampler](../../../main_project/tests/held_view_sampler.gd) borrows
a normally unmeasured WorldTarget for one block, disables measurement and
retires bounded deferred replies before returning. Post-draw and device
sequences must advance. Wait out device latency after changing lights.
Device stamps check freshness, without claiming an exact join between
a CPU observation and a delayed GPU frame. No pass profiler required.
The fixture owns the temporary simulation/input/save hold, facing and
visibility. It restores them before checking timings, even on unavailable
results. Invalid timing fails the command while retaining independent
observations. No session observer or SAVE state added.

## 4. Lighting decision

Rendered held `d40f56619e2947fdb1e3a443f62f7c4d` passed 62.
WorldTarget 1152×648, D3D12 Forward+, Intel UHD 630, VSync on, 60 Hz
physics, 60 cap, FOV 75, eye (12.75, 1.603045, −41.8) facing the fire.
Stock DATA and ordinary PH scene, 123 visible calls throughout. Controlled
shadow flags from a fresh rig using the validated limits. Four active
(281, 252, 221, 257) out of eight slots, no other lights. 43.0% of
sampled pixels brightened by >0.04 versus ambient. 16 warmup draws
(device delay two), 48 samples per block. Median / p95 in ms.

| Fixed lights | World GPU | Render CPU | Draw interval | First two shadow draw counts |
| --- | --- | --- | --- | --- |
| Ambient alone | 6.39 / 6.89 | 0.62 / 0.80 | 16.69 / 16.91 | 0, 0 |
| Stock | 10.09 / 11.40 | 0.36 / 0.73 | 16.63 / 18.17 | 0, 0 |
| One shadow | 7.91 / 8.41 | 0.37 / 0.47 | 16.68 / 17.19 | 13, 13 |
| Two shadows | 11.06 / 11.42 | 0.35 / 0.39 | 16.67 / 16.86 | 31, 31 |

Warm shadow submissions then dropped to zero. Both shadow captures
had identical PNG bytes here. The second source still incurred shadow work.
Stock control without viewport measurement 16.65 / 17.25 ms. Median
synchronous observer work 10 µs off, 19 µs stock on, excluding deferred
and renderer cost. The cap masks differences. GPU medians for stock vs
one shadow varied (10.37/9.40 and 9.23/9.33 in initial runs). No evidence
to enable shadows by default, generalize to FPS or rank one shadow
as cheaper. Keep the visible stock contribution.

### Architecture before changes

At activation, association compares eligible fixtures with lights in
their own occurrence. Compare the existing grid and eight slots with
a linear scan feeding the same ranking, retention and pool. A linear
scan drops bucket storage and 27 lookups per sample but visits every
emitter. Per-emitter nodes would keep 78 renderer handles even before
growth and still need selection for mod budgets. Both pool designs wake
on committed displacement, ignore cosmetic offsets, retain only the
current activation during cancellation, and rebuild from current DATA,
LOC and restored MOVE eye. No saved handles or ticking while still.
Check one real walk, then vary distance or distant occurrences separately.

### Motion and visibility

`& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage walk`
uses a loose one-shadow patch, ordinary MOVE input from the opening
through the corridor to the stair approach and no combat journey.
`a3bca43e2fe648e98dcc348f7c2eeee1` exceeded the shared walker's
35-tick deadline on a long straight segment. Shorter segments in
`bb29a9accff14a438bb4f7e632797de1` reached all three replacements
but stopped near (22.10, 0.91, −19.40). Cause beyond the crossing
unresolved. Use the observed bends ending at (21.75, 0.91, −19.40)
with no planner inside timing. Discarded the image comparison in
`e6132f9e9d9b49bda2aec9c54af6aa33` because its rolling camera reference
could advance past the selected draw. Freeze and check the recorded pose.

`f7eb9f11c465433c93c9a96595c7e5fc` passed 43. 38 sampled sets,
477 draw intervals, median/p95/max 16.64/18.28/29.38 ms. Peak at
draw 1. Shadow owner 281 → 252 → 78 on draws 195/256 (0/9 shadow
calls on those draws). Slot replacements on draws 299, 439 and 454,
the latter two at capacity. Event intervals 15.31–17.15 ms, next three
at most 18.70 ms. These include input, simulation and fixture work.

After timing, replayed adjacent camera transforms and fixed-light states
under a hold. Reviewed the corridor shadow switch (256) and the full
pool swap by the wall (439). Each after image matched its prior-lights
control byte for byte at that same camera. No visible pop or new spill
there. Limited sightlines, particularly the close wall. This does not
exclude intermittent flicker, persistent wall spill, other floors or
repeated backtracking. Retain existing retention and fades. Extra shadow
hysteresis would change ownership, and crossfades would need spare slots
or dim other lights. These samples show no visual benefit to justify either.

### Preparation and growth

`& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage costs`
passed 58 in `1d9d001313d2454a81cafc8f41e69528`. LOC projection 1,291 µs
once. 71 positive lights, 186 flats, 100 eligible, 93 associated, seven
standalone. Controlled distant case adds four detached copies at 256 m
intervals with distinct IDs. Same 78 stock anchor path and eight slots.
Three warmups then 20 individual fresh prepares, plus separate source
resolution calls including association. One accounting and one warm
sweep then ten timed sweeps (780 update calls per case). Microseconds.

| Case | Prepare / resolve medians | Visited median / max | Eligible median / max | Over 8 | Admitted / swapped | Grid median / p95 | Full scan median / p95 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 22 m | 1560 / 1475 | 27.5 / 50 | 7 / 19 | 33 | 288 / 229 | 53 / 91 | 60 / 100 |
| 40 m | 1552 / 1475.5 | 66 / 67 | 31 / 52 | 66 | 319 / 296 | 156 / 223 | 156 / 222 |
| 22 m distant | 7773 / 7454.5 | 27.5 / 50 | 7 / 19 | 33 | 288 / 229 | 55 / 92 | 121 / 161 |

Work reconstructed outside timing from actual buckets and occurrence
sizes (2,808 → 14,040 association comparisons). Counts match the review.
Full scan uses one bucket with identical 27 probes, sort and pool. A
dedicated flat implementation could omit the probes. Selected ID digests
match for each pair. Admissions count new IDs, swaps pair simultaneous
exits and entries. Stationary 1,000 direct calls took 282–285 µs, 0.74 m
retained bindings and 0.76 m woke selection. No idle scheduler.
Keep the grid (41 → 218 cells with distant growth) and sort. Distant
placements raise one-time costs while preserving local visits. The wider
range raises sorting work, but measured peak grid update was 289 µs.
No proven return from a top-eight implementation or an additional fixture
index at these volumes. Dense single-occurrence mods remain a risk.
No use of comparator growth mode for distance or these isolated samples.

### Verification reuse

Rendered `-Stage stock` passed 40 in `0c0df7b23502426786b0fa163d063048`
after sharing the fire contrast helper. Rechecked the original [lighting
reports](PH-18-DUNGEON-LIGHTING-2026-12-13.md#focused-verification)
and their recorded dependencies. Reuse headless stock (29), rendered
survey (22) and independent writer/reader pairs (44/31 headless, 46/32
rendered) for unchanged valid profiles, cancellation, MAGIC, restoration
and release. Only the invalid archive bound, test branches and launcher
differ in their file inventories. No selection, native reconstruction,
PH-19 audio or gameplay changes. Reran the review's offline
`compare_performance.ps1` command on the original combat reports, MATCHED,
equal 256-tick trace hashes. This establishes no live pool transitions.
No earlier timing describes a fresh execution of this tree.

## 5. Workflow and compatibility

`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage compatibility`
passed 15 checks in `.runs/launch-audit-headless-47b01fee1ffb43f69b828327d03d21a0`.
The four MAGIC scripts loaded before full preparation. A controlled
rename in a detached resource map produced both exact add/remove
diagnostics despite unchanged counts. The actual candidate matched 69
domains, 86 resources and 39,640 records. No expectation rewriting,
global hook, profile capture or extra compilation on normal launches.
The shared stock assertions are unchanged. Reuse point 1 counts and
launch evidence with the opt-in branch off.

AGENTS now names the short stock check. The [guide](../PERFORMANCE_ENGINEERING.md#check-rendering-and-bounded-pools)
and [test notes](../../../main_project/tests/README.md) cover the focused
commands. Updated only [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
and [review-performance](../../../.agents/skills/review-performance/SKILL.md)
and their identical user copies. Verified hashes before writing and after
copying (F28BAFF5 → 0401DE6C, FD1921FF → C3BEEF11). Skill-creator
quick_validate.py passed all four. Removed temporary PyYAML 6.0.3.
Validation details in `.checks/ph18-followup-1232/validation.json`.
The cost levels, Point 7 rubric, review and original trial remain intact.
Both launchers parsed. Checked documented selectors, 20 changed links,
six anchors, skill parity and Git whitespace. Guidance had static checks only.

### Review map and retention

Only runtime change is the archive limit in
[DATA lighting](../../../main_project/scripts/data/dungeon_lighting.gd).
See the [contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md).
Under `main_project/tests`, review magic_{casting,health,conditions,defense}_cases,
stock_composition, launch_audit, ph_lighting_cases, held_view_sampler
and lighting_{reference,view,walk,cost}_cases. Launchers are
[profile_launch](../../../main_project/tools/profile_launch.ps1) and
[verify_ph_lighting](../../../main_project/tools/verify_ph_lighting.ps1).
Linked from IMP-003, IMP-005, IMP-024 and IMP-035. No readiness change.

All owned children exited. Checked containment, reparse points and engine
activity for 20 exact roots. Retained 125 SHA-256 verified input entries,
reports, identities, logs and captures. Removed 63 shader or archived
baseline caches in addition to launcher compaction. Final retained
size 6,679,052 logical bytes across 263 files, including the audit and
skill validation copies. See `.checks/ph18-followup-1232/owned-roots.json`
and `retention.json`. No copied build, historical cleanup or global
measurement. Certificate-store warnings did not affect local verification.

### Remaining gates

Review the opening fire, corridor turns and stair lighting in motion on
the intended display. Check wall spill, enemy silhouettes, repeated turns
with modded shadows and Light across save/load. These are simulated
inputs and limited views. Human acceptance, the user-run third Sol trial,
parent IMP-024/035, AV-004, joint native SAVE continuation and milestone
gates remain open. Comprehensive verification, broad performance and
platform sweeps and Windows debug/release exports are deferred awaiting
explicit user instruction and authorization.
