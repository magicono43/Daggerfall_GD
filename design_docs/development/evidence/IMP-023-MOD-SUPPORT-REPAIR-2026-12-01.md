# IMP-023 — mod-support repair and focused checks

**Subsequent scoped Windows debug qualification, 2026-12-01:** The user separately
authorized an implementation-only debug export. Its two exported native courses
passed 346 headless /351 rendered assertions; see the
[debug-export ledger](IMP-023-WINDOWS-DEBUG-EXPORT-2026-12-01.md). Release and broad
matrices remain deferred. Export-deferral statements below describe this repair's
earlier 16:26 completion boundary, not the later explicitly authorized checkpoint.

Started **2026-12-01 16:04:33 EST (UTC−05:00)**. The user requested:

> Can you fix those listed issues, please. Afterwards do the focused checks for this Implementation?

This authorizes repair of MSR-023-01/02 from the
[focused review](IMP-023-MOD-SUPPORT-REVIEW-2026-12-01.md) and proportionate
affected-boundary checks. Comprehensive qualification and Windows exports remain
deferred, awaiting explicit user instruction and authorization. Applied the
repository `implement-increment` skill; initial estimate was 45–75 minutes.
Initial HEAD was `b679fca433abed6ce57ad86a1c27584781e0e505`, with the prior review's
documentation changes present. Those changes and acceptance history are preserved.

## Repairs

**MSR-023-01:** `scripts/ui/inventory_views.gd` now separately qualifies the
selected factory's native capability through
`bind_native(Object, Dictionary, Dictionary) -> Dictionary`, without default or
variable arguments. The ordinary factory registration/interface remains unchanged.
`SessionShell.validate_native_ui` constructs and disposes an **unbound** candidate
during completion preflight. It never calls the binding method or replaces the
installed view. A factory returning the installed view rejects without disposing
it. Missing methods, incompatible signatures and creation failure therefore reject
before replacement, preserving the outgoing session. The real UI completion
candidate is checked again, and its actual binding result requires Boolean `ok`.
Late required failure still receives covered cleanup/recovery; no stock fallback
or ITEM mutation bypass is introduced.

**MSR-023-02:** `scripts/combat/physical_settlement.gd` now requires the saved
configuration policy, selected definition and portable origin to match the actual
locked DATA policy identified by its stable key. Missing keys, wrong kinds,
unrelated origins and inconsistent copies reject in owner preflight. Early
installation and hydration retain the checks. Staging roots/omission tokens stay
excluded from portable provenance. `native_local_provider.gd` uses the validated
origin key for runtime rebinding, replacing the search by value equality.
No save schema, gameplay policy, trust model or source data is changed.

Maintained regression coverage lives in `tests/native_restore_mod_cases.gd`,
called by `native_completion_cases.gd` through normal composition and real
publication/owners. Its factory modes are controlled trusted registrations, not
IMP-051 executable-package activation. The semantic-invalid policy source is a
detached copy committed through the real catalog with exact recomputed archive
and record identities; normal production capture cannot create it.

| Prior defect | Repaired required outcome / coverage |
| --- | --- |
| Ordinary selected view without native capability caused failure after teardown | Ordinary binding remains valid; native request rejects `completion_unavailable` while session, actor/item facts/custody/counters, WORLD, TIME, independent holds, live view/subscriptions and selected character remain unchanged. Wrong signature, failed factory and attempted live-view reuse receive the same checked preflight safety. |
| Saved COMBAT policy copy differed from its selected resolved definition but passed preflight | Actual owner rejects inconsistent copy, unrelated origin, missing policy and wrong record kind. The integrity-valid adversarial generation rejects `invalid_native_combat` before replacement with exact live facts retained and zero Session Restored. Definition reordering and a healthy retry retain the correct stable policy. |
| Native binding may fail after successful preflight | A malformed Boolean result is rejected during actual UI completion, cleaned safely and followed by a successful real inventory retry. Existing delayed factory/art, stale/duplicate/reentrant/provider/scope faults remain covered. |

## Focused verification ledger

The maintained completion inventory keeps all earlier **312 headless /316
rendered** scenarios and adds **34 headless /35 rendered** scenarios. No earlier
assertion or engine-error classification is weakened. Five intentional optional
observer errors still require their exact messages/frame counts and the separate
diagnostic assertion; all other engine/script errors fail, apart from the already
classified machine certificate-store warning.

| Check | Exact local root under `main_project/tests/.runs/` | Result |
| --- | --- | --- |
| Script parsing | Godot 4.7.2 `--check-only` for native completion and the two directly changed view/physical scripts | Passed after correcting two new fixture type-inference annotations; no product parse error remains. |
| Native completion, independent headless | `physical-review-b79816b9dd454ac9a8665cbb7c7f0352` | **346 passed**, frozen inventory/version/display enforced. |
| Native completion, independent rendered | `physical-review-b566d93bb7d5471394ee603c8e48de3c` | **351 passed**, frozen inventory/version/display enforced; captures inspected. |
| Focused preflight | `save-slots-headless-be0d76de96744ba6962be94acd6dea88` | **165 passed**, maintained inventory/version/display and source/input guards enforced. |

All selected checks passed: **862 assertions** across three independent commands.
No separate controlled reconstruction-orchestration course, broad matrix or
export was added; the native course checks actual reconstruction and completion.
The [final receipts](../../../main_project/tests/.runs/imp023-mod-repair/final-receipts.json)
recheck recorded runtime inputs against current source, exact valid/invalid source
generation digests, unchanged classic guards and the three inspected capture
hashes. Source inputs match at HEAD plus the recorded working-tree hashes.

