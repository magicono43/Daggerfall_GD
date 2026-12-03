# P5 assignment — local sound and matching save preview

Prepared for another chat on 2026-12-02. Issuing this file as the implementation
prompt authorizes **P5 only** of `design_docs/development/PERSISTENT_PLAYABLE_BUILD_PLAN.md`,
including necessary repairs to directly affected owners and proportionate focused
checks. Preparation starts no implementation, agent/chat, runtime checks or
exports. P5 is an integration label, not a new IMP task. Leave changes uncommitted
for the user's GitHub Desktop workflow.

## Objective and delivered prerequisites

Finish the same ordinary **Start M2 Encounter** experience: walk/look, fight the
rat, defeat it, retrieve ordinary corpse loot, save, quit normally, cold Load Game
and continue. Add correctly routed independent local sounds and a generation-matched
world-only save thumbnail when available. Preview failure uses the approved
placeholder and does not fail an otherwise valid save. Keep pause, settings,
return-to-title, defeat and recovery controls readable and reachable.

The user explicitly accepted P4: see
`design_docs/development/evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md`.
P1–P3 and earlier component acceptances retain their scopes. P4 delivers real
NPC/ITEM loot assignment, confirmed death/remains, stock Activate/Grab retrieval,
capacity/custody, equipment and fresh native living/untouched/partial/empty
branches. Its authored dagger/arrows are this encounter's scavenged selection,
not a universal rat drop table. Reopening or loading does not reroll or duplicate.

Current prerequisite evidence and interfaces:

- `design_docs/development/evidence/M2-PLAYABLE-P4-2026-12-02.md` and
  `design_docs/development/M2_CUSTODY_PERSISTENCE_CONTRACT.md`.
- `design_docs/development/evidence/IMP-024-INCREMENT-1-ACCEPTANCE-2026-12-01.md`:
  world-presentation contribution accepted. View/HUD Increment 2 is implemented
  and targeted-verified; P1–P4 accept their delivered integrated scopes. Do not
  invent a separate formal acceptance of all Increment-2 or parent IMP-024 scope.
- `design_docs/development/evidence/IMP-023-ACCEPTANCE-2026-12-01.md`:
  native completion prerequisite accepted. Existing preview transport/placeholder
  support is available; a matching settled-world producer is **not delivered**.
- IMP-002/007/008 prerequisite contributions are delivered/accepted as recorded
  in `design_docs/development/tasks/IMP-024.md`. Reuse existing decoders/media
  replacement paths; no native media/toolchain replacement is required by P5.

Preparation HEAD: `f4c4feec9fd959cea5499309f8b52a9d144250ac`, clean. Inspect actual
HEAD/status and preserve later user work. Acceptance is not evidence of any
unreported individual human device/checklist result.

## Governing decisions and required reading

Apply root `AGENTS.md` and `.agents/skills/implement-increment/SKILL.md`. State
reliable start/end EST times and an estimate. Read the P5 row and current M2
section in the build plan, `design_docs/development/MILESTONES.md`,
`design_docs/development/IMPLEMENTATION_READINESS.md` and
`main_project/scripts/session/M2_ENTRY.md`.

Read these scoped authorities; expand only when an actual dependency requires it:

- `design_docs/development/tasks/IMP-024.md`: approved Increment 3 local audio,
  existing world/view contributions and named joint gates; relevant IMP-023 SAVE
  contribution in `design_docs/development/tasks/IMP-023.md`.
- `design_docs/design/systems/AV/AV-009.md`, relevant AV-005/006/008 rules,
  `design_docs/design/systems/MOVE/MOVE-017.md`,
  `design_docs/design/systems/DATA/DATA-023.md`,
  `design_docs/design/systems/SAVE/SAVE-002.md` and SAVE-006.
  Read their applicable approved decisions in
  `design_docs/design/GAMEPLAY_DECISIONS.md`, and approved GAD-01/03/04/07/09/11
  in `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md` as relevant.
