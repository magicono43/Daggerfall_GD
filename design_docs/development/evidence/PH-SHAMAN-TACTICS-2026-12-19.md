# PH Orc Shaman · Increment 2 · Tactical intelligence

[IMP-041](../tasks/IMP-041.md) · [NPC-016](../../design/systems/NPC/NPC-016.md) · [tactical selection](../ENEMY_SPELLCASTING_CONTRACT.md#tactical-selection) · [mod settings](../../../main_project/content/npc/README.md#tactical-preferences) · [Increment 1](PH-SHAMAN-SELECTION-2026-12-18.md)

## Scope and decisions

The user requested Increment 2, explicit performance costs and a focused
mod support review with repairs. Work started December 18 and continued
into December 19, 2026 EST. The first increment is present at
`df516ce7ce5d6199a46d123d96e62d378d9b4b00`. T1 and T2 below are fresh
pre-edit baselines. The preceding S7–S13 room reports also matched all
746 recorded inputs before editing. S labels refer only to that earlier
[ledger](PH-SHAMAN-SELECTION-2026-12-18.md).

Stock Enhanced Combat AI uses weighted choices. The original uniform
selection remains the default for Classic AI and legacy policies without
`selection`. Stock odds, cadence, the Reflex/level formula, melee Speed
gate, tactical assignment and release checks remain in their owners.
Stock settings are reviewable project tuning. The local DFU 1.1.1
`EnemyMotor.DoRangedAttack`, `CanCastRangedSpell`, `CanCastTouchSpell` and
`EnemyAttack.ResetMeleeTimer` remain the delivery and cadence reference
(DFU MIT). DFU's sampled spell and unfinished Enhanced self-cast behavior
do not define the new priorities. No external assets or dependencies added.

* At each 62.5 ms opportunity NPC evaluates actual eligibility, using
  MAGIC for current knowledge, usefulness, effective conditions and
  proposed payment. It promotes viable heals below 50% health and favors
  immediate recovery eightfold below 25%. Non-heals keep seven magicka
  when a healing option is assigned and reachable in the order.
* Only applicable self defenses join a close attack. Near the player
  in this room, the weighted spell pool comprises Paralysis (3), Shock
  Touch (4), Strength (2) and Shield (2). The physical share is 35%
  **when COMBAT can compete**. These are selection chances. COMBAT still
  has to pass its own gate. Every chosen spell still uses its own start
  odds, including ranged 1/40. A failed start gets no fallback that turn.
* One bounded tactical draw replaces the old uniform draw. Stable ID
  ordering is preserved within each group. Evaluating all viable choices
  gives exact proportional weights, works with per-spell callbacks and
  requires no random search order. Random early exit was considered and
  left out because it would require a different sampling and retry
  contract. There is no recent-cast history or repetition penalty.
* Between opportunities and when cooldown blocks the relevant categories,
  keep the prior waiting and early rejection paths. For a qualified pure
  scan reuse caster facts across competing groups. Never share recipient
  health between self and opponent. A custom reader uses individual calls.
  COMBAT contact is a preview only. Final sources, timing, actual contact
  and costs stay live. A new reserve capability bit lives in the existing
  current assignment until actor removal or session retirement.
* The distribution survives only until the choice draw succeeds. The
  selected route survives only until handoff or cancellation. Ordinary
  native capture retains the fractional phase, policy signature, COMBAT
  interval and supported MAGIC state. Existing content locks still apply.
  No new save format, cross-session preference memory or migration.

## Reproduction and attribution

Windows Godot 4.7.2.stable.official.ed1daf0bf. Use
[the Shaman room commands](../PERFORMANCE_ENGINEERING.md#privateers-hold-caster-room).
The real PH population has 42 residents and two weighted Shamans. The
player faces enemy-28 at 5.5 m in `placement-00002/record-00027`, stays
sheathed and stationary, and fails the Orcish check. Seed is 31 zero
bytes followed by 0x83. DATA opening clock, ordinary collision, sensing,
movement, MAGIC and combat. Each run uses its own engine and storage
with shared imports. No simultaneous engine loads during timing.
Rendered samples use Forward+ D3D12, Intel UHD Graphics 630, 1152×648,
vsync 1 and a 60 FPS limit. Each ordinary course records 360 live physics
ticks at 60 Hz, excluding entry and settling frames.

### Incremental cost at the same live decisions

T14 uses `-Mode headless -Focus shaman-cost -AIDetails`. It first prepares
the real choice, then alternates a uniform and an Enhanced preparation
against the same current poses, contact space, learned spells, vitals,
cooldown, targets and effects. It runs only for the named actor on the
pure provider path. Timers bracket candidate preparation, defense and
physical eligibility and distribution construction. No extra random
choices, admission, attack, payment, animation or impact. The uniform
policy uses the current code with weighting disabled. This isolates
the policy cost after warm-up. T14's whole-run timing is excluded.

| Point | Paired samples | Uniform median ms | Enhanced median ms | Median paired difference ms | p95 paired difference ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Opening choice, tick 4 | 12 | 3.723 | 3.774 | +0.0275 | +0.100 |
| Cooldown only | 76 | 0.303 | 0.3025 | +0.0015 | +0.020 |
| Close choice, tick 203 | 12 | 2.369 | 3.9375 | +1.613 | +2.583 |
| Close choice, tick 327 | 12 | 2.3495 | 3.8745 | +1.5465 | +1.685 |
| Both close choices pooled | 24 | 2.355 | 3.9075 | +1.5595 | +1.940 |

Each pair contributes its own difference before taking the median.
The pooled row repeats the two close rows. These 24 warm timings cover two situations
in one fight. The larger cost is concentrated
on a close decision (about 9.4% of a 16.67 ms frame at the median,
11.6% at p95 and 15.5% for the worst observed difference of 2.583 ms).
The first design measured +1.581 ms median per close decision in T7.
Sharing additional safe reads did not produce a large measurable reduction.

Weighting the mean paired differences by one opening, 76 cooldown checks
and two close decisions gives **about 3.33 ms of additional preparation
over six seconds**, or **0.0093 ms per physics tick**. This estimates
the incremental preparation work for one caster taking this route. It
does not estimate how much time a different attack takes to execute,
or how several casters deciding together would affect the same frame.

### Full rendered runs

T19/T20 and T22/T23 compare uniform and Enhanced on the same final code
in opposite orders. Details were off. T2 is the pre-edit result. T21
independently checks the live work and both melee markers with details
on. The opening cast varied substantially in the first pair, so a second
pair checked order sensitivity. No timing observation was discarded.

| Course | Spell total ms | Spell p95 / peak ms | Melee total ms | MAGIC total ms | Physics p95 ms | Draw count | Draw median / p95 / peak ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| T2 before | 184.005 | 0.905 / 8.644 | 100.468 | 31.150 | 9.910 | 360 | 16.628 / 18.734 / 31.496 |
| T19 uniform | 187.642 | 0.893 / 9.027 | 99.672 | 30.855 | 9.958 | 361 | 16.528 / 17.447 / 30.142 |
| T20 Enhanced | 209.793 | 0.947 / 13.622 | 119.102 | 21.525 | 10.933 | 358 | 16.570 / 20.515 / 31.879 |
| T21 Enhanced, detailed | 186.071 | 0.891 / 8.972 | 112.791 | 20.595 | 9.098 | 360 | 16.659 / 17.413 / 33.285 |
| T22 Enhanced | 187.393 | 0.883 / 8.567 | 114.038 | 20.373 | 10.589 | 360 | 16.660 / 17.450 / 31.283 |
| T23 uniform | 175.831 | 0.840 / 8.493 | 95.803 | 31.025 | 9.148 | 360 | 16.474 / 17.908 / 30.758 |

Across the two ordinary runs per policy, the entire enemy spell phase
averaged **181.737 → 198.593 ms per six seconds**, an increase of
16.857 ms (9.3%), or **0.505 → 0.552 ms per physics tick**. That
0.047 ms difference is about 0.28% of a 60 Hz frame. Against T2 alone,
Enhanced averaged 14.588 ms more per run. Both figures include every
scheduled caster, scheduling, actual decisions and run-to-run variation.
Read the paired probe above for the incremental policy cost in isolation.

* Pooled physics means over 720 ticks per policy were 7.533 → 7.750 ms
  (+0.217 ms, 2.9%). Physics p95 was 9.366 → 10.676 ms. Enemy melee
  averaged +18.833 ms per course, MAGIC −9.991 ms and sensing +26.370 ms.
  The combat phases represent different gameplay. Do not add these times
  to physics or attribute the whole difference to the selection algorithm.
* The first actual decision, tick 4, was the spell peak in each rendered
  run. It took 13.622 ms in T20 and 8.567 in T22. The close decision
  at 203 took 12.052 and 7.333 ms. At 327 the new choice handed off
  to a real swing. COMBAT used 5.609/5.265 ms at 333 and 4.564/4.133 ms
  at 345. The uniform controls spent 7.208/8.249 ms in MAGIC at 339
  releasing Paralysis. There is no longer a spell release on that tick.
* With the frame cap, pooled draw median was 16.488 → 16.587 ms and
  p95 was 17.501 → 18.621 ms (721 versus 718 draws). The longest
  ordinary draws were at tick 1 before spell choice. T20 had three
  draws spanning several ticks. The separate detailed run peaked at
  tick 234 away from a start or release and compiled no new measured
  spell surfaces. These short captures cannot establish a repeatable
  FPS penalty or guarantee smoothness when several actors decide together.
* No new preparation spike was evident. Content preparation was
  13.604–13.833 seconds for the ordinary final captures. Room entry was
  4.701–4.811 seconds versus 14.085 and 4.964 seconds respectively
  before editing. Stock launch confirmed all 70 domains, 88 resources
  and 40,008 records without changing the reviewed inventory.

### Full headless simulation with actor measurements

All times in milliseconds. Totals sum the owner phase over 360 ticks.
Each peak and nearest-rank p95 is per physics tick. Shaman time is
included in the decision phase. These timings exclude the paired probe.

| Capture | Enemy spell total | Shaman total | Spell p95 | Spell peak | Melee total | Physics p95 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| T1 before edit | 202.712 | 118.736 | 1.028 | 13.262 | 107.762 | 12.363 |
| T15 uniform control | 165.044 | 96.633 | 0.817 | 9.011 | 88.710 | 7.593 |
| T11 Enhanced stock | 174.775 | 102.170 | 0.879 | 9.165 | 106.051 | 9.822 |
| T18 expanded to 30 | 176.850 | 107.063 | 0.914 | 9.336 | 102.833 | 8.576 |
| S10 earlier ranged | 403.643 | 332.003 | 3.690 | 5.316 | 95.305 | 10.416 |
| T17 ranged | 396.664 | 328.591 | 3.653 | 4.853 | 91.281 | 10.199 |
| T16 wounded with ranged | 373.010 | 302.214 | 3.604 | 6.584 | 91.612 | 10.277 |

T11 versus T15, the same revision with a uniform override, added
9.731 ms in the entire spell phase (5.9%, 0.027 ms per tick) and
5.537 ms for enemy-28 within it. Spell work changed from 84 to 79 book
checks, 14 to 18 detached commands and utility checks, 11 to 15 price
checks and 3 to 5 aim checks. The physical attack also changes downstream
work. COMBAT's peak rose from 0.688 to 5.437 ms at the first swing marker
in T11. T1 was slower across multiple owners despite the identical
gameplay sequence to T15. Isolated warm comparisons better separate
the policy cost from machine load and changed actions.

T18 added 2.075 ms to the spell phase relative to T11 with identical
selection and live movement. T17 retained 88 ranged opportunities and
two paid Fire Darts, including both projectile impacts. Its events,
draws, cooldowns and movement matched S10. No ranged minimum or book
override is shipped.

## Behavior and mod support review

With the original stock seed, Invisibility starts at tick 4 and costs
five magicka at tick 16. Shock Touch starts at 203 and costs five at
215. At 327 a physical swing replaces the old Paralysis cast. Actual
markers commit at 333 and 345. The caster still has 220 magicka. No
overlapping melee and MAGIC. The opening has seven viable buffs with
nine total weight. Each close choice has four spells and 385 physical
outcomes among 1,100. The draws are 631 for Shock Touch and 304 for the
physical route. No extra `npc-tactics` draw is needed. The combat and
effect streams intentionally diverge when the attack changes.

* Setting melee preference to 100 via a loose patch produces swings at
  ticks 203 and 327. Uniform mode preserves the previous three spells
  and 213 remaining magicka. The doubled book adds fifteen valid ranged
  spells that are too close to use in this room. It tests nonviable
  growth. Extra eligible members still need per-spell evaluation.
* Lowering only ranged minimum to zero makes the stationary 5.5 m room
  eligible for the 1/40 ranged gate. The wounded variant uses CHAR's
  registered test consumer to set one health before live tracking.
  Lesser Healing wins against a clear ranged path at tick 4. The
  immediate option has eight of nine outcomes. Health rises from 1 to 10 on tick
  16 and to 20 on tick 215. Silence starts at 105, releases at 117 and
  impacts at 121 during the first interval. Lingering Flame starts at
  353 and has not released by the end of the recording.
* Outside timed sampling, T11 uses the same CHAR and MAGIC owners at
  seven magicka. The healthy caster conserves mana, the zero-reserve
  variant can choose close offense, and a wounded caster can use healing.
  A cooling caster still waits. These are eligibility queries only.
  Controlled payments separately cover free spells and the exact floor.

The review followed assignment and the complete spell purpose through
DATA candidate validation, publication, locked policy, learned book,
MAGIC quotes, selection, COMBAT and teardown. No new mod capabilities,
trusted script requirements, hardcoded spell IDs or tighter book limit.
With up to 64 assigned IDs and integer weights bounded to 1,000 and
one multiplier up to 100, even the combined percentage draw stays within
640,000,000 outcomes.

1. A partial selection patch originally discarded the other tuning.
   Merge named fields for an existing weighted policy. Make a uniform
   opt-out complete so stale thresholds cannot leak across modes.
2. A purpose patch originally could not remove a shipped preference.
   Accept explicit `none`. T12 overlays an authored package with a
   loose multiplier and clears the situational bonus. The package's
   weighted mode and weight five survive. The observed first draw has
   exactly five outcomes. Invalid timer membership and zero weight
   reject publication, with the original package identified even when
   the loose patch changes an unrelated field. Correction and rescan
   recover the valid candidate and real payments, expiry and fallback.
3. Grouped scans require the stock combat readers used by the new
   defenses. The individual route preserves per-spell callbacks.
   Matched selection, callback, purpose, book reorder and source
   retirement checks still run. Effective periodic harm uses the current
   MAGIC stacking winners. No additional enemy memory survives a query.

The near and approach bonuses were exercised in the room. Other threat
multipliers have arithmetic checks and source inspection. The room does
not reproduce every live combination of enemy casters, drawn player
weapons, periodic sources and custom providers. Classic policy switching
has a rule test and the uniform room uses the explicit override while
leaving Enhanced perception enabled.

## Recheck and review

Use the existing launchers with disposable storage.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-cost -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman-uniform
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -AIDetails
```

For the other headless courses replace `shaman` with `shaman-uniform`,
`shaman-ranged`, `shaman-wounded`, `shaman-melee`, `shaman-expanded` or
`shaman-mod`. Keep `-AIDetails`. For human review add `-Interactive` to
the plain rendered stock command. Stay stationary with the weapon sheathed.
Expect Invisibility around 0.27 s, Shock Touch around 3.58 s and a physical
swing starting around 5.45 s. Individual combat outcomes can diverge with
movement, a different seed or a different configuration.

The small owner check uses `--headless --path main_project --log-file $Log
--script res://tests/npc_spell_cooldown_cases.gd` with isolated APPDATA and
LOCALAPPDATA. Stock publication uses
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
For focused release, recovery and restoration use
`& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage boundaries`,
then substitute `retry` or `native`. The last launches a separate reader.
The headless launchers exclude the known Windows root certificate store
message. The room observations are local.

Offline comparisons matched events, stream counts, cues, effects, language,
contact, arrival, environment and 360 per-tick phase, benefit, active,
cooldown, elapsed and position samples where recorded for T1/T15,
T2/T19/T23, T11/T14/T18, T20/T22 and S10/T17. The separate rendered
details sample agreed on the common outcomes. S9/T12 also matched game
outcomes. The corrected package's extra failed candidate changed the
contact layout ticket from 2 to 3 as expected.

### Exact evidence roots

Directories under `main_project/tests/.runs/`. T1–T2 are baselines.
T3–T9 are development observations. T5 incorrectly demanded a lasting
buff after immediate healing. The wounded course now requires the health
changes, costs, timing and actual ranged attack. T9's test compared
a JSON float array to an integer array. The assertion normalizes integer
fields after schema validation. T5 and T9 are retained as failures.
T10 onward are the reviewed checks. The launchers record versioned inputs
and hashes in the corresponding roots. Counts are assertions per run,
including repeated samples of the same scenario.

| ID | Course | Outcome | Root |
| --- | --- | --- | --- |
| T1 | Stock headless before | Pass 43 | `ph-population-headless-4bce08f706794aa3b057521081de994c` |
| T2 | Stock rendered before | Pass 24 | `ph-population-rendered-ac4cecff0000492baa1e5a67a79f9b9b` |
| T3 | Owner smoke | Pass 36 | `npc-spell-cooldown-38e15acf76874ea29bea65a42a40b369` |
| T4 | Stock development | Pass 41 | `ph-population-headless-054a9d8f3af443f5b7ae67076e5f5c10` |
| T5 | Wounded initial | Failed | `ph-population-headless-d233d0cc6ba64e37a7c4cf3738fffafa` |
| T6 | Owner rules | Pass 71 | `npc-spell-cooldown-f416dee0948149f5b23b802b20e7d42b` |
| T7 | Initial paired probe | Pass 35 | `ph-population-headless-36e22ba79ff943e896595309525acf7d` |
| T8 | Wounded corrected | Pass 29 | `ph-population-headless-842a8bf5630c438f8456ef3fc1718f1d` |
| T9 | Owner override test | Failed | `npc-spell-cooldown-955488045fac4791aca2dfc685042a1c` |
| T10 | Owner final | Pass 74 | `npc-spell-cooldown-77e9f210c79745d385f08b4f63fcd153` |
| T11 | Stock | Pass 55 | `ph-population-headless-fa9c21f0b31241e7a67461a5001c7e18` |
| T12 | Package and loose | Pass 30 | `ph-population-headless-2e0d47317e2d4163851f739217d121d7` |
| T13 | Physical preference | Pass 26 | `ph-population-headless-23021f88f2e847f1b29017d8982487d6` |
| T14 | Paired cost | Pass 35 | `ph-population-headless-84abfe96098c457e9ce58830155b63a1` |
| T15 | Uniform | Pass 43 | `ph-population-headless-3ad1d518a9fd4185a42121ac0013a602` |
| T16 | Wounded | Pass 29 | `ph-population-headless-f50641ee6bda439cb3bc2b8a8a252ed7` |
| T17 | Ranged | Pass 25 | `ph-population-headless-02a6387c432d460cb42d0d2fd105240a` |
| T18 | Expanded | Pass 50 | `ph-population-headless-5ae5feeb85ab4636bd7636a128d75a5b` |
| T19 | Rendered uniform 1 | Pass 24 | `ph-population-rendered-c38e00bb861b4d3bb03e3774798770c7` |
| T20 | Rendered Enhanced 1 | Pass 27 | `ph-population-rendered-30683cba132f4a638ae1315bebcacf13` |
| T21 | Rendered Enhanced detailed | Pass 36 | `ph-population-rendered-bbd6a08a9f224acd942dc76ad14e2092` |
| T22 | Rendered Enhanced 2 | Pass 27 | `ph-population-rendered-5cef44b08e4942d49c612b92c4ac507c` |
| T23 | Rendered uniform 2 | Pass 24 | `ph-population-rendered-e1fac5358ebb4a0aba4b5ed8061c1714` |
| T24 | Stock publication | Pass 11 | `launch-audit-headless-25df48cb79324be581bab0991f3d6b6e` |
| T25 | Boundaries | Pass 47 | `enemy-spellcasting-headless-a857896bd3e04334bb4fbde9803de5e7` |
| T26 | Retry | Pass 140 | `enemy-spellcasting-headless-031bf4bce98a4a5996f7ae219096baf4` |
| T27 | Native writer and reader | Pass 102 + 24 | `enemy-spellcasting-headless-3f33caba64f141ae8ba704a87d1c4c0d` |

The final checks T10–T27 passed 829 assertions including the separate
reader, launch counts and repeated runs. The technical recovery checks
exercise retained spell decisions through choice, readiness, interval
and start faults. Physical handoff was observed in live play. No
separate fault was injected during that particular handoff.

After the owned processes exited, checked activity, containment, reparse
points and evidence hashes for these 27 roots only. Verified 260 archived
non-cache entries. Including launcher cleanup, removed 320 files
(73,502,298 logical bytes) and retained 261 files (14,182,978 logical
bytes) including logs, reports, receipts and recoverable inputs. No
copied build or export. Global storage unmeasured.

Human balance review remains open. No parent IMP-041, PH-25, joint
integration or milestone acceptance change. Comprehensive qualification,
broad regression, stress and platform runs and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
