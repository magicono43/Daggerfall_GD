# PH active-enemy performance — 2026-12-11

**Later history investigation:** The `3cefc18` comparator below already followed
the first flying-population performance loss. Fresh execution of the actual last
optimization revision, `74c8c48`, reproduces 59.96 FPS with five rats. See the
[history follow-up](PH-PERFORMANCE-HISTORY-2026-12-11.md) for the commit sequence,
immediate successor comparison and population isolation. Earlier measurements
and their limits remain as recorded below.

Started **4:04:12 PM EST (UTC−05:00)**, HEAD
`2821521621a8979b8a1c838faa107cfe26a6ba38`. Initial estimate 90–150 minutes.
Completed **5:55:10 PM EST**, approximately 111 minutes elapsed.
The focused implementation and courses passed; final retention/text checks are
recorded below. This is a repair delivery for player review, not parent acceptance.

## Assignment and result boundary

Continuation of the user's [PH polish assignment](../handoffs/PH-POLISH-INVISIBILITY-PERFORMANCE-PROMPT.md):
investigate two rats, several pursuing enemies, the first Imp room, recent MAGIC/
ranged/flying additions and possible perception through floors. The user clarified
that the faster version might predate MAGIC entirely. Prior committed
[GPU/query repairs](PH-GPU-QUERY-PERFORMANCE-2026-12-11.md) remain separate evidence.

This pass repairs repeated physical-activity settlement, unused blocked-NPC route
preparation, idle source-mechanism packets, repeated traversal DATA reads,
individual automap survey queries and unused noncaster availability packets.
It does not establish 60 FPS for arbitrary groups or finish whole PH/IMP/milestone
qualification. Changes remain uncommitted; player feel review is open.

## Reproduction and historical comparison

All frame measurements use Godot 4.7.2, Intel UHD 630, D3D12 Forward+, 1152×648,
VSync on, 60 Hz physics and ordinary live owners/rendering. The authored rat-room
courses use stock production frame pacing (`Engine.max_fps=0`); the actual Imp
course retains the launcher 60-FPS cap. No NPC, spell, automap, sprite, collision,
lighting, resolution or renderer was disabled for a claimed repair. Function
profiling runs are diagnostic evidence, excluded from normal FPS comparisons.

The two/five-rat courses use their maintained authored room/input fixtures with
the complete current composition. They are not the user's exact three-species
encounter or a claim about every dungeon room. Current population is 42 residents,
or 45 with the five-rat course's three additional authored sources. The ordinary
native Imp route has 41 living residents after the opening rat's real defeat.

| Course | Current before repairs | Final compatible repair | Mean physics before → after |
| --- | --- | --- | --- |
| Two rats,12 s running pursuit |37.84 FPS |55.86 FPS |13.206 ms →11.676 ms |
| Five rats,20 s running pursuit |9.45 FPS |20.29 FPS |15.629 ms →14.562 ms |
| Actual first-Imp hallway,6 s |39.40 FPS |55.70 FPS |12.807 ms →11.269 ms |
| Actual first-Imp engagement |55.77 FPS during the short live prefix before defeat |About 60 FPS over 12 s |12.270 ms →10.441 ms |

| Natural course frame distribution | Median before → after |95th percentile before → after |
| --- | --- | --- |
| Two rats |28.800 ms →16.757 ms |35.653 ms →27.451 ms |
| Five rats |102.906 ms →49.141 ms |141.018 ms →66.655 ms |

Final roots are `ph-population-rendered-49e38b7de45e473d99411427dc24d811`
(two), `ph-population-rendered-59461e7031854c5589f3eb0fd66578b3` (five), and
`ph-hud-rendered-5119c523f64f46c9a5f40d1ee0d6e8ea` (Imp). Current baselines
are `ph-population-rendered-63c880d6b8b148c7b225673f5a987667` and
`ph-population-rendered-ee747a3a4eaf402289698d8534872176`.