- `main_project/scripts/av/VIEW_COMPOSITION.md`,
  `main_project/scripts/move/PLATFORMS_FEEDBACK.md`,
  `main_project/scripts/data/MEDIA_DECODERS.md`,
  `main_project/scripts/data/MEDIA_REPLACEMENTS.md`, and
  `design_docs/development/MEDIA_FORMAT_CONTRACT.md`.
- Under `design_docs/development/`: `STATE_LIFETIME_POLICY.md`,
  `SAVE_CAPTURE_FORMAT_CONTRACT.md`, `SAVE_NATIVE_OWNER_CONTRACT.md`,
  `SAVE_SLOT_WORKFLOW_CONTRACT.md`, `SAVE_COMPLETION_CONTRACT.md`, and current
  `M2_CUSTODY_PERSISTENCE_CONTRACT.md`. Consult existing reconstruction/preflight
  contracts if those boundaries change. Historical compatibility/history wording
  does not supersede the current lifetime policy.

Do not inspect `.runs`, including its contents or artifact inventory. Avoid
generated caches, reference corpora and archive trees for guidance discovery.
Use maintained source, compact named evidence and isolated
`main_project/tests/.checks/` outputs. Reference/classic/external source data remain
read-only. No old-save migration or restored completed-action histories are
required. Modding remains the highest priority: stable identities, validated
definitions, provenance and shipped → MOD → loose precedence stay explicit.

## Concrete implementation scope

Paths below are relative to `main_project/`. Extend the ordinary entry and owners;
do not build a second room, audio demo as the player entry, save catalog, camera
controller or parallel preference store.

| Boundary | Existing entry points and necessary work |
| --- | --- |
| Audio consumers | `scripts/av/movement_audio.gd`, `movement_audio_preferences.gd`, `combat_feedback.gd`, `combat_preferences.gd`, `death_audio.gd`; `scripts/session/session_shell.gd`. Movement currently uses listener-relative `AudioStreamPlayer` instances; combat `_sound()` also creates non-spatial players. Reuse committed owner cue eligibility and separate resource resolution from per-playback state. Preserve existing death-video/menu policy. |
| Definitions/resources | `scripts/data/movement_feedback_policy.gd`, `combat_feedback.gd`, `classic_sound.gd`, `decoded_media.gd`, `media_replacements.gd`; `content/move/feedback.json`, `content/combat/feedback.json`. Add/extend validated routing/source policy through normal DATA publication, not hard-coded clip identities or geometry-derived gameplay permission. Reuse `providers.media.export_resource(...,"audio")` and classic decoding with their actual sample/channel metadata and recovery policy. |
| Actual listener/view | `scripts/av/view_composition.gd`, `view_camera.gd` and the shell's existing actual camera binding. The resolved-look camera is reparented into `world` SubViewport; listener ownership must follow the actual active view/session. No independent aiming camera or duplicate gameplay geometry. |
| Settled SAVE capture | `scripts/save/capture_coordinator.gd`: `capture()` is synchronous today, acquires/releases CORE's capture hold around detached owner capture; `_capture()` returns an empty preview/placeholder. `publish()` currently copies only the snapshot into the worker. Establish a documented matching view/capture/readback agreement; synchronous API assumptions and directly affected callers must remain honest if changed. |
| Preview transport | `scripts/save/publication_job.gd`, `generation_bundle.gd`, `slot_picker.gd`, `slot_picker_view.gd`. Worker `encode()` currently calls bundle encoding without preview. Bundle already accepts an optional exact `{identity,world_only,png}` payload and validates identity, PNG bounds/hash on decode. Carry isolated verified bytes, not render objects/owner Callables, through publication. Keep late picker replies scoped. |
| Tests and ordinary route | `tests/m2_custody_cases.gd`, `tests/combat_feedback_cases.gd`, `tests/combat_feedback_unit_cases.gd`; `tools/verify_m2_persistence.ps1`, `verify_combat_feedback_units.ps1`, `verify_view_composition.ps1`. Inspect current interfaces before reusing fixtures. Add maintained focused P5 coverage and an ordinary-play review route; old tools that write `.runs` need a scoped `.checks` path before use. |

### Local audio

