# PH-19 · Follow-up to the first Point 7 review

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
When asked to carry out this handoff, **implement points 1–5 below in order**.
These are the follow-ups to the torch and fire audio review. The original
profiling tools 6A–6G already shipped. Leave the next Sol trial to the user.

## Starting point and scope

- Follow [AGENTS.md](../../../AGENTS.md), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [Performance engineering](../PERFORMANCE_ENGINEERING.md). Use
  [review-performance](../../../.agents/skills/review-performance/SKILL.md)
  for the cost investigation. Inspect Git status, later changes and evidence
  first. Preserve user work. Resume at the first unfinished point and continue
  through point 5 without routine approval pauses.
- Sol's PH-19 change was `d9df240..304a8aa`. Read [IMP-024](../tasks/IMP-024.md),
  [IMP-035](../tasks/IMP-035.md), the [fixed scenery contract](../M2_LOCAL_PRESENTATION_CONTRACT.md#fixed-dungeon-scenery-loops)
  and [delivery evidence](../evidence/PH-19-SCENERY-AUDIO-2026-12-13.md).
  For publication and verification see [IMP-005](../tasks/IMP-005.md),
  [IMP-003](../tasks/IMP-003.md) and [tooling evidence](../evidence/PERFORMANCE-TOOLING-2026-12-12.md).
  Follow [AV-009](../../design/systems/AV/AV-009.md), [AV-010](../../design/systems/AV/AV-010.md),
  [DATA-003](../../design/systems/DATA/DATA-003.md), [DEV-014](../../design/systems/DEV/DEV-014.md)
  and applicable [GAD-03/04/10/11/12 decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- Keep one compact follow-up ledger under `design_docs/development/evidence/`.
  Record each point's changes, focused checks, measurements, identities,
  reuse limits, outstanding issues and next step. Link from affected task
  notes and update changed contracts. Keep the original trial evidence intact.
  Paths below start at `main_project/` unless stated otherwise.

## 1. Repair two PH-19 defects and keep both reproducers

**Cancellation.** Inspect `scripts/av/dungeon_scenery_audio.gd` (`_process`,
`activate`, `retire`), `scripts/loc/dungeon_assembly.gd` (`_view`,
`activation_scope`), `scripts/session/session_lifecycle.gd` and
`scripts/av/local_audio.gd`. During a pending operation, CORE can temporarily
withhold access to a still-live layout. The scheduler clears its index and
disables itself before checking the simulation hold.

The reviewer's prior `tests/.checks/ph19-point7-304a8aa-20261213-0128/`
contains `diagnostic.gd` and `review.json` with two failed assertions out of
24. Reproduce through ordinary Explore Privateer's Hold beside the opening
fire. Pause, select Return to Title, wait through at least one 100 ms sampling
interval (the reviewer waited 0.32 s), choose Keep Playing and resume.
The previous session resumed with 45 occupied cells reduced to zero.

- Add maintained coverage in `tests/ph_scenery_audio_cases.gd`. Check the
  confirmation actually opened, audio paused and the same session, index
  and voice resumed audibly without restart or duplicate buses. Exercise
  confirmed retirement separately. No stale playback after true replacement.
- Use authoritative lifetime signals and preserve operation gates. Keep the
  index and failed-clip diagnostics scoped to the activation, voices and
  buses to current playback. Preserve foreground priority, normal range
  exit, mute, pause and gameplay hearing. Restore derives presentation
  from current LOC and listener state. No audio cursor or index in SAVE.

**Invalid mod references.** Reproduce the suspected attribution error before
changing `scripts/data/local_audio_policy.gd`. In a disposable configuration,
patch a stock selector with a missing exact export in package A, then change
only its valid profile in B. Verify that DATA identifies A and offers A
for explicit omission. Reverse the roles of sound and profile in a second
case. Use field provenance in `scripts/data/definition_registry.gd` and the
example in `scripts/data/media_replacements.gd`. Distinguish
an invalid reference from a bad target definition. Preserve atomic
publication, non-omittable shipped inputs and override order. Reject the
broken candidate, then prove a valid rebuild preserves the unrelated
patch. Keep optional missing classic clips and explicit
silence distinct from invalid required exports.

## 2. Repair and explain the stock launch check

Inspect `tests/launch_audit.gd` and `tools/profile_launch.ps1`. The retained
rendered fresh/saved pair at `tests/.runs/launch-audit-rendered-9814bf28cc1e481aa679be76cf38cb38/`
recorded **68 domains, 84 resources and 39,630 records**. PH-19 adds
`av.local-audio:dungeon-scenery` with eight selectors and one profile under
`av.local-audio:profiles`. **68 / 85 / 39,639** is the prediction for
`304a8aa`. Confirm the actual composition and explain any later changes.

- Keep one reviewed expectation shared by the launch check and a short
  selectable stock check. Show expected versus observed totals and identify
  changed domains/resources and record deltas. Keep enough independent
  reference data to explain changes. Document how to update it deliberately.
  Never auto-accept observed counts, weaken assertions or copy the whole
  catalog into normal startup.
- Prove a deliberate discrepancy fails with a useful explanation and blocks
  successful report publication. Verify fresh and saved launches with their
  actual cache checks and completed reports. Preserve strict
  [offline comparisons](../../../main_project/tools/compare_performance.ps1).
  The earlier pair has different content and useful outcomes. It cannot
  establish a matched timing delta against PH-19.

## 3. Refine three skills and the performance guide

Keep [AGENTS.md](../../../AGENTS.md), the three cost levels, evaluation
rubric and unrelated skills unchanged. Use the skill-creator workflow.
Prefer short replacements or examples to new checklists.

- [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  should distinguish selection from preparation, first use, active work
  and release. Check affected fixture assumptions when shared providers or
  content change. Distinguish suspension, cancellation, replacement and
  retirement where applicable.
- [review-performance](../../../.agents/skills/review-performance/SKILL.md)
  should consider whether a supported outlier such as one large range can
  defeat an optimization's assumptions.
- [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
  should check diagnostic and recovery attribution after unrelated later
  field patches.
- In [the guide](../PERFORMANCE_ENGINEERING.md#local-profiling) illustrate
  matched optimizations, new work with inactive/active controls, changed
  content with declared differences, single-variable growth, and cold
  versus warm use. Keep `-Growth` specific to population changes on the
  same code. Keep routine edits light. Add verified command examples as
  the new checks become available.

As in 6G, synchronize the three matching project and
`%USERPROFILE%\.codex\skills\<name>\SKILL.md` copies. They matched at
handoff. Recheck before writing, preserve divergent edits, respect host
permissions and validate structure, links and intended parity. Use static
checks for this step. If a shared copy is blocked, record the exact gap
and continue independent work.

## 4. Expose publication costs using the existing measurements

Build on point 2 and `scripts/data/definition_registry.gd` (`_references`,
`reference_projection`, `timings.validators`). Give a developer one
focused way to inspect a real composition. Reuse current launch/setup
reports where possible. Prefer offline formatting of retained results.

- Show per-validator projection, validation and release times in µs,
  relevant workload identity, and useful counts of resources or records
  supplied. Distinguish measured accesses, declared targets and unavailable
  counts. Supplying a record does not prove the validator read it. Keep counting
  opt-in and bounded, outside measured work where feasible.
- Verify the summary against raw observations and a known small case.
  Handle missing or failed results explicitly. Check the complete stock
  composition, behavior with diagnostics off and observer overhead. Preserve
  detached reads, provenance, candidate freshness, atomic publication and
  content locking. Keep diagnostics out of SAVE and avoid private data.
  Document the actual command, output and limitations. Defer a general
  audio profiler.

## 5. Measure PH-19 and optimize only demonstrated costs

Use point 4 and the corrected point 1 implementation. Capture the baseline
**before** any optimization. Keep the stock 60 Hz physics setting, actual
listener, fixture mix and foreground behavior. Use the smallest controlled
comparison that answers each question.

1. **Selection and playback.** Hold the scene and listener path fixed.
   Compare stock 5 m ranges with a supported mixed case where one emitter
   has a much larger range. Use a distinct profile so other ranges stay
   fixed. The previous geometry calculation found 1 visited / 1 eligible
   at 5 m versus 52 / 39 with uniform 50 m ranges at the opening. That
   establishes neither mixed-range behavior nor playback time. Check visits,
   eligible count, selected identities/order, selection cost and active
   playback separately. Preserve four scenery voices within 16 total,
   foreground reclaim and stable ties.
2. **First use.** Separate activation/index construction, cold clip decode
   and conversion, player/filter bus creation, steady updates and release.
   Compare a warm return with the same audible result. Check optional
   muffling work where material. Avoid inferring frame gains from a helper.
3. **Publication.** The prior stock diagnostic had zero `media.assets`
   resources. With realistic disposable mod media, hold referenced exports
   fixed and increase unrelated exports. Measure the local audio validator's
   full projection and the caller. If justified, compare `selected_values`
   with full inputs, preserving missing/wrong-type failures and point 1
   provenance. Check `tests/catalog_projection_cases.gd` and the setup
   launcher's assertion counts if a new adapter opts in.

Compare alternatives before a structural change. Consider bounded selection
or separate range groups only if measured costs justify them. Repeat affected
cases after changes with equivalent useful outcomes, record tradeoffs and
retain a focused regression guard. Keeping the current design is a valid
outcome with evidence. No new mod limits or unrelated gameplay changes.

## Verification and delivery

Existing PowerShell 7 entry points from the repository root, selected by
affected behavior. Add smaller stages where useful and check setup first.

```powershell
& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode rendered -Stage stock
& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage mod
& ./main_project/tools/verify_ph_scenery_audio.ps1 -Mode headless -Stage restore
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance
& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage projections
```

Use disposable storage and separate headless/rendered evidence. Verify
actual cancellation and rendered playback. Reuse the [prior runs](../evidence/PH-19-SCENERY-AUDIO-2026-12-13.md#focused-verification)
after checking dependencies. Repeat the separate-process restore case if
activation or reconstruction changes can affect it. Stop dependent checks
on setup failure. Batch compatible fixes and keep measurements uncontended.
Preserve compact reports and follow [cleanup rules](../RUN_ARTIFACT_CLEANUP.md)
only for exact task-owned inactive outputs. Leave prior evidence untouched.

Report each point's result, changed files, commands, before/after evidence,
unmeasured risks and remaining gates. Leave work uncommitted for GitHub
Desktop. Human sound and mix review, wider PH-19, parent and milestone gates
remain open. Comprehensive checks, broad sweeps and Windows exports remain
deferred awaiting explicit user instruction and authorization.
