# PH runtime reads and melee waiting paths — 2026-12-11

The user requested these smaller changes before adopting 50 Hz, so their cost can
be measured without a 60-FPS ceiling hiding improvements. Production and all
measurements in this pass remain **60 Hz**. No physics-rate, relevance-band,
observation-frequency, attack/RNG or collision-policy change is included.

Start: **2026-12-11 22:02:51 EST (UTC−05:00)**. Base HEAD: `70b68f3` (`Work84`).
Bounded implementation/measurements completed: **2026-12-11 23:48:22 EST**
(about 105 minutes). The failed integration/deferred gates below remain open.
Existing diagnostic/fixture/documentation edits were preserved separately before
implementation. All changes remain uncommitted. This implements the bounded
read/waiting portion of the
[runtime investigation](PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md), not its
whole proposed redesign or a claim that dense pursuit is solved.

## Implementation and ownership

- NPC prepares read-only sensory, movement, profile-ID, body and layout views for
  current committed residents. Acquisition checks actual resident/operation,
  availability/activation, defeat/banishment, content and requester/native
  admission. Published request headers are immutable; replacement changes record
  identity. Public point queries still return detached values. Custom owners and
  unsupported compositions/phases keep their original query dispatch.
- CHAR supplies owner-backed current eligibility and narrow attack reads. Health,
  fatigue, unfinished depletion/lethal work, Speed and effect-source revisions
  are read live. CORE scope/CHAR replacement retires ports before observers;
  CHAR entry replacement/removal retires them before publication. Weak lifetime
  and current-entry checks remain. No earlier success is cached as eligibility.
- Sensing, encounter relations and movement borrow the setup views through their
  existing callback/geometry fences. Actual CHAR/MAGIC observations, MOVE poses,
  sight/hearing/collision queries, observations and clocks remain current.
  Existing `movement_read(session, actor)` retains its detached editable actor
  metadata and two-argument signature. Stock movement explicitly uses
  `runtime_movement_read`; inherited custom sensing dispatches its original
  movement-read override. A borrowed immutable view is never substituted into
  the existing public bundle by default.
- COMBAT borrows its own resolved attack profile internally; public `profile`
  still returns a deep copy. A waiting path uses the original opportunity-offset
  calculation and is available only with no opportunity due and no unfinished
  attack/admission/draw. It observes current CHAR eligibility/Speed and paralysis,
  then performs the same cooldown/phase transition. Due work uses the full path.
  The stock encounter qualifies current WORLD/ITEM context and its complete pure
  composition before supplying this optional interface. Custom providers retain
  restriction callbacks unless they explicitly supply the complete interface.

| Record / owner | Purpose and required consumers | Release / SAVE |
| --- | --- | --- |
| NPC runtime port and immutable views | Current resolved setup for sensing, movement, encounter relations and COMBAT | Retire on grant publication, scope/CHAR replacement, defeat/banishment, closure/disposal, or replacement acquisition after a binding changes; never saved |
| CORE requester port | Read current grant directory, slots, scope and gates for an NPC port | NPC port lifetime; no retained admission result or mutation authority; never saved |
| CHAR runtime port | Read current eligibility/Speed for relevance and COMBAT | Before entry replacement/removal, scope/CHAR replacement or disposal; never saved |
| COMBAT character-port references | Current read binding for live cadence states | State removal/unavailability or scope retirement; never saved |
| COMBAT waiting port | Pure restriction read for one callback-free run of waiting actors | Before ordinary provider/commit work, failure or return; never saved |

Current cooldown, phase, pursuit, effects, CHAR pools and native owner formats
retain their existing contracts. Runtime ports reconstruct after native load;
no completed receipts/history, new SAVE fields or migrations are added. No new
library, native adapter, copied DFU code/data or licensing change is introduced.
Existing replaceable DATA and trusted/custom provider boundaries remain.

## Separate measurements at 60 Hz

Each natural-frame course uses the full production adapter composition, actual
PH data, 45 enemy bodies/sprites, five pursuing rats and seven to eight scheduled
actors. Same seeded flat route, 20 measured seconds, 1152×648, D3D12 Forward+,
Intel UHD 630, VSync enabled, no FPS cap. One demanding job ran at a time. Every
course passed its 85 assertions. Travel is approximately 70.9–71.1 metres;
wall-time/packet quantization produces 1,200–1,204 ticks in the unprofiled courses.

