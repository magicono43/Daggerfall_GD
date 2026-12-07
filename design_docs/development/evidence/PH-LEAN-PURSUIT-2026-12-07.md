# Lean NPC pursuit and remains recovery — 2026-12-07

Started **02:20:28 EST (UTC−05:00)** at clean user HEAD
`94d324f46460f056770c371200eee57b8eee3be0`. The user authorizes a leaner NPC
motor, then perception reductions if still unsatisfactory, close to DFU Enhanced
Combat AI and moddable. They report four pursuers around 24 FPS and five around
7 FPS. The attached `2026-12-07_02-09.png` identifies the earlier skeletal message
as the shell's **“Some remains are not ready to inspect”** recovery view.

Applied `implement-increment` and `diagnose-regression`; prior focused DFU tracing
is reused. Godot 4.7.2 official ed1daf0bf, Windows D3D12 Forward+, Intel UHD 630.
Reference/classic/base/player data stays read-only. Changes remain uncommitted.
This is bounded implementation and focused verification, not PH/parent acceptance.

## Pursuit implementation and DFU comparison

Pinned DFU 1.1.1 `Assets/Scripts/Game/EnemyMotor.cs::AttemptMove`,
`ObstacleCheck`, `FallCheck` and `FindDetour` use native controller movement,
bounded obstacle/floor observations and local detours. Other actors are obstacles,
not terrain to climb. `EnemySenses.FixedUpdate` checks activation bands under
`GameManager.ClassicUpdate`, but current-target sight and movement continue on
physics updates. Prediction and other decisions have separate clocks. This is
source evidence, not a measured DFU runtime or original-executable parity claim.
Existing DFU MIT attribution is retained; the GDScript implementation is authored
here and deliberately retains the project's stricter fallback terrain checks.

- Optional `npc.movement` profile field `ground_motor` accepts `flat-sweep` or
  `certified`. DATA supplies effective default `flat-sweep` without rewriting
  legacy raw records/native definition identities. Certified is the full old
  motor. Player movement, speed, body dimensions, attack strength, tactical
  choices, turning and RNG policies are unchanged.
- The lean MOVE path samples actual level static floors at the existing bounded
  stride (centre and an opposing footprint pair), requires a full-capsule support
  cast, sweeps the complete capsule across the route, and qualifies bounded down
  following. No collision result is reused across calls or frames. Slopes,
  steps, seams, moving/ambiguous supports and blocked terrain retain detailed
  support/step recovery. Unsafe gaps, overlaps, walls and loaded/media bounds
  remain blocking. Across/down segments both check current live capsules,
  including same-frame movements ahead of physics registration.
- In lean mode, same-level actor obstructions reject before terrain step
  recovery. This intentionally follows DFU's distinction between actors and
  climbable terrain. Certified mode preserves the older behavior. Planning
  never commits a pose; full current sequence/from/heading checks precede the
  sole MOVE commitment. Query mode and observations release at probe exit.
- The first lean version improved four-rat FPS only modestly. Per user authority,
  perception overhead was then reduced. Optional pure service capability
  `npc_perception_pair:true` supplies `perception_pair -> {ok,relation,context}`.
  The ordinary encounter shares one WORLD/ITEM/CHAR proof inside this invocation.
  NPC uses this path only for the declared sole player target, with no competing
  target/retaliation domain. Broader providers retain ordinary callbacks.
  Both child shapes/boolean flags and actual owner eligibility remain checked.
  No pair snapshot survives a provider handoff or interval; none is saved.
- Active sight/occlusion remains continuous on each scheduled simulation packet.
  Hearing is tested when sight has failed, like DFU; raw geometry diagnostics
  still obtain both channels. A successful pure visual query already validates
  the same current LOC space, so an unused acoustic channel needs no second read.
  Retained pursuit, illusion/Stealth/reassessment clocks and RNG rules remain.
- Optional `npc.relevance` field `band_ns` supplies activation-band cadence:
  effective default **62,500,000 eligible ns**, explicit `0` means every interval.
  This is a deliberate change from checking all resident positions every tick,
  based on DFU's separate activation clock. Current hysteresis membership is used
  between due checks; movement into a band can wait until its next due tick.
  Useful pursuit, attacks, impulses and unfinished owner work remain continuously
  scheduled. Far visibility probes retain their existing clock. Existing saved
  elapsed time, membership and probe deadlines establish phase; no extra receipt,
  cursor/history, saved processing state or native schema is added.
