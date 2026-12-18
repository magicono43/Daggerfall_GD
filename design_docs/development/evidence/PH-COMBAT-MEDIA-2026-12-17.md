# Privateer's Hold combat media preparation

Dec 17, 2026 EST. Focused work on IMP-024 presentation with the existing
combat, MAGIC, ITEM and IMP-041 joins. The comparison starts at
`55aeda12f81bcf9b7321fc27ad7c74efc33116b9`. Godot 4.7.2 stable
`ed1daf0bf`, Windows, D3D12 Forward+ on Intel UHD Graphics 630 for
rendered runs. The classic source, native adapters and published DATA
were unchanged. No new assets, dependencies, permissions or SAVE fields.

## What changed

* At the fresh and restored view joins, AV asks the resident enemies for
  their assigned spell IDs and voice references. It resolves spell
  profiles by exact ID then element, including only eligible flight and
  impact sequences. A new ready selection can fill gaps. Only complete,
  successful, ordered sources enter the current view cache. Classic
  previews do not reserve live mobile archive slots.
* Local audio prepares resident move, bark and attack clips, mapped
  swing, environment, impact, parry, fall and voice options, and eligible
  spell clips. It shares the normal resolved streams. No voice, choice,
  diagnostic, playback or priority slot is consumed during preparation.
* Equipment and spell selection submit classic frames to separate low
  priority workers. The main thread copies immutable decode inputs,
  resolves mod exports and creates textures. Superseding a selection
  drops pending work and rejects late results. The ordinary sample loads
  immediately on any miss. No attack waits on a worker. A retiring layer
  joins its worker and releases its frame cache. Restore rebuilds from
  current published inputs without replaying a use.
* A one-shot private draw during rendered view setup exercises the actual
  unshaded box and material override used by arrows. It has its own
  world, no flight and no player-visible output. The temporary viewport
  is freed after draw. Headless skips it.

See [first-person feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md),
[spell presentation](../MAGIC_SPELL_PRESENTATION_CONTRACT.md) and
[archery](../PHYSICAL_ARCHERY_CONTRACT.md) for budgets and ownership.
Only the existing clock determines displayed frames and release markers.
No AI cadence, Stealth, pathfinding, aim, inventory, collision, damage,
spell delivery or RNG logic changed.

## Loading cost

The opt-in combat fixture measures the synchronous view join. Subtracting
the existing impact preparation from the same invocation isolates the new
work. All values below are milliseconds. Stock PH resolved two resident
spell IDs, three unique sequences (148,366 pixels) and 44 clips. The
existing two impact sequences covered 23,200 pixels across seven models.

| Run | Resident scan and spells | Audio preparation | Existing impact work | Whole join | Added work | Entry before → after |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Rendered | 21.706 | 32.241 | 6.094 | 60.097 | 54.003 | 4,780.627 → 4,803.667 |
| Headless | 20.817 | 32.420 | 5.861 | 59.149 | 53.288 | 2,796.815 → 2,744.734 |

The new cost is about 0.054 seconds on this machine. Previous impact
work took 6.307 ms rendered and 6.658 ms headless. Entry measures the
provider through the view join before readiness. The paired totals vary
by +23.040 and −52.081 ms respectively. These single pairs cannot isolate
the difference a player will see on the loading screen. The join excludes
earlier graphics setup and asynchronous inventory and hand preparation.
Newly selected player-only profiles can still incur synchronous sequence
and clip loading at selection. A very quick attack can still pay for
missing frames. Larger mod assets can exhaust the speculative budgets
and continue on demand.

## Matched gameplay

Used `verify_ph_population.ps1 -Focus performance-combat -CapturePerformance`
with the previous run of each mode supplied to `-BaselineRun`. Both
`compare_performance.ps1` comparisons matched all 42 actors and the fixed
workload. Each pair has identical classic and effective sources, engine,
opening trace, contacts, 1,195 scheduled enemy updates and a byte-identical
256-tick combat trace covering running, sensing, movement paths, attacks,
poses, vitals and gameplay RNG. Compare within mode. Rendered and
headless movement were already different in the baselines.