The Imp samples use the same protected character 1/generation 2/slot 1 checkpoint
from `ph-hud-rendered-6919322a5ff24bc6bf75b9dfc21c9271`, with the stock Daedric
dagger already equipped. Before evidence is the protected unprofiled
`ph-hud-rendered-3b77a8610640493a85e6a84aad0a8693`. The earlier engagement ended
in defeat, so its shorter duration/cast sequence is not a matched 12-second battle.
Navigation samples include fixture steering and are not steady-state GPU tests.
Neither a failed nor defeated retreat establishes successful retreat performance.
The final run did complete a live retreat, about 58.21 FPS. It produced two actual
Imp releases in the hallway and 13 physical component deliveries, four positive,
applying 26 health damage. There were no new releases during its 12-second engaged
sample. The preceding compatible batch (`ff990bdee3834fec896b52d43cc4f58a`)
measured 59.82 FPS with three releases during engagement; it predates only the
disabled-assignment query skip. Those caster mechanics are unchanged, but that
observation is not claimed as execution of the final source. Actual input,
positions and opportunity outcomes vary across these ordinary runs; this is not
a claim of identical spell sequences or continuous-projectile performance.

For the pre-MAGIC comparator, executed an isolated snapshot of
`3cefc18be16a0104a60b20efb6e7801a5170b013` (2026-12-07), using the same engine,
unchanged native adapters and original historical gameplay code. Two rats reached
60.00 FPS /9.100 ms physics; five reached 40.74 FPS /13.325 ms. That chosen revision/
route does not reproduce the user's recollection of five enemies near 60; it does
confirm a substantial later regression. It contains 38/41 actual residents, four
fewer than current, and predates the new common features. This is a historical
composition comparison, not isolation of MAGIC alone.

Historical setup needed six exact CRLF byte reconstructions: Git archive's LF
bytes did not match the unmodified code's historical content pins. Every recovered
file matched its original expected SHA256 exactly; no pin or runtime validator
was weakened. Native sources matched current (`git diff --quiet <old> HEAD --
main_project/native`, exit0), so existing native DLLs were copied without building.
Only launcher HEAD metadata and the historical five-rat fixture's obsolete
population expectation were corrected. Setup diagnostics were removed before the
historical gameplay measurements. See `historical-byte-recovery.json` and
`historical-project.json` under the development root below.

The original current/historical two-rat reports failed only their obsolete
32-resident expectations (actual42/current and38/historical); their timing and
movement observations remain evidence, but those runs are not passing integration
courses. The maintained current fixture now derives its expected count from the
shipped scenario, retaining all sources. Ten later sources are relative to that
old 32 expectation; only four were added after the selected December7 snapshot.

## Measured causes and repairs

At 60 physics ticks/s,15–16 ms of main-thread work per tick leaves little time for
drawing. Multiple catch-up ticks then precede each draw. The resulting FPS cliff
is much larger than a simple reciprocal of one physics sample. CPU/GPU work
overlaps; their timings must not be added as serial frame costs. Lit world GPU
cost remains, and these repairs do not claim to resolve the separate mixed-
transparency D3D12 failure recorded in the earlier GPU ledger.

The pre-MAGIC five-rat sensing/movement/melee phases were approximately
3.81/3.53/1.62 ms. Current baseline was3.44/3.54/1.71 ms: the core pursuit work
was not itself the whole regression. New common movement preparation, automap
(about 0.75–0.81 ms), tactical spell coordination (about 0.43–0.49 ms) and other
frame work consumed the remaining margin. The built-in two-rat function capture
contains 724 physics ticks and is diagnostic only; profiler overhead caused its
95 rendered frames to fail the fixture's100-frame minimum.

- **Actual physical intake owns the player activity boundary.** The old broad
  melee-opportunity guard called `ground.retry_activity`193 times in 724 ticks,
  including empty opportunities. The qualified stock physical owner now settles
  performed player work immediately before numeric settlement/target writes.
  Empty opportunities need no flush. Failed delivery retains the exact request;
  completed delivery does not flush again. Captured projectiles do not reacquire
  their original attacker. Reentry and scope replacement reject. Custom/derived
  coordinators/providers retain the old conservative path unless they explicitly
  support the new contract. Actual MOVE still performs ordinary periodic
  settlement and all required consequence boundaries.
- **Blocked NPCs keep their existing retry deadline.** Until that deadline, the
  pure stock path reads current restrictions/observations without preparing unused
  route/media facts. The due retry, impulse, unfinished contact/media, changed
  actor/target/mode and custom providers keep the normal planning path. No retry
  duration, movement speed, sensing or opportunity clock changed.
