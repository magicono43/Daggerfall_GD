**Subsequent authorized repairs, 2026-11-30:** F1 and F2 are repaired and verified; see [repair/checkpoint evidence](IMP-021-MOD-REPAIR-VERIFICATION-2026-11-30.md). The review and failed reproduction results below remain historical.

# IMP-021 — Mod Support Review, Increments 1–3

**Review delivered; findings open. Production repairs are not authorized by this
assignment and were not made.** All three increments retain their separate user
acceptance. This review does not accept parent IMP-021 or M2.

## Findings

### F1 — P2: A published NPC Grab mapping reaches a nonexistent container path

**Affected promise:** validated mode mappings must reject unsupported capabilities
and produce a checked blocked outcome rather than turning NPC activation into loot.

`main_project/scripts/data/interactions.gd:12–28` accepts `grab: inspect` for
`npc-visible`; `_id` is ignored and reference validation adds no category check.
The real live-NPC resolver in `move/world_interaction.gd` selects that policy.
With ordinary scoped access facts, `activate()` reaches `_open()` at line 305,
which assumes every non-corpse target has `context` and `container`. A live NPC
target has neither. The first error is missing `context`; `activate()` then raises
a second missing-`kind` error at line 248 instead of returning Blocked.

**Reproduction:** an enabled data package patches `move.interactions:profiles`:

```json
{"id":"npc-visible","value":{"modes":{"steal":"unavailable","grab":"inspect","info":"describe","talk":"unavailable"}}}
```

The isolated NPC probe publishes this through the actual package/menu transaction,
spawns a real NPC, confirms the native ray selects category `npc`, and calls the
production activation consumer. Both engine diagnostics are retained. The access
participant is explicitly controlled, returning ordinary nonprivate/nonquest facts;
this is not a claim of a live LAW/QUEST integration. No inventory access succeeds.

**Expected/actual:** reject the unsupported definition or block activation safely /
publication succeeds, activation returns an empty dictionary and logs two script
errors. **Consequence:** an accepted data override breaks live interaction dispatch;
no item duplication, successful NPC looting or process crash was demonstrated.
**Confidence:** high, real publication and consumer reproduction.

**Smallest repair:** fence supported target categories before container dispatch,
and reject the unsupported `npc-visible` mapping while NPC inventory access has no
owner contract. Do not implement NPC looting to satisfy this test. Keep a negative
publication/runtime test at this boundary and handle failed opener results safely.

### F2 — P2: Mixed-loot transfer feedback bypasses the published interaction policy

**Affected promise:** the review assignment exposes prompt/feedback customization
and requires it to reach actual stock consumers. The accepted retrieval contract
describes replaceable interaction policies without documenting a mixed-loot
exception for transfer feedback.

The review package changes ordinary `feedback.taken` to `Review taken {quantity}`.
The winner and resolved value are correct. Taking one item through the actual
stock inventory commits, but `ui/inventory_view.gd:184–189` emits `Moved 1.`;
capacity and stale feedback there are also fixed strings. In contrast,
`move/world_interaction.gd:405` reads policy full/partial/taken strings for the
arrow-only shortcut. An ordinary mixed corpse therefore has a narrower actual
customization surface than the same policy's arrow path.

**Expected/actual:** the intended transfer feedback override reaches the stock
world-loot consumer / it does not; owner quantities/custody still commit correctly.
**Consequence:** authors cannot consistently customize world retrieval feedback
using the exposed interaction policy. **Confidence:** high for the observed bypass;
the decision to share these fields with stock inventory is the interpretation of
the stated communication promise. This is not a claim that every inventory string
must be configurable or that all general inventory text belongs to MOVE.

**Smallest correction:** have MOVE provide checked world-transfer presentation
from the lease's policy to the stock view, keeping ITEM outcomes authoritative.
If the intended contract limits full/partial/taken to arrow pickup, explicitly
document that narrower scope and the supported mixed-loot text extension point;
do not advertise the existing fields as general transfer feedback.

