# IMP-032 Increment 2 · Membership

Windows, December 25 EST. Scope follows the [assignment](../handoffs/IMP-032-INCREMENT-2-PROMPT.md)
and [task](../tasks/IMP-032.md#increment-2-evidence). Baseline
`ab3fc2b77d503391aa6d0e02b4c5efd9f59a0d92` plus the local acceptance and
planning edits and assignment. Keep the [Increment 1 limits](IMP-032-1-STANDING-2026-12-25.md#remaining-work-and-acceptance)
and [M2 boundaries](M2-ACCEPTANCE-2026-12-22.md).

## User acceptance

On December 25, 2026 EST the user confirmed IMP-032 Increment 2 complete
through `16563406`. This covers membership, rank changes, recruitment and
the supported native subset within the [recorded limits](#reuse-and-remaining-gates).
The decision adds no verification runs. [Benefits and persistence](../handoffs/IMP-032-INCREMENT-3-PROMPT.md)
is next. Parent IMP-032 and M3 remain open.

## Short player route

1. Use an ordinary created Mage and visit Gothway Garden at noon. The
   Mages Guild in this data is open from 11 until 23. Use the lower
   entrance on the +Z side, one of the two adjacent ground-level doors.
   From local X/Z −79.025, 640.1 face toward decreasing Z. Grab (2) opens
   the door. The upper plane at height 4.4 is a poor approach.
2. From inside (10.15, 0.91, −0.975) move toward (6.4, 0.91, 2.5) and
   face the robed Get Quest representative at (6.4, 0, 4.2). Use Info
   to check the person. In this run it was Peristair Wicksmith. Talk
   (4) to the person, select Join Guild (J), then No or Yes. A denial
   depends on current standing and permanent skills. No service is unlocked.
3. Talk again to see the member menu. Exit with E. Return at least 28
   world days later with different standing or skills for a possible rank
   change. Choose Resign (R here) and confirm separately to leave.
   Reapplying uses current requirements. A fresh application is required.

The short automated entry uses the normal New Game or Load Game path and
places the player near the door or restores the occupied room. It avoids
a dungeon walkthrough. Fixture preparation is unnecessary for the actual
interaction. No new public start, ability to adjust standing in play or
player teleport was added. Door and clerk coordinates are test references,
not game dependencies.

* Site `packs/classic#place-04328`, block 0825, placement-00009,
  building-0000, trigger `rmb-00009-0000-record-00000-141`. Speaker
  record-00230, seed 80399, placed-5 here, service guild-63. Authority
  resolves through the establishment's provider `packs/dfu#faction-40`.
  Names, art, service numbers and social groups alone confer no authority.
* Created Mage class-00, illusion 26, mysticism 43, thaumaturgy 34.
  Unmodified hall and guild definitions in the writer. Prepared standing,
  time, set and deeds through owner controls for the later cases.
  Ordinary instance 1 joined on 145803, Evoker rank 2 changed on 145831.
  Vampire instance 2 joined at rank zero on 145831. Restored both, due
  Thieves invitation, two Brotherhood points and cursor 12 in a fresh
  process. No events at restore. A new visit recognized earned rank.
* The reader declines resignation, confirms it, checks standing retained,
  exercises denial, declined and invalidated applications, then rejoins
  with a new instance. Day 27 has no change. Day 28 goes directly to 2.
  An unchanged review keeps its date, allowing prompt demotion to zero
  when requirements change. Later expulsion affects only the ordinary
  set. Old resignation, lost speaker, hidden actor, revoked permission
  and changed transformation or standing confer no write authority.
  Other term mutations are checked at the comparison boundary.

## Owners and integration

Paths under [main_project/scripts](../../../main_project/scripts/).
See [FACT](../../../main_project/scripts/fact/STANDING.md#membership-and-recruitment),
[DATA](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#membership-rules),
[QUEST](../../../main_project/scripts/quest/EXECUTION.md#guild-initiations),
[SAVE](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing) and the
[author guide](../../../main_project/scripts/mod/README.md#configure-a-hall-and-initiations).

* DATA publishes resolved identifiers and validated, indexed winners in
  `fact/catalog.gd`, `fact/guild_rules.gd`, `data/faction_quest_inputs.gd`,
  `data/faction_guild_policy.gd` and `data/shipped_cache.gd`. DFU MIT
  guild skills, translations and localized rank names, project admission
  and review rules. Fighters 41, Mages 40, Thieves 42, Brotherhood 108,
  Arkay 82→21 and Akatosh 92→26. One temple and knightly order per set
  by default. Standing ≥0 and two distinct permanent skills ≥22 and ≥4
  for public entry. Rank potential, current membership and admission are
  separate. Temporary values, reactions and caller-supplied sets have no
  role. Both skills can exceed the higher threshold.
* `data/classic_access.gd`, `data/placed_policy.gd`, `econ/provider_access.gd`,
  `npc/placed_people.gd` and `npc/guild_visit.gd` preserve the single QUEST
  participant, service gates and exact MOVE target. Revalidate after modal
  release. Compare the permanent projection even when unrelated CHAR
  activity has advanced the general revision. The first writer exposed
  this while the player settled after approach. Holding the UI gate during
  the recast also hid the ray. Both failures originally rejected a valid
  applicant. No fabricated qualification flag or automatic temple benefit.
* The real hall exposed missing automatic material context for TEXTURE.177,
  noncanonical numeric service IDs and an inherited ±6 m shop envelope
  rejecting an occupied save at X=6.4. Fixed the generated-room paths in
  `loc/location_assembly.gd`, `loc/room_population.gd` and
  `data/classic_locations.gd`. Only the matching stock bounds and source
  for additional generated rooms use the classic envelope. Authored rooms
  retain their own limits. The alternate Fighters probe encountered an
  unavailable treasure binding at record-00564. Its guard remains.
* `session/session_lifecycle.gd` binds FACT. `fact/standing.gd`,
  `fact/membership.gd`, `fact/recruitment.gd` and `fact/membership_native.gd`
  retain current facts, sequence cursors and necessary outstanding work.
  A fresh listener sees the committed rank and exact cause. Only a changed
  rank or new instance dates the next review. No review in TIME or reload.
  Existing native local provider and capture coordinator use required
  base/standing v2. Validate candidate ranks, dates, sets, group capacity,
  opportunities, references and deadlines before replacing the session.
  No migration of v1. The mismatch reader rejects invalid_standing over
  a live paused world without changing session, pose, character or RNG.
* `quest/definition_catalog.gd`, `quest/execution_ports.gd`,
  `quest/runtime.gd` and `quest/reconstruction.gd` pin a scheduled request,
  invitation, definition and eventual instance. No general start authority
  or new quest grammar. Required settlement precedes instance removal.
  LostReply drops the response after the actual write. Controlled same-owner
  reconstruction retries the receipt with no duplicate grant or notice,
  then releases it. A namesake has no right to grant. Active, pending,
  unacknowledged or otherwise unsupported QUEST work still blocks SAVE
  with QUEST precedence. Closed success and refusal survive detached FACT
  capture, validation and hydration. This is owner reconstruction only,
  since the real quest outcomes still prevent a native joint save.

## Initiations

No installed LAW outcome producer for these five completed actions was
found. A lock practice attempt in a dungeon and an enemy death cannot
substitute. Tests use controlled, player-attributed committed occurrences,
one per deed even for multi-item theft. Attempts, gaps, duplicate sequence,
wrong source or attribution, ordinary locks and monster deaths do not count.
Thieves credit 1 for exterior lock, pickpocket or theft at 10. Brotherhood
credit 1 per watch kill or 5 per civilian murder at 15. Checked both routes
and independent sets. Detection is irrelevant. Extra deeds leave the first
deadline unchanged at crossing plus 4,320 game minutes.

TIME keeps its existing QUEST order and 112-day boundary. Equal deadlines
leave TIME even when blocked. The loiter case crosses inside rest. The two
travel courses check simultaneous work still waiting at the finish signal,
then dispatch after the travel gate releases. Ordinary arrival uses an
installed override on both exact guilds selecting the supported Lantern
`child` entry with immediate authored success. Two independent memberships
and no remaining handoff. Interrupted arrival keeps the original definitions.
Two technical failures, no repeated attempts over idle frames and identical
claims after explicit recovery. Controlled owners also exercise set changes
at threshold, before activation and at settlement, preserved existing rank,
authored failure and timed retry, refusal and no reopening after resignation.

### Stock compatibility

On both pinned scripts `core.quests.capability` returns unavailable with
runtime_available false. No prefix executed. The first inspection targets
in the owner report (`observations.stock`) include the following.

| Organization and source | Incompatible source lines |
| --- | --- |
| 42, packs/dfu#quest-160, O0A0AL00.txt | 8 Messages, 180–183 clothing, letters and gold, 185–186 remote Person, 193 90.00:01, 198 place item, 199 letter used do |
| 108, packs/dfu#quest-109, L0A01L00.txt | 8 Messages, 140–143 letter, decanter, poison and gold, 145–147 remote Person, 153 and 155 time forms, 157 and 159 Foe, 163 log step |

Only the exact pinned exceptions remain inspectable with this limitation.
The successful installed routes demonstrate the integration with supported
authored quests. Stock crime initiations are **not playable** with the
current grammar.

## Closing mod support review

* Installed Lantern folder has no numeric alias for chapter. Night.zip
  depends on it and remaps the Mages provider. The loose winner sets
  admission [3,43,34], entry Copyist, two-day review and cooldown,
  highest selection, retention zero, and neighbor prerequisites. Membership-v1
  defaults keep legacy definitions valid. The real hall first denies the
  missing prerequisite. With a controlled existing south member, the same
  speaker admits north, skips the unmet middle requirement on review,
  later demotes and retains zero, then accepts confirmed resignation.
  The annex shares the same membership. Capacity two rejects the third,
  including a forged save. The other variant's resignation restriction
  is checked in policy. Fighters remains mapped to itself.
* A second process reorders and relabels, retains south and the cooldown
  through day 145808 and permits reentry on 145809. A live observing
  QUEST sees the click and a consuming claim replaces the hall. Both
  release cleanly. Stock shop 510 and its same-name, same-art InnStaff
  lookalike give only the ordinary unavailable service response. A changed
  variant refuses the same generation. A compatible reader succeeds.
* Rejected duplicate skills and ranks, invalid thresholds, unknown skills,
  conflicting organization mappings, missing dependencies, cycles, invalid
  initiations and stale tickets. Malformed shapes and conflicts are isolated
  policy/catalog tests. Broken cross-links go through real package recovery.
  Earlier Lantern east → missing is attributed to the folder's fact_v1
  despite the ZIP name patch. Corrected folder, Retry, fresh ticket and
  preserved Night school verified. No content toggles while locked.
* Actual installed circles change the eligible deed set, weight to 3,
  threshold to 6, delay to one minute, delivery to anywhere, initiation
  and retry to two minutes on authored failure. New deeds are required.
  No executable mod capability added. Restricted Luau and trusted GDScript
  remain under existing permissions. Executable provider qualification
  stays with IMP-050/051.

## Cost comparison

One Windows sample per configuration in microseconds. Locked provider,
group and deed indexes avoid scanning all guilds for an interaction.
Idle TIME reads a scalar minimum. Changes maintain deadlines, with a
minimum recomputed over outstanding deadline buckets on expiry. Delivery
orders only due claims. No per-frame polling of blocked contacts. The
[previous comparison](IMP-032-1-STANDING-2026-12-25.md#cost-comparison)
grew factions from 369 to 497. It remains context for unchanged paths
only. These measurements instead add 128 real guild definitions and
simultaneous invitations with the other inputs held fixed.

| Operation | Before 2 | Before 130 | Revised 2 | Revised 130 |
| --- | ---: | ---: | ---: | ---: |
| First Fighters qualification | 128 | 117 | 128 | 122 |
| 1,000 qualifications | 80148 | 79350 | 79379 | 78407 |
| 10,000 deadline reads | 4598 | 4200 | 5138 | 4575 |
| Two exterior deeds | 417 | 8963 | 348 | 6143 |
| Due dispatch into QUEST | 501 | 26841 | 372 | 19158 |
| Activation tick with immediate endings | 1148 | 71356 | 1054 | 62643 |
| Retry and release one dropped response | 280 | 226 | 258 | 210 |

Revised the broad policy reads to narrow recruitment projections, pinned
the submitted request, indexed blocked work and avoided redundant skill
queries for a bound rank-zero award. The 130 simultaneous starts still
risk a hitch. The eligible QUEST tick and commitment order are preserved.
No claim of smooth rendering at that burst size. The first qualification
excludes world entry, drawing and simulated input.

All-adapter cold stock, installed classic data, 32 zero seed bytes, normal
opening clock and capture. Geography/layout misses both times. Before
75 domains, 97 resources, 41039 records and 10395489 µs DATA preparation.
After 75/97/41059 and 9768617 µs. Faction-quest projection, validation and
release changed from 26934/140887/12319 to 24736/128342/11568 µs.
The initial inventory gate caught exactly 20 new HUD strings, 13 → 33 in
`content/text/hud.csv`. Updated only that reviewed count in
`tests/stock_composition.gd` and reran. No inference of startup speedup.

After adding the independent low and high skill fixtures to both
configurations, a separate 2/130 run measured first 127/124, reads
79823/80899, idle 4590/4343, deeds 312/6368, dispatch 387/19706,
activation 1057/63583 and release 268/245 µs. In the final readers the
first physical stock interaction after aiming took 133061 headless and
133553 rendered µs. This includes simulated mode and button frames.
Earlier reader instrumentation overwrote that field on later clicks.
Only use the corrected first sample here.

## DFU trace and rendered comparison

Local pinned DFU 1.1.1 under `Assets/Scripts/Game/`. Followed
`PlayerActivate.StaticNPCClick` into
`UserInterfaceWindows/DaggerfallGuildServicePopupWindow` setup, push,
buttons and confirmation, `Guilds/Services`, `Guild.UpdateRank`,
concrete Fighters and Mages responses, DialogShortcuts and master
Internal_Strings. Checked `UserInterface/BaseScreenComponent` alignment.
Compared `Entities/PlayerEntity.TallyCrimeGuildRequirements`,
`HandleStartingCrimeGuildQuests` and `GuildManager.QuestMachine_OnQuestEnded`.
FACT uses inclusive time, committed activation and instance-bound awards
instead of the reference's strictly later test, early sent flag and quest
name match. No automatic temple benefit.

Read installed GILD00I0.IMG and GILD01I0.IMG with ART_PAL.COL through
the optional classic interface-art path. Both 130×51. Bitmap and TEXT
remain user-supplied, no copied classic media in the repository.
`av/creation_art.gd`, `ui/dungeon_message.gd`, `ui/gameplay_hud.gd`,
`input/view_cursor.gd` and `session/session_shell.gd` use the existing
prompt, cue and HUD owners. Localized defaults in `content/text/hud.csv`.
Updated the shipped generator pin for the classic image allowlist.
The faction baseline is generated anew for each preparation.

* Middle alignment supersedes the initial (0,50) offset. At 320×200 the
  centered origin is (95,74.5). In the 1152×648 capture the panel occupies
  approximately (400,242) to (751,408), as expected at 2.7×3.24. Local
  Join (5,5,120,7), Talk and service at y=14 and 23, Exit (44,33,43,15).
  Applicant bitmap and member skin with confirmed Resign in the disabled
  Join row. The first rendered pass exposed overwritten lettering and a
  visible crosshair. Reused a blank skin strip and hid the HUD. No text
  overlap in the corrected captures.
* Keyboard J immediately requests Join. T, G here and E cue on press and
  act on release. Exit verified one cue submission while held. R resigns
  (S where R already selects the service). Escape dismisses. Confirmations
  focus No and support Y/N. Simulated MOVE clicks and keyboard, rendered
  input release and focus checks. No independent listening test or manual
  pointer/controller sweep. Talk and Get Quest remain unavailable.
* Mages rejection records 612/611, confirmation 606, welcome 5293,
  promotion 5230 and 5236 for Evoker, demotion 667, expulsion 668.
  Classic excerpts omit unavailable promises. Rank and player names
  resolve after commitment. Added a reason on expulsion and an explicit
  access warning on resignation. Other guilds use localized generic
  feedback and resolved titles. DFU has further rank-specific benefits
  and Fighters tokens 679/680/681/684/686 outside this stock visual case.
  No same-state reference screenshot located. Comparison uses source
  measurements, original art and text, not a pixel-difference claim.

### Reproduce the controlled preview

PowerShell 7, from the repository root. This uses Kirk's retained writer,
copies the save to fresh storage, simulates input and closes automatically.
To regenerate elsewhere run the write selector first and substitute that
output directory.

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_ph_crossing.ps1' -Mode rendered -Focus town-placed-quest-read -ReadRun 'C:/Godot/Projects/Daggerfall_GD/main_project/tests/.checks/ph-crossing-headless-b168892511094b5b8ae3706b9dd44d62' -Membership read
```

The final R root below contains applicant.png, member.png, denial.png,
confirm.png, welcome.png, promotion.png, demotion.png, expelled.png and
resign.png. Inspected the full corrected set and then the final member and
expulsion captures after adding the cause. The modal reports low reputation
on the negative-standing course. The headless reader also exercises the
extra authority mutations without adding them to the rendered course.

## Verification ledger

PowerShell 7.6.9 from `C:/Godot/Projects/Daggerfall_GD`, Godot
`4.7.2.stable.official.ed1daf0bf` Win64 console at
`C:/Godot/Godot_v4.7.2-stable_win64/Godot_v4.7.2-stable_win64_console.exe`,
SHA-256 `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Classic input `C:/Games/Daggerfall/arena2` read only. DEV-014 isolated
runs. D3D12 Forward+ on Intel UHD Graphics 630 for rendered checks.
Check the local source-identity, fixture, logs, result and crossing files
for exact inputs and measurements. The direct scratch root
`main_project/tests/.checks/guild032` holds the image decoder probe
`art.gd`, parse log and retention procedure.

Maintained selectors use `main_project/tools/profile_launch.ps1` with
`tests/quest_pack_cases.gd`, `quest_fact_cases.gd`,
`membership_owner_cases.gd` and `guild_repair.gd`. Crossing selectors in
`main_project/tools/verify_ph_crossing.ps1` run `tests/ph_crossing_cases.gd`,
`membership_cases.gd`, `guild_overlay.gd`, `placed_cases.gd` or
`fast_travel_cases.gd`. Use one membership selector at a time. Probe
starts by the hall. Write creates a Mage once. Read uses the copied save.
Mod creates the altered writer. Reload and mismatch use its save. Shop
selects the occupied store. Early probe and mod rows refer to the evolving
selectors before their final assertions and installed overlays.

Root abbreviations expand by appending the exact suffix below.

* L — `main_project/tests/.runs/launch-audit-headless-`
* H — `main_project/tests/.checks/ph-crossing-headless-`
* R — `main_project/tests/.checks/ph-crossing-rendered-`

Commands use forward slashes for reader paths. Writer directories below
are local, retained inputs. On a new checkout substitute fresh roots.

```powershell
# 1
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
# 2
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership probe
# 3
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership write
# 4
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership mod
# 5
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership
# 6
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun 'main_project/tests/.checks/ph-crossing-headless-b168892511094b5b8ae3706b9dd44d62' -Membership read
# 7
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun 'main_project/tests/.checks/ph-crossing-headless-b168892511094b5b8ae3706b9dd44d62' -Membership read
# 8
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun 'main_project/tests/.checks/ph-crossing-headless-53d61157c73b418298a04bbeb6e00910' -Membership reload
# 9
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -QuestSites -Standing
# 10
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest-stop -QuestSites -Standing
# 11
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership-repair
# 12
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun 'main_project/tests/.checks/ph-crossing-headless-53d61157c73b418298a04bbeb6e00910' -Membership mismatch
# 13
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership-growth
# 14
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
# 15
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership shop
```

| Command | Root | Result | Purpose or finding |
| --- | --- | --- | --- |
| 1 | L fa4cd4df86ca4cb0aa1e88cacfa1140b | 11 passed | Stock before |
| 2 | H bf602fcf888a49ddbf3a932ec6dbc83c | Stopped | Wrong site identifier |
| 2 | H ab4b444e743a458cb7792f86e4216464 | Stopped | Exterior setup coordinates |
| 2 | H 623fcf033f1641e0b22e4bd8a8e9c015 | Stopped | Fighters treasure binding unavailable |
| 2 | H 29b0bd85a7cb4227a4b9c8981e48d3d1 | Stopped | Elevated door approach |
| 2 | H d8ae1b921a274d628a329b157b3ea034 | Stopped | Automatic texture context missing |
| 2 | H 6001cd94adfa482d80f31d5073c702eb | Stopped | Guild service numeric mismatch |
| 2 | H 67a741235e8b45cab1201e77527b49ab | Stopped | Approach depended on PH door |
| 2 | H 4988bb447d3f4c5e924d3fb9e15c6970 | 60 passed | Open unmodified applicant menu |
| 3 | H 6b5a448b694e4ff8b83ca636600a97d8 | Stopped | Join went stale |
| 2 | H b78fc34167c84763a180a8d722037958 | 60 passed | Instrumented CHAR and ray probe |
| 4 | H 3bb87c14486d45ef9046ae87450ed4de | Stopped | Prepared applicant confirmation failure |
| 4 | H f8cf8d16182f4f75a9ce87bacb9d9928 | Stopped | CHAR unrelated revision diagnosed |
| 5 | L fe744d43f0684de082c0e01c2baa7a88 | Stopped | Parse error in owner test |
| 5 | L ed8a8e8607054c86a5726bef93719522 | Stopped | Leaked test closure, fixed disconnection |
| 4 | H 281f3665fdb645a49966b02ea301f331 | 96 passed | Prepared both sets before overlays |
| 5 | L d7f6c25114e34c9397a51f7f9f33f2ad | Stopped | Invalidate after HUD edit during preparation |
| 1 | L d56230b8c63b403bb658b998746134ed | Stopped | Expected reviewed count mismatch |
| 5 | L 2d79faed979e43cab9ec723cd81d57f5 | 88 passed | Early owner checks |
| 3 | H 681669688a934e1cac3d4909810c8d86 | Stopped | Reader script typo prevented setup |
| 3 | H b168892511094b5b8ae3706b9dd44d62 | 155 passed | Retained created Mage writer |
| 6 | H 57ea22d2c59046d8a610cbdc39370981 | Stopped | MOVE outside inherited bounds |
| 6 | H 140b9bf5ec044c92937d947fb820c486 | Stopped | Numeric representation mismatch in fix |
| 6 | H 1a8314cfdc12441589dcb0c073f82657 | 107 passed | Instrumented restore succeeds |
| 7 | R 3ae6549ae64a48fb88b1452d0522b23c | 118 passed | First renders, label and cursor issue |
| 4 | H 53d61157c73b418298a04bbeb6e00910 | 106 passed | Retained installed overlay writer |
| 8 | H 68fe1032eb2e49cdba95601356e103f8 | 48 passed | Reorder and rename |
| 9 | H 99ca1ff85d7748f8ab51068c72f8bded | 123 passed | Arrival and two initiations |
| 10 | H 85afbd775fda46af971e1faab905fc4c | 118 passed | Interruption and technical failure |
| 11 | L 7c410de2c1c64bc1ba433e0ce40f00f3 | 55 passed | Folder diagnosis, repair and stale ticket |
| 8 | H 396d348642cb43b38d7b829ab6ef0883 | Stopped | Observer fixture parse error |
| 8 | H 5358e3ca85ff46ddbe7a0eef0cfcf215 | 58 passed | Observer and replacing participant |
| 12 | H 5de7765babe64fa091012e99b6505a1a | 9 passed | Cold changed variant refusal |
| 5 | L c357c348053d4c85b818a415223baace | 102 passed | Matched owner before |
| 13 | L a3ba4cb9fd0b421a8bd6836f61e24aac | 102 passed | Matched growth before |
| 5 | L cbc0d9b8ea2142bfbd729b9ef704dd9b | 102 passed | Matched owner revised |
| 13 | L 6d5b25a7041e48e2bd19dfe2c4fe31dd | 102 passed | Matched growth revised |
| 1 | L e71339bc31b04fdc9575ab6d629b87b4 | 11 passed | Corrected stock inventory |
| 6 | H 4d37e068dbbc4498a52444535bbb6356 | 161 passed | Expanded authority cases |
| 14 | L 0a93b997c6954a3d85a6c55e452fb0d7 | 151 passed | Adjacent direct standing and tied deadlines |
| 9 | H 40dd0f9142f043c184a4d879f4f155da | 123 passed | Final travel delivery |
| 10 | H 2e5672c51a744072b71dec9d6fa1599c | 118 passed | Final interrupted arrival |
| 12 | H abf38b399fb84ec690f14bb46fec126b | 16 passed | Changed variant over live session |
| 8 | H 3f470cb446d6453793885b47544f086e | 58 passed | Compatible replacement and claims |
| 15 | H 2f1269ed91e54475bbed87c348a1f65b | 76 passed | Shop 510 and lookalike |
| 11 | L 30bc7b70ff2e4878895e3b8267216b53 | 55 passed | Rechecked repair after admission changes |
| 7 | R 33fc1b4d38f540f6b346cd7ca79be80f | 118 passed | Corrected panel and focus |
| 5 | L 749aae025961490bacf628ec55803e73 | 106 passed | Owner with extra threshold cases |
| 13 | L db4f21f8967f49da9415e1f3fad01e68 | 106 passed | Growth with same extra cases |
| 8 | H 693d41b3dd62469abb85588e39752d21 | 59 passed | Relabeled confirmation identifies variant |
| 6 | H bf58050a581542d4a2d6073cc9dce385 | 162 passed | Stock cause and authority checks |
| 7 | R e0ab00b5bb8547688cec571fcd398237 | 119 passed | Final rendered expulsion reason |

After all jobs exited, dry-run and compact only the listed inactive roots
with `& ./main_project/tests/.checks/guild032/retention.ps1` and the same
command with `-Compact`. Direct launcher archives remain in place. Retained
reports, hashes, rendered captures, diagnostics and verified non-cache
archives. Both reader source saves stay unpacked with crossing.json.
Verified 40 task receipts and 12 direct launcher receipts. No historical
run or real user storage cleaned. Repository checks from
root are `git diff --check` and `& ./tools/validate_documentation_indexes.ps1`.

### Reuse and remaining gates

The created writer reported an edit to the unused travel course. Its
native facts and the installed writer's generation remain reusable inputs.
The installed writer reported changes to prompt presentation during the
run. Later readers re-exercised those consumers. Early relabel and QUEST
reader runs overlapped membership and admission edits. Later compatible
readers supersede them. An early interrupted run overlapped an adjacent
standing test edit. The final travel pair supersedes it. The small and
large cost runs are isolated. These results do not qualify arbitrary
package combinations, every hall, translations, full saves or other builds.

Controlled LAW and transformation sources await IMP-043/044 and MAGIC-028.
Benefits, entitlements and full FACT restoration stay with Increment 3.
IMP-030 still needs the whole parent. IMP-031 general settlement,
IMP-037/046 services and pricing, IMP-062 propagation and politics,
IMP-036 opening and IMP-038 joint persistence stay open. PH-25,
comprehensive feature/project qualification, broad regression, integration,
corpus, stress, performance and platform sweeps and Windows debug/release
exports are **deferred, awaiting explicit user instruction and authorization**.
No M3 or parent acceptance.