- COMBAT conservatively rejects capsules wholly outside current melee reach
  before building its 113-point contact surface inventory. Outward rounding
  padding only makes rejection conservative; existing strict surface/cone/ray
  tests still decide every possible hit. This neither grants extra reach nor
  changes admission/commit clocks, source selection, damage or RNG.

Example loose/package profile patches use the existing publication interfaces:

```json
{"domain":"npc.movement","path":"profiles","operation":"patch","entries":[{"id":"stock","value":{"ground_motor":"certified"}}]}
```

```json
{"domain":"npc.relevance","path":"profiles","operation":"patch","entries":[{"id":"dungeon-ground","value":{"band_ns":0}}]}
```

Apply the motor choice to each desired movement profile (including door-capable
profiles), rather than assuming one global stock record controls every actor.
Malformed modes/intervals reject through DATA. Generic provider omission and
broader target domains preserve the ordinary path.

## Skeleton remains investigation and repair

The ordinary corpse coordinator captures `death-confirmed`, emits its current
association, and schedules normal preparation with `call_deferred`. The shell
previously treated **every unfinished preparation** as a recovery failure. Thus
normal work between capture and deferred completion could expose this screen,
even without a preparation diagnostic. It also had no direct corpse-change
subscription to refresh this condition independently of optional death text.

`recovery_preparations` now distinguishes actual `failed-with-recovery` or
`pending-required-work` from normal deferred preparation. The shell uses this
projection and subscribes through a direct callable to current corpse changes.
`pending_preparations` still includes **all** unfinished work for SAVE/readiness
consumers. Failures remain visible/retriable; no item, death, placement or custody
fact is discarded and no loot is rerolled. These are projections of current
owner state, with no new retained message history.

The maintained source-skeleton course has an explicit disposable DATA override
whose loot table gives no coins/items. Real lethal combat produces ready empty
remains, and actual ray activation reports **“There is nothing to take.”** It
does not require an inventory window or recovery screen. A separate failure-only
`before_ready` seam exercises the stock **Retry remains preparation** control;
retry preserves container identity and RNG. This verifies that emptiness itself
is not a preparation error. The screenshot does not establish whether another
corpse actually failed in that player's session; available standard development
Player.log contains no corresponding preparation reason. No unsupported claim
is made that every possible cause of the earlier message was reproduced.

## Measurements

All run IDs below are under `main_project/tests/.runs/`; developer audit material
is in `ph-lean-pursuit-dev`. Natural courses use the same real room geometry,
production composition, actual resident bodies and running-circle input. Four/
five-rat variants use explicitly authored additional markers in a disposable
managed package, preserving the other 30 residents. They are density reproductions,
not the user's exact route. Original source-room marker identities remain intact.
Measurements run without competing test jobs. FPS is sampled drawn frames divided
by elapsed drawn-frame time; physics/phase times are scene totals per update,
not per-enemy or per-rendered-frame values. Final measurements below use the final
runtime source, with no competing test jobs. The source audit checks all 486
inputs recorded by each final launcher.

Fresh baseline roots:

| Case | Root | Average drawn FPS | Whole physics | NPC movement | Sensing |
| --- | --- | ---: | ---: | ---: | ---: |
| Four, previous repair | `ph-population-rendered-ac3375980f1648b9b28110434b48f430` | 21.62 | 14.79 ms | 5.42 ms | 4.27 ms |
| Five, previous repair | `ph-population-rendered-e8ca4f0c4a4643babed864abd6d7f001` | 8.74 | 15.91 ms | 6.37 ms | 4.49 ms |
| Four, final | `ph-population-rendered-4ba6c81239ff403e8c181f9909231e0e` | **42.93** | **12.68 ms** | **4.36 ms** | **3.12 ms** |
| Five, final | `ph-population-rendered-e1c31479542f41f190ba178c91b97402` | **30.09** | **14.08 ms** | **5.35 ms** | **3.37 ms** |