- **Idle source mechanisms avoid a motion operation.** The original throne-lift
  bridge prepared/attested/committed a three-member packet every player tick while
  idle and remote: about 0.65 ms/tick in the function capture. The new same-call
  proof requires the actual coordinator, current LOC binding, unchanged scene and
  native poses, original pristine collider incarnation, no motion/chain/proposal/
  outstanding acknowledgement, and no current/nearby player support. Native
  triangles remain solid. Motion, nearby contact, attachment, pending recovery or
  failed proof restores the full existing protocol immediately. No idle receipt
  or stored collision authorization is added.
- **Traversal uses the existing immutable MOVE policy lookup.** It no longer
  separately copies the same stock traversal definition each tick. Existing DATA
  owner/content invalidation, custom query dispatch and detached public outputs
  remain. Both physical water points are still queried afresh on every call.
- **Automap surveys now batch their eight candidates and ordered witnesses.**
  The same centroid rays, exact segment/tie lookup, first/second protection rays,
  range, disclosure order and cadence remain. Current scope/view/visit/mechanism
  fences precede publication. Failed packets grant no knowledge and release the
  unfinished sweep. Custom point providers keep their original path unless
  explicitly qualified for the existing pure batch interface.
- **Noncasters do no unused tactical availability work.** They already returned
  before spell selection. The repair additionally skips their repeated per-actor
  packets after current roster admission when the stock immutable assignment is
  `none` and there is no tactical state, claim or decision. Unknown assignments,
  pending work and custom providers/owners retain the original checks. Actual
  resident removal releases the binding before that optional skip. Enabled
  casters retain both fresh checks; their unused layout-ticket copy is borrowed
  through the existing read-only API. All MAGIC effects continue independently.

The player career/trait reads also appeared in the profile, but their source
already existed in the December7 comparator. They were not presented as a newly
introduced MAGIC regression or changed in this pass.

The authored crowd fixture also exposed an integral JSON-axis admission defect:
`5.0` failed an integer-array membership test despite satisfying the declared
numeric enum. `mechanism_actions.gd` now uses the shared integral 1..6 validator.
Fractions, invalid types and out-of-range values still reject. The fixture updates
full-record guards for its intentionally authored source copies, including motion
records; source/resource guards are not bypassed. Unknown raw-axis policy is not
changed.

## Floors, nearby enemies and the discarded Archer experiment

Actual native PH sight/hearing probes in both directions were blocked between the
first-Imp hallway/room and the vertically adjacent actors, including the two rats
above. Their targets were empty; they did not join the measured Imp pursuit. The
live schedule contained Imp16, bat17 and Archer5 (travel additionally bat6).
An independent native concave-floor fixture confirms bilateral sight/hearing,
prior-hearing and sleeper behavior, plus removal and stale-geometry rejection.
This does not prove that every arbitrary seam in the dungeon is solid.

Scheduling and awareness are separate: a nearby actor can receive ordinary
updates while actual geometry prevents acquisition. Rat/bat policies are `none`;
they were not selecting magic spells. The actual Imp's enabled spell phase
remained a measurable cost, rather than the entire frame loss.

The recently added Archer is unbound in the stock relevance table and therefore
uses conservative full updates. Tried a separate additive profile using exactly
the existing dungeon bands, without changing the old ground record. Owner checks
passed 90/headless and 90/rendered, but the saved route correctly rejected the new
resident binding (`invalid_owner_links`, base/rules), and Archer5 still ran on all
1200 five-rat ticks because it was within the ordinary proximity band. That
experiment's 21.94 FPS cannot be credited to Archer sleeping: it did not sleep.
The profile/test edits were removed; no relevance data, cadence or native link
validator change is delivered. Its diff, source proposal and failed load remain
diagnostic evidence. Compatible native load was then rechecked successfully.

## Owner records and native boundary

Changed production files below are relative to `main_project/`:

| Boundary | Files |
| --- | --- |
| Actual physical settlement | `scripts/combat/enemy_attacks.gd`, `scripts/combat/physical_settlement.gd`; `scripts/session/m2_encounter_facts.gd`, `scripts/session/native_local_provider.gd` |
| Current movement preparation | `scripts/move/source_mechanisms.gd`, `scripts/move/mechanism_motion.gd`, `scripts/move/traversal_motor.gd`; `scripts/npc/movement.gd` |
| NPC tactics and diagnostics | `scripts/npc/spellcasting.gd` |
| Map survey | `scripts/loc/automap.gd` |
| Integral resolved motion-axis admission | `scripts/data/mechanism_actions.gd` |

