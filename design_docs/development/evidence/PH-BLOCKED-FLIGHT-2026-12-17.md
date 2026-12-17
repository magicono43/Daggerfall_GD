# Obstructed flight in Privateer's Hold · 2026-12-17

The [covered Stealth follow-up](PH-STEALTH-2026-12-17.md) brought a nearby
bat into the five-rat chase. Its repeated search for an exit was a large
part of the slowest updates. This pass reduces MOVE's cost of checking
the same routes and fixes a placement read found during the mod review.
No NPC scheduling, route selection, Stealth, combat, RNG, DATA defaults
or native save schema changed.

## What changed

The encounter calls NPC movement after perception. A blocked direct step
can enter `_flight_detour`, using the currently resolved movement profile.
Only the existing qualified first dry step reaches
[ActorPlacement.first_air_route](../../../main_project/scripts/move/actor_placement.gd).
It admits a live actor, session, layout, player and physics space, then
proves the starting capsule. Custom providers, callbacks, door capabilities,
resizing, water or hazards retain the ordinary path.

* [The MOVE motor](../../../main_project/scripts/move/npc_kinematic_motor.gd)
  now prepares one `AirSweep` per admitted search. It holds the current
  body RID, transform, resolved margin, surface, physics space and query
  scratch. It updates the query origin on the way from a lift to a
  crossing or back to the original position. Every motion still runs the native
  full-capsule test. Only a single contact report is needed to reject a
  proposal. Ordinary movement keeps four contacts for collision response.
  See the [Godot 4.7.2 Jolt body motion implementation](https://github.com/godotengine/godot/blob/4.7.2-stable/modules/jolt_physics/spaces/jolt_physics_direct_space_state_3d.cpp#L276-L347)
  for the extra contact generation. No engine code was imported.
* Rejections use a constant failure value. Vertical and diagonal legs call
  the prepared sweep directly. Each angle now has one horizontal
  endpoint for all diagonal heights, preserving the order of vector
  additions. No candidate is sampled less often. Success still uses the
  shared travel correction, endpoint volume, current player and actor
  occupancy, loaded bounds, dry media and eight-metre cumulative limit.
  The actual step still has to pass its independent execution check.
* Scratch and prepared facts expire on synchronous return. The 48 retries
  below had the same bat pose and 48 different targets in space. Reusing
  a blocked route between ticks could miss a changed target, body or
  door. No cross-tick cache, new deadline, work deferral or native
  dependency was introduced. The selected waypoints and timers remain
  with NPC under the [movement contract](../NPC_MOVEMENT_CONTRACT.md).

## Matched performance

Windows, Godot 4.7.2 stable `ed1daf0bf`, Jolt, base commit
`d2ff44044a62816922c20efc4050d3edd761a666`. All 737 recorded file
hashes from the previous run matched before editing. A new baseline
matched that previous behavior digest. Each run has source and engine
identities, classic input hashes, reports, logs and comparison files
under `main_project/tests/.runs/ph-population-headless-<id>` unless
marked rendered. Ran the fixed course without competing workloads.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -BaselineRun main_project/tests/.runs/ph-population-headless-880ea65f09a34d939acc4d9639b6531b
```

All five rats pursued for more than 500 of the 720 ticks, with 42.393 m of
player travel. The bat (enemy-12) exhausted 129 segments 48 times starting
at tick 1 and every 15 ticks thereafter, the same 250 ms retry. The
other 672 ticks provide a control. Timings below are measured simulation
work in milliseconds. Motor time is nested in movement, itself part of
the callback. P99 uses nearest rank. The 16.667 ms count is a diagnostic
at 60 Hz. These are individual local runs without frame presentation.


| Build | Bat motor, mean on retries | Movement, mean on retries | Callback, mean on retries | Retries over 16.667 | Other 672 mean | All 720 mean | P99 | Max | All over 16.667 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Before | 4.945 | 9.267 | 16.363 | 15 | 11.295 | 11.633 | 17.492 | 20.549 | 19 |
| Prepared parameters and one contact | 4.633 | 8.918 | 15.919 | 11 | 11.270 | 11.580 | 16.967 | 24.368 | 14 |
| Full flight optimization | 4.195 | 8.279 | 15.194 | 1 | 11.205 | 11.471 | 16.154 | 18.444 | 3 |
| Final, including restore fix | 4.243 | 8.378 | 15.338 | 1 | 11.344 | 11.610 | 16.469 | 18.836 | 4 |

Final retry motor work fell 14.2% on average (median 4.930 to
4.225 ms), and retry callback work fell 1.025 ms. The instrumented
search now looks up its sample once. Part of the measured motor saving
is the removal of that per-leg observer lookup. The enclosing movement and
callback measurements cover the whole search. Overall average cost
changed little. Timing varies, especially the maximum. The final run
had one slow bat retry at tick 316 with another actor also testing
eight segments. Tick 174 spent 7.997 ms in enemy combat. Tick 233
spent 9.772 ms in movement, including 4.085 ms for enemy-5. Tick 579
combined movement and combat. These last three were outside the bat
retries. No attempt was made to change their scheduling or gameplay.

### Gameplay comparison

All four runs passed 65 assertions each. Comparing the non-timing
samples confirmed the same positions, travel, pursuit, motion results,
probe counts and 10,566 total segments. The four gameplay artifacts
were individually byte-identical across builds, including decision,
combat, player activity, sensing and RNG details. The eight new Stealth
rolls remained five on tick 0 and one each on ticks 79, 110 and 510.
Neither search timing nor the eligibility of any roll changed.

| File | SHA-256 |
| --- | --- |
| `kiting-behavior-trace.json` | `720B1FF48B874F034D7C76D7ED877D86AADA3A3C725669A00F780EE2DEFC8010` |
| `kiting-behavior-detail.json` | `BE832FD7FA974E71B4C424CE0D2E6D1ADF67CA0CEE5CDA3D5FD245F868CA4082` |
| `kiting-activity-state.json` | `D2D9ECD1542A858BD08FF63ADAD9CBDFE95A4041D6ED645EA7BA8420F1605DF5` |
| `kiting-player-steps.json` | `47624BB0B10582CBDF11578DF66D434A8F01E8E795AB763DADC57488700C7A6A` |

## Verification and mod review

* Headless `npc_movement_pipeline_cases.gd` passed 100 checks. It
  includes all 576 proposal legs at the limit (16 heights, 17 headings,
  16 final level probes), vertical, diagonal and level choices, a moving
  neighbor, fresh search and no actor mutation. Fifteen comparisons of
  the ordinary motor with one reused query cover the wall, floor, joint,
  clear motion after a rejection and changing origins. The separate
  `npc_kinematic_cases.gd` (19) and `npc_flight_cases.gd` (21) passed.
  The pipeline passed again after the placement fix below. The two
  smaller runs cover unchanged collision and flight behavior.
* The existing `flight-doors` course passed 332 headless and 353
  rendered checks. Both matched the unoptimized course for every
  `flight_door` field, including 252 position samples and four crossings
  alternating directions under a low header. The bat stayed blocked at closed
  and locked doors, never bashed or opened them, and could not refresh
  its clue by being obstructed. Door-owner opening allowed passage.
  Closing waited for the airborne occupant and restored collision on
  departure. The clue and door activation here are controlled.
* [The installed and loose case](../../../main_project/tests/ph_population_flight_mod_cases.gd)
  uses two original source markers in distinct placed blocks, the same
  candidate and stable actor identities. The managed patch supplies a
  0.004 m motion margin. The later loose body (1.7 m high, radius 0.44 m),
  speed (3.6 m/s), vertical increment (0.5 m) and four probes win. The
  actual floor blocks a downward proposal. The
  prepared and ordinary searches agree on both waypoints and the exact
  expiry (2,544,444,445 ns), leave the body in place, then the actor
  climbs in air mode. A disk edit cannot change the locked live ticket.
  No species or profile ID is special to the optimized code.
* Flight definitions reject swimming, a ground-only policy on a flyer,
  missing flight, a margin equal to its contact gap, a missing candidate
  and an unsupported candidate even if undrawn. All reject before DATA
  or actors publish. Corrected inputs publish and lock with the expected
  winners. No change to mod capabilities, resolution order, scripting
  access, RNG or the live content lock.

### Review findings and corrections

1. Automatic startup committed the first valid package before negative
   rescans. The test now stays in setup until validation finishes. It
   records a bounded issue sample and a Boolean publication check, avoiding
   repeated serialization of the active catalog on failure. The original
   failure is preserved as a compact diagnostic.
2. The old two-room fixture lacked a player dungeon context and expected
   the pre-caster list of three candidate types. The isolated package now
   uses PH's fixed dry context and checks the current five candidates and
   their weights against the stock caster patch. A stopped simulation
   ends the dependent flight checks with the ground diagnostic. No
   production readiness check was relaxed.
3. A cold restore added `door-capable` alongside `flying-melee` in the
   captured rules. This was the only difference in all ten owner
   snapshots. Native placement checks every body, including sleepers.
   [NPC movement](../../../main_project/scripts/npc/movement.gd) now gives
   MOVE a detached surface from the current profile for that check without
   retaining a previously unused policy. Existing validated cached profiles
   still serve hits. An uncached profile needs one scoped DATA read per
   such body at placement. This is a possible load cost, unmeasured at
   larger populations. Normal decisions still retain profiles. The reader
   reran against **the same saved generation**, with no normalization of
   the payload or exemption from equality. All ten owners matched.
   No availability, activation or death replay occurred. A deliberately
   obstructed restore failed, released the visit and actors, then recovered
   with the same generation after the obstruction was removed.

## Focused run record

All PH rows use `verify_ph_population.ps1` with the selectors above.
For the reader use `-SourceRun` with the flight-mod writer root. The
flight-only run differed from baseline in the two MOVE scripts. The
final chase, reader and both door runs share identical recorded sources,
also including the NPC placement read and the updated mod case.
The earlier successful writer remains the fixed input for the failed
and repaired readers. The later eligibility assertion observes the
same true simulation gate. The placement repair applies to the reader.
Revalidated the negative cases after adding the dry layout context.

| Selector or comparison | Run ID |
| --- | --- |
| Previous chase, read only | `281ab4ae71a54b0fb99356c7c84e0480` |
| kiting-crowd before | `880ea65f09a34d939acc4d9639b6531b` |
| kiting-crowd intermediate | `5dbb604d71a74d2697ac79ffa1d49bf6` |
| kiting-crowd flight changes | `9947daf82b134a3aa940b1dd01c3dd5d` |
| kiting-crowd final | `8cd1d27fe4f14fa1aaf2f46d5b57b813` |
| Previous flight-doors, read only | `4018e9dc7f624ff6bf78d1eecf82f7fe` |
| flight-doors headless | `d2d50d46be3f421a83f6c984a2d104a6` |
| flight-doors rendered | `836c6446ad894eba9edd4749df64cef9` |
| flight-definitions (23 each) | `1a1ad8fee02547a09c811038dadb4111`, `be498f005d8f4876b9bb01c095878875` |
| flight-mod (81) | `46bef714a2db4ae6a4a480f46b4718a1` |
| flight-mod-reader (60) | `e5e2c69f820547adad6a05737dc482d1` |

Short owner logs remain under `main_project/tests/.runs/air-search-20261217`
(`pipeline-a`, `pipeline-b`, `pipeline-c`, `kinematic`, `flight`, `modcheck`).
The Windows sandbox reported its usual root certificate store diagnostic.
No script errors were accepted in passing runs. Successful PH runs
kept reports, logs, identity files, captures and verified recovery
archives. No copied builds. For failed headless diagnostics, retained
the reports and verified archived inputs before removing disposable
storage. The first diagnostic retains all 21 checks in
`diagnostic-summary.json` with six repeated active catalogs omitted
and the original digest recorded. Both identical 661,802,024-byte
copies were removed after verification.

| Diagnostic only | Headless ID |
| --- | --- |
| Locked setup | `3f26da9f453948b2a016317b7b5257ad` |
| Layout, gate and ground diagnosis | `cc28058767ae4af2aad953c6b6832544`, `8daefbdbb24d40c18d4d78958835a102`, `1db02cd7665a46ab874e4811afce176b` |
| Sparse profile restore mismatch | `d7dc951ba42b42cbb894a821a654c009` |

The focused review has no remaining known issue in these checks.
Other dungeons, mod combinations, human play, general pathfinding
and IMP-020 acceptance remain open. Comprehensive regression,
stress and platform qualification and Windows debug/release exports
are deferred, awaiting explicit user instruction and authorization.