Final p95 drawn-frame intervals are **32.50 ms** (four) and **37.42 ms** (five),
versus 70.38/142.14 ms before. Four still has 341 sampled draws with two physics
updates; five has 556 with two, ten with three and seven with four. These are
substantial reductions, **not satisfactory sustained 60-FPS crowd performance**.
Movement/context validation, perception and the remaining whole-scene work still
leave insufficient room for smooth drawing in this runtime. This bounded pass
does not claim the broader performance issue is solved. End-of-course room
captures are taken after timing stops and are not average-FPS evidence.

Intermediate valid measurements: first lean four-rat course
`6ef2016289c34363a1efec9b3f377f1e` 29.62 FPS; whole flat-route course
`862fefee992e4e6ca3f6c7bc729b06c2` 30.68 FPS; pure pair course
`afacdbfdb8f54248884213127dabe616` 33.42 FPS; first five-rat combination
`f841458d74494e73a62550202f9426e1` 29.28 FPS. These are earlier source versions,
not additional passes for final code. Function profile `78e624380ebf4524af98bae8d1923f50`
is diagnostic only; instrumentation timing is not used for the FPS claims.

## Focused verification and failure ledger

Maintained real-physics units cover lean flat/diagonal/stationary travel,
stairs/inclines, thin walls, ceiling overlap, lost floor, same-frame actor
obstruction, full across/down routes, atomic bounds/commit/retry and query release.
Pair tests compare complete observation/memory/target/reassessment state through
continuous sight, loss/hearing and relationship changes, plus broad-domain fallback
and malformed nested flags. Cadence checks cover explicit every-interval mode,
timed entry/retention, forced pursuit, native phase reconstruction and rejection.
The melee bound is checked against the existing independently enumerated surface
points at ordinary/modded sizes, cap heights, reach boundaries and large coordinates.
Final units pass **279 headless assertions**: sensory geometry 7, conservative
melee bound 43, pure pair 40, flat motor 37, direct motion 24, fragment/context
20, projections 25 and relevance 83. Separate rendered commands pass flat motor
37 and pair 40. The pair course includes domain mutation during a purportedly
pure callback; current capability is rechecked after callbacks, and broader
retaliation introduced by an earlier callback returns to ordinary validation.

### Corpse preparation and SAVE checks

`ph-population-rendered-a78b9a767bba40818fd6f6bbda4ea26b` passes **318** assertions:
actual skeletal death, normal deferred preparation, zero-content custody, an
injected real recovery obligation, the stock retry button without new RNG or a
new container, ordinary empty feedback, and a saved depleted association. The
two cold native readers pass **230 each**:

- `ph-population-headless-8838403cdb304cb0a143412f992480af`: that new empty writer.
- `ph-population-headless-4b72394d2bf347738b5753b751ba4217`: earlier supported stock
  skeletal-loot writer `ph-population-rendered-bc71811e0bef4f1daf808f03e20040e1`.

The corpse/loot/retrieval/shell owners and source-skeleton course are identical
between the 318-assertion writer and final source. Subsequent MOVE edits tighten
the across/down occupancy segments and align flat support with the certified
motor's opposing cardinal footprint pair, avoiding poses that native support
would reject. They are covered by final motor/direct units and actual cold
restoration; the lethal course is not falsely described as rerun with identical
final runtime bytes. Existing native schemas/raw profile identities remain valid.

### Door and compatibility checks

`ph-population-rendered-327b52e815984ac9aad9467f426000e2` passes **280** real door
assertions: current sight/acoustics, unlocked opening, locked-door bashing,
rejected/stale use and lost-ack recovery through real owners. Its remembered
destination is explicitly controlled; current bodies, geometry and doors are real.

`ph-population-rendered-00cd8e8e902a4e8390ec9a971a50813d` passes **79** with actual
loose `ground_motor:certified` and `band_ns:0` patches. All 720 gameplay/RNG trace
hashes and final activity/RNG match the prior witness
`ph-population-rendered-61ae32f351464b2380f3577c48af9c2a` exactly. The new default
motor/cadence intentionally are not claimed identical in every terrain/band case.
The existing same-frame native sprite reference comparisons also remain green.

After these joints, the last sensing edit adds only fresh pair-domain guards;
the paired test adds the corresponding rejection case. `audit.py` reverses the
exact guard edit and matches each reused source hash. This is narrow evidence
reuse for the unchanged stock single-player provider, not a claim that the
earlier reader/door/compatibility commands had final identical source bytes.
The compatibility motor never enters the later tightened flat helper. Full final
source identities are independently checked for the final four/five FPS runs.

