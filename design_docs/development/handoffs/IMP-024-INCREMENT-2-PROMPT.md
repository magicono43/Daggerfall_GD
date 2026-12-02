# IMP-024 Increment 2 — View and HUD

Work in `C:\Godot\Projects\Daggerfall_GD` on Godot **4.7.2**, Windows first.
Implement **IMP-024 Increment 2: View and HUD**, following repository AGENTS.md and
the `implement-increment` skill. When the user issues this assignment to you, it
authorizes implementation and proportionate targeted checks. Preserve existing
uncommitted work. Do not commit, push, switch branches or start another chat.

## Authority and delivered prerequisites

Read these repository-relative paths:

- `design_docs/development/tasks/IMP-024.md`, including the approved three-increment
  breakdown. Increment 2 follows the delivered world-presentation contribution;
  it is not the parent task's final increment.
- `design_docs/design/systems/AV/AV-005.md` and `AV-006.md` in full, and
  `design_docs/design/systems/UI/UI-004.md` for display geometry, UI sizing, focus
  and pointer ownership. Inspect UI-001/002 or other linked owners when affected.
- `design_docs/design/GAMEPLAY_DECISIONS.md`: approved AV-005/006 and UI-004
  decisions. `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`:
  applicable approved GAD-07 coordinates/placement, GAD-10 mod publication and
  GAD-11 presentation/gameplay timing. Review proposals are informative unless
  approved; do not treat them as authority to redesign the project.
- `design_docs/development/evidence/IMP-024-INCREMENT-1-2026-12-01.md` and
  `IMP-024-INCREMENT-1-ACCEPTANCE-2026-12-01.md`. The user approved Increment 1 on
  2026-12-01. Its final focused evidence passed 106 headless /156 rendered
  assertions plus six fresh-process preference assertions per mode, with matching
  source receipts and compacted outputs. Its runtime builds are not prerequisites.
- `main_project/scripts/av/WORLD_PRESENTATION.md`,
  `main_project/scripts/data/MEDIA_REPLACEMENTS.md` and `MEDIA_DECODERS.md`, plus
  relevant DATA-003/022 and current definition/publication interfaces.
- Accepted required providers: `design_docs/development/evidence/IMP-002-2026-11-19.md`,
  `IMP-007-increment-4-2026-11-20.md`, `IMP-008-increment-3-2026-11-21.md`.
  Recheck affected current interfaces rather than equating planning READY with
  delivered prerequisites.
- `design_docs/development/evidence/IMP-023-ACCEPTANCE-2026-12-01.md`: preserve its
  accepted bounded native restore/reveal behavior. Formal AV/settled SAVE-preview
  agreement remains a joint qualification obligation, not an implied pass here.

No missing essential prerequisite contribution was identified when preparing this
handoff. Real environmental sky/weather media and later provider integrations are
not delivered by Increment 1. Use explicit controlled inputs for bounded checks
where necessary and report their limits; do not invent world/environment authority.

## Authorized deliverables

Deliver the AV-005 world/HUD composition and AV-006 post-processing through normal
production consumers, using the accepted Increment-1 models/materials/billboards.

For **AV-005**:

- Fresh profiles default to **Off** at display resolution. Provide stock **320×200**
  and **640×400** world targets, separate optional gameplay HUD pixelation, and
  display-resolution menus/settings. Preserve independent UI sizing and artwork
  proportions. Support overlay and docked HUD layout, reserving docked space.
- Default retro framing to **4:3**, offer **16:10** square-pixel framing, fit without
  cropping, center the frame, and use nearest-neighbor final scaling. Implement
  integer scaling and a diagnosed effective fit fallback for undersized windows.
  Choose/document corrected raster rounding, minimum sizes and capability limits
  under the approved technical discretion.
- Publish one coherent set of drawing/clipping/hit-test/pointer transforms.
  Account for bars, docked regions, resize, UI scale and HUD option changes.
  Unused world space must not produce world actions. Preserve valid focus/capture
  and direct keyboard/controller navigation. Display changes alone activate no
  controls or gameplay events.
