# Creating 1,000 individual inventory items · 2026-12-21

[IMP-017](../tasks/IMP-017.md) follow-up to the
[Inventory stress test](IMP-018-INVENTORY-STRESS-2026-12-21.md).
The earlier 37.93 seconds measured population before the first menu open.
The expensive operation was adding each item to a growing collection.

## Matched population measurements

| Independent process | Earlier setup | Final setup | Elapsed reduction | Speedup |
| --- | ---: | ---: | ---: | ---: |
| Rendered | 37.925 s | 2.106 s | 94.4% | 18.0× |
| Headless | 37.690 s | 1.844 s | 95.1% | 20.4× |

Windows, Godot 4.7.2 stable ed1daf0bf. Rendered runs used D3D12 Forward+
on Intel UHD Graphics 630 at 1152×648 with a 60 fps limit. Each cell is one
completed process. Source manifests from the earlier runs (then at
`475aaf86` with edits) matched the 712 inputs at the start of this work
(`8ca2a9cbebf027c0f2934815de9e621dd733e6d4`). The engine matched.
The final two manifests match the working files and differ from the
baseline only in the four runtime scripts and two fixture scripts linked
below. The separate collection suite uses its own manifest.

The [stress case](../../../main_project/tests/inventory_stress_cases.gd)
uses the [equipment fixture](../../../main_project/tests/item_equipment_cases.gd),
a zero seed, fixed clock, paused menu and a controlled 100,000 kg capacity
bonus. It grants two steel weapon profiles (`dfu-item-113` and
`dfu-item-115`, 2:1) as 1,000 separate quantity-one identities. Each
goes through construction, `execute(insert)` in `no_stack` mode and
inspection. Setup includes a progress write and frame yield every 50
items. Final setup also accepts each completed delivery. Membership,
weight verification and menu actions follow the timer. No bulk import,
preload or change to gameplay capacity was needed.

## Where the time went

A fresh headless run with temporary nested timers took 37.604 s.
Construction including building the insertion request took 0.549 s.
Insertion took 36.896 s. The probe was removed after measurement.

| Inside insertion | Time | Work across 1,000 commits |
| --- | ---: | --- |
| Provider admission | 25.074 s | 1,000,000 detached entries across before and after lists |
| Maintaining order | 6.444 s | 500,500 member keys passed to sorts |
| Capacity checks | 4.697 s | Includes 4.162 s weighing 499,500 existing entries |

Repeating whole-list work made total cost grow roughly quadratically.
The [collection owner](../../../main_project/scripts/item/collections.gd)
now asks whether a provider needs contents. The exact
[stock providers](../../../main_project/scripts/session/native_local_provider.gd)
and controlled player can decide from the header. All 1,000 callbacks
still ran with zero item rows sent in the final sample. Full detached
lists remain the default. A single new maximum ID appends directly.
Older transfers use numeric positioning. Multi-entry changes still sort.
The [capacity owner](../../../main_project/scripts/item/capacity.gd)
compares the planned load in both checks and publishes it only on success
for the next revision and locked quantum. Access, expiry, live capacity
and provider revisions remain checked. The
[construction owner](../../../main_project/scripts/item/construction_owner.gd)
releases the two temporary results when the requester accepts the exact
grant and full insertion. No additional deliveries remained outstanding.
No new SAVE state, UI, content, asset or library was added.

| Insertions only, headless | 1–250 | 251–500 | 501–750 | 751–1,000 |
| --- | ---: | ---: | ---: | ---: |
| Probe before | 2,083 ms | 6,564 ms | 11,659 ms | 16,590 ms |
| Final | 294 ms | 295 ms | 292 ms | 292 ms |

Final construction and insertion took 0.481 s and 1.173 s headless,
0.475 s and 1.160 s rendered. All 1,000 IDs were in order. A fresh sum
of the committed entries agreed with the published 466,400 units
(1,166 kg). An additional automatic weapon insertion after the menu closed
took 137.249 ms headless after the first fixes and 1.404 ms after skipping
the search when the resolved source rule forbids stacking. This is one
extra insertion outside the population timer. Eligible stacks, explicit
targets, providers needing complete lists and full menu projections can
still incur work proportional to inventory size.

The same 26 carried controls remained live. The first and last rendered
PNG hashes each matched the corresponding earlier capture. Reopen took
41.99 ms and the median of three full rebuilds took 38.66 ms (previously
43.52 and 39.44 ms). Short frame timings varied. For example, the three
scroll jumps took 4.60, 4.73 and 16.06 ms. These runs establish neither
a frame budget nor a speedup for arbitrary mod content.

## Focused verification