| Stage | FPS | Physics ms/tick | Melee ms/tick | Sensing ms/tick | MOVE ms/tick |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before this pass | 21.57 | 14.505 | 1.406 | 3.628 | 3.710 |
| Runtime reads, initial implementation | 22.97 | 14.401 | 1.275 | 3.611 | 3.649 |
| Add waiting path | 22.74 | 14.365 | 1.109 | 3.665 | 3.695 |
| Tighten port validation using owner lifecycle | 26.85 | 14.023 | 1.050 | 3.624 | 3.581 |
| Return to original runtime | 10.71 | 15.218 | 1.460 | 3.793 | 3.923 |
| Restore final runtime and repeat | 26.09 | 14.110 | 1.060 | 3.604 | 3.623 |
| Final public-API compatibility guard | 29.61 | 13.883 | 1.064 | 3.517 | 3.593 |

The initial read ports still repeated too much binding validation. A function
capture identified that cost before the lifecycle refinement. Waiting reduces
melee work clearly; its initial overall-FPS change is within run variation.
Physics/display catch-up makes FPS nonlinear near saturation, so phase cost and
a return control are required alongside the FPS figures. No precise attribution
of an entire FPS change to one micro-optimization is justified by one run.

The optimized runtime measures 26.1–29.6 FPS in the three later courses. Melee is
about 25% cheaper than the initial baseline; total physics cost is about 3–4%
lower in those initial/final comparisons. The return control is much worse in
FPS despite only about 5% more
physics cost than the initial baseline, and unchanged phases also become slower.
It is retained, not discarded, but does not justify claiming a 144% FPS gain.
CPU/display catch-up and run variation still limit exact FPS attribution. The
smaller read-only change alone did not establish a meaningful overall gain;
waiting and leaner validation provide the clearest measured payoff.

The control temporarily restored only this pass's nine tracked runtime files
from exact HEAD blobs. The initial patch confirmed none contained pre-existing
user changes. A `finally` block restored all 13 stage-C runtime files byte-for-byte
and verified their hashes before the repeat. This precedes the public-API guard.
No branch/commit/reset or
project configuration change was used. New unused script files remain present in
the control, but the original runtime does not reference them.

### Function-cost evidence

The stage-C function capture covers 1,206 calendar ticks, complete start/end and
totals, with no dropped profiler messages. Its comparator is the retained
Work84-compatible full-provider preparation/map capture (1,203 ticks). These are
profiled costs, not the unprofiled frame measurements above. Inclusive rows
overlap and must not be added.

| Function / boundary | Before ms/tick | Final ms/tick | Observation |
| --- | ---: | ---: | --- |
| COMBAT `advance` | 1.591 | 1.202 | About 24.5% cheaper including its children |
| Sensing `advance` | 4.060 | 3.920 | About 3.5% cheaper including relevance |
| Relevance `advance` | 1.219 | 1.194 | Small gain; live status is still checked |
| Full melee `_restrictions` | 0.711 | 0.318 | 9 → 3.83 calls/tick; 5.17 waiting reads/tick take the pure path |
| NPC runtime-port `current` | — | 0.344 | Initially 0.469; repeated immutable-header/default preparation removed |
| CHAR runtime-port `_current_owner` | — | 0.117 | Initially 0.173; scope/owner lifecycle retires ports before callbacks |

Public CHAR encounter reads fall from 72.23 to 28.12 calls/tick. The replacement
39 eligibility and 5.17 waiting-status reads still inspect live owner state;
removed dictionary calls are not equivalent to eliminating all their cost.
Actual melee restrictions, physical work, due opportunity/intent/source/contact
checks and custom callbacks remain necessary. The waiting path has not put
active AI on a lower-rate timer.

## Coverage and evidence

