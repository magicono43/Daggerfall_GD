# IMP-033 Increment 1 — Magic definitions and spell selection

Work in `C:\Godot\Projects\Daggerfall_GD`, Godot **4.7.2**. Read root
`AGENTS.md` and use `.agents/skills/implement-increment/SKILL.md` for this delivery.
Issuing this file as an implementation prompt authorizes **Increment 1 only** and
proportionate targeted checks. Preparing it starts no implementation, agent/chat,
runtime verification or acceptance. Leave changes uncommitted for GitHub Desktop.

## Assignment and finish line

The user chose the approved first magic increment, rather than a combined playable
healing/offensive casting slice. Implement **effect/spell registration, complete
checked classic conversion and the DFU-style spellbook selector**, through normal
application publication and ordinary **Explore Privateer's Hold** entry. Do not
stop at an audit, mockup, proposed API list or test-only UI.

This is [IMP-033](../tasks/IMP-033.md), approved Increment 1, “Definitions and
selection”: MAGIC-001/002, the learned-entry/browsing portion of MAGIC-011 and the
spell-selector portion of UI-014. The remappable **F / Cast Spell (`spellbook`)**
action opens it. The Character Sheet's Spellbook action opens the same owner/view
flow. Opening/highlighting/sorting is inspection; explicit Ready captures the
exact stable selection/source context for the readiness handoff.

**Staging boundary:** this assignment does not deliver MAGIC-003 affordability/
live ready-state semantics or MAGIC-004 casting. If no qualified readiness owner
exists, deliberate Ready submits a checked selection intent and returns a truthful
unavailable result, keeping the selector/selection open. Do not report “readied,”
close as if readiness succeeded, or create a fake gameplay-ready flag. Positive
intent capture can be qualified with a clearly identified controlled consumer.
Actual readiness, current-cost authorization, automatic self-target attempts,
commitment and delivery remain Increments 2–4. Do not import DFU's SetReadySpell
call or automatic casting into this first increment merely to make a button work.

## Baseline and delivered prerequisites

Prepared December 8, 2026 against clean HEAD
`a2f3dfe4e1493ab9ae66d84a17c4c153c8f42412`. Recheck HEAD/status/interfaces and
preserve subsequent user work. The task card's old whole-task “Not dispatchable”
label is not evidence that the following accepted foundations are absent:

- [IMP-007](../tasks/IMP-007.md), its Increment-4 acceptance section: all four text/
  localization increments accepted November 20; real-owner integrations remain
  scoped. Reuse the existing literal/typed text catalogs and presentation adapter.
- [IMP-014 acceptance](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md): TIME/calendar
  and due-work foundations accepted; controlled activity participants are not real
  MAGIC effects.
- [IMP-018 acceptance](../evidence/IMP-018-ACCEPTANCE-2026-11-28.md): actual ITEM
  equipment/source ownership and its recorded protections/mod interfaces.
- [IMP-019 acceptance](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md): accepted
  player combat/input/AV contribution. Preserve current later repairs, including
  [weapon draw audio](../evidence/PH-WEAPON-DRAW-AUDIO-2026-12-08.md) and
  [gesture camera capture](../evidence/PH-ATTACK-LOOK-CAPTURE-2026-12-08.md).
- [IMP-009 Increment-2 evidence](../evidence/IMP-009-increment-2-2026-11-21.md) and
  `main_project/scripts/data/ITEM_SPELL_INPUTS.md`: accepted structural spell/item
  inputs exist. The pinned SPELLS.STD edition has89 records; MAGIC.DEF has59.
  These are source records, not89 supported spells or59 usable magic items.

Preparation found structural spell readers but **no production MAGIC registry,
learned-spell owner, readiness/casting/effect owner or spellbook view**. Structural
conversion probes explicitly report `semantic_ready:false` / `interface_only:true`.
Those flags cannot be turned into production support by relabeling a result.
Recheck for later delivery before introducing owners. The current Character Sheet
still reports Spellbook unavailable; the F action is bound but lacks a live selector.

[PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md), “Best places
to jump next,” recommend **IMP-033 → IMP-058 → selected IMP-034 families**.
IMP-058/034 are later integrations, not prerequisites requiring fake effect
implementations in this increment. This begins the PH-12/27 foundation; it does
not complete player/enemy magic, full IMP-033, M3 or full Privateer's Hold.

## Authority to read

Start with the task and relevant approved specifications under
`design_docs/design/systems/`:

- `MAGIC/MAGIC-001.md`, `MAGIC-002.md`, `MAGIC-011.md`: identity, registration,
  provider availability, conversion, knowledge, source access and inspection.
