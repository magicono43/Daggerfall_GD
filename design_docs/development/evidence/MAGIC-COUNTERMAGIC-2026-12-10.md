# Countermagic, Cure Paralysis and selected-bundle Dispel

Baseline HEAD `31ef7f81242971e9d281bd774fec167d38fd91a4`, Godot
4.7.2 `ed1daf0bf001b61586d9930840f2f1394092c079`. Issued through
[the implementation prompt](../handoffs/MAGIC-COUNTERMAGIC-UTILITY-MOVEMENT-PROMPT.md).
Changes remain uncommitted. The prompt itself was the only untracked user input
at inspection and remains preserved.

## Delivered scope and interfaces

- Castable source-owned Spell Absorption and Reflection use real player/NPC
  payment, release, presentation and admitted effects. Per-entry interception
  retains normal valuation, full capacity, the shared original-caster actual-debit
  cap and bounded direct returns. It preserves original attribution and separate
  current reflector; it emits no new projectile, explosion, payment or practice.
- Cure removes explicitly eligible current paralysis, including suppression by
  Free Action. It preserves independent protections and obeys actual casting
  restrictions. It grants no immunity.
- Dispel adds explicit current spell-bundle provenance and model eligibility,
  distinct from HUD grouping. The paid stock picker supports cancel, protected
  mixed bundles, stable selected IDs, stale rejection and one external-source
  chance. Own ordinary bundles remove automatically. The outstanding choice owns
  a scoped simulation/input/save gate, and normal recovery resumes afterward.
- NPC AI chooses the shared defenses through published purpose/loadout data,
  pays CHAR magicka and avoids early same-source refresh or an unnecessary cure.
  Unsupported NPC player-choice adapters reject before cost/RNG; no player UI is
  forced onto an NPC.
- Timed native v4 retains current bundle/level provenance and captured counter
  Chance settings. Compatibility rejects changed required models. Native load
  restores remaining sources without casts, rolls, refunds or source activation.
  Unresolved choice/removal/interception remains capture-blocked.

The owner, purpose, consumers and release condition of each record are specified
in [MAGIC_COUNTERMAGIC_CONTRACT.md](../MAGIC_COUNTERMAGIC_CONTRACT.md).
`countermagic.gd` owns counter/removal policy; `health_effects.gd` coordinates
admission and current deliveries; timed MAGIC owns surviving source facts; CHAR
owns resource mutation; the existing shell owns presentation and input routing.

Shared integration additions also register the utility/movement source families,
delegate their schemas, call the genuine breath transition at source publication,
and compare strongest levitation/Slow Fall sources using physical speed rather
than their binary capability strength. Those families' behavior and evidence
remain in their dedicated ledgers and the
[central per-family ledger](MAGIC-UTILITY-MOVEMENT-2026-12-10.md).

## Focused verification

Maintained entry point: `main_project/tools/verify_magic_counter.ps1`, with
independent `headless` and `rendered` commands, disposable APPDATA/mod storage,
fixed seed, ordinary PH geometry and complete current adapters/classic catalog.
Reports include exact engine/source/classic input hashes, typed fixture, process
exit evidence and assertion outcomes. Test-only affordable costs, a declared zero
lower save bound and explicit full-strength defensive settings isolate exact
interception accounting; shipped baseline save minimum five remains unchanged.

| Scope | Result/report | Freshness limits |
| --- | --- | --- |
| Basic player casting, Cure, paid Dispel, protected survivors, stale UI | PASS110 headless `magic-counter-headless-259dfa8832394436abd68e4bd98c833b`; PASS125 rendered `magic-counter-rendered-8ff201a7a3024a4cb5f727a65ae61f8d` | Actual stock owner interfaces; no physical keyboard/device claim |
| Full capacity, shared refund budget, lost acknowledgement, real projectile returns, two-actor finite chain | PASS64 `magic-counter-headless-84527e5c67fb43d0b9a495f8e910f3e3` | Per-entry current chains; no broad area/stress matrix |
| External Dispel failure/success and exactly one selected-bundle draw | PASS32 `magic-counter-headless-6fc55b768c4d4930a20402c565e959ae` | Final current production/fixture inputs match every recorded hash |
| Autonomous NPC defenses/costs/no wasteful refresh | PASS18 `magic-counter-headless-347340be46d741d281290860fb7c6116` | Final current production/fixture inputs match every recorded hash |
| Modded V=0 admission | PASS20 `magic-counter-headless-e882d21b46004c1bb1810c807ba905b5` | Exact input hashes stable throughout; real zero-cost casts produce damage rather than counterfeit absorption |
| Native capture/in-process restore/cold reader | PASS32 writer/in-process restore + PASS11 fresh-process reader `magic-counter-headless-3112b2679f384030999d03ae5616a3c9` | Real participant/store; current sources only, unresolved work remains guarded |
| Custom ID/loose override/non-default permissions/native compatibility | PASS22 `magic-counter-headless-66e63c7f0d8f4aa5a15b9872c66ca4db` | DATA-only customization; no new script/native privileges |
| Invalid source model and missing reserved provider model | PASS3 `magic-counter-headless-58b6c709e0f3490692f2ac484cf0a08b`; PASS3 `magic-counter-headless-c4d182b192624db49f6c1c864ae25838` | Whole candidate rejection, no partial catalog publication |

