# Launch performance progress · December 12, 2026

[Assignment](../handoffs/LAUNCH-PERFORMANCE-CONTINUATION-PROMPT.md) ·
[Original measurements](LAUNCH-TO-MENU-2026-12-12.md) · [IMP-005](../tasks/IMP-005.md)

Base `ede1dfdf23bc1cbd53ce735d47ea8d9eba65f469` plus working edits.
Run IDs below are exact children of `main_project/tests/.runs/`. Source manifests
include the engine hash and working inputs. Windows Godot 4.7.2 ed1daf0bf,
60 Hz, disposable storage, read-only `C:/Games/Daggerfall/arena2`, stock
composition, no player mods. Individual samples, no cold-disk or editor claim.
Comprehensive checks, broad regressions, Windows debug/release exports and
qualification deferred awaiting explicit user instruction and authorization.
No parent, milestone or SAVE acceptance. PH point 14 stays parked.

## 1 · Breath

Scoped the real validator to `actor.breath`, retaining the undeclared fallback
and the player rule. Registry timings now charge release to the input owner.
The first headless projections run `setup-preparation-headless-9ae0286e0a344b7a94781b328644c197`
exposed stale fixture assumptions. Seven more adapters opted in since December 5,
MAGIC staging must stay live through dependent references and index finalization
needs the full catalog. Matched production ordering and added seven fault inputs
alongside the original six. Headless projections rerun
`setup-preparation-headless-cb5c1a4191994e9f90ff8329a4a9b177` passed 85 checks.
Construction/release of a detached 84-resource copy took 834,535/432,982 µs,
one resource 90/2 µs. Both preserved exact success and missing-player diagnostics
and isolated mutation. This difference overlaps the previous actor-input timer.

Rendered profile `launch-audit-rendered-c761d91d49274f7da9566301e2f45d11` passed setup 8 and saved 7.
Setup menu/PH 29.441/38.879 s, saved 25.109/32.676 s (2.065/2.348 s earlier
than the original saved sample). Saved DATA 15.311 s, breath 55/6 µs copy/release.
No isolation of machine variation in wall deltas. Next, separate entry controls
from provider loading and move validation off the UI thread.

## 2 · Responsive entry

The asset-independent shell binds storage, logging, settings and controls once.
It draws before loading providers, submits explicit setup intent and folder choices,
and delays session construction until dependencies return. Preflight, companion
staging and reservations/commit remain on the main thread. Launch owns one
unpublished worker at a time with an interrupt signal and one latest pending
choice. On cancel, supersession or quit discard the old result before staging or
committing. Release on delivery or join on exit. No launch state enters SAVE.
Controlled suites keep their synchronous composition and fixture routing.

* Headless smoke `launch-audit-headless-e743d71cc17c4686a68ecef3b0ab6f71` passed 4 assertions. Rendered
  controls `launch-audit-rendered-8ebe1fb5ed9f4115b5470a6471a40487` passed 14 but exposed a 673 ms gap.
  Moving classic checks off-thread invalidated that observation. Rerun
  `launch-audit-rendered-45784c4bf45a45a7ab36a4df5e44a2b8` passed 14, worst frame gap 235 ms.
  Enter to visible response 10.867 ms on the engine clock. Inspected the
  rendered Back focus capture. Canceled picker, repeated input, failed
  selection, superseded DATA, retry and unchanged Continue verified.
  Rendered quit `launch-audit-rendered-f31478782a4949c7954e2b73d1aff7fe` passed 3. Quit accepted immediately,
  but process exit waited for an in-progress script load. These isolated
  rendered commands logged a certificate-store diagnostic and drew at
  4.8–5.3 s. Use ordinary timing launches for comparison.
* Rendered timing `launch-audit-rendered-4a60917ded824ce49afbf64dc2967b63` passed 13 setup, 10 saved.
  Setup/saved first draw 2.570/2.489 s, menu 30.287/24.979 s, PH
  39.790/32.783 s, largest observed processing gaps 209/138 ms.
  Input samples are simulated on the normal entry scene. No physical
  keyboard or editor Play measurement. Next, break provider-to-session
  imports and measure overlapping loading, including first use.

## 3 · Dependencies

Shared bounded plain values, creation sections and integer conversion no longer
import a draft into DATA. Formula registration needs no session. Invocation
resolves and enforces the real lifecycle type and existing owner checks.
Inventory and character-sheet implementations join the session load. Their
provider signatures, probes and content requirements still precede commit.
The first draw now admits input before starting script loading.

