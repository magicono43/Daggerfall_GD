# IMP-023 — focused mod-support review

**Subsequent authorized repair, 2026-12-01:** The user requested both fixes and
focused checks after this review. MSR-023-01/02 are now repaired and focused-verified
(346 headless /351 rendered completion and 165 preflight assertions); see the
[repair ledger](IMP-023-MOD-SUPPORT-REPAIR-2026-12-01.md). Repair acceptance and
parent/milestone gates remain open. The findings and no-repair authority below
record the earlier review-time state and are preserved as historical evidence.

## Findings

**Two P2 defects remain open. No production repair is authorized or made.**
The accepted Increments 1–3 retain their recorded scopes. This review does not
accept parent IMP-023/M2 or qualify unrestricted modded restoration.

### MSR-023-01 — P2: selected inventory view capability is checked after replacement

The supported `stock-view.provider` override can select a registered inventory
view that satisfies `inventory-view-v1` but has no native binding capability.
Publication accepts the provider, its returned legacy view passes the ordinary
contract check, and native preflight succeeds.
Loading then retires the live session before discovering that the selected view
has no `bind_native`. The result is safe cleanup/recovery instead of the required
detectable preflight rejection with the outgoing session intact.

Evidence:

- `main_project/scripts/ui/inventory_views.gd:17` validates selected package/version
  and factory signature; `:33`–`:41` checks the ordinary view methods without a
  native capability declaration.
- `main_project/scripts/data/item_equipment.gd:75` validates the selected provider
  through `views.available`, not native compatibility.
- `main_project/scripts/session/native_local_provider.gd:24`–`:56` qualifies the
  completion composition without checking that selected view's native capability.
- `main_project/scripts/session/session_shell.gd:119`–`:134` creates and checks
  `bind_native` during the required **UI completion** phase, after teardown.
- The disposable review registers package `review.view` version `1.0.0`, selects
  it through the normal loose DATA override, and supplies an ordinary stock-view
  delegating implementation with precisely the registered ordinary methods.
  Its legacy mode is selected **before the load request**, remains fixed through
  preflight/completion, and is not an injected failure between those phases.
  Registry `create` succeeds and the candidate lacks `bind_native`. The request
  replaces outgoing `session-12`, returns one `Failed/completion_failed` with
  `Selected inventory view lacks native readiness.`, and ends with no live session.
  No Session Restored is emitted and the independent review hold survives.
  Returning the same registered factory to its native-capable implementation
  permits a healthy retry. This is a controlled trusted factory, not IMP-051
  executable-package activation.

Expected: reject an unsupported native view before discard/replacement. A view
need not implement native restoration merely to remain a valid ordinary view.
Actual: its unsupported native capability is first diagnosed after replacement.
This violates CORE-013 preflight and SAVE-011 rule 1; honest rejection is the
appropriate behavior, rather than inventing a binding for that view.

Smallest correction: extend the existing inventory registration/qualification
boundary with an explicit, checked native-readiness capability and consult it for
the **resolved selected provider** during completion preflight. Validate the native
method signature/result contract. Retain the late actual bind/readiness check for
runtime failures. Do not silently substitute the stock factory, weaken ITEM gates,
or require all ordinary views to support native loads. Add a maintained case
where a valid ordinary view lacks native support and the live scope/facts survive.

### MSR-023-02 — P2: COMBAT accepts a saved configuration policy inconsistent with its definition

The physical native record contains both selected resolved `definitions` and
`configuration.policy`. The validator verifies each selected definition against
locked DATA but never verifies that the duplicated configuration policy equals
the selected policy identified by `configuration.origin.identity.record`.
A semantically inconsistent record therefore passes real preflight; restoration
only fails when runtime binding cannot find a matching policy ID, after the live
session has been retired. This is a validation defect, not permission to migrate
or adopt a changed gameplay policy from the save.

Evidence:

- `main_project/scripts/combat/physical_settlement.gd:622`–`:635` checks the record
  shape, selected key set and selected definition values. The configuration's
  `policy` and `origin` receive Dictionary checks, but no equality/kind/identity
  binding to their resolved selected policy.
