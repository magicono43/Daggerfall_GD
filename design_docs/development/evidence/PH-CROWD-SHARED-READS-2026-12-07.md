# Shared crowd reads and current capsule lookup — 2026-12-07

## Scope and identity

The user authorized the previously recommended movement/perception shared-read
optimization and related occupancy work, before any release-build comparison.
Started **11:19:03 EST**. Initially clean HEAD
`72edb68bd4afedba82e8ee07c673c201f7cb7adc` contains the preceding motor/timing
delivery. Godot 4.7.2 stable `ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630;
complete current adapters, real five-block Privateer's Hold, disposable declared
four/five-rat source markers and isolated storage. No external/classic/reference/
base data edits. No new libraries, native code/toolchain, gameplay tuning or
implementation selector. Changes remain uncommitted; no parent readiness change.
Applied implement-increment for scoped qualification and the deferred ledger.

## Implementation and lifetime

Production paths are `scripts/npc/{sensing,movement}.gd`,
`scripts/move/actor_placement.gd`, `scripts/char/actor_state.gd`,
`scripts/loc/dungeon_assembly.gd`, `scripts/world/local_session.gd` and
`scripts/session/m2_encounter_facts.gd`, all under `main_project/`. Maintained
tests, launcher source guards and the affected contracts/task evidence accompany
the change.

NPC optionally consumes pure `perception_pairs` from an explicitly opted-in
provider that also supports ordinary pure pairs. The stock provider resolves
shared WORLD/ITEM/player facts once, independently checking each observer.
The consumer validates nested results and current actor eligibility, keeps each
observer's continuous geometry, and reuses target actor/pose reads only in the
same callback-free observation loop and current layout. Provider callbacks,
Stealth formula calls, binding/retirement and geometry generation fence reuse;
remaining prepared data is discarded and ordinary pairs reread. A valid sampled
observer pose supplies prediction preparation where no callback intervened.
Broader target domains, retaliation and providers without the capability retain
their established paths. The API introduces no 64-observer cap or new setting.

Movement joins current NPC, CHAR living/definition/progression and narrow sensing
facts without obtaining the same binding repeatedly. Its immediate definition
lookup reuses the already checked actor before any callback; future handoffs still
read current intent/restrictions. LOC supplies compact current environment facts;
WORLD can compare the current layout binding without returning a copied ticket.
Existing full projection APIs and definition/mod precedence remain.

MOVE's derived 2 m spatial lookup replaces repeated whole-roster scans for small
capsule queries. It narrows candidate IDs only: exact current capsule separation,
margins, scope/layout checks and blocking layers are unchanged. Publication is
synchronous with body construction, native reconstruction, motion and clearance.
Death drops blocking bucket entries; removal/tree retirement release both maps.
Large queries or incomplete controlled indexes use the complete registry.

NPC's shared facts exist only to finish the synchronous observation loop and
release on invalidation/return. Compact query outputs are detached current facts
used by the immediate caller, not reusable authorizations. MOVE's index exists
only while its bodies need current collision lookup; it stores current spatial
membership, never paths/history. Neither is native SAVE data. Hydration rebuilds
the index through ordinary body construction; formats, supported current pursuit/
decision facts, full-height and unfinished-work SAVE boundaries remain unchanged.
Continuous physics/sight, prediction/tactic cadence, RNG decisions, attack and
contact restrictions, source identities, possession and corpse behavior remain.

## Measurements

Fresh unprofiled baselines use roots
`ph-population-rendered-89e060cbf94640a3ad4b2fc330c23d50` (four) and
`ph-population-rendered-e95286c76447439b92891d71292adc06` (five), both 76 assertions.
They use the same established 20-second running orbit after three seconds warmup,
60 Hz physics, normal engine scheduling/VSync and full 34/35-resident composition.
The user route/crowd is not claimed to be identical to this controlled course.

| Pursuers | FPS before → after | Whole physics ms before → after | NPC MOVE ms before → after | Sensing ms before → after |
| --- | ---: | ---: | ---: | ---: |
| Four rats | 50.16 → 58.39 | 12.324 → 11.397 | 3.583 → 3.180 | 3.060 → 2.840 |
| Five rats | 32.53 → 47.64 | 13.625 → 12.451 | 4.548 → 3.811 | 3.382 → 3.199 |

Milliseconds are arithmetic means per physics update for the entire scene/phase,
not each enemy. FPS is 1,000,000 / mean rendered inter-frame microseconds. The
final after roots are `ph-population-rendered-2170d0a566af4b89b44970b6d115c2e9`
and `ph-population-rendered-fbf3ffee615c40f9a47ef232c789f201`, both 76 assertions.
Player travel remains about 70.9 m. Average physics steps per draw fall
1.195→1.027 (four) and 1.845→1.259 (five), explaining why the FPS improvement
exceeds the proportional per-update reduction. These are scoped development
measurements, not confidence intervals or guaranteed playtest performance.
Preliminary after runs reached 59.87/47.82 FPS; final results above are retained
instead of choosing the highest. The final five-rat room capture was reviewed.

Separate before/after function profiles (1207/1204 physics updates) confirm fewer
repeated reads: NPC `sensory_actor` calls 51,935→33,585, `movement_actor`
21,050→14,883, construction `operation_current` 112,727→94,204 and LOC `_view`
142,857→132,310. Player `ground_route_clear` total profiled time falls
0.632→0.062 seconds across about 7,400 calls, including its narrower lookup.
These instrumented times include profiler overhead and are diagnostic only;
their FPS is excluded. Higher rendered frame count can increase presentation
pose reads, so not every function count is expected to decline. The after
debugger capture explicitly classifies 401 static script warnings and one known
machine certificate-store error; no other non-warning error is present.

## Focused checks and deferred ledger

| Focused check | Result and exact `.runs` root |
| --- | --- |
| Final five-rat controlled witness | 79 assertions; `ph-population-rendered-93460d1ffb57493fa665bad98210f686` |
| Fresh skeleton kill, failed-preparation recovery, empty remains, current native writer | 319 assertions; `ph-population-rendered-79bf17228fd14f33924b3eb960f1b04a` |
| Independent cold reader of that writer | 230 assertions; `ph-population-headless-03f5f1d75367481aaa452d93c6251823` |
| Actual unlocked/locked doors, bash/retry/release | 280 assertions; `ph-population-rendered-15399630490c44fc9d0f061e03966da1` |
| Eleven final headless boundary suites | 352 checks; `ph-crowd-reads-dev/focused-unit-results.json` |
| Independent rendered occupancy suite | 17 checks; `ph-crowd-reads-dev/npc_occupancy_index_cases-rendered.log` |

The final five-rat witness has byte-identical player/NPC pose, sensory memory,
movement/combat state and RNG trace hashes plus final activity/RNG state against
the before root `ph-population-rendered-15c6ae14892143a5bb8b3b2df98f29d1`.
It retains all 35 resident bodies. This is exact evidence for that controlled
input/time course, not all possible encounters. The first intermediate witness
also passed, root `ph-population-rendered-44546fea5d3f48e59226a0b011cb82fe`.

Maintained tests cover actual stock provider batch/media consumption, fresh
WORLD/ITEM/CHAR/LOC facts, callback invalidation and immediate release, real
Stealth formula invalidation/practice/RNG/native continuation, ordinary-provider
fallback, broader relationships, invalid batches, live/dead/unsupported actors,
scope/definition/layout rejection, mod-sized batches beyond 64, current native
facts and exact capsule occupancy across motion, clearance, nonblocking death and
removal. One old controlled Stealth roster needed the already-existing readonly
ticket argument; private fixture overrides gained the added optional parameters.
Their assertions were preserved. Final logs contain no script errors or leaks;
the known certificate-store warning is retained and excluded from product errors.

The old skeleton test driver stalled outside striking distance, failing the
death assertion after 240 attempts in root
`ph-population-rendered-774d3436271543f9b68fa6557579fa6c`. A bounded original-HEAD
comparison, root `ph-population-rendered-47e8de85548d4a14b3628315f012fdbd`, timed out
after 90 seconds/89 attempts with the identical player/enemy positions, 17 contacts
and no skeletal damage. This reproduces the stall before this optimization. Exact
snapshots were restored in `finally` and all current runtime hashes verified.
The scripted player now approaches to 1.65–1.8 m through normal movement. The
first corrected death course killed normally but still tried empty-remains Activate
from outside inspection range (two assertions failed in root
`ph-population-rendered-a4542ff204a94386a7d0ad9a3611114b`). A bounded ordinary walk
into inspection range completes the current driver. No enemy statistics, game
reach/AI policy, health, loot or original death/interaction/save assertion changed;
one explicit approach assertion was added. All original failures are retained.

All runtime inputs in final timing/witness/profile runs match delivery. Their
only later input difference is the dormant skeleton `types` fixture controller;
that branch does not execute in these courses. Its original hash is checked
against HEAD, and the isolated controller diff is recorded. Fresh writer/reader/
door runs match all 498 current input hashes. Engine, effective source records,
classic inputs and original room block match across before/after runs. No broad
requalification was repeated merely because the unrelated fixture driver changed.

DEV keeps exact roots, initial source snapshots, restored-current hashes, source/
trace/log/performance audit and profiler diagnostics. Cleanup verified 17 inactive
owned roots, removed 298 disposable files /21,497,012 logical bytes, verified 183
recovery members and 368 retained evidence hashes. Thirty large JSON files retain
identical bytes/paths under transparent NTFS compression (105,263,050 logical
bytes; allocated savings unmeasured). No copied project/full build/export was
created or retained. Exact containment/no-reparse, ordinary engine inactivity and
archive checks guarded cleanup; real player data, unrelated roots and external
inputs were excluded. See `ph-crowd-reads-dev/final-verification.json` and the
[cleanup ledger](../RUN_ARTIFACT_CLEANUP.md).

Comprehensive NPC/PH/project qualification, broad geometry/locomotion/platform
coverage, Windows debug/release exports, release-versus-debug comparisons and
human acceptance remain **deferred, awaiting explicit user instruction and
authorization**. The preceding sustained giant-stair crowd benchmark limitation
remains open; this increment does not claim to close it or establish general
steady 60 FPS with five enemies. No broad gate is waived or counted as passing.

Implementation and focused execution completed **12:05:13 EST**, 2026-12-07;
elapsed **46 minutes 10 seconds**. Source/trace/log/recovery audit and
`git diff --check` pass. HEAD remains unchanged; all work is uncommitted.
