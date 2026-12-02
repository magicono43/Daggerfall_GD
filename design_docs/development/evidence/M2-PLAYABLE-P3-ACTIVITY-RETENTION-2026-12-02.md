# P3 ordinary-play activity retention repair

User reported a freeze while fighting near the log, with screenshot
`C:/Users/Kirk/Desktop/2026-12-02_15-03.png` showing
“CHAR activity retention/revision requires settlement boundary.” Started
**2026-12-02 15:05:23 EST (UTC−05:00)**. Repair and focused verification are complete; P3 human acceptance remains open. Existing user work and acceptance
history are preserved, with changes uncommitted. No comprehensive/export gate.

## Cause and original reproduction

The exact message is MOVE's guard against 4,096 retained CHAR activity receipts
(or a near-exhausted revision high-water). The production local TIME bridge also
retained at most 4,096 performed-work proofs. Neither owner had an implemented
acknowledged retirement path. These guards existed before P3; live combat adds
frequent legitimate actor-write settlement boundaries and exposes the limit.
The user's exact runtime count was not captured, but the same error was reproduced
at exactly 4,096 through real M2 entry, physical intervals and CHAR settlement;
no log position or pathfinding failure was necessary. This does not independently
diagnose the user's missed attacks.

Original failed run:
`.runs/m2-persistence-headless-4397e18879914cf5a1a19f3a11dab8cf`, **18 assertions,
two failed**. The selected test attempted 4,200 actual 0.001 s eligible intervals
and forced ordinary ground settlement through the existing owner interface after
each. It stopped at 4,096 with CHAR count/TIME proofs both 4,096 and the exact
reported message. No receipt/count/health/pose was edited to reach capacity.
The dense settlements reproduce the responsible boundary without requiring a
long physical-device combat session or a guessed AI location.

## Owner repair

- MOVE retains performed custody until exact CHAR result and TIME acknowledgement
  succeed. TIME verifies the actual narrow CHAR receipt and retires that performed
  proof. Changed acknowledgements, wrong owners and stale scope reject.
- At 256 retained receipts (at most 256 retired per step), CHAR can summarize acknowledged ordinary ground
  segments into `activity-retention-v2` /`ground-activity-checkpoint-v1`. The latest
  exact receipt, all movement events, depletion receipts, exhaustion obligations
  and pending work remain. Captured cadence/RNG/physical combat histories are not
  cleared. No cost, skill practice, remainder, clock or pose is changed.
- The summary retains elapsed totals, arithmetic/practice checkpoint, retired
  count, operation high-water and a chained SHA256 digest. Old missing operations
  below the closed high-water reject as `retired_activity`; retained exact retries
  still return their original result. Changed intent cannot become a new charge.
- Native validation accepts old v1 and explicit v2, validates the checkpoint and
  remaining arithmetic, and cross-checks the closed serial against saved TIME.
  Exact saved owner state restores before any resumed gameplay. A one-use actual
  restored-clock acknowledgement permits an older settled ledger to checkpoint
  on resume, without pretending unresolved physical work was acknowledged.
- A bounded derived receipt-hash index spreads digest preparation across normal
  commits and rebuilds from actual restored CHAR records under cover. It is not
  serialized authority, and retires with its scope/removed receipts. Runtime
  checkpointing does not rerun the complete native-input arithmetic replay.

This is an owner-defined acknowledgement/retirement protocol, not a larger cap,
debug-log deletion, a SAVE workaround or an idle-AI downgrade. Other event,
exhaustion, combat and revision bounds retain their original semantics; no general
unbounded-session or full M2 qualification is claimed.

## Focused selections and development evidence

`main_project/tools/verify_m2_persistence.ps1 -Mode headless|rendered -EncounterRetention`
is independently callable and runs an actual writer, normal exit and cold reader.
Full production adapters, unchanged Explorer/rat, fixed seed, controlled eligible
time/input, actual physics and isolated storage. The reader reuses normal P3 owner
comparison/continuation/jump/second-save/load checks with shipped appearance.

