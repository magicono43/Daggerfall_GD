# Sustained rat-room kiting — 2026-12-06

Focused follow-up to [playtest feedback](PH-PLAYTEST-FEEDBACK-2026-12-06.md).
Start **20:19:31 EST (UTC−05:00)**; clean starting HEAD
`06e839359bd3f8d40d7864dbfdf24b06d30c4bf5`. The user had committed the preceding
repairs. No user changes were present or overwritten. Godot 4.7.2 official stable
`ed1daf0bf`, Windows D3D12 Forward+, Intel UHD 630, complete production adapter
composition and read-only classic data. All run roots below are under
`main_project/tests/.runs/`. No comprehensive verification or exports authorized.

## Reproduction and measurements

The user reported low framerate while running/strafing in large circles with two
rats, improving markedly after one died. They clarified that the rats obstructed
each other; the player stayed on open floor. They identified the room past the
U-shaped tables beside the large staircase hall, then confirmed the rendered
brazier/crate/barrel room capture matches.

The maintained `ph_rat_kiting_cases.gd` uses actual fixed source records 113/114
in placement 1. A guarded decorative flat (record 201 /address 14366) supplies a
player-only review landing. Source rats, bodies, stats, speeds, geometry and
Enhanced AI stay unchanged. Ordinary running/strafe/mouse-look inputs circle at
roughly four metres for **720 normal 60 Hz ticks** (about 42 m actual travel).
Each compared rat pursues for over 500 samples. The one-rat fixture disables only
the second source through ordinary DATA override before publication; the other
residents remain (31 versus 32). This isolates its cost, not the act of killing
it. There are no player attacks during measurement. Baseline DATA stride is 5 cm.

| Rendered source-room course | One rat before | Two rats before | One rat final | Two rats final |
| --- | ---: | ---: | ---: | ---: |
| Whole-host mean | 11.990 ms | 15.367 ms | 9.070 ms | 12.688 ms |
| Host p95 (nearest rank) | 14.585 ms | 18.048 ms | 10.415 ms | 15.885 ms |
| Highest host sample | 27.541 ms | 30.790 ms | 16.488 ms | 29.291 ms |
| NPC movement mean | 2.581 ms | 5.258 ms | 2.256 ms | 4.565 ms |
| Sensing mean | 3.120 ms | 3.734 ms | 2.819 ms | 3.536 ms |
| Enemy combat including pre-write activity settlement | 1.495 ms | 1.709 ms | 0.302 ms | 0.684 ms |

These are **scene-wide host update CPU durations**, including player ground/input
work, not per-NPC cost or total frame time. Independent AV callbacks, drawing and
fixture trace serialization are outside that timer. Each tick yields a rendered
draw; tracing makes the course's wall-clock cadence unsuitable as production FPS.
Timing jobs ran alone without competing engine/decoder workloads.

Mean host CPU improves **24.4% with one rat /17.4% with two**. The immediately
preceding repaired two-rat run measured 12.297 ms mean /15.340 ms p95. Its only
subsequent production change adds AV invalidation during a synchronous callback;
report the observed 12.3–12.7 ms range, not just the best sample. Outliers remain.
This is useful improvement, **not established smooth 60 FPS**: the 16.7 ms total
frame budget must also accommodate rendering and other work. User retesting of
the actual kiting experience remains open; no formal acceptance budget is invented.

The initial one-to-two host difference is 3.377 ms, of which movement adds 2.677
ms (about 79%). One rat makes 1,440 clear probes /1,946 kernel segments, no long
detour probes. Two make 3,047 probes /5,206 segments: 41 multi-metre probes,
146 physics-blocked results, nine live-registry occupied results and 126 detour
movement ticks. Physics-blocked results are not individually attributed to actors
versus scenery. This supports the user's obstruction report without claiming
every blocked query was rat-on-rat. The same counts/outcomes remain after repair.
Movement and sensing remain the largest measured costs worth further attention.

