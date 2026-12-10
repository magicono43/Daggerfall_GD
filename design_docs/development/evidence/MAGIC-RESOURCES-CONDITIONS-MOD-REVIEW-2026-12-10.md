# Resource/stat effects and ordinary conditions — independent mod review

Assignment: [issued review/repair handoff](../handoffs/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-PROMPT.md).
Baseline: `443584fb6b5eaf03d618d4d5b95268ad97763ab1`, Windows, Godot **4.7.2**
(`ed1daf0bf001b61586d9930840f2f1394092c079`). Initial status contained only the
untracked handoff, which is preserved. Changes remain uncommitted.
Start: **2026-12-10 10:59:31 EST (UTC−05:00)**. Initial estimate 2–4 hours;
localized findings allowed a shorter review. Completion is recorded below.

## Findings and repairs

| Finding | Consequence / responsible boundary | Repair and regression evidence |
| --- | --- | --- |
| R1 — Native condition links did not validate their attributed payload | A valid lifecycle/signature could carry invented attribute targets, changed healability, invalid bonuses or duplicate source rows. The independent repro accepted these semantic-invalid inputs. | `magic/conditions_native.gd` checks declared target/kind/permission, unique merged source, legal phase and feasible remainder. Saturated arithmetic uses the current sequence and declared maxima without storing past rolls. Six corruptions reject; valid mixed active sources pass. A coherent adversarial generation reaches real condition-link preflight and rejects before replacement. |
| R2 — Authored knowledge did not fully reach consumers | Status ignored `knowledge.symptoms`; `identify_on_tick` upgraded hidden conditions but left initially symptomatic conditions unidentified. | `magic/conditions.gd` presents authored symptoms under the existing disclosure policy and identifies either initial state on a real tick. Hidden text/name/countdown stays hidden; identified labels reach stock Status. Independent headless/rendered courses use captured loose text and actual stock Status/notice handlers. |
| R3 — Mixed-candidate usefulness ignored individual susceptibility | An ineligible alternative made a spell look useful even when its only eligible illness was already redundant, potentially wasting NPC casts. | Check each candidate's actor/level eligibility before matching. A weighted player-eligible redundant profile plus NPC-only alternative now reports no usefulness without RNG or mutation. Actual NPC selection and release both consume this shared MAGIC query. |
| R4 — Attribute usefulness admitted zero-magnitude entries | Damage/transfer/repair entries could justify an NPC cast despite having a captured-level maximum of zero. | `magic/health_effects.gd` skips these entries before source-budget/repair usefulness. Maintained harm/repair queries preserve RNG, sources and DATA indexes. Positive real casts, Dispel and native restoration remain exercised. |
| R5 — Terminal condition source cleanup continued past death | Replacing a delayed drug removed a masking bonus and correctly confirmed exhaustion death, then attempted a new onset draw in the terminal session, stranding paid delivery. Natural bonus completion could instead republish its pre-cleanup residual candidate and emit a post-death symptom. | Removal retires terminal recipient facts after CHAR's actual result releases; replacement finishes as `session-terminal` before onset/count/allocation. A completion event discards its prepared residual/notice after cleanup confirms death. Custom profiles and a modded real threat policy verify normal lethal handling, original attribution and exact work/source release. |

No runtime provider, script privilege, schema version, permanent receipt, action
history, migration or new gameplay rule was introduced. Stricter native checks
reject impossible state while retaining valid repaired contributions.

## Reviewed extension paths

Read the relevant IMP-034 family scope and IMP-033/058/064 consumer subsets;
MAGIC-006–010/017–021/027, CHAR-011/018/021–023, RULE-017 and applicable approved
GAD decisions; current family/casting/timing/native/state-lifetime contracts; and
the combined/resource/attribute/condition delivery ledgers. Exhaustion evidence is
in the combined ledger. Earlier implementation-stage reviews were prior evidence,
not a substitute for this independent trace.

