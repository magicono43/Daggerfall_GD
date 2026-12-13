# PH-18 · Follow-up to the second Point 7 review

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
When the user assigns this handoff, **carry out points 1–5 below in order**.
Repair verification and mod support first. Build the small rendering
measurement tool before deciding whether lighting changes are warranted.
Finish by improving the workflow using what you learned. Leave the third
Sol trial to the user.

## Start here

- Follow [AGENTS.md](../../../AGENTS.md), including EST timing, Git and
  verification limits. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md),
  [review-performance](../../../.agents/skills/review-performance/SKILL.md)
  and [Performance engineering](../PERFORMANCE_ENGINEERING.md). Preserve
  user work. Check status, later commits and delivery notes before editing.
  Resume at the first unfinished point. Continue without routine approval
  pauses. If a real blocker arises, isolate it and continue independent work.
- Sol's lighting change was `51c0abd..1741232`. Read the [delivery ledger](../evidence/PH-18-DUNGEON-LIGHTING-2026-12-13.md)
  and [lighting contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md).
  The review is `design_docs/development/evidence/PH-18-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md`.
  It was local and untracked at handoff. Preserve it if present. The findings
  and entry points below let you proceed without that file or the chat.
- Read the relevant sections of [IMP-003](../tasks/IMP-003.md),
  [IMP-005](../tasks/IMP-005.md), [IMP-024](../tasks/IMP-024.md) and
  [IMP-035](../tasks/IMP-035.md). Follow [DEV-014](../../design/systems/DEV/DEV-014.md),
  [DATA-003](../../design/systems/DATA/DATA-003.md),
  [AV-004](../../design/systems/AV/AV-004.md) and applicable
  [GAD-03/04/10/11/12 decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
  Use the [PH-19 follow-up](../evidence/PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md)
  for the stock diagnostics and recovery examples.
- Keep one compact ledger in `design_docs/development/evidence/`. Record
  each point's baseline, decisions, targeted results, run paths, relevant
  identities, reuse limits and next action. Link it from affected task notes.
  Update changed contracts without rewriting trial history. Source paths
  below are relative to `main_project/`. PowerShell 7 examples run from
  the repository root.

## 1. Restore MAGIC and stock verification

**MAGIC.** In `scripts/session/m2_entry_provider.gd`, lighting preparation
now takes `(policy, layout, scope)` and returns a result dictionary. Four
fixtures under `tests/` still override and call the old one-argument method
returning void. Check `magic_casting_cases.gd`, `magic_health_cases.gd`,
`magic_defense_cases.gd` and `magic_conditions_cases.gd`, their derived
fixtures and direct callers. The reviewer reproduced a casting parse error.
No spell gameplay failure was established.

Start with Godot `--headless --path main_project --check-only --script res://tests/magic_casting_cases.gd`
in a disposable environment. Parse-check the four and affected inheritance
entry points after repair. Preserve fixture service registration order,
forward all inputs and propagate failure before installing services. If a
narrower existing setup hook fits, use it. Exercise successful setup and a
rejected preparation. Select the smallest real consumer check that covers
the repaired path. Existing headless options include
`verify_magic_casting.ps1 -Stage logic` and `-Stage basic` on
`verify_magic_health.ps1`, `verify_magic_defenses.ps1` and
`verify_magic_conditions.ps1` in `tools/`. Keep MAGIC mechanics unchanged.

**Stock.** Inspect `tests/stock_composition.gd`, `tests/launch_audit.gd`
and `tools/profile_launch.ps1`. The reviewer's
`tests/.runs/launch-audit-headless-53414c0db59a4a699acdbed0dcd50804/stock-result.json`
reported 69 domains, 86 resources and 39,640 records against 68 / 85 /
39,639. Reconcile the new `av.dungeon-lighting:profiles` resource and its
one record against the shipped content. Explain later differences. Update
the independent expected inventory only for intentional changes. Keep
unexpected drift fatal and diagnostics specific.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock -CountInputs
# Set $run to the directory printed above.
& ./main_project/tools/show_publication.ps1 "$run/stock-result.json"
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance
```

Check the scenario validator's supplied inputs and both fresh and saved
cache outcomes. Retain the completed pair as separate baselines. Do not
compare fresh with saved or bypass content and workload identity checks.
If later edits change publication inputs, state which evidence remains valid.

## 2. Fix unreachable lighting selectors and verify recovery

Align `scripts/data/dungeon_lighting.gd` with `layout_inputs.gd` and
`layout_formats.gd`. Lighting accepts archives through 999 while the
supported texture encoding uses nine archive bits and seven record bits.
Check 0 and 511 accepted, 512 and 999 rejected, 127 versus 128 for records,
negative values and mismatched selector IDs. Preserve valid selectors for
other dungeons. Keep the existing inline profile and top-level patch rules.

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
for this boundary. Extend `tests/ph_lighting_cases.gd` or a smaller DATA
stage. Follow `tests/scenery_reference_cases.gd` for two real disposable
packages. Verify an invalid contribution and a missing scenario profile
reference identify the responsible source despite a later unrelated patch.
Check explicit omission, clean rebuild, preservation of the valid change,
loose precedence and actual AV consumption. Preserve atomic publication,
candidate tickets and content locking. A failed selected profile must not silently
fall back to inspection lighting.

## 3. Provide a reusable, focused rendering measurement

Adapt `tests/ph_gpu_probe.gd`, `tests/ph_rat_frame_cases.gd` and
`tests/world_render_probe.gd`. Expose the smallest useful opt-in rendered
stage through `tools/verify_ph_lighting.ps1` with a reusable sampler.
Avoid coupling it to the Imp journey, shader experiments or a second
general profiling framework. Reuse existing reporting where compatible.

- Hold a known camera in an ordinary prepared PH view. Pin the world
  viewport, renderer, resolution, settings, camera, content and scene.
  Warm up, record distinct completed frames and account for delayed GPU
  results. Separate world GPU time, render CPU time, draw intervals and
  shadow submissions. Count active lights independently of hidden pool
  nodes. Include units, counts, typical and slow samples, and a rendered
  witness that the intended lighting reached the view.
- Start with viewport measurements. Optional pass timestamps may require
  the visual profiler. Diagnose unavailable, stale or incomplete samples
  explicitly. Never treat missing data as zero, estimate GPU time by
  subtraction or present a held view as ordinary FPS.
- Smoke-test valid and unavailable paths. Check disabled behavior and
  measurement overhead. Bound collection, release temporary holds, restore
  view settings and retire observers even on failure. Keep diagnostic
  state out of normal gameplay and SAVE. Document a reproducible command
  and output location. If direct GPU data is unavailable, report the
  precise limitation and continue independent CPU and rendered checks.

## 4. Measure PH-18, then address demonstrated problems

Treat the affected path as Architectural. Compare the current grid and
pool with at least one plausible alternative under the same assumptions
before structural edits. Capture the corrected baseline first. Retain the
design when evidence favors it. Keep 60 Hz physics and the current
presentation/gameplay boundary.

The [original combat comparison](../evidence/PH-18-DUNGEON-LIGHTING-2026-12-13.md#focused-verification)
matched gameplay and RNG across 256 ticks. The reviewer's reconstruction
predicted no pool replacements on that short path. It cannot answer GPU
or transition questions. Use a few focused observations, varying one
factor at a time. Avoid a cross-product of modes, scenes and settings.

1. **Rendering.** At the same warmed, visibly lit pose compare ambient
   alone, stock (eight slots, no shadows) and an eligible shadowed case.
   Hold other lights and geometry constant. Check one and two shadows
   where the distinction matters. Confirm actual shadow work and compare
   the point 3 observations.
2. **Motion and visual stability.** Walk across a real room or floor
   boundary which actually replaces lights. Observe selected IDs, pool
   replacements, shadow ownership changes, camera motion and frame spikes.
   Capture before/after views around a transition. Look for abrupt light
   loss, shadow flicker and spill through walls. Ranking changes alone
   cannot demonstrate a visible defect.
3. **Growth.** In `scripts/av/dungeon_lighting.gd`, measure one-time
   `prepare` and fixture association separately from `update_anchor`.
   Stock has 71 source lights plus seven fixture-only emitters. Compare
   22 m with 40 m view distance at fixed budget and path. Count visits,
   eligible candidates, admissions and replacements. Check stationary
   behavior, then movement past the 0.75 m threshold. Use one controlled
   increase in local density or distant placements to distinguish local
   work from total layout growth. Label controlled cases. Range changes
   do not qualify for the offline comparator's `-Growth` switch.

Correct reproducible problems in scope. Weigh shadow retention, smoother
handoffs or cheaper selection against cost, stability and complexity.
Repeat the affected comparison with equivalent useful outcomes. Add small
maintained checks for escaped defects. Preserve stable IDs, mod behavior,
legacy M2 presentation, magical lights, PH-19 audio and unchanged gameplay
visibility. LOC owns placement, MOVE the committed eye and AV the rig.
Keep the index and pool for the activation, preserve them through cancelled
operations and release on retirement. On load derive lights before reveal
from restored pose, layout and current DATA. Never persist pool slots.
If selection or restore changes, check the restored active set against a
fresh calculation at the saved eye.

## 5. Improve guidance and catch recurring omissions

Use the lessons and working commands from points 1–4. Keep additions short.

- In [AGENTS.md](../../../AGENTS.md), make the short stock check explicit
  when shipped DATA domains, resources or record counts change. Require
  reconciling differences. Preserve normal cadence for unrelated changes.
- In `implement-increment`, check callers, overrides and inherited fixtures
  when a signature changes. Parse-check affected entry points early.
  For architectural changes, make the alternatives and growth case visible
  in existing task evidence.
- In [the guide](../PERFORMANCE_ENGINEERING.md) and `review-performance`,
  explain rendering measurements, workload coverage and the distinction
  between candidates, selected work, replacements and downstream cost.
  Give a verified example using point 3.
- Prefer a small selectable compatibility check using existing launchers
  where it would catch the demonstrated mistakes. Prove it detects a
  controlled mismatch and passes on corrected inputs. Avoid new global
  hooks, mandatory broad scans or automatic updates to expectations.

Use the skill-creator workflow. The two affected project and
`%USERPROFILE%\.codex\skills\<name>\SKILL.md` copies matched at handoff.
Recheck, synchronize matching copies, preserve divergent edits and respect
host permissions. Validate skill structure, intended parity, changed links
and command examples. Keep the other skills, three cost levels and Point 7
rubric intact. Guidance-only changes get static checks.

## Verification and delivery

Start small, stop dependent assertions on setup failure and run timings
uncontended. Select directly affected cases from these existing entry
points. Record new selectors separately.

```powershell
& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage invalid
& ./main_project/tools/verify_ph_lighting.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage stock
& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage survey
& ./main_project/tools/verify_ph_lighting.ps1 -Mode rendered -Stage restore
```

Keep independent headless, rendered and applicable fresh-process restore
evidence. Reuse valid earlier observations after checking dependencies.
Report results, changed files, exact commands, measurement limits, human
visual review needs and remaining gates by point. Use disposable storage
and follow [cleanup rules](../RUN_ARTIFACT_CLEANUP.md) only for your
own inactive outputs. Leave changes uncommitted for GitHub Desktop.

No wider environment, carried lights, weather, stealth redesign or new Sol
trial. Human acceptance and parent, SAVE and milestone gates remain open.
Comprehensive checks, broad performance or platform sweeps and Windows
exports remain deferred awaiting explicit user instruction and authorization.
