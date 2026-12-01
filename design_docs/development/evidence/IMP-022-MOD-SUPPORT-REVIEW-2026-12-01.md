# IMP-022 — focused mod support review

**Subsequent repair assignment, 2026-12-01:** The user now authorizes fixing this
finding and focused IMP-022 verification, and explicitly confirms both Windows
debug and release builds. See [repair and qualification](IMP-022-MOD-SUPPORT-REPAIR-2026-12-01.md).
The review-time findings and authorization statements below remain historical;
the follow-up does not retroactively turn this review into implementation or
accept parent/milestone readiness.

**Repair follow-up completed:** The linked repair ledger records the resolved P2
finding, focused checks and passed Windows debug/release exported qualification.
The review-time findings below remain the original evidence, not current open
repair claims. User review, native integration and parent/milestone gates retain
their recorded limits.

## Findings

**One P2 defect: ordinary native save presentation only partly reaches the text
catalog.** Exposed buttons resolve package/loose/locale text correctly, but several
ordinary save messages have no catalog lookup. A translation or wording mod cannot
replace these messages through the promised data interface.

- `main_project/scripts/save/slot_picker_view.gd:61`–67 builds selected-save
  details with literal `Saved`, `Game`, `Character`, `Slot`, `Generation` and
  unknown-field labels. Line 135 separately hardcodes the character caption;
  `date()` at line 54 supplies literal unknown/local-time captions.
- `main_project/scripts/save/slot_picker.gd:71`, 76 and 128 hardcode stale-target
  feedback; lines 139, 162 and 170 display owner `reason`/`kind` directly.
  `publication_catalog.gd:463`, for example, supplies English rename/delete
  success messages. These bypass the save text catalogs.
- `main_project/scripts/session/session_shell.gd:816`–826 supplies literal native
  discard/disclosure instructions and `Keep Playing`, `Discard and Continue`,
  and `Continue loading`. Cancel uses the existing essential-label resolver.
  Prompt policy works; the surrounding copy is incompletely replaceable.
- `main_project/scripts/save/capture_view.gd:78` supplies literal metadata captions
  inherited by `publication_view.gd:66`. Publication resolves its title, actions,
  phases and standard outcome prefix, but not these inherited details. The
  candidate-only capture review also retains literal status copy; that is a
  narrower review surface, not another shipped save workflow.

**Reproduction/evidence:** the focused rendered course publishes a real package
French `action.new` and a loose English replacement through normal startup DATA
publication. The stock button says **Archiver cet instant**, and pressing it opens
the stable `new` action. Selecting the committed generation still shows English
`Saved`, `Game`, `Character 1 · Slot … · Generation …`. The retained
`text-review.png` was visually inspected: readable ordinary details, a truthful
generation placeholder and the translated control. Source tracing establishes the
feedback/confirmation bypasses; those individual strings were not all separately
exercised with translation fixtures.

This is a gap against the workflow contract's replaceable-text boundary. Sparse
translation correctly falls back for catalog keys without a French entry; the
defect is the separate literal copy for which no supported key is queried. This
does not require arbitrary markup/art/audio or translating player-entered names.

**Smallest suggested correction:** extend the existing save catalogs with stable
keys/templates for details, unknown values, ordinary outcomes and native
confirmation/disclosure. Resolve them in presentation through existing text and
typed-placeholder interfaces. Map owner outcome kinds to ordinary copy while
retaining diagnostic reasons; do not parse English reasons or transfer outcome
authority to text. Preserve independent English recovery fallbacks, safe focus,
exact identities and saved names. Add narrow stock-control coverage for non-English
details, stale/management feedback and confirmation. **No repair was authorized or
implemented.**

No additional policy, stable-identity, required-record downgrade or optional
recovery defect was found within the reviewed trace/evidence. This is not a claim
of unrestricted/project-wide mod support or full native loadability.

## Scope and source identity

Reviewed accepted Increments 1/2/3 under IMP-022, SAVE-001–007/010, UI-010, approved
GAD-01/02/03/04/11, and the capture/format, publication/recovery, slot workflow and
ITEM persistence contracts. DATA-003 and DATA-013/014 refine the reached
publication/text interfaces. Read AGENTS.md and the repository
`.agents/skills/review-mod-support/SKILL.md`, alongside the explicitly invoked
user skill. The attached assignment authorizes product-read-only review,
disposable narrow fixtures and this report. No other agent/chat was started.

