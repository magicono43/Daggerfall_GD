# PH polish 01 — active concealment frame cost

Issued assignment: [PH polish prompt](../handoffs/PH-POLISH-INVISIBILITY-PERFORMANCE-PROMPT.md).
Started **2026-12-11 07:51:01 EST**, HEAD
`54becaa0ebfd76fc1c3c0b2ec955a1d0dc471c98`. Initial user changes were the PH review
and untracked handoff; both are preserved. Applied diagnose-regression and the
implement-increment evidence workflow. Changes remain uncommitted.

Repair and focused validation completed **2026-12-11 08:11:28 EST**, elapsed
**20 minutes27 seconds**. Human feel review and the deferred gates below remain
open; this completes the assigned first repair, not the broader PH polish list.

## Issue and reproduced cause

User follow-up: cast from the start; walking the initial cave loses roughly
15–20 FPS. Real Explore PH, stock spellbook readiness/automatic self-casting and
actual magicka debits reproduce a **59.36 → 43.43 FPS** walking comparison with
Normal Invisibility. True Invisibility also loses throughput. The inactive and
active stationary cases differ too; removal returns toward the inactive cost.

`calendar_clock.ordinary()` called `timed_effects.before_time()` each physics
interval. Any surviving timed source caused `magic_actor_boundary(player)`, which
calls real MOVE `retry_activity()`. This prematurely flushed the normally batched
performed ground interval through CHAR every tick, including idle activity.
The calendar phase rose from about **0.14–0.15 ms to 1.46–1.51 ms/update**.
Family-counter queries were measured separately: approximately one current
observer query/update, about **0.04 ms/update**, not the dominant cost.

Git blame locates the unconditional barrier in `4ddcbd1` (December 9), before
the automap work. No old executable was run: the first historical bad revision
and the user's exact earlier onset remain unestablished.

## Repair and ownership

TIME supplies its already calculated ordinary endpoint to MAGIC. MAGIC still
finishes pending concealment cleanup, recipient retirement and condition
maintenance and rejects unfinished publication/recovery on every interval. Its
current owner deadline index determines whether this interval can expire/pulse
a spell or condition. With no due change, MOVE retains its normal bounded
batching. Due intervals retain the full current provider barrier before TIME
advances. Unspecified-endpoint callers retain the conservative full barrier.
Numeric publication, other source admission/removal paths, pending work and
actual provider dispatch are preserved.

TIME additionally revalidates current scope/content, provider generation and the
exact CORE interval/eligibility after preparation callbacks. No authorization is
cached across callbacks. No graphics, resolution, NPC, geometry, illusion rule,
RNG, effect duration, save format or native hydration change is made.

There is no new gameplay cache or processing record. Existing MAGIC deadline
indexes retain their current-state lifetime: update on source changes and
removal, rebuild on hydration, release on retirement. Opt-in utility query
timings belong only to the current DEV sample, reset between samples and clear
on retirement; they never enter SAVE. Measurement probes and render-time
collection release at course completion. Native SAVE still contains supported
current owner state and genuinely unfinished work only.

## Measurement conditions and results

Godot **4.7.2 stable ed1daf0bf**, Windows, Intel UHD 630, D3D12 Forward+;
1152×648 window/world viewport, stock settings, no mods and **42 actual resident
NPCs**. Full ordinary adapters, host physics, perception, movement, audio and
rendering remain active. Seed is the existing fixed 32 zero bytes; DATA opening
and pinned source inputs are recorded in each report/fixture/source identity.
The first development comparison retained CLI 60 FPS and VSync. The matched
before/after below uses CLI `-MaxFps 0` and process-local VSync off to expose
capacity; settings files are not modified and the original process VSync mode is
restored afterward.

The course steps backward briefly within the cave, then samples standing and
sixteen 250-ms W/S legs for each effect state. Walking samples travel about
18.3–18.4 m total within the same short cave corridor. Natural physics/render
scheduling causes sub-metre endpoint drift; positions, travel, clocks, samples
and active-source witnesses are retained. No teleport or fixed-render/physics
pacing is used. Paid casting and first-use work precede samples, with a further
0.5-second warm-up. Each source is explicitly removed through the real coordinator
and followed by an inactive sample.

