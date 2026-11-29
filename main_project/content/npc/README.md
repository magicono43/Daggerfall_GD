# Bounded NPC course baseline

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