Start: **2026-12-01 01:03:46 EST (UTC−05:00)**. Initial estimate: 45–90 minutes;
revised to 15–25 minutes after evidence freshness allowed bounded reuse.
Completion receipts are below.

Actual entry HEAD: **`bbe5e13f6a39686ebb8b51b66c517b9025cd2570`**, clean working tree.
This supersedes the assignment's preparation HEAD/uncommitted observation.
No commit, push, branch, remote or reference/classic/base-data mutation occurred.
Tracked review changes are this report and the IMP-022 navigation/status link.

Compact audit root: `main_project/tests/.runs/imp022-mod-review/`.

- `freshness.json`: **23/23** Increment-3 frozen inputs and **605/605** inputs
  recorded by the final rendered slot course match current files. This covers
  runtime/content/fixture/project/native/tool inputs and pins the old report hash.
- `envelope-freshness.json`: **7/7** selected components match Increment 1's final
  headless report: generation bundle, stored ZIP, bounded JSON, definition
  registry, ITEM persistence, TIME clock and `save_generation_cases.gd`.
- `capture-component-freshness.json`: the older 30-row capture comparison has
  **12 changed rows** for later coordinator/lifecycle/shell/runner changes.
  Therefore the old full capture run is not current integrated evidence.
  Reuse is confined to unchanged envelope/owner components; current publication
  and slot consumers use later accepted evidence and the fresh course below.
- `input-identities.json`: **134/134** current classic input hashes match the
  accepted rendered slot report; engine executable SHA-256 is recorded. These
  are identity comparisons, not another corpus/import qualification or original
  executable comparison. External data are read-only inputs.

Fresh courses report Godot **4.7.2 stable**, official `ed1daf0bf`, and use the
current project directly with isolated mod/save/settings/process environment
roots. No copied project, export, new runtime/library or asset is introduced.

## Definition to outcome

| Surface | Trace and conclusion | Evidence and limits |
| --- | --- | --- |
| Discovery/precedence | `package_library.gd` discovers packages without execution; `mod_configuration.gd` and `dependency_planner.gd` supply enabled resolved order. `definition_registry.gd:196` onward applies shipped adapters, resolved packages, then sorted loose contributions; field winners/provenance remain attached. | Code-inspected shared folder/ZIP discovery and planner; fresh real folder package and loose intake/publication. ZIP intake is not freshly requalified here. |
| Policy schema/identity | `save_policy.gd` requires `save.policy:policies#native`, exact five-field `save-policy-v1`, default/append retention, independent Boolean prompts and nonempty provenance. Patch merges supplied fields. Shared replacement preserves stable identity. Add-existing/patch-missing reject; native cannot disappear through valid publication. | Fresh patch and invalid Boolean cases; add/replace inspected. This is one native policy, not arbitrary selectable records or schema extension. Package add is not an upsert. |
| Atomic publication/locking | Candidates are separate from active DATA. A failed contribution does not replace previous resource values; issues prevent reservation/commit. CORE reserves DATA/formulas, commits the chosen profile, publishes and locks the plan. | Fresh actual startup publication; invalid isolated loose input cannot reserve or expose a baseline query. Existing active registry rejects prepare as `locked`. No hot reload/rollback API is implied. |
| Session activation | `capture_coordinator.gd:22` queries, validates and detaches native policy once per scope; `session_lifecycle.gd:620` activates at entry. Returned copies cannot mutate it. | Fresh package → published DATA → actual CORE session policy. Loose policy separately reaches the actual coordinator activation consumer in an isolated registry; it is not a second full gameplay launch. |
| Retention/commit | `quicksave()` consumes activated policy to allocate append targets or overwrite only the designation. Catalog commits reference/designation/number together. | Fresh package produces two distinct committed slots/number 2; injected candidate failure preserves number 2. Exact-source accepted slot evidence supplies three-success, deletion/reopen, switching and retained-older-slot cases. |
| Stable operations | Catalog targets character/slot/generation/revision, never labels. Rename overlays display metadata; delete clears only a matching designation and preserves number. Quickload never promotes a sorted/older row. | Code-inspected and reused exact-source slot cases: duplicate names, stale confirmation/write rejection, rename/delete, failure and restart numbering. Catalog bounds and internal schemas are not promised arbitrary mod APIs. |
| Prompt/trust boundary | `complete_preflight()` checks successful provider validation, exact selection and bounded recovery consequences before reading prompt policy. Suppression retains disclosure/cancellation. Replacement rechecks exact input. | Fresh package gives manual disclosure and independent quick confirmation; failed controlled preflight remains Failed. Real CORE/SAVE enforce the seam, but successful preflight provider is controlled, not native hydration. |
| Text | `provider_boundary.gd:192` registers the save catalogs. Shared CSV/locale lookup preserves key identity and provenance. Stock picker consumes selected/base/caller fallback and publication consumes its package action label. | Fresh rendered French control/handler, loose English base winner, blank French rename → base English, missing key → caller fallback. Finding above limits the remaining copy. Locale selection is fixture-controlled; settings persistence was not tested. |
| Participant records | Capture uses `base/<owner>` / `mod/<stable-package>`, independent schema/required/recovery fields. Profile bindings cannot replace TIME/ITEM. Decoder enforces current required contracts, exact compatibility, integrity and owner validation. | Current code inspected; unchanged envelope retains accepted required-mod absence/version/owner failure and optional policy/disclosure evidence. Controlled package payload is not executable MOD registration. |

