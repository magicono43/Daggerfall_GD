# PH-29 focused execution and mod review

December 16, 2026 EST. The [user assignment](../handoffs/PH-SKILL-ADVANCEMENT-AND-LEVELING-PROMPT.md)
authorizes ordinary player skill advancement and leveling, the corresponding
sleep and settled SAVE boundaries, and a focused mod review with repairs.
[Implementation contract and working mod example](../SKILL_ADVANCEMENT_CONTRACT.md).
The [task](../tasks/IMP-039.md) remains separately gated.

## Character Sheet parchment clicks, December 17, 2026

On `e82af77` the full panel rectangle reserved clicks for GUI controls.
The 14-unit padding had no such controls. Clicks on all four margins of
Primary and Level and on plain requirements text failed to dismiss, while
the attribute popup worked. The new hit test passes native left clicks only
to visible buttons and scrollbar within the scroll clip. The sheet consumes
dismissal before the underlying controls receive it. Allocation and Rename
keep their existing explicit actions. Work is limited to a fresh button
press on an open popup, with no change to drawing, layout or idle processing.

Run `& ./main_project/tools/verify_ph_character_sheet.ps1 -Mode rendered -Stage popup`
or use `-Mode headless`. Adding `-Interactive` to the rendered command leaves
the Primary list open for manual testing. Automated checks use ordinary PH
entry, N and simulated viewport input under a separate simulation hold.
Under `main_project/tests/.runs/` the exact roots were

- `ph-character-headless-7b578df986c449a19fa3cd3f677e695d` reproduced the failure.
- `ph-character-headless-190f9531421d40e5aec916aa79223f3e` passed 42 checks.
- `ph-character-rendered-d1249aacecf340f587e3fa5e758e5e32` passed 43 checks
  with Godot 4.7.2 D3D12. Inspected `parchment-skills.png`.

Covered all margins, text, corner, outside click without activating Name,
native skill row and requirements button, scrolling, keyboard focus after
reopening, rename cancellation and unchanged owner facts. The existing
allocation and SAVE evidence remains applicable because their routes and
owners are unchanged. Broader checks and exports remain deferred awaiting
explicit user instruction and authorization. After process exit and path
and reparse checks, removed nine generated shader caches. Verified 40
retained files by SHA-256, totaling 413,137 logical bytes.

## Short human retest

