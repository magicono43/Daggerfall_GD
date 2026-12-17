**NPC relevance follow-up, 2026-12-06:** The production ordinary encounter provider opts into the [moddable relevance scheduler](NPC_RELEVANCE_CONTRACT.md). Sensing native v3 preserves current scheduling facts alongside existing pursuit, COMBAT cooldowns and actual resident bodies; current v2 payloads remain supported. Runtime rebinding must leave hydrated owner state exact. Unsupported effects/claims and reduced-doorway-shape SAVE boundaries remain unchanged.

**Current P4 extension, 2026-12-02:** See the [ordinary custody contract](M2_CUSTODY_PERSISTENCE_CONTRACT.md) and [execution/deferred ledger](evidence/M2-PLAYABLE-P4-2026-12-02.md). The issued assignment extends the actual encounter through ordinary possessions, corpse retrieval and settled native custody. Fulfilled assignment/transfer/interaction delivery is released; current source/death/items/custody remain. Current registrations are ITEM `item-state-v2`, NPC `npc-native-v2`, corpse `corpse-native-v2`, interaction `interaction-native-v2`; CHAR v4/MOVE v3/combat v2 and equipment component `item-native-v1` remain. No old-save migration, required-owner substitute, P4/M2 acceptance or comprehensive/export permission is implied. Older unsupported/history/version statements describe their recorded scopes.

**P3 accepted / P4 prepared, 2026-12-02:** See [acceptance](evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md) and [P4 assignment](handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). The post-defeat/ordinary-possession extension below remains unimplemented P4 work. Current lifetime contracts override earlier dated schema/history descriptions.

**Combat/impact simplification, 2026-12-02:** Current envelopes are CHAR v3,
MOVE v3 and combat v2, with current state and temporary unfinished work instead
of completed attack/health/wear/landing histories. New physical/player payloads
omit historical associations and numeric replay. Start fresh; earlier compatibility
statements below apply to their recorded versions. See the
[current lifetime contract](COMBAT_IMPACT_STATE_CONTRACT.md) and
[targeted evidence](evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md).
P3/M2 acceptance, P4 post-defeat custody continuation and comprehensive/export
gates remain separate and open.

# M2 P3 encounter persistence

Implementation contract for the [issued P3 assignment](handoffs/M2-PLAYABLE-INTEGRATION-3-PROMPT.md).
Status and qualification belong to the [execution ledger](evidence/M2-PLAYABLE-P3-2026-12-02.md).
This document does not assert delivery, user acceptance or M2 readiness.

Current lifetime authority is [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md),
[ordinary activity](ORDINARY_ACTIVITY_STATE_CONTRACT.md),
[combat/impacts](COMBAT_IMPACT_STATE_CONTRACT.md) and
[Stealth practice](STEALTH_PRACTICE_STATE_CONTRACT.md). The earlier activity-retention
repair and its hash/checkpoint prefix are superseded, unsupported bookkeeping.
Current CHAR native is v4, MOVE v3 and combat v2. Do not restore old histories,
migrate old saves or make historical courses pass by recreating journals.

## Capability and content

`session.scenarios:catalog#m2-melee-room` declares `m2-melee-native-v1`.
`m2-walking-room` and `m2-walking-native-v1` retain their original required
definitions/hash fields and disabled-owner semantics. WORLD dispatches from the
saved, validated scenario key/capability, independent of the current title action.
Existing exterior records continue through the bounded native local provider.

The encounter uses the supported ground monster path with additive `m2-rat`
content, real CHAR assignment, empty ITEM loadout, no spells, the existing
`course-monster` physical model and `rat` appearance. DFU
`Assets/Scripts/Utility/EnemyBasics.cs`, rat ID 0 supplies level 1, health 9–16,
armor 6, natural damage 1–4, animal affinity and classic weight 2. The current
RULE-019 setup/attributes remain the explicit existing baseline. The dry capsule
is project-authored at 0.85 m height /0.30 m radius and qualifies independently
through MOVE. No guaranteed accuracy or player skill/health tuning is applied.
The new slot is
`npc.archetypes:catalog#m2-opening-sentinel` in `packs/m2#opening-room`, original
block `packs/classic#block-1094` / S0000999.RDB and place-04310. Its bounded authored
poses are metre values and must pass actual MOVE support/volume/occupancy checks.
The earlier armored humanoid selection was superseded after real formula
inspection showed the unchanged Explorer's unarmed accuracy at its 3% floor;
that diagnostic is not a final encounter pass. Existing component archetypes
remain unchanged. The player retains the authored M2 Explorer and empty inventory. Both combat
sources come from ITEM's natural-source projection and COMBAT's published models.
Appearance never supplies damage, health, reach or capsule properties.

