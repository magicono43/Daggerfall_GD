# IMP-022 — text support repair and focused Windows qualification

Status: **repair implemented; focused editor checks and both Windows export
configurations passed; user review open**.
The user requested repair of the focused mod review's
P2 finding, followed by focused IMP-022 verifications and builds. The user
explicitly clarified: **“Yes—Windows debug and release builds.”** This authorizes
the named Windows export scope in this session; it is not standing permission
for unrelated comprehensive/project verification or later checkpoints.

Started **2026-12-01 07:45:25 EST (UTC−05:00)**. Estimate after inspection:
60–120 minutes including repair, focused checks, the two configurations and
artifact cleanup. Existing review documents were uncommitted on entry and are
preserved. No agent/chat, commit, push, branch or remote change was requested.

## Repair scope

The [review](IMP-022-MOD-SUPPORT-REVIEW-2026-12-01.md) identified incomplete text
resolution in details, feedback and native confirmation/disclosure controls.
`scripts/save/presentation.gd` now supplies literal save templates through the
existing catalog/token grammar, including typed string references. Inserted
names/IDs remain literal text, never recursively parsed markup. Unsupported
controls, missing references and unusable entries retain complete independent
English recovery labels. DATA still validates and publishes content; SAVE and
CORE retain operation authority.

Picker details, unknown labels, group captions, ordinary outcomes and native
confirmation/disclosure use the existing `save-slots` catalog. Capture and
publication share its metadata formatting. Publication's existing action/phase
catalog remains intact. Picker and publication retain raw owner diagnostics in
tooltips rather than interpreting English reasons to determine an outcome.

Discovery adds detached, transient `unknown_fields`/`unknown_label` facts so UI
can translate missing data without confusing a genuine player label such as
“Unknown character” with an English fallback. Persistent catalog, bundle and
owner schemas, allocation, commitment and restore semantics are unchanged.

## Verification scope and ledger

The maintained new `save-text-v1` fixture exercises real startup DATA publication,
package/loose/locale selection, stock detail/control handlers, ordinary feedback,
safe discard cancellation and independent recovery disclosure. Successful native
preflight and CHAR/MOVE/WORLD/rules/package capture participants remain controlled;
CORE/TIME/ITEM/DATA/Windows storage are real. This is not native hydration.

Focused checks passed for independent headless/rendered save text, slots,
publication and capture/format, plus the directly affected CORE session course.
`protocol-component-reuse.json` confirms that **discovery is the sole changed
catalog function** against the accepted committed source. Durable staging,
commitment, management, recovery and cleanup functions remain unchanged, as do
capture coordination, generation encoding/decoding and the native adapter.
Their recorded process-interruption component evidence is reused rather than
repeating an unrelated fault matrix for a display-projection change.

`verify_startup_export.ps1 -SaveCheckpoint` builds one Windows artifact per
configuration, then invokes the four named IMP-022 courses independently in
headless and rendered modes from the exported EXE/PCK. Engine, exact assertion
inventories, process exit, executable identity, immutable EXE/PCK and classic
input hashes are checked. This is eight IMP-022 courses per configuration, not a
project-wide regression matrix. No other export configuration is authorized.

| Check | Evidence/result | Remaining obligation |
| --- | --- | --- |
| Save text regression | **32 headless /34 rendered passed**; roots listed below | Rendered capture precedes only the later absent-registry fallback; final exports qualify current full composition |
| Save slots | **239 headless /242 rendered passed** | Current frozen source |
| Save publication | **132 headless /147 rendered passed** | Current frozen source |
| Save capture/format | **109 headless /120 rendered passed** | Current frozen source; inherited capture controls configured with actual DATA |
| CORE session | **263 passed**, `verification-headless-24964856518f4454b0a22c8c48ba5568` | Absent DATA registry fallback and its existing recovery/quit controls freshly exercised |
| Windows debug IMP-022 | **Eight courses /1,055 assertions passed**, `export-2c5f6c19515440e383f8925df9c62ca9` | Exact EXE/PCK identity and 134 before/after classic hashes passed |
| Windows release IMP-022 | **Eight courses /1,055 assertions passed**, `export-9df7d16c26564424a220d646820142fb` | Exact EXE/PCK identity and 134 before/after classic hashes passed |
| Other comprehensive/project/platform scope | Not requested; not run | Deferred awaiting explicit scope authorization |

