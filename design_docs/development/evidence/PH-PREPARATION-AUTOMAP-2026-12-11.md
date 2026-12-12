# PH actor preparation and automap follow-up — 2026-12-11

**Subsequent investigation:** The user requested a concrete runtime-design/engine
assessment. [Source traces and a controlled physics-rate comparison](PH-RUNTIME-DESIGN-INVESTIGATION-2026-12-11.md)
identify expensive state access and fixed-update pressure. That follow-up changes
diagnostics only; the implementation/measurement identities below remain intact.

Started **7:47:41 PM EST (UTC−05:00)** on clean HEAD `96c7bc8` (Work83).
Initial estimate: 75–120 minutes. The user requested implementing the first two
targets from the [cost attribution](PH-PERFORMANCE-ATTRIBUTION-2026-12-11.md)
and reevaluating their individual impact. This continues the
[PH polish assignment](../handoffs/PH-POLISH-INVISIBILITY-PERFORMANCE-PROMPT.md).
Completed **8:44:14 PM EST**, approximately 56.5 minutes elapsed.

Both refactors are implemented. **Automap is the clearer improvement; NPC
preparation produces a small sensing saving, with no demonstrated overall FPS
gain by itself.** Dense-group performance remains unresolved. All changes remain
uncommitted for user review; no comprehensive checkpoint or export ran.

## Changes and boundaries

- NPC exposes detached `sensory_actors` for a requested subset. Stock qualified
  CORE/CHAR/DATA/NPC/native owners share current content and requester-slot reads
  inside that call. Membership reuses the same admission logic. Association,
  availability, defeat/banishment, phase, content, session and requester/native
  proof are still checked for each actor. Derived owners keep point dispatch.
- After the perception provider returns, stock sensing prepares current NPC/CHAR
  observer views. Existing pure MOVE body queries resolve shared layout space
  lazily when an eligible observation needs geometry. Actor/body preparation ends
  at the existing provider/formula epoch or geometry fence, or function return.
  Stock encounter relations use the subset views only under qualified owners.
  Active custom MAGIC counters keep their original counter-before-observer-read
  order. No observation, ray, RNG draw, eligibility rule or schedule is skipped.
- LOC automap builds a prototype-shared lookup for stock immutable collision
  indexes, joining the existing collision BVH
  and subdivision BVHs. It preserves the original 2 mm collision-node and 2.1 mm
  subdivision-node padding, exact triangle-distance test and smallest-ID tie
  result. Segment IDs, compatibility signatures and subdivision version remain.
  Immutable centroids/padded bounds are prepared once; each survey shares a
  source's transform inside its existing eight-candidate operation. Witness ray
  order, current geometry checks, discovery and custom-provider dispatch remain.
  Custom collision indexes keep the original live tree getter/traversal per
  query, including replacements; no pure-data assumption bypasses their getter.

The new NPC dictionaries belong to the current query/observation operation and
serve NPC sensing or encounter relations only. They release on return or the
existing invalidation fence; nothing is retained across ticks or saved. LOC's
lookup/centroids belong to the immutable current segment index, serve exact hit
resolution/survey selection, and release with layout/session retirement. The
survey transform dictionary ends on return. Native SAVE still contains current
earned map knowledge and existing owner gameplay facts, never these lookups,
proofs, poses or diagnostics. No new receipts, histories or SAVE format changes.

## Unprofiled actual crowd measurements

Godot 4.7.2 `ed1daf0bf`, Intel UHD 630, D3D12 Forward+, 1152×648, VSync 1,
60-Hz physics, production `max_fps=0`. Same authored flat five-rat course and fixed
seed, 20 measured seconds after warmup. All 45 residents/bodies/sprites remain;
the normal scheduler updates 7–8 actors. No AI control, graphics reduction or
profiler is enabled. One demanding job runs at a time. Actual steering/contact
can vary with render scheduling; these are matched courses, not identical traces.

