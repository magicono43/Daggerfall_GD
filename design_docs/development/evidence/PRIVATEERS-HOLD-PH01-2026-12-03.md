# PH-01 — ordinary five-block geometry delivery

**Movement follow-up, 2026-12-03:** Selected user-reported cave/dead-end and
bookcase stair routes now have focused player movement repairs and source-route
coverage; wall drift, damaging landings and a stair-side air recovery are tracked
in the [movement ledger](PH-MOVEMENT-POLISH-2026-12-03.md). This does not qualify
every connected branch, source population, exterior transition or later owner.

The issued [implementation prompt](../handoffs/PH-01-PRIVATEERS-HOLD-GEOMETRY-PROMPT.md)
authorizes this implementation. Started **2026-12-03 10:31:18 EST (UTC−05:00)**
at clean HEAD `e41374a8175a0a5f2192876b7b09ecbcaa988bcb`. Initial estimate90–150
minutes; reuse of pinned observations shortened this to a final 10–20 minute
estimate at 11:01. Changes remain uncommitted. User feel review/acceptance is open.

## Implemented scope and reuse

Normal project startup now offers **Explore Privateer's Hold** and five labelled
survey entries on the same title. The existing `start_m2` entry vehicle, provider,
CORE operations/readiness, DATA publication, LOC assembler/marker resolver, MOVE
capsule/ground control and AV material/billboard/view consumers do the work.
There is no second importer, controller, scale conversion or hardcoded dungeon
scene. New Game still opens the character creator.

The project-authored `packs/ph#privateers-hold` composition preserves all five
source placements,365 models /137 selectors,186 flats and 71 light records.
Eight explicit source socket envelopes are checked. All 58 door leaves remain
solid and visible. The 130 non-editor flats now use real AV billboard profiles;
56 editor markers remain metadata, including 25 fixed/17 random enemies and 8
treasure markers. No rat, authored loot or live combat owner is initialized.

The [source/region/route register](PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md)
contains exact identities, source bounds groups, checked survey anchor coordinates,
connection conditions, mechanism graph, unknown27 and remaining traversal limits.
Its [region inventory](PRIVATEERS-HOLD-PH01-REGIONS.json) records separated model
bounds groups as review evidence. South/East/North survey samples are in detached
source geometry. No block moves or invented connecting passages are introduced.

Geometry review policy: static/closed doors, inactive mechanisms, unspawned source
population/treasure, ambient plus carried inspection lighting. No door leaves or
structural walls are omitted. Survey entries are explicit fresh-session requests
using guarded source flats, original route intent and full MOVE support/clearance;
no raw teleport or noclip. Review-facing directions are explicitly authored in
DATA to face useful parts of each space. The ordinary opening retains authorized
DFU north-facing; original-executable facing was not verified.

Scenario requirements and native capability now agree: the fresh title selection
is `privateers-hold-geometry` /`dungeon-geometry-native-v1`, with no combat/effects/
possessions. Historical melee/walking definitions retain their separate identities
for existing consumers. The old room integration runners stop with a clear
retirement message and direct users to the maintained PH successor. Generic owner
fixtures and historical P1–P5 evidence remain intact; they are not rerun as gates.

## State, owners and current SAVE boundary

| Record | Owner / purpose / required consumers | Release condition |
| --- | --- | --- |
| Scenario, five-block layout, review routes, resource and scenery definitions | DATA; replaceable definitions for title/provider, LOC/MOVE and AV; normal shipped→MOD→loose validation and content locking | Published definition/content lifetime; replaced content requires a new compatible selection |
| Captured selected route/scenario/layout preparation | Entry coordinator under original CORE operation; needed by preflight, WORLD initialization and MOVE placement | Delivered readiness clears `_entry`; cancelled/failed/retired operations release their preparation without destroying a still-owned replacement candidate |
| Guarded `geometry-review` landing index | LOC; review aid referencing a source flat without changing that flat's gameplay purpose; consumed by MOVE | Candidate cancellation/rejection or active geometry retirement |
| Geometry/bindings/source action and marker metadata | LOC; current collision, materials and source identities for MOVE/AV and future owners | Replacement/retirement; useful source metadata remains in definitions |
| Exact assembly retry receipt | LOC; exposes only currently prepared/committed geometry to the original requester | Supersession, prepared cancellation or owning geometry retirement; at most current+prepared requests, no cumulative outcome history |
| Physical capsule, ground state and pools | MOVE/CHAR/TIME; authoritative ordinary movement and current state | Normal owner/session lifetime; SAVE captures their currently supported state |
| Material/billboard/light/view/audio bindings | AV; current appearance and feedback for the active geometry/view | Existing weak-binding pruning, source removal, cancellation or scope retirement; no cosmetic/action replay journal |
| Native geometry capability and current visit | WORLD/SAVE; settled pose, actor, empty inventory, local visit/access/knowledge and matching presentation | Current session/generation retention; load validates exact selected definitions and reconstructs the compatible layout |

