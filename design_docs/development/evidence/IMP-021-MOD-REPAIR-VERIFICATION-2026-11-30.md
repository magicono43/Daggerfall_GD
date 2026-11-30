# IMP-021 — Mod-review repairs and authorized verification

**Both findings repaired and verified. All 986 assertions pass across the three
repair regressions and seven combined IMP-021 courses.** User acceptance of the
repairs, parent IMP-021 and M2 remains separate.

The user requested: “Can you fix those issues, and after you are done do a
verification pass of IMP-021, please?” This authorizes both repairs and the
combined IMP-021 verification recorded here. Windows debug/release exports were
not included in the declared scope and remain awaiting explicit authorization.

Started **15:15:29 EST (UTC−05:00), 2026-11-30**; estimate 20–40 minutes.
The working tree already contained the preceding review documents and fixtures;
they were preserved. HEAD remains `b1b58fd09df1380be54097e96dc0b72a2bb9d2ea`.

## Repairs

**F1 — NPC mapping safety:** `data/interactions.gd` now rejects Grab-inspect for
the built-in `npc-visible` policy. These targets remain descriptive Info only.
MOVE also independently excludes NPC targets from built-in container dispatch
and rejects them at `_open`, before reading container bindings. This adds no NPC
looting, dialogue or pickpocket capability. The regression fixture verifies failed
real package publication without an active definition ticket, repaired safe
publication, a real NPC ray, blocked activation and an error-free opener refusal.

**F2 — World transfer feedback:** stock inventory asks MOVE for a presentation-only
projection using the original world lease, requester and locked interaction policy.
Complete moves use `taken`; smaller explicit/fitting quantities use `partial` with
actual moved quantity and original remainder; carrying rejection uses `full`, stale
access uses `stale`, and unsupported failures use `unavailable`. The same published
fields already used by arrow pickup now reach mixed-loot stock handlers. The classic skin displays successful feedback in its existing details area; deferred focus preserves it, a fresh pointer hover restores item details, and mode/close/rebind clears it. No blocking success popup or new layout is added. Committed
required handoff failures retain their explicit recovery message. This projection
does not reacquire access, execute owner callbacks, draw RNG or change ITEM outcomes.

The [retrieval contract](../WORLD_RETRIEVAL_CONTRACT.md) records field semantics.
No baseline data, schema fields, dependency, toolchain, possession store, legal
authorization, capacity arithmetic, custody receipt or native SAVE gate changed.

## Verification scope and evidence

The authorized pass covers all three delivered IMP-021 domains: independent
headless and rendered assigned-loot, corpse-preparation and world-retrieval
courses, plus retrieval's rendered human-route smoke. The two mod-review repair
courses and independent rendered custom-override course add direct regression
coverage. Demanding jobs run sequentially; lightweight documentation/source work
continues independently. No unrelated feature matrix, stress sweep or export runs.

Godot **4.7.2 stable official / ed1daf0bf001b61586d9930840f2f1394092c079**;
complete current ordinary adapter composition/current enemy catalog; external
classic `C:/Games/Daggerfall/arena2` remains read-only. Each course uses isolated
GUID storage, controlled seed/clock and simulated input or stock handlers. Rendered
smoke is not physical mouse/controller qualification or user acceptance.

Exact source/fixture/report hashes, selected roots, expected/actual failures,
engine diagnostics and cleanup receipts are indexed by the
[companion audit](IMP-021-MOD-REPAIR-VERIFICATION-2026-11-30.audit.json).
No earlier failed review course is relabelled as passing. A launcher-development
attempt placed its strict result check before starting the engine; it was corrected
before any game process was started. Its isolated fixture is retained separately.

The unchanged maintained courses check retained loot and additive publication,
malformed content/recovery, exact outcomes, no-reroll reconstruction, actual NPC
custody/death and equipment cleanup, required phase retry, real/controlled support,
art/fallback/preferences, input cancellation/modes/obstructions/incarnations,
stock take/deposit/quantity/capacity fences, private/shop/quest gates, retained
follow-up, safe-save refusal, focus/scroll/HUD and the human input route. Controlled
QUEST/LAW/MAGIC/ECON participants qualify their interfaces only. Measured startup
and narrow-query costs remain diagnostics rather than invented performance budgets.

The custom-override course verifies real package/loose publication and precedence,
changed loot through real death/corpse/stock inventory, complete and partial take
feedback, actual source quantity conservation, full/stale presentation projections,
mandatory follow-up wording and arrow-only feedback. The rendered course checks
the actual classic text node, focus retention and pointer-hover restoration, then
captures the current viewport. Its final **56/56** result is
`imp021-mod-review-fe0f38e2cfa141d3bc6e363b8c03d094`; the capture was visually
reviewed and shows `Review partial 2/98` with carried 2 / remote 98 arrows.
The final independent headless course is **50/50**,
`imp021-mod-review-b6e80384b75447d69c69e3e64bf82b13`.