| Observation | Before | Final NPC changes / original map | Final NPC + map |
| --- | ---: | ---: | ---: |
| Mean FPS | 20.65 | 17.30 | 18.44 |
| Mean / median frame, ms | 48.432 / 48.590 | 57.808 / 52.382 | 54.236 / 50.057 |
| Frame p95, ms | 65.922 | 84.793 | 82.414 |
| Mean physics, ms | 14.533 | 14.749 | 14.684 |
| Physics median / p95, ms | 14.020 / 18.066 | 14.231 / 18.487 | 14.122 / 18.324 |
| Sensing, ms/tick | 3.696 | 3.651 | 3.637 |
| NPC movement, ms/tick | 3.672 | 3.764 | 3.806 |
| NPC melee, ms/tick | 1.401 | 1.422 | 1.423 |
| Player motion, ms/tick | 2.973 | 3.058 | 3.026 |
| NPC AV update, ms/tick | 1.004 | 1.029 | 1.044 |
| Automap, ms/tick | 0.643 | 0.646 | 0.564 |
| Tactical coordinator, ms/tick | 0.357 | 0.376 | 0.375 |
| World GPU, ms | 12.445 | 12.386 | 12.282 |
| Frames / physics ticks | 413 / 1202 | 345 / 1201 | 368 / 1201 |
| Travel, m | 71.004 | 70.945 | 70.945 |

The final pair isolates **0.082 ms/tick less automap work (12.6%)**; relative to
the initial baseline it is 12.3%. Earlier combined candidates measured
0.552–0.560 ms/tick, about 13–14% below the initial map cost. Final sensing saves
0.045 ms/tick in the NPC-only comparison, and 0.059 ms/tick with both refactors.
Other phase timings vary in unchanged direct owners. Earlier combined candidates
ran at 22.47 and 23.06 FPS /14.420 and 14.352 ms physics. These variations are
large relative to the saving: **a stable overall FPS gain is not established**.
Do not report the best candidate as a guaranteed improvement or omit the slower
final samples. The course remains far below the historical five-rat 60-FPS case.

## Function and small-boundary attribution

Same 2048-row script profiler configuration as the previous accepted current
capture, no native-child tracing. Before code is `0654b25`; its runtime scripts
and content match task-start `96c7bc8` (`git diff --quiet` passed). Final capture
contains begin/end/total packets and zero dropped-message events, normalized by
1206 /1203 physics ticks. Inclusive parent/child rows overlap and must not be
added. Compiler warnings and the existing Windows root-certificate diagnostic
are recorded; no script execution error occurred. Profiling is not FPS evidence.

| Workflow, inclusive ms/tick | Before | Final | Interpretation |
| --- | ---: | ---: | --- |
| Sensing | 4.213 | 4.060 | Small improvement, about 3.6% in this capture |
| Automap | 0.797 | 0.668 | About 16% lower under instrumentation |
| Automap hit lookup | 0.314 | 0.215 | About 32% lower; included in automap |
| NPC movement | 4.259 | 4.204 | Still a large cost; direct movement code unchanged |
| NPC melee | 1.655 | 1.591 | Direct attack code unchanged |
| Player physics | 3.403 | 3.339 | Direct player code unchanged |
| NPC animation/audio | 1.180 | 1.169 | Audio remains 0.417 ms, 41 instances/tick |
| Tactical coordinator | 0.412 | 0.410 | Essentially unchanged |

Point NPC current checks fall 42.63→19.69/tick; `operation_current`
47.62→24.77; `sensory_actor` 34.63→19.69. The shared helper still checks every
requested actor: those removed point calls are not removed observations.
LOC `_view` falls 112.03→103.34/tick across the combined refactors. Body work
moves from point calls into one additional `sensory_poses` batch. The new helper's
0.741-ms inclusive row includes the factored preexisting roster admission and
subset work; it is not wholly new work. Qualified-owner checks themselves grow
0.017→0.042 ms/tick. These costs explain why reduced point-call counts do not
translate into a large AI saving. CHAR encounter reads stay about 72/tick.

The maintained ABBA small-batch benchmark also limits the claim: four actor views
are **slower** through batch preparation (headless 22,681 versus 19,565 µs total
for 400 reads/path); seven are almost tied (32,837 versus 33,583). Rendered results
show the same pattern. Forty-two-member roster admission is faster (42,191 versus
61,512 µs; native association 33,400 versus 79,786 for 200 reads/path), but that
does not establish large savings for the actual 7–8-observer course. Flattening
the initial extra passes improved the helper; the final measured overhead is
still included above. There is no runtime enemy-count threshold or AI limit.