Native save/load and generation-matched preview are retained through real providers.
The scoped cold-reader course checks a fresh generation of this composition,
actual saved pose, pools sampled at Session Restored before resumed simulation,
all five placements, disabled combat and continued movement. A rendered generation
has a matching world preview; headless capture uses the existing placeholder.
There is no migration, completed-action tree or fake missing-owner snapshot.
Door/population/effect/quest/exit state and full PH-20 native qualification are not
enabled or claimed. A geometry review save is not a full dungeon gameplay save.

## Focused verification ledger

Final command/report references and observed measurements are recorded below
for the final landing/facing declarations. These are independent bounded
PH-01 commands, not a comprehensive dungeon/project checkpoint.

| Check | Result / evidence | Remaining obligation |
| --- | --- | --- |
| `verify_ph_geometry.ps1 -Mode headless` | **863 review +22 cold-reader assertions PASS**; [review report](../../../main_project/tests/.checks/ph-geometry-headless-fef1c53672294c6dad76d5f0c88472c1/review-result.json), [reader report](../../../main_project/tests/.checks/ph-geometry-headless-fef1c53672294c6dad76d5f0c88472c1/reader-result.json) | Human feel/device review |
| `verify_ph_geometry.ps1 -Mode rendered` | **871 review +24 cold-reader assertions PASS**; [review report](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/review-result.json), [reader report](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/reader-result.json) | Human feel/device review |
| Independent source bounds/normals | All 365 placed model bounds and normals checked against matching pinned independent observations | Does not qualify all player routes |
| Resource/scenery inventory |137 model selectors,30 texture archives;32 additional source-sized decorative profiles; runtime decode of all selected imagery | Future population/door resources remain their owners' work |
| Seams and preparation failures | Eight explicit envelopes; bad required edge, unavailable required model source, stale/cancelled stage, foreign cancellation and fully prepared replacement cancellation | Full stair/headroom/motor traversal and later operating doors |
| Ordinary controls and lifetime | WALK/look, actual cave collision, pause/settings freeze, return/title, re-entry, capsule/actor uniqueness, inactive rat/audio and preparation receipt release | Human physical-device feel review |
| Native/preview | Real fresh publication and independent cold load; generation identity and rendered preview checked | Additional PH native phases are unavailable |
| Performance | Current ordinary adapters and real five-block data; preparation/assembly/memory/point-query observations below | No invented budget or broad benchmark matrix |

Development failures were retained honestly: initial abrupt-exit diagnostics leaked
resources until the test used normal teardown; two original survey markers failed
full capsule placement and were replaced by explicit checked source anchors.
Fixture corrections distinguish outgoing ready preflight from new initialization,
send mouse events through the actual world viewport area, compare numeric pools
at the readiness boundary and walk backward from a save made against a wall.
Final test review also replaced a potentially rejected NPC capture query with an
assertion on the actual NPC owner operation table. No failed query can pass as an
empty population. No collision/support assertion or gameplay rule was weakened.

## Changed files for review

| Area | Files |
| --- | --- |
| Published content | `main_project/content/scenarios/ph_geometry.json`, `ph_geometry_layout.json`, `ph_geometry_resources.json`; `main_project/content/av/ph_geometry_scenery.json` |
| DATA/LOC interfaces | `main_project/scripts/data/m2_scenarios.gd`, `m2_layout_inputs.gd`, `dungeon_marker_schema.gd`, `world_presentation.gd`; `main_project/scripts/loc/dungeon_markers.gd`, `dungeon_assembly.gd` |
| Ordinary entry/native identity/UI | `main_project/scripts/session/m2_entry_provider.gd`, `session_shell.gd`; `main_project/scripts/startup/startup_shell.gd`; `main_project/scripts/world/local_session.gd` |
| Maintained focused tools | `main_project/tests/ph_geometry_cases.gd`; `main_project/tools/verify_ph_geometry.ps1`, `observe_geometry_resources.py`, `register_geometry_regions.py`; retirement notices in `verify_m2_entry.ps1`, `verify_m2_persistence.ps1` |
| Documentation | This ledger, source/region register and JSON; current PH review/dependency notes; DATA/LOC/entry/presentation contracts |

