# IMP-018 — Review Mod Support, 2026-11-28

**Authorized repair follow-up:** The user subsequently requested implementation
and reevaluation of R1/R2. See the [repair evidence](IMP-018-MOD-SUPPORT-REPAIRS-2026-11-28.md)
for the fixes and current checks. This original review retains its pre-repair
source identities, reproduction results and historical scope.

## Findings requiring user decision

Two **P2 contract defects** were reproduced. No production repair was authorized
or made. All three increment acceptances remain valid in their recorded scopes;
this report neither accepts parent IMP-018 nor closes its real-provider gates.

### R1 — Incomplete whole-resource replacements can publish without required services

**Affected customization:** `item.equipment:profiles` whole-resource `replace`.
The equipment contract promises rejection of an incomplete effective composition,
and DATA-003/GAD-10 require validation before the run-long menu lock.

`scripts/data/item_equipment.gd:24` requires only the logical `profiles` resource.
Its `validate_references` at line 129 iterates surviving records (line 137);
the protection-policy check at line 140 runs only for surviving protection
profiles. There is no unconditional check for required inventory/protection
entry points. `scripts/data/definition_registry.gd:322` clears the resource's
records for replacement; its required-resource check at line 247 accepts the
remaining logical resource regardless of that missing root-record set.

**Reproduction through production discovery/publication:** In a disposable
Overrides root, publish a final sorted `zz-review-replace.json` with domain
`item.equipment`, path `profiles`, operation `replace`, and only the unchanged
`stock` layout entry. The original package and earlier loose contributions are
still discovered normally. Actual `continue_to_menu("run")` returns success and
DATA publishes content ticket **2**. Querying `stock` succeeds with its original
stable identity and `@loose` winning provenance, while both `stock-view` and
`protection-policy` return `kind: missing`.

**Consequence:** A configuration reported as valid can lock the run with inventory
unavailable. `scripts/session/session_shell.gd:50` queries `stock-view` before
creating/binding inventory and returns that missing-definition failure. CHAR's
empty-arrangement projection also needs `protection-policy`
(`scripts/char/equipment_protection.gd:30`). These consumer consequences are
code-inspected; the fresh probe directly verifies publication and missing queries,
not a rendered failure screen. No stock substitution masks the error.

**Smallest proposed correction:** Validate the required service entry-point IDs
and kinds in the effective equipment resource, independent of surviving records,
before publication. Preserve supported content additions/removals and optional
media; do not require a fixed 105-item/26-slot roster. Retained mappings must still
pass existing reference checks. Add a maintained whole-resource replacement case
that proves this composition rejects without a content ticket, alongside a
complete replacement and a small inheriting patch.

Evidence: diagnostic root `verification-headless-3daf9e6bf62649b589d5bf280ae456bf`,
`result.observations.review_replacement`. Engine exited 0 after the deliberately
short six-check probe; the ordinary runner correctly classified it **incomplete**
(`Incomplete equipment inventory`). This is successful defect reproduction,
**not** a passing 335-assertion equipment qualification.

### R2 — Automatic placement ignores reverse conflicts while seeking a free option

**Affected customization:** Ordered paired placements and asymmetric declared
conflicts. ITEM-010-D03/D06 and the equipment contract require the first completely
open compatible placement before any arrangement needing displacement.

`scripts/item/equipment.gd:276–286` constructs occupancy from incumbent `reserves`
and checks only the incoming option's `reserves + conflicts`. Incumbent
`conflicts` are checked later, after choosing an option, at lines 297–302.
Consequently the complete conflict plan is enforced, but the free-option search
can choose the wrong arrangement.

**Reproduction through real package publication and ITEM requests:** A disposable
package patches `stock-dfu-item-102` (cuirass) so its chest placement conflicts
with `left-hand`. The fixture's actual captured loose dagger patch orders
placements `left-hand`, then `right-hand`. Equip the cuirass; both hand slots are
unreserved. Automatic dagger equip with `displace: false` returns
`displacement_denied`. Explicit `right-hand` with the same displacement policy
succeeds. After unequipping that dagger, automatic equip with `displace: true`
chooses left-hand and removes the cuirass, although right-hand was available.
The cuirass remains in inventory; this does not lose or destroy possessions.

