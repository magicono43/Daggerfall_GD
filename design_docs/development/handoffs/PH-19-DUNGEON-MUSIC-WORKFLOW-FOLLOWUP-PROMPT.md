# PH-19 dungeon music · Follow-up to the third Point 7 review

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Implement and verify points 1–5 in order.** This is a repair and measurement
assignment. Keep the event-driven music requester and background MIDI preparation
unless measurements show a concrete need to change them. Leave the next Sol trial
to the user.

## Starting point

- Follow [AGENTS.md](../../../AGENTS.md), including EST timing and verification
  limits. Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md),
  [review-performance](../../../.agents/skills/review-performance/SKILL.md) and
  [Performance engineering](../PERFORMANCE_ENGINEERING.md). Check status, history
  and any later work before editing. Preserve user changes.
- Sol's change was `263bb7f..39a687a`. Read the [delivery evidence](../evidence/PH-19-DUNGEON-MUSIC-2026-12-13.md)
  and [music contract](../../../main_project/scripts/av/DUNGEON_MUSIC.md).
  The review at `design_docs/development/evidence/PH-19-DUNGEON-MUSIC-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md`
  was local and untracked at handoff. Read and preserve it if available.
  The steps below stand on their own. Verify source predictions with small
  reproducers before repairing them. Resume at the first unfinished point.
