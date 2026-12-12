# PH performance — static traits and audio preparation

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**. Read root
`AGENTS.md`. Implement and measure these two proposed improvements:

1. **Prepare static traits when their inputs change.**
2. **Make audio preparation follow actual needs.**

Keep production physics at **60 Hz** throughout this assignment. The user wants
to measure these changes before adopting 50 Hz, where a 60-FPS ceiling could hide
their individual effects. Implement both through the existing owners, evaluate
each separately, and report the combined result. Do not stop at recommendations.

Issuing this prompt authorizes these focused repairs and proportionate checks.
Preparing it starts no implementation, engine/test run, other agent/chat or
acceptance. Leave changes uncommitted for the user's GitHub Desktop workflow.
Do not delegate merely because this is a handoff for another agent.

## Starting state and required reading

Preparation observed HEAD `70b68f3` (`Work84`) with the previous runtime-read/
waiting-path work **uncommitted**. Recheck HEAD, status and interfaces; preserve
that work and any later user changes. It is implemented and targeted-tested,
not a new parent/milestone acceptance. In particular, preserve the new current
NPC/CHAR reads, callback/lifetime guards, editable public movement bundle and
explicit `runtime_movement_read` interface.

Read these focused authorities/evidence; expand only when the affected boundary
requires it:

- [Runtime design diagnosis](../evidence/PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md)
  and [latest runtime-read/waiting delivery](../evidence/PH-RUNTIME-READS-WAITING-2026-12-11.md).
- [IMP-024](../tasks/IMP-024.md) for presentation/performance;
  [IMP-016](../tasks/IMP-016.md) for CHAR's actor/trait/source ownership.
  Read their relevant specifications and approved GAD decisions, particularly
  ownership, publication, timing and ordered callbacks. Historical receipt/save
  examples do not override current lifetime policy.