**Consequence:** A modded conflict graph causes unnecessary rejection or removes
otherwise compatible equipment (and potentially its coordinated contributions).
The later reverse-conflict guard prevents illegal coexistence, so this is a
selection defect rather than a displacement-permission bypass.

**Smallest proposed correction:** Use the same complete direct/reverse conflict
predicate for free-option selection and outgoing-plan construction. Count the
item being relocated consistently with the existing genuine-change/no-op rules.
Add maintained cases for automatic no-displacement, automatic displacement,
explicit alternative and reversed declaration order; assert incumbent custody,
bindings and contributions. No new slot/hand API is needed.

Evidence: `verification-headless-77ffb4ce83354afe91a128cea59d0ee3`,
`result.observations.review_reverse_conflict`. All **335 existing checks passed**
in this diagnostic fixture variant; its additional observations reproduce the
gap without adding assertions to the maintained roster. This is headless owner
evidence, not a newly rendered or physical-device result.

## Reviewed extension paths and evidence boundaries

Review baseline: clean HEAD `e43d4eb60871ad5abe521231e65d74ec227bc7cc`.
The user's intervening commits include the accepted Increment-3 work. The assigned
task, three acceptance records, Increment-3 execution/audit, four equipment
contracts, ITEM-010–013, UI-003/013, DATA-003, RULE-013/016 and relevant
PROJECT-DATA-D01/GAD-02/08/09/10/11 decisions governed this review. Construction,
collections and persistence were inspected only at affected boundaries.

| Extension path | Trace and result | Evidence classification |
| --- | --- | --- |
| Discovery, precedence, identity | MOD validates folder/archive paths, manifest identity, selected order/dependencies and capabilities. DATA applies shipped contributions, enabled package order, then once-captured loose inputs; sorted source files and declared entry order are deterministic. Patch inherits top-level omitted fields; lists/maps supplied by a patch replace those fields. Replacements retain existing record identity. | Code inspection of `package_library.gd`, `dependency_planner.gd`, `mod_configuration.gd`, `definition_registry.gd`; fresh R1 proves loose replacement wins over preceding package/shipped composition. Maintained fixture proves loose dagger ordering reaches ITEM. Multiple competing equipment packages were not newly exercised. |
| Candidate rejection and locking | Existing invalid package includes typo career trait, absent condition profile and incomplete protection dependencies. It rejects with content ticket -1; repaired package publishes. Required-resource root validation has R1 above. Menu entry locks definitions/MOD edits; owner caches clear at retirement and return detached records. | Fresh diagnostic variant executes maintained production publication checks at `tests/item_equipment_cases.gd:298–324`; source inspection of startup/menu commit and DATA/MOD gates. |
| Slots, additions, restrictions | Added `custom` layout and rune slots support whole multi-slot clothing. Published `bronze` construction material plus explicit restriction/protection mapping reaches actual construction, insertion and equip. Actor-specific career restrictions reject through ITEM, independent of UI. Stable string IDs drive placements, labels and slot targets. Automatic ordering has R2 above. | Fresh 335-check variant and unchanged delivered rendered fixture; `tests/item_equipment_cases.gd:779–887`. Label-only edits and arbitrary layout reordering were code-inspected, not separately rendered. |
| Physical protection and source powers | Package-added overlapping clothing protection plus loose `lowest` policy produces actual CHAR chest **55**, versus pure stock sum **50** for the same sources. Multi-slot source contributes once. Checked material changes, source-scoped removal, suppression/resource retention and cold contribution reconstruction use ITEM/CHAR and explicit controlled MAGIC participants. | Fresh maintained checks in diagnostic variant, `tests/item_equipment_cases.gd:946–1106`. These prove interfaces and real physical projection, not actual MAGIC families or attack effects. |
| Condition/fate/charges | Real package-added profiles reach authorized condition operations: retained artifact break, enchanted destruction, separate retained/destructive charge exhaustion, protected multi-slot cleanup, repair/no-refill, exact retries and phased failure recovery. No fate is inferred from an arbitrary power or artwork. | Fresh `tests/item_condition_cases.gd` execution in the diagnostic variant; authorizers/Breaks/MAGIC/protection remain controlled. Baseline choices and DFU construction/protection/art provenance/licenses are explicit in `content/items/PROVENANCE.md`. |
| Per-unit profile and persistence | Explicit selection is `state.provenance["condition-profile"]`; exact per-unit split carries it and compatibility includes state, preventing merges with an implicit selection. Generic special-state copying rejects. Persistence explicitly rejects condition receipts/selections and equipment contexts/bindings until restore participants exist. | Fresh maintained split/compatibility checks (`item_condition_cases.gd:169–186`), inspected `collections.gd`, `construction_owner.gd`, `condition.gd` and `persistence.gd`; unchanged final persistence evidence reused. Controlled cold reconstruction starts with hydrated possessions and is not native SAVE. |
| View edits and actual requests | Published action label, pane order and inventory options reach real stock controls. Slot/item callbacks carry stable IDs, captured revisions, UI generation and window scope; actual stock handler calls ITEM. Native/custom layout paths enumerate declared slots. Paper-doll compositor consumes published layout/morphology/coverage/draw/hand-order definitions and actual bindings; no armor mechanics derive from hit pixels. | Fresh headless stock-handler checks plus unchanged **355 rendered** and **210 stock smoke** evidence. Existing rendered tests cover focus, hits and resize; no new visual acceptance is inferred. |
| Executable view registration | Trusted application composition stages an unbound typed factory before DATA preparation. MOD verifies enabled package/version/order; DATA rejects an unavailable selected provider. Runtime checks required methods and bind result before replacing the prior view; failed creation preserves it and owner state. No executable package is loaded by this registration path. | Code inspection of `inventory_views.gd`, `provider_boundary.gd`, `mod_configuration.gd:425`, `session_shell.gd:50`; existing controlled factory and failed-factory assertions freshly executed. IMP-050/051 trust/runtime/export gates remain open. This is not proof that arbitrary third-party views expose compatible edit targets. |
| Optional art, sound and disclosure | Frame/font/body/head replacement targets retain native geometry and readable fallback. Sound ordinals/type mappings resolve through DATA and replacement-aware AV after a genuine equip; absent optional audio does not grant/block equipment. Info uses published selectors/bands and actual condition, filtering unsupported macros and hidden semantic fields. | Source inspection of DATA validators, `inventory_art.gd`, `paperdoll_compositor.gd`, `inventory_info.gd`, plus unchanged delivered rendered/smoke evidence. No new media package, custom bitmap dimensions or audible human test was performed. |