## Compatibility, ownership and readiness limits

`generation_bundle.gd:153` onward checks native/base format, expected identity and
compatibility before payload use. Every mandatory base record and current required
contract must remain present and required; archive classification cannot downgrade
the owner contract. Mod payload schemas are independent of base format `1`.
Missing owner, unsupported participant version, corrupt/missing required payload
and unavailable required content reject rather than rebuilding baseline state.
Optional failure needs a nonempty saved policy matching the responsible current
owner contract, retaining participant/policy/reason disclosure. No migration,
default gameplay replacement or arbitrary schema execution was invented.

Technical bounds remain 64 MiB STORE ZIP, 128 entries, 16 MiB entry; bounded JSON
grammar, canonical decimal persistent IDs, duplicate/path/integrity rejection and
no filesystem extraction. These are format/safety contracts, not arbitrary mod
policy knobs. ITEM compatibility retains resolved identity/value/provider
provenance; temporary staging paths are not durable identity. Missing optional
generation-matched preview does not block otherwise supported payload transport.

Actual CORE/TIME/ITEM/DATA and local Windows storage are composed in the fresh
course. CHAR/MOVE/WORLD/rules and package capture participants are controlled;
the separate successful native preflight provider is controlled. Trusted CORE
composition does not grant arbitrary scripts owner registration or permission to
change required facts or skip preflight. Restricted Luau/trusted GDScript decisions
are unchanged. Real executable MOD registration, complete enabled-package owner
capture coverage, compatibility/recovery from real owners and reconstruction
remain pending.

## Fresh checks and reused evidence

Reproduction from repository root, PowerShell 7:

```powershell
& ./main_project/tests/.runs/imp022-mod-review/run.ps1 -Mode headless
& ./main_project/tests/.runs/imp022-mod-review/run.ps1 -Mode rendered
```

Retained disposable `cases.gd`, `shell.gd`, `start.tscn` and `run.ps1` implement the
narrow course. The shell inherits ordinary startup and replaces only fixture
dispatch. Existing controlled participants and actual composition are reused;
runtime source and production routing are unchanged. The launcher records source
hashes, engine/display, expected/actual checks and isolated roots.

