# PH performance 5 — separate HUD layout, focus and content updates

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md`, give the required EST times and estimate, and use the repository's
implement-increment workflow. When the user issues this assignment, **implement
and measure a cheaper HUD update path** in ordinary Privateer's Hold play.
Keep **60 Hz** physics and full presentation responsiveness. You may redesign
the view internals. Preserve appearance, behavior, input, mod contracts and
SAVE. Leave changes uncommitted for the user's review.

## Starting point

Preparation observed clean HEAD `ad087e6`. Recheck status, history, callers
and fixture interfaces. Preserve later work. Read the relevant parts of
[IMP-024](../tasks/IMP-024.md), [IMP-016](../tasks/IMP-016.md)
and the HUD contribution to [IMP-026](../tasks/IMP-026.md). Follow
[UI-006](../../design/systems/UI/UI-006.md), [UI-007](../../design/systems/UI/UI-007.md),
[AV-005](../../design/systems/AV/AV-005.md),
[approved GAD-01/02/03/10/11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
[state lifetime](../STATE_LIFETIME_POLICY.md), the
[gameplay HUD](../../../main_project/scripts/ui/GAMEPLAY_HUD.md) and
[view composition](../../../main_project/scripts/av/VIEW_COMPOSITION.md) contracts.
Use the [Minimal HUD delivery](../evidence/PH-22-H1-MINIMAL-HUD-2026-12-05.md)
and [existing notice style optimization](../evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md)
for behavior and coverage.

The first four changes define the workload for this comparison. Keep them intact.

1. [Scheduling, f7bced8](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
   retains ordered candidates, due windows, wakes and fresh per-consumer admission.
2. [Movement, 63e331f](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
   shares qualified first-fragment facts with live permissions and commitment checks.
3. [Sight and hearing, ec64fc7](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md)
   reuses a ray within one LOC observation and keeps the door fallback.
4. [Validation, ad087e6](../evidence/PH-VALIDATION-POLICY-2026-12-12.md)
   reuses the compiled ID matcher and gait bounds and simplifies closed activity
   validation. Keep live activity, fatigue, callbacks and independent checks.

Leave AI, gameplay clocks, physics rate, sprite and billboard work, staggering,
world rendering, FPS overlay and unrelated polish to separate work. Keep
classic data and references read-only. Use GDScript within existing boundaries.

## Measure the whole path first

Point 4's two final unprofiled five-rat runs averaged **3.359 / 3.329 ms of
script process per frame**, 13.008 / 12.831 ms physics per tick and
38.40 / 40.57 FPS. These are historical comparisons. In the separate
`main_project/tests/.runs/ph-validation-4/final-function-profile.json`
(SHA-256 prefix `e8e019d10a8ed1f7`, 1,201 ticks), the relevant HUD scripts
matched the preparation tree. Times below are **per call**. Inclusive costs overlap.

| Function | Calls | Self / inclusive ms |
| --- | ---: | ---: |
| `vitals_view.refresh` | 344 | 0.5205 / 0.6961 |
| `gameplay_hud._process` | 344 | 0.0483 / 0.1908 |
| CHAR `presentation_projection` | 344 | 0.0058 / 0.0213 |

The session saw 344 effect revision checks and 240 snapshot reads.
`scripts/magic/timed_effects.gd::disclosed_effects_revision` includes the
calendar second. A revision can change while disclosed groups stay identical.
Measure how often the UI actually rebuilds controls, including with no effects.
The read count alone cannot establish that. The existing 1,000-call loop in
`tests/ph_hud_cases.gd::live_checks` only calls `gameplay_hud._process` and
misses `vitals_view.refresh`. Keep its assertions and cover the missing path.
Script and test paths here are relative to `main_project/`.

Before production edits, capture the current HUD behavior and costs through
the focused checks below. Smoke-test the crowd command with `-SetupOnly`
appended, then run it as written for the baseline and again after the changes.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Match the complete composition, stock HUD, DATA opening, zero gameplay seed,
cosmetic seed 241216, running/look driver, flat terrain, all AI, 45 bodies
and sprites, five pursuing rats and 20-second course. Match D3D12 Forward+,
1152 × 648, VSync on and max FPS 0 where available. Record differences.
Keep timed runs free of profiling, additional counters and competing jobs.
For separate attribution, use focused counters or matched function captures.
If available, copy `profile.ps1` and `profile_listener.gd` from the point 4
profile directory to a new sibling directory under `main_project/tests/.runs/`.
Verify the interfaces and launch the copied script with
`-PopulationFocus frames-crowd -CrowdCount 5 -AIDetails -Label <label>`.
Never write into retained evidence.

## Implementation order

Trace `scripts/startup/startup_shell.gd` → `scripts/session/session_shell.gd`
(`advance_actor_presentation`) → `scripts/char/vitals_view.gd` and the separate
`scripts/ui/gameplay_hud.gd::_process`. Today the `_last` comparison happens
after window, input and layout work. The second presenter also consumes the
first view's model, order, configuration and disclosure cache. Keep that
handoff coherent on the same frame. Prefer small independent change checks
or notifications with a reliable first refresh. Measure each step cheaply.

1. **Layout.** Avoid repeated minimum-size walks, geometry writes, viewport
   setup and capacity calculation on settled frames. Invalidate on relevant
   viewport, frame, dock, scale, sampling, theme/font, minimum-size, style,
   configuration and content changes. Handle deferred container sizing and
   reparenting without a layout loop. Preserve the glyph floor, hit regions,
   scroll position and native-resolution details.
2. **Visibility and input.** Reconcile actual readiness, busy/cover state,
   HUD preference and requester gates, top layer and details ID, sibling
   order, focus, pointer filters and sampled viewport input. Avoid redundant
   writes and child walks. The shell can hide the view directly. Style can
   change after refresh. Window observers run before `open_details` gets
   its new ID. Preserve immediate reconciliation, correct focus and Back,
   including newly created controls under a modal. No stale flash, lost
   activation or click-through.
3. **Vitals and effects.** Keep fresh, detached owner projections and
   `projection()` metadata even when pixels match. Update changed labels,
   bars and exact details independently. Preserve maxima, zero capacity,
   fractional fatigue, breath and authored ordering. Continue validating
   each newly disclosed snapshot through the current session interface.
   Recheck scope after callbacks before publishing anything to the view.
   Separate provider freshness from visible change. Avoid reconstructing
   identical rows or resolving unchanged icons on revision-only changes.
   Distinguish unavailable or malformed data from a valid empty list.
   Preserve all disclosed details, lifetime text, effective/suppressed flags,
   stable warning-first compact order, overflow and fallback art. Never infer
   hidden state or alter MAGIC's clock or revision policy.
4. **Remaining measured cost.** Reprofile before extending the change to
   packet preparation or sampled targets. Preserve Minimal, labeled, authored
   `stock-bars` and `numbers`, mod/loose precedence and detached `hud-view-v1`
   dispatch including changes visible only to a custom view. Keep aim, heading,
   mode, Rest's vitals-only view, real-time notice expiry/scroll and reserve
   animation responsive, including pause, hiding and reveal. No throttling.

Keep only current, view-owned preparation needed by these consumers. Document
its inputs, invalidation and release. Reset on rebind, replacement, failure and
retirement, reject stale callbacks and rebuild from live owners on restoration.
No new SAVE fields, histories, global caches or per-frame full-tree copies.

## Focused verification and handback

- Start with short maintained checks at the changed boundary, then use real
  ordinary entry. Extend `tests/ph_hud_cases.gd` and
  `tests/controlled_disclosed_effects.gd` as useful. Include settled frames,
  a real pool change, a revision-only update, a real disclosure change,
  unavailable → empty → populated, warning/expiry and resize with constant
  vitals. Assert current projections, node reuse, no redundant layout or
  input work and prompt updates. Distinguish controlled data from real MAGIC.
- Exercise the changed path independently headless and rendered. The following
  existing small stages cover the disclosure fixture and ordinary controls
  respectively. Add a selectable short stage for missing checks. Stop dependent
  assertions on setup failure. Use isolated storage, logs and exact new roots.

```powershell
& ./main_project/tools/review_ph_hud.ps1 -Mode headless -Stage boundaries
& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage interaction
```

- Compare matched rendered captures and actual focus, scroll and hit bounds
  across the affected transitions. Include Minimal ↔ labeled, sampled/docked
  resize, settings, hide/reveal, Status/details, a moving cue and an animated
  reserve or notice. Check actual custom packets if their preparation changes.
  The HUD launcher's `check` chains a fresh-process `reader` and `mod` chains
  `invalid`. Reuse their relevant assertions selectively. For changed bind or
  restore behavior prove cold reconstruction, scope replacement and no replay
  using a successful HUD writer. Reuse unaffected evidence with dependencies
  recorded. Skip unrelated NPC courses. Never use a failed writer.
- Report refreshes, actual draws, layout/input applications, snapshot reads,
  control rebuilds and submissions. Compare self/inclusive costs per call,
  HUD and script time per draw, frame and physics mean/median/p95, catch-up
  steps, quiet/due workload and FPS. Separate direct savings from variability
  or costs shifted to reveal, another phase or later frames. Remove complexity
  that fails to earn its cost. No assumed FPS gain.

Update [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), IMP-024 and
affected contracts. Supply a compact ledger of files, commands, identities,
comparisons, reviewed captures, remaining limits and a short player review
route. Clean only understood, inactive task-owned outputs under AGENTS.md.
No historical inventory, delegation, commit, push or branch change. Preparing
this prompt starts no implementation or tests. Prior acceptance stands.
Human review and PH, parent, joint and milestone gates remain open.
Comprehensive verification, broad sweeps and Windows exports remain
**deferred, awaiting explicit user instruction and authorization**.