- Consult the relevant sections of [IMP-035](../tasks/IMP-035.md),
  [IMP-008](../tasks/IMP-008.md), [IMP-005](../tasks/IMP-005.md) and
  [IMP-003](../tasks/IMP-003.md). Follow [DATA-003](../../design/systems/DATA/DATA-003.md),
  [DATA-023](../../design/systems/DATA/DATA-023.md), [AV-011](../../design/systems/AV/AV-011.md),
  [AV-012](../../design/systems/AV/AV-012.md) and applicable
  [GAD-03/04/10/11/12 decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- Paths to code below start at `main_project/`. Run PowerShell 7 examples
  from the repository root. Keep a compact evidence ledger as you go. If a
  dependency blocks a step, record the gap and continue independent work.

## 1. Restore and measure startup caching

The generator digest in `scripts/data/shipped_cache.gd` still began with
`400782c9` after changes to `classic_access.gd` and `layout_inputs.gd`.
The reviewed tree computed `16a85598…`. This disables both reads and writes
for geography and layout on otherwise qualified launches. Recompute against
the current tree. Never copy a digest from this prompt.

1. Before editing, check the ten inputs, actual eligibility and missing metrics.
   The retained headless stock run at
   `main_project/tests/.runs/launch-audit-headless-52d3a898fcb248b988d1bba15b75e8f2/stock-result.json`
   passed with an empty cache report. If available, inspect it offline with
   `& ./main_project/tools/show_publication.ps1 $resultPath -AsObject`.
   Expect an incomplete observation. Reproduce with headless stock if needed.
   Keep an uncached preparation measurement with its source and configuration.
2. Follow [Shipped baselines](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md#shipped-baselines).
   Run the first command below **before** updating any trust anchor. Check
   fresh versus canonical publication, provenance, SAVE, indexes and override
   behavior. Inspect encoder digests, packet lengths and SHA-256 values.
   Investigate differences. Update only justified pins after qualification.
   Preserve all integrity checks, safe fallback and the first-candidate rule.
3. Run the cache stage after repair. Require independent hits, corruption and
   failed-write recovery, unaffected layout reuse and current mod/loose winners.
   Then measure the rendered launch path without competing jobs.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage baselines
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage cache
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage timing -CapturePerformance
```

Use the timing stage's `saved` and `saved-miss` as a **same-build cache
experiment**. Verify the same direct-menu route, stock content and playable
outcome. Report preparation, time to menu and first PH draw with units and
sample counts. Separate engine times from 50 ms process polling. This estimates
the value of reuse. A miss can also write a packet, unlike a disabled cache.
Keep the new fresh and saved profiles as baselines. Only compare matching
stages, inputs and cache states across builds with `compare_performance.ps1`.
Never weaken the launch assertions to obtain a passing pre-repair profile.

## 2. Repair the shared reference validation test

In `tests/catalog_projection_cases.gd`, `fault()` has no negative case for
`av.dungeon-music`. Start with the smallest failing case. Introduce a
well-formed but unresolved music target on a detached copy, with attributable
field provenance. Verify matching full and narrow validator diagnostics,
the expected provider/token, unchanged authoritative content, valid index
parity and recovery on valid input. Keep all existing cases.

Reconcile the domain and assertion expectations in the fixture and launcher
against actual coverage. The review predicted 15 adapters and 93 assertions
before additional checks. Derive the final values from the exercised cases.
Run the affected course after the focused checks pass.

```powershell
& ./main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage projections
```

## 3. Fix music continuity, mod recovery and mute verification

Use `tests/ph_dungeon_music_cases.gd` and the production owners. Reproduce and
cover each boundary. Batch the fixes before the affected integration routes.

- **Rapid return.** In `scripts/av/dungeon_music.gd`, trace `_refresh` through
  selection, `_play` and the handoff in `music_playback.gd`. With long fixed
  recordings and five-second prompt fades, start A at full gain, then request
  B → C → A one second apart. The three-voice guard can block reuse of A while
  it is still audible. Retarget from the current mix immediately. Assert A's
  ID and cursor continue, gain is continuous, admissions stay at three and
  the other voices retire. Keep the cap for genuinely new voices. Retain only
  the current pending selection needed to finish a switch, without rerolling.
  Release it on fulfillment, supersession or retirement. Preserve boundary
  switches, pause, fallback, cancellation and stale callback rejection.
- **Mod recovery.** Trace `scripts/data/dungeon_music_policy.gd` through
  `definition_registry.gd`. Have package A replace `playlists` with a valid
  theme omitting required `dungeon`, then B make an unrelated valid edit.
  Require the final rejection to identify A's actual file and omission token.
  Exercise explicit omission and clean rebuild retaining B. Also allow a
  later valid contribution to restore the default before final validation.
  Preserve package and loose precedence and atomic publication.
- **Mute.** Make `_energy` report sample availability. Require fresh nonempty
  rendered mixer windows for audible and muted assertions. An empty capture
  must fail the measurement. Preserve cursor, identity, gain and mute behavior.

Use the existing launcher for relevant checks. Add short selectable cases
where a current stage cannot isolate the failure.

```powershell
& ./main_project/tools/verify_ph_dungeon_music.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_ph_dungeon_music.ps1 -Mode rendered -Stage mod
& ./main_project/tools/verify_ph_dungeon_music.ps1 -Mode rendered -Stage stock
```

Reuse valid evidence for unaffected behavior. Other existing stages are
`invalid`, `fallback` and `restore`. Rerun affected ones, including rendered
`restore` for changes affecting native continuation. It runs a writer and a
separate reader. Verify restored WORLD context selects music anew. Preferences
remain outside SAVE. Voices, cursor, fades and pending work remain transient.

## 4. Measure real playback, then optimize demonstrated costs

Use focused, bounded, opt-in measurements in the music fixture. Record the
post-repair baseline **before** optimizing. The prior rendered worker took
roughly one second on stock entry. That is neither a measured main-thread
stall nor a time to first sound. The old stock fixture preconverts all 15
songs and moves after admission. Keep that coverage separate from cold entry.

- Exercise real Explore PH entry without warming the score first. Compare first
  and repeat entry, documenting cache and bank state. Measure ready to handled
  movement while preparation is outstanding, ready to first nonzero music mix,
  slow draw intervals, preparation, final admission, cancellation and release.
  Distinguish ordinary launch from the fixture's synchronous setup.
- Vary one to three concurrent MIDI voices via interrupted fades with different
  logical IDs for the same score. Hold scene, bank, mixer rate, pacing and
  cache state fixed. Confirm actual overlap. Sample main-thread `_pump` time,
  submitted frames, skips, mix output and process private bytes before,
  during and after release. Check mute, pause and settled title work. Separate
  measured memory from estimates of native bank copies.
- Check a larger supported MIDI replacement for main-thread copying before
  worker dispatch in `scripts/data/media_replacements.gd`. If costly, compare
  a narrower detached read against existing behavior. Keep validation,
  captured bank identity, ownership and lifetime intact.

Fix avoidable costs within scope and repeat the same comparison, or document
why the current approach should stay. Compare viable alternatives and their
growth and release costs before architectural changes. Keep real and controlled
contexts distinct. Avoid global instrumentation and speculative rewrites.

## 5. Catch both shared regressions in the stock check

Strengthen the existing headless stock path in `tests/launch_audit.gd`,
`tests/stock_composition.gd` and its launcher as appropriate.

- On the qualified configuration require explicit cache observations for
  both domains. Accept an ordinary cold miss. Diagnose absent metrics and a
  mismatched generator pin distinctly. Keep legitimate unsupported environments
  and safe runtime fallback intact. Never auto-update pins or expectations.
- Compare the set of domains declaring `reference_projection` with the actual
  negative cases from point 2. Share the case definitions so the lists cannot
  drift. Name uncovered or stale domains. Keep full validation in its focused
  stage and the routine stock check cheap.
- Prove both guards detect controlled faults with isolated inputs, including
  missing coverage with unchanged counts. Keep the existing MAGIC fixture
  checks and resource-rename test. Track new fixture dependencies in the
  launcher's identity record. Test the corrected inputs and confirm the
  offline reader sees both cache entries.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
# Set $run to the stock directory printed above.
& ./main_project/tools/show_publication.ps1 "$run/stock-result.json" -AsObject
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage compatibility
```

## Delivery

Keep changes focused. Leave AGENTS.md, skills, the performance guide, Point 7
rubric and prior trial records unchanged. Update affected contracts and task
links. Add a dated follow-up under `design_docs/development/evidence/` with
the five outcomes, measurements, exact run roots, relevant input identities,
evidence reuse and remaining gaps. Requalify any later edits that invalidate
the cache pins or earlier checks. Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md)
for this task's own inactive outputs only.

No comprehensive checkpoint, broad sweep, Windows exports, expanded music
settings or other environments. Leave human listening, real cross-setting
travel and parent or milestone acceptance open. Leave changes uncommitted.
Return a short summary in order, highlighting measured launch and playback
effects, unresolved risks and a brief in-game listening check for the user.
