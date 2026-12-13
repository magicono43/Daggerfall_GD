# PH-18 — Independent Point 7 evaluation

**Verdict — Sol partly followed the revised performance workflow.** The lighting implementation is a promising foundation, but I found two reproducible verification regressions, a mod-validation defect and significant gaps in the performance assessment.

I recommend retaining the architecture and correcting the identified problems before building additional environmental features on it.

| Assessment | Conclusion |
|---|---|
| Implementation | PH-18 — Authored dungeon lighting in Privateer's Hold |
| Comparison | `51c0abd` → `1741232` |
| Appropriate classification | **Architectural** |
| Workflow adherence | **Partial** |
| Implementation quality | Good foundation with specific repairs needed |
| Stock performance | Encouraging, incompletely characterized |
| Modded scaling | Insufficiently verified |
| Confidence | High for identified defects and source analysis, moderate for performance predictions |

The repository was clean at the beginning and end of the original review. The delivery is a direct descendant of the specified baseline. This document preserves the assessment of that revision. Later repairs should be evaluated separately.

## Review context and evidence

This was the second practical trial of the performance engineering workflow, following PH-19 positional torch and fire audio. The user reported that Sol received the normal project guidance without additional performance coaching.

Sol's assignment covered source-backed, atmospheric dungeon lighting, usable visibility, magical light compatibility, native save/load, moddability and reuse in future dungeons. Sol had discretion to refactor the existing inspection lighting. Player-carried torches, fuel, exteriors, weather, underwater rendering, stealth changes and unrelated renderer redesigns were excluded.

- [Point 7 reviewer assignment](../handoffs/PERFORMANCE-WORKFLOW-EVALUATION-PROMPT.md)
- [PH-18 implementation evidence and DFU trace](PH-18-DUNGEON-LIGHTING-2026-12-13.md)
- [Dungeon lighting runtime and authoring contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md)
- [PH task scope](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), [IMP-024](../tasks/IMP-024.md), [IMP-035](../tasks/IMP-035.md) and [AV-004](../../design/systems/AV/AV-004.md)
- [Original PH-19 trial](PH-19-SCENERY-AUDIO-2026-12-13.md) and [workflow follow-up](PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md)
- [Performance engineering guide](../PERFORMANCE_ENGINEERING.md) and [profiling tool evidence](PERFORMANCE-TOOLING-2026-12-12.md)

Links into `main_project/tests/.runs/` and `main_project/tests/.checks/` refer to retained local evidence. These ignored artifacts may be unavailable in another checkout. Source links point to the working tree. Use `git diff 51c0abd 1741232` to inspect the original changes if the checkout has advanced.

## 1. Assessment of Sol's workflow

I evaluated the implementation against the guidance available at `51c0abd`, including the improvements introduced after PH-19.

