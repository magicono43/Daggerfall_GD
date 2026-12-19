# PH-12 · Spell serialization and touch contact

19 December 2026 · IMP-041 · NPC-016-D04/D05 · Windows · Godot 4.7.2
stable official ed1daf0bf · base `6070380` with the earlier
[release checks](PH-SHAMAN-RELEASE-CHECKS-2026-12-19.md) in the working tree

## Performance

The median combined release fell **9.588 → 8.574 ms**, a saving of
**1.014 ms (10.6%)**. Context reads fell 1.156 → 0.917 ms (20.7%).
The full tick improved 16.996 → 16.537 ms (2.7%). One final headless
tick still exceeded the 16.67 ms interval at 60 Hz. The prior 9.116 ms
was a separate sample on the same starting implementation. Use the fresh
matched comparison for this change.

| Sample | Shield | Shock Touch | Both | Context | MAGIC | Full tick |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before 1 | 3.484 | 5.781 | 9.265 | 1.156 | 9.699 | 16.986 |
| Headless before 2 | 3.648 | 5.940 | 9.588 | 1.154 | 9.937 | 16.996 |
| Headless before 3 | 4.694 | 9.572 | 14.266 | 1.800 | 14.830 | 25.384 |
| Headless before median | 3.648 | 5.940 | 9.588 | 1.156 | 9.937 | 16.996 |
| Headless after 1 | 3.189 | 5.868 | 9.057 | 0.995 | 9.414 | 16.951 |
| Headless after 2 | 3.101 | 5.335 | 8.436 | 0.908 | 8.771 | 16.227 |
| Headless after 3 | 3.153 | 5.421 | 8.574 | 0.917 | 8.919 | 16.537 |
| Headless after median | 3.153 | 5.421 | 8.574 | 0.917 | 8.919 | 16.537 |
| Rendered before | 4.159 | 5.700 | 9.859 | 1.269 | 10.327 | 19.502 |
| Rendered after 1 | 3.352 | 6.915 | 10.267 | 1.127 | 10.679 | 20.058 |
| Rendered after 2 | 4.570 | 5.166 | 9.736 | 1.193 | 10.351 | 20.295 |
| Rendered after 3 | 3.529 | 5.677 | 9.206 | 1.167 | 9.622 | 18.581 |

Milliseconds on physics tick 16. Both is the sum of the two synchronous
release calls in each process. Medians are taken per column across three
independent headless launches. Context is the accumulated cost of gathering
geometry inside the releases. It excludes the exact sweep. MAGIC contains
both releases and is part of the full tick. No nested times added together.
Retained the slow third baseline, which also showed slower admission
(1.261 ms), context (1.800 ms) and full-tick processing (25.384 ms).
All three new release times were below the fastest fresh baseline.
Run variation matters. The headless median tick for decisions and starts
(tick 4) went 20.850 → 21.092 ms while that tick's MAGIC time went
0.263 → 0.251 ms. Median MAGIC time during wind-up (ticks 5–15) went
0.277 → 0.271 ms. Outside initialization, decision and release the
median of per-run median MAGIC times went 0.077 → 0.078 ms.

Forward+ D3D12, Intel UHD Graphics 630 at 1152 × 648. All rendered
samples contained both releases in one draw with only tick 16. The
first new run had higher release time despite the lower context cost,
so repeated this same rendered course twice. All three reduced context
time. The new **9.736 ms** release median was 0.123 ms below the
fresh 9.859 ms control. Run variation exceeded that difference. The [earlier rendered
observation](PH-SHAMAN-RELEASE-CHECKS-2026-12-19.md) of 10.480 ms used identical baseline input
hashes, fixture and environment. It is context only.

The completed draw interval was 27.837 ms before and 27.749, 28.352,
23.695 ms after. Process time was 2.668 ms before and 4.672, 4.296,
2.759 ms after. All four submitted 154 draw calls and 3,057 primitives,
with no new pipeline count at release. Physics also varied outside MAGIC.
There is no demonstrated frame-rate improvement. The first rendered
slowdown did not recur consistently.

## Implementation

