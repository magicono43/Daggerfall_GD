# Privateer's Hold melee and ground detours · 2026-12-17

The [previous chase](PH-BLOCKED-FLIGHT-2026-12-17.md) had three slow
updates outside the bat's retry schedule. This targeted performance
pass changes the cost of checking those cases. It does not reduce the
frequency of any sense, attack opportunity, path search or flight retry.

## What changed

* [Enemy melee](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) checks the current
  target and live player capsule on a fresh, eligible stock opportunity.
  A conservative distance miss avoids full intent construction and repeated
  owner and geometry reads. The bound is the same one used for contact.
  Keep the current source, model, rank, weapon preference, condition and
  recovery checks. Uncertain, protected, bash, resumed and custom cases
  use ordinary admission. The shared step still ends before full intent,
  any handoff or exit. No pose or target decision is cached.
* [Physical settlement](../PHYSICAL_SETTLEMENT_CONTRACT.md#current-melee-reads)
  asks the stock dungeon whether the exact layout is active. Collision is
  always ready on that view. Other or stale views still use full readiness.
  A positive paired check for an enemy can cover the first active slot
  after local selection, or the next phase after an explicitly empty
  payload or strike. Local flags expire on consumption or return. Never
  carry one across a real effect, numeric work, equipment wear, health
  write, callback, next component or retry. Activity, simulation gates,
  RNG, reaction, terminal checks and ownership of unfinished work remain.
* [NPC movement](../NPC_MOVEMENT_CONTRACT.md) leaves clearance and the
  first door response ahead of detours. A still-blocked door-capable
  or resizable ground actor can requalify for a fresh ordered MOVE
  search on a dry first fragment. No earlier space or support result
  survives the handoff. MOVE can stop a rejected proposal on deflection
  after testing the step. A chosen route still needs a new short probe.
  The authored directions, budget, expiration, retry time and ordinary
  fallback remain. Waiting longer to retry or reusing a blocked answer
  could miss a moving player, changed body or opening door.

All changes use current owners and locked data. No retained result,
schema, native SAVE, content inventory, initialization pass or scheduling
change. The synchronous reads end inside the current operation. Existing
unsettled deliveries still block capture until their consumers finish.

## Matched measurements

Windows, Godot 4.7.2, fixed zero seed, DATA opening clock, five-rat
`kiting-crowd`, 720 simulated updates at 60 Hz. Fresh before and after
runs used the same test code. For the control, the four production files
matched Git `55450b001`. Restored the optimized files by exact edits and
verified their hashes. Only those four files differed in each matched
source inventory (737 entries per chase, 739 for combat). All 742
distinct inputs from the final combat, chase and room inventories
matched the workspace at review. Times in ms measure host work.
Displayed frame intervals are outside this comparison. No concurrent
game or build jobs. Percentiles use nearest rank.

| Headless chase | Original | Optimized |
| --- | ---: | ---: |
| Host mean | 11.962 | 11.427 |
| Host p95 / p99 | 15.720 / 16.964 | 15.178 / 16.480 |
| Host maximum | 18.505 | 17.377 |
| Updates over 16.667 ms | 12 | 4 |
| Enemy combat mean, all updates | 1.127 | 0.927 |
| Enemy combat mean, 192 with eligible offsets | 2.651 | 1.936 |
| Enemy combat mean, other 528 | 0.573 | 0.561 |
| Movement mean | 3.895 | 3.803 |
| Archer motor mean, four long searches | 2.735 | 1.422 |

| Zero-based update | Host before → after | Relevant work before → after |
| --- | ---: | --- |
| 174, rat hit and three actors with offsets | 17.907 → 17.219 | Enemy combat 7.979 → 6.924 |
| 233, blocked archer | 18.505 → 13.953 | Movement 9.104 → 6.405, archer motor 3.792 → 1.873 |
| 579, six actors with offsets | 15.078 → 13.634 | Enemy combat 3.295 → 2.108 |

Tick 233 still tested eight directions in order, seven rejected on
deflection. The archer kept all 11 segments that tick and 30 long
proposals across its four searches. The optimized run exceeded 16.667 ms
at 136, 174, 316 and 436. Three coincide with the bat's unchanged
250 ms retries. The previous retained control also had four slow updates.
A noisier intermediate candidate averaged 12.468 ms with 31 slow updates.
One pair cannot establish a reliable reduction in hitch count.

Separate temporary timed wrappers around physical methods in both builds
showed eight validity checks becoming six on each of two hits and three
becoming two on each of three misses. On `enemy-melee-6` the validity
time fell from 1.199 to 0.890 ms. All 12 permission checks, three effect
phases including the rat strike, wear, health and activity boundary still
ran. Full instrumented resolve on that hit was almost flat at 4.516
versus 4.509 ms. The other hit went from 5.126 to 4.867 ms. These nested
times include probes and cannot be added to host timings. Removed both
sets of wrappers and verified source restoration.

The independent `performance-combat` profiles matched in the offline
comparator (42 actors, 256 updates, 801 checks each). Mean enemy combat
fell from 0.831 to 0.687 ms and p95 from 2.145 to 1.539 ms. Mean host
time went from 10.501 to 10.203 ms and p99 from 17.250 to 16.175 ms.
Maximum host time increased from 22.838 to 24.179 ms. Both peaks were
update 217, dominated by player combat (15.015 → 15.646 ms, enemy
combat 0.355 → 0.363 ms). Player combat mean was 0.929 → 0.928 ms.
The two player attack peaks remain outside the enemy optimizations.

## Gameplay and independent rendered check

Headless gameplay trace, detail, final activity and player steps were
each byte-identical across the retained control, fresh pair, intermediate
and both instrumented runs. SHA-256 prefixes in that order are
`720b1ff48b87`, `be832fd7fa97`, `d2d9ecd1542a`, `47624bb0b105`.
All 720 comparisons of positions, travel, pursuing actors, movement
results and per-actor segment counts matched. All five rats pursued
throughout, 42.393 m travelled, 10,566 segments, 15 activity commits.
Stealth assigned five rolls at tick 0 and one each at 79, 110 and 510.
The separate combat trace and behavior digest also matched exactly
(`d3714c99437a` and `f8bd425b3e49`), including six contacts and the
positive player hit.

The two rendered runs passed 86 checks each and matched all four
artifacts byte for byte (`2890ae3aba42`, `91357d1f3fc2`, `0e0b8480ca55`,
`b13b9d81d083`). The same per-update comparisons passed with 10,505
segments, 42.458 m and 14 activity commits. Player motion already differs
between modes at tick 1 in the original code. In both rendered runs the
last of eight rolls was at 518 instead of 510. Compare within each mode.

Rendered eligible combat averaged 2.617 → 1.915 ms and the archer motor
averaged 2.757 → 1.423 ms across the four searches. Host mean was
12.316 → 12.387 ms, p99 17.618 → 17.880 ms, maximum 19.654 → 19.635 ms.
23 → 27 updates exceeded 16.667 ms, including 17 → 19 on bat retries.
Higher movement, player motion and sensing averages (respectively
+0.080, +0.075 and +0.045 ms) offset the enemy combat saving of 0.180 ms.
There is no demonstrated overall rendered speedup. Each build in
each mode retained 48 bat retries.

## Mod support review and corrections

* Added coverage where the previous room fixture only varied movement,
  sensing and body definitions. The installed `data.enemy-attacks-v1`
  profile keeps the orc's attack policy with reach 6.75 and scale 2.
  A loose prediction of 1 m wins independently. The live east capsule
  falls between the 13.5 m commitment and 14.5 m start bounds. The
  south actor tests a distant eligible exclusion and the same check with
  extended reach. Neither authorizes a hit through the solid door.
  The door policy, hearing through cover, zero probes, body clearance
  and refusal cases pass at the consumer.
* Invalid managed reach is rejected with attribution to its patch
  despite the later loose prediction. No candidate or actor is published.
  Fixing it and rescanning keeps the loose field and the other overrides.
  This negative run predates the final ticket copy, source guard and two
  live assertions. None participate in content publication or repair.
  Stock room entry independently verifies both orcs can detect the
  player without sight behind the closed doors and awards one practice
  credit for the minute.
* Kept NPC's ticket detached and guarded empty source selections.
  Custom providers, a nearer bash, equipment recovery, stale geometry,
  protection and a tangent predicted contact cannot use a distant miss.
  Door-capable six- and eight-probe controls agree with individual
  probes on failure, selected destination, travel and deadline. A
  supplied route and invalidation still exercise the provider path.
  Custom physical restrictions remain ordered and player practice
  cannot use the enemy-only reuse. No new mod API, hard-coded actor
  exception, profile cap, permission or provider callback is required.
* Fixed a stale controlled recovery receipt that omitted `stop_attack`.
  Its old console summary could appear green after a script error
  skipped delivery assertions. The expanded movement fixture needed
  CHAR limits and units. Corrected both test setups and reran. The
  earlier `probe` and `route2` diagnostics do not count as passes.

No known unresolved finding in the reviewed paths. Unrelated mod
combinations, other locations, human play and parent/joint acceptance
remain outside this evidence. No SAVE state changed. Comprehensive
regression, stress and platform checks and Windows debug/release exports
are deferred, awaiting explicit user instruction and authorization.

## Reproduction and retention

Use `main_project/tools/verify_ph_population.ps1` with the listed
`-Focus`, `-Mode headless` unless indicated, `-CrowdCount 5` for
kiting and `-CapturePerformance` for combat. Use the matched before
root as `-BaselineRun` for headless behavior comparisons and
`compare_performance.ps1` for the combat profiles. Rendered comparisons
used independent runs and offline file and sample checks. IDs below
are suffixes under `main_project/tests/.runs/ph-population-<mode>-<id>`.

| Selector | Before | Optimized |
| --- | --- | --- |
| kiting-crowd (65 each) | `1451262ac5944e6abc16397dc4f99c6f` | `10db9f7ca4e7447281fd341e36c7e423` |
| kiting-crowd rendered | `7dc26ef86dec46078125b303b3b67236` | `fb50df5fec4341fa855f8c63572a4171` |
| kiting-crowd with temporary counters | `ce89e6987524450a9e38310059c4202c` | `d903ae604f144a8fbe42a09dca94e9b1` |
| kiting-crowd prior read-only / intermediate | `8cd1d27fe4f14fa1aaf2f46d5b57b813` | `e7b0bb8f03de4ae481c710158139ef38` |
| performance-combat | `02d53858a7014ef98ae77c0ca186a82c` | `0b5651c03e5649e39204414e45b9ec88` |
| back-rooms-stealth (31) | | `6f560bb1ac264381abe1cd92639befc1` |
| back-rooms-mod (36) | | `37ac6ae241c7404da6c02103e3528694` |
| back-rooms-refusal (36) | | `57025da7083943f6872857d83b000979` |
| back-rooms-invalid (9) | | `b1e9635ce8e541fd9ab078b9d630017d` |

Focused headless owner logs under `main_project/tests/.runs/ph-melee-20261217`
include melee preparation (`hit2`, 39), waiting reads (`waiting`, 591),
activity boundary (`boundary`, 32), contact bounds (`reach`, 43) and
movement pipeline (`route3`, 115). The sandbox's Windows certificate
store diagnostic recurred. No passing run had a script error.
The 13 new PH runs retained logs, input archives, reports, identities,
review captures and traces. Direct compaction removed 175 disposable
files totalling 4,361,748 logical bytes. No copied build or export was
created. The earlier chase remained read-only.