Representative commands (PowerShell, repository root; disposable storage):

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 4 -TimeoutSeconds 300
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -TimeoutSeconds 300
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus types -EmptySkeleton -TimeoutSeconds 360
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus doors -TimeoutSeconds 360
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus kiting-crowd -CertifiedMotor -ContinuousBands -BaselineRun C:/Godot/Projects/Daggerfall_GD/main_project/tests/.runs/ph-population-rendered-61ae32f351464b2380f3577c48af9c2a -TimeoutSeconds 300
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus reader -SourceRun C:/Godot/Projects/Daggerfall_GD/main_project/tests/.runs/ph-population-rendered-a78b9a767bba40818fd6f6bbda4ea26b -TimeoutSeconds 300
```

The independent unit entry point is `--path main_project --script
res://tests/<case>.gd --quit-after 180`, with an absolute task-local `--log-file`;
headless commands additionally use `--headless`. The final audit report lists all
case IDs/counts. The standard Windows root-certificate warning is excluded from
failure classification; script errors, leaked instances and retained resources
are not ignored.

Original failed attempts remain preserved:

- First direct-unit launch had an inferred-type compiler error and then idled;
  its exact owned executable/start time identified the process for termination.
  Subsequent standalone units use a bounded `--quit-after` as a failure guard.
- An empty-skeleton fixture initially used resource-level `replace` with one
  loadout record, correctly failing population reference publication. It was
  replaced with a supported zero-chance/gold table patch, preserving the actual
  loadout/profile and normal population composition.
- The first empty-corpse course correctly returned ordinary empty feedback, while
  its inherited test incorrectly required a loot window. That failure is retained;
  the empty-specific check now asserts stock empty feedback and no inventory.
- `4e30fc297537467e895872cdd5356f8f` completed its gameplay assertions but failed
  shutdown leak checks after a new corpse-change lambda retained the shell/core
  cycle. The subscription now uses a direct method callable. This root is not
  counted passing, and its FPS is not a final verified performance result.

### Source audit, cleanup and remaining gates

`ph-lean-pursuit-dev/final-verification.json` checks the final 486-input runtime
identities, exact compatibility trace/activity, 279 unit assertions, scoped reuse,
and matching 58 classic source guards. The independently issued rendered/headless
checks remain separate evidence. No full project copy, build or export was made.

All **19** exact owned roots were inactive before cleanup; ordinary engine/decoder
inventory was empty. Containment/no-reparse and archive/member/hash checks guard
native PowerShell deletion. Launcher/final compaction removed **325 files /
22,716,395 logical bytes**, independently verifying **209 recovery members** and
**381 retained evidence hashes**. Original failures, reports, logs, source guards,
unique native/mod inputs and necessary captures remain. **33** large JSON files
(74,353,124 logical bytes) use transparent NTFS compression with identical hashes
and paths; allocated savings were not measured. Older reused writers/witnesses,
real player storage and external/reference/base data were excluded from cleanup.

Comprehensive feature/project qualification, broad integration/regression/stress/
platform matrices and Windows debug/release exports are **deferred, awaiting
explicit user instruction and authorization**. No parent, PH row or milestone
acceptance status is changed. The focused results must not be described as a
general sustainable-crowd or all-dungeon performance guarantee.

Changed production files (under `main_project/scripts/`):
`move/{actor_motor,actor_placement}.gd`, `npc/{movement,relevance,sensing}.gd`,
`data/{npc_movement,npc_relevance}.gd`,
`combat/{corpse_preparation,melee_contact}.gd`, and
`session/{m2_encounter_facts,session_shell}.gd`.
Maintained checks add `tests/npc_{flat_motion,melee_bound,pair_sensing,sensory_geometry}_cases.gd`,
extend the direct/relevance and PH type/crowd/kiting courses, and extend
`tools/verify_ph_population.ps1`. NPC movement/relevance/sensing, corpse preparation,
IMP-020 evidence and the run-cleanup ledger accompany these changes. No shipped
gameplay JSON, native binary, reference or classic source file changed.

Stopped **03:14:52 EST (UTC−05:00), 2026-12-07**; elapsed **54 minutes 24 seconds**.
The bounded implementation, focused checks and cleanup are complete and
uncommitted. Sustained crowd performance remains unresolved, and broader
qualification/export gates remain deferred.