1. [Variant resolution](../../../main_project/scripts/data/variant_resolution.gd)
   offers a separate digest for plain string-keyed JSON data. Godot sorts
   object keys as it writes JSON. This avoids allocating a recursively
   sorted copy first. The general Variant path remains available. No change
   to array order, number formatting, hashing algorithm or the number of
   comparisons. [Casting](../../../main_project/scripts/magic/casting.gd),
   [the receiver](../../../main_project/scripts/magic/health_effects.gd) and
   [timed effects](../../../main_project/scripts/magic/timed_effects.gd)
   use the plain path for cost terms, stock compatibility terms, complete
   payloads, effect operations, timed sources and model signatures. A custom
   counter keeps its policy callback and the general compatibility digest.
   No new cache, invalidation key, precomputed content, idle work or SAVE
   format. The prior investigation found 17 such operations in this pair.
   The combined runs do not isolate the individual serialization gain.
2. For direct non-door NPC touch with the stock provider chain,
   [contact](../../../main_project/scripts/combat/magic_contact_world.gd)
   takes a fresh, bounded view for each attempt and release. The tactical
   scan that shares geometry with melee still takes a complete view.
   [MOVE](../../../main_project/scripts/move/actor_placement.gd) validates
   every current roster member, collecting the full exclusion list for the
   world query. Keep the player, caster and every capsule whose enclosing
   sphere can reach the sweep. The conservative bound is the actual segment
   length plus authored touch radius, the larger of capsule radius and
   half-height, and 1 mm of boundary slack. The exact sweep still decides
   initial overlap, forward contact, visibility, obstruction and ties.
   No view survives the synchronous contact read. The frozen recipient
   still has a separate current check after payment. Player, door, area
   and projectile geometry have no new shortcut.

One release sweep still excluded all **43** bodies. It constructed three
detailed poses for the player and both Shamans, down from 43. Six separate
aim and recipient reads still needed eight more. Total detailed poses fell
from 51 to 11. This is still linear in resident count per touch and can
retain all poses in a dense group. No new limit on authored bodies or
spells. No scheduling, targeting, gameplay odds or visual change.

## Mod support and verification