| Scope | Review and outcome |
| --- | --- |
| Publication/identity | Traced package discovery/read safety, MOD dependency/order planning, DATA add/replace/top-level patch, complete bidirectional model/provider/cost references, candidate staging/failure, exact menu commit, content lock and detached ticket-scoped queries. Reserved first-party providers cannot be replaced by data. Loose files require restart; failed candidates install no partial index/fallback. New IDs, renamed labels and reversed contribution order reach intended consumers. Shared publication/startup implementation is unchanged. |
| Resources/transfers | Converted pool/unit bounds precede debit/RNG. Fatigue converts once to `internal-64`; paired gain uses settled actual loss in that unit. Reviewed receiver preflight/recheck, ratio bounds, zero/full/overkill, target/gain retry, receiver retirement and terminal cutoff. Fresh package/loose execution verifies custom internal units, 1/2 recovery and actual overkill loss. Stock fatigue text remains read-only CHAR presentation. |
| Attributes | Reviewed per-entry source identities, shared captured bundle/level, ordinary permanent−1 budget, explicit nonordinary/protected permissions, repair order, matching-attribute transfer, positive/negative future envelopes, clamps and permanent reconciliation. Fresh loose newest-first repair leaves `[7,1]`; a protected custom Speed penalty 200 exceeds the ordinary budget, floors live Speed, survives repair/Dispel and restores natively. Mixed repeated spell entries dispel coherently without extra own-cast RNG/refill. |
| Conditions | Reviewed nonclassic identities, weighted susceptibility, ordered typed payloads, delayed/zero onset, finite/until-cured counts, clock/alignment, advance/freeze, redundant/independent/replace, poison bonus cleanup/residue, disease recovery, repair versus cure and selective/all-family remedies. Fresh native cases preserve current phases, sources, pools and knowledge without replay. Authored text reaches real Status; hidden names/countdowns do not. |
| Contacts/NPC | Physical binding requires the real qualified phase, positive-D0/frequency admission and declared poison/disease save type. Bits 4/64 stay distinct; both use compound native `poison` ward independently of spell visuals. No physical absorption/reflection is introduced. Contact results last only until exact COMBAT release. NPC candidate selection and release-aim call shared pure utility before normal affordability/payment/execution. Fresh real NPC poison/cure/disease/native course passes; scoped real rat/ward/fault-pause evidence is retained below. |
| Exhaustion/commitment | Direct/periodic/source-capacity loss reaches CHAR consequences. Fresh package threat plus loose recovery policy yields one protected hour, fatigue recovery at divisor 4 instead of stock 8, independent pause and one Medical point. Replacement covers lethal capacity loss with original attribution. Existing physical-parent continuation remains exact-component/hold scoped, with real release before the hour; new combat and unrelated holds remain gated. |
| SAVE | Required conditions v1 and timed-native v5 restore settled facts. Custom attribute and condition courses perform real stock save/load. A missing-profile generation rejects in actual preflight; an invented target with coherent CHAR/timed receipts rejects at `invalid_owner_links`. Both preserve the outgoing session and owner facts. Restore replays no admission, initial loss, symptom, repair/cure, RNG or practice. |

The unchanged baseline has 12 poison/drug and 17 ordinary disease profiles,
per-record DFU/project provenance and the retained MIT notice. No reference,
base/classic input, definition balance value or native library was edited. No
original-executable parity or original-facing comparison is claimed.

## Fresh focused verification

Commands use `main_project/tools/`, `-TimeoutSeconds 240`, disposable roots and
production publication/owner interfaces. Report roots below are under
`main_project/tests/.runs/`. Each passed its full source/classic guard at execution
and ordinary shutdown. SCRIPT/shutdown errors remain fatal; the existing Windows
root-certificate-store diagnostic exception is unchanged.

| Command subset | Result | Exact root |
| --- | --- | --- |
| `verify_magic_resource.ps1 -Mode headless -Stage mod` | PASS 27 | `magic-resource-headless-16925354385d4ce9bb6eb30ddb5ead36` |
| `verify_magic_attributes.ps1 -Mode headless -Stage mod-review` | PASS 81 | `magic-attribute-headless-3e0ca9bb8a064c84b79d4e816967bcec` |
| `verify_magic_conditions.ps1 -Mode headless -Stage mod-review` | PASS 93 | `magic-conditions-headless-cdd89eb367be420d927846c0f9e289a1` |
| `verify_magic_conditions.ps1 -Mode rendered -Stage mod-review` | PASS 97 | `magic-conditions-rendered-ecad382ab01048b89d7c83fd3e6570b7` |
| `verify_magic_conditions.ps1 -Mode headless -Stage replacement` | PASS 23 | `magic-conditions-headless-59fe98154fd04918a2069066889b35b2` |
| `verify_magic_exhaustion.ps1 -Mode headless -Stage mod-review` | PASS 31 | `magic-exhaustion-headless-17e15880ee224e9989b1c0f2af5e12d3` |
| `verify_magic_conditions.ps1 -Mode headless -Stage actors` | PASS 66 | `magic-conditions-headless-7b78edd3a37a4072b403c76218fc042a` |
| `verify_magic_conditions.ps1 -Mode headless -Stage completion` | PASS 21 | `magic-conditions-headless-446aed9911ea43eca9c6f50a32fcfa23` |
| `verify_magic_conditions.ps1 -Mode rendered -Stage completion` | PASS 21 | `magic-conditions-rendered-da82a7daf3894e68adb33027db0529f2` |