Maintained owner fixtures are listed in the coverage table. Actual route/course
updates are in `tests/ph_door_cases.gd`, `ph_imp_performance_cases.gd`,
`ph_pursuit_crowd_cases.gd`, `ph_rat_frame_cases.gd` and `ph_rat_kiting_cases.gd`.
The two launchers, `tools/review_ph_hud.ps1` and `verify_ph_population.ps1`, expose
the optional AI diagnostics. Affected contracts, IMP-012/020/024/026/042 and the
PH review link this record without changing acceptance/readiness status.

No SAVE schema, migration, content default, stored actor history or permanent
authorization cache is introduced. Existing owner state remains authoritative.

| Record | Purpose / consumers | Release |
| --- | --- | --- |
| Physical operation/request | Original COMBAT settlement and failed boundary retry | Existing producer acceptance/release or scope retirement |
| NPC disabled assignment | Existing immutable resident capability lookup / tactical owner | Actual unavailable/defeated resident or session retirement |
| NPC retry deadline | Existing current route retry / MOVE | Due retry, changed context, completion or retirement |
| MOVE immutable policy lookup | Existing resolved DATA value / water and traversal readers | DATA owner/content replacement or actor retirement; custom DATA is not cached |
| Idle mechanism proof | Current native/scene/collider/support facts / one MOVE prepare call | End of that call; nothing saved |
| Survey requests/hits | Current eight-candidate disclosure / LOC | Synchronous publication/rejection; only the existing unfinished cursor survives |
| Optional per-actor timings | Latest diagnostic interval / DEV fixtures | Next update or scope retirement; never SAVE |

Unfinished physical/contact/mechanism work still gates unsupported native capture
and cannot be erased to improve performance. Existing new-game/native providers
qualify the physical boundary explicitly. The compatible protected native
generation is read through stock Load Game; current providers and derived runtime
bindings rebuild through ordinary reconstruction. Earlier active/rider lift
evidence remains applicable to its unchanged full protocol, supplemented here by
native idle→moving→idle, near-player, stale-resource/pose and recovery checks.

## Focused coverage and exact evidence

Development root: `main_project/tests/.runs/ph-active-enemies-dev/`.
`baseline.json`, `owned-roots.json`, original function captures, source snapshots,
small-check stdout/stderr/engine/process records and compact comparison JSON
identify this work. Real courses retain `source-identity.json`, fixtures, native/
classic input identities, results, raw timing arrays and owned-child exit records.

| Maintained check | Headless / independent rendered result |
| --- | --- |
| `physical_actor_boundary_cases.gd` |32 /32 passed: order, failure/retry, completed delivery, captured source, retirement, reentry and custom fallback |
| Original `enemy_activity_boundary_cases.gd` |16 /16 passed, restored intact |
| `npc_fragment_context_cases.gd` |33 /33 passed, including waiting/current restriction/expiry |
| `npc_disabled_spell_queries_cases.gd` |22 /22 passed, including current membership pruning, pending work and custom dispatch |
| `source_mechanism_idle_cases.gd` |36 /36 passed with actual native triangles and unchanged checkpoint |
| `player_water_policy_cases.gd` |33 /33 passed, including specialist output, current water, content/owner changes, custom DATA rejection and retirement |
| `automap_prepared_queries_cases.gd` |175 /175 passed, including identical per-batch earned order/cursor, real collision and stale/failing publication |
| `npc_vertical_occlusion_cases.gd` |13 /13 passed with actual two-storey collision |
| `mechanism_action_axis_cases.gd` |26 /26 passed, including integral JSON floats and invalid values |
| Compatible cold native Imp setup |10 headless assertions passed after removing the Archer experiment |
| Final natural two/five-rat courses |79 /82 rendered assertions passed, 1200+ five-rat physics ticks; all original residents retained |
| Final ordinary Imp course / independent native reader |18 rendered assertions passed, including actual spell release, physical damage and successful live retreat |