Development root: `main_project/tests/.runs/ph-runtime-reads-waiting-dev/`.
It holds initial-change protection, stage A/B/final runtime snapshots and hashes,
small-check logs/process receipts, raw profiles, comparisons and summaries.
Focused launch command:

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
```

Natural-frame roots, in table order:

- `ph-population-rendered-67f8562ed004486094144fa10b1ad1da`
- `ph-population-rendered-79f5fa38a3204ff5aab40eea440d9d5d`
- `ph-population-rendered-53b63e14823145e8b79cb14bb6678a46`
- `ph-population-rendered-4a2634819beb459bb6a69f8dfb3f0723`
- `ph-population-rendered-a42feb7341f34c0e899771b739b409b2` — return control
- `ph-population-rendered-f1633b4085514145a3bf3fcb5da61819` — final repeat
- `ph-population-rendered-f258c59c507645c28aa9b487b935ee91` — public-API guard

Profile roots: `ph-population-rendered-4ba74e58048847afa695c167bce50033`
(initial waiting implementation) and
`ph-population-rendered-96582cbff724412ca5826f8bba6e8a35` (final runtime).
Raw captures are `runtime-waiting-five-function-profile.json` and
`runtime-waiting-final-five-function-profile.json` in the development root;
`stage-b-profile-delta.json` preserves the earlier comparison.

| Focused check | Result / exact development labels |
| --- | --- |
| Real CORE/CHAR/NPC ports with controlled resident data; immutable views, current fatigue/death/lethal/depletion/Speed, revocation, native admission, content/activation changes, custom fallback, retirement before observers and unchanged public movement mutability/custom dispatch | 56 headless /56 rendered; `final-api-{headless,rendered}` |
| Production waiting versus ordinary dispatch over 288 mixed elapsed/freeze/status transitions; exact state/result equality, due/unfinished fallback, invalid Speed, factory retirement and custom opt-out, including between-actor consequence callbacks | 591 headless /591 rendered; `final-callback-waiting-{headless,rendered}`; 288 → 111 full restriction calls in the controlled comparison |
| CORE snapshot/publication/grant boundaries and decorative timing equivalence | 24 headless, including 594 timing comparisons; `lifecycle-frame-headless` |
| NPC subset admission/current/native/custom and detached views | 48 headless; `runtime-roster-headless` |
| Prepared observation reads and custom/counter qualification | 17 headless /17 rendered; `final-api-sensing-headless`, `runtime-sensing-rendered` |
| Relevance selection, forced work, clocks and restrictions | 84 headless /84 rendered; `runtime-relevance-{headless,rendered}` |
| Observation equivalence and callback/pose fences | 104 headless; `final-api-crowd-headless` |
| Native prepared-query and custom fallback boundaries | 53 headless; `runtime-prepared-headless` |
| Existing cheap melee-contact bound against physical surface inventory | 43 headless; `runtime-melee-bound-headless`; this is a math/boundary check, not a full attack course |
| Full-provider natural crowd courses / captures | Nine independent rendered commands, 85 assertions each; stage identities above |
| Actual ordinary PH population native writer | 318 headless passed; `ph-population-headless-c3cbf454f1fe470886776ab3f30da0aa` |
| Real paid utility effects, including Invisibility and actual NPC consumers | 95 headless passed; `magic-utility-headless-58eaa7cf42fc4fc38c225aa0cedf8cf0` |

The final independent headless/rendered waiting comparison includes the last
pure-composition guard. The independent 56-check rendered current-owner course
covers lifetime/public-API behavior. Other stage-A small checks retain their named
identities; final lifecycle/port checks add coverage rather than claiming every
earlier command was repeated. `coverage-record.json` records exact fixture hashes,
mode, result, process exit and time; final callback checks have their own process
receipts/logs. Source/input identities are retained by each
real-provider launcher.

### Failed integration checks and baseline controls

These are not counted as passes, waived, or hidden by another course:

- Current actual Imp checkpoint run
  `ph-hud-rendered-c268d25e825749a8b2cc3dda1b18c678` fails two of 16 assertions.
  It reaches the hall, but live Imp/bat pursuit occupies the scripted approach;
  the capsule walker stops before room engagement. At the stop, the Imp is about
  0.75 metres horizontally from the player. No spell releases occur. The later
  casting assertion depends on that unsuccessful navigation setup; this run
  establishes neither room/casting performance nor a casting regression. The
  older passing Imp course is not claimed as execution of this refactor.
- Relevance writer
  `ph-population-headless-3ea1f4c4e54d433bb7b7eacff9ce6443` fails three of 839:
  its initial zero-scheduled/zero-cadence assumptions see two actors, and one
  raw-versus-pruned acoustic expectation differs. Exact original HEAD runtime
  control `ph-population-headless-7f44f6b60c1249d0be9fad4e960903a1` reproduces
  the same three actual/expected failures. No dependent cold reader is run from
  this failed writer.
- Enemy-spell native course
  `enemy-spellcasting-headless-820721d1c622436c96fd66589b584cd3` fails four of
  98: expected self healing does not occur, then publication/cadence capture
  fail. Original runtime control
  `enemy-spellcasting-headless-d293c8b54bcb4634917f6dea38868362` reproduces all
  four exactly. The launcher stops before its dependent native reader.
- The passing ordinary population writer above supplies a valid generation for
  independent reader `ph-population-headless-d9069ce159e44d488b1ca168da5b35e6`.
  Loading, current CHAR/NPC/body comparisons, non-replay and obstruction recovery
  execute, but one of 291 assertions fails: exact rules equality sees movement
  profile-cache keys expand from `door-capable` to `door-capable`, `flying-melee`
  and `stock` on reconstruction. Original runtime reader control
  `ph-population-headless-fc88a3bb9593407aa51feda8d7d54ec8`, using the same valid
  writer generation, reproduces the identical mismatch at
  `/payload/owners/motion/profiles`. The complete round-trip course remains
  failing; this is an existing cache/state boundary issue, not a new port field.

`legacy-integration-comparison.json` retains exact baseline/current failures and
the controlled runtime restoration records. No old assertion is weakened and no
SAVE format is changed to obtain a pass. These pre-existing native/course issues,
plus reliable live-enemy Imp-room navigation, remain explicit follow-up work.
Their investigation adds focused original-runtime controls only, not a broad
verification matrix or new feature qualification.

The function capture and two lifecycle frame courses precede the final public
movement-bundle compatibility guard. Fresh 56/56 port/API checks, the affected
17/104 checks and the final 85-check crowd course cover that guard. Reported
COMBAT/sensing/relevance function rows retain their actual captured identities.
Extra movement dispatch/builder
cost is included in the newest unprofiled phase measurement, not claimed as a
fresh function capture. Earlier paid-effect/native observations retain their
actual identities; this dispatch guard changes neither effect behavior nor
native records, so their passing observations and baseline failures are reused.
The last review also qualifies the exact stock resource-consequence owner:
COMBAT calls `active()` between actors, and a custom version can invoke callbacks.
Its presence now prevents the shared waiting path unless the provider explicitly
opts into a complete alternative. Fresh 591/591 checks cover that rejection.
The recorded stock composition already uses the same pure owner, so its waiting
decisions and other observations remain valid. This one additional qualification
check is not claimed as part of the earlier function/frame capture; no long
course was repeated solely for its source hash.
`delivered-runtime-identity.json` / `delivered-runtime-source.zip` distinguish
delivered code from the earlier stage-C and public-API snapshots. Earlier stage
measurements are evidence for their named
stages, not execution of the final code. No broad
matrix, stress sweep or Windows export was run. Human feel review and existing
PH/IMP/joint/milestone gates remain open. Comprehensive verification and exports
are **deferred, awaiting explicit user instruction and authorization**.

## Retention and changed files

Changed production areas are CHAR actor/native publication and live reads;
NPC construction, relevance, sensing and movement; CORE requester/scope lifecycle;
the ordinary encounter fact adapter; and enemy melee preparation/waiting. New
maintained checks are `npc_runtime_read_cases.gd` and
`enemy_waiting_read_cases.gd`. The four affected owner contracts and PH/IMP-024
progress link this ledger. Prior diagnostic fixture/tool/documentation edits were
preserved and remain uncommitted alongside this pass.

All owned engines and launchers returned. Cleanup was confined to the 19 exact
roots in `owned-roots.json`; older evidence and the original Imp checkpoint are
protected inputs. It preserved reports, original failures/logs, reviewed captures,
source identities, profiles and recoverable input archives. The first cleanup
stopped safely on a null empty-target entry after removing DEV caches; the resumed
plan filtered absent targets and verified the original evidence hashes. No target
outside the explicit roots was touched.

Archive verification checked 19 input archives /207 members and 480 retained
evidence hashes. The final two small-check cache directories were removed
separately after their children exited. Review-only source archives contain the
15 relevant runtime/test files; their individual member hashes were verified.
Intermediate source snapshots expire after user review/commit. Before the last
small metadata/source additions, the roots retained about 129.4 MB logical,
primarily frame samples and reports; no copied project/build/export is retained.
Global/allocated storage was not measured. Exact actions and verification are in
`cleanup-plan.json`, `cleanup-result.json`, `cleanup-tail.json`, the source archive
manifests and retention records. `git diff --check` and new evidence-link checks
pass. No reference/classic/base source was modified.