The final rendered [paid picker capture](../../../main_project/tests/.runs/magic-counter-rendered-8ff201a7a3024a4cb5f727a65ae61f8d/paid-dispel-picker.png)
was inspected: current game remains behind readable stable-ID selection and Cancel,
with no stale recovery notice. Animated cast hands remain at the legitimately
suspended cast-recovery phase; cancel resumes recovery rather than erasing it.
The owner tests exercise accepted, canceled and stale selections through stock
shell handlers. Physical keyboard/controller testing is not claimed.

`main_project/tests/.runs/magic-counter-dev/final-source-comparison.json` compares
selected report hashes to the final runtime. All production inputs of the native,
interception, mod-review, zero-value and invalid-candidate reports match current
files. Subsequent fixture-only edits add the clean rendered capture before the
intentional lost-acknowledgement scenario; their headless stage behavior and
package construction are unchanged. The final basic headless/rendered reports
match every current input. External/NPC reports were rerun after the shared admission/native repairs and
match every final input.

Earlier failed iterations are preserved as development evidence. They include
fixture construction mistakes (copying a patch instead of a complete definition,
missing explicit grants/affordable fixture costs, an NPC book requested before its
ordinary scheduler initialized it, and stale NPC release aim). They also include
correct source-freshness rejection while independent owners made necessary
repairs. Those are not passing final reports. A direct fixture recovery initially
left stale UI error text; the maintained check now uses the stock shell recovery
handler before capturing the picker.

## Concluding mod support review and repairs

Applied `.agents/skills/review-mod-support/SKILL.md` to the new counter/removal
families and shared source interfaces, with repairs authorized by the prompt.

1. **Reserved provider without a model.** Forward reference checks alone allowed
   a custom Cure/Dispel/Recall definition to claim a first-party provider without
   its executable model. Added reverse required-model/version validation and a
   disposable complete-definition/complete-cost missing-model candidate case.
   Unsupported other-target Dispel/Recall definitions now reject at publication;
   only the qualified self-choice profile is advertised.
2. **Unsupported NPC choices could fail after payment.** Added a shared actor
   eligibility check to ordinary casting admission before quote/payment. Maintained
   checks use explicitly controlled coordinator book grants and real NPC ready
   requests to prove Dispel/Recall rejection without debit or RNG. This qualifies
   the shared guard, not an NPC UI or autonomous Recall adapter.
3. **Zero-value absorption.** A non-default zero quote/minimum could otherwise
   cancel an entry with zero recovery. Restored explicit positive-value eligibility;
   the maintained zero-value case proves real damage, zero magicka creation,
   no unnecessary interception rolls and released processing work.
4. **Physical strongest source comparison.** Binary strength would select the
   first levitation/Slow Fall contribution under a declared strongest policy.
   Shared comparison now uses highest levitation speed/lower descent cap with
   stable ties. Unsupported heterogeneous utility strongest policies reject
   explicitly in that family's validator.

Representative custom `review-absorption` keeps stable identity under a renamed
label. A loose counter policy wins the package and changes actual interception
permissions. Model projections are detached; invalid school/profile/provider
references reject atomically. Required native model changes reject without live
source mutation. Current source origin survives restoration; native dictionaries
do not retain finished casts or request histories. Source bound item powers and
additional script execution permissions are not manufactured by this work.

## Remaining limits and deferred gates

The separate Spell Resistance family, exterior career-environment adapters,
persistent/transformation absorption grants, item-dispel suppression/reactivation,
NPC player-choice adapters and unqualified nonspell origins remain explicit
owner integration limits. Missing/dead reflected recipients dissipate; a currently
registered living recipient missing required CHAR state is technical recovery.
The missing-recipient versus missing-required-provider distinction and live-level
absorption/captured reflection split are code-inspected in addition to the real
existing-recipient fixtures; no destructive required-provider teardown or actor
level-progress simulation is claimed. Baseline local scenes are loaded interiors;
no exterior environment parity is
claimed. General parent tasks and cross-family milestone acceptance remain open.

