# IMP-003 · Local performance tools

[Assignment](../handoffs/PERFORMANCE-TOOLING-CONTINUATION-PROMPT.md) ·
[Verification](../tasks/IMP-003.md). Windows, clean start 36ad283, then
uncommitted stages. Paths under main_project/tests/.runs unless qualified.
Only named focused checks. Preserve all prior readiness and SAVE gates.

## 6A · Plan and caller inventory

The 60 Hz startup shell delivers input, advances the calendar (including
early holds and continuation), then runs ground and automap. Session phases
overwrite update_costs, consumed by archery, enemy spell, rat, concealment
and population checks. MOVE's separate source_costs counts calls, totals,
maximum and first 512 samples for lifts. Combat already records host elapsed
time, waits, scheduled counts, phases and actual post-draw deltas. Mechanism
scale takes direct prepare/query/commit timings outside its warmup.

Keep these direct probes and independent behavior traces. Replacing timers
would change their boundaries and add stack work on every phase even when
unused. Use a nullable observer, one bounded collector per producer/clock
and a separate span stack only for new nested measurements. No owner graph
copies or background writes. Compare fixed combat before/off/on with identical
RNG and outcomes, then check draw pacing, first launch and 3 vs 12 bodies.

**Small checks.** `& ./main_project/tools/verify_performance.ps1 -Case collector`
passed 17 (performance-headless-f2642ede00b04fbbb14d45e42c0e1a7c,
4.7.2 stable ed1daf0bf). Earlier 4211c62bae884598983106e36e943b5d and
02b9f795d1b040ab863f3b0d0f4d3146 exposed exclusive = inclusive instead
of subtracting direct children. 5953fa682d4f42d3854075bbfa23e0fe
had passing assertions but archive setup failed. Added fixture identity.
Each collector owns a single writer/clock, at most 12 groups, 64 metric
keys, 24 nested calls and 2,048 recent observations per key. Mismatches
discard the open stack and flag errors. Reset clears data, stop summarizes
and retires, discard via retire. Include zeros, omit missing observations.
Mean/total cover retained values only, gauges omit sums. Median averages
middle values. p95/p99 use ceil(rank × n), descriptive even for short
runs where both can equal max. Warm up outside the measured window.

**Fixture defect.** Unmodified 256-step run d6702f642f2d42e2bec31900b9f1708e
and disabled 473acd0fde8a4ee0b09de2cf63e9fe8f passed 798 assertions each
but the strict comparison failed (42944b7c vs 07be6665). Exclude this
pair. First difference was player position at zero-based step 3. The
fixture advanced view before the queued release reached deliver_input.
That release sets a new look fence during the host tick. A draw before
the next fixed packet could clear it. Moved the fixture advance after
delivery and added four checks on reservation and fence release. Existing
trace comparison, owner input handling and RNG remain intact. Re-measure
the original host with that fixture first.

**Matched headless checks.** `& ./main_project/tools/verify_ph_population.ps1
-Mode headless -Focus performance-combat -TimeoutSeconds 300`, then add
`-BaselineRun <first root>` and finally also `-CapturePerformance`.
ph-population-headless- IDs below, 4.7.2 stable ed1daf0bf, capped 60,
ph-population-v1, opening clock, 32 zero bytes, classic cc94fd2116ccd2c6,
effective b173ef3676d13280. Each passed 802, trace 42944b7c4869fa67
including RNG, same 5 ordered contacts, 1,280 scheduled, 256 normal ticks
after setup. Original host restored for control. Elapsed µs per host call.

| Host | Run ID | Mean | Median | p95 | Max |
| --- | --- | ---: | ---: | ---: | ---: |
| Original | 71fdf4e8845242cda9e720a5b959e345 | 11756 | 8748.5 | 44943 | 47386 |
| Off | b09e96a797c74d93aaaf898e2bb11313 | 11985 | 8994.5 | 45309 | 54785 |
| On | 784fdd883f714b4b8df45a205bcfb6e2 | 12372 | 9286 | 45826 | 53929 |

Off +1.95%, on +3.22% vs off, single samples of each run amid substantial
variation. Outer minus inner in the enabled run averaged 75 µs including
13 metrics and clock/call boundaries. The larger run differences cannot
be attributed solely to instrumentation. No errors/evictions. Extended
collector tests passed 22 (c4595974928b4307a35a0c79508aec7f) including
separate clocks, depth and stale tokens. Keep the observer gated. Next
standardize comparison, including rejection of unequal work.