Headless smoke `launch-audit-headless-77ce5d1a98594c9d950bcc762f6b0f97` passed 9 including wrong runtime
type, rejected view registration and no publication. Rendered timing
`launch-audit-rendered-183e7d1cf57b4595acac9439a21b91a5` passed 13/10. Both observed 89 scripts initially,
228 after provider registration (no lifecycle), 452 at session, menu and PH.
Saved provider ready at 3.998 s on the engine clock vs 8.112 at point 2.
Session script ready at 9.890 s during DATA, instantiation 3.740 ms. Saved
draw/menu/PH 2.405/20.990/28.793 s, processing gap 139 ms. Setup
2.501/29.302/38.600 s, gap 202 ms. Automated setup waits for the mandatory
screen before selecting. First play to ready 7.623 s saved. Next, compare
the three generated baselines with their canonical bytes in the same registry.

## 4 · Generated contributions

Only trusted geography, layout and faction/quest generators may transfer their
detached entries through the private envelope. Preserve the original single
JSON encoding for byte identities, including cached application byte reuse.
Normalize key order, JSON numbers and signed zero before the same transaction.
The three source validators only read their arguments. Avoid duplicate entry,
value and argument copies and share private field provenance. Package, loose,
scenario and public authoring inputs continue through their checked readers.

First headless run `launch-audit-headless-3f90298bb0b249be8fecbaad3e94208b` failed closed on two missing M2 layout
attachments. Moved the appends to the shared virtual generator and checked both.
`launch-audit-headless-b0a64c5b5682478c80d098e669467812` then found key ordering differed under mixed StringName/string
keys. Isolated reproducer `launch-shape-20261212-1854` identified one remaining signed zero.
After normalization all three generated arrays matched canonical binary values.
`launch-audit-headless-d76f16bd5c404dc3980ccd859da80fa3` passed 32 including typed binary resource digests,
winner tokens, indexes, per-record SAVE compatibility projections, missing and
invalid rows, mod replacement, patch and loose precedence. Direct apply took
2.701/1.215/0.634 s vs 3.367/1.738/0.675 s byte-only (geography/layout/factions).
The latter used warm application baseline bytes. Do not compare total preparation
as a cold A/B. Layout action decoding, correction and axis logic is untouched.
The complete checked structural input matches. No new corpus or SAVE qualification.

Rendered timing `launch-audit-rendered-93aa1c2712b54c4ab9a852b07fe5a9b2` passed 13/10.
Setup draw/menu/PH 2.588/28.149/37.593 s, saved 2.460/19.592/27.446 s.
Saved DATA 14.531 s. Next, evaluate local geography/layout acceleration.
Their checked rows plus layout profile encoded to 63,634,840 bytes with
in-memory hash and decode about 1.08 s versus 3.30 s bundle generation
alone. Leave faction/quest fresh (0.62 s build, 0.24 s hash/decode before
disk, source checks or reconstruction).

## 5 · Bounded repeat-launch cache

Kept a cache for the two larger inputs. On the ordinary first preparation
only, use the selected storage lease's cache directory, fixed paths and
verified atomic replacement. At most one staging file per packet. First
read and hash the required source files per adapter. Only the qualified
engine, normalized generator identity, pinned encoding lengths and hashes
permit reuse. Reject links. Never decode an unapproved payload. Load
plain rows and layout mapping profile only, reconstruct source metadata,
validate records and references and build all final indexes again. Preserve
the original encoder digests, active source rules, current MOD and loose
intake, fresh reservations, reload checks and locks. A subsequent rebuild
bypasses disk. No live work, mods or SAVE data is persisted. Source-script
unavailability (including a compiled-only export) disables the acceleration.
Changing an input generator requires fresh parity evidence before repinning.

`launch-audit-headless-c7595961ef134c85984da4dc865cbdba`, headless cache course, passed 15/14/14/14.
Separate seed/hit processes took 16.518/12.497 s DATA including real
changing folder-mod and loose patches. Writes took 0.482/0.951 s for
23,931,464 and 39,703,376 bytes. Reads including integrity and decode took
0.429/0.723 s. Checked changed MAPS input against a disposable substitute
inventory. Corrupt same-length geography data plus failed replacement
fell back to fresh checked rows, left one bounded stage and preserved the
layout hit. Recovery replaced the bad file and consumed the stage.
No real power-loss or exported storage result. Next, isolate enemy resource
copy costs and per-record appearance reads, then measure both cache states.

## 6 · Remaining copies and appearance reads

Headless costs `launch-audit-headless-4a1eaf9582c94b13aaf0d62112110061` passed 11 checks. Copy/release of 4,043
enemy records alone took 64.857/32.465 ms. Six small updates took 636.4 ms
combined. Private JSON staging now copies the resource's record map and
contributor list, replacing touched records wholesale. Existing validator
detachment, replacement checks, duplicate patch ordering and public deep-copy
boundaries remain. No additional validator projection changes.

