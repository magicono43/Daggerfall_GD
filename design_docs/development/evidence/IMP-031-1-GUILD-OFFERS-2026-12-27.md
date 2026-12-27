# IMP-031 Increment 1 · Guild offers

[Assignment](../handoffs/IMP-031-INCREMENT-1-PROMPT.md) and
[task](../tasks/IMP-031.md).

## User acceptance

On 2026-12-27 the user accepted IMP-031 Increment 1 through `bf64aff9`
with the [coverage](#acceptance-map) and [limits](#retention-and-remaining-gates)
recorded below. Acceptance added no verification runs.
[Increment 2, rewards](../handoffs/IMP-031-INCREMENT-2-PROMPT.md)
can proceed. Parent IMP-031 and M3 remain open.

## Short player route

1. With an ordinary created character, use the [Gothway Garden hall route](IMP-032-3-BENEFITS-2026-12-26.md#short-player-route)
   at noon through the lower +Z entrance. Keep a save **before asking for work**.
   In Talk mode activate the downstairs quest representative (role 63).
   Acknowledge any review and refill. Click Get Quest or press G.
2. With the default settings, read a single offer and decline. Dismiss the
   refusal to return to that visit. Exit. In Settings turn on **Guild quest
   player selection**. Ask again, dismiss the introduction and try Escape
   from the list. Ask again and click Blue Chalk. This opens a separate decision.
3. Accept, dismiss the acknowledgment and open K for the objective. Ask
   the same person for work while busy. Leave through the hall door to
   complete the inspection. Open K and then N for History. Return to the
   representative for another job. A Cold Draft can repeat.
4. Reload the earlier save for alternate decisions. Qualify and join
   the Mages Guild to see The Outer Ward. The stock Mages rank check
   permits level substitution. Other guilds can have no available work.
   Native SAVE refuses unresolved offers and, after acceptance, remains
   unavailable even after the ending. The previous save is preserved.
   There is no automatic payout, advancement or reputation award.

## Delivery and authority

* The [shipped files and provenance](../../../main_project/content/faction_quest/PROVENANCE.md)
  add three original jobs and one opt-in list. Each uses the existing
  issuer building, physical exit, journal, exact map link and success
  outcome. The chalk, latch and chime are narrative details. Exit is
  the actual trigger, with no separate props or sound effects.
  The two historical lists, pinned demo and social work retain
  their own purposes. No special case for this hall in production.
* DATA validates [typed inputs](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md)
  and publishes [group rows](../../../main_project/scripts/quest/DEFINITIONS.md)
  under the current ticket. FACT [resolves the desk](../../../main_project/scripts/fact/STANDING.md)
  after the normal review. NPC owns the visit, reach and menu.
  [QUEST selection](../../../main_project/scripts/quest/guild_offers.gd)
  reads current facts, checks each distinct applicable definition, pools
  eligible source pairs and sorts stable IDs. The first qualifying source
  supplies terms. All matching references survive deduplication. A title
  or list position alone grants no authority.
* [Execution](../../../main_project/scripts/quest/EXECUTION.md) shares the
  social presentation cursor, resources, modal delivery and decision lock.
  NPC retains the original visit during the modal handoff. QUEST rechecks
  after dismissal and on actual activation, binds the settled terms,
  publishes once history and occupancy before the observer and runs entry
  on the existing update. Both social and guild routes see active givers.
  The last active job releases the giver. Terminal facts keep the issuer
  and consequence target independent of current membership.
* GAD-02/08/09 preserve owner authority, settlement boundaries and ordered
  activation. No new command/provider, settlement, claim, migration,
  automatic rank change or native quest payload. [SAVE limits](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal)
  remain in force. Reconstruction here means unchanged owner state in the
  same session. Only supported pre-offer characters cross processes.

## Acceptance map

| Criterion | Observations and limits |
| --- | --- |
| IMP-031 first | Real desk and activation with controlled demotion, different set, lost provider, Grab reservation and resignation during a paused queue. No start or once fact on rejection. A fresh Blue Chalk selection commits once, including a replay attempt. |
| QUEST-002 1 and FACT-013 1–2 | Real N and M desks. Controlled 9 rank, 10 standing, equality, N/0 at −1, rank 2 at level 8 versus 5, actual rank, P exclusion, general and own deity codes and other-provider N. Two provider aliases checked in membership. No live temple or knight playthrough. |
| QUEST-002 2 and FACT-013 3 | Installed member rule with standing 5 and latest committed success. Absent history fails to qualify, a broken reference stops publication, standing 4 fails, and the next two runs have distinct IDs. Standing comes from FACT. Reaction and projected rank cannot substitute. |
| QUEST-002 3 | Mature off hides the custom job, on admits it and disabling before Yes rejects it. Both settings use the actual controls, rejected application, persistence failure, Retry Save and a new process. Visual nudity and social selection are independent by code inspection. Once history removes Charter, including at the competing desk. |
| QUEST-002 4 | Default and picker use identical sorted sets. One bounded QUEST draw on default, none to browse or choose. Controlled overlaps and duplicate names. Empty feedback has no hidden names or thresholds. No statistical sweep. |
| QUEST-002 5 and FACT-013 4 | Stale window and duplicate answers rejected. Failed display and interrupted pagination reuse settlement. Forced invalid site unwinds. Post-commit observer failure does not duplicate the start. A changed candidate cannot replace current state. Custom target survives resignation, lower standing, reconstruction and ending. Native joint reload stays with IMP-038. |
| FACT-013 5 | Installed north chapter explicitly enables substitution over a disabled guild default. A rank-zero member reaches the rank-one job. Distinct speaker, authorized guild, standing and consequence inputs. |

## DFU comparison

Pinned DFU 1.1.1, local source and resources only. Under Assets/Scripts/Game,
`DaggerfallGuildServicePopupWindow.GetQuest` (546–593) and
`QuestMachine.IsLastNPCClickedAnActiveQuestor` motivate the service and busy
check. `GuildManager.GetGuildFactionId` (74–101), the Mages and knight
overrides, the Holy Order codes and the hall aliases inform FACT's resolution.
`QuestListsManager.GetGuildQuestPool` (331–360) and `SelectQuest` (391 onward)
supply the audience and minimum split. We require an explicit valid target,
keep the mature preference independent, weight distinct IDs and address jobs
by ID. An unknown pool yields no work. Missing authority cannot yield a
default faction. P is separate from N and M.

At 1152 × 648 compare the rendered offers reader's `jobs-*.png` to
[the guild measurements](IMP-032-3-BENEFITS-2026-12-26.md#dfu-comparison-and-reproduction)
and [the social dialog](IMP-030-3-OFFERS-2026-12-26.md#rendered-comparison).
The resolved menu button is centered around (576,329). DialogShortcuts
GuildsGetQuest is G. The Talk visit checks a single cue submission on
press and a transition on release. The offers reader also clicks the
service and a row. The GameSettings selection label controls a separate
off-by-default boolean. The two centered lines from Internal_Strings
712–713 include the first name and require dismissal before the list.
The 200 × 128 PICK00I0.IMG appears at about (306,117), width 540 and
height 414 with the existing aspect correction. The (26,27) 138 × 72
clip has nine rows, selected red, ordinary yellow, arrows and thumb.
Home and End exercise scrolling. Long text is clipped with a full
tooltip for the test title. Escape returns to the menu. No hidden rows.

The quest popup uses QRC 1000, 1001 and 1002, a separate Yes/No decision,
the localized saving warning and post-commit acknowledgment. The warning
and safe Back behavior are intentional. Compare
`DaggerfallQuestPopupWindow.ShowFailGetQuestMessage` and classic TEXT.RSC
600 for empty results. The installed replacement is also exercised.
No matching live DFU screenshot or audio recording was available. These
comparisons cover source measurements, rendered Godot frames and input
order. They cannot establish pixel identity, speaker output or audio latency.

## Mod support review

[Guild author guide](../../../main_project/scripts/mod/README.md#guild-jobs)
and [service configuration](../../../main_project/scripts/mod/README.md#configure-guild-services-and-recovery).
The [installed scenario](../../../main_project/tests/guild_offer_cases.gd)
uses Lantern folder records, a dependent Night ZIP and loose overrides.
The chapter changes the authorized desks to Manuscripts, P, on roles
63 and 802. The ZIP removes Remove, patches First, adds Next and supplies
an overlapping list. Loose data replaces that list with Winner and changes
the refusal. Loose text wins for The Sealed Charter and empty feedback.
Only First and Winner contribute to that draw. The active package lock
rejects edits. Changing picker preference during deferral cannot reroll
the job. The second desk's competing settlement is released on consumption.
Repeatable Copy uses instances 2 and 3 with latest indexed by commit order.

The [repair case](../../../main_project/tests/guild_repair.gd) rejects an
invalid audience, out-of-range minimum, conflicting once policy, unresolved
target and outcome, unsupported command and unsupported cleanup. The
earlier provider remains responsible after a ZIP notes edit. Retry drops
the rejected candidate, refuses its old ticket and keeps the later ZIP
label. Review repairs include per-entry rule attribution after full rule
replacement, checking reachable child programs at publication, distinct
invitation and desk keys and explicit picker Back. Runtime still checks
the actual providers, sites and resources. These are data contributions.
Controlled test hooks change membership and standing, deny display,
corrupt a site and fail an observer. No executable mod handler was enabled.

## Verification ledger

Windows, Godot 4.7.2.stable.official.ed1daf0bf, executable SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Rendered D3D12 Forward+ on Intel UHD 630. Base
`b1376b300ef6ec98779f127e24780267bad22b72` with local changes.
Use each root's `source-identity.json`, fixture, process or wall record,
engine log and stage result for the exact version. Isolated normal
profiles with installed read-only `C:/Games/Daggerfall/arena2`, DATA
opening clock, fixed 32 zero bytes and checked crossing input. No full
PH route. The Windows root certificate store warning appears in the
sandbox and is explicitly tolerated by the runners.

PowerShell 7 from the repository root. L rows use
`main_project/tests/.runs/launch-audit-headless-<id>`.
H and R rows use `main_project/tests/.checks/ph-crossing-<mode>-<id>`
with headless and rendered respectively. Use the selector column for
`$stage` or `$selector`. W means a direct start. For a reader set
`$source` to the full directory of the indicated writer. Only the
rendered visit adds `-Talk`. Policy uses the fourth command.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage $stage
& ./main_project/tools/verify_ph_crossing.ps1 -Mode $mode -Focus town-placed-quest -Membership $selector
& ./main_project/tools/verify_ph_crossing.ps1 -Mode $mode -Focus town-placed-quest-read -Membership $selector -ReadRun $source
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -WorkCase policy
```

| Root | Selector and input | Checks |
| --- | --- | ---: |
| L e53c03399f8d40d28b01cea109f3cf51 | stock before | 11 |
| H 6d74cc1793db49ae8a06542ceda4432f | W sorcerer before | 152 |
| H 58d408c3353b4226b5292f5b2a3055d3 | visit from before writer | 81 |
| L 60f5ef09b43040f6907f6ada78d33420 | stock after inventory reconciliation | 11 |
| L 3c63187884614e168b5eb47421cdf3b7 | quest-pack | 62 |
| L c0e7d2a0d4b14727891e3cfea781ccbc | quest-execute | 198 |
| L b2b609decf464a819ad96cd065037d00 | quest-execute after giver index | 198 |
| L 8fb82e5520e64124abc46dbe692a54d5 | quest-membership-repair | 92 |
| L 3593c01c8819424b828d5e55d7451944 | quest-membership | 199 |
| L b91eecd10fb644eb94027a582eee5a54 | quest-membership-repair with reachable cleanup | 93 |
| H cb6fb7fcc2e6430e80da6f6096ff02eb | W sorcerer (hall) | 152 |
| H 5e080ef8d7cc4bd3bf8c1c5107d3ceea | visit from hall | 88 |
| H 7b21f31a2078449088d0591740cc7105 | offers from hall, initial | 116 |
| R be01bd4fe369468285e40cdc2d34a508 | offers from hall, initial | 136 |
| H 17328f768b134ae1b0444ef4ab173e1d | picker from be01bd4f | 48 |
| H 6f25d94eb71e4eddb9e651d811bf6458 | picker from be01bd4f, retry | 55 |
| H fbdea6fb610040bf9d1907a9e8a21e2b | offers from hall with both settings | 125 |
| H 5fff7ba46b714c30a211e8bb8f767a15 | W guild-mod, initial | 216 |
| H fee83b00e92e4afaa3eaaa4bfb693a9b | W guild-mod with replacement and growth | 243 |
| R aa2e68d732e04815bf1d25261ac4cece | offers from hall with mouse and set change | 141 |
| H a2168e831d884b198b1b44ae388c6e2c | W write (member) | 165 |
| R b1793f79754847829dce5a0b6cbc34c3 | W guild-mod, full installed scenario | 265 |
| H 7f7a4697bcfa4a69b64463e7cc6b403a | policy | 235 |
| R b2b750d967a644e1ad48079261abed98 | visit -Talk from hall | 65 |
| H a6d5e69298ba4e1b95e52b0df3a6edb9 | picker from aa2e68d7 | 55 |
| H 5704535470a44340806d750bba34408d | offers from hall | 130 |
| L 6ef1264192ce4ebe9b80013e3ba29bfe | stock after corrections | 11 |
| H fbbbc58b0fce4671aecd91b6646bbf0f | read from member | 171 |
| H ec827b7866f34a9485b3d9f3ca6cff44 | visit from hall after corrections | 88 |
| L adb0067b84e9401c81bf36593eb056b3 | quest-pack after corrections | 62 |

### Failures and freshness

Earlier L roots retained for diagnosis include the expected inventory
difference `2d800440f9b442c9b87f0180ba7004c7`, type inference in the FACT
adapter `90dc0dac78c2461cab92a13d4b3dde2c` and a synthetic partial
presentation missing the full input packet `a2df07e006884593afd05acaa40452d9`.
An internal key collision with the recruitment guild ID blocked invitations
in `9a6429b049d94311ae707a901230ed12`. After separating `guild_job`,
`92d38c6ce40649139657bfee3fc16c00` confirmed queuing but exposed the old
fixture's omitted market deadline. Keep recruitment's exact due date and
compare the shared next boundary including the IMP-037 market clock.

Earlier H roots cover reader type inference `e0bfb8555df3492c87ea367daf84b320`,
an obstructed second approach `7bea6ececbb24f20b63bff70ffd3ab4c` (use +Z),
Escape with twelve rows `214f4eaf77664d85ae06d60655526690` (route it directly)
and stale reader expectations `456e39c64c004b3e97238e84953fa398`. The existing
guild confirmation returns to the menu on No. Verify the menu and press
Exit before retargeting. The installation, settings and standing changes
are confined to disposable test profiles.

The initial passes are intermediate measurements. Later runs cover
the separate decision key, picker fixes and installed overrides.
The final publication check also walks required child programs.
The two settings persist separately from the native save. The picker
reader takes the rendered writer's settings and the inherited **pre-offer**
generation. The current runs supersede earlier expectations of a technical
error from Get Quest. Reuse only unchanged mechanics from
[benefits](IMP-032-3-BENEFITS-2026-12-26.md#verification-ledger)
(armor, pricing and service routing),
[social work](IMP-030-3-OFFERS-2026-12-26.md#verification-ledger)
(visit rolls, referrals, expiry and presentation) and
[journal](IMP-030-4-JOURNAL-2026-12-26.md#verification-ledger)
(notes and map navigation). No earlier run proves a guild start.
Changed settings, routing, DATA, content, timing or scripts require
rechecking the affected rows.

## Costs and inventory

Compare the [pre-edit plan](../tasks/IMP-031.md#increment-1-cost-plan).
Cold, isolated single runs with current adapters. Values below are µs.
The stock inventory moved from 75 domains, 97 resources, 41,136 records
to 75, 97, 41,140. The only delta is faction-quest.inputs 648 → 652
in packs/dfu from blue-chalk, cold-draft, ward-round and hall-work.
The first corrected stock run prepared in 10,815,468 with 159,360
in faction/quest validation.

| Matched stage | Before | After |
| --- | ---: | ---: |
| Stock preparation | 10,484,453 | 10,104,819 |
| Stock intake | 7,104,402 | 6,816,739 |
| Faction and quest validation | 150,633 | 152,921 |
| Sorcerer preparation | 15,051,927 | 14,725,473 |
| Submit to ready | 2,753,959 | 2,774,155 |
| Playable | 2,797,805 | 2,819,411 |
| Occupied save | 2,532,487 | 2,552,622 |
| Visit load | 3,197,263 | 2,982,333 |
| First and repeat menu | 122,904 / 132,524 | 107,485 / 133,059 |

Faction/quest validation rose by 2,288 µs (1.5%) for the four records
and new checks. Copy and release were 25,657 and 11,677 versus 25,712
and 12,008. Overall preparation fell by 379,634 µs, largely in intake.
The writer's submit, playable and save elapsed times increased by
about 20–22 ms each (under 1%). Treat the small shifts and faster loads
as single-sample variation. No speedup claim.

The matched hall runs above precede the final picker input and admission
repairs. The final headless visit from that same writer loaded in 3,005,742
and measured 107,649 / 133,059 at the menu with a pool peak of 1,755.
SAVE here is the full pre-offer writer. The live native rejection
below is preflight alone. No change to the opening path was needed.
The indexed alternative retains only opt-in group rows, in addition to
existing definitions. One group read per pool and one capability resolution
per distinct matching ID avoid a catalog scan and repeated resolutions
per overlap. Live membership, reach and qualification still run at decision
boundaries. Level and standing gates each read at most once per evaluation
beyond service authorization. Outcome status is shared per referenced ID.
The active giver index scales with occupied givers, rebuilds on restore and
releases on ending. Test probes are enabled only by the fixture.

The final offers H / R readers recorded first Get Quest 118,383 /
116,683 and repeat 116,699 / 116,661. Opening the picker after the
introduction took 116,869 / 49,330, acceptance to feedback 166,686 /
117,683, closing an ordinary offer 66,262 / 66,481 and SAVE refusal
49 / 47. Apart from SAVE these include simulation and fixture waits at
60 FPS. Readiness and frame alignment vary. They measure elapsed interaction
time including those waits. Pool peaks were 7,117 / 5,810 across 20
calls each. Twenty idle frames took 333,215 / 333,178 with no new pool
work. Five requests each drew index 0 of the single member entry.
The outsider drew index 1 of [blue-chalk, cold-draft] in both runs.
Browsing offered those same IDs without changing the random state.
No standing or level read for the unrestricted selected outsider.
H net static bytes for first, repeat, list and acceptance were +576,848,
+107,512, +140,000 and −41,078. Only a live instance, current state
and required facts survive commitment. Once and outcome remain after exit.

The installed fixed 36 rows change only standing. Each evaluation used
one level, one standing and one distinct outcome lookup. Net static bytes
include unrelated allocations and frees during the frame waits. They do
not measure cumulative allocations or peak resident memory.

| Standing | Qualifying pairs | Resolved IDs and buttons | H / R pool µs | H / R net bytes |
| --- | ---: | ---: | ---: | ---: |
| 5 | 2 | 1 | 2,061 / 3,285 | 110,234 / 113,202 |
| 6 | 13 | 12 | 3,875 / 3,684 | 323,426 / 327,014 |
| 7 | 35 | 12 | 7,828 / 3,507 | 316,400 / 318,796 |

The installed H / R peaks were 7,828 / 7,730 µs over 46 evaluations
each. Opening the list including fixture waits took 133,064–133,406 µs.
More matches add source references and deduplication work. The headless
spike at 35 pairs did not recur in the rendered measurement. Both retained
12 buttons and 12 resolved jobs, then released the picker and unchosen
terms. No additional draw. Unique titles and full definition capability
reads still cost time and memory on large authored pools. These samples
are descriptive and do not predict worst-case scaling.

## Retention and remaining gates

The successful launch runner compacted its direct profile payloads
with verified input archives. Keep the recorded reports, fixture and
source identities, logs, reviewed frames, package inputs and paired
crossing saves and settings. After exit, removed 18 reproducible cache
paths (shader and Vulkan directories, failed launch geography and layout
caches). See `main_project/tests/.runs/imp031-parse/cache-removal.json`
beside the early parse log. No copied builds or exports. Global storage
was not measured.

Rewards, payments, claims, reputation mutations and the settlement fixture
remain with Increment 2. Cross-owner actions, command/provider table and
named later provider checks remain with Increment 3 and their owners.
Keep IMP-036 opening and IMP-038 joint reload open. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps, and Windows debug/release export builds and
qualification are **deferred, awaiting explicit user instruction and
authorization**.