- `UI/UI-014.md` (spell selection only), applicable UI-001/002/003/004/005:
  windows, explicit actions, scoped intent, modding, focus, scaling and prompts.
- `DATA/DATA-003.md`, `DATA-011.md`, `CORE/CORE-012.md`, `CORE-013.md`,
  `CORE-016.md`: atomic publication, source identity, grants, load preflight and
  selection-input handoff. Read affected current contracts before changing callers.
- Read `MAGIC/MAGIC-003.md`, `MAGIC-004.md` and `RULE/RULE-018.md` for the future
  readiness/cast/cost boundary; they do not expand this increment automatically.

Use the approved feature decisions in `design_docs/design/GAMEPLAY_DECISIONS.md`
and approved GAD-02/03/04/05/06/09/11 in
`design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
`MAGIC_ARCHITECTURE_REVIEW.md` in that architecture directory is supporting
analysis; unapproved proposals are not authority. Follow current
[state lifetime policy](../STATE_LIFETIME_POLICY.md),
[combat/impact contract](../COMBAT_IMPACT_STATE_CONTRACT.md),
[rest contract](../REST_ACTIVITY_CONTRACT.md) and affected native SAVE contracts.
Older receipt/history tables do not override the current lifetime rules.

Standing PROJECT-DATA-D01 / AGENTS source policy supersedes older blanket
reference-only and individual-correction-permission wording, including historical
MAGIC-002 text. Routine original/DFU source choices and coherent corrections are
authorized, with provenance, exact expected-input matching and later mod/loose
precedence. No silent source mutation or DFU-derived gameplay redesign is allowed.

## Implementation boundaries

### 1. Registered definitions, availability and conversion

- Keep central DATA publication and MAGIC semantic validation distinct. Stable
  effect/variant/spell IDs must not depend on localized names, class names or array
  order. Validate additions versus explicit replacements, provenance, variants,
  classic mappings and any declared recipe-index references atomically. Service
  eligibility is explicit metadata, not proof a crafting service is implemented.
- A data row alone does not establish executable effect support. Expose structural
  conversion, complete semantic validation, provider availability and eventual
  runtime usability truthfully. Do not register no-op production handlers for
  every classic effect, claim a diagnostic factory is healing/damage, or make the
  whole source catalog usable because parsing succeeded. Controlled effect-provider
  fixtures qualify interfaces only. Missing required references follow DATA/CORE
  recovery; they must not become harmless grey entries or reduced usable spells.
- Reuse `item-spell.inputs:catalog` and current readers. Preserve the source
  edition/hash, record coordinates and stable contextual identity. Duplicate legacy
  indices require explicit source context; never silently select the first match.
- Convert supported target/element/effect mappings completely. Preserve active
  component order and repetitions, supported duration/chance/magnitude/scaling
  inputs and raw unused fields as provenance. Unsupported active components,
  invalid supported parameters, ambiguous mappings and empty unusable spells
  fail explicitly; do not drop components, clamp/reverse endpoints or invent
  divisors/defaults. Native authored spells are not limited to three effects just
  because the classic transport contains three slots.
- Build validated lookup indexes once per resolved candidate. Avoid repeated
  `registry.active()` whole-plan copies or catalog scans for each displayed row,
  frame, cost lookup or classic reference. The current structural helper
  `lookup_classic` scans its resource; it is not a model for a hot point query.
- Keep definitions fixed after actual main-menu entry for the application run,
  including returning to title. Use the existing pre-menu candidate/recovery path;
  do not add hot reload, reflection discovery or arbitrary script loading.

### 2. Learned entries and the explicit selection seam

- MAGIC owns current learned-entry identity, source/protection metadata and manual
  order. UI owns transient highlight/focus/filter/view state. Learned spells,
  innate abilities and item casts remain distinct; listing does not teach or grant.
  Do not duplicate knowledge in CHAR or infer it from the entire classic catalog.
- Support the bounded learned-entry queries/initialization needed by this selector.
  Preserve actual current grants. If the ordinary PH actor has no qualified learned
  entries, show an honest empty book. Provide a clearly labeled disposable review
  fixture/profile using normal DATA/MAGIC interfaces for populated positive cases;
  do not secretly give the stock warrior every spell or fabricate production effect
  support. Full New Game/career spell grants remain separate unless already delivered.
- Respect MAGIC-011's source access rules, including the default moddable spellbook
  item requirement. Inventory inspection remains possible when access is blocked;
  losing access does not erase knowledge. If the necessary ITEM capability is
  absent, add its narrow truthful read integration or report it unavailable; do not
  guess from item names or directly edit ITEM private custody.
- Manual organization, confirmed ordinary forgetting and owner-safe sorting may be
  included where supported by this increment. Use stable selected entry identity,
  preserve protected/non-learned sources, and do not implement service purchases.
  If an action cannot yet meet its owner contract, explain its unavailable state.
- The Ready intent must carry current session/actor, stable entry/spell/variant,
  source/settings and content/revision context. Revalidate on deliberate activation;
  a reordered, forgotten, changed or retired selection cannot act on another entry.
  Highlight, double delivery, stale callbacks and restore cannot create readiness
  or casting as a side effect. Retain only current unfinished handoff work.
- Show a real current cost only through a qualified owner quote. With RULE-018 /
  MAGIC-003 not delivered, show a clear unavailable cost/action, not stored classic
  cost as a current quote and not a fabricated zero. Keep the quote interface ready
  for Increment 2; do not implement its full affordability/automatic-cast policies here.

### 3. DFU-style selector through ordinary play

Trace the pinned local DFU before choosing art/interaction details; use
`.agents/skills/trace-dfu-behavior/SKILL.md` where helpful. Principal evidence:

- `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`
  `UserInterfaceWindows/DaggerfallSpellBookWindow.cs`: Setup, PopulateSpellsList,
  UpdateSelection, use-selected, sorting/organization, exit and sound handlers.
  The ordinary book uses `SPBK00I0.IMG`; `SPBK01I0.IMG` is the excluded buy mode.
  Trace actual icon/text assets and bounds rather than guessing archive selectors.
- Under the same Game root, `MagicAndEffects/EntityEffectBroker.cs` supplies
  registration/classic mapping evidence. Follow its actual helpers for conversions;
  its replacement/index behavior is not automatic project policy.

Use remappable F and current logical `spellbook` action, not a hardcoded raw-key
handler. See [INPUT_DEFAULTS](../INPUT_DEFAULTS.md): Q is Recast, C Abort, G Magic
Item; these later actions must not be wired to fake success. Reuse the selected
source/owner/input routes and the shared window stack.

Match the stock book composition, list/scrolling, selected details and deliberate
use interaction. Provide keyboard/controller equivalents, reachable Back/Exit,
empty and blocked states, long/localized text, correct origin return and UI scaling.
From the Character Sheet, close returns to that sheet with valid focus; the normal
gameplay shortcut returns to gameplay. Future successful authoritative readiness
follows UI-014's separate gameplay handoff; unavailable Ready stays in the selector.
Consumption of the selection input must never become a cast/attack on return.

Reuse existing fonts, optional classic art/media targets, text catalogs and
targeted/whole-view replacement conventions. Keep layout/captions/ordering choices
in validated DATA/UI interfaces. Higher-resolution replacements retain logical
geometry. Mouse use does not show keyboard focus borders; keyboard/controller
navigation does. Trace book open/edit/close sounds specifically; use correct
archive ordinal versus numeric-record identity and existing AV playback/volume
ownership. Do not add generic click sounds to unrelated Status popups.

### 4. Scope, state and later owners

State ownership must be explicit: DATA owns immutable resolved content; MAGIC owns
knowledge/semantic selection; UI presents owner results; ITEM owns book/item access;
CHAR owns pools; SAVE coordinates owner-defined snapshots. Document each record's
purpose, consumers and release condition. Preserve only useful current facts and
genuinely unfinished work, not session-long seen-request sets, completed selection
receipts, cast journals or hash-chain compaction.

If this increment creates durable learned entries/manual order, supply their scoped
native capture/preflight/restore under existing SAVE contracts and qualify the
supported settled boundary. Define compatibility for missing/new required owner
state explicitly; do not silently discard required knowledge or add unsolicited
migrations. UI focus/drafts and consumed input are not SAVE. Full active effects,
readied/active casting and projectile restore remain later owners.

Do not advertise MAGIC casting, conditions/healthy status, recovery, timed effects,
death prevention or NPC spell capability merely because this registry exists.
Existing Rest/Status/combat absence and required-provider checks must stay honest.
The new owner must not turn “unknown disease/poison state” into “healthy.”

Excluded: Increments 2–4 casting/affordability/delivery, automatic self-cast/recast,
projectiles/areas, IMP-058 defenses/lifetimes/reflection/absorption, IMP-034 real
effect families, PH-12 enemy casting/IMP-041, magical loot/item activation,
IMP-047 crafting, merchants/purchases, UI-014 readable books, disease/poison and
full character creation. Future interfaces may be documented; fake production
success providers are not acceptable substitutes.

## Useful current entry points

Repository-root relative; inspect actual signatures/callers before copying:

- `main_project/scripts/data/item_spell_inputs.gd`: structural lookup,
  `lookup_classic`, `convert_spell` probe and conditional-correction mechanism;
  `item_spell_formats.gd`, `item_spell_source_reader.gd`, `ITEM_SPELL_INPUTS.md`.
- `scripts/data/definition_registry.gd` under `main_project`: candidate preparation,
  reserve/commit, reference validation, `query` and locked active publication.
- `main_project/scripts/startup/provider_boundary.gd`: adapter/provider composition;
  `scripts/mod/package_library.gd`: trusted package/capability rules. Preserve
  approved Luau restricted / GDScript trusted boundaries; no new runtime/language.
- `main_project/scripts/session/session_lifecycle.gd` and `session_shell.gd`:
  session services, owner snapshots, action dispatch and window composition.
- `main_project/scripts/ui/character_sheet_view.gd`, `character_sheet_views.gd`,
  `status_view.gd`, `status_views.gd`: recent scoped UI/replacement patterns.
- `main_project/scripts/input/action_input.gd`, `binding_configuration.gd`,
  `view_cursor.gd`, `player_combat_input.gd` and
  `scripts/combat/player_attacks.gd`: input quarantine, scoped capture and existing
  ready-spell/casting restriction integration. Preserve the recent camera-lock fix.
- `main_project/scripts/char/native_persistence.gd`,
  `scripts/combat/native_persistence.gd` and current SAVE/entry contracts:
  use current state formats, not historical snapshot/receipt examples.

## Observable acceptance and authorized verification

Use targeted independent headless and rendered commands through production
interfaces, disposable storage and controlled seed/input/clock. Add a maintained
direct magic/selector fixture/launcher; no existing magic-runtime verifier was
found at preparation. Verify its real suite/fixture names before documenting an
exact PowerShell7 command. Do not copy an old invented spell-verification command.

At minimum verify:

1. Valid effect/spell registration and explicit replacement publish atomically;
   duplicate additions, mapping/variant collisions, unavailable required providers
   and malformed complete conversion fail without partial indexes. Restart/menu
   lock and provenance/loose override precedence work through real publication.
2. Representative self, touch, projectile and area **definition/conversion**
   fixtures preserve complete settings, order and repeated components. Invalid
   supported divisors/parameters and unsupported active components reject. This
   does not qualify those delivery routes or real effects.
3. Actual F and Character Sheet entry open the same selector. Inspecting,
   highlighting, sorting, Back and rejected Ready consume no pools/practice/RNG,
   grant no knowledge and start no cast/attack. Stable captured intent survives
   reorder correctly and rejects removed/foreign/stale entries.
4. Empty, blocked access, unavailable current quote/readiness, long/modded text,
   scrolling, mouse/native hit areas, keyboard/controller focus, scale/origin
   return, held-input quarantine and retirement work. An unavailable consumer
   leaves the selector/selection and a truthful reason.
5. An actual installed package/captured-loose override reaches published definitions
   and the real selector. Check targeted/whole-view seams used by this feature;
   do not substitute a dictionary-only fake for the publication/consumer path.
6. Any delivered durable learned/order state round-trips through supported settled
   native save/load with required identity/provider preflight and no replay. Label
   controlled providers and missing real integrations precisely.

Assess startup/index and point-query cost with the complete current adapter
composition and its normal data volume; avoid unrelated performance sweeps.
Normal startup may read its required sources. A separate full classic corpus /
catalog conversion qualification, comprehensive regression/feature matrix, broad
stress sweep, checkpoint and **all Windows exports** remain **deferred, awaiting
explicit user instruction and authorization**. Ordinary implementation/testing
authorization and an old handoff's “required exports” wording do not grant it.

## Completion report

Deliver code, a compact MAGIC definitions/selection contract, execution evidence,
actual test commands/results and an honest covered/deferred ledger. Document the
production-vs-controlled availability boundary, source/license/correction choices,
owner/state release/SAVE boundaries and Increment-2 integration points. Update
IMP-033 progress and affected prerequisite links without marking later work,
parent IMP-033/058/034, PH-12/27 or M3 complete.

Give a focused disposable review path for the selector, including its expected
non-casting limitations. Preserve compact reports, source/fixture identities and
necessary captures; clean understood inactive copied/runtime outputs under
`RUN_ARTIFACT_CLEANUP.md`, protecting unique inputs and active/unrelated roots.
Leave changes uncommitted. Report start/end time in EST, changed files, passing,
failed/unavailable checks and material remaining obligations. User review and any
broader checkpoint remain separate.