## 6B · Reports

Added performance-v1 GDScript report and summary. Only fixture-selected
fields belong in the report. Local identities, fixture paths and raw
assertions stay separate. PowerShell 7 comparison reads both files without
Godot, checks completeness, sample counts, useful outcome, environment and
work before deltas. Growth permits population alone and requires same code.
Changed code is allowed in matched comparisons. Timing is advisory.

`verify_performance.ps1 -Case report` twice (performance-headless-
d619fe1bb21f43babdf9851031109e5a and 404e8f3ba5204eb2a662da95874cb845).
`compare_performance.ps1 -Baseline <A>/report.json -Candidate <B>/report.json`
matched stats-v1 / ffda14dd6d89, 1 warmup, 100 descending 100-value
distributions each with correct total and median. Mean 12.86 → 13.29 µs
(+0.43, +3.34%), median 13 both, p99 14 → 32. Descriptive only.
`test_performance_comparison.ps1 -Report <A>/report.json` passed 17
including missing, malformed, mixed mode, changed code, zero baseline,
cache, population, outcome, sample and schema controls
(compare-baed84eb08a148fe950de5b80de0a456). Next use the same schema for
observational captures, which cannot certify matched results.

## 6C · Ordinary play

Run from the repository root with no fixture.

```powershell
& C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe --path main_project -- --profile-play
```

Play normally. In focused gameplay press unmodified F6 just after a hitch,
wait at least four draws, then F5 to finish or quit normally. Active bindings
take precedence. No marker handling during pause, UI focus or text input.
The badge and console show the JSON name under
`%LOCALAPPDATA%\Daggerfall GD Development\logs\profiles` by default or
`main_project/PortableAppdata/logs/profiles` with Portable.txt. Read
`summary`, then `windows.markers` and `windows.slow`. The selected root's
adapter stages and publishes under a random name. A write error is local
and nonfatal. No raw input, player paths, credentials, saves or network.
Only development builds opt in. No active capture survives stop/scene exit.
Hard termination cannot flush. No automatic restart on session changes.

Last 120 post-draw intervals, last 8 marks and 4 slowest windows, up to
4 rows each side. Tick aggregates cover the interval since the previous
draw. Transition flags and segment numbers replace session IDs. Selection
count distinguishes absent from zero scheduled. First partial draw excluded.
Counts and host elapsed cannot explain all rendering, waits or native work.
Free play has no verified content equivalence. Its observational reports
include the shell hash and a mod ID/version digest and are ineligible for
speed comparisons.

`verify_performance.ps1 -Case capture` 12 headless checks
(4bcab9f59ed44e77a50fdc02fc084bf0) including interrupted, overflow,
multi/zero-tick, changed scope, reset and controlled storage rejection.
`profile_launch.ps1 -Mode rendered -Stage capture` (launch-audit-rendered-
9cacacebc1ea4fd8a76af1c111e5eb72) passed 22 disabled setup and 23 enabled
saved-route assertions on stock PH, 60 Hz Forward+ D3D12, isolated logs.
No loaded play observer on disabled launch. Two simulated F6 marks, pause
rejection, Resume and simulated F5, sanitized play.json with 72 host calls
and 22 intervals, both marks complete, two edge-truncated slow windows,
no collection errors. Physical keyboard and a human hitch remain unobserved.
Next adapt the existing fixed and launch fixtures to publish matched reports.

## 6D · Fixture adapters

Shared `-CapturePerformance` on verify_ph_population and profile_launch.
Only the fixed combat and named launch timing routes opt in. No replacement
of raw assertions, trace/RNG baseline, 50 ms wall observations or exit
checks. GDScript drafts remain pending until the launcher validates its
process and original gates, then writes `<stage>-profile.json`.
Engine offsets, measured durations and process polling are distinct.
Reports include the source-identity digest, engine, actual pacing and
data inputs. Fixture configuration paths stay outside.