## Causes and bounded repairs

1. **Repeated collision and owner reads.** The motor now reuses exact capsule
   clearance/support observations within one synchronous pure route probe. A
   sampled flat segment constructs seven native queries instead of eleven, with
   identical results. Primitive occupant snapshots preserve registry order and
   exact occupancy predicates; conservative travel/radius/height envelopes only
   exclude impossible candidates. LOC's optional `actor_space(ticket)` resolves
   activation/collision/borrowed query space in one narrow read. Relevance uses
   existing optional batched current poses to share LOC resolution. Original
   point/provider fallbacks remain.
2. **Repeated visual identity scans.** The built-in function diagnostic recorded
   1,440 visual-roster scans over 720 ticks (host and AV callbacks). NPC now supplies
   a current identity revision plus DATA/CORE fences. AV skips unchanged directory
   rebuilding, while reading fresh poses and attack timelines. Publication,
   removal, defeat, native reconstruction, corpse changes and retry invalidate
   the shortcut. A callback during a scan cannot publish a stale shortcut.
   Host presentation falls from about 1.38 to 0.55 ms; independent AV benefits
   are outside the host timer.
3. **Unnecessary running settlement before enemy combat.** The previous guard
   returned true for sleeping residents without COMBAT state and for every tick
   of already settled attack recovery. It also treated expired cooldown as a
   fresh opportunity without the DATA phase. The function diagnostic recorded
   720 running settlements but only 93 melee contact queries; the settlement path
   consumed about 1.07 seconds across the course. The corrected guard uses scheduled
   actors, preserving forced unfinished work, pending physical delivery, retained
   admissions/draws, crossed uncommitted markers and possible phase-aligned new
   opportunities. Running settlements fall **720 → 92** in the two-rat course.
   MOVE's ordinary batching, depletion/rate/event boundaries and save flush remain
   authoritative. The guard predates this session and was retained by the earlier
   relevance implementation; this session repairs it rather than changing rates.

`function-profile.json` under the dev root is diagnostic evidence, not a timing
benchmark: remote profiling adds overhead, asynchronous fixture self-time includes
awaits, and fixture serialization must not be mistaken for gameplay update cost.

All query maps/snapshots release on success/rejection before handoff, commitment
or the next probe. Returned support dictionaries stay detached. No observation
crosses frames, SAVE or provider callbacks. Diagnostic motion counters are opt-in,
reset per sample and released at measurement end/resident retirement. The visual
revision/consumer epoch are scalar runtime invalidation state, not saved histories.
No AI cadence, pursuit memory, detour policy, body shape, attack timing, RNG rule,
DATA baseline, native schema or mod precedence changed. Existing DATA settings and
profile opportunity intervals still govern the behavior.

**Rejected experiment:** A disposable 7.5 cm stride override reduced segment work,
but failed the exact gameplay trace and crossed 2/4 cm support gaps rejected by
5 cm. Its failed result and independent kernel comparison are preserved. It is
not adopted, counted as passing or hidden by relaxed assertions.

## Focused checks and evidence freshness

