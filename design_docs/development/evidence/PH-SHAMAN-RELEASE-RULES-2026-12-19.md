# PH-12 · Published spell rules at release

19 December 2026 · IMP-041 · NPC-016-D04/D05 · Windows · Godot 4.7.2
stable official ed1daf0bf · base `d238b55`

## Performance

**The two simultaneous releases took 8.700 → 8.336 ms** in the matched
headless comparison, down 0.364 ms (4.2%). Their four full compatibility
requests and two further defense policy reads took **0.599 → 0.127 ms**,
down 0.472 ms (78.8%). The earlier [8.574 ms result](PH-SHAMAN-RELEASE-CONTACT-2026-12-19.md)
used the same runtime before the new timers. All 748 tracked inputs
matched that earlier implementation at the start of this work. Use the
fresh, equally instrumented controls to estimate this change.

Times in milliseconds on physics tick 16. Each row is a fresh game
process. Take the median per column. Sum the two releases within a run
before taking the median. Rules is already part of the release cost,
which is inside MAGIC and the physics tick.

| Run | Shield | Shock Touch | Both | Rules | MAGIC | Tick | Draw interval |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Headless before 1 | 3.107 | 5.727 | 8.834 | 0.611 | 9.172 | 16.179 | — |
| Headless before 2 | 3.165 | 5.462 | 8.627 | 0.598 | 8.966 | 16.347 | — |
| Headless before 3 | 3.189 | 5.511 | 8.700 | 0.599 | 9.036 | 16.144 | — |
| **Before median** | 3.165 | 5.511 | **8.700** | **0.599** | 9.036 | 16.179 | — |
| Headless after 1 | 2.912 | 5.232 | 8.144 | 0.129 | 8.480 | 15.866 | — |
| Headless after 2 | 3.084 | 5.315 | 8.399 | 0.127 | 8.767 | 16.378 | — |
| Headless after 3 | 2.963 | 5.373 | 8.336 | 0.126 | 8.680 | 15.996 | — |
| **After median** | 2.963 | 5.315 | **8.336** | **0.127** | 8.680 | 15.996 | — |
| Rendered before | 4.361 | 5.232 | 9.593 | 0.673 | 10.174 | 18.254 | 27.474 |
| Rendered after 1 | 3.593 | 5.861 | 9.454 | 0.143 | 9.897 | 17.931 | 26.816 |
| Rendered after 2 | 3.299 | 5.381 | 8.680 | 0.147 | 9.098 | 17.614 | 24.104 |
| Rendered after 3 | 6.779 | 6.317 | 13.096 | 0.217 | 13.628 | 23.325 | 32.417 |
| **Rendered after median** | 3.593 | 5.861 | **9.454** | **0.147** | 9.897 | 17.931 | 26.816 |

The 32-tick [room fixture](../../../main_project/tests/ph_shaman_cases.gd)
uses both original flag-6 residents with fixed placement, hostile sight,
a stationary player, Enhanced rules, 60 Hz physics and a 60 FPS cap.
Keep the seed ending in 83 hex after 31 zero bytes. Run
`& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-pair -AIDetails`
and separately `-Mode rendered`. Four fresh controls passed 38 checks
each. Six final launches passed 40 each including the new reuse checks.
The intermediate smoke pass is excluded. The optional timers cover
compatibility calls and the two disjoint reads for live interception,
once per measured tick. They exclude executing the defense stages.

- Both chose and started on tick 4. Each cast requested full compatibility
  twice. Two initial builds, two hits and one resolved policy read replaced
  four builds and four policy reads. Median headless rules at first use
  went 0.534 → 0.356 ms. Enemy spell work went 12.944 → 12.725 ms.
  The entire decision tick grew 19.416 → 20.352 ms. In those two middle
  runs non-spell work rose 6.635 → 7.642 ms including sensing at
  1.943 → 2.688 ms. The extra time was outside the enemy spell phase.
  Headless MAGIC medians during ticks 5–15 were 0.266 → 0.268 ms and
  during ticks 17–32 were 0.009 → 0.009 ms.