Each admitted playback has independent source identity, gain, position/anchor,
cursor, eligible-time pause policy and lifetime. Sharing immutable decoded audio
must not share playback progress, stop or gain. Creature/world impacts are
positional using authoritative current anchors or settled contact points;
player footsteps/swings remain stable listener-relative. Menus/explicit alerts
use non-spatial routing. Do not turn every player-originated world impact into
listener-relative sound. An ongoing anchor follows its real owner projection.

Implement validated distance falloff, live gain/mute and source/session retirement
under AV-009. World Sound Muffling defaults **Off**; its opt-in wall/closed-door
policy uses only available approved obstruction inputs, smooth transitions, and
distance-only fallback with attributable diagnostics when optional inputs are
unsupported. Do not invent a door/action provider. Off must restore distance-only
behavior for stock and mod cues. Record numerical falloff/filter/response/budget
choices as replaceable engineering tuning with focused evidence.

Support bounded one-shots and owner-controlled ongoing playback at the interface;
use controlled sources to qualify ongoing behavior where this room has no real
ongoing provider. Do not add ambient/weather/door mechanics merely to demonstrate
the interface. Distinct valid cues may share a clip; duplicate delivery may not
replay a settled cue. Preserve deterministic priority/overlap policy and scope
any delivery cursors to their actual producer lifetime. Retire completed playback,
obsolete diagnostic/work entries and auxiliary indexes when no consumer needs
them. A permanent dedup set or a lifetime cap is not cleanup. Existing combat
feedback delivery bookkeeping activated by P5 is in scope for necessary repair.

CORE pause/recovery/retirement gates pause or end the right playback. No paused
catch-up or load-time replay of settled footsteps/impacts/deaths. Reconstruct only
supported ongoing playback from current owner state; no audio history in SAVE.
Audio output, mute, omission and muffling cannot change NPC hearing, damage,
practice, movement or gameplay RNG. Preserve independent presentation RNG.

Use the existing application settings owner and stock UI for exposed audio
preferences. Validate/apply atomically, update active/recreated consumers, and
separate application success from failed preference saving. Test the actual stock
handler, rejection, save failure and fresh-process preference restoration. Preserve
existing movement volume, voice/accessibility choices and live defaults. Full
music/cinematic/environment settings are not P5 requirements.

### Matching world-only preview

Bind the preview to the exact stable character/slot/generation and settled owner
snapshot, originating session/content/view revision, camera pose and rendered
frame. Establish evidence of correspondence, not a caller-supplied `world_only`
Boolean or a recent cached framebuffer. Exclude menus, HUD and transient overlays;
the existing `processed` target also contains first-person art, so choosing a
texture without auditing its composition is insufficient. Preserve the approved
world presentation and document the chosen world-only render stage.

Capture/readback may span rendering frames only under an explicit coherent
agreement: advance no game time, physics, AI, damage, loot, RNG or owner work to
obtain a picture. Keep main-thread render access out of the detached worker. Bound
capture/readback costs and waiting; revalidate retirement/replacement/resize/failure
and release only the capture's own hold/resources on every path. Do not claim a
matching old image if the world/view has advanced. Optional unavailable/headless/
failed/stale preview yields placeholder; required owner capture/publication
failures still follow normal SAVE failure/recovery semantics.

Wire genuine preview bytes through worker encoding, atomic generation publication,
catalog read and stock picker display. A new generation must never inherit its
predecessor's image. Corrupt/missing/mismatched preview decodes to placeholder;
late responses cannot replace a different selected generation or retired picker.
Browsing previews must not reconstruct gameplay. Quick/manual saves preserve
their existing eligibility, responsiveness, commitment and recovery contracts.

## Acceptance and focused verification

Run independent headless and rendered focused commands through production
interfaces with disposable `.checks` storage, controlled input/seed/clock and
exact source/fixture hashes. Headless validates ownership/failure policy; it
cannot prove spatial output or matching rendered pixels. Label controlled source,
obstruction and fault inputs separately from the real room/provider course.

