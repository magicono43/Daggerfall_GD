# PH-27 physical spellbook use · Independent Point 7 review

**Guard Use against a second request during opening.** One synchronous callback opened two Spellbook windows for one selection. Back left an invisible window holding input. Ordinary Use, Back and reopening worked.

| Decision | Assessment |
| --- | --- |
| Implementation | **Low stock performance risk. Material correctness risk during handoff.** Keep the small ITEM resolver and shared selector. Fix reentry and two obsolete Inventory checks before extending this route. |
| Performance workflow | **Partly followed. Targeted, at the light end.** Proportionate functional checks, sound restraint on benchmarking, missing comparison of work performed. |
| Confidence | High for the reproduced sequence, source and retained checks. Frequency in play, latency and mod-scale costs remain unknown. |
| Development decision | **Resume ordinary development with periodic independent reviews.** No fifth dedicated trial now. |

## Scope and standard

Trial four, [PH-27](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) within [IMP-064](../tasks/IMP-064.md), using [IMP-033](../tasks/IMP-033.md). `26f4852` → `51d8820` was one direct commit at HEAD, 15 files, +531/−14. Initial staged, unstaged and untracked checks were clean. The range passed `git diff --check`. I assessed PH-27 before comparing prior trials.

The original *Physical Spellbook Use Function* request, public work record and [delivery](PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md) agree on ordinary Privateer's Hold entry, owner checks, navigation, mods and restore. Sol had discretion over reuse. Other item families were excluded. No extra coaching or subsequent scope change. A [prepared handoff](../../../.agents/skills/prepare-increment-handoff/SKILL.md#L42) would usually name a cost comparison. This ordinary assignment deliberately left that choice open.

Baseline [AGENTS.md](../../../AGENTS.md), [performance guide](../PERFORMANCE_ENGINEERING.md), [implementation](../../../.agents/skills/implement-increment/SKILL.md) and [review](../../../.agents/skills/review-performance/SKILL.md) guidance included Points 1–5 (`89ecea5`), [6A–6G](PERFORMANCE-TOOLING-2026-12-12.md) (`ae15eb6`) and refinements through `26f4852`. PH-27 changed none of them. Functional owner checks and mod recovery applied. Visual polish and broad qualification were out of scope.

**Why Targeted.** A deliberate activation now replaces a refusal with selector opening, visible polling and a return to Inventory. Cost grows with possessions, policy templates and learned entries. That exceeds Routine. Ownership, scheduling and scaling rules stayed intact, so Architectural comparisons were unnecessary. One build would suffice. Compare full selector rebuilds and learned rows for Use, the F hotkey and a repeat while checking custody, resources and focus.

## Sol's workflow scorecard

