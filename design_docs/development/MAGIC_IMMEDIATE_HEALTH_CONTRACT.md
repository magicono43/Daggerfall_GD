# Immediate healing and damage — casting integration

**2026-12-28 · IMP-033.** For spatial spell events the receiver now
checks structural applicability against live relationship and executor
support before contact and at application. For immediate health only,
the optional area factors multiply the rolled magnitude before flooring
and applying the current RULE-017 percentage. The receiver retains its
exact outstanding event, recipient, component and intake through retry.
Re-entry and later pulses use independent operation IDs under the same
release. [Delivery details](MAGIC_CASTING_PIPELINE_CONTRACT.md).

**2026-12-17 PH extension.** Disintegrate resolves immediately at admitted impact,
including on a reflected return. Full cancellation stops it. Any positive retained
percentage proceeds. After settlement read the target's current health and send that
exact amount as a CHAR drain. No damage magnitude, Shield wear, inventory deletion
or second death path is involved. Ordinary lethal consumers keep their existing
retry and release responsibilities. See the [seven-effect evidence](evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

The [December 10 resource extension](MAGIC_RESOURCE_EFFECTS_CONTRACT.md) adds
explicit fatigue/magicka damage/healing and ordered paired resource transfer.
Its pool/unit and current-episode settlement rules extend the earlier health-only
scope below without changing CHAR ownership or actual-result release.

The subsequent [periodic health contract](MAGIC_PERIODIC_EFFECTS_CONTRACT.md)
extends this receiver with a separately scoped current pulse executor. It reuses
the actual health/RNG/reaction bindings, without fabricating a cast or retaining
completed pulse receipts. Immediate family admission and payment remain as below.

**Presentation extension, 2026-12-09:** Actual release and committed contact now
feed the [bounded elemental sprite/audio observer](MAGIC_SPELL_PRESENTATION_CONTRACT.md).
The observer cannot alter health, saves, RNG, contact or delivery. Earlier deferred
presentation statements describe the original health delivery.

User assignment, December 9, 2026: implement actual healing/damage through the
delivered casting pipeline and shared enemy-caster hooks. The user also selected
an ordinary PH starter spellbook/loadout. This is a bounded IMP-058 admission /
IMP-034 vitals contribution, not completion of either parent or autonomous NPC AI.
The [casting contract](MAGIC_CASTING_PIPELINE_CONTRACT.md) remains the delivery
foundation. Current results and deferred gates belong in the
[execution ledger](evidence/MAGIC-HEALTH-2026-12-09.md).

## Enabled families and sources

First-party `magic.heal-health` and `magic.damage-health` v1 execute **immediate
health** effects. Startup explicitly composes these providers; a package claiming
their names cannot replace them with a controlled declaration. New native spells
and data aliases can use them under validated `magic.health:profiles` /
`magic-health-v1` models and matching `magic.casting` school/cost models. Existing
add/replace/patch, captured loose precedence and locked publication remain in use.
Magnitude is required; optional on-cast chance is supported. Duration components
are rejected by this immediate family. The subsequent
[timed-family extension](MAGIC_TIMED_EFFECTS_CONTRACT.md) enables fortification,
Paralysis, Silence and Free Action through the same admitted delivery, with its
own models and lifetime owner. The earlier immediate-only limit is historical.

The [December9 mod review](evidence/MAGIC-MOD-SUPPORT-2026-12-09.md) repairs shared
native/classic identity collisions and required PH grant validation, plus affected
presentation controls. Native aliases and exact converted source IDs can be
granted after complete current candidate checks. That reference ticket/index
staging exists only through DATA validation and is released at candidate finish;
it is not gameplay or SAVE state. See the
[authoring guide](../../main_project/content/magic/README.md) for schemas,
top-level patch semantics, trust and compatibility limits.

`HealthEffectRules` owns supported operation, school, living-recipient selectors,
save adjustment and resistance parameters. Native ordinary NPC innate tolerances
are explicitly neutral unless a template override is authored; this is a
replaceable baseline, not a claim to complete DFU monster immunity tables.
Actual CHAR race, career flags, live Willpower and level supply defender context.
Unbound biography/custom-career adapters, required active-effect sources and
external obligations reject explicitly rather than becoming full-strength damage.
This does not declare condition health, Rest healing eligibility or timed-effect
absence for arbitrary future providers.

Pinned local DFU 1.1.1 sources are read-only: `FormulaHelper.SavingThrow`,
`GetEffectFlags`, `EntityEffect.GetMagnitude`, `Effects/Restoration/HealHealth.cs`,
`Effects/Destruction/DamageHealth.cs`, `Entities/RaceTemplate.cs`, and
`API/DFCareer.cs` flags. The existing `content/magic/DFU_LICENSE.txt` covers derived
metadata. Breton magic resistance, Nord frost resistance and High Elf paralysis
immunity follow that source template; no Dark Elf fire resistance is invented.
Approved RULE-017/MAGIC-006/017/018 govern native behavior, including retained
saves and release-time payment rather than source getter rerolls/early payment.

## Ordered admission and authoritative mutation

The same production receiver serves player selection/input and explicit NPC
coordinator requests. It admits only actual current casting work or checked native
flight reconstruction. Preparing a payload performs no RNG or vital mutation.
Required models, captured power, safe maximum magnitude and compatibility must
validate before payment. A later ordinary miss, full-health heal, failed chance
or resistance remains paid.

At impact, freeze the checked recipients in their supplied order. Before each
area recipient's first entry, requalify its current capsule/range/solid obstruction;
never add later arrivals. For each authored effect, recheck current living state,
resolve supported interception, optional chance, one numeric save, magnitude and
typed CHAR intake. Repeated entries remain distinct. Earlier damage/healing can
change later applicability; ordinary dead actors are not resurrected.

Chance uses B + I × floor(captured level / D), clamped to 0–100, with a 1–100
logical draw even at the endpoints. Self **mode** bypasses the effect save;
identity alone does not exempt a caster inside a ranged blast. RULE-017 orders
racial and distinct career contributions, early immunity, live Willpower/main
limits, then one retained percentage. Magnitude uses independent inclusive base
and increase draws under the captured caster level. Numeric mitigation truncates
once, with no minimum one. Valid zero remains zero.

Immediate healing clamps at current effective maximum and discards excess.
Immediate health damage saturates at zero through CHAR's real prevention/death
intake, preserving magical element and original source attribution. It does not
run weapon material, armor, hit, critical, backstab, poison or physical knockback
rules. Requested, modified and actual amounts remain distinct while delivery
needs them. For a committed hostile application the [NPC sensing outcome](NPC_SENSING_CONTRACT.md#memory-prediction-retaliation-and-alert)
can carry an approximate area from the current delivery's frozen contact
or blast centre. Reflected returns and periodic ticks supply no new area.
No caster position lookup or faction/legal consequence is implied.

The bounded local interior also supports actual career / explicit NPC-template
absorption flags for Destruction entries. It uses recipient normal per-effect cost,
full unused capacity and an original-caster refund budget bounded by actual debit.
Refund occurs through CHAR before later entries; free casts cannot self-refund.
Effect-based absorption, reflection, Spell Resistance and granted cancellation
families are not enabled by this increment. They require their real providers and
MAGIC-007 lifecycle integration; there is no generic bypass-all switch.

CORE's terminal player-death boundary stops new effect attempts and eligible
simulation. The current committed CHAR result and casting payment cleanup can
finish through existing terminal-safe acknowledgement/release interfaces. No new
RNG/vital permission is invented for a dead session. Remaining independent flight
facts freeze until that scope is retired.

## Useful lifetime and native SAVE

| Record | Owner / required consumer | Release condition |
| --- | --- | --- |
| Current pools, practice and actual death fact | CHAR; gameplay/SAVE/UI/NPC | Normal CHAR lifetime; not an action journal |
| Policy/models and policy fingerprint | DATA/MAGIC/RULE | Content replacement or application disposal |
| Prepared receiver ticket and initial refund budget | MAGIC; actual flight/casting delivery | Finish, expiry cancellation or scope teardown |
| Current recipient/entry cursor, rolls and vital request | MAGIC; CHAR and required outcome consumer | That entry's intake/consequence/cleanup completes |
| CHAR vital/lethal receipt | CHAR; MAGIC exact recovery | Original result consumed and released |
| Sensing delivery result | NPC; current MAGIC consequence | Acknowledged outcome delivery; useful retaliation memory remains |
| HUD/AV notification | UI/AV | Presented/expired; never authorizes another effect |

`base/magic` advances to **magic-knowledge-native-v3**, containing
**magic-casting-native-v2**. Released payloads retain actual payment and their
effect-rule fingerprint. Required rules/provider changes reject before replacing
the outgoing session. No old-save migration is supplied.

Settled native snapshots store current CHAR results, learned knowledge, valid
preparation, useful recast state, paid recovery and same-location released flight.
Unfinished admission/impact work blocks capture. Only prepared, unimpacted
receiver work can be reconstructed from its real flight; there is no completed
effect/roll/receipt history in SAVE. Loading never heals/damages, pays, practices,
rolls an admission, or emits a new hostile outcome. A later genuine impact uses
current restored defenses and fresh authorized RNG.

## Ordinary PH starter loadout

Fresh Explore PH grants Lesser Healing and Fire Dart through its authored
`magic.grants`, and every outfit contains one ordinary carried Spellbook through
its explicit `supplies`. All values/identities are DATA, not owner constants.
The training variants share the real health executors while their small cost
coefficients make them usable with the existing Explorer's magicka; its career,
physical attributes and skills are not rewritten. These are documented native
starter values, not claimed vanilla spell settings.

ITEM creates the mundane spellbook from published `dfu-item-132` properties,
admits its mass with the complete fresh kit, owns its custody and native restore,
and supplies the existing template-based access query. Its `spellbook` stack type
has no text, enchantment, timed source or equipped behavior. It does not deliver
general readable books, random supply generation, acquisition services or magic
items. Forgetting knowledge or transferring the access item continues to follow
the real MAGIC/ITEM boundaries.

NPCs can receive explicit qualified grants and release these real effects through
the existing coordinator API, using their own captured power and payment policy.
This delivery does not teach baseline rats spells, choose AI spells or enable
autonomous cadence. Timed damage, regeneration, fatigue/magicka effects, drains,
fortification, conditions, defensive spells, item magic, full acquisition and
traveling/impact spell AV remain later work. Actual positive NPC damage now drives
the existing hurt/death presentation from the current committed outcome, without
adding a cue receipt history. Comprehensive checks and all Windows
exports remain deferred awaiting explicit user instruction and authorization.
