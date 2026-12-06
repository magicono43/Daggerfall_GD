# PH NPC relevance gating — implementation and focused evidence

Started **2026-12-06 16:51:45 EST** at HEAD
`372e61949c8b40364495c3ac7213272bb0e1e6de`, on top of existing uncommitted P1,
performance repair and DFU research. The user explicitly authorized the recommended
DFU-inspired relevance gating, keeping it moddable and preserving enemy state,
pursuit and SAVE, with focused checks and before/after measurements. Initial
estimate: 2–4 hours. Changes remain uncommitted for user review.

Completed **2026-12-06 17:56:21 EST**, approximately **65 minutes elapsed**.
Focused implementation, checks, measurement and cleanup are complete. Reused
source evidence and bounded courses shortened the initial estimate. User review
and the explicitly deferred broader gates remain open.

## Delivered behavior and ownership

The [contract](../NPC_RELEVANCE_CONTRACT.md) records the complete data/provider,
state lifetime and native interfaces. The shipped policy binds the four current
dungeon archetypes through ordinary locked MOD/DATA publication. It uses original
source distance indices, explicit fallback and replaceable DFU-derived entry/
retention bands, plus stock 62.5 ms eligible far-opportunity probes. Mods can
replace bands/ranges/cadence or choose `always`; unbound/legacy actors remain on
full updates. Separate `npc.relevance` definitions leave sensing policy origins
unchanged. No reference/classic data or source parameters are modified.

The NPC scheduler retains all actual bodies and current owner facts while selecting
costly sensing/movement/COMBAT. Far sight, effective mod ranges, prior-contact
hearing and Stealth geometry remain eligible. Useful positional pursuit, fresh
retaliation, pending attack/admission/draw work, physical impulses and unfinished
movement/contact settlement override distance. Broader senses/target domains,
infighting and restricted/unknown CHAR capability conservatively take full updates.
The actual WORLD/ITEM provider supplies its own checked current facts; future
QUEST/MAGIC wake providers are not fabricated.

Existing sleeping COMBAT cooldown/phase advances once through actual restrictions;
never-thought actors retain only an actor-local cadence reference until COMBAT
assigns its first phase. Sensing native v3 saves current policy origin/value,
bindings, hysteresis, probe deadline, pending wake and unassigned phase reference.
Native joins check complete actual resident/archetype/phase associations. Supported
current v2 remains readable; no obsolete history migration is introduced.
Reduced NPC doorway shape and unsupported unfinished-work SAVE restrictions remain.

The intended scheduling difference is that unrelated remote actors need not create
targets, tracks or tactical state, and newly relevant far acquisition may wait one
probe interval plus tick quantization. Existing pursuit/committed action does not
stop at a distance boundary, and sleeping queues no missed rolls or action debt.
No camera/frustum gate, permanent connectivity exclusion, respawn, stat reset,
owner replacement or new external dependency is introduced.

## Comparable before/after measurements

Godot **4.7.2 stable official ed1daf0bf**, Windows, complete current production
adapter composition, actual five-block PH, 32 resident enemies, zero-byte32 seed,
DATA clock. Each timed course runs alone with isolated storage/read-only classic
guards. Measure 32 eligible host `_physics_process` calls at the normal **60 Hz**
step. Preparation, point probes, waiting and portable trace construction are
outside this timer. The active route uses existing upper-hall review entry/gear
and walks to a real source enemy; no NPC is relocated. This is whole host update
compute, not per-NPC time, rendered frame time or a guaranteed frame-rate budget.

| Course | Before mean | After mean | Reduction | Latest scheduled / resident |
| --- | ---: | ---: | ---: | ---: |
| Ordinary opening | 36.125 ms | 7.028 ms | 80.5% | 0 / 32 |
| Actual active source encounter | 38.233 ms | 10.840 ms | 71.6% | 2 / 32 |

| Timed phase | Opening before → after | Active before → after |
| --- | ---: | ---: |
| Sensing, including relevance | 17.174 → 1.921 ms | 17.331 → 3.146 ms |
| Enemy COMBAT / related boundary | 6.691 → 1.088 ms | 6.734 → 1.374 ms |
| NPC movement | 8.170 → 0.034 ms | 9.910 → 2.234 ms |
| Presentation | 1.760 → 1.764 ms | 1.798 → 1.763 ms |