| Check | Rating | Evidence and assessment |
|---|---|---|
| Scope and planning | **Partial** | The [delivery evidence](PH-18-DUNGEON-LIGHTING-2026-12-13.md#ownership-and-cost-model) identifies entry, movement, idle behavior and resource ownership. Growth and peak rendering workloads receive insufficient attention. |
| Design | **Partial** | Sol investigated DFU and made sensible decisions about pooling, shadows and animation. I found no documented comparison of viable architectures under equivalent workloads. |
| Implementation | **Partial** | [The lighting rig](../../../main_project/scripts/av/dungeon_lighting.gd) avoids polling, repeated definition queries and repeated node creation. Candidate sorting and shadow reassignment remain insufficiently examined. |
| Tool choice | **Partial** | The rendered combat profiler and behavioral trace were appropriate. The delivery lacks results from the stock composition check, publication diagnostics and existing GPU instrumentation. |
| Baseline and comparison | **Partial** | A genuine pre-change control exists. I independently verified its source identity and matched comparison. The course provides limited coverage of the new lighting workload. |
| After implementation | **Partial** | Sol measured the whole-layout anchor sweep and observed preparation and entry. The evidence lacks isolated preparation, GPU, movement peak and supported growth measurements. |
| Behavior and modding | **Partial** | Strong evidence for stock lighting, MAGIC, audio and native restoration. An unsupported selector range and incomplete package/recovery evidence remain. |
| Verification discipline | **Partial** | Focused stages, real providers, separate restore processes and appropriate restraint. Existing MAGIC fixtures and the stock profiling fixture were broken by the delivery. |
| Delivery | **Met** | Clear source provenance, retained results, limitations, manual review suggestions and deferred gates. The report appropriately avoids claiming a statistically meaningful speedup. |

The original assignment was reasonable for an uncoached trial. It supplied sufficient scope and engineering discretion. A handoff prepared through the [dedicated handoff skill](../../../.agents/skills/prepare-increment-handoff/SKILL.md) would normally include additional performance guidance, but intentionally withholding that coaching was appropriate for this evaluation.

I do not have Sol's working transcript. The timing of its design deliberations, which skills it consulted and whether unreported measurements were attempted remain unknown.

## 2. Was this Architectural work?

**Yes.** Sol replaced a camera-mounted light and simple ambient environment with a system that introduces a new DATA domain and scenario validation dependency, a LOC projection over committed dungeon geometry, a movement-driven update signal, spatial indexing, candidate ranking and a renderer pool with its own lifetime.

The actual operation crosses DATA, LOC, MOVE, session coordination and AV. [Fresh entry and native presentation](../../../main_project/scripts/session/m2_entry_provider.gd#L214) read the profile and [activated LOC sources](../../../main_project/scripts/loc/dungeon_assembly.gd#L832). [Session movement and placement callbacks](../../../main_project/scripts/session/session_shell.gd#L987) update the [committed eye](../../../main_project/scripts/input/view_cursor.gd#L64), which drives the rig's selection.

| Operation | Frequency | Cost multiplier |
|---|---|---|
| Profile publication | Content preparation | Definitions and references |
| Fixture association | Dungeon activation | Eligible fixtures × lights per placement |
| Spatial indexing | Dungeon activation | Total emitters |
| Selection | At least 0.75 m displacement from the last sampled position | Nearby records and eligible candidates |
| Rendering | Every rendered frame | Visible geometry, overlapping lights and shadows |
| Retirement | Session replacement or exit | Owned nodes and retained index |

The implementation received treatment closer to **Targeted** work. The missing architectural comparison and representative growth experiment are the clearest workflow omissions.

## 3. Independent findings, ordered by priority

### P1 — Existing MAGIC verification fixtures are broken

**Confirmed by reviewer execution.**

Sol changed `_prepare_lighting()` in [m2_entry_provider.gd](../../../main_project/scripts/session/m2_entry_provider.gd#L214) from a one-argument method returning `void` to a three-argument method returning `Dictionary`.

Four existing overrides retain the old signature.

- [magic_casting_cases.gd, line 69](../../../main_project/tests/magic_casting_cases.gd#L69)
- [magic_health_cases.gd, line 14](../../../main_project/tests/magic_health_cases.gd#L14)
- [magic_conditions_cases.gd, line 16](../../../main_project/tests/magic_conditions_cases.gd#L16)
- [magic_defense_cases.gd, line 48](../../../main_project/tests/magic_defense_cases.gd#L48)

I ran a focused Godot 4.7.2 `--check-only` against the casting fixture with the following arguments.

```text
--headless --path main_project --check-only --script res://tests/magic_casting_cases.gd
```

Godot exited with code 1, reporting an incompatible parent signature at line 69 and insufficient arguments at line 70. Numerous other MAGIC fixtures inherit these classes. I directly reproduced the casting failure and identified the other incompatible overrides by source inspection.

This establishes a loss of verification coverage. It does not demonstrate a gameplay spell regression.

**Recommendation.** Update the four overrides and propagate preparation failures correctly. Consider moving their unrelated laboratory-service registration to a dedicated fixture hook. Using lighting preparation to install combat and character services was already a fragile arrangement.

### P1 — The revised startup profiling workflow is broken again

**Confirmed by reviewer execution.**

I ran the short diagnostic introduced following PH-19.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock -CountInputs
```

It failed.

| Stock composition | Expected | Actual |
|---|---:|---:|
| Domains | 68 | 69 |
| Resources | 85 | 86 |
| Records | 39,639 | 39,640 |

The differences are exactly the new `av.dungeon-lighting` domain and its single profile.

The catalog successfully prepared. Nine of eleven assertions passed. Both failures concern the outdated expectation in [stock_composition.gd](../../../main_project/tests/stock_composition.gd).

[Reviewer diagnostic report](../../../main_project/tests/.runs/launch-audit-headless-53414c0db59a4a699acdbed0dcd50804/stock-result.json)

The [fresh and saved launch profiling routes](../../../main_project/tests/launch_audit.gd#L285) use the same guard and would stop before completing their normal measurements.

**Recommendation.** Review and update the exact composition expectation, repeat the short check and establish the revised workload identity for subsequent launch comparisons.

This is particularly consequential because the first trial exposed essentially the same omission.

### P2 — GPU cost remains unresolved

Sol measured rendered frame intervals, which are useful. There is no direct GPU timing evidence in the PH-18 delivery.

The repository already contains relevant instrumentation.

- [ph_gpu_probe.gd](../../../main_project/tests/ph_gpu_probe.gd) collects rendering-device pass timestamps.
- [ph_rat_frame_cases.gd](../../../main_project/tests/ph_rat_frame_cases.gd) collects viewport CPU and GPU measurements.
- [world_render_probe.gd](../../../main_project/tests/world_render_probe.gd) collects rendering and shadow statistics.

The existing held GPU probe includes unrelated shader experiments, so running its entire course would have been excessive. Its measurement approach was directly applicable. The existing inventory helper counts light nodes, so a lighting-specific check should also distinguish visible active lights from hidden pool slots.

**Recommendation.** Add a focused held-camera comparison using the existing lighting fixture. Compare ambient-only, stock lighting and supported shadowed lighting with identical geometry, camera, resolution and warmed rendering state. Record world-viewport GPU time, renderer CPU time and shadow submissions separately.

### P2 — Scaling and visual stability need focused qualification

**Source inspection and independent offline reconstruction.**

I decoded the five relevant pinned RDB blocks using their published mappings, verified their hashes and independently reproduced Sol's inventory.

| Workload | Reviewer reconstruction |
|---|---:|
| LOC bindings | 622 |
| Flat records | 186 |
| Eligible fixture placements | 100 |
| Original lights | 71 |
| Additional lights | 7 |
| Fixture-to-light distance comparisons during preparation | 2,808 |

I then reproduced the selection algorithm over the 78 source positions, varying only the supported view distance.

| Selection workload | Stock 22 m | Modded 40 m |
|---|---:|---:|
| Median emitters visited | 27.5 | 66 |
| Maximum visited | 50 | 67 |
| Median eligible candidates | 7 | 31 |
| Maximum eligible candidates | 19 | 52 |
| Positions exceeding eight candidates | 33/78 | 66/78 |

These are reconstructed work counts, not engine timings. The anchor positions are diagnostic samples and do not establish how often a player encounters each density.

For reproduction, use the five [PH placements](../../../main_project/content/scenarios/ph_geometry_layout.json), [layout mappings](../../../main_project/content/layouts/profile.json), [RDB decoding rules](../../../main_project/scripts/data/layout_formats.gd#L149), [coordinate conversion](../../../main_project/scripts/data/layout_geometry_frame.gd) and [shipped lighting profile](../../../main_project/content/av/dungeon_lighting.json). For each source anchor, count all emitters in the 27 adjacent and central cells. Then count those strictly inside the view radius. The cell side equals that radius. Hold the eight-light budget and all other settings fixed.

The pool successfully limits renderer nodes. It does not bound the number of candidates visited, temporary dictionaries allocated or candidates sorted.

The approach should scale reasonably when additional dungeon blocks are distant. Dense layouts, stacked rooms and larger view distances deserve specific attention.

I identified two potential visual problems in [update_anchor()](../../../main_project/scripts/av/dungeon_lighting.gd#L99).

- Pool replacement can immediately hide a light that is still inside its full-intensity distance. The renderer's outer-distance fade does not address every budget-driven replacement.
- The retention margin protects membership in the active pool. It provides no equivalent stability for which active light receives a shadow.

In an offline replay of the retained combat positions with one shadow enabled, the highest-ranked light changed ten times despite stable pool membership. Stock shadows are disabled. This is a credible source of shadow popping and repeated shadow work in a supported modded configuration. Actual visible instability remains unverified.

**Recommendation.** Measure concentrated and widely distributed sources, movement across selection boundaries, and one- and two-shadow configurations. Introduce shadow-specific retention or transition handling if the rendered observation warrants it.

### P2 — Lighting accepts unreachable mod selectors

**Confirmed by source inspection.**

[Lighting validation](../../../main_project/scripts/data/dungeon_lighting.gd#L56) accepts texture archive numbers through 999.

[Authored layout validation](../../../main_project/scripts/data/layout_inputs.gd#L203) accepts only 0–511. The [classic decoder](../../../main_project/scripts/data/layout_formats.gd#L22) likewise derives a nine-bit archive number from a 16-bit texture value.

Consequently, lighting selectors for archives 512–999 can pass validation but cannot match any currently supported classic-texture placement.

**Recommendation.** Align the validator with the actual LOC selector domain. Add boundary checks and a two-package recovery check that verifies attribution and preservation of unrelated valid changes.

## 4. What the performance evidence actually establishes

I independently reran the offline comparator on Sol's retained [baseline](../../../main_project/tests/.runs/ph-population-rendered-f78a98a8c82643a3980d68d9396319cb/performance-combat-profile.json) and [candidate](../../../main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0/performance-combat-profile.json).

```powershell
$before = 'main_project/tests/.runs/ph-population-rendered-f78a98a8c82643a3980d68d9396319cb'
$after = 'main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0'
& ./main_project/tools/compare_performance.ps1 -Baseline "$before/performance-combat-profile.json" -Candidate "$after/performance-combat-profile.json"
```

The result was **MATCHED**. I also verified the [trace comparison](../../../main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0/trace-comparison.json), trace hashes, relevant source identities, engine, capture settings and five combat contacts.

Both runs used Godot 4.7.2, D3D12 Forward+, Intel UHD Graphics 630, 1152 × 648, 60 Hz physics, a 60 FPS cap, VSync enabled, post-draw pacing and 42 population entries. The fixed course used zero additional warmup after setup.

| Measurement | Before | After |
|---|---:|---:|
| Draw interval median, 255 samples | 25.164 ms | 25.307 ms |
| Draw interval p95 | 61.414 ms | 60.651 ms |
| Draw interval maximum | 93.820 ms | 68.838 ms |
| Host update median, 256 samples | 9.806 ms | 9.884 ms |
| Host update p95 | 46.822 ms | 45.861 ms |
| Full-composition preparation, one observation | 13.674 s | 13.313 s |
| Covered entry, one observation | 5.083 s | 4.925 s |
| Direct GPU time | Unmeasured | Unmeasured |

The host measurements are elapsed CPU-side observations. They do not measure processor utilization or GPU execution. Draw intervals include fixture work and waiting. The timers overlap and should not be added together.

The [4.352 ms headless anchor sweep](../../../main_project/tests/.checks/ph-lighting-headless-stock-7c940804549543d9ac11a58d8040e46b/stock-result.json) is also legitimate evidence. It covers a sequence of selection and node updates, including fixture work. It excludes initial preparation and GPU rendering.

### An important limitation of the combat course

The [retained combat trace](../../../main_project/tests/.runs/ph-population-rendered-a23002ce59f24a75ac225130a3be72d0/combat-behavior-trace.json) covers approximately 30 metres of cumulative travel within a horizontal area of only **2.14 × 2.82 metres**.

Using the standing-eye offset of 0.70 m above the recorded capsule center and initializing selection at the first recorded position, my offline reconstruction produced the following results.

- 31 selection samples.
- 41 visited emitters and 12 eligible candidates per sample.
- Eight continuously selected sources.
- Zero subsequent pool replacements.
- A minimum distance of approximately 4.25 metres between the eye and the nearest modeled light volume.

The reconstruction uses the player positions from the 256 ticks, the [standing capsule](../../../main_project/content/layouts/placement.json), the [eye-height policy](../../../main_project/content/move/ground.json) and the rig's 0.75 m sampling threshold and 1 m retention margin. The trace does not record the live lighting state before the first sample. These counts are model predictions, separate from Sol's measurements.

This is a useful steady-state combat comparison. It provides little evidence about walking through brightly illuminated areas, changing rooms, overlapping local illumination or pool replacement.

The [comparator's workload fingerprint](../../../main_project/tests/performance_profiles.gd#L19) covers the population fixture's effective sources and classic data. It does not independently establish identical lighting content. Here the changed lighting is intentional, and I verified it separately through the source identities.

**Conclusion.** The evidence supports comparable observed frame pacing on this particular course. It cannot establish negligible GPU overhead, general performance neutrality or improved startup latency. Sol appropriately qualified the single-pair timing result.

## 5. Gameplay, visual quality, lifecycle and modding

There is substantial positive evidence here.

| Area | Assessment |
|---|---|
| Gameplay and RNG | Both combat runs passed 823 assertions with identical gameplay/RNG traces. |
| Fixed lighting | Independently confirmed the 71 original and seven additional source inventory. |
| Magical lighting | Separate MAGIC nodes, ordinary casting and fresh-process restoration demonstrated. |
| Positional audio | All 49 [retained assertions](../../../main_project/tests/.checks/ph-scenery-audio-rendered-stock-481134b4ea0543b09c9904d9f5fc3f22/stock-result.json) passed, including cancellation and resumed playback. |
| Native SAVE | Both modes passed separate writer/reader processes with changed cosmetic settings. See the [rendered reader](../../../main_project/tests/.checks/ph-lighting-rendered-restore-27877f5e55554c81907747907f6a3812/reader-result.json) and [headless reader](../../../main_project/tests/.checks/ph-lighting-headless-restore-dfdd22f619044cf5b6c29f59e36274cf/reader-result.json). |
| Lifecycle | Cancellation preserves the current rig. Retirement frees it. No demonstrated production leak. |
| Mod publication | Correct use of selected-value references, field attribution and loose overrides. [Invalid-input checks](../../../main_project/tests/.checks/ph-lighting-headless-invalid-43b1b810d7d64888aa24b127432e1b04/invalid-result.json) cover rejection. Broader package recovery remains unverified. |

The stock, survey and invalid-input results used an earlier version of the lighting fixture. The recorded production file hashes matched the delivery. The final native writer and reader identities matched the delivered fixture as well. The [reader assertions](../../../main_project/tests/ph_lighting_cases.gd#L196) verify the saved player position, current ambient setting, shadow budget and active MAGIC light. They do not independently compare the complete fixed-light selection against a fresh calculation at the saved eye.

I inspected the actual rendered captures. The [opening fire](../../../main_project/tests/.checks/ph-lighting-rendered-stock-783347e574aa4d849ac7212337de9e14/opening-fire.png) visibly warms the surrounding rock and floor compared with the [ambient control](../../../main_project/tests/.checks/ph-lighting-rendered-stock-783347e574aa4d849ac7212337de9e14/opening-ambient-control.png).

The [upper hall](../../../main_project/tests/.checks/ph-lighting-rendered-survey-6fe5208f3810446b95cbcd279ed007df/upper-central-hall.png) establishes usable visibility in that view. Existing [enemy](../../../main_project/scripts/av/enemy_visuals.gd#L149) and [scenery](../../../main_project/scripts/av/world_billboards.gd#L172) billboards remain unshaded, which limits how fully they participate in the new atmosphere. That is an inherited presentation characteristic.

The visual direction looks worthwhile. Human review of darkness, transitions, enemy silhouettes and light spill remains appropriate.

## 6. Would a different architecture materially improve it?

| Approach | Advantages | Disadvantages |
|---|---|---|
| Current spatial grid and pooled lights | Bounded renderer resources, no idle selection, straightforward mod support | Selection pressure and potential visual transitions |
| One persistent node per emitter | Simpler selection and stable identities | More resident renderer objects and less predictable overlap |
| Room or portal-aware selection | Better rejection of lights behind walls or on other floors | Requires dependable spatial connectivity and additional lifecycle integration |
| Baked illumination | Potentially inexpensive steady rendering | Difficult compatibility with runtime-generated geometry, replacement assets and modded lights |
| Bounded best-candidate selection | Could reduce allocations and sorting under density | Additional implementation complexity with uncertain stock benefit |

**I would keep the existing grid and pool.** Its simplicity, source independence and compatibility with runtime mods fit this project.

I would investigate better selection stability before pursuing portal-based visibility, baked lighting or a different renderer architecture. The current evidence does not justify those larger investments.

## 7. Effectiveness of the revised workflow

The second trial shows meaningful improvement in some areas.

| Concern | PH-19 original trial | PH-18 trial |
|---|---|---|
| Comparable baseline | Limited | Strong matched rendered comparison |
| Real gameplay preservation | Focused audio behavior | Full combat and RNG equivalence on the tested course |
| Lifecycle handling | Cancellation defect escaped | Cancellation and restoration exercised |
| Reference attribution | Incorrect attribution escaped | Field-level attribution implemented |
| Supported outliers | Insufficient | Still insufficient |
| Shared stock fixture maintenance | Missed | Missed again |
| Cost of admitted work | Audio decoding overlooked | GPU rendering insufficiently isolated |

The new stock tooling works. My diagnostic immediately identified both exact composition changes. The publication counters also showed the scenario validator receiving 1,076 records across 22 resources, compared with 1,075 across 21 in the [prior PH-19 follow-up](../../../main_project/tests/.runs/launch-audit-headless-8c1471f36acf487b92adc1b26d417892/stock-result.json). The selected-value dependency adds one supplied record as intended. These are input counts. The failed stock expectation prevents treating the reviewer run as a passing launch profile.

The weakness is getting agents to apply that infrastructure consistently.

Two trials are insufficient to establish that the revised guidance caused these improvements or to draw model-wide conclusions.

## 8. Recommended implementation follow-up

1. **Restore MAGIC fixture compatibility** and check the affected inheritance chain.
2. **Restore stock composition verification** and establish the updated profiling workload.
3. **Measure GPU and renderer costs** under controlled lighting and shadow configurations.
4. **Qualify dense selection, shadow stability and pool transitions**, correcting demonstrated instability.
5. **Repair the selector range** and verify package mixing, omission and recovery.
6. **Measure activation and selection growth** before considering further indexing or allocation optimizations.

## 9. Recommended workflow changes

I would make small, specific revisions.

| Priority | Location | Proposed change |
|---|---|---|
| 1 | [implement-increment skill](../../../.agents/skills/implement-increment/SKILL.md) | “When changing a method signature, inspect overrides, inherited fixtures and direct callers. Parse-check affected fixture entry points before longer verification.” |
| 2 | [AGENTS.md](../../../AGENTS.md) | “When adding or removing stock DATA domains, resources or records, run the short stock composition check and reconcile every intended difference.” |
| 3 | [Performance engineering guide](../PERFORMANCE_ENGINEERING.md) | “For rendering changes, distinguish CPU-side elapsed time, GPU pass time and draw intervals. Verify that the measured route exercises the changed rendering workload.” |
| 4 | [Performance review skill](../../../.agents/skills/review-performance/SKILL.md) | “For bounded pools, check total candidates, eligible candidates, admissions, replacements and the cost of the admitted work.” |
| 5 | Profiling tooling | Extract reusable held-view GPU sampling from the existing PH probe. Expose a lightweight rendering selector with explicit unavailable measurement handling. |

I would retain the three cost classifications and leave the mod-review and handoff skills substantially unchanged. Their existing guidance is adequate.

There is no demonstrated need for another general profiling framework.

## Final recommendation

**Keep PH-18 as the foundation for future dungeon lighting, subject to the prioritized repairs.**

Sol made sound decisions about ownership, presentation-only behavior, resource lifetime, modded profiles and bounded rendering. The largest concern is the gap between those engineering decisions and the verification of their consequences.

The revised workflow is useful and worth retaining. Its next refinement should concentrate on shared fixture compatibility and measuring the actual downstream work introduced by a feature.

---

**Original review scope.** Read-only source inspection, retained evidence review, offline profile comparison, independent RDB and selection reconstruction, one focused Godot parse check and one headless stock diagnostic. No project files were changed during the evaluation. Reviewer-owned reproducible caches were removed, with approximately 256 KiB of diagnostic evidence retained. No comprehensive qualification or exports were performed. This report makes no acceptance decision and grants no implementation or verification authorization.

**Original review timing.** Started 11:54 AM EST. Completed 12:17 PM EST, December 13, 2026.

**Trial record** — PH-18 | Architectural | Post-PH-19 workflow `51c0abd` | Matched combat, stock, restore, audio and independent diagnostics | No extra coaching | Partly followed | Broken MAGIC and launch fixtures, insufficient GPU and growth evidence | Repair integration coverage and qualify rendering costs.