Automap's independent old layered reference and new joined lookup agree on
448 seam/boundary/overlap positions plus existing and custom-tree cases: 545
checks in each mode. Final interleaved 896-query comparisons measure 30,224
versus 51,018 µs headless and 31,192 versus 50,744 rendered, about 39–41% less
lookup time (the earlier candidate measured 43%). This is a synthetic
lookup result, separate from the actual PH survey saving. Complete PH index
preparation covers **365 sources /43,675 segments**: the added joined lookup takes
25,046 µs of the 2,676,344-µs total build, about 0.94%. It trades immutable
prototype-shared lookup memory/preparation for less repeated survey work.

## Focused coverage and evidence reuse

Development root: `main_project/tests/.runs/ph-preparation-map-dev/`.
`crowd-summaries.json`, `profile-delta.json`, raw profiler captures,
`final-source-identity.json`, map before/final snapshots and per-check logs retain
identities and measurements. All full roots are in `owned-roots.json`.

| Check | Development label or run suffix | Result |
| --- | --- | --- |
| NPC subset admission, failure/current/native/revocation/content/scope/custom dispatch and detached views | `roster-subsets-flattened`, `roster-final-rendered` | 48 headless /48 rendered passed |
| Actual CORE/CHAR/NPC observer reads with controlled pure MOVE/LOC, lazy geometry, death/revocation/content/scope, custom opt-out/counter qualification | `sensing-flattened-headless`, `sensing-final-rendered` | 17 /17 passed |
| Observation state equivalence and actual callback-fence invalidation of prepared observer/target poses | `crowd-pose-fence-headless`, `crowd-fence-final-rendered` | 104 /104 passed |
| Native prepared query boundary/custom fallbacks | `prepared-native-headless` | 53 passed |
| Exact old/new automap lookup, overlaps/seams, shared prototype lookup and custom live tree getters/replacements | `map-custom-headless`, `map-custom-rendered` | 545 /545 passed |
| Native survey rays, ordering, geometry changes, custom fallback and retirement | `map-prepared-headless`, `map-prepared-rendered` | 175 /175 passed |
| Map owner; closed/opened doors/ceilings and failed disclosure | `map-owner-headless`; `map-disclosure-{headless,rendered}` | 157;19 /19 passed |
| Real paid utility spells and actual NPC concealment consumers | `magic-utility-headless-b3b2742e6a604544a8446f2ebad99d40` | 95 passed |
| Actual full PH map writer/native restore and independent cold reader | `ph-automap-rendered-73ed406325324a3188be00c864bd0f3e` | 34 writer /16 separate-process reader passed |
| Actual first-Imp saved route/combat | `ph-hud-rendered-38cb79e43d7d48099219e5b9c567933f` | 16 passed; player died, so retreat not exercised |
| Before /final NPC-only /final combined actual crowd | `c80b390a…` /`ed302d6d…` /`9e6634c6…` | 82 each passed |
| Final function capture | `ph-population-rendered-f59ae947590f42aa8d92f5b414159810`, `final-preparation-map-five` | 82 game checks; capture valid |

The native Imp check reads the protected earlier checkpoint without modifying its
source root; its existing Daedric dagger remains equipped. Travel measured
59.57 FPS, hall 57.49, short room entry 46.27 and engagement 59.45 until player
death. Hall recorded two actual spell releases. These are current integration
observations, not a deterministic before/after comparison: combat/cast sequences
and sample durations differ, and retreat was unavailable after death.

The real map/MAGIC/Imp courses ran after the custom-counter qualification fix and
before the final admission-loop flattening. That last change removes temporary
passes/allocations only; it preserves fields, ordering and admission predicates.
Fresh final headless/rendered subset and callback checks plus actual final crowd
and profile cover the change. The unchanged map geometry/knowledge/SAVE, paid
effect and Imp observations remain reusable under their actual identities; the
long courses were not replayed just for the shared file hash. Earlier unrelated
spell, flight, player motor and native-owner evidence retains its recorded limits.

Final review also restricted prepared collision traversal to the exact stock
immutable index. Custom indexes now use the original live tree read; nine added
checks prove no getter call during preparation, a getter call on each no-hint
query, immediate replacement observation and unchanged explicit-face behavior.
Fresh 545-check headless/rendered runs cover both stock and custom paths. This
guard leaves the measured stock graph construction/traversal unchanged, so prior
stock crowd/profile/native-map measurements remain relevant, explicitly from
before that guard. `measured-source-identity.json` and `final-source-identity.json`
distinguish those sources; no long course was claimed as a new execution.

