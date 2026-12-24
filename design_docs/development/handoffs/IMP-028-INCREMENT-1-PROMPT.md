# IMP-028 Increment 1 · Quest grammar and registry

Implement **only [IMP-028 Increment 1](../tasks/IMP-028.md#approved-quest-execution-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver the production GDScript implementation in `main_project/`, focused
checks, documentation and the closing mod support review with in-scope
repairs. Preserve existing changes. Leave work uncommitted.

## What must work in the game

An author enables a data-only quest pack in the existing setup screen.
Continue checks its commands and references against the resolved content.
An invalid contribution points back to the responsible package, quest
and line. After repair, the ordinary main menu opens. With test hooks
off, QUEST can resolve that quest by stable ID, inspect its messages,
typed resources, ordered tasks and command bindings, and find its list
entry in the same locked configuration that serves New Game and Load Game.

**Keep the post-PH integration policy.** Connect the parser and registry
to production startup, content recovery and real QUEST reads. The same
definition must be available to the next increment's task runner. A
standalone parser, disconnected fixture catalog or hardcoded demonstration
cannot satisfy this. Keep the created-character start and existing world
playable. Validation never starts a quest, advances time or spends RNG.
No new title option, journal, author console or playable quest is due here.

## Review current authority and delivery

Check Git status, history, local changes and current callers. The review
baseline is `2eeae8da` with [IMP-026 acceptance](../evidence/IMP-026-4-WORLD-2026-12-24.md#user-acceptance)
recorded in the working tree. The three actual prerequisites are accepted
[IMP-005](../tasks/IMP-005.md) package publication, [IMP-009](../tasks/IMP-009.md)
authored readers through `b33fa5a` and [IMP-014](../tasks/IMP-014.md)
calendar progression. See [M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md).
[IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
and M3 travel supply later world consumers. M3 remains open.

- Read [QUEST-001](../../design/systems/QUEST/QUEST-001.md),
  [QUEST-005](../../design/systems/QUEST/QUEST-005.md) and
  [QUEST-006](../../design/systems/QUEST/QUEST-006.md) with their
  [list](../../design/GAMEPLAY_DECISIONS.md#quest-001-interview-decisions),
  [grammar](../../design/GAMEPLAY_DECISIONS.md#quest-005-interview-decisions)
  and [command decisions](../../design/GAMEPLAY_DECISIONS.md#quest-006-interview-decisions).
  Read the task's QUEST-008–011/020/023 for what definitions must express.
- Apply [DATA-003](../../design/systems/DATA/DATA-003.md),
  [DATA-012](../../design/systems/DATA/DATA-012.md),
  [MOD-012](../../design/systems/MOD/MOD-012.md), the
  [runtime boundaries](../MOD_RUNTIME_REVIEW.md), [GAD-01, 02, 05, 09 and 10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  and [state lifetime](../STATE_LIFETIME_POLICY.md). Use the
  [QUEST review](../../analysis/architecture/QUEST_ARCHITECTURE_REVIEW.md)
  for background. Resolve routine schema choices in the owner contract.

## Trace and extend the existing path

Paths here are relative to `main_project/scripts/`. Follow
`startup/startup_shell.gd` → `startup/provider_boundary.gd`
(`enable_faction_quest_inputs`, `prepare_content`) →
`data/definition_registry.gd` → `startup/startup_controller.gd`
(`_commit_prepared_content`). Check async preparation, parallel reference
validation, unchanged setup reuse, package recovery and direct menu entry.

- [DATA's v1 contract](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md),
  `data/faction_quest_formats.gd` and `data/faction_quest_inputs.gd`
  already resolve complete text, mappings, structural list targets and
  shared table rows. `validate_handoff` is a controlled interface probe.
  Keep that distinction explicit. Give QUEST its own real validation and
  read path. Preserve structural lookup and the narrow faction mapping
  used by `char/creation_biography_inputs.gd` and other existing callers.
- Use the [profile](../../../main_project/content/faction_quest/profile.json)
  and [provenance](../../../main_project/content/faction_quest/PROVENANCE.md).
  `faction-quest.inputs` at `packs/dfu` has 643 records, comprising 366
  factions, 265 quest sources, two lists and ten tables. The lists have
  187 Classic entries and one DFU entry. Keep the original bytes,
  licenses, mappings, provider identities and case rules. Consume the
  resolved versions. Preserve `faction-quest-inputs-v1` and the
  `data.faction-quest-inputs-v1` permission for existing sources.
  Do not rescan directories, infer identity from a filename, edit
  pinned sources or bypass overrides.
- MOD resolves the permitted provider plan. DATA resolves shipped,
  enabled folder/ZIP and captured loose contributions. Prepare command
  declarations before dependent quest validation. Validate final winners
  and required references against the same candidate. Keep pending
  indexes private until the checked menu commitment. No fallible work
  after the existing commit point. Discard superseded, cancelled, failed
  or stale preparation. Preserve profile save failure and recovery,
  current published data, content lock and restart rules.
- Expose narrow detached reads by stable quest, list and command ID
  against the committed ticket. Reuse validated definitions across
  characters in that run. Release scratch structures after validation,
  candidate data on rejection or handoff and published indexes on
  retirement. No per-frame parsing, retained execution history, new SAVE
  participant or duplication of `quest/dungeon_flags.gd`. Preserve its
  [64 character flags](../SAVE_NATIVE_OWNER_CONTRACT.md#generated-dungeon-visits)
  and existing native joins. A table row is not permission to write a flag.

## Implement the definition contract

### One model for both formats

Trace the read-only DFU 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Follow `Game/Questing/QuestListsManager.cs` and
`Game/Questing/QuestMachine.cs` through `ParseQuest`,
`Game/Questing/Parser.cs` (`Parse`, `ParseQRC`, `ParseQBN`),
`Game/Questing/Task.cs` (`ReadTaskLines`) and the relevant templates.
Record supported syntax and differences. DFU can reseed on parse, take
the first matching template and skip unknown lines. All three conflict
with the approved rules here.

1. Import supported DFU text and a documented, explicitly versioned
   native data format into the **same validated definition**. Support
   headers, QRC messages and references, QBN declarations, task and
   variable symbols, conditions, ordered operations, clocks and start
   references needed by the agreed cases. Preserve meaningful order,
   literal message content, source spans, line endings in source data
   and original line numbers through BOM/comment handling. Account for
   every executable line and argument. Never validate a shortened script.
   Preserve the distinction between comments, explicit optional behavior
   and unsupported required operations.
2. Keep inspection, validation, generation and execution separate.
   A readable title may accompany a broken body. Resolve scoped symbols
   and permitted forward references. Check fixed targets, table keys,
   types, selector syntax, ranges and quantities through the proper
   owner data. Include exact item and category requirements. A bad
   selector is invalid. A valid selector with no current match belongs
   to generation. Defer actual choices, inventory checks and transfers.
3. Record stable provider-qualified command ID, compatibility version,
   role (condition or operation), typed arguments and resource references.
   Native calls identify a command explicitly. Legacy forms must resolve
   unambiguously to supported declarations. Reject duplicate IDs,
   wrong roles, missing dependencies and ambiguous or unsupported required
   syntax with candidate details. Registration order cannot break ties.
   Start with built-in declarations. Keep the extension boundary usable
   for future approved providers without loading code or calling a mod
   during validation.
4. Report actionable independent errors with package, logical source,
   quest, declaration or line/column, offending argument or reference,
   expected kind, and relevant provider/version. Distinguish missing,
   unreadable, empty, malformed, unsupported and ambiguous inputs from
   advisory warnings. Preserve original field provenance through
   `data/definition_registry.gd` issue projection and configuration recovery.
   That projection currently forwards a fixed set of fields. Check the
   actual displayed result as well as the original validator response.

### Lists and publication

Implement the static QUEST-001 list operations. A list-scoped entry ID
identifies the editable row. Its stable quest ID identifies the candidate.
Support explicit list creation and whole-list replacement, entry addition,
patch and removal in resolved order. Reject invalid operations and
duplicate targets including aliases within one list. Keep other lists
intact. Preserve v1 whole-field replacement and exact text/row checks.
Introduce a bounded versioned representation for new operations as
needed. Avoid generic deletion, deep merge or executable line patches.

Expose a pure combined-pool read using explicit eligible-entry inputs.
Evaluate inclusion per applicable entry before deduplicating by quest
ID. Keep qualifying sources. Two lists containing A and one containing
B yield two slots when all qualify. A remains if either A row qualifies
and disappears if neither does. An empty set stays empty. No offer draw,
reputation decision, automatic startup, eligibility mutation or reward.

**Keep stock launch viable.** Document which content is required, how
packs declare it and which checks await later owners. Distinguish
structural sources, inspected metadata, validated definitions and
runtime availability. Keep unlisted demos available for inspection.
Report unsupported material explicitly. Never offer a partial script,
silently filter a broken list target or downgrade a required quest to
inspection-only after failure. Reject the whole invalid contribution
and enter configuration recovery. Revalidate from clean inputs after
explicit repair or permitted omission. Preserve every mandatory gate.

## Use small cases with real inputs

| Case | What to demonstrate |
| --- | --- |
| [__DEMO02](../../../main_project/content/faction_quest/Quests/__DEMO02.txt) · `packs/dfu#quest-001` | Resolve the two variables, both ordered `setvar` lines, the compound condition and message 1010. Compare a native equivalent after separating identity and source metadata. Check `Game/Questing/Actions/StartTask.cs`, `Game/Questing/Actions/WhenTask.cs` and `Game/Questing/Actions/Say.cs`. |
| [__DEMO01](../../../main_project/content/faction_quest/Quests/__DEMO01.txt) · `quest-000` | The demo `juggle` registration is commented out in DFU. Without an authorized provider, return a diagnostic at the executable line. Preserve metadata. Requiring that command in a pack must fail. |
| [__DEMO03](../../../main_project/content/faction_quest/Quests/__DEMO03.txt) · `quest-002` | Its internal header says `__DEMO02`. Retain both explicit profile identities. Diagnose the mismatch without aliasing, clobbering or editing either file. |
| [CUSTOM01](../../../main_project/content/faction_quest/Quests/CUSTOM01.txt) · `quest-088` | Follow the actual [DFU list](../../../main_project/content/faction_quest/Tables/QuestList-DFU.txt) mapping. Demonstrate truthful status and command diagnostics for any unsupported portion. Keep that source and the list intact. |

Carry the [task's integration fixture](../tasks/IMP-028.md#execution-and-integration-fixture)
forward in a small reusable definition. Represent immediate and scheduled
starts, rearming, a known deadline, a global and two ordered owner actions.
Prove both formats agree on operands, references and ordering. Exercise
bad quantity, wrong resource kind, duplicate ID, missing message,
unknown command after a valid one, ambiguous legacy forms and retry
after repair. Assert unchanged RNG streams, calendar, flags, characters,
inventory, active quests and save state where applicable. Do not implement
the later commit/fault/retry sequence yet.

## Integration, performance and verification

**Measure before editing.** Follow [local profiling](../PERFORMANCE_ENGINEERING.md#inspect-data-publication).
Preparation can run on setup, reordering, diagnostics, recovery and direct
startup. Cost grows with source bytes, commands, table joins and edits.
Compare candidate-time indexing with repeated full lookups. Use stable
indexes and narrow reads. Avoid graph copies per line, per-quest scans
of all commands or tables, publication races and moving the cost into
first play. Compare the same stock plan with one representative added
pack separately. Track useful definitions, rejected inputs, preparation
and first/repeated lookup cost. Check reuse, cancellation, release and
idle work. Keep instruments bounded and opt-in. No invented timing or
pack limits.

From the repository root these are existing **selectable** checks.
Use the printed stock directory for `$run`. The second command is offline.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/show_publication.ps1 "$run/stock-result.json" -AsObject
& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage controls
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage setup
```

- The [Increment 4 stock run 44](../evidence/IMP-026-4-WORLD-2026-12-24.md#exact-runs)
  is `main_project/tests/.runs/launch-audit-headless-7ca0b35d6cbd434e8675adaf37c3e4eb`.
  Its `stock-result.json` passed 11 checks on Windows Godot 4.7.2,
  full adapters, installed classic data, DATA opening, 32 zero seed
  bytes, max 60 FPS, geography/layout cache misses, counting and
  performance capture off. It recorded 75 domains, 97 resources and
  41,011 records. Preparation took 9,730,793 µs. The
  `faction-quest.inputs` validator took 27,580 µs excluding projection
  and release. This is one structural observation with the worktree
  recorded against `cf7b9993`. It stops **before commit**.
- Recheck source identities and cache conditions or measure a fresh
  baseline. Compare matched raw stock reports offline, without competing
  work. No `-BaselineRun` here. Keep optional `-CountInputs` separate.
  Isolate regressions and record tradeoffs. Reconcile every shipped
  domain, resource or count change before updating
  [stock inventory](../../../main_project/tests/stock_composition.gd).
  Repeat stock after corrections. Never bless unexplained drift.
- `controls` in [launch audit](../../../main_project/tests/launch_audit.gd)
  covers interrupted setup, Continue, publication and title focus. It
  exits before PH. The separate `setup` selector runs the fresh route
  through menu commitment and a short prepared PH entry. Reuse its
  first-ready boundary when a session check is needed. Add focused
  QUEST assertions or a sibling selector for normal commitment, ID
  lookup and repair. The existing launch checks alone cannot establish
  semantic validation.

**Start small.** Smoke-test parser input, references and fixture setup
before costly preparation. Stop dependent assertions on setup failure.
Use short maintained owner checks for rejection and retry. Then prove
the changed path with independent headless and rendered runs under
IMP-003/DEV-014, using disposable roots and the full production composition.
Batch compatible fixes. Check that staged definitions stay private, a
bad package cannot reach the menu, valid repair produces the expected
locked definition, stale tickets fail, and returned data cannot mutate
published state. Verify ordinary startup with hooks off. Confirm the
same stable read from an existing session using the shortest supported
entry. **No full PH walkthrough, creator replay or long travel.**

Use [source cases](../../../main_project/tests/faction_quest_cases.gd)
and [publication cases](../../../main_project/tests/publication_cases.gd)
for focused precedent. The [IMP-009 evidence](../evidence/IMP-009-increment-3-2026-11-22.md#verification)
records 132 headless and 134 rendered structural assertions. The
controlled handler labels lines `controlled.fixture`. Some test packages
contain arbitrary text such as `Other unrelated source`. Keep it as a
structural test or explicit negative. Use actual valid scripts in
positive semantic cases. Preserve the negative tests, structural API,
original source hashes, faction isolation,
table reads and detached views. Reconcile obsolete assumptions at their
actual boundary. If those source contracts change, these are the existing
narrow reader selectors, separate from new QUEST coverage.

```powershell
& ./main_project/tools/verify_headless.ps1 -Suite faction-quest-inputs -Fixture faction-quest-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
& ./main_project/tools/verify_rendered.ps1 -Suite faction-quest-inputs -Fixture faction-quest-inputs-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300
```

Follow diagnostics through `mod/mod_setup_view.gd` and
`mod/content_diagnostics.gd`. Show the actionable source and reason
without leaking machine paths. For changed UI or copy, apply **Default UI
fidelity** before editing. Trace setup through
`Game/UserInterfaceWindows/DaggerfallUnitySetupGameWizard.cs` and the
closest `Game/UserInterfaceWindows/DaggerfallMessageBox.cs` pattern.
Compare focused stock renders at like scale with available references
and measurements. Check localized text, clipping, focus, cancellation,
recovery, cue timing and dismissal. Record intentional differences and
unverified details. Preserve the project's existing configuration flow.

## Delivery limits

Update the task, owner and DATA contracts, author guide and compact
evidence ledger. Map each applicable criterion to its result, dependency,
fixture, build, mode and configuration. Include short human steps.
Identify changed coverage and preserve still-valid passes with reasons.
Recheck affected readers after schema changes and rendered recovery
after UI changes. Keep fresh-process SAVE checks for actual persistence
changes. No new save format, migration, or routine journey rerun.

Leave execution, clocks and fault recovery to Increments 2–4.
[IMP-029](../tasks/IMP-029.md) owns world binding,
[IMP-030](../tasks/IMP-030.md) dialogue and journal,
[IMP-031](../tasks/IMP-031.md) rewards,
[IMP-032](../tasks/IMP-032.md) faction eligibility,
[IMP-036](../tasks/IMP-036.md) opening activation and
[IMP-038](../tasks/IMP-038.md) durable quest recovery. Leave executable
provider activation to [IMP-050](../tasks/IMP-050.md) and
[IMP-051](../tasks/IMP-051.md), and isolated in-world author starts
and inspection to [IMP-053](../tasks/IMP-053.md). Keep user acceptance,
IMP-028 and M3 open. PH-25, comprehensive verification, broad integration,
regression, corpus, performance, stress and platform sweeps and Windows
debug/release exports remain **deferred, awaiting explicit user instruction
and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace the actual author workflow from package discovery through dependency
resolution, validation, main-menu commitment and the production QUEST read.

1. Supply a working data-only pack with a quest, message and list entry
   using built-ins. Route it through real pre-menu configuration and
   read the committed definition by ID. Install a folder and a ZIP from
   different origins and apply a competing loose override. Verify that
   identical filenames stay distinct and explicit replacements work.
   Check which field wins and that omitted fields survive patches.
   Exercise list edits, order changes and deterministic rebuilds.
   Inspect the resolved definition and pool through the owner API.
2. Exercise a package-qualified command declaration with typed inputs
   through a controlled provider boundary. Prove dependency ordering,
   role, version and stable ID checks. Reject duplicate, undeclared,
   unavailable or ambiguous providers. No package may confer execution
   rights on itself. Distinguish controlled evidence from a working
   executable mod. Preserve Luau and trusted GDScript approval boundaries.
3. Break a required reference in A, then apply an unrelated valid change
   in B. Name the original offending field, distinguish a missing target
   from a bad reference and preserve B after explicit repair. Verify no
   partial publication, stale callbacks or silent stock fallback. Recheck
   the repaired definition, localized recovery and lock after menu entry.

**Repair in-scope findings** and repeat affected checks. Report defects,
fixes, evidence, costs and remaining limits. Follow
[cleanup](../RUN_ARTIFACT_CLEANUP.md) only for exact task-owned inactive
outputs. Preserve compact reports, reviewed captures and unique inputs.
Leave older roots, live mods and saves, global inventories and Git commits
alone.