DATA owns normal shipped → MOD → captured loose precedence, stable references,
field provenance and content locking. Imported block definitions contain source
mappings rather than authored record arrays; the exact scoped slot record is
therefore qualified against staged LOC bindings before outgoing teardown and
checked again during NPC construction. Required appearance is prepared before
teardown. Classic bytes remain read-only. Existing asset licensing/DFU MIT
conversion attribution applies; no classic bitmap is redistributed here.

## Covered construction and facts

CORE admits fresh slot grants only for the exact current initialization ticket,
the composed provider and an existing CHAR player. CHAR derives the NPC using
that checked operation and the existing CORE formula capability. The candidate
`npc-generation` stream supplies construction draws before reveal; every draw
rechecks the original operation, and normal activation retains those draws in
the same stream. No generator or candidate handle crosses SAVE.

`m2_encounter_facts.gd` composes actual CHAR voluntary/living state, ITEM's empty
possession invariant, WORLD's declared unclaimed hostile visit, LOC's ready dry
actor environment, MOVE poses and COMBAT drawn state. Unsupported effects,
claims, possessions, source requirements, hazard contact and door execution
reject. Empty MAGIC/QUEST/LAW/FACT collaborators do not authorize arbitrary facts.
Stock no-effects models and explicit scenario hostility establish this scope.
Actual geometry handles obstruction; no successful route/contact provider is
substituted for collision. CHAR's `m2-no-effects-prevention-v1` directory checks
the retained active lethal request and proves no required sources, possessions or
external claims before returning an empty source set. Missing effects/prevention
owners are not treated as successful empty providers.

Required corpse work uses the existing owner path. Additive `m2-ground-rat`
permits a 0.5 m downward support search (the stock rat policy is unchanged).
This covers the real capsule-supported stair/edge death pose at sole y=0.3235 m
that exceeded the stock 0.15 m search. It preserves full-volume first-support
validation, with no lateral relocation. Ordinary retrieval/loot remains P4.

TIME → sensing → enemy combat → player combat → NPC movement ordering remains.
Incoming commitments, like player attacks, settle performed player MOVE custody
before CHAR vital writes. Cadence waiting preserves ordinary movement batching.
Pause and independent recovery holds retain their own lifetimes and tokens.
If COMBAT confirms defeat during the current sensing interval, NPC retains an
exact current-packet retirement proof. The shell skips movement only for that
invalidated interval; the next genuine sensing interval reassesses the surviving
roster. The proof is transient and is not saved as completed gameplay work.

## Supported native boundary

**Enemy falls, 2026-12-16.** An ongoing dry enemy fall allows SAVE between
completed updates, including while residual knockback is active. Under
`movement-native-v6`, MOVE adds `npc_falls` only when needed. This
`npc-falls-v1` record holds a single copy of the published air policy and,
per falling actor, peak foot height in metres and downward speed in m/s.
Existing components retain the physical pose, current motion sequence,
remaining impulse, effective MAGIC sources and selected RULE hooks.
The player attack, contact and other transaction gates still apply.
`unfinished_native_npc_fall` fences an outstanding landing delivery only.

Validation requires the same published policy, a bounded peak at or above
the feet, speed within the mapped cap, a living body and matching airborne
motion and cursor. Exact native placement retains volume, occupancy, dry
environment and bounds checks. Only a validated falling body can resume
ground locomotion without initial support. After placement MOVE restores
the segment, then reads current protection on the next eligible update.
The placement owner keeps no second copy of the segment. Landing or
regained control releases it. No offline movement, floor snap or early
damage occurs. Settled saves without the optional record remain valid.