No additional contract defect was established in the reviewed condition/fate,
separate charge, per-unit split or physical protection paths. This is bounded
review evidence, not a claim that the entire project or arbitrary schemas/scripts
are moddable.

## Verification, freshness and reproducibility

Godot **4.7.2.stable.official.ed1daf0bf**, Windows, production code unchanged,
external `C:/Games/Daggerfall/arena2` read-only. Probes used disposable MOD/storage
roots and the actual production DATA/menu/ITEM interfaces. Heavy runs were serial.

The retained [probe driver](../../../main_project/tests/.runs/imp018-mod-review/probe.ps1)
derives a disposable runner from `tools/verify.ps1` and replaces only the copied
equipment fixture before import. Reproduce from the repository root:

```powershell
& ./main_project/tests/.runs/imp018-mod-review/probe.ps1 -Probe reverse
& ./main_project/tests/.runs/imp018-mod-review/probe.ps1 -Probe replacement
```

Both use headless `item-equipment` / `item-equipment-v1`, classic source above,
timeout 240 seconds. Ordinary runner `build.sources` identifies the original
repository inputs; each **DIAGNOSTIC.json** separately hashes the actual executed
fixture. Executed fixture preimages and custom runners are archived/preserved.
Do not present these as unmodified maintained-suite executions.

| Fresh diagnostic run | Outcome |
| --- | --- |
| `5e038a81e0c8447993def3735c149ec5` | Initial reverse probe used shield profile 109, so did not isolate a reverse conflict; two existing shield-selection assertions failed due to extra setup. Superseded, not a product finding/pass. |
| `4372fa66281f4390bd930fab407e4d05` | Initial replacement fixture had an indentation parse error; no terminal report. Superseded setup failure, not a product finding/pass. |
| `77ffb4ce83354afe91a128cea59d0ee3` | Corrected cuirass profile 102; 335 checks passed; R2 observations reproduced. |
| `3daf9e6bf62649b589d5bf280ae456bf` | R1 reproduced with successful actual publication and missing required queries; six-check early terminal, runner incomplete by design. |

