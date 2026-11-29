**User acceptance follow-up, 2026-11-29:** The user has now accepted parent IMP-020 and all four increments; see [the separate acceptance record](IMP-020-ACCEPTANCE-2026-11-29.md). The status and raw audit below describe their original delivery time. Named real-provider/native SAVE/full-entry and M2 gates retain their scopes.

# IMP-020 — Comprehensive checkpoint and Windows exports, 2026-11-29

Status: **combined-checkpoint-verified; checkpoint/parent acceptance remains open**.
After the completed mod review and F1–F3
repairs/reevaluation, the user asked to proceed with the comprehensive checks and
exports now. This is the separate manual authorization required by the increment
acceptance ledger. It authorizes this checkpoint, not parent acceptance or M2.

Start: **2026-11-29 13:29:49 EST (UTC−05:00)**. Initial estimate after scope
inspection: **60–100 minutes**. Base revision:
`cc7d38f` (the review/repairs are committed); initial working tree clean.
No other chat, subagent, branch operation, commit or push is used.

End: **2026-11-29 16:39:13 EST (UTC−05:00)**. Actual elapsed: **3 hours,
9 minutes, 24 seconds**, including fixture repairs, qualification, evidence and
cleanup. The recorded estimate updates supersede the initial estimate.

Estimate update at approximately 14:00 EST: another **90–150 minutes** after
the 18-minute debug package and observed isolated-suite preparation costs.
At approximately 15:00 EST, heavier owner/data suites and repeated full-publication
fault cases put the remaining headless/rendered/release work at roughly another
**90–120 minutes**. No timeout or assertion is relaxed to meet an estimate.

## Scope and verification plan

The [task](../tasks/IMP-020.md), four accepted increments and
[repair/reevaluation evidence](IMP-020-MOD-SUPPORT-REPAIRS-2026-11-29.md) govern
the delivered scope. Apply the `implement-increment` final-checkpoint workflow.
All heavy runs and exports execute sequentially to limit desktop hitches.

The [maintained-entry-point driver](../../../main_project/tests/.runs/imp020-checkpoint/run.ps1),
[explicit plan](../../../main_project/tests/.runs/imp020-checkpoint/plan.json) and
[execution journal](../../../main_project/tests/.runs/imp020-checkpoint/journal.json)
record the checkpoint commands: Windows debug export; broad headless regressions;
independent rendered presentation/owner checks; dungeon assembly/context/marker/
location selections in both modes; named ground variants and formula fault
coverage; Windows release export. Fresh-process inventories remain mandatory.

The plan covers startup/session/composition, input/bindings/cursor, RULE RNG and
formulas, CHAR/creation, movement/calendar, all delivered ITEM boundaries,
DATA/MOD/text/geography/layout/variants, media/native dependency and bank failures,
and the four IMP-020 increments. Standalone native dependency/bank fault matrices
run headless; normal native playback runs independently headless/rendered.
This is an explicit broad checkpoint roster, not every possible fixture
permutation or qualification of undelivered owners.

Five recent independent repair runs (attack headless/rendered, sensing
headless/rendered and movement headless) may be reused only after verifying their
game/test/content/native/classic identities against this revision. The new export
tooling does not change their executed game code. Fresh construction and rendered
movement checks supplement them, and every enemy course runs again inside both
actual Windows export configurations.

## Export qualification tooling

`verify_startup_export.ps1 -EnemyCheckpoint` builds one actual Windows package per
configuration, then runs construction, sensing, movement and attacks independently
in headless and rendered processes with isolated roots. Sensing/movement also
run their maintained fresh-process settings inventories. `enemy_export_checkpoint.ps1`
validates exact assertion identities/counts, values, engine version, renderer,
exit status and diagnostics; it retains read-only classic source guards across
the exported children. Timed-out owned children are stopped explicitly.

No game, content, native or toolchain change was needed to add this selection.
The initial debug PCK directory was inspected read-only: all four NPC/combat
definition JSON files and four assertion inventories are present in PCK v4.
The debug package passed all eight primary courses plus four fresh-process
reloads: **1,202 assertions across 12 actual exported processes**.

Source inspection during the active first debug run identified a report-only
metadata omission: the new aggregate path did not retain the child engine version
at top level and did not enter the existing broad source-revision capture branch.
The runner is corrected for subsequent invocations; original export tool sources
are preserved in `initial-export-tools/`. The original debug report and its actual
child engine/version/source evidence must remain distinct; do not rewrite raw
execution history or infer an exported result from editor tests.

The four actual debug-export captures were visually inspected: authored placement,
sensing/target intent, movement/positioning and attack commitment are visible,
with readable course labels and explicit controlled-provider limitations. These
are automated/simulated-input course captures, not physical-device testing.
They remain under the export root's `build/tests/.runs/<suite>/rendered/`.