- [CHAR owner](../../../main_project/scripts/char/README.md),
  [career/custom traits](../../../main_project/scripts/char/CREATION_CAREER.md),
  [ground movement](../../../main_project/scripts/move/GROUND.md),
  [ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
  [state lifetime](../STATE_LIFETIME_POLICY.md).
- [Local presentation/audio contract](../M2_LOCAL_PRESENTATION_CONTRACT.md),
  [AV-009](../../design/systems/AV/AV-009.md),
  [current enemy audio/death-silence behavior](../evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).
  The latter supersedes older movement-only attract and always-voiced attack
  behavior; its unrelated door work is not assigned here.

Use the repository's implement-increment workflow and diagnose-regression skill
where useful. Give reliable EST start/end times and an estimate under AGENTS.md.

The latest retained function capture is
`main_project/tests/.runs/ph-runtime-reads-waiting-dev/runtime-waiting-final-five-function-profile.json`
(1,206 physics ticks, complete capture, no dropped messages). In that course:

| Boundary | Calls/tick | Inclusive cost/tick |
| --- | ---: | ---: |
| CHAR `_career` | 2.002 | 0.214 ms |
| CHAR `native_ground_traits` | 2 | 0.269 ms |
| Enemy visuals `_advance_audio` | 41 | 0.410 ms |

Trait cost includes career interpretation; do not add overlapping rows or call
these wholly removable budgets. These are recorded leads, not promised FPS
savings. The prior combined read/waiting pass measured roughly 26–30 FPS in its
45-body/five-rat course, with substantial variance and nonlinear physics catch-up.
Establish a fresh baseline for this assignment, using the current working tree.

## A. Prepare static traits at their real input boundary

Unprefixed `scripts/`, `tests/` and `content/` paths below start at `main_project/`.

Start at `main_project/scripts/char/actor_state.gd`:
`native_ground_traits`, `native_climbing_traits`, `_career`, `_publish` and the
actual source/publication/retirement paths. Follow callers in
`scripts/session/native_local_motion.gd` (`ground_traits`, `air_traits`,
`climbing_traits`) and `scripts/move/ground_coordinator.gd`.

Currently `native_ground_traits` obtains a full vital projection and calls
`_career` for a normal published class to obtain athleticism. `_career` also
queries/translates progression skill groups/tiers and multipliers. Doing that
twice per physics tick for an unchanged career is the concrete target.

- Prepare only the stable interpretation actually needed by these consumers,
  using validated resolved career/custom-trait/race inputs. CHAR remains the
  owner; DATA remains the definition/mod authority. Reuse existing preparation
  where appropriate instead of creating a second actor store or generic cache
  framework. Avoid broad pool/limit/unit copying for a few trait flags.
- Identify actual invalidation inputs: current content/definition identity,
  actor entry replacement, career/custom-trait/race changes through supported
  owner paths, and any genuinely relevant effective-source revision. Prepare
  when those inputs change, not on every health/fatigue/practice revision. Do
  not replace preparation with a whole-record hash/copy on every query.
- Separate static baseline facts from live source qualification and MAGIC
  traversal/restriction state. Keep current scope/actor/content checks and
  unsupported-source failures. Preserve public result shapes/current revision
  semantics and `native_local_motion`'s narrow trait revision: unrelated fatigue
  settlement must not invalidate unchanged traits, while actual trait/effect
  changes must be seen immediately.
- Preserve stock/custom careers, installed/loose DATA overrides and existing
  custom provider callbacks. Do not invent improved athleticism, forms, race
  mechanics or broader effect support. Unknown/stale/unsupported input is not
  permission to return a cached success or neutral false flags.
- Define each prepared record's owner, consumers and release condition. Retire
  on relevant replacement/removal/disposal; rebuild from current owner data on
  native restoration. Derived preparation must not become a SAVE field or a
  completed-operation/history collection.

## B. Prepare creature audio according to policy and due work

Inspect `main_project/scripts/av/enemy_visuals.gd` (`synchronize`, `advance`,
`_advance_audio`, defeat/retirement), `enemy_audio_schedule.gd`,
`local_audio.gd`, `local_audio_preferences.gd`, `audio_clip.gd`,
`scripts/data/enemy_visuals.gd`, and `content/npc/enemy_audio.json`.
Follow COMBAT `presentation` and sensing `presentation_target` callers.

The current per-instance audio path always reads attack presentation, evaluates
attract distance and prepares the scheduler call, including intervals with no
possible new cue. Attract policies already skip the target read; do not claim
that existing shortcut as a new optimization. Shared clip decoding already has
a local-audio cache; measure before proposing a replacement.

- Prepare stable policy needs once per actual profile/content binding. Examples
  are whether legacy target-edge bark, attack-edge/chance, or an attract deadline
  can use a given read. Support existing silence/reference validation, optional
  fields/defaults and authored legacy profiles; do not infer rules from species.
- Defer target/attack/near-listener/resource work when it cannot affect the
  current policy or due cue. Use existing suitable owner notifications or a
  narrow current read when that is cheaper and preserves semantics. Keep owner
  boundaries and callback invalidation. Custom providers retain ordered dispatch
  unless they explicitly support the complete pure interface being used.
- Preserve eligible-time accounting, source order/chance behavior, attack-start
  edges and current cursors. Attract timing continues while distant; an expired
  timer becomes eligible on entering the existing radius. Keep legacy movement/
  acquisition schedules and data-enabled human sounds. No repeated attack rolls,
  catch-up cue bursts or cues replayed by rebinding/native load.
- Voices Off, mute and volume zero do not authorize freezing timers/cursors or
  changing resume/budget behavior. If optimizing repeated stop/preference work,
  preserve current playback and omission rules. Active positional playback,
  source expiry, independent cursors, optional muffling and live preferences
  retain their owners and behavior. Do not change system volume to run checks.
- Keep immediate defeat silence, including pending remains preparation. Body
  fall remains a separate corpse-ready cue; another living actor keeps sounding.
  Cosmetic RNG remains separate from gameplay RNG and NPC hearing/noise logic.
- Release prepared policy state, timers/cursors and event subscriptions on their
  actual instance/profile/scope lifetime. No permanent event queue, attack-ID
  history, audio receipts or audio/runtime-handle SAVE payloads.

Do not reduce audio by AI relevance, camera visibility, a new distance cull,
fewer enemies, changed cue probabilities/intervals, or disabled voices. These
would change the workload/behavior rather than optimize its preparation.

## Small checks, integration and measurement

1. Smoke-test setup/publication before long courses. Add short maintained
   boundary coverage for static trait reuse/invalidation and for unnecessary
   audio reads. Compare unchanged supported results, rejection behavior and
   relevant callback counts; instrument actual preparation work, not merely
   elapsed time for an isolated synthetic getter.
2. Trait cases should cover stock/custom career and race facts; unrelated vital
   changes; relevant definition/source/entry replacement; scope retirement;
   unsupported sources; detached public results/custom dispatch; and native
   reconstruction. Verify actual ground/air/climbing consumers affected by the
   change without replaying every movement course. Existing actor setup is in
   `tests/actor_state_cases.gd`; `tests/ground_cases.gd` explicitly marks obsolete
   default history/schema assertions. Do not restore those formats to pass them.
3. Extend `tests/enemy_audio_schedule_cases.gd` and add focused AV/provider
   integration coverage where scheduling-only tests miss preparation. With a
   fixed cosmetic seed, compare cue/state/RNG traces for due/not-due attract,
   entering range, new/repeated attacks, silent/zero-chance/legacy/mod policies,
   preference changes, pause/repeat packets, replacement, defeat and no-replay
   rebinding. Verify actual local-audio routing/playback and defeat silence in a
   bounded rendered check. `tests/local_audio_clip_cases.gd` and current
   `verify_ph_population.ps1` selections `feedback-mod` / `flight-death` are useful
   candidates; inspect setup first and select only directly affected cases.
4. Use independent headless/rendered commands for the changed scope, disposable
   APPDATA/LOCALAPPDATA and exact new output roots. Include a supported separate-
   process restore check for changed trait preparation/native binding. Isolate a
   small restore stage if an older course is blocked; report the blocker rather
   than weakening comparisons or counting its dependent assertions as passes.
5. Measure before, traits-only and combined results with the same full-provider
   course below. Hold physics at 60 Hz, scene/enemy population, input/seed,
   renderer/resolution, frame pacing and instrumentation fixed. Run demanding
   measurements without competing jobs. Record FPS/frame distributions, physics
   cost, player-motion/presentation phases and targeted function call counts/
   self/inclusive costs. Separate profiler overhead from natural-frame runs.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

This course retains 45 bodies/sprites, five pursuing rats and the other current
scheduled residents. Keep `CrowdAIControl=all` and the ordinary terrain. Use the
existing `-ProfilePort` interface for focused script attribution. Earlier
profiling helpers/captures under `tests/.runs/ph-runtime-reads-waiting-dev/` are
read-only reference inputs: copy useful helpers into a new owned root, check
their interfaces, and recreate them if unavailable. Never append to old evidence.
Control cosmetic inputs in a test fixture where needed for comparable audio;
do not change production randomness. If a course needs a fight, use the ordinary
Daedric weapon/ITEM path previously requested by the user to avoid long rat fights.

Report each change's actual cost/FPS effect, variability and remaining dominant
work. A small CPU saving can have a nonlinear FPS result near saturation; do not
promise 60 FPS or add inclusive rows as a removable budget. Discard a prototype
that adds machinery without a supported improvement.

## Known limits, evidence reuse and completion

The previous delivery ledger records baseline-confirmed open failures: relevance
writer zero-active/acoustic assumptions; enemy-spell native healing/publication;
and population cold exact-rules equality where reconstruction warms additional
movement profile-cache entries. The Imp route can be blocked by live pursuers
before casting verification. Preserve those failed reports and their actual
identities. Do not assume they were fixed, call them new regressions without
comparison, or use a failed setup as current passing coverage. The historical
`tools/verify_m2_persistence.ps1` now throws a retirement error; do not copy its
old local-audio commands as current entry points.

Reuse unaffected evidence after checking relevant inputs. A source hash change
alone does not require every route/save generation to be rerun. Fresh targeted
evidence must cover new trait/audio behavior, real consumers and applicable
restore/playback boundaries. Diagnose a newly introduced failure in scope;
leave unrelated native/cache/route repairs explicit rather than silently growing
this assignment into their redesign.

Update a compact execution ledger, affected contracts and PH/IMP-024 progress
with changed files, before/after measurements, code/fixture/data/configuration
identities, coverage/reuse limits, state lifetime/SAVE boundaries and remaining
issues. Supply a short ordinary-player review route. Keep the project in GDScript
and the existing approved native-adapter split, preserving mod overrides and
public interface behavior. Reference/classic/base data remain read-only.

Clean only exact new task-owned inactive `.runs`/`.checks` roots under the
standing policy, preserving unique inputs, compact logs/reports and needed
captures. No historical-root/global storage inventory is assigned. Do not commit,
push, switch branches or change remotes. Human acceptance, parent/joint/milestone
qualification, comprehensive regression/stress/platform sweeps and Windows
exports remain **deferred, awaiting explicit user instruction and authorization**.
