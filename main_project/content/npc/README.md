# Bounded NPC course baseline

## Privateer's Hold level 1 opening, 2026-12-19

The active `ground-melee-baseline` in [caster_population.json](caster_population.json)
assigns flags 1–6 to Rogue, Rat, Rogue, Archer, Rat and Grizzly Bear.
The 25 fixed and 17 dry random sources give 14 Rats, 6 Giant Bats, 6 Archers,
4 Rogues, 3 Thieves, 3 Imps, 3 Skeletal Warriors, 2 Grizzly Bears and 1 Orc.
See [all 42 markers and source evidence](../../../design_docs/development/evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md).
Rest encounters remain separate.

[stronghold.json](stronghold.json) supplies the two new opening types and
`dungeon-nightblade` for optional use. No shipped selector requests it.
The [Nightblade example](../../tests/fixtures/StrongholdNightblade/mod.json)
is a complete data-only package. To try it, copy the **StrongholdNightblade**
folder with both JSON files into the active profile's Mods directory, enable
`stronghold.nightblade` before starting a new game and enter PH. It changes
only flag 3, the Rogue at B0000006.RDB record 054. Both bears remain.
Removing the mod restores the default for a new session. Preserve the same
content and enabled packages when continuing a save.

Use `data.npc-archetypes-v1` to patch the complete `candidates` array.
The [example patch](../../tests/fixtures/StrongholdNightblade/population.json)
lists flags in reverse order to show that explicit flag numbers own the
mapping. Use distinct integer flags 1–255, with complete coverage of all
enabled markers. A raw zero marker needs all six fallback flags. To use
a weighted pool again, replace that array with entries like these.

```json
{"domain":"npc.archetypes","path":"catalog","operation":"patch","entries":[
  {"id":"ground-melee-baseline","value":{"candidates":[
    {"archetype":"dungeon-rogue","weight":3},
    {"archetype":"dungeon-nightblade","weight":1}
  ]}}
]}
```

Under `classic-flags` the first weighted draw at an index is shared by
its other sources. Use `correlation: "source"` with weights for individual
draws. Mixed arrays and missing mapped flags fail publication.

The Nightblade knows the opening class tier of Ice Bolt and Ice Storm.
As in DFU, an eligible bow takes precedence. A mod can put `ranged`
ahead of `bow` in tactics to favor magic. Patching `stock-caster`
affects all of its users. Add a named tactics record and point only
the Nightblade at it for individual changes. The supplied tier remains
the last available tier at higher levels.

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
available for custom grants. The Orc Shaman remains available to
mods and separate rest encounters.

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
subset of the five categories above. Keep `bow` for Archer, Thief, Rogue and Nightblade when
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