Commands for the current crowd use `tools/verify_ph_population.ps1 -Mode rendered
-Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails`. The NPC-only
helper temporarily restores the two exact original automap scripts, records
source identity and restores final bytes in `finally`; no engine overlaps that
source swap. Development `profile.ps1` supplies a loopback capture port. Small
tests run through their maintained `res://tests/*_cases.gd` entry points with
disposable APPDATA and logs. Native map uses `review_dungeon_automap.ps1 -Mode
rendered -Stage writer`; Imp uses `review_ph_hud.ps1 -Stage imp-combat` with the
protected source checkpoint and detailed timings. Full parameter/source records
remain in each fixture report.

## Reevaluation and remaining work

1. The common AI chain still dominates: roughly 3.64-ms sensing, 3.81-ms movement
   and 1.42-ms melee in the final unprofiled course. The earlier 1.256-ms idle-AI
   control saving was an upper bound, not a removable preparation budget. This
   refactor recovers only a small part. A deeper follow-up should isolate the
   remaining per-actor geometry/admission/preparation costs without suppressing
   observations or weakening callback/collision fences. No larger safe movement
   saving was established here; the ground kernel is not a demonstrated regression.
2. Player motion is about 3.03 ms/tick. The previously identified traversal/water
   preparation remains a substantial separate target, followed by creature audio
   (0.417 ms profiled, still 41 updates/tick). Neither was changed in this pass.
3. Automap is now about 0.56 ms/tick, a verified improvement but a smaller remaining
   share. Further changes need to preserve all earned visibility/discovery rules;
   the lookup microbenchmark is not a promise of the same whole-frame percentage.
4. Spell/tactical coordination is about 0.375 ms in this crowd course. Rats/bats
   still skip spell selection. Actual Imp casting is a different workload; these
   measurements do not establish a general spell-selection or flight regression.

For human review, use the same character/settings and camera in ordinary Explore
PH: stand/walk the opening with no effect and each stock paid Invisibility tier,
then approach the first Imp via the first-rat route. Compare the same view with
two pursuing rats and a larger mixed group; record actual pursuers and FPS.
Human feel review, dense-group performance and existing PH/parent/joint gates
remain open. Comprehensive qualification, broader stress/platform sweeps and all
Windows exports remain **deferred, awaiting explicit user instruction and
authorization**. No gameplay, population, resolution or renderer tuning was used
to mask the remaining cost.

## Review files and retained outputs

Runtime changes are [NPC admission](../../../main_project/scripts/npc/enemy_construction.gd),
[sensing](../../../main_project/scripts/npc/sensing.gd),
[encounter facts](../../../main_project/scripts/session/m2_encounter_facts.gd),
[map index](../../../main_project/scripts/loc/automap_index.gd) and
[survey](../../../main_project/scripts/loc/automap.gd). Maintained coverage changes
are [roster batches](../../../main_project/tests/npc_roster_batch_cases.gd),
[actor/body preparation](../../../main_project/tests/npc_sensing_preparation_cases.gd),
[callback fences](../../../main_project/tests/npc_crowd_read_cases.gd) and
[exact map queries](../../../main_project/tests/automap_hit_query_cases.gd).
The NPC construction/sensing and automap contracts, PH progress, IMP-024 and prior
attribution follow-up link this delivery without changing acceptance status.

All owned engines/listeners/launchers exited. Cleanup was limited to the eleven
exact task-created run roots and this development root. Unique current saves,
settings and mod inputs are recoverable from verified archives; raw reports,
captures, profile data and source identities remain. Only inactive reproducible
caches/payload directories and byte-identical duplicate reports were removed.
Independent retention verification checked **13 archives /131 members** and ten
changed source/test file identities. These roots retain approximately **107.4 MB
logical** including the compact evidence; no copied project/export remains.
Global/allocated storage was not measured. Prior investigation roots and the
protected Imp checkpoint were not assigned for cleanup or modified. Exact plans,
actions and verification are in `cleanup-plan.json`, `cleanup-result.json`,
`review-cleanup-result.json` and `retention-verification.json` under the development
root. `git diff --check` and links in the seven changed documents passed.
