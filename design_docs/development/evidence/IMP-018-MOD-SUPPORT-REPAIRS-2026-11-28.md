# IMP-018 — Mod support repairs and reevaluation, 2026-11-28

The user authorized implementing and reevaluating the two P2 findings from the
[mod support review](IMP-018-MOD-SUPPORT-REVIEW-2026-11-28.md). Started
**2026-11-28 21:39:04 EST (UTC−05:00)** at HEAD
`e43d4eb60871ad5abe521231e65d74ec227bc7cc`, preserving the earlier uncommitted
review/status documents. No other agent/chat, branch operation or commit was used.

## Repairs and reevaluation

**R1 — Repaired.** `scripts/data/item_equipment.gd` now checks the effective
resource for `stock-view` of kind `view` and `protection-policy` of kind
`protection-policy`, independently of which item/protection profiles survive a
whole-resource replacement. Diagnostics identify the stable domain/resource/record
and required kind. Existing DATA candidate rejection and menu publication gates
remain authoritative. There is no new fallback or requirement for a stock layout,
fixed item/slot count, optional sound palette or paper-doll record.

Maintained isolated real MOD/DATA tests replace the complete resource with a
layout only, omit either mandatory service, and supply each under the wrong kind.
All five candidates reject, identify the relevant service and fail publication
reservation while content ticket remains -1. A reduced custom one-slot layout
with both services, no item mappings and no optional sound/paper-doll records
validates. A later small view patch inherits the required actions. These are
production registry/candidate checks, not five separate full game/menu runs.
The parent fixture now also supplies a complete package replacement through the
actual full-composition main-menu entry, with existing captured loose overrides,
construction/material additions, trusted view registration and owner consumers.

**R2 — Repaired.** `scripts/item/equipment.gd` uses one shared direct/reverse
conflict predicate for both automatic free-placement search and outgoing-plan
construction. A reserved incoming slot is unavailable when an incumbent excludes
it, even if that incumbent occupies another slot. The existing first-declared
fallback, displacement permission, explicit target validation and automatic
already-equipped no-op are preserved. The item being moved is not treated as
another competing incumbent; its outgoing lifecycle still follows the old path.

The maintained package patches a cuirass to occupy chest and conflict with the
dagger's first-declared left-hand option. Explicit left-hand equip with
displacement forbidden rejects unchanged. Automatic equip selects right-hand,
preserves the exact cuirass record and its CHAR protection, and does so even
when displacement is permitted. Repeated automatic equip is a no-op. Removing
the cuirass permits explicit dagger relocation; fresh automatic equip again
chooses the declared first hand. Existing paired/two-handed displacement,
custody, no-op, restriction, condition and controlled power/recovery checks remain.
The normal stock review does not install this reverse-conflict patch.

The reevaluation found neither reproduced defect remaining in these paths.
The practical remaining risk is a previously untested custom conflict graph or
external configuration relying on omitted required services. The latter now
receives an early configuration error, as intended. This is focused evidence,
not a claim that arbitrary mods or future providers have been qualified.

## Verification ledger

New maintained coverage lives in `tests/item_equipment_mod_cases.gd`, invoked by
`item_equipment_cases.gd`; the exact headless/rendered roster is updated in
`item_equipment_inventory.json`. **31 new assertions** supplement the original
335/355 selections. No original assertion was removed or weakened. All execution
uses Windows Godot **4.7.2.stable.official.ed1daf0bf**, disposable MOD/storage roots
and read-only external classic data at `C:/Games/Daggerfall/arena2`.