- `:669` and `:677` install the unchecked policy copy into the reconstructed owner.
- `main_project/scripts/session/native_local_provider.gd:108`–`:111` searches
  selected definition values for equality with the saved configuration policy.
  With no equality, `policy_id` stays empty; physical runtime binding rejects it
  at `main_project/scripts/combat/physical_settlement.gd:51`.
- Starting from the real committed native generation, the disposable probe changes
  only `base/rules.owners.physical.configuration.policy.enemy_armor_offset` from
  **0 to 1**, leaving the selected resolved definition at **0**. Both original
  and mismatched records return `{ok:true}` from the actual owner validator.
  A distinct disposable generation is committed through the real catalog with
  freshly computed record length/digest, manifest and whole-archive identity.
  It is intentionally a controlled semantic-invalid input, not an authorized
  production SAVE capture or a malformed/integrity-invalid ZIP.
- The ordinary CORE load reaches confirmation, replacement, early context,
  hydration and placement, then records **`invalid_physical_composition`** during
  runtime binding. Outgoing `session-16` is gone; the result is `Failed` and
  independent recovery with no live session. The trace is retained in
  `observations.review_invalid_policy_bundle.trace`. Integrity checks cannot
  substitute for the missing owner-semantic validation.

Expected: reject inconsistent required COMBAT configuration during owner preflight,
leaving the live session intact. Actual: an avoidable failure after replacement.
GAD-04(2), SAVE-007(3) and CORE-013 require the detectable rejection earlier.

Smallest correction: in the existing physical owner validator, require the saved
policy origin to name an included, resolved **policy** record with matching stable
identity and require `configuration.policy` to equal that record's runtime value.
Keep the same requirement during hydration. Use that validated stable record key
for runtime rebinding rather than recovering identity through a value scan. Add
maintained owner and whole-generation negative coverage for a mismatched policy
copy; neither repair needs a new mod API or any approved mechanic change.

## Scope and authority

Started **2026-12-01 15:28:37 EST (UTC−05:00)**. The issued focused review assignment
authorizes review, documentation and proportionate disposable verification, and
explicitly forbids production repairs, another agent/chat and Git mutations.
Initial elapsed-time estimate: 60–100 minutes after scope inspection. Applied
the repository `review-mod-support` skill. Initial working tree was clean at
HEAD `b679fca433abed6ce57ad86a1c27584781e0e505`.

Read the task, three acceptance records, delivery ledgers, preflight,
reconstruction, native-owner and completion contracts, consumed capture,
publication and slot boundaries, SAVE-008/009/011/012/013/014/016, CORE-013,
LOC-020, relevant SAVE-007 compatibility rules, and approved GAD-01/02/03/04/07/11.
PROJECT-DATA-D01 remains authoritative. No reference/classic data correction or
source mutation is part of this review.

Reviewed the delivered no-effects static authored exterior profile through actual
SAVE/CORE/DATA/TIME/LOC/WORLD/CHAR/ITEM/NPC/corpse/interaction/COMBAT/MOVE and
existing UI/AV. Original MAGIC absence/restrictions, initial damage and source
equipment timing remain explicitly controlled stimuli. New continuation uses
the actual production local provider. The disposable harness subclasses maintained
source/completion courses to replace their broad completion-fault/input/volume
continuations with the narrow override and two defect probes above. It leaves
production scripts, content and maintained fixtures untouched.

## Extension points and outcomes