## Scope, authority and identities

Started **14:54:40 EST (UTC−05:00), 2026-11-30**. Initial estimate 60–100 minutes;
revised to 15–25 minutes remaining after the focused reproductions. Completion
time: **15:13:51 EST**, elapsed **19 minutes 11 seconds**.

Reviewed the assigned task, all three accepted increment records/audits, primary
loot/corpse/retrieval contracts, applicable ITEM collection/capacity/equipment/
protection/condition/persistence boundaries and enemy presentation/physical death
contracts. Gameplay review covered ITEM-020/022 and ITEM-005–008, COMBAT-020/021,
LOC-014 and MOVE-018/019/022, with PROJECT-DATA-D01 and approved GAD ownership,
identity, RNG, transfer, publication and presentation decisions. No unapproved
architecture proposal was treated as authority.

Actual starting HEAD is `b1b58fd` (full identity in run manifests), with a clean
working tree: the user committed Increment 3 after handoff preparation. All **26**
Increment-3 recorded input hashes match current files. The first two audits have
later changed callers; their counts are historical accepted evidence, not fresh
passes of current source. The [companion audit](IMP-021-MOD-SUPPORT-REVIEW-2026-11-30.audit.json)
lists exact historical/current comparisons, run/report/input SHA-256 and failures.
Increment 1 has 8/19 recorded inputs changed by later delivery; Increment 2 has
13/26 changed. This review does not reuse either entire old suite as a current pass.

Only review fixtures and evidence/progress documents were added/edited. Product
implementation, baseline content, existing maintained tests and contracts remain
unchanged. No agent/chat, commit, push, branch change, export or comprehensive
checkpoint was started.

## Extension-point matrix

| Domain / extension | Trace and evidence | Result / boundary |
| --- | --- | --- |
| Loot tables, pools, profiles, ordered stages and IDs | Ordinary adapter registration → package discovery/capabilities → validation → menu publication → NPC loadout → ITEM generator → real death/corpse → stock take. Review reverses records, replaces random weapon selection with two guaranteed clothing entries. | Real owner/consumer path exercised; explicit source profile and stable references survive record reordering. Existing-gear conservation is source-inspected; the new fixture verifies corpse retry retains complete entries and draws no RNG. |
| Loot probability, levels, dungeon mappings, supplemental metadata | `data/loot.gd`, `item/loot_assignment.gd`, `rule/loot_formulas.gd`; retained profile/table/raw draws and source-generation index; accepted Increment-1 evidence. | Source-inspected with historical focused evidence. Count/repeat/fixed/baseline scaling are bounded enumerated policies; finite uniform candidates, not arbitrary probability algorithms. Mapping/supplement records alone enable no population or special constructor. |
| Construction RULE hooks | Loot dispatches existing `prepare_generated`; actual category/material/value/weight/condition use existing validated formula registry. | Source-inspected. Trusted staged callables are not executable package loading. No new loot-specific script API promised or inferred. |
| Corpse policies, placement, art and forms | Explicit added `review-remains` selected by NPC ID; policy captured with death; radius/height used by MOVE support sweep and target Area; selected rat image decoded by actual AV. | New fixture verifies 0.3 m radius / 0.12 m height, explicit policy, target shape, ready death and selected image. Female/variant precedence and cosmetic fallback are source-inspected plus historical Increment-2 coverage, not a newly repeated asset matrix. |
| Required ordered corpse work / retention | Coordinator's work receipts, typed exact acknowledgments, cleanup/transfer permits, retained association; existing source callers and focused historical cases. | Source-inspected; missing work/provider blocks readiness. No art/name-based mechanics, fresh assignment on death, implicit disposal or forced protected removal. Real quest work remains unavailable. |
| Interaction reach, descriptions, modes, labels and arrow switch | Package label/feedback patch; captured loose reach/description patch; actual release-time ray, pure Info and stock inventory handler. | New fixture verifies winner attribution and live custom description/reach/label. F1 invalid mapping and F2 feedback bypass remain open. Four mode identities/order are approved fixed capabilities. |
| Input bindings and HUD | Existing `BindingConfiguration` validates/stages/applies physical bindings; ActionInput resolves stable actions; mode edges consume them; shell obeys HUD gates. | Source-inspected; unchanged Increment-3 recorded direct/cycle/HUD evidence reused in its exact scope. No new physical-device or rebind-persistence qualification claimed. |
| TEXT, inventory art/audio and corpse resources | Generic permitted inline policy text; inventory disclosed names/info; existing media targets and image exports; validated size/pivot; optional fallback; existing click/equip/lethal consumers. | Source-inspected, selected corpse image decoded and focused rendered capture reviewed. No new translation catalog, media format, sound, replay or whole asset matrix claimed. Pickup/mode silence is intentional. |
| Trust, custody, capacity, retry and SAVE | Single ITEM store; scoped world lease; exact item/revision/custody and final pure capacity/access fence; retained required follow-up; explicit safe-save rejection. | Source-inspected and selected real transfers exercised. Accepted 134/149/152 retrieval evidence remains bounded; real LAW/QUEST/MAGIC/ECON/native SAVE are not qualified by controlled participants. |

