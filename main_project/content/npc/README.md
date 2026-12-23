# Bounded NPC course baseline

## Generated dungeons, 2026-12-23

[Classic dungeon records](classic_dungeons.json) extend the shared
`npc.archetypes` catalog. Patch the winning `population` record to
change the ordered candidates for a dungeon type. Type 2 retains the
Human Stronghold rules below. Type 19 supplies the underwater table.
[Site rules](../scenarios/DUNGEON_CROSSINGS.md#automatic-classic-dungeons)
map the numeric fixed-enemy IDs and select the population tables.
A patch can also select a different profile for one site.

Follow a stable archetype such as `dungeon-lich` to its body, loadout,
visual, movement, physical, attack, corpse and spell entries. Update
related definitions together. The five `-submerged` actors have separate
body records for their medium. A submerged actor needs a registered
water volume containing its capsule. Keep explicit supported spell IDs
and reference the NPC tactical purpose for each grant. Loot uses the
[existing matrices and supplements](../items/LOOT_PROVENANCE.md).
Original data, mappings and limits are in the
[dungeon evidence](../../../design_docs/development/evidence/M3-DUNGEON-MECHANICS-2026-12-23.md).

### Creature strikes and the Seducer

A monster's `strike` in [physical combat](../combat/physical.json)
selects a phase. Set it to `none` to disable the hook. The phase owns
frequency and must use the monster route and `magic.condition-contact-v1`.
The same ID in [MAGIC contacts](../magic/condition_contacts.json) binds
exactly one of the following fields.

| Contact field | Stock behavior |
| --- | --- |
| `model` | Zombie and Mummy use the existing disease list C models. Their strike chances are 2% and 5% per positive component. |
| `paralysis_spell` | Spider and Giant Scorpion deliver `classic-spell-061` (legacy 66) to the struck actor. The replacement must be a touch spell with one timed paralysis effect. Incumbent paralysis prevents another cast. |
| `fatigue_per_damage` | Lamia and Nymph drain two displayed points per point of positive physical damage before health limits. The accepted integer range is 1–64. CHAR uses 64 internal units per displayed point. |

The Seducer has Transfer Health and Energy Leech. Its
[`seducer-wings` movement policy](movement.json) requires a dry ground
body, flight probes and a compatible [visual profile](classic_visuals.json).
In `wings`, `target_ns` counts time targeting the player (1–600 billion ns).
Being hurt while targeting the player skips the wait. `transition_ns`
runs the change once (1–60 billion ns). The three single-direction states
are `transform`, `winged` and `winged-attack`. NPC determines the transition
duration, AV samples the transition by normalized progress, and COMBAT
controls the attack. A fourth single-direction state `winged-cast` may
supply a separate spell sequence. To distinguish the final corpse, set
`corpse_form.winged_variant` to an ID in the selected [corpse policy](../combat/m2_corpses.json)
variant map. The stock Seducer uses TEXTURE.400 record 5 after the
change and record 6 otherwise. Choose a regular ground movement profile to disable
the change. Patches to nested records replace those fields together.
See the [follow-up evidence](../../../design_docs/development/evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).

## One-use weapon poison, 2026-12-21

[Outfits](outfits.json) includes a loadout map and reusable policies.
`starting-weapon-coatings.loadouts` associates a **loadout ID** with
a policy ID. Only a successfully equipped right-hand melee weapon
(including a two-handed weapon) from the initial grants qualifies. This
happens once after setup for fixed, random and ambient actors. A shared
outfit alone grants nothing. For example, Orc qualifies and Shaman does
not. A later equip, replacement, bow or arrow never receives a roll.

For a guaranteed test at player level two or higher, put this manifest in
`Mods/Coatings/mod.json` under the configured mod root.

```json
{"manifest_version":1,"id":"poison.review","name":"Fixture poison.review",
 "version":"1.0.0","capabilities":["data.npc-archetypes-v1"],"content":["weapons.json"]}
```

Save this alongside it as `weapons.json`, enable the package before
publication and enter a fresh visit.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"ordinary-weapon-poison","value":{"chance":100,"pool":["inflict-poison-nux-vomica"]}}
]}
```

For a different winner put the next file at `Overrides/weapons.json`.
The later loose patch keeps the package's chance. Restart to republish.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"ordinary-weapon-poison","value":{
    "trigger":"critical-melee","consume":"admission",
    "pool":["inflict-poison-sursum","inflict-poison-somnalius","inflict-poison-moonseed",
            "inflict-poison-sursum","inflict-poison-moonseed","inflict-poison-somnalius",
            "inflict-poison-sursum","inflict-poison-sursum","inflict-poison-sursum"]}}
]}
```

