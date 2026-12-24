# IMP-059 · Playable Fast Travel · 2026-12-23

The [issued assignment](../handoffs/IMP-059-FAST-TRAVEL-PROMPT.md)
continues the accepted TIME-012 selection at `c24e4b0c`.

## M3 acceptance

On 2026-12-23 the user confirmed **IMP-059 Fast Travel complete for M3**
at `49068eb5`. This covers the quote in Increment 1 and the playable M3
parts of departure and arrival in Increments 2 and 3, including payment,
elapsed consequences, destination conditions and native continuation.
The [outdoor civilian assignment](../handoffs/IMP-027-INCREMENT-1-PROMPT.md)
now checks arrivals on populated streets. Service, quest and world restore
checks follow with their owners.

This records user acceptance of the work below. It adds no verification
runs. The [remaining M4 integrations](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#providers-and-later-work),
parent [IMP-059](../tasks/IMP-059.md), wider IMP-035 and IMP-039 cards
and M3 remain open. PH and M2 stay closed.

## Try the trip

1. Start on a stable Gothway Garden street with Burgley known, no
   immediate threat and at least 5 carried gold. Use the ordinary created
   character and PH exit or a compatible outside save. Start about 13:30
   on a normal trading day outside Sun's Rest to try the market.
2. Press **M**, **F**, enter Burgley and choose the exact row in
   Daggerfall. Cautious, Foot/Horse and Inns show **208 minutes, 5 gold**.
   The classic day count rounds up to 1. The panel below shows the exact
   terms. E on release backs out. B begins. A known illness adds a
   confirmation with No focused. Only walking is available here.
3. At about 16:58, save on Burgley's south street. Restart and Load Game.
   Press **V** for the local map. Walk east about 19 m, north about
   25 m along the street and east to the west-facing door. Face east.
   Use Info (3) to read **Lady Perane's Market**, then Grab (2) to enter.
   Look back and use the paired exit. Its [type 9 schedule](../../../main_project/content/scenarios/ph_crossing.json)
   admits 06:00 through 22:59 subject to actual access and holidays.
4. From Burgley choose Gothway Garden with M and Find. Use **S** for
   Reckless and **N** for Camp Out if needed. Confirm **121 minutes,
   0 gold**. A 17:01 departure reaches the east street at 19:02.
   Reckless travel leaves deficits in place. Look for **First Class
   Supply Store**. Changing the departure time changes the clock reading.

## What runs

- [The World Map](../../../main_project/scripts/ui/place_map_view.gd)
  retains one [selection](../../../main_project/scripts/time/destinations.gd).
  Pins, same-name picker, Find and authorized references all converge
  before [trip setup](../../../main_project/scripts/ui/travel_popup.gd).
  Selection still reports `travel_ready:false`. Opening, changing options,
  declining or going back consumes no time or coin. The live-menu option
  can independently run ordinary simulation.
- [TIME](../../../main_project/scripts/time/fast_travel.gd) reads actual
  MOVE support and exterior frame, full site identity and exact WORLD
  grant. It checks actor status, equipment, air and swimming, outstanding
  work, combat, rest threat and magic, the destination's published
  approach and the current content ticket. MAGIC supplies disclosed
  conditions. Hidden effects remain hidden. Sun weakness prompts for
  foreseeable daylight without conferring protection. MAGIC-028 has no
  completed player transformation provider in M3. The daylight veto
  branch is separate from career weakness and awaits that real provider.
- Use the [locked point query](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md)
  with the actual west-column adjustment in both PAKs. [The estimator](../../../main_project/scripts/time/travel_route.gd)
  excludes the origin, includes the goal, charges a diagonal once and
  requires both adjacent cardinal crossings. It tries a direct integer
  grid path, then least-time A* with deterministic ties on blocked paths.
  The Chebyshev lower bound uses eligible minimum costs. Cumulative
  halving is monotone. Missing inputs, proven disconnection and the
  8,192 distinct sample limit have separate outcomes. Same-cell estimates
  preserve both IDs, with zero travel. Stock live admission refuses them.
  Explicit authored assumptions can estimate horse, cart and ocean costs
  without granting those capabilities or creating a quest clock.
- The checked stock pair is `packs/classic#place-04328` at [109,159]
  and `packs/classic#place-04329` at [111,159]. Origin subcell offsets
  were about [523.4,504.625] m. [110,159] and the target are dry Woodlands
  in `packs/classic#region-17`. Each foot step is
  `floor(102 × (512 − 250) / 256) = 104` minutes. Camping gives
  `floor(104 × 300 / 256) = 121` per step. Reckless camping halves the
  cumulative sum into 60 and 61. No stock destination wait applies.
- [ECON](../../../main_project/scripts/econ/travel_fare.gd) prices the
  first positive land leg and each 1,440 cumulative land minutes strictly
  before the end. A slot exactly at a join belongs to the next positive
  land leg. Group identical slots within a leg arithmetically. The
  controlled per-region waiver check has no current FACT grant. Virtual
  inns grant no room, sleep, protection, rest encounter or Medical tick.
  The [player binding](../ITEM_CAPACITY_TENDER_CONTRACT.md#m3-carried-inn-fare)
  authorizes the exact current service on new and restored characters.
  Physical coin is consumed through ITEM's checked collection plan.
  Free travel bypasses tender and still requires Begin.
- CORE takes the trip hold before releasing map layers. A changed price,
  route, required tender, waiver, risk or current capability requires new
  terms. The live profile accepts a later start only after equivalent
  terms and fresh safety checks. Normal movement already performed can
  be waiting for CHAR. Preview reads it without delivery. On confirmation
  MOVE settles that batch and TIME rechecks before tender. Other pending
  movement and independent gates remain effective.
- [Activity settlement](../../../main_project/scripts/time/README.md#fast-travel-in-m3)
  uses positive game milliseconds in the existing scheduler. Each
  pass handles at most one cell/day slice with bounded due work.
  Chronological participants retain same-instant ordering. MAGIC's
  [calendar](../../../main_project/scripts/magic/timed_calendar.gd) includes
  timed effects, conditions, career, intrinsic expiry and outdoor drops.
  Disclosure deadlines stay registered. Existing freeze policies and
  active-play lights do not turn into travel ticks. No ambient catch-up.
  The reached leg and origin offset supply the interrupted context.
  Same-time work settles before placement. No success or refill follows
  interruption. Death goes to the session owner.
- [WORLD](../../../main_project/scripts/world/arrival_crossing.gd) resolves
  the host's bound threshold and plane or ordered eligible site markers.
  The existing Gothway `east-approach` is outside the street footprint.
  Preserve it for general teleport and add `east-street` inside the
  footprint. Burgley's `south-approach` comes from the automatic index.
  No search by display name, nearby door or pixel centre. A current CORE
  trip permit and residency lease prepare terrain, collision and streets
  under cover. [Frame transfer](../../../main_project/scripts/world/spatial_frame.gd)
  stages the origin change and checks live shape, support, membership and
  pixel via [MOVE](../../../main_project/scripts/move/placement_authority.gd).
  Reject and undo a failed candidate. Only eligible general markers have
  ordered backups. Ordinary doorway visits, access, discovery, PH reset
  and labels retain their existing owners.
- [Climate](../../../main_project/scripts/time/exterior_climate.gd)
  uses the published group, date, season, retained outcomes and region
  schedule. Stock daylight is [06:00,18:00), city-light context
  [17:00,08:00). [MAGIC](../../../main_project/scripts/magic/career_passives.gd)
  receives outdoor hours per segment and shelter at real transitions.
  [AV](../../../main_project/scripts/av/exterior_lighting.gd) applies
  current sky, sun, ambient, fog and bounded local precipitation before
  reveal. Later minute changes blend. Shadows and weather grant no
  immunity. A city-light flag supplies context for later consumers.
  Full city lamp, soundscape and population work remains with those owners.
- After living placement and presentation readiness CHAR fills only
  allowed cautious pools up to effective maxima, respecting blocked
  regeneration. [The endpoint check](../SKILL_ADVANCEMENT_CONTRACT.md)
  runs once for either successful pace. Ranked evaluation needs strictly
  more than 360 minutes since the last eligible instant. Live progression
  keeps its normal rules. Technical faults stay covered by the
  [recovery window](../../../main_project/scripts/session/gameplay_recovery.gd).
  Retry addresses just the current phase. The success event follows
  readiness, owner work and fade. CORE releases the trip's own hold.

## Record lifetime and continuation

| Owner and record | Need and required consumers | Release |
| --- | --- | --- |
| Map choice, trip child and TIME quote | One current selection, revision, plan, rates and disclosed risks for this Begin and its warning. No debit reservation. | Change, lost authority, dismissal, transfer or retirement. Admission-only inputs drop at transfer. |
| ECON request, ITEM plan and delivery | The current payer, recipient and committed result for acknowledgment and ambiguous retry. | Release the ITEM delivery after acknowledgment, then drop the fare before elapsed settlement. Only sequence cursors remain. |
| TIME route and current segment | Calendar, MAGIC, progress and interruption need exact accepted durations, current leg and last committed instant. | Each consumed leg drops on release. Drop the path before placement, including on interruption. |
| WORLD assignment and placement | Residency, MOVE, membership and the presentation handoff need the current assignment and verified landing. | Revoke failed preparation. Drop the plan on placement. Keep the result through completion notification. |
| CHAR completion request, CORE hold and retry | The applicable refill and checkpoint need exact actor, phase and endpoint. Recovery needs only the unfinished phase. | Completion request ends at reveal. End the operation and release its hold at the terminal handoff or retirement. |
| WORLD weather, TIME clock and RNG | Gameplay, AV, links and SAVE need current groups and date, timestamp, fraction and stream positions. | Expire groups on date change and release session state on retirement. |
| Persistent owners | Actual custody and load inputs, pools, advancement, MAGIC, location, visits, knowledge and labels remain with their regular consumers. | Normal owner lifetimes. [Settled SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md#settled-fast-travel) restores current facts only. |

No map UI, derived route, completed payment or trip history enters SAVE.
A routed game requires daily weather. Static authored room fixtures keep
their own boundary. Older static-weather routed saves have no migration.
Use the same supported winning content. Capture is blocked throughout
travel and recovery. Reopening a settled save contributes zero elapsed
time, no new weather draw and no repeated completion.

## Source and presentation comparison

Read the pinned 1.1.1 scripts and resources before editing. Follow
[the entry check](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/DaggerfallUI.cs)
through [the map](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallTravelMapWindow.cs)
and [the travel popup](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallTravelPopUp.cs)
from Setup to Begin, refusal, countdown, transition and dismissal.
Compare [DFU timing](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Utility/TravelTimeCalculator.cs)
and [streaming placement](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Terrain/StreamingWorld.cs).
Use the player's read-only classic edition for map art, fonts and button
sound. The warning and funds defaults follow TEXT.RSC 1010 and 454.
The seven sky weights follow the pinned WeatherTable under
[DFU's MIT notice](../../../main_project/content/geography/DFU_LICENSE.txt).
Use the daily array's Ocean → Desert and MountainWoods → Woodlands mapping.

| Interaction | Measured stock target and observed Godot behavior |
| --- | --- |
| Setup | TRAV0I04.IMG is 223×96. The popup draws at (49,28) sized 223×97 in the 320×200 frame with classic aspect correction. FONT0003 numbers start at (148,97), (117,107), (129,117). Compared run 39 `quote.png` to the source measurements. The selected marks use the GreenCheckbox highlight and inset. Run 12 predates the corrected ticks. |
| Input | S changes pace, N lodging, T addresses transport. Wheel in either direction toggles its group. B begins, E dismisses on release. The current child and control generation must match. Escape returns to setup or the map. Initial focus is Exit. Warnings focus No. The accepted action uses the existing dialog click target (DFU archive ordinal 360). |
| Warnings and money | Run 14 `warning.png` and `funds.png` show the long Yes/No and short dismissible parchment states. Checked hidden → identified condition, new warning on changed consent, N declining in place and stale/revoked callbacks. Run 27 `localized.png` shows the actual translated message. |
| Passage | Run 27 `departure.png` shows 628 of 1,010 committed minutes. Run 39 reached preparation by its first readback. `preparing.png` is indeterminate. Run 15 `retry.png` shows opaque recovery. The reveal fade takes 0.5 seconds of active update time. |
| Landing | Run 39 `arrival.png` shows the overcast south street before walking. Run 40 has the loaded map, Info, paired room, camp setup and east street. Run 27 has a snowy morning landing. Sky, fog and light follow the committed destination clock. |

Intentional differences include browsable maps while departure is
unavailable, explicit restrictions on unsupported transport, the
scrollable precise minutes and charges under the original art and a
committed progress display in place of DFU's simulated 0.05-second day
countdown. No stock Stop, automatic morning/dusk wait or early success.
Use the approved inclusive endpoint, correct step counts, explicit
24-hour joins, published approaches, and safe placement. The existing
map focus ring and parchment message layout are local equivalents.
No running DFU side-by-side, acoustic listening, exact font raster match
or original executable comparison is claimed.

## Mod support review and repairs

[Installable example and extension limits](../../../main_project/content/geography/MAPS.md#fast-travel-package).
The host patch passes through [dungeon crossings](../../../main_project/scripts/data/dungeon_crossings.gd)
and [policy validation](../../../main_project/scripts/data/travel_policy.gd).
The view uses the existing [profile](../../../main_project/scripts/data/place_map_profile.gd)
and `maps.travel` art selector. No new global script authority. Trusted
display extensions receive the detached map. The host retains controls,
payer identity, admission and owner calls. Restricted scripts receive no
new direct mutation or tender path.

- Nested field composition preserves unrelated winners. Publish the actual
  installed Roads 1.0.0 package with foot factor 200, inn price 7, 850
  minutes of exposed waiting, health and fatigue recovery, a winter
  Woodlands snow row, `garden-road` at [407,0.91,−58.575], localized
  warning and G for Begin. Loose `night.json` changes only the price to 9.
  B cannot begin. The original provider paths and record IDs survive.
- The two installed foot legs cost 80 min each. With the disclosed wait
  this is 1,010 min. ITEM goes 150 → 141 and load 11,250 → 11,241.
  Magicka stays 22 of 25 while health and fatigue fill. The qualified
  checkpoint stores the endpoint. Run 27 changes day and reaches snow
  at 06:21. Run 32 cold-loads the same content and reaches the replacement
  marker at (151,128.91,856.625) m with zero debit. Camping steps are
  93 min each before cumulative halving. The return is 943 min.
- Run 31 isolates `z-bad-rate.json` at entrance (invalid foot),
  `z-bad-site.json` at travel.closed (missing place-99999) and
  `z-bad-street.json` at markers (garden-road outside the fitted street).
  Precise diagnostics are in `observations.rejected`. Omit only the
  failing contribution. Reject stale correction tokens. The good
  candidate remains available, commits with both correct winners,
  refuses subsequent prepare as locked and still reads identically.
  No hot replacement of an active game.
- Repaired lost post-debit replies, the detached choice/closing-window
  boundary, integer normalization of saved geographic cells, cold entry
  observation ordering, origin-shifted preparation, marker eligibility,
  checkbox alignment, daily SAVE links and live-menu admission. Added
  bounded slot arithmetic, both supported rounding modes, and precise
  nested source attribution. Settings change only approved DATA fields.
  Scripted transport, arbitrary formulas, gameplay weather extensions,
  variable weather intervals, special vampire equipment and new service
  rights still require their own validated providers.

## Performance observations

Compared indexed on-demand reads with preparing a full grid graph and
chronological due work with per-tick replay. An estimate samples only
its direct path and needed diagonal checks or the bounded fallback.
A per-calculation dictionary expires on return. The time estimate does
no scene preparation. Only the landing requests streaming. No per-frame
requote. Bounded scheduler work preserves exact due instants and the
ordinary fractional remainder even across independent holds.

Windows Godot 4.7.2 `ed1daf0bf`, normal imports, full stock adapters and
DATA, classic external edition, 32 zero seed bytes, DATA opening, 60 Hz,
60 FPS cap, standard probes and isolated storage. Compared reports 1 and
33 offline. These are separate samples, with no new timing budget.
Preparation changed from 14.758 to 14.358 s and entry to first play from
2.749 to 2.626 s. Exit to first playable was 1.763 and 1.761 s.

| Window | Before median / p95 / peak µs | After median / p95 / peak µs |
| --- | ---: | ---: |
| Idle × 32 | 3802 / 13637 / 14535 | 3396 / 13177 / 15777 |
| Walking × 29 | 4649 / 16300 / 16975 | 3709 / 8541 / 16088 |
| Settled × 16 | 3119 / 4853 / 4853 | 2524 / 3277 / 3277 |
| Included coverage idle | 1059 / 4576 / 5721 | 929 / 4512 / 5673 |
| Included coverage walking | 1184 / 6799 / 6970 | 959 / 5643 / 9160 |
| Included coverage settled | 183.5 / 259 / 259 | 110.5 / 141 / 141 |

Both moved (−1.200943,−0.013086,1.200958) m over the same 292.077194 m
unedited span. Both hit `pile-1` at 1.683 and 1.327 m. Idle maximum and
walking coverage maximum rose. The latter falls in existing terrain
coverage. Total walking peak and all measured medians fell. The idle
path checks an empty trip, minute turnover and existing world work.
No path search or fare work ran in these windows. These short samples
cannot establish a general speedup or isolate OS and streaming jitter.

- Run 34 kept the same revision over 18 idle frames (299,457 µs wall).
  First choice through actual controls took 14,878 µs and visited two
  cells. Four S/N/N/S dispatches took 7,547 / 7,193 / 4,483 / 3,658 µs
  and produced 104/5, 121/0, 104/5, 208/5 (minutes/gold).
  Run 37's isolated controlled sampler took 61 µs for 2 cells / 208 min
  and 3,135 µs for 400 / 41,600. A blocked 2-cell direct path visited 22
  samples for the 432-minute four-leg detour. The 8,300-cell request
  returned incomplete at 8,192. A 100,001-slot case uses constant storage
  for the price. These fixture timings exclude the PAK and view.
- Rendered runs include GPU readback and frame waits. Peaks below are
  observed pass intervals, including streaming and any capture. The
  arrival column is Begin to observed presentation phase after placement,
  followed by owner completion and fade. Committed intervals include
  scheduler boundaries. They are separate from wall latency.

| Run | First choice µs | Committed intervals in minutes | Observed passes | Peak µs | Presentation / fade start µs |
| --- | ---: | --- | ---: | ---: | ---: |
| 39 paid | 9162 | 104, 104 | 67 | 89510 | 738998 / 745007 |
| 40 free | 9034 | 60, 61 | 76 | 111423 | 804814 / 809450 |
| 27 Roads | 8768 | 80, 80, wait split at midnight | 74 | 126699 | 818158 / 955238 |
| 32 Roads return | 13743 | 46, 47, 850 | 82 | 136685 | 918961 / 930250 |

The later first-visible-frame observations in 43–45 recorded first
choice dispatches of 22,451 / 24,098 / 9,609 µs and maximum observed
pass intervals of 127,693 / 127,395 / 140,482 µs. Runs 43 and 44 are
above the earlier first-choice samples. The slower observations occur
in both controlled-retry and package inputs. First selection includes
UI creation, residency and threat preflight as well as route math.
The first-frame readback itself runs during the fade. These samples do
not isolate the individual costs behind dispatch variation. This is a
remaining first-use risk. There is no synchronous work on an unopened
travel dialog and no repeated pricing on idle.

The accepted timeline retains one segment per route cell plus any wait.
The longer controlled estimate and two real inputs separate route growth
from provider and placement cost. No committed trip, pending ITEM delivery
or preview survives handback. The real continued street and its ordinary
residency stay active. Precipitation uses one bounded emitter while needed.
GPU hitch attribution, worst-case coastal search cost, larger mod populations
and latency across the wider atlas remain unmeasured.

## Focused verification

[Maintained cases](../../../main_project/tests/fast_travel_cases.gd)
use the existing [crossing runner](../../../main_project/tools/verify_ph_crossing.ps1)
and DEV-014 setup. The nearest outside street is supplied through a
controlled approach with real custody, published locations, actor, doors,
clock and discovery. From there the map, travel, placement, interactions,
save and load run production paths. Test-only poison, deficits, changed
price, waiver, deadlines, visibility and failure controls are confined to
tests. No test hooks are required by the ordinary New Game or Load Game
path. The assignment excludes a character creation replay, PH walkthrough,
journey, corridor and long walk to town. The old runner is unchanged.

| Boundary | Observation |
| --- | --- |
| Route | Run 37 covers horizontal, vertical and diagonal, same pixel, ocean, deterministic detour, incomplete vs missing vs sealed, terrain, authored horse/cart/ship, floor and ceiling arithmetic, political boundary, [60,61,60] cumulative reckless, zero, 1,440 and 1,441 land minutes (0/5/10 gold), join waiver, dawn and dusk, strict checkpoint and live-mode exclusion. |
| Selection | Runs 14, 34, 41 and 42 cover actual input, search and picker, no automatic departure, revoked and surviving exact knowledge, hidden versus disclosed poison, changed terms, stale revision, wheel and refusal. Raising the actual policy charge to 151 against 150 carried forces a change notice and then funds refusal. Run 36 completes a live-menu trip after ordinary elapsed time. |
| Physical payment | Run 29 returns a failure even after ECON accepted the result. Two acknowledgments, one committed debit, one departure, one placement, no outstanding receipt. Run 15 lost the earlier callback. The separate controlled tender check covers general ITEM recovery. |
| Interruption | Run 30 suspended a pending activity under an independent simulation hold and resumed it. At 1,800,000 ms the two co-timed participants ran once each. The +1 ms participant never ran. Released both outcomes, retained payment and actual pools, no checkpoint. Reached [110,159], offset [523.4,504.625], outside Burgley. |
| Arrival retry | Runs 38 and 43 use actual MAGIC with controlled sun weakness, hourly pulse and [14:00,15:00) daylight. At 14:00 the actor loses 12 health exactly once. Force sensing readiness unavailable at landing, verify no pose, bonus, save, extra debit or elapsed time, then repeat Retry. Cautious fills eligible pools. Run 43 first exposed pixel [111,159] has the endpoint clock, correct sky and gameplay input still blocked. Runs 43–45 record one click at Begin and save `reveal.png` at the first post-draw during the fade. |
| Paid trip | Run 39 at 13:31:13.800, timestamp 12597427873800 → 12597440353800 ms, fraction 1476000000 unchanged. Coin 150 → 145, load 11250 → 11245, identity unchanged. South approach (1587.2,116.91,862.5) m in the original frame, correction zero, Overcast, pools 45/6400/25 in native health/fatigue/magicka units. |
| Continuation | Run 39 ordinary play advances to save timestamp 12597440359200. Run 40 loads the exact generation and compares clock and fraction, character, current pools, equipment, coin, effects, conditions, progression, knowledge, markers, notes, visit, piles, route, dormant owners and weather before play. Walk to (1612.7,117.175,837.775) m, inspect, enter and return. Departure 12597440506000 → 12597447766000 ms. Same fraction 4520000000, load 11245 and 145 coins. East street (152,128.91,856.625) m, correction zero, dark, retained Overcast. Reckless leaves actual deficits at 42/6263/22. |
| Other approach | Run 26 paid 5 for 104 minutes to [109,158]. The checked PH `main-entrance` plane and outward normal put the actor at (65.004,0.890,−70.360) m. This proves the paired host approach only. Each other location still needs eligible published data, support and access. |
| Mod continuation | Runs 18/22 and 27/32 prove earlier headless and rendered package paths. Runs 44/45 repeat the current package through the changed rules and first reveal checks. Snow before first reveal at 06:21 and 22:04, first outdoor pixel [111,159] then [109,159], marker `garden-road`, balance 141. |

### Commands and identities

Run from the repository root in PowerShell. Each row below identifies the
exact mode and selector for a separate command. For example, use the
fresh writer path printed by the first command in place of
`$writer` in the second. Select the mod writer and mod reader together
for the package. These commands document targeted work only.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode rendered -Focus town-fast-writer
& $tool -Mode rendered -Focus town-fast-reader -ReadRun $writer
& $tool -Mode headless -Focus town-fast-route
& $tool -Mode headless -Focus town-fast-quote
& $tool -Mode headless -Focus town-fast-live
& $tool -Mode headless -Focus town-fast-payment
& $tool -Mode headless -Focus town-fast-interrupt
& $tool -Mode rendered -Focus town-fast-retry
& $tool -Mode headless -Focus town-fast-arch
& $tool -Mode headless -Focus town-fast-invalid
& $tool -Mode rendered -Focus town-fast-mod
& $tool -Mode rendered -Focus town-fast-mod-read -ReadRun $modWriter
& $tool -Mode headless -Focus town-map-inputs
& $tool -Mode rendered -Focus town-map
& $tool -Mode headless -Focus origin-stock
& ./main_project/tools/verify_ph_gold.ps1 -Mode headless -Focus tender-recovery
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
```

All project runs use HEAD `c24e4b0c4630780409618d777e7d2456fb6ab90d`
plus the in-progress working files. See each `source-identity.json` for
the exact active source, native libraries and Windows console engine
SHA-256 `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Rendered captures used Forward+ D3D12 on Intel UHD Graphics 630.
The edition was `C:/Games/Daggerfall/arena2`. The launcher permits the
existing root-certificate-store warning. A script error invalidates a
run even if the assertion subtotal succeeded.

### Evidence reuse and limits

Runs 9/10 and 12/25 are the independent early stock pairs. They establish
the original integration at their recorded revisions. The later recovery,
fare, origin, UI, weather and live-menu changes required the indicated
small cases and a current stock pair (39/40). Only the DEV-014 first-frame
and click observations changed between 39 and 44. They required new
rendered checks at those boundaries. No production inputs changed after
the stock pair. Results from earlier selectors are used for unchanged
behavior only. The closed-map observation in 33 predates the live-preview
and opt-in rounding fixes, which execute only on a travel choice.
Neither change touches closed-map physics, loading, movement or targeting.
All 40 changed GDScript, test, launcher and JSON inputs matched the
run 45 source identity. Compared all five JSON blocks in the author
example structurally against the archived run 44 files. All matched.
Failed cases stay in the ledger. Runs 6 and 13 are excluded even with a
positive assertion subtotal. A later pass never changes an earlier result.

These checks cover the M3 foot and carried-inn route. Keep IMP-027 people,
merchant/service and later place joins, live QUEST deadlines and journal
authority, IMP-026 Increments 3–4, IMP-038 world/quest restore and full
IMP-035 and IMP-039 gates open. Revisit the route for M4 progression and
rest, transport, ships and aboard origins, banking and credit, FACT waivers,
legal, property, guild and specialized services, wider threats, completed
transformations and additional encounter outcomes. Guild teleportation
and summoning are separate. No universal accessibility, live lethal or
transformation journey, full weather library, platform or parent acceptance
claim. PH-25, comprehensive verification, broad regression, integration,
atlas, performance, stress and platform sweeps, and Windows debug and
release exports remain **deferred, awaiting explicit user instruction
and authorization**.

## Exact run roots and retention

H and R expand to `headless` and `rendered`. Append each ID to
`main_project/tests/.checks/ph-crossing-<mode>-`. Each row names the
`-Focus` value. A reader's note identifies the `-ReadRun` writer.
Reports, engine logs, exact identities and available PNGs remain beside
the fixture and process exit record.

| # | Mode | ID | Focus | Result | Coverage or issue |
| ---: | --- | --- | --- | --- | --- |
| 1 | H | `84bf38ed95b1455baa213a37d3a3ff11` | `origin-stock` | Passed 62 | origin baseline |
| 2 | H | `597272f2cb2b475a818f6a25f1d7b70e` | `town-fast-route` | Failed | empty setup checks |
| 3 | H | `78d77ac927eb45ce8f2e61a7aa40aed3` | `town-fast-route` | Failed | detour queue sign |
| 4 | H | `2264a34e54d34fd195c1cea34da9618c` | `town-fast-setup` | Failed | approach, retired streaming job |
| 5 | H | `f73419a663c34ae989704650803751d2` | `town-fast-writer` | Failed | normalized pixel identity |
| 6 | H | `e5bb6b263eda41bb85f123bc9f7849d0` | `town-fast-writer` | Failed | completed trip and save, label sizing and observer leak |
| 7 | H | `2492a993f3824977b43e116293ea8511` | `town-fast-writer` | Passed 68 | first corrected writer |
| 8 | H | `abb19be14525449c8ee817a1345eec69` | `town-fast-reader` | Failed | asked wallet too early, writer 6 |
| 9 | H | `3564e9c415224e3dbe7929c2c8f5c0f8` | `town-fast-writer` | Passed 69 | writer with street backup and exact pose |
| 10 | H | `1a934a8fed1d4bf9b3f24b767a8b6840` | `town-fast-reader` | Passed 101 | reader from 9 |
| 11 | H | `4fc5c378829e4c38bbb026a8bb8b649e` | `town-fast-interrupt` | Passed 63 | interruption with suspended pending advance |
| 12 | R | `69fc2624b04f4c7586cd16fc33605f3d` | `town-fast-writer` | Passed 81 | rendered writer, tick rendering fixed later |
| 13 | R | `de05fad6645b4e199490d20ec02ce24a` | `town-fast-quote` | Failed | test missing poison model |
| 14 | R | `df8a6e83f8a445bbb834fc2b5f4f0f0a` | `town-fast-quote` | Passed 71 | warning, refusal, preview, funds, stale and revoked choices |
| 15 | R | `d4e3c26412fe4abb9edebb95149b377e` | `town-fast-payment` | Passed 74 | lost acknowledgment before ECON confirmation |
| 16 | H | `93a60ed2b34a44a1bc0dc8c31980b1ef` | `town-fast-mod` | Failed | parser untyped quit expression |
| 17 | H | `faaedc1e4b2e4febb2a33570d04a5e66` | `town-fast-mod` | Failed | obsolete setup revision |
| 18 | H | `44f83c14a7c94d4cb8061da4bd797c68` | `town-fast-mod` | Passed 83 | installed + loose paid, dawn snow, selective refill |
| 19 | H | `f2634968f3bc4e4faa0182854913138f` | `town-fast-invalid` | Passed 17 | three invalid overrides omitted in isolation |
| 20 | H | `bd6a994978b9400a82609bbfde9af8ab` | `town-fast-retry` | Passed 69 | readiness fault and retry |
| 21 | H | `39668c5c4c74433ebac6f67b37b291f9` | `town-fast-route` | Passed 45 | route table, price boundaries, exposure, controlled checks |
| 22 | H | `3447c47789264d73bc8a91a448ea413b` | `town-fast-mod-read` | Passed 71 | mod reader from 18, overnight camp to custom marker |
| 23 | H | `708a8e278d524845a099daefa156677a` | `town-fast-retry` | Failed | host fixture float cells |
| 24 | H | `c5127962d32c4129be7694ba84eebcb6` | `town-fast-retry` | Passed 74 | controlled timed damage and retry, PH preflight |
| 25 | R | `6b23c53973aa479aac6ef4220f7ff065` | `town-fast-reader` | Passed 123 | rendered reader from 12, named door, controlled deficits |
| 26 | H | `5cd81069d0084e34a0707b4f2fc390e4` | `town-fast-arch` | Passed 61 | Paid PH arch · 104 min |
| 27 | R | `7d90cebe4be443ceafc081b8ae068bae` | `town-fast-mod` | Passed 102 | Roads, warning, snow, overnight |
| 28 | H | `ed4c8485970d49469ff35cc4f6f4c641` | `town-fast-route` | Passed 47 | Bounded route and lodging counts |
| 29 | H | `857362c0d2f747a0876661d41b4bd273` | `town-fast-payment` | Passed 75 | Lost reply after ECON acknowledgment |
| 30 | H | `04f6866030584a47a7b7433bca16307c` | `town-fast-interrupt` | Passed 70 | 30-minute interruption with deficits |
| 31 | H | `d28f5e013721491686fd49da5d1ff16a` | `town-fast-invalid` | Passed 19 | Invalid overrides and locked publication |
| 32 | R | `9c4560e3e230408a80732ce0653807fa` | `town-fast-mod-read` | Passed 81 | Roads return from 27 |
| 33 | H | `dba1ce0e98824db481e72514020e5f1f` | `origin-stock` | Passed 62 | Matched post-change exterior |
| 34 | H | `aa600e9d246a4bb1a6086fc7f5c01210` | `town-fast-quote` | Passed 68 | Measured first quote and toggles |
| 35 | H | `3e1acd852c3f4977806f46dcf5ae89df` | `town-fast-live` | Failed | live MOVE batch blocked preview |
| 36 | H | `f31ea2fd290a41f2abd7cf502cad9ac4` | `town-fast-live` | Passed 72 | Live clock, batch and retirement |
| 37 | H | `54e9fa5bbe164d4c9201c459967137b5` | `town-fast-route` | Passed 49 | Route, bounds and both rounding policies |
| 38 | H | `6aedfe1d2db041ec9bb5837432edf4c0` | `town-fast-retry` | Passed 81 | Controlled dawn damage and covered retry |
| 39 | R | `0339f63b8f3f4a1582f2632771975abe` | `town-fast-writer` | Passed 93 | Final stock outbound and save |
| 40 | R | `8677e0b6fc8c4bc7b790632050fdcfeb` | `town-fast-reader` | Passed 130 | Cold market and return from 39 |
| 41 | H | `5ef9432230e3414b97a0692e1c882571` | `town-map-inputs` | Passed 41 | Map inputs |
| 42 | R | `fd00ec36fca94966bd6f7ad3da41e776` | `town-map` | Passed 192 | World Map, name and preview controls |
| 43 | R | `c6d50d8a608b4047be1241c370d408db` | `town-fast-retry` | Passed 88 | First exposed frame and retry |
| 44 | R | `1a397e69d3984d3a8759a9e68b3a2065` | `town-fast-mod` | Passed 106 | Roads, warning, capture and snow |
| 45 | R | `80e8c971860b4cd9a0f4c07134b394b0` | `town-fast-mod-read` | Passed 85 | Roads cold return and first frame from 44 |

The three additional exact roots under `main_project/tests/.runs/` are

- `launch-audit-headless-51595fc312a941deb301cdc3fe2d4a1e` failed
  the generator identity check. Counts already agreed. Recomputed the
  aggregate from normalized generator digests. Only geography_inputs.gd
  changed among the generator sources in this assignment. The previous
  pin also differed from a reconstructed HEAD digest. Do not attribute
  that entire difference to the point query.
- `launch-audit-headless-1830fb66c04e4c2e975eae632e2cb9cb` passed 11
  checks with the current generator digest
  `8dbe060464ea7c2dc0d948e28bb6bb6783aebd7ef80156d3686a436842029e2f`.
  The Gothway addition changes one resource in place. No inventory delta
  at 75 domains, 97 resources and 41,001 records. Geography and layout
  blob sizes and content pins, and reviewed inventory expectations, are
  unchanged.
- `ph-gold-headless-181fe770ed2f4f4289fde8deda8c78c3` passed 47
  controlled `tender-recovery` checks.

`main_project/tests/.checks/imp059-225539` contains the isolated script
check log, local cleanup script, exact plan and retention manifest.
Collected worker exits, checked containment, reparse points and activity
for these roots only. The two launcher-compacted results retain their
verified `disposable-inputs.zip` and receipts. For the other roots
archived unique runtime inputs with relative paths, checked each member
against its source length and SHA-256, removed the inactive storage
copies and shader caches and kept the reports and captures in place.
The 49 current-task roots retain 591 files / 26,642,906 logical bytes
including that four-file manifest directory. Zero copied builds. Global
storage and older runs were outside this cleanup.

For a later compatible reader, verify the writer's `runtime-inputs.zip`
against `zipSHA256` in that manifest. Expand it into a new isolated
directory under `main_project/tests/.checks/` and copy the writer's
`crossing.json` beside the expanded `user` directory. Point
`-ReadRun` at the new directory. Keep the original evidence unchanged.