| Supported extension/boundary | Evidence and outcome | Limit |
| --- | --- | --- |
| Package/loose discovery, precedence and locked publication | New real package contributions set calendar rate 20 and protection base 117; loose patches set 24 and 123. Real publication, saved generation, owner validation, reconstruction and production completion succeed with rate units 24,000,000, CHAR protection base/head value 123. Calendar field provenance is `@loose`; republishing locked DATA rejects. | Representative supported policies, not arbitrary policy schemas. |
| Reordered definitions and supported additions | Inherited course reverses package player records/directions, adds `course-extra`, applies subsequent package and loose patches. Actual restored COMBAT retains stable `stock` profile with 5 frames and fatigue 11; saved owner/instance/custody/visit identities compare exactly. | No migration across changed required values is promised; a new record is not a new gameplay capability. |
| Invalid definitions/reference validation | Inherited real publication rejects selected contact cap −1 atomically with no DATA publication, then publishes the repaired package; current required identity/reference/schema gates are retained. | MSR-023-02 identifies the additional saved policy-copy hole. |
| Actor/equipment/protection | Real construction, custody/equipment, condition/history and CHAR reconstruction compare retained records; the new protection override reaches the actual rebuilt owner projection without replayed equip/grants. | Required powers, quest/bindings and special ITEM providers remain unsupported. |
| Combat/preparation/rules | Stable profile overrides survive actual restore; retained final evidence verifies subsequent real COMBAT equipment timing, clocks and preparation. Selected values and formula provider/version compatibility are compared by owners. | MSR-023-02 remains open; effects and active AI remain gated. |
| Local layout/placement/visit | Package-authored static layout feeds actual LOC geometry, WORLD definition digest and saved visit, NPC/corpse registration and MOVE collision-safe saved pose; no entrance-based replacement. | Required changed layout digest rejects; moving mechanisms/action doors, variants and alternate contexts remain unqualified. |
| Calendar | New integer rate override survives actual save/restore; real TIME checks the current locked policy compatibility and exact saved rate. | Fractional ordinary-activity bridge intentionally rejects; no fractional bridge implemented. |
| Inventory factory | Loose selected registered factory reaches actual native inventory/UI and ordinary open; required bind failures remain failures, not stock fallback. | MSR-023-01: missing native capability is diagnosed too late. Trusted registration only; no arbitrary executable package activation. |
| SAVE text/locale | Fresh retained course publishes French package text, uses it in stock covered loading/recovery, falls back independently for a malformed translation/missing key, and shows loaded notice only on success. Inserted labels remain literal. | Text supplies no target/consent/timing/outcome authority. Recovery consequence text belongs to its owner. |
| Required/optional declarations | Reused preflight/reconstruction cases verify required-provider/schema/content failures, owner-matched optional omission/disclosure, unresolved required refs, exact generation and stale/cancel/retry authority. | Controlled extension owners prove interfaces; they do not qualify real MOD/effect/quest implementations. |
| Runtime/observer retirement | Reused production completion checks exact provider/content/layout/scope packets, original cleanup provider, stale/duplicate/reentrant callbacks, retained owner histories, independent holds and one success. Optional observer failure is diagnosed independently. | No physical-device/IME, active modal or live exhaustion claim. |

Source trace: `package_library.gd` discovers safe folder/ZIP packages without
executing their code. `definition_registry.gd:185` onward processes shipped
content, dependency-plan package order, normalized contribution filenames and then
loose overrides; per-record schemas and cross-domain references gate the complete
candidate. `:375` preserves replacement/patch definition identity separately from
winner provenance. Menu reservation/commit publishes one locked candidate;
point queries detach only the selected record. Native preflight retains its
exact registry object/content ticket, request/provider, generation bytes and
original storage lease through consent and checked transfer.

Persistent actor/item/corpse IDs and counters, layout/visit identities and scoped
owner declarations are separate from definition keys, provenance, transient
content tickets and geometry handles. ITEM compatibility hashes its declared
resolved resources and normalized provider/file/version provenance;
CHAR checks selected policy/career/rule compatibility; WORLD checks the saved
layout/location digest; combat/player owners check selected definition values;
RULE compatibility records chosen hook provider/version/contract. Required
changes reject rather than silently selecting another baseline. Some compatibility
checks deliberately cover whole declared resources, so unrelated additions or
renames within those resources can conservatively require migration. This review
does not certify arbitrary cross-version compatible additions or release migration.

## Exact evidence ledger

Local review artifacts: [disposable probes](../../../main_project/tests/.runs/imp023-mod-review/cases.gd),
[final machine receipts](../../../main_project/tests/.runs/imp023-mod-review/final-receipts.json),
[headless result](../../../main_project/tests/.runs/imp023-mod-review/headless-final/result.json)
and [rendered result](../../../main_project/tests/.runs/imp023-mod-review/rendered-final/result.json).