Earlier 50/25/53-check repair runs passed before the additional classic-text
consumer inspection; they are development evidence rather than the final frozen
implementation's qualification. Their reports and inputs remain separate.

| Final course | Result |
| --- | --- |
| Custom mod repair, headless | **50/50** |
| NPC invalid-publication/runtime regression | **25/25**, `imp021-mod-review-195310fd26044c85b7807278b5074f7a` |
| Custom mod repair, rendered | **56/56** |
| Assigned loot, independent headless / rendered | **90/90 / 101/101** |
| Corpse preparation, independent headless / rendered | **108/108 / 121/121**; both fresh-process preference probes pass |
| Retrieval, independent headless / rendered | **134/134 / 149/149** |
| Retrieval rendered human-route smoke | **152/152** |
| Source/log checks | All ten selected run input identities match current non-collector inputs; no script/resource/shutdown errors. The known certificate-store environment diagnostic remains separate. |

The three retrieval courses measured complete-current-composition publication at
**18.469 / 18.811 / 18.588 seconds**, and 1,000 native target queries at
**71.712 / 73.666 / 74.028 ms** (headless/rendered/smoke). Runs used one demanding
job at a time. These are focused cost observations, not new performance budgets
or population/stress readiness. No whole-catalog copy was added to point feedback.

Visually reviewed four fresh captures: the custom policy text, assigned-loot Ready,
corpse markers/art/fallback, and stock retrieval at 960×600. Other focus, scrolling,
prompt and quantity outcomes are identified by the maintained assertion inventories.

## Cleanup and review disposition

Compacted **13 exact inactive owned roots**, including six repair/development roots
and seven successful maintained-course roots: **384 disposable files / 4,690,439
logical bytes removed**. Typed inputs, logs, reports, hashes and captures remain;
all input archives passed independent entry/hash verification before deletion.
No copied project/export was created or retained. The engine-free launcher failure
retains its small fixture and explicit failure record; it is not counted as a test.
The prior review's eight roots and original-result archive were preserved.

Only these understood outputs were cleaned, after owned sessions returned and
non-elevated inactivity checks. Unrelated/unique/external/reference inputs remain
protected. The recent documented >8-GiB retention review and its largest older
consumers remain carried forward; no new global content audit or allocated-space
claim was made. Full cleanup receipts are in the companion audit.

Product changes are confined to four GDScript files: interaction validation,
MOVE dispatch/feedback, the stock inventory owner-facing view, and classic skin
presentation. Review regression fixtures and the evidence indexer are maintained
under `main_project/tests/reviews/imp021_mod_support/`. Task/backlog/readiness,
retrieval contract and historical review cross-reference are synchronized.

## Remaining gates

Real QUEST original/late intake/death/acquisition (IMP-029), LAW incidents and
inspection/property (IMP-043), ECON trade/stock, MAGIC/curses/protected removal,
projectile recovery, unsupported placement/streaming/rebase/world population,
drops/wagon/exit/dialogue/pickpocket/reset/disposal retain their enabling gates.
IMP-023 native NPC/equipment/corpse/interaction/multi-owner reconstruction remains
unavailable; explicit safe-save rejection is preserved. Physical devices, user
acceptance of the repairs, parent IMP-021 and M2 remain open.

The current user instruction authorizes this combined feature verification pass;
it is not standing authorization for later checkpoints or Windows exports.
Changes remain uncommitted for GitHub Desktop.

## Repeatable checks and human review

The review-specific regressions are independently callable:

```powershell
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1' -Headless -Check
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1' -Headless -NpcProbe -Check
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/reviews/imp021_mod_support/run.ps1' -Check
```

The combined pass used `review_loot_assignment.ps1`,
`review_corpse_preparation.ps1` and `review_world_retrieval.ps1` under
`main_project/tools/`, each with `-Headless -Check` and separate `-Check`, followed
by retrieval's `-SmokeTest`. These commands describe this authorized checkpoint;
they do not authorize a future checkpoint automatically.

For hands-on stock review, run
`C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_world_retrieval.ps1`
without switches. Right mouse defeats the enemy; left release over remains opens
stock inventory; Remove takes/stores; right click opens Exact/All/Fit. Successful
world transfers show the policy text in the existing details area; moving the
pointer to another item restores its disclosed description. Info stays descriptive,
HUD hide remains respected, and required handoff failure retains its recovery
notice. The custom rendered regression instead closes automatically and saves the
reviewed `Review partial 2/98` capture. Neither route is physical-device acceptance.


Completed **15:35:36 EST (UTC−05:00)**, elapsed **20 minutes 7 seconds**. Final link, retained-evidence, exact 10-run/986-assertion ledger, zero source-drift, disposable-storage and Git diff checks passed. The input-change count is zero; an intermediate PowerShell display counted an empty nested array rather than changed files. No test result or source identity was affected. Changes remain uncommitted.
