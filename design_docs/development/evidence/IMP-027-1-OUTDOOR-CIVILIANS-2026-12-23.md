# IMP-027 Increment 1 · Outdoor civilians

**2026-12-23 · Implementation and focused checks.**
[Assignment](../handoffs/IMP-027-INCREMENT-1-PROMPT.md) ·
[task and remaining increments](../tasks/IMP-027.md#approved-population-increments) ·
[M3](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#outdoor-civilians) ·
[installed example](../../../main_project/content/geography/MAPS.md#outdoor-civilian-package)

## User acceptance

On 2026-12-23 the user confirmed **IMP-027 Increment 1 complete** at
`a91d8be2`. This accepts outdoor civilians on foot, after building exits,
on Fast Travel arrivals and through native continuation. The next
[placed people and services assignment](../handoffs/IMP-027-INCREMENT-2-PROMPT.md)
uses the same towns and occupied buildings. The recorded evidence and
controlled-provider limits below still apply. This acceptance adds no runs.

## Try the streets

1. Start outside Privateer's Hold in a new game or use a current outside
   save. Bring at least five carried gold, with Burgley known. Pick a
   normal trading day outside Sun's Rest, starting near 13:30. From
   just north of Gothway Garden walk south several metres into town.
   The test's final approach starts at layout x 48.5, z 606, yaw 180°.
   These are fixture coordinates, with no player-facing teleport added.
2. Walk a few steps, turn around and watch the street. With weapons
   sheathed, approach someone, stop within about two metres and aim.
   Use **3**, **2** or **4** and left click. Expect the unavailable
   notice in reach until IMP-030. Back away and watch them resume.
   Save in the street, quit and load the same slot. Visit a shop and
   exit normally.
3. Use **M**, **F**, find **Burgley** and choose Cautious, Foot/Horse,
   Inns, Begin. Check the 5 gold quote and 208 minutes, daylight and
   movement on arrival. Save, reload from a fresh process, then use
   **V**. Inspect Lady Perane's Market with **3**. Enter with **2**
   and leave. Return at about 17:01 using Reckless and Camp Out,
   121 minutes and zero gold. Expect a dark street without new crowds.
4. For daylight in both towns repeat from the early departure with
   Reckless and Camp Out both ways. Check the retained options on the
   second panel. Gothway's return uses `east-street` inside the town.
   The older `east-approach` is outside. Burgley uses `south-approach`.

## Scope and ownership

The approved prerequisites at `49068eb52c3d092f8aa7f5ac3fe57ace280407b4`
include playable locations at `a061f857`, map selection at `c24e4b0c`
and [accepted M3 travel](IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance).
The implementation applies [NPC-001](../../design/systems/NPC/NPC-001.md),
[NPC-002](../../design/systems/NPC/NPC-002.md),
[NPC-003](../../design/systems/NPC/NPC-003.md) and the outdoor portion
of [DATA-017](../../design/systems/DATA/DATA-017.md). The earlier
architecture review's pooled-object proposal remains a proposal.

- CORE creates [one session owner](../../../main_project/scripts/npc/civilian_population.gd).
  The normal startup physics loop calls it after calendar and player MOVE.
  It checks simulation, crossing, travel and session readiness. WORLD's
  current committed [spatial frame](../../../main_project/scripts/world/spatial_frame.gd)
  delivers a scoped transition before broadcasting detached context.
  The NPC owner checks exact delivery plus the increasing transition,
  area, town and cause. The selected footprint wins once. The PH host,
  pixel, discovery offer and streamed jobs alone confer no membership.
  Buildings inherit town but retire street bodies. Neither visit changes
  nor release decisions run on a failed placement or a replayed signal.
- The normal shell prepares the landing after climate and the view are
  settled. Walking, building exit and travel use the same NPC owner.
  Capacity release is independent of dawn and suppression. During a trip
  there is no catch-up simulation. A fresh restore validates the actual
  saved people under cover, without triggering a return or filling holes.
  Outdoor actors never join `world.population` or the enemy construction,
  pursuit, spell targeting, loot or resting-threat rosters.
- [MOVE](../../../main_project/scripts/move/civilian_motion.gd) owns layout
  metres, checks real loaded contact, walkable normal, water, overhead
  obstruction, capsule clearance, door/arrival exclusions and segment
  conflicts. NPC scores cardinal directions. An obstruction leads to
  another safe direction or a cooldown. Visible stuck actors can recover.
  Invalidation abandons goals. Rebase shifts the scene from stored world
  feet. Same-town nonresident actors release their claims. Scene triggers
  are passable, including when approached at a door.
- Calm approach uses the player's measured velocity, weapon intent,
  MAGIC concealment, clear sight and a dedicated sensing query. Hostile distance is separate
  from CORE-019 rest rules. An owner hold or paralysis stops movement.
  A session-bound, weakly referenced controlled participant supplies only
  missing form, suppression, threat/immobility, conversation and committed
  consequence cases. Contact metadata in `combat/player_contacts.gd` and
  the nonexecuting civilian branch of `combat/player_attacks.gd` do not
  certify death. The conversion result carries the original actor ID.
  Attempted state belongs only to that actor.
- A lease combines the CORE session, monotone actor ID, checked-out
  representation serial and a fresh runtime epoch. A recycled node,
  namesake or new process cannot act for the previous lease. The subject
  is detached. Releasing a person invalidates callbacks, targeting, motion
  and view bindings before reuse. The spare pool and decoded views expire
  at street teardown. Classic source bytes follow the DATA binding.
  See [current facts and release](../SAVE_NATIVE_OWNER_CONTRACT.md#outdoor-civilians)
  and [stream allocation](../RANDOMNESS_CONTRACT.md#imp-027-outdoor-civilians).

## Source and presentation

The read-only Daggerfall Unity 1.1.1 snapshot under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts`
(Daggerfall Workshop and contributors, MIT) supplied behavioral measurements
and mappings. The GDScript implementation reads the player's separately
supplied classic data. No source art, classic data or reference executable
was copied to the project or to a package.

- `Game/Utility/PopulationManager.cs`, `CityNavigation.cs` and
  `Game/MobilePersonMotor.cs` supply the 10 Hz population cadence,
  120/150 m visibility/retirement distances, 2.5 m approach, 1.3 m/s,
  2.5 percent turns and street preference. A 4096-unit block is 102.4 m,
  a 256-unit tile 6.4 m and a 64-unit stride 1.6 m. The LOC worker
  exposes its placed 16×16 ground tiles. Codes 46, 47 and 55 bias the
  path. Water codes 0, 5, 6, 20, 21, 30 and 31 are excluded. This is
  independent of map colors and disclosure.
- Nearby admission or routine removal requires the rear hemisphere
  with a margin or registered occlusion to the center and both sides
  at head and foot level. Missing coverage is unknown. The view edge
  alone grants nothing. Actual loss of residency, a committed transition
  or a verified death ends the corresponding physical assignment.
  The approved vacancy and no-pop rules replace DFU's incidental recycling.
- `Game/MobilePersonNPC.cs`, `Game/Utility/NameHelper.cs`,
  `API/MapsFile.cs` and `Internal/MobilePersonBillboard.cs` supply
  regional culture, supported appearance and face mappings. Use the
  resolved biography banks for stock names. Climate category determines
  default appearance independently of editable weather groups. Exact
  regional mapping takes priority over ancestry. Duplicate names,
  optional surname omissions, punctuation and Unicode survive assignment.
  Watch probability is 1/32 per eligible creation with no quota.
- [Classic access](../../../main_project/scripts/data/classic_access.gd)
  reads `TEXTURE.381`–`399` and `451`–`456`, `ART_PAL.COL` with transparent
  index zero and 64×64 `TFAC00I0.RCI` faces. Only the verified external
  edition SHA-256 `40c67eb3ec4c93dfe035dfc7b8fabc7d9529329782803689d60cd8931b2ff190`
  drops the seven trailing bytes after 503 complete portraits. Other
  inputs retain normal decoder validation. Classic data remains subject
  to the player's own license. No new library or script authority.
- [AV](../../../main_project/scripts/av/civilian_visuals.gd) uses nearest
  sampling, grounded Y billboards and the enemy eight-way orientation
  convention. Records 0–4 walk with mirrored returns at 4 frames/s,
  ordinary idle uses record 5 at 1 frame/s, watch idle record 15.
  Scale is `(pixels + trunc(pixels × scale / 256)) × 0.025 m` per axis.
  Visible movement follows performed steps. Unlike the original pool,
  a fully validated person can appear idle immediately under cover.
  Unshaded presentation follows the project's actor billboards.
- DFU `Game/PlayerActivate.cs` → `ActivateMobileNPC` →
  `Game/TalkManager.cs` → target/reaction → `DaggerfallTalkWindow`
  routes Info, Grab and Talk to one mobile target. In this increment
  [interaction](../../../main_project/scripts/move/world_interaction.gd)
  orders solid/area hits, verifies the current ray and lease and applies
  `npc-visible` mobile reach (256 units = 6.4 m). `youAreTooFarAway`
  in `Internal_Strings.csv` supplies “You are too far away...” with the
  stock 1.5-second HUD announcement. No additional activation sound.
  The unbound owner returns “This interaction is not available.” Steal
  creates no attempt. The controlled consumer demonstrates hold and
  release only. No conversation window, rewards or greeting were added.


## Checks and mod support review

A changed regional bank initially made the same street unloadable. The
physical compatibility projection removed the value but still included
a new contributor and its field provenance. [Corrected the projection](../../../main_project/scripts/data/placed_name_compatibility.gd)
to retain the active crossing-field provenance and omit civilian-only
contributors. The full DATA publication still includes the contributors,
winners and sources. Changed-bank recovery uses a new writer because the
earlier route fingerprint was different. No SAVE validator was weakened.

A second defect blocked real growth. WORLD's distant seam probe applied
the LOC parent to body-local vertices at [207,213] and [207,214], losing
the collision body's horizontal base. [Use the registered body transform](../../../main_project/scripts/world/terrain_coverage.gd)
as the existing per-body proof does. The controlled trip verified a
nonzero base of (77824,0,40960) m, active seam link, both three-ray banks,
actual player landing and moving pedestrians. Normal threshold, collision tolerance,
coverage rejection and rollback are unchanged. Local zero-base probes
are geometrically identical. No wider atlas conclusion follows.

- Installed Night Streets 1.0.0 and the separate loose patch from
  [the author guide](../../../main_project/content/geography/MAPS.md#outdoor-civilian-package).
  The existing versioned host contribution goes through
  [validation and publication](../../../main_project/scripts/data/dungeon_crossings.gd)
  to a detached per-host query and a resolved per-town policy. Tables
  merge by ID, with per-place fields merged separately. Stable selectors
  and role weights take effect only for future construction. A physical
  override cannot use this policy to create an unsupported role, bypass
  ground checks, take over a lease or authorize an outcome.
- At 13:30, the example's regional dawn 14:00 produced night eligibility
  with city lights still off. Its density 16, 13-person ceiling, 1 m/s
  pace and 1:1 roles competed with a loose ceiling of 8 and 1.8 m/s.
  Eight actual pedestrians included female watch and ordinary roles.
  Ordinary outfit zero used 455/24 instead of 453/72. The watch used
  399/24. The selected street, turn, approach, visibility, retry and
  threat values reached the owner. The fastest walker covered 1.021 m
  in 34 physics samples. The changed approach stopped a pedestrian at
  about 2.65 m. After the controlled death and store exit the stricter
  rule held occupancy at seven. Assigned Zoë d'Arcy identities survived
  the new loose name file. Later people used Léa d'Arcy.
- Forced reuse of the identical Area3D for a namesake after attempted
  state and watch conversion. Previous-generation contact, dialogue
  and consequence calls were rejected across reuse and fresh load.
  Retiring a town or entering a building left zero live/spare scene
  instances and no indexed paths. Gameplay participants have no data
  callback that can authorize their own placement or manufacture a
  civilian outcome. Restricted and trusted mod permissions are unchanged.
- Negative fixtures used zero total role weight, an empty required
  surname component and a missing regional bank. A later loose approach
  edit did not steal the diagnostic. The immutable loose intake is
  restart-scoped. Rescanning installed packages invalidates old omission
  decisions but cannot hot-reload loose bytes. Therefore the correction
  case repairs installed sources and preserves the later loose winner.
  A new session tests changed loose data. No package or override was
  installed in a live user profile.
- Stock on-foot entry, calm/held/immobilized motion, visible obstruction,
  competition, weapon and threat changes, real input, night, suppression,
  watch, rebasing, streaming, building and travel recovery were exercised
  through the normal owners. The obstruction fixture inserts a real solid.
  A rejected door kept 23 leases and one vacancy. A fresh street load
  compared settled people, poses, names, roles and attempt state at first
  readiness. The indoor save contained no street actors. Exiting under
  suppression or after dark released capacity without admission. A stale
  return after the next vacancy could not release it. The failed travel
  landing kept the exact source snapshot. Retry neither charged again
  nor advanced the clock twice.
- The rendered stock comparison used 1152×648 Forward+ on Intel UHD
  Graphics 630 with the shipped HUD, interaction data and classic
  billboards. Inspected walking profiles, grounded idle, watch armor,
  departure, range and unbound notices, covered/revealed arrivals and
  night appearance. The visible front hemisphere remains protected
  even at an 80° view offset. The early idle capture still included
  a live range announcement. Run 28 observed actual expiry at 1.514 s
  (1.5 s deadline), with no activation click submission or window focus
  takeover, and captured the clear idle view. No matching DFU screenshot
  was available in the supplied tree. Comparison used the source controls,
  dimensions, art and timing above. No simultaneous DFU run, acoustic
  comparison, alternate-locale screenshot or pixel-identical claim.

## Performance observations

The baseline preceded changes to runtime. Compare physics microseconds
with a common frame cap. A naive all-pairs pass would visit 276 distinct
pairs at 24 or 4560 at 96 every tick. Instead MOVE indexes 1.6 m or
shorter claims by segment midpoint in 4 m buckets and checks nine cells
only for relevant placement/reservation work. It retests solid clearance
and player proximity as feet move. The alternative of instancing at each
admission would repeat scene construction. Reuse stays within this visit,
with a new lease, detached inactive trigger and no retained town pool on
departure. No permanent retired-ID table. Only the selected design was timed.

The short headless selector used the same full adapters, stock definitions,
classic inputs, opening date, 32 zero seed bytes, 60 Hz and 60 FPS cap.
Run 1 before and run 32 after initial staging used the same route. The
first small-town idle window includes remaining admissions. The final
idle window follows the shop return. Door ticks include suspended time.
Median for an even sample count is the mean of its middle two values.

| Window | Ticks | Before median / max µs | Run 32 median / max µs | People at end | Step / sight / nearby comparisons |
| --- | ---: | ---: | ---: | ---: | ---: |
| Quiet exterior | 34 | 3029 / 12707 | 2924 / 12053 | 0 | 0 / 0 / 0 |
| Walk in | 57 | 4178 / 12905 | 4423 / 17441 | 3 | 3 / 42 / 4 |
| First idle | 34 | 3438.5 / 13358 | 4112.5 / 21350 | 24 | 16 / 45 / 22 |
| Walk | 43 | 3983 / 13667 | 4245 / 16077 | 24 | 14 / 0 / 20 |
| Doors | first 150 | 119.5 / 11978 | 115.5 / 7218 | 2 | 0 / 21 / 1 |
| Returned idle | 34 | 4687 / 15053 | 4035.5 / 5579 | 24 | 0 / 0 / 0 |

Run 1 → 32 preparation 14.881 → 14.735 s, first exterior play
1.766 → 1.763 s, first observed town tick from the approach
455.252 → 456.221 ms, entry window 949.787 → 949.739 ms, doors
2847.273 → 2847.747 ms. These are individual runs, without a timing
budget. The direct probe measures synchronous owner work including sprite
submission. It excludes deferred drawing and total frame latency.

- Run 4 exposed a 50.388 ms initial maximum. Decode frames incrementally
  on foot. Keep complete art preparation under cover for arrival.
  Run 35 added bounded per-call timing to investigate the smaller
  first-idle peak. First assignment including cold resource reads
  reached 13.912 ms. The extra 100-tick fill sample reached 9.912 ms
  of NPC work. The 21.350 ms tick did not recur in the matched idle
  window (10.327 ms total maximum, 5.589 ms owner maximum). During
  steady walking and returned idle, median owner cost was about
  0.57 and 0.53 ms. Synchronous covered return cost 36.445 ms for two
  ready pedestrians. No attribution of the entire earlier peak to NPC.
- Final tuning splits the first ordinary decode into two frames then
  four per tick, reuses the already checked point only during an
  uninterrupted synchronous admission and still rechecks deferred work.
  Behind-camera actors keep movement and animation time, skipping
  unnecessary texture updates after their first presentation.
- At the same shop setup in headless runs 36/37, 24 stock versus 8
  modified people, 34 ticks each, owner medians were about 0.71 vs
  0.25 ms and maxima 1.188 vs 0.324 ms. One nearby calm check contributed
  34 stock rays, none in the changed case. Preparation 16.537 vs
  18.654 s, entry 2.766 vs 2.863 s. Package intake, light, appearance,
  positions and population all differ. This comparison cannot isolate cost per
  added mod. Scene release and namesake reuse were checked independently.
- Compared older Fast Travel ledger run 33
  (`ph-crossing-headless-dba1ce0e98824db481e72514020e5f1f`,
  `origin-stock-result.json`, PH only) offline with this ledger's
  run 33. Both passed 62 checks. First play 1.761 → 1.768 s. Idle ×32,
  walking ×29 and settled ×16 median / maximum in µs went from
  3396/15777, 3709/16088, 2524/3277 to 3256.5/11788, 4260/17322,
  2495/11493. Identical offsets (525.804,396.840) to (524.603,398.041)
  and `pile-1` hit. The common path bypasses civilian movement and queries
  there. The variable maximum remains a hitch risk. These single samples
  do not establish a regression or a general performance guarantee.
- No shipped DATA domain, resource, adapter registration or record count
  changed. The new settings are defaults on the existing crossing adapter.
  The example is a test fixture. No reviewed launch inventory change.

### Final staging and growth

Runs 43 and 44 use the revised decode and camera work. The two small-town
idle windows distinguish filling the remaining slots from a full street
after shop return. Counts are actual end populations. Queries are totals
for the window. NPC time is the instrumented part of the tick and excludes
disabled or empty frames. The landing call is synchronous under cover
and can fall outside the first 150 tick samples collected during doors.

| Window | Ticks | Tick median / max µs | NPC median / max µs | People | Step / sight / nearby comparisons |
| --- | ---: | ---: | ---: | ---: | ---: |
| Quiet exterior | 34 | 3174 / 13267 | inactive | 0 | 0 / 0 / 0 |
| Walk in | 57 | 3901 / 15897 | 2555.5 / 12295 | 3 | 3 / 42 / 4 |
| Fill | 100 | 3365.5 / 12447 | 471 / 4858 | 19 | 27 / 84 / 67 |
| First idle | 34 | 4203 / 11931 | 708 / 3392 | 24 | 16 / 25 / 20 |
| Walk | 43 | 3918 / 14392 | 456 / 1056 | 24 | 14 / 0 / 20 |
| Doors | first 150 | 125.5 / 11027 | 3272 / 30005 | 2 | 1 / 4 / 6 |
| Returned idle | 34 | 4558.5 / 15142 | 424.5 / 992 | 24 | 0 / 0 / 0 |
| 8×8 idle | 34 | 4391 / 7235 | 1562.5 / 3569 | 96 | 67 / 34 / 480 |

Run 43 preparation took 14.390 s, exterior play 1.782 s, first approach
membership 456.535 ms, crossing 949.842 ms and doors 2870.221 ms.
Across these samples the first idle median increased about 0.76 ms from
baseline. First entry still did 12.295 ms of synchronous NPC work on
its slowest active tick. First use and covered preparation (30.005 ms)
remain burst costs. The returned maximum occurred with less than 1 ms
of NPC work per sampled call. Distributed admission reduced the measured
fill workload and avoided redundant rays on ready candidates. No GPU
frame time or longer-run percentile inference from these samples.

Run 44 used the map picker and real trip from the PH exterior to
Daggerfall City, `packs/classic#place-05362`, at [207,213], 819.2 m
square. After landing, controlled daylight for measurement and turned
toward the approach to allow safe admissions. One pedestrian before
turning, 96 by sampling with 96 active views. The first attempt without
the turn had only 11 after waiting. This difference illustrates why a
capacity alone is insufficient. Compared with the full small street,
the larger crowd and different geometry increased step and local pair
work. Clustering can increase comparisons within a bucket. The short
idle samples do not price an entire 8×8 traversal or city cold restore.

## Populated travel and reload

Gothway Garden `packs/classic#place-04328`, [109,159], 12 blocks,
and Burgley `packs/classic#place-04329`, [111,159], two blocks, both
have stock capacity 24. In the final paired rendered course (45–46)
the last approach and input advanced the clock to 13:31. A 208-minute
trip with Inns arrived at 16:59 overcast, with two people before control
returned and eight after the walking sample. The first fade already had
the committed clock, weather, collision and position. The camera faces
a wall. The two newly placed people were out of sight.
Their presence is measured in the live owner. The ground-level walking,
idle and watch images in run 40 show actual street presentation.

The writer paid 5 from 150 and saved eight current people. The reader
compared the complete snapshot before further admissions, including
calendar, effects, equipment, pose, street and people. It used the town
map, Info, the market entrance and exit, then returned from 17:01 to
19:02 with 145 gold. At the east street (152,128.91,856.625) m there
were zero on reveal and after the sampling window. No identity allocation
during the night arrival. Run 47 reached the same street at 17:33 from
15:32, after a separate early outward trip, with 150 gold, city lights
on and daylight still true. Two residents were ready at the first fade.
Four were present after the 24-frame motion check, with changed positions
and one released reservation. The protected view can defer more arrivals.

Run 49 adds a camera turn after this sampling point. Compare
`east-street.png` and `east-street-step.png` in its root. The ordinary
interaction ray found moving `civilian-47` at 3.916 m. The same active
lease moved from x 149.7368 to 149.3252 m, y 127.975 and z 859.6901 m.
The player stayed at the arrival point. This run had two people at
reveal and ten at the end of the earlier motion sample. Render cadence
and the availability of safe spawn locations affect fill counts.

The trip observer includes GPU readbacks, cover, streaming and file I/O.
Writer and reader maximum sampled intervals were 116.521 and 138.198 ms.
The rendered writer measured first PH exterior play at 3.759 s. Save
took 2.111 s, reader load 6.422 s. These are whole-operation observations.
The door and travel checks confirm gameplay input after settlement and
no input during the first fade. Inspect `preparing.png`, `reveal.png`
and `arrival.png` in the relevant run for the separate frames.

## Execution and evidence reuse

Windows Godot 4.7.2 stable official `ed1daf0bf`, SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Normal imports, full adapter composition, external classic ARENA2
read-only, DATA opening, 32 zero seed bytes, disposable user directories
and DEV-014 short starts. No creation or PH walkthrough, journey or
corridor course. The ordinary game has no civilian fixture switch.
[Launcher](../../../main_project/tools/verify_ph_crossing.ps1) selects
[street](../../../main_project/tests/civilian_cases.gd),
[package](../../../main_project/tests/civilian_mod_cases.gd)
and [travel](../../../main_project/tests/fast_travel_cases.gd) checks.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus town-crowd-writer
# Set $writer to that run directory.
& $tool -Mode headless -Focus town-crowd-reader -ReadRun $writer
# Set $indoor to the reader's run directory.
& $tool -Mode headless -Focus town-crowd-inside -ReadRun $indoor
& $tool -Mode rendered -Focus town-fast-writer
# Set $burgley to this new rendered writer.
& $tool -Mode rendered -Focus town-fast-reader -ReadRun $burgley
```

- Reports record individual source hashes and inputs in
  `source-identity.json` and `<focus>-fixture.json`. Each
  `<focus>-process.json` records termination. See `result.json`,
  `<focus>-result.json`, logs and, where applicable, `crossing.json`,
  native generations, mod inputs and captures. The Windows root
  certificate diagnostic is allowed by this launcher. No network
  operation is required for street admission.
- Use 38 and 41 for final construction and publication, 40 for actual
  movement and feedback, 42 for changed names and modded return, 43–44
  for staging and growth, 45–47 for populated travel and 48 for indoor
  continuation. All 818 stock travel files match those runs. All 822 files
  in the mod reader manifest, including the installed and loose examples,
  matched the workspace before the extra capture. The only later
  file change in those manifests was the day-only camera check in
  `tests/fast_travel_cases.gd`. Run 49 exercised it. All 818 files from
  49 and the four additional mod inputs match the final workspace.
  Earlier iterations are identified by their own reports.
- The route fingerprint fix invalidated 15 as a compatible writer.
  Run 17 preserved a valid assigned person set for 18 and 42. New visit
  checks motivated 20–21 and a fresh indoor read from 21. The distant
  seam correction changes the probe only for a nonzero body base.
  It invalidated the city growth attempt and left the small-town
  detour and streaming-release observations in 27 applicable.
- Reuse 31 for the injected travel refusal and retry, 33 for the empty
  PH path and 36–37 for the earlier matched shop comparison. Final
  decoding and view submission change first-use timings and how many
  people may have appeared in a given frame. They leave the refusal
  boundary, day/return tests, claim release and installed winners intact.
  Rechecked actual reveal, populated movement, restore and costs where
  that distinction matters. The earlier Fast Travel ledger establishes
  the accepted prerequisite and PH comparator only.

## Exact run roots and retention

Use `main_project/tests/.checks/ph-crossing-headless-<suffix>` for H
and `main_project/tests/.checks/ph-crossing-rendered-<suffix>` for R.
The arrow gives the run number whose directory supplies `-ReadRun`.
Failures remain in the ledger for diagnosis. Only successful rows
establish their stated observations.

| Run | Mode | Focus and input | Root suffix | Result and relevance |
| ---: | --- | --- | --- | --- |
| 1 | H | `town-crowd-cost` | `d65c7007ff804bdaa584fb5868f9f0c9` | Pass · Baseline before runtime edits, 86 checks. Probe only. |
| 2 | H | `town-crowd-inputs` | `9f321596aa464442b0d7501a7c5819ae` | Failed · Fixture tried to mutate a frozen policy. Copied before composing local test data. |
| 3 | H | `town-crowd-inputs` | `f2c362c0a3df4dd9a22923c10f979b19` | Pass · 48 checks. Initial cap, seed, bank and 25 archive smoke. |
| 4 | H | `town-crowd-cost` | `3fa763f636c94fe69341ec897ba5b9b0` | Pass · 88 checks. First-entry maximum prompted staged decoding. |
| 5 | R | `town-fast-writer` | `7efac904f2f64ceab539f892da8dd0fa` | Failed · No people at Burgley reveal. Increased covered sampling and excluded roofs. |
| 6 | R | `town-fast-writer` | `cf5e89b04d864b5a9673902c260b6975` | Pass · 98 checks. Corrected paid trip and occupied arrival. |
| 7 | R | `town-fast-reader` ← 6 | `656de113ba934d959dbd0a7fe1837fc0` | Pass · 135 checks. Cold continuation, map, shop, dark return. |
| 8 | H | `town-crowd-writer` | `b5700bbcec644d3a8fdf5efe7a3759af` | Pass · 62 checks. Committed vacancy and current street writer. |
| 9 | H | `town-crowd-reader` ← 8 | `944062bcba034a4ab7bb43af18b33a8a` | Pass · 76 checks. Street reload, failed door and indoor writer. |
| 10 | H | `town-crowd-inside` ← 9 | `2632e1990bc546efa9e85b11faa20745` | Pass · 101 checks. Cold indoor exit, suppression, night and stale return. |
| 11 | H | `town-crowd-walk` | `48902ab9c5b2490e9ff40a568921bdc6` | Pass · 91 checks. Original headless walk and activation course. |
| 12 | R | `town-fast-day` | `ff4343c1b9204209bd8aabde72a01107` | Failed · Out-of-assignment general landing refused in setup. Switched to actual early outward travel. |
| 13 | H | `town-crowd-invalid` | `3c31d08e36e04d80bc7ffe270afcc264` | Failed · Three correct source diagnostics and stale refusal. Rescan exposed unrepaired fixture sources. |
| 14 | R | `town-fast-day` | `2f9aa7cb88f84e9893b968eccaa5005c` | Failed · Outward trip worked. Retained Camp Out options were toggled twice in the return fixture. |
| 15 | R | `town-crowd-mod` | `ffc5e8a4a0364620a3b80f890563b1cf` | Pass · 72 checks. Package, loose pace, watch and same-name reuse. |
| 16 | R | `town-crowd-mod-read` ← 15 | `4368af20503542a0be18f756d0598e04` | Failed · WORLD rejected changed-bank load. Contributor metadata still affected the route key. |
| 17 | R | `town-crowd-mod` | `6e9bb8a5c8f34fdd92c6f181e235420a` | Pass · 72 checks. Fresh writer after fixing route compatibility. |
| 18 | R | `town-crowd-mod-read` ← 17 | `584a29d381304b7abca68ca80053b2dc` | Pass · 105 checks. Revised bank, same people, stricter return, changed appearance. |
| 19 | H | `town-crowd-inputs` | `184ccf490dfc46c1962ad3c7e1336906` | Pass · 51 checks. Independent climate and regional choices. |
| 20 | H | `town-crowd-writer` | `50529811a51d44949185dec66bea8f6a` | Pass · 65 checks. Added membership, missing visit and duplicate owner rejection. |
| 21 | H | `town-crowd-reader` ← 20 | `e5d65d46bfdc444eb54ecb93e62a5641` | Pass · 76 checks. Cold reader after street join validation and door retry. |
| 22 | H | `town-crowd-edge` | `4f9f2fb7436f4388ac9960039b9aadc5` | Failed · Actual detour passed. Chosen central assignment remained resident. Select the eastern block for loss. |
| 23 | R | `town-crowd-walk` | `e46974a9c5e843a3bded0e6c162c9681` | Pass · 98 checks. Rendered walk. Old distance line still within its display time at first idle capture. |
| 24 | R | `town-fast-day` | `c61736b4b564463d9382524efa673d83` | Pass · 89 checks. Two free trips with a reserved vacancy, east-street daylight return. |
| 25 | H | `town-crowd-inputs` | `7549c8e465e04c6b856d47115542e2c5` | Pass · 53 checks including independent vectors for both purposes. |
| 26 | H | `town-crowd-growth` | `bcaacac3ca884327a1a6d7940e5f9e51` | Failed · Valid city quote. Distant cell seam probe omitted body base and refused placement. |
| 27 | H | `town-crowd-edge` | `66b5b69adeee476d9e21481763953e26` | Pass · 75 checks including detour, eastern block loss, same-visit dawn, walk out and return. |
| 28 | R | `town-crowd-walk` | `a4000d841db6467685fb0e600b7fc424` | Pass · 103 checks. Verified HUD deadline, natural dismissal, offscreen protection, clean idle and watch. |
| 29 | H | `town-crowd-growth` | `ae08f243a5484cd08f8f9451322c4e1e` | Failed · Both distant bank probes passed. Only 11 admitted in the protected view, below the growth test precondition. |
| 30 | H | `town-crowd-growth` | `ef5efda32f6f4427acfa5ba4e4e059f8` | Pass · 38 checks. Turn towards the approach to expose safe ground behind. 96 live. |
| 31 | R | `town-fast-retry` | `b870dc197741455291e23c51024c632e` | Pass · 95 checks. Failed travel placement, same source people and vacancy, one payment and elapsed interval, successful retry. |
| 32 | H | `town-crowd-cost` | `5015f879e1a24ebf998e8359563e9e0b` | Pass · 88 checks. First matched headless cost comparison after staging. |
| 33 | H | `origin-stock` | `659aa476cc1847d59e9d623f6ca590f7` | Pass · 62 checks. PH exterior only. Paired with the earlier Fast Travel run 33. |
| 34 | H | `town-crowd-invalid` | `09264fb88165446b9359bde0b79625b1` | Failed · Rescanning repaired loose files kept their initial intake as designed. Move repair to an installed contribution. |
| 35 | H | `town-crowd-cost` | `007964060e86415a87c6c21e816a20ab` | Pass · 88 checks. Isolated owner and fill windows before final query and decode tuning. |
| 36 | H | `town-crowd-writer` | `e8118052063340f6b5d924afa1470c12` | Pass · 65 checks. Matched stock shop, 24 active, 34 ticks, saved vacancy. |
| 37 | H | `town-crowd-mod` | `eb4dda793bff4655820db8f56b0b9555` | Pass · 71 checks. Same shop, eight modded people, 34 ticks and actual lease reuse. |
| 38 | H | `town-crowd-inputs` | `b33fb9b70e664566864e7081f7e47fb8` | Pass · 56 checks. Interrupted preparation, missing portrait, deterministic streams and all sprite sets. |
| 39 | H | `town-crowd-invalid` | `de4ff82d66fc4bfaa8db8577db207633` | Failed · Repaired installed package published. JSON floats failed strict integer array equality. Isolated and switched to the shared exact numeric comparator. |
| 40 | R | `town-crowd-walk` | `80b9d7bdaa4549f484f55949703f862d` | Pass · 103 checks. Final walking and idle, natural expiry at 1.512 s, hold and release, obstruction, watch and rebasing. |
| 41 | H | `town-crowd-invalid` | `6029a354291545c39911c9345fa8395b` | Pass · 21 checks. Correct attribution, repaired installed sources, stale rejection, locked and detached publication. |
| 42 | R | `town-crowd-mod-read` ← 17 | `31a334d3eccf40c58bc5eb9b0ba6a4c3` | Pass · 105 checks. Cold reader using 17 with the revised bank, fresh membership validation, final rendering, stricter vacancies and future names. |
| 43 | H | `town-crowd-cost` | `eac83982dbdd45cab920cba843302bf8` | Pass · 88 checks. Revised decode, synchronous admission and returned idle. |
| 44 | H | `town-crowd-growth` | `fefc8385b53242d0a5aeed1e8fc73000` | Pass · 38 checks. Real 8×8 landing and seam, controlled daylight, 96 occupied assignments. |
| 45 | R | `town-fast-writer` | `d1ddf2147d0340c084c52401e9c72e30` | Pass · 98 checks. Two on reveal, eight at save. Paid 5 gold once. |
| 46 | R | `town-fast-reader` ← 45 | `57705b94595044c7b065c13fc61fb687` | Pass · 135 checks. Restored all eight, entered the market and returned to a dark street. |
| 47 | R | `town-fast-day` | `4d54ec76eae94de9ac1221bdf7ea13dd` | Pass · 89 checks. Early return at 17:33 with movement, daylight and released vacancy. |
| 48 | H | `town-crowd-inside` ← 21 | `d3688a1ac27a49ceb2598e97573737ee` | Pass · 101 checks. Cold indoor load, exit, duplicate return, night and suppression. |
| 49 | R | `town-fast-day` | `bcc9112ad45c4d8bb7e210508c06044b` | Pass · 93 checks. From the same daylight return, turned to a moving pedestrian. Captured two poses. |

Across 49 targeted launcher runs, 23 headless and 15 rendered runs
passed. All 11 development failures have a subsequent passing result
with the same selector and mode. The 16 selectors cover 18 combinations
of selector and mode.
The additional root `main_project/tests/.runs/imp027-civilian-parse-01`
retains check-only logs and a minimal numeric comparison from run 39.
The JSON values [1.0, 1.0] compare unequal to an integer array under
strict comparison but pass the existing exact input comparator.

After child exit, checked the process records, engine inactivity, exact
paths, descendant containment, absence of reparse points and the evidence
in those roots. Removed 247 generated cache files in 68 shader or user
cache directories (34,741,612 logical bytes). Verified the remaining
959 files and lengths (42,777,451 logical bytes). These include compact
reports, logs, isolated profile metadata, fixtures, saved generations
and captures. No copied builds, exports, engines or dependency trees
were needed. No global inventory, cleanup of older runs or changes to
live saves, mods, classic data or references.

## Remaining work

Use a fresh native save for this schema.
`base/civilians` is required. Earlier saves without it have no migration.
Increment 2 covers placed interiors, services and LOC-007. Increment 3
covers broader naming, furniture and property. The watch is a pedestrian
role. Later owners still owe real quest binding (IMP-029), conversation
(IMP-030), commerce (IMP-037), quest and world restore (IMP-038),
COMBAT-018, death, crime and pickpocket consequences (IMP-043), beast
form and MAGIC-029 (IMP-048), and guard dispatch (IMP-063). Retest
populated services and wider M4 outcomes with those owners. Controlled
cases do not close these checks. IMP-027 and M3 remain open.

PH-25, comprehensive qualification, broad regression, integration,
performance, stress, atlas and platform sweeps and Windows debug/release
exports are **deferred, awaiting explicit user instruction and authorization**.
