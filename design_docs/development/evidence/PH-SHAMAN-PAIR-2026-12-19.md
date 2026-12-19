# PH-12 · Simultaneous Orc Shaman decisions

19 December 2026 · IMP-041 · NPC-016-D04/D05 · Windows · Godot 4.7.2 stable official ed1daf0bf · worktree based on `34cf83a`

## Result

Both verified residents chose on tick 4. The median combined warm preparation
fell from 8.182 to 5.9625 ms, a saving of 2.2195 ms (27.1%). The additional
Enhanced work relative to uniform fell 45.1%. In the live course both
decision and release ticks can still exceed 16.67 ms at 60 Hz. This check
does not show that all frame hitches are resolved.

## Scope and ownership

The [previous selection work](PH-SHAMAN-TACTICS-2026-12-19.md) and
[shared cooldown](PH-SHAMAN-COOLDOWN-2026-12-18.md) are prerequisites.
The tactical phase processes the scheduled actors in order before COMBAT.
At each eligible stock 62.5 ms opportunity, an affordable close option
can bring matching defensive buffs and an eligible melee action into the
same weighted draw. The work grows with eligible spells, live bodies and
synchronized actors. Cooldown and fractional waiting paths still progress.
No staggering, cap on decisions, extra draw or change to ranged casting,
chance, release timing or content was introduced.

1. MAGIC compares a detached prospect against the current learned entry,
   retaining session, owner, live provider, fingerprint, revision, source,
   settings and publication checks. Only a qualified synchronous batch
   avoids duplicate captures around pure restrictions. Keep quoting each
   candidate with current skills, cost policy, restrictions and payment.
   Reuse only immutable effect provider IDs alongside current cost models.
   An unrelated timed effect cannot match an incumbent's effect ID. Defer
   the source digest and timestamp read until a possible match. Gameplay
   warning span validation, stacking, shield refill, caps and stats remain.
2. MAGIC obtains the current touch roster after sight. NPC can lend it
   to the same decision's self aim and melee preview only. Another
   offensive sight read discards it. COMBAT still checks attack timing,
   target, live endpoints, scope, layout ticket, physics space, reach,
   cone, current capsule blockers and its own obstruction ray. Melee and
   touch try the nearest witness first and retain the other 112 in order
   on failure. Area membership keeps the complete inventory. The shared
   context is local to one call and expires before choosing. There is no
   cross-actor or frame cache, retained eligibility, new save field or
   additional retry record. Ready, attempt, release, retries and actual
   melee admission still use current owner facts.

## Fixture and cost

