# PH-19 performance workflow follow-up

Starting at `304a8aa` with the [assignment](../handoffs/PH-19-PERFORMANCE-WORKFLOW-FOLLOWUP-PROMPT.md)
and its IMP-003 note present. Windows, Godot 4.7.2 stable ed1daf0bf.
Keep the original [trial evidence](PH-19-SCENERY-AUDIO-2026-12-13.md) separate.
Run IDs below are under `main_project/tests/.checks/` for scenery and
`main_project/tests/.runs/` for launch unless indicated.

## 1. Lifetime and recovery

Target the 100 ms sample during a held operation and the field winners
checked once per DATA preparation. Keep the same camera, placement index,
loop and filter bus on cancellation. Require rejection and an explicit
clean rebuild for a broken reference. Headless stock before repair
`ph-scenery-audio-headless-stock-bf1aff789d3a4cff801da5901b73855c`
reproduced 45 → 0 → 0 occupied cells after 0.32 s in confirmation.

`DungeonSceneryAudio` now checks simulation, rate and busy state before
the gated activation read. The existing LOC commit and CORE retiring
signals remain authoritative during holds. The index and failed clips
last for the activation, voices and buses for current playback. SAVE,
hearing and operation access are unchanged. The test now exercises the
reviewer's pause control for 0.32 s before selecting Return to Title.
Synthetic simultaneous Pause and Return before any paused physics step
left simulation suspended in headless stock
`3f60cd943844411aa4d0bd18cd3947cf`. Runs
`fe7fdb267a5a449d8afb8debce5925b6` and `6e1726512f3f4bc0a120f84e49e97be8`
identified the MOVE ground-continuation hold. The last run still held
after another 60 frames. That timing remains
an open MOVE integration observation. No hold was bypassed.

DATA now reports the exact selector field for missing or incompatible
references, and the routing contributor for a broken shipped binding.
Two real packages and the local audio/media adapters exposed four
misattributions to B and four to shipped data before repair
(`headless-references-4f0dec67aaec40d9a530024097e0b664`). After correcting
the fixture's JSON number type comparison (`0b6049ffe9b04e218eeecf70e736615e`), explicit omission
of A's references still leaves A's routing failure. Omitting that file
on the current ticket preserves B's sound, profile and gain. Included
wrong-type PNG, missing targets, shipped rejection and detached mutation.

Run `& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode <mode> -Stage <stage>`.
Append the following suffixes to `ph-scenery-audio-`. Per-run identities
pin engine, runtime, tests and MAPS/BLOCKS/SND/TEXTURE.210.

| Mode, stage and ID | Result |
| --- | --- |
| headless-references-d3077ea502a24dbeb000b6f37f5f261c | 28 passed, isolated MOD/DATA |
| headless-stock-e1537c9873be4c6eaccc736ba611351d | 45 passed, 45 → 45 → 45 cells, 1 near / 0 far, same serial, late ticket rejected |
| headless-mod-88842bc0d6384168bfa9b68a92d8f45c | 23 passed, exact WAV, loose tuning/silence, optional missing classic diagnosed once |
| headless-restore-1d4a2eaf3d304f629cf02cb0a2f27cb1 | 23 writer and 22 independent reader checks, current native activation audible |
| rendered-stock-2ba311c543a247bfa4b675a7530d4b01 | 49 passed D3D12, 48 kHz resumed bus mean square (0.000053, 0.000212), channel dominance reverses on turn, muted zero |

## 2. Launch composition

Compare the short prepared stock candidate and the published pair using
only domain IDs, resource keys and record counts. Check drift before PH
entry and before a profile can be completed.

`profile_launch.ps1 -Mode headless -Stage stock` first confirmed 68 / 85 /
39,639 against the stale totals (launch-audit-headless-
3f1eefe4f9dc47fcabd60c67c71482c8). Reviewed the path inventory against
the earlier 68 validator IDs and the only two content changes since
`d9df240`. With the pre-PH-19 expectation, `-Stage setup -CapturePerformance`
(e9a195b36ff342fc8783951b6cb8538c) exited 1 with both exact differences,
no PH marker, draft or completed profile. Updated only av.local-audio,
adding dungeon-scenery (+8) and changing profiles 7 → 8. The
[review procedure](../../../main_project/tests/README.md) and
[shared expectation](../../../main_project/tests/stock_composition.gd)
are test-only. Equal totals cannot conceal swapped keys or compensating
size changes. Content values still need their owner assertions.

Headless stock f921307110d449d0988a25ae59001a7d passed 8. Rendered
`profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`
launch-audit-rendered-c5948eac4b264ecfb30790fc45fe2d70 passed 21 fresh
and 18 saved checks including PH readiness and teardown. Both completed
profiles report 39,639 records. Geography/layout missed together then hit
together. Process draw/menu/PH markers were 2.793/23.824/28.859 and
2.436/11.736/15.235 seconds (one each, 50 ms polling). The unchanged
offline comparator rejected both like-stage comparisons with 9814bf28
on workload.data (F9A7CEFD → 625D1CD9) and population. No timing delta.

