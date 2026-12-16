# Bounded NPC course baseline

## Public enemy types, 2026-12-16

`public_name` is an optional single-line archetype label (1–96 characters).
The nine stock PH and encounter records use the English DFU 1.1.1 mobile
names resolved by `TextManager.GetLocalizedEnemyName` from
`Internal_Strings.csv` under the [DFU MIT license](DFU_LICENSE.txt).
These are public types. Class and watch corpses are anonymous. Mods can
replace the type and the `move.interactions` sight templates independently.
An omitted name preserves generic disclosure. No name comes from an actor
key, an inventory or an inferred visual.

## Autonomous caster baseline, 2026-12-09

`casters.json` supplies Imp and Orc Shaman construction/body/ordinary loadouts;
`caster_population.json` adds rare weight-1 choices to the existing stable PH
random profile. `spellcasting.json` supplies the replaceable `stock-caster`
tactics and per-spell supported purpose declarations. Their small native damage
and self-healing spells are in `../magic/enemy_spells.json`. Source career hashes,
DFU mobile mappings, native tuning and pending special capabilities are explicit
provenance. Classic assets remain external and DFU mappings use the MIT notice
below. This does not claim full classic spell-list, defense or loot parity.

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
Only immediate harm/self-heal purpose families are admitted here; future timed
benefits require real MAGIC utility/effect providers.

A package capability `data.npc-spellcasting-v1` can supply this contribution:

```json
{"domain":"npc.spellcasting","path":"profiles","operation":"patch","entries":[
  {"id":"stock-caster","value":{"order":["self","ranged","close","melee"],
    "movement":{"mode":"slow","multiplier":0.4}}}
]}
```

Keep all nested fields when replacing a nested policy object. `order` is a unique
subset of the four supported categories; a `melee` entry ends spell preference.
Omitting `melee` disables physical fallback for that caster.
`opportunity_ns` is eligible simulation nanoseconds (1ms–1s). Odds are exact
integer numerator/denominator, including numerator0. Ranged metre bounds and
horizontal yaw are strict. Lead uses accepted observations only, capped by the
validated seconds/metres/metres-per-second profile. Movement multiplier applies
to `slow`; `free` and `stop` have their ordinary mode semantics. `ally_risk` can
withhold visible blockers or permit that tactical risk; it never removes actual
physical collision from released spells.

New spell IDs need matching `kind:"spell"` purpose rows and complete real MAGIC
definitions/models. Purpose is `harm`, or `heal-self` with `below_percent`1–100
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
existing population bands. No stock ground random weight changes.

DFU 1.1.1 mappings are MIT under [DFU_LICENSE.txt](DFU_LICENSE.txt). Career
ENEMY003.CFG and classic pixels/sounds remain external Bethesda data. Native
marker-centre placement, local full-capsule detours, centre-origin bounded corpse
settlement and pending disease are explicit project choices. See the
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