* `minimum_level` is an inclusive integer from 1 to 1,000,000 using the
  captured player level. `chance` is an integer from 0 to 100. Zero
  disables both draws. The stock minimum level is 2. The Assassin chance
  is 60%, while other eligible loadouts use 5%. A successful roll selects one
  of 1–256 ordered positions uniformly. Duplicates give extra weight.
  The shipped eight are the specific exposures for IDs 128–135. The
  expanded example includes Sursum outside that range.
* `positive-melee` uses positive final weapon damage before health limits.
  `critical-melee` also requires a critical. `attempt` spends on any
  settled attempt, including resistance, immunity and redundancy.
  `admission` spends on actual admission only. Neither spends on
  technical failure. NPC fatigue depletion remains unsupported.
* A patch replaces the whole named field, including a pool or loadout
  map. To remove individual routes copy the map and omit those keys.
  An empty map disables all. To give one loadout different rules add a
  complete `coating` record under a new ID using the shipped schema,
  then route that loadout to it. Use an equipped layout and stable
  [MAGIC model IDs](../magic/condition_models.json) with one poison profile,
  poison save and living-any or living-others recipients. No script,
  arbitrary per-unit metadata or changes to shared spell definitions are
  required. Normal DATA validation, diagnostics and content locks apply.
* A recovery or load keeps an existing dose on that exact possession.
  Retain its policy, selected pool member, trigger, consumption rule and
  effective model with its profile. Reordering or changing the chance
  never rerolls an existing weapon. Removing required bindings may block
  a save from loading. A delivered illness separately needs its original
  effect and profile. See the [focused review](../../../design_docs/development/evidence/PH-08-14-WEAPON-POISON-2026-12-21.md).

## Privateer's Hold openings and returns, 2026-12-21

