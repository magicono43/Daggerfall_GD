# PH validation at 60 Hz · 2026-12-12

[Assignment](../handoffs/PH-POLISH-VALIDATION-POLICY-PERFORMANCE-PROMPT.md) on
`ec64fc7285da86e26ef157749d2f833cd8110aca`. The existing prompt and IMP-012
preparation note were present at start. No changes to values, schedules,
physics rate, provider bindings, native adapters, SAVE formats or source data.

## What changed

- [MOD](../../../main_project/scripts/mod/README.md#discovery-and-manifests)
  initializes one matcher per loaded library script. The exact expression,
  String, length and empty checks remain. One final LF is accepted within
  128 characters despite the documented ID grammar. No normalization,
  per-ID storage or change to version parsing.
- [DATA and MOVE](../../../main_project/scripts/move/GROUND.md#ground-motor-and-gait--imp-012-increment-1)
  use two immutable schema tables. Every call still checks the supplied
  values in order. No result reuse across DATA, MOVE, RULE or placement.
  Live body dimensions, custom profiles and callbacks require fresh checks.
- [CHAR](../ORDINARY_ACTIVITY_STATE_CONTRACT.md#ordinary-activity--compact-current-state)
  enforces plain keys and strict leaves in the closed v2 request schema.
  MOVE proposal, performed preview, intake and acknowledgement all validate
  independently. This removes the redundant recursive walk. No processing
  record, policy snapshot or new restore dependency was added.

## Small comparisons

Godot 4.7.2 headless, median µs per call over five batches after one warmup.
Each batch used 1,800 iterations of eight valid IDs, one shipped connector-free
gait, its surface and one ordinary three-provider running segment with the
extended breath field. The same loop counted successes. Columns overlap.

| Tree | ID | Gait | Surface | CHAR request | Separate plain walk |
| --- | ---: | ---: | ---: | ---: | ---: |
| Original | 3.583 | 24.946 | 12.481 | 107.652 | 40.407 |
| A, matcher | 1.424 | 24.866 | 12.423 | 79.783 | 41.046 |
| B, plus bounds | 1.427 | 14.784 | 7.262 | 80.899 | 40.818 |
| C, plus closed schema | 1.422 | 14.854 | 7.379 | 45.611 | 40.748 |

The proposed matcher measured 1.404 µs before production edits. After B,
the independent plain walk still took about half the total request cost.
The final request range was 45.424–45.849 µs. The open-ended CHAR validator
itself remains unchanged. B's preliminary upper bounds of 1, 2 and 3 were
restored to the original float literals for the final build. No numeric
limit changed. The final column times the old extra check in isolation.

## Live profiling

Separate rendered captures on the same crowd course, 1,201 ticks each.
Cells show calls and self / inclusive ms per tick. Godot's script profile
includes native work. Parent and child times overlap. The recursive
`_plain` inclusive time also counts nested calls repeatedly.

| Function | Original | A + B | Final |
| --- | --- | --- | --- |
| MOD valid_id | 39773 · .1619 / .1951 | 39793 · .0776 / .0835 | 39775 · .0719 / .0778 |
| DATA gait_reason | 3603 · .0005 / .1054 | 3603 · .0006 / .0771 | 3603 · .0006 / .0753 |
| DATA surface_reason | 6051 · .0678 / .0805 | 6052 · .0486 / .0614 | 6047 · .0466 / .0596 |
| CHAR activity_request_valid | 2444 · .0006 / .3569 | 2444 · .0007 / .2776 | 2444 · .0004 / .1747 |
| CHAR request_valid | 2444 · .0367 / .2271 | 2444 · .0345 / .1464 | 2444 · .0400 / .1716 |
| CHAR _plain | 127088 · .0789 / .3012 | 127088 · .0792 / .3050 | 0 |
| RULE invoke | 3624 · .0548 / .2979 | 3624 · .0557 / .2796 | 3624 · .0555 / .2806 |
| MOVE physics_step | 1201 · .0562 / 3.0748 | 1201 · .0571 / 2.9719 | 1201 · .0574 / 2.8838 |

Original rates were 33.12 ID, 3 gait, 5.04 surface and 2.03 activity
calls/tick. One allocation and compile per eligible ID originally, at most
39,773 in the first profile. The separate final guard counter saw zero
early exits, so those 39,775 searches would each have compiled under the
old code. Actual final in-window compilations were zero. One pattern is
prepared at script initialization. Only the original profile incurred
3,603 movement and 6,051 surface table constructions (11 and 13 nested
limit pairs each). Final per-call table constructions were zero.

Each run had 1,201 proposals and previews, 21 intakes and acknowledgements.
The last run used 21,996 bounded key checks at .0163 ms/tick total. The
two gait inputs per tick still produced 2,402 calculations (.0056 → .0058
ms/tick inclusive). Placement ran 2,448 → 2,444 posture checks. Version
parsing did not appear as a hot caller. No work moved to a new callback.

## Natural timing

The rendered command used `-Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360`.
Godot 4.7.2 stable ed1daf0bf, console SHA-256 c8f0a6bc45a19b33,
D3D12 Forward+ Intel UHD 630, 1152 × 648, VSync 1, max FPS 0, 60 Hz.
DATA opening, zero gameplay seed, cosmetic seed 241216, same stock running
and look driver, all AI on flat terrain, 45 bodies and sprites, five pursuing
rats. Classic manifest cc94fd2116ccd2c6, effective sources d56d9665c2ba8088,
original block a60f8307660bc6d0. Natural runs had no profiler or counters.

Times in ms are mean / median / nearest-rank p95. Parentheses give sample
standard deviation. Over counts physics ticks >16.67 ms. A tick has either
zero (quiet) or 44 (due) band checks. Each draw interval includes the recorded
number of physics steps in order. One or more due steps make it a due frame.
FPS is 1,000 divided by mean frame ms. Physics stops before observer sampling.

| Sample | Ticks / over | Player motion | Physics |
| --- | ---: | --- | --- |
| Before | 1201 / 96 | 2.853 / 2.703 / 3.672 (0.525) | 12.987 / 12.092 / 17.769 (2.291) |
| After | 1200 / 78 | 2.697 / 2.572 / 3.394 (0.374) | 13.008 / 12.175 / 17.122 (2.104) |
| After repeat | 1201 / 71 | 2.657 / 2.561 / 3.273 (0.313) | 12.831 / 11.995 / 16.909 (2.125) |
| Before quiet | 881 / 31 | 2.816 / 2.673 / 3.673 | 12.135 / 11.582 / 15.800 |
| After quiet | 880 / 26 | 2.663 / 2.550 / 3.396 | 12.163 / 11.732 / 15.613 |
| Repeat quiet | 881 / 21 | 2.615 / 2.523 / 3.187 | 11.967 / 11.609 / 15.550 |
| Before due | 320 / 65 | 2.954 / 2.833 / 3.567 | 15.332 / 14.735 / 19.235 |
| After due | 320 / 52 | 2.791 / 2.759 / 3.357 | 15.334 / 14.890 / 18.750 |
| Repeat due | 320 / 50 | 2.773 / 2.704 / 3.368 | 15.212 / 14.746 / 19.162 |

| Sample | Frames / FPS | Frame | Subtracting recorded observer only |
| --- | ---: | --- | --- |
| Before | 791 / 39.54 | 25.289 / 22.309 / 44.275 (8.869) | 25.145 / 22.204 / 44.019 |
| After | 768 / 38.40 | 26.044 / 27.858 / 37.189 (8.347) | 25.887 / 27.684 / 36.989 |
| After repeat | 811 / 40.57 | 24.646 / 21.443 / 36.374 (7.670) | 24.499 / 21.325 / 36.138 |
| Before quiet | 472 / 43.40 | 23.041 / 19.500 / 33.206 | 22.907 / 19.314 / 33.036 |
| After quiet | 448 / 43.21 | 23.143 / 18.951 / 33.294 | 23.003 / 18.837 / 32.979 |
| Repeat quiet | 491 / 44.47 | 22.486 / 17.891 / 33.207 | 22.349 / 17.786 / 32.942 |
| Before due | 319 / 34.95 | 28.615 / 26.012 / 49.287 | 28.457 / 25.904 / 48.922 |
| After due | 320 / 33.22 | 30.104 / 31.540 / 44.990 | 29.926 / 31.309 / 44.720 |
| Repeat due | 320 / 35.76 | 27.962 / 30.093 / 42.855 | 27.797 / 29.948 / 42.607 |

All three samples had 12,103 probes. In table order the last 1 / 1 / 2
ticks lay outside complete frame intervals. Player commits were 21 / 21 / 20,
travel 70.945 / 70.886 / 70.945 m. Frame pacing affects the input sample.
Full-composition setup took 19.667 / 19.892 / 19.254 s. Mean ms for NPC
movement were 3.287 / 3.359 / 3.319, sensing 3.031 / 3.068 / 3.024,
melee 1.076 / 1.093 / 1.068, spells .404 / .413 / .405, presentation
.939 / .959 / .950 and script process per frame 3.269 / 3.359 / 3.329.
Several small increases offset the first player saving. No new validation
phase or publication dependency was introduced.

The first after sample showed lower motion but higher total mean, so a
second sample checked the variability. Both saved 0.156–0.196 ms in player
motion (5.5–6.9%). The [previous natural run](PH-NPC-SIGHT-HEARING-2026-12-12.md)
1090cd45a4374921917a59ebc8354a74 had matching engine, data, command and
source inputs except the doors-only fixture. Its 2.840 ms motion, 12.994 ms
physics, 72 overruns and 40.26 FPS are earlier evidence. Total timing and
FPS variation preclude a repeatable overall gain claim. Physics p95 still
exceeded one step. Due ticks account for most overruns.

## Checks and retained evidence

Run from repository root with `./main_project/tools/verify_ph_population.ps1`.
IDs expand to `main_project/tests/.runs/ph-population-<mode>-<id>`.
The [handoff](../handoffs/PH-POLISH-VALIDATION-POLICY-PERFORMANCE-PROMPT.md#focused-checks-and-measurement)
has the exact crowd and fixed commands. Use `-Mode headless -Focus` with
the names below. Each launcher isolated both AppData roots, checked engine,
source hashes, result, diagnostics and exit, and compacted successful runs.

| Headless focus | ID | Result |
| --- | --- | --- |
| validation-rule | 694726929a7346d38ebe619fa7001820 | 40 passed |
| validation | 3638ff81712f43f3bb9a3aa3ad06f402 | 98 passed |
| performance-active -SchedulingOnly | 892d1dde46b5449d8ab12c0eedb5c1a3 | 335, exact 819647c0ebb8d9d0 |
| relevance-mod -SchedulingOnly | 4aca31a93ffe4cf3b4b07cc00b984476 | 336, exact 17ae849fdf06eda3 |
| kiting-two control | 0bb902277cf64dbbad8046d3b486002d | 60 passed before edits |
| kiting-two comparison | 97c3bb0d7e1c467d86e8adcf7c83b2bd | 60, exact behavior 9cc68b3b36367da5 and activity 01cc2acf7ea9e4d7 |

Both 32-step `-BaselineRun` inputs (8a13509dd3e843c8847a6a4dadcf926d,
ad7e20f56c1a4548b0ce3b334242e7d0) passed on the previous delivery.
Rechecked trace hashes, engine, classic manifest and runtime files. Only
the separate doors fixture differed before edits. Ordered NPC work, movement,
poses, vitals, combat, spells, RNG and installed/loose relevance overrides
matched. Kiting used its new control as `-BaselineRun`. Both SHA-256 comparisons
matched byte for byte after 720 steps and the save flush, including current
pools, breath, practice, clocks, remainders and RNG. Technical batch revisions
remain outside that comparison.

The new stages exercise real publication rejection, repaired installed patch,
loose precedence, locked selection, actual capsule incompatibility, merged
running, changed-source split, preview after mutation, save preparation and
proof release. Controlled in-process formula and speed providers exercise
detachment, ordered reference calls, same-revision rejection and a selected
NaN failure. A controlled malformed TIME proposal and the invalid formula
each stop before displacement. The ordinary activity fixture separately
uses controlled provider facts with real CHAR/RULE/RNG for 5,000 settlements,
depletion, failed release, exact retry, changed work and stale retirement.
No executable mod loader or physical keyboard test is claimed.

| Rendered focus | ID | Result / SHA-256 prefix |
| --- | --- | --- |
| frames-crowd -SetupOnly | 5934984010264010bbb41656b2d6f321 | 75 |
| Natural before | bc4462df484a4e71bb1d8275a8900763 | 85 / 83789721fb772af3 |
| Profile before | 9793935ec720488293c2c99b217cf21e | 85 / 1979832420a68599 |
| Profile bounds | 81c47018751c40c8a7ec030fcef8b736 | 85 / 8eef482427eb77ed |
| Natural after | c0f1e53e31b1442080d6ec2b29c2e78f | 85 / 816bd6e1166e4788 |
| Profile final | c9250cf6a89c45d68310d8bec376920b | 85 / e8e019d10a8ed1f7 |
| Natural repeat | bcaea161c57d47a5a4a0dbe0f0427596 | 85 / 1e4b66c7c8eec6b4 |
| validation | cd1a4126361948f9aecefd9d2805c5f0 | 98 |

Natural hashes cover `natural-frames.json`. Profile hashes cover
`<label>-function-profile.json` under `main_project/tests/.runs/ph-validation-4/`.
There, `profile.ps1 -PopulationFocus frames-crowd -CrowdCount 5 -AIDetails -Label <label>`
used loopback port 6027. Begin, end and function totals arrived without
transport overflow. The debugger throttled startup warnings for bounds and
final. Windows logged the existing certificate-store error. The temporary
guard counter patch was removed and both original file hashes rechecked.

In that same short root, `probe.ps1 <label> headless|rendered` runs
`res://tests/validation_policy_cases.gd`. Final `activity` and
`activity-rendered` each passed 1,564 checks. These cover original regex
equivalence, ASCII 1–127 and non-ASCII boundaries, aliases, actual manifests,
dependencies and capabilities, every activity key and leaf, NPC surfaces,
malformed and patched profiles, limit inclusivity, error order, both
postures and all three gaits. Passing `benchmark.gd` as the third argument
produced `bench-before2`, `bench-ids`, `bench-bounds` and `bench-activity`.
Godot replaced `String.chr(0)` during fixture construction, so an actual
embedded NUL is outside the comparison. The original matcher accepted
one final LF in the pre-edit check and both final modes.
The initial harness load, direct RefCounted launch timeout, diagnostic
load without a suite report and invalid benchmark setup were excluded.
Pre-C `bounds-fields` matched boolean results but failed with 24 invalid
clock operand errors. Strict String checks now reject them cleanly.

Three failed headless fixture runs were excluded. df0ff7039bb14311b8f2c2cbe60ec74a
omitted the modifier side. e10ece71dfed4c99aa8b94596ba31049 held Run but
had no running segment. 9c31d7d844b247e18d830577f344504e isolated the
rat-room airborne start. The successful fixtures use sided keys and wait
for support. These roots retain reports and 9 / 9 / 11 hash-verified ZIP
inputs. All task roots retain compact evidence, with no copied build.
No historical cleanup or global inventory.

## Review and limits

Changed production files under `main_project/scripts/` are
`mod/package_library.gd` f97ee9953cce61b7, `data/ground_policy.gd`
1dff57bfa329500c, `char/actor_state.gd` 987ed10e5e89aa6e and
`char/activity_owner.gd` 8ee849d619fdef58. Test files under `main_project/`
are `tests/validation_policy_cases.gd` adf8a95aa3d2185e,
`tests/ph_population_cases.gd` 442d06fb70203541,
`tests/ph_validation_cases.gd` 1f237baab38aa189 (3db69bb61a6309fb after
a comment-only clarification), and `tools/verify_ph_population.ps1`
2bdfa586fc6f6353. Shipped ground be93ad7037d41e11 and NPC movement
9e342cb7a691780a were unchanged. New test dispatch only affects the two
validation stages. Each launcher retains its complete source identity.
Documentation covers the four owner contracts, activity contract, this
ledger, [IMP-012](../tasks/IMP-012.md) and [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

Enter Privateer's Hold, walk, hold left Shift to run, then switch to Sneak
and crouch. Move against a wall and return to open floor. Check speed and
clearance. Run past a rat, pause, save when settled and load from title.
Check fatigue and Running progress for a duplicate charge or award.

This is targeted verification. No binding changed, so no new cold binding
test was needed. Save flush does not certify cold reconstruction. The
[prior failed writer and reader issues](PH-NPC-SIGHT-HEARING-2026-12-12.md#runs-and-coverage)
remain open, including opening counts, raw versus observed hearing and
the motion profile-cache comparison. No failed writer was used. Human
review, PH, real-provider and joint IMP-024/M2 gates remain open. Prior
acceptance stands. Comprehensive verification, broad sweeps and Windows
exports remain **deferred, awaiting explicit user instruction and authorization**.