Small `verify_performance.ps1 -Case adapters` passed 4 headless
(574d0fd2e5d643d49ad52ed627466802). `profile_launch.ps1 -Stage smoke
-CapturePerformance` deliberately rejected INCOMPLETE before launch.
`verify_ph_population.ps1 -Mode headless -Focus performance-combat
-BaselineRun <6A original host> -CapturePerformance` passed 802
(ph-population-headless-7bfeef19161c43f58a7240be97d64ff2). Stock identities
and full trace matched 6A, with 42 residents and 1,280 scheduled over
256 ticks. Host mean 11,895 µs including observer vs 11,821 µs inside
(74 µs gap). The earlier disabled observation remains applicable to this
fixed work. Neither the new draft after play nor the inactive manual
input branch changes the measured selection or input sequence.

`profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`
launch-audit-rendered-9814bf28cc1e481aa679be76cf38cb38, 20 fresh and
17 saved assertions, 68 domains / 84 resources / 39,630 records. Fresh
geography/layout both missed, saved both hit. Process draw/menu/PH at
4.541/25.321/30.489 s and 4.458/13.712/17.479 s respectively (50 ms
polling). Engine first draw 4.497/4.409 s. No early lifecycle dependency.
The comparator correctly rejected these different routes and caches.
Each is a single observation. Response marker belongs to controls, absent
from the pair. Tested its adapter with known offsets, no new real response
claim. The original raw marker reports and route assertions remain.

Rendered `verify_ph_population.ps1 -Mode rendered -Focus performance-combat
-RenderPaced` first with `-CapturePerformance`, then disabled using
`-BaselineRun <enabled root>`. ph-population-rendered- IDs
f8c8b3e757394a9ca9be4b75cca65b63 and 25beac5fe17f4df6a2530eaf30d48e8c.
823 assertions each, trace 1a66ceec7cd0d95a identical within mode,
same scheduled work and five contacts. Host means on/off 12,629/12,659 µs.
255 actual draw intervals each, mean 27.71/27.80 ms, enabled p95
60.92 ms. Includes fixture waits and trace work. No speed claim.
Position traces differed across modes starting at step 3. Cross-mode
comparison rejected as expected (renderer, pacing, vsync, size).
Keep comparisons mode-specific. Next vary population at fixed active work.

## 6E · Workload growth

`verify_performance.ps1 -Case workload` passed 9 headless
(88c1e2eb31aa49dbae2005e089c678cf) with a second array workload,
unavailable preparation, population mismatch, wrong work and outcome,
warmup exclusion and teardown. The synchronous harness accepts a prepared
level, owner operation, required observed work per call, verifier and
release callable. Invalid levels stop before setup. Failed setup and
operations release fixture state without publishing a comparison.

`verify_performance.ps1 -Case scale` headless and separately
`-Mode rendered` passed 12 each. performance-headless-
60e0a41ce7644e36bb808e7188edc3b8 and performance-rendered-
cc19882392ec4cad97ec3934e36d9e62, lift-v2 code 81eaa52c8710.
`compare_performance.ps1 <mode>-3.json <mode>-12.json -Growth`
accepted all three named windows per renderer. Same native triangle
cubes, linked trios, one player, 58 inactive doors, 60 Hz, 10 warmups
and 100 measured prepare/query/commit calls per level.

| Window | Headless total µs, 3 → 12 | Median µs | p95 µs | Rendered median µs |
| --- | ---: | ---: | ---: | ---: |
| Remote | 5947 → 14669 | 59 → 146 | 61 → 148 | 60 → 148 |
| Near stationary | 27476 → 44596 | 272 → 439 | 277 → 482 | 280 → 447 |
| One moving trio | 39314 → 56701 | 389 → 561 | 408 → 601 | 402 → 584 |

Remote idle validates all 300 → 1,200 states across the successful proof
calls (derived from bound population and current full-proof contract).
No proposed members or exact queries there. Near and active each visited
300 proposal members and committed 100 times at either level. Exact
solid casts/overlaps plus player queries were 0 near and 600 moving.
All three moving endpoints and untouched peers verified. Broader residency
and selection validation can still grow. Original direct timers before
adapter (8d9d208ba2144581ae0c61c4ce461959) gave 358/530 µs active
medians, vs 389/561 with provider counting, tighter checks and updated
median method. Historical 553 µs is context only. Earlier development
runs 2d3f34b736e84b418248b16da6a52534 and
3ba7cad0836b4a64a27163231ae59d47 preceded binding and preparation guards.
No gameplay optimization inferred. Next guard the idle, projection and
map behaviors directly.

