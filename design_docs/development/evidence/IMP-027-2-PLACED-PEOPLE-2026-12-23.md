# IMP-027 Increment 2 · Placed people and services

**2026-12-23 EST · Implementation and focused checks.**
[Assignment](../handoffs/IMP-027-INCREMENT-2-PROMPT.md) ·
[Task](../tasks/IMP-027.md#approved-population-increments) ·
[M3](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#placed-people-and-services) ·
[Working package](../../../main_project/content/geography/MAPS.md#placed-people-package)

## User acceptance

On 2026-12-24 the user confirmed IMP-027 Increment 2 complete at
`cc214a2b`. This accepts the placed people and service bindings below.
No new checks ran with acceptance. [Increment 3](../handoffs/IMP-027-INCREMENT-3-PROMPT.md),
parent acceptance and the [remaining gates](#remaining-gates) stay open.

## Try the shops

1. Start outdoors with a current character, on a normal trading day outside
   Sun's Rest. From just north of Gothway Garden walk south into town.
   The short fixture approach starts at layout x 48.5, z 606, facing
   south. Continue south to the cross street at z 848, turn east for
   about 14 metres, then south about 9 metres. Face west toward the door.
   These coordinates describe the test route. No menu shortcut is needed.
2. With weapons sheathed press **3** and click to inspect **First Class
   Supply Store**. During 06:00–22:59 use **2** and click to enter. Read
   and dismiss the shop greeting. Aim at the clerk and use **3** and
   left click for “You see Uthywyr Ashford.” Use **2** or **4** and click
   for the current interaction. Pending services explain their unavailability.
   **1** cannot steal from the clerk. Save inside, restart, load, inspect
   again and leave by the same door. Check the name on a return visit.
3. On a separate visit before closing use Loiter across 23:00. Check the
   service while the clerk is still visible. The stock person can stay
   after closing. The departure on turning away in the timed test uses an
   explicit presence schedule in a package.
4. With Burgley known and five gold on hand, start near 13:30. Press **M**,
   **F**, find Burgley and take Cautious, Foot/Horse, Inns, Begin. Save in
   Burgley. Load in a fresh process and use **V**. Inspect Lady Perane's
   Market and enter. Walk forward and left, open the partition door, and
   step left to look past the leaf. Try Info and then Grab from there.
   Walk through, turn right and face the merchant. Inspect Edwyctor
   Woodhouse and try both interactions. Retrace the route to leave.
   Return on Reckless, Camp Out. For daylight at both ends, start early
   and use Reckless, Camp Out both ways. Revisit the Gothway shop.

## Implementation and lifetime

* Based on `a91d8be2` after the accepted pedestrian increment. The accepted
  location, map and travel work at `a061f857`, `c24e4b0c` and `49068eb5`
  supplies the physical route. Existing user planning edits are retained.
  New Game and native Load Game use the same session, placement and reveal
  code. The checks start near the operation. No creation or long PH
  replay and no game-menu harness.
* DATA preserves the room's required texture or typed media, record and
  faction guards. `world.arrivals` indexes explicit overrides at publication
  and reads only the selected room. The site, layout, occurrence,
  building, interior and local key identify a slot. A branch-local NPC
  allocator assigns an independent actor. A generated visit key, entry
  plane, name, faction, seed and position never serve as the actor ID.
  LOC rechecks the current ticket, session, binding identity and activation
  and layout versions. WORLD retains the matching exit.
* `room_population.gd` stages a single billboard and capsule per configured
  slot under the real room root. Unpublished or absent bodies have no
  collision layer or visible sprite. MOVE checks support, other solids,
  people, reservation markers, entrance/exit paths and conservative swept
  leaf volumes after mechanisms are prepared. Selection follows declared
  order. An eligible required failure names the room, slot and cause.
  The crossing owner can still discard the draft and restore the source.
  No global service-ready switch. Optional absence, a muted person,
  displacement, hidden presentation and an unloaded room remain separate.
* The committed regional clock drives availability, including discontinuous
  skips. Endpoint hours and holidays come from the door policy. An hourly
  boundary or owner change reconciles the affected live rows. Only pending
  transitions check the camera, occlusion, hold, pose and current binding,
  at most once per 0.15 seconds of gameplay. A visible person can remain
  present while the service is already closed. A later reopening cannot
  clear an independent exclusion.
* The nearest solid hit resolves through the live LOC body index before
  fallback. Current interaction mode, view, gates, range, assignment,
  provider, service owner, access and revisions qualify the handoff.
  Confirmation consumes the one open choice before an effect callback.
  Observer input is detached. Only the registered participant may change
  claims. A quest reservation is scoped to an actor and action. Service
  eligibility comes from ECON. Pending owners cannot grant goods,
  membership, dialogue outcomes, shelf access or quest progress.
* See [actor and service release rules](../SAVE_NATIVE_OWNER_CONTRACT.md#placed-people)
  and [name inputs](../RANDOMNESS_CONTRACT.md#imp-027-placed-names).
  The required new native record is a format boundary. Old saves without
  it and incompatible placements require explicit migration or refusal.
  Compatible edits preserve the assigned name and re-read presentation.
  No old menu, hold, callback, transaction history or scene object is saved.

## Reference and presentation

Read-only DFU 1.1.1 under `reference_material/daggerfall-unity-1.1.1-cve-2025`
(MIT) supplied the reference behavior. Classic RMB, MAPS, textures, fonts
and character bank inputs remain user-supplied. This change ships policy,
localization, adapters and project-authored fixtures. No classic artwork or
reference data was copied into the package. The existing published
FACTION.TXT mapping supplies metadata for 510, The Merchants, separate
from public names. PROJECT-DATA-D01 permits the documented combination.

* Traced `Internal/DaggerfallInterior.cs` AddPeople and UpdateNpcPresence,
  `Game/StaticNPC.cs` SetLayoutData, GetDisplayName and quest association,
  `Game/Utility/NameHelper.cs`, `Game/PlayerActivate.cs` ActivateStaticNPC,
  PresentNPCInfo and StaticNPCClick, TalkManager, Services, Temple,
  merchant and guild service popup windows and the master localization
  Internal_Strings.csv. Reuse the imported foot, nearest-filtered standing
  sprite, 0.025 m per classic unit and half the image height above the
  foot. Keep the approved 0.30 m radius, 1.80 m upright collision capsule.
* Gothway uses GENRAM00.RMB occurrence 3, building 14, general-store,
  record 00661, image 184/17, foot (0, 0, 1.4). Its store sign remains
  separate. Burgley's generated building 10 has three people. Only
  record 00602, image 182/0, faction 510, is the store provider.
  The 3,072-unit static Info ray reaches 76.8 m. Grab and Talk require
  256 units or 6.4 m. The 7.75 m clear ray reached the name and refused
  activation. Approaching to 3.91 m enabled the handoff.
* DFU's `youSee` uses a top popup with the name only. The normal HUD
  supplies the routine line and its timed dismissal. `youAreTooFarAway`
  and short unavailable explanations use the 1.5 s announcement.
  No new sound, modal focus, prompt enhancement or dismissal key.
  The actual shop greeting retains its own Enter gate and fade.
  The pending service message replaces a future popup. Per-person
  deferral and scoped confirmation avoid group reactivation and global
  last-click state. Holy order and spymaster exceptions use faction
  context. Guild authority, after-hours access and house restrictions
  remain explicit owner inputs. There is no inferred player membership.

## Cost and scale

Use [the local selectors](../PERFORMANCE_ENGINEERING.md#local-profiling)
with Windows Godot 4.7.2 `ed1daf0bf`, normal imports, the installed
external classic edition, full DATA and adapter composition, DATA opening,
32 zero seed bytes, 60 Hz and a 60 FPS cap in disposable storage. Measurements
were isolated from other game jobs. Each timing is one observation.
Compare completed reports offline. The launcher has no baseline option.

### Matched street course

The read-only Increment 1 run 43 is
`ph-crossing-headless-eac83982dbdd45cab920cba843302bf8`. Both it and run
4 below passed 88 checks. Cells are median, p95 (nearest rank), worst
synchronous microseconds. For even sample counts the median here uses
the lower middle value. Preparation was 14.390 and 14.379 s, game entry
2.682 and 2.632 s respectively.

| Window | Before | With placed staff |
| --- | --- | --- |
| Quiet × 34 | 3169 / 12318 / 13267 | 3207 / 5196 / 5229 |
| Crossing × 57 | 3901 / 12211 / 15897 | 4165 / 14536 / 17516 |
| First idle × 34 | 4132 / 8569 / 11931 | 4122 / 6739 / 7038 |
| Walk × 43 | 3918 / 4943 / 14392 | 4211 / 6582 / 8353 |
| Door ticks × 150 | 125 / 5744 / 11027 | 123 / 3387 / 11983 |
| Returned idle × 34 | 4533 / 14937 / 15142 | 4098 / 6026 / 7090 |

Door wall time includes suspension, 2.870 vs 2.867 s. Both returned
to 24 people and 17 bodies. The higher crossing tail and walking p95
occur outside the live room. No indoor rows, actor scans or pending
visibility work run on those streets. The peak on the exit frame fell
from 205.6 to 115.1 ms on this course. The shorter door-only run below
has a larger exit spike. These samples show variability and give no
basis for a general frame-time claim.

### Final street sample

Run 40 repeated the same 88 assertions with the final guards and pin.
Preparation and game entry were 14.640 and 2.707 s. The windows above,
in the same order and units, gave 2714 / 6215 / 11556,
4397 / 15631 / 27222, 4029 / 6621 / 7033, 4760 / 13042 / 16040,
121 / 3473 / 10301 and 5721 / 8409 / 8848. Door wall time was 2.849 s.
Entry and exit first-playable were 1.033 and 1.578 s.

Investigated the larger crossing peak and the increased walking and
returned-idle medians against the existing owner probe. In run 43 of
Increment 1 and run 40 here the steps/pairs/sight counts were identical
in every window. Crossing was 3/4/42, walking 14/20/0 and returned idle
0/0/0. Median outdoor-owner times were respectively 2546 → 2596,
456 → 567 and 424 → 490 µs. The crossing owner peak increased from
12.295 to 18.192 ms. Walking's owner peak was 1.715 ms in a window with
a 16.040 ms whole-tick peak. The occupancy code has no live room during
these windows, and its startup-shell step is gated on pending work.
There is no sign of extra actor queries, retained occupants or added
outdoor work per person. Timing variability outside the owner is still
unexplained. This comparison cannot rule out a wider frame-time issue.

### Occupied shop and extra provider

| Observation | Original static prop (1) | One assigned person (3) | Two assigned people (21) |
| --- | --- | --- | --- |
| Publication / game entry, s | 14.762 / 2.703 | 14.541 / 2.908 | 16.381 / 2.809 |
| Enter prepare / qualified / playable, ms from acceptance | 177 / 354 / 1035 | 177 / 353 / 1031 | 177 / 345 / 1017 |
| Indoor idle × 32, µs | 4776 / 7062 / 7179 | 3052 / 3610 / 3672 | 2645 / 4654 / 14535 |
| Target × 64, µs | 171 / 185 / 342 | 192 / 203 / 277 | 192 / 226 / 295 |
| First exit prepare / qualified / worst frame, ms | 14 / 775 / 111 | 14 / 762 / 202 | 14 / 833 / 119 |
| Bodies inside → immediately outside | 2 → 6 | 2 → 6 | 3 → 6 |

Run 1 measured a blocked hit. Runs 3 and 21 resolved the actual provider
64 times each with zero idle sight probes. The median increase of 21 µs
buys a checked actor and LOC binding. The two-person package includes
real package intake, override validation and additional media. Its
publication and idle peak are higher. The entry phase and point lookup
do not scale with the atlas. Per-room planning uses indexed policy and
source records, narrow faction mapping and a local bank read. Mutual
placement clearance still compares peers within the active room and
checks each eligible alternative against real geometry. Direct body and
actor lookups avoid scanning the roster. Committed boundaries and owner
changes avoid per-frame roster polling. Five sight probes during the
visible/held/away sequence in run 20 contrast with zero settled. SAVE
link checks group durable facts by visited room. Long-lived branch growth,
crowded interiors beyond this example, cold media and exit hitches remain
unquantified risks. These are staged comparisons, before final guard and
validation refinements. They do not time a full atlas or certify a budget.

### Final guard comparison

Runs 38 and 39 repeat the measured one- and two-provider paths after
the MOVE landing check, guard validation, room-local bank reuse and cache
pin reconciliation. Same launcher and sample sizes as above.

| Observation | Stock clerk (38) | Package (39) |
| --- | --- | --- |
| Preparation / game entry, s | 14.680 / 2.725 | 17.070 / 2.685 |
| Enter prepare / qualified / first playable, ms | 178 / 361 / 1068 | 177 / 355 / 1035 |
| Idle median / p95 / peak, µs | 3092 / 11264 / 11697 | 3221 / 8935 / 14223 |
| Target median / p95 / peak, µs | 198 / 209 / 301 | 200 / 211 / 352 |
| Exit prepare / qualified / playable phase, ms | 14 / 793 / 1545 | 14 / 783 / 1513 |
| Exit worst frame, ms | 109 | 108 |
| Bodies inside → immediately outside | 2 → 6 | 3 → 6 |

The comparable exit playable phase in 1 was 1522 ms. The door-only
selector ends before an independent first-playable tick on exit.
The first exit in 39 sampled that tick at 1586 ms. Both final indoor
samples had zero pending jobs, zero visibility probes and 64 verified
target reads. The scattered high idle frames occurred despite the
pending set being empty and the step function skipped. The probe found
no recurring room work proportional to residents while idle. It does
not establish the cause of every slow frame. In this pair the package
added 2.390 s of whole-process preparation, including separate package
validation, versus 1.840 s between 3 and 21. This is an observed startup
cost and small-sample risk. No private full-catalog copy or eager atlas
walk was added. No wall-time threshold is inferred.

## Publication and mod review

The [package](../../../main_project/tests/fixtures/InnStaff/staff.json) and
[loose art patch](../../../main_project/tests/fixtures/inn_staff_loose.json)
were installed only under the run's disposable storage. No script
permission changed. Entry, targeting, sight, hours, walking, travel,
loading and media go through production owners. The downstream test
participant owns a lot reference and per-actor counts for this check.
Its test observations in `crossing.json` are outside the native game
save. It supplies no actor position, ray result, clock, credential,
item, money, quest or dialogue outcome.

* Reviewed `placed` merge paths, publication, detached point reads, content
  lock, winning fields, live consumer and reload. An invalid bank followed
  by a valid unrelated loose art change still identifies
  `z-missing.json` and the clerk's bank. `z-clash.json` identifies the
  duplicate record claim. Failed drafts cannot replace the previous
  publication. Repair uses a fresh ticket. An active registry refuses
  restaging. Typed package art uses selected media references and the
  real current-generation export loader. Run 27 supplied an isolated
  22 × 64 synthetic image, checked the actual texture and preserved
  required source guards. Generated room record joins remain lazy.
* Both rendered staff showed Éloi with the loose 184/2 sprite. Two
  different rays reached the store's sell-repair and training assignments.
  Both kept their IDs on re-entry. A single owner-backed lot continued
  for the authorized deputy. Staff histories remained separate. A visitor
  could take the place without becoming an authorized provider.
  Unauthorized and competing substitutions failed atomically.
  Switching away and back invalidated the old choice. An open choice
  refused native capture. An observation could change only its copy.
  The same-faction peer and the unreserved action kept their own routes.
* The cold reader of run 30 restored the deputy, displaced original,
  reservation and service, refused the old callback, reinstated the
  original and released the claim. Moving the source-relative pose back
  to its anchor kept the original's ID and Éloi. First assignment of
  inn record 00491 after the bank edit gave Léa d’Or. The personal
  service required neither a faction nor a synthetic shop. The real
  inn target at 2.03 m moved from offset [−7.8, 0, −2] to
  [−8.15, 0, −2]. Both confirmations resolved the same actor-owned lot.
* Repair findings included prioritizing existing room records before
  added people in a tier and synchronizing moved static bodies. At the
  synchronous visit check Jolt still reported the player at an earlier
  transform near the origin. MOVE now compares the two actual upright
  capsules at the committed landing and excludes that one RID from the
  simultaneous world probe. All other obstacle checks remain. Explicit
  changes revoke choices and saved moves and block identities are
  revalidated. Missing placed controls cannot silently disable the
  interaction profile.
* The isolated asymmetric-door fixture checks actual pairing, independent
  entry hits and return-only constraints. The assignment test uses two
  entrances into the same room then a second occurrence of that template.
  It tests controlled duplicate layout inputs, distinct from the live
  shop and inn visits. Fixed names, renaming, invalid parts, missing
  active slots, duplicate origins, orphaned reservations, membership,
  permission, ownership, guild exceptions and explicit absent surnames
  have small owner checks.

### DATA inventory

`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
first rejected the expected inventory. Nine new `text.catalogs` HUD rows
took that resource from 4 to 13 and total records from 41,001 to 41,010.
Nested room rules and interaction fields add no rows. The first audit also
exposed a stale shipped cache generator pin. Of the ten generator inputs
only `classic_access.gd` changed from the accepted travel revision to HEAD,
for civilian image reads and caches. The normalized geography/layout
inputs and packet encoding were unaffected. Reconciled the generator
digest from `8dbe0604…` to `50ef5ea8…` with byte, payload and source
pins unchanged. The second audit passed all 11 checks with 75 domains,
97 resources and 41,010 records. No new shipped counts followed.

## Player checks and limits

The real controls were used after disposable, near-boundary setup.
Each PASS comes from the launcher, including its engine-log check.
Normal-import Windows headless and D3D12 Forward+ on Intel UHD 630
were separate processes. Engine executable SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
See each root's `source-identity.json`, stage fixture, process record,
engine logs, `result.json`, and for readers the inherited input and
save. The headless environment can log the launcher's known Windows
root-certificate-store diagnostic. No network service is needed.

* 5 and 36 show 184/17 at the original shop foot. Reviewed the stock
  door, greeting, person and unavailable frames and the name before
  and after travel. 35 shows the stock distant merchant through the
  open partition, close-up name and unavailable reason. In the
  1152 × 648 captures the centered gold name starts near y 11 and
  the announcement near y 474 (DFU PopupText y 4 and announcement y 146 at 648/200).
  DFU's PopupText has a 1 s delay and 1 s scroll. Checked the HUD
  profile, name-only results, natural release, 1.5 s announcement
  deadlines, no opened window, interaction focus, mode changes,
  occlusion by a nearer solid and silent Steal. No additional
  activation cue was added. The package's accented Éloi uses the
  existing Unicode fallback. Comparison used the pinned HUD sources,
  strings and sprite measurements. No same-state running DFU frame
  or independent audio waveform comparison was available. Pixel or
  sample equivalence is unverified.
* 6 → 28 → 29 preserved the reserved outdoor vacancy through refusal,
  committed entry, native indoor save, separate load, matching exit
  and re-entry with the original clerk. An earlier activation token
  could not qualify. Current room doors, map and lighting continued
  through the existing owners. Earlier 7 and 9 → 10 predate the
  stronger source guard. The outdoor writer contained no indoor
  assignments, so its compatible generation remained usable.
* In 37 a controlled activity request brought real TIME to just before
  23:00 and crossed the boundary with a held interaction. The clock
  closed service immediately. The visible clerk explained closure,
  ordinary dialogue remained eligible, the old offer failed and an
  independent peer stayed present. Turning away while held left the
  clerk in place. Release allowed removal. A 32-hour skip ended in
  open hours with the quest exclusion intact. Removing it restored
  the person once. Real REST loiter committed another hour. Also
  checked mute, withdrawn pending change, deferred appearance in
  view, physical occlusion and the live target afterwards. Rejected
  altered source, service, offset, WORLD room and slot map against
  actual fenced captures without changing the current target.
* 34 → 35 used the paid trip and its actual outdoor generation.
  208 minutes, 150 → 145 gold, daylight `south-approach`. Cold load,
  local map, walk, Lady Perane's Market, door 00610, staff and
  matching exit. The 121-minute return retained 145 gold and produced
  zero new walkers after dark. In 36 the two 121-minute Reckless
  Camp Out trips left all 150 gold. The return to `east-street`
  restored the limit of 24 and visible walkers. Walked back from
  x 152 via z 848 to x 62.6, z 856.625. First Class Supply Store
  retained `placed-1`, Uthywyr Ashford and the same service and owner,
  with a fresh activation. These are normal map journeys and physical
  visits. Prior Increment 1 runs 45, 46, 48 and 49 describe only the
  earlier routes.

## Failure isolation and reuse

The market's partition blocked initial targeting in 11 and 13. The
diagnostic grid was removed. Run 15 targeted door 00609 on the other
side of the room. Walking to the partition and opening 00610 fixed
the fixture. 17 verified the close route and 19 added the clear
distant ray beside the open leaf. 35 then verified both in the real
cold journey. Runs 14, 16 and 18 isolated primary priority and the
player's stale physical transform. 20 passed with temporary pose
diagnostics and an optional but present assistant. 37 repeated with
the required peer and no survey. 22 was beyond reach, 23 walked
into a partition. 24 used explicit valid inn poses and 33 repeated
them after load. 31 stopped on a missing fixture placement log despite
a successful partial JSON result, and 32 tried a jump outside the current origin
limit. Initializing the log and reestablishing the standalone approach
fixed the reader. Neither failure counted. No authority or collision
check was relaxed.

Several development runs noted test edits during execution. Added
selectors, another stage's fixture, or later independent owner tests
do not invalidate the observations listed here. The room and market
consumer checks after placement changes are 27–30 and 33–37. The
new block guard prompted fresh indoor writers. The last compatible
writer for each reader is specified below. Evidence predating a fix
is used only for the stated earlier observation.

## Exact run roots and retention

Run from the repository root with
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode <mode> -Focus <selector>`.
H means headless and R means rendered. For a reader append
`-ReadRun main_project/tests/.checks/<source root>`. Each listed root is
relative to `main_project/tests/.checks/`. Failed counts indicate the
number of recorded checks, with no passing credit for that run.
The stock audit pair instead lives under `main_project/tests/.runs/`.

| Run | Mode | Selector | Read run | Result | Exact root |
| --- | --- | --- | --- | --- | --- |
| 1 | H | `town-door` | – | PASS 91 | `ph-crossing-headless-7118100bc84744babab58ea44b9c6a29` |
| 2 | H | `town-placed-inputs` | – | PASS 8 | `ph-crossing-headless-77485f2dc7324401a4fbde84df0d6ace` |
| 3 | H | `town-door` | – | PASS 93 | `ph-crossing-headless-a117279f3cc0401fa4811869e503060a` |
| 4 | H | `town-crowd-cost` | – | PASS 88 | `ph-crossing-headless-6c717b52bb874eb2a3e97f21af8750dc` |
| 5 | R | `town-door` | – | PASS 123 | `ph-crossing-rendered-3b2d82b958ea4759afc0e812d587ceb1` |
| 6 | H | `town-crowd-writer` | – | PASS 65 | `ph-crossing-headless-32d56f6f6de94175a95f7936500c2439` |
| 7 | H | `town-crowd-reader` | 6 | PASS 88 | `ph-crossing-headless-28ece49544ce47cb9648cb11b6c79428` |
| 8 | H | `town-placed-invalid` | – | PASS 16 | `ph-crossing-headless-bd7fc0b536f34805b951d1c4c5ba6fd2` |
| 9 | H | `town-crowd-reader` | 6 | PASS 88 | `ph-crossing-headless-b1aac8c14aa048aa8fa901bbe592dbfe` |
| 10 | H | `town-crowd-inside` | 9 | PASS 128 | `ph-crossing-headless-cf6109b57f3e4e20bbcf0ba1cf164673` |
| 11 | H | `town-market` | – | FAIL 71 | `ph-crossing-headless-159d65ce16d2406ead468ed7022b1fdb` |
| 12 | H | `town-placed-block` | – | PASS 57 | `ph-crossing-headless-815f4ef719304b2aa99d92e2169309a4` |
| 13 | H | `town-market` | – | FAIL 71 | `ph-crossing-headless-4c8f4ce2b2a049cd8a14fa50e60a0ca2` |
| 14 | H | `town-placed-hours` | – | FAIL 43 | `ph-crossing-headless-3b472a77b0f44f5393113d32a48560bc` |
| 15 | H | `town-market` | – | FAIL 77 | `ph-crossing-headless-6f084c2b5cb84cdabbf441f50ae9b4c8` |
| 16 | H | `town-placed-hours` | – | FAIL 43 | `ph-crossing-headless-9137860a9b9140d0b30193bff373c2f5` |
| 17 | H | `town-market` | – | PASS 101 | `ph-crossing-headless-ac209db423604b9a9bb8304224c85589` |
| 18 | H | `town-placed-hours` | – | FAIL 43 | `ph-crossing-headless-376cbf95dba54e80adeb35d486f99e37` |
| 19 | H | `town-market` | – | PASS 108 | `ph-crossing-headless-53adeec093d8481a898df51bd0264843` |
| 20 | H | `town-placed-hours` | – | PASS 75 | `ph-crossing-headless-e8dc3fa3f3a94bf38b4e878339416fc3` |
| 21 | H | `town-placed-mod` | – | PASS 152 | `ph-crossing-headless-069ef91e097f4f2c91ee0f30a64b54f9` |
| 22 | H | `town-placed-inn` | – | FAIL 69 | `ph-crossing-headless-f76246b7ddd24cefb2191280e0589d03` |
| 23 | H | `town-placed-inn` | – | FAIL 70 | `ph-crossing-headless-33f59e93ffe44534966485719cb232a8` |
| 24 | H | `town-placed-inn` | – | PASS 85 | `ph-crossing-headless-2fb35d1bcf62438ead8cfaecdec0e0ce` |
| 25 | H | `town-placed-invalid` | – | PASS 16 | `ph-crossing-headless-a9b9dfa1d2834cbfb28776e0ba55685d` |
| 26 | H | `town-placed-inputs` | – | PASS 35 | `ph-crossing-headless-8c40284359b746ebbc2c1ce900d0f078` |
| 27 | H | `town-placed-block` | – | PASS 58 | `ph-crossing-headless-3932a60e63994e0dbbda2363781a364a` |
| 28 | H | `town-crowd-reader` | 6 | PASS 88 | `ph-crossing-headless-7f841beeec50436cb4308b879356264c` |
| 29 | H | `town-crowd-inside` | 28 | PASS 128 | `ph-crossing-headless-c10fbd37dc484c97a6fbe5bd69e3ca85` |
| 30 | R | `town-placed-mod` | – | PASS 174 | `ph-crossing-rendered-7f59e88b21c7471c887e60200fbb5170` |
| 31 | H | `town-placed-read` | 30 | FAIL 98 | `ph-crossing-headless-8f6218d0125748d58d6d48bd105376b3` |
| 32 | H | `town-placed-read` | 30 | FAIL 106 | `ph-crossing-headless-6035ab7d27be43e89994b2ec4cb15de2` |
| 33 | H | `town-placed-read` | 30 | PASS 159 | `ph-crossing-headless-eb87f0caadfb446094275b223e3c50b1` |
| 34 | R | `town-fast-writer` | – | PASS 98 | `ph-crossing-rendered-4235f06650674d43a2ab1b1211071fff` |
| 35 | R | `town-fast-reader` | 34 | PASS 177 | `ph-crossing-rendered-ccf9a87811d143979e6adfe87455bd3e` |
| 36 | R | `town-fast-day` | – | PASS 218 | `ph-crossing-rendered-01a0cf3e79274cb5ac82d4b65c0b2abe` |
| 37 | R | `town-placed-hours` | – | PASS 94 | `ph-crossing-rendered-fff00540d1de4cbb8ed625e9297594d8` |
| 38 | H | `town-door` | – | PASS 93 | `ph-crossing-headless-1c1a032b3785488dab9077ed702c49e3` |
| 39 | H | `town-placed-mod` | – | PASS 154 | `ph-crossing-headless-378ff5a4a675406495d2b7b03ddf7e8d` |
| 40 | H | `town-crowd-cost` | – | PASS 88 | `ph-crossing-headless-c4bea607c3df4c2eb237e62c28fd90dd` |

* Initial inventory refusal `launch-audit-headless-e71fccd5d1fe4025832c3ecb6d0b866c`.
* Reconciled inventory PASS 11 `launch-audit-headless-b8b1d90cdcbb4a78a336e2fbafb5f797`.
* Syntax and retention evidence `main_project/tests/.checks/imp027-2-parse/`.
  See `owned.json`, `plan.json` and `retention.json`.

The 40 crossing roots, two launch audits and one syntax/retention root
are the complete 43 task-owned roots. Confirmed child exit, no active
engine or decoder, absolute containment and no reparse points before
removing 11,589,004 logical bytes of generated caches. The successful
stock audit already compacted its own disposable inputs. The retained
set after writing the retention record measured 42,145,903 logical
bytes with reports, process records, logs, fixtures, 59 captured frames
and 19 generation ZIPs including inherited inputs. Verified all 40
crossing reports and source records and no retained executable, DLL
or PCK. No earlier evidence, external data, live profile or unrelated
output was removed. Global storage was not measured.

## Remaining gates

Increment 3 retains broader name banks,
furniture and property. IMP-027 and M3 stay open. Real QUEST reservations
and board routing (IMP-029), dialogue (IMP-030), faction decisions
(IMP-032), merchant transactions, stock and custody (IMP-037), later
quest/world restore (IMP-038) and law and pickpocket consequences
(IMP-043) require their live owners and joint evidence. No grant of
tender, inventory, quest progress, membership or property rights took
place in the provider participant.

PH-25, comprehensive verification, broad regression, integration,
atlas, performance, stress and platform sweeps and Windows debug/release
exports remain **deferred, awaiting explicit user instruction and authorization**.