| Mode | Checks | Combat trace SHA-256 before and after |
| --- | ---: | --- |
| Rendered | 822 | `e40ca3aa9220a9281fbef69df7ed9f8cefca4d7bcfca164be7c35ec84069f7be` |
| Headless | 801 | `b3d18ea6669428f56c4f0fc96590e8fff1e16d980a7389fb36d8312f1555355e` |

Host physics updates in ms, excluding the measurement wrapper. The
fixture batches simulation between draws. These values cannot establish
displayed FPS.

| Mode | Mean | p95 | p99 | Maximum | Player combat maximum |
| --- | ---: | ---: | ---: | ---: | ---: |
| Rendered | 10.269 → 10.451 | 13.368 → 13.379 | 15.520 → 15.286 | 18.629 → 17.833 | 9.830 → 9.488 |
| Headless | 10.182 → 9.572 | 13.457 → 13.001 | 15.874 → 15.688 | 17.744 → 18.396 | 9.671 → 9.059 |

The rendered mean rose 1.77% and p95 was essentially flat. The p99 fell
in each mode. Two rendered updates crossed 16.67 ms versus one before.
At sample 122 enemy combat took 7.045 ms. At 217 player combat took
9.488 ms. Headless had two over in each run. Its new peak at 144 spread
across sensing, enemy spells and movement. These are outside the loading
join. Results support faster access to prepared resources, with no
consistent reduction in overall update cost.

## First use

The rendered `shots` course passed 308 checks. On the first release the
pipeline counter increment changed from one to zero. Physics took
19.428 → 19.147 ms and the sample through draw took 23.795 → 23.341 ms.
The first impact took 18.551 → 19.507 ms in physics. Later releases took
17.030 and 17.310 ms. The isolated draw moved three surface and two
specialization compilations to setup, leaving zero new compilations
across three visible shots. This does not eliminate the cost of resolving
an attack and its impact.

Releases at ticks 54/234/414 and impacts at 69/249/429 matched. Compared
all recorded flight counts, shot points, IDs, supply (12 → 11 → 10 → 9),
shaft and fletching, pose, target, contact outcomes (4 damage, miss,
16 damage), release voices and other encounter fields. The first cosmetic
impact choice differed (110 versus 111). It uses separate presentation
entropy. Both voices were admitted. No preparation path rolls a choice.

The isolated `combat_media_preparation_cases.gd` check takes the classic
source path after `--`. With a 60 Hz headless profile, submission took
1.256 ms for the bow, 1.534 ms for the dagger and 0.371 ms for fire hands.
The sets finished in about 101, 402 and 51 ms of elapsed time respectively,
including scheduling, work and main-thread publication. That elapsed
time is not added to loading. Earlier direct cold decodes and texture
creation for these same classic inputs took 10.30–15.93 ms per bow frame,
7.66–14.86 ms per downward dagger frame and 1.57–6.93 ms per fire hand.
Prepared samples including frame selection took 0.071–0.096, 0.080–0.100
and 0.027–0.080 ms respectively. Fire flight, fire impact and bow sound
took 5.557, 4.790 and 0.441 ms to prepare and 0.024, 0.021 and 0.005 ms
to retrieve. This isolates the asset work from live combat.

## Mod support and verification

* The DATA schema permits missing environment and audio maps. Preparation
  and arrow playback previously assumed those keys. Absent environment
  sounds now stay silent. An absent route uses the same local defaults as
  other physical cues. No changes to the schema or valid authored values.
* The first mod spell run exposed an integer hand size in the shared
  installation path. The gameplay checks passed but rendering produced
  script errors. That run is rejected. The fix retains floating-point
  logical dimensions from the classic geometry even when the image is
  replaced. A disabled native presentation with no selected hand skips
  preparation. Unavailable mod media and over-budget speculative
  replacements leave live handling intact.
