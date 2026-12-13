# Launch performance · continuation prompt

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot 4.7.2.
Read [AGENTS.md](../../../AGENTS.md) and follow the repository's
[implement-increment workflow](../../../.agents/skills/implement-increment/SKILL.md)
for implementation. Give the EST start, estimate after inspection and end time.

## Assignment and resume instructions

Reduce the wait from pressing Run to **controls that respond**, then reduce
the wait for a fully validated menu and first gameplay. Internal redesign
is welcome within approved behavior. Keep 60 Hz. Privateer's Hold (PH)
performance point 14 is parked. These are separate launch points 1–7.

When asked to carry out this handoff, implement and measure the points in
order, starting at the first unfinished one. Honor a narrower request for a
single point, review or prompt only. This document alone starts no work.
At handoff on 2026-12-12 the investigation was finished and **point 1 was
next**. Check Git status, current source, task notes and newer evidence
before deciding where to resume. Preserve local edits. After each point
update a compact progress record in `design_docs/development/evidence/`
and link it from the affected task. Include what shipped, what's proved,
what remains uncertain and the next concrete action. Reuse valid results.
Continue through the requested scope without requiring routine sign-off.

Start with the [December 12 investigation](../evidence/LAUNCH-TO-MENU-2026-12-12.md).
Its fourth recommendation is split here into direct intake and a repeat-launch
cache, its fifth becomes point 6, and point 7 checks the combined outcome.
Keep the December 5 gains in [CSV intake](../evidence/TEXT-INTAKE-COPY-OPTIMIZATION-2026-12-05.md),
[unchanged setup reuse](../evidence/SETUP-PREPARATION-REUSE-2026-12-05.md)
and [detached catalog projections](../evidence/CATALOG-PROJECTION-OPTIMIZATION-2026-12-05.md).