| Condition | Before FPS | After FPS | Before median / p95 frame ms | After median / p95 frame ms |
| --- | ---: | ---: | ---: | ---: |
| Inactive, stationary | 64.40 | 64.17 | 14.58 / 20.93 | 14.42 / 24.32 |
| Inactive, walking | 59.36 | 59.64 | 15.49 / 26.72 | 15.27 / 26.29 |
| Normal, stationary | 55.97 | 64.17 | 16.38 / 28.69 | 14.81 / 20.54 |
| Normal, walking | 43.43 | 60.82 | 19.35 / 36.09 | 15.63 / 25.24 |
| True, stationary | 54.65 | 57.95 | 16.63 / 29.01 | 15.47 / 28.99 |
| True, walking | 51.69 | 60.45 | 17.28 / 30.22 | 15.65 / 25.27 |

Active calendar costs after repair are **0.14–0.15 ms/update**. Whole physics
updates before/after: Normal stationary 12.35/11.33 ms, walking 12.97/11.63 ms;
True stationary 12.40/11.88 ms, walking 12.49/11.73 ms. Script presentation
callbacks remain about 2.7–3.4 ms, with some ordinary active-source query cost.
World GPU measurements are real RenderingServer viewport timestamps: matched
inactive walking 9.33/9.40 ms, Normal walking 11.02/9.54 ms, True walking
10.40/9.54 ms. These overlap CPU work and must not be added to it. The integrated
GPU's variation does not independently establish a shader/transparency cause.

An additional eight-second-per-condition stationary check confirms calendar
cost stays 0.15–0.16 ms across activation/removal. It measures inactive 60.38,
Normal 56.26, removed Normal 63.65, True 57.28 and removed True 46.01 FPS;
world GPU time rises to 11.28 ms in that final inactive sample, from roughly
9.4–9.8 ms earlier. Therefore the principal forced-settlement cost is repaired,
but zero active-effect overhead, identical tails and a universal 60 FPS are not
claimed. Ordinary source/perception work and natural GPU/pacing variation remain.
No cumulative source growth was observed; removals restored the empty projection.

Raw distributions, phase/GPU summaries and reproducible summary script are in
`main_project/tests/.runs/ph-concealment-dev/{measurements.json,summarize.ps1}`.

## Focused coverage ledger

All roots below are under `main_project/tests/.runs/`. Launcher reports include
exact source/engine/input hashes, expected/actual checks and logs.

| Check / command | Result and exact root | Coverage / reuse limit |
| --- | --- | --- |
| `tools/review_ph_hud.ps1 -Mode rendered -Stage concealment-performance` | PASS36, `ph-hud-rendered-e987ef711a8f465bb14d78052b750e1e` | Initial capped development comparison; first walking sample reaches a different cave endpoint, so not the matched result table |
| Same, `-MaxFps 0`, original code | PASS36, `ph-hud-rendered-e42255ab2a994d638922ae989861022d` | Preserved original failure; six conditions plus removal comparators |
| Same, `-MaxFps 0`, repaired barrier | PASS36, `ph-hud-rendered-833e7b25427842deaed4c52505915472` | Matched table; later callback freshness guard preserves the successful no-due path; its rejected cases receive fresh small coverage |
| `tools/review_ph_hud.ps1 -Mode rendered -Stage concealment-stationary -MaxFps 0` | PASS29, `ph-hud-rendered-b32789b132cf411abb810c5870551e70` | Longer stationary uncertainty check, exact source-tier assertions, all current targets and source deadlines recorded |
| `Godot --headless --path main_project --script res://tests/timed_activity_boundary_cases.gd` | PASS37, `ph-concealment-dev/boundary-final-{engine,stdout}.log` | Actual TIME admission/MAGIC guard/index; no-due batching, exact/earlier/frozen/condition deadlines, pause, pending publication/condition recovery, failed/repeated provider settlement, cleanup callback scope/provider/eligibility retirement, removal/rebuild and diagnostic release; controlled collaborators do not prove rendered FPS |
| `tools/verify_magic_timed.ps1 -Mode headless -Stage retry` | PASS45, `magic-timed-headless-9513414e8fb5446e9afdec3de75316b3` | Real paid numeric source, lost intake/expiry acknowledgement, exact TIME retry, same interval/endpoints, no reroll/republication and release; before final callback freshness guard |
| `tools/verify_magic_utility.ps1 -Mode headless -Stage native` | PASS112, `magic-utility-headless-dfb6b4146667499baa321105175b6e80` | Real paid Normal/True/Chameleon overlap, offense, detector/mod queries and source removal; native snapshot/load preserves source/pool/practice/peace and performs no fresh application; changed relationship policy rejects; native hydration/index unchanged by later interval guard |
| `tools/verify_magic_timed.ps1 -Mode rendered -Stage retry` | PASS50, `magic-timed-rendered-5c400c7fd3e347618950a4c9add01ceb` | Fresh final-guard actual ordinary interval and due/retry consumer integration |