The [modded fall checks](evidence/PH-ENEMY-FALLS-2026-12-16.md#modded-airborne-saves-and-running)
exercise both compatibility checks through the picker. An active Slow Fall
contribution requires its saved MAGIC model. Once it expires, an unresolved
fall still requires its saved MOVE policy. The new session cannot enter with
an incompatible provider. Restoring with the original configuration resumes
the same simulation tick and preserves effect expiry times.

A remaining impulse needs the same living actor, layout, normalized
direction, published profile and positive mass. Ground force is horizontal.
Strength is positive and bounded by maximum after resistance. Restore grants
eligibility on the next real tick. Completed impulse receipts are inadmissible.
After landing, ordinary capture still requires settled CHAR, combat,
body and applicable P4 custody work. Restore current HP, pose, death and
loot once without replaying a landing, generating more items or replaying AV.
See [matched drops and airborne saves](evidence/PH-ENEMY-FALLS-2026-12-16.md#matched-drops-and-airborne-saves).

A living opponent may save after real sensing, movement and committed combat,
with current state after required delivery release. Combat/proximity alone do not
block capture. Capture does not advance gameplay, cancel unfinished work or erase
current memory/cooldowns. Completed histories are not prerequisites for saving.

Enemy melee must have finished or settled cancellation, with no partial
admission, assigned-but-unacknowledged work or emitted unresolved settlement.
Sensing practice must be acknowledged and motion/contact work complete. Temporary
NPC clearance must return to its normal body before capture. An unsupported
phase returns an owner/phase reason; resume ordinary play or the existing owner
recovery route before retrying Save. Required death-boundary round-trip is not
qualified by this living-opponent contract and remains P4. The stock Save dialog
explicitly reports this encounter's post-defeat boundary as unavailable; it does
not silently discard or resurrect the corpse.

| Domain record | Retained facts |
| --- | --- |
| `sensing-native-live-v2` | Current tracks/observations/visual samples, remaining pursuit, selected targets, hostility, alert contributions, scalar practice cursor, reassessment deadlines, eligible elapsed time/revisions and actual policies; no completed practice report table |
| `npc-motion-native-settled-v1` | Completed motion state/results, sequence, target/layout, tactical choices/assigned draws, eligible decision/retry deadlines, route, forward, active force; completed impulse acknowledgements are released, elapsed time and policies |
| `enemy-attacks-native-settled-v1` | Current operation serial, remaining cooldown and fractional opportunity phase; no completed/cancelled attack histories or assigned past draws |
| `npc-body-motion-v1` within `movement-native-v3` | Last performed MOVE request/result and sequence, alongside actual pose/velocity/body; continued placement uses the published NPC motion margin |

Current idle-owner representations keep their disabled-owner restrictions. Older
root save formats are intentionally unsupported, without migration.
`combat-native-v2` coordinates owner validation/hydration without owning
their domain facts. Owner semantics and cross-owner CHAR/NPC/ITEM/MOVE/physical
associations validate before teardown. Actual new LOC tickets replace portable
layout identities. Completed TIME packet handles are not durable operation IDs:
hydration requires the next real packet without replay or offline catch-up.
Motion sequence, combat serial, elapsed clocks, remaining intervals and actual
current gameplay facts remain intact; completed delivery trees are omitted. Current application preferences
remain current, rather than becoming character SAVE data.

The aggregate also publishes deduplicated stable identities/references for
enemy attacks and their NPC/CHAR/MOVE associations. Serial high-waters are not
history counts: sparse large operation serials remain valid, without retaining a per-action history. Cross-owner validators reject inconsistent sensing
pursuit, fractional opportunity phase, AI/body sequence and physical policy
provenance before outgoing teardown.

P2 ground gait/inherited velocities, performed-pose motion clearance, independent
jump high-water, held-input quarantine, physical policy/provenance and existing
native factory/recovery guards remain required.

## PH-07 P1 current resident format, 2026-12-06

The [population contract](DUNGEON_POPULATION_CONTRACT.md) supersedes historical
NPC construction-history payload examples in this document. NPC native v3 uses
current `records`, actor/source indexes and defeat associations; assigned maximum
health is compact, without completed rolls/phase/request trees. Original inventory
and once-assigned loot facts remain only as current owner associations. Unfinished
construction/cancellation and temporary NPC reduced-clearance shapes must settle
before capture. Old history formats have no migration. Complete source/CHAR/MOVE/
ITEM/corpse links cover every current resident, including multiple same-type actors
and deaths. See [focused execution](evidence/PH-07-P1-2026-12-06.md); broader task,
provider, reset and export gates remain unchanged.
