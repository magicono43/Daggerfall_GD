# Modding the delivered spell systems

## IMP-034 · Item sources and live forms

Use ordinary content envelopes with `data.loot-v1`, `data.item-construction-v1`,
`data.magic-definitions-v1` or `data.magic-objects-v1` as appropriate. Install
the package before selecting data. A later patch replaces a supplied array
as a whole. Keep IDs stable across translation and art replacements. Treat a
power list, cost, clock or contents change as a gameplay change. Use a new
ID when the old definition is still needed by an existing save.

### One gesture and multiple Used powers

This patch in `item.loot:catalog` makes Light immediate at release and
fires two missiles using the same captured aim. G or Inventory selects the
actual carried unit. Cancel before release to spend nothing. A failed later
payment leaves earlier deliveries in play. A committed miss still costs
condition. Activation does not buy spell knowledge, recast or practice.

```json
{
  "domain": "item.loot", "path": "catalog", "operation": "patch",
  "entries": [{
    "id": "regular-013",
    "value": {
      "use_schedule": "shared-release",
      "events": {"breaks":{"attribute":"luck","amount":9,"minutes":6}},
      "powers": [
        {"trigger":"used","added":true,"spell":"classic-spell-004","cost":7,
         "charges":{"maximum":3,"debit":1,"minutes":0}},
        {"trigger":"used","spell":"classic-spell-034","cost":10},
        {"trigger":"used","added":true,"spell":"classic-spell-034","cost":3}
      ]
    }
  }]
}
```

Retain the required classic slots in order. Insert additional Used entries
with `added: true` up to ten total powers. An added member can name an
executable classic input or an authored `spell` in `magic.definitions:catalog`.
Use a distinct ID for a new spell. Declare the schedule only for
multiple Used entries. Interactive pickers, Recall and door preparation
are outside this group contract. Require identification per profile with
`require_identification: true`. Omission permits deliberate unknown use.
The separate optional `charges` object on a Used or Strikes member gives
finite uses (maximum 1–1,000,000, debit 1–maximum) and cooldown in
0–10,080 game minutes. Neither replenishes on equip or load.

An optional `events` map accepts `equipped`, `unequipped` and `breaks`.
Each gives a self-only released Agility, Luck or Personality boon using
a lowercase attribute ID, 1–100 points and 1–1440 game minutes. Repeating
the same event from that unit refreshes it. Slot moves do not retrigger
it. Breaking uses the break event. Expiration retires without breaking.
These hooks cannot call item actions recursively.

### Specific loot and consumables

Use explicit stages in an authorized loot profile. One candidate picks an
exact kind without a random draw. Multiple candidates use the parallel
positive integer weights (each at most 1,000,000). For example these pool
records fit an `item.loot:catalog` add envelope.

```json
[
  {"id":"trial-bottles","value":{"schema":"loot-v1","kind":"pool",
   "provider":"item.alchemy-v1","candidates":["potion-239524","potion-4975678"],
   "weights":[3,1],"quantity":3,"provenance":{"source":"Trial"}}},
  {"id":"trial-trap","value":{"schema":"loot-v1","kind":"pool",
   "provider":"item.filled-trap-v1","candidates":["25"],
   "weights":[1],"quantity":1,"provenance":{"source":"Trial"}}}
]
```

Potions and ingredients use a compatible stack quantity. Request individual
recipes and drugs with quantity one and use the stage count for more copies.
Traps select one stable mobile key from `stock-sources.souls`. The built-in
catalog omits 34 and 39. An empty trap is distinct from a filled trap worth
zero extra points. Generating a trap never executes a death or a live claim.

The four dose mappings are in [drugs.json](../items/drugs.json). In
`item.construction:profiles`, keep the explicit poison ID and independent
elemental and save decisions. Inventory consumes one valid dose even on
immunity or redundancy. Keep potion potency and payload with the bottle.
Recipe text uses the actual paper's ingredient IDs. Reading never grants
the ingredients.

**Potion identity and access (2026-12-31).** All 20 shipped ordinary bottles
start known. The original `identified: false` in the shipped alchemy file
is part of existing SAVE signatures. ITEM treats the shipped bottle field
as public, including on compatible load. Editing only provenance preserves
that rule. A replacement `special` field owns its own disclosure policy.

Patch the stable ID (for example `potion-4975678`) in
`item.construction:profiles` with `data.item-construction-v1`. Copy the
complete `special` object from [alchemy.json](../items/alchemy.json).
Set `"identified":true` for a labelled bottle. For a masked dose set it
to false and provide neutral localized `unknown` text alongside the real
`label`. Both maps require English. Inventory and G allow unknown use
unless you also set `"require_identification":true`. Only booleans work.
Use does not identify the remaining stack. Keep the same content winners
for native continuation. A new payload or winner may invalidate a save.

Independently patch `ordinary` in `move.interactions:profiles` with
`data.world-interaction-v1`. For example, the following file allows
direct drinking only from otherwise accessible ordinary piles.

```json
{"domain":"move.interactions","path":"profiles","operation":"patch",
 "entries":[{"id":"ordinary","value":{"drink_from":["ordinary"]}}]}
```

The stock list includes `corpse`, `ordinary` and `owned_storage` once each.
An empty list disables remote use. A complete policy without the field
also denies it. A patch omitting the field leaves the previous list in place.
A higher-priority loose field replaces the entire list. Place loose
files before startup and restart to pick up disk changes. Invalid values, duplicate
permissions and NPC declarations fail validation. No entry overrides
ownership, reservations, quest restrictions or unpaid stock. This does
not grant remote access through G. See [QuickTrial](../../tests/quick_use_mods.gd)
for a package and recovery checks.

In `magic.objects:profiles`, set `allow_drop: true` inside a creation
choice's value to allow a player to put the result in a ground pile and
recover it before its original absolute deadline. The default denies
voluntary transfer. Shop, service and protected custody need their own
compatible owners.

An individual created weapon can also specify `"enchantment":"regular-035"`
on its choice. Keep the compatible base and material. At expiry, occupied
slots and held grants leave together. A released spell keeps its own clock.
The quick-use strings `dose_pending` and `unidentified` cover outstanding
dose settlement and the stricter knowledge rule.

### Artifacts and condition grants

[artifacts.json](../items/artifacts.json) pairs a dedicated power and
a fixed item pool for each of the nine implemented artifacts. To place
one, use its `fixed-*` pool in a declared stage. Keep the correct classic
source, base, material and trigger together. Never add one to an ordinary
regular-magic draw. Variants can select a different validated Masque
divisor, Oghma point count, Mace duration, Rose or Skull condition cost
and range, or Wabbajack monster pool. Rose and Skull accept an optional
`range` of 1–1,000 whole metres on the power. An enemy must be strictly
closer than that distance (default 12). Placement has its own limits.
Keep the full single-element powers array.
New execution semantics require an owner adapter. Content alone cannot
register arbitrary callbacks.

[transformations.json](transformations.json) supplies the three stock
conditions. Patch `compatible` on **both** profiles and use distinct
priorities. The highest active priority supplies appearance and form-only
grants. A source in `abilities` lasts through reversion. A source in
`form_abilities` lasts only during that form. Shared condition spells
use one protected entitlement and preserve learned copies. Lycanthropes
require Morph Self. Only one beast may be entered. Adding a higher
priority dormant condition preserves the current beast's reversion.
Priority picks the next entry. The 24-hour cooldown is shared until
the last lycanthrope is cured. Keep the supplied head/background pair together.
Only `sun` and `holy` are supported hazard keys. `suppress` can explicitly
override birth swimming, climbing, weapon or defense traits. This interface
provides no infection or clan acquisition route. See the installed package
and dependent ZIP in [quick_use_mods.gd](../../tests/quick_use_mods.gd).