Names in that table are suffixes of `verification-headless-` under
`main_project/tests/.runs/`. The normal runner also verifies unchanged external
classic-source hashes. Its known Windows certificate-store diagnostic was
filtered under the existing policy; the unrelated fixture parse error was not.

Fresh comparisons against retained reports found **zero differences across all
1,056 hashed inputs** for final delivered equipment headless/rendered,
persistence and session reports. Both export reports' **498 source hashes**
also match. The stock smoke archive matches underlying source/assets; its 198
differences are solely generated `.uid`/`.import` metadata, retained explicitly
in the audit. No gameplay/source difference was suppressed. Collection/capacity/
CHAR runs retain their original ten later-input differences and the earlier
audit's bounded owner/method reuse proof; they are not relabeled current-code runs.

Carried ledger (separate scopes, never a summed unique assertion count):
equipment **335 headless / 355 rendered**; stock smoke **210**; persistence
**163 + 39 fresh-process**; session **263**; bounded collection **200**;
capacity/tender **180**; CHAR **740 + 527**; Windows debug and release equipment
exports **335/355 each**. Exact roots, hashes and differences are retained in the
[review audit](IMP-018-MOD-SUPPORT-REVIEW-2026-11-28.audit.json) and linked
[Increment-3 audit](IMP-018-INCREMENT-3-2026-11-28.audit.json).

No production change warrants new exports or broad regressions in this review.
No new rendered effect is claimed; rendered qualification is reused within its
verified unchanged scope. Physical input/audible/user visual acceptance is not
inferred. If repairs are authorized, add targeted maintained regression cases,
run affected headless/rendered checks as appropriate and carry export obligations
to the repair/Implementation checkpoint.

## Intentional limits and open integrations

The supported surface is explicit layouts/maps, bounded physical protection
`sum`/`lowest`, condition/charge policies, disclosure/presentation data and trusted
composition registrations. Extra hands, arbitrary schemas/dependency axes,
new effect families, executable privileges and arbitrary-resolution item art
are not promised by the delivered interfaces. Full generic UI-003 insertion/
action-hook/third-party target-capability authoring is not qualified by the stock
factory example; its broader screen/runtime work must not be inferred from this
review. This limitation is distinct from the two reproduced defects.

Actual COMBAT/interruption/released attacks (**IMP-019/041**), MAGIC families and
restore (**IMP-034/058**, applicable MAGIC-027), real QUEST/protected/curse owners,
repair/ECON, equipment/condition native SAVE (**IMP-023**), full entry and **M2**
remain gated. Missing required participants must still block affected operations.
Neither controlled callbacks nor cold reconstruction close these gates. Existing
accepted stock layout/polish and the tiny scrollbar difference were not reopened;
Use/style cycling remains IMP-064.

## Delivery and cleanup

Task/readiness/backlog now record review performed, two findings awaiting user
decision, production repairs unstarted and parent acceptance open. Only this
report, its compact audit and those status documents are intended changes.
No commit, push, branch change, additional agent/chat, active-mod edit or external
classic/reference/base-data mutation was performed.

Compacted all **four** exact inactive owned roots after their synchronous runners
returned, using a disposable copy of the existing cleanup helper with only this
review's owner/authorization wording and tool path substituted. Production
maintenance code was unchanged. The helper checked containment, reparse/activity
guards, original native/bank hashes and **6,936 archived source entries** before
removing **7,092 reproducible copied/cache files / 857,972,174 logical bytes**.
Reports, logs, diagnostic identity files and executed-source archives remain;
**zero full owned builds remain**. Archive hashes were checked again for the audit.
The first cleanup attempt stopped before mutation on mixed-separator root-string
comparison; normalizing both absolute paths resolved it. This is not an
allocated-storage reclamation claim or a cleanup of unrelated roots.

Final documentation links and **37 production/test/tool input hashes** were
checked; `git diff --check` passed. Five documentation/evidence files are left
uncommitted for user review. Started **2026-11-28 21:17:41 EST (UTC−05:00)**;
completed **2026-11-28 21:30:28 EST**, elapsed **12 minutes 47 seconds**.