Totals also include TIME, player COMBAT, host work and timer overhead. Latest
diagnostics are a final-interval sample, not all-interval probe averages. The
earlier roughly 49/53 ms discussion used 0.05-second test steps and preceded the
first repair. Fresh 60 Hz baselines above are the valid gating comparison;
subtracting unlike courses would overstate the result.

Before roots: `ph-population-headless-4c5ad812614643909c3ee8e74378e489` and
`ph-population-headless-aaa50381bbcd4874b36f6cf7772628e5`. Final roots:
`ph-population-headless-f1eb60cdb8f649fdae56570c12ca1e44` and
`ph-population-headless-cd13df347e424ea498c23152f8306f7c`.
All roots below are under `main_project/tests/.runs/` and contain source identity,
fixture/input, classic source guards, logs and assertion reports.

Independent `ph-npc-relevance-dev/analyze.py` asserts exact equality across all 32
frames for **every actor's poses, all vitals including the player, and RNG state**
in both courses. Every retained active actor's tracks, targets, motion and COMBAT
state also match its baseline exactly. Whole tactical dictionaries differ because
sleepers no longer receive unnecessary records. See `measurement-comparison.json`.
The installed-package/loose `always` opt-out reproduces the **entire** baseline
trace byte-for-byte: SHA-256
`B006705991123FC03C32CF65460ED12BB8957C9377A73D18E60A900D8D042426`.
These are focused samples; 32 simultaneously fighting actors, broad dungeon
scaling, rendered frame budgets and exports remain unqualified.

## Focused verification ledger

Launcher commands use `tools/verify_ph_population.ps1 -Mode <mode> -Focus <focus>`
with exact `-SourceRun`/`-BaselineRun` where noted; no copy/export is made.

| Check | Result and exact run / freshness scope |
| --- | --- |
| Scheduler/DATA/native/idle-clock boundary script | 74 headless checks; `ph-npc-relevance-dev/unit.log`. Includes band edges/Y/cap/hysteresis, far sight/hearing/Stealth, memory expiry and required work, custom ranges/senses, restrictions, initial phase, bad native origin/deadline/membership and hydrate-before-bind preservation. Controlled providers; production classifier/validator/idle math. |
| Before courses | 612 opening / 617 active headless checks; before roots above. |
| Final timed courses | 613 opening / 618 active headless checks; final roots above. |
| Actual native sleeping + engaged writer | 669 headless checks; `ph-population-headless-7a15bd381cce4c69b374a85d0de04ac4`. Stock save UI, all body/source/native associations, no fabricated sleeper COMBAT state, actual pursuit and positive settled cooldown. Later hydration repair does not alter fresh construction/capture. |
| Independent cold reader, both v3 branches | 457 rendered checks; `ph-population-rendered-2450245e878149318d0feb2740b37a05`, SourceRun final writer. Exact every-owner reconstruction, no availability/activation/death replay, covered incoming collision rejection/menu recovery, reloading and one actual normal TIME interval consuming cooldown exactly once; pursuit resumes. |
| Installed package and loose override | 617 headless checks; `ph-population-headless-4ba0a967554f4ca98878882050d2a6da`, BaselineRun opening before. Installed 125 ms policy and loose `always` reach actual runtime, all32 cadence consumers, exact complete baseline trace. |
| Invalid policy / atomic publication and recovery | 12 headless checks; `ph-population-headless-f4f2ad83f7df49f4bc783355162dc26d`. Specific invalid interval/hysteresis/reference and ambiguous binding reject; invalid index unreadable, valid repaired candidate commits. DATA/registry/package inputs unchanged since this check. |
| Real source doors and forced pursuit | 264 headless checks; `ph-population-headless-29549475afee405aab67fd63474cf57f`. Controlled remembered destination, real walls/acoustics/capsules/door opening, bashing and stale door rejection. |
| Actual ordinary opening and defeat | 296 rendered checks; `ph-population-rendered-60020ec848fc4ba2871a258efa963455`. Stock unmodified opening/outfit, cave traversal, source rat defeat, empty remains and native save through actual owners. |
| Post-defeat cold continuation | 233 headless checks; `ph-population-headless-491b8d9474af4a46b18546649a9a8d64`, SourceRun rendered opening. Every current owner and defeat/corpse/custody association restored, no spawn/death replay, collision rejection and recovery. |
| Legacy Stealth lifetime consumer | 72 headless checks; `ph-npc-relevance-dev/stealth.log`; actual sensing/CHAR with controlled provider without relevance opt-in, current cursors/retry and v2 boundary. |
| Existing current-v2 native compatibility | 234 headless checks on final code; `ph-population-headless-3d681761241e42038e6bc1d17cfeb9cd`, SourceRun retained P1 living writer `ph-population-rendered-e1a561f22dfc477f89b59b36d64f4079`. Exact owner reconstruction, no spawn/death replay, collision rejection and recovery. Earlier provisional reader `85baf238fc844b298712db3f9842c708` is superseded. |