Use the [local profiling selectors](../PERFORMANCE_ENGINEERING.md#local-profiling)
via `& ./main_project/tools/verify_ph_population.ps1`. Use `-AIDetails`
for the room courses here. A fresh process checks the full stock PH
population, flag-6 assignments at placement-00002/record-00027 and
placement-00003/record-00025, positions, magicka and checked first room
arrival. After those checks, the pair courses alone position the actual
bodies ±0.8 m sideways and 2.01 m forward of the arrival, facing the
stationary player. Keep normal scheduling, hostility, collision and
casting with the same 32-byte seed ending in 83 hex.

### Warm preparation

`-Mode headless -Focus shaman-pair-cost` uses 12 alternating pairs per
actor on the same synchronous tick after its actual preparation. No
additional random draws, payments, attacks, release or presentation.
Sum matching repeat indices across actors for each policy, then take the
median. Compute each overhead before taking its median. These repetitions
sample one synchronized encounter. Ignore the whole-tick
duration of this instrumented run.

| Tick 4 in ms | Baseline | Final |
| --- | ---: | ---: |
| Uniform, two actors | 4.9645 | 4.1800 |
| Enhanced, two actors | 8.1820 | 5.9625 |
| Range of the 12 Enhanced sums | 7.873–8.641 | 5.867–6.254 |
| Enhanced additional cost, two actors | 3.2035 | 1.7580 |
| Additional cost per caster, pooled 24 pairs | 1.5850 | 0.8795 |

### Live decisions and releases

`-Focus shaman-pair` runs 32 ticks without the repeated preparations.
Columns overlap. The first two preparations are nested in the enemy spell
phase, which is nested in the physics tick. No frame-rate estimate is
inferred from isolated savings. Release is a separate tick.

| Run, ms | Combined first preparation | Enemy spell phase | Tick 4 | MAGIC phase on tick 16 | Tick 16 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Baseline headless | 10.552 | 14.954 | 21.994 | 13.157 | 20.318 |
| Final headless 1 | 12.252 | 18.613 | 27.526 | 12.736 | 19.493 |
| Final headless 2 | 8.773 | 13.354 | 19.947 | 15.910 | 24.259 |
| Final headless 3 | 8.618 | 12.946 | 19.478 | 12.258 | 18.727 |
| Final rendered | 9.559 | 15.153 | 22.342 | 15.153 | 23.800 |

The first final live tick also had slower player motion (2.182 → 2.841 ms)
and sensing (2.099 → 2.636 ms). This motivated two isolated repeats.
The final first-use median was 8.773 ms with a single fresh baseline.
The spread prevents a reliable claim about worst-case or whole-frame
improvement. Median enemy spell work on the other 29 ticks, excluding
initialization, decision and release, was 0.493 ms before and
0.433/0.457/0.438 ms after. Rendered used Forward+ D3D12, Intel UHD
Graphics 630. There is no matched rendered before/after claim.

Across the pair checks the real choices remained Shield and Shock Touch
on tick 4. Both entered the shared cooldown, released and paid five
points on tick 16. Both impacts occurred and Shield had power 85.
Each had four candidates and a physical share of 385/1100. The live
draws were 1034 and 631. Both passed the stock geometry handoff checks.
Offline comparisons covered events, cues, RNG, effects, positions, target,
cooldown, phase and melee state. Process-local RIDs can differ.

## Mod support and regression coverage

* Grouping remains restricted to the qualified pure composition. Custom
  spell worlds, counters and soul queries retain individual dispatch.
  Shared aim and melee inputs exclude arbitrary MOVE implementations.
  A derived provider could accept pose batching but implement different
  blocker selection. The new handoff therefore requires stock actor
  placement. Controlled physics verifies that a replacement can still
  deliver touch without exporting its poses for the melee shortcut.
* The existing spell cost cache compared numeric tickets without checking
  who issued them. Refresh cost policy, models and effect provider names
  when the registry instance or ticket changes. A controlled registry
  test checks both transitions, current skill changes and individual
  dispatch. Provider liveness is separate. Withdrawing a weak provider
  invalidates a book on the same ticket. Modified selection settings
  and revisions fail closed without changing a current entry.
* The real `shaman-mod` course checks rejection before publication,
  diagnosis against the offending package, corrected rescan, package
  and loose precedence, a custom spell and policy, live price (110),
  strength (11), extension from the same source and expiry. The expanded
  course doubles the learned book from 15 to 30 while retaining order,
  the expected choices and grouped dispatch. No new authoring limits.
* Real physics coverage includes elevated reach, full obstruction,
  a narrow post hiding only the nearest contact, alternate melee and
  touch witnesses, the same-frame capsule blocker and a stale-ticket
  fallback. The ordinary approach still produces Invisibility, Shock
  Touch and an actual melee swing. Uniform retains Paralysis instead.
* The review identified a possible provider swap during an individual
  aim read. Restore contact dispatch on the current world after the
  callback. An actual room test substitutes a world during the pose
  read and verifies the replacement receives the sweep exactly once.
  The focused retry course checks retained decisions, timer commitment,
  draws, payment and recovery at the existing injected failures.

## Evidence and remaining scope

The table lists exact directories below `main_project/tests/.runs/`.
All returned success, including baseline, development and repeated runs.
The two small scripts are `res://tests/npc_spell_cooldown_cases.gd` and
`res://tests/npc_flight_contact_cases.gd`, run headless with isolated
APPDATA, LOCALAPPDATA and logs. Retry used
`& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage retry`.
Other courses used the PH launcher. Mode is headless unless specified.
The Windows system certificate-store warning did not affect these local
checks.

| Course | Assertions | Run |
| --- | ---: | --- |
| Baseline pair-cost | 29 | `ph-population-headless-cdfcd79f44bc4c2a9138a19f094e3c72` |
| Baseline pair live | 29 | `ph-population-headless-4237ac1c48da46c6bf4c3146b9d85f19` |
| Owner, initial | 74 | `npc-spell-cooldown-2634c5f5208a495fb412945ee2dc413b` |
| Pair-cost, development | 29 | `ph-population-headless-4c9365e67478465c8b83eb190a7e6a6a` |
| Owner and publication | 78 | `npc-spell-cooldown-2cbdfa9aae2840759fe894ee12768551` |
| Contact witnesses | 12 | `npc-spell-cooldown-0c94788199b74f1b8d7220c852f669f6` |
| Optimized pair-cost | 31 | `ph-population-headless-a7a3d9dd0b9d4ce0839491e9d23415d8` |
| Optimized pair live 1 | 31 | `ph-population-headless-bcccc36097454a2eaa20797319e6457a` |
| Pair live, rendered | 31 | `ph-population-rendered-eb5599b24890409f98ab30c0c36071b6` |
| Pair live 2 | 31 | `ph-population-headless-bf10c78c0db24ca9b90c6b95c4ccd22f` |
| Pair live 3 | 31 | `ph-population-headless-78a5cde98e344d508ed6e79cd8ed25db` |
| Package and loose | 30 | `ph-population-headless-0919830d091f41b5a35d3c9032023b1d` |
| Ordinary approach | 60 | `ph-population-headless-db3b11380a9f4c019ac4f6332c6d105c` |
| Contact and custom MOVE | 14 | `npc-spell-cooldown-c39107abf5a04a1eb70350f0d7f083a4` |
| Uniform | 48 | `ph-population-headless-5e03fa85a26d4e03a6d6403e2be163f6` |
| Expanded book | 55 | `ph-population-headless-c488a8c9592347d2a92f3f3fae30a125` |
| Retry | 140 | `enemy-spellcasting-headless-9ac1b34182d3485a88b557ba0c088822` |
| Approach with provider rebind | 61 | `ph-population-headless-559cf2eaf77943a1b7eff2120f99063a` |

The optimized measurements include the registry and MOVE guards.
They precede the final individual-provider lookup repair and test-only
changes. Those changes do not affect the measured stock grouped
preparation. Stock release uses the same world instance. The last
ordinary course covered both the affected callback and stock release,
with matching events, cues, RNG, effects and work counts versus the
earlier approach. All 748 of its recorded inputs matched at review.
The uniform and enlarged-book courses used the corrected post-run
comparison that checks close candidates independently of melee weighting.
No DATA records, publication counts, persistence formats or UI changed.
Earlier native coverage is described in the
[selection ledger](PH-SHAMAN-TACTICS-2026-12-19.md).
No new native round trip or physical input review was run.

After child exit, verified 155 recoverable archive entries. The 18 owned
roots retain 160 files / 3,651,581 logical bytes. Cleanup including the
launchers removed 165 disposable files / 2,529,937 logical bytes. No
copied build or export. Global storage unmeasured.

The two optimizations are implemented and targeted-verified. Human
balance assessment, larger simultaneous groups, further release-phase
optimization and independent frame-pacing qualification remain open.
No parent IMP-041, joint integration, PH or milestone acceptance change.
Comprehensive qualification, broad regression, stress and platform runs
and Windows debug/release exports remain deferred, awaiting explicit
user instruction and authorization.
