# Ordinary activity simplification — increment 1

Started **2026-12-02 18:24:48 EST (UTC−05:00)** at HEAD
`05bea9c19545a148fcc2d63efa536a44710e9fd0`, clean worktree. The user authorized
one focused ordinary-activity simplification, explicitly declined old-save
compatibility and preservation of sustained-player tests, rejected checkpoint/hash
machinery/permanent action history, and deferred combat to a separate increment.
Targeted verification only; no comprehensive checkpoint, corpus sweep or export.

Implementation uses the `implement-increment` workflow. See the
[current-state contract](../ORDINARY_ACTIVITY_STATE_CONTRACT.md). Changes are
uncommitted; user acceptance and broader parent/milestone gates remain open.

## Implemented scope

Replaced the old receipt/checkpoint record with a fixed current-state payload.
Removed `ground_activity_checkpoint.gd`, its hash index and per-activity hashing,
history replay validation, roll/event/receipt collections, accumulated completed
ordinary recovery episodes and old-scope MOVE diagnostic collections. A current
request/result remains only until acknowledgement, with performed proof release,
retry and scoped retirement. Current fractional costs, practice cadence, active
swimming roll, clock ownership, jump cursors and unresolved exhaustion work remain.

CHAR native format intentionally advances to `char-native-v2`, and MOVE to
`movement-native-v2`; old saves
are unsupported, with no migration. Production consumers are updated. The old
retention test/selection is removed; new focused checks target the new contract.
Removed MOVE's duplicated completed jump-cost result from runtime and native
save, and from its single current physical snapshot (`move-air-checkpoint-v2`).
That physical snapshot still checks actor revision/physical serial/pose/air state;
it is not an activity history/checkpoint system. Generic actor reconstruction
explicitly rejects unresolved runtime activity rather than losing its live work.
Combat ledger lifecycle/math remains unchanged. Its old dependency on the deleted
activity receipt index is removed, and shared vital validation permits gaps left
by finished ordinary depletion transitions without dropping combat records.

## Targeted development evidence

Godot 4.7.2 stable; complete production adapter publication and read-only pinned
classic inputs. Every selected runner root records source/engine/native/configuration
hashes and HEAD, isolated storage and exact input identity. Paths below are under
`main_project/tests/.runs/` with prefix `m2-persistence-`.

| Scope | Actual result and source |
| --- | --- |
| Changed-script parse checks | CHAR activity/actor, MOVE coordinator and local TIME bridge passed; an initial duplicate local variable was fixed before runtime qualification |
| Initial real entry | `headless-4ed4e9466a274d4ca30e894680734603`: 20 PASS |
| First new owner/play/save selection | `headless-ce2f2278909e47878c49bb6847fef053`: 78 assertions, two failed save/publication checks. New owner math/lifetime tests passed; actual CHAR save headers still demanded legacy receipt tables. Updated that header consumer, with no migration |
| New headless writer/cold reader | `headless-8cd3039d60e143c88bed8bf50c7c1366`: **100 writer /53 reader PASS**, before the later acknowledgement-retirement checks and post-swimming scope guard |

The owner-only selection uses controlled MOVE/TIME/traits/recovery facts with real
CORE/CHAR/RULE/RNG. It compares 5,000 short requests against one equivalent interval,
checks exact fatigue/practice/remainders, pending retry/rejection/release, independent
holds, event cursors, active swimming cadence, and repeated interrupted/completed
ordinary exhaustion. It is a short owner-boundary check, not the former sustained
physical-player course. Initial observations: 12 activity fields /371 JSON bytes
after 5,000 settlements; approximately 5.305 s for the owner-test loop including
test request/projection construction. No performance budget or before/after speed
claim is inferred from that measurement.

The production portion uses stock Start M2 Encounter, real movement/jump/fists,
actual opponents/settlement and stock Save. The separate cold reader compares all
actual saved owners, resumes movement/attacks, checks the first standing jump,
and saves/loads again. It creates fresh generations, not edited successful payloads.
Final checks, reviewed render, cleanup and end time follow below.