`launch-audit-headless-457f864d04ad47d3bcd76661ee079d62` passed 12 including public mutation isolation and private
late-row rollback. Six updates now total 19.075 ms. The ITEM probe measured
1,117 distinct reads across 19 archives, 823.759 ms total and 3.442 ms maximum.
Separate warm opens/reads 104.528 ms. An archive index would leave most of
the decode work; kept the original checked reader and tested missing archive
and invalid record rejection. Next, verify boundaries and collect combined
rendered samples, including first play and input during validation.

## 7 · Combined check

* Headless boundaries `setup-preparation-headless-cb0bcf1cbece4e05aa7fa541b7f319ce` passed 53 for
  changed inputs, failure/retry, reuse and locking. Rendered publication
  `setup-preparation-rendered-6ca0548ef4334c2994e1d6e520193360` passed 117. The asynchronous
  shell now records focus changes before session creation and respects a new
  setup request during Continue. The controlled synchronous checks do not
  exercise those UI changes.
* Visible Run `launch-manual-20261212-1910` used the regular main scene and
  engine executable with a disposable settings copy, no timing driver and
  no player storage. Observed Settings / Setup focused during data checking.
  Desktop Enter showed the source path and focused Back. Clicked Quit on the
  loading screen. Exit 0 before menu establishment. Desktop input via Windows
  automation, no physical keyboard, editor stopwatch or cold disk measurement.
* Rendered controls `launch-audit-rendered-812632fb9ea14127a6cb45fb19635e75` passed 17, including
  cancellation, retry, postponed Continue, a second Continue with reuse and
  real focus traversal. Inspected the response capture. Enter to post-draw
  11.510 ms, 1,211 Tab focus changes during DATA, maximum interval between
  consecutive responses within a DATA pass 17.555 ms. Maximum sampled frame
  gap over the entire course 223.899 ms. These intervals measure different
  things. The first does not cover transitions or periods outside DATA.
  Rendered immediate quit `launch-audit-rendered-fddf9536f30e49209f90f7700ffa26e4` passed 3,
  exit about 133 ms after the observed draw, superseding point 2's wait.
  In-flight quit `launch-audit-rendered-d40fa35987a04d3a95cbd06353b74079` passed 7. The
  isolated rendered checks again logged the Windows certificate-store
  diagnostic. Their process times are separate from the timing comparison.

The later edits did not change the projection contract, cache generation,
baseline parity inputs, item reader or rollback checks. Reused their focused
results above. Rechecked the changed loading, UI, publication, game entry and
shutdown paths independently.

### Combined timing and correction

Rendered timing `launch-audit-rendered-cf028094995e45ccb219dfb3c68ac22f` passed 16/13/13/16.
Each process reached a rendered menu and PH then retired the session. Observed
90 production scripts on the early screen, 230 at provider registration
(no lifecycle), 454 at session, menu and PH. Source manifests include scenes,
configuration, the profiling helpers, native adapters and working scripts.
The default course preserves the original two launches first. Saved miss gets
only the resulting settings/profile, setup hit gets only the two packets.
The stock composition check requires 68 domains, 84 resources and 39,630
records. Wall times start at process spawn, 50 ms polling, D3D12 Forward+
Intel UHD 630. The noninteractive timing route does not inject early controls.

The first setup miss took 2.722/34.585/45.036 s to draw/menu/PH. Synchronous
packet encoding and writing consumed 5.049 s. The saved miss took
2.521/21.903/30.489 s and writes 1.431 s. The former regressed against the
original setup sample. Kept serialization on the DATA owner and moved only
the detached packet hash and verified storage publication to a single writer.
Drain it on replacement and all returns, including early rejection. This
invalidates miss costs and write/recovery evidence. Valid hits use the same
reader and checks and start no writer. Keep those hit observations as prior
measurements. Runtime changes did not touch the UI, selection, rollback,
validator projections or PH construction.

Headless `launch-audit-headless-7ed7472d114a4a70af96e03fad09120d` repeated the
write → hit → corrupt/failed replacement → recovery course after the writer
change. Passed 15/14/14/14, including changed installed/loose input and
substitute classic rejection. The failed write remained optional. A fresh
process repaired it. Rendered `-Stage misses` `launch-audit-rendered-0ff2a89f629c46dbb8d27bd6c63f0e52`
passed 16 and 13 for the two affected launches.