| Check | Exact root / result |
| --- | --- |
| Two-rat rendered baseline | `ph-population-rendered-9f8366c57ee94172858343b7d9081173`: 70 checks |
| One-rat rendered baseline | `ph-population-rendered-2493bf412c6a42318c4a0f2045725b7d`: 70 checks |
| Pre-activity-repair reference | `ph-population-rendered-7416ad73032b4e889841989c27c8f67a`: 75 checks; exact original trace; 720 settlements; final activity/RNG captured |
| Activity repair | `ph-population-rendered-48ca748f94dd4961b80d2650f08106d6`: 75 checks; exact original trace and final activity; 92 settlements |
| Final two-rat source | `ph-population-rendered-ec051020e46944bfa786d81d39daaf67`: 75 checks; exact trace and settled activity/RNG |
| Final one-rat source | `ph-population-rendered-e42ae9cb961647969999ce1ba7b31a95`: 75 checks; exact original one-rat trace |
| MOVE query/geometry/occupancy lifetime | `ph-rat-kiting-dev/query-boundaries-final.log`: 24 headless checks |
| Current contact/occupancy/retained defeated visual | `ph-rat-kiting-dev/current-boundaries-final.log`: 57 headless checks |
| Relevance/pursuit obligations | `ph-rat-kiting-dev/relevance-boundaries.log`: 74 headless checks |
| AV directory invalidation | `ph-rat-kiting-dev/visual-revision-boundaries.log`: 17 headless checks |
| Combat/activity boundary | `ph-rat-kiting-dev/attack-boundaries-before.log`: 12 checks, four pre-fix failures; `attack-boundaries-after.log`: 16 passing, including retained admission/draws/cancelled pending delivery |
| Rejected larger stride | `ph-population-rendered-56b09ed6e89248a5b8f5f04045750dd9`: functional assertions pass, launcher correctly fails exact trace; `ph-rat-kiting-dev/stride-boundaries.json` confirms traversal difference |

Trace comparison is exact per-tick portable-state SHA for player/all resident
poses, sensing tracks, movement/COMBAT state and RNG. Two-rat final traces compare
to the captured pre-guard state, itself exact against the original baseline.
The settled activity comparison additionally checks actual player pools, clocks,
remainders, breath, practice, unresolved state and RNG. Technical revision/batch
identifiers are excluded; actual gameplay fields are retained. The one-rat trace
compares within its own fixture, not against two rats. Four actual LOC assertions
also compare narrow readiness/space against the original projection and reject a
stale ticket. Logs/source hashes remain under the exact roots; intermediate
diagnostics have their own identities and are not relabelled as final checks.

## Native and death follow-up

`ph-population-rendered-b9235a7d12284c3daf9f885c257140da` passes **316 assertions**
through actual source skeleton combat, solid occlusion/pursuit expiry/reacquisition,
death, nonblocking ordinary corpse, stock ray/UI retrieval, depletion and saving.
The reviewed capture shows the actual skeletal corpse; other residents remain.
`ph-population-headless-de7a17cc88f64c45b496b57c3afb44d5` passes **230 assertions**
as an independent cold reader of that writer, including exact current associations,
no death/loot replay and checked reconstruction obstruction/recovery. Both use the
final source, normal entry points and disposable storage. No script faults occur;
the existing Windows root-certificate-store warning remains benign and unchanged.
The user's different unidentified skeletal-warrior message remains open; neither
this reproduction nor the earlier overlap defect establishes its cause.

## Deferred checks and cleanup

Comprehensive feature/project qualification, broad regressions/stress/platform
matrices and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**. No milestone/parent/PH or human acceptance
status changes. Exact final source/input and cleanup verification are maintained
under `ph-rat-kiting-dev/`; no copied projects or exports were created.

All 19 exact owned roots were inactive before final cleanup. Verified recovery
archives preceded removal of **278 disposable files /20,307,564 logical bytes**;
164 archive members and 396 retained evidence hashes were checked. Forty large
JSON reports were transparently NTFS-compressed with their bytes/SHA unchanged
(65,212,416 fewer allocated bytes for those files). Native PowerShell containment,
no-reparse and ordinary engine/decoder activity checks guarded deletion. No
unrelated roots, player storage or external data were changed. Final audit checks
471 current runtime inputs, 58 classic hashes, the original negative test, all
final passing reports and both exact comparisons. See `final-verification.json`,
`cleanup-verification.json`, `evidence-compression.json` and `measurements.json`
under the dev root. Changes remain uncommitted.

Focused work completed **2026-12-06 21:25:04 EST (UTC−05:00)**. User playtest acceptance and
the explicitly deferred comprehensive/export gates remain open.