Run the following from the repository root for a disposable near-threshold
explorer. It performs the seven-hour rest with real Medical recovery and
leaves control with the player before claiming. It does not use normal save
storage. Close that game normally at the end of the review.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-stock -Interactive
```

1. Press N away from enemies. Check the level 2 proposal and note current HP.
   Raise Endurance, refund once and spend all four points. Escape cannot
   dismiss the stock allocation. Confirm.
2. Expect +18 maximum HP for this fixed seed, unchanged current HP, level 2,
   zero pending, current sum 62 and target 77. Open Skill requirements and
   scroll. Save and reload. N must not offer that same reward.
3. For ordinary play, relaunch with a **fresh character**. On the title screen
   choose Skill gains on rest or Live skill gains, then Explore Privateer's Hold.
   Check N → Level before and after practice. In the default mode sleep
   strictly more than six game hours for the first check. In live mode no
   sleep checkpoint is needed. The delivered creator is still a preview.

The automated checks exercise the same entry, actual rest, screen, controls
and reload. The interactive handback is provided for human review. No human
acceptance is claimed.

## Verification scope and identities

Windows Godot 4.7.2 stable ed1daf0bf, stock classic path
`C:/Games/Daggerfall/arena2`, repository base
`bd0424e3c0311ea63d5e34d2469ce49e195b2c84` plus the work in this delivery.
The runner holds the zero-byte-pattern 32-byte fixture seed, authored opening
clock, isolated storage and separate process logs. Each root is
`main_project/tests/.runs/ph-rest-headless-<id>` unless labeled rendered, which
uses `ph-rest-rendered-<id>`. Each source-identity.json records engine, native
libraries, scripts, content, fixture and applicable classic source hashes.
The later runner also pins the class file and sheet-factory fixture. The
engine SHA-256 starts `C8F0A6BC45A19B33`, CLASS16.CFG `0BCC15434B887EAE`.
Headless runs logged the existing Windows root certificate store warning.
The runner permits that specific warning. No script or engine failure counted
as a pass.

```powershell
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-cost
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-rules
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-live
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-stock
& ./main_project/tools/verify_ph_rest.ps1 -Mode rendered -Stage progress-stock
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-writer
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-invalid
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-mod
& ./main_project/tools/verify_ph_rest.ps1 -Mode headless -Stage progress-hook
```

The writer and live stages start a new process for progress-reader. The mod
stage starts progress-deferred with the writer's saved package configuration.
Reader stages require that matching storage. Counts below include fixture
preconditions. Cold preparation is independent of the fixed simulation clock.

| Observation | Result | Run ID |
| --- | --- | --- |
| RULE, missing career attribution, real TIME endpoint and controlled interruption | 36 passed | `9094687795fd4575b7579ee82f25ab48` |
| Stock headless with hostile, input and suspension | 39 passed | `20586b6544af4724a3ebdd7057f29525` |
| Stock rendered D3D12 Intel UHD 630 | 42 passed, three captures inspected | `666ff32c6228450f9b898ff4a26f281e` |
| Malformed loose override, independent invalid inputs and omission | 19 passed | `f6a19cf2405e43f7bf2448fbfb0c347d` |
| Package plus loose, trusted replacement and deferred cold restore | 40 + 23 passed | `b5fc8be57abc4e61ac8a6dbe3db9e083` |
| Live practice with independent native reader | 36 + 16 passed | `4e0e4cd64dc14d5aa9b502517ac0d409` |
| Pending and claimed, independent reader before growth hook repair | 69 + 28 passed | `5c9c402adee241c5a2b1b6fe592d18f9` |
| Trusted growth replacement and allocation | 45 passed | `f08df132731b47c3bfa6124e1dfd1fa1` |
| Resolved growth parameters with a second-process deferred reader | 45 + 23 passed | `1d08df42f48149439c62a22d58ff72f5` |
| Final stock writer and independent pending/claimed reader | 69 + 28 passed | `449bceac303046bb9e803f88326716d0` |
| Final stock rendered, three images identical to the reviewed captures above | 42 passed | `ce9326a831524a2aa160d91bffd3d512` |

The rendered root contains `level-allocation.png`, `level-confirmed.png` and
`skill-requirements.png`. The launcher checks game/fixture hashes at process
exit. The first two images show the proposed and committed values. The last
shows the recalculated level 2 costs and scrollable list.

### What the checks establish

- Stock Warrior uses CLASS16.CFG advancement 48,896 / 65,536, HP 20, average
  reflex 1.0, permanent skills 10 and S0 60. The near-threshold fixture
  preloads **counters only** after ordinary R opens and settles MOVE.
  Axe 9 qualifies at 7, Long Blade 6 remains short, Medical 31 reaches 38
  through seven real hourly recoveries. At 25,200,000 ms both qualified
  skills become 11. Current sum 62 earns level 2. A notice follows commitment.
  The ordinary path never calls a direct test award or changes tuning.
- Exact 360 minutes leaves the timestamp and Axe untouched. A controlled
  guard interrupts real TIME one millisecond later. That positive endpoint
  advances Axe. Positive Stop after the next interval advances the timestamp
  without a gain. Loiter skips it. TIME's living and positive-elapsed filter
  excludes death and zero duration. Its existing guard/refusal and lost-reply
  paths were inspected. The controlled interruption is separate from the
  actual NPC safety check.
- Pure checks cover mathematical negative floor, exact products and reflex
  ceiling, arithmetic rejection, below/at/above threshold, raw cap, retained
  earnings on loss/recovery, tied 99 to 100 in either order, blocked reset,
  preservation, carryover, single blocked charge and unrestricted multipoint
  limits. The synthetic missing-career reference checks actor-field attribution.
- The hostile test relocates one actual active resident to 2 m for the
  synchronous query and restores its pose. Real sensing prevents both auto
  claim and retry. A separate foreign hold, passive refresh and no-UI-pause
  opening exercise suspension. Two progression draws prepare four points
  and an 18 HP gain. Escape, forced close, return to game, active save,
  incomplete confirmation, unsupported deferral and stale controls fail.
  Mouse input, refund, focus, covered confirmation and Enter retry succeed
  without rerolls. Permanent Endurance reaches 54, maximum fatigue 6,656
  internal units and current HP stays unchanged. Enemy assignment records
  remain identical. The requirements view shows the new costs without
  exposing current counters.
- Live entry uses the title selector. A recovery hour provides use 38.
  Subsequent sleep never processes a different untouched counter. The
  cold reader preserves live mode, Medical 11 and that untouched counter.
  Separate stock native generations cover unprepared and already claimed
  rewards. The reader compares the complete progression payload, skills,
  attributes, HP and assignments, checks for zero restore draws and no
  opening or gain replay, then deliberately opens N. Only the pending case
  prepares a reward. Corrupt practice, policy, queue, draft, sum and base HP
  are rejected by CHAR. A future timestamp fails the scenario/TIME join.
- Existing activity, climbing, combat, casting, prepared object use, lockpick
  and Stealth paths were traced through their admission and release rules.
  There is one conversion per committed batch. The focused real producers
  exercised here are running and sleep recovery. The remaining producer
  journeys were not rerun as a broad combat or dungeon regression.

### Targeted cost

Five batches of 240 fixed 1/60-second PH calendar and ground steps alternate
W/S every 12 steps with Shift held. Each batch ends with normal settlement.
Measured headlessly in separate runs with full ordinary content preparation.
Times include input, movement and calendar. They are not isolated RULE timings.

| Run | Preparation (s) | 240-step samples (ms, rounded) | Median ms/step |
| --- | ---: | --- | ---: |
| Before `8f6d5b6067b1488a9fbe497c6e3919b0` | 13.250 | 1384, 1156, 1168, 1165, 1150 | 4.853 |
| Default `656497ba607c46eabcb910466a59afad` | 13.343 | 1208, 1143, 1142, 1185, 1196 | 4.939 |
| Live `4e0e4cd64dc14d5aa9b502517ac0d409` | 13.220 | 1215, 1158, 1172, 1188, 1157 | 4.882 |

All three had 21 CHAR revisions, 80 raw Running, unchanged Running 10 and
352 internal fatigue spent. The default median increased about 1.8% and
live about 0.6% against baseline. Both differences were within sample spread.
The highest first batch was on the baseline. No sustained slowdown was
distinguishable here. This does not measure every-frame hitches, large mod
profiles or full-character level commits under unusual timed effects.
Default credit avoids cloning every counter per movement batch. Live checks
only changed counters, reuses career/reflex inputs, ranks only after gains
and adjusts affected signed projections. No idle advancement polling, extra
physics work or frequency change. Shipped domains, resources and record
counts are unchanged. The baseline policy and existing label changed in place.

### Mod review and repairs

- Missing or invalid careers originally reported a general scenario winner.
  The adapter now validates stable typed IDs and reports the selecting actor
  or affected provider, with the candidate omission token where available.
  A bad loose factor, invalid switches, unsupported counts, inverted pool,
  arithmetic, zero career factor and overlapping tiers have focused coverage.
  The invalid loose candidate retains the original bytes until restart. Its
  explicit omission exposes the package factor 4, free of failed fields.
- The valid package changes class factor to 1.0, average reflex to 0.75,
  Medical factor to 4, and a loose full member replaces that factor with 3.
  The resulting T 13 and Q 18 appear in the detached projection. Only
  the best Minor contributes. Two Medical points and one Axe point cross
  the configured mastery boundary together. Medical retains 64 raw after
  two charges, including the preserved blocked remainder at cap 12. S0 10
  becomes 12 with step and offset 1. The two pending levels are distinct.
- The original sheet assumed every added skill had a classic governing
  attribute. Extra skills now display a dash where no mapping exists.
  HUD notices use resolved skill names with a bounded summary. The trusted
  factory contract now requires the eight Level actions in addition to the
  main controls. Review used a real staged factory returning a stock-based
  view, a package-selected reversed attribute order and manual claim.
  Independent third-party layouts and new skill-specific gameplay remain
  outside this evidence.
- An interrupted hold could otherwise leave a valid confirmation callback
  usable while covered. Allocation now guards admission, input, simulation
  and capture and checks exact hold ownership after acquisition and on
  edits. The retained draft survives rejection. Live Medical recovery also
  preserves the pre-gain Medical value that actually determined that hour.
- The first implementation calculated reward HP separately from the displayed
  Endurance modifier. The shared resolution now respects both published
  reward parameters and the existing trusted char.growth replacement.
  The mod fixture verifies the actual creation preview owner, displayed
  modifier, selected reward, carryover explanation and the next reward
  after committed Endurance. Data supplied +10 then +11 for gains of 30
  and 31. The staged provider supplied +11 then +12 for gains of 31 and
  32. The creation check does not finalize a character.
- With deferral enabled, a partially edited five-point reward grants nothing
  before confirmation. Cold restore resumes the exact draft without new draws.
  A controlled permanent change forces explicit reconciliation. Two spendable
  points and explicit discard of three consume only the first level. The next
  claim uses Endurance 100 and requires explicit discard of all five. These
  checks cover CHAR, the sheet, the actual native provider and the same
  package and loose content after process restart.

## Iterations and evidence reuse

The following are additional headless roots unless explicitly rendered.
These reports explain repairs. They do not stand in for subsequent passes.

- `c5332fddc41f41b5889a8ad3270c0fd2` stopped at a fixture revision introduced
  before movement settlement. Seed after R. Sheet admission now settles
  outstanding activity before checking. Initial corrected passes were
  `5412540c93dc4897b0855b935ecc0aa5` and rendered
  `3baf15fe0f1947a0a181606cde4f69cf`.
- `72c3587dd354409a9e7f798872ebee8d` exposed a StringName key in the native
  compatibility record. Use a portable String key and validate the captured
  mode. First corrected writer/reader `62c94916ebe94f858ea240799038a959`
  passed 60 + 27 checks. Later runs exercise stricter HP and gate checks.
- `89d3334861a045679bd26b70c7c7a801` and
  `de822ab75d7c4cd2baa59285c1b8b269` rejected the bad loose contribution
  but expected a live loose-file edit to take effect. The corrected fixture
  follows DATA's immutable process snapshot and explicit omission protocol.
- `49c272508ebc468da3b4a854efcad9ec` passed the mod writer but failed
  cold restore. The fixture staged the required view after the registry was
  sealed and used a run-only package selection. Register before startup,
  persist the selected package in the disposable profile and reuse the same
  bytes. Both processes subsequently passed.
- Initial live `82ad916db5784d4b827ab4b68ab2c6f3` and rules
  `d49ea0ce172646eaa905999752dec88d` passed 20 and 32 checks. Expanded
  results above add actual live continuation, earned retention, attribution
  and cap cases. Reused motion evidence covers unchanged input, batching,
  60 Hz settlement and thresholds. The later growth correction affects
  attribute derivation and HP validation, outside the timed movement loop.
  It prompted targeted reward, preview and restore reruns. The changed
  formulas leave the previously verified rest clock, movement behavior and
  malformed loose-file recovery intact. The earlier controlled actor fixture
  was updated for explicit factors and ordered claims. Its full suite was
  not run.

## Files and retention

- `main_project/content/` updates the actor baseline, character text and
  sheet profile. `scripts/data/` validates actor policy, progression and
  scenario references. `scripts/rule/progression.gd` supplies pure arithmetic.
- `scripts/char/` changes actor initialization, projection, activity,
  combat, native validation, skill conversion, reward ownership, matching
  creation growth previews and the owner README. `scripts/magic/timed_effects.gd`
  validates the potential source envelope.
- `scripts/session/` connects authored entry, mode selection, lifecycle,
  window admission and native joins. `scripts/time/rest_activity.gd`
  reports its active checkpoint. `scripts/ui/` changes the stock sheet,
  progression controls, trusted view contract and gameplay HUD.
- `scripts/startup/startup_shell.gd`, `tests/ph_progression_cases.gd`,
  `tests/actor_state_cases.gd` and `tools/verify_ph_rest.ps1` supply the
  selectable verification. `ph29-parse-2246` under the same .runs parent
  contains isolated Godot check-only logs, including the updated actor
  fixture. The supplied handoff was left unchanged.
- Updated PH-29, IMP-039, ordinary activity, rest, sheet and progression
  contracts and this execution record. No backlog or milestone status changed.

The [cleanup procedure](../RUN_ARTIFACT_CLEANUP.md) used precisely these
23 launcher roots and the parse root. After owned child exits, no active
Godot processes and containment/reparse checks, removed 27 D3D12 shader
cache files (3,497,940 logical bytes). Verified 432 preserved files
(10,259,775 logical bytes) by SHA-256, excluding the two small audit files
`cleanup-plan.json` and `cleanup-result.json` under the parse root. This
includes logs, failures, reports, settings, reviewed images, unique mod inputs
and native generations. No copied projects or exports. Historical roots
and global allocated storage were outside the check.

## Remaining gates

User playtest acceptance remains open. The full IMP-039 dependencies and
joint checks remain separately gated, including the wider TIME, QUEST,
MAGIC and timed-effect composition (IMP-014/033/058), full SAVE integration
(IMP-023), broader threat/encounter joins (IMP-049), travel (IMP-059/040)
and actual ECON training, lodging and valid/invalid bed entitlement
(IMP-060/046). The authored PH player does not certify a playable
creator-to-entry grant pipeline. The ITEM/MAGIC artifact-use transaction
and its distinct reward type remain pending. No claim of PH-25, full PH-16,
M4 or project readiness. Comprehensive checks, broad regression, platform
and stress sweeps, and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**.
