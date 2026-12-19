# PH-12 · Two Orc Shamans releasing on the same tick

19 December 2026 · IMP-041 increment 3 · Windows · Godot 4.7.2 stable official ed1daf0bf · base `6b1666f`

## Result

The median combined release fell from **13.654 to 10.243 ms** over three
headless processes each, saving **3.411 ms (25.0%)**. Gathering geometry
alone took 2.397 ms less (67.3%).
The corresponding median physics tick fell from 23.349 to 17.879 ms.
Each final headless tick still exceeded the 16.67 ms interval at 60 Hz.
This comparison establishes the lower release cost for this pair. Whole
frame performance varies with other work.

## Operation and cost

Follow the [two simultaneous decision checks](PH-SHAMAN-PAIR-2026-12-19.md).
The [room fixture](../../../main_project/tests/ph_shaman_cases.gd)
checks the two real flag-6 residents at placement-00002/record-00027 and
placement-00003/record-00025 and the first room arrival. Only the fixture
moves the residents to ±0.8 m sideways and 2.01 m forward of the stationary
player. Use the same stock population, seed of 31 zero bytes followed by
83 hex, DATA opening clock, 60 Hz physics and Enhanced rules. No forced
spell, action order, new content or extra decision.

Run `& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-pair -AIDetails`
in three separate processes per version. Use `-Mode rendered` independently.
See [profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Tick 4 contains the original decisions. On tick 16, each timer brackets
the synchronous MAGIC release through payment, impact and notifications.
Sum the actor timers **within** a run before taking the median. Geometry
measures context reads only. MAGIC also includes wind-up checks. The tick
covers the whole physics update. Columns overlap. No repeated preparations
or replayed releases. All times below are in milliseconds.

| Run | Shield | Shock Touch | Both | Contexts | MAGIC | Tick 16 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline 1 | 5.416 | 8.238 | 13.654 | 3.290 | 14.076 | 23.349 |
| Baseline 2 | 5.112 | 7.964 | 13.076 | 3.560 | 13.473 | 20.089 |
| Baseline 3 | 10.655 | 9.756 | 20.411 | 6.116 | 20.974 | 28.104 |
| Baseline median | 5.416 | 8.238 | 13.654 | 3.560 | 14.076 | 23.349 |
| Final 1 | 4.106 | 6.137 | 10.243 | 1.163 | 10.598 | 17.879 |
| Final 2 | 3.890 | 6.152 | 10.042 | 1.149 | 10.391 | 17.744 |
| Final 3 | 4.017 | 6.456 | 10.473 | 1.171 | 10.840 | 18.809 |
| Final median | 4.017 | 6.152 | 10.243 | 1.163 | 10.598 | 17.879 |
| Final rendered | 4.108 | 7.291 | 11.399 | 1.840 | 11.777 | 19.784 |

The final draw containing both impacts included tick 16 alone and lasted
26.497 ms between completed draws. Forward+ D3D12, Intel UHD Graphics 630,
1152 × 648. The pre-review rendered check measured 15.452 ms for the
two releases and a 34.076 ms draw interval. Neither is a rendered baseline.
The before/after percentages use only the matched headless runs.

Median MAGIC during wind-up (ticks 5–15) was 0.251 → 0.268 ms.
Across the 29 ticks excluding initialization, decision and release, the
median of each process's median tick was 7.000 → 7.499 ms. The corresponding
MAGIC figure was 0.076 → 0.078 ms. Movement rose 0.714 → 1.130 ms and
sensing 1.928 → 2.116 ms. These paths run independently. Direct checks
execute at release or impact and add no startup or background preparation.
The small sample does not establish changes in background performance.

The baseline includes the same opt-in timers and body counters before
changing gameplay. The review added stricter checks on every affected
release, so the final timing sample uses fresh processes after that repair.
Earlier optimized headless sums were 14.831, 9.587 and 10.325 ms. The earlier
median physics tick was 23.652 ms. That tick included 5.709 ms of sensing
and 2.175 ms of enemy spell updates before MAGIC. No work was moved into
those owners. Retain the slower samples when interpreting the spread.

## What changed

* The baseline read five full rosters and three point contexts, projecting
  220 poses. Each optimized run read one roster of 43 bodies plus six
  narrow contexts covering eight poses. This removes 169 pose projections
  (76.8%) and one of the two real touch sweeps. For simultaneous self
  casts the contact work now follows the number of casters. Each direct
  touch still needs a complete current blocker roster. Cost also depends
  on the current effects, defense, presentation and obstruction work.
* NPC still checks restrictions, usefulness, sight, facing and aim for
  the retained cast. MAGIC performs the one real touch sweep. Self
  contact reads the caster only. Neither mode uses a selection-time
  collision result. After payment, the effect owner asks for the frozen
  recipient's current membership and pose in ready space. No reusable pose
  or sweep crosses payment, an actor boundary, a retry or a tick.
* The two admissions still check current source, models, restrictions,
  power and affordability. Omit two unused effect fingerprints per
  qualified cast. MAGIC still constructs the payload fingerprint and
  the receiver still independently verifies it before payment. No new
  cache, scheduled work, history, SAVE field or change to exact retry.
  Time probes only run while explicitly armed for tick 16. The fixture
  copies the observations and clears the probes, including on early exit.

## Outcomes and mod support review

* Shield and Shock Touch both started on tick 4 and released in that order
  on tick 16. Each paid 5 magicka (230 → 225). Shield power was 85 and
  player health went from 45 to 41. Both release and impact cues fired.
  Offline comparison covered the 32 ticks of combat state, positions,
  targets, cooldowns, choices, buff counts and query counts, plus events,
  cues, RNG, arrival and effects. Ignore process-local physics RIDs.
  The NPC tactics, combat and magic streams consumed 8, 4 and 5 draws.
* `shaman-pair-blocked` moves the Shield caster into the sweep after tick
  14, outside the sight ray. It became the actual first hit. Shock Touch
  cancelled without payment, damage, a second target or cues. Both original
  cooldowns continued. The later provider checks leave this stock contact
  and cancellation branch unchanged.
* **Provider repair.** A pose batching opt-in could otherwise grant a
  replacement collision binding the direct path. Check the live casting,
  receiver, NPC, sensing, MOVE, LOC and contact composition, including
  equality of the actual assembly bindings. Recheck on impact.
  `shaman-pair-custom` replaces the contact provider after tick 15. It saw
  three preparations, seven full contexts and both touch sweeps with
  unchanged results. After timing, the test also rebinds player and enemy
  collision individually to a pose-only provider. Both keep pose batching,
  lose direct release eligibility and recover immediately on restoration.
* `shaman-mod` rejects invalid cooldown and weight inputs before publication
  and rescans the corrected package with loose winners. The custom
  `review-strength` spell released on ticks 16 and 35, cost 110 each,
  applied strength 11, extended its source and expired. Current definitions,
  costs, powers, actor policies and effect models remain replaceable. No
  new override key, registry, schema, hardcoded spell ID or content cap.
* The enemy spellcasting boundaries course covers an obsolete heal,
  facing loss, retained target, ranged eligibility during the shared
  timer and paid flight after source removal. Player casts, areas, ranged
  behavior and controlled receivers retain the existing release path.

## Run record

Exact current-task roots below are relative to `main_project/tests/.runs/`.
PH courses used the same launcher and `-AIDetails`. Owner and contact cases
used `npc_spell_cooldown_cases.gd` and `npc_flight_contact_cases.gd`.
The boundaries course used `verify_enemy_spellcasting.ps1 -Mode headless -Stage boundaries`.
All runs were headless unless specified. The failed contact compile led to
an explicit Boolean type for the touch branch. Only its corrected rerun
counts. The Windows root certificate store warning did not affect local checks.

| Course | Assertions | Run |
| --- | ---: | --- |
| Baseline 1 | 32 | `ph-population-headless-0022370f05e24cc1b771288e680e87e5` |
| Baseline 2 | 32 | `ph-population-headless-97376dae64b54569ab7eccfb6f178747` |
| Baseline 3 | 32 | `ph-population-headless-72d86b1385294539ba45e2c6019e23b0` |
| Owner, initial | 78 | `npc-spell-cooldown-354a7093423345be91105fef174624a2` |
| Pair, development | 35 | `ph-population-headless-f0908051a35945d0b85142c9b48a87af` |
| Contact, compile error | Failed | `npc-spell-cooldown-dbba315b44d747ec88a84fe8de9e7c5a` |
| Contact, corrected | 14 | `npc-spell-cooldown-f613a8400a8c4bc89c45cf587fbe0597` |
| Intervening actor | 33 | `ph-population-headless-3734947eb7334b91947d17f804f1cbff` |
| Custom world, initial | 34 | `ph-population-headless-3fcf3b02d3f04b629f1e371423d57049` |
| Pre-review 1 | 35 | `ph-population-headless-fcbc608830a643d2bda8c54888ef1ca3` |
| Pre-review 2 | 35 | `ph-population-headless-1cc12cd58784454892274215065d0d02` |
| Pre-review 3 | 35 | `ph-population-headless-c453f354eebb420ba9622a74c310e7b3` |
| Pre-review, rendered | 35 | `ph-population-rendered-7f07d5d3c3ad488ea986a32ca182a7a4` |
| Owner, final | 78 | `npc-spell-cooldown-a9cc6538a7634845ad3cdd17b8effe7e` |
| Custom world and bindings | 37 | `ph-population-headless-1870eeab7d2e4bd9afee0bc66b263f12` |
| Package and loose | 30 | `ph-population-headless-cb03fb3368e949d8abd2bcb08cc5b0a3` |
| Enemy boundaries | 47 | `enemy-spellcasting-headless-e649fb6555774173a1f04d3afa6f43f9` |
| Final 1 | 35 | `ph-population-headless-089771f9a37a42908efd17090e90239f` |
| Final 2 | 35 | `ph-population-headless-2efd9c6736d449839e3ebafd9cbc68bb` |
| Final 3 | 35 | `ph-population-headless-c2fd9f5f00854da78078a756577bfe98` |
| Final, rendered | 35 | `ph-population-rendered-33a3a357c04d4f15afa6c3867bd1212b` |

The final PH captures matched all 748 recorded runtime inputs. All PH
courses matched on the 58 classic source hashes and engine identity.
The source difference from baseline contains only the three gameplay
scripts, the startup selector, the fixture and its launcher. After child
exit, verified 181 recoverable archive entries in the named runs. Cleanup
removed 201 disposable files / 4,057,586 logical bytes. The 21 roots retain
193 files / 3,338,364 logical bytes including the superseded compile logs.
No copied build or export. Global storage unmeasured.

No change to IMP-041, PH, joint or milestone acceptance. No new native
round trip or manual playtest. Larger simultaneous groups, sustained
frame pacing and player assessment remain open. Comprehensive qualification,
broad regressions, stress and platform sweeps and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