Commands (repository root, run serially for frame measurements):

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-two -ProductionFramePacing -AIDetails -TimeoutSeconds 360
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus frames-crowd -CrowdCount 5 -ProductionFramePacing -AIDetails -TimeoutSeconds 360
& ./main_project/tools/review_ph_hud.ps1 -Mode headless -Stage imp-smoke -SourceRun C:/Godot/Projects/Daggerfall_GD/main_project/tests/.runs/ph-hud-rendered-6919322a5ff24bc6bf75b9dfc21c9271 -TimeoutSeconds 180
& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage imp-combat -DetailedTimings -AIDetails -SourceRun C:/Godot/Projects/Daggerfall_GD/main_project/tests/.runs/ph-hud-rendered-6919322a5ff24bc6bf75b9dfc21c9271 -TimeoutSeconds 600
```

Small SceneTree checks use the isolated `check.ps1 -Test <basename> -Mode
headless|rendered -Label <unique>` runner retained in the development root. These
are focused owner checks, not comprehensive feature/project qualification.

Original failed setup/profile runs remain listed in `owned-roots.json`: stale
counts, changed authored motion guards, JSON enum admission, historical pinned
bytes, a discarded setup probe indentation error and short-check fixture setup
errors are distinguished from product failures. The first profiled Imp retreat
hit a fixture null-space access after actual defeat; the route helper now stops
when the real session/simulation retires. Defeat still does not pass a successful
retreat assertion. An initial new physical test accidentally replaced the
similarly named existing boundary fixture; it was moved to its own file and the
original restored and independently rechecked.

One intermediate five-rat run (`b4f1a97dbc1043159b544941ef6e355f`) overlapped a
short rendered axis check. Its82 functional assertions passed, but its timing is
excluded from the final comparison. The clean rerun and the final small change's
affected courses ran without another engine/verification workload. Single-run
FPS near the scheduling limit varies; these are observed values, not a statistical
hardware guarantee. No broad matrix, export or unrelated suite was run.

## Review and remaining work

Use ordinary Explore, the stock FPS display and the route cave → first rat →
first Imp hallway/room. Compare walking there with the Imp and bat active, then
the two-rat room and several enemies pursuing together. Use a Daedric weapon for
the opening rat. Real combat can defeat the character; no invulnerability or
reduced enemy count is part of the repair.

Dense groups still have substantial sensing, collision/movement and melee cost;
the five-rat result does not regain the selected historical41 FPS. Automap exact
segment lookup and active caster decisions also remain measurable. The unbound
Archer policy is a separate compatibility/design follow-up, not a proven fix for
this nearby-group case. No claim of all FPS problems being solved is made.

Comprehensive feature/project qualification, broad regression,
stress/performance/platform/corpus matrices and Windows debug/release exports
remain **deferred, awaiting explicit user instruction and authorization for the
specific scope**. Parent/joint/PH-row/milestone and player acceptance statuses
are unchanged.

## Current-task retention

All owned commands returned and ordinary activity checks found no active Godot
before/after cleanup. Removed the one 205,434,218-byte copied historical project
(2718 remaining files, including native/cache copies), its 10,127,244-byte
reproducible Git ZIP and 361 runtime/cache files /20,859,340 logical bytes.
These are gross removal figures, not a net or allocated-storage claim. Historical
evidence was relocated first: 82 files from seven exact nested roots now live at
`ph-active-enemies-dev/historical-evidence/<original-root>/`. Original reports
still describe their executed paths; no runnable historical project remains.

Recovered historical pin bytes and the exact two tool/fixture deltas remain in
`historical-inputs.zip`; other unique runtime inputs were archived before removal.
New archive members were independently verified (116 members), and 2030 recorded
source hashes from the three final real courses matched the current source.
Existing launcher-verified archives were reused unchanged. Exact roots, guarded
cleanup plan/result and final verification are under the development root. The
small cleanup verifier initially constructed an extra dot in an archive-index
filename; correcting that path affected no inputs or archives and required no
engine rerun. `git diff --check` passed. Documentation links were checked without
restarting game engines.

At the retention measurement, 21 owned top-level roots retained 695 files /
261,657,035 logical bytes, including the seven relocated historical evidence
roots and excluding the small final retention record/metadata updates. Zero
completed full project copies remain. Raw timing/failure reports, source/input
identities, selected captures and recoverable unique inputs are retained; no
allocated-storage measurement was needed.

Only exact current-task roots are eligible for cleanup. The protected earlier
native source and baseline Imp evidence remain untouched. Global historical run
storage and allocated size are unmeasured; no repository-wide inventory or older-
root maintenance was started.
