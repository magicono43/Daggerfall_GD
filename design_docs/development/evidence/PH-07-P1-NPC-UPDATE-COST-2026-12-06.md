# PH-07 P1 — focused NPC update cost repair

Started 2026-12-06 **15:55:33 EST**, against uncommitted P1 work at HEAD
`372e61949c8b40364495c3ac7213272bb0e1e6de`. The user's follow-up authorizes
investigation and reduction of the roughly 49 ms cost while preserving gameplay,
with focused measurements/checks. Comprehensive verification and exports remain
deferred. Initial estimate: 1–2 hours; narrowed to another 20–35 minutes after the
causes and matching active trace were established. Existing work is preserved;
changes remain uncommitted.

Completed **2026-12-06 16:21:50 EST**, approximately **26 minutes elapsed**.
The focused repair and checks are complete; user review and the explicitly
deferred broader gates below remain open.

## Cause and repair

The [P1 measurement](PH-07-P1-2026-12-06.md) was a full 32-enemy host physics
update, not 49 ms for each NPC or a measured rendered frame. Fresh matching
headless courses reproduced about 53 ms per update. Sensing consumed about 29 ms,
enemy COMBAT 8.5 ms and NPC movement 11 ms. Frequent point queries repeatedly
constructed projections whose fields their callers discarded, repeated the same
pure WORLD/ITEM check within one provider invocation, resolved the same physics
space twice per pose, and cast rays even when published ranges made that channel
irrelevant.

The repair stays at those owners:

- CHAR's encounter/perception capabilities share its current actor guard and read
  their own required facts directly. The full vital projection retains its shape
  and detachment contract; narrow reads no longer copy pools/limits/units first.
- LOC adds a detached, current `geometry_context` version projection. WORLD's
  geometry point query uses it instead of the larger entry/readiness projection.
  The location subclass's binding/doorway additions do not affect those fields.
- The ordinary encounter provider checks shared WORLD/ITEM context once per pair
  of synchronous, callback-free CHAR reads. The context belongs to that invocation
  only; it is not reused after another provider call or tick. Its visit supplies
  the existing context result without a third WORLD query.
- MOVE resolves the same current physics space once within each sensory pose
  query. Body/world/ticket checks and detached pose fields are preserved.
- During actual observation, sensing requests a visual ray when current sight
  range/cone or Stealth range can use it, and an acoustic ray within hearing
  range. LOC still checks the current geometry and bounded endpoints when a ray
  has no opportunity, returning no positive clue. Raw geometry/score queries keep
  complete rays. Within Stealth range the visual obstruction check always runs,
  including outside the sight cone. Hearing still uses current door exclusions
  and real walls. All context/relationship callbacks, clocks, actor ordering,
  targeting, memory, settings, rolls and retry delivery retain their ordering.

No cross-tick actor/relationship/geometry cache, processing history or new SAVE
state is introduced. The point results serve the current caller and are released
with its stack; the maintained test trace is isolated verification evidence.
Settled native formats and the full-height-before-capture boundary remain as in
P1. Remaining cost is still material; these results establish a reduction, not
60 FPS, an acceptable budget or platform/export readiness.

## Measurement method

Godot **4.7.2 stable official ed1daf0bf**, Windows, complete current production
adapter composition and actual five-block Privateer's Hold data, 32 live enemies,
fixed 32-zero-byte seed, DATA opening clock and 0.05-second eligible manual ticks.
Each command has isolated storage, source identities and guarded read-only classic
inputs. No competing engine/build/test workload runs during timed measurements.
The measurement wraps the actual host `_physics_process`; it excludes frame
waiting, preparation, native capture, point microbenchmarks and post-tick portable
trace construction. Phase timers are the existing last-update diagnostics.

The trace includes all 32 NPCs' current sensing tracks/targets, movement, attack
cadence, physical poses/shapes, CHAR vitals and RNG state, normalized only through
the existing native vector/session/content portability rules. Comparisons require
exact equality, not statistical similarity or a weakened gameplay assertion.

The ordinary opening scene supplies the comparable baseline. The active course
uses the existing upper-hall review entry/outfit, equips through stock inventory
handlers and walks a real source route to `enemy-2`; enemies are not relocated.
Active observation and actual NPC movement are asserted. A narrow A/B helper
restored exactly seven original production files, verified against the original
run's hashes, for the reference command, then restored all optimized inputs byte
for byte in `finally`. Its reference probe omits only checks for the new query
API; fixed input, walking and trace remain the same. Both identities are retained.

## Focused results

Reports are under `main_project/tests/.runs/`; root suffixes below identify exact
`ph-population-headless-…` or `ph-population-rendered-…` directories.

| Course | Before | After | Evidence |
| --- | ---: | ---: | --- |
| Ordinary opening, 32 ticks | 52.938 ms/update | 38.687 ms/update in first optimized probe | `28ab94670e67448bb32f7445e29ba876` / `45e98584b55d49b2861a22287bdd4c1e`; exact trace equality |
| Active source encounter, 32 ticks | 56.817 ms/update | 41.069 ms/update | `5d66ecfd07e64cd7b2cab8dae37340fa` (245 reference assertions) / `5655fdf86c904b42a220acf0b7b4ddbb` (617 assertions); exact trace equality |

Final maintained repeats measured **37.587 ms/update** in the opening course
(`130138bee95a4a9fa4fae5a9af35b640`, 612 assertions) and **40.688 ms/update** in
the active course (`3c578b4fe9254bb3b9f842618b8ed127`, 617 assertions). Both
launchers' `trace-comparison.json` receipts require byte-identical original and
current 32-tick gameplay/RNG traces. These are **29.0% and 28.4% reductions** in
the comparable whole update. For the opening course, sensing fell from 29.019 to
17.463 ms, enemy COMBAT from 8.523 to 7.596 ms and NPC movement from 11.093 to
8.333 ms per update; the whole-update total also includes player/calendar/input/
presentation work.