## Remaining acceptance boundaries

Real IMP-019/041 damage/material/component routing, COMBAT-012 displacement,
IMP-034/064 MAGIC, IMP-042 door mutation/links/noise, IMP-021 corpse/loot,
IMP-029 quest death, IMP-023/native NPC/equipment SAVE, independent released
attack persistence, WORLD population/streaming/full entry and active-population
performance remain separate real-owner gates. Controlled providers stay labeled.
Physical-device/user acceptance, parent acceptance and M2 are not inferred from
this checkpoint. Increment acceptances and original audits retain their scopes.

## Final results and retained evidence

All **81 checkpoint expectations** are met. The [machine audit](IMP-020-CHECKPOINT-2026-11-29.audit.json),
explicit plan and execution journal retain command, input, engine, source and
report identities. Eight superseded driver/fixture stops remain distinct from
the final results; one is the initially misclassified intentional negative probe.

| Scope | Commands | Actual result |
| --- | ---: | --- |
| Positive headless selections, including native fault matrices and ground variants | 46 | Passed |
| Independent rendered selections, including four dungeon/location fixtures | 32 | Passed |
| Actual Windows debug and release enemy exports | 2 | Passed; 1,202 assertions / 12 exported processes each |
| Extra unrelated formula-error negative probe | 1 | Correctly rejected: incomplete / exit 2; all 18 owner assertions completed |

Five recent repair reports are additionally reused after checking current game,
content, native/bank, project and classic source identities. They are not counted
as new checkpoint commands. The final audit checks all 81 plan identities plus
those five reports and finds **zero unexplained source differences**. Documented
exceptions are unused fixture `run`/expectation changes, export-report tooling,
generated absent UID/import metadata and explicitly verified native fault inputs.
No production owner, content, native, project or export-preset change was needed
in this checkpoint. All changes remain uncommitted for the user.

Both export configurations independently passed this exact inventory:

| Course | Headless | Rendered |
| --- | ---: | ---: |
| Construction | 106 | 108 |
| Sensing | 159 + 3 relaunch | 161 + 3 relaunch |
| Movement | 146 + 4 relaunch | 152 + 4 relaunch |
| Attack commitment | 175 | 181 |

[Debug report](../../../main_project/tests/.runs/export-3111ce7a061d4bdca09fc5ec6adc5204/result.json).
[Release report](../../../main_project/tests/.runs/export-ea2fab40823f4fe2be82e73640f77c16/result.json).
Both are under `main_project/tests/.runs/`. All eight exported course captures
were inspected, along with the rendered view/cursor and binding-editor captures.
The release aggregate correctly retains Godot **4.7.2-stable (official)** and
revision `cc7d38feb9191b01d2dcddcfe95064038d616c26`. Original debug metadata and
v1 tool sources remain separate; v2 release tool sources and hashes are preserved.

The unchanged bounded 34-NPC / ten-update attack workload records these observed
costs with complete adapter composition; no budget or full-population claim is made:

| Configuration/mode | Full preparation, seconds | Ten updates, seconds | 1,000 sensing point queries, seconds |
| --- | ---: | ---: | ---: |
| Debug headless | 21.360654 | 0.714745 | 0.089758 |
| Debug rendered | 20.841716 | 0.740849 | 0.091287 |
| Release headless | 18.906447 | 0.630747 | 0.077877 |
| Release rendered | 18.496526 | 0.667706 | 0.081140 |

Cleanup verified **88 exact owned roots / 98 receipts**, removing **175,736 files /
20,882,616,857 logical bytes** and verifying **138,001 source archive entries**.
Reports, logs, typed inputs, source archives, licenses and course captures remain.
No full owned copied project/export remains; zero owned cleanup targets are
outstanding. Exact template junctions were unlinked without deleting installed
templates; copied dependencies matched authoritative hashes. The final audit
also confirms every planned deleted file is absent. Unrelated historical roots
and the earlier human-review build were protected. No allocated-space claim.

PowerShell parsing and `git diff --check` pass. Source/game identity checks,
cleanup receipts and the preserved failed attempts are linked by SHA-256 in the
machine audit. The named real-owner, physical-device, parent and M2 gates above
remain open; this checkpoint does not accept them on the user's behalf.

## Checkpoint findings during execution

The initial headless M1 composition check rejected its exact ordinary-domain
list: `tests/m1_composition_cases.gd` omitted the delivered
`combat.enemy-attacks` adapter. Added that one sorted entry; the complete equality
assertion remains. The rerun passed. This changes a fixture expectation only,
not production publication or adapter composition. The original failed report
is retained at `verification-headless-840dad1b5ece4232b321355dec290068/report.json`;
the passing rerun is `verification-headless-3f3d45503eb943b388b3025f28dcf16a/report.json`.
The only production reference to this fixture is its dedicated startup-shell
dispatch, so earlier non-composition scopes and enemy export courses remain
fresh despite that unused fixture-source difference. Final freshness auditing
must record this exception explicitly.