## Focused check ledger

Godot **4.7.2 stable official, ed1daf0bf001b61586d9930840f2f1394092c079**;
read-only classic `C:/Games/Daggerfall/arena2`; complete ordinary adapter composition
and current enemy catalog; isolated GUID storage roots; 32 zero seed bytes,
controlled clock/eligible intervals and simulated input/stock handler calls.

| Check | Expected / actual |
| --- | --- |
| Real invalid publication | Unsupported loot constructor, 99 m interaction reach and absent corpse interaction reference block entry with no published ticket or normal query; all rejection boundaries observed. A downstream absent loot reference is also reported after the invalid loot file rolls back. |
| Valid publication/precedence | Package label and loose reach/description win with distinct field attribution; actual owner behavior uses the winners. Runtime rescan rejects locked state; edited loose bytes do not affect active reads. |
| Changed loot/corpse/consumer | Two guaranteed clothes survive actual NPC death; custom policy/dimensions/AV reach consumers; retry preserves contents/RNG; Info is descriptive and consumes no live draws; stock take commits. |
| NPC negative probe | **20/22 checks met; two expected safety assertions fail**, exposing F1. Native ray and valid package publication established before activation. Engine errors are finding evidence, not a passing course. |
| Independent main headless | `imp021-mod-review-671b147c8be2402996e66801b5db09a0`: **43/44 expectations met**, F2 fails. Arrow target identity/homogeneous contents and custom shortcut feedback pass. |
| Independent main rendered | `imp021-mod-review-31ec1e4a9d704c5cb0ffcca9f0ccd053`: **46/47 expectations met**, F2 fails; actual stock frame captured and visually reviewed. Added rendered-only host size, visibility and frame-readback checks pass. No whole course with an open finding is labelled passing. |
| Presentation | Reviewed custom corpse art and stock UI capture; no physical mouse/controller result inferred from simulated events. Existing scrolling/focus/quantity/HUD checks are historical matching Increment-3 evidence, not newly repeated full presentation qualification. |

The initial headless probe reproduced F2. A subsequent report accidentally retained
the entire failed candidate projection; its original bytes are losslessly archived
with a hash and compact summary. The fixture was changed to retain only issues.
An initial arrow-specific extension aimed at an overlapping earlier corpse and
failed its feedback expectation; it is fixture development evidence, not a product
finding. The corrected case asserts original target and homogeneous arrow contents.
Earlier rendered captures showed only the 3D scene: the review-only host lacked
the production scene's full-window anchors, and direct readback did not force a
current draw. The final fixture matches the production viewport, explicitly shows
the stock UI and uses the maintained three-frame/force-draw capture helper. Earlier
captures qualify neither stock layout nor appearance. These changes are confined
to the rendered branch; the independent headless fixture predates those additions,
and the NPC probe overrides that branch entirely. Product inputs never changed.
Failed or superseded attempts are never counted as passes. The known certificate-store
environment diagnostic is separate from F1's real script errors.