```text
headless valid:   375a139377111ca844b3a2a4acab37924266f7cad56328f29fc297cf169eac42
headless invalid: e2a6998cad41839702e29906859d34e366ff6f7804372675a51230ac64732e1f
rendered valid:   195608e5eb4236c4519d2d3677d91faa075dcaa850e8cac7d3652e8df03d291c
rendered invalid: 195f640ba26ecb4449723ff05f6b9eea46a6982911406fcc6dc9e195ce00cb52
```

Commands:

```powershell
& ./main_project/tools/review_physical_settlement.ps1 -NativeCompletion -Headless -TimeoutSeconds 300
& ./main_project/tools/review_physical_settlement.ps1 -NativeCompletion -TimeoutSeconds 300
& ./main_project/tools/verify_save_slots.ps1 -Mode headless -Focus preflight -TimeoutSeconds 300
```

The development root `physical-review-fab7f2dcf40e40708c226ac91daf5e6d` passed
342 engine assertions before the installed-view reuse guard was added. Its
launcher correctly rejected the then-unexpanded inventory; it is not a final
current-source pass. The inventory update verified every previous headless
scenario remained present and added only the named maintained cases. Final
commands enforce the expanded inventories independently.

The completion course uses actual production native runtime, UI/HUD/view,
protection and input readiness, with real source owner histories, custody,
protection, clocks, saved facing, equipment preparation and subsequent save/reload.
The existing bounded 501-possession continuation checks actual identities/custody
under the complete current adapter composition. Original MAGIC absence/restrictions,
damage and source equipment timing remain controlled stimuli; input is simulated.
The retained zero-fatigue case is actual CHAR hold hydration from a controlled
detached source, not live exhaustion or an active modal. Earlier review/delivery
passes remain evidence for their own source identities; changed runtime paths
are not qualified by those old passes.

Complete current adapter publication measured **22.583 s headless /22.416 s
rendered**. Initial native completion measured **0.863 /0.866 s**; the bounded
501-possession publish/reload continuation measured **3.756 /3.787 s**. These
sequential isolated runs are diagnostic observations, not budgets, a broad
performance sweep or a speed-improvement claim. The large continuation reuses
its verified locked composition while checking actual restored custody/identity;
the new view qualification adds a selected-record query and one short-lived
unbound candidate, not catalog copying or graph construction.

## Deferred gates and readiness

| Gate | Status |
| --- | --- |
| Comprehensive feature/project regression, integration, stress/performance/platform matrices | **Deferred, awaiting explicit user instruction and authorization for the specific scope.** |
| Windows debug/release export builds and qualification | **Deferred, awaiting explicit user instruction and authorization.** None run. |
| IMP-024 formal rendering/settled-preview edge | Undelivered; existing static local presentation only. |
| IMP-042 action doors, IMP-038 quest/world, IMP-058 effects, IMP-051 MOD/native payloads, active AI and other required unsupported owner integrations | Unqualified; existing required-data rejection gates remain. |
| Fractional calendar activity; physical controllers/IME; active modal/live exhaustion | Unqualified; bounded integer bridge, simulated input and controlled retained hold evidence only. |
| Repair acceptance, parent IMP-023 and M2 | User review/acceptance remains open; prior Increment-1/2/3 acceptances are unchanged. |

## Retention and review

The final rendered ready and preflight-rejection captures show the actual room,
weapon and HUD; rejection retains the existing ready session. The loaded notice
visible there belongs to the prior committed success, not the rejected request.
The French unsafe-cleanup capture keeps play/new entry blocked with Retry Cleanup
focused and Quit reachable. No new presentation treatment or physical-device
qualification is claimed; no additional manual review is needed for a visual
change because this repair changes admission/validation rather than layout/art.

All selected runner/engine sessions returned before owned cleanup. Final jobs
automatically compact their disposable storage; the development run is compacted
separately with exact path/containment/no-reparse, activity, archive-recovery and
protected-evidence checks. Reports, unique valid/invalid generation inputs,
runtime source receipts, the maintained probe source and reviewed captures remain.
No full copied build or export was created or retained. Unrelated history and
external classic/reference sources remain protected. Final cleanup quantities
and metadata-only retention are recorded below.

Owned cleanup removed **105 files /18,547,264 logical bytes**: **79
/16,309,949 bytes** in automatic final launchers plus **26 /2,237,315 bytes**
from the development run. These are disjoint deletions. Exact journals are
`main_project/tests/.runs/imp023-mod-repair/cleanup-summary.json`,
`cleanup-totals.json` and the per-root compaction receipts. Logical bytes are
not a claim of allocated/free-space savings. The final metadata-only sample is
**19,361,469,771 logical bytes /157,595 files**, including root files. Eight
largest older consumers are identified/protected outside this repair's scope;
metadata enumeration has no uncertain/reparse deferrals. No historical content
audit or unrelated deletion occurred. The point-in-time sample excludes later
small receipt writes. All four owned compaction archives and protected evidence
were independently verified afterward (`cleanup-verification.json`).

Changed implementation: four scripts (`inventory_views.gd`, `session_shell.gd`,
`native_local_provider.gd`, `physical_settlement.gd`); native completion course,
expanded exact inventory and new maintained `native_restore_mod_cases.gd`.
Changed documentation: completion/native-owner/equipment contracts, repair and
historical-review links, task/backlog/readiness and cleanup evidence. Existing
review documentation is preserved. Changes remain uncommitted for the user's
GitHub Desktop review; repair and parent/milestone acceptance are not inferred.

New links, new-file whitespace and `git diff --check` passed. All requested
repairs and focused checks are complete; broader deferred gates remain as listed.

Completed **2026-12-01 16:26:16 EST (UTC−05:00)**; elapsed **21 m 43 s**.