| Check | Rating | Evidence and judgment |
| --- | --- | --- |
| Scope and planning | Partial | Pre-edit work traced Inventory, ITEM, MAGIC, the shell and DFU. No visible starting cost case or volume. The recorded guide read came after the first headless attempt. Sol's own classification is unknown. |
| Design | Met | [`resolve_use`](../../../main_project/scripts/item/construction_owner.gd#L36) plus the existing selector keeps one non-mutating action synchronous. No speculative dispatcher, subscription or retained history. |
| Implementation | Met | The normal path uses keyed reads, [coalesced rendering](../../../main_project/scripts/session/session_shell.gd#L950) and transient origin data. No new idle loop. The duplicate window defect is assessed separately below. |
| Tool choice | Met | [`verify_magic_selection.ps1`](../../../main_project/tools/verify_magic_selection.ps1#L25) reached the actual controls and owners. Existing combat, lighting, launch and unrelated query courses would answer different questions. |
| Baseline and comparison | Missed | The ledger identifies incremental lookups and idle behavior but omits a comparable cost result. The omission is in reporting. Whether an unreported measurement ran is unknown. |
| After implementation | Partial | Sol checked the diff and exercised reopening, F, failure and retry. The evidence lacks a comparison of selector rebuilds, row work or repaint on Back. |
| Behavior and modding | Partial | [Stock, mod and restore courses](../../../main_project/tests/physical_spellbook_cases.gd#L120) check exact copies, input, cancellation and restored state. Duplicate testing starts after opening. The replacement uses stock behavior. |
| Verification discipline | Partial | Early parse checks, fixture settling and shutdown fixes, independent stock modes and a fresh reader were proportionate. The existing [Inventory assertions](../../../main_project/tests/item_equipment_cases.gd#L497) were missed. Authorization was respected. |
| Delivery | Partial | The [ledger](PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md#focused-verification) gives exact runs, provenance, limitations and no benchmark claim. It leaves the inherited scans and scaling uncertainty out of its cost discussion. |

## Independent findings, in priority order

### 1. One request can open two children and strand the player

**Reviewer reproduction.** [ITEM-015-D07](../../design/systems/ITEM/ITEM-015.md#L22) requires one outstanding interaction. The [stock row](../../../main_project/scripts/ui/inventory_classic.gd#L295) calls `activate`, which [invalidates callbacks](../../../main_project/scripts/ui/inventory_view.gd#L241) only after the [shell](../../../main_project/scripts/session/session_shell.gd#L78) returns. [`windows.open`](../../../main_project/scripts/session/window_stack.gd#L28) acquires a gate before appending its layer. [`acquire`](../../../main_project/scripts/session/session_gates.gd#L14) emits `changed` synchronously while Inventory is current and the [selector](../../../main_project/scripts/ui/spellbook_view.gd#L61) has no layer. Both calls pass. The outer call overwrites the inner view's layer ID.

In `physical-spellbook-v1`, focus the carried starter book in Misc → Use. Capture `same = inv.selection.duplicate(true)` once with two current holds including the fixture's simulation hold. Connect one observer around activation.

```gdscript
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

Both returned `ok=true`. Expected one child, observed `inventory → spellbook → spellbook` and **two** added holds. After one Back, `inventory → spellbook` remained, both views inactive, **one** extra hold. Item, vitals, practice, clock and casting snapshots were unchanged. [Options](../../../main_project/scripts/session/session_shell.gd#L1328) sends Back to an [inactive view](../../../main_project/scripts/ui/spellbook_view.gd#L85) whose close returns immediately. I removed the orphan after recording the failure. This requires synchronous reentry. Ordinary rapid clicks were not implicated. Sol's [duplicate check](../../../main_project/tests/physical_spellbook_cases.gd#L159) runs after publication.

**Next change.** Guard the shell handoff through provider callbacks and publication, including retry. Reject nested entry, recheck origin and scope after callbacks, and release on exit or retirement. Test one child, one added hold, one Back, restored focus and a fresh reopen. No persistent deduplication set. The stack ordering predates this new route.

### 2. Existing Inventory checks expect a removed result

**High confidence from source.** In `main_project/tests/item_equipment_cases.gd`, [`review`](../../../main_project/tests/item_equipment_cases.gd#L497) requires the old “Item Use requires” popup. [`ui_cases`](../../../main_project/tests/item_equipment_cases.gd#L1234) requires `unavailable_owner`. Both expectations are unreachable through the new Use branch. The latter scenario is pinned in [both mode lists](../../../main_project/tests/item_equipment_inventory.json#L113). I did not run those courses.

Changing wording alone would miss a binding error. [`Participant.bindings`](../../../main_project/tests/item_equipment_cases.gd#L95) omits `player_actor`. [CORE](../../../main_project/scripts/session/session_lifecycle.gd#L929) defaults it to empty. If reached, [player validation](../../../main_project/scripts/move/world_interaction.gd#L111) predicts `stale_session` before eligibility. Bind the controlled player as in ordinary entry. Assert `unsupported_use`, readable dismissal and unchanged custody. Keep invalid binding separate. Update both pins if renaming. The [new check](../../../main_project/tests/physical_spellbook_cases.gd#L135) accepts any nonempty feedback.

### 3. Replacement views have weaker guarantees than stock

**Reviewer observation.** Stock `activate` rejected the old row immediately after Back with `stale_ui`. Direct `shell.use_inventory_item` accepted it after repaint. Item and layer were still valid. The shell cannot distinguish a delayed callback from fresh intent. Replacement views must suppress stale callbacks themselves. Test this boundary before adding mutating actions, keeping explicit retry separate.

**Source inspection.** [Validation](../../../main_project/scripts/ui/spellbook_views.gd#L26) checks methods and targets. The [shell](../../../main_project/scripts/session/session_shell.gd#L95) offers recovery for factory failure but passes through `open()` failures. A valid older view that rejects Inventory as origin could leave no built-in choice. Fallback still reads the resolved UI profile and its prompt omits the failing mod. For these inherited [UI-003](../../design/systems/UI/UI-003.md#L27) gaps, test a clean open failure with a visible profile edit. Verify provider identification and safe stock retry without the edit. Preserve owner refusals.

[Stale retry](../../../main_project/scripts/session/session_shell.gd#L113) also sets a global message. [Inventory hides it](../../../main_project/scripts/session/session_shell.gd#L1410), local feedback is [optional](../../../main_project/scripts/ui/inventory_views.gd#L40), and stock [dismissal](../../../main_project/scripts/ui/inventory_view.gd#L492) clears only local text. A replacement can miss the refusal and Pause may redisplay it. Test one visible dismissal through Pause.

## Cost and design assessment

**Reviewer measurement.** One isolated Windows headless run at `51d8820`, matching Godot `4.7.2.stable.official.ed1daf0bf` hash, `--max-fps 60`, ordinary Explore Privateer's Hold, DATA opening, fixed zero seed. I parse-checked a disposable [fixture](../../../main_project/tests/physical_spellbook_cases.gd#L36) subclass, then used stock control signals and a simulation hold. **23 of 25 checks passed. Child count and Back failed as detailed above.** The known certificate-store diagnostic appeared. No rendered rerun.

| State on the same build | Work observed and useful result |
| --- | --- |
| Inventory idle, 16 carried records | No generation change in three process frames. |
| First stock button activation, F from gameplay, fresh repeat using the button | Each advanced the selector generation once and produced 38 learned rows and 38 quote slots. No extra Inventory generation after synchronous submission while covered. |
| Selector left visible for 40 process frames | Two poll resets, same list instance, zero additional selector or Inventory generations. Item and gameplay snapshots held. |
| First Back | One Inventory generation after the synchronous invalidation. The old row was rejected. |

Generation changes track full view rebuilds in these intervals. They cannot measure in-place row updates, quote success or latency. No cold-cache, FPS or growth claim. This report preserves the failure and compact observations from `main_project/tests/.runs/ph27-point7-51d8820-2143`. No separate probe workspace retained.

**Source attribution.** Let N be carried records, T allowed templates and L learned entries.

- **Added per Use or retry.** Actor/requester, session, layer, busy/save gates, detached typed item, revision, context, container and [membership](../../../main_project/scripts/item/collections.gd#L85), one construction lookup and [exact MAGIC policy](../../../main_project/scripts/magic/spellbook.gd#L45). Copies depend on record and binding size. Template membership costs up to O(T). No new catalog scan or idle loop. Refusal adds an early scroll capture. Refresh requests coalesce.
- **Existing selector.** [Browse and access](../../../main_project/scripts/magic/spellbook.gd#L100) already read policy twice. Use adds one read. Enabled access scans [carried definitions](../../../main_project/scripts/item/construction_owner.gd#L21) to first match, worst O(N × T), stock T = 1. [Visible polling](../../../main_project/scripts/ui/spellbook_view.gd#L465) checks live access and cost roughly every 0.25 s outside a modal. Hidden and closed views skip it.
- **Scaling risks.** Browse reads L summaries. [Row rebuild](../../../main_project/scripts/ui/spellbook_view.gd#L237) copies and quotes entries. Initial capture, [two validations](../../../main_project/scripts/magic/spellbook.gd#L124) and [casting validation](../../../main_project/scripts/magic/casting.gd#L152) imply four captures per successful stock row, potentially 152 for 38 rows (source estimate). Back reuses [pane projection](../../../main_project/scripts/ui/inventory_classic.gd#L271), [deep copy and sort](../../../main_project/scripts/item/collections.gd#L159) before filtering, [currency lookup per entry](../../../main_project/scripts/ui/inventory_view.gd#L455), capacity, icons and controls. Count these first if large lists hitch. Preserve validation across callbacks. No evidence justifies caching yet.

**Keep the small design.** [DATA](../../../main_project/scripts/data/item_construction.gd#L49) defaults existing spellbook profiles to `open-spellbook` and accepts `none` through normal mod publication. ITEM rejects special records, unsupported actions and remote use. Another eligible copy cannot qualify the selected template. Disabling MAGIC's requirement preserves ITEM checks. This fits [ITEM-015](../../design/systems/ITEM/ITEM-015.md) for one action. Separate eligibility from `ordinary_encounter_record` before another family requires resources excluded by that combat predicate. Add choices and pending state when an action needs them.

[Ready](../../../main_project/scripts/ui/spellbook_view.gd#L354) closes the exact Inventory origin and underlying Sheet, quarantines input and uses existing casting admission. Opening grants nothing. The shared selector's empty state reasonably differs from DFU's no-spells message. Origin clears on close or retirement. Recovery holds the source only through retry, Cancel or [retirement](../../../main_project/scripts/session/window_stack.gd#L139). Existing ITEM and MAGIC snapshots suffice for SAVE.

## What Sol actually verified

**Prior evidence.** I checked the four [ledger roots](PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md#focused-verification), five result sets and populated 1152 × 648 capture. All **186** assertions matched. Each manifest identifies `26f4852` plus working changes. All agree on 662 file hashes and nine classic inputs. I matched 21 relevant files against delivery, including changed scripts, fixture, launcher, data and dependencies, and verified four archive hashes.

| `verify_magic_selection.ps1` stage | Evidence and limits |
| --- | --- |
| `item-use` | 58 headless, 59 rendered. Stock signals and rendered pointer picking, same-item focus, simulation/HUD/input holds, keyboard, injected pad, ranged Ready, F, direct Sheet, ground refusal and access loss. Fire Dart was highlighted programmatically. |
| `item-use-mod` | 34 headless. Loose extra profiles with the same template, disabled action and disabled MAGIC requirement. Package-selected [tagged stock view](../../../main_project/tests/magic_selection_cases.gd#L35), forced factory failure, Cancel, successful retry, then actual WORLD movement of the selected spare defeats retry while another book works. |
| `item-use-native` | 16 writer + 19 automatic fresh-process reader, headless. Save after both windows closed, same identity, quantity and 38 learned entries, no ready or menu replay, successful reopen. |

These courses exposed fixture settling and shutdown issues. No matching `performance-v1` pair was supplied for offline comparison. Shipped DATA counts, cache generators and projection declarations were unchanged. The stock launch trigger did not apply.

**Limits.** Test retirement with an active selector or recovery and a late callback. [Title cleanup](../../../main_project/tests/physical_spellbook_cases.gd#L70) follows closed windows. Inactivity alone cannot prove cleared state. Nested Sheet → Inventory → Ready, distinct templates under enabled policy, physical controller and in-person play remain unverified here. Parent and milestone acceptance remain open. Comprehensive verification and Windows debug/release export qualification are **deferred, awaiting explicit user instruction and authorization**.

## Decision after four trials

| Trial and original assessment | What carried forward |
| --- | --- |
| [PH-19 scenery audio](PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md) · Targeted, partly followed | Useful listener checks missed cancellation losing the index and stale launch totals. The follow-up reproduced 45 → 0 → 0 occupied cells. |
| [PH-18 lighting](PH-18-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md) · Architectural, partly followed | Trace and pool evidence missed inherited fixture signatures, stock counts and GPU/growth questions. [Follow-up](PH-18-WORKFLOW-FOLLOWUP-2026-12-13.md) strengthened the checks. |
| [PH-19 music](PH-19-DUNGEON-MUSIC-PERFORMANCE-WORKFLOW-REVIEW-2026-12-13.md) · Architectural, partly followed | First-use work improved while a passing inventory missed disabled caches and a stale projection case. [Follow-up](PH-19-DUNGEON-MUSIC-WORKFLOW-FOLLOWUP-2026-12-13.md) tightened guards. |
| PH-27 · Targeted, partly followed | The two adjacent Inventory checks went stale despite unchanged method signatures and stock counts. Duplicate coverage missed the transition itself. |

The recurring gap is checking who else relies on a changed contract. Passing endpoints can also miss interrupted transitions. Later repairs are separate evidence. Four different assignments cannot establish a model-wide rate or causation.

1. **Keep AGENTS.md, the guide, profiling tools and other skills.** Propose one addition beside the [signature check](../../../.agents/skills/implement-increment/SKILL.md#L52) in `.agents/skills/implement-increment/SKILL.md`. “When a public result, reason or handoff changes, search callers and maintained fixtures for the old outcome. Exercise the smallest affected case.” Existing guidance already allows simple work counts.
2. **End dedicated trials for now.** The recurring gap is specific enough to act on. Reconsider if ordinary reviews keep finding it after correction.
3. **Proceed with ordinary development and periodic independent reviews.** Sample shared contract changes, the first mutating item action and the next scheduling change. Check one interrupted transition and one comparable cost with its useful outcome. Keep architectural growth checks where applicable.

**Trial record** — PH-27 physical spellbook · Targeted · workflow through `26f4852` · `51d8820` diff, delivery reports and reviewer headless probe · no extra coaching · partly followed · synchronous duplicate strands a window · guard the handoff, repair Inventory coverage and resume periodic review.
