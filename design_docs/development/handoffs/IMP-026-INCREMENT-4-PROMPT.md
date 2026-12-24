# IMP-026 Increment 4 · World persistence

Implement **only [IMP-026 Increment 4](../tasks/IMP-026.md#approved-discovery-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production changes in `main_project/`, focused checks, docs and
a final mod support review with in-scope repairs. Preserve user changes,
keep reference material and external data read-only and leave work uncommitted.

## What the player should experience

In Gothway Garden, inspect First Class Supply Store to learn its name.
Give it a personal map label. Drop a single unstacked item on supported ground
outside. Enter the shop, leave a note on the automap and save. Quit and
use **Load Game** in another process. When play resumes the character is
still in that room, the note is on the same surface and the town map
still shows the personal label. Clearing it reveals the original sign.
Walk outside before expiry. Find the same pile where you left it, take
the item once and see the empty pile disappear. A later load of a save
made after pickup keeps the item in your pack.

Carry this through the **existing playable game**. Preserve ordinary
New Game → created character → PH → exterior, physical entries, travel,
inventory, maps and native saves with test hooks off. A standalone
fixture, alternate save format or editor-only success path cannot
deliver this assignment. Use short setups for verification below.

## Start from the current tree

Check status, history, local changes, callers and actual evidence before
editing. The review baseline is `cf7b9993`. The user accepted
[IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md), [IMP-025](../tasks/IMP-025.md)
and [IMP-057](../evidence/IMP-057-3-PUBLICATION-2026-12-22.md). Build on
[discovery](../evidence/IMP-026-1-DISCOVERY-2026-12-22.md) at `2ac8d03`,
[playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
through `a061f857`, [maps](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
at `c24e4b0c`, [M3 Fast Travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
at `49068eb5`, [IMP-027](../evidence/IMP-027-3-NAMES-PROPERTY-2026-12-24.md#user-acceptance)
through `7a6a51b2` and [Increment 3](../evidence/IMP-026-3-NOTES-2026-12-24.md#user-acceptance)
at `cf7b9993`. These paths already save substantial state. Close the gaps
between their owners and retain the existing evidence.

- Read [WORLD-018](../../design/systems/WORLD/WORLD-018.md) and its
  [decisions](../../design/GAMEPLAY_DECISIONS.md#world-018-interview-decisions),
  [WORLD-007](../../design/systems/WORLD/WORLD-007.md) and its
  [decisions](../../design/GAMEPLAY_DECISIONS.md#world-007-interview-decisions),
  [ITEM-022](../../design/systems/ITEM/ITEM-022.md#container-lifetime)
  and [LOC-020](../../design/systems/LOC/LOC-020.md). Follow the task's
  linked WORLD-012/014–016, LOC-018/019, RULE-027 and UI-007/019 rules.
- Apply [GAD-01, 04, 06, 07 and 11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  [state lifetime](../STATE_LIFETIME_POLICY.md), [CORE-013](../../design/systems/CORE/CORE-013.md),
  [DATA-024](../../design/systems/DATA/DATA-024.md), [SAVE-005](../../design/systems/SAVE/SAVE-005.md),
  [SAVE-007](../../design/systems/SAVE/SAVE-007.md) and
  [SAVE-015](../../design/systems/SAVE/SAVE-015.md) within this scope.
  Read the [native owner contract](../SAVE_NATIVE_OWNER_CONTRACT.md#discovery-facts-imp-026-increment-1)
  through occupied buildings, plus placed people, furniture and settled
  travel. Use the [capture](../SAVE_CAPTURE_FORMAT_CONTRACT.md),
  [preflight](../SAVE_PREFLIGHT_CONTRACT.md), [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md)
  and [completion](../SAVE_COMPLETION_CONTRACT.md) contracts with their latest extensions.

## Keep one coherent generation

Paths below are relative to `main_project/scripts/`. Trace
`save/capture_coordinator.gd` and `session/native_local_provider.gd`
through `world/local_session.gd`, `save/restore_preflight.gd`,
`save/reconstruction.gd` and the first ready `state_changed` event. Use the same
slot, generation, character, locked DATA, owner registrations, validation
and publication gates. Preserve manual and quick operations and supported
paused, settled and moving-lift saves. Keep unresolved transfers, crossings,
placement and unsupported in-flight work behind existing admission gates.

Capture detached projections. A successful, failed or cancelled save must
leave live records, map visibility, recency, RNG and custody unchanged.
Maintain compatible readers, exact numbers, bounded records and cross-owner
checks at capture, preflight and completion. No sidecars, new gameplay
authority in SAVE, replay logs, receipt histories or blanket legacy migration.

| Current state | Consumers and release |
| --- | --- |
| WORLD character knowledge | Maps, notebook, Info and destination selection need original starting grants, independently earned sources, authorized precision, aliases, absolute deadlines and historical notebook text. Remove only expired or withdrawn contributions. Never seed an existing character from current defaults. |
| LOC assigned sign and WORLD personal label | Key by character, site, layout, placement and building. Keep retained recipes or literal names including empty. Honor personal text until deliberately cleared. Visibility still requires disclosure. Preserve the assignment across hiding and rediscovery. |
| LOC scoped automap | Preserve explored segments, retention, highlights, placed notes, archived anchors and learned directions under existing eviction and compatibility rules. Both ends need current disclosure. Keep character, interior, layout and visit boundaries. No draft, hover, camera or window state in SAVE. |
| Temporary preparation | SAVE and CORE need the exact candidate, recovery consequences, lease and ticket only until handoff or cancellation. Retire stale work on replacement or failure. Rebuild effective indexes, map projections, residency and live targets before use. |

## Resolve missing references before replacement

Trace `world/readables.gd` into `world/discovery.gd` (`world-discovery-v2`),
`loc/building_names.gd`, `world/place_maps.gd` and
`loc/automap_memory.gd`. Today an absent starting key, map target or
assignment can reject the whole load. The current preflight builds
consequences from bundle disclosures. Keep `base/world` and
`base/automap` required. Support owner-approved recovery **within** a
valid participant and bind its result to the exact prepared input.

1. **Required.** Check original provider, stable identity, version,
   variants, effective layout and actual dependencies. Player placement,
   return route, custody, active gameplay obligations, placed property
   and required portal sources need valid bindings. Use only explicit
   validated owner mappings for supported changes. Reject unresolved
   required links, malformed data, duplicate IDs and contradictions before
   replacement wherever detectable. Preserve the live character, RNG,
   holds and exact source generation. Never match by name, nearest point,
   array order or another package's similar key.
2. **Map only.** Where no gameplay consumer requires the reference,
   disclose and keep an unavailable discovery or personal label inactive
   with original provenance, precision, assignment, source and applicable
   deadline. Preserve notebook/grant joins. Round-trip it in another save
   while content is absent. Exclude inactive records from effective marks,
   Info, search, previews, travel and reveal authorization. Keep unrelated
   sources working. Reactivate only after identity, eligibility, disclosure
   rights and restored TIME validate. A label grants no visibility.
   Never resurrect an expired grant. Keep the distinct LOC rules for
   [optional notes and required directions](../../../main_project/scripts/loc/AUTOMAP.md).
3. **Moved site.** Follow a validated unchanged site at its current
   authorized position and precision. Keep historical text intact.
   Revalidate player pose, support, layout, item placement and any required
   target separately. A discovery migration cannot move the player.
4. **Recovery UI.** Trace `session/session_lifecycle.gd`,
   `session/session_shell.gd` and `save/slot_picker.gd`. Preserve discard
   confirmation policy, separate disclosure even when confirmation is
   suppressed, Cancel, Continue and the reading timer. Explain the
   consequence without exposing hidden sites. No extra consent gate.
   Recheck ticket, content and selection before replacement. Stale callbacks
   do nothing. A late failure keeps gameplay gated behind CORE recovery.
   Repair and retry the original generation without rewriting it.

Follow **Default UI fidelity** before changing feedback. Under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`,
trace `Game/UserInterfaceWindows/DaggerfallUnitySaveGameWindow.cs`
through `PromptLoadGame`, mod mismatch and restore in
`Game/Serialization/SaveLoadManager.cs`, `Game/UserInterfaceWindows/DaggerfallMessageBox.cs`
and `Internal/PlayerGPS.cs`. Compare the actual stock warning, cancellation
and restored map at like scale against available references and source
measurements. Check localized text, controls, focus, cues, dismissal and
timing separately. Record unverified details and deliberate differences,
including native disclosure rules and read-only capture. Keep extras opt-in.

## Restore world position and loose objects together

Follow `world/spatial_frame.gd`, `world/exterior_residency.gd`,
`world/arrival_crossing.gd`, `world/building_routes.gd`,
`world/dungeon_visit.gd` and `move/placement_authority.gd`. Rebuild
origin, current geography, context, layout, return binding, geometry and
MOVE support from saved authoritative coordinates. Apply
[MOVE-027](../../design/systems/MOVE/MOVE-027.md) to the actual pose
before play. Preserve the dormant visit and reset only on successful
qualifying reentry. Restore without entry or disclosure triggers, duplicate
notices, fresh loot, name draws, edit actions, teleports or travel costs.

- Trace `world/ground_piles.gd` and `world/nearby_objects.gd` through
  `item/visit_custody.gd`, `item/outdoor_drops.gd`, `item/native_state.gd`
  and `item/persistence.gd`. WORLD retains pile ID, geographic scope,
  versioned placement, support, appearance and original drop instant.
  ITEM owns the actual container, possession IDs, quantities, custody,
  protections and last deposit. Validate both directions against TIME.
  MOVE proves contact. Interaction and AV get at most one usable target
  per eligible resident record. Release empty, unleased piles and clocks
  after outstanding work settles. Preserve existing building drop refusal,
  dungeon reset policy, corpse and short-lived object lifetimes.
- **Reproduce before choosing a fix.** Current pile validation derives
  scope from traversal and visit. Outdoor clocks compare against the
  current site or parent. Restore and arrival request support for every
  matching layout pile. Check leaving a settlement, entering a room,
  changing dungeon visit and moving beyond terrain coverage. Distinguish
  the actual terrain host from the local site. Guard against lost drops,
  wrong-site targets, origin drift or remote piles exhausting the resident
  window. Validate durable bindings before retirement. Defer unsafe
  retirement or use CORE recovery. Keep unloaded objects dormant with
  data checks intact and prove live support before activating them.
- Preserve [the outdoor policy](../evidence/PH-21-14-OUTDOOR-DROPS-2026-12-21.md#authority-and-release).
  Default expiry is **24 game hours** after the last committed positive
  deposit. A deposit including coins, splits or merges renews the whole
  surviving pile. Opening, taking, loading, retrying or failing a transfer
  never renews it. Settle due contents at the inclusive deadline before
  fresh access, even unloaded or during interrupted time advances. Protection
  leaves the clock running. Recheck immediately on final release.
  Preserve exact millisecond values and reject inconsistent or orphan clocks.

## Verification and cost

**Do not replay character creation, a full PH walkthrough or a long
trip to reach a validator.** Start with a compatible generation, an
owner-prepared exterior by the shop, or an already occupied room. State
what setup skips. Use deterministic clock, seed and input, isolated
storage and the real production requests from that point onward.
Smoke test identities, content, opening hours, support, inventory and
save admission first. Stop dependent checks on bad setup. Maintain short
selectors sharing assertions. Separate fixture defects from product bugs.

### Establish a comparison before editing

Follow [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Capture revisions and preflight traverse growing state. Transfers,
residency changes and rebase invalidate targets. Time still advances and
expiry must work with maps closed and sites unloaded. Compare scoped
indexes and dormant data validation with eager geometry demand before
changing ownership or scaling. Avoid per-frame scans or geometry loads
proportional to all historical locations.

Select only the relevant examples below. Use PowerShell from the
repository root. Set each variable to the full directory printed by its
successful writer. Readers need `crossing.json` and `user/saves` under
an isolated `main_project/tests/.checks/` run. Reuse a compatible generation
or add a shorter preparation stage for the same preconditions.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus town-map-inputs
& $tool -Mode rendered -Focus town-notes
# Set $shopWriter to the town-notes run.
& $tool -Mode headless -Focus town-notes-read -ReadRun $shopWriter

& $tool -Mode headless -Focus origin-areas-discovery
# Set $edgeWriter to the origin-areas-discovery run.
& $tool -Mode headless -Focus area-discovery -ReadRun $edgeWriter
# Set $earnedWriter to the area-discovery run with earned knowledge.
& $tool -Mode headless -Focus area-moved -ReadRun $earnedWriter
& $tool -Mode headless -Focus area-removed -ReadRun $earnedWriter
```

`town-map-inputs` checks naming inputs only. For matching occupied-room
comparisons use [Increment 3 runs 14 → 17](../evidence/IMP-026-3-NOTES-2026-12-24.md#exact-runs).
The retained `result.json` files are under `main_project/tests/.checks/`.

| Directory | Mode and result | Observed interval |
| --- | --- | --- |
| `ph-crossing-rendered-39096233d9494ae2baea178653af8a2a` | town-notes, 147 passed | `save_occupied_us` 2,776,729 µs |
| `ph-crossing-headless-ef4d3c18b70a4736b839bcc63a2bd6f9` | town-notes-read, 96 passed | `load_usec` 2,974,144 µs |

These are separate end-to-end observations on Windows `ed1daf0bf`,
D3D12 Forward+ for rendered, full adapters, guarded installed classic
inputs, normal imports, DATA opening, 32 zero seed bytes, 60 Hz, max
60 FPS and default captures. The old saves are archived in `user.zip`. Compare
matching completed JSONs offline, writer to writer and reader to reader.
This launcher has no `-BaselineRun`. Check dependency freshness or take
a fresh baseline. Those runs did not exercise a remote pile or recovery.
For a new path capture the short reproducer before changes. Separately
compare one versus several distant piles or inactive grants. Record
work, ready latency and useful results including resident demand, one
target on return and no idle churn. Isolate timings, investigate shifted
costs and avoid invented budgets. If shipped DATA domains, resources or
counts change, run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile deltas before updating inventory and repeat after corrections.

### Prove the changed boundaries

1. Extend [crossing cases](../../../main_project/tests/ph_crossing_cases.gd),
   [exterior cases](../../../main_project/tests/exterior_area_cases.gd) and
   [outdoor cases](../../../main_project/tests/outdoor_drop_cases.gd)
   selectively. Add maintained owner checks for malformed, orphan and
   duplicate state, exact deadlines, pickup versus unload/save, failed
   retirement, stale sessions and retry. Test adjacent scopes in one
   pixel and a distinct standalone placement. One can retire while the
   other stays usable. Check rebase, protection ending after expiry and
   owner-specific transient cleanup. Controlled providers prove only
   their own boundary.
2. **Split the old expectation.** `area-removed` currently expects
   `invalid_discovery` for missing Archive. Establish its actual consumers.
   For a genuinely map-only site and a labeled building, try Cancel,
   then load again, continue past disclosure and save with the records
   inactive. Restore compatible content and load that second generation.
   Verify that a temporary source expiring while inactive stays expired
   and any permanent contribution survives. In a separate **required**
   layout case, verify rejection leaves a live character untouched.
   Repair the binding and retry. `area-moved` already checks that
   Archive follows its stable identity from pixel 110 to 111.
   Verify public map position, precision and absence of new defaults.
3. Combine [settlement](../../../main_project/tests/settlement_cases.gd),
   [map](../../../main_project/tests/map_cases.gd) and
   [room](../../../main_project/tests/automap_crossing.gd) steps for the
   opening example. Use `packs/classic#place-04328`, `placement-00003`,
   `building-0014`, `shop-east` during 06:00–22:59 outside Sun's Rest.
   V → N edits a selected building. Inside, V opens the room and T its
   parent. Compare a second placed layout such as Burgley's
   `packs/classic#place-04329`, `placement-00000`, `building-0010`.
   Pin both layout identities, name seed, algorithm version and expected
   signs. If both towns are initially known, add a hidden site as
   the unknown control. Check a partial clue cannot reveal an exact
   destination. Repeat reads and
   rendered views without earning knowledge. Check signs, labels,
   notebook, note IDs, other characters, scoped locks and M → Find.
4. Save through the real slot controls and **load in a fresh process**.
   The dropped item should still be in the pile. Compare owner facts at first
   ready and rendered results, then complete pickup. Also save away from
   the drop after unloading its support. Load that save and return before
   expiry. Reuse the setup to test overdue cleanup. Prove correct physical
   position and support, stable identity and quantity, no duplicate
   target or delivery, and no reappearance after pickup or expiry.

Use independent targeted headless and rendered commands under IMP-003/DEV-014,
including ordinary input, recovery and first playable frame. Batch fixes.
Reuse [Castle Masterwing runs 8 → 12, 16 and 28](../evidence/IMP-026-3-NOTES-2026-12-24.md#exact-runs)
for direction continuity and required-source rejection where still valid.
Changed schemas, joins or recovery policy invalidate affected readers.
Changed pose or visibility invalidates corresponding first-frame evidence.
Record dependencies and reasons for reuse or rerun. Never credit a stale
build, failed check or controlled provider as current live evidence.

## Delivery and limits

Update the task, affected native contracts, author guides and focused
M3 evidence. Map the [task criteria](../tasks/IMP-026.md#acceptance)
and WORLD-007/018 criteria to results and remaining gates. Include short
human steps, fixture and build identities, modes, expected and observed
facts, comparisons, fixes and unresolved risks. Leave Increment 4 and
parent acceptance to the user. Preserve [IMP-038](../tasks/IMP-038.md)
for the actual quest, faction and world participant bundle. No new quest
system, household storage, broader travel work or M3 closure. PH-25,
comprehensive verification, broad regression, integration, performance,
corpus, stress and platform sweeps and Windows debug/release exports are
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings** and repeat affected consumer, rejection,
rendered, persistence and cost checks. Trace [discovery](../../../main_project/content/geography/DISCOVERY.md),
[maps and names](../../../main_project/content/geography/MAPS.md),
[outdoor policy](../../../main_project/content/items/OUTDOOR_DROPS.md)
and [localized SAVE text](../../../main_project/content/text/save_slots.csv)
from actual package and loose inputs through validation and locked
publication into gameplay, save, cold load and recovery.

- Install a real isolated package. Move or rename a stable site and
  change `item.collections:policies#outdoor-drop` in a fresh session.
  Compete with a captured loose field. Prove the intended winner,
  surviving unrelated fields, actual deadline and visible map result.
  Keep session locks and restart rules. Separately try an incompatible
  policy against an existing pile. Reject unsupported reinterpretation.
- Prove compatible restoration, missing map-only retention and return,
  and required-content refusal with explicit repair. Exercise supported
  mod-defined scope, lifetime and validated identity mappings. Reject
  ambiguous, conflicting or stale bindings. Preserve independent package
  locks, script permissions and source attribution. Never relax a global
  content check to make a fixture pass. Update the PH-era scope in the
  outdoor guide to describe what was actually exercised in M3.
- Follow a broken contribution A with unrelated valid B. Identify A's
  actual field or broken target, retain the last good publication and
  repair while preserving B. Confirm localized disclosure, cancellation
  and retry through stock controls. Provide a working author example
  and report fixes, limits and any deferred integration.

Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) for exact task-owned,
inactive roots only. Preserve compact reports, reviewed captures and
unique inputs. Leave earlier runs, live saves, installed mods and global
storage inventories alone.