All local paths below start at `main_project/tests/.runs/`. Reused evidence is
existing execution evidence, **not newly rerun assertions**. Review-time receipt
checks compared every listed runtime input hash against current files. Both
retained completion generation files also match their recorded SHA-256.
`imp023-mod-review/reused-freshness.json` records zero mismatches for all five roots.
Their original recorded implementation HEAD was
`49ebe833caa7cc7e3f35cd7980d175490311fabc`; current HEAD differs, while the recorded
runtime/content inputs compared here remain byte-identical.

| Evidence | Exact root / identity | Result and scope |
| --- | --- | --- |
| Reused independent headless completion | `physical-review-805d124e9d3b4fd38a1ff3f8207dfc74`; generation `4bddff8300096004ba37ef4543cd53eedfff28d07f3aab20e9436cd4ad8f76a8` | 312 passed; production local completion plus labelled source stimuli. |
| Reused independent rendered completion | `physical-review-e2ac108525ea4386899555b167369b2f`; generation `33507f10e84e09988897e44c39f5159125fe800bb74d4cd1bd0a9d7bf5aae6a6` | 316 passed; selected factory/text/art, input/recovery and 501-possession continuation within recorded limits. |
| Reused preflight | `save-slots-headless-64ae4e892c224c3a9a450accf33c4eba` | 165 passed; real SAVE/CORE/ITEM/TIME with labelled other validators. |
| Reused reconstruction | `save-slots-headless-544b895eb3e343c5bb1212b994de884a` | 99 passed; controlled phase fault/identity/provider interfaces. |
| Reused stock consumers | `save-slots-headless-6bc49e9cd9664816868a97c73b454414` | 56 passed; native selection/attestation consumers. |
| New focused headless review | `imp023-mod-review/headless-final` | 197 passed; assertions characterize both **unfixed defects**, alongside successful real override restoration. |
| New independent rendered review | `imp023-mod-review/rendered-final` | 200 passed; independent Windows render of the same focused cases, final ready/recovery captures inspected. |

New runs use Godot **4.7.2.stable.official.ed1daf0bf**; same current complete adapter
composition and classic source root `C:/Games/Daggerfall/arena2`; separate disposable
settings/mod/save roots and separate processes. `source-identity.json` records
all tracked scripts/tests/content/native/project inputs before launch, rechecked
after return. The narrowly scoped runner/harness and exact final generations are
retained beside the results. This is real DATA package/loose publication and real
owner/native restoration; missing-capability factory mode and detached invalid
policy bundle are explicitly controlled adversarial inputs. Initial headless
191-pass evidence predates the bundle probe and is development evidence only.
An initial runner type-inference parse failure and a rendered fixture expectation
that wrongly required a completion-failure envelope are excluded from final passes;
the latter correctly exposed runtime binding failure and is preserved as such.
No engine-error exclusion was broadened. The existing certificate-store warning
is separately classified; these reduced courses emit no intentional observer errors.

`imp023-mod-review/final-receipts.json` retains the final source/result/harness and
inspected-capture hashes and verifies current classic files against the retained
completion input manifest. Exact new generation SHA-256 identities:

```text
headless valid:  aedb1e0314e10ee8e237fd62759f71e31c7d0d7d062bcabf1fab28e8f2a32161
headless invalid:1ee6679dcc722f5395de6231520e2488d8899d7bd89960ac20e93ffa9e8131e2
rendered valid:  7f1b9a02483b88897bf9a62eebadab7aa17b51526d7dbda536c79ec6b6009f1a
rendered invalid:f73f545a0a4e113fd103df48fffd5e5e194ada31670fe9ec58e171f193aa6d33
```

Reproduce the focused cases (not a comprehensive checkpoint):

```powershell
& ./main_project/tests/.runs/imp023-mod-review/run.ps1
& ./main_project/tests/.runs/imp023-mod-review/run.ps1 -Rendered
```