## Findings corrected during implementation

- The initial resource omitted its domain envelope (`e460cc5a49b941b088e4ccfe1e0a54a8`);
  atomic publication rejected it. The corrected bundled resource publishes normally.
- Unit checks exposed floating precision at exact authored radius/Y edges. Bounds
  now use engine vector precision without a gameplay epsilon. Original failure
  remains in `unit-boundary-failure.log`.
- Early provisional timing skipped the cheap all-resident COMBAT boundary guard,
  which also settled performed player CHAR activity. Trace comparison caught a
  player fatigue/revision difference. The guard is restored; final opening/active
  all-vital comparisons pass. Early 5.52/10.45 ms samples are superseded.
- Actors created later in a session need their own initial cadence origin; current
  saved origins and first-assignment release replace an incorrect global reference.
- The first invalid-publication fixture (`bcb8297955664a9a8f4597ec6c4dc85d`) tried
  to live-edit already captured loose inputs. It now rescans installed-package
  inputs before publication, asserting actual rejection reasons and recovery.
  Runtime locking remains intact.
- First cold reader (`ph-population-rendered-14abeed86c164c4e84c1b7b1cc555ccb`)
  exposed a real hydration/binding transition mismatch. Hydrated relevance facts
  now remain capturable before live providers bind. A second reader
  (`45de948e9f7e47ef8a793213b93f331b`) restored every owner exactly but its fixture
  expected one nanosecond less than TIME's admitted fractional-tick carry. The
  final fixture asserts one normal interval and exact cooldown subtraction using
  the actual TIME packet; it does not relax equality.

## Review and deferred gates

New production files: `scripts/data/npc_relevance.gd`, `scripts/npc/relevance.gd`
and `content/npc/relevance.json`. Existing sensing/movement/COMBAT, NPC setup,
LOC source point read, native joins and provider composition receive focused
integration changes. Startup/launcher add relevance fixture routing; maintained
tests add `npc_relevance_cases.gd` and `ph_population_relevance_cases.gd`, extend
existing population assertions and record diagnostics in the performance trace.
Contracts/progress are linked without changing prior acceptance history.

All **21** exact assignment-owned run roots are inactive and compacted. Launcher/
manual cleanup removed **200 files /14,245,737 logical bytes**. Independent audit
verified **171** recovery members, **465** current source/input hashes and exact
source identity across the final eight integration commands, unchanged relevant
DATA-publication inputs, actual classic guards, both engine binaries and trace
equality. About **49.9 MB** of compact run evidence remains (268 files), plus small
source snapshots/unit logs in `ph-npc-relevance-dev`. No copied project/full build/
export was created or retained. Exact root/descendant containment, no-reparse,
ordinary engine/decoder inactivity and archive/member checks guarded native
PowerShell deletion, including original failures. Earlier P1/research/repair roots,
real player storage and external/reference/base data are untouched. Allocated bytes
were not measured. See `ph-npc-relevance-dev/{owned-runs,manual-compaction,final-verification}.json`.
HEAD remains unchanged and `git diff --check` passes. The independent audit
confirms only the twelve expected existing runtime/fixture files changed from the
fresh pre-gating baseline, plus five new production/fixture inputs. Documentation
changes are scoped to this follow-up and preserve existing work.

Bounded user review remains open. This does not close a PH row, parent task or
milestone. Comprehensive feature/project qualification, broad regression/
integration/stress/corpus/performance/platform matrices, and Windows debug/release
exports remain **deferred, awaiting explicit user instruction and authorization**
for that scope. Future real MAGIC/QUEST wake integration and existing unsupported
ranged/flying/special-capability boundaries retain their named gates.
