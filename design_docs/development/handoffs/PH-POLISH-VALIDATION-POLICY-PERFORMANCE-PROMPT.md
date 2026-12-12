# PH performance 4 — repeated validation, regex compilation and policy setup

Work in `C:\Godot\Projects\Daggerfall_GD` with Godot **4.7.2**. Read root
`AGENTS.md` and use the repository's implement-increment workflow. Give EST
times and an estimate. When the user issues this assignment, **implement and
measure reductions in repeated validation work** during ordinary Privateer's
Hold play. Keep all physics at **60 Hz**. Preserve accepted and rejected inputs,
mod overrides, gameplay and save behavior. Leave changes uncommitted for review.

## Start from the delivered code

Preparation observed clean HEAD `ec64fc7`. Recheck status, history and the
working interfaces. Preserve later user work. Read the relevant sections of
[IMP-005](../tasks/IMP-005.md) (MOD-001 and DATA-003),
[IMP-006](../tasks/IMP-006.md) (RULE-004), [IMP-012](../tasks/IMP-012.md)
(MOVE-004/005/006) and [IMP-016](../tasks/IMP-016.md) (CHAR-020). Follow
[approved GAD-01/02/03/05/06/10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
the [manifest contract](../../../main_project/scripts/mod/README.md),
[ground movement](../../../main_project/scripts/move/GROUND.md),
[ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md) and
[state lifetime](../STATE_LIFETIME_POLICY.md).

Keep the results of the previous three assignments intact.

1. [Scheduling, f7bced8](../evidence/PH-NPC-SCHEDULING-2026-12-12.md)
   maintains sorted candidates and due windows. Admission and required work
   remain live at each consumer, including late obligations.
2. [Movement, 63e331f](../evidence/PH-NPC-MOVEMENT-PIPELINE-2026-12-12.md)
   shares qualified MOVE/LOC facts for the first clean fragment. Preserve
   fresh permissions, callback fences, subsequent fragments, independent
   physical admission, current occupancy and retry behavior.
3. [Sight and hearing, ec64fc7](../evidence/PH-NPC-SIGHT-HEARING-2026-12-12.md)
   reuses an actual visual ray within a combined LOC query and retains door
   fallback. Preserve conservative caller dispatch and raw diagnostic channels.

The final point 3 natural course measured **12.994 ms physics per tick**,
including 2.840 ms player motion, 3.336 ms NPC movement and 3.033 ms sensing.
It had 22 player activity commits across 1,200 ticks and averaged 40.26 FPS.
One run cannot establish a repeatable gain. Measure the current tree.

## Reprofile first

The [earlier traits/audio delivery](../evidence/PH-STATIC-TRAITS-AUDIO-2026-12-12.md)
predates points 1–3. Its separate function capture at
`main_project/tests/.runs/ph-static-audio/final-function-profile.json`
supplies these leads across 1,203 physics ticks. Inclusive costs overlap,
particularly ID checks inside activity and surface checks inside gait.

| Function | Calls/tick | Inclusive ms/tick |
| --- | ---: | ---: |
| MOD `valid_id` | 33.18 | 0.203 |
| DATA `gait_reason` | 3.00 | 0.108 |
| DATA `surface_reason` | 5.07 | 0.084 |
| CHAR `activity_request_valid` | 2.04 | 0.362 |

Confirm current call counts, compilation/allocation sites and self versus
inclusive time on the five-rat course. Use focused counters or matched
`-ProfilePort` captures separately from natural frame timing. If useful,
copy the earlier `profile.ps1` and `profile_listener.gd` from that same
directory into a new task-owned root and verify their interfaces first.
Never append to retained evidence. Measure each change's direct effect
with small comparisons, then the combined effect in the actual game.

## Implementation order

Paths below start at `main_project/`.

**A. Eliminate repeated ID pattern compilation.** In
`scripts/mod/package_library.gd::valid_id`, every eligible call constructs
and compiles the same RegEx. Reuse the compiled matcher safely within its
execution lifetime or demonstrate a faster equivalent. Keep one shared
validator and the same public signature. No per-ID memoization, normalization
or caller-specific shortcuts. Preserve type, length and actual matching
semantics, including boundary behavior. Compare with the original expression
before changing it. Report any discrepancy between the existing matcher and
documented grammar separately. Keep version parsing and unrelated regexes
out of scope unless current evidence directly implicates them.

**B. Remove repeated ground policy setup.** Start with the two local bounds
tables in `scripts/data/ground_policy.gd` (`_movement_reason`, `surface_reason`).
Use immutable schema metadata. Preserve field counts, finite numeric types,
limits, cross-field checks, error order and reasons. Keep resolved values
replaceable through DATA, including installed and loose overrides.
The surface validator also serves `scripts/data/npc_movement.gd`.

Follow `scripts/move/ground_coordinator.gd::bind`, `ground_gait.gd::resolve`,
`placement_authority.gd::_ground_posture_current`, `scripts/rule/ground_formulas.gd`
and `scripts/rule/formula_registry.gd::invoke`. MOVE already prepares a
connector-free gait projection. The full profile, gait projection, shared
surface and current body dimensions have different checks. Consider further
reuse only for demonstrably immutable, owner-qualified inputs if profiling
still warrants it. Dictionary identity or a content ticket alone cannot prove
arbitrary inputs unchanged. Retain full public and custom input validation.
Preserve the selected gait and standing-walk reference calls, detached inputs,
live stats, posture, ordered speed sources, revision checks, output validation
and failure without fallback. Never cache a formula result or bypass a callback.

**C. Reassess activity validation after A and B.** Trace
`scripts/char/actor_state.gd::activity_request_valid`, `_plain`,
`preview_ground_activity`, intake and acknowledgement through
`scripts/char/activity_owner.gd::request_valid` and the actual MOVE producer.
The live request schema is `actor-activity-v2`. ID checks are nested here.
Only change remaining material duplication with equivalent rejection coverage.
If the first changes remove most of it, document that result and stop there.

MOVE validates a proposed interval **before travel**. Performed motion changes
context and can merge clocks, operation IDs and provider facts. TIME captures
proof and CHAR previews the resulting pending segment under custody. Keep
both boundaries, finite plain-value checks, exact types, live binding and
revision checks, settlement on depletion, retry, acknowledgement and proof
release. No reuse of a prior success after mutation or a callback. Preserve
current fatigue, practice, fractional remainders, RNG and native save flush.

Document owner, consumers, validity and release of any new preparation.
Respect atomic publication, content locking, replacement, scope retirement
and cold reconstruction. No new SAVE fields, journals, caller-controlled
trust flags or global validation-result caches. Keep the existing GDScript
and native adapter split and reference/classic data read-only. Leave HUD,
sprite and billboard work, staggering, physics rate, player tuning, NPC
redesigns and unrelated cleanup to separate assignments.

## Focused checks and measurement

1. **Before production edits**, smoke-test current resources and the crowd
   command below with `-SetupOnly`. Record the fresh baseline without that
   switch. Establish the applicable fixed-step controls below before changing
   their inputs. Stop dependent checks if setup fails. Use independent
   headless and rendered checks, isolated APPDATA/LOCALAPPDATA and exact new
   output roots. Keep demanding measurements free of competing jobs.
2. **Add short maintained checks.** Compare IDs against the original validator
   for non-strings including StringName, empty, 1/128/129 characters, initial
   punctuation, allowed separators, case, whitespace, trailing newline,
   controls and non-ASCII. Verify repeated calls and actual manifest,
   dependency, capability and activity callers. Check real package and loose
   publication, invalid candidate rejection, recovery and precedence. Reuse
   relevant fixtures in `tests/mod_cases.gd` and `tests/publication_cases.gd`.
3. Compare stock, patched and malformed profiles through DATA, MOVE and RULE.
   Exercise boundary values, nonfinite inputs, incompatible surface/eye
   dimensions, standing/crouching, walk/run/sneak, changed sources and
   override failure. Prove callbacks cannot mutate the retained policy.
   For activity changes, include malformed and changed nested inputs,
   pre-travel rejection without displacement, actual merged or split work,
   failed release, exact retry and stale owner rejection. Use
   `tests/ordinary_activity_cases.gd` as a fixture through a current harness.
   The default `tests/ground_cases.gd` history assertions and retired
   `tools/verify_m2_persistence.ps1` are unsuitable entry points.
4. **Compare actual play.** Point 3's fixed traces below cover ordered NPC
   work, poses, motion, vitals, combat, spells, RNG and installed/loose
   relevance overrides. SHA-256 prefixes verified at preparation were
   `819647c0ebb8d9d0` and `17ae849fdf06eda3`. The later door fixture edit
   only affects the doors stage. Check inputs again. If unavailable or
   invalidated, create equivalent pre-change controls without `-BaselineRun`.
   Preserve earlier roots and require exact trace agreement.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-8a13509dd3e843c8847a6a4dadcf926d
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus relevance-mod -SchedulingOnly -BaselineRun main_project/tests/.runs/ph-population-headless-ad7e20f56c1a4548b0ce3b334242e7d0
```

   For changed gait or activity paths, capture a pre-change `-Mode headless
   -Focus kiting-two` control with the same launcher. Compare once after
   repairs using `-BaselineRun` with its successful root. Require both
   `kiting-behavior-trace.json` and `kiting-activity-state.json` comparisons.
   The 720-step course settles running at save capture and checks current
   pools, practice, remainders, clocks and RNG. If setup is blocked, isolate
   the affected player boundary in a short maintained stage. Record any
   unavailable evidence separately. For changed bindings use a focused
   separate-process restore, extending `-Focus motion` in
   `tests/ph_population_cases.gd` as needed to verify reconstructed gait,
   first eligible step and no replay. Its existing trait/audio assertions
   alone do not prove those observations.
5. **Measure before and after** from repository root. Match engine, renderer,
   resolution, VSync, instrumentation, seeds, running input, all AI, flat
   terrain, 45 bodies/sprites and five pursuing rats. No profiler on timed runs.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Report call and preparation counts, per-change costs, player motion,
physics and frame mean/median/p95, FPS, over-16.67-ms ticks and variability.
Distinguish quiet and due ticks. Check that savings were not shifted to
publication, another phase or callback. Remove unsuccessful complexity.
No FPS target or unmeasured savings claims.

## Delivery and limits

Update [PH progress](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), IMP-012,
affected owner contracts and a compact ledger with changed files, exact
identities, commands, comparisons, coverage limits and a player review
route. Preserve prior acceptance and reuse unaffected evidence. Point 3
explains the full writer's raw/observation acoustic mismatch. That writer's
opening-count failures and the separate full-reader motion profile-cache
comparison remain outside this assignment. Never use a failed writer.

Clean only exact new inactive task-owned roots under AGENTS.md, preserving
compact evidence and unique inputs. No historical inventory, delegation,
commit, push or branch change. Preparing this prompt starts no implementation
or tests. Human review and PH/joint/milestone gates remain open. Comprehensive
verification, broad sweeps and Windows exports remain **deferred, awaiting
explicit user instruction and authorization**.