The runner uses an isolated SceneTree/startup subclass to invoke the disposable
review course through ordinary composition. Its final-named output roots should
be changed to fresh names before any future rerun to preserve these receipts.

## Intentional limitations, optional improvements and unverified integration

The static no-effects local adapter is an honest bounded implementation. Its
equipment/provider allowlists preserve completed provenance without authorizing
new callbacks through unavailable owners. `phase-only-v1` stays gated. Unsupported
required effects, legal/property, quest, active AI, special ITEM, action doors,
variants and real MOD/native payloads reject explicitly; no new capability is
required as a review prerequisite. Integer-only calendar activity is documented.

Conservative resource compatibility can reject changes to unused records. Making
that compatibility finer grained is an optional future policy/engineering decision,
not a review repair or an unrestricted-compatible-additions claim. Preserving a
more specific terminal diagnostic for runtime binding failures would also improve
mod author feedback; MSR-023-02 currently requires the state-change trace to see
`invalid_physical_composition` behind generic cleaned-initialization failure.

The review does not qualify arbitrary registered scripts/providers, IMP-051
runtime trust/payloads, future migrations, live effects/quest/legal integration,
active AI or every possible asset replacement. Required UI/art failures stay
distinct from optional fallback; missing optional media does not gain gameplay
authority. No new art/audio dependency or presentation change is made.

## Deferred checks and readiness

| Gate | Disposition |
| --- | --- |
| Repairs and maintained regression coverage for MSR-023-01/02 | Open; separate repair authorization required. Disposable defect probes are not fixes. |
| Comprehensive feature/project regression, integration, stress/performance/platform matrices | **Deferred, awaiting explicit user instruction and authorization for the specific scope.** |
| Windows debug/release builds/exports and qualification | **Deferred, awaiting explicit user instruction and authorization.** None run. |
| IMP-024 formal rendering/settled-preview edge | Undelivered; existing static local presentation only. |
| IMP-042 action doors, IMP-038 quest/world, IMP-058 effects, IMP-051 MOD/native payloads and other required external owners | Unqualified; explicit required-data gates remain. |
| Fractional calendar activity, physical controllers/IME, active modal/live exhaustion | Unqualified; integer bridge, simulated inputs and retained controlled hold evidence only. |
| Parent IMP-023/M2 acceptance | Open; prior Increment-1/2/3 acceptances are unchanged. |

## Retention and review

No copied project, export, installed tool or source/reference payload was created.
After all owned jobs returned and the non-elevated Godot inventory was empty,
four exact owned storage roots were compacted: **123 files /3,146,494 logical
bytes removed**. Per-root `owned-cleanup.json` records exact paths, deletion
counts, archives and preserved hashes; non-cache inputs were archived and every
archive entry recovery-hash checked before literal-path deletion. Absolute
containment/no-reparse and protected-evidence checks passed. Harness code,
result/log/source receipts, unique valid/invalid generations and inspected captures
remain. Zero full copied builds/exports remain in this review scope.

`imp023-mod-review/cleanup-summary.json` and `retention.json` record the compact
outcome and point-in-time metadata inventory: **19,351,912,569 logical bytes
/157,541 files**, including root files. The eight largest older consumers are
identified and protected outside this review; there are no uncertain/reparse
deferrals. No historical content audit or unrelated deletion occurred. Allocated
storage/free-space savings are unmeasured. Later receipt writes are not included
in that point-in-time sample.

Rendered inspection: the ready capture shows the actual authored ground, weapon,
HUD and committed loaded notice without startup controls. The legacy-view failure
capture shows independent recovery controls with Retry focused and no gameplay
reveal. There is no visual change requiring an additional human polish review.

Final review-artifact/navigation links, finding file/line targets, document
whitespace and `git diff --check` passed. Only this report, task/backlog/readiness
navigation and the cleanup record change in tracked scope; disposable probes and
receipts stay ignored under `.runs`. All changes remain uncommitted for the user's
review. Repairs and acceptance are left to separate user-authorized work.

Completed **2026-12-01 15:45:50 EST (UTC−05:00)**; elapsed **17 m 13 s**.