- Register validated mod resolution/framing presets with stable identities,
  provenance and normal locked DATA precedence. Retain the last usable live mode
  on preparation/allocation failure; use the documented startup/preference recovery.

For **AV-006**:

- Offer mutually exclusive **Off**, **Posterization**, **Palette Mapping** at both
  display and retro resolutions, defaulting to Off. Keep sky inclusion independent,
  defaulting to included when color processing is active. Keep source palettes,
  source imagery and Increment-1 material sampling separate from post-processing.
  In particular, do not replace an asset's declared decode palette merely to
  implement the stock art-palette color effect.
- Implement independently selectable, opt-in **dithering, bloom, vignette, depth
  of field and motion blur**, all defaulting to Off. Declare finite parameters,
  layer scope, buffer conventions/capabilities and ordering. Do not call an effect
  implemented merely because its disabled state or failure bypass works.
- Process the world at the active world resolution **before HUD composition and
  final scaling**. Stock depth of field, motion blur and bloom precede final color
  reduction; stock vignette also precedes quantization. Dithering participates at
  quantization and has a declared standalone profile. Palette-stage output stays
  within the chosen palette under a documented deterministic metric/tie rule.
- Deliver validated data-level palettes, presets and compatible effect registration
  with required inputs, render modes and explicit ordering/dependency checks.
  Reject ambiguity, cycles and unsupported required inputs where detectable.
  Use trusted built-in implementations and the existing approved MOD registration
  boundaries; do not introduce arbitrary package shader execution or a new mod
  language/provider framework.
- Bypass failed optional effects and their output-dependent effects with attributable
  effective-state diagnostics, preserving usable world/UI composition. Recover
  unavailable saved palettes/presets as specified. Retire superseded targets and
  reset temporal data on cuts, restore, view/resolution changes and scope retirement.
  Report a concrete missing essential buffer/provider if it genuinely blocks a
  required effect; do not fabricate the input or silently defer the functionality.

**Presentation discretion requested by the user:** Determine what visual, audio,
polish and presentation aspects properly belong to IMP-024 and specifically
Increment 2, then implement those aspects as part of this work. Make that
assessment early and report the resulting scope. Use judgment on coherent framing,
palette/effect appearance, HUD and label readability, UI scale, focus, pointer
feedback, transitions, focused fixture usability and directly relevant existing
audio feedback. Do not ask permission for routine choices already within approved
contracts. This authority does not expand Increment 2 into Increment 3's local
spatial audio implementation, a new gameplay mechanic or unrelated UI redesign.
If no new audio behavior belongs here, explain that determination and preserve
existing cues. Material gameplay/architecture conflicts still need clarification.

## Current implementation and boundaries to reuse

Inspect these actual entry points and their callers before choosing the composition:

- `main_project/scripts/session/session_shell.gd`: `view_camera`, `view`,
  `first_person_visuals`, `vitals_view`, native covered preparation/reveal,
  `prepare_native_presentation`, stock settings and session retirement.
- `main_project/scripts/input/view_cursor.gd`: cursor clamping/centering, viewport
  assumptions, `ray_context`, `ray_context_current`, `combat_aim` and resolved
  facing. It currently projects display points through the actual camera. A new
  render target needs an explicit checked coordinate handoff, not an independent
  hidden aiming camera or an accidental change to yaw/pitch/gesture authority.
- `main_project/scripts/char/vitals_view.gd`: actual HUD bars/effect labels and the
  interactive details control/window. The gameplay HUD and its display-resolution
  details/menu layer may need distinct composition ownership.
- `main_project/scripts/av/first_person_visuals.gd` and `combat_feedback.gd`: existing
  weapon/model overlay, flash/blood layers, committed timelines and accessibility
  preferences. Explicitly assign these layers in the composition and document the
  policy; retain their actual owner timing and recovery. Do not quantize menus or
  accidentally apply world effects to the entire application canvas.
