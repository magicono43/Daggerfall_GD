# PH-12 · Direct release and timed attribute checks

19 December 2026 · IMP-041 · NPC-016-D04/D05 and MAGIC-004-D01 · Windows · Godot 4.7.2 stable official ed1daf0bf · base `6070380`

## Results

Median combined release time dropped from **9.903 to 9.116 ms**, a saving
of **0.787 ms (7.9%)** across three headless runs per version. The two
changed steps together fell from **1.848 to 1.098 ms (40.6%)**.
The release checks saved 0.345 ms (28.1%) and Shield attribute validation
saved 0.406 ms (65.4%) by their separate medians. Both effects occurred
in one physics tick and in the same rendered draw. There is no demonstrated
frame-rate improvement.

Follow-up to [the shared release path](PH-SHAMAN-RELEASE-2026-12-19.md).
The original 10.243 ms was a different sample. The current comparison uses
new measurements with identical timers before and after. Run the
[room fixture](../../../main_project/tests/ph_shaman_cases.gd) through
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-pair -AIDetails`.
Use `-Mode rendered` separately. Each sample is a fresh process and an actual
pair of paid casts. No repeated casts or extra preparations in a sample.

### Same tick in Privateer's Hold

The fixture confirms both weighted flag-6 residents in their original rooms
before bringing them together in the first room, ±0.8 m sideways and 2.01 m
forward of the checked arrival. Held fixed the 60 Hz simulation, 60 FPS cap,
DATA opening, Enhanced rules, stationary player and 32-byte seed ending
in 83 hex after 31 zero bytes. Only test code repositions bodies.
See [how to read the timers](../PERFORMANCE_ENGINEERING.md#local-profiling).

| Run | Admission | Attributes | Both checks | Shield | Shock Touch | Both releases | MAGIC | Tick 16 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Before 1 | 1.295 | 0.647 | 1.942 | 4.210 | 6.121 | 10.331 | 10.693 | 17.768 |
| Before 2 | 1.223 | 0.607 | 1.830 | 3.873 | 5.862 | 9.735 | 10.053 | 16.956 |
| Before 3 | 1.227 | 0.621 | 1.848 | 3.933 | 5.970 | 9.903 | 10.235 | 17.311 |
| Before median | 1.227 | 0.621 | 1.848 | 3.933 | 5.970 | 9.903 | 10.235 | 17.311 |
| After 1 | 0.882 | 0.218 | 1.100 | 3.383 | 5.952 | 9.335 | 9.690 | 17.175 |
| After 2 | 0.885 | 0.213 | 1.098 | 3.356 | 5.685 | 9.041 | 9.370 | 16.375 |
| After 3 | 0.863 | 0.215 | 1.078 | 3.304 | 5.812 | 9.116 | 9.425 | 16.399 |
| After median | 0.882 | 0.215 | 1.098 | 3.356 | 5.812 | 9.116 | 9.425 | 16.399 |
| Rendered before | 1.513 | 0.653 | 2.166 | 4.154 | 6.562 | 10.716 | 11.105 | 19.175 |
| Rendered after | 1.136 | 0.230 | 1.366 | 4.155 | 6.325 | 10.480 | 10.887 | 18.731 |

All times are milliseconds. Four admission checks around delivery preparation
and the one timed-source check are disjoint. Their sum is nested in the
combined releases, inside MAGIC and then the full physics tick. Take the
sum of Shield and Shock Touch times in each process before the median.
The full tick also includes unrelated work. These are local wall times.

Forward+ D3D12, Intel UHD Graphics 630, 1152 × 648. The single rendered
comparison showed lower release and physics costs but a longer completed
draw interval, 24.034 → 26.819 ms. Both draws contained only tick 16.
Process time was 2.703 → 2.669 ms. Both submitted 154 calls and 3,057
primitives, with unchanged pipeline counts through the course. The extra
elapsed time lies outside the measured physics and process work. The cause
is unresolved. No increase in submitted work was observed. The remaining
single-tick draws excluding initialization, decisions and release had
median intervals of 15.518 → 15.259 ms.

Headless, the median physics tick improved by 0.912 ms. One final release
tick still exceeded 16.67 ms. The median of per-run median MAGIC times
for the other 29 ticks, excluding initialization, decision and release,
was 0.078 → 0.075 ms. During wind-up alone (ticks 5–15) the median was
0.256 → 0.267 ms. First-use and steady frame costs vary. No new work
is scheduled outside the existing checks.

## Implementation

1. On direct NPC self and touch releases, compare the full learned selection
   in place through [MAGIC](../../../main_project/scripts/magic/spellbook.gd).
   Keep the source, entry revision, current actor/session, publication,
   fingerprint, settings and live-provider checks on each side of restrictions.
   [Casting](../../../main_project/scripts/magic/casting.gd) uses the existing
   provider IDs for the current registry and publication. No candidate
   batch, skills, magicka, cost, eligibility or combat result survives to
   authorize a release. Requote current CHAR facts before and after receiver
   preparation. Cold lookups still resolve the published effect. Other
   provider compositions retain ordinary individual capture and pricing.
   Player admission, projectile and area release are unchanged.
2. [CHAR](../../../main_project/scripts/char/magic_modifiers.gd) now reads one
   baseline policy within each qualified source validation. Positive,
   negative, cap and NPC fatigue bounds still apply. With no existing or
   proposed timed fortification, numeric projection or attribute damage,
   check the permanent values and the current derived attributes directly.
   This avoids constructing two sets of zero contributions and issuing
   eight individual attribute projections. [Timed effects](../../../main_project/scripts/magic/timed_effects.gd)
   inspects every candidate and current source, including suppressed and
   cap-only effects. Mixed cases still validate future numeric combinations.
   This applies to any eligible recipient, including the player. The
   unchanged path still grows with the actual sources on that recipient.
   No ID-specific tuning, new spell limit or persistent preparation.

The two checks run at release and timed application. Idle progression,
cooldown, selection, collision, RNG and release order are unchanged.
Nothing moves into menu publication. Counters are enabled in the fixture
only and cleared after the selected interval, teardown or retirement.
No action history, new SAVE field or migration. The receiver still checks
the exact payload independently, with payment and retry semantics unchanged.

## Mod review and behavioral checks

* **Repair.** Health and timed model caches compared numeric publication
  tickets without checking the issuing registry. In a controlled owner test,
  replacing the registry at the same ticket returned 3 for the health model,
  timed model and policy where each replacement specified 5. Both now require
  registry identity and publication to match. The regression also checks
  an ordinary ticket advance. No registry or provider retained by the ID.
* In the normal approach, Invisibility and Shock Touch released on ticks
  16 and 215. All four checks used the prepared book. Invisibility used
  the unchanged attribute path. The mod course rejected bad cooldown and weight
  data before a corrected publication, resolved package and loose winners
  and cast `review-strength` twice. Both paid 110 for strength 11,
  extended one source and allowed it to expire. All four book checks
  qualified. Both Fortify applications kept full numeric validation.
* Replacing the contact world during wind-up kept all three contact calls,
  both sweeps and four individual admissions. Restoring it restored direct
  eligibility. Current Shield priced identically through both paths.
  Stale revisions, changed settings, a cap-only overflow and damage that
  would strand an NPC without fatigue capacity all failed as expected.
* A new obstruction during wind-up cancelled Shock Touch without retargeting.
  The caster retained 230 magicka and the cooldown. Player health stayed 45.
* Two supplemental checks initially failed on stale fixture assumptions.
  [NPC attributes](../../../main_project/tests/magic_attribute_cases.gd)
  had removed the bow route needed by the shared Archer and Thief profiles.
  Restoring it after the four existing options let the original checks run,
  including masked damage, repair, and payment. The [timed save case](../../../main_project/tests/magic_timed_cases.gd)
  held host physics before it prepared the current automap visit. It now
  explicitly calls the same owner and asserts readiness before capture.
  The writer and new process verified current source state, suppression
  and expiry without replay. Neither correction touched the game.

## Verification and limits

Every stock pair chose and began casting on tick 4. On tick 16 each paid
5 magicka (230 → 225). Shield had power 85. Shock Touch reduced the
player's health from 45 to 41. The sweep read 51 poses once. The original
targets and melee cooldowns held. Logical draws were 8 tactics, 4 combat
and 5 magic. Compared all 32 ticks, events, effect outcomes, cues, poses,
decisions and RNG offline, excluding process-specific handles and clocks.
Checked 748 identified inputs per PH build, including five changed runtime
scripts and the observed fixture, with the same 58 classic sources. The two
supplemental fixture repairs have no effect on these inputs. Matched the
final sources again after both repairs. The exploratory pair before the
registry fix is excluded from the comparison.

Headless unless marked rendered. Use the same PH command with the indicated
focus for the variants. Run `tests/npc_spell_cooldown_cases.gd` via
`--headless --script`, `verify_magic_attributes.ps1 -Mode headless -Stage npc`
and `verify_magic_timed.ps1 -Mode headless -Stage native` for the focused
owner, attribute and restore checks. The known root certificate store
warning did not prevent testing. Initial failures below remain recorded
separately. Paths are relative to `main_project/tests/.runs/`.

| Course | Result | Local directory |
| --- | --- | --- |
| Owner baseline | 78 passed | `npc-spell-cooldown-d14c0504f972466f9c8e5630be77f946` |
| Pair before 1 | 36 passed | `ph-population-headless-d60f0158c0144c1091eaf72d8806f335` |
| Pair before 2 | 36 passed | `ph-population-headless-6bb64adee5d14111a2d2a8ab6d65f909` |
| Pair before 3 | 36 passed | `ph-population-headless-869a5572a8e24378bcdba6657e31df26` |
| Pair rendered before | 36 passed | `ph-population-rendered-5a5bf3a41d0546d1b6352518e9e17844` |
| Owner before review | 78 passed | `npc-spell-cooldown-a0086b45c77c42a78ca71b186a924d53` |
| Pair before review | 38 passed | `ph-population-headless-d36b243ec77d4fd2a0763536906304d8` |
| Owner registry replacement | Reproduced stale values | `npc-spell-cooldown-e2bc87132d5f46c981ad9db424a50298` |
| Owner after repair | 81 passed | `npc-spell-cooldown-5979088d10104f4faca08e256fbbb0b0` |
| shaman-pair-custom | 46 passed | `ph-population-headless-5b02b88e59874fb096a1f97e7dd111d3` |
| shaman-mod | 32 passed | `ph-population-headless-16d436666fe94d54a0e44ca98f5aa39f` |
| shaman | 63 passed | `ph-population-headless-d5d0889f848446e3a47f710629d8c12c` |
| Pair after 1 | 38 passed | `ph-population-headless-0641b1d1e5a44613a9cf60c512e002ab` |
| Pair after 2 | 38 passed | `ph-population-headless-74be2d03c8e845ac958668766190e983` |
| Pair after 3 | 38 passed | `ph-population-headless-3de45bb255124824bfea14aaf4c90b4d` |
| Pair rendered after | 38 passed | `ph-population-rendered-9b302005c43f49579c36dee167bda804` |
| shaman-pair-blocked | 36 passed | `ph-population-headless-1d614f5df82944f3963f24399b31df7b` |
| NPC attributes setup | Bow route missing | `magic-attribute-headless-3d3499aae1244510b5810a1b71de165e` |
| Timed save setup | Map visit missing | `magic-timed-headless-259d8ca0d83444fe9ba2709ee2ebb018` |
| NPC attributes corrected | 55 passed | `magic-attribute-headless-995c741c380d49cdb9021b9057e262ee` |
| Timed save and fresh reader | 70 + 16 passed | `magic-timed-headless-f2fb1c6d28194e1c9e15430bea44adac` |

Verified inactive outputs and archive hashes in these 21 roots. Kept
195 files (3,491,933 logical bytes) including reports, logs, fixture
inputs, source hashes and recoverable saves. Compacted 241 files
(4,167,439 logical bytes), including 221 archived inputs. No historical
run directories included.

No shipped DATA records, UI, progression or acceptance change. No larger
caster group or sustained frame-pacing claim. Parent IMP-041, joint,
milestone and human playtest gates remain open. Comprehensive verification,
broad regression, stress and platform sweeps and Windows debug/release
exports remain deferred, awaiting explicit user instruction and authorization.
