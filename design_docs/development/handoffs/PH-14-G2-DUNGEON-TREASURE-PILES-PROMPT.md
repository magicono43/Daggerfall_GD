# PH-14 G2 — reusable dungeon treasure piles and ordinary loot

Use this as the implementation prompt in a fresh chat for
`C:\Godot\Projects\Daggerfall_GD`. Read root `AGENTS.md` first. Use the repository's
`implement-increment` workflow; use `trace-dfu-behavior` for the focused reference
trace, then `review-mod-support` after implementation. Follow timing/reporting rules.

## Assignment and user decisions

Implement the treasure piles generated at dungeon locations in ordinary Explore
Privateer's Hold. These are dungeon-authored treasure sources, **not additional
player-drop behavior**. Connect them to reusable source binding, ITEM generation,
world interaction and native persistence so another dungeon can use the same
interfaces through data rather than another PH-specific script.

The user clarified on **2026-12-06**:

- Deliver reusable dungeon piles and an explicit **ordinary-loot baseline first**.
  Retain full DFU tables as pending where special providers are unavailable;
  never silently filter a selected full-table result.
- “You don't have to do anything about the static pile.” The intended feature is
  loot piles that generate in dungeons, whose contents are random. **Do not add a
  static demonstration pile or make fixed-content/static-pile implementation an
  acceptance requirement.** Keep the interfaces suitable for later source kinds
  without implementing a speculative framework for them now.
- After delivering this feature, perform its focused mod support review and
  **implement the scoped fixes found**, with targeted evidence. Routine repairs
  and source/data choices within these contracts need no second approval.

This is **PH-14 G2**, a bounded ground-treasure integration under accepted
IMP-021/017 and the delivered LOC/native foundations, contributing to PH-20/22/24.
It does not reopen accepted components or complete full PH-14. Preparing this
file starts no implementation, tests, review, agent or chat. Issuing it authorizes
the bounded work here, not comprehensive qualification, exports or commits.

## Inspected prerequisites and current gaps

Preparation inspected clean HEAD `913e3fb1e7a8966f128a15603dc503b416b6fd20`
on 2026-12-06. Recheck HEAD/working tree and preserve later user changes.

- [IMP-021](../tasks/IMP-021.md) is accepted in its component scope. Its ITEM
  generator already implements retained source assignment, complete publication,
  independent halving chances, explicit levels/pools, gold and ordinary generated
  equipment. Reuse it; do not write another loot generator in a PH scene script.
- [G1 physical gold](../evidence/PH-14-G1-2026-12-05.md) qualifies mixed/gold-only/
  empty sources, real corpse custody, coins, dropped piles and native continuation.
  This is not delivery of dungeon treasure sources or full population.