| Additional focused check | Actual result | Exact evidence root/log |
| --- | --- | --- |
| Published loose mod ranges/cone; raw/pruned geometry, stale scope/ticket, malformed endpoint, detached version projections | 613 headless assertions pass; actual applied values 6.5/70/2.25 metres and 60 degrees | `ph-population-headless-7dfd6cf6e0c841fa85739d27b18a4a02` |
| Actual ordinary open/bash, occlusion/acoustics, pause, stale and lost-ack retry | 263 headless assertions pass | `ph-population-headless-6d755663b3a54349a2e7917723c4968e` |
| Stealth award/retry/lifetime and native sensing boundary | 72 assertions pass, zero failures, exit 0 | `ph-population-cost-dev/stealth-lifetime.log` |
| Independent rendered native continuation with the existing P1 living writer | 237 assertions pass; actual D3D12 Forward+ display | `ph-population-rendered-6b49fc306a7242f1a64a72339f05372c`, source `ph-population-rendered-e1a561f22dfc477f89b59b36d64f4079` |

Only the lightweight Stealth course overlapped the door course. No timing claim
uses that concurrent door run; all performance courses ran alone. The benign
host root-certificate diagnostic remains the existing launcher allowlist entry;
no script errors occurred.

The first narrow-projection-only probe (`b4acf096dc0f4e14b3a272704dd25c97`)
measured 41.367 ms/update with exact trace equality, before the range/pose changes.
Before/after microbenchmarks showed 128 ordinary perception-context callbacks
fall from 16,203 to 5,798 microseconds and WORLD context queries from 3,198 to
1,582 microseconds at that intermediate repair. These microbenchmarks identify
cost; the production update measurements establish its combined effect.

The first active fixture (`7cd8df99b9184430902adf3015dfffc7`) failed its two
explicit awareness/movement assertions because a survey landing alone did not
establish an encounter. The corrected fixture walks the existing real route;
the assertions remain required. The initial profiling probe (`57f68cdbd3a64155a6f20ce8587dfe96`)
was refined to read live vitals rather than attempting an ungated native CHAR
capture. Its timing is retained; gameplay equivalence uses the corrected traces.

## Reproduction and maintained coverage

`tests/ph_population_performance_cases.gd` runs through the ordinary startup and
population course. In addition to fixed update timing/trace, it checks current
and stale CHAR projections, detached LOC versions, stale geometry and malformed
endpoints even when rays are omitted, and raw-versus-pruned geometry for every
live actor. An active course requires real observation/movement. A loose DATA
override course uses distinct sight/hearing/Stealth ranges and cone to exercise
published mod values. Existing controlled sensory/Stealth fixtures accept the
extended internal geometry query signature.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance `
  -BaselineRun main_project/tests/.runs/ph-population-headless-28ab94670e67448bb32f7445e29ba876
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-active `
  -BaselineRun main_project/tests/.runs/ph-population-headless-5d66ecfd07e64cd7b2cab8dae37340fa
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus performance-mod
```

The launcher verifies a retained baseline's unchanged trace hash and compares the
entire new trace, writing `trace-comparison.json`. Baselines are read-only inputs.
The A/B restoration helper under `tests/.runs/ph-population-cost-dev/` is guarded,
non-idempotent execution evidence, not a general implementation tool.

## Changed surfaces and cleanup

Production changes are limited to `scripts/char/actor_state.gd`,
`scripts/loc/dungeon_assembly.gd`, `scripts/world/local_session.gd`,
`scripts/session/m2_encounter_facts.gd`, `scripts/move/{actor_placement,placement_authority}.gd`
and `scripts/npc/sensing.gd`. Startup adds only fixture routing. Maintained coverage
adds the performance course and baseline comparison launcher option; the two
controlled fixtures accept the added internal geometry-query parameter.
The sensing contract, this evidence and the linked task/P1 progress record describe
the repair. Content, gameplay tuning, native formats, adapters and toolchains are
unchanged by this follow-up.

All 12 exact follow-up run roots are inactive and compacted. Launcher/manual
cleanup removed **85 files /3,486,643 logical bytes** and independently verified
**78 recovery entries**. Unique inputs, original failure, traces, source snapshots,
logs and captures remain, about 38 MB total. No copied project/full build/export
was created or retained. Exact root/ancestor/descendant containment, no-reparse
checks, ordinary engine/decoder inactivity and archive/member hashes guarded
native PowerShell deletion. Earlier P1 roots and player/external/reference/base
data were untouched; allocated bytes were not measured. See
`ph-population-cost-dev/{manual-compaction,ab-source-guards,final-verification}.json`.

Independent verification checked all seven restored optimized production files,
460 final runtime input hashes, both extra controlled fixture hashes, engine
hashes, exact trace hashes and the named recovery archives. HEAD remains the
starting commit. `git diff --check` passes. This source/evidence audit is limited
to the changed inputs and exact owned roots.

## Scope and deferred gates

This is a focused performance repair to the existing P1 composition. PH row,
parent and milestone acceptance statuses are unchanged. Bounded P1 user review
and general balance/traversal gates remain open.
Comprehensive feature/project qualification, broad regression/integration/stress/
corpus/performance/platform matrices and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization** for the named
scope. Original P1 unsupported capabilities and other disclosed limits remain.
