# IMP-019 mod-support repair — 2026-11-30

The user authorized repairing all four findings in the
[focused review](IMP-019-MOD-SUPPORT-REVIEW-2026-11-30.md). This repair preserves
the accepted scopes of Increments 1–3. Increment-4 human acceptance, parent
IMP-019 and M2 remain open. No comprehensive checkpoint, broad regression matrix,
corpus sweep or Windows export was authorized or run. Changes remain uncommitted.

Started **11:56:14 EST (UTC−05:00)** at HEAD `c5d9fb7`; initial estimate
45–75 minutes. Completed **12:15 EST**, about **19 minutes** elapsed. Verification
finished earlier than estimated. The [companion audit](IMP-019-MOD-SUPPORT-REPAIR-2026-11-30.audit.json)
records exact hashes, run identities and verification time.

## Repairs and customization contract

| Finding | Repair | Evidence boundary |
| --- | --- | --- |
| F1 / P1 | Validate all nested visual profiles before fallback traversal. DATA monitors synchronous validator errors and checks return types; aborted/invalid validation cannot produce a successful candidate. | Scalar targets in both dictionary orders reject; controlled record/reference adapter failures reject; malformed normal mod publication leaves ticket −1 with zero script errors, then repaired content publishes normally. |
| F2 / P2 | Permit `idle` plus up to 64 stable direction IDs for classic, model and sprite maps. Additional classic directions use explicitly keyed alignment/offset. Omitted optional direction art uses a matching terminal fallback or an attributable omitted frame; required omission owns a recovery hold. | Normally published `up-left` reaches real COMBAT admission, classic AV, settlement and CHAR health. Matching sprite fallback/model clips realize. Optional omission still settles actual health; idle remains usable. Required recovery releases only its own hold. |
| F3 / P2 | Apply selected model profile FOV on each sample independently of immutable asset cache identity. | Real ITEM equipment and COMBAT hand switches share one model key while camera FOV follows 60 → 90 → 60, without gameplay RNG draws. |
| F4 / P2 | Add validated DATA policy `source_preference`: `stronger-average`, `weapon`, `natural`. Stock and legacy omission retain the original stronger-average/tie rule. | Normally published policies are selected at a controlled composition boundary, followed by real NPC/MOVE attack capture and CHAR intake: weaker weapon retained; weaker natural set selected; stock still chooses stronger natural. |

`natural` preference cannot invent an inactive first natural component; material
rejection still cannot switch sources. Player attacks retain their selected hand.
The new field follows normal DATA patch/replace/loose precedence, provenance and
content locking. It is not an arbitrary callback or live-session preference.
Existing seven-entry classic anchor arrays remain valid for stock direction IDs;
keyed anchors must match authored direction keys exactly. See the updated
[first-person contract](../FIRST_PERSON_FEEDBACK_CONTRACT.md) and
[physical contract](../PHYSICAL_SETTLEMENT_CONTRACT.md).

Production changes are confined to the first-person DATA/AV adapters, definition
registry, physical DATA/pure RULE/COMBAT source capture and shipped stock policy.
The startup fixture router, player-course publication hook and two combat review
launchers select the maintained repair course; new unit cases, owner cases and an
exact scenario inventory provide repeatable coverage. Task/backlog/readiness and
the two affected contracts record the resulting scope and remaining gates.

## Targeted verification ledger

Godot **4.7.2 stable official / ed1daf0bf**; external classic source
`C:/Games/Daggerfall/arena2` remains read-only. Maintained entry points:

```powershell
& ./main_project/tools/verify_combat_mod_support_units.ps1
& ./main_project/tools/review_combat_feedback.ps1 -ModSupport -Headless
& ./main_project/tools/review_combat_feedback.ps1 -ModSupport
```

The new course retains all 125/136 base feedback assertions and adds explicit
repair scenarios. Separate headless and rendered children use isolated storage;
the launcher pins exact scenario names/counts and before/after source hashes.
No copied project/build is created. The normal full startup adapter composition
includes the current 4,037-record enemy visual catalog, rather than a tiny mock
registry alone. Publication timings are diagnostic measurements, not a new budget
or platform/performance qualification claim.