Superseded diagnostics (exact roots have prefix `.runs/m2-persistence-`):

| Root suffix | Actual result / follow-up |
| --- | --- |
| `headless-1c6884f471ed48e0bb25e6927e75a457` | Initial repair passes 18 sustained-boundary assertions; no native qualification claimed for this source |
| `headless-5dacf228f64a47adbe294d89ca360f94` | 49 assertions, one failed jump-preservation setup; all 4,200 intervals, bounded receipts, retry probes and actual save succeed. Checkpoint measurements 264.8–277.2 ms motivated optimization |
| `headless-7b69719c00884e8cb51cce8916cb4f2d` | 50 assertions true, **runner fails** on HashingContext rejecting empty first-prefix input. Fixed empty-input guard. Checkpoints 76.8–77.4 ms; then moved digest preparation into the bounded owner index |

| `headless-d1c571f3fc074d45afd2f64059d1059c` | Writer 50 PASS, cold reader 53 assertions with one failed attack-source expectation: this new writer had not readied fists, unlike the shared P3 writer. Added actual stock ready/gesture input; no source/health injection. Cached checkpoint sample 16.0–17.5 ms motivated bounded 256-entry retirement slices |

Final measurements, focused results, cleanup and end time are appended on completion.
Comprehensive feature/project matrices, corpus sweeps and all Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.

## Continued-pose restore boundary found by the sustained check

`headless-3c32a9c14af549178e9464a883a3f984`: sustained writer **50 PASS**, but cold
reader **8 assertions /one failed readiness**. The actual play-produced saved NPC
centre was `(11.486947059631348, 0.43500006198883057, -43.8057975769043)` and restore
reported `unsupported_support`. Continued native placement used a simpler support
query than the live NPC motor. It now uses that same MOVE capsule/finite-edge/
footprint kernel, with the original 8 cm support envelope, current published
surface policy, unchanged volume/environment/occupancy checks and no displacement.
A dormant query capsule never joins the world. Fresh authored placement is unchanged.

The **same unmodified successful generation**, copied to isolated storage, then
passed **54 headless cold-reader assertions** in
`headless-c6b0585dc58f432092ef018ae8bfef9b`, including exact saved owners, actual
continuation and a second save/load. A first diagnostic launcher attempt
`headless-f9f2c6c9c4b44fbf80bee17d4c3adab7` never launched the engine: the new source
had no Overrides directory. The runner now creates that diagnostic presentation
override directory explicitly. Neither attempt fabricated a successful payload.

## Sustained rendered result and cost

`rendered-8fe9b510eb344242a03cc502e6e67abf`: **53 writer /58 separate cold-reader
assertions PASS**. Real jump/ready/gesture precede 4,200 densely settled actual
intervals. The test checks bounded TIME, MOVE revision proofs and derived CHAR
hash index; preserved event receipts; rejected obsolete/changed retries; exact
retained retry; wrong owner/changed acknowledgement; newer pending custody/proof
surviving rejection; no retry RNG; actual living AI history; real save; invalid
checkpoint arithmetic/serial rejection; seven-owner equality; continued jump/
combat; second save/load; immutable prior physical receipts and rendered cover.
Reviewed `p3-cold-continued.png` in this root. Simulated inputs and agent-reviewed
captures are not physical-device or human acceptance results.

Checkpoint elapsed samples: original 264.8–277.2 ms; native JSON/no full runtime
replay 76.8–77.4 ms; bounded derived hash index at 1,024 entries 16.0–17.5 ms;
256-entry retirement 4.6–5.4 ms headless /5.7–6.5 ms rendered. Measurements use
complete production adapters/real selected room and one demanding job at a time.
These are observations, not invented performance budgets or a broad stress sweep.
The final source adds explicit scope checks after acknowledgement callbacks;
that does not change the successful rendered owner path. Final independent
headless/legacy/blocked-placement results follow below.