| Route and packet state | Draw (s) | Menu (s) | PH (s) | Menu earlier (s) | PH earlier (s) | Play to draw (s) | Worst frame gap (ms) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Saved, historical | — | 27.174 | 35.024 | — | — | — | — |
| Saved, miss after writer change | 2.468 | 19.803 | 27.708 | 7.371 | 7.316 | 7.798 | 139 |
| Saved, hit before writer change | 2.660 | 17.366 | 25.833 | 9.808 | 9.191 | 8.328 | 147 |
| Setup, historical | — | 30.733 | 40.170 | — | — | — | — |
| Setup, miss after writer change | 2.608 | 28.338 | 37.683 | 2.395 | 2.487 | 9.196 | 207 |
| Setup, hit before writer change | 2.590 | 26.266 | 34.870 | 4.467 | 5.300 | 8.454 | 116 |

Each cell comes from one observation. Launch jobs ran sequentially without
other agent workloads of comparable cost. Desktop activity, filesystem and
machine variation were not controlled. The 6.25 s difference between setup
miss samples cannot all be attributed to overlapping the writes. Encoding
cost 0.868 s setup and 0.866 s saved, with background hashing/publication
0.485/0.479 s and waits 4.4/4.7 ms. The two packets take 63,634,840 bytes
(60.7 MiB) plus temporary replacement space. Hit verification/decoding
took 1.344 s saved and 1.121 s setup. The existing checked source reads,
metadata reconstruction, normal contributions and final validation still run.
All numbers above overlap their enclosing totals.

Draw marks the first rendered controls. Enter and Tab were tested separately.
No historical direct measurements exist for those actions, first draw or the
new play-to-draw timer. The saved wall interval from menu to PH went from
7.850 s historically to 7.905 s on miss and 8.467 s on hit. This includes
automation and frame synchronization. These samples do not establish faster
first play. The setup automation waits for mandatory setup before choosing
the folder, whereas a person can choose it earlier. Continue still validates
the unchanged inputs (1.305/1.264 s on miss/hit).

### Recommendation and review map

Stop this iteration here. First draw is within the exploratory 1–3 s on
the comparable runs. The 5–10 s menu and 10–18 s PH goals remain open.
Saved hit DATA still took 11.892 s, including 7.833 s through intake.
Geography and layout bundle/transaction pairs were 1.034/1.674 s and
1.433/0.777 s. ITEM reference checks took 0.883 s. Before further changes,
profile the per-row identity/provenance construction and the remaining
validator projections within those domains. Keep exact validation, current
mod and loose-file reads and the unchanged-setup check. Avoid expanding
the disk cache without new evidence. Investigate transition hitches separately
if further responsiveness work is requested. No work on PH point 14 here.

Review the changed runtime code under `main_project/scripts/` by owner.

* `startup/` contains the shell, controller, bindings, sequence, provider
  boundary and [guide](../../../main_project/scripts/startup/README.md).
* `data/` contains the registry, breath policy, shipped baseline and cache,
  geography, layout, M2 layout and faction/quest generators, four creation
  adapters and the [publication contract](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md).
* `char/` contains creation values, inputs and draft. `rule/formula_registry.gd`,
  `session/` shell and text presentation, and `ui/` inventory and character
  sheet providers/view separate schema checks from live invocation.
* Under `main_project/tests/`, review catalog projections, launch audit and
  the baseline, cache and cost cases. The two launchers are
  [profile_launch.ps1](../../../main_project/tools/profile_launch.ps1) and
  [verify_setup_preparation.ps1](../../../main_project/tools/verify_setup_preparation.ps1).
  Run the latter with headless `projections` or `boundaries`, rendered
  `publication`. For the former use headless `smoke`, `baselines`, `cache`
  or `costs`, rendered `controls`, `quit`, `interrupt` or `misses`. The
  default rendered timing now covers both cache states. `pair` selects
  only the original setup and saved routes. Use `-TimeoutSeconds 360`
  for the comparison. See [IMP-001](../tasks/IMP-001.md) and IMP-005 above.

### Retention

All 27 named roots belong to this task. After launcher exits and an empty
ordinary engine/decoder activity check, exact containment, no-reparse and
written-plan checks preceded native PowerShell cleanup. Removed 108 files
(641,955,651 logical bytes) including 20 disposable packets, 50 shader-cache
files and 38 lease/sequence files. Verified 506 retained files by hash,
7,152,217 logical bytes before the two cleanup journals. Preserved inputs,
source manifests, reports, logs, reviewed captures and probes. Rendered
publication's 36,419,659-byte report is retained as `result.json.gz` with a
pointer at `result.json` and verified decompressed SHA-256. The final rendered
miss root holds `publication-archive.json`, `cleanup-plan.json` and
`cleanup-result.json`. No full builds retained, no historical inventory or
allocated-space measurement. Existing handoff, investigation and unrelated
work remain uncommitted for review.
