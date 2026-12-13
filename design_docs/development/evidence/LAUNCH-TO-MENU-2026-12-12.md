# Launch to usable controls · 2026-12-12

Investigation on `ede1dfdf23bc1cbd53ce735d47ea8d9eba65f469` after PH point 13.
No production, setting, data, content or rate change. The main opportunity is
to stop requiring the whole game before the first usable screen. Separately,
remove work from the roughly 17 seconds spent preparing definitions. Use
[IMP-005](../tasks/IMP-005.md) and the [publication contract](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md)
for the latter. Prior implementation and acceptance stand.

## What the player waits for

The [December 5 work](CATALOG-PROJECTION-OPTIMIZATION-2026-12-05.md#additional-launch-measurements)
already cut CSV copies, avoided a redundant setup preparation and narrowed
catalog projections. Its saved process reached the rendered menu in 24.091 s
and rendered PH in 26.046 s. The project grew from 47 to 68 domains, 58 to
84 resources and 38,616 to 39,630 records. The runs are individual samples
on different builds. The difference is not a controlled regression estimate.

The current [rendered audit](../../../main_project/tools/profile_launch.ps1)
passed 8 setup and 7 saved-route assertions. It used Godot 4.7.2
`ed1daf0bf`, D3D12 Forward+, Intel UHD 630, ordinary full composition with
disposable settings, no player mods, fixed inputs and read-only classic data.
It reached the actual menu, used Explore Privateer's Hold and retired
normally. The [fixture](../../../main_project/tests/launch_audit.gd) marks
a post-draw frame. Wall polling resolution is 50 ms.

| Milestone | Setup route | Saved direct menu |
| --- | ---: | ---: |
| Engine clock at root ready | 8.951 s | 8.981 s |
| Synchronous root ready work | 0.201 s | 17.885 s |
| DATA prepare | 17.215 s after selection | 17.046 s inside ready |
| Process start to rendered main menu | 30.733 s | 27.174 s |
| Process start to rendered PH | 40.170 s | 35.024 s |

The setup case forces the optional setup choice, selects the folder and
continues automatically. Continue cost 1.085 s and reused DATA. First setup
controls can appear earlier than the main menu. The saved route runs
`controller.start(inputs)` synchronously before `render()` in
[startup_shell.gd](../../../main_project/scripts/startup/startup_shell.gd).
The fixture adds a further render and synchronization before marking.
No exact logo pixel duration, editor Play preparation, debugger attachment,
first-ever disk startup, user's saved profile or exported timing was measured.
The additional 7.85 s to PH on the saved route is separate from menu delay.

## Where the time goes

**Before ready.** A minimal SceneTree clocked dynamic loading of the actual
`startup.tscn` in another rendered process. The clock reached the probe at
1.068 s. Loading took 7.856 s, instantiation 0.014 s. The resulting 8.944 s
is close to the normal 8.981 s. The equivalent headless load took 7.835 s.
449 of 457 GDScripts under `scripts/` were in the resource cache immediately
after loading. This measures resource loading and its dependencies, not
compiler time alone. There is little evidence for targeting the renderer.

Loading [the controller](../../../main_project/scripts/startup/startup_controller.gd)
first took 6.350 s (374 scripts). Session shell added 1.400 s (442 total),
then the startup scene 0.208 s (449). These are incremental and order dependent.
A headless probe loaded storage, settings, logging, input configuration and
mod configuration in 0.236 s total (15 scripts). Adding the formula registry
then took 4.926 s (284 total). This is a reason to split the bootstrap.

A compile-only experiment changed only two `SessionLifecycle` argument
annotations in an in-memory copy of [formula_registry.gd](../../../main_project/scripts/rule/formula_registry.gd)
to `RefCounted`. It took 0.601 s with 54 cached project scripts and no
session lifecycle. Loading the real module next took a further 4.484 s,
bringing in the lifecycle and reaching 276 scripts. Both compiled. The copy
was never instantiated. Other paths reach the same code through
[creation flow](../../../main_project/scripts/data/creation_flow.gd) and
[creation draft](../../../main_project/scripts/char/creation_draft.gd).
Changing two annotations alone cannot achieve this saving in the game.

**Inside DATA.** The saved-process [registry](../../../main_project/scripts/data/definition_registry.gd)
reported these approximate non-overlapping stages.

| Work | Seconds |
| --- | ---: |
| Construct bundled inputs | 4.396 |
| Digest, parse, apply, validate records and build provenance | 7.566 |
| Prepare/release detached validator inputs | 3.598 |
| Run reference validators | 1.368 |
| Other preparation | 0.118 |

Geography, layout and faction/quest combined took 9.949 s of the first
two rows. These include generating JSON in memory only to read it back.
Geography and layout alone contain 31,871 entries. In a separate headless
probe on the published stock data, parsing those two byte arrays cost
1.085 s, hex-string hashing 0.288 s and UTF round trips 0.072 s.
Decoding an in-memory binary representation of their parsed dictionaries
took 0.443 s and preserved dictionary equality. It occupied 35.1 MB versus
23.4 MB for JSON. Re-encoding parsed JSON did **not** reproduce the original
bytes. This was a microbenchmark only. Binary decode omits disk I/O,
freshness, construction, indices and validation. Keep original identities.

## Recommended sequence

1. **Fix the breath validator and measure release time.** The
   [breath policy](../../../main_project/scripts/data/breath_policy.gd) lacks
   `reference_domains`. It checks only `actor.breath:policy#player`. Declare
   `[DOMAIN]` and keep fallback behavior for other adapters. In the probe
   a full 84-resource copy took 818 ms to build and 383 ms to release.
   The one-resource input took 87 µs and preserved the passing and missing
   cases. Roughly one second looks recoverable. Time destruction separately.
   The next actor-input timer showed 450 ms but its isolated copy took
   only 15 ms. Do not count that difference as another saving.
2. **Split the first screen from game initialization.** Give it a lightweight
   scene with no dependency on the full controller, provider or session shell.
   Offer genuine settings, folder selection and quit where their owners are
   ready. Preserve setup, recovery, focus and restart behavior. Keep the
   existing menu publication gate for play/load. Start the next preparation
   after first draw, work in bounded slices and test input during loading.
   A single deferred synchronous load will freeze the new screen. Measure
   first draw, first handled click, play enabled and first gameplay separately.
3. **Separate startup dependencies from gameplay.** Split formula registration
   and schemas from live session invocation. Extract plain creation validators
   from the draft runtime. Delay view implementations and session creation
   until required, keeping their content validation in the publication path.
   Measure the reachable script count and any new first-click stall. Preserve
   startup error recovery, including missing providers. The 7.86 s load is
   an affected span, not a promise of time saved.
4. **Build shipped baselines once.** First test a private typed entry path
   from the three large adapters into the same transactional registry. Avoid
   JSON round trips and redundant record/field copies. Preserve parsed numeric
   semantics, source tokens, diagnostics, corrections and unknown metadata.
   Keep installed and loose inputs on the checked path. Then assess a disposable
   versioned cache of validated shipped resources and indices for repeat
   launches. Match actual classic bytes, definitions, schemas, code/adapter
   versions and correction inputs. Keep it local, data-only and atomically
   replaceable. Rebuild safely on mismatch, corruption or interruption.
   Reapply mods and loose overrides, revalidate affected references and
   preserve fresh publication tickets and SAVE fingerprints. Never trust
   old committed state or deserialize executable objects from a cache.
5. **Reprofile remaining copying and item appearance checks.** Narrow
   validator projections with parity tests. Stage only touched records when
   applying small patches to large resources. Six small enemy visual files
   together took about 0.65 s. The registry deep-copies the previous resource
   on each operation. Isolate that cost before assigning a saving.
   [Item construction](../../../main_project/scripts/data/item_construction.gd)
   spent 0.842 s validating references and already deduplicates appearance
   tuples. Check the cost of individual classic reads before considering a
   checked archive index. Keep rejection of missing or invalid art.

For each increment compare like-for-like saved starts, exercise changed and
rejected inputs and confirm normal controls can still enter PH. Report any
cost moved to first play. Preserve source ownership, mod precedence,
detachment, locks and atomic rejection. Do not sum overlapping estimates.

## Evidence and limits

Run from repository root using `& ./main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360`.
This task's only root is
`main_project/tests/.runs/launch-audit-rendered-8c4a7eee52144fcbafe7638e906f57bd`.
It contains source identity, fixture results, wall markers, logs, diagnostic
scripts and outputs for rendered, branches, headless2, stages, edge and catalog.
The first off-tree headless probe missed explicit teardown and reported
retained resources. The corrected probe calls the normal shell cleanup and
passed. The existing headless certificate-store diagnostic remained.
No production code changed. All owned processes exited. Removed seven
reproducible shader caches and empty disposable directories after containment,
reparse and activity checks. Kept 54 files (267,452 logical bytes), including
isolated inputs and reports. No historical cleanup. Comprehensive verification,
broad sweeps and Windows exports remain deferred, awaiting explicit user
instruction and authorization.
