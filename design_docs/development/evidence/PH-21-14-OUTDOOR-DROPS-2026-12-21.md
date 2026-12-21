# PH-21 / PH-14 outdoor player drops

**2026-12-21 · bounded Explore clearing, submitted for review.** The
[assignment](../handoffs/PH-21-PH-14-OUTDOOR-DROPPED-ITEM-EXPIRY-PROMPT.md)
builds on [crossing](PH-21-CROSSING.md#delivered-boundary) and
[portable lights](PH-14-18-PORTABLE-LIGHTS-2026-12-21.md#implementation-and-lifetime).
The [WORLD](../../design/systems/WORLD/WORLD-007.md) and
[ITEM](../../design/systems/ITEM/ITEM-022.md#container-lifetime) decisions
and the [December 21 clarification](../../design/GAMEPLAY_DECISIONS.md#world-007-interview-decisions)
control gameplay. No parent acceptance changes.

## Try it

1. Start Explore Privateer's Hold. The Portable lights outfit makes a
   partially used oil bottle easy to check. At the exit arch use **Grab (2)**
   and activate it. Walk clear of the door so you can see the ground.
2. Press **B**, choose Clothing & Misc, then **Remove**. Drop an unequipped
   bottle, add gold into that same open remote pane and close. Save.
   The most recent successful addition starts the full 24 game hours.
3. Go inside and return before the deadline, or load the exterior save.
   Look down and Grab the pile. Take the bottle and check its remaining
   oil. Leave the gold. Closing or taking part does not reset the time.
4. From a safe indoor spot, let the remaining **game** time elapse.
   Return and check that the pile has gone and the bottle is still yours.
   To test in one loiter use the [disposable example](../../../main_project/content/items/OUTDOOR_DROPS.md)
   on a fresh profile. It sets 60 minutes, then 30 with the loose edit.
   With `stacked`, leave one bottle and seven coins instead. Only the
   coins survive. Collect six to end the final coin's protection.

## Reference and presentation

Read-only [DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
provide the following static evidence. Use the published project rules
for timing under PROJECT-DATA-D01. No new art, sound, original executable
claims or third-party code. Existing MIT-derived metadata and the player's
external classic media supply the stock appearance.

* `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` groups
  `droppedItems` across the open Inventory and handles handoff on pop.
  `Game/PlayerActivate.cs` → `ActivateLootContainer` opens reachable loot.
  `Utility/GameObjectHelper.cs` → `CreateDroppedLootContainer` sets a load
  ID, player ownership, custom drop, ground position and outdoor tracking.
  `RemoveLootContainer` destroys custom drops and can disable other loot.
* `Terrain/StreamingWorld.cs` tracks a loose object's map pixel and collects
  outside TerrainDistance on either axis or on a full clear. The fast-travel
  popup teleports and reinitializes streaming. `Game/PlayerEnterExit.cs`
  switches dungeon parents. The building path separately caches the exterior
  and clears stateful objects. `Internal/PlayerGPS.cs` normally clears
  nonpermanent caches on pixel changes.
* `Game/Serialization/SaveLoadManager.cs`, `SerializableStateManager.cs`
  and `SerializableLootContainer.cs` retain custom loot by load ID,
  position, appearance and contents. Scene retirement is distinct from
  saved identity. This trace establishes no fixed game-day lifetime.
  Here ITEM commits immediately and age follows elapsed committed TIME
  even indoors, regardless of distance, frames, offline time or visits.
* The [stock Gold trace](PH-14-G1-STOCK-GOLD-FOLLOWUP-2026-12-05.md)
  records the available DFU references. The Inventory images are
  `INVE00I0.IMG` / `INVE01I0.IMG`. Remove uses (226,80,31,14), Gold
  (226,126,31,14) on 320×200. Gold uses record 25 and initial 0.
  The quantity text path also uses `howManyItems`. ButtonClick follows
  an actual control. GoldPieces (DAGGER.SND 361) follows a committed
  coin pickup once. The 20 TEXTURE.216 defaults come from
  `Internal/DaggerfallLootDataTables.cs`. WORLD retains the chosen variant.
* Inspected rendered `expiry-inventory.png`, `expiry-prompt.png`,
  `expiry-ground.png` and `expiry-cleared.png` at 1152×648 against those
  measurements and prior Godot reference `ph-gold-stock-rendered-8d8bf005eddb468aab91052aca27b1ea`
  (remote and world captures under `.runs`). The classic panel spans
  x=144–1007 (2.7× horizontal, 3.24× vertical). Remove is highlighted
  at x≈754, y≈259. Oil and seven coins occupy the right grid. The yellow
  two-line question fits the parchment. One supported billboard becomes
  unobstructed ground at the same camera pose. No new labels or countdown.
  With UI pause off, silent expiry retires the matching quantity layer,
  makes queued callbacks stale and returns focus to the backpack filter.
  This dismissal is a project choice. DFU has no equivalent timed state.
  No live DFU run, pixel match or human audio/visual acceptance is claimed.

## Authority and release

| Current fact or unfinished work | Required consumers and release |
| --- | --- |
| WORLD [ground pile](../../../main_project/scripts/world/ground_piles.gd) | Stable pile, site/layout, original drop, pose, support, appearance, visit association and ITEM container. MOVE and AV bind one resident target. Visit reset can rebind the visit only. When empty and unleased with no pending move, release the ITEM binding, hide and unregister the exact area immediately and free its billboard with it. |
| ITEM [clock](../../../main_project/scripts/item/outdoor_drops.gd) | Last committed deposit and locked policy per exterior container. TIME reads the next actionable deadline. SAVE captures current clocks only. Displace a refreshed deadline in place. An emptied leased container can take another deposit before closing. Release on final collection or retirement. |
| ITEM protection | The DATA rule can only add protection. Live explicit obligations require current WORLD, session, item identity, revision and custody. Multiple claims overlap. The final release rechecks immediately. A protected overdue survivor keeps its original clock outside the heap. Actual QUEST and property services remain unqualified. Controlled live claims block native capture. |
| MOVE delivery | The existing exact request, committed result and outstanding consumer acknowledgements outlive the pane only as needed. Defer a contested pile off the index and refuse fresh access. On release recheck overdue contents before returning. A lost acknowledgement cannot trigger another transfer or renewal. |
| TIME | Reuse the single qualified [provider](../../../main_project/scripts/magic/timed_calendar.gd). Earlier spell, condition, soul and intrinsic object work wins ties. Order remaining equal deadlines by stable pile ID. One pile per scheduler occurrence with a current revision and exact apply, outcome and release. No calendar observer, scene or presentation callback decides removal. |
| SAVE | [Native preflight](../SAVE_NATIVE_OWNER_CONTRACT.md) joins stable site, placement, support declaration, unique nonempty custody, policy and canonical timestamps. Check original ≤ deposit ≤ TIME and deadline below Calendar.MAX. Actual MOVE contact must still match when resident. Rebuild the index before exposure. No new active-operation format, legacy timestamps, replay, tombstone or migration. |

The [collection path](../../../main_project/scripts/item/collections.gd)
normalizes fitting before the final ITEM guard. Split, exact, automatic
merge and coin deposits renew at the final positive destination, even if
the incoming identity is consumed. Prepare with exact scope and representable
deadline before allocation. Publish custody, original WORLD placement for
a new drop, and ITEM clock in the same callback-free section. Keep the
existing capacity, reach, equip and fallback checks. A protected remainder
keeps its pose. There is no pickup, reward, LAW, discovery or RNG event on
expiry. Temporary objects keep their independent lifetime.

## Mod support review

The [working manifest and patches](../../../main_project/content/items/OUTDOOR_DROPS.md)
use `data.item-collections-v1` and `item.collections:policies#outdoor-drop`.
Whole game milliseconds are bounded by exact JSON integer transport and
the remaining TIME range. Stock uses 86,400,000 and `none`. The optional
`stacked` rule is an additive implementation choice for this extension,
protecting an entry above one unit. It cannot disable an existing lock.
Changing required content needs a compatible save. The existing ITEM
fingerprint includes the resolved domain and contributors.

* Reviewed package, loose and stock paths through actual publication,
  guarded transfers, TIME, native restore and the arch. No production PH
  ID, 24-hour code constant, script authority, extra settings path or
  competing timer. The authored duration is separate from the independent
  dungeon abandoned-drop option. Policy reads are detached.
* Fixed a possible stale quantity layer below another window. A replacement
  lacking the optional remote-expiry method uses its established cancel
  and close calls. The legacy-view test supplies just those methods and
  delegates dismissal to the real controls. Tightened the WORLD context
  guard, scoped time read, owner and support checks. During an ambiguous
  first application, the exact TIME recovery retains the committed endpoint.
* Checked non-numeric, boolean, fractional, zero, negative and overflowing
  lifetimes, unknown protection and invalid owner. The publication course
  uses eight named bad files, checks precise contributor and rule, atomic
  refusal and stale tickets, and omits only the fault under correction.
  The separate missing-owner adapter check also rejects an absent field.
  Preserve the valid installed protection and later loose duration.
* The fresh outside save with a one-millisecond policy change failed content
  preflight. The running scope, scene, pose, pause, clocks and randomness
  stayed intact. Detached clock tests cover number instead of decimal,
  leading zero, future, pre-creation, sentinel and overflowing values,
  altered policy, orphan/duplicate/missing links, wrong site, layout,
  support, requester time and unsettled overdue contents. The adjacent
  2⁵³+1 millisecond pair is a validator fixture. Gameplay at that age
  was outside the checks.

## Focused cost comparison

Before editing, compared a direct minimum against a prepared head with
20,000 no-due reads. The disposable GDScript and output remain in
`main_project/tests/.checks/expiry-choice-20261221-1554/{compare.gd,probes.log}`.
Scan / head times in µs were 4,412 / 4,212 with zero piles, 9,767 / 7,752
with one and 333,388 / 7,213 with 64. At 64, visits fell from 1,280,000 to
20,000. A scan avoids index maintenance but repeats work every eligible
calendar interval, including light burn. Chose a binary heap plus positions
for constant head reads and logarithmic displacement. No lazy stale entries
or extra physics walks. Ordinary scene target synchronization remains.

Final headless `expiry-cost` uses the same five-block Explore session,
locked stock definitions and indoor resident layout for all three probes.
Each row measures 4,000 calls with nothing due in the next 1,000 game ms.
The full provider includes prior timed owners. The other columns isolate
only the exterior choice. Visits count examined clocks.

| Dormant piles | Full provider µs | First call µs | Scan µs / visits | Index µs / visits |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 26,131 | 11 | 644 / 0 | 1,163 / 0 |
| 1 | 28,863 | 121 | 3,281 / 4,000 | 3,432 / 4,000 |
| 64 | 33,072 | 26 | 179,831 / 256,000 | 3,479 / 4,000 |

The index adds a little work at 0 and 1. The first call includes any
intrinsic cache refresh after a real mutation. No persistent growth from
24 renewals. Constructing 62 more real drops took 444,240 µs including
placement. 128 real light advances with ITEM revision changes and clean
calendar probes took 7,058 µs, leaving the outdoor revision unchanged.
At 63 equal deadlines, 62 removals and one protected survivor took
17,192 µs across three scheduler passes (budget 64). Only the later pile
remained scheduled. Last protection release and that pile's deadline
cleared the remainder. An earlier all-64 tie took four passes and 17,198
µs, retiring 63 and leaving one protected. These samples measure elapsed
dispatch time. One unusually large pile still requires work
proportional to its members. General world scaling remains unmeasured.

### Matched return

Ran `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus installed`
in isolation, warmed imports, no extra capture, 60 fps cap, DATA opening,
32 zero seed bytes, five-block Explore and the same controlled approach,
real arch, woodland-gate at 0.8 m, normal movement, two drops and return.
Compared the successful enter sample offline. Each ID below expands to
`main_project/tests/.checks/ph-crossing-headless-<ID>/`. Keep
`source-identity.json`, `installed-fixture.json` and `installed-result.json`
together at each exact root.

| Run | ID | Prepare µs | Entry µs | Worst frame µs | Playable µs |
| --- | --- | ---: | ---: | ---: | ---: |
| Before, 166 | `2a7901c0e5634cebbe2e69dc7228681e` | 16,334,911 | 2,622,659 | 267,536 | 2,189,149 |
| After, 168 | `4005f53a25db42178130e85aedab4d15` | 16,330,795 | 2,826,156 | 293,443 | 2,263,031 |
| Repeat, 168 | `8f7a6948940e45198c3a1d007f7633c0` | 16,330,990 | 2,648,946 | 262,995 | 2,182,140 |

All three retained `pile-2`, `old_drop_retained == false`, visit
`visit-1-728e1ddc87555863` and 42 refreshed slots. The first after sample
rose by 25,907 / 73,882 µs. Of the playable increase, 73,876 µs was
already present by join, including 59,295 at collision preparation.
Join to playable differed by 6 µs. The isolated repeat did not reproduce
the increase. Only the harness aim fallback changed between after samples
and the successful repeat did not use it. These samples show variability,
including large existing frames. They do not establish a speedup, a
frame guarantee or expiry behavior.

Early stock first drops took 8,056 and 7,545 µs with support and art.
Early separate-process stock load observations were 1,792,380 µs outdoors,
5,427,214 indoors and 5,744,540 after expiry. Package indoor loads were
5,497,278 and 5,383,107 µs. Each includes the whole load route. No
matched claim for isolated load overhead. Native custody links index
containers once and validate member and clock facts on capture/restore.
There is no recurring full-catalog timer query.

The required `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
first reported only `item.collections:policies` 16 → 17. Reviewed and
updated the expected inventory to 73 domains, 94 resources and 40,650
records (previously 40,649). The repeat passed 11 checks. Exact
`main_project/tests/.runs/launch-audit-headless-` IDs are
`7145e29b386e40eda465d1bc2fea7b91` (initial mismatch) and
`cea8df5458514093b39ae4a225c8a634` (corrected).

## Reproduction and evidence

Windows Godot 4.7.2 stable official ed1daf0bf. The Windows console engine
SHA-256 is `C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Base HEAD `3cec84d84bbcc8689112dddd8cdcec2441344b48`, uncommitted source
identities per stage. The crossing launcher pins the selected classic
inputs read-only and records seed, clock, stage and process exit. Each
cold reader runs a separate engine and uses the matching writer's store.
The headless engine logged its usual root certificate store warning.
Rendered checks used D3D12 Forward+ on Intel UHD 630.

Run the named selectors individually from repository root. The writer
prints its absolute run root. Use that path for `$writer`. The changed
policy check requires the stock expiry writer. For the adjacent installed
reader use the installed crossing writer. Use fresh output or unpack the
retained `outdoor-inputs.zip` into a disposable copy alongside the original
`crossing.json` and writer report under `main_project/tests/.checks/`.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus expiry-smoke
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus expiry-writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus outside -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus reader -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus returned -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus expiry-changed -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus expiry-play
```

Selectors below substitute directly for `-Focus`. Roots use
`main_project/tests/.checks/ph-crossing-<mode>-<ID>/`. H means headless,
R means rendered. Counts are passing assertions on that run, including
ordinary setup and teardown. The launcher keeps fixture, stage result,
process and source identity. Earlier evidence remains labelled.

| Mode and focus | ID | Assertions and observation |
| --- | --- | --- |
| H smoke | `dd9f0e4cc03e4616935f65928d76bbb3` | 9 pre-edit fixture checks |
| H expiry-smoke | `402a7b5090154349b397ac2e0f33ee04` | 37 publication, placement, clock and custody |
| H expiry-stock | `79544a01e07d46f9b1baae30ef2cb2c1` | 44 stock day −1, exact, +1 ms across midnight |
| H expiry-owner | `b1abab9fa1b44f4d9e794bd8adcbc00c` | 103 successful and rejected deposits at 45, independent neighbour, 60/105/120, hold overlap, early release, overdue renewal, delayed delivery, duplicate, legacy dismissal |
| H expiry-boundary | `afcd577b02ec43eb90fd2f016f7a53c5` | 52 separate site same pixel, observer read, unauthorised withdrawal, contested capture, exact TIME recovery and actual temporary arrows tied with coins |
| H expiry-play | `729653a1e1b543b7a6f05d5af8dc9917` | 61 B, Remove, poured bottle, 3 + 4 coins, movement, Grab, pickup, cancel and stale prompt with UI pause off |
| R expiry-play | `6bbc5a88233f428aa94760a4c2c1370d` | 65 including reviewed captures, cue counts, collider and focus |
| H expiry-cost | `6fb97c3811144e6384f47de64758b5f8` | 167 dormant probes, bounded dispatch, protected release |
| H expiry-writer | `8dde66f5b0104628b02ecd31421c4d75` | 158 + outside 41, reader 39. Fresh saves, exact numbers, unknown support and duplicate containers, no cleanup RNG, preserved map and carried goods |
| H earlier expiry-writer | `3e58cbd3745c495b962a437e91073971` | 154 + outside 41, reader 39, returned 54. Same 23 oil, last pickup and redrop, cold exact deadline, permanent absence after returning through the arch |
| H expiry-changed | `8f7d134dd806401d8ecab3046c3b0d91` | 18 isolated copy of earlier stock writer. A one-ms loose duration change preserves the live session on refusal |
| H expiry-mod | `a7a27ecac6d2453c8c44689b6645e65e` | 165 + reader 39, returned 57. Installed 60 minutes, protected overdue cold survivor, release and one coin cue |
| H expiry-loose | `d68a57fe58ab47e18bc3908bb2963adf` | 174 + reader 39. Loose 30 minutes, failed crossing after assignment retains clocks, goods and streams, successful reset, interrupted and completed loiter |
| H expiry-review | `8ab1ea6eb1824790bb9c08915c29adf5` | 167 eight faults with recovery, loose winner and installed protection in actual play |
| H installed + outside | `8f7a6948940e45198c3a1d007f7633c0` | 168 + 61 separate-process return with abandoned dungeon drop removed |
| H loose | `050affb902fe41478fcde145c85b32ce` | 168 abandoned dungeon drop retained and same exterior pile |
| R expiry-stock | `b1c15427beb94c2b870b7916387aac38` | 46 inclusive day boundary, identity and immediate retirement. First drop 8,480 µs |
| R expiry-loose | `f2230ce26df244e4a0945ca1068cbeea` | 177 + outside 43, returned 59. Fresh process pickup, prior appearance retained at the same pose after overdue restore, immediate last protection release |

The last stock outside and indoor loads took 1,827,954 and 5,480,622 µs.
The headless loose indoor load took 5,348,995 µs.
The stock writers captured 64,796,600 ms remaining outside and 64,793,600
indoors. The package writer captured 2,696,600 then 2,693,600, followed by
a protected remainder 1,509,200 ms overdue. Loose writers captured
1,346,600 and 1,339,400, then 2,863,400 ms overdue. Expired ordinary
contents cannot reappear. The rendered loose `outside` and `returned`
loads took 2,165,287 and 5,916,570 µs. Reviewed the saved
`writer-expiry-ground.png`, `outside-expiry-ground.png` and
`expiry-ground.png` at that rendered root.

The early stock readers precede the narrower TIME read, stronger native
guards and layer fallback. They establish the original separate-process
journey including permanent absence. The later stock and mod readers
exercise the stricter join. A live stack, simultaneous expiry, stale
input and unsupported legacy callbacks have dedicated focused checks.
Support validation subsequently gained a check for the actual surface
record. That change affects native links, independent of spell order,
the tested UI controls and rejection of otherwise incompatible content.
The higher-aim harness branch only runs on an intercepted exterior ray.
No older run is represented as execution of a later tree.
The prior [installed crossing](PH-21-CROSSING.md#mod-review-and-corrective-work)
`b17e211f10f44c6396cfdd835b2991b4` (160 + 53) and
[portable lights](PH-14-18-PORTABLE-LIGHTS-2026-12-21.md#evidence-ledger)
`573b42be4dfa48fbb6cfe80f1625e586` (141 + 23) remain historical
route and light evidence only. Neither measured this timer.

### Limits and repairs

* The approach uses a controlled source pose with MOVE capsule checks.
  Landing, movement, target hit and doorway are real. Proprietary pixels
  stay in the existing local evidence. The door near the new visit has a
  real threat. The loiter cases move to the checked opening cave before
  using the normal rest view and TIME start, Stop and advance methods.
  Stop committed 600,000 ms, a later loiter 3,600,000. The owner tests
  submit ordinary eligible intervals for otherwise long waits.
* Live WORLD obligations and a delayed QUEST acknowledgement stand in for
  undelivered integrations. A second DATA site shares the pixel. A
  controlled foreign clock binding fails before deletion, with the
  observer still seeing the three coins but no access. Recovering the
  exact retained interval under the real binding retires them once.
  A controlled MAGIC choice supplies the created-ammunition tie. No
  campaign casting, property or streaming qualification.
* Initial H `expiry-cost` `1ae291d073024a90acc980db76a5465d` put many
  blocking loot targets between the player and the arch. Moved the drop
  point beyond the approach before testing the simultaneous case
  `6e96f497d64e4d6cbd7c3b5b84babec0` (161). Refined the final comparison
  to put **all** 0/1/64 probes indoors. The early H `expiry-play`
  `af9eddca2db345d3887b9f38435ec4cd` passed 60 before layer hardening.
* First stock writers `774eeffc44c14c688616a70342534f06` and
  `a092d640d72e4825961381455ba5d42f` exposed a StringName field in the
  WORLD snapshot. Use a string key and test plain transport. The later
  requester timestamp probe `26f6b34e17ae4b03a99ed075ced0fd99` exposed a
  numeric/string comparison error. Check type before equality. The
  corrected writers and compatibility tests supersede these failures.
* `b80a7c6bc52844e5b13e06e490c373a5` reached the threat denial.
  `2905263477554f7fab709d6defd1168c` compared the wrong pixel projection.
  Use the matching route pair. `d3da527948ee4c29a7be3e724a5ed746` passed
  93 owner assertions before the replacement-view check.
  `d93d29f4bbf442f2bf10bd46c54af5cb` requested Gold before the inventory
  had rendered. Await the view and use the actual button.
* Incomplete timing repeat `f67c3f8dd75b4967ab9160b569ea4491` hit
  dropped-loot-216-47 at the centre of the door. Retained its saved
  exterior. Its cold `outside` reader passed 61 after a conditional
  0.60 m higher aim, preserving the random art, actual ray, player pose
  and gate assertion. No game collision change or failed timing included.

## Review files and retention

* DATA and policy changes are in `content/items/collections.json`,
  `scripts/data/item_collections.gd` and the mod example above.
* Under `main_project/scripts/`, review ITEM `outdoor_drops.gd`,
  `construction_owner.gd`, `collections.gd`, `magic_utility.gd`,
  `persistence.gd` and `native_state.gd`. Follow `time/calendar_clock.gd`
  and `magic/timed_calendar.gd` to WORLD `ground_piles.gd` and
  `local_session.gd`, MOVE `world_interaction.gd`, `interaction_targets.gd`
  and UI `inventory_view.gd`.
* The [crossing launcher](../../../main_project/tools/verify_ph_crossing.ps1)
  selects [outdoor cases](../../../main_project/tests/outdoor_drop_cases.gd)
  through `ph_crossing_cases.gd` with `ph_visit_checks.gd` and the
  existing light kit. `stock_composition.gd` pins the reviewed counts.
  Updated the decisions, two specifications, seven IMP records, PH status
  and dependencies, timing, crossing, custody, rest and SAVE contracts.

The 34 exact task-owned roots above are listed in
`main_project/tests/.checks/expiry-choice-20261221-1554/roots.json`.
The adjacent `retention-plan.json` and `retention.json` document the
scope, child exits and recovery hashes. Checked containment, absence of
reparse points, inactive processes and disposable storage leases. Verified
314 input entries in 32 archives, then removed 349 runtime files including
35 reproducible caches. The successful launch runner kept its own verified
archive. Retained 441 files including the retention record, 17,285,403
logical bytes and zero copied builds. Global storage was not measured.

**Open gates.** The scope is the Explore clearing. Live QUEST and property
claims, general streaming, campaign and wider WORLD integration, human
play, visual and audio acceptance and parent IMP and milestone decisions
remain open. PH-25, comprehensive qualification, broad regression,
performance and platform sweeps and Windows debug/release exports are
**deferred, awaiting explicit user instruction and authorization**.
Changes remain uncommitted.