- `main_project/scripts/av/world_materials.gd`, `world_billboards.gd`,
  `replacement_instances.gd`, `main_project/scripts/data/world_presentation.gd`,
  `main_project/content/av/world.json` and `classic_scenery.json`: accepted preset,
  image/resource isolation, frame-safe mip/alpha-edge behavior and decorative clock.
  Keep material sampling independent of final retro sampling and post color modes.
- `main_project/scripts/loc/dungeon_assembly.gd`, `location_assembly.gd` and
  `DUNGEON_ASSEMBLY.md`: staging SubViewports, live geometry, original tickets and
  source/placement ownership. Do not make render-target changes replace authoritative
  geometry, collision, interaction identities or owner-set poses.
- `main_project/scripts/startup/provider_boundary.gd`, `startup_shell.gd`,
  `startup_controller.gd`, `settings_owner.gd` and
  `main_project/scripts/data/definition_registry.gd`: real registration/publication,
  stock control handlers and accepted/effective/persisted preferences.
- `main_project/scripts/session/session_gates.gd`, `session_lifecycle.gd`,
  `window_stack.gd`: scoped gates, pause, focus and native readiness. Preserve
  required presentation readiness before reveal and reject stale work.

Keep rendering separate from physical pose, interaction, collision, actor facts,
attack commitment, visibility/hearing/exposure rules, and SAVE identity. Post effects
cannot change targeting or camera input. Preserve existing enemy visual identities
and declared profile sampling; do not regenerate its 3,899-frame /76-profile catalog.
Use current available owner projections and explicitly bounded synthetic sky/depth/
motion stimuli where needed to qualify effect interfaces. A synthetic sky proves
composition/sky-mask behavior, not delivery of AV-003/004 or IMP-035 weather media.

Reuse locked package/loose precedence, source provenance and declared recovery.
Invalid selected required replacements do not silently fall back. Optional effect
bypass is the distinct AV-006 policy. Keep per-view resources/history isolated,
include output-affecting inputs in cache identity, and avoid whole-catalog copies
or repeated preparation for point queries. Keep reference material, classic data
and base data read-only. Use the approved GDScript/C++ split and existing native
media libraries; explain any material new dependency/toolchain change first.

## Focused acceptance and verification

Extend/reuse the bounded production fixture: asymmetric textured model, transparent
animated billboard, long HUD/effect labels and real interactive HUD controls.
Include a distinguishable sky region, deterministic palette/color samples and
controlled depth/motion inputs for applicable effect checks. Use real validated
media and production producer/consumer paths; label controlled providers clearly.

Verify independently through maintained headless and rendered commands:

Use representative targeted vectors, not a full Cartesian combination matrix or
an automatically expanded comprehensive feature checkpoint.

1. Fresh defaults are Off. Stock resolutions, 4:3/16:10, integer and undersized-fit
   behavior work. World and sky align. Overlay/docked HUD and optional pixelation
   compose correctly while menus remain crisp and required labels accessible.
2. Known display/HUD/world points map to the expected hit regions and actual camera
   rays across bars, docked areas, resize and UI scale. Bars cause no world action;
   equivalent inputs preserve resolved aim/owner results. Focus, hover, scroll and
   active/covered-window behavior survive changes without synthetic activation.
3. Posterization, palette mapping, sky inclusion and each opt-in effect produce
   observable output in their declared scope/order at representative display and
   both stock retro sizes. Assert palette membership **at its stage output**;
   subsequent permitted HUD/final composition is a separate observation.
4. Valid mod palettes/resolution/effect presets reach real controls/consumers.
   Invalid ranges, empty palettes, bad ordering/cycles, missing inputs, optional
   runtime failure, failed allocation/publication and stale candidates follow the
   specified recovery while preserving usable committed state.
5. Exercise changed stock preference handlers through their real owner; distinguish
   application from persistence, including rejection, failed saving/retry and a
   fresh application process. Verify view/scope retirement, rapid supersession and
   temporal reset after cuts/restore/resolution changes; no old-frame ghosting.
