# Player melee cleave dimensions · December 29, 2026

**User confirmed Assignment C complete on December 29, 2026 EST through `3899f1fd`, including the cleave follow-up.**

Follow-up to [M3 playtest C](M3-PLAYTEST-01-C-2026-12-29.md) at `cefcf9be`.
[COMBAT-005-D21](../../design/GAMEPLAY_DECISIONS.md#combat-005-interview-decisions)
supersedes the initial player melee width and height. Stock now covers
**1.00 m horizontally × 0.75 m vertically**, centred on the resolved aim.
The **2.25 m reach** still measures the full distance to a visible contact.
An ellipse clips the corners, and the existing reach sphere clips the far end.
This change applies to player melee. Enemy attacks, projectiles, spell touch,
input, animation, fatigue, practice, hit chance and the uncapped default
are unchanged. It adds no aim assist or HUD.

## What to try

Stand close to two rats with a clear path to each. Aim down at the first
rat with the other beside it. Swing once. The second rat can now be reached
farther to the side, even if the first dies. Both still roll independently.
Walls and closed doors still block. See the [contact contract](../PLAYER_CONTACT_CONTRACT.md#datamod-extension-and-scheduling)
for editable fields and [stock profile](../../../main_project/content/combat/player_attacks.json).

## Geometry and cost

PlayerContacts resolves a perpendicular right/up plane per sample,
including pitched aim. It scales the two axes once before testing
the existing finite surface witnesses. Equal endpoints on a single
actor in a single observation share a ray. Distinct points keep the
same obstruction and tie rules. The point map dies with the call.
Acquisition and every revalidation read the current bodies and geometry.
No additional polling, idle work, stored contact history or SAVE fields.

[Focused geometry checks](../../../main_project/tests/melee_contact_checks.gd)
exercise reach, rear plane, both boundaries, diagonal exclusion, pitched
and vertical aim, discrete samples, overlapping colliders, fresh wall and
door results, and independent axis edits. At the same time the native
sphere surfaces 0.49 m sideways and 0.36 m above the axis qualify, while
0.38 m above and a diagonal corner miss. Reducing either radius to
0.25 m removes only its corresponding target. A legacy 0.25 m circle
misses both. A legacy 0.37 m circle reaches only the upper target.

Headless, one warm-up then seven acquisitions per arrangement. Same
controlled actors, duplicate shapes, two overlapping sweep samples,
civilian and clear or solid path. Times in ms, median / worst. Counts
are calls to the controlled native hit classifier per acquisition.

| Version | Clear | Blocked | Clear / blocked classifications |
| --- | --- | --- | --- |
| Original circle | 5.825 / 6.061 | 55.670 / 55.962 | 12 / 367 |
| Ellipse before removing duplicate rays | 6.956 / 7.348 | 150.596 / 158.925 | 12 / 1,047 |
| Ellipse with exact endpoint reuse | 5.536 / 5.861 | 57.639 / 64.554 | 12 / 365 |

The original test placed the just-outside capsule at x=.551 m.
For all three measurements it stood at .801 m to remain outside both.
Duplicate detection keeps repeated samples from repeating identical
blocked rays. It cannot eliminate the cost of additional distinct witnesses.
A single blocked stock sample or more eligible actors can still cost more.
These small measurements describe this workload only.

## Mod compatibility

The existing `data.player-attacks-v2` capability and nested
`player-contact-v1` schema support the new pair of fields. Each accepts
finite numbers from 0.001 through 5 m. A complete old profile with
`radius` alone retains its original circular calculation, including
boundary rounding. A profile with mixed forms or one axis missing is
invalid. Package order, loose precedence, field provenance, mapping,
capture, content locks and exact-profile restore checks still apply.
Mods patch the complete contact field. No migration is required for
existing single-radius mods. A save tied to a different resolved stock
profile can fail compatibility checks. No old-save migration was added.

The [PH mod fixture](../../../main_project/tests/ph_melee_mod.gd)
first publishes a package with exclusively legacy radii. Invalid
cap −1 is attributed to the package with no partial actors or
definitions. Repair to cap 1. The selected direct profile retains
radius 0.25 m and the second rat stays at 12 HP. The alternate
direction still maps to the wildcard sweep. In a new process,
a complete loose override wins over the legacy package, with
0.45 / 0.30 m radii and cap 0. The first rat dies and the second
has 7 HP. Save after recovery. A third process restores that save
with the same definitions. Corpse, loot, weapon, HP, practice and
serial match. Zero combat draws on load. A fresh gesture starts
swing 2 with the same loose radii.

## Privateer's Hold

The [controlled PH encounter](../../../main_project/tests/ph_melee.gd)
keeps both existing paired-rat poses. For the fifth trial, change yaw
from 82° to 64° at 44° downward pitch. On both headless and rendered
runs the second rat's centre was 0.602 m sideways from aim. Even the
closest edge of its 0.30 m radius capsule lay 0.302 m off axis, beyond
the original circle. The accepted second witness was approximately
0.488 m sideways and 0.032 m below aim, 1.289 m from the origin.
One charge, two settlements. The rendered `wide-impact.png` shows
two impacts. The first rat had 4 HP left and the second 7 HP. At the
original yaw, killing the first rat still allowed the second hit, both
with Attack held and after release. These trials control equipment,
positions and health. They do not assess subjective play feel.

### Matched rendered cost

Compared with the [last C measurement](M3-PLAYTEST-01-C-2026-12-29.md#matched-costs)
on the original circle. Same Windows Godot 4.7.2 ed1daf0bf, D3D12
Forward+, Intel UHD 630, 1152 × 648, VSync, 60 Hz physics, one engine
at a time. Same five ordered PH sessions with 42 residents and
`-AIDetails`, no screenshot readback. Each has 88 physics ticks.
Nearest-rank median / p95 / maximum in ms. Marker is the first draw
crossing tick 27, host physics and combat phase at that tick. Short
runs include the observers and cannot establish tail equivalence.

| Trial | Draws | Draw ms | Physics ms | Marker ms |
| --- | ---: | --- | --- | --- |
| Idle, original | 88 | 16.676/16.834/19.591 | 6.610/8.952/14.754 | 16.778/6.035/0.280 |
| Idle, ellipse | 88 | 16.668/16.840/22.022 | 6.657/7.547/15.391 | 16.661/6.031/0.277 |
| Survivor, original | 88 | 16.649/17.799/37.509 | 7.547/10.900/31.001 | 22.999/18.948/13.298 |
| Survivor, ellipse | 88 | 16.670/16.909/33.215 | 7.627/9.012/28.594 | 33.215/28.594/18.018 |
| Kill, original | 85 | 16.653/24.573/86.311 | 6.836/13.513/19.595 | 86.311/19.103/13.878 |
| Kill, ellipse | 79 | 16.668/24.436/134.093 | 6.906/9.569/35.881 | 134.093/35.881/28.073 |
| Pair, original | 86 | 16.643/18.121/33.354 | 8.262/11.143/29.096 | 33.354/29.096/22.865 |
| Pair, ellipse | 88 | 16.655/18.516/37.389 | 8.320/12.172/32.947 | 37.389/32.947/26.226 |
| Kill first, original | 88 | 16.650/17.287/40.375 | 8.018/11.074/28.398 | 40.375/28.398/23.284 |
| Kill first, ellipse | 87 | 16.667/16.883/43.200 | 8.059/9.698/31.196 | 43.200/31.196/25.840 |

The candidate / actor read / ray counts stayed at 0/0/0 idle, 1/2/2
single and 2/4/4 pair. Both paired trials changed the first contact
from (17.456, 13.572, −7.148) to (17.404, 13.561, −7.202).
That nearer point qualifies under the wider profile. The pairs now
require two hit classifications each, previously zero. The single
kill uses the same point and zero classifications in both runs.

A repeat with identical settings and counts gave these results.

| Trial | Draws | Draw ms | Physics ms | Marker ms |
| --- | ---: | --- | --- | --- |
| Idle | 88 | 16.666/16.837/21.187 | 6.611/8.128/14.083 | 16.631/5.986/0.285 |
| Survivor | 88 | 16.668/16.794/25.349 | 7.556/8.862/21.270 | 25.349/21.270/15.590 |
| Kill | 83 | 16.677/16.852/99.351 | 6.687/7.989/20.399 | 99.351/20.399/15.388 |
| Pair | 87 | 16.649/18.257/35.447 | 7.979/12.974/30.987 | 35.447/30.987/24.670 |
| Kill first | 89 | 16.644/19.877/41.886 | 7.764/11.099/30.170 | 41.886/30.170/25.106 |

First-kill draws spanned up to 4, 7 and 5 physics ticks respectively
in the baseline, first ellipse and repeat. The first-kill hitch predates
this change and remains open. Most of the long draw interval falls
outside the measured combat phase. Both ellipse trials spent more time
in that phase at impact than the baseline. These timings cannot isolate
the cause. Additional eligible witnesses and newly admitted targets
can increase swing cost. No work moved to idle or to future frames.

## Focused checks and retention

Run from the repository root with PowerShell 7. H is headless and R is
rendered. Use the mode and focus shown below, adding `-AIDetails`
for the timed runs and `-SourceRun` with the prop-loose output path
for the reader. For rendered physical checks omit `-Headless`.

```powershell
& ./main_project/tools/review_physical_settlement.ps1 -Transient -CleaveOnly -Headless
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus prop-cleave
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./tools/validate_documentation_indexes.ps1
git diff --check
```

Only this follow-up's outputs under `main_project/tests/.runs/` are
listed. The earlier rendered baseline remains in the original C ledger.

| Check | Passed | Output root |
| --- | ---: | --- |
| Cleave only H, original | 361 | `physical-review-bd63b4993fa94110be422127a73d686e` |
| Cleave only H, first ellipse | 403 | `physical-review-d139ecfe1ae1495c932c4843f3ef2b15` |
| Cleave only H | 405 | `physical-review-c6b7dabc6d664b7b9515f6638d82b1e1` |
| Cleave only R | 405 | `physical-review-80c7caf2a5d14c2aa246f392a4fc97f3` |
| prop-cleave H | 250 | `ph-population-headless-4c01c4fc2fe749499322be2fe74fae2a` |
| prop-cleave R | 270 | `ph-population-rendered-e2f47289707143739206fb817647e0b8` |
| prop-melee R with details | 231 | `ph-population-rendered-19dc0ac2b9de4bbb8125fc61800738a9` |
| prop-cap H | 56 | `ph-population-headless-4b0c25262e2d4e15ade2e600fc733eb5` |
| prop-loose H | 66 | `ph-population-headless-e7d7c1fb7b4a4388b51cc97c98747201` |
| prop-melee-reader H | 25 | `ph-population-headless-45115ff8e8274098acc9022d3ccc9fcf` |
| Stock H | 11 | `launch-audit-headless-7bbf9f3ab8414de39ad2727302f7b290` |
| prop-melee R repeat with details | 231 | `ph-population-rendered-46f61a4cc6c84df1b07a2fb8091f1f7c` |

Stock matches the reviewed 75 domains, 98 resources and 41,242
records. No inventory adjustment. Headless logs reported the Windows
root certificate store access error. All local checks completed.
Rendered runs had clean stderr. The launchers compacted disposable
state and retained the receipts, archives, source identities, results,
logs and applicable fight captures.

Focused follow-up only. PH-25, parent IMP-019
and M3 acceptance remain open. M4 stays on hold. Comprehensive
qualification and Windows exports are deferred, awaiting explicit
user instruction and authorization.
