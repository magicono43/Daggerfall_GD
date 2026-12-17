# Obstructed flight retry, 2026-12-17

## Decision

Try 500 ms of eligible movement time after a stock flyer has exhausted its
air detours. The [earlier flight pass](PH-BLOCKED-FLIGHT-2026-12-17.md)
kept 250 ms. The stock bat and imp share this policy. An opening may now
take an extra quarter second to exploit. The first search still runs
immediately. This trades reaction time for fewer complete searches while
blocked. There is no change to probe order, collision, route execution,
flight speed, melee, Stealth, perception or grounded retries.

* [NPC](../../../main_project/scripts/npc/movement.gd) uses the existing
  deadline only after an unsuccessful air approach or detour with no
  route left. A selected route that fails its execution probe keeps the
  original retry. The current expiry, target, mode, forced movement and
  retirement rules continue to govern waiting and invalidation.
* [DATA](../../../main_project/scripts/data/npc_movement.gd) recognizes
  the shipped 250 ms field by its published provider at that failure
  boundary. This point lookup is included in the cost below. An authored
  `retry_ns`, even an explicit 250 ms override, retains its value. Avoid
  changing the raw profile because successful waypoints use that same
  value for travel allowance and native restoration checks exact profile
  equality. No new DATA, schema, retained decision, SAVE field or
  migration. Existing deadlines are honored until the next search.

## Comparison

Godot 4.7.2, Windows, Jolt, base `1ddd393a7`. Fresh isolated
`verify_ph_population.ps1 -Focus kiting-crowd -CrowdCount 5` in each
mode before and after, fixed seed and opening clock, 720 steps at 60 Hz.
No competing game or build. Equal engine and classic/effective manifests.
Only the two production scripts differed among the 737 hashed inputs in
each pair. Checked final hashes against the workspace. The chase provides
its own callback, phase, movement and geometry observations. The combat
profile comparator is for a different course. Compare like modes only.

| Work or timing (ms) | Headless 250 | Headless 500 | Rendered 250 | Rendered 500 |
| --- | ---: | ---: | ---: | ---: |
| Exhausted searches | 48 | 24 | 48 | 24 |
| Search segments | 6,192 | 3,096 | 6,192 | 3,096 |
| Bat motor, total on searches | 207.407 | 104.114 | 207.196 | 102.284 |
| Bat motor, mean per search | 4.321 | 4.338 | 4.317 | 4.262 |
| Mean movement, all updates | 3.991 | 3.702 | 4.026 | 3.829 |
| Callback mean, all updates | 12.054 | 11.449 | 12.392 | 12.156 |
| Callback p95 | 15.884 | 14.617 | 16.609 | 15.916 |
| Callback p99 | 18.509 | 16.577 | 18.700 | 17.578 |
| Callback maximum | 24.316 | 17.706 | 22.722 | 20.043 |
| Updates over 16.667 ms | 18 | 7 | 34 | 23 |
| Mean on 24 omitted search ticks | 16.622 | 10.721 | 16.863 | 11.179 |
| Mean on 24 retained search ticks | 16.310 | 15.806 | 16.888 | 16.852 |
| Mean on 672 other ticks | 11.739 | 11.320 | 12.072 | 12.023 |

The repeatable saving is 3,096 fewer segment tests per blocked bat in
12 simulated seconds here. On the 24 skipped rendered searches, slow
updates fell from 12 to zero. Of the 24 retained searches, 14 exceeded
16.667 ms in each rendered run. The remaining 672 updates had eight
and nine slow updates respectively. Both rendered maxima were outside
bat searches. One timing pair per mode, so avoid attributing all of the
mean or maximum change to this edit. Timers are nested, and rendered
callback timings exclude full display latency.

## Behavior

The first search remained at zero-based tick 1. Subsequent retries came
every 30 ticks instead of 15. There were 129 segments on each attempt.
All five rats had pursuit destinations on every update. Player travel stayed
42.393 m headless and 42.458 m rendered. All four runs checked 32,400
enemy presentation samples each. Headless passed 65 assertions each,
rendered 86 each.

The raw movement digests differ as intended. Compared every detailed
state within each mode. Only `enemy-12.retry` and 24 transitions from
`blocked_wait` to `wait` differed. At 16,666,667 ns per packet the new
deadline was 250,000,000 ns later on 360 samples, 5 ns earlier on 359,
and identical initially. The five ns is rounding over 15 packets.
All other movement fields, actors, poses, combat, sensing and RNG agreed.
The player activity and step files were byte-identical. Removing only
timers and the skipped bat results and probes also left identical
per-tick movement samples.

## Reaction and override checks

* Both headless `flight-doors` courses passed 332 checks. The bat still
  respected closed and locked doors, retained the clue age, made four
  full-height crossings under the header, and prevented closure on an
  occupied aperture. A temporary fixture added a loose
  `npc.movement/profiles/flying-melee` patch with only
  `{"retry_ns":250000000}`. This recovered all 252 observations from
  the prior door control. The new default had 257 observations. The
  difference was five additional stationary 50 ms samples starting at
  index 102 after a clue changed during blockage, before door opening.
  Removing those five made the complete door observation identical.
  The four crossings shifted from indices 205/220/238/247 to
  210/225/243/252. The fixture was restored to its original SHA-256.
* The headless [movement pipeline](../../../main_project/tests/npc_movement_pipeline_cases.gd)
  passed 119 checks including raw override precedence, unchanged
  waypoint lifetime, wall, floor and moving occupant checks. The
  headless `flight-mod-reader` passed 60 checks using the earlier
  [verified modded flight writer](PH-BLOCKED-FLIGHT-2026-12-17.md).
  This covers one prior save.
* The measured blocked flyer was a bat. Imps share the profile but
  their behavior was not separately measured. A new direct opportunity
  can be missed during the extra wait. No increase beyond 500 ms was
  tested.

## Local evidence

Under `main_project/tests/.runs/ph-population-<mode>-<id>` from
[the focused launcher](../../../main_project/tools/verify_ph_population.ps1).

| Mode and focus | 250 ms or writer | 500 ms or reader |
| --- | --- | --- |
| Headless kiting-crowd | `01fc29dec2cd4716a5fc93a6d186ae70` | `e0f98da55f144976aaad5ee8b0df6b78` |
| Rendered kiting-crowd | `d15b0ab57bd24ddc8655b861b6efecc8` | `df0243258b43433d897ea8fda76948c1` |
| Headless flight-doors | `ecc1dcd40d5740f48e03b455858f9458` | `d21c6d2dbb2f42bca1aca5a1875c1b46` |
| Headless flight-mod-reader | `46bef714a2db4ae6a4a480f46b4718a1` | `6cebf8c1001f400cb42271e112efd5bc` |

Earlier door control `d2d50d46be3f421a83f6c984a2d104a6` and writer were
read-only. The seven new population roots were compacted with verified
input archives. Together with `ph-flight-retry-20261217/policy` they
retain 125,994,956 logical bytes, with 16 large JSON reports and traces
transparently compressed and verified. No copied build or disposable
profile remains. The headless sandbox reported its usual certificate
store warning. No script errors. Comprehensive gameplay or platform
qualification and Windows debug/release exports remain deferred awaiting
explicit user authorization. No readiness change.
