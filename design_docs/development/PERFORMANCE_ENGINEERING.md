# Performance engineering

Use this guide with [AGENTS.md](../../AGENTS.md#integration-and-performance-checks)
when planning and delivering a change. Read the sections that match the risk.
An explicit performance review can use [review-performance](../../.agents/skills/review-performance/SKILL.md).
This guide grants no extra implementation, testing or export authority.

## Choose the smallest useful check

| Level | Typical change | Before editing | Before delivery |
| --- | --- | --- | --- |
| Routine | Tooltip wording, spacing or a local correction with unchanged work | Check the caller and confirm why cost should stay the same | Inspect the diff and perform the usual task checks |
| Targeted | A HUD refresh, shared query, save operation or recurring sensor | Choose a specific behavior, cost signal and comparable starting case | Exercise the changed path, including idle or repeat use when relevant, and compare the result |
| Architectural | Changing NPC scheduling, startup dependencies or how moving objects interact | Compare viable designs, identify what multiplies and select a representative growth case | Check behavior, scaling and cost across the affected owners and the real entry point |

Use the highest relevant level for the affected path. A one-line validator
can copy a whole catalog. An extensive text edit may change no runtime work.
Documentation and instruction-only tasks get text, link and structure checks
only. A visual tweak keeps the usual fast preview unless the update path changes.
There is no separate sign-off or new report for routine work.

## Before coding

For targeted and architectural work answer these questions in the working
plan or existing task notes. Keep it short.

1. **Who pays?** Trace one real trigger to its consumer. Include indirect
   calls through signals, queries, scene dependencies, validation and retries.
   Which part runs once, on change, on demand, every frame or every physics tick?
2. **What multiplies?** Estimate calls per update × items visited per call ×
   expensive operations per item. Check for a nested scan inside a cheap-looking
   helper. Separate total residents, eligible actors and actual candidates.
   Consider a supported mod that adds more entries.
3. **What can wait?** Identify the facts that must stay current while hidden,
   idle, paused or blocked. What wakes the system, invalidates cached work
   or releases resources? Which consumers need the result immediately?
4. **What would expose a mistake?** Choose a representative input, an observable
   cost and a behavioral assertion. Reuse valid evidence or capture the baseline
   before replacing the old path. For a new feature, measure the existing parent
   path and the added workload where possible. Label any missing comparison.

For architecture changes compare the simplest viable design with a plausible
alternative against the same cases. Consider preparation, steady work, bursts,
memory, invalidation, mod compatibility and failure recovery. For instance,
compare checking all objects with tracking eligible ones. Include the cost of
maintaining membership on spawn, changes, retirement and restore. Prefer the
simpler design when the extra machinery has no demonstrated value.

## While implementing

| Watch for | Prefer | Check the failure mode |
| --- | --- | --- |
| Per-frame polling or synchronized periodic checks | Work on relevant changes or eligible deadlines under the approved clock | No missed wakeups, late first response, changed RNG order or catch-up after pause |
| One full scan per actor, source or nearby query | Owner-maintained candidates and narrow current projections | Same-tick moves, stale handles, overrides and custom providers remain correct |
| Repeated deep copies, decoding or graph construction | Prepare immutable parts once per valid scope and isolate mutable outputs | Caller mutation, failed replacement or stale content cannot leak into live state |
| Many exact collision queries | Conservatively reject impossible pairs before exact tests | Check swept paths, thin solids, moving peers and saturated results. Unknown clearance must stay uncertain |
| Hidden UI building rows, drawing or loading art | Keep required facts current and refresh affected presentation when needed | Reopening shows current state and does not multiply callbacks or rebuild resources indefinitely |
| Eager dependencies or deferred blocking loads | Prepare what the next usable action needs, then stage remaining work safely | Measure the first handled input and first play. Keep validation, cancellation and publication gates |
| Growing caches, buffers, callbacks or retry records | Define the owner, consumers, invalidators and release event | Sample after settling, reopening or retiring. Confirm stale work is gone and required facts survive |

Before adding a cache, identify which inputs can change and how the owner
knows. Test one valid reuse, one change that forces refresh and the failure
path. A content ticket alone may not describe external source bytes or live
actor state. Follow [state lifetime](STATE_LIFETIME_POLICY.md). Preserve
detached reads, mod precedence and preflight before teardown.

Keep the approved physics rate, gameplay semantics and platform boundaries.
A new thread, native adapter, persistent cache, arbitrary entity cap or reduced
simulation frequency needs a concrete justification and any applicable
approval. Avoid speculative rewrites and unrelated cleanup.

## Before delivery

1. **Verify equivalent work.** Smoke test setup and the smallest affected
   success and rejection cases. Confirm the intended branch ran, the same
   useful result was delivered and required owners still participated.
   A faster run that skipped actors, validation or an effect is invalid.
2. **Compare like with like.** Match engine/build, inputs, mods, settings,
   mode, route, seed and cache state where relevant. Keep timings free of
   competing workloads. Distinguish headless from rendered and first use
   from warm reuse. Reuse unaffected checks under AGENTS.md.
3. **Measure the suspected cost.** Pick the smallest useful subset below.
   Use existing counters first. Keep new diagnostics opt-in and bounded.
   Separate instrumentation overhead from ordinary behavior.
4. **Check the result beyond the helper.** For shared startup, publication
   and query changes use the complete current composition and realistic
   volumes. Check the affected real caller for a stall shifted to the next
   frame, first interaction, release, save or load. Compare one representative
   increase for architectural changes while keeping unrelated inputs fixed.
5. **Decide.** Investigate new regressions and correct avoidable costs introduced
   within the assignment. Retest the affected boundary. If results are noisy,
   say what remains uncertain. Report necessary tradeoffs and out-of-scope
   findings separately. Avoid adding complexity just to improve a microbenchmark.

| Suspected cost | Useful observation |
| --- | --- |
| Unnecessary repeated work | Count calls, records visited, copies, queries or rebuilds per meaningful operation |
| Uneven frame pacing | Measure time per tick or frame including quiet intervals. Compare typical and slow samples, with counts and worst cases |
| Input or startup latency | Time to first accepted action and visible response, validated readiness and first use |
| Retained state | Compare live objects or bytes before, during and after release at equivalent settled points |
| Growth with content | Vary one supported input, such as idle objects with active count fixed, and compare work and total time |

State units, sample count and denominator. A per-call mean can hide rising
call counts. Use percentiles only with enough observations to interpret the
tail. For rare events reproduce the same trigger directly. Never add a child
timer to its enclosing total. Avoid machine-specific pass thresholds without
an approved budget. Favor a durable assertion about work that must or must
not happen, alongside actual timings when speed is the question.

Record a compact entry in the existing task evidence. Include the path and
input identity, comparison and units, behavior preserved, remaining risk and
which earlier observations the change invalidates. Document unavailable
measurements honestly. A controlled check cannot qualify an unobserved real
integration. Broad performance sweeps and exports remain separately authorized.

## Local profiling

Use PowerShell 7 from the repository root. Choose the smallest relevant
case. A routine edit ends with the usual checks. For a targeted change
pair an observable cost with the result the player or owner needs. For an
architectural change compare designs first, then vary one relevant quantity.
Use the existing evidence rules before repeating an expensive course.
See [measured examples and limits](evidence/PERFORMANCE-TOOLING-2026-12-12.md).

For [placed people](evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md) use
headless `town-door` and `town-placed-mod` with the same crossing launcher.
Compare the first shop entry, `occupied_idle.us` (32 ticks),
`occupied.target_us` (64 aims), `town_staff` lookup and sight counts, and
the first exit. Read `samples` relative to acceptance. Check the actual
hit and the number of bodies before comparing timings. The package adds
a real second provider and has its own publication cost.

For [outdoor civilians](evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md), run
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-crowd-cost`.
Compare matched `result.json` observations offline. Read `quiet`, `cross`,
`idle`, `walking`, `doors` and `returned_idle` separately. Each records up to
150 synchronous physics samples in microseconds, total window time, live
people, effective limit, blocks, attempted step reservations, nearby segment
comparisons and sight queries. `first` is elapsed time from the final approach
to the first observed town tick. Read startup and door wall time separately.
For the focused 64-block comparison use `town-crowd-growth` and `large`.
Only compare that settled window with settled stock ticks. The long-distance
travel setup is outside that sample. The normal game has no active probe.

For [Inventory](evidence/IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md), run
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus inventory`.
Read `observations.inventory_modes` in `result.json`. Compare the eight
button-to-draw intervals separately from the five explicit rebuilds. The
callback itself can return before a deferred redraw. Headless reports work
counts and synchronous costs. Use `-Focus special-items` for the same
interaction with additional loot. Its two
`light_100_intervals_us_false` and `light_100_intervals_us_true` observations
measure idle and active ITEM burn for the same 100 one-ms packets.
For [portable lights](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md), compare `picker_us` on
`-Focus lights-play` and `-Focus lights-mod` in the same mode. Keep
synchronous open and page refresh separate from frame presentation.
The second run also includes translation and replacement views.

For a [controlled 1,000-item Inventory](evidence/IMP-018-INVENTORY-STRESS-2026-12-21.md),
run `& ./main_project/tools/verify_inventory_stress.ps1 -Mode rendered -Items 1000`
when that stress test is authorized. Use `headless` separately for behavior
and work counts. The same fixture accepts 32–1,000 individual items.
Read `observations.stress` in `result.json`. Match population, seed,
engine, display mode and frame cap. Keep sequential grant time separate
from menu opens, synchronous rebuilds and button-to-draw times. Headless
scroll callbacks can finish before their deferred layout.

For [item creation and insertion](evidence/IMP-017-INVENTORY-GRANTS-2026-12-21.md)
use that same fixture. `setup_us` includes accepted deliveries, inspection,
progress writes and frame yields. `grants` gives construction and insertion
subtotals for each group of up to 250 items. `admission` counts callbacks
and item rows sent to providers. `automatic` measures one additional weapon
after the menu closes. `-Items 32` also exercises rejection, capacity loss,
retry, return order, split, consumption and automatic merging.

Add `-ModReview` to the Inventory selector for the
[focused override cases](evidence/INVENTORY-OPTIMIZATIONS-MOD-REVIEW-2026-12-21.md).
Use 32 items for invalid stack references and recovery. Use 65 or more
for control reuse, milligram accounting and a custom equipment layout.
Compare `stress.publication.prepare_us` and published record counts
separately from `setup_us`. Content may already be ready by the time
the fixture calls `continue_to_menu`.

For the [PH bear closet climb](evidence/PH-BEAR-STAIRS-2026-12-20.md), run
`& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus bear-stairs -AIDetails`.
Use `-Mode headless` separately for controlled movement. Pass
`-BaselineRun <exact prior population root>` to compare the per-tick trace.
Read `stairs.json` for physics costs and `draws.json` for rendered intervals.
Legs 3–5 cover the last stair, landing and wait at the door.
The draw's `tick` counts completed steps. Use `tick - 1` for the last
completed step and account for frames spanning several steps.

### Pick a comparison

| Question | Hold fixed and compare |
| --- | --- |
| Did an optimization help? | Replay the same route with the same inputs, cache state, capture and useful result before and after the code change. Check the caller as well as the helper. |
| What does new work cost? | On one build compare inactive and active states. For a nearby sound, count visits with no audible source, then verify the selected voice and time playback separately. |
| Did stock content change? | Run the short check below. Declare the differences, such as eight selectors and one profile. Establish a new baseline when the workload changes. |
| What grows? | Change one input. Add unrelated exports with the referenced keys fixed, or enlarge just one radius and check how many neighbors get visited. Reserve `-Growth` for population changes on the same code with other workload fields matched. |
| Is the cost paid only once? | Separate index construction, first decode and player creation. Leave range and return with the same listener and clip. Verify release, cache reuse and equivalent playback. |

`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
compares the prepared catalog with the [reviewed stock composition](../../main_project/tests/stock_composition.gd).
The launch pair repeats this at menu publication. Review per-resource
deltas against the source changes before editing the expectation. For
two-package reference and recovery checks use
`& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage references`.
These commands apply to the affected boundaries. Routine edits need no
extra profiling.

### Privateer's Hold caster room

Use `& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman`
for six seconds of live stock combat. Add `-AIDetails` for per-actor costs,
query counts, viewport timings and pipeline counters. Use `-Mode headless`
with `-AIDetails` for the deterministic behavior and work checks. The quiet
control uses `-Focus shaman-quiet` to guarantee Orcish peace. The alternate
book, policy, cost and short lifetime use `-Focus shaman-mod`. Use
`-Focus shaman-independent` to reproduce the earlier six-cast course with
independent 1/16 close and self chances through a loose override.
`-Focus shaman-ranged` lowers only the minimum ranged distance to zero
for the same room and 1/40 chance. `-Focus shaman-expanded` adds 15
out-of-range projectiles to double the assigned book. With `-AIDetails`,
compare actor waiting ticks, book checks and builds, detached selections,
utility, cost, aim and possible ally probes alongside events. See the
[selection comparison](evidence/PH-SHAMAN-SELECTION-2026-12-18.md). Only
`-Focus shaman` measures stock decisions. Append `-Interactive` to the
rendered stock command for manual play in disposable storage.

For [Enhanced tactical selection](evidence/PH-SHAMAN-TACTICS-2026-12-19.md), compare
`shaman` with `shaman-uniform` at the same capture settings. The latter
uses the former selection policy without changing the perception mode.
`shaman-melee` changes the eligible physical share to 100%.
`shaman-wounded` starts the actual caster at one health with the same
range override as `shaman-ranged`. These are controlled comparisons.

For isolated incremental cost, run
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-cost -AIDetails`.
Read the two microsecond arrays at
`room.json → physics → ai → enemy-28 → queries → pair` in uniform, Enhanced
order. Compare within each pair. The observer repeats preparation in
alternating order after the original live read, twelve pairs for each
viable decision and one for each cooldown check. It consumes no draws.
Never use that instrumented course for overall phase or frame comparisons.

For [two simultaneous close decisions](evidence/PH-SHAMAN-PAIR-2026-12-19.md),
use the same launcher with these selectors and keep the runs separate.

* `-Mode headless -Focus shaman-pair-cost -AIDetails` samples both real
  residents after checking their original identities and moving them into
  melee range in the first room. At tick 4, sum the two actors' preparation
  times at each repeat index for each policy, then take the median. For
  the Enhanced overhead, subtract the paired uniform sums before taking
  the median. These are twelve warm repeats of a single synchronized state.
* `-Mode headless -Focus shaman-pair -AIDetails` measures live timing
  without repeats. Use `-Mode rendered` separately for presentation.
  In `room.json`, use tick 4 (`physics[3]`) for the two `residents` IDs,
  per-actor `ai` → `queries.prepare_usec`, `phases.enemy_spells_usec` and
  whole-tick `usec`. Use tick 16 for release. Do not sum nested timers.
  The 32-tick course checks hostile target acquisition, the melee
  probability, Shield and Shock Touch starts, payments, impacts and random counts.
  For [simultaneous releases](evidence/PH-SHAMAN-RELEASE-2026-12-19.md),
  sum the two `physics[15].release_usec` values per run. Report the median
  of those sums across fresh processes. The `geometry` counts and time
  cover that tick's full, bounded and narrow context reads, poses and touch sweeps.
  For [bounded touch](evidence/PH-SHAMAN-RELEASE-CONTACT-2026-12-19.md), `bounded`
  counts the filtered views and `excluded` gives the number of bodies
  excluded from the last such world sweep. `poses` counts detailed poses
  across all views. A lower count must preserve the full exclusions,
  exact hit, payment, effects and RNG. Custom worlds retain full dispatch.
  Context time excludes the sweep itself. Compare `phases.magic_usec`
  and whole-tick `usec` separately.
  For the [release validation comparison](evidence/PH-SHAMAN-RELEASE-CHECKS-2026-12-19.md),
  `physics[15].admission` covers the four checks around delivery preparation
  and `stat_check` covers the one timed source validation. Both have
  `calls` and `usec`. Sum these two disjoint times within each sample.
  Both already contribute to `release_usec`. Check `admission.prepared`
  and `stat_check.unchanged` for dispatch. With `-AIDetails`, the ordinary
  `shaman` and `shaman-mod` report those aggregates across the encounter
  in `result.json` under `observations`.
  For [published rules](evidence/PH-SHAMAN-RELEASE-RULES-2026-12-19.md),
  the ordinary `shaman-pair -AIDetails` records `rules` separately on ticks
  4 and 16. `calls` counts full compatibility requests, `hits` counts
  prepared fingerprints, `reads` counts policy fetches and `defenses`
  counts live defense policy requests. Add `compatibility_usec` and
  `defense_usec` within a tick. Both are already inside the corresponding
  start or release times. Compare costs alongside payments, effects,
  random streams and the actual draw containing both releases.
* Use `-Mode headless -AIDetails` with `-Focus shaman-pair-blocked` to put
  the other caster inside the touch sweep during wind-up, or
  `-Focus shaman-pair-custom` to substitute a contact provider for the
  release tick. These are cancellation and dispatch checks only.

Compare completed `room.json` files offline with matching options. Each
draw ends at the one-based physics tick in `tick` and includes `ticks`
updates. Join to `observations.events` in the stage result. Detailed
`render` samples start on the second draw. This course does not consume
`-CapturePerformance` or `-BaselineRun`. See the [Shaman measurements](evidence/PH-SHAMAN-PERFORMANCE-2026-12-18.md).

### Check rendering and bounded pools

Verify that the route actually shows the effect. Count visits, eligible
candidates, selected IDs, admissions and replacements separately. Then
measure the work the renderer or playback owner performs for them.
An eight-slot pool can select four lights, and a long walk can stay
inside one selection. Check the observed transitions.

```powershell
& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage held
```

Open `held-result.json` under the printed directory. Compare
`observations.held.blocks` within the run and inspect the matching PNGs.
The [sampler](../../main_project/tests/held_view_sampler.gd) warms the
same world viewport for 16 draws per state. It checks device delay and
48 distinct frames. Keep GPU and render CPU milliseconds separate from
post-draw intervals in microseconds. Check the disabled control, active
lights and both warmup and steady shadow calls. Missing or stale results
leave timing incomplete. Never derive GPU time by subtraction.

The [PH-18 example](evidence/PH-18-WORKFLOW-FOLLOWUP-2026-12-13.md#4-lighting-decision)
measures a held pose. For movement use the same command with `-Stage walk`.
Check nearby intervals, camera motion and before/after views against
the same-pose control. A ranking change alone cannot prove flicker.
For selection growth use `-Mode headless -Stage costs`. These focused
observations cannot establish ordinary FPS or enter the offline comparator.

### Inspect DATA publication

Run the stock check with optional counts and use the printed run directory
as `$run`. The second command works offline on a single raw stock result.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock -CountInputs
& ./main_project/tools/show_publication.ps1 "$run/stock-result.json"
```

Use `-AsObject` for the summary and its `Rows`. Retained launch-pair
`fresh-result.json` and `saved-result.json` also work. Check the original
launcher's exit and identity alongside the observations. These are raw
engine results, separate from completed performance profiles. Missing and
failed reports stop inspection. Older results show unavailable counts
as n/a. A measured zero means none.

Rows show projection, reference validation, release and optional counting
in µs. Domains are declared, targets are requested by selected-value
selectors (including repeats and misses), and resources and records count
the detached input before validation. Actual reads are unmeasured.
Compare costs with counting off too. Counting walks resources outside
the three timers, with a counter per target list inside projection.
Parallel validators overlap. Use the caller's preparation time separately.
See the [stock example](evidence/PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md#4-publication-measurements).

For the [PH-19 comparison](evidence/PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md#5-cost-decisions),
use `& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage costs`.
The stage reports the opening listener, a controlled single wide emitter,
stable ties, first playback and a warm return. For mod publication choose
`-Stage media-small` or `-Stage media-large` with the same command. Compare
`observations.publication` in each raw result. The second case adds 512
unrelated exports to the same referenced WAV. These controlled comparisons
have their own observations and do not use the performance-v1 comparator.

### Investigate a hitch in ordinary play

```powershell
& C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe --path main_project -- --profile-play
```

The development game uses its ordinary settings and saves. Leave out the
flag to disable capture. In focused gameplay press **F6** without modifiers
just after a hitch. Let four draws complete. Press **F5** to write once
and continue playing, or quit normally. The badge shows the filename.
Pause, focused controls, text entry, modified keys and current bindings
take precedence. If F5 is bound, normal exit still writes the report.
No file is guaranteed after a crash, forced termination or write failure.

Look under `%LOCALAPPDATA%\Daggerfall GD Development\logs\profiles`
or `main_project/PortableAppdata/logs/profiles` in portable mode.
Read a selected file with `$p = Get-Content -Raw -LiteralPath $file |
ConvertFrom-Json`, then inspect `$p.summary` and
`$p.windows.markers[-1].rows | Format-Table frame,ticks,interval_us,host_us,scheduled`
if marked. Check the adjacent rows, including the one before the press.
Each row joins host ticks since the previous post-draw signal. A draw can
have zero or several ticks. A segment change flags a session boundary.
Phase sums can overlap. Residual time can include waiting and unobserved
work. These are elapsed wall observations with no CPU, GPU or native split.
Use the window to choose a fixed reproducer.

The [window](../../main_project/scripts/performance/frame_window.gd) retains
120 recent rows, the last 8 markers and 4 slowest intervals. Each selected
window has up to four earlier and four later rows. Check incomplete windows,
dropped marks, unfinished ticks and evictions. Summary metrics retain at
most 2,048 observations each. Interactive content and input are uncontrolled.
Manual output is observational and cannot enter a matched comparison.

### Compare a fixed course

Run just the relevant command. Each launcher prints its isolated
`main_project/tests/.runs/` directory. Set `$before` and `$after` to those
two exact directory paths. Capture a baseline before editing or use a
compatible retained one. After the intended change, repeat the same course.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -CapturePerformance
# Set $before to the printed baseline directory. After the change run
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-combat -CapturePerformance -BaselineRun $before
# Set $after to the candidate directory. The following reads files only.
& ./main_project/tools/compare_performance.ps1 -Baseline "$before/performance-combat-profile.json" -Candidate "$after/performance-combat-profile.json"
```

`-BaselineRun` compares gameplay and RNG using the original trace. The
offline command takes completed JSON **files**. Compare the same mode
and pacing. For draw pacing use `-Mode rendered -RenderPaced` on both
combat launches. The 256-tick course runs after entry and gear setup with
zero additional warmup. The first draw starts the interval clock. Inspect
the actual interval count. Scripted input, trace work and waits affect it.
To estimate observer cost compare the outer fixture timer with the inner
host timer, then check an otherwise identical disabled control when needed.
Run-to-run noise may exceed this difference.

For startup use
`& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`.
Compare `fresh-profile.json` with fresh and `saved-profile.json` with saved
across builds. These are separate processes, with different setup and cache
conditions. Compare the same stage for `-Stage controls` input response.
Each launch has one sample. Process markers poll every 50 ms. Keep the raw
wall and engine reports. For a small tooling example use
`& ./main_project/tools/verify_performance.ps1 -Case report` twice and
compare the two `report.json` files.

`verify_performance.ps1`, `profile_launch.ps1` and `verify_ph_population.ps1`
default to `-OutputLevel Summary`. The standalone case keeps stdout, stderr,
engine log and `process.json` under the printed root. Detailed includes the
case output without inline report/level JSON. Full includes both raw streams.
With `-CapturePerformance`, launch and population keep the complete stage
profile. Detailed prints its metrics and Full adds its JSON. Inspect
[saved reports and logs](../../main_project/tests/README.md#inspect-saved-verification-output)
without rerunning. For offline tooling tests, pass the headless `-Case report`
JSON as `-Report` to `test_verification_output.ps1` and `test_performance_comparison.ps1`.

After [PH-22](evidence/PH-22-MAIN-MENU-2026-12-21.md), the launch pair checks the
focused New Game button at the menu marker. The subsequent PH entry uses
a test fixture. `scenario_dispatch_usec` covers checked preset dispatch.
`scenario_to_draw_usec` includes the wait for the first PH frame. Profiles
use `title-scenario-fixture-<stage>` and `scenario_to_draw`. Keep these
separate from earlier Explore timings and from player character creation.

The [offline comparator](../../main_project/tools/compare_performance.ps1)
requires complete performance-v1 reports with matching environment, work,
checks, useful outcomes, metrics, units and counts. Review machine and
background load separately. Changed code is allowed. FAILED means the
behavior check failed. INCOMPLETE means required evidence is absent or
truncated. INVALID includes incompatible inputs or malformed results.
All three stop the comparison. MATCHED describes comparability only.
Summary shows changed statistics and counts unchanged metrics. Detailed
shows all statistics and absolute deltas for changed metrics. Full includes
unchanged metrics too. All levels validate the entire pair before printing.
A zero baseline has no relative percentage. Deltas are advisory. A single
pair cannot establish significance. Private launcher files may contain
machine paths. Share only reviewed public report fields.

### Growth and work guards

```powershell
& ./main_project/tools/verify_performance.ps1 -Case scale
# Set $run to the printed directory. Near and remote have separate files.
& ./main_project/tools/compare_performance.ps1 "$run/active-3.json" "$run/active-12.json" -Growth
```

Growth requires identical code and a different population. The lift fixture
uses 10 warmups and 100 measured calls per level. Remote validation can
grow while proposed members stay at zero. In active mode check one moving
trio and the actual exact queries alongside total and per-call costs.
This is an isolated operation, independent of draw rate.

Choose `verify_performance.ps1 -Case idle` for a solid idle lift and wake,
`wait_revision` for blocked then cleared motion, or `breath` for a small
real adapter check. `breath_failure` deliberately drops the disposable
scope and must fail. An unknown case must be incomplete. For the real
catalog use `verify_setup_preparation.ps1 -Mode headless -Stage projections`.
For closed-map discovery, presentation release and reopening use
`review_dungeon_automap.ps1 -Mode rendered -Stage cave`. These are choices
for an affected boundary. They do not constitute a routine suite.

### Add a feature

Start from the [second workload example](../../main_project/tests/performance_cases.gd)
or [lift fixture](../../main_project/tests/source_mechanism_cases.gd).
Supply the [workload harness](../../main_project/tests/performance_workload.gd)
with a named level, version and input identities, expected per-call work,
warmup, sample count, setup returning the observed population, operation,
result check and teardown. For instance, the array fixture increments
`visited` inside its loop, returns `{"ok":true,"work":{"visited":visited}}`
and independently checks that each sum equals three. Requiring three visits
detects skipped work even if a stale sum survives. For an optimization
that should reduce visits, hold useful output fixed and record visits as
an observation instead of pinning the old implementation.

For a live observer use one [collector](../../main_project/scripts/performance/collector.gd)
per writer and clock. The caller owns the optional reference. Guard work
before preparing arguments. Use fixed anonymous names and numeric values.

```gdscript
if probe != null and probe.enabled("search"):
    probe.count_work("search", "visited", visited)
# Verify the returned selection through the owner in the fixture.
check("nearest eligible result", expected_id, selected_id)
```

Start with `probe.start("main","physics",["search"])`. Record one sample
per intended unit, including observed zero work. Missing means unobserved.
Use `elapsed_us` for existing timers, `gauge` for levels, or matched
`begin` and `end` tokens on a single synchronous stack. Never mix threads,
coroutines or clocks on a stack. Inclusive includes children, exclusive
subtracts direct children. An invalid close clears open spans and flags an
error. Reset after warmup, stop for a detached summary or retire to discard.
Release the observer on failure and teardown. Each instance permits 12
groups, 64 metric keys, depth 24 and up to 2,048 values per metric.
Totals cover retained observations only. Gauges omit sums. Median averages
the middle pair. p95 and p99 use nearest rank, rounding up. Below 100
samples p99 is the maximum.

For a new course, adapt the existing fixture's counts and assertion outcome
after measurement using [the adapters](../../main_project/tests/performance_profiles.gd)
and [report builder](../../main_project/scripts/performance/report.gd).
Keep a public fixture version, workload and useful result identity. Keep
paths, raw inputs, private data and save contents out. Publish only after
process, trace, input and owner checks pass. No collector change is needed.

## Examples from this project

- [Automap discovery](evidence/PH-AUTOMAP-DISCOVERY-2026-12-12.md).
  Closed-map discovery still serves gameplay. Test that exploration advances
  while hidden and that presentation catches up on reopening.
- [NPC sensing](evidence/PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md).
  Reuse the current observer's setup within its valid interval. Check the
  selected observations and their order as well as the number of owner reads.
- [Breath validation](evidence/LAUNCH-PERFORMANCE-2026-12-12.md).
  Verify that the validator receives only its domain, retains missing-player
  diagnostics and cannot mutate the catalog. Measure construction and release.
- [Lift motion](evidence/DUNGEON-MECHANISMS-CONTINUATION-2026-12-12.md).
  Compare one active assembly with more inactive peers. A blocked lift should
  notice clearance without repeatedly invalidating unchanged map geometry.
  A concise evidence entry could read as follows.

  > In the controlled headless case with one moving trio among 12 bodies,
  > median time fell from 1,058 to 553 µs across 100 samples per run after
  > 10 warmups. The blocked-lift check still detected clearance. Remote pose
  > validation still scales with body count. This isolates mechanism work
  > and does not establish a frame-rate improvement.

- [Combat spikes](evidence/PH-ENEMY-COMBAT-SPIKES-2026-12-12.md).
  Pair ordinary frame samples with specific expensive outcomes. A better
  average can coexist with costly individual events.
