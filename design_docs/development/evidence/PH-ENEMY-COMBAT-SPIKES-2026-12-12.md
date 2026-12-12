# PH performance 13 — Enemy melee at 60 Hz

2026-12-12 · [Assignment and commands](../handoffs/PH-POLISH-ENEMY-COMBAT-SPIKES-PROMPT.md)
· [IMP-020](../tasks/IMP-020.md) · [IMP-019](../tasks/IMP-019.md)
· [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md)

**Result for review.** Across two 20-second chases per build, mean enemy
combat time fell 14.4% and p99 fell from 3.590 to 2.868 ms. All four fixed
spikes improved, with the largest falling from 9.396 to 7.263 ms.
All four still exceeded 5 ms. The two expensive misses reached physical
settlement. The other eight misses failed the early range test.

## What changed

Paths below start at `main_project/`. All changes use GDScript. No changes
to native adapters, data, publication order, RNG, TIME, SAVE format or rate.

- `scripts/combat/enemy_attacks.gd`, `scripts/session/enemy_waiting_read.gd`
  and `scripts/session/m2_encounter_facts.gd` share WORLD and ITEM checks
  between consecutive pure stock reads. Each actor still gets live flags.
  The [step read](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md#ph-melee-reads-at-60-hz)
  ends before intent, new contact or delivery and at failure, return or retirement.
  The existing waiting-only interface still cannot admit an attack.
- `scripts/combat/physical_settlement.gd` validates both actors together
  on each positive stock check. Failed proofs, exhaustion continuation
  and custom dispatch use the ordered individual path. Natural source
  selection reads the current admitted model privately, validates both
  ranks and returns a detached source. Public projections remain detached.
- `scripts/char/actor_state.gd` shares the published reflex table across
  cadence and component gates by stock registry and ticket. Player selection
  and level stay live. Replacement, retirement and disposal clear the read.
  See [physical reads](../PHYSICAL_SETTLEMENT_CONTRACT.md#current-melee-reads)
  and [lifetime](../COMBAT_IMPACT_STATE_CONTRACT.md#persistence-and-verification).
  No cached roll, target decision, provider result or completed action.
- The [focused checks](#focused-checks) describe the test changes. The two
  task records, PH review and three contracts above carry the delivery notes.

## Fixed chase

Windows, HEAD `df9cff6`, Godot 4.7.2 stable `ed1daf0bf` (console SHA-256
prefix `c8f0a6bc45a19b33`), standard adapters, `ph-population-v1`, DATA
opening clock and 32 zero seed bytes. Run IDs below identify
`main_project/tests/.runs/ph-population-<mode>-<id>/`. Fixture values
apart from sandbox, engine, classic and effective source manifests matched
within each course. Classic prefix `cc94fd2116ccd2c6`, chase effective
`d56d9665c2ba8088`. No competing measurement jobs.

| Headless kiting-crowd | ID | Use |
| --- | --- | --- |
| [Point 12](PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md) | `abb704fe76cf4b3ea343d41f632428fe` | Prior to final validator guard |
| A | `0ebfec6479ee4670bfbf462d60f0d0b1` | Current pre-edit control |
| PA | `7e391e21104049de81f602f5fbf649c1` | Instrumented control |
| PB | `4b0ec92c37aa49799c826f40dbea5e79` | Instrumented candidate |
| B | `f14620f20a1845bfae11ea770423e3ac` | Final candidate |

All four fresh runs passed 65 launcher assertions apiece. Verified full
SHA-256 equality across all five for behavior `7bd2221932963c62`, detail
`57a0ab379e94741a`, final activity `5fe6109c225e2916` and player steps
`52b548fab03dfac0` (prefixes shown). All 720 ordered sample results matched,
including 5,253 actor movement results. A and B each traveled 41.420924 m
and committed activity 15 times. The retained control is compatible
despite the prior validator change.

Timings throughout use ms in **mean / median / p95 / p99 / worst** order,
nearest-rank percentiles. Fixed groups use any nonempty eligible offsets.
A marker requires the same attack ID at the previous zero-based index
and a false-to-true transition. Draws are whole-tick logical combat deltas.

| Group | Ticks | A | B | B faster |
| --- | ---: | --- | --- | ---: |
| Enemy combat | 720 | 1.034/0.688/2.228/3.367/9.396 | 0.879/0.533/2.036/2.987/7.263 | 692 |
| No offsets | 528 | 0.632/0.634/0.806/1.140/1.281 | 0.510/0.517/0.585/0.713/0.778 | 504 |
| Offsets | 192 | 2.139/2.041/3.297/8.491/9.396 | 1.893/1.842/2.715/7.094/7.263 | 188 |
| Offsets without new marker | 180 | 2.035/2.039/3.192/3.564/3.810 | 1.805/1.827/2.649/3.038/3.091 | 177 |
| Whole step | 720 | 10.318/10.062/12.357/15.051/19.911 | 9.989/9.818/11.507/13.691/16.022 | — |

Fixed update compute exceeded 1/60 s at indices 80, 140, 208 and 480 in A
and never in B. Only 140 and 208 overlapped expensive melee markers.

| Index | enemy / enemy-melee suffixes | Result | Draws | A → B | Instrumented resolve PA → PB |
| ---: | --- | --- | ---: | --- | --- |
| 65 | 43 / 3 | miss | 2 | 6.037 → 5.126 | 3.587 → 2.843 |
| 95 | 15 / 4 | miss | 2 | 5.852 → 5.317 | 3.526 → 2.886 |
| 140 | 45 / 5 | hit | 6 | 8.491 → 7.094 | 6.857 → 5.722 |
| 208 | 44 / 6 | hit | 6 | 9.396 → 7.263 | 5.990 → 4.844 |

These were the only ticks above either 4 or 5 ms in both fixed samples.
Each had one physical contact. Other simultaneous start queries missed
(two, two, one, one respectively). The first two resolutions drew body
part and failed the monster component gate. Hits also drew critical,
hit, damage and strike phase. The eight zero-draw marker misses had no
resolution. Every contact query on those ticks rejected by range.
For attacks 7–14 respectively, index and A → B time were
354 (2.260 → 2.127), 407 (2.230 → 2.115), 474 (1.962 → 1.734),
512 (1.930 → 1.781), 549 (1.549 → 1.480), 598 (1.161 → 1.140),
617 (2.110 → 1.936) and 654 (1.469 → 1.515).

### Attribution

Temporary test wrappers recorded per-tick calls, actors, contacts and roll
keys inside the session enemy phase. Times below are **inclusive totals**
in ms over 720 ticks, with nested rows kept separate. PA ran before production
edits. Wrappers were removed and restored source hashes checked before
ordinary comparisons. Call counts were identical unless indicated.

| Stage | Calls | PA → PB |
| --- | ---: | ---: |
| Session enemy advance / possible-boundary guard | 720 each | 903.39 → 783.43 / 7.12 → 7.13 |
| COMBAT advance / scheduled actors / idle clocks | 720 / 5,253 / 420 | 887.88 → 767.91 / 752.27 → 552.27 / 38.22 → 16.58 |
| Waiting probe / returned waiting | 5,252 / 3,825 | 249.67 → 156.43 / 258.49 → 165.01 |
| No intent / start miss / failed opportunity / admitted | 441 / 404 / 7 / 13 | 85.23 → 63.45 / 243.72 → 204.01 / 13.92 → 8.18 / 23.04 → 16.31 |
| Wind-up / recovery including markers / finished | 266 / 284 / 13 | 51.38 → 37.60 / 83.00 → 64.68 / 2.57 → 1.97 |
| Context / waiting or step setup | 3,526 → 1,853 / 1,207 → 1,405 | 78.39 → 42.24 / 70.46 → 83.62 |
| Full restriction read / profile / CHAR capabilities | 1,849 / 1,429 / 1,429 | 136.01 → 41.31 / 21.10 → 21.15 / 12.28 → 12.36 |
| Movement intent / ITEM source list / physical source capture | 865 / 424 / 424 | 139.05 → 117.11 / 9.78 → 9.94 / 40.61 → 14.64 |
| Enemy source recheck / contact / opportunity draws | 999 / 436 / 33 | 36.20 → 36.27 / 52.48 → 51.38 / 1.47 → 1.41 |
| Marker entry / delivery entry / actual physical intake | 297 / 289 / 4 | 26.79 → 23.18 / 21.53 → 17.89 / 20.04 → 16.38 |
| Resolve / activity boundary / ground retry | 4 each | 19.96 → 16.30 / 3.62 → 3.62 / 3.47 → 3.47 |
| Activity intake / acknowledgement | 4 each | 1.85 → 1.86 / 0.61 → 0.63 |
| Settle / component / validity checks | 4 / 4 / 22 | 15.68 → 11.95 / 6.83 → 5.31 / 6.07 → 3.63 |
| Numeric context / reflex / physical draws | 4 / 4 / 16 | 2.93 → 1.39 / 1.52 → 0.06 / 0.55 → 0.57 |
| Effects / wear / health / impulse stage | 6 / 2 / 2 / 4 | 0.22 → 0.23 / 0.15 → 0.16 / 0.62 → 0.55 / 0.09 → 0.09 |
| Synchronous listeners / feedback / M2 listener / target release | 4 each | 1.73 → 1.83 / 1.62 → 1.72 / 0.06 → 0.06 / 0.58 → 0.59 |

The broad session flush never ran. The four physical boundaries each
settled actual player activity before rolls. Marker and delivery entries
include already marked recovery work. Each physical miss required three
validity checks and each hit eight. PB proved all 22 pairs afresh, leaving
two individual post-reaction checks out of the prior 46. Geometry still
ran 22 times and physical source validity 1,021 times. Step setup cost
more, while context count and the cost of full restrictions fell.

Of 424 starts, 20 made contact and drew an opportunity gate. The 13
admissions also drew an interval. Of 12 new markers, four made contact.
Across both kinds of query in each run, 400 rejected by range. The other
36 tested 4,068 ordered samples (113 each), with 526 eligible points,
24 blocker lists (90 entries), 24 first paths and 24 actual rays. Building
and filtering points cost just 3.545 ms total in PA, 3.436 in PB. Skipped
a geometry cache or lazy search. Even eliminating that whole cost would
save under 0.005 ms per tick on average, with additional risk to numeric
boundaries, rejection order and custom calls.

## Natural chase

D3D12 Forward+ on Intel UHD 630, 1152×648, VSync 1, uncapped, 60 Hz.
Flat route, 3 s warm-up then 20 s with production pacing, AI details,
HUD, map, sprites and world draw on. The same 45 residents and five
pursuers were present on every measured tick. Rendered setup
`ec28ada6d8564a99a9459eeb9a1609e2` passed 75 checks first. Each ordinary
run passed 85. No extra timers. Hashes are for `natural-frames.json`.
Rats 14, 15, 43, 44 and 45 pursued throughout. Total scheduled actor
steps were 17,241 in A and 17,229 in B. The rats spent 7,960 vs 7,746
steps approaching and 775 vs 1,082 facing. All runs ended with clear
occupancy and no attack or player recovery hold.

| Run | Rendered ID | SHA-256 prefix | Travel m | Activity commits |
| --- | --- | --- | ---: | ---: |
| A1 | `8bc8b3dec2b3415d98143bb4e4a334c5` | `ad8cd29a6818fa9f` | 70.886081 | 21 |
| A2 | `ca002eed3bbd4ac69cb06d54ba2e59bb` | `e29d92dd56e85212` | 70.945218 | 20 |
| B1 | `8851377c46f9406c9d9196caaa2edda5` | `96d99befb2b54228` | 70.886112 | 20 |
| B2 | `8f08d61bafb249a684687a104df8fe81` | `6f683a6b3ec9900c` | 70.945148 | 20 |

Overlap means combat above 4 ms on a physics callback longer than 1/60 s.
The last two rows in each table remeasure [point 12](PH-PLAYER-MOVEMENT-PIPELINE-2026-12-12.md#natural-chase)
from retained samples. Its separate final validator run ends in `2961`,
hash `c35ff50f344bb51c`. Neither historical sample enters A or B.

| Run | Ticks | Enemy combat | >4 / >5 | Physics | Overlap / overruns |
| --- | ---: | --- | ---: | --- | ---: |
| A1 | 1,200 | 1.048/0.737/2.191/3.590/9.428 | 5 / 1 | 11.994/11.760/13.869/15.247/20.399 | 1 / 7 |
| A2 | 1,201 | 1.043/0.753/2.332/3.525/4.435 | 3 / 0 | 11.980/11.701/14.159/16.141/21.968 | 1 / 11 |
| A pooled | 2,401 | 1.046/0.745/2.286/3.590/9.428 | 8 / 1 | 11.987/11.727/14.032/15.907/21.968 | 2 / 18 |
| B1 | 1,200 | 0.899/0.581/2.194/2.881/4.932 | 1 / 0 | 11.751/11.499/13.722/16.083/20.407 | 0 / 11 |
| B2 | 1,201 | 0.892/0.576/2.083/2.859/3.315 | 0 / 0 | 11.691/11.479/13.439/14.321/20.279 | 0 / 3 |
| B pooled | 2,401 | 0.895/0.578/2.132/2.868/4.932 | 1 / 0 | 11.721/11.487/13.595/15.419/20.407 | 0 / 14 |
| Point 12 B1–3 | 3,601 | 1.052/0.739/2.340/3.578/9.827 | 10 / 6 | 11.889/11.595/14.186/16.143/21.900 | 3 / 22 |
| Point 12 final | 1,200 | 1.066/0.743/2.365/3.601/8.709 | 4 / 2 | 12.113/11.785/14.860/16.904/20.151 | 2 / 16 |

| Run | Draws | Frame interval | >1/60 s | Multi-step | FPS |
| --- | ---: | --- | ---: | ---: | ---: |
| A1 | 1,185 | 16.869/16.525/18.706/28.450/40.326 | 501 | 14 | 59.28 |
| A2 | 1,157 | 17.280/16.595/20.158/32.446/40.936 | 522 | 47 | 57.87 |
| A pooled | 2,342 | 17.072/16.569/19.284/31.287/40.936 | 1,023 | 61 | 58.58 |
| B1 | 1,171 | 17.055/16.603/18.937/31.041/39.356 | 534 | 32 | 58.63 |
| B2 | 1,189 | 16.793/16.548/18.314/27.522/33.568 | 495 | 16 | 59.55 |
| B pooled | 2,360 | 16.923/16.578/18.525/29.451/39.356 | 1,029 | 48 | 59.09 |
| Point 12 B1–3 | 3,570 | 16.798/16.564/19.102/23.514/39.145 | 1,481 | 33 | 59.53 |
| Point 12 final | 1,179 | 16.950/16.420/20.054/28.801/39.277 | 464 | 24 | 59.00 |

Both repeats improved enemy mean and p99. B1 had more overruns and
a slower frame p99 than A1. Natural steering depends on draw timing,
so these samples cannot establish identical hit counts, rare-event rates
or sustained 60 FPS. The largest phase on B's 14 overruns was movement
five times, presentation five and sensing four. No clear cost shift.
Mean movement went 3.078 → 3.036, player motion 2.378 → 2.326, sensing
2.855 → 2.854, presentation 0.937 → 0.925, enemy spells 0.389 → 0.384,
map 0.473 → 0.466 and calendar 0.137 → 0.142. Player combat, magic and
arrows held at 0.184, 0.011 and 0.020 respectively.

## Focused checks

- Isolated console runs in `ph13-melee-1708/final-{headless,rendered}-*`
  passed independently in both modes. `tests/enemy_melee_preparation_cases.gd`
  added 37 checks with controlled residents on the real stock paths. These
  cover shared reads, authored 7 ms offsets, live changes to a second actor,
  rank and equipment rejection, detached results, monitored fallback,
  interrupted release and exact retry, callback invalidation, registry
  replacement and retirement. Waiting 591, enemy activity 16 and physical
  boundary 32 also passed per mode. The early compile and setup failures
  were corrected and excluded. Headless logs include the known Windows
  certificate-store diagnostic.
- The first headless two-sided run `32878afde9d44958920044d2163377ba`
  failed the acoustic comparator. Projection isolation
  `a72552fabff045bd91f7f2b7626b80be` (303) found enemy-2 visible at
  1.060205 m within 25 m hearing. `tests/ph_population_performance_cases.gd`
  now asserts raw hearing by range and suppressed observation hearing
  under clear sight in the combat course. Other comparisons stand.
  `cc88ec92d340481882a88ab25fe82487` passed but revealed a first position
  difference at step 3. `tests/ph_combat_performance_cases.gd` explicitly
  advances the view after each gesture release to consume the look fence
  independently of host draws. No production input or sensing changes.
- Final pre-edit headless combat control `84475cfc4aa5484a9aac82c9e4e25d12`
  and candidate `8c060ea41e924119a2a1c4f2793e174f` passed 798 each. Same
  effective manifest `b173ef3676d13280`, 256 steps, exact launcher comparison
  and byte-identical combat trace `07be666569c9ece3`. Actual ordered contacts
  matched separately. The player scored two zero results then a miss
  against enemy-2. Enemy-2 missed the player, then the player missed
  enemy-2 again. The fixed chase supplies damaging hits.
- The separate rendered scheduling reader `373bb9c73c6744f4a82b9e77cfde92b3`
  passed 258 checks against point 7's successful headless writer
  `30ea4a48237c45d088274022ab628ffe` (archive `c68ed28d27a5b84a`).
  Capture and format are unchanged. Cooldown, phase, first step, ordinary
  wake, duplicate delivery, 16 uninterrupted windows including draws and
  retirement matched without replay. No failed writer was reused.
- The controlled physical course initially failed readiness. Its required
  MAGIC fixture lacked a rest declaration. A binding probe reproduced
  `unverified` and passed with a required blocking guard in
  `tests/physical_settlement_cases.gd`. The next run exposed an obsolete
  miss playback check. `tests/combat_transient_cases.gd` records the first
  binding rejection, separates prior one-shots, releases its own simulation
  hold for presentation and checks the started swing node on local audio.
  Repeated presentation must preserve both cue choice and submission count.
  These corrections affect only the controlled physical fixture. The
  measured chases, two-sided checks, reader and short owners use separate
  inputs and unchanged runtime files.
- Under `physical-review-<id>/`, final headless `-Transient`
  `84ce7ca39ee240ffa0e84d6213f0e10f` passed 448, including phase failures,
  exact retries, one-time loss, fatigue and practice, 4,200 misses, effects,
  interruption, broken source, prevention, death and retirement. Rendered
  `-Transient -FeedbackOnly` `df614c01b03947ec90ccffc64611407a` passed 72
  on real hit and miss playback. Earlier setup and audio failures are
  excluded. Effects and prevention collaborators here are controlled.

The local study folder `ph13-melee-1708` retains the exact 22 roots in
`owned.json`, individual tick comparisons in `samples.json`, check scripts
and recovery hashes. PA and PB retain per-tick `stages.json`. After all
owned processes exited, verified 16 direct archives and one additional
archive of isolated inputs and diagnostic originals. Removed disposable
storage, caches and loose backups from these roots only. Kept reports,
logs, identities and captures with 58 large JSON files transparently
compressed. No copied project, build or export retained.

## Player check and limits

Human review remains open. Enter **Explore Privateer's Hold**, draw
several pursuers into clear space near the stairs and circle them.
Watch the wind-ups as they turn. Step outside reach during one, then
repeat around a doorway. Look for damage after a clear miss or through
a closed door. Stay close for a hit and check health and feedback for
duplicate delivery. Move clear, let the encounter settle, save while
alive and load from a fresh launch. Check health, positions and continuing
pursuit without a replayed strike or sound.

Prior acceptance stands. PH acceptance, named real-provider integrations,
IMP-024 and M2 joint gates remain open. The [separate full writer opening
and acoustic failures and full reader profile-cache issue](PH-NPC-SENSING-ARCHITECTURE-2026-12-12.md)
remain open. Comprehensive verification, broad sweeps and Windows exports
remain **deferred, awaiting explicit user instruction and authorization**.