Read the relevant parts of [IMP-005](../tasks/IMP-005.md) (three increments
accepted, later gates open), [IMP-001](../tasks/IMP-001.md),
[CORE-004](../../design/systems/CORE/CORE-004.md), the
[startup guide](../../../main_project/scripts/startup/README.md),
[DATA publication contract](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md),
[approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and [state lifetime policy](../STATE_LIFETIME_POLICY.md). Follow their
linked owner contracts as affected, especially MOD-001–003 and DATA-003.
Inspect actual callers and delivered dependencies before moving code.

## Baseline and success criteria

At `ede1dfdf23bc1cbd53ce735d47ea8d9eba65f469`, the rendered audit used
Godot `ed1daf0bf`, D3D12 Forward+, Intel UHD 630, disposable settings,
read-only `C:/Games/Daggerfall/arena2`, no player mods and the stock 68
domains, 84 resources and 39,630 records. Setup passed 8 assertions and
saved startup passed 7. See the linked investigation for the exact run
root, source identity, probes and limits. These are historical samples.

| Process start to post-draw marker | Saved direct | Automated optional setup |
| --- | ---: | ---: |
| Main menu | 27.174 s | 30.733 s |
| PH | 35.024 s | 40.170 s |

Saved root ready began at 8.981 s on the engine clock and blocked for
17.885 s including 17.046 s of DATA. Setup offered controls earlier.
The launcher polls at 50 ms and the fixture adds render synchronization.
These times exclude editor Play preparation and do not measure exact logo
visibility, debugger cost, cold disk or exports. Report any editor measurement
separately. Treat 1–3 s to usable controls, 5–10 s to a ready menu and
10–18 s to rendered PH as exploratory targets only. Judge each change by
comparable measurements, correct behavior and stalls during first use.

## Implementation order

Paths below are relative to `main_project/`. Keep mod support the highest
priority. CORE owns routing and session lifetime, MOD discovery and order,
DATA the validated candidate and publication. Keep detached projections,
stable IDs, deterministic overrides, fresh tickets, content locks, atomic
rejection and SAVE fingerprints. Preserve classic inputs and reference
material read-only. Use existing storage and platform adapters. Ask before
material changes to approved mechanics or architecture.

### 1. Stop copying the whole catalog for breath validation

Start in [breath_policy.gd](../../../main_project/scripts/data/breath_policy.gd).
Its validator only needs `actor.breath:policy#player`. Declare
`"reference_domains": [DOMAIN]`. Keep the undeclared-adapter deep-copy
fallback in [definition_registry.gd](../../../main_project/scripts/data/definition_registry.gd)
and the existing validation rules. Add a dedicated actual-adapter case to
[catalog_projection_cases.gd](../../../main_project/tests/catalog_projection_cases.gd).
The six-adapter loop only sees `reference_projection` declarations. Prove
the breath input excludes unrelated resources, mutation cannot escape, and
valid and missing-player results and diagnostics match the full input.
Keep the six existing cases intact.

Measure construction **and release** separately. The isolated copy took
818 ms plus 383 ms to release versus 87 µs to prepare one resource.
Check the real saved launch delta. The following actor-input timer may
include destruction of the previous copy. Avoid counting that cost twice.

### 2. Make the first screen genuinely usable

Trace `project.godot` → `scenes/startup.tscn` →
[startup_shell.gd](../../../main_project/scripts/startup/startup_shell.gd).
It eagerly loads the controller and session shell, then calls
`controller.start(inputs)` before rendering. Give the entry scene a small
dependency set. Bind storage, settings, logging and input once. Offer real
owner-backed actions such as settings, choosing data and quitting as soon
as supported. Preserve saved direct startup, optional setup, asset-independent
recovery, focus, restart, missing-provider errors and fixture routing.
Only enable play/load after all existing authorization and publication gates.

Draw first and keep processing input during preparation. Bound main-thread
work and respect SceneTree, resource and adapter thread rules. Deferring one
long blocking call still freezes the controls. Reject stale results after
cancel, quit, retry or folder changes. Release pending work when superseded
or consumed and keep transient launch state out of SAVE.

Adapt [launch_audit.gd](../../../main_project/tests/launch_audit.gd) to wait
for actual transitions instead of assuming the session shell exists on entry.
Measure first draw, a real early action and its visible response, worst input
gap while work continues, menu readiness, first play and rendered PH. Preserve
the ordinary unperturbed timing route alongside the interaction check.
Check repeated input, failed selection, retry, immediate quit and normal
retirement. Include changed scenes and new inputs in the launcher's source
identity. The original manifest misses `startup.tscn`.

### 3. Reduce startup dependencies on gameplay

Loading the scene took 7.856 s and pulled in 449 of 457 scripts. Instantiation
took 14 ms. Trace `scripts/startup/provider_boundary.gd` into
[scripts/rule/formula_registry.gd](../../../main_project/scripts/rule/formula_registry.gd).
Separate registration and schema checks from live invocation. The two
`SessionLifecycle` annotations in `_context` and `invoke` identified one
dependency in an isolated probe. Preserve type safety at the runtime boundary.
Trace `scripts/data/creation_flow.gd`, `creation_starting.gd`,
`creation_identity.gd` and UI dependencies into `scripts/char/creation_draft.gd`.
Extract shared plain-data checks and delay runtime views and session creation
where safe. Keep required provider, content and companion checks before
publication. Count reachable scripts at each milestone, test broken inputs
and time first use of deferred code. The 7.856 s span overlaps point 2.

### 4. Remove redundant conversions for shipped baselines

Profile `bundled_contributions()` in `scripts/data/geography_inputs.gd`,
`layout_inputs.gd` and `faction_quest_inputs.gd` through registry `_prepare`
and `_apply_owned_contribution`. Together these paths occupied about 9.95 s,
including necessary work. Prototype a private typed route for shipped data
into the same transaction. Remove avoidable JSON generation, parsing and
copying where equivalent. Preserve original byte identities. Reserializing
parsed JSON changed bytes in the probe.

Compare with canonical intake for values, numeric types, order, provenance,
corrections, exceptional axes, non-executing unknown actions, indices,
diagnostics and content/SAVE fingerprints. Test invalid and missing records,
mod replacements, patches, loose overrides and late rejection. Keep untrusted
inputs on their checked path. Establish parity before caching anything.

### 5. Evaluate a disposable repeat-launch cache

Use point 4 measurements to decide if remaining shipped-data work justifies
a persistent cache. Document a skip if the gain is too small. Otherwise
cache only versioned, bounded, data-only shipped resources and indices in
approved local storage. Verify actual source bytes, classic availability,
schemas, reader/adapter versions, corrections and all other derivation inputs.
Check integrity and structure before use. Never deserialize executable objects.
Write atomically via the storage owner. Bypass on explicit rebuild. Fall back
to fresh checked preparation on missing, stale, corrupt or unwritable cache.
Interruption must leave no partial publication or unbounded temporary files.

Every launch gets a fresh candidate. Resolve current mods and loose files,
revalidate affected references and preserve setup reuse, locking and commit
rules. Never persist live tickets, mod state or gameplay state in the cache.
Keep derived data out of SAVE, Git and distribution. Compare separate-process
miss and hit, changed source/mod, corruption, failed write and recovery.
Report validation overhead, disk cost and first-run impact as well as hits.

### 6. Reprofile residual copying and item art checks

Target measured costs remaining after 1–5. Six small enemy visual updates
took about 0.65 s combined. Isolate registry `previous.duplicate(true)`
before adopting touched-record staging. Prove late-row failure leaves earlier
state untouched and detached consumers cannot mutate it. Narrow other validator
inputs only with parity evidence. [Item construction](../../../main_project/scripts/data/item_construction.gd)
spent 0.842 s validating references and already deduplicates appearance tuples.
Measure individual classic reads before considering an archive index. Preserve
art decoding and rejection of missing or invalid assets.

### 7. Measure the combined result and recommend where to stop

Compare like-for-like saved and setup starts with the baseline, separating
cache misses and hits if applicable. Show time to responsive controls, menu
and PH, including any delay moved to first interaction or play. Label newly
instrumented metrics without an old baseline. Never add overlapping estimates.
Record the remaining dominant cost, tradeoffs and whether further work is
worthwhile. Keep unrelated gameplay optimization separate.

## Focused verification and delivery

Run from the repository root. Select commands by affected boundary. Confirm
current options before use. Start with setup smoke and the smallest owner
case, batch related fixes, then check the affected real route independently.

```powershell
& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage projections -TimeoutSeconds 360
& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage boundaries -TimeoutSeconds 360
& ./main_project/tools/verify_setup_preparation.ps1 -Mode rendered -Stage publication -TimeoutSeconds 360
& ./main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360
```

Point 1 starts with projections and the rendered launch comparison.
Boundaries is headless only. Projections and publication support separate
headless and rendered runs. The launch profiler drives setup then saved
startup through Explore Privateer's Hold with disposable storage. Keep real
composition, isolated outputs and uncontended timings. For the first-screen
change also review a normal Run for visible response, keyboard focus and
quit during loading. Distinguish anything unobserved. Avoid using the editor
reimport in `verify_startup.ps1` as a game stopwatch.

Record source, engine, fixture, data, mod and cache identities, exact run
roots, before/after results, failures, retained evidence and any observations
invalidated by each change. Reuse unaffected evidence under AGENTS.md.
Update relevant contracts and task notes without changing prior acceptance.
Follow [cleanup rules](../RUN_ARTIFACT_CLEANUP.md) for this task's own
inactive outputs only. Preserve earlier evidence. No global inventory.

Leave comprehensive verification, broad sweeps and Windows exports deferred
awaiting explicit user instruction and authorization. No parent, SAVE or
milestone sign-off. Leave edits uncommitted for the user's GitHub Desktop
review. Report changed files, measured gains, tradeoffs, pending checks and
where the next chat should resume.