## Readiness and next review

PH-01 supplies a concrete ordinary-entry geometry contribution for the user's
feel review. PH-02 can reuse the composition/resources and eight checked seam
envelopes, but still needs broader intended-branch motor/stair/headroom/collision
qualification, remaining region classification and actual walked route evidence.
The initial survey views are not claims that every room is accessible from spawn.
Doors/locks/actions/lifts, source population/treasure, full exit traversal and
later owner state remain PH-03 onward. Unknown27 stays non-executing and pending.

The source register ends with a short ordinary title-entry review checklist.
User acceptance, satisfaction with the full vertical slice, parent/milestone gates
and M3 remain separate. Comprehensive dungeon/project qualification, corpus
sweeps, broad integration/regression/stress/performance/platform matrices and
Windows debug/release exports are **deferred, awaiting explicit user instruction
and authorization for their specific scope**. None was started here.

## Final source, captures and observed cost

Engine: **Godot 4.7.2.stable.official.ed1daf0bf**, full hash
`ed1daf0bf001b61586d9930840f2f1394092c079`. Rendered runs used D3D12 Forward+
on Intel UHD Graphics 630. Both modes used the normal adapter composition,
fixed32-zero-byte seed, actual selected classic files and disposable storage.
Each runner guards source file hashes and records runtime/test/engine/native-DLL
identities. No source change occurred between final headless and rendered runs.
The existing host root-certificate-store diagnostic is excluded explicitly by the
runner; there were no script or other engine errors in the final results.

| Observation | Headless | Rendered |
| --- | --- | --- |
| Ordinary content preparation | 23.972378 s | 24.550868 s |
| Five-block assembly | 0.747765 s | 1.103250 s |
| Fresh entry including preparation | 0.895748 s | 1.242052 s |
| 100 binding/readiness query pairs | 0.006748 s | 0.006132 s |
| Godot static allocated bytes at sampling | 2,053,975,718 | 2,098,810,757 |

These are observations, not invented acceptance budgets. Static allocated bytes
are Godot's allocation monitor, not OS working set or an isolated geometry delta.
Both modes assembled69 physical bodies /9,263 triangles /137 shared prototypes
and81 unique material image resources. Point queries did not reprepare content
or reconstruct geometry. Earlier initial composition staging measured about0.74 s;
these timings do not claim a broad performance improvement or a platform sweep.

Reviewed representative captures (test annotations identify source anchors;
ordinary play shows route/coordinates in Pause):

- [Normal title](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-title.png).
- [Main source opening](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-opening.png).
- [Upper central source hall/bookcases](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-survey-1.png).
- [West source room](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-survey-2.png).
- [Detached northern room and decorative flames](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-survey-5.png).
- [Actual generation-matched preview](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-saved-preview.png).
- [Cold native continuation](../../../main_project/tests/.checks/ph-geometry-rendered-a56849731b6b47a69af06446f26821a2/ph-cold-load.png).

Pictures show actual source materials/billboards and the unchanged conversion,
UV and winding policy. Bounds and source normals are independently asserted for
all365 models. This visual review is representative; it is not original-executable
parity or exhaustive per-face/manual route qualification. Survey landings may be
near furniture or walls; mouse look is part of the ordinary review.

## Cleanup and completion boundary

All16 exact task-owned runtime roots are inactive after their launchers returned.
Compacted173 runtime/storage/cache files /3,894,412 logical bytes, preserving
ZIP recovery-hash-verified inputs, actual generations, reports, logs, source
identities and reviewed captures. The two cleanup receipts are
[initial batch](../../../main_project/tests/.checks/ph01-final-audit/cleanup.json)
and [final batch](../../../main_project/tests/.checks/ph01-final-audit/cleanup-final.json).
No full copied project/build/export was created or retained. No .runs inspection,
inventory or cleanup occurred. External classic/reference data, ordinary player
storage, installed tools and unrelated outputs remain untouched. Allocated/free
space savings are unmeasured.

Final static consistency: [machine audit](../../../main_project/tests/.checks/ph01-final-audit/final-checks.json) verifies all404 recorded current runtime/input hashes agree between independent modes, all four final reports and current source/region identities, Python observer syntax, new Markdown links and recovery-archive hashes. `git diff --check` passes. PowerShell runner parsing passes. No required integration blocker remains for this bounded PH-01 contribution; user feel review and the explicitly deferred later gates remain open.

Completed implementation and focused verification 2026-12-03 11:22:52 EST (UTC-05:00); elapsed 51 minutes 34 seconds. PH-01 is delivered for user feel review; changes remain uncommitted.