Comprehensive feature/project qualification, broad regressions/performance/corpus
sweeps and Windows exports are **deferred, awaiting explicit user instruction and
authorization**. No export or parent/milestone acceptance is claimed.

## Artifact retention

Compacted **39 exact owned inactive roots** after all owned launchers returned
and the ordinary non-elevated engine/decoder inventory was empty. Removed
**969 disposable files / 5,416,799 logical bytes**. Independent verification
checked **951 archived input members**, **331 retained evidence hashes** and
**78 absent isolated payload directories**. Retained reports/logs/source and
fixture identities, original failures, mod/native inputs and reviewed captures.
Post-compaction owned sample: **409 files / 5,048,871 logical bytes /
5,449,568 allocated unique bytes**, excluding the small separate audit.
No copied project or export was created or retained.

Exact plans, containment/no-reparse checks, archive proofs and native PowerShell
removal used `main_project/tools/run_artifacts.ps1`; see
`main_project/tests/.runs/magic-counter-dev/{cleanup-plan,cleanup,verification,final-source-comparison}.json`.
Other roots, real player storage, source/reference/classic data and installed
tools were excluded. No historical/global artifact sweep was performed.
`git diff --check` passed after cleanup. No commit or push was made.


## Final source-composition review follow-up

The concluding review found a supported `strongest` counter policy defect:
`timed_effects.effective_ids()` selected a global winner using captured power
before the counter owner filtered incoming school/self permissions. That could
hide the only eligible ward. It also ranked absorption using captured strength
although the actual absorption chance uses the defender's current level.

Reproduced through actual casts in
`magic-counter-headless-fbad7464aa8b4800b76e920568361b14`: a100% strongest
Illusion/no-self ward globally hid a99% strongest Destruction/self ward.
The resolver returned0 instead of99; the paid self-damage bundle lost14 health
instead of7 and retained15 magicka instead of the correct20 after its budgeted
refund. The expected-failure report remains distinct from qualification.

Repair keeps counter contributions available to the counter owner, which already
filters eligibility and selects the maximum actual current chance with stable
source-order ties. The generic strongest comparisons for other families remain
unchanged. This resolves live-level ranking without retaining extra decisions or
introducing another roll. A separate same-boundary AI omission was repaired by
including counters in the existing128-current-source utility cap guard; matching
extend/refresh/replace exceptions are preserved.

Focused verification: `verify_magic_counter.ps1 -Mode headless -Stage composition`
**PASS201**, source/input identity unchanged throughout, report
`magic-counter-headless-7b5dea4c5c2c49849055c041ca4d72a1`. Both custom sources
are published and cast through the normal pipeline. The valid self ward now
provides99% chance, the foreign Illusion entry selects its distinct100% source,
and the no-self permission remains effective. Real damage/refund assertions pass.
The same fixture fills the remaining126 slots with42 real independent three-entry
casts, establishes an actual128-source state, and proves that a new counter is
useful below capacity and rejected at capacity. The source selection/native
validation and processing-release assertions also pass. No owner state was copied
or forged to manufacture the cap.

Only `timed_effects.gd` changes production behavior in this follow-up: candidate
preservation for counter actions and extension of the AI cap predicate. The
previous native/schema, default extend-source casting and presentation evidence
is reused within that unchanged scope. Earlier all-input hash comparisons describe
the pre-follow-up state; this new report qualifies the changed strongest/cap
boundary. No broader matrix, export, rendered rerun or parent acceptance was added.
Both follow-up roots were compacted after verifying exact owned exited PIDs and
parent-confirmed no relaunch; unrelated active utility roots were excluded rather
than treated as a blanket blocker. Containment/no-reparse checks and written
manifests guarded native PowerShell removal. Removed50 isolated payload files /
137,077 logical bytes, independently verified50 archived input members,16 retained
evidence hashes and4 absent payload directories. Retained20 files /403,067 logical
bytes /427,952 allocated unique bytes, excluding the compact audit. Original
reproduction and passing reports remain. No full project/export was created or
retained; no uncertain or active root was deleted. See
`main_project/tests/.runs/magic-counter-composition-dev/{cleanup-plan,cleanup,verification}.json`.
`git diff --check` passed. No further runtime, broad checkpoint or export followed.
