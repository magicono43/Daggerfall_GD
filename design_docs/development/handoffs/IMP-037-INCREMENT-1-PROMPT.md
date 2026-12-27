# IMP-037 Increment 1 · Initial accounts and property

Implement **only [IMP-037 Increment 1, initial state](../tasks/IMP-037.md#approved-trade-increments)**
in `C:\Godot\Projects\Daggerfall_GD`, Windows first with Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, applicable DATA and UI changes, maintained
focused tests, owner and mod documentation, evidence and a closing mod
support review with in-scope repairs.

## What the player should see

Start an ordinary **New Game** with a created character. Before play opens,
ECON has a separate account and property baseline for that character.
Press **N → Gold**. The overview shows actual carried coins. The status
box shows Region, Account, Loan and Loan Due Date, followed by **None**
when the owner confirms there are no balances or loans to display.
Dismiss, save, quit and use **Load Game** in a new process. The same
character gets the saved state. Creating another character with the same
name starts an independent baseline. A required initialization failure
keeps the player out of play and offers the existing safe recovery.

## Authority and current delivery

Recheck HEAD, local edits and the [dependency and approval record](../tasks/IMP-037.md#prerequisites-and-proposed-integration).
The user accepted [IMP-017](../evidence/IMP-017-ACCEPTANCE-2026-11-28.md),
[IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance),
[IMP-032](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
and [IMP-062 through `5bc50efe`](../evidence/IMP-062-3-REGIONS-2026-12-26.md#user-acceptance).
Use the [November 18 handoff](../tasks/IMP-037.md#m3-initial-economy-increment),
[startup review and fixtures](../STARTUP_CONTENT_REVIEW.md#m3-initialization-gap)
and [second audit](../PRE_IMPLEMENTATION_AUDIT_2.md).
The [interim creator route](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md#ownership-and-lifetime)
already works. Connect it now and expose the same initializer to the
[full IMP-036 opening](../tasks/IMP-036.md).

Read [CORE-007](../../design/systems/CORE/CORE-007.md),
[CORE-012](../../design/systems/CORE/CORE-012.md) and
[CORE-013](../../design/systems/CORE/CORE-013.md) for entry and restore.
Apply [approved GAD-01–04, 08, 10–12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
Use the [ECON index and decisions](../../indexes/ECON.md) for
ECON-009/011–014/019 identity, ownership and persistence constraints
within the baseline. The architecture review contains proposals.
Script paths below start at `main_project/scripts/`.

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
on pinned read-only DFU 1.1.1. In `Assets/Scripts/Game/`, follow
`Utility/StartGameBehaviour.cs` (`StartNewCharacter` around 411–431)
through `DaggerfallBankManager.SetupAccounts` and `SetupHouses`. Check
ship reset in `NewCharacterCleanup`. Compare `Serialization/SaveLoadManager.cs`
around 1031–1071 and the earlier interior house reads. Record provenance, licensing and
differences. DFU uses static arrays, lazy setup and permissive restore.
Keep native identity, session lifetime and preflight guarantees.

## Give ECON one authoritative baseline

- Enumerate every final published geography region, including unvisited
  regions. Start with [stable geography identities](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md#stable-identity-and-geographic-indexing),
  `data/definition_registry.gd::point_query`, `geography.inputs`
  operation `map-regions`, and `data/geography_inputs.gd::resolve_identity`.
  The map lookup supplies local keys and labels. Retain complete origin
  identity for durable joins. Bind the prepared set to the content ticket,
  check types and uniqueness, impose deterministic order and reject
  incomplete or ambiguous required inputs. Names, array positions,
  discovery, branch availability and current location never select accounts.
- The stock map has 62 regions. `fact/regional_policy.gd` selects 44
  political areas and excludes 18. Check `packs/classic#region-17`
  (Daggerfall), `region-18` (Glenpoint) and excluded `region-02`.
  A second actor in one province still gives one regional account per
  character. Support valid authored regions without a fixed count.
  An account alone grants no branch, disclosure, travel or trade rights.
- Key current state by the durable CHAR save identity and stable region.
  Start each deposit and debt at zero with no loan, due date, default,
  owned home, ship, storage claim or other entitlement. A compact implicit
  zero representation needs explicit validated coverage. An unknown
  region or absent owner is an error. Return narrow detached scoped reads
  of account, property and status with revision and availability.
- Respect [ITEM-009](../../design/systems/ITEM/ITEM-009.md) and
  [physical gold](../evidence/PH-14-G1-2026-12-05.md). Use checked whole
  accounting units from resolved monetary definitions. Trace
  `item/starting_inventory.gd::prepare` and `item/money.gd::prepare_fresh_coin`.
  Biography `gold_adjustment` and class gold already feed carried coin.
  No automatic bank credit or extra weight. Only an explicitly approved
  start contribution can change the baseline. None was found in this tree.
  Reject unsupported required effects. Add no grant or mutation backdoor.

## Integrate fresh entry and recovery

1. Trace the creator submission into `session/m2_entry_provider.gd::_prepare_created`,
   `initialize_baseline` and `_initialize_m2`. CHAR and FACT already
   run before the durable character ID exists. Use the actual result
   of `char/save_character_identity.gd::allocate`, also passed to
   `world/discovery.gd::begin`. Bind ECON once under
   `session/session_lifecycle.gd::fresh_entry_current` after required
   starting grants succeed and before `complete_readiness`. Preserve
   the automap begin/finish join on **all** paths, including errors.
   Cover any shared fresh route that writes this native profile. Leave
   unrelated reduced test profiles independent of the full composition.
2. Validate provider, ticket, phase, scope, content and character before
   installing the whole candidate. Identical admitted callbacks must
   return consistent success without rebuilding live facts. Reject
   conflicting, stale, cross-character, restore and post-ready calls
   without mutation. No elapsed gameplay, early reveal or input. No
   initialization from a panel, visit, service, date change or save.
3. Use existing covered failure, cleanup and creator Retry. Preserve
   the accepted draft and assigned grant inputs. Construct a clean
   replacement with its own identity. Never reuse a burned reservation.
   On failure, retirement, cancellation or replacement release the right
   candidate, bindings and transient proof. Follow [state lifetime](../STATE_LIFETIME_POLICY.md).
   Audit CHAR's application-long `_receipts` on this path against
   `session/session_lifecycle.gd::_finish`. Scope reservation retry proof
   to its live operation while preserving the durable high-water mark and
   exact duplicate protection. Keep ECON free of receipt histories.

## Restore the same owner

Use [ECON-019](../../design/systems/ECON/ECON-019.md) within this
increment and the [native owner contract](../SAVE_NATIVE_OWNER_CONTRACT.md).
Register a required versioned ECON participant in the supported player
profile. Follow `session/native_local_provider.gd::save_restore_profile`,
`save_capture_profile`, `save_completion_validate` and `save_complete`.
Check the fresh overrides too. Preserve explicit limits on other profiles.

- Trace `save/capture_coordinator.gd::_capture`,
  `save/restore_preflight.gd::_prepare`, `save/reconstruction.gd::_phases`
  and `save/completion.gd`. Validate settled revision, schema, monetary
  unit, identity, coverage and links in both directions. Compare the
  character with the selected generation and WORLD discovery. Check the
  supported [numeric representation](../SAVE_NATIVE_OWNER_CONTRACT.md#exact-numeric-transport).
  Persist current facts only. Derive display, handles and indexes anew.
- Preflight against the saved candidate and locked definitions before
  replacing the current session. Restore without fresh allocation, grants,
  clock advancement, RNG or economic events. The default participant
  gets hydrate and link. Establish any required early ownership read
  before dependent reconstruction. Require readiness before reveal.
  Keep [active QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
- Reject missing required state, duplicate or foreign rows, invalid values,
  unsupported entitlements, changed origin and incompatible composition.
  Preserve the outgoing game and source save on preflight failure. Use
  covered recovery after replacement. Document and test the compatibility
  boundary for earlier saves. Where no approved migration exists, explain
  the unsupported version and allow choosing another save. Never fill a
  missing required record with fresh defaults.
  Keep unowned household storage private and preserve the existing
  [property access boundary](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#acceptance-mapping-and-ownership)
  in `world/fixture_access.gd::context`. Do not impersonate a deed,
  shelf or LAW provider to return an empty property answer.

## Make the status read useful in play

Use [UI-012](../../design/systems/UI/UI-012.md) and the existing
[Character Sheet contract](../CHARACTER_SHEET_CONTRACT.md#controls-and-current-limits).
In `ui/character_sheet_view.gd::activate` the Gold target calls
`banking`, which currently always prints `message.bank`. Replace the
unconditional result with the current ECON status read at activation.
Keep unavailable, stale and known-empty distinct. Preserve the physical
coin projection in `ui/character_sheet_model.gd::read`, including with
a replacement Inventory view. No account scans on HUD refresh. Release
popup state on dismissal, closure, scope change and failed entry.

Before UI edits follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [dialog evidence](../evidence/CHARACTER-SHEET-DIALOGS-2026-12-08.md#dfu-evidence-and-project-mapping).
Trace DFU `DaggerfallCharacterSheetWindow.GoldButton_OnMouseClick` and
`DaggerfallBankingWindow.CreateBankingStatusBox` / `GetLoansLine`.
The stock target is (4,43,132,8), with ButtonClick, four columns at
0/60/120/180 and click-anywhere dismissal. Only positive balances or
outstanding loans produce rows. Empty status uses `noAccount`, English
**None** (Internal_Strings 703). Preserve the unavailable message for
genuine failure. No list of 62 empty rows. Honor the localized region
label, amount, zero loan and blank absent due date for supported balances.
Keep full lending behavior with IMP-045.

Use [existing DATA and text interfaces](../CHARACTER_SHEET_CONTRACT.md#data-and-mod-interfaces).
Check `data/character_details.gd`, `data/character_sheet_profile.gd`,
`detail_text`, `phrase` and the complete validated template sets before
adding a replaceable empty result. Preserve existing overrides. Compare
settled stock renders with the same DFU state using available references
and measured layout. Check pointer, keyboard and controller focus,
wrapping, cue timing, scrolling, dismissal and reopening separately.
Document deliberate differences and any unverified interactions.

## Focused verification and cost

Use DEV-014 and disposable roots. Fixtures may shorten setup, hold a
boundary or inject a failure. Exercise the production creator, admission,
owners, UI, Save and Load Game. Only the initial room is needed. Start
directly in a furnished town room for any household check. **No full
Privateer's Hold walkthrough**, console dependency or test-only gameplay
path. Start with setup and small owner cases. Batch fixes before repeating
affected real routes.

1. Create two characters with identical visible inputs. Verify different
   durable IDs, exact coverage, independent region reads, known empty
   property and account facts, unchanged starting coins, spells and
   gameplay time. Rename, reopen and change location without reinitializing.
   Alter a returned copy and check the authority again.
2. Exercise duplicate callbacks during the real gated operation. Compare
   revision, installation count and balances. Change a binding and reject
   it. Inject required ECON failure and a later failure after ECON succeeded.
   Check covered cleanup, no Ready, actionable Retry, retained choices,
   one final grant set, distinct reservation and release of abandoned work.
   Deliver a stale callback after the new character becomes ready.
3. Compare actual native writer and fresh reader, then save again. Prove
   hydration independently of equal zeros. Use a distinguishable valid
   owner test input, e.g. a controlled saved balance of 37 in region 17
   with zero in 18, through the same validation and reconstruction. Check
   status, unchanged physical coins, protection against reset and isolation
   from the next character. Keep the ordinary round trip separate. No
   public setter, deposit transaction or nonzero stock start. Exercise
   damaged and missing required records through real preflight, including
   loading over a live character, and one cleanup failure path.
4. Extend [creator cases](../../../main_project/tests/created_entry_cases.gd)
   (`submit_game`, `repeat`, `recovery`, `write_character`, `read_character`)
   and reuse [allocation_checks](../../../main_project/tests/m2_persistence_cases.gd).
   Current snapshot comparisons omit ECON. In [sheet cases](../../../main_project/tests/ph_character_sheet_cases.gd)
   both the hover and dialog assertions assume unavailable banking.
   Keep that negative control with genuinely unavailable data. Add
   successful empty, populated and post-load cases on the real N → Gold
   path. Confirm reads leave owner revisions, practice and input gates
   correct. A scenario-only sheet check cannot establish creator integration.

Before editing record [matched costs](../TARGETED_VERIFICATION.md#compare-costs).
Compare eager per-region records with validated complete coverage and
sparse current values. Measure cold entry through readiness, owner setup,
first and repeated Gold opens, save bytes and capture, preflight, restore
and release on repeated starts. Check for idle polling with Gold closed. Compare
stock with a representative supported region expansion separately. Watch
for unnecessary copies of locations, geography labels and retained retry
results. The [PH-22 measurements](../evidence/PH-22-CREATED-ENTRY-2026-12-21.md#cost-and-release)
predate M3. Take a current baseline before changing these paths.

Select the following existing controls by impact from the repo root in
PowerShell 7. Add narrow selectors for uncovered cases. Use the same
installed classic data, all adapters, cold isolated storage, DATA opening,
32 zero seed bytes, normal capture and fixed input for matched runs.
Keep independent headless and rendered commands. Both `created-write`
and `created-mod` automatically launch a separate `created-read` process.
For an extra independent reader set `$writer` to the matching complete
writer root under `main_project/tests/.runs/launch-audit-<mode>-<id>`.
Sheet runs use `main_project/tests/.runs/ph-character-<mode>-<id>`.
The historical `verify_m2_entry.ps1` is retired.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-smoke
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-repeat
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-recovery
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-mod
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-read -TitleSeed $writer
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage created-recovery
& ./main_project/tools/verify_ph_character_sheet.ps1 -Mode headless -Stage logic
& ./main_project/tools/verify_ph_character_sheet.ps1 -Mode rendered -Stage hover
```

For shipped DATA domain, resource or record count changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
under the same [profiling conditions](../PERFORMANCE_ENGINEERING.md#local-profiling).
Reconcile each delta against source and [75 domains, 97 resources and 41,117 records](../evidence/IMP-062-3-REGIONS-2026-12-26.md#profiles)
before updating reviewed inventory. Repeat after corrections.

## Boundaries and later integration

Leave merchant access and stock, quotes, purchases and sales to
Increments 2–4. Preserve the [regional exchange](../../../main_project/scripts/time/SCHEDULER.md#regional-exchange)
in `econ/regional_exchange.gd`. Account readiness cannot imply a ready
market. Actual [RULE-022](../../design/systems/RULE/RULE-022.md)
initialization, daily pricing, RNG and the [real feedback and recovery checks](../evidence/IMP-062-3-REGIONS-2026-12-26.md#acceptance-map)
remain with later IMP-037 work before price-dependent quotes.
Never install the controlled participant in ordinary play.

Keep full startup and required failure integration with IMP-036,
rewards with IMP-031, joint SAVE with IMP-038 and LAW with IMP-043.
[IMP-045](../tasks/IMP-045.md#ledger-fixture-and-integration) must reuse
this same ledger for banking, loans, credit and post-transaction restore.
[IMP-060](../tasks/IMP-060.md) owns deeds, ships and lodging.
No new UI-017 transaction screens or executable mod support.
PH-25, comprehensive qualification, broad regression, integration,
corpus, stress, performance and platform sweeps and Windows debug/release
export builds and qualification remain **deferred, awaiting explicit user
instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after implementation. Use installed disposable folder, ZIP and supported
loose overrides. Add a region, reorder or relabel definitions and replace
the empty status and headings. Reuse the creator fixture's 100 stock,
120 package and 163 winning loose grant. Add the ordered biography result
to the winning carried amount. Bank balances stay zero throughout. Follow
the actual winners from validation and publication through entry, owner
reads, the rendered popup and fresh restore. Confirm retained identities,
independent zero balances, replaceable wording and unchanged behavior
under supported sheet and Inventory replacements. Keep presentation
scripts away from mutable ledger state.

Check invalid kinds, conflicting origins, malformed templates and a
missing required mod region on restore. Preserve active content and
session where required. Attribute a bad reference to the contributor
even when a later mod changes an unrelated field. Repair through Retry,
preserve the later winner and repeat affected checks. Fix in-scope gaps,
document limits and supply a working [author example](../../../main_project/scripts/mod/README.md).

Update IMP-037, the entry, SAVE and sheet contracts, future owner links,
indexes and evidence. Map acceptance to observed results and named later
checks. Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and the [recent ledger](../evidence/IMP-062-3-REGIONS-2026-12-26.md#verification-ledger).
Run `& ./tools/validate_documentation_indexes.ps1`. Limit [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive outputs from this task. Report changes, commands,
evidence identities and paths, measured outcomes, failures, review findings,
repairs, compatibility limits, a short player check and open gates.
Leave changes uncommitted. Stop after Increment 1 for user review.
Parent IMP-037 and M3 remain open.