Development failures are retained, not counted as passing: the first smoke
`ph-hud-rendered-56fc9a9427614b0d853b99179db8a7a5` used an unauthorized test
removal requester (corrected to the real coordinator); the first small boundary
test omitted the controlled condition revision (fixed, engine-error guard used
for the final run). Native attempt
`magic-utility-headless-f676b854bca8497ea2022e36b0d58b63` stopped on missing
automap visit/index preparation. That fixture disables host physics, so the
ordinary first-physics map preparation never ran. The maintained native stage
now explicitly calls/checks `automap.ensure()` before acquiring its test hold;
the clean PASS112 rerun above retains every SAVE assertion.

Earlier spell/movement/lift/map evidence remains scoped to its actual versions.
This repair changes ordinary active-effect activity batching; previous ordinary
frame performance is superseded by this comparison. Casting rules, NPC counters,
motion solver, map, lift and native schemas are unchanged; unrelated courses and
exports are not rerun merely for shared filenames. No cold-process restore claim
is added by the same-process utility native check.

## Player review and remaining gates

1. Choose **Explore Privateer's Hold** and enable Show Framerate in settings.
2. Walk a short forward/back route in the starting cave and stop briefly.
3. Open the stock spellbook, ready **Invisibility**, then repeat while stationary
   and walking. Re-enter a fresh visit and repeat with **True Invisibility**.
4. Compare with the inactive baseline under the same settings. The substantial
   extra per-tick activity cost should be absent; human feel acceptance is yours.

Production changes: `scripts/magic/timed_effects.gd`,
`scripts/time/calendar_clock.gd`, and opt-in query diagnostics in
`scripts/magic/utility_effects.gd` (all under `main_project/`). Maintained checks:
`tests/timed_activity_boundary_cases.gd`, `tests/ph_concealment_performance.gd`,
the small `tests/ph_hud_cases.gd` dispatch and `tools/review_ph_hud.ps1` stages,
plus native fixture preparation in `tests/magic_utility_cases.gd`.

No whole PH row, parent IMP, milestone or human acceptance is closed.
Comprehensive qualification, broader regression/performance/platform/corpus
matrices and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization for their specific scope**.

Removed **15 exact cache directories /36 files /4,909,440 logical bytes** from
nine owned inactive runtime roots after all owned launchers returned, an ordinary
process check found no active Godot, and strict containment/no-reparse checks
passed. All71 root-level reports/identities/logs/captures passed preservation
hashes. The nine roots retain180 files /21,032,238 logical bytes, including raw
frame samples and unique mod/settings/native inputs. Separate compact diagnostic
scripts, baseline source snapshots, summaries and audits are in
`ph-concealment-dev`; `cleanup-plan.json` and `cleanup-result.json` name every
target and result. No copied project, full build or export was created or
retained. Older roots and ordinary player/reference/classic data were untouched;
global storage and allocated savings were not measured.