## Spell delivery, purchase offers and book views (IMP-033)

Use `data.magic-definitions-v1` for the spell and its offer. Resolve all
ordered components against real variants and family providers. The separate
`data.magic-casting-v1` contribution patches **value** on the default
`magic.casting:profiles` record. Copy the complete winning value, preserving
other spells. Within `value.spells` use the stable native or converted ID.
An example for a supported area-self heal follows.

```json
{
  "review-field": {
    "automatic": false, "npc_mode": "full",
    "delivery": {
      "shape": "sphere", "area_radius": 4, "caster": true,
      "recipients": ["self", "ally"], "distribution": "each",
      "field": {
        "duration_ms": 1200, "pulse_ms": 400,
        "entry": true, "cooldown_ms": 200,
        "anchor": "fixed", "loss": "freeze", "stack": "replace"
      }
    }
  }
}
```

The per-spell delivery overrides matching shared flight keys. Lengths
are Godot metres. Stock uses 25 reference units/s at the existing conversion,
0.45 missile radius, 8000 eligible ms, 4 area radius, 3 touch reach and
0.25 touch radius in reference units. Read the shipped numeric values
before overriding. Additional options apply only to the indicated mode.

* Touch uses `touch_reach` 0.01–30 and `touch_radius` 0.001–3. A body can
  block without qualifying. Width cannot buy extra reach.
* Ranged uses `speed` 0.01–500 metres/s, `radius` 0.001–4, integral
  `lifetime_ms` 1–60000 and optional `range` 0.01–500, limited by lifetime.
  `pass` skips listed body relations in the lane only. The first solid
  always stops travel. Straight projectiles may take `pierce` 1–16
  additional contacts. Alternatively `turn_degrees` 1–720 per second
  locks the first eligible visible body along the initial lane, steers
  once per step and loses lock permanently on retirement or concealment.
  Door shots accept dimensions only.
* Area modes use `area_radius` 0.01–40, `shape` sphere or axis-aligned
  cube (half extent), `obstruction` clear or ignore, and optional
  `caster` (off for centered, on for ranged). Optional `recipients` lists
  any of self, ally, enemy, peaceful and civilian. `effects` maps actual
  component IDs to further allow lists, e.g. heal allies and hurt enemies.
  Both lists apply together with the executor's own restrictions. The
  caster flag and any explicit recipient list must agree. A filter grants
  no new executor. Civilian and placed bodies have no CHAR effect adapter.
* Strength defaults to `falloff` full and `distribution` each. Linear
  uses 1 minus nearest qualifying surface distance divided by radius
  (maximum axis for cubes). Split divides by frozen eligible event count,
  including later resists and departures. Floor once after both factors
  and before RULE-017 percentage scaling. Repetition and explicit scaling
  require immediate health healing or damage.
* A field requires explicit shape, radius, caster and recipients. Impact
  is immediate. Later events precede expiry (101–60000 ms). Pulse is
  zero for entry-only or a positive multiple of 100 ms below duration.
  Entry samples every 100 ms. Cooldown 0–60000 ms starts on admission,
  requires exit before reentry and must be zero without entry. A pulse
  wins a tie and resets cooldown. Anchor fixed requires freeze. Caster
  follows its current center at sampling and may freeze or expire on
  loss. Same caster and spell may stack, replace or refresh. Refresh
  extends original lifetime with the original power, anchor and schedule.
  World areas are independent of on-recipient periodic effects.

A purchase listing uses its own stable record ID, for example

```json
{"id":"review-sale","value":{"schema":"magic-definitions-v1","kind":"offer","usage":"purchase","service":"mage-spells","spell":"review-field","source":"review-list","version":"1.0.0","provenance":{"author":"Example"}}}
```

Use `mage-spells` or `spells`. Listing does not grant access, money,
stock or a transaction provider. IMP-046 still owns paid service. On
the access record, `duplicates` defaults to `unique`. With `paid-copy`
a separate authorized grant or purchase creates an independent player
entry, each purchase at its own full confirmed price. Initial grant sets
must still be unique. Names are never keys.

In `ui.spellbook:profiles`, patch default with `data.spellbook-profile-v1`.
The required `messages.empty` string defaults to `""`. This alone may be
empty. Stock draws no caption or spacer when there are no visible rows.
To supply a fallback, copy the entire `messages` object from
[spellbook.json](../ui/spellbook.json) and change `empty`. Patches replace
top-level fields. For localized text, add `messages.empty` in the
`spellbook` catalog for a new locale/key pair. Use replace only when that
pair already exists. A resolved translation takes precedence over the
profile. Explicit built-in recovery uses the shipped blank.

The following fields add an optional view. Supply translated caption
`views.fire` in the spellbook text collection. Supply compact tags such as
`views.fire.area-self` for narrow rows. The tooltip keeps the full
translated target or element, also used if the tag is absent. View choice lives only
while this book is open. Filters intersect across keys, matching any
listed value within a key. Use canonical target and element IDs.

```json
{"sorts":["manual","name","cost","fire"],"views":{"fire":{"sort":"target","filter":{"element":["fire"]},"display":"target","caption":"Fire"}}}
```

Allowed sort keys are manual, name, cost, target and element. Display is
normal, target or element. A hidden row loses action authority. Returning
to a visible view restores the entry if it still exists and another
selection has not replaced it.

## Human Stronghold ambient casters, 2026-12-20