- [Stock Gold/pile delivery](../evidence/PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
  supplies source-backed billboards, actual ground containers, scoped interaction
  and retained appearance. [Starting gold/focus](../evidence/PH-14-STARTING-GOLD-FOCUS-2026-12-06.md)
  gives fresh PH kits 150 actual coins. [Loot UI polish](../evidence/PH-14-LOOT-MODE-DETAILS-2026-12-06.md)
  makes loot entry select Remove and keeps transfer statuses out of hover Info.
  Preserve all of these behaviors, including coin pickup audio and mouse modality.
- [PH-01](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md) delivers the five-block
  composition using [IMP-013](../tasks/IMP-013.md)'s accepted placement foundation.
  [IMP-023](../tasks/IMP-023.md) supplies bounded native entry; G1 extends its
  actual production owner links. Neither proves the new source lifecycle yet.
- `layout_formats.gd::marker` currently classifies 199/19 as `editor-other`.
  `dungeon_assembly.gd` has effective record bindings/transforms and scenery,
  but no delivered dungeon treasure-source integration.
- `world/ground_piles.gd` currently owns player-created drops. Its serial IDs,
  new-pile drop transaction and empty disposal policy are **not automatically a
  lifecycle for authored dungeon sources**. Reuse appropriate common machinery
  while preserving the distinction and the visit's consumed/empty source facts.
- ITEM native requester roles currently cover entry/NPC/WORLD, with WORLD contexts
  checked as exact no-grant dropped-pile custody. WORLD access and interaction
  capture similarly recognize current corpse/door/dropped-pile targets. Extend
  these real boundaries narrowly; adding a scene node is insufficient.

## Authority and source evidence

Read [IMP-021](../tasks/IMP-021.md), the relevant interfaces in
[IMP-017](../tasks/IMP-017.md), [IMP-013](../tasks/IMP-013.md) and
[IMP-023](../tasks/IMP-023.md), plus:

- [ITEM-020](../../design/systems/ITEM/ITEM-020.md),
  [ITEM-022](../../design/systems/ITEM/ITEM-022.md),
  [LOC-014](../../design/systems/LOC/LOC-014.md), and LOC-013's reset boundary.
  Consult ITEM-003/004/009 and RULE-003/026 for affected construction, money and RNG.
- Applicable approved decisions in [GAMEPLAY_DECISIONS.md](../../design/GAMEPLAY_DECISIONS.md)
  and GAD-01/02/03/06/07/08/10/11 in
  [ARCHITECTURAL_DECISIONS.md](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- [Loot assignment](../LOOT_ASSIGNMENT_CONTRACT.md),
  [collections](../ITEM_COLLECTIONS_CONTRACT.md),
  [capacity/tender](../ITEM_CAPACITY_TENDER_CONTRACT.md),
  [world retrieval](../WORLD_RETRIEVAL_CONTRACT.md),
  [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md),
  [ordinary custody](../M2_CUSTODY_PERSISTENCE_CONTRACT.md),
  [SAVE reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and
  [state lifetime](../STATE_LIFETIME_POLICY.md).
- [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md),
  [dependency guidance](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md), and
  the [source assessment](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.md)
  with its [inventory](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.inventory.json).

The pinned inventory lists **eight 199/19 random-treasure flats**, all in
`placement-00001`, `S0000999.RDB`: `record-00007`, `record-00105`, `record-00119`,
`record-00215`, `record-00218`, `record-00228`, `record-00229`, `record-00294`.
It lists **no 216 fixed-treasure flats** in PH. Treat this as a source baseline,
not rendered placement proof. Verify effective bindings and source guards before
reuse; mods may legitimately change the source set. Do not hardcode eight globally.

Use the read-only local DFU tree
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`:

| Trace starting point | Observed behavior / relevance |
| --- | --- |
| `Utility/RDBLayout.cs::AddFlats`, `AddRandomTreasure` | 199/19 constructs dungeon treasure, preserves marker parent association, chooses an appearance and generates dungeon-type loot |
| `Utility/RDBLayout.cs::AssignFixedTreasure` | Archive 216 fixes placement/appearance but still calls random generation; this terminology does not establish authored fixed contents, and fixed-pile work is outside this assignment |
| `Game/Items/LootTables.cs::GenerateLoot`, `GenerateRandomLoot` | HumanStronghold (type 2) maps to N; gold/categories/scaling and J–O supplemental stages need explicit supported profiles |
| `Internal/DaggerfallLoot.cs::GenerateItems` | Calls generation then imports/replaces collection; do not copy destructive replacement into native owner publication |
| `Internal/DaggerfallLootDataTables.cs` and `Utility/GameObjectHelper.cs` | Existing 20 TEXTURE.216 pile appearances and billboard/ground alignment paths |
| `Game/PlayerActivate.cs`, `Game/Serialization/SerializableLootContainer.cs` | Follow actual target, empty-container and restoration behavior as needed |

Trace dimensions, coordinate/bottom offsets, grounding, content timing and selected
providers before adopting them. Reference source uses shared Unity randomness and
other behaviors that are not approved native mechanics. Keep reference/classic
data read-only. Document provenance/licensing and intentional differences under
PROJECT-DATA-D01; exact vanilla values/parity are not goals.

## Required implementation

### 1. Reusable placed-source composition

Deliver all eight baseline treasure-source bindings in ordinary Explore PH.
Random contents/appearance do not mean random scattering through arbitrary rooms:
use effective dungeon placements and verified source records. Guard definition,
role and source pose, compose block/layout transforms, and check actual support,
clearance and targetability. Preserve authored barriers; do not move treasure to
the entrance to evade a blocked route. Declared alternatives/optional versus
required failure must follow LOC-014, with no unowned teleport fallback.

Use stable location/layout + placed-block + record/role identity, distinct from
the current visit/generation and allocated container/item IDs. Repeated uses of
one block must produce separate sources. Source byte offsets, coordinates, loop
indexes or collider IDs alone are not persistent identities. Keep provenance and
compatibility guards separate from stable identity. Preserve quest marker roles,
action links and standing unknown-action/axis metadata rules; adding loot must
not turn unknown action metadata into execution.

The reusable interface must consume effective source declarations, profile,
generation/level/appearance context and placement checks without PH/map-ID tests
inside generation, interaction or persistence. Use ordinary DATA/MOD publication
for supported native/authored sources and overrides. Do not build a second
location registry or contents store. Fixed-source expansion is deferred, not a
reason to bake random-marker decoding into ITEM or UI.

### 2. Ordinary random contents through ITEM

Assign contents once at the authorized new-source/visit boundary, before the
source is published as lootable. Choose/capture explicit level mode, level and
body/appearance context; reopening, gaining a level, scene rebinding, Info and
native loading must never become generation triggers.
Changing a caller-supplied generation string is not authorization for a new visit.

Reuse `item.loot` tables/pools/profiles, `loot_assignment.gd` and RULE formulas.
Ship an explicitly named, documented **ordinary PH treasure profile/table** using
qualified gold, weapons, armor and ammunition as appropriate. Derive a sensible,
usable baseline from DFU's dungeon context and record deliberate differences.
Do not modify the extracted N table into a secretly filtered version or call this
full DFU treasure coverage. Preserve all extracted matrices/mappings/supplements
and keep unavailable full-table special families pending. No new magic, potion,
book/map/recipe/religious/ingredient provider is required for this increment.

Every enabled nonzero category needs an actual finite eligible pool and supported
constructor. Selected unsupported providers, malformed data, overflow or bounds
exhaustion must reject/block complete publication with retained necessary work;
never skip the item, substitute a dagger, reroll until supported or publish a
shortened reward. A legitimate empty result is a successful assigned source fact.
Existing possessions and authorized additions remain additive and protected.

Keep content RNG under the existing purpose-separated owner. Preserve approved
chance/scaling/material semantics and current retry decisions; previews use
isolated randomness. Resolve/store selected pile appearance once, independently
of gameplay loot draws, and reuse it across retries/rebind/native load. Source
contexts get only the exact bounded generation/coin issuance they need, then
custody. UI, refresh and hydration get no mint capability. Gold-only/empty sources
must not need a dummy equipment item or an unrestricted participant callback.
Use ITEM's owned preparation/publication and collection membership paths; no UI,
LOC/WORLD caller or debug grant may write `_possessions` or membership indexes.

### 3. Current facts, presentation and native continuation

Assign each authoritative fact once: DATA definitions; LOC placed-source bindings;
WORLD visit/residency; ITEM possessions, membership and assigned/empty source
facts; MOVE physical/access checks; UI/AV presentation. Coordinate their publication
through CORE's existing gates. Reuse common pile billboards, target registration,
actual access leases, collections, capacity and inventory controls where suitable.

Dungeon piles must be visible and reachable through normal Grab → Remove,
including partial/full gold and gear pickup, deposits where supported, Info,
capacity rejection and stale/out-of-reach/unloaded target rejection. Preserve
existing player drops, corpse behavior, starting purse and recent Gold UI fixes.
No general private/shop/quest access success stub is authorized.

For each new record document owner, purpose, consumers and release condition:

| Record | Required lifetime |
| --- | --- |
| Placed source/current visit binding and assigned/empty/consumed fact | While required to preserve that visit and prevent respawn; LOC/ITEM/WORLD/SAVE need coherent stable links |
| Actual container, remaining items and appearance | Current gameplay/custody lifetime under the declared source cleanup policy; scene/UI closure is not deletion authority |
| Generation selections/prepared records and delivery work | Only while genuinely unfinished; release processing trees/indexes after required publication/delivery |
| Target incarnations, leases and quantity drafts | Current interaction only; reacquire after unload/replacement/native load |

Empty cleanup must not erase the visit's source fact and recreate loot on the next
attachment. Distinguish disposable dropped-pile cleanup from dungeon-source
emptiness; state supported inspect/deposit behavior explicitly. Do not retain
completed roll/request/action histories, dedup sets or hash-chain journals.

Extend actual fresh/native composition, requester identity, capture/restore and
cross-owner validation for these sources. Restore current contents, depletion,
appearance and source/visit links without reassigning or replaying transfers.
Preflight known required definitions/assets/providers and saved links before
destructive replacement. Post-commit failures need truthful owner recovery, not
invented rollback or fresh rolls. Save only qualified settled state and any
explicitly supported genuine unfinished work; otherwise reject capture until it
settles. Do not serialize completed generation trees to prove current state.

Define the later LOC-013 reset handoff and source-fact disposition, but **do not
implement the dungeon exit/reentry/reset system**. A refresh, close, scene rebuild
or native load does not authorize a new visit. No old-save migration is required;
record actual compatibility consequences instead of silently widening acceptance.

## Current entry points

Paths below start at `main_project/`; inspect callers before editing.

- Source/layout: `scripts/data/layout_inputs.gd`, `layout_formats.gd`,
  `dungeon_assembly_schema.gd`; `scripts/loc/dungeon_assembly.gd`,
  `dungeon_markers.gd`; `content/scenarios/ph_geometry_layout.json`,
  `ph_geometry_resources.json`, `ph_geometry.json` and existing source annotations.
- Generation/custody: `scripts/data/loot.gd`, `scripts/rule/loot_formulas.gd`,
  `scripts/item/loot_assignment.gd`, `money.gd`, `construction_owner.gd`,
  `collections.gd`, `capacity.gd`, `native_state.gd`, `persistence.gd`;
  `content/items/loot.json`.
- Composition/native: `scripts/world/local_session.gd`, `ground_piles.gd`,
  `scripts/session/m2_entry_provider.gd`, `native_local_provider.gd`,
  `scripts/move/world_interaction.gd`, `interaction_targets.gd`,
  `interaction_persistence.gd` and the reconstruction coordinator they use.
- Presentation/review: `scripts/data/world_presentation.gd`,
  `content/av/dropped_loot.json`, `scripts/av/world_billboards.gd`,
  `scripts/ui/inventory_view.gd`, `inventory_classic.gd`;
  `tools/review_ph_gold.ps1`, `review_loot_assignment.ps1`,
  `tests/ph_gold_stock_cases.gd`, `world_retrieval_cases.gd`.

The [baseline extractor](../../../tools/extract_loot_baseline.py) is at repository
root, outside `main_project/`. Do not regenerate unchanged extracted data merely
because its consumer is being integrated.

## Focused checks, then mod review and repairs

Provide maintained, direct headless and rendered commands for this new scope,
isolated storage and controlled seeds/inputs. Inspect launcher parameters before
reuse. Current `review_ph_gold.ps1` supports `-Mode rendered -Focus loot-polish`
and `kit-focus`; these are prior UI/kit routes, **not a dungeon-treasure suite**.
`review_loot_assignment.ps1` uses `-Headless` / `-Check`, not those switches.
Do not automatically rerun every old component course merely to obtain evidence.

Verify these directly affected boundaries with compact fixtures/evidence:

1. All eight source bindings against the pinned/effective PH inventory, actual
   source transforms/support and visible production targets. Record any real
   blocked/optional source; don't hide it behind an eight-entry fixture count.
2. Representative ordinary generation and valid empty/gold-only outcomes;
   retained retry/failed constructor or publication, late/stale callback rejection,
   no duplicate items and released completed processing work. Reuse fresh existing
   formula evidence where implementation/inputs are unchanged.
3. Real Grab/Remove, partial/full take and supported deposit, exact capacity
   rejection, current hover Info and no stale target reuse. A rendered source
   preview plus interactions is required; data-only assertions are insufficient.
4. Same-visit scene teardown/rebind and independent fresh-process native reader
   after partial pickup and depletion: same IDs, contents, appearance and empty
   source facts; no load reroll/respawn. Required missing/incompatible input must
   fail at its actual boundary, preserving the outgoing session where preflight
   promises that protection.
5. Repeated-block or non-PH native/authored source through the same production
   interfaces. Prove separation by placed record and reuse without new PH-only
   code. This is a small integration fixture, not another full dungeon project.
6. Focused startup/source publication and point-query cost with the full current
   five-block adapter composition and realistic source volume. Avoid catalog
   copying/repeated graph construction. Record observations, not invented budgets;
   this does not authorize broad benchmarks or a corpus sweep.

Then perform the explicitly requested mod support review through discovery,
validation, atomic publication, installed→captured-loose precedence, stable
source/profile identity, generation, physical consumer and native compatibility.
Exercise an installed loot/profile or source change and a loose override through
real output, with a missing/wrong-kind reference/provider failure. Check candidate
pool closure, source add/replace/disable semantics, empty facts, appearances and
failure handling where exposed. Unsupported semantics must be explicit. Fix the
scoped defects found and rerun checks appropriate to each fix; don't stop at a
findings-only report. No executable mod runtime or new general scripting API is
required. A broader architecture/gameplay conflict needs a concrete question,
not invented success or silent scope expansion.

## Boundaries and completion

Excluded: static/fixed-content pile work; full special-item generation/use;
population expansion or replacing the opening rat; private/shop/quest treasure
and chest-lock mechanics; banking/trading; exterior exit, visit-reset implementation;
unrelated UI polish; all-dungeon/corpus/regression matrices; Windows exports.
Full DFU table-family readiness, later LOC-013/QUEST integration, full PH-14/20
and milestone/human acceptance remain open. Comprehensive checks and exports are
**deferred, awaiting explicit user instruction and authorization**, even if a
parent task, skill or old evidence calls them required.

Deliver working production dungeon piles and reusable owner/data interfaces,
DFU provenance/intentional differences, the reviewed mod findings and repairs,
exact changed files, focused commands/results, reviewed captures and a short human
route. Update task execution evidence, affected contracts and PH prerequisite
links without rewriting acceptance history. State supported SAVE boundaries and
compatibility, required consumers and release conditions, remaining special/reset
gates and any concrete blocker. Preserve compact logs/inputs/captures and clean
inactive reproducible run outputs under [the cleanup policy](../RUN_ARTIFACT_CLEANUP.md).
The user reviews, commits and pushes through GitHub Desktop: leave changes
uncommitted and do not switch branches, create commits or push.