## 3. Guidance

The [performance guide](../PERFORMANCE_ENGINEERING.md#pick-a-comparison)
separates matched work, inactive controls, declared content changes,
single-input growth and cold use. Kept AGENTS, cost levels, the trial
rubric and other skills unchanged. Static validation only.

Rechecked before writing and matched project/user SHA-256 after editing
implement-increment (9C8F5A56 → F28BAFF5), review-performance (AB7D866D →
FD1921FF) and review-mod-support (C635A824 → 271FA376). Six skill-creator
`quick_validate.py` passes with disposable PyYAML 6.0.3, link and diff
checks. Guidance covers the cost of admitted work, lifecycle differences,
fixture drift, supported outliers and field-level recovery.

## 4. Publication measurements

Use the existing detached validator input before handing it to its owner.
Compare one complete stock preparation with counting disabled and enabled.
Keep counting proportional to supplied resources, with fixed-size counters
per existing validator row, and format reports offline.

Ran [the stock commands](../PERFORMANCE_ENGINEERING.md#inspect-data-publication)
with both caches cold. `launch-audit-headless-` IDs below. A loop in the
timer's frame retained input past release (83871676b0f040ba9a5beb27709419f0,
layout 1 µs). Discarded those release measurements. A separate counting
function now ends before validation. The disabled path never calls it.

| Counting | Checks | DATA prepare µs | Local audio projection / validation / release µs | Layout release µs |
| --- | ---: | ---: | --- | ---: |
| Off 1f9c999eea9c475aa119730690b7c159 | 10 | 8,724,813 | 363 / 19 / 83 | 170,581 |
| On 8c1471f36acf487b92adc1b26d417892 | 11 | 8,555,963 | 339 / 19 / 79 | 171,454 |

One observation each. The 68 count windows took 482 µs summed across
workers, max 39 µs, excluding target-list increments and report storage.
Caller variation exceeds that signal. No speed claim. Verified all 68
rows against raw measurements in each run, both point 2 pair results and
the earlier fresh result. Missing file → INCOMPLETE, rejected run → FAILED.
Breath received 1 resource / 1 record. Local audio received 2 / 16,
media 0 / 0. NPC archetypes requested 8 targets and received 5,321 total
records across 18 resources. Counts measure supply, not access. The
ordinary launch path has counting off. Prior rendered cache/entry evidence
stands because the optional instrumentation supplies no new content or
mutations. A general audio profiler remains deferred.

## 5. Cost decisions

First measure the corrected scheduler with one 50 m profile among 52
5 m sources. A bounded top four helps only when many candidates qualify.
Separate range groups shrink a wide scan but add probes and index state.
Compare activation, cold and warm admission, active updates and teardown
before adding any cache. For publication, hold one exact reference fixed
as unrelated decoded exports grow. Compare the default full dependency
with the existing selected-value interface only if growth is material.

### Selection and first use

`verify_ph_scenery_audio.ps1 -Mode headless -Stage costs` starts ordinary
Explore PH. The synchronous replay uses a fresh local player owner with
the actual listener, 60 Hz setting, resolved definitions, classic reader
and LOC callback. The same package adds a 50 m profile and test selector
in both cases. Only the detached selector at placement 00001 record 00253
changes for mixed range. This avoids changing all users of a shared flat.
An additional controlled tie puts 53 emitters at the listener. Ten warmups
then 100 calls per repeated statistic. Selection includes visit counting,
sample is a separate uninstrumented call and advance prices current voices.

| At the opening or control | Visits / eligible | Selected record IDs in order | Median selection / sample / advance µs before → after |
| --- | --- | --- | --- |
| Distant | 0 / 0 | none | 5 / 6 / 1 → 5 / 6 / 1 |
| 5 m | 1 / 1 | 282 | 9 / 11 / 13 → 9 / 11 / 13 |
| One 50 m | 52 / 2 | 253, 282 | 35.5 / 37 / 24 → 36 / 37 / 24 |
| Equal scores | 53 / 53 | 9, 13, 16, 17 | 284 / 296 / 44 → 287 / 298 / 44 |

Retained the grid and sort. One outlier defeats locality but added about
27 µs at 10 samples/s here. A top-four search would still visit 52 and
only two qualified. Even the artificial tie took about 0.3 ms per sample.
More densely eligible layouts remain unmeasured. The 13th foreground
voice reclaimed a loop within 16 total. Two due muffling queries through
LOC took 196 → 189 µs median including advance. The fixture forces due
deadlines to isolate this work. Off caused no additional calls.

Headless costs run 4ae25ab516864617845bcbbeff41e895 (39 checks) exposed
5,281 µs conversion inside a 6,695 µs cold sample. Added repeated PCM
and admission timing before optimization. Matched runs
60bf0bd64bdf4abeab7318920fbb62b3 → 85a1ccc58702468bb7bd7bcc6cfc9adc
passed 40 each. Resolve the typed packed sample array once outside the
loop. All 27,476 PCM16 values match the decoder × 256. Uncached conversion
median 5,838.5 → 1,030 µs, p95 5,935 → 1,056. Decode median 992 → 984.5 µs.

Single stock activation including LOC read and indexing 2,784 → 2,616 µs,
mixed 2,725 → 2,762. Cold local cache sample 6,655 → 2,382 µs including
1,080 → 1,079 decode and 5,287 → 1,039 conversion/cache. Range exit
39 → 29 µs. Warm return 155 → 154 µs including 136 → 134 for player and
filter-bus admission, same 0.2552 gain and one decode. OS caches may be
warm. No change to clip lifetime or claim about whole frames.

### Publication

Headless `media-small` and `media-large` use the complete 68-domain
composition, one referenced test WAV and zero or 512 unrelated Vorbis
exports in distinct files using the same verification tone. All 1 / 513
decoded (960,044 / 3,295,276 bytes), 86 resources, 39,640 / 40,152 records.
The table gives one actual preparation and the median of 100 isolated
projection/validation/release calls after ten warmups.

| Mode and run ID | Supplied records | Project / validate / release µs | Isolated µs | DATA / provider / select folder seconds |
| --- | ---: | --- | ---: | --- |
| Full small d07680fd047d4159863c76ec749bc159 | 17 | 365 / 24 / 91 | 388 | 12.856 / 15.055 / 15.698 |
| Full large 1ca3a430d316404486275403f7b3ed89 | 529 | 6,621 / 35 / 2,298 | 9,352 | 14.975 / 17.408 / 18.060 |
| Selected small d22eb4842a544b06813348d529279d59 | 17 | 392 / 21 / 86 | 385 | 12.861 / 15.007 / 15.649 |
| Selected large ac0a0a73c35246969fb3dae750729e45 | 17 | 402 / 22 / 89 | 384 | 14.802 / 17.304 / 17.963 |

Adopted `selected_values` for exact export values only. One requested
target, the same published WAV and provenance, locked ticket and accessible
unrelated media. Small/large passed 10/11 checks before and 13/14 after
adding the work and detachment guard. Intake, media validation and other
owners still scale. Caller noise prevents attributing a launch speedup.

### Final checks and reuse

- `verify_setup_preparation.ps1 -Mode headless -Stage projections` passed
  89 in `.runs/setup-preparation-headless-7c3223f21c90412586e45dff30355dca`.
  Fourteen opted-in adapters including local audio, valid and rejected
  projection parity, unchanged authority, menu lock.
- Headless references 907db092d59c47be8c33a66ddd71f5c3 passed 28.
  Added distinct missing and wrong-type assertions. Final references
  aebda4af8a9e411dacb4c64bf496dd39 passed 30, mod
  14e86feec3ee408d9e303b7ce577bdcd passed 23. Rendered stock
  a50f3a6db6344c879b903883aab6afaa passed 49, resumed energy
  (0.000050, 0.000198), 45 cells throughout, reversed pan, muted zero.
- Point 1 rechecked the original trial's scope including cold restore.
  Later changes affect conversion and exact media projection, covered
  above. Reused point 1 restore and point 2 launch behavior for unchanged
  reconstruction, stock content, cache and menu checks. Those timings
  belong to those runs. No historical run counts as a new execution.
- All children exited. Preserved 1,265 verified input entries in 30
  task-owned archives with logs, results and identities (325 files,
  6,437,570 logical bytes). Removed runtime copies, launch and shader
  caches, including cached baselines initially archived by the launcher.
  Separate `.checks/ph19-skill-validator-20261213-1036/validation.json`
  records skill parity. Removed the temporary validator dependency.
  No copied builds, older-root cleanup or global measurement. Headless
  certificate-store warnings did not affect local checks.

## Review map

Under `main_project/`, the four runtime scripts are
[`audio_clip.gd`](../../../main_project/scripts/av/audio_clip.gd),
[`dungeon_scenery_audio.gd`](../../../main_project/scripts/av/dungeon_scenery_audio.gd),
[`local_audio_policy.gd`](../../../main_project/scripts/data/local_audio_policy.gd)
and [`definition_registry.gd`](../../../main_project/scripts/data/definition_registry.gd).
The tests are `ph_scenery_audio_cases`, `scenery_reference_cases`,
`scenery_cost_cases`, `launch_audit`, `stock_composition` and
`catalog_projection_cases`. The PowerShell tools are `verify_ph_scenery_audio`,
`profile_launch`, [`show_publication`](../../../main_project/tools/show_publication.ps1)
and `verify_setup_preparation`. Also updated tests README, DATA publication
and M2 presentation contracts, IMP-003/005/024/035, the guide and three
skill pairs. PowerShell parsing, changed links, skill parity and Git
whitespace checks passed. Original trial, handoff and comparator preserved.

**Open.** Human speaker/headphone and route mix review, the next user-run
Sol trial, the same-frame MOVE observation, wider PH-19, IMP-024/035,
joint SAVE and milestone gates remain open. Comprehensive qualification,
broad sweeps and Windows debug/release exports remain deferred awaiting
explicit user instruction and authorization. No acceptance change.
