**PH playtest note 22, 2026-12-17.** [DFU Stealth follow-up](PH-STEALTH-2026-12-17.md)
supersedes the covered approach result below. Both orcs can now detect
the player before either door opens. The earlier sight-first encounter
remains a control with the clear-path override.

# PH playtest note 22 · Orcs at the east junction · 2026-12-17

**One reproduced navigation defect.** The east orc could settle into melee
spacing across the frame while it still had a useful visual memory. The
south orc could pause at its jamb while the player was close, then followed
when given room. Neither orc had acquired the player on the initial run past
the closed doors. The [movement contract](../NPC_MOVEMENT_CONTRACT.md)
now distinguishes a static obstruction from an accessible remembered point.

## Location and shortest retest

The strongest match on the fixed 32-zero-byte population seed is the
right-angle junction off the north approach in the east wing. Both rooms
are on one level in `packs/classic#block-0911` (`B0000003.RDB`),
`placement-00004`. The south closet and the long east room have separate
wooden doors opening onto the same junction. On this seed the
[December 8 leads](PH-ENEMY-AUDIO-DOORS-2026-12-08.md#3-orc-door-pursuit)
include a higher room in placement 1 and actors on separate levels in
placement 2. The local collision survey, live population and threshold
crossings support placement 4. The original seed, pose and screenshot
are unavailable, so identification remains provisional. Enemy types are unchanged.

| Room | Assigned actor and marker | Initial capsule centre in metres | Ordinary exit and centre | Direction out |
|---|---|---|---|---|
| South closet | enemy-34 · record-00000 | (60.825, 13.73021, −17.7) | record-00007 · (60.8, 13.925, −19.125) | −Z |
| East long room | enemy-35 · record-00001 | (74.875, 13.73131, −22.5) | record-00006 · (64.075, 13.925, −22.4) | −X |

* South uses `mechanism-2d2ca78a4ab99b97b5efc110e8de5cce703283bdb6ed221301cbe328ea39de22`.
* East uses `mechanism-1c7d97e181b5e972ec4f677248c14919d7e473e3b2ace622cc0b8298db309e7b`.

Both actors start facing −Z. Both panels start closed at revision zero,
unlocked and unheld. Model 55000 spans 1.2 × 2.2 × 0.15 m. Swing time is
1.5 seconds. Both actors resolve `dungeon-orc` and `door-capable`, radius
0.35 m, height 1.85 m, automatic clearance 1.65 m, speed 4 m/s,
spacing 2.25 m, reach 2 m, open and bash enabled.

**Fast replay.** Use the rendered command below. Its labeled
`east-junction.png` shows east on the left and south on the right at
(60.8, 13.71, −23.14602), yaw 141°, pitch 7°. The fixture temporarily
looks across both doors between samples 73 and 74 and restores the view.
The overlay is test-only. Checked `Survey: border-0` uses the added
arrival anchor (60.8, 12.875, −24.8), exact body centre
(60.8, 13.785, −24.8), yaw −180°, pitch 0°. The centre settles to Y 13.71.
The production layout and all 42 enabled bodies load through normal entry.
The fixture supplies the arrival and survey route through local DATA overrides.

1. In play, run into that fork from the north. Give the closed panels a
   second. Footsteps alone should leave both shut on a fresh approach.
2. Use grab mode to open the east door. Stand just north of its centreline
   near (62.61, 13.71, −22.87). After about two seconds click again.
   Let it close, withdraw to (60.86, 13.71, −23.17), then back up the
   approach. The pursuing orc should reopen it once and come through.
3. For the pair on a fresh visit, open east then south from the junction
   and back up the north passage. Allow room for both to clear the sills.
   Breaking line of sight around the bend can leave one watching its last clue.

## Observations and cause

The test injects viewport mouse motion, grab-mode clicks and run/forward/back
keys. It advances the normal host and LOC owners once per 60 Hz interval.
`junction.json` contains bounded post-step samples. The fixture observes
sensing projection and movement intent, eligibility, restrictions, shape,
actual travel, local proposals, door state and the first solid to the clue.
Without a clue the diagnostic ray points toward the player for context only.
The cue captures the live opening request before the post-step ray can
see through a newly non-solid panel. No fixture memory injection or
presentation target drives these courses. Indices below start at zero.

* **Approach and closed wait.** Both are near and scheduled with player
  selected, no paralysis or knockback and free attack movement. Both lack a
  prior observation, useful destination and remaining pursuit time.
  Sight is blocked. Even where the acoustic test succeeds, stock
  [NPC-009](../../design/systems/NPC/NPC-009.md) prevents first acquisition
  by ordinary noise. Shared alert and sounds cannot establish pursuit.
* **Both opened normally.** East acquires sight at 178, south at 206.
  South clears its aperture at 234 and east at 356, both at full height.
  South continues north to Z −27.91. East follows a local detour through
  its opening to X 62.28, then faces its accessible old sighting around
  (61.78, 13.71, −23.12) as the player waits farther north. Both have a
  valid clue at crossing. No double toggle, inter-actor jam or extra NPC
  opening. All 440 paired positions match the pre-fix course.
* **South alone.** Sight begins at 197. The close player remains visible
  around (60.81, 13.71, −20.90). A lateral attempt stops at the jamb
  (61.34248, 13.73021, −18.71025) within melee spacing. The next swing
  presents no solid door to open. Blocked retries return `no_door`.
  Withdrawal permits travel again. At 380 closure waits for occupancy.
  By 396 the actor is beyond the panel and solidity has returned.
  It reaches Z −26.97. East stays unaware with revision zero.
* **East close before repair.** Sight starts at 178 and was last refreshed
  at 381 near the north jamb. At 382 the frame `record-00008` occludes
  the line. The remembered point (62.60982, 13.71, −22.87408) survives
  as the player backs away. Strafing and tiny spacing corrections settle
  at (64.68691, 13.73131, −23.7388), 2.25 m away horizontally. At 539
  it is still scheduled, facing with zero progress, sight age 2.63 s and
  9.87 s left. Neither hearing nor sight has refreshed. The first solid
  remains the frame. No useful door attempt reaches LOC. Simply doing
  more door lookups would not move the actor into line.
* **East after repair.** The stale sighting across the frame now admits
  an ordinary approach. At 390 a nominal 0.0667 m step yields only
  (−0.00147, −0.00117, +0.00693) m. The blocked route at 391 admits
  a bounded detour toward (64.7011, 13.73517, −21.07493). The panel has
  closed. Hearing resumes and movement pauses inside the search area
  at 392. The retreat shifts that area. At 442 the deflected step travels
  (0, 0, −0.03169) m to (64.49962, 13.73517, −21.60079). The authorized
  centre is (60, 14, −24), age 183,333,337 ns. Door 00006 is now first.
  Its revision 185 yields request 186 and one `moving` result. After
  ordinary retry pacing, the rendered full capsule crosses at 483
  (63.59031, 13.73517, −22.31796). The open door settles at revision 277
  and the actor reaches (61.46912, 13.73523, −25.79692). South stays
  unaware. No furniture, second actor, inadequate clearance or missing
  support explains the original stop.

## Repair and ownership

After ordinary ground tactics choose face or strafe for a stale visual
clue outside the 0.3 m waypoint tolerance, NPC asks MOVE for the first
solid from the current body to that authorized point. A static hit permits
approaching up to the point. A clear line or intervening actor preserves
spacing. The tactical draws, deadlines, resolved speed, attack restrictions,
capsule sweep, step, ledge support, clearance and existing detour budget
still apply. The actor learns no new target position. Expiry, arrival
inside a hearing area, current sight, forced travel and flight retain their
existing decisions. There is no additional idle work or door enumeration.

Blocked and eligible deflected motion still reach NPC `_doors()`.
`m2_encounter_facts.movement_door/open` forwards to LOC. `npc_route_door()`
accepts only the first current solid ordinary panel. NPC checks usefulness,
reach, motion, lock, hold and capabilities. `npc_open()` rechecks request,
revision, target, policy and physical line before starting the swing.
Deliberate bashing remains with COMBAT. The new MOVE answer lives only
until the consuming fragment uses it. Each probe checks current session,
layout, body, pose and space again. No additional retry record, history,
native SAVE field or migration. Existing full-height and unfinished-work
boundaries still apply. This change does not qualify a new restore case.

**Same-interval occupancy finding.** A short test moved another NPC onto
the segment before Godot updated its physics snapshot. A native ray alone
incorrectly reported the wall first. On a static hit MOVE now checks its
live indexed occupants and the current player capsule up to that hit only,
using the existing segment/capsule intersection. This is a physical veto.
It supplies no hidden position to NPC. A native actor hit still keeps
ordinary tactics until a later eligible query. The test now passes for an
intervening NPC and player, a player beyond the wall and stale origin and
layout rejections. The query retains no spatial results across calls.

## Performance

Paired Windows headless samples at 60 Hz. Same seed, stock content, ordinary
inputs, capture points and opt-in MOVE counters. Means in microseconds,
before → after. Callback time covers the host physics update including
the owner phases. The subsequent frame wait, manual LOC swing advancement,
test-only diagnostics and rendering are outside it. Segments count measured
MOVE motion probes, including candidates. Extra rays count the new tactical
query only. These counters do not count every native subquery. The final
column counts callbacks above 16,667 µs for comparison, without making an
FPS or frame-budget guarantee. Pursuers have a nonempty movement destination.

| Course and pursuers | Ticks | Sensing | Movement | Callback | Segments | Extra rays | Callback max | Over |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Initial idle · 0 | 60 | 2314 → 2264 | 720 → 706 | 6945 → 6841 | 0 → 0 | 0 | 24508 → 24739 | 1 → 1 |
| Run at doors · 0 | 55 | 2059 → 2030 | 679 → 671 | 6920 → 6824 | 0 → 0 | 0 | 8158 → 8123 | 0 → 0 |
| Closed wait · 0 | 60 | 2093 → 2086 | 675 → 675 | 6448 → 6463 | 0 → 0 | 0 | 7390 → 7338 | 0 → 0 |
| East approach · 1 | 119 | 2016 → 2005 | 1084 → 1068 | 7245 → 7196 | 119 → 119 | 0 | 9421 → 9300 | 0 → 0 |
| East closing · 1 | 95 | 2046 → 2016 | 1097 → 1111 | 7347 → 7254 | 95 → 99 | 8 | 17486 → 17186 | 2 → 2 |
| East withdrawal · 1 | 88 | 2037 → 2042 | 1064 → 1048 | 6972 → 6943 | 88 → 61 | 0 | 9259 → 9403 | 0 → 0 |
| Both doors, retreat · 2 | 80 | 1901 → 1871 | 1473 → 1525 | 8045 → 8097 | 160 → 160 | 0 | 12748 → 10078 | 0 → 0 |
| Both doors, wait · 2 | 145 | 2012 → 1977 | 1592 → 1684 | 8008 → 8127 | 293 → 293 | 61 | 17846 → 18170 | 2 → 2 |

East compares the same player positions through tick 484. The extra
withdrawal starting at 485 keeps the player alive for the final crossing
and settled result. It is excluded from the comparison. Short aim/click
phases are outside the table. The bounded detour at 391 raises peak
closing movement from 1,177 to 4,908 µs with ten probe segments on that
tick. Its host callback takes 10,999 µs. The separate two spikes and the
first idle spike were present before the repair too. The single NPC open
at 442 costs 1,914 µs of movement within a 7,462 µs callback. No NPC
opening occurred before the fix. Timing alone would miss the stall.

The first two-actor wait after the change took 1,827 µs of movement and
8,835 µs per callback. Its first 80 ticks without added rays also rose
from 1,638 to 1,928 µs. A matched repeat gave 1,690 µs for those ticks
and 1,678 µs for the remaining 65 with 61 rays, versus 1,536 µs before
for those 65. Both runs reproduced the same positions and two spikes.
A short ray can recur while facing a reachable old point. Its result
expires immediately because actors, locks and geometry can change.
The extra work is measurable in this wait. No scan over doors or
cross-tick cache was introduced.

**Existing chase.** Five rats on the flat course, 720 normal ticks,
41.421 m of player travel. The behavior trace (SHA-256 prefix
`7BD2221932963C62`), all 5,253 actor results, player steps, combat, RNG
and settled activity matched. Both used 3,377 motion segments, 46 searches
and 191 proposals. The new path used 145 short rays. Mean sensing was
2,417 → 2,375 µs. Mean, p99 and worst movement were 2,882 / 4,421 / 5,440
→ 2,854 / 3,897 / 5,903 µs. Callback equivalents were 10,340 / 14,268 /
18,611 → 10,188 / 12,749 / 19,353 µs. Each had one callback over 16,667 µs.
Peak movement occurred at tick 512 both times. Neither those peaks nor
the maximum callback in either run used a new ray. Small differences
in maxima do not establish a systematic slowdown or speedup. Larger
crowds and other geometry remain unmeasured.

## Focused mod review

The same-interval occupancy gap above also affected custom bodies. Its
repair uses current shapes. No separate publication or capability defect
was found in the exercised overrides. The test-only `junction.review`
package adds records under the existing `data.npc-archetypes-v1`,
`data.npc-sensing-v1` and `data.npc-movement-v1` capabilities. It derives
profiles from the shipped catalogs and uses source-correlated population
selectors for the two markers. No shipped DATA or new capability.
The candidates pass through normal startup, preparation, content lock,
assignment, sensing, movement and physical instantiation. Stable managed
identity remains on the added profile while `@loose` owns the later reach
field. The session consumes the active movement profile. No global actor
name, room or door check enters production.

* **Independent decisions.** Both custom actors can acquire movement noise
  through an acoustically clear closed panel with opt-in noise acquisition,
  a 0.4 m grid and 1 m hearing area. Local detour count is zero. At tick 61
  the 2.4 m south actor with opening enabled, bashing disabled, 1 m reach
  and 1 m/s speed opens just its own panel at revision 1. With automatic
  clearance it shortens to 1.55 m, crosses at 129 and regains 2.4 m.
  Without it, the same actor opens but remains outside the low aperture
  at Z −18.76. All sampled volumes pass the contact check.
* **Reach and bash.** The 6 m/s east actor reaches the panel at 138.
  The open-only version with loose 0.1 m reach returns `door_wait`.
  The bash-only version with loose 1.5 m reach returns `door_ineligible`
  on the same unlocked panel. Both leave its revision at zero.
  With early retreat the clue sits behind the frame so the actor correctly
  gets `no_door`. The maintained test holds alignment to isolate reach.
* **Rejection and repair.** The negative reach and missing movement
  reference reject together before publication or actor construction.
  Each offending patch has its own omittable source. The later name edit
  receives no blame. Removing both bad manifest entries and rescanning
  in the same process prepares and publishes the corrected candidate.
  `Tower Guard` and its correct `junction-tall` movement binding both survive.
  Rejection tests exercise the publication boundary. Separate fresh
  processes exercise the actual bodies. Hot reload and modded SAVE
  compatibility were outside this change.

## Checks and reproduction

Windows, Godot 4.7.2 stable `ed1daf0bf`, console SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`,
D3D12 Forward+ Intel UHD 630 for rendered checks. Started at
`b1af486dcb3c99e0ce436795eb8a0ede03e847e4` with the untracked handoff.
Each population root records its own source hashes, classic files, fixture,
report and engine log. `BLOCKS.BSA` SHA-256 starts with `6f5a4c8d9401c1b0`.
Headless Godot logged the known Windows certificate-store warning.
The final successful checks have no script errors.

Run individual selectors from the repository root with the project
launcher defaults. The two kiting commands use the retained pre-change
generation created with the first command. Recreating a pre-change
baseline requires the original runtime. Re-running the first command
on current code produces a current comparison candidate.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms-close
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus back-rooms-close
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms-south
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus orc-doors
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus doors
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus kiting-crowd -CrowdCount 5 -BaselineRun main_project/tests/.runs/ph-population-headless-6f90ef06005b49a19057ab158fba8f29
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms-invalid
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms-mod
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus back-rooms-refusal
```

Short owner checks used separate directories under
`main_project/tests/.runs/ph22-20261217`. Use fresh children to repeat.

```powershell
$engine = 'C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe'
foreach ($suite in 'movement_pipeline','kinematic') {
    $root = [IO.Path]::GetFullPath("main_project/tests/.runs/ph22-20261217/$suite-$([Guid]::NewGuid().ToString('N'))")
    New-Item -ItemType Directory -Path $root | Out-Null
    $env:APPDATA = Join-Path $root 'roaming'
    $env:LOCALAPPDATA = Join-Path $root 'local'
    & $engine --path main_project --headless --log-file "$root/engine.log" --quit-after 120 -s "res://tests/npc_${suite}_cases.gd"
}
```

The pipeline fixture originally stopped at an obsolete impulse dictionary
while reporting 19 checks. Its request now includes the current ticket,
direction and knockback policy. A completion assertion guards the final
route cases. `before` records that invalid run, `clue` the pre-fix spacing
failure, `change` and `wall` intermediate checks, `final` the newly isolated
occupancy failure, `occupancy` its repair and `player` the complete
75 passing checks. These include loss, hearing arrival, stale queries,
attack hold, timing, collision and route ordering.
`ledge` passed 19 kinematic checks including partial slides, supported
steps, low ceiling and unsupported ledge refusal. `parse` checked the mod
fixture after correcting inherited name collisions.

### Run register

Exact roots are `main_project/tests/.runs/ph-population-headless-<id>`
unless labeled rendered, which uses `ph-population-rendered-<id>`.
The labeled view is `east-junction.png` in the final rendered root.
The overlay does not ship. Successful launcher runs retained their
compaction receipts. Only session-owned diagnostic storage was separately
compacted after child exit and engine inactivity checks. The fixture
sandbox path, containment, reparse status and archived inputs were checked.
Logs, reports, traces, input archives and the reviewed captures remain.
No build copies or global storage inventory.

| Stage | Root ID | Observation |
|---|---|---|
| Survey | `b58640fe075247f0bdf72c42dbf2d4ec` | Local collision grid in `junction.txt` |
| Before · both | `6739d1ab25424d56946c6c4bc19606af` | 440 ticks with player-opened panels |
| Before · east | `baa78cf628dc42b7ba30662bd94a43e3` | 540 ticks including the stall |
| Both · first and repeat | `4fe0d86da16a465cb26e973ca4c812d5` and `2cddbaf723954d5090bc2cd7ac3f4730` | 28 checks each |
| South | `fb4c65e3485040e781ecffaed297fe25` | 25 checks, crossing at 397 |
| East · final | `6d5a3334d12f4606931d118e3e02d0de` | 27 checks, 557 ticks |
| East · final rendered | `7a9c91fd09b5447bb992f67e2703b269` | 28 checks with capture, same opening tick, crossing and final pose |
| Injected orc control · before and after | `daa4d7d7cb8c4061ba732132b6f83215` and `3fdc95e0bfda46cea69f6af4c8088c66` | 312 checks each on separate original routes using `remember()` |
| Door control | `e338d49301644e3a8b00e4bdee6e45e9` | 316 checks, first seed byte 0x14 and guarded lock 2 at placement 5 record 52, unlocked opening, stale revision, pause, real COMBAT bash and exact retry |
| Five rats · before and final | `6f90ef06005b49a19057ab158fba8f29` and `38894983e9a246cfb922dac54139d46b` | 65 checks each and offline trace comparison |
| Invalid, corrected | `31504d2d57c94b1785b7707e71ed05d9` | 6 checks |
| Custom, refusal | `d1d24641b0c74271a890586df68f8bd5` and `334b1d6efa084b87ac9dcd629dfb5a85` | 25 checks each |

The final live-occupancy check runs only after a static first hit. East
in both modes and the existing crowd comparison ran after that repair.
The earlier pair runs are retained because all 61 new rays faced the
clear old point and the segment check was never eligible. South and
both custom courses recorded zero such rays. The control courses cover
unchanged opening, lock and COMBAT behavior. Fixture-only additions
to guard population count and log the view leave those results applicable.
No earlier run is counted as a run of the later executable inputs.

Additional task-owned root IDs retained for diagnosis, excluded from
final pass counts, are grouped below.

* `fa7f9aabc55a4e6fba041518c988dd16` failed click scaling.
  `9e457b8d57d6452694c7899d688d3747`, `eedc19aa5f3b4aa6983394b3954ff2e6`,
  `75ca20ddaaa045c8a01a688e2aecd078` and `2e3680923a8e422caa02d0ad89d34bf9`
  include extended close contact or death during route calibration.
* `4f51d7286d8447fe9975723002b11eca`, `8f8fa96c8fdc4b21804283877b0133ab`,
  `57da059eab3c41228db1c852c99bc360`, rendered `dfeb8561abdc48f58c12e89757384e41`
  and `24c5d11e25a54b1481445056a73cbdc2` are intermediate runs before
  final assertions or the live-occupancy correction.
* `52aa8f1c5b9d4f889870170190590069` timed out on inherited fixture names.
  `f8583d4f95184b9fab834b2a774123d4` applied a negative reach patch
  before the added profile existed. The corrected test orders the patch
  after the addition and checks the actual range error.
  `2edd3232421143c493169addd0f2378d` exercised the frame during early
  withdrawal. `bbd9e14276ec4a0da28b5f8e609fcf14` caught the shared
  arrival helper's required `movement_focus` property. It was restored.

### Changed files and limits

* `main_project/scripts/npc/movement.gd` and `main_project/scripts/move/actor_placement.gd`
  implement tactical selection and the checked obstruction query.
* Under `main_project/`, `scripts/startup/startup_shell.gd` and
  `tools/verify_ph_population.ps1` select and fingerprint the fixtures.
  `tests/ph_back_room_cases.gd`, `tests/ph_back_room_mod.gd` and
  `tests/npc_movement_pipeline_cases.gd` cover play, overrides and MOVE.
* This evidence updates [IMP-020](../tasks/IMP-020.md), the
  [movement contract](../NPC_MOVEMENT_CONTRACT.md) and the
  [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md).

Human confirmation of the rooms and feel remains open. These checks do
not establish general dungeon routing, all custom compositions, PH-21
departure and reset, PH-25 acceptance, IMP-020 completion or milestone
readiness. Comprehensive regression, performance and platform sweeps,
the full dungeon checkpoint and Windows debug/release exports remain
deferred, awaiting explicit user instruction and authorization.