- On tick 16, both the caster and receiver checked each effect. Four hits
  replaced four builds and all six policy fetches disappeared. Two live
  defense requests still ran. Four admission checks, one unchanged-stat
  check, one exact touch sweep, all 43 exclusions and 11 detailed poses
  remained. Both paid 5 (230 → 225), Shield power was 85 and Shock Touch
  took the player from 45 to 41 health. Offline comparisons matched events,
  contacts, RNG, effects, cues, submissions, language, both residents,
  cooldowns, target and query counts. Exclude process-local RIDs. Verified
  the fixture, per-mode environment, engine hash and all 58 classic sources.
  Only casting, health effects and the Shaman assertions changed among the
  748 inputs between the fresh timed groups.
- Each rendered draw containing the releases had just tick 16. Forward+
  D3D12, Intel UHD Graphics 630, 1152 × 648. The three final rule times
  were all lower than the single fresh control. The total release median
  was 0.139 ms lower. Keep the slow third run. Its admission and geometry
  timers rose to 1.858 and 1.839 ms from 1.057 and 1.101 ms. Player motion
  also rose from 1.861 to 3.033 ms. The two releases outside the measured
  rules took 12.879 ms. All four hits still occurred. The available timers
  cannot isolate the source of the spike. Rendered tick 4 also varied
  (21.900 ms control, 22.661–27.120 ms after), with first-use rule time
  0.570 ms before and 0.358–0.502 ms after. No consistent full-frame or
  60 FPS improvement is established.

## Implementation and mod support review

1. **3A.** The [health receiver](../../../main_project/scripts/magic/health_effects.gd)
   resolves the winning [counter policy](../../../main_project/scripts/magic/countermagic.gd)
   lazily. Share only the private successful projection with the stock
   fingerprint and interception paths. A missing required stock policy
   rejects preparation and can be read again. Keep the legacy resistance
   normalization, independent permissions and current rolls. Public
   projections remain detached. No new mod settings or shipped data.
2. **3B.** Build one fingerprint string per eligible single effect on
   demand. Models and composition are checked on each request. Require
   the stock registry and relevant stock owners. Drop prepared values
   on registry or ticket change, relevant provider replacement and
   retirement. No growing set of spell combinations or past casts.
   Eligible added effects benefit without a list of spell IDs. The
   normalized models, policy and full target price table are independent
   of actor, spell magnitude and live payment. Door practice, bundles,
   interactive and other externally supplied models keep their original
   calculation. Custom provider callbacks remain individual. Both delivery
   barriers, exact payload digest and current recipient checks still run.
   Native state stores no cache, issuer identity or new format.
3. **Review fixes.** [Casting](../../../main_project/scripts/magic/casting.gd)
   previously returned its borrowed cost model from a public point read.
   A nested edit could change pricing under a prepared signature. Check the
   current publication on the public read and return a detached model.
   Stock internal readers borrow locked terms. Derived readers retain
   their existing method signatures and dispatch. Health also held a
   second copy of a timed model across provider changes. Keep only its
   published routing ID and ask the current timed owner. This allows a
   replacement timed model to change on each read.
4. **Scope.** Work is proportional to distinct eligible definitions
   actually used in the current publication. Keep one resolved policy
   including any permission overrides. The lookup requires no idle scan
   or startup warming. No new records, scheduling, roll order, gameplay
   timing or AV change. The timings cover the two real effects in this
   fixture. Different mod content, bundles and larger encounters can
   have different savings.

## Focused checks

- The [small owner suite](../../../main_project/tests/npc_spell_cooldown_cases.gd)
  ran headless with isolated application storage, engine log and input
  hashes. 107 checks passed after review. Controlled registry records
  exercised changed cost, new issuer with equal ticket, missing policy
  and retry, independently changing counter, timed and cost providers,
  detached public results, multi-component fallback and retirement.
- The [counter review](../../../main_project/tests/magic_counter_cases.gd)
  rejected an invalid package before publication (3 checks). The real
  package plus loose override passed 26 checks. The new absorption source
  received its own fingerprint. The legacy two-stage order retained the
  loose winner with resistance appended. Editing a separate public policy
  result left absorption disabled for the two-hit spell. The spell dealt
  14 damage, created no single-effect entry for those hits and the timed
  source retained its native model checks.
- [Shaman mod](../../../main_project/tests/ph_shaman_mod.gd) passed
  32 checks including rejected contributions, recovery, added ID,
  package and loose precedence. The custom Strength casts at ticks 16
  and 35 each paid 110 and applied 11, extended one source and expired.
  Both attribute checks ran the full numeric path.
