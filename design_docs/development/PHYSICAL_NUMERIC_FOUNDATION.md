**Current lifetime authority, 2026-12-02:** Follow [STATE_LIFETIME_POLICY.md](STATE_LIFETIME_POLICY.md) and the [current combat/impact interfaces](COMBAT_IMPACT_STATE_CONTRACT.md). Retain only current gameplay facts and genuinely unfinished delivery/recovery. Completed action/roll/receipt histories and old save/course compatibility are not standing requirements. Original increment evidence below records its delivered version; do not restore its obsolete bookkeeping to satisfy a historical test.

# Physical numeric stages — IMP-019 Increment 3

The pure foundation is now connected to the [ordered settlement owner](PHYSICAL_SETTLEMENT_CONTRACT.md). This document describes numeric responsibilities; owner mutation, recovery, encounter and readiness evidence live in that contract and the Increment-3 delivery ledger.

## Responsibilities and inputs

`scripts/rule/physical_hit.gd` supplies pure route preference, material eligibility,
weighted body selection, percentile interpretation, accuracy, hand damage ranges,
ordinary route damage and final backstab/critical/minimum primitives. Integers
exclude booleans/floats. Participants and policy operands validate before
arithmetic. Attribute/skill inputs are bounded to ±1,000,000; current/max health
to 1,000,000,000; final component damage to 1,000,000,000. Products are checked
before conversion; integer intermediates fit signed int64. Signed accuracy and
weapon halving use truncation toward zero. Final critical scaling uses floor.
Strength is a supplied CHAR primitive, not recalculated from unrelated data.

Actors explicitly declare player/humanoid/monster classification, health/max,
Luck, Agility, Dodging, Critical Strike, accuracy, biography avoidance, adrenaline
eligibility and improved adrenaline. Low health alone grants no adrenaline.
The caller supplies coherent route offense/defense and authorized backstab
skill/contribution. Model identity, race/proficiency/swing inputs, anatomy and
material rank must come from owners and locked DATA, never art or labels.
The physical settlement owner supplies these live adapters.

`scripts/combat/physical_numeric.gd` retains one component's numeric progress.
`begin(session, operation, input)` validates and detaches its complete context.
`advance(state, assigned_draws, selected_hook_receipts)` returns either a completed
numeric result, explicit invalid/technical failure, or the single outstanding
draw/hook request. The enclosing COMBAT owner must retain each assigned response
before advancing. The reducer obtains no random source and calls no provider.
Supplied draws are unbiased **zero-based** values; a percentile value d represents
RULE-001's R=d+1. Guarantees still request one logical draw. Singleton damage ranges
also request one draw. Queries do not call this reducer to resolve a new attack.

The state is private trusted in-memory progress. It is **not an intake or native
SAVE schema** and has no untrusted reconstruction interface. Completed re-entry
returns the same numeric result without processing new values. A missing response
retains the stage; a malformed/failed hook is technical failure, not pass-through.
Actual registry invocation/recovery and unknown callback acknowledgment policy
remain the enclosing owner's work; staged test receipts do not qualify executable
mods or real callback continuation.

## Numeric sequence

Selected-route material eligibility runs first. Weapon hit adjustment is requested
after supplied route/material accuracy and before body/defense/critical resolution.
Shared body selection precedes an active monster gate. Per-component body selection
follows a passed monster gate. Reached hit checks retain critical then final hit,
followed only on success by inclusive damage, ordinary route stages, weapon damage
adjustment, eligible backstab and final retained-critical/minimum processing.

`accuracy` consumes the supplied route modifier once and returns the signed
breakdown, raw chance and bounded chance. Critical modes are `accuracy` (baseline),
`damage` (replacement), and `both`. The optional damage preset is ×2; it does not
change the accuracy-only baseline. Backstab is a distinct successful-hit draw when
the supplied qualified skill exceeds the configured threshold. Monster natural
damage receives neither implicit player Strength nor implicit backstab.

Weapon creature factors are a bounded explicit ordered list of nonnegative
rationals at the pre-Strength/material stage. This supports halving then doubling
without changing rounding. Live target matching, category/material rules,
provenance and conflict/composition publication remain required before exposing
these supplied factors as a complete creature-policy mod interface.

The numeric result distinguishes `ineffective`, `gate-failed`, `miss`, `zero` and
`positive`. Initial `Dp=D0` is a numeric seed only. Neither number is actual CHAR
loss, a completed strike receipt, or authority to apply a diagnostic aggregate.
The settlement owner orchestrates inactive slots, coherent current-state rereads
after component settlement and shared-part custody across components.

## DATA and provenance

`scripts/data/physical_combat.gd` defines `combat.physical:profiles`, schema
`physical-combat-v1`. Policy, model and melee weapon records use the ordinary
DATA adapter validation/add/replace/patch interface. Reference validation checks
weapon templates and complete known rank/accuracy/damage material mappings.
Runtime numeric conversion is only for already validated records.

`content/combat/physical.json` supplies explicit replaceable material ranks,
approved numeric/body/critical/phase defaults, synthetic course models and sixteen
melee weapon mappings. Bow/projectile settlement is absent. Course monster 1–4
damage is a project-authored synthetic baseline, not a rat species claim.
Course archetypes explicitly bind these models. Effect fields accept explicit
`none` or typed, reference-validated phase definitions. The settlement contract
defines their supported frequency/count/chance/cooldown/every-Nth semantics;
actual effect families remain conditional owner integrations.

Read-only DFU 1.1.1 evidence:

- `Assets/Scripts/Game/Formulas/FormulaHelper.cs`,
  `CalculateWeaponMinDamage`, `CalculateWeaponMaxDamage`, `CalculateWeaponToHit`,
  `CalculateAdrenalineRushToHit`, and route/damage stage methods.
- `Assets/Scripts/Game/Items/DaggerfallUnityItem.cs`, weapon skill mapping and
  `GetWeaponMaterialModifier`.
- `Assets/Scripts/Game/Entities/EnemyEntity.cs`, native base armor ×5.

DFU is MIT; retain [existing attribution](../../main_project/content/items/DFU_LICENSE.txt).
Code and numeric JSON here are project-authored adaptations under PROJECT-DATA-D01.
Stable project material IDs/ranks, no signed-byte wrapping, no empty-slot draws,
and approved per-component normalization are intentional differences. Original
executable parity is not asserted. The enemy armor coefficients in DATA are
proposed explicit baseline inputs; NPC equipment/defense publication is still
unqualified and is not silently enabled by their presence.


## Focused verification

`main_project/tools/verify_physical_numeric.ps1` runs the standalone 118-assertion headless numeric inventory. It validates signed arithmetic, ordering, critical modes, routes, body policies and atomic DATA contribution replacement/rejection. It obtains no gameplay random source or owner mutation authority. Actual publication-to-health, once-only costs/practice/wear, prevention/defeat, holds and rendered encounter checks are the separate `physical-settlement-v1` fixture. Native SAVE, later effect families, Increment 4 and separately authorized comprehensive checkpoints/exports remain open.