Use stable source IDs in an actor's `spells` and the same IDs for
[NPC purposes](../npc/spellcasting.json). The [grant and cost table](../../../design_docs/development/evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md#spells)
lists the legacy index separately. Change a whole ordered tier list to
replace a Spellsword's choices. A partial spell conversion rejects the
assignment, even if the unsupported component follows a supported one.

[Resource bindings](resource_spells.json) map 1/1 to fatigue damage over
time (047, 049, 067), 4/2 to magicka damage (025 and the first component
of 032) and 11/9 to fatigue transfer (062). Source 071 still has an
unsupported second component. Preserve the ordered paralysis in 032.
Fatigue amounts are display points. The owner converts to internal units
once and limits transfer to actual loss. For classic costs see
[resources](resource_costs.json), [timed effects](timed_costs.json) and
[conditions](condition_costs.json). The native recipes retain their rates.
The input-specific Free Action repair still runs before external edits.

## PH classic grants, 2026-12-19

The [current crosswalk](../../../design_docs/development/evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md)
distinguishes legacy indices from stable source IDs. The pinned Free
Action repair precedes package and loose edits. Spell Shield uses
`spell-resistance`. To tune the classic recipe independently of a
training spell, patch the effect's full `value` in `magic.casting`
profiles and include `classic_components` with the same keys as
`components`. Omit that optional schedule in the replacement value
to use one set of rates for both. Stock examples are in
[utility costs](utility_costs.json) and [additional costs](additional_costs.json).

## Seven additional spell effects in Privateer's Hold

Use the existing definitions, profiles and scenario grants. The new records
are in [additional_spells.json](additional_spells.json),
[additional_models.json](additional_models.json),
[additional_costs.json](additional_costs.json) and [health.json](health.json).
PH appends seven grants in [ph_geometry.json](../scenarios/ph_geometry.json).
Only Climbing and Shadow (True) use new `native-playtest` recipes. Change their
duration through their spell settings. The other five examples use imported
records. Keep IDs and variant keys stable when replacing labels or tuning values.

| Effect / default variant prefix | Example spell ID | Settings | Consumer |
| --- | --- | --- | --- |
| climbing | starter-climbing | duration | MOVE grip and speed |
| jumping | classic-spell-036 | duration | MOVE takeoff |
| disintegrate | classic-spell-051 | chance | Immediate lethal admission |
| shadow-normal | classic-spell-042 | duration | Breakable concealment |
| shadow-true | starter-shadow-true | duration | Persistent through ordinary offense |
| comprehend-languages | classic-spell-045 | duration, chance | First encounter score |
| spell-resistance | classic-spell-037 | duration, chance | Per-entry interception |

For example, use this `magic.definitions` component in a spell's effects
array with target `self` and element `magic`. Add a spell with its own ID,
icon and provenance, then include its grant in the scenario's ordered list.
An array patch replaces the array, so preserve the desired existing entries.

```json
{"effect":"spell-resistance","variant":"spell-resistance.default","settings":{
  "duration":{"base":6,"plus":0,"per_level":1},
  "chance":{"base":40,"plus":2,"per_level":1}
}}
```

Use a package with the domain's declared capability or a loose JSON envelope.
For instance, this is a complete price patch. It replaces the nested value
and keeps the school and both required components.

```json
{"domain":"magic.casting","path":"profiles","operation":"patch","entries":[
  {"id":"spell-resistance","value":{"value":{"school":"thaumaturgy","fixed":0,
    "components":{"chance":{"offset":12,"a":0,"b":0},
                  "duration":{"offset":0,"a":1,"b":1}}}}}
]}
```

Use `magic.counter` profile `default` for the order and per-effect exemptions.
For instance, a permissions entry `"disintegrate":{"absorption":true,"reflection":true,"resistance":false}`
bypasses only the third defense. The default order is
`["absorption","reflection","resistance"]`. All stages must be unique.
Old two-stage orders append resistance. The timed profile's `counter.schools`
and `counter.self` filter sources before strongest selection. Caster-only
delivery always bypasses Spell Resistance. Keep ordinary elemental saves separate.

On `npc.sensing` policies, edit `shadow_percent` or the complete `language`
object. Map a body to an actual language skill or `none`. The observer uses
its own policy. For Comprehend Languages the chance fields give score points
on a 200-outcome draw. Recasting extends the first captured bonus. For Shadow,
edit the tier's `concealment` break flags and the observer's `illusion_counters`.
The optional timed `spell_icon` boolean defaults to true for disclosed
self sources. Use the spellbook text collection's `effects.<id>.description`,
`feedback.shade` and `encounter.*` keys with the original placeholder schema.
A changed active model or learned spell must satisfy existing content locks
and native validation. Start a fresh session for incompatible changes.
See the [focused review](../../../design_docs/development/evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

Custom spell icon packs now use `data.spell-icon-pack-v1` /
`ui.spell-icons/packs`, with stable pack/local IDs, normal image exports and
validated atlas grids. See [complete authoring examples](SPELL_ICON_PACKS.md).
The picker supports pack selection and paging beyond the classic69 cells.
Personal custom choices survive reorder/restart and remain optional cosmetic
references when packs are removed. Earlier bounded-atlas-only statements below
describe the previous delivered iteration; the classic target still has69 cells.

These are DATA contributions. Keep original/classic files read-only. Declare the
corresponding capability and contribution files in the package manifest. Normal
resolution is shipped content → enabled packages in resolved order → captured
`Overrides/` files. `add` requires a new ID; `patch` requires an existing ID;
`replace` replaces the whole logical resource and must preserve all required
references. There is no record-deletion or implicit list-merge operation.

| Domain / path | Schema / capability | Supported customization |
| --- | --- | --- |
| `magic.definitions` / `catalog` | `magic-definitions-v1` / `data.magic-definitions-v1` | Effect/variant IDs, labels, supported settings/targets/elements, explicit classic mappings, recipes/eligibility metadata, native spells, book-access policy |
| `magic.casting` / `profiles` | `magic-casting-v1` / `data.magic-casting-v1` | School/component cost models; complete quote, timing, interruption, practice, automatic-selection, NPC payment, delivery and hand-art policy |
| `magic.health` / `profiles` | `magic-health-v1` / `data.magic-health-v1` | Immediate heal/damage aliases, recipients, save modifier, racial/NPC defense parameters and supported innate absorption |
| `magic.objects` / `profiles` | `magic-objects-v1` / `data.magic-objects-v1` | Door preparations, Identify, creation, soul capture and banishment |
| `magic.counter` / `profiles` | `magic-counter-v1` / `data.magic-counter-v1` | Recall consumption and counter effects |
| `magic.timed` / `profiles` | `magic-timed-v1` / `data.magic-timed-v1` | Attribute fortification, Paralysis, Silence, Free Action; explicit continuous lifetime and overlap profiles |
| `magic.attribute` / `profiles` | `magic-attribute-v1` / `data.magic-attribute-v1` | Persistent damage permissions and ordinary-limit policy, matching-attribute repair/transfer and oldest/newest repair order |
| `magic.conditions` / `profiles` | `magic-conditions-v1` / `data.magic-conditions-v1` | Ordinary lifecycle/model/contact identities, typed payloads, susceptibility, matching, remedies and knowledge |
| `actor.resource-consequences` / `profiles` | `resource-consequences-v1` / `data.resource-consequences-v1` | Supported player exhaustion threat/environment policy; NPC depletion requires a qualified future behavior adapter |
| `av.spells` / `profiles` | `spell-presentation-v1` / `data.spell-presentation-v1` | Element/exact-spell mappings, classic or exported sprite sequences, size/cadence/accessibility tags, cast/impact clips and existing audio routes, finite cosmetic budgets |
| `ui.spellbook` / `profiles` | `spellbook-profile-v1` / `data.spellbook-profile-v1` | Stock view selection, complete control/field geometry, captions/messages and ordered supported sorts |
| `item-spell.inputs` / `catalog` | `item-spell-inputs-v1` / `data.item-spell-inputs-v1` | Structurally validated classic spell source records; MAGIC performs separate complete conversion/provider checks |
| `session.scenarios` / `catalog` | `m2-scenario-v1` / `data.m2-scenario-v1` | Ordinary PH `magic.grants` and its actual ITEM-owned kit `supplies` |

An envelope has `domain`, `path`, `operation` and `entries:[{id,value}]`.
Patches merge **top-level record fields only**. Supplying `effects`, `labels`,
`value`, `magic` or another object/list replaces that whole field; include its
complete required contents. In particular the `value` inside casting/health
policy records is a complete policy object, not a dotted-path/deep patch.
Contributor/field provenance remains available through DATA queries.

## Door magic, Identify and Recall

Each spell has one fixed target and element. To change Open to On Touch
and keep Lock at range, use this package file or put it in `Overrides/`.
Both existing grants and their authored settings stay intact.

```json
{"domain":"magic.definitions","path":"catalog","operation":"patch","entries":[
  {"id":"starter-open","value":{"target":"touch","element":"magic"}},
  {"id":"starter-lock","value":{"target":"projectile","element":"magic"}}
]}
```

Use `"target":"self"` on either spell to opt into the old prepared
interaction. The next file changes Open to three charges when prepared.
`living-self` describes the preparation recipient. Direct delivery always
checks a real door and uses captured level. Its single effect cannot share a
refund with a sibling. The authored target controls the cost multiplier.
A self bundle may still prepare both powers. To protect a particular
ordinary door against either delivery style, set `magic_protected` to
`true` on its guarded `loc.mechanisms` layout override. For example,
the PH landing's `placement-00001/record-00284` entry takes
`{"model":55005,"raw_lock":16,"lock":2,"magic_protected":true}`.
Preserve the other entries when replacing the layout's `overrides` field.
The model and raw lock guard against applying a patch to the wrong door.
A high numeric difficulty by itself is still a paid attempt.

```json
{"domain":"magic.objects","path":"profiles","operation":"patch","entries":[
  {"id":"open","value":{"value":{"action":"open","school":"mysticism",
    "recipients":"living-self","save_modifier":0,
    "options":{"charges":3,"power":"captured","recast":"strongest"}}}}
]}
```

Use 1–64 charges, `captured` or `current` power, and `replace` or
`strongest` recasting. See [object models](object_models.json) for
Identify batch size, item eligibility and knowledge. The book quotes
release and batch separately. One cast can train its Identify component
only on the first paid valid batch. A failed roll still counts. Prepared
doors earn practice only on their first valid use. Direct spells earn it
only for the matching lock state, even on a failed chance or power check.
Changing `practice` requires supplying the full default casting policy.
Cost-based awards use the appropriate payment bucket and integer ratio.
For example, actual debit 9 with numerator 1 and denominator 2 earns 4.
The training Dart cost model in [timed costs](timed_costs.json) is
`training-silence`. Changing it leaves `enemy-silence` on `silence`.

This separate file keeps the local Recall anchor after a successful arrival.

```json
{"domain":"magic.counter","path":"profiles","operation":"patch","entries":[
  {"id":"recall","value":{"value":{"action":"recall","school":"mysticism",
    "recipients":"living-self","save_modifier":0,"recall":{"consume":false}}}}
]}
```

A local arrival still needs safe placement. Combine at most one of Recall,
Identify, Create Item and Dispel Magic in an executable spell. A later name
patch cannot repair an invalid effects array. A new effect alias needs a
matching model, definition, variant and cost. Use the same registered
provider, school and supported settings across those records. Keep the
original spell ID to preserve the grant. Start a fresh session after changing
content. Old object snapshots and changed required fingerprints are incompatible.

Translate or replace `door.open.ready`, `door.lock.locked`, `recall.anchor-set`,
`identify.result` or `effects.open.prepared` using the exact token declarations
in [spellbook text](../text/spellbook.csv). For example, a loose CSV containing
the following row replaces the direct and prepared Lock success message.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,spellbook,en,door.lock.locked,replace,en,false,false,,false,Sealed by MAGIC.
```

The default English result uses the LOC profile's matching literal where
available. A translation or explicit text replacement takes precedence.
Magic flight art, size and sound use [presentation](presentation.json).
A complete flight field replaces its predecessor. Concealment profiles
keep their own `break_magic` flag. A zero-duration Silence cannot trigger it.

## Timed buffs and debuffs

`timed.json`, `timed_spells.json` and `timed_costs.json` show complete matching
models, definitions/variants/spells and costs. A timed effect uses the reserved
first-party provider `magic.timed-fortify`, `magic.timed-paralysis`,
`magic.timed-silence` or `magic.timed-free-action`, version `1.0.0`. A definition
requires `duration`; fortification also requires `magnitude`. A definition can
add `chance`, which then requires matching settings in every spell using that
definition. Settings must exactly match the declared component list. Chance uses
ordinary admission. Provider names alone do not authorize another family.

An effect model declares action, school, living-recipient rule, save adjustment,
attribute (or `none`), explicit nonnegative cap contribution, timing ID, stacking
policy, maximum duration units and warning units. Duration uses
`base + plus * floor(captured_level / per_level)`. Zero duration is an ordinary
no-effect result. Unsafe duration/magnitude rejects preparation before payment.
Cap-hidden value contributions remain active; larger capacity does not refill
resources. Loss of capacity clamps only current excess through CHAR.

Timing models declare `clock` (`calendar` or `gameplay`), `alignment` (`shared`
or `relative`), `unit_ms` (1–86400000) and `simulated` (`advance` or `freeze`).
The baseline uses globally shared 60000-game-ms rounds. Gameplay clocks require
relative alignment and calendar rate >=1 in this bounded millisecond bridge;
freeze requires relative alignment. Ordinary suspension advances neither clock.
Explicit rest/loiter advances calendar timers and gameplay timers at the locked
normal conversion rate, or preserves a declared frozen relative lifetime.
Due dispatch rounds fractional game milliseconds upward, by less than 1 ms.
Changing the normal rate while restoring an active gameplay timer requires the
original configuration until explicit timing conversion is implemented.

`extend` and `refresh` merge only a compatible caster/learned source/spell/
effect/variant/captured-level/defense result. They preserve accepted power;
extension adds lifetime, refresh keeps the later expiry. `replace` replaces that
source with new resolved power. `independent` retains separate contributions;
`strongest` selects the greatest accepted power per action/attribute, keeping
the older winner on ties. Suppressed weaker sources continue aging and may
resume without another activation. Different sources never silently merge.
The current bound is128 live contributions per recipient, with explicit ordinary
limit outcomes rather than an unbounded receipt history.

Repeated effect/variant entries are supported. Each component in the captured,
fingerprinted authored spell has its own source identity, power and lifetime;
recasting cannot merge it into a different component or replace its sibling.
Sorting the spellbook or reordering definition records does not change that
identity. Actual enemy usefulness uses the captured learned component source,
honors independent stacking and skips known recipient/chance/duration/power
no-ops. An immediate harm component is not a reason to use a `buff-self` spell.

Free Action suppresses existing Paralysis and prevents new ordinary Paralysis.
It does not cure accepted paralysis. Suppressed paralysis ages and can resume
when protection ends. Silence blocks ordinary spell readiness/release; Paralysis
blocks voluntary movement/combat while forced motion and gravity remain live.
The shared enemy API and actual AI use the same owners; `npc.spellcasting`
purposes support `buff-self` for fortification/Free Action and `harm` for supported
controls. Pure usefulness reads consume no RNG or hidden defense knowledge.

Native saves preserve current sources/power/timing and CHAR's matching applied
projection. Missing required timed state/providers or changed models fail
explicitly before outgoing-session replacement. Restore grants no fresh bonus,
payment, practice, roll or cast. In-flight effect settlement blocks capture.
Explicit coordinator removal selects current contribution IDs and releases its
assigned result; generic Dispel/Cure eligibility, periodic effects and constant
sources are outside this delivery. See the
[owner contract](../../../design_docs/development/MAGIC_TIMED_EFFECTS_CONTRACT.md).

The timed-source repair uses native payload `magic-timed-native-v2`. Older v1
timed payloads cannot reliably reconstruct independently authored components and
are rejected explicitly. Use their original compatible build/configuration or
a separately supported migration; this repair performs no silent conversion.
The [focused review](../../../design_docs/development/evidence/MAGIC-TIMED-MOD-SUPPORT-2026-12-09.md)
records authoring, enemy, HUD and native evidence. DATA model schemas and the four
first-party effect-provider versions remain unchanged.

Compact timed-effect HUD captions are limited to256 characters and show an
ellipsis when shortened; full authored spell/effect labels remain unchanged.
Attribute/cap contributions must also fit CHAR's coupled derived fatigue domain.
An unsupported incoming combination has an explicit ordinary `modifier-domain`
outcome, preserving valid sources without a permanent recovery hold. Required
custom formula/provider failures retain their technical recovery behavior.

## Add a usable healing or damage spell

Use the bundled files as shape examples. A new family alias needs three matching
records: an `effect` in definitions, a casting cost model, and a health model.
The health action must match `magic.heal-health` or `magic.damage-health` provider
version `1.0.0`; school must match the cost model. Use your own stable effect and
variant IDs. Magnitude is required; optional chance is supported. Duration and
other effect families are unavailable in these immediate executors. Setting
service-eligibility metadata does not implement spellmaking/enchanting/potions.

Add a native spell referencing those exact effect/variant IDs and complete
settings, or add/use a supported converted classic source. Repeated ordered
effects and more than three native entries are supported. Native spell IDs and
converted source IDs share the `spell`/`summary` lookup space and **must be
distinct**. Patch a source in its own domain to change its conversion; adding a
native spell with the same source ID is an error. Display labels/order do not
select identities, providers or classic mappings.

PH grants use `magic:{grants:[{spell,source,protected}]}`. `spell` can be either
a native spell ID or an exact supported classic-source ID. `source` is the stable
grant identity and `protected` controls ordinary forgetting. Required grants are
validated through MAGIC's complete candidate index before menu publication.
Unsupported/malformed components reject the complete required grant; optional
source records can remain diagnostic failures. Numeric classic legacy lookup can
be ambiguous and requires an exact source context; never choose the first match.

The existing `access` policy controls `require_spellbook` and actual ITEM template
IDs. Disabling the requirement does not create items or knowledge. Changing the
carried access item also requires a matching kit supply/construction profile and
access-template policy. Losing the item blocks access without erasing learned
entries. The delivered supply is a mundane access item. In the inventory's
Clothing & Misc tab, choose **Use** and activate the carried book to open the
learned-spell selector. Back returns to that inventory. Successful readiness
uses the existing gameplay handoff.

In `item.construction` / `profiles`, `kind: "spellbook"` declares the
`open-spellbook` default for legacy and stock profiles. Mods can set
`default_action` explicitly to `"open-spellbook"` or `"none"`. `"none"` disables
physical Use for that profile. The separate MAGIC requirement still evaluates
the actor's carried templates. Under the enabled requirement, the book selected
for Use must itself match `book_templates`. With the requirement disabled, an
eligible declared physical book still opens the selector. A remote book must
first be taken into the active character's carried inventory. A replacement
spellbook view receives the same `open()` call with the inventory as its origin.
See the [Inventory row contract](../../../design_docs/development/ITEM_EQUIPMENT_CONTRACT.md)
for capturing the current render and navigation generations in a custom view.

## Values, presentation and NPCs

Magnitude is an inclusive base draw plus an independent inclusive increase draw
times `floor(captured caster level / per_level)`. Chance is base plus increase
times that quotient, clamped to0–100, with a logical draw even at endpoints.
Positive divisors and ordered nonnegative magnitude endpoints are required.
Unsupported immediate-family settings and unsafe magnitude reject before payment.
Self mode bypasses
the numeric save; a caster in a ranged blast has no identity-only exemption.

Costs use staged RULE-018 arithmetic, live school skills, target multiplication
and the configured minimum. A model's `fixed` value supplies its basis only when
it has no scaling components. Timing fields are eligible milliseconds; delivery
dimensions are metres, speed is metres/second, and lifetime is milliseconds.
Presentation never authorizes payment, effects or RNG.

NPC payment precedence is template+spell → template → spell → default full.
The actual CHAR template must match. `full`, `positive` and `free` change payment,
while ordinary source/restriction checks still apply. The shared coordinator API
uses real grants, each actor's own captured power, actual contact and the same
health receiver. It supplies no autonomous spell selection/cadence or automatic
baseline spell grants. Current ordinary NPC innate defenses are explicitly neutral
unless overridden; no complete DFU monster immunity table is claimed.

Stock spellbook fields and controls use 259×200 logical bounds. Supported sorts are
`manual`, `name`, `cost`, with manual required. Stock effect captions occupy three
panels; additional components scroll at the authored Details width. Clicking a
panel opens scrollable parchment with the full effect label and captured settings.
The optional `fields.magicka` rectangle places the header pool; older v1 layouts
remain valid and keep their original name area without the additional header.
The required `spellbook-view-v2` replacement target set is unchanged.
Stock activation is double-click, Enter/Space or controller Confirm. There is no
visible Ready button; old `controls.ready` / `labels.ready` metadata is accepted
for compatibility and its rectangle is ignored by stock presentation. The
semantic `ready` action remains available to whole-window providers.
The `spellbook` text collection can override its declared captions/messages.
`effects.<stable-effect-id>.caption` supplies compact one/two-line text.
`effects.<id>.title` is the panel tooltip and inspection heading. Both default
to the resolved effect label. Replacing an effect record lets the replacement
label take precedence over shipped English headings. Add or replace the
matching text keys for a distinct translated or short form. The learned name
is separate. `effects.<id>.description` supplies
prose. It may reference `duration`, `chance`, `magnitude` (the disclosed scaling
strings), or `magnitude_prose` when supported, all as `:string:plain` signatures.
For example `{magnitude_prose:string:plain}` inserts the actual magnitude scaling.
Declare exactly the references used in the CSV `placeholders` column; normal
catalog validation, locale fallback and mod/loose precedence apply. Unknown or
incompatible references do not execute or invent values. Inserted labels remain
literal and never undergo recursive expansion. Generic scaling labels/templates
use the `details.*` keys. Yes and No use `labels.yes` and `labels.no`.
The compact English singular and fixed-value rules apply to shipped defaults.
Replacing a formatter keeps its numeric string arguments. Use physical newlines
inside quoted CSV values for authored breaks. Escape literal quotation marks
by doubling them. Page Up, Page Down, arrows and vertical D-pad scroll a long
parchment. The first row opens for inspection without readying a spell.

For a shipped English entry use `replace`, including newly supplied text for
attribute, resource and condition effects. Use `add` for absent locales and
keys. Keep the base locale, flags and exact typed signature. For example, to
change the price wording in a package or loose override, use

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,spellbook,en,identify.quote,replace,en,false,false,now:string:plain|batch:string:plain,false,Batch {batch:string:plain} / now {now:string:plain}
```

Use `targets.*`, `elements.*` and `casting.*` for inspection and readiness.
Use `feedback.*` for player outcomes, `encounter.*` for pacification, and
`dispel.*`, `identify.*`, `create.*` and `recall.*` for choice text. HUD
routing remains in `ui.hud`. The routine duration scales caller-specific holds.
The [compact icon policy](#compact-effect-icons) applies to both layouts.

Spell prose describes the shipped rules. Pair changes to detector colors,
eligibility, drain limits, damage coverage or survival policy with matching
text replacements. No book description grants an effect or discloses an
undiagnosed condition. See the [focused review](../../../design_docs/development/evidence/PH-SPELL-EFFECTS-DFU-FOLLOWUP-2026-12-17.md).

## Compact effect icons

Both condition families default to off. A package with capability
`data.actor-baseline-v1` can opt disclosed disease into the compact HUD.
For example, include this patch in the manifest's content list.

```json
{
  "domain": "actor.baseline", "path": "vitals", "operation": "patch",
  "entries": [{"id":"player","value":{"disease_icons":true,"poison_icons":false}}]
}
```

A loose patch with the two booleans reversed enables disclosed poison
instead. Omitted patch fields inherit the previous winner. Neither switch
grants knowledge. Hidden and waiting conditions never take a slot. Known
conditions use a generic marker. Symptomatic poison retains the generic
symptom label, including when an enemy weapon delivered it. H still shows
the Status messages. I still opens all permitted details.

For a timed effect under `magic.timed/profiles`, omit `value.spell_icon` or
set it to true to use the source spell's icon. False opts that component out
of definition art. Other surviving components can still supply the bundle's
art. A personal choice for the exact learned copy takes priority. Reset it
to follow the definition again. Identified Used powers use their referenced
spell. Held effects stay in Details. Potion and item-event profile IDs never
select spell icons. Unassigned spells, including spells from unknown
casters, use the DFU Spell Maker default (classic cell 1). This also
applies when every component declines definition art. Replace that cell
through `spellbook.icons` to change the symbol wherever it appears.
Explicit cell 0 remains valid. A diamond still indicates unavailable
assigned art or a non-spell effect without an icon.

The stock MEDIA target `spellbook.icons` uses the external ICON00I0.IMG
and ART_PAL.COL, palette index zero transparent. Number the 69 square cells
from zero across 20 columns on a 320×64 atlas. A scaled replacement keeps
the same grid. See [custom pack IDs](SPELL_ICON_PACKS.md) to add symbols.
Missing packs and unsupported source indices never select another cell.

Existing `spellbook.*` media targets provide frame/icon/symbol art and open/edit/
close sounds through the normal media resolver. Atlas layout stays69 icon cells /
five target-element rows; higher resolution replacements preserve that geometry.
The stock icon is clickable: all69 replacement-aware choices, Default and Cancel
use MAGIC's checked per-learned-entry appearance API. This is current optional
`icon` state in native knowledge v3, separate from immutable spell settings and
their compatibility fingerprint. A mod's default icon remains the resolved
definition value; Default removes the personal override. No additional icon-pack
registry or arbitrary atlas-cell identities are promised by this contract.
Picker text keys are `labels.choose_icon`, `labels.default_icon`, `labels.cancel`
and `labels.icon_number`, the last with `{index:string:plain}`.
Optional complete profile `row_colors` contains six-digit RGB strings `normal`,
`hover`, `selected`, `selected_hover`, `unaffordable` plus finite
`unaffordable_mix`0–1. The shipped DFU baseline uses yellow/orange/two reds and
75% grey blending. Legacy profiles use those defaults. Package and captured loose
precedence applies. Classic frame palette index0 is transparent; replacement PNG
alpha and opaque black are preserved. See the
[appearance/icon review](../../../design_docs/development/evidence/SPELLBOOK-APPEARANCE-ICONS-2026-12-09.md).
Successful health gains use HUD route `magic.restored`, off by default for both
immediate healing and periodic regeneration. Set that route to `routine` or
`announcement` in `ui.hud:profiles/minimal.notices.routes` to opt in. Failure
notices keep their existing routing. Small casting-hand frame indices accept the
validated numeric identities from JSON and preserve each selected inset policy.
Parchment/confirmation buttons reuse `creation.parchment` and
`creation.dialog.yes` / `.no`. Stock frame captions are reused only for the actual
baseline image, matching native rectangles and English wording; replaced images
and custom/localized controls receive explicit caption text. New review commands
and current evidence are in the
[polish ledger](../../../design_docs/development/evidence/SPELLBOOK-UI-POLISH-2026-12-09.md).

Casting hands keep the validated seven-step sequence over six source records.
Each element can supply six image-export references in `hands.images`, including
captured `@loose` exports; logical frame extents still come from the selected
classic hand file. Small-frame membership/offset is data. Diagnostics identify
the selected texture and its separate baseline geometry source. Replacing/hiding
art does not change casting. Traveling/impact sprite and audio profiles now use
`presentation.json`; see the [spell presentation contract](../../../design_docs/development/MAGIC_SPELL_PRESENTATION_CONTRACT.md)
for units, supported references, optional omission and runtime lifetime. Stock
uses all five elemental classic sequences and cast/impact sounds. Profiles can
replace images and clips through ordinary package or captured loose exports.
Flashing Reduced/Off keeps the declared steady sprite; Blood Off hides tagged
sprites live. Meshes, particles, lights and trails remain later work. Cosmetic
settings neither grant spells nor change damage, collision or payment.

Spell audio `{target}` references accept both owner-declared baseline targets
and their aliases, plus normal authored media targets. Selected target overrides
retain precedence and must have the correct media type. An unavailable optional
impact sprite is diagnosed without evicting an already-playing valid sprite.
Loose binary payloads belong under `Overrides/media/` and are referenced as
`media/<file>` by `@loose` exports. See the
[presentation mod review](../../../design_docs/development/evidence/SPELL-PRESENTATION-MOD-SUPPORT-2026-12-09.md)
and `tools/verify_spell_presentation.ps1 -Stage mod-review` for the focused package,
loose-media, accessibility, null-cue and lifetime exercise.

Whole spellbook views use the existing package-attested pre-startup factory API
and `spellbook-view-v2` signatures/targets. Select a distinct provider ID in the
profile; `stock.spellbook-v1` is reserved. The shell creates a fresh replacement
on each opening. Use the normal `spellbook` window and return success with
that layer active. A runtime factory or opening failure names the provider
and offers cancellation or the built-in selector for this opening. That retry
uses the shipped UI profile without the replacement's targeted layout or
caption edits. ITEM and MAGIC recheck the exact source. The next ordinary
opening uses the configured profile again. See the [recovery
contract](../../../design_docs/development/MAGIC_DEFINITIONS_SELECTION_CONTRACT.md).
A data file cannot load a script path, grant consent, replace
first-party health executors or register arbitrary executable effect families.
Restricted/trusted effect-provider integration remains separate qualification.

## Publication and native saves

Pre-menu package changes rebuild and validate candidates atomically. Loose inputs
are captured for the application; editing them requires restart. Actual menu entry
locks all definitions for the rest of that run, including returns to title.
Candidate reference tickets/index staging end when validation finishes. Current
owner facts and unfinished work have their documented useful lifetimes; no
completed cast/effect receipt history is retained.

Current saves require `magic-knowledge-native-v3` / `magic-casting-native-v2`.
Required spell/provider/settings and released effect-rule compatibility validate
before session replacement. Definitions include display/provenance fields in
their strict fingerprint, so some cosmetic definition edits also invalidate old
knowledge; stable IDs alone are not a migration. UI profiles and hand art use
their own presentation paths, as do `av.spells` profiles. Supported in-flight
sprites reconstruct silently; cast/impact sounds do not replay on load.
No compatibility migration or live effect replay
is supplied. Unfinished application blocks capture; supported current pools,
knowledge, book custody and released flight restore without casting again.

The maintained representative package/loose-override exercise is
`tests/magic_mod_support_cases.gd`, launched with
`tools/verify_magic_mod_support.ps1`. See the repository's
[review/evidence ledger](../../../design_docs/development/evidence/MAGIC-MOD-SUPPORT-2026-12-09.md)
for the exact verified scope and remaining gates. Comprehensive/corpus checks
and every Windows export await explicit user instruction and authorization.
# Autonomous enemy casting

`enemy_spells.json` supplies four small native immediate-health baseline spells.
NPC archetypes assign stable spell IDs; `npc.spellcasting` declares supported
purpose/usefulness and tactics. The NPC owner uses actual MAGIC affordability,
full/reduced/free payment policy, wind-up, release, recovery and delivery, then
the common elemental AV/audio observer. See the
[enemy contract](../../../design_docs/development/ENEMY_SPELLCASTING_CONTRACT.md)
and [execution/mod review evidence](../../../design_docs/development/evidence/ENEMY-SPELLCASTING-2026-12-09.md).
No additional effect or runtime scripting capability is implied.

## Periodic health

The [resource extension](../../../design_docs/development/MAGIC_RESOURCE_EFFECTS_CONTRACT.md)
also supports fatigue and magicka with explicit pool/input units. Earlier
health-only limits describe the original increment.

`regenerate-health` and `damage-health-over-time` use first-party providers
`magic.timed-regeneration` / `magic.timed-damage-over-time` 1.0.0. Both require
duration and magnitude, with all five ordinary delivery modes and supported
elements. `timed.json` supplies their replaceable family models; `timed_spells.json`
and `timed_costs.json` supply definitions, starter/enemy spells and ordinary costs.
PH grants Lesser Regeneration and Lingering Flame alongside its previous five
spells. The corresponding NPC versions remain opt-in grants.

A periodic model adds `pulse: {"interval_units":1,"magnitude":"per-tick",
"defense":"retained"}`. Interval and duration independently use the selected
timing profile's units. `magnitude` also accepts `fixed`, retaining the initial
raw magnitude. Initial intake uses the admission percentage. For later pulses
`retained` reuses it and `full-after-admission` applies full magnitude.
`save-each-pulse` requires `living-others` and checks the original source's
save permission before a current defender save. The assigned percentage
survives intake retry. Further pulses do not rerun chance or interception.
Supported stacking policies
and clock alternatives use the existing timed interface, including independent
stacks, replacement, refresh, strongest suppression and explicit simulated freeze.
Add aliases by supplying matching effect definition, model and casting cost school;
consumers dispatch by provider/action, never by the shipped effect's ID or label.

Default positive N rounds apply initially and at N−1 following shared minute
boundaries, with no cleanup payload. Extension/refresh preserves phase and power,
without another initial payload. Suppressed sources age without missed-tick
backlog. Tick magnitude uses captured caster level, not later caster stats; no
new casting payment/practice or projectile/impact replay occurs for a pulse.
Current native `magic-timed-native-v5` preserves next phase, source context and
persistent signed attribute sources. The original periodic-only v3 format is
historical;
unsupported older timed payloads or changed required profiles reject before
replacement, without guessed migration or replay. See the
[periodic owner contract](../../../design_docs/development/MAGIC_PERIODIC_EFFECTS_CONTRACT.md).

## Resource pools and paired transfer

Immediate models in `resource_health_models.json` use `magic.health` and
`magic.resource-damage`, `magic.resource-heal` or `magic.resource-transfer`.
Periodic resource models in `resource_timed_models.json` retain the existing
regeneration/damage-over-time providers. Model `pool` and `unit` must be declared
together: health/magicka use `points`; fatigue uses `display-points` (one conversion
by 64 after admission) or `internal-64`. Magnitude stays in that declared input unit
in authored settings and active periodic context. CHAR outcomes always identify
the authoritative unit. Immediate duration is unsupported.
Vitals numbers use CHAR's `fatigue_scale` for displayed fatigue, preserving
fractions down to one internal unit. Choosing an effect's `internal-64` input
changes its magnitude unit; it does not redefine the UI scale or stored pools.

A transfer additionally requires `transfer: {"numerator":1,"denominator":1,
"missing_receiver":"reject"}`. Recovery is floored `actual loss * numerator /
denominator`, capped by current same-pool receiver capacity. Supported numerator
is 0..1000 and denominator 1..1000. Baseline 1/1 uses actual settled target loss;
full receiver discards excess without weakening the target attack. Explicit
`missing_receiver:"damage-only"` is the supported alternative to baseline reject.
Receiver absence after target settlement grants no recovery and does not repeat
loss. Arbitrary cross-pool callbacks and linked fortification are unsupported.

Add matching effect definition, model, cost school and variant settings to author
a new supported resource identity. Package/loose overrides retain normal
precedence and whole-value nested patch semantics. Unknown pool/unit combinations
reject the entire candidate. `transfer-magicka` supplies the executable extension
without a claimed vanilla/starter spell; a mod may author its own spell using it.
See the [resource contract](../../../design_docs/development/MAGIC_RESOURCE_EFFECTS_CONTRACT.md)
for phase/retry, native safe-boundary and real exhaustion handoff details.

## Ordinary poison and disease

For fixed finite courses, `reexposure` also accepts `refresh` (restore at
least the declared tick count) and `accumulate` (add that many ticks).
These preserve the scheduled phase. The defaults keep their original
same-type behavior. Variable or indefinite courses reject these two options.

`condition_profiles.json`, `condition_models.json` and `condition_contacts.json`
publish the `magic.conditions` domain (`magic-conditions-v1`). A lifecycle has
stable identity, poison/disease family, actor categories/minimum level, calendar
or gameplay clock, advance/freeze simulation policy, units/alignment/onset,
cadence and finite applications or until-cured lifetime. Ordered payloads name
health/magicka/fatigue or an attribute; all ranges are inclusive. Pool units are
`points` or fatigue `internal-sixty-fourths`; explicit scale64 converts a poison
display-point draw once. The CHAR request maps that fatigue descriptor to
canonical `internal-64` with no second conversion. Pool payloads require
`healable:true`: they change ordinary resource state, without a protected loss
or source-only resource repair policy. Attribute bonuses require `healable:false` and end with
their condition; negative healable penalties use the shared source repair owner.

An exposure model declares weighted eligible lifecycle candidates and one binary
save type; positive retained resistance admits the full lifecycle. Its matching
effect definition and cost must agree with `magic.condition-poison` or
`magic.condition-disease`. Cures use `magic.condition-cure-poison` or
`magic.condition-cure-disease`, ordinary Chance, and a profile selector (empty
means all eligible ordinary conditions in that family). New stable IDs and labels
need no classic enum slot. Unsupported schema/timing/unit combinations reject
the candidate; absent required profiles never silently become another illness.

Same-profile default exposure is redundant during waiting, active and residual
phases. Independent instances and replacement are explicit alternatives; dose
accumulation/refresh and coating delivery are unsupported. Knowledge declares
hidden/symptomatic/identified initial state, symptom text and tick identification.
Getters never roll progression or diagnose hidden incubation.
Stock ordinary diseases identify on the first daily tick. A hidden condition
discloses no name, description or countdown. The daily HUD uses
`knowledge.symptoms` and the existing generic feedback localization.
For an active identified condition, optional `knowledge.status_record` selects
a classic TEXT.RSC description for Status and character sheet Health. Supply
an integer 0–65534. The stock diseases use 100–116 in DFU order. Only plain
single-variant text with centered, left or ordinary line breaks is supported.
Missing or unsupported paragraphs fall back to the known label, symptoms and
treatment message. Unidentified symptoms retain their generic family caption.

To translate a diagnosis, add `condition.<profile-id>` in the `status`
text catalog with no placeholders. For example, `condition.disease-plague`
overrides the Plague paragraph. The catalog wins before classic text.
When replacing a disease, update its description as well, or omit the
selector to use your own label and symptoms. Keep each paragraph within
1,000 characters. See [the comparison](../../../design_docs/development/evidence/DISEASE-STATUS-2026-12-19.md).

The daily `tick_roll` is shared by all channels of one disease. Each
payload multiplies it by its own inclusive `roll` and `scale`. Stock
diseases use `[1,1]` and scale 1 throughout. For independent damage
per target, use a fixed `[1,1]` tick and varying payload ranges.

Replacement removes the matching old condition's sources before starting its new
declared onset. Removing a masking drug bonus can expose real zero fatigue
capacity. If that removal confirms player death, the paid delivery finishes its
terminal cleanup without admitting a new condition or drawing onset/count values.

Contact records bind a physical phase ID to an exposure model. COMBAT owns the
actual monster strike, positive-D0 qualification and activation chance; MAGIC owns
the binary save and lifecycle. Explicit poison/disease save types both use DFU's
compound DiseaseOrPoison ward (native `poison`) once before the binary save;
visual spell element does not replace that classification. Physical contacts
cannot use a spell-only save type and never invoke absorption/reflection.
Rat5% and giant bat2% use DFU's ordinary disease
list B. Zombie/mummy lists are retained for future adapters; no new archetype or
transformation mechanism is implied. All baseline source choices and intentional
differences are recorded per entry. Native `ordinary-conditions-native-v1`
requires current matching profiles/contact mappings and timed v5 source links.
Native links also require attribute targets, damage/bonus kinds and repair
permissions declared by that exact lifecycle. Waiting conditions have no applied
sources; residue has no positive bonus. Duplicate merged-source rows and remaining
amounts above the declared maximum for completed phases reject. Validation uses
current source state and the phase cursor; no past-roll history is required.
See the [condition contract](../../../design_docs/development/MAGIC_CONDITIONS_CONTRACT.md).

## Persistent attribute damage and repair

`attribute_models.json` publishes `magic.attribute` profiles (`magic-attribute-v1`)
for `drain-attribute`, `heal-attribute` and `transfer-attribute`, paired with
`attribute_spells.json` and `attribute_costs.json`. A model explicitly names the
attribute, school, recipients, save modifier, `healable`, `ordinary_limit`,
`dispellable` and `repair_order` (`oldest` or `newest`). Nested patches replace
the whole value; preserve required fields. New effect identities require matching
executable provider, model and cost school. Unknown fields/attributes or a reserved
provider without its model reject the complete candidate.

Default ordinary drain persists until repair/removal and caps combined ordinary
damage at permanent minus one. `ordinary_limit:false` permits source-owned
condition-like penalties within CHAR's safe domains. Repair consumes only
eligible negative contributions, never positive bonuses or permanent values.
Transfer uses actual newly admitted target damage as a matching-attribute repair
budget for its living caster; healthy casters receive no bonus. Different entries
retain their own source/application order, including repeated effects in one
authored spell, while Dispel groups their shared cast bundle. Explicit protected
entries and condition-owned causes survive ordinary Dispel.

Current source/aggregate-domain limits settle as ordinary zero addition with
existing state intact; at most 128 contributions per actor are supported.
Repair/removal frees source space. Current timed and signed attribute rows are
published coherently through CHAR, including derived capacity clamps without
refill. Native v5 requires current matching models and source provenance, with
no implicit migration or replay. One mod-only `transfer-attribute` variant
supports temporary Agility from an enemy to the player. Use `living-others`,
`healable: false` and `dispellable: false`. For example supply this field
on the attribute model, with 1–1440 minutes and 1–100 metres.

```json
{"link":{"clock":"calendar","endpoints":"player-from-enemy","range":"admission",
 "end":"deadline-or-endpoint","budget":"equal","source":"released",
 "power":"after-defense","pause":"freeze","transition":"while-resident",
 "minutes":1,"metres":12}}
```

Both endpoints must support the same amount after defense. Neither receives
permanent attribute changes. See the installed example in
[magic_resource_cases.gd](../../tests/magic_resource_cases.gd) and the
[attribute contract](../../../design_docs/development/MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md).

NPC usefulness ignores zero-maximum attribute damage, transfer and repair entries.
Weighted condition usefulness considers each candidate's actual actor/level
eligibility before its matching policy. These read-only queries perform no saving
throws or payload draws; a different ineligible candidate cannot justify repeatedly
casting an otherwise redundant illness.

## Player exhaustion policy

`content/actors/resource_consequences.json` publishes the required `default`
record. `threat` contains `near_metres`, `aware_metres` and `pursuit` for the
exhaustion-specific real NPC query; `environment` selects supported `light` or
`darkness` recovery context. Supply the complete nested `threat` object when
patching it. Actual recovery uses the published CHAR recovery definitions and
current pools/capacities. Rest vetoes do not make a safe collapse lethal.

`npc_depletion` currently accepts only `unsupported`. Smaller NPC fatigue losses
remain supported, but neither a different string nor a data-only package can
enable NPC collapse/death/recovery behavior. Such an extension requires a real
owner adapter with consequence, lifetime and persistence qualification. Current
SAVE rejects unfinished player collapse/incapacity. See the
[consequence contract](../../../design_docs/development/MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md)
and [independent review/repair evidence](../../../design_docs/development/evidence/MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md).

## IMP-058 · Interception and continuation

Use a normal enabled package with `data.magic-counter-v1` and/or
`data.magic-timed-v1` capabilities. Ship a complete nested `value`
when patching a profile. A top-level `provenance` patch preserves the
prior value, its effective rules and its responsibility for invalid
references. Keep dependencies explicit. Loose files load last. Restart
after changes. Locked sessions retain their published providers.

This example replaces the default policy body. It uses a fixed quote of
nine points and a partial refund. Delete optional fields to return to
their defaults.

```json
{
  "domain": "magic.counter",
  "path": "profiles",
  "operation": "patch",
  "entries": [{
    "id": "default",
    "value": {
      "value": {
        "order": ["reflection", "resistance", "absorption"],
        "reflection_limit": 1,
        "permissions": {"fortify-strength": {"reflection": false}},
        "sources": {"item": {"chance": false}},
        "source_order": ["persistent", "career", "ward"],
        "absorption": {
          "schools": ["destruction"], "self": true,
          "value": 9, "capacity": "partial", "refund": "debit"
        },
        "physical_return": {"speed": 8, "radius": 0.05, "lifetime_ms": 6000}
      }
    }
  }]
}
```

- `order` is unique and includes absorption and reflection. Legacy
  two-stage orders append resistance. Source order is a nonempty unique
  subset of `ward`, `career`, `persistent`, in that order by default.
  The first success wins. A rolled ward and an absorbing item are separate.
- Each known effect ID in `permissions` or origin in `sources` may disable
  any of `chance`, `save`, `immunity`, `absorption`, `reflection`,
  `resistance` independently. Use booleans. Omitted gates allow ordinary
  processing. Either denial wins. Origins are `spell`, `item`, `contact`,
  `potion`, `trap`. Existing recipe permissions, applicability, living
  targets, free action, elemental protection and physical intake still
  apply. Free casting confers no bypass. Caster-only spells skip ordinary
  saves and Spell Resistance. A blast including its caster keeps its mode.
- On a timed ward keep `counter.schools` and `counter.self`. Optional
  `sources` and `effects` narrow it before ranking. `scaling` can be
  `defender` (default absorption) or `captured` (default reflection and
  resistance). Use the actual defender level or the retained power.
  An on-cast Chance draws once even at 0 or 100. A defensive Chance
  component describes strength. Special actions keep their own decision.
- `absorption` is optional. If provided include all five fields. School
  and self eligibility also respect the selected ward. `normal` quotes
  one component at the target's current skill, target multiplier and
  minimum. A fixed value is an integer from 1 to 1,000,000,000.
  `full` needs the entire amount before rolling. `partial` needs some
  room and available budget. `cancel` also intercepts at zero recovery.
  `debit` caps self recovery across all contacts and returns at the
  original payment, zero for a free cast. Only explicit `uncapped`
  removes that debit cap. CHAR still bounds recovery.
- Reflection limit is 0–16. Omit `physical_return` for direct response.
  With a profile use positive checked flight settings in metres,
  metres per second and milliseconds. Radius 0.001–4, speed 0.01–500,
  lifetime 1–60,000. Aim once at the prior sender.
  First intervening contact dissipates the component. No splash or
  extra payment. Same-location save retains only unfinished local work.
- In `magic.timed`, keep a supported clock ID in `timing`. To allow
  old active rounds when switching a model to `calendar-seconds`,
  set `"continue_from":["rounds"]` on its complete value. Keep the
  original timing profile available and unchanged. No other behavior
  may change. Existing effects finish under their saved timing and
  new casts use the current clock. No conversion is implemented.
  Independent, strongest, replace, refresh and extend remain separate.
  Extension consumes oldest first. Refresh clocks run concurrently.
  Details list the surviving portions of a merged timer. Adjacent
  extension samples from one field share an owner. A merged timer can
  retain up to 128 live portions. Refusing a further distinct portion
  leaves the existing timer and charge unchanged.
  Dispel removes the chosen bundle's remaining share. Equipment uses
  the actual unit and slot. Its maintenance runs even while suppressed.
- Use `warning_units` in the model's own units. Zero disables warnings.
  A `data.actor-baseline-v1` patch of `actor.baseline`, path `vitals`,
  ID `player`, can set `"blink":true`. The stock compact warning then
  alternates every 250 ms during simulation. Paused icons and details
  stay readable. Translate `effects.*` tokens in the `hud` catalog.
  Fallback icons have no gameplay significance.

See [targeted fixtures and limits](../../../design_docs/development/evidence/IMP-058-DELIVERY-2026-12-28.md).