Reports are beneath `main_project/tests/.runs/`. The compact task audit is
`imp022-text-repair/`: `focused-jobs.json`, `focused-results.json`,
`source-freeze.json` (16 runtime/content/test/tool inputs), `build-inputs.json`
(engine/templates/native/preset pins), `protocol-component-reuse.json` and
`unchanged-protocol-inputs.json`. No source-freeze mismatch has been observed.

Final focused roots:

- Text headless: `save-slots-headless-e09d59dd2eda4700abce3ab632cf291f`.
- Text rendered: `save-slots-rendered-59f223cabbbf4cb6a0c214397c5a1703`.
  Its main code differs only in the subsequently repaired optional-registry
  access in the generic session shell. With actual DATA present, the returned
  registry/locale and rendered controls are unchanged. CORE's fresh 263 assertions
  cover that fallback; both exported text courses independently rendered the final
  source. The direct render is not represented as an exact final whole-source run.
- Slots: `save-slots-headless-f5b35a0040ac43789c5e3bb5d1e65a2c` and
  `save-slots-rendered-447c03a9f1a54948a17392c3007faaa2`.
- Publication: `verification-headless-1777cefcff644e44af7d3779687505e1` and
  `verification-rendered-10938a97b89b43a9a76ec76b0bd61380`.
- Capture/format: `verification-headless-2079a1743cad45aca9cc0f91cdc81c22` and
  `verification-rendered-b68d4bbdc1114eb49ee3428c45835fca`.

Each Windows configuration passed its own **eight exact courses /1,055
assertions**: headless/rendered capture (109/120), publication (132/147), slots
(239/242) and text (32/34). The sixteen exported courses total 2,110 assertions,
separate from editor and historical evidence. `final-receipts.json` verifies each
fixture, retained result hash, actual exported executable with `editor=false`,
current bundled source hashes, 134 classic hashes and the exact appropriate
debug/release template. Both EXE/PCK pairs stayed unchanged across their courses.
`debug-freshness.json` retains the earlier debug-specific comparison.

The exported debug picker and release translated confirmation captures were also
visually inspected. The release confirmation keeps the translated cancellation
control focused; invalid translated discard copy recovers its complete English
label. Sparse translation leaves other keys in base English intentionally.

