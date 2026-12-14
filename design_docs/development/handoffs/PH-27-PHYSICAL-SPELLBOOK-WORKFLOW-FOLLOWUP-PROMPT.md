# PH-27 · Physical spellbook follow-up after the fourth Point 7 review

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot 4.7.2.
**Implement and verify points 1–5 in the order below.** Fix the route from
Inventory → Use to the existing Spellbook. Keep the small ITEM resolver and
shared MAGIC selector. Finish with one focused improvement to the
implementation skill. This assignment ends the dedicated Sol trials.

## Start here

- Follow [AGENTS.md](../../../AGENTS.md), [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [Performance engineering](../PERFORMANCE_ENGINEERING.md). Check status,
  history and later edits first. Preserve user work and resume at the first
  unfinished step. Continue independent work if a real blocker affects one step.
- Sol's change was `26f4852..51d8820`. Read the [delivery ledger](../evidence/PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md)
  and [spellbook contract](../../../main_project/content/magic/README.md).
  The review at `design_docs/development/evidence/PH-27-PHYSICAL-SPELLBOOK-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md`
  was local and untracked when this handoff was written. Read and preserve
  it if available. The reproduction and key findings are included below.
- Consult [IMP-064](../tasks/IMP-064.md), [IMP-033](../tasks/IMP-033.md)
  and the Inventory scope of [IMP-018](../tasks/IMP-018.md).
  Apply [ITEM-015](../../design/systems/ITEM/ITEM-015.md), [ITEM-016](../../design/systems/ITEM/ITEM-016.md),
  [MAGIC-011](../../design/systems/MAGIC/MAGIC-011.md), [UI-003](../../design/systems/UI/UI-003.md),
  [UI-013](../../design/systems/UI/UI-013.md), [UI-014](../../design/systems/UI/UI-014.md)
  and the applicable [GAD-03/04/10/11/12 decisions](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- Code paths below start at `main_project/`. Run PowerShell 7 commands from
  the repository root. Before production edits, preserve the point 4 control
  alongside the first reproducer if practical. Complete the comparison after
  points 1–3. Use one compact ledger for all five points.

## 1. Prevent duplicate opening and stranded input

Start in `tests/physical_spellbook_cases.gd`. The existing duplicate check
runs after opening. Reproduce the failure **during** opening on the actual
carried starter book under Misc → Use. With a valid current selection,
use the following one-shot synchronous observer in a maintained focused case.
Disconnect it before asserting outcomes.

```gdscript
var same := inv.selection.duplicate(true)
var trial := {"calls": 0}
var observe := func() -> void:
    if trial.calls > 0:
        return
    trial.calls += 1
    trial.inner = inv.activate(same)
core.gates.changed.connect(observe)
trial.outer = inv.activate(same)
core.gates.changed.disconnect(observe)
```

The reviewer saw both calls succeed, two Spellbook layers and two extra
holds. One Back left an invisible layer blocking input. Ordinary clicks worked.
Trace `scripts/ui/inventory_view.gd` → `scripts/session/session_shell.gd`
→ `scripts/ui/spellbook_view.gd` and `scripts/session/window_stack.gd`.
`session_gates.gd` emits synchronously before the new layer is appended.

Protect the opening operation through callbacks, publication and explicit
recovery retry. Reject nested entry. Recheck the original session, layer and
selected source where callbacks can invalidate them. Clean up only resources
owned by that attempt on rejection, cancellation or retirement. Release the
guard on all paths. Avoid a permanent request history or globally changing
gate delivery just to suppress this callback.

Prove one accepted open, one child and one additional hold relative to the
starting state. One Back restores the original item focus, scroll and holds.
Fresh reopen works. Test interruption, retirement and late callbacks.
Preserve direct F and Sheet access, failed Ready, and successful Ready from
Sheet → Inventory → Spellbook. Opening alone spends, teaches and casts nothing.

## 2. Repair the existing Inventory checks

Verify the two source predictions in `tests/item_equipment_cases.gd`.
`review()` expects the obsolete “Item Use requires” popup and `ui_cases()`
expects `unavailable_owner`. Check `Participant.bindings()` first. A missing
`player_actor` may reject with `stale_session` before reaching the intended
test. Bind the real controlled player and keep invalid-binding coverage distinct.

Exercise a valid carried unsupported item. Require `unsupported_use`, a
readable, dismissible refusal, blocked underlying input until dismissal and
unchanged custody. Strengthen the PH-27 check that accepts any feedback.
Preserve existing assertions and keep both mode lists in
`tests/item_equipment_inventory.json` consistent if scenario names change.
Use a small selectable case sharing the affected `ui_cases()` assertions
if needed. The rendered smoke below reaches `review()` only.

```powershell
& ./main_project/tools/review_inventory.ps1 -SmokeTest
```

## 3. Make replacement views and recovery reliable

Trace `use_inventory_item`, `_open_spellbook` and `_recover_spellbook` in
the session shell, both UI view registries, and the mod fixture. Reproduce
the suspected gaps first. Use a real replacement with behavior distinct
from the tagged stock view. Preserve compatible view contracts.

- Reject obsolete row callbacks after Back and repaint, including through a
  replacement Inventory. Distinguish them from fresh selection and explicit
  retry. Revalidate the exact item, revision, custody, template, actor and
  layer. Another carried book cannot substitute. Cover distinct templates
  with the MAGIC requirement enabled and keep the disabled policy supported.
- Exercise factory failure and a replacement that is created successfully
  but fails in `open()`. Distinguish view failure from legitimate ITEM/MAGIC
  refusal. Release partial resources and keep a valid origin usable. Name
  the failing window and provider. Offer Cancel or an explicit safe built-in
  retry per UI-003. Verify a visible targeted edit is absent on that fallback
  only, without changing mod order or bypassing gameplay policy.
- Show a stale retry refusal once, including with a replacement Inventory
  lacking optional local feedback. Dismiss it and open Pause to check for
  leaked messages. Cancel, retry and session retirement must release the
  recovery data. Retain only the source facts needed for a live retry.
  Native SAVE keeps current ITEM and MAGIC state. Do not persist or replay
  window layers, callbacks, retries or transient holds.

## 4. Complete a small performance comparison

Use the [performance review skill](../../../.agents/skills/review-performance/SKILL.md)
for a focused work-count comparison. The reviewer's headless observation at
`51d8820` used Explore PH, stock definitions, zero seed and a 60 FPS cap.
With 16 carried records and 38 learned entries, Inventory Use, F from gameplay
and a fresh repeat each built the selector once with 38 rows and 38 quote
slots. Forty visible process frames produced no further full rebuild. Back
rebuilt Inventory once after synchronous callback invalidation. The separate
reentry assertions failed. Treat this as prior diagnostic evidence.

Repeat these paths on the repaired build with the same inputs. Record actual
population, generation changes, rows, quote slots, visible polling and Back.
Check focus, unchanged item and gameplay facts, and no duplicate or hidden
rebuilds. Distinguish callback invalidation from a redraw. Counts cannot
establish latency or successful quotes. Investigate extra work if observed.
Avoid speculative caching, a new profiler or a broad benchmark.

### Focused verification for points 1–4

Check setup before dependent assertions. Use short reproducers first, batch
compatible fixes, then exercise affected routes. Keep independent headless
and rendered evidence. Use actual rendered controls for focus and dismissal.
These existing selectors are starting points. Add a small stage only where
needed and track its inputs.

```powershell
& ./main_project/tools/verify_magic_selection.ps1 -Mode headless -Stage item-use
& ./main_project/tools/verify_magic_selection.ps1 -Mode rendered -Stage item-use
& ./main_project/tools/verify_magic_selection.ps1 -Mode headless -Stage item-use-mod
& ./main_project/tools/verify_magic_selection.ps1 -Mode headless -Stage item-use-native
```

The delivery ledger links the original 58 headless, 59 rendered, 34 mod
and 16 writer + 19 reader assertions. Reuse unaffected observations after
checking dependencies. Rerun changed behavior, including targeted rendered
replacement checks for presentation changes. The native stage launches its
own fresh reader. Reuse it where valid or repeat if the changes affect its
observations. A closed-window save does not prove active retirement.

## 5. Make one focused skill change

Use the skill-creator workflow. Beside the signature check in
`.agents/skills/implement-increment/SKILL.md`, add or integrate this guidance once.

> When a public result, reason or handoff changes, search callers and
> maintained fixtures for the old outcome. Exercise the smallest affected
> case, even when the signature stays the same.

The project and `%USERPROFILE%\.codex\skills\implement-increment\SKILL.md`
copies matched at handoff. Recheck before editing. Synchronize matching
copies, preserve divergent edits and respect host permissions. Validate
structure, intended parity and links. Use static checks for this step.
Leave AGENTS.md, the performance guide, other skills, profiling tools and
the Point 7 rubric unchanged.

## Delivery

Update the affected contracts and task links. Add a dated follow-up ledger
under `design_docs/development/evidence/` with findings, fixes, actual
before/after results, exact run roots, relevant identities, evidence reuse
and remaining limits. Preserve prior records. Follow [cleanup guidance](../RUN_ARTIFACT_CLEANUP.md)
for this task's own inactive outputs.

Leave other item families, broad UI redesign, parent and milestone acceptance
out of scope. Comprehensive verification and Windows exports remain deferred
pending explicit user authorization. Leave changes uncommitted. Return a brief
summary in order, any unresolved risks and a short in-game check for the user.
Do not start a fifth trial.