Every row passed its guards at execution. Final condition headless/native and both
completion commands match all current inputs. Other rows retain scoped freshness:
the last runtime delta is a terminal-only post-cleanup guard, absent from their
nonterminal courses (replacement has no due completion event). The other new
health-receiver delta affects attribute usefulness only; resource execution is
unchanged. Later fixture deltas are isolated review/completion branches. The audit
records exact differences rather than calling these old inputs globally current.
Attribute/condition runs record 601 runtime/test inputs; exhaustion records 602.
Each records 14 classic hashes, HEAD and engine/native identities. Documentation
does not enter these runtime input sets.

Reviewed [stock Status capture](../../../main_project/tests/.runs/magic-conditions-rendered-ecad382ab01048b89d7c83fd3e6570b7/condition-mod-review-status.png):
the full loose-authored symptom and another disclosed poison's treatment wrap
readably. The unidentified name/countdown is absent. The ordinary notice can
abbreviate long text without changing Status/gameplay. Covered-load captures are
retained separately as fixture evidence.

Exclusive headless observations with complete current adapters/classic content,
actual current sources and nondefault policies: 1,000 attribute utility queries
took **40,876 µs**; 1,000 mixed-candidate condition queries took **130,422 µs**.
DATA index builds stayed 1; RNG/current sources were unchanged. These assess the
changed point-query branches with ordinary inputs, not broad throughput/stress
qualification or invented budgets. Shared catalog/index paths are unchanged.

## Reproductions, fixture corrections and bounded reuse

- `0223c78f…` reproduced R1/R3. It also caught fixture-only post-load assumptions:
  the test activity clock and setup/refill provider are not rebound by native
  restore. The course now uses ordinary TIME and actual remaining magicka.
- `ed1edf8e…` verified repairs but exposed two fixture assumptions: a real tick
  occurred during cure wind-up, and the benign model deliberately excluded self
  recipients. The custom course now declares appropriate cadence/recipients;
  its assertions were preserved.
- `a85d6ff8…` failed only the new zero-magnitude attribute usefulness assertions
  (R4). `62df5e8e…` confirmed death but failed delivery/source/work release (R5).
  Repaired final courses pass. `2168743a…` passed 68 before extended preflight
  coverage; `b3e31db7…` passed 91 before final order/state/active-source checks.
- `4b063313…` hit CHAR's required-source guard before the intended condition guard.
  The adversarial input now recomputes matching detached CHAR receipts, so actual
  preflight tests the condition boundary. Parse-only checks corrected two fixture
  type annotations before runtime. Original failures remain, never counted as passes.
- Final code review added natural completion coverage: `321e13dc…` reproduced an
  empty residual record and one post-death symptom after bonus cleanup confirmed
  death. The terminal event guard prevents both without changing nonterminal ticks.

`magic-resources-conditions-mod-review-dev/source-reuse.json` audits 30 exact
prior roots selected from the ledgers alongside ten new passing reports (including
the superseded pre-completion headless 93). All are available, with no missing recorded
files or changed classic inputs. It records engine matches, report/process/source
hashes and exact later differences. Original global guard failures remain failures;
scoped reuse does not relabel old launchers globally passing.

| Prior evidence | Reuse scope / limits |
| --- | --- |
| Resource transfer 75, periodic 42, terminal 17, native writer 32/reader 15 | Unchanged actual-loss, retry, phase/unit and fresh-process restore branches. Original reader guard failure and later changes remain explicit in its ledger. New health-receiver change is attribute usefulness only; resource execution, pair, periodic/native and cost paths are unchanged. Fresh resource 27 independently uses current composition. |
| Attribute capacity 129, transfer 35, NPC 55, native 166, rendered 143 | Their original bounded scopes stand. New filter affects zero maxima only; positive casts use unchanged branches. Fresh 81 separately verifies current nondefault repair/permission, mutation, mixed Dispel and native reconstruction. |
| Condition contact retry 24, capacity 25, compound wards 26, benign 31, indexed current-state/query 529 | Latest later deltas are the three reviewed runtime files and fixture/launcher edits. Terminal-removal repair does not enter nonterminal contact-capacity; wards, exact physical handoff, hostility classification and deadline index are unchanged. Earlier physical-native 41 retains its original wider historical limits. Fresh actors 66 qualifies actual NPC/native consumers. |
| Exhaustion capacity 33, capacity-death 15, periodic 32, pause 46, rendered 30, invalid policy 2 | No exhaustion-owner, TIME suspension, physical continuation or recovery-formula change. Fresh 31 proves package/loose recovery, and replacement 23 proves terminal condition source cleanup. |
| Invalid resource unit 3, invalid attribute/model 3 each, invalid condition candidate 4 | DATA schemas, reference validators and publication path are unchanged. These remain atomic-rejection evidence, not substitutes for the new execution repair checks. |