The 25 [fixed actors](../../../design_docs/development/evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md)
keep their original markers. The 17 random markers use
[ground-melee-baseline](caster_population.json). **Alternate Random Enemy
Selection** in Settings defaults off. The level 1 dry HumanStronghold
slots for LocationId 50050 then give flags 1–6 Rogue, Rat, Rogue,
Archer, Rat and Grizzly Bear. Enable the option for an independent 1 in 6
chance of Warrior, Rogue, Rat, Grizzly Bear, Archer or Nightblade at each
marker. See the [setting and mod checks](../../../design_docs/development/evidence/PH-ENEMY-SELECTION-SETTING-2026-12-19.md).
Leveling, changing the setting and loading a save preserve the current
assignment. Leave through the exit arch and return to use the earned level.
Keep the same resolved content when continuing a save. The
[marker rules](../../../design_docs/development/DUNGEON_POPULATION_CONTRACT.md#new-dry-visits-2026-12-21)
and [rest table](../time/rest.json) are independent.

### Ordered level table

Use `data.npc-archetypes-v1` for a package and list the patch file in
`content`. Or put this JSON in a new file under `Overrides/` and restart.
The following [tested example](../../../design_docs/development/evidence/PH-07-21-RETURN-SELECTION-2026-12-21.md)
adds Thief at position 10, moves Vampire to 18 and puts Nightblade at 19.
With the stock seed and the option off, the flag 3 marker becomes a
Nightblade on a level 16 return. The opening stays the same.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"ground-melee-baseline","value":{
    "candidates":[
      "dungeon-warrior", "dungeon-rogue", "dungeon-rat", "dungeon-grizzly-bear", "dungeon-archer",
      "dungeon-nightblade", "dungeon-bat", "dungeon-spellsword", "dungeon-centaur", "dungeon-knight",
      "dungeon-thief", "dungeon-rogue", "dungeon-barbarian", "dungeon-orc-warlord", "dungeon-archer",
      "dungeon-wraith", "dungeon-spellsword", "dungeon-orc-shaman", "dungeon-vampire", "dungeon-nightblade"
    ]
  }}
]}
```

* Give exactly 20 IDs in zero-based order with `correlation` set to
  `source` or inherited from stock. Repeats are positional weights.
  Replace the whole array. A later loose array wins over a package.
* The shipped `classic_candidates` value `{"location_id":50050}` binds
  the classic branch. A columns-only edit preserves that seed. Change
  the unsigned 16-bit ID to reseed only the default branch. A seed
  requires an ordered pool. Never supply hand-authored level ranges.
* To replace just the default branch with fixed flags, set
  `classic_candidates` to six `{"flag":1,"archetype":"dungeon-rogue"}`
  style entries. Bind 1–6 once each using members of the pool. This
  also works on weighted independent pools. Supplying `[]` removes the
  default branch, so either checkbox state uses the primary policy.
* Legacy candidates replace both branches at every level unless the
  same patch supplies classic bindings. A correlation-only patch on the
  ordered form uses its first six positions as the old level-independent
  weighted pool. Column edits clear an inherited six-flag map. Resupply
  that map if needed. A provenance-only patch preserves both branches.
  All 20 positions require compatible ordinary dry actors even if a
  player is still at level 1. A blocked required placement refuses entry.

### Legacy weighted pools and flag maps

Replace the whole `candidates` array. A weighted pool takes 1–32 distinct
archetypes with integer weights from 1 through 1,000,000. This example makes
a Rogue three times as likely as a Nightblade on each independent draw.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"ground-melee-baseline","value":{"correlation":"source","candidates":[
    {"archetype":"dungeon-rogue","weight":3},
    {"archetype":"dungeon-nightblade","weight":1}
  ]}}
]}
```

Set `correlation` to `classic-flags` with weights for a shared roll per
flag. For fixed assignments use that policy with a complete array of
`{"flag":1,"archetype":"dungeon-rogue"}` entries. Give each enabled
positive flag its own binding (1–255). Zero requires all six indices 1–6.
Mixed arrays, duplicate flags, missing bindings, explicitly independent
flag maps and unsupported candidates reject the publication.

The [Nightblade package](../../tests/fixtures/StrongholdNightblade/mod.json)
uses [reverse-order bindings](../../tests/fixtures/StrongholdNightblade/population.json).
It sets flags 1–6 to Rogue, Rat, Nightblade, Archer, Rat and Grizzly Bear.
Change flag 3 to Rogue for the DFU default opening at dungeon
LocationId 50050. Older mapped patches that omit `correlation` still
select `classic-flags`. A weights-only patch inherits the current policy.
For a new package, state the desired policy explicitly.

[stronghold.json](stronghold.json) defines Warrior, Rogue, Grizzly Bear,
Nightblade and the [seven higher-level ambient types](../../../design_docs/development/evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md).
The Warrior uses a separate [male profile](warrior_visuals.json),
[attack sequences](../combat/enemy_attacks.json) and [ordinary loot](../items/loot.json).
Nightblade and Spellsword start with Ice Bolt and Ice Storm and use
all seven class tiers. At assigned level L the zero-based tier is
min(6, floor(L / 3)).
As in DFU, an eligible bow takes precedence. A mod can put `ranged`
ahead of `bow` in tactics to favor magic. Patching `stock-caster`
affects all of its users. Add a named tactics record and point only
the Nightblade at it for individual changes. Shorter tier arrays clamp
to their final tier.