- The blocker course passed 37 checks. Shock Touch cancelled before debit
  or damage and retained its cooldown. The custom world passed 54 checks
  including its own contact callbacks, current learned settings, price
  agreement, stale selection rejection and the exact sweep comparison.
- The [NPC flight course](../../../main_project/tests/enemy_spellcasting_cases.gd)
  passed 107 writer checks and 29 checks in a separate reader process.
  It covered an interrupted unpaid cast and paid flight reconstruction.
  The receiver retained the original canonical payload digest and ticket
  on an exact retry. Both a changed rules fingerprint and changed power
  failed without replacing it. The original flight completed without a
  second cast. Active timed model hydration still calls the unchanged
  timed owner directly. The [previous timed native evidence](PH-SHAMAN-RELEASE-CONTACT-2026-12-19.md)
  is retained for that path. It was not rerun here.

Run `res://tests/npc_spell_cooldown_cases.gd` with the Godot console
using `--headless --path main_project --script` and disposable APPDATA,
LOCALAPPDATA and log paths. For the mod courses use
`& ./main_project/tools/verify_magic_counter.ps1 -Mode headless -Stage invalid`
then `-Stage review`. For flight use
`& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage native`.
Use the same population command with `-Focus shaman-mod`,
`-Focus shaman-pair-blocked` or `-Focus shaman-pair-custom`.
The Windows root certificate store warning remained. All inputs were local.

## Local evidence

Exact task-owned roots under `main_project/tests/.runs/`. Verification
used disposable storage. The early owner and smoke runs precede final
provider and missing-definition handling. They are excluded from the
final comparison.

| Check | Folder |
| --- | --- |
| Owner with timers · 91 | `npc-spell-cooldown-9b641e79d08646ad83c5e0940621063d` |
| Headless before 1 | `ph-population-headless-a01bee0189f845c5bb25386aab165068` |
| Headless before 2 | `ph-population-headless-272b471e6553485480d823c46b7e3d5e` |
| Headless before 3 | `ph-population-headless-f82ff82fba894c38a18a65d670c1b916` |
| Rendered before | `ph-population-rendered-7a9d47622795480da649dbb7d2d35548` |
| Initial implementation · 91 | `npc-spell-cooldown-95aa85d595054f048826e1193858fdf7` |
| Early headless pair · 40 | `ph-population-headless-d795a780c21541199b4d570317a59561` |
| Owner with new cases · 107 | `npc-spell-cooldown-49f59b40d48a4b7e83de9d179aa77947` |
| Final owner · 107 | `npc-spell-cooldown-d1013b8179bb436bba0222c659edb0e0` |
| Invalid counter · 3 | `magic-counter-headless-2d3bda7d5fe0453391410618d3abe5b0` |
| Modded counter · 26 | `magic-counter-headless-05f7f1ec8c51447b9808265b93a8c61f` |
| Shaman mod · 32 | `ph-population-headless-7184e90afd9f4fdb906033565f23ccf0` |
| Headless after 1 | `ph-population-headless-3ba97105b9084789926fb226f7fc2715` |
| Headless after 2 | `ph-population-headless-5e69f60a35c94b9488146c4797db8a0d` |
| Headless after 3 | `ph-population-headless-b24b6980ffae4e55887e7b99c8cd14a7` |
| Rendered after 1 | `ph-population-rendered-fa1b1e001df24432a89131b03c00b5ac` |
| Rendered after 2 | `ph-population-rendered-8a4022f6db724f75b66c5d0e49d73547` |
| Rendered after 3 | `ph-population-rendered-1acf9513ac1f4055a30edaf64f0051c6` |
| Flight · 107 + 29 | `enemy-spellcasting-headless-8e54b271341945b0a4d4a0bb72e8940c` |
| Blocked release · 37 | `ph-population-headless-e1709b271b1849949368c59a97f421e3` |
| Custom world · 54 | `ph-population-headless-9a47f92b89c04af2a7c11f7e4cf7d9f0` |

After all children exited, checked the exact 21 inactive roots,
recoverable archives and entry hashes. Kept 201 files including reports,
logs, identities and archives with 216 inputs. Compacted 256 disposable
files (6,876,844 logical bytes). No copied project or export was produced.
Prior evidence directories remain untouched.

Targeted implementation and mod review only. Parent IMP-041, human
acceptance, milestone and joint gates remain open. Comprehensive checks,
broad performance/platform sweeps and Windows debug and release exports
remain deferred, awaiting explicit user instruction and authorization.