Run these separately from the repository root with disposable storage.

```powershell
& ./main_project/tools/verify_inventory_stress.ps1 -Mode headless -Items 32
& ./main_project/tools/verify_inventory_stress.ps1 -Mode headless -Items 1000
& ./main_project/tools/verify_inventory_stress.ps1 -Mode rendered -Items 1000
& ./main_project/tools/verify_headless.ps1 -Suite item-collections -Fixture item-collections-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 240
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus inventory
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-items
```

- The 32-item case exercised stale admission, remote full rows, lost
  capacity, failed and successful retries, numeric return order, split,
  consumption, automatic merge, target rejection and exact delivery release.
  The 1,000-item cases retained the scrolling, mode, selection and close
  assertions. The PH cases covered ordinary inventory and controlled
  special-item selection through the game.
- The first collection launcher was interrupted before import when it
  tried to stage generated check output. The
  [runner](../../../main_project/tools/verify.ps1) now excludes `.checks`
  from staging and source manifests and checks the staged result.
  The next attempt failed during custom intake. Two checks assumed an
  already allocated ID for a provisional record. They now check coating
  and identification locks only on issued identities. The
  [collection case](../../../main_project/tests/item_collections_cases.gd)
  verifies the provider still checks state before allocation. Its expected
  eligibility now follows the shipped mundane spellbook rule and its
  assertion lists include all current policy types. No content changed.
- The rerun passed 211 headless collection checks with 1,946 eligibility
  calls. This provider requests complete contents. Its separate 500-insert
  measurement was 6.52 s, illustrating the remaining cost for such providers.
  The 32-item and rendered PH checks preceded the provisional-ID fix and
  exercised issued identities. Their inputs and behavior were unaffected.
  Both 1,000-item timings and the headless PH inventory ran after the fix.
- Comprehensive project, mod, performance and platform checks, separate
  rendered collection qualification and Windows exports remain deferred
  awaiting explicit user authorization. No milestone status changes.

## Local evidence and cleanup

Earlier baselines in `main_project/tests/.checks/` were read only,
`inventory-stress-rendered-304d319f48c34c149e6aeda9d20361fc` and
`inventory-stress-headless-cf6be458443047daaebc1c45f52b8107`.

| This session, phase and passing checks | Directory under `main_project/tests/.checks/` |
| --- | --- |
| Probe smoke, 28 | `inventory-stress-headless-de7271fc8c0d4ae09ae1515590a3356c` |
| Probe 1,000, 34 | `inventory-stress-headless-21a1cef55dc24e37867b18a6d05d0871` |
| First changes, 28 | `inventory-stress-headless-09e16cf1aeb24ad1b0eaecb3800e5327` |
| First changes, 34 | `inventory-stress-headless-1dcc15a12ce24af5a06dbe61b93b7b0d` |
| Delivery and capacity, 52 | `inventory-stress-headless-713be5c6f80741db9916d065aa73bb85` |
| Automatic search baseline, 39 | `inventory-stress-headless-1a3385cb9ad448979fbca61e6b755506` |
| Mutation cases, 57 | `inventory-stress-headless-3062058a78e84d17b004292b2b2c3020` |
| Before intake fix, 39 | `inventory-stress-headless-42803854b84246889f6c563f6f66c327` |
| Before intake fix, 42 | `inventory-stress-rendered-a6a9e6d77fd5470ba8320daa2c4053d8` |
| PH special items, 166 | `ph-crossing-rendered-063bf1faeed844b0bd740eb73df4d9d4` |
| Final 1,000, 39 | `inventory-stress-headless-ac4af3e3b9da4643bbadcaff18315d93` |
| Final 1,000, 42 | `inventory-stress-rendered-7863d50eaf724acfbbbcfaf201f5e8df` |
| PH inventory, 14 | `ph-crossing-headless-8c4604fe889348a986953823152ea85a` |

The following roots are under `main_project/tests/.runs/`.

| Result | Directory |
| --- | --- |
| Temporary probe edits and retention manifest | `inv-grants-1db940de52` |
| Interrupted before import | `verification-headless-edf20595ff1b467ea5e0c72049765bdd` |
| Incomplete, 178 checks recorded | `verification-headless-6f2d393feca54996a22b0023dee9f49a` |
| Passed, 211 checks | `verification-headless-5487d26c7eac412eaf3f8337b995dad1` |

After exit and path checks, cleanup removed the partial and staged
projects and 19 cache files. It verified all 304 retained check files by
hash, both scenario reports and logs, and recoverable archives of inputs
differing from the checkout. The 17 owned roots retain 363 files,
8,175,241 logical bytes including archives. No older root was cleaned.
