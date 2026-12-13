# Launch performance, second pass · December 12, 2026

The goal is a fully validated saved menu in roughly 12–14 seconds on the
[first pass](LAUNCH-PERFORMANCE-2026-12-12.md) configuration. Base
`16b0249ba6412c1b325d51d1dba451c1edcb9f8c`, clean before this pass.
Windows, Godot 4.7.2 ed1daf0bf, 60 Hz, 12 logical processors, read-only
`C:/Games/Daggerfall/arena2`. All run IDs below are exact children of
`main_project/tests/.runs/`. Each run records its working source and engine
identity, fixture, output and isolated storage. No player files or classic
data changed. Timings are individual observations, excluding editor Play.

## Choice and equivalence

The previous saved hit took 17.366 s to menu, including 11.892 s of DATA.
Geography and layout generation plus intake took 4.918 s. Added opt-in
per-row measurements to separate schema, source and identity/provenance
work. Kept the existing 60.7 MiB v1 cache and all validation. After splitting
the work, assembling metadata on 15,325 geography and 16,546 layout rows
took 106 and 123 ms on separate threads. Persisting more metadata would
save little versus the extra integrity checks, I/O and invalidation inputs.

DATA stages three independent shipped inputs together and transfers each
result into its original sorted position. After all inputs including MOD
and loose files, two independent references/index checks overlap the ITEM
appearance checks. No dependency reads a concurrent index. The registry
joins both helpers before using the results or returning. NPC, scenario
and variant checks request detached values only for their actual links.
See the [publication contract](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md#shipped-baselines)
and [startup guide](../../../main_project/scripts/startup/README.md#entry-and-preparation).

* Headless smoke `launch-audit-headless-40d9c13656b84ea59e069d954121dc56` passed 9. Headless
  baselines `launch-audit-headless-9ee73940ea0b44219fe2e7353a012136` passed 36. Compared all
  84 resource digests in publication order against sequential byte intake
  and compared exact typed values, tokens, indexes and SAVE projections for
  the three generators. Retained authored replacement, patch, loose winner
  and late failure cases. The 8.613 s DATA observation had no cache writes.
  The sequential comparison used warm application bytes and a new ticket.
  This checks equivalence, not comparable startup wall time.
* Smoke `launch-audit-headless-3c3d8c1227f3446b84d90417e4903d48` exposed missing identity and
  winner in the synthetic NPC slot when reporting a removed block. Added
  both fields and a provenance assertion. `launch-audit-headless-faa40cd195c147e88499bc9840ec72ee`
  passed 21, including cross-package placements, mutation isolation, alternate
  and missing-reference diagnostics. Later changes synchronized the monitor's
  error count and added dispatch observation for the interruption checks.
  They do not change the successful row comparison. The new selectors affect
  reference inputs, checked separately against full inputs below.

## Focused verification

* Headless projections `setup-preparation-headless-7344675db58d4613a2683f23e2bd904e` passed 85,
  comparing all 13 opted-in adapters against full inputs, including broken
  dependencies, issue context, indexes, breath isolation, public mutation,
  diagnostics and the committed composition. Breath copy/release 93/1 µs.
* Rendered controls `launch-audit-rendered-a04f727adc9641adbc8eab702ed21a1a` passed 18.
  A new selection superseded the first request after helper dispatch.
  Cancellation, retry and subsequent Continue still work. Enter to rendered
  response 10.990 ms. Recorded 1,159 focus changes and a maximum 18.001 ms
  between consecutive responses within a DATA pass. The largest frame
  interval over all phases was 220.582 ms. These metrics cover different
  intervals. Rendered interrupt `launch-audit-rendered-2cbf0821d2f7466fa4b6f57093899b62` passed 8.
  Quit after dispatch left the menu unpublished and the process exited
  without errors from outstanding threads. No interactive desktop access or
  new manual review in this pass.
* Rendered publication `setup-preparation-rendered-e12e56fce9e842c78e044c4351644469` passed 117.
  This also checks the sequential registry path through the changed shared
  readers, validation monitor, rejection and entry transaction.
* The isolated checks reported the previously observed Windows certificate
  store diagnostic. Use the standard rendered timing invocation for the
  comparison. Timing, setup and cache courses used disposable roots and
  60 Hz. No export, broad regression, stress sweep or project qualification.

* Headless cache `launch-audit-headless-351cd35e56b04da38520bbb4052e766b` passed 15/14/14/14.
  Independent processes checked new packets, real installed and loose
  changes, substitute source rejection, same-size corruption, failed atomic
  replacement and recovery. Seed/hit DATA 8.466/6.347 s. Observed both
  packets used on hit. No packet, trust anchor or generator identity changed.

## Timing

Rendered `launch-audit-rendered-3803112a47934c2084216dac63f287ef` ran
`& ./main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360`.
Passed 16 setup, 13 saved, 13 saved miss and 16 setup hit assertions.
Same Intel UHD 630 D3D12 Forward+ stock composition as pass one, no player
mods, all 68 domains, 84 resources and 39,630 records, ordinary title action,
rendered Privateer's Hold and session retirement. Each column is seconds.
The first pass values come from its linked report. Draw, menu and PH are
process-to-marker times with 50 ms polling. Play starts at the title action
and ends at the PH draw on the engine clock. Do not add overlapping spans.

| Route | Draw | Prior menu | Menu | Prior PH | PH | Play to PH draw |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved, cache hit | 2.363 | 17.366 | 11.401 | 25.833 | 19.219 | 7.710 |
| Saved, cache miss | 2.472 | 19.803 | 14.434 | 27.708 | 22.485 | 7.901 |
| Automated setup, cache hit | 2.423 | 26.266 | 19.624 | 34.870 | 27.323 | 7.565 |
| Automated setup, cache miss | 2.549 | 28.338 | 22.426 | 37.683 | 31.608 | 9.048 |

The saved hit menu arrived 5.965 s earlier (34.3%) and PH arrived 6.614 s
earlier (25.6%). Saved hit DATA dropped from 11.892 to 6.532 s, including
4.378 s through intake. The three independent shipped preparations together
occupied 2.854 s wall time. ITEM still checked all required visuals, taking
1.053 s within the 1.082 s reference group. The three targeted adapters'
combined copy, validation and release fell from 815 to 175 ms. Session script
availability at 10.390 s on the engine clock overlapped DATA. No code was
deferred into first play. The largest sampled frame interval in saved startup
was 147 ms on hit, 160 ms on miss. Setup continued with reuse in 1.173 and
1.273 s respectively.

One sample per case, no concurrent demanding agent jobs. The desktop and OS
disk cache were uncontrolled. An application cache miss does not establish
a cold filesystem. The setup course waits for the mandatory screen and
automates selection. Human decision time is additional. The parallel route
costs more simultaneous CPU work and can have higher transient memory use.
Machines exposing fewer than four logical processors use sequential work.
No performance claim for those machines, other renderers or exports.

## Scope and recommendation

Stop this pass at the measured saved-hit result. The saved miss is slightly
above 14 s. If further launch work is requested, profile fresh geography
normalization and the overlap with session loading first. The saved hit
still used about 7.7 s between Play and rendered PH. PH optimization point
14 stays separate. No further script split, persisted validation shortcuts,
changes to visual fidelity, physics cadence or SAVE format.

Changed `main_project/scripts/data/` registry, shipped cache, NPC archetype,
M2 scenario and variant adapters, `scripts/rule/formula_error_monitor.gd`,
`tests/launch_audit.gd` and `tests/launch_baseline_cases.gd`, the two linked
contracts and [IMP-001](../tasks/IMP-001.md) and [IMP-005](../tasks/IMP-005.md).
Use the launch profiler stages above or the focused
`verify_setup_preparation.ps1` headless projections and rendered publication
checks. Prior acceptance is unchanged. Comprehensive checks, broad sweeps
and Windows debug/release exports remain deferred awaiting explicit user
instruction and authorization. No parent, SAVE or milestone sign-off.

## Retention

The ten named roots are all the outputs from this pass. After their children
returned, ordinary activity, exact containment, reparse and written-plan
checks preceded cleanup. Removed 34 reproducible files totaling 255,616,933
logical bytes (eight launch packets, 11 shader-cache files and 15 disposable
lease/sequence files). Verified 210 retained files by SHA-256, 3,384,041
logical bytes before cleanup journals. Kept reports, manifests, fixture
inputs, captures and logs. The publication result is stored losslessly as
`result.json.gz` with decompressed SHA-256 verification and a pointer in
`result.json`. Its root holds `publication-archive.json`, `cleanup-plan.json`
and `cleanup-result.json`. No full builds, previous-run cleanup, global
inventory or allocated-size measurements.