Adversarial native bytes are controlled verification inputs committed as separate
disposable generations, not normal SAVE output or a supported mod API. Setup
pools, test clock and data fixtures are controlled. Casting/payment, RULE saves,
CHAR consequences, native catalog/preflight/reconstruction and stock UI are real.

## Current records, limits and deferred gates

| Record | Owner / required consumers | Release / SAVE boundary |
| --- | --- | --- |
| Delivery, pair, pulse and assigned result | MAGIC → CHAR settlement and required reactions | Actual acknowledgement/release finishes; unfinished work blocks capture |
| Condition application/event/contact result | Conditions/contact owner → delivery, TIME or exact COMBAT component | Actual consumer/dispatch/physical result release; no completed exposure/tick history |
| Attribute publication/result | MAGIC attribute/timed and CHAR modifier owners | Actual publication and consumer release; no completed repair receipt |
| Pools, source remainders, phases, knowledge | CHAR/MAGIC → gameplay, UI, SAVE | Useful current fact until mutation, repair, cure, expiry or retirement |
| Collapse and exact physical parent | CHAR → TIME/recovery and outstanding COMBAT component | Resolution/terminal handling/retirement; parent ends at actual physical release; unresolved collapse/incapacity blocks SAVE |
| Native compatibility/cursors | Owners/SAVE | Current definition/profile checks and phase/identity cursors; no admission/arithmetic replay tree |

Schemas remain timed-native **v5** and required conditions-native **v1**, without
old-format migration. Controlled permanent producer evidence delivers no stock
progression or NPC permanent-assignment adapter. NPC fatigue depletion remains
unsupported under CHAR-022-D07; smaller losses remain supported. Data-only policy
names cannot enable a new executable consequence adapter.

Held/passive/equipped sources, consumables/crafting/coatings, dose accumulation/
refresh, addiction, transformations, linked fortification/cross-pool conversion,
new actor bodies and pending-collapse SAVE remain outside scope. These are stated
limits/future extensions, not defects against the delivered contract.

Implemented and targeted-verified scope is distinct from user acceptance and
parent IMP/milestone completion. Comprehensive feature/project checkpoints, broad
regression/stress/performance/platform/corpus sweeps and Windows debug/release
exports remain **deferred, awaiting explicit user instruction and authorization**.

## Changes and artifact retention

Runtime edits: `magic/conditions.gd`, `conditions_native.gd`, `health_effects.gd`.
Maintained attribute/condition/exhaustion fixtures and three launchers add focused
review stages. Authoring guidance, affected contracts, family/combined evidence
links and IMP-034/058 execution notes are synchronized. No balance/native-library
change, commit, push or branch change was made.

Final source/report identity and cleanup evidence live in
`main_project/tests/.runs/magic-resources-conditions-mod-review-dev/`.
Two cleanup batches cover 18 exact owned inactive roots. After owned-child exit
proofs, empty ordinary engine inventory, absolute containment/no-reparse checks
and written deletion plans, 12 reproducible shader caches / **1,636,480 logical
bytes** were removed. All **576 retained file hashes** and 12 cache absences were
independently rechecked. Retained reports/logs, original failures, mod/settings/
native inputs and captures total **8,068,211 logical bytes**; allocated storage is
unmeasured. No copied project/export/full build was created or retained. Unrelated
roots, actual player storage, source/reference/base/classic data and installed
tools were excluded.

The final audit verifies all inputs of the current native/headless review and
both completion commands. Earlier successful rows retain the explicit narrow
freshness scopes above. Git whitespace validation passes; HEAD and the user's
untracked handoff remain unchanged. No assigned repair or focused check remains
open; the stated comprehensive/export, unsupported-adapter and acceptance limits
remain deferred.

Completed: **2026-12-10 11:40:25 EST (UTC−05:00)**. Elapsed: **40m 54s**.