| Course | Result / root beneath audit | Scope/freshness |
| --- | --- | --- |
| Final independent headless | **36 passed**, `headless-8c192734ab194f3e8567dc491ffa8c65` | Final focused fixture, including the added non-render-only text/handler checks; fixture paths included in before/after source inventory. |
| Independent rendered | **37 passed**, `rendered-42c6bbe94378453d879d3b218e465710` | Same final runtime/cases/shell/scene; one additional capture assertion. Capture inspected. Original source inventory predates adding fixture paths to launcher inventory; final fixture identity is retained separately. |
| Preliminary headless | **32 passed**, `headless-9d6a830132634630a7050c45bb7288a3` | Earlier fixture lacks four later text/handler assertions; excluded from final count. |
| Initial development attempt | Incomplete, `headless-369c8736a8044f549ee9b8983ccd5209` | Fixture constructor omitted required CORE argument. Owned process stopped, logs retained; corrected fixture/shell passed check-only parsing. No assertion pass inferred. |

The final pair totals **73 focused assertions**, including explicit observations
of the remaining English text. They demonstrate data-package behavior at delivered
interfaces, not real executable MOD support. Presses are simulated; no physical
keyboard/controller or user acceptance is inferred. Passing courses contain the
existing Windows certificate-store diagnostic and no script/parse errors. The
roughly 51–53 second full-composition preparations are observations, not a new
performance budget or qualification.

Accepted evidence is reused without adding its totals to this review:

- `save-slots-rendered-b5dec5e2bdc24d69b29f0c2b254cf403` (242 assertions): all
  605 recorded inputs match. Its specific management/retention/consumer cases
  remain evidence; this comparison is not a new runtime execution.
- Increment 1's 109-headless /120-rendered capture evidence: reuse only unchanged
  envelope/owner components for independent mod versions, required-mod rejection,
  explicit optional policy/disclosure and bounded format handling. Later
  coordinator/shell deltas prohibit whole-run freshness claims.
- Increment 2's canonical-validation repair and component reuse limits remain
  intact. Its 955 historical assertions and Increment 3's 992 plus separately
  scoped 263 lifecycle assertions are delivery context, not fresh review totals
  or comprehensive qualification.

## Deferred gates and proposed follow-up

1. Repair the bounded text finding only under a new repair assignment. Historical
   increment approvals remain unchanged; this review accepts no parent task.
2. Real MOD registration/participants, live-owner compatibility/recovery and future
   owner-defined migrations remain open. Independent version transport does not
   implement migration semantics.
3. IMP-023 authoritative decode/reconstruction, early context, object/owner links,
   geometry/placement, derived readiness and Session Restored remain open, along
   with missing equipment/condition/NPC/corpse/interaction and other owner gates.
   No matching world-only preview producer is qualified.
4. Comprehensive feature/project qualification, broad regression/integration/
   stress/performance/platform sweeps and Windows debug/release exports remain
   **deferred, awaiting explicit user instruction and authorization for that
   specific scope**. None ran. Parent IMP-022 acceptance and M2 remain open.

## Final receipts

All four owned launchers returned before cleanup; the non-elevated engine process
inventory was empty. `cleanup-summary.json` and per-root receipts record verified
archives followed by removal of **60 files /132,152 logical bytes** of isolated
runtime/mod/save/settings state. No full build was created or retained. Logs,
reports, exact inputs and the inspected capture remain. Unique review scripts are
retained and hash-verified in `review-source.zip`; `final-checks.json` pins their
identities. The final headless report also pins its fixture before/after execution.

Final comparison: **0/605** accepted slot-source differences, **0/23** frozen-input
differences, **0/134** classic-input differences. Git whitespace checks passed;
HEAD is unchanged. Only this report and `tasks/IMP-022.md` are changed for review,
uncommitted. No parent/increment approval was added or altered.

The recent metadata-only retention inventory at
`imp022-slot-audit/retention.json` (2026-12-01 00:52:45 EST) is reused as historical
storage context: 18,933,542,372 logical bytes /155,749 files, with eight largest
historical roots identified and protected. No historical content scan/deletion
was needed for this small review. The new review audit measured **623,869 logical
bytes** before writing its final-check receipt. Allocated storage/free-space
savings remain unmeasured; no claim treats logical bytes as allocated disk space.

Completed **2026-12-01 01:18 EST (UTC−05:00)**, approximately **15 minutes** after
the recorded start, faster than the initial estimate through bounded evidence
reuse. This completes the requested review/report only; repairs and all deferred
integration/qualification/acceptance gates remain open.
