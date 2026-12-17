# Privateer's Hold — Keep distant torchlight visible

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Investigate, implement and verify playtest note 2. Then perform a focused
mod-support review, fix the issues it finds and verify the repairs.** Both
phases are authorized. Torches and other fixed lights appear to go dark too
close to the player. I want to see their light farther down corridors and
across halls, without distracting changes as I walk or turn. Keep performance
in mind when choosing the distance and number of lights.

Follow [AGENTS.md](../../../AGENTS.md) and the [playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md).
Use the repository's implementation and performance review workflows. Check
the current tree first. Preparation saw `01ac6d8`. Start from
[IMP-035 / PH-18](../tasks/IMP-035.md), [AV-004](../../design/systems/AV/AV-004.md),
the [lighting contract](../../../main_project/scripts/av/DUNGEON_LIGHTING.md)
and [PH-18 source trace](../evidence/PH-18-DUNGEON-LIGHTING-2026-12-13.md).
Paths below beginning with `res://` are relative to `main_project/`.

## Establish why a visible light disappears

- In the pinned DFU 1.1.1 source, [DungeonLightHandler.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/DungeonLightHandler.cs)
  checks horizontal player distance about every 0.4 seconds. The dungeon
  prefab uses 2060 units × 0.025 = **51.5 m**, just over a block. The handler
  has no camera-facing preference or eight-light limit. Separately,
  [RDBLayout.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Utility/RDBLayout.cs)
  sets the initial illumination radius to three times the converted source
  radius. Treat these as reference points for the visual target.
- Our [stock profile](../../../main_project/content/av/dungeon_lighting.json)
  uses 22 m in 3D, eight slots, no shadows and a 2.35 radius scale. Fading
  starts at 16.25 m and ends at 21.25 m. Trace `_prepare_lighting()` in
  `res://scripts/session/m2_entry_provider.gd` through `origin_committed` in
  `res://scripts/input/view_cursor.gd` and `update_anchor()` in
  `res://scripts/av/dungeon_lighting.gd`. Selection currently ranks distance
  to the lit volume with a 1 m retention margin and resamples after 0.75 m.
- Before editing, find a long, unobstructed sightline with a recognizable
  torch or fixture, preferably in the upper hall or a gallery. Start the
  fixture nearby with a survey or checked test-only arrival. Record the
  emitter ID, eye pose, facing, distances, selection and visible contribution
  on surrounding surfaces. Separate fade, pool eviction, actual light radius
  and visibility of the flame sprite. Reproduce any abrupt cutoff with matched
  views. Keep a short route for backtracking and turning in place.

## Improve the range without overspending

1. Try a longer selection distance toward **51.5 m**, starting with a
   distance-only comparison. Check vertical separation in stacked rooms.
   DFU's horizontal test can admit lights on unrelated floors. Keep the
   distance rule that works best for this dungeon and explain the tradeoff.
2. If visible lights lose slots, compare **12 lights** with eight. Try **16**
   if the scene still benefits and measured cost warrants it. The current
   validator in `res://scripts/data/dungeon_lighting.gd` caps distance at 40 m
   and lights at 12. Extend validated bounds deliberately where needed.
   Choose the smallest budget that gives a convincing improvement.
3. If more slots are expensive or poorly allocated, prioritize light volumes
   that intersect the view when oversubscribed. Include nearby offscreen
   lights that illuminate visible surfaces. Keep stable tie-breaking and
   smooth fades. Check fast turns, small aim changes, facing away and back,
   and stationary rotation. A position-only callback can miss turns.
   Avoid per-frame scene scans, per-light physics rays and needless idle work.
   Keep the simpler distance-based approach if it delivers comparable results.
4. Keep illumination radius independent of viewing distance. Only adjust it
   if matched views show a need. Check for spill through thin walls and floors.
   Preserve the dark atmosphere, stock shadows off, the separate Light spell,
   scenery audio, stealth and detection. Keep the pool bounded, selection local
   and view work scoped to the current session. Rebuild from current DATA and
   LOC on entry and restore. Keep cosmetic tuning out of gameplay SAVE identity.

## Compare visual quality and performance

Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
The [December 13 measurements](../evidence/PH-18-WORKFLOW-FOLLOWUP-2026-12-13.md#4-lighting-decision)
found 7 median eligible lights at 22 m and 31 at 40 m across 78 anchor
positions. These measure selection pressure. The opening held view had only
four active lights and the old corridor walk had limited sightlines. Capture
a fresh current-build baseline where the issue is visible.

Use the smallest relevant stages of `main_project/tools/verify_ph_lighting.ps1`.
Start with setup and selection, then compare the affected scene headlessly
and in an independent rendered run. Reuse these selectors as appropriate.

| Selector | What to measure |
| --- | --- |
| `-Mode headless -Stage costs` | Activation, candidates visited, eligible and active counts, replacements, selection time, stationary work and distant-content growth. |
| `-Mode rendered -Stage held` | Matched brightened surfaces and warmed world GPU, render CPU and frame intervals. Include a view with genuine competition for slots. |
| `-Mode rendered -Stage walk` | Movement and swap costs, same-pose captures around transitions. This fixture applies a one-shadow override. Check the stock no-shadow result separately. |

Keep the scene, movement, resolution, renderer, seed, 60 Hz physics and
capture settings comparable. Isolate timing runs. Report median, p95 and
relevant spikes. Compare first view, steady state and turns. An ID swap
alone doesn't establish a visible pop. Preserve a small set of matched
rendered images. Check that the distant contribution survives noticeably
farther without flicker, obvious spill or avoidable frame spikes.

## Finish with the mod-support review and repairs

After the functional checks use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on this change. **Fix all in-scope findings and recheck the affected behavior.**
Keep distance, pool size and any new selection tuning replaceable through
`av.dungeon-lighting:profiles`. Preserve existing profiles, stable identities,
package order and loose override precedence. Verify a custom profile reaches
the renderer, including a small budget and prior 22 m / eight-slot settings.
Check malformed, nonfinite and out-of-range values, shadow limits, atomic
rejection, recovery and fresh restore using the current cosmetic override.
Use `references`, `invalid` and `restore` where affected. Existing tests assume
eight slots, 13 invalid and 40 m wider than stock. Update those assumptions
while preserving meaningful boundary and growth assertions.

Update the lighting contract, authoring guidance and task evidence. Report
the cause, selected settings, measured tradeoffs, changed files, mod findings
and repairs, remaining limits, comparison images and shortest human retest.
Leave changes uncommitted and clean only task-owned outputs per AGENTS.md.
Comprehensive verification, broad sweeps and exports await explicit authorization.