## 6F · Optimization guards

`verify_performance.ps1 -Case idle` headless 9290e8a070954835a093076d52aed2b2
and rendered 0993036115754a80aeab95535d175f82 passed 38 each. No qualified
idle proposals, native ray still solid, activation demonstrably samples and
commits, stale, pending and invalid proofs rejected. Headless
`-Case wait_revision` (2d870e21a917430488697c5aeb8d0c73) passed 4,
held map revision 2 for 5 blocked steps then advanced after clearance.
`-Case breath` (e5b82e4b098948259b581854acc49cfd) passed 9 including
actual registration scope, missing player and mutation isolation.
`-Case breath_failure` (87afd8ff92374568819da7fb3db8768a) removed
scope in a disposable registry only. Expected [actor.breath:policy],
observed that plus unrelated:large, FAILED exit 1. `-Case missing`
(269a663d3fb441aa88ef2c18194d44b0) INCOMPLETE child exit 2. Both
invocations threw in PowerShell with distinct reasons, neither passed.

`review_dungeon_automap.ps1 -Mode rendered -Stage cave` passed 39
(ph-automap-rendered-a5801dc1491042e0a684ad2bfc9cc83c). Stock PH,
zero seed, 60 Hz. Discovery 59 → 424 → 473 with no retained map model,
render nodes or viewport during 546 observed walk frames. Reopened
segment identities matched current knowledge both times. Reviewed closed
and open door captures show the newly visible corridor. This bounds visible
presentation state during the walk, not all possible hidden computations.

`verify_setup_preparation.ps1 -Mode headless -Stage projections` passed
85 on the full catalog (setup-preparation-headless-
590cd1bd44bb47a2a235c6f5d935f68d). Breath construction/release 781,042/
345,313 µs full vs 93/2 scoped in this one observation. No budget.
Only this new focused execution and the named PH entry checks are claimed.
Next document the delivered selectors, limits and interpretation.

## 6G · Guidance and handoff

Updated AGENTS.md, [Local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling),
the tests README, IMP-003 and these four SKILL.md pairs in .agents/skills
and %USERPROFILE%/.codex/skills. Original SHA-256 matches checked before
writing. All eight quick_validate.py checks passed with skill-creator
and disposable PyYAML 6.0.3. Final byte parity by SHA-256 prefix follows.

| Skill | Before | After |
| --- | --- | --- |
| implement-increment | 4eb07363 | 9c8f5a56 |
| prepare-increment-handoff | 8a42eb37 | feace30f |
| review-performance | 9576e4fd | ab7d866d |
| diagnose-regression | ca37ea99 | d20e91bb |

Checked 52 local link targets plus both new tests README links, guide
anchor, command examples, seven PowerShell scripts and whitespace.
No game reruns for guidance. Code inventory
under main_project includes scripts/performance/{collector,physics_probe,
frame_window,play_capture,report}, the input binding index and startup shell.
Tests cover performance_cases, performance_profiles, performance_workload,
ph_combat_performance_cases, launch_audit, source_mechanism_cases,
source_mechanism_idle_cases and automap_ph_route. Tools include
verify_performance, compare_performance, test_performance_comparison,
performance_report, run_artifacts, profile_launch and verify_ph_population.

**Retention and gates.** All recorded jobs exited. Checked the 35 exact
task roots and 28 archive receipts against their ZIP hashes. Retained reports,
logs, comparison controls, identities, checked recovery archives and cave
captures. The direct runner compacted owned successes. Exact inactive
473acd0f, a5801dc1 and 590cd1bd roots above used separate checked cleanup
with 17 archived inputs. Failed short controls keep logs and small fixture
inputs. Empty failed archive removed. Temporary validation package removed
after use in performance-skill-validator-600278f8. No copied project, export,
global storage inventory or player data change. Windows certificate-store
warning appeared in engine logs. No script errors in passing cases.

6A–6G implemented and targeted checks complete, pending user review.
Physical keyboard behavior and a human hitch remain unobserved. No point 7
trial. Use the guide on the next separately assigned feature. Comprehensive
qualification, broad regression/performance/platform sweeps and Windows
debug/release exports remain deferred awaiting explicit user instruction
and authorization. Prior M1 manual, real-provider, SAVE and milestone gates
stand. Leave changes uncommitted for GitHub Desktop.