* The final focused media check passed 94 assertions including rapid
  reselection, retire in flight, hidden restore, optional audio mappings,
  replacement sprite identity, no partial sequence on failure, subsequent
  retry, source provenance, identical pixels, bow and dagger sampling,
  hand windup, recovery and zero audio submissions. The timing sample
  above came from the preceding 91-check run with the same runtime and
  fixture, before the three optional mapping checks. The earlier 32
  player-hit and 57 feedback boundary checks were setup checks only.
* `verify_spell_presentation.ps1 -Stage mod-review` passed 158 headless
  and 166 rendered checks. These cover package and captured loose
  precedence, reordered profiles, exact and elemental lookups, audio
  aliases, optional failures, actual player and NPC delivery, and
  retirement. The rendered pass preceded a fallback-only correction to
  arrow audio routing, outside the exercised spell paths. The final
  headless pass includes that correction. The rendered flight capture
  shows the authored replacement.
* `verify_ph_population.ps1 -Focus feedback-mod` passed 332 headless
  checks including the loose skeleton fall clip in the ordinary cache
  before contact and the loose fragment texture. The separate
  `back-rooms-reader` passed 15 checks against an existing compatible
  generation, covering restore, impact preparation without replay,
  retained sensing and Stealth practice with no extra roll or award.
  It exercises the restored join without asserting every possible
  in-flight modded asset.
* Rendered `verify_archery.ps1 -Stage basic` passed 372 player checks and
  three separate-process settings checks. This includes full draw,
  deliberate quick release, held cancellation and ammunition accounting.
  The full draw capture shows the bow and arrow with the normal HUD.
  Headless launches logged the known Windows certificate store warning.
  No script errors in the accepted runs.

No open finding in the reviewed paths. Speculative limits affect
performance only. Replacements, presentation settings and selected
profiles still determine live playback. These timings are specific to
this machine and workload. Comprehensive project, performance, platform
and Windows debug/release export qualification remain deferred, awaiting
explicit user instruction and authorization. No parent gate changed.

## Local evidence

Exact owned directories under `main_project/tests/.runs/` follow.
The focused probes kept their logs under
`ph-combat-media-20261217/{owners,feedback,draw1,media1,media2,media3}`.
The launcher reports retain source identities and configuration.
Preserved reports, logs, captures and verified input archives. Removed
only inactive disposable profiles and caches. No copied builds.

| Check | Directory |
| --- | --- |
| Headless baseline | `ph-population-headless-40e737c385c047d1acb45190e5ff66e0` |
| Headless final | `ph-population-headless-09c7b8cacf62432b941677e6aaecc05c` |
| Rendered baseline | `ph-population-rendered-1d7332171f8f4a40b5dd6ba53b8ca610` |
| Rendered final | `ph-population-rendered-6ef8e075310f4097b4963e3f1b6dfcf7` |
| Early headless pilot | `ph-population-headless-8efb6b1246cd4fd08f7f17316bce8154` |
| Archer | `ph-population-rendered-5bded2b9490c45bdacd817b793a637df` |
| Feedback mod | `ph-population-headless-00752f5fa5e742e4ad4ba3f7c25c01c1` |
| Native reader | `ph-population-headless-a54b085b7c434e1f9950bba8241a4d19` |
| Rejected hand scaling run | `spell-presentation-headless-b78067335d624f6aa4b1df569751d726` |
| Spell mod rendered | `spell-presentation-rendered-141b115cfc904b75b5a92182140a6980` |
| Spell mod headless | `spell-presentation-headless-610313825971407e88aa0181210470d6` |
| Player archery and relaunch | `physical-archery-rendered-6e80fc39b46f455ea5b33e55c19efb96` |

Read-only evidence reused from earlier work includes
`ph-population-rendered-5cb0763ae0034c938520e37256abbf6b` for the same stationary
archer setup, `ph-population-headless-062d4e6b4d194ad785b09fd3ffcba8cb`
for the native generation and `combat-media-cost-20261217` for the
isolated classic cold costs and pipeline counters. No changes to those
directories. The archer test adds three pre-release observations, with
the same simulation, timing and shot sampling code.