| Check | Current result and identity | Limits / remaining obligation |
| --- | --- | --- |
| Headless `item-equipment` / `item-equipment-v1` | **366 passed**, `verification-headless-99d8df018813436bbd79ae555ad26a54/report.json` | Actual DATA/MOD/CORE/CHAR/ITEM and stock handlers; explicit controlled gameplay participants |
| Independent rendered equipment | **386 passed**, `verification-rendered-a65337c1c3b4473ca4b9dc09848c5a66/report.json` | Actual presentation/input checks; no inferred physical-device acceptance |
| Focused stock inventory smoke | **210 passed**, `verification-rendered-6ce3e8ec433942138e1ec96a786177b6/project/tests/.runs/review/result.json`, `human_pass: false` | Actual stock control handlers and accepted presentation/condition review; reviewed capture preserves compact grids, doll, hand ordering, carry/quantity text and action modes |
| Initial headless development run | `verification-headless-7c335b073d154ca08b98dec0c397d0b0`: incomplete; new isolated MOD fixture omitted its settings directory | Setup error corrected with an actual settings directory and explicit composition guard. Original failure/logs retained; never counted as a passing suite |
| Broader collection/capacity/CHAR/persistence/session regressions | Earlier delivered scopes remain historical; no new pass claimed | No custody, snapshot, condition, power, session-gate or generic registry implementation changed. Rerun on a relevant later change/failure or named integration checkpoint |
| Windows debug/release equipment exports | Earlier 335/355 results remain their version-specific scope | Not rerun for this internal GDScript repair; export qualification of the changed version remains deferred to the next applicable checkpoint |
| Real COMBAT/MAGIC/QUEST/repair/ECON/equipment SAVE/full entry/M2 | Unavailable in this fixture | Existing named integration gates remain open |

Commands from the repository root, run serially:

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite item-equipment -Fixture item-equipment-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_rendered.ps1 -Suite item-equipment -Fixture item-equipment-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/review_inventory.ps1 -SmokeTest
```

Full current adapter composition prepared in **16.782 s headless / 16.717 s rendered**,
compared with delivered observations 17.294 / 16.913 s. With 250 actual inventory
grants, 1,000 equipment point queries took **92.687 / 96.337 ms**, with 29 cached
equipment records (delivered observations 97.383 / 95.821 ms). These are separate samples, not a controlled
speedup claim or a new performance budget. The validator adds two constant-size
root checks; placement inspects only the bounded equipped arrangement, without
whole-catalog copying or repeated graph construction.

## Scope and handoff

Only the equipment DATA validator and ITEM placement implementation changed in
production. Stock content values, presentation, native code/dependencies, storage,
generic publication machinery and SAVE formats were not changed. The equipment
contract documents the two clarified boundaries. Task/readiness/backlog and the
original review receive follow-up status links without rewriting the historical
review's source evidence or acceptance records.

Actual COMBAT/interruption/released attacks (IMP-019/041), MAGIC families and restore
(IMP-034/058/applicable MAGIC-027), real QUEST/protected-item/curse owners,
repair/ECON, native equipment/condition SAVE (IMP-023), full entry and M2 remain
gated. Controlled participants and cold reconstruction do not close them. No new
user visual/audible/physical-device acceptance or parent IMP-018 acceptance is
inferred. Work remains uncommitted for the user's review.

Both final equipment reports match **all 1,057 current hashed inputs**. The smoke
source archive independently matches the 17 selected runtime/test/content inputs
in this repair's audit; launch tools are recorded separately because they are not
copied into the game resource tree. The initial failed fixture differs only in
the helper and assertion roster, and remains a separate incomplete result.

Compacted all **four** exact inactive owned roots (three independent verification
runs plus the automatically compacted stock smoke), preserving reports, logs,
fixtures, reviewed captures and executed-source ZIPs. The existing helper verified
**6,944 archived source entries**, containment/reparse/activity guards and original
native/bank hashes before removing **7,232 reproducible copied/cache files /
861,685,770 logical bytes**. Archive hashes were checked again for the audit;
**zero full owned builds remain**. A disposable helper copy substitutes only this
repair's owner/authorization wording and tools path; production cleanup code is
unchanged. This is not a global cleanup or an allocated-space claim.

See the [compact repair audit](IMP-018-MOD-SUPPORT-REPAIRS-2026-11-28.audit.json)
for source identities, exact reports, failed/current distinctions, original-roster
preservation, cleanup receipts and deferred gates. The user's earlier review files
remain preserved. No external classic/reference/base-data or active mod input was
modified. Final documentation links, all 20 selected source hashes, both final
1,057-input snapshots, original roster preservation and `git diff --check` passed.
Completed **2026-11-28 21:51:17 EST (UTC−05:00)**, elapsed **12 minutes 13 seconds**.
Status: both findings repaired and targeted-verified; user review and parent
acceptance remain open.