Reproduction (PowerShell 7, repository root):

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite save-text -Fixture save-text-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 180
& ./main_project/tools/verify_rendered.ps1 -Suite save-text -Fixture save-text-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 180
# Repeat these two entry points with save-slots, save-publication or save-generation
# and the matching <suite>-v1 fixture for the delivered seam checks.
& ./main_project/tools/verify_headless.ps1 -Suite session -Fixture m1-v1 -TimeoutSeconds 240
& ./main_project/tools/verify_startup_export.ps1 -Configuration debug -SaveCheckpoint -ClassicSource C:/Games/Daggerfall/arena2
& ./main_project/tools/verify_startup_export.ps1 -Configuration release -SaveCheckpoint -ClassicSource C:/Games/Daggerfall/arena2
```

The retained `run_focused.ps1`, `focused-jobs.json`, `run_exports.ps1` and
`export-jobs.json` provide the exact current-session command ledger. The named
export authorization is consumed by this session's scope, not permission to
automatically repeat exports at a future checkpoint. No native library, toolchain,
asset, language runtime or durable encoding change was introduced. Passing runs
retain the existing Windows certificate-store environment diagnostic; strict
script/resource/lifetime checks passed.

The stock slot and publication captures, and the translated native confirmation
capture, were visually inspected. They retain readable captured labels/clocks,
exact identities, safe cancellation and truthful preview placeholders. Automated
presses are simulated, not physical keyboard/controller review or user acceptance.

With 256 ×548,667-byte archives, the final slot checks observed discovery at
**1,462,019 /1,446,209 µs** and 1,000 indexed queries at **12,237 /12,564 µs**
(headless/rendered). Ordinary full composition was present and no competing
demanding job ran during those samples. These are observations, not invented
budgets or broad performance qualification.

Development failures are retained, not counted as passing: early text fixtures
requested a TIME snapshot outside its required settled pause, temporarily typed
the pause token incorrectly, and compared a multiline details label as if its
identity suffix were a separate node. A later fixture held controlled preflight
across a new-session restart. These were corrected without changing owner rules.
The adjacent CORE suite also caught new text resolution assuming DATA existed on
a controlled pre-publication provider; optional registry access now uses the
independent fallback, and the unchanged caller assertions pass. Exact failed roots
are in the owned cleanup ledger. No assertion was weakened: the identity check
still requires the exact saved generation/slot/character within the actual label.

## Readiness and final receipts

Real MOD runtime registration, native owner reconstruction/linking, matching
world-only preview production, IMP-023, parent user acceptance and M2 retain their
existing gates. Historical increment approvals remain unchanged. No remaining
failure is known in the requested repair and named verification/build scope.
This does not accept parent IMP-022 or M2 on the user's behalf.

The 16 frozen product/content/test/tool inputs are unchanged after qualification
and cleanup, with a hash-verified `delivered-source.zip`. Both configurations'
EXEs exactly match their corresponding pinned 4.7.2 templates; their PCK hashes,
complete input/fixture inventories and reports remain in `final-receipts.json`.
All sixteen exported child results still match their recorded hashes after
compaction. Classic input comparisons remain exact. HEAD remains
`bbe5e13f6a39686ebb8b51b66c517b9025cd2570`; no commit/push/branch operation occurred.

Runtime changes are the shared save presentation helper, slot/capture/publication
views, picker feedback, transient catalog display-loss projection and session
copy/fallback. Tests add `save_text_cases.gd` and its exact inventory, configure the
capture view through DATA, and add maintained text routing. Tools add `-Focus text`
and `-SaveCheckpoint` plus `save_export_checkpoint.ps1`. The task, affected SAVE
contracts, review follow-up and this ledger record the same delivered scope and
open readiness limits. All changes remain uncommitted for GitHub Desktop review.

Cleanup followed the repository policy after all owned launchers returned and a
non-elevated engine/decoder inventory was empty. Verified source/input archives
preserve all exact unique inputs, reports, failure evidence and reviewed captures.
`development-source-preservation.json` verifies the four recovered executed
development fixture versions against their original report hashes; these remain
at the failed runs' paths and are not counted as successful qualification.

Compacted **17 exact owned roots**: **18,055 files /2,437,378,740 logical bytes**,
plus **66 files /1,289,212 bytes** already compacted by five successful direct
launchers (overlapping roots, disjoint deletions). Exact receipts are
`cleanup-summary.json`, `cleanup-totals.json` and each root's
`imp022-repair-compaction.json`. Template junctions were unlinked without touching
installed targets. **Zero full copied projects/exports remain**; the qualified
EXE/PCKs were temporary qualification outputs and were removed after their hashes
and evidence were preserved. Rebuild with the documented commands for a later
explicit review need. Allocated storage/free-space savings are unmeasured.

Final metadata-only retention at **2026-12-01 08:50:30 EST** measured
**19,292,061,610 logical bytes /156,535 files**, with zero reparse entries traversed.
`retention-final.json` identifies the eight largest consumers, including the
loose-file bucket at the `.runs` root. Those unrelated historical consumers remain
protected. The inventory read directory-entry metadata only; no historical content
audit or unrelated deletion occurred. Allocated storage remains unmeasured.

All requested repair, focused checks and named Windows qualifications are
delivered. Git whitespace checks passed. No active user mod/save,
classic/reference/base input, installed tool or required evidence was removed.

Completed **2026-12-01 08:51:36 EST (UTC−05:00)**; elapsed **1 h 6 m 11 s**. Within the initial 60–120 minute estimate. All changes remain uncommitted; user review and the named open native/parent/milestone gates remain outstanding.