Patch `time.rest:policies#dungeon` at `encounters.tables.2` for a weighted
list. Slots 7 and 16 both select `dungeon-spellsword`. Patch its full
`spells` object in `npc.archetypes:catalog` for a different progression.
Provide a supported purpose in `npc.spellcasting:profiles` for every
spell and a valid cost and effect provider for every component. To give
the caster a fixed weapon, patch `dungeon-spellsword-loadout` with
`quality` set to `fixed` and a complete fixed `entries` list. The
[disposable example](../../tests/ph_ambient_roster_cases.gd) uses a
silver claymore and Sleep. Restart to republish after external changes.

Knight and Barbarian share the Warrior's male image archive and attack
timelines. Their profiles and careers are independent. Wraith uses
`spectral-flight` with zero classic weight and knockback disabled.
Optional profile flags `spectral` and `no_shadow` control palette
conversion of classic images and shadow casting independently. External
media providers supply their own pixels. Do not enable knockback for a
weightless body or assign a ground policy to a flying body.

## Public enemy types, 2026-12-16

`public_name` is an optional single-line archetype label (1–96 characters).
The named stock PH and encounter records use the English DFU 1.1.1 mobile
names resolved by `TextManager.GetLocalizedEnemyName` from
`Internal_Strings.csv` under the [DFU MIT license](DFU_LICENSE.txt).
These are public types. Class and watch corpses are anonymous. Mods can
replace the type and the `move.interactions` sight templates independently.
An omitted name preserves generic disclosure. No name comes from an actor
key, an inventory or an inferred visual.

## Autonomous caster baseline, 2026-12-19

The [enemy report](../../../design_docs/development/evidence/PH-ENEMY-CONSISTENCY-2026-12-19.md)
lists the eight DFU recipes, source indices and cost schedules.
`casters.json` assigns Imp 006, 009, 027, 041 and Shaman 005, 006, 020,
023, 029 in source order. These suffixes belong to the stable
`classic-spell-NNN` IDs. They are not the classic index field.
Neither caster knows a heal. The old demonstration spells are still
available for custom grants. The Orc Shaman appears at column 17 in
both dry tables. Mods can replace those positions independently.