## Final independent headless and legacy checks

- `headless-57cc35d76a64496a923b5d81302cf63d`: **52 sustained writer /53 separate
  cold-reader assertions PASS**, final production source including post-callback
  scope fences. Same 4,200-interval/retry/native scope as the rendered selection;
  no script/runtime errors. The later test-only obstruction target change does
  not alter this production source.
- `headless-26ea0abc4ac944c3a660bef788a6167f`: **34 actual P2 legacy assertions PASS**.
  The original accepted P2 generation is recovered byte-for-byte from the prior
  task's verified input archive to `.runs/m2-activity-legacy-source`, with archive
  and individual input hashes checked. The original source stays protected.
  Walking-only capability, no spawned opponent/enabled combat, first stationary
  jump, walking, re-save/reload remain intact with the new CHAR checkpoint reader.

No standard gameplay costs, skills, hit chances or AI policies were tuned to pass.
The directly affected negative-placement check now places a real small blocker
inside the saved NPC capsule after geometry activation, rather than obstructing
player placement. Its result and cleanup receipt follow below.

## Final negative-placement result and cleanup

`headless-6670ffbaec0a4f019f1dd6afc82c87c5`: **98 PASS**. A genuine blocker inside
the saved NPC capsule rejects with an actual NPC `blocked` placement failure after
real player placement. Invalid required content preserves outgoing live owners;
late failure remains covered, partial owners retire, stale readiness rejects,
independent holds survive, visible recovery/menu work and a healthy retry restores
exact saved state. No successful provider was substituted.

Compacted **13 exact owned inactive roots**, removing **151 isolated payload files /
8,453,314 logical bytes**, after all owned runners returned, empty non-elevated
engine/decoder inventory, strict workspace/no-reparse checks, recovery archive
verification and retained-evidence hashes. Archives preserve successful and failed
native inputs/mods, including the exact continued-pose reproduction; reports,
source identities, logs and reviewed captures remain. Old P3/P2 roots, original
accepted source, ordinary player storage and external data remain protected.
Zero copied full projects/exports were created or retained. Allocated/free-space
savings are unmeasured. See `.runs/m2-activity-audit/cleanup-summary.json`,
`final-verification.json` and per-root `owned-cleanup.json`.

Changed files in this repair: CHAR activity owner/checkpoint/native cache seeding;
MOVE ground acknowledgement/proof retirement/native serial check and continued
NPC support qualification; production local TIME bridge; maintained sustained and
blocked-NPC tests/runner dispatch; affected owner/task/session contracts and this
execution evidence. Previous P3/user changes are preserved and uncommitted.

Remaining scope: human ordinary-play review/P3 acceptance, other owner-specific
long-history boundaries, P4 death/custody round-trip and previously named M2 joint
obligations. Comprehensive matrices, corpus sweeps and Windows exports remain
deferred awaiting explicit user instruction and authorization. This is a focused
repair, not parent/milestone acceptance or a guarantee of unlimited session length.

Independent cleanup verification checked **260 evidence/archive entries**. The
metadata-only total was **19,581,990,851 logical bytes /159,715 files**, with no
reparse traversal. The eight largest older consumers are recorded and protected;
this addresses the 8-GiB retention review without changing historical contents.
Allocated storage is unmeasured. No active owned jobs or owned full builds remain.

An actual pre-repair save already at the full 4,096-receipt capacity was not
available: the original reproduction retained the failure/counts, not a native
generation. The new restored-clock boundary covers that owner case in code, but
that specific legacy-full-capacity generation recovery is **not counted passing**.
Actual accepted P2 v1 compatibility and new long-run v2 cold continuation have
independent passing evidence above. Original physical-device combat near the log
still belongs to human review; no unreported device PASS is inferred.

Completed focused repair and verification **2026-12-02 16:00:05 EST (UTC−05:00)**. Changes remain uncommitted.