1. Ordinary start, walking/landing and actual rat combat produce eligible cues
   with correct listener/world routing. Two positioned instances of the same
   decoded clip demonstrably have independent progress/gain/position/stop; check
   listener turns/moves, falloff, live changes, pause/resume and source retirement.
   Rendered/audio graph evidence does not invent human speaker/headphone results.
2. Repeated/stale delivery, completed source cleanup, return/title/re-entry,
   defeat/recovery and cold load do not leak sources or replay completed sounds.
   Valid mod routing/replacement and invalid configuration/resource behavior are
   covered through normal publication. Muted/omitted playback leaves gameplay
   outcomes unchanged. Check the scoped muffling default/opt-in/fallback behavior.
3. A normal stock save after a known pose/world change publishes a real world-only
   preview of that same settled snapshot. Compare visible scene/camera markers,
   record generation/view identity, assert no TIME/owner revision advancement,
   and inspect a rendered capture proving overlay exclusion. Use a second distinct
   saved view/generation to expose stale-image reuse and picker selection races.
4. Missing/failed/mismatched preview and retired capture scope show placeholder
   without false save failure/success. Required snapshot/publication failure stays
   a failure and preserves the committed slot. Render wait cancellation/timeout
   releases holds. Cold-process browsing displays the correct generation without
   session reconstruction; loading continues the real supported P4 state.
5. Focused checks cover affected stock pause/settings/return, defeat/recovery and
   save/load controls. Preserve current custody/capacity/equipment and cold-load
   semantics; rerun affected portions when source changes invalidate P4 evidence.

Current maintained P4 command syntax, verified during preparation (not executed):

```powershell
& ./main_project/tools/verify_m2_persistence.ps1 -Mode headless -Custody -TimeoutSeconds 300
& ./main_project/tools/verify_m2_persistence.ps1 -Mode rendered -Custody -TimeoutSeconds 300
```

These are a focused existing course, not an instruction to rerun all components.
Reuse still-fresh evidence and add a bounded P5 selector/launcher as appropriate.
Do not re-enable rejected legacy encounter/history selections. Keep independent
jobs isolated and bounded; prefer one demanding rendered job at a time. If shared
startup/publication/query paths change, assess their cost with the complete
current adapter composition and realistic volumes, not only tiny fixtures; this
does not authorize a broad performance matrix.

## Delivery, exclusions and deferred ledger

Update current contracts (including capture/view agreement and record purposes,
required consumers and release conditions), IMP-024/task execution evidence,
M2 entry/capabilities, build-plan/backlog/readiness/milestone/dependency links and
a compact P5 human review checklist. Record exact commands, outcomes, hashes,
controlled versus real providers, reviewed captures, failure behavior and skips.
Preserve compact evidence and remove only understood inactive reproducible
task-owned outputs under the cleanup policy; do not inspect or clean `.runs`.

Keep the same Explorer/room/rat, ordinary loot and supported SAVE boundaries.
No full dungeon/actions/connections, new encounter, spells/projectiles, quest/law/
property owners, creator/opening/M3, environmental simulation/IMP-035, media backend
replacement, broad mod audit, old-save migration or unrelated UI redesign.
Resolve routine engineering choices and source corrections autonomously within
approved contracts. Ask only for a concrete material unresolved gameplay or
architecture conflict, explaining the gap and continuing independent work.

Carry forward these gates explicitly:

- P5 user review/acceptance and any unreported physical-device observations.
- Parent IMP-024 acceptance and named real-provider/SAVE/AV/M2 joint gates;
  focused P5 results supply evidence but do not automatically close those gates.
- **Comprehensive M2 checkpoint, broad regression/integration/stress/performance/
  platform matrices, corpus sweeps and Windows debug/release exports: deferred,
  awaiting explicit user instruction and authorization for their specific scope.**
  Do not run them automatically, rename/split them into targeted commands, or
  infer authorization from this prompt's acceptance criteria.
- M3 and later milestone/provider obligations remain outside P5.

Report implemented files, focused evidence, readiness limits and remaining gates.
Leave all changes uncommitted. Do not mark parent IMP-024 or M2 complete, dispatch
another chat, commit/push or request a comprehensive checkpoint as a substitute
for finishing authorized P5 work.