## Final targeted evidence

| Scope | Actual result and exact run suffix |
| --- | --- |
| Earlier rendered writer/cold reader | `rendered-61e66e59659d4f61bef4fd08b4079b55`: **108 /58 PASS**, before final MOVE format/removal and unresolved reconstruction checks |
| Intermediate headless checks | `headless-a0de4492925f472b97b7185918d2cb6b`: **106 /53 PASS**; `headless-404ba0d3b49140f5ac6df2809d33376a`: **109 /53 PASS**; `headless-cbb573ab9f80485d990111a3a2ca46f0`: **113 /53 PASS**; these are evidence for their recorded source versions |
| Final headless selection | `headless-d2982154482a4a9b98b7b0923ef2b0ab`: **119 writer /53 cold reader PASS**, including exact current physical reconstruction and stale-revision rejection without activity replay |
| Final rendered selection | `rendered-ba9e0ba9a84a45f9be24e890fd8cc841`: **121 writer /58 cold reader PASS** on the final source, including actual save, independent process restore, resumed movement/attack/jump and repeated load/input reset |

Final commands are `verify_m2_persistence.ps1 -Mode headless -Activity` and the
separate `-Mode rendered -Activity`. No broad regression, compatibility matrix,
export or comprehensive checkpoint was run. The 5,000-request owner test is a
controlled boundary test; the real M2 portion establishes actual entry/play/save
and separate-process load, not long-duration physical-device play.

The headless owner observation is **12 fields /371 JSON bytes after 5,000
settlements**, with **440 fatigue drain /100 running practice**, equal to the
combined interval. This is fixed field structure; integer encodings can gain digits
as current counters advance. No completed action collection is retained. The final
headless loop observed **5.232 s**, including test construction/projections;
there is no claimed speedup or established performance budget.

Reviewed final rendered captures `activity-current-save.png` (stock Save committed,
fresh generation 2) and `p3-cold-continued.png` (restored dungeon, HUD and fist),
in the final rendered root. No new presentation defect was observed in those views.

Human review: start a fresh M2 encounter, walk/run/jump and pause/save/load;
check ordinary fatigue/practice and the first jump after load. Simulated input
checks are not physical keyboard/mouse qualification. Combat history simplification
remains the next increment, subject to user review of this first pass.

## Explicit limits and deferred work

- No old P2/P3 save compatibility, migration or legacy-generation checks.
- Old courses asserting receipt-history behavior are not preserved/current; redo
  them when their future task needs them. Their historical reports remain intact.
- Combat/physical-impact/lethal-effect and unrelated owner histories are not
  simplified in this increment. No whole-game constant-size save claim.
- Human ordinary-play review, the next combat increment, P3/M2 acceptance and
  comprehensive/export gates remain open. Comprehensive checks/exports require
  separate explicit user instruction and authorization.

## Cleanup and delivery

Compacted nine exact inactive owned runner roots, preserving verified generation
inputs in recovery archives, all reports/source identities/logs and reviewed
captures. Removed 103 disposable payload files /4,398,849 logical bytes; independent
verification checked 209 retained evidence/archive entries. No full copied builds
or exports were created/retained. Details:
`main_project/tests/.runs/activity-simplification-audit/cleanup-summary.json` and
`final-verification.json`. Unlisted roots, player storage and external inputs
remain protected; allocated savings are unmeasured. Small development edit scripts
remain in `.runs/activity-simplification-dev/`; they contain no copied game builds.

**Delivered for user review; targeted headless/rendered verification passed.**
The next combat increment may use this ordinary current-state boundary, after
the user reviews the first pass. Changes remain uncommitted. Parent/milestone
acceptance and the deferred gates above remain open.

Completed **2026-12-02 19:22:25 EST (UTC−05:00)**, about **58 minutes** elapsed.