6. Preserve Increment-1 resources/timing, live poses/collision, actual HUD/first-person
   consumers and accepted bounded native presentation reveal. Select affected
   boundary checks. Formal settled SAVE-preview agreement remains pending unless
   actually qualified; graphics preferences/history never enter gameplay snapshots.

Inspect `main_project/tools/verify.ps1`, `verify_headless.ps1`, `verify_rendered.ps1`
and the existing `verify_world_presentation.ps1`. The **existing** prerequisite
selection is:

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite world-presentation -Fixture world-presentation-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 180
& ./main_project/tools/verify_rendered.ps1 -Suite world-presentation -Fixture world-presentation-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 180
```

These are Increment-1 checks, not an existing Increment-2 suite or an instruction
to rerun them wholesale. Add a maintained focused Increment-2 selection and record
its actual names/commands. Useful affected coverage includes
`main_project/tests/view_cursor_cases.gd`, `view_cursor_reload_cases.gd`,
`world_presentation_cases.gd`, `world_preference_relaunch_cases.gd`,
`combat_feedback_cases.gd` and `native_completion_cases.gd`; select relevant
boundaries rather than automatically running every listed course.

Assess changed shared startup/publication/query costs with the complete current
adapter composition and realistic data volume. Measure affected target allocation,
resize/composition/effect costs at representative resolutions before setting limits.
Use bounded checks without competing measurement workloads; do not turn these
into broad stress/corpus/platform sweeps. Reuse fresh preparation/evidence only
when code, data, configuration and output identities still match.

**Carry forward the deferred ledger:** Increment 3 spatial playback/listeners,
later environment media (IMP-035), remaining real placement/attack providers,
formal settled SAVE-preview and M2 joint gates remain open. Existing accepted
provider contributions need not be requalified wholesale. Comprehensive feature/
project checkpoints, broad regression/integration/performance/platform matrices
and **all Windows debug/release exports remain deferred, awaiting explicit user
instruction and authorization for their specific scope**. This assignment
authorizes no export or comprehensive checkpoint, including at increment completion.

## Completion evidence and workflow

Record reliable start/end times in EST and an estimate after scope inspection.
Deliver focused production changes, maintained coverage, the chosen visual/audio/
polish scope and reasons, exact source/input identities and commands, expected/
actual outcomes, inspected captures and remaining provider/gate limits. Document
stock effect parameters, color metric/tie rule, buffer/temporal conventions, layer
ordering, corrected raster/rounding, capability bounds and mod contracts.

Update IMP-024 execution/progress and affected contracts/navigation; carry forward
Increment-1 acceptance and the existing verification ledger. Distinguish implemented,
targeted-verified, human-reviewed and user-accepted status. Offer a short human
review of the actual settings, frame/HUD interaction and effect/palette appearance,
distinguishing simulated from physical input. Keep parent IMP-024 and later
increments open. Small subsequent visual iterations may use `fast-ui-polish`;
initial functional qualification still needs appropriate targeted checks.

Follow `design_docs/development/RUN_ARTIFACT_CLEANUP.md`: retain compact reports,
source/input identities and necessary reviewed captures, then safely remove
understood inactive reproducible copied projects/builds/caches under standing
cleanup authorization. Protect unique inputs, active roots and user work. Report
changed files and remaining obligations for GitHub Desktop review; leave changes
uncommitted. Preparing this handoff has started no implementation, runtime checks,
export, new agent or chat.

## Preparation receipt

Prepared 2026-12-01 against the current working tree and explicit Increment-1
user approval. All 760 accepted runtime input hashes still match; the recorded
106/156 plus six-per-mode results were read as existing evidence, not rerun.
Twenty-nine documentation links and explicit repository paths checked successfully;
`git diff --check` passed. This preparation changes documentation only and leaves
implementation, runtime checks and exports unstarted.

Preparation ran from **17:54:56 to 17:58:57 EST (UTC−05:00)**; elapsed
**4 minutes 1 seconds**. Changes remain uncommitted.