The [pair fixture](../../../main_project/tests/ph_shaman_cases.gd) checks
the original two flag-6 residents before placing both in the same room.
The player stood still. Enhanced rules, starting date, 60 Hz physics,
60 FPS cap, seed ending in 83 hex after 31 zero bytes, and placement at
±0.8 m across and 2.01 m forward were fixed. Run from the project root with
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-pair -AIDetails`.
Repeat in rendered mode separately.

The launcher identified 748 runtime inputs and 58 classic sources per
pair. Compared the baseline and final reports offline, checking the
same engine, Git revision, environment per mode, fixture and source identities. The
expected changes were six runtime scripts and the room fixture. The
pre-review integration run is excluded from the final timings.

All 32 ticks matched on clock, positions, residents, cooldowns, choices,
aim and query counts for the decision step. Compared effects, cues,
arrival, contacts, language, RNG and events, excluding process-local RIDs.
Both actors chose and started on tick 4 and released on tick 16. Each
paid 5 magicka (230 → 225). Shield power was 85. Shock Touch hit the
player (45 → 41 health). Logical draw counts were 8 tactics, 4 combat
and 5 magic.

* **Custom script repair.** A first version added an optional argument to
  the existing contact reader. A maintained GDScript override with the
  original signature then failed to load. Restored the signature, split
  out the internal gather operation and reran the same owner test.
  [The focused owner checks](../../../main_project/tests/npc_spell_cooldown_cases.gd)
  cover the override, typed nested effects, reordered object keys, numeric
  settings, UTF-8 labels, altered debit, component order and original digest
  compatibility.
* **Body checks.** Added explicit shape, instance and tree checks before
  rejecting distant candidates. In the custom course the replacement world
  kept its three contact callbacks, seven full reads, two sweeps and four
  individual spell admissions. After restoring stock providers, compared
  every exclusion RID in order and the complete hit against a full sweep.
  A controlled detached capsule at the authored limit (1 m radius,
  3 m height) remained eligible at initial overlap. An out-of-range capsule
  remained excluded from world collision. Stale scope and missing shape
  rejected even at distance. The separate blocker course cancelled without
  retargeting, debit or damage. Cooldown still applied.
* **Actual mod publication.** The Shaman mod fixture rejected a ranged
  category in the shared cooldown and rejected an invalid package weight
  despite an unrelated loose patch. After correction, `review-strength`
  reached the learned book, used the winning loose priority and cost, and
  retained its package power. Both casts (ticks 16 and 35) paid 110 and
  produced Strength 11. One source extended and expired. The caster then
  lacked magicka. Numeric validation ran for both Fortify applications.
* **Current native state.** Run
  `& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage native`
  and `& ./main_project/tools/verify_magic_timed.ps1 -Mode headless -Stage native`.
  Each has a separate reader process. The [enemy flight case](../../../main_project/tests/enemy_spellcasting_cases.gd)
  exercised unpaid cancellation, real paid flight, current magicka, cooldown
  and remaining flight time. The receiver compared the restored payload
  with the original canonical digest. It kept the ticket on an exact retry,
  rejected an altered power level and then resolved the original flight
  without a second cast. The [timed case](../../../main_project/tests/magic_timed_cases.gd)
  rejected a changed model identity and restored active and suppressed
  contributions, which expired normally without replay. Both use disposable
  storage. The known root certificate warning was present.

## Local evidence

Each pair timing run passed 38 checks. The two superseded compile failures are
kept separately and excluded from timings. One needed an explicit boolean
type in the compatibility callback. The other reproduced the provider issue.
Paths are relative to `main_project/tests/.runs/`.

| Course | Local run directory |
| --- | --- |
| Headless before 1 | `ph-population-headless-efc33445abfe45e9a022db1c7bdbec41` |
| Headless before 2 | `ph-population-headless-ddcaed1ff0b549079b6d4356a1b01852` |
| Headless before 3 | `ph-population-headless-90fe454060804fb88e601361203437b3` |
| Rendered before | `ph-population-rendered-1083982cbe7e4ebeb4a660882dbdc452` |
| Owner build · superseded type inference error | `npc-spell-cooldown-7bac737c11cc4ebbb4e4681434d4517c` |
| Owner · 90 passed before review | `npc-spell-cooldown-813b128d655844629d3a55c1eb8b24c3` |
| Pair · 38 passed before review | `ph-population-headless-9c1cc8c5abf64cfaba276bdd5d302b66` |
| Owner · reproduced reader signature failure | `npc-spell-cooldown-1ff7e6b594b24791b16411149b2ff932` |
| Owner · 91 passed after repair | `npc-spell-cooldown-498141bcb9204c74a998acb0340c938a` |
| shaman-pair-custom · 54 passed | `ph-population-headless-0c3065085f52478086c79183df615c5b` |
| shaman-pair-blocked · 37 passed | `ph-population-headless-1f23ac0af487413391f2cc67e6cb2dc8` |
| shaman-mod · 32 passed | `ph-population-headless-b87dfad0d8e44f97a53a87608914ec7b` |
| Headless after 1 | `ph-population-headless-d65c9429114d47c1994da78c7b8f2540` |
| Headless after 2 | `ph-population-headless-127be9ddc9f74106abb0525b99235849` |
| Headless after 3 | `ph-population-headless-f39bc247abaf4e23987d23c74611873a` |
| Rendered after 1 | `ph-population-rendered-7f7ae76e154e4c4e921a26e631221d4c` |
| NPC flight · 106 writer and 28 reader passed | `enemy-spellcasting-headless-f350347a400c43b8baf539983b10f7fe` |
| Timed effects · 70 writer and 16 reader passed | `magic-timed-headless-333a24ed23964491a6b14630d5d2f13c` |
| Rendered after 2 | `ph-population-rendered-49c07596990c4e128e631a2787e36ee5` |
| Rendered after 3 | `ph-population-rendered-85ecf049d2534c08b960f751014ce90a` |

Verified the 20 task-owned inactive roots, archive contents and hashes.
Kept 192 report, log, fixture and archive files (3,320,805 logical bytes)
including 185 archived inputs. Compacted 225 disposable files (6,968,772
logical bytes). Earlier evidence directories were left intact.

No new shipped records. Earlier release checks and diagnostics
are context only. A build-wide performance, sustained frame rate or
larger encounter claim would require separate evidence. Parent IMP-041,
joint checks, human acceptance and milestone gates remain open.
Comprehensive verification, broad regression, stress and platform sweeps
and Windows debug/release exports remain deferred, awaiting explicit user
instruction and authorization.
