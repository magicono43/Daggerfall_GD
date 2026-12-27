# IMP-062 Increment 1 · Relationships and propagated standing

December 26, 2026. [Assignment](../handoffs/IMP-062-INCREMENT-1-PROMPT.md)
implemented against 378836e2 with the local acceptance and planning edits
preserved. Prerequisites are accepted within their recorded limits.

## User acceptance

On 2026-12-26 the user confirmed [IMP-062 Increment 1](../tasks/IMP-062.md#approved-political-increments)
complete through `83d8b304`. This covers relationships, war declarations
and peace, propagated standing, live consumers and standing v4 within
the [recorded limits](#diagnosis-and-reuse-limits). No further gameplay
checks ran for acceptance. Timed progression remains with Increment 2.

## Player route and boundaries

* New Game, Mage (class 00), manual biography, BIOG00T0 question 11.
  Choose c, go back, then choose b for Arkay. The checked answers leave
  only this faction obligation active. Finish creation and save. Load Game
  in a fresh process. Inspect `observations.effects` and `arkay` in the
  writer and the reader's value checks. The stock UI does not list every
  propagated value. No new menu or automatic event was added.
* Ordered stock contributions by alias are
  `98 −2, 21 +5, 82 +5, 83 +2, 453 +2, 454 +2, 456 +2, 455 +2, 241 +2, 450 +5, 240 +5, 810 +2, 813 +2, 811 +2`.
  The checks compare all final standings with starting values plus this
  vector and require revision 1 after load. The two +1 override retains
  full legs but gives 98 zero, where one +2 gives −1. A replacement with
  no policy gives only 82 +5. Automatic creation chose 36 +5. Forced grant
  failure discarded staged FACT state and retry applied the active effect once.
* Use the occupied commands below for the short Gothway Garden route.
  Writer saves before activation. A fresh reader installs the pack and
  binds *A letter of credit* independently. The assistant cannot claim it.
  Talk (4) to record-00661 at −1 gives “I cannot sign your letter yet.”
  Press Enter and return to the same clerk. The fixture requests +2 for
  Fighters Guild 41 through the installed provider. The ZIP-reparented
  chapter gets exactly +1 before the next normalization. The assistant
  stays at zero. The old qualification expires, qualified rank changes
  0 to 1 and earned rank stays −1. Talk again gives “You have our trust.
  I will sign the letter.” Dismiss with Enter.
* In the separate Work case a propagated −62 takes the chapter from 50
  to 19 before Yes. The same pending giver fails qualification, with no
  activation, alternate actor or new draw for propagation. No live quest
  was cleared to make a save. QUEST native refusal remains in effect.
* Inspected the settled rendered reader's declined.png and trusted.png.
  Each line fits the existing parchment in yellow. Long response panel
  at (50,78), size 220×44, text viewport 200×9, scale 2.7×3.24.
  Focus, paused time, dismissal and return were exercised separately.
  Same stock controls and authored fixture strings as the
  [accepted route](IMP-032-1-STANDING-2026-12-25.md#player-route-and-boundaries).
  No layout, wording, audio or transition edits. No physical device,
  new side-by-side DFU capture or cue-latency measurement.

## Sources and implementation

Pinned DFU 1.1.1, under reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/.
Static trace, with no original executable claim.

* BiogFile.ApplyEffects / ApplyPlayerEffect and StartGameBehaviour (around
  412) apply selected effects. ChangeReputeWith.Update (73) and Quest.EndQuest
  (385) also reach PersistentFactionData.ChangeReputation (390) and
  PropagateReputationChange (451). Indexed slot half-writes precede
  hierarchy, order and temple legs. FactionFile.RelinkChildren (879),
  slot decoding (1125) and GuildNpcServices identify source order and
  questor roles. Use the [FACT contract](../../../main_project/scripts/fact/STANDING.md#propagated-consequences)
  for exact order, rounding, receipt and signal rules.
* PersistentFactionData directional, common, start and end operations,
  borderRegions (43–114), IsEnemyStatePermanentUntilWarOver (838) and
  PlayerEntity.RegionPowerAndConditionsUpdate (1715, 1908) establish
  eligible relationships and the compatibility peace operation. Approved
  changes require both capacities, count distinct nonempty outgoing
  matches and separate wartime from independent hostility. No odds or
  scheduling here. [Border provenance](../../../main_project/content/faction_quest/PROVENANCE.md#province-borders)
  documents the PROJECT-DATA-D01 inference. Sorted positive raw IDs
  align with 45 occupied rows and yield 208 reciprocal entries, 104
  unordered pairs after conversion. Faction 201 joins geography 17,
  adjacent to 202 (18), outside 207 (23) and 508 (0). Zero padding
  creates no links. No settlement-distance heuristic.
* DATA builds compatibility order and stable alias roles from validated
  winners. WORLD answers a ticket-bound adjacency lookup. FACT keeps
  reusable ordered indexes, only changed endpoint slots and current wars.
  A finite native path merges repeated frontier counts at each step.
  Unsafe counts and absolute arithmetic budgets fail before publication.
  DFU uses iterative traversal and clamps on every write. Results use
  first-visit order for DFU and sorted IDs for native policies. A listener
  sees the whole committed batch. Mutating a detached result cannot
  alter an outstanding retry. Consuming it releases the record.
* [Creation](../../../main_project/scripts/char/CREATION_STARTING.md#biography-evaluation-and-retained-intent)
  uses authenticated ordered obligations during fresh baseline only.
  Existing aggregate origin inputs retain their identity role. Neither
  the fresh handoff nor a completed request tree goes into native SAVE.
  [Standing v4](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing)
  includes sparse effective rows, sources, revision, baseline fingerprint,
  war participants and serial. v3 is incompatible. Preflight checks
  changed endpoints and reciprocal state before hydration. A removed
  authored slot stays empty. No replay, migration or durable pending queue.
* TalkManager (993–1100) checks both directions for a direct relation
  and outgoing slots for shared and two-hop categories. Fixed Talk's
  use of published references instead of live keys. Category participates
  in the refusal context on next opening. Both greeting standing and
  alliance expiry have maintained coverage. Session binding reconnects
  the NPC batch consumer after retirement. QUEST execution_ports.faction_input
  preserves the issuer. social_offers._pool and _current and FACT
  membership.qualify consume current values. [QUEST-019](../../../main_project/scripts/quest/EXECUTION.md#faction-consequences)
  still owns the eventual reward handoff.

## Mod support review

Reviewed the [author example](../../../main_project/scripts/mod/README.md#attach-a-faction-to-a-clerk)
and [input contract](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#political-inputs).
Tested through normal intake in disposable user roots.

* Folder Lantern supplies the wrong neighbor for the final effect and
  the original chapter hierarchy. Night ZIP replaces data, reparents the
  chapter to 41 and sets fixed's allies to hole, chapter, 201. Loose
  overrides supply the four-position limit, a nearest 1/2 route and
  an extra 17–23 border. The actual 201–207 declaration succeeds here
  and fails in stock. Expire the third slot and independent rivalry.
  The reader sees the same war ID, both war sources and just the second
  ally. Native peace clears war-only hostility. The next +1 on fixed
  via patron reaches only the chapter, then −1 restores the threshold
  fixture. The earlier neighbor cannot intercept the effect.
* Whole biography-data replacement defaults to direct even with its
  original source receipt. The split override marks both effects dfu.
  Fresh-process readers compare every standing. Other typed commands
  still need the exact decoded fields. Validate biography references
  against the final alias and policy winners before publication.
* The broken folder edge to lost blocks publication, attributed to
  lantern.pack data despite a later night.pack capacity field. Correcting
  the folder through Retry preserves the ZIP capacity and valid target.
  Separate small cases reject bad rounding, zero divisor, unknown step,
  bad capacity, null slot, self/conflict, ancestry cycle, generic recursion
  and duplicate reversed border. They exercise validators directly.
  Live cases reject stale tickets, unauthorized actions, overflow and
  missing policies. Tampered war identity, missing direction, source,
  count, participant, policy and excess slots fail candidate validation.
* Repairs include using final slot data instead of unfiltered receipts,
  keeping compatibility order separate from sorted queries, retaining
  the actual data contributor, narrow restore validation, reconnecting
  the NPC consumer and using current links for greetings. No runtime
  scripting permission or direct content write authority added.

## Cost comparison

Microseconds from observations under the two quest-fact profiles, same
machine, cold setup with all current adapters, one engine at a time.
Before uses the repaired actor fixture ahead of production edits. After
also includes the new policy, slots, border record and live subscriber.
The larger pack adds 128 children beneath the same chapter. These are
individual diagnostic samples, not throughput guarantees.

| Operation | 369 before | 369 after | 497 before | 497 after |
| --- | ---: | ---: | ---: | ---: |
| Full prepare | 9738085 | 9816093 | 9778424 | 9693849 |
| Faction/quest validation | 135438 | 141252 | 141054 | 145941 |
| Site and final cross-checks | 1928 | 4028 | 1917 | 4414 |
| Idle due probes ×1000 | 13110 | 12592 | 12361 | 12537 |
| Identity ×1000 | 18319 | 19998 | 21663 | 23076 |
| Reaction ×1000 | 11647 | 11194 | 11056 | 11586 |
| First direct write + release | 51 | 64 | 50 | 59 |
| Direct ×100 with release | 2657 | 3481 | 2601 | 3196 |
| Validate complete standing payload | 679 | 671 | 849 | 868 |
| Single 112-day jump | 604 | 650 | 679 | 626 |
| Two boundaries together | 910 | 1033 | 1104 | 1005 |
| Quest deadline tie | 936 | 928 | 892 | 958 |
| One-unit budget with lost delivery | 1047 | 1088 | 2209 | 2410 |

The last row includes seven scheduler passes and two due operations.
No duplicate normalization. Exempt values, sentence discard, split jumps,
rest and QUEST-before-FACT order passed. Idle has no graph walk or draw.
The new validators add about 5–6 ms plus 2–3 ms for final site/biography
checks. Direct delivery gained about 6–8 µs per repeated call for the
detached result map and batched notification. No per-request graph copy.
The old consumer scanned NPC memory per changed target. It now receives
one target set per nonempty batch. Identity cost still depends on
ancestry. In the 497 run 1000 local identity projections on 128 nodes
took 7408 at depth 1 and 34521 at depth 32.

| New operation or work count | 369 | 497 |
| --- | ---: | ---: |
| First reciprocal change / next 100 | 100 / 5547 | 104 / 5730 |
| First measured subtree delivery | 105 | 2969 |
| Edges / writes / changed targets | 4 / 4 / 3 | 132 / 132 / 131 |
| Outstanding / after release | 1 / 0 | 1 / 0 |
| Release only | 4 | 46 |
| After authored expiry, 100 deliveries with release | 7703 | 163802 |
| Notifications for those 100 | 300 | 13100 |
| Political capture / sparse preflight | 9 / 120 | 9 / 124 |
| Prepare graph + restore active war | 1340 | 1914 |
| JSON bytes, same political state | 598 | 598 |

First subtree measurement includes a listener reading both final values
and attempting reentry on every notification. It includes two slot edges,
one ascent and all child edges. Repeat removes one slot and uses 32
temporary refusal rows (3200 row visits per 100 batches at either size).
Only affected refusals clear. Large dispatch scales with actual fan-out
and detached results. No new idle subscription. Full graph copy at every
SAVE validation first cost 2789 µs for 369. Replaced that with fingerprint
and endpoint reads, leaving the graph copy at session construction and
hydration. The occupied writer measured 2397637 µs for the complete save
and its headless reader 2707949 µs for load, including other owners.
Unmeasured risks include very deep mod paths, dense native graphs, large
active war sets and hardware variation.

## Verification ledger

Windows PowerShell 7 at repo root. Godot 4.7.2.stable.official.ed1daf0bf,
console SHA-256 `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
DEV-014, installed C:/Games/Daggerfall/arena2 read only, DATA opening
clock, 32 zero seed bytes, normal capture, isolated roots and synthetic
input. Rendered D3D12 Forward+ on Intel UHD Graphics 630. The launcher
recognizes the environment's certificate-store warning. See each root's
source-identity.json, fixtures, result.json, per-stage reports and logs.
The letter fixture SHA-256 is
`F87EC8B474FF3FDCF62C196F9DFDF9627B15C4FAA30B78801E584B8F48F9ECA3`.
No test-only diplomacy endpoint. Created pairs launch readers automatically.
Set writer variables to fresh successful roots before compaction.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact-growth
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-repair
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-recovery
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write -Biography arkay
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write -Biography direct
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage created-write -Biography split
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Politics
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Politics -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Politics -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Politics -StandingMismatch -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Politics -Work
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Standing -ReadRun $control
```

Append the exact suffix to these prefixes under main_project/tests/.
A = `.runs/launch-audit-headless-`, H = `.checks/ph-crossing-headless-`,
R = `.checks/ph-crossing-rendered-`. Counts are assertions. “Pair”
means created-write and a separate created-read. Politics readers use
45e05d5c. Work starts independently.

| Course | Suffix | Outcome |
| --- | --- | --- |
| A quest-fact | `a78a83f283484f7db58f77ed1467fdfd` | Fail 64, stale fixture |
| A quest-fact-growth | `56c752d3a5804e22aa3277a331b55890` | Fail 64, stale fixture |
| A stock | `d501ed371b6546a3b85c67ae793fbfa3` | Pass 11 before |
| A quest-fact | `932a4125b63742258cf05b51e7960763` | Pass 152 before |
| A quest-fact-growth | `f3a09c34394c49ab8cda8067de843e8b` | Pass 152 before |
| A stock | `43efe9e641084f2d820afba23e13aa50` | Fail 11, expected +1 |
| A stock | `f4e1f8d0c34c4baa9de58deb4f72d8c5` | Pass 11 reconciled |
| A arkay pair | `a7410d894a9f497a89762131b3a74b63` | Pass 96/17 early |
| A quest-fact | `191e5d991bd14600839200add792ec0f` | Fail 190, test expectations |
| A quest-fact | `b0c59a75bd68470cb4f4dd287b322d7f` | Pass 197 before narrow preflight |
| A quest-fact-growth | `2947faf431ee4bc886b49f48842f2773` | Pass 197 narrow preflight |
| A quest-fact | `7c59fb87b028471e93ab547031cede27` | Pass 210 small graph |
| A created-recovery | `1e4f311adbb2424caadc9db1406d6cfb` | Pass 94 |
| A direct pair | `4c5b4804735c4b5b84690e2473f97c8b` | Pass 96/17 |
| A quest-fact | `0afd6c3794334e0eabda54e24c58f338` | Pass 217 |
| A quest-fact-growth | `df7f14a9681f4bb4afb21f7975b6441f` | Pass 217 |
| A quest-repair | `62a7bf61b61c4a18bf8c50cd778235df` | Pass 98 |
| A quest-time | `97be89591a854e8dae75e2904b8ee076` | Pass 229 |
| A split pair | `a9e95fcb4d384b06b9b35f1f46580947` | Pass 96/17 |
| H Politics writer | `45e05d5c3bd546d3a1f98a8c42ec6678` | Pass 155 |
| H Politics reader | `da55c972ac46499494b0f8c6ecf6abd0` | Pass 112 |
| H Politics Work | `7edbb3ea44244528927373320f07a621` | Pass 172 |
| H Politics mismatch | `1c8c3e845ff94eb5957ff1b6069cada4` | Pass 17 |
| R Politics reader | `c79284561fbc4cbc8b64d3da8d5580bb` | Pass 126 |
| A arkay pair | `d53e77c6f36d45c1a1b788ad8d0b9b78` | Pass 96/17 final |
| A stock | `433bc37c213c42c3a69955c6387365f8` | Pass 11 final |
| H Standing control writer | `dd2da1cf9b36450aa1e441912d47a4e3` | Pass 151 |
| H Standing reader from dd2da1cf | `11fe6d7635274973888acb5d25bc8689` | Pass 108 |
| R Politics reader final | `b70ce448bb8845d59c69c8ff8e904c7a` | Pass 126 |

The control saved in 2473588 µs and loaded in 2634921 µs. Its clerk
crossed −1 to 0 at the ordinary 112-day boundary. The final Politics
reader reached the same response before that boundary. Both rendered
attempts produced byte-identical reviewed captures, SHA-256
`8C575717EDD0D94203859FFFFA719F8782F4A765F013C0EE45A5447D97E295C4`
for declined.png and
`DD0CF3F5AB68A19C5E88EE630C130E0715435FD45C6BFA73ACEDFE1AB68B12B0`
for trusted.png.

## Diagnosis and reuse limits

The first two probes overlapped and failed because the old test payload
omitted the required actor. Discarded those timings. Added the actor
before measuring a serialized baseline. Later corrected the test's
negative floor vector to −3/2 and compared standing at the point of
the check, keeping later consequences out of the recorded comparison.
No failed run counts toward acceptance. Early Arkay predates the final
fingerprint. Repeated that pair. The direct replacement and automatic
recovery results cover creation and release only. The later greeting
change applies when comparing guilds, outside those creation paths.
Earlier Politics checks exercise an unguilded character. The subsequent
Talk fix is covered at both faction counts. Other differences since
the Politics writer are native conflict lookup by set instead of list,
selector guards and extra recovery and owner assertions. They leave
the published winners, provider and native schema of that save intact.
The status, versions and retained per-run hashes bound reuse.
No claim for arbitrary changed packs, earlier saves or later revisions.

## Stock inventory

Cold stock before measured 75 domains, 97 resources and 41116 records.
The only delta was faction-quest.inputs:packs/dfu from 647 to 648,
the generated province-borders record. Ordered holes and policy fields
add no records. Reconciled the reviewed count to 41117 before rerunning.
Final cold preparation was 9688705 µs versus 9671160 before. The
Arkay pair measured 2865536 µs for save and 4993697 for load. Separate
replacement pairs measured 2738167/5037589 (direct), 2779687/5076911
(split). These elapsed times include the respective existing UI paths.

## Implementation and checks

Primary files under main_project/scripts/ are fact/propagation.gd,
fact/relationships.gd, fact/standing.gd, fact/catalog.gd,
world/province_borders.gd, data/faction_quest_inputs.gd and the
definition registry. Actor input validation, biography evaluation,
created-player projection and session binding carry the entry change.
fact/talk_reception.gd and npc/conversation.gd consume live results.
Maintained coverage is in main_project/tests/quest_politics_cases.gd,
quest_fact_cases.gd, quest_pack_cases.gd, quest_play_cases.gd and
created_entry_cases.gd plus stock composition and adapter count checks.
The two launchers above expose the targeted scenarios.

Index validation passed for 437 features, 64 tasks and 63 contracts.
Checked local documentation links and diff whitespace. The adapter
catalog counts are reconciled by the all-adapter stock run. No separate
full catalog or geography qualification is implied.

## Retained evidence

The 29 roots above and main_project/tests/.checks/imp062-parse are
the complete retention scope. The latter holds check-only logs for
m2_entry_provider, standing and quest_fact_cases plus retention.ps1.
The launcher compacted 17 roots automatically. Its direct-compaction.json
receipts cover 180 files and 1086111428 logical bytes of isolated runtime
state, including launch inputs retained in verified disposable-inputs.zip
archives. After child exit and an activity check, a dry run and literal
path cleanup of the other 13 roots removed 199 files and 263874723
logical bytes from runtime directories. The fact-retention.json receipts
record 169 non-cache inputs in entry-hash-verified fact-inputs.zip files.
Reports, identities, logs and captures stay at their original paths.
No copied build or export. No historical cleanup or global inventory.

## Open gates

Parent IMP-062 and M3 remain open. Increments 2–3 own
timed politics, simultaneous boundaries, power, odds, rulers, war
progression and regional projection. Market consumption stays with IMP-037,
quest reward dispatch with IMP-031, opening integration with IMP-036,
joint persistence with IMP-038, LAW with IMP-043/044 and runtime mod work
with IMP-050/051. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release export builds and qualification are deferred, awaiting
explicit user instruction and authorization.
