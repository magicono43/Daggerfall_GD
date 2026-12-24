# IMP-027 Increment 3 · Names and property

**2026-12-24 · Implementation and closing mod review.** The focused checks
used `cc214a2b` plus the working changes. [Task](../tasks/IMP-027.md) ·
[assignment](../handoffs/IMP-027-INCREMENT-3-PROMPT.md) ·
[author example](../../../main_project/content/geography/MAPS.md#furniture-and-name-banks).

## User acceptance

On 2026-12-24 the user confirmed Increment 3 and [IMP-027](../tasks/IMP-027.md)
complete at `7a6a51b2`. This closes all three population increments following
[outdoor civilians](IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance)
and [placed people and services](IMP-027-2-PLACED-PEOPLE-2026-12-23.md#user-acceptance).
Each check retains its original scope and build. No new verification ran
with acceptance. M3 and the [later integrations](#retention-and-remaining-gates) stay open.

## Try the shop

1. From a current outdoor character, approach First Class Supply Store in
   Gothway Garden between 06:00 and 22:59 outside Sun's Rest. Inspect the
   sign with **3** and click. Use **2** and click the east entrance.
   Dismiss the greeting. Inspect the clerk for “You see Uthywyr Ashford.”
   Grab or Talk reaches the merchant's service.
2. Two low matching cupboards are beside the entry at the west wall.
   Look down at the top of the nearer one, `record-00651`. Info says
   “Private property.” Grab asks whether to look through it. Press **N**
   or Escape to return. Without a legal inspection provider Yes cannot
   expose private contents.
3. Pass around the clerk into the aisle and approach the tall shelves
   on the opposite wall. In room metres the tested feet go from
   (−1.91, 1.60) via (−1.60, −0.65) to (1.25, −0.65) in X,Z.
   Aim halfway up the two shelf faces at about (2.86, 0.98, −2.20)
   and (2.86, 0.98, −0.60). Info identifies shop shelves. Grab reaches
   separate stock sources and reports “This service is unavailable.”
   Live trade is pending. Return through the original entrance.
4. With InnStaff and the loose example installed before starting,
   Talk to the farther low cupboard to read the first scroll on site.
   The neighboring drawer has a storage designation. Only a verified
   property decision enables storage. No player cheat or menu shortcut
   was added.

## Source and behavior

Used the pinned DFU 1.1.1 source under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/` read-only.
The DFU code and name table use the project's existing MIT baseline.
The locally supplied classic BLOCKS, textures, typography, text and
book assets remain subject to their original rights. No asset was copied
from the reference tree. No new library or toolchain.

* `Game/Utility/NameHelper.cs`, `API/MapsFile.cs`, `Utility/MacroHelper.cs`,
  `Game/UserInterfaceWindows/CreateCharNameSelect.cs` and `Game/StaticNPC.cs`
  in `Scripts/` pin the distinction between regional, race and assigned
  names. Both `NameGen.txt` copies in `Resources` and
  `StreamingAssets/Text/Master Localization CSV Files` had SHA-256
  `372497541FE3B7E22FE4BD155E0CD8AD34CE09B7B330EDBAF91C6F997C8ADB81`.
  After handling omitted and trailing delimiters in memory, the eight
  published component tables matched. Keep the existing separate weighted
  creation patterns, Imperial list and approved PCG purposes. No player
  culture lookup on reading or labelling. See [the draw contract](../RANDOMNESS_CONTRACT.md#imp-027-shared-name-inputs).
* Before changing generation, the isolated classic LCG using the upper
  15 bits and modulo selection gave Uth + ywyr / Ash + ford for 232000
  and Edw + yctor / Wood + house for 29583. Real clerks confirmed both.
  Tests also pin Rodastyr Kingfield, Tristyrick Ashsley, Edwyn Masterham,
  Lysanna Hawkston and Trabbatus (13 biography draws), the two town
  signs and Doctor Rochem's Supplies (2, 5 and 8 sign draws).
* `Internal/DaggerfallInterior.cs` model loop, `AddFurnitureAction` and
  `MakeHouseContainer`, `Utility/RMBLayout.cs` and
  `Internal/DaggerfallBookshelf.cs` inform the [replaceable classification](../../../main_project/content/scenarios/ph_crossing.json).
  Process bottom-aligned type 3 models in the occupied interior. Offsets
  35, 37 and 808 take the shelf branch before the household else branch.
  Libraries support reading, guilds and temples require library permission.
  Home eligibility uses explicit designation and proof of ownership.
  Unassigned decoration still blocks the ray. The key never uses the
  DFU position packing. Typed models retain their own guard.
* `Game/PlayerActivate.cs` shelf, loot and private-property handlers plus
  `Internal/DaggerfallLoot.cs` informed the interaction split. The ordinary
  reach is 128 × 0.025 m. Doors, genuine loot, corpse shortcuts and
  linked bookcase mechanisms retain their paths. Selling stays with
  the merchant. Closing time, holiday closures, permission and lock are
  checked by `building_routes.hours` on the current TIME projection.
  A closed or stale purchase cannot turn into a theft request.
* Compared Godot's stock render with source measurements and text ID 37
  on the classic 320 × 200 grid with 1.2 vertical correction. Reviewed
  `private.png`, `record-00652.png`, `cabinet-book.png` and `storage.png`.
  The centered parchment has two yellow lines, classic Yes and No buttons
  64 logical pixels apart, and initial focus on No. Y/N and mouse choice
  route to the existing dialog click before submission. Escape cancels.
  The reader resumed at 2/15. The inventory showed one remaining coin
  under Remove. No clipping seen in these states. The project uses
  an exact work (`book-0` by default) instead of DFU's randomized list
  picker. No synthetic inventory object or reading acquisition. Missing
  owners use replaceable project feedback. Source and rendered review
  do not establish pixel parity with a running DFU installation or
  audio waveform/timing parity. No new audio.

## Acceptance mapping and ownership

| Criteria | Delivered boundary and evidence |
| --- | --- |
| DATA-017 1–4 | Validated bank and pattern IDs, literal joins, weighted set indices, role-specific overrides and explicit mappings. Runs 16, 33, 34 and 39 cover publication, extended region lookup, missing bank, absent surname, invalid part, apostrophes, doubled spaces, entropy failure, manual entry and the 31-grapheme boundary. |
| DATA-017 5–9 | Same isolated previews, owner draws and unchanged session randomness in 33–34. Signs and Info reuse prepared names in 21, 30–32. Runs 24 → 31 retain two distinct Élois, read the edited bank for the new Léa d’Or and keep the service separate. A new locale uses existing DATA-016 tokens. Locale changes and all font fallback combinations were not independently rendered. |
| LOC-008 1 | Runs 28–32 exercise authored Gothway GENRAM00, placement 3, building 14 and generated Burgley GENRAS01, placement 0, building 10. Real physical contacts, shelf precedence, reading and private/owned semantics. Run 22 disables a required shape and obstructs the clerk separately. Both failures preserve the source before one successful retry. |
| LOC-008 2 | Runs 24 → 31 and 36 cover a reskin and removal refusal. Runs 33 and 35 check shared-door addressing, disjoint occurrence keys, off-site custody and re-entry. Alias and copy cases use controlled pairing and the real key resolver. The ordinary walk uses one physical doorway. |
| LOC-008 3 | Run 29 checks controlled library eligibility, withdrawal of membership, the closing boundary, visible clerk and purchase while absent. Runs 24, 31, 35 check acquisition, retained deposit, inspection without taking, ownership revision and loss refusal. Run 33 checks intrinsic protection before household provenance. No real property sale, stock creation or quest settlement. |
| LOC-008 4 | Runs 11 → 17 → 20, 24 → 31, 24 → 36 and 24 → 38 → 40 use separate processes, original item identity and current empty state. No replay of an interaction. Runs 28, 29, 31, 32 check movement, blocking solid, stale Yes, duplicate callbacks, release and re-aim. |

The existing New Game and Load Game compositions enroll the same WORLD,
LOC, MOVE and ITEM owners with test hooks off. Tests use the crossing
harness for short starts, observations and named decisions. They do not
add a runtime selector. Stock has no property participant. A missing
participant cannot approve a deed, inspection, membership or purchase.
The controlled participant binds only through the current session provider.
It supplies decisions to WORLD while MOVE still checks the actual eye,
surface, ticket, session, revisions and actor. Shelf offers have one
consumer and expire on consumption, cancellation, replacement, boundary
change or teardown. An old offer must pass the current hour and authority
check before use. No transfer occurs from browsing. Private inspection
never supplies the LAW decision for taking.

ITEM supplies the addressed current records for disposition. Only
designated storage joins the property change. A deposit requires retention,
household stock requires an explicit conveyance and protected records
require preservation. WORLD rechecks the complete plan and revisions before the
deed owner commits. No in-place plan can move, delete, unprotect or sell
a nonempty collection. Generated/protected distinctions use controlled
record inputs. Only the player deposit uses an actual populated inventory
in this slice. Dynamic relocation, live protected claims and household
generation remain joint checks. See [SAVE lifetimes](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture).

## Closing mod support review and repairs

Traced shipped contribution → enabled manifest → loose patch → private
candidate → menu lock → scoped room lookup → actual controls → native
reload. The disposable [InnStaff package](../../../main_project/tests/fixtures/InnStaff/staff.json)
uses `data.dungeon-crossing-v1`. Its single-part pattern is specific to
a placed assignment. The [loose patch](../../../main_project/tests/fixtures/inn_staff_loose.json)
wins for clerk/assistant art and reading membership, leaving the work,
bank and service intact. The reader adds a tint on the same stable
drawer and changes the family alternatives. No new executable pattern,
file access, script permission or hot reload. The original street
profile and ordered patch interfaces remain available.

* JSON numeric membership missed classic offsets and building types.
  Normalize once in the compiled profile and compare integer building
  types. A role edit now removes fields belonging to the old role.
  Model guards and unrelated fields survive the patch.
* Fixed the guild-only restriction to include temples, and stale inspection,
  offer and transfer validation through the original physical binding.
  Missing collision now identifies the exact room and record even if
  registration fails before the final assignment check.
* A retained name was vulnerable to a later display override. Read the
  override for Info separately. Validate blank parts, stable pattern IDs,
  supplied creation references and the maximum placed result at publication.
  Stock and custom name data stay replaceable under their existing owners.
* Native capture initially encountered a StringName key and assumptions
  that every no-grant WORLD collection was a pile or treasure. Use plain
  keys and verify one exact WORLD-to-ITEM link, requester, container and
  source even when dormant. A removed drawer now reports
  `invalid_fixture_custody` before simulation. Restoring the compatible
  definitions allows the same generation to load.
* Reject a broken component, unknown bank, ambiguous actor, conflicting
  fixture and missing work on their contributors. Omit only responsible
  files, rebuild privately, reject obsolete tickets and publish the
  repaired case with the later unrelated loose change still in force.
  The pre-menu rejection starts without a public ticket. The live lock
  check separately verifies that a replacement attempt leaves the
  existing ticket and its data intact.

## Cost and scaling

Compared completed crossing reports offline on the same Windows machine,
official Godot 4.7.2 `ed1daf0bf`, normal imports, full adapters, external
classic inputs, DATA opening, zeroed 32-byte seed, 60 Hz and 60 FPS cap,
default probes and isolated storage. No concurrent engine workload.
[Increment 2 run 38](IMP-027-2-PLACED-PEOPLE-2026-12-23.md#final-guard-comparison)
was read-only. It matched the accepted runtime before edits.
Times below use the same lower median, nearest-rank p95 and maximum.
Preparation includes the full harness preparation, not an isolated DATA
microbenchmark. Occupied idle covers 32 samples, aiming 64 per target.

| Headless observation | Prior 38 | Stock 8 | Stock 28 | InnStaff 35 |
| --- | ---: | ---: | ---: | ---: |
| Preparation ms | 14680 | 14346 | 14652 | 16824 |
| Initial entry ms | 2725 | 2624 | 2714 | 2662 |
| Room prepare / qualify / first playable ms | 178 / 361 / 1068 | 177 / 348 / 1028 | 178 / 355 / 1035 | 177 / 346 / 1021 |
| Worst entry frame ms | 183 | 171 | 177 | 168 |
| Idle µs | 3092 / 11264 / 11697 | 2874 / 4527 / 4534 | 3603 / 9072 / 12885 | 2766 / 7155 / 10235 |
| Clerk aim µs | 198 / 209 / 301 | 193 / 233 / 275 | 201 / 211 / 327 | 195 / 246 / 342 |
| Room / post-exit bodies | 2 / 6 | 2 / 6 | 2 / 6 | 3 / 6 |
| Exit playable / worst frame ms | 1545 / 109 | 1522 / 111 | 1571 / 154 | 1498 / 110 |

Run 28 hit the 41012 and 41005 shelf faces at 2.21 and 1.67 m,
136/142/163 and 137/147/186 µs. A hit at 3.31 m gave the distance
notice. A nearer wall prevented dispatch. The 41035 overlap was a
shelf. The two 41805s at 1.56 and 1.16 m from entry were private.
Run 30 grew from five to fourteen interactive fixtures in a different,
generated room. The partition blocked the initial view. Opened the
actual leaf and walked past it. 00519 and 00520 (both 41046) and 00522
(41012) hit at 3.10, 2.28 and 1.80 m, with 132/140/174, 142/161/243
and 193/203/219 µs respectively. All 192 hits selected their own
sources. First playable took 1132 ms, with 12 room bodies and five
after exit. Both rooms released the live index. This is a real
growth case with different geometry and occupants, not a slope estimate.

LOC collects candidates in the existing room record pass. Targeting
uses the nearest physics shape's scoped record with a dictionary lookup.
The registration scan runs during preparation, crossing and reveal.
Exterior residency's per-step registration guard exits for interiors.
No fixture scan was added to idle processing. Revalidation recasts only
to the original contact for a live request or reader check. DATA selects
the required banks via the existing detached point query, with classic
parts shared during a room assignment. Full-policy copying per draw and
per-aim prop scans were avoided. Dormant validation groups by room and
decodes a block once per validation call. Long-lived saves with many
distinct blocks remain an unmeasured cost. Run 35 saved in 2719 ms and
31 loaded in 2974 ms, different operations.

The added staff body and the extra enabled content coincide with a
longer preparation. Stock idle and exit peaks varied in both directions.
No new indoor idle work or systematic first-entry shift was identified.
Single runs do not isolate disk, scheduling or mod activation costs.
No shipped DATA domain, resource or record count changed. The existing
[reviewed inventory](IMP-027-2-PLACED-PEOPLE-2026-12-23.md#data-inventory)
still applies. New fields are on existing records.

## Verification ledger

Exact current-task roots are under `main_project/tests/.checks/`. Each
table suffix follows `ph-crossing-`. The only other root is
`imp027-3-parse` for isolated script checks. Each crossing root records
`source-identity.json`, the engine hash, `ph-crossing-v1` fixture, process
status, report, logs and applicable inputs. The command is
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-door`
with mode and selector from the table. For a reader add `-ReadRun`
pointing at the numbered writer's full directory. Windows engine SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Rendered runs use D3D12 Forward+ on Intel UHD 630. Headless processes
reported the launcher's known root certificate store warning. Checked
the engine logs separately from assertion counts.

* 1 had a compile error even though the assertions completed. 3–4 and
  6 exposed numeric normalization and the second shop guard. 9–10
  exposed the capture and custody joins. 18 and 23 required a different
  camera direction and an aisle clear of the assistant. 19 exposed a
  generic collision diagnostic. 27 assumed an optional bookmark already
  existed. 37 read a node from a detached projection. None count as
  passing. 26 identified a 3.24 m hit and only established classification
  and targeting. 30 adds the approach, actual dispatch and exit.
* 21 exercises the early Reckless Camp Out Fast Travel return and
  checks the same Gothway clerk and shelf across new live bindings.
  30 checks the generated market independently. The earlier paid
  continuation, weather and unrelated street checks are unchanged and
  are not reported as new runs. 31 and 38 read the identical generation
  rejected with the incompatible package in 36. The doorway exercise
  uses a short controlled setup and real walk. No PH walkthrough.
* Runs that overlapped edits are credited only for unchanged behavior.
  Early input and writer observations are superseded by the named reruns.
  21 predates the controlled deed plan and held purchase changes. It
  observed the route, assignment and shape identity, with no such provider
  bound. 22 covers failed registration and retry. 28 covers stock aim
  and timing, 29 the changed owner, TIME and membership paths, 30 the
  generated room, and 32 the stock UI and pointer path. Later identifier,
  validation and test edits preserve those inputs. 33–35 exercise the
  tightened bank checks. Reader setup includes an independent expected
  record outside the native archive. Container 30 and gold stack 60
  (revision 1, two units, player origin) survived. One unit merged into
  the player's 148, then the final unit left the same container empty.
  The scripts and full result files identify the actual build per run.

| Run | Focus | From | Result / checks | Root suffix |
| ---: | --- | ---: | --- | --- |
| 1 | `town-placed-inputs` | – | FAIL 42 | `headless-20e053ac182f47fd9ed45b0abdadb234` |
| 2 | `town-placed-inputs` | – | PASS 42 | `headless-e78c6e3a3bc64647a08953b4be5b0d09` |
| 3 | `town-placed-inputs` | – | FAIL 45 | `headless-729ea441157041599156cfd7bb9a9520` |
| 4 | `town-door` | – | FAIL 74 | `headless-72b616f8dc4843f88b7c00362a248787` |
| 5 | `town-placed-inputs` | – | PASS 45 | `headless-a2126e7f018b4cba97cf20bb871d491c` |
| 6 | `town-door` | – | FAIL 53 | `headless-220873a20f1d4f088d1d0ac02dedb5c4` |
| 7 | `town-door` | – | PASS 94 | `headless-9ff251e90cd247da9b9040eb82517c8f` |
| 8 | `town-door` | – | PASS 111 | `headless-1778854591c748699ef9921dfe13015c` |
| 9 | `town-placed-property` | – | FAIL 77 | `headless-6a0b13862a444d9fa7b78278eec99423` |
| 10 | `town-placed-mod` | – | FAIL 157 | `headless-1e9ec2ffe90b4cf1bc1cc7bb251bb079` |
| 11 | `town-placed-mod` | – | PASS 168 | `headless-d3c8b3fc5ee34fec8b97cfe55c2ccb6f` |
| 12 | `town-placed-inputs` | – | PASS 55 | `headless-d35e462603174bd7b5bb4843f003ca08` |
| 13 | `town-placed-read` | 11 | PASS 172 | `headless-a5eebab2da5244ae9f68d189be402fb4` |
| 14 | `town-door` | – | PASS 144 | `rendered-da3cb4fab0484c05a09251b8825b6e8a` |
| 15 | `town-placed-recovery` | 11 | PASS 9 | `headless-4a1ae9045f754fc48c20e878ad7e7656` |
| 16 | `town-placed-invalid` | – | PASS 29 | `headless-431382df2eb649b1ab56843b826d3cdd` |
| 17 | `town-placed-drain` | 11 | PASS 70 | `rendered-1bdd9c5286ff45fe822e0cd89c93bfc7` |
| 18 | `town-placed-hours` | – | FAIL 72 | `headless-c8139ada686249d683bf612f598ef6c1` |
| 19 | `town-placed-block` | – | FAIL 43 | `headless-49368d95f4c94e8ab87f87f875837963` |
| 20 | `town-placed-empty` | 17 | PASS 71 | `headless-6a45111f459a415aba37cf732defbbce` |
| 21 | `town-fast-day` | – | PASS 221 | `rendered-34dd574b50984d12af1cd240bc7ad8bf` |
| 22 | `town-placed-block` | – | PASS 61 | `headless-ca0a884492b3416dbd95f6c882fb733c` |
| 23 | `town-placed-hours` | – | FAIL 78 | `headless-a4d21ac9c319432aae49edb16ade69cd` |
| 24 | `town-placed-mod` | – | PASS 174 | `headless-dd3ff4c4b91440ce9c12065853dc507a` |
| 25 | `town-placed-inputs` | – | PASS 61 | `headless-cd4e5893a2de481e87e02f03f0bfce0c` |
| 26 | `town-market` | – | PASS 113 | `headless-1f4529747c7449b09ad4c6e8631cc62a` |
| 27 | `town-placed-hours` | – | FAIL 58 | `headless-47e421106273447485482354a7c5fa5a` |
| 28 | `town-door` | – | PASS 121 | `headless-8fd530fdfe1a4bf1a2d9d4c03e51ae10` |
| 29 | `town-placed-hours` | – | PASS 107 | `headless-b7bb611de41041e392d7b6200c400537` |
| 30 | `town-market` | – | PASS 137 | `headless-da24d73d57624f8a86af78926542f959` |
| 31 | `town-placed-read` | 24 | PASS 183 | `headless-acc6c45492fc423d8f3ad4740365bc14` |
| 32 | `town-door` | – | PASS 154 | `rendered-9aa669e914f14266a91ccbbe83271f95` |
| 33 | `town-placed-inputs` | – | PASS 66 | `headless-d43ffbf4d6654d78aaf86bbf4d163c06` |
| 34 | `town-crowd-inputs` | – | PASS 56 | `headless-6ae9cfbab93747e4b0c5e5a8f570d8ec` |
| 35 | `town-placed-mod` | – | PASS 177 | `headless-ff68ffce475d40cdaf7633ef775e705d` |
| 36 | `town-placed-recovery` | 24 | PASS 9 | `headless-d362b5fdf978459bb6d0f091351f147c` |
| 37 | `town-placed-drain` | 24 | FAIL 53 | `rendered-fc40ca9611c2461ebd8c7c846d088923` |
| 38 | `town-placed-drain` | 24 | PASS 83 | `rendered-a78617f3782f4943a80d26fb4fac24f0` |
| 39 | `town-placed-invalid` | – | PASS 29 | `headless-f9e536cd824d400d962c4e0280095723` |
| 40 | `town-placed-empty` | 38 | PASS 72 | `headless-045ac1a916354b879351be4c4f13dae4` |

Run 38 verified the actual live mesh overlay and the reopened native
deposit. Run 40 loaded the empty generation from 38, checked the same
empty collection and saved outside after leaving. Run 39 verified the
new diagnostic for the family pattern’s empty male component and
all five contributing files.

## Retention and remaining gates

Checked the 40 exact crossing directories and `imp027-3-parse` only.
All owned children exited. There was no running Godot process at cleanup.
Checked descendant paths and reparse attributes, removed 69 cache files
(9,269,412 bytes) and 52 cache directories, then checked that retained
files remained. Kept 775 files (34,254,600 logical bytes) of reports,
logs, captures and reproducible inputs including usable native generations.
Zero completed builds retained. No global inventory or older-root cleanup.

* IMP-029/030/032 need actual quest, conversation and faction eligibility.
  IMP-037 needs live shelf stock, prices, authorized payment, delivery
  and clerk sales. IMP-038 must qualify wider restoration.
* IMP-042 retains outstanding mechanisms. IMP-043 needs legal inspection,
  taking and incident consequences. IMP-060 needs actual deeds, household
  stock, mixed protected custody and validated relocation or sale. No
  live later provider or acceptance is claimed by these controlled checks.
* PH-25, comprehensive verification, broad regression, integration, corpus,
  stress, performance and platform sweeps and Windows debug/release exports
  remain **deferred, awaiting explicit user instruction and authorization**.