## Reproduction and human review

From PowerShell, run the bounded review inputs:

```powershell
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1' -Headless
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1'
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1' -Headless -NpcProbe
```

These close automatically and retain reports; open findings make the Godot result
fail deliberately. The main launcher prints the feedback mismatch. The NPC probe
retains the two script diagnostics. They are review fixtures, not production launch
paths or a comprehensive verification checkpoint.

For hands-on review of the existing stock route:

```powershell
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_world_retrieval.ps1'
```

This existing course uses its own maintained inputs, not the custom review package.
Expect right mouse to defeat the enemy, left release over remains to open stock
inventory, Remove to take/store, right click for Exact/All/Fit, 3 for descriptive
Info, 1/4 unavailable Steal/Talk, brackets to cycle, Enter for gameplay cursor and
F7 for HUD visibility. It labels controlled absent providers and is not native
New Game/population/SAVE. No comprehensive suite or export runs first.

## Limits, deferred obligations and disposition

The 47-record DFU MIT-derived baseline, source hash/provenance and explicit native
probability differences remain unchanged. No source regeneration or original-
executable fidelity check was performed. Pending magic/map/potion/recipe/book/
ingredient/religious constructors, NPC monetary/location-level sources and world
population remain documented enabling limits, not new review defects.

All three increment deferred ledgers carry forward: real QUEST death/acquisition/
original/late intake (IMP-029), LAW incidents/inspection/property (IMP-043), ECON
trade/stock, MAGIC/curses/protected removal, recovered projectiles, unsupported
water/flying/moving-support/streaming/rebase, drops/wagon/exit/dialogue/pickpocket,
reset/disposal and IMP-023 native NPC/equipment/corpse/interaction/multi-owner
restoration. Old complete corpse policies without an interaction reference remain
retrieval-gated as documented. Explicit safe-save rejection is preserved.

**Comprehensive feature/project checkpoints, broad regression/integration/stress/
performance/platform matrices and Windows debug/release exports remain deferred,
awaiting explicit user instruction and authorization.** Physical-device testing,
user review/repair approval, parent IMP-021 and M2 remain open. No extra capability
or new mod API is recommended merely to remove a declared limitation.

Cleanup receipts preserve typed inputs, report/source hashes, logs and reviewed
captures, removing only understood inactive disposable storage under these exact
owned `.runs` roots. No copied build/export was created. Unrelated historical roots
remain protected; the recent Increment-3 >8-GiB retention review and its eight
largest consumers are carried forward rather than launching another content audit.
Removed **268 disposable files / 2,642,907 logical bytes** across eight exact owned
inactive roots after all launchers returned and a non-elevated check found no
Godot engine. Every retained input archive was independently entry/hash verified
before deletion. The 138,798,948-byte development report is preserved in verified
`original-result.zip` (original SHA-256
`d1ac01d01a8e1d31f9dd87c6edc476c2bcd99f72f3cb48ead21dc4972e877c9a`)
with an attributable compact JSON summary. Zero copied builds remain.
Allocated bytes are unmeasured. Exact cleanup and final completion timing are in
the companion audit. Changes remain uncommitted for GitHub Desktop.

Final document/evidence checks passed: review links, required retained artifacts, absence of disposable storage and Git diff whitespace. **328 production script/content inputs match the final rendered manifest**, with zero changed product inputs. The final review-only rendered capture was visually inspected. Five progress/evidence documents and five new review-fixture/indexing files are left uncommitted.
