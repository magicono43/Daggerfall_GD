# IMP-027 Increment 3 · Names and property

Implement **only Increment 3** of [IMP-027](../tasks/IMP-027.md#approved-population-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver the production changes in `main_project/`, focused verification,
documentation and the closing mod support review including repairs.
Preserve user work and leave changes uncommitted.

## What the player should experience

Walk into Gothway Garden and visit **First Class Supply Store**. Inspect
the clerk, then aim at an actual shelf. The clerk has a name and a service.
The shelf has its own stock source. Targeting either must reach the right
owner. In an appropriate interior, read from a bookcase without taking
a book. Keep private property distinct from designated player storage.
Leave, travel back or load a save and find the same people and the right
contents, even when two pieces of furniture look identical.

**Keep the post-PH integration policy.** Ship on the normal New Game →
created character → PH → exterior and Load Game paths with test hooks off.
Use the same resolved locations, physical room, player controls, clock,
inventory, presentation and native saves as the game. Cover authored and
automatically assembled interiors. A detached name generator, ray stub,
mock inventory or test-only room cannot establish delivery.

**Start tests at the relevant boundary.** Use a current outside save, a
short approach to town, an owner-prepared start by the door or a compatible
indoor save. Keep shortcuts out of the game menu. Skip the PH walkthrough,
`journey`, `corridor`, long approaches and repeated character creation.
Exercise a changed creation control directly at its own step.

## Starting point and authority

Recheck HEAD, working changes, recent history and the affected callers
before editing. This prompt was prepared on 2026-12-24 against `cc214a2b`.

- [IMP-007](../tasks/IMP-007.md), [IMP-013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md)
  and [IMP-025](../tasks/IMP-025.md) are accepted. Use the accepted
  [playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
  at `a061f857`, [maps](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
  at `c24e4b0c` and [M3 Fast Travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
  at `49068eb5`.
- The user accepted [outdoor civilians](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance)
  at `a91d8be2` and [placed people and services](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance)
  at `cc214a2b`. Build on those assignments, service bindings and saves.
  Follow the [M3 plan](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#names-and-property).
- Read [DATA-017](../../design/systems/DATA/DATA-017.md) and
  [D01–D06](../../design/GAMEPLAY_DECISIONS.md#data-017-interview-decisions),
  [LOC-008](../../design/systems/LOC/LOC-008.md) and
  [D01–D03](../../design/GAMEPLAY_DECISIONS.md#loc-008-interview-decisions).
  Apply [GAD-01, 06 and 07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  plus the applicable publication, clock, settlement and restore decisions.
  Follow DATA-002/003/005/016/021, NPC-002/004, LOC-005/007 and
  [CHAR-007](../../design/systems/CHAR/CHAR-007.md) at their boundaries.
  Architecture review proposals retain their recorded status.

## Connect the existing naming paths

Script paths below are relative to `main_project/scripts/`. Pin the
published inputs and small seeded examples **before** changing generation.
Follow these paths into the callers and preserve their different policies.

| Caller | Current behavior to protect |
| --- | --- |
| `data/creation_identity.gd` → `char/creation_identity_inputs.gd` | `char.identity` maps race and gender to weighted patterns. Keep separate name entropy, draft freshness, explicit acceptance, validation and manual entry after failure. |
| `data/creation_biography.gd` → `char/creation_biography_inputs.gd` and `char/biography_evaluator.gd` | `char.biography` supplies component sets and the Imperial list. Preserve committed `bn`, `mn`, `fn`, `imp` substitutions and draw order. |
| `data/civilian_policy.gd` → `npc/civilian_population.gd` | Preserve the [street generation rules](../RANDOMNESS_CONTRACT.md#imp-027-outdoor-civilians), ancestry, regional and purpose overrides, assignment lifetime and the separation of generation and navigation. |
| `data/placed_policy.gd` → `npc/placed_people.gd` | Preserve authored display and individual faction precedence, then [placed names](../RANDOMNESS_CONTRACT.md#imp-027-placed-names). Keep `rmb-person-v1` and its local source-address XOR (building key + location ordinal) seed. |
| `data/classic_building_policy.gd` → `loc/building_names.gd` | Preserve `candidate`, the proprietor token `%ef`, its draws and the [assigned sign](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-names-and-personal-labels). A sign, the current clerk and the player's map label can all differ. |

1. Provide a common validated DATA contract for banks, supported patterns
   and explicit mapping queries. Adapt the existing published inputs and
   wire the consumers above through it where they select or compose names.
   Keep the existing author surfaces usable. Preserve consumer-specific
   probabilities, joins, precedence and random sequences. Avoid copying the
   catalog per query or introducing a parallel unused registry.
2. Support stable new bank and pattern IDs, extended regions and declared
   race, region and purpose mappings. State each caller's precedence,
   including explicit slot choices, declared fallback and failure. Avoid
   unrequested Breton defaults, current-player-region lookups and silent
   cross-culture retries. Validate required sets, weights, joins, supported
   rules, mappings and references before publication. Distinguish absent,
   unavailable and malformed inputs. Report contributor, bank, pattern,
   context and failing field. Apply the owner's required-failure policy.
3. Allow a declared single name, optional surname and multipart joins.
   Reject accidentally empty required parts. Preserve authored Unicode,
   punctuation and spacing. Keep character entry restrictions scoped to
   that control, including the 31-grapheme limit. Exercise supported
   glyphs, fallback, duplicate names on distinct identities and a name
   with no spaces. No uniqueness rerolls.
4. DATA supplies read-only definitions. The requesting owner assigns once
   at commitment and retains the result for its useful life. Abort drafts
   cleanly. Give authors an isolated seeded preview through the same rules.
   Repeated previews, lookups, DATA-016 rendering of prepared values, Info,
   map refresh and locale changes must leave gameplay streams untouched.
   A compatible bank edit affects future assignments only. Preserve explicit
   display overrides separately from settled names. Leave future quest
   assignment with QUEST and document its input and retention contract.

## Bind furniture to the occupied room

### Import, placement and activation

Start with [Gothway's layout](../../../main_project/content/scenarios/gothway_layout.json),
[access definitions](../../../main_project/content/scenarios/settlements.json)
and [the accepted shop route](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#try-the-shops).
Gothway is `packs/classic#place-04328`, GENRAM00.RMB, `placement-00003`,
`building-0014`, `shop-east`, `general-store`. Compare generated Burgley
`packs/classic#place-04329`, GENRAS01.RMB, `placement-00000`,
`building-0010`, `rmb-00000-0010`. Records `record-00661` and
`record-00602` identify the respective clerks.

These type 3 props come from a read-only inspection of those two
`BLOCKS.BSA` subrecords. The payloads match Gothway's declared block
and the [Burgley reader](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#exact-run-roots-and-retention)
in run 35. Confirm the resolved records, current pose and reachable aim
in Godot. The source positions below are raw classic coordinates.

| Interior | Record and model | What to check |
| --- | --- | --- |
| Gothway, `block-0310` | `record-00652` 41012 at (112, 2, 88), `record-00653` 41005 at (112, 2, 24) | Two different shelf sources in one shop. |
| Gothway | `record-00654` 41035 at (112, 2, −56) | Listed by both rules. The shelf branch wins. |
| Gothway | `record-00650` and `record-00651`, both 41805 | Two separate household candidates. Check that neither inherits shelf access. |
| Burgley, `block-0713` | `record-00519` and `record-00520`, both 41046, plus `record-00522` 41012 | Distinguish matching shelves and compare the repeated Gothway model across sites. |

Use a nearby qualifying room or validated authored role on real geometry
for cases these shops lack. Keep these test addresses out of production rules.

- Follow `data/layout_formats.gd`, `data/layout_inputs.gd`,
  `data/settlement_inputs.gd` and `data/classic_buildings.gd` into
  `loc/location_assembly.gd` (`_records`, `_after_record`,
  `_rmb_record_pose`, `_candidate_extension`, `binding`, `geometry_ray`).
  Preserve the existing bottom alignment for type 3 props, source guards,
  typed replacements and aliases. Publish explicit roles and
  required reading, stock, property or container references for classic,
  authored and modded layouts. Unknown decoration grants no interaction.
- Check the pinned DFU `Internal/DaggerfallInterior.cs` model loop,
  `AddFurnitureAction`, `MakeHouseContainer` and `Utility/RMBLayout.cs`
  `IsShop`. Only prop type 3 qualifies in the classic branch. Skip map
  previews. Check the full shelf list relative to 41000 first, then the
  generic 418xx and listed household models in the **else** branch. Test
  overlapping offsets 35 and 37 and exceptional 808. Respect shop,
  library, guild, temple, eligible owned-home and otherwise inert contexts.
  Translate supported cases into replaceable definitions. Apply approved
  property designations instead of blanket ownership by building type.
- LOC keys each fixture by stable interior instance and local ID. Distinguish
  site, layout occurrence, building and interior. Two doors into one room
  share state. Two uses of a template have independent fixtures. Verify
  geometry, source compatibility, role and custody separately from identity.
  Never key contents by coordinates, mesh, display text, visit, scene node,
  activation token or DFU's packed position.
- Follow `loc/dungeon_assembly.gd` and `loc/room_population.gd` through
  `world/arrival_crossing.gd` and `session/session_shell.gd`. Join the real
  collision shape and scoped record under the current layout ticket. Preserve
  occupied-room placement, door clearance, occlusion and matching exit.
  Stage before reveal. An invalid required binding fails the candidate
  with a specific diagnosis under [LOC-005](../../design/systems/LOC/LOC-005.md).
  Keep the source playable, release drafts, repair and retry once without
  duplicate registration, items, assignments or entry effects.

### Follow a real click through to the owner

Trace `move/world_interaction.gd` from `target` through `_current`, `_access`,
`activate`, `confirm`, `_open` and `transfer`. Extend the checked live path
in `world/local_session.gd` (`interaction_access`) and
[interaction policies](../../../main_project/content/move/interactions.json).
Today's WORLD response describes ordinary access. The private and shop
participant checks are controlled. Never mark the live provider controlled,
disguise a shelf as a pile or bypass required LAW or QUEST obligations.

Use [MOVE-018](../../design/systems/MOVE/MOVE-018.md),
[MOVE-019](../../design/systems/MOVE/MOVE-019.md),
[MOVE-021](../../design/systems/MOVE/MOVE-021.md) and
[MOVE-022](../../design/systems/MOVE/MOVE-022.md). Resolve the nearest valid
hit, including shapes on a shared body. Respect nearer solids. Use ordinary
fixture reach (128 classic units, 3.2 m stock). Info can describe public
facts only. A context query cannot open, roll, stock, disclose contents,
transfer, authorize or commit a consequence. Preserve the existing exceptions
for genuine loot, doors and secret bookcase mechanisms.

| Resolved role | Required outcome |
| --- | --- |
| Decoration | Preserve geometry and collision. No container, reading grant or click through to another target. |
| Reading | Grab or Talk reaches the exact bound work or selection. Use `readables.works`, `world/readables.gd` and `ui/reading_view.gd`. Recheck the selection, membership where applicable and edition. No synthetic inventory item, acquisition or quest reward. |
| Shop shelf | Supply the exact shelf, stock source and establishment to [ECON-001](../../design/systems/ECON/ECON-001.md). Route buying through that shelf independently of clerk presence. Route selling through the merchant. Preserve `econ/provider_access.gd`. Recheck hours, holidays and permission via `world/building_routes.gd`. Closed access follows explicit property rules. A stale purchase never becomes theft. |
| Private household | Confirm eligible inspection before opening. Check inspection consequences separately from permission to take. Decline, cancellation and repeated prompts cannot change custody or reroll contents. |
| Designated player storage | Require verified ownership of this property and designation of this fixture. Open without the private warning. Use real ITEM admission, capacity, split, merge and transfer rules. Preserve empty storage without automatic refills or outdoor expiry. |

For reading, both `use` and the view's `_check` currently revalidate
inventory targets. Add a distinct scoped fixture grant through opening,
page turns, bookmark and dismissal. Preserve inventory validation. Never
pass an empty target to bypass checks or accidentally open the notebook.

At confirmation and each transfer revalidate the original actor, target,
session, binding, reach, sight, access, revisions and item facts. Reject
stale intent after movement, closing time, unload, replacement, cancellation
or ownership change. Require fresh interaction. Duplicate callbacks must
have no further effect. Missing authority gives useful localized feedback
and leaves state intact.

### Custody, lifetime and native saves

- Follow [ITEM-021](../../design/systems/ITEM/ITEM-021.md),
  [ITEM-022](../../design/systems/ITEM/ITEM-022.md) and
  [ECON-013](../../design/systems/ECON/ECON-013.md). Connect
  `item/collections.gd`, `item/persistence.gd`, `item/visit_custody.gd`
  and `move/interaction_persistence.gd`. ITEM owns possessions, provenance
  and actual contents. Keep storage outside dungeon resets and ground-pile
  timers. Exercise a real deposit, partial withdrawal and final empty state.
- On an owner-approved acquisition change only designated fixtures.
  Distinguish generated household stock, player deposits and protected
  contents. Apply validated dispositions atomically. Preserve reading and
  decoration unless explicitly changed. Reject unresolved custody on removal,
  replacement or ownership loss, even for an unloaded room. Never delete,
  clone or silently redirect items to nearby furniture. Prove recovery.
- Follow [state lifetime](../STATE_LIFETIME_POLICY.md) and
  [native SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street).
  Inspect `session/native_local_provider.gd`, `save/reconstruction.gd`,
  `npc/placed_native.gd` and `data/placed_name_compatibility.gd`.
  Preserve [base/placed](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people),
  [base/civilians](../SAVE_NATIVE_OWNER_CONTRACT.md#outdoor-civilians)
  and WORLD sign knowledge. Retain assigned results or sufficient versioned
  reconstruction inputs. A seed alone cannot survive bank changes. Keep
  semantic content checks intact for incompatible role or custody edits.
- Validate active and dormant references before reveal. Rebind one live
  representation per fixture. Restore current contents and empty state
  without replaying stock generation, reading, entry, transfers or incidents.
  End or gate unsupported active UI and outstanding operations explicitly.
  Cancel old callbacks. Document purpose, owner, consumers, release and
  compatibility for each record. Retain only needed unresolved delivery.
  Release leases and drafts on completion, rejection or teardown. Exclude
  engine handles, pending clicks, preview state and completed histories.
  Report unsupported saves through recovery. No unrelated migrations.

**Scope of later owners.** Deliver real naming, fixture targeting, property
context, readable access and ITEM custody integration now. Use narrowly
labelled test participants only for unavailable decisions such as an
ownership grant, guild eligibility, trade acceptance or a protected-item
disposition. Drive the same production request, UI, ITEM and SAVE paths.
Keep grants out of stock and test participant state out of native saves.
Leave live quest, dialogue and faction decisions to IMP-029/030/032,
pricing, stock generation and sales to [IMP-037](../tasks/IMP-037.md),
wider restoration to [IMP-038](../tasks/IMP-038.md), remaining mechanisms
to IMP-042, legal incidents to IMP-043 and deeds to IMP-060. Record which
joint checks still require those providers.

## Reference and presentation

Before editing, follow **Default UI fidelity** in AGENTS.md. Under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`
trace the triggers, permissions, feedback and dismissal. Alongside the
interior sources above check the following.

- `Game/Utility/NameHelper.cs`, `API/MapsFile.cs`, `Utility/MacroHelper.cs`,
  `Game/UserInterfaceWindows/CreateCharNameSelect.cs` and `Game/StaticNPC.cs`.
  Compare `Assets/Resources/NameGen.txt` with its copy in
  `Assets/StreamingAssets/Text/Master Localization CSV Files/`
  and the published project banks. Document selection,
  licensing, provenance, draw differences and supported patterns.
- `Game/PlayerActivate.cs` (`ActivateLaddersAndShelves`,
  `ActivateLootContainer`, `PrivateProperty_OnButtonClick`),
  `Internal/DaggerfallBookshelf.cs` and `Internal/DaggerfallLoot.cs`.
  Check the actual Yes/No prompt (text ID 37), list picker, reader, HUD
  distance and membership strings, inventory windows and cues. Keep the
  approved separation of inspection, stock, purchase and theft.

Compare focused stock Godot renders against matching available DFU states
and source measurements at comparable scale. Check wording, glyphs, layout,
focus, keyboard, mouse, cancellation, return to play and cue timing. Fix
discrepancies in scope and recheck. Keep localizable defaults replaceable.
Record intentional differences and unavailable comparisons. Keep reference
material, base data and external classic files read-only.

## Performance and focused verification

### Before editing runtime code

Use [Local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Trace publication, first assignment, room preparation, repeated aims,
confirmation, idle frames and save joins. Compare an index built from the
selected room's existing record pass against repeated prop scans. Compare
a narrow bank lookup against copying the policy for each draw. Choose a
design that preserves validation, rollback and scoped release. Keep idle
rooms free of per-frame furniture scans. Measure one representative growth
case separately, such as more fixtures in one room, and verify the correct
target and release counts.

Use [Increment 2 run 38](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#final-guard-comparison)
as read-only stock evidence where comparable. Its report is
`main_project/tests/.checks/ph-crossing-headless-1c1a032b3785488dab9077ed702c49e3/result.json`.
Windows Godot 4.7.2 `ed1daf0bf`, normal imports, external classic data, full
adapters, DATA opening, 32 zero seed bytes, 60 Hz, 60 FPS cap, default
headless probes, disposable storage. It passed 93 checks including the
real clerk hit. Entry to playable took 1068 ms. The 32 idle samples had
a 3092 µs median and the 64 aims a 198 µs median. These are single-run
observations. Check freshness or measure before editing. Compare matching
`result.json` files offline. The crossing launcher has no `-BaselineRun`.
Keep the clerk measurement intact and measure actual fixture aims separately.
Check publication, first use, idle, targeting, body counts and exit for
shifted cost. Isolate timings and report unmeasured risks.

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Reconcile every delta against the [current inventory](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#data-inventory)
before updating it. Repeat after corrections.

### Small checks first, then the affected route

Extend the [crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1)
with selectable [DEV-014](../../design/systems/DEV/DEV-014.md) stages.
Use [settlement](../../../main_project/tests/settlement_cases.gd),
[placed](../../../main_project/tests/placed_cases.gd),
[civilian](../../../main_project/tests/civilian_cases.gd),
[travel](../../../main_project/tests/fast_travel_cases.gd) and
[creation identity](../../../main_project/tests/creation_identity_cases.gd)
assertions where applicable. Current examples from the repository root
are choices for affected boundaries. They do not yet prove furniture.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus town-placed-inputs
& $tool -Mode headless -Focus town-door
& $tool -Mode rendered -Focus town-door
& $tool -Mode rendered -Focus town-fast-day
```

1. Smoke test actual bank inputs, room records, geometry, reach, access,
   clocks and save prerequisites first. Stop dependent assertions on setup
   failure. Pin known generation vectors including seeds 232000 and 29583
   for **Uthywyr Ashford** and **Edwyctor Woodhouse**. Check the existing
   signs, creation and street draws, repeated isolated previews, missing
   mappings, optional parts and invalid publication. Break a required room
   binding, check source rollback and retry after repair. Verify two doors
   share contents while repeated layout instances keep separate contents.
2. Aim at identical models with different roles and two distinct shelves
   in one shop. Verify each owner and target. Check blocked and just-outside
   reach, Info, cancelled and accepted inspection, delayed confirmation
   after moving or changing rooms, a book selection and dismissal, denied
   access and a shelf with the clerk absent. Start just before closing.
   Cross 23:00 with real TIME or Loiter while the clerk remains visible.
   Show an old request fails without entering theft or granting stock.
3. Gather independent focused headless and rendered evidence. Walk the short
   Gothway approach. Use **3** and click for Info, **2** for Grab and **4**
   for Talk. Enter during 06:00–22:59 outside Sun's Rest, dismiss the greeting,
   check clerk and shelf, then use the paired exit. Exercise a real Fast
   Travel return and revisit the same room. The early Reckless Camp Out
   trip to Burgley and back keeps both visits in daylight. Retain the
   market partition and check the generated room and person there.
4. Use separate writer and fresh reader processes for the changed native
   boundary. Follow the existing `town-placed-mod` → `town-placed-read`
   pattern with `-ReadRun` pointing to the exact compatible writer directory.
   Prove an occupied save, departure and re-entry, dormant custody, empty
   storage, compatible name/appearance changes and explicit incompatible
   recovery. Compare stable IDs, names, quantities, provenance and owner
   revisions. Check stale callbacks, failed restore and successful retry.
   Keep setup and expected observations separate from the native state.

Maintain a small ledger of code, build, fixtures, content, configuration,
mode, expected and actual result, owner versus controlled evidence and
run roots. [Runs 26–40](../evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md#exact-run-roots-and-retention)
include earlier inputs, a repaired mod reader, paid travel continuation,
daylight return, hours and cost. Check dependencies before reuse. Changed
name policy can invalidate vectors and readers. Changed room shapes or
access can invalidate aim, doors and return. Reuse unaffected travel,
payment and crowd evidence. Batch fixes and repeat only affected cases.
Never credit failed readers, an incompatible save or an older run as a
fresh pass.

Update task evidence, changed contracts, M3 links and author guidance.
Map DATA-017 and LOC-008 acceptance criteria to the evidence and open gates.
Include a short human route with an actual fixture, aim point and expected
feedback. List remaining real-provider checks and leave Increment 3,
parent IMP-027 and M3 acceptance to the user. PH-25, comprehensive
verification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release exports remain
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace bank additions, mappings, patterns, fixture roles, compatible media,
property designations, stock and reading references, controls and feedback
from installation through provenance, publication, ordinary use and native
reload. Preserve existing [street](../../../main_project/content/geography/MAPS.md#outdoor-civilian-package)
and [placed](../../../main_project/content/geography/MAPS.md#placed-people-package)
packages, ordered operations, pre-menu lock, restart rules and scripting
permissions. No arbitrary executable patterns.

- Install a working package in disposable storage. Add a bank for an
  extended region or purpose and use it on an actual new person. Change
  or reorder the bank after saving. Show both a retained old assignment
  and a new result. Verify Unicode and a deliberately absent surname.
- Change one fixture's role through validated data. Move or reskin a
  compatible nonempty storage fixture. Compete with a loose override of
  one field, identify the winner and verify unaffected fields and contents
  survive. Try incompatible replacement or removal with protected contents.
- Reject a missing mapping or required part, conflicting fixture IDs and
  invalid owner references. Follow a bad contribution with an unrelated
  valid patch. Attribute the original error, retain the last good
  publication and demonstrate repair, stale ticket rejection and restart.
  Prove the unrelated valid patch survives the rebuild. Compare publication
  and live lookup costs with the package enabled and disabled.

Supply a usable author example. **Repair in-scope findings**, add maintained
coverage and rerun affected consumer, rendered and restore checks. Report
findings, fixes and remaining limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md)
for exact current-task-owned inactive outputs. Preserve compact evidence
and unique inputs. Leave older runs, live mods, saves and global storage
inventories alone.