| Check | Result / exact run root under `main_project/tests/.runs/` |
| --- | --- |
| Schema, malformed fallback ordering/types, anchor budgets, policy and registry error handling | **40 passed**, `combat-mod-units-1f65e9c11dfd4180866f031ba73012cc`. Exactly two deliberately raised validator errors are required; no unexpected engine/script error. |
| Final independent headless real-owner course | **171 passed**, `physical-review-a32bb5e5112c42bba618c5551d3a99be`. No script errors; only the pre-existing system certificate-store diagnostic. |
| Independent rendered real-owner course | **185 passed**, `physical-review-252e905a24b04396af0fa5356ad416d3`. No script errors; only the pre-existing certificate-store diagnostic. |

Final complete-composition valid publication took **18.625 s headless / 18.510 s
rendered**; malformed visual rejection took **19.998 s / 19.965 s**. These are
fixture-observed preparation boundaries after initial classic selection, with
the current real adapters/data; they are not end-to-end cold-start benchmarks.
The extra classic-direction frame and shared-model 60/90-degree captures were
visually inspected: the classic weapon is realized, and the same model is visibly
smaller at 90 degrees. Fixture menu/recovery text remains in the captured UI;
these images qualify framing, not presentation polish or recovery text handling.
Exact inventory checks and `git diff --check` pass.

An earlier 169-assertion headless repair run also passed in
`physical-review-4b7d6f640b614867b41162515452467b`; it was superseded by two explicit
optional-direction health assertions. Two initial unit-run attempts passed the
GDScript assertions but were rejected by runner bookkeeping (incorrect expected
count 45 instead of the authored 40; then Windows CRLF diagnostic matching).
The runner was corrected without removing assertions or suppressing unexpected
errors; both attempt logs remain. Those attempts are not counted as final passes.

The inherited course explicitly controls absent MAGIC/effect and WORLD facts.
Source-preference comparisons select published policy IDs between completed
attacks through the normal session binding interface; they do not claim runtime
mod switching. Actual CHAR, ITEM, NPC attack, MOVE/contact and COMBAT settlement
owners perform the affected mutations. Native SAVE and missing real providers
are not replaced by these fixtures.

## Evidence integrity and cleanup

An accidental first repair rerun used the old ignored schema-probe output root.
It overwrote two small historical review artifacts, recorded with original/current
hashes in `.runs/imp019-mod-repair-2026-11-30/review-artifact-overwrite.json`.
The original full malformed/valid publication reports, consumer logs and renders
remain intact; the old standalone JSON files are excluded as original evidence.
The historical review audit is retained unchanged, including its now-mismatching
two hashes. The review report carries the same explicit erratum. All subsequent
repair checks use fresh isolated roots.

Successful direct review children automatically archive/hash-check disposable
inputs and remove returned-child storage through the maintained cleanup helper.
Compact reports/logs, source identities, controlled failure evidence and reviewed
captures remain. The two final direct runs compacted **50 files / 787,399 logical
bytes**; the superseded successful run compacted another **23 / 120,488**. Unit
and accidental-probe roots had no remaining payload files to remove. No owned
full build is retained. Metadata-only retention inventory reports approximately
18.65 GB logical bytes in `.runs`; its eight largest older roots are outside this
repair's qualified ownership and remain protected. No allocated/free-space claim
is made. Final input hashes match both independent run identities. All original
review-audit artifact hashes still match except the two explicitly documented
overwrites. Cleanup receipts and the companion audit retain exact evidence.

## Deferred gates carried forward

All Increment-1/2/3/4 and enemy-catalog deferred ledgers remain in force: human
appearance/Increment-4 acceptance; canonical world population and special
ranged/spell/form routing; native SAVE/full entry; real MAGIC/QUEST/LAW/ECON and
other named joint-provider obligations; IMP-024 presentation composition; parent
IMP-019/M2 acceptance. Comprehensive checks, broad performance/regression/platform
sweeps and Windows debug/release exports are **deferred, awaiting explicit user
instruction and authorization**. Closing these four scoped findings does not
waive or claim any of those gates.