The first mod-discovery check also assumed DATA publication was unavailable.
The delivered pipeline correctly entered the menu, so its obsolete failure
expectations failed. The fixture now authors a malformed disposable loose
contribution before source selection, then checks the real rejection gate and
identifies the rejected file. All 119 headless assertions and fresh-process
checks passed on rerun; exact count coverage remains unchanged. Shared fixture
helpers and production code are unchanged. Successful entry/history/locking are
covered independently by the publication suite. A rendered mods course was added
to qualify the recovery controls. Together with rendered classic below, this
brings the final explicit plan to **81 commands**. The resumed driver used
that complete plan; superseded attempts remain in its journal.

Classic-data fixture drift was also exposed: it expected unavailable publication
and replaced the startup provider after session owners had bound the original
definition registry. That left session owners querying unpublished definitions.
The fixture now retains the normal composed provider, asserts actual successful
publication and repeated Continue, and uses the existing calendar-aware controlled
session provider for its explicitly controlled character transitions. It retains
entry results for diagnosis. Reader identity/pending-source assertions remain.
This is fixture repair, not a production readiness bypass. Rendered classic is
added as well (81 final planned commands); superseded failures remain in the
journal. Only dedicated classic `run` and unused provider constants change;
the media suite's reused classic helper methods remain unchanged.

Actor-state had the second (and only other matching) exact ordinary-adapter list
missing `combat.enemy-attacks`. Added that entry without relaxing equality or
changing its assertion inventory. Construction/sensing/item fixtures only reuse
unchanged capture helpers from this script; the changed expectation is inside
the dedicated actor-state `run`. Earlier unrelated scopes and native fault
cases do not execute that `run`; final audit records the source exception.

The asset-independent view/cursor fixture then failed controlled session admission:
it receives an empty classic source and had inadvertently retained an unpublished
calendar definition dependency. It now explicitly declares DATA/TIME unavailable,
matching the existing action-input fixture. Binding configuration and the two
paired manual-review entry scripts use that same explicit controlled setup.
The session/control assertions and exact inventories remain intact. Real calendar
composition is independently exercised by calendar, creation, actor and enemy
courses. Automated headless/rendered input checks qualify the changed setup;
manual-review scripts are not launched or counted as physical-device acceptance.
The view-review geometry helper is unchanged. No production owner is changed.
The passing rendered view/cursor and binding-editor captures were inspected:
controlled north-facing camera geometry is present, and the staged binding rows
and scrolling controls are readable. The view image retains diagnostic stock
shell chrome; this is input/camera qualification, not a presentation-polish pass.

Inspection of the upcoming dungeon/location courses found the same legacy
session provider inside otherwise real published DATA/TIME composition. Their
main/reload run setup now uses the existing calendar-aware controlled provider
and binds its CORE reference. Shared assembly helpers and inventories remain
unchanged. The active first dungeon copy was checked against all three edited
fixture sources before qualification; hashes match, so no mid-copy mixed version
is accepted. All four headless and four rendered selections passed.

Native dependency recovery passed six cases / 48 assertions; default-bank
recovery passed two cases / 16 assertions. Legacy native-matrix reports do not
capture a broad source manifest themselves, so compacted per-case source
archives provide it. The audit verifies those archives against current sources,
allowing only the maintained fault transformations (missing copies, corruption,
ABI replacement and matching manifest), newly generated absent UID/import
metadata with existing source assets, and the unused actor-state/input/assembly
fixture run changes documented above.

## Intentional negative formula probe

`formula-extra-error-v1` deliberately emits an unrelated script error after all
18 owner assertions complete. Its required outcome is **incomplete / exit 2**,
as specified by `tools/qualify_formula_errors.ps1` and the IMP-006 Increment-3
evidence. The direct runner produced exactly that rejection. The disposable
matrix driver initially expected every exit to be zero and stopped; this was
a driver expectation error, not a game or diagnostic-harness defect.

The fresh report is retained unchanged and separately qualified against the
maintained checker's criteria: process exit 0, all 18 typed owner assertions,
two checked callback diagnostics, two script-error headers, broad source hashes,
and the intentional extra error rejected by the harness. No diagnostic whitelist
or production assertion was relaxed. A separate journal qualification entry
references the original execution instead of rerunning unchanged preparation.
The original driver stop remains in history. The final 81-command ledger requires
**80 passing reports and one correctly rejected negative probe**; it does not
call that incomplete raw report a runtime pass.