A package with `data.npc-archetypes-v1` can give just the Shaman the
reusable heal and Shock Touch with the following patch.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"dungeon-orc-shaman","value":{"spells":{"mode":"explicit",
    "entries":["enemy-lesser-heal","enemy-shock-touch"],"tiers":[]}}}
]}
```

To remove casting, set `spellcasting` to `none` and clear the explicit
entries together. A bow user still needs its tactics policy.
See [outfits](outfits.json) and the
[construction contract](../../../design_docs/development/NPC_CONSTRUCTION_CONTRACT.md)
for weighted equipment choices. Use the complete slots array when
patching a variant. Movement `speed` alone requests a fixed pace.
Include `speed_per_point` to keep live Speed scaling.

PH also enables its three guarded fixed Imp markers using that supported native
baseline. The existing relevance bands explicitly include both caster types.
Random markers declare a +0.4m flying-centre offset for the Imp capsule; fixed
Imps use their original marker centres. Raw classic guards/parameters remain
intact, and every required placement must pass real full-body clearance.

Optional `states.cast` art is phase-driven by actual MAGIC. Imp uses primary
attack fallback; `casting_visuals.json` adds the Shaman's special casting sequence
using already declared records20–24. `caster_images.json` declares Imp remains.
Gameplay is never inferred from these visual IDs.

See [the owner/mod/native contract](../../../design_docs/development/ENEMY_SPELLCASTING_CONTRACT.md)
and [the focused evidence and separate mod review](../../../design_docs/development/evidence/ENEMY-SPELLCASTING-2026-12-09.md).
Use `patch` for named record edits; `replace` replaces the complete resource.
Assigned spells require a supported purpose and real MAGIC utility and effect
providers.

With `data.npc-spellcasting-v1`, this example gives self spells priority and
independent odds while leaving close spells on the melee timer.

```json
{"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[
  {"id":"stock-caster","value":{"order":["self","bow","ranged","close","melee"],
    "melee_cooldown":["close"],"self":{"odds":{"numerator":1,"denominator":16}}}}
]}
```

Keep all nested fields when replacing a nested policy object except for
the field-wise `selection` patch described below. `order` is a unique
subset of the five categories above. Keep `bow` for Archer, Thief, Warrior, Rogue and Nightblade when
patching this shared policy. A `melee` entry ends spell preference.
Omitting `melee` disables physical fallback for that caster.

Stock `melee_cooldown` is `["close","self"]`. Each listed category waits for
and restarts the same actor's melee timer. `close` covers touch and
caster-centered areas. `self` covers caster-only spells. Use either once,
both once or `[]` for independent chances. Omitting this field on a complete
v1 record also keeps independent chances. Patching only other fields
preserves the current list. Stock close and self odds are now 1/1. To recover
the earlier behavior, set both to 1/16, clear the list and use uniform selection. Duration follows
the actor's `combat.enemy-attacks` profile and player level and Reflex setting.
Ranged spells and bows always use their separate chances.

## Tactical preferences

The optional `selection` policy on a tactics record and optional spell
`weight` and `preference` fields use `data.npc-spellcasting-v1`. No new
capability is required. This patch changes the stock melee share to 60%
and removes the situational bonus on Shield while doubling its base weight.

```json
{"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[
  {"id":"stock-caster","value":{"selection":{"melee_percent":60}}},
  {"id":"classic-spell-020","value":{"weight":2,"preference":"none"}}
]}
```

To affect just one archetype, copy the complete tactics record under your
own ID and patch that archetype's `spellcasting` ID. The stock policy is
shared. Weights belong to spell-purpose records keyed by stable spell ID.

| Field | Allowed values and behavior |
| --- | --- |
| `selection.mode` | `enhanced` uses these preferences with Enhanced Combat AI, `weighted` uses them in both modes. A complete `{"mode":"uniform"}` or a legacy record with no selection uses the original uniform priorities. |
| `emergency_below`, `critical_below` | Integer health percentages 0–100, strictly below. Critical cannot exceed emergency. Zero disables that threshold. |
| `critical_multiplier`, `defense_multiplier` | Integers 1–100 for immediate healing at critical health and matching defensive benefits. |
| `near_metres` | 0–256 metres, inclusive. Used for situational weights only. |
| `reserve_magicka` | 0–1,000,000,000 points. With an assigned and reachable heal, paid non-heals must leave this much. Zero disables conservation. |
| `melee_percent` | Integer 0–100. Physical share when close magic and melee are both available. COMBAT still checks Speed. |
| Spell `weight` | Integer 1–1000, default 1. The first qualifying group uses these relative weights. |
| Spell `preference` | `none` clears a bonus. `heal-self` accepts `immediate`. `buff-self` accepts `near`, `approach`, `physical`, `spell` or `fire`. |

For `enhanced` or `weighted` supply all seven tuning values when adding
a complete policy or enabling weighting on a uniform one. Patching an
existing weighted policy merges named selection fields. Switching to
uniform drops all tuning values. The [owner contract](../../../design_docs/development/ENEMY_SPELLCASTING_CONTRACT.md#tactical-selection)
explains when a defense competes with a close attack, how urgent healing
affects priority and how current sight constrains threat information.

`opportunity_ns` is eligible simulation nanoseconds (1ms–1s). Odds are exact
integer numerator/denominator, including numerator0. Ranged metre bounds and
horizontal yaw are strict. Lead uses accepted observations only, capped by the
validated seconds/metres/metres-per-second profile. Movement multiplier applies
to `slow`; `free` and `stop` have their ordinary mode semantics. `ally_risk` can
withhold visible blockers or permit that tactical risk; it never removes actual
physical collision from released spells.

New spell IDs need matching `kind:"spell"` purpose rows and complete real MAGIC
definitions/models. Purpose is `harm`, `buff-self` or `heal-self` with `below_percent`1–100
and `missing_health`≥1. Every assigned class tier is checked, including tiers the
current actor is not using. Changed names/order do not change stable spell IDs.
Whole-resource replacement must retain other referenced policies/purposes.
Packages and loose overrides use normal precedence; editing files after menu
publication requires a restart and cannot change a locked live session. Native
SAVE checks required policy/knowledge compatibility and does not replay grants.

## PH-07/08 P2 ordinary flying bat

`dungeon_enemies.json` additionally publishes mobile 3's replaceable ordinary
archetype/body/empty loadout. Full body is 1.6 m /radius .4 m; `movement.json`
uses dry air movement with a bounded .4 m x6 vertical search and false opening/
bashing. `flying_visuals.json` adds existing AV voice clips124/125/126 to the
already declared classic bat art. `relevance.json` includes this archetype in the
existing population bands.

DFU 1.1.1 mappings are MIT under [DFU_LICENSE.txt](DFU_LICENSE.txt). Career
ENEMY003.CFG and classic pixels/sounds remain external Bethesda data. Native
marker-centre placement, local full-capsule detours, centre-origin bounded corpse
settlement are explicit project choices. Bat disease now resolves through the
COMBAT contact hook and MAGIC saves. See the
[source trace](../../../design_docs/development/evidence/PH-07-P2-DFU-TRACE-2026-12-07.md)
for exact hashes, values and limits; no original-executable parity is claimed.

Increment 2 adds `sensing.json`, a project-authored, validated replaceable policy,
and explicit `sensing:"stock"` references on the four course archetypes. Existing
archetypes-v1 additions without this new field use DATA's labelled legacy stock
mapping. Ranges, scale, hearing uncertainty, cadence, scoring, eligibility,
pursuit and prediction limits are documented in the
[sensing contract](../../../design_docs/development/NPC_SENSING_CONTRACT.md).
No DFU source was copied for this extension; existing DFU MIT attribution below
remains applicable to source-informed baselines. No new dependency was added.

`archetypes.json` supplies six project-authored, replaceable construction records:
one humanoid body, one explicitly empty loadout and four course profiles.
These are not a completed classic monster or class catalog.

The course monster's health bounds 9–16 and base armor 6 are informed by the Rat
entry in the read-only pinned DFU `Assets/Scripts/Utility/EnemyBasics.cs`.
Its humanoid body, uniform attributes, class HP parameter and course identity are
deliberate project-authored choices; it is not a rat recreation. Watch bonus,
class-health, baseline-skill and spell-setup formulas follow approved NPC-005 and
RULE-019 decisions. No original-executable comparison or vanilla parity is claimed.

DFU source notice: Copyright (C) 2009–2023 Daggerfall Workshop; Gavin Clayton and
contributors; MIT License. No DFU source code, sprites or raw data payload is
included in this catalog. Existing imported ITEM/LOC resources retain their
existing notices. No new library or runtime dependency is introduced.

Schema, supported bounds, owner interfaces, spell metadata limits, provenance
and deferred native SAVE/live-gameplay gates are in
[the NPC contract](../../../design_docs/development/NPC_CONSTRUCTION_CONTRACT.md).

## Enemy appearance follow-up

`archetypes.json` contains synthetic course gameplay definitions. Its explicit
`visual` references are representative art choices, not canonical species stats
or equipment inferred from labels/body dimensions.

`visuals.json` contains project-authored image/profile declarations derived from
read-only classic TEXTURE headers and DFU's MIT-licensed state/orientation/first
attack-sequence metadata. Attribution: [DFU_LICENSE.txt](DFU_LICENSE.txt).
Classic pixels remain external Bethesda game content and are not distributed
here. Each declaration records source archive SHA-256 and mapping provenance.

See the [enemy presentation contract](../../../design_docs/development/ENEMY_PRESENTATION_CONTRACT.md)
for frame mapping, scale, palette, deliberate timing/death differences,
replacement schemas, ownership, compatibility and unsupported forms.
