# PH Orc Shaman spell selection · Increment 1 · 2026-12-18

[IMP-041](../tasks/IMP-041.md) · [NPC-016](../../design/systems/NPC/NPC-016.md) · [enemy casting](../ENEMY_SPELLCASTING_CONTRACT.md) · [MAGIC quotes](../MAGIC_CASTING_PIPELINE_CONTRACT.md) · [COMBAT clocks](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) · [earlier cadence and baseline](PH-SHAMAN-COOLDOWN-2026-12-18.md)

## Decision and boundaries

The user authorized the performance increment and a focused mod support review
with repairs. The stock category order, uniform draw over the entire viable
category, start probabilities, RNG purposes, exact simulation offsets, melee
interval, magicka, movement and effects remain under their existing owners.
No weighted choices, emergency healing, random early exit or other tactical
rebalance. No new DATA records, dependencies, permissions or SAVE schema.

The normal loop settles TIME and sensing before NPC tactics, COMBAT, MAGIC,
movement and presentation. A 60 Hz actor has up to 16 stock opportunities per
eligible second. A faster authored clock may cross several in one packet.
The stock room had 81 checks during cooldown, repeatedly rebuilding all 15
selections even though a ranged shot was too close. A qualifying ranged shot
also asked about every other actor before knowing whether its body could
intersect the shot. Both costs grow with content or nearby population.

* MAGIC's current learned-entry lookup indexes the assigned IDs in stable
  order by delivery. It keeps one layout per queried current book. Recheck
  the book revision, assignment and DATA ticket and validate live providers
  and fingerprints on each active read. Return detached IDs. A rejected
  layout cannot displace the current valid one. Release on replacement,
  actor revocation or session retirement. Rebuild after native restore.
* NPC skips blocked categories and proves impossible ranged or touch-only
  shots with the current poses and configured geometry before copying
  candidate settings. Mixed touch and caster-area groups keep separate
  contacts. The exact same swept sphere versus capsule test narrows possible
  allied blockers along both present and predicted paths. World exclusions
  still include every body. Keep full physical sweep, actor ordering, facing,
  fresh accepted sight, actual collision, release revalidation and bow behavior.
* Only pure grouped candidates in one category can share power, recipient
  vitals, identical school contexts, restrictions and identical aim work.
  Re-read other effects, models, costs and payment policy separately. The
  scratch data expires before the choice. The retained NPC decision still
  holds its own selected intent only through acknowledgement. MAGIC owns
  later wind-up, payment and delivery. Never carry cached prices or contact
  proofs across callbacks, retries or release.
* Between opportunities, COMBAT lends its existing waiting read to consecutive
  stock actors. Each still reads live CHAR voluntary status and paralysis.
  Due clocks, unfinished intents or decisions, bows, invalid reads and custom
  providers follow the usual path. No new scheduler, deadlines or sensing debt.
  Existing phase and active work remain the only relevant persistent state.

The alternatives were to retain all spell payloads, cache eligibility for
several frames or draw until a random spell succeeds. Those would increase
memory, risk stale facts or change deterministic choices. The chosen index
keeps lightweight metadata, with linear provider validation in assigned
book size and live checks for every body in a qualified ranged context.

## Conditions and comparisons

Windows Godot 4.7.2.stable.official.ed1daf0bf, working tree based on
`6a7469fd9d194885a0e502f28d03a1d49730a9c5`. Baseline IDs beginning with C
refer to [the preceding cooldown ledger](PH-SHAMAN-COOLDOWN-2026-12-18.md).
Before editing, C17 and C18 matched all 746 source inputs. C11 predates the
exact retained-interval settlement guard. Its ordinary stock packets already
passed the same settlement check on entry. The earlier headless observation
remains a cadence and timing comparator. No earlier output was modified.
Each room root records engine and input hashes, actual fixture, results and
isolated settings. Compare `room.json` with the stage result. Only the new
selector and assertions changed before the ranged baseline.

The six-second courses use 360 ordinary live physics ticks at 60 Hz after
the same entry and settling frames, DATA opening clock, 31 zero bytes
then 0x83, both weighted Shaman slots and all 42 PH residents. The player
faces enemy-28 from 5.5 m, stays stationary with weapon sheathed and fails
the Orcish check. Rendering uses Forward+ D3D12, Intel UHD Graphics 630,
1152×648, vsync 1 and 60 FPS limit. Each capture uses a new engine and
isolated user storage with shared project imports. No system cache flush.
Runs were sequential. Headless and rendered timings and detailed and
ordinary captures are separate comparisons.

* Stock checks three starts at ticks 4, 203 and 327 with Invisibility,
  Shock Touch and Paralysis paid at 16, 215 and 339. It checks the exact
  remaining interval at every tick, including expiry within a tick.
* Ranged changes only the minimum distance to zero via loose tactics.
  The stock full book can shoot in this room with unmodified 1/40 odds.
  There are 88 viable opportunities, 264 utility and cost reads and 88
  aim checks. Fire Darts start at 94 and 330, pay 5 each at 106 and 342
  and hit at 110 and 346. No melee timer starts. This exercises real
  projectile delivery at short range, not a long-distance field trial.
* Independent retains the previous six casts and 1/16 odds, including
  overlapping benefits. The mod case rejects an invalid package before
  publication, repairs and rescans it, then checks the loose priority,
  explicit cooldown membership, price and duration on a custom spell.
  The expanded control adds 15 distinct ranged spells and purposes to
  double the book while leaving the viable choices and room unchanged.

## Measured work and timing

Times in milliseconds. Spell total sums `phases.enemy_spells_usec` over
all 360 physics ticks, including failed opportunities. The other columns
show per-tick times with nearest-rank percentiles. These are samples from
one run per configuration. Percentages describe spell-phase time only.

| Room and capture | Runs | Spell total | Spell p95 | Spell max | Physics p95 |
| --- | --- | ---: | ---: | ---: | ---: |
| Stock rendered, details off | C18 → S13 | 249.856 → 178.120 | 1.386 → 0.861 | 10.993 → 8.625 | 11.539 → 8.553 |
| Stock rendered, detailed | C17 → S12 | 249.972 → 176.784 | 1.370 → 0.831 | 10.942 → 8.710 | 9.499 → 8.628 |
| Stock headless, detailed | C11 → S7 | 262.624 → 165.251 | 1.745 → 0.797 | 11.127 → 8.915 | 9.294 → 7.464 |
| Expanded headless, detailed | S8, 30 spells | 174.118 | 0.893 | 9.363 | 7.904 |
| Ranged headless, detailed | S1 → S10 | 1041.019 → 403.643 | 10.608 → 3.690 | 21.414 → 5.316 | 17.798 → 10.416 |
| Independent headless, detailed | C12 → S11 | 464.015 → 339.571 | 4.391 → 3.352 | 10.141 → 7.334 | 11.999 → 10.844 |

The ordinary rendered stock sample saved 71.736 ms (28.7%) over six
seconds, with the spell peak at the first actual choice on tick 4.
Headless stock saved 37.1% and the in-room ranged control saved 61.2%.
The doubled book added 8.867 ms versus S7. Live validation still scales
with the assigned book and initial grants cost more (first actor update
1.389 → 2.218 ms). Expanding a viable group would also require examining
every new member. This control measures a larger *ineligible* group.

* Stock and expanded each built one index, verified 84 books and detached
  only 14 selection records. The former implementation detached the full
  book each time, implying 84 × 15 = 1,260 records for stock. The original
  build had no counter for that value. Utility, affordability and aim
  calls went from 15/12/4 to 14/11/3 in stock. The ranged control detached
  264 records versus 88 × 15 = 1,320 inferred before. No off-path body
  required an ally lookup in the new ranged sample.
* In C17 → S12, enemy-28's inclusive time fell from 154.464 to 104.061 ms.
  The 81 opportunities inside cooldown fell from 87.030 to 44.037 ms
  (median 1.037 → 0.543). Eligibility was evaluated at the opportunity
  offset using the preceding clock and remaining interval. Tick 199 was
  still cooling at the offset. The 224 non-busy ticks without opportunities
  fell from 36.615 to 30.630 ms. The waiting path handled 236 ticks for
  enemy-28 and 263 for enemy-5. Enemy-5's total fell from 47.546 to
  30.657 ms. Actor timings are nested inside the spell phase.
* C18 → S13 content preparation took 13.569 → 13.411 seconds and entry
  took 4.741 → 4.665 seconds. Enemy combat totaled 105.630 → 97.798 ms.
  No measured shift to these stages. S12 recorded no new 3D pipelines.

| Rendered draw observations | Samples | Median ms | p95 ms | Max ms |
| --- | ---: | ---: | ---: | ---: |
| Details off, C18 → S13 | 359 → 360 | 16.538 → 16.640 | 19.617 → 17.873 | 31.168 → 34.936 |
| Detailed, C17 → S12 | 360 → 360 | 16.645 → 16.602 | 17.224 → 18.135 | 33.773 → 32.327 |

The ordinary draw peak increased. S13's longest draw was tick 1 before
any cast (30.255 → 34.936 ms on that tick). Spell processing there took
1.615 → 1.617 ms, whole physics 25.484 → 25.653 and sensing, the largest
measured phase, 11.790 → 11.761. The three release draws changed from
17.874/24.364/27.434 to 23.258/22.782/26.619 ms. The detailed draw p95
also increased. The measurements support lower decision cost, with mixed
draw timing under the frame cap. They cannot establish a general FPS gain
or guarantee hitch-free releases.

Offline comparisons of C11/S7, S7/S8, C13/S9, S1/S10, C12/S11, C17/S12
and C18/S13 matched events, per-stream raw and logical draws, cues, effects,
language, first contact, arrival and environment. Each pair matched all
360 recorded phase, buff, live, cooldown and elapsed-time samples, and
positions where recorded. No gameplay divergence was observed.

## Mod review and repairs

Traced published `npc.archetypes` assignment, `npc.spellcasting` purposes
and order, `magic.definitions` provider requirements and the actual learned
book through category filtering, release and teardown. No extra opt-in
is needed for data-only packages or loose overrides. No new mod limits,
script hooks, fixed spell names or stock geometry assumptions.

* The original grouping guard did not cover object spell, Soul Trap or
  ITEM magic utility substitutions. A custom utility callback could
  invalidate shared actor facts between spells. Require the qualified
  implementations for all three. A derived souls provider now disables
  grouping just like the existing custom counter and world probes.
  Preserve the prior aim and admission method signatures and individual
  custom dispatch. Ordinary admission and custom aim stay outside the
  grouped shortcuts.
* The room exercise compares actual grouped and individual outcomes and
  ordering. It mutates a detached ID projection, rejects an unknown
  assignment while keeping the valid index usable, then reorders the real
  learned book through MAGIC. The new revision rebuilds in stable ID order.
  These probes run after timed capture and consume no RNG. Returning to
  title drops the derived index. The mod case verifies the new spell in
  the resolved self group, package failure and correction, winning loose
  override, two paid buffs followed by physical fallback and expiry.
* A small isolated adapter exercise checks an expired weak provider, stale
  ticket and mismatched fingerprint. Controlled capsule checks cover both
  lead segments, initial overlap, a clear lane and increased mod radius.
  These geometry controls complement the real room and visible/hidden ally
  boundary checks. They do not establish every modded collision layout.

## Repeat and inspect

Run the desired room selector from the repository root. The launcher
creates an isolated profile. Use one timing run at a time.

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-ranged -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-expanded -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-independent -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-mod -AIDetails
```

For a human check append `-Interactive` to the first command. Stay still,
weapon sheathed. Look for Invisibility around 0.27 s, Shock Touch at 3.58 s
and Paralysis at 5.65 s of live simulation. Human assessment remains open.

The small owner check uses `--headless --path main_project --log-file $Log
--script res://tests/npc_spell_cooldown_cases.gd` with disposable APPDATA
and LOCALAPPDATA. For the focused gameplay checks use
`& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage boundaries`,
substituting `retry` for exact decision recovery or `native` for writer and
separate-process reader. Coverage includes lost acknowledgements, no
reselection or double payment, release cancellation, source retirement,
physical ally obstruction, restored phase, interval and live delivery.

### Current-task ledger

Exact run directories under `main_project/tests/.runs/`. Counts are passing
assertions. S2–S5 are development checks before the mod review. S6–S16
cover the reviewed implementation. S1 is the pre-change ranged comparator.
Only the relevant detailed captures include per-actor counters.

| ID | Course | Checks | Root |
| --- | --- | ---: | --- |
| S1 | Ranged baseline | 17 | `ph-population-headless-56dffd269acb4ea5b41f5bb051869959` |
| S2 | Owner | 27 | `npc-spell-cooldown-f38200ec9e6442e88e1bd5dd63c942df` |
| S3 | Owner | 27 | `npc-spell-cooldown-e0a3f2f748ca438d87b282e08deff9f0` |
| S4 | Stock | 33 | `ph-population-headless-71df9472ca974104854ab38889e1f3bb` |
| S5 | Ranged | 24 | `ph-population-headless-b7e39e22f78d4762b41677418758f714` |
| S6 | Owner | 36 | `npc-spell-cooldown-f770271597ba4602b182930d6d9d6dd1` |
| S7 | Stock | 43 | `ph-population-headless-a00b64ca7b3a405abddd15220e94dc81` |
| S8 | Expanded | 43 | `ph-population-headless-3d45aae912ce4eea894d5680a34dcf4d` |
| S9 | Mod | 26 | `ph-population-headless-443430896dcb4723b8ebfd87ef257248` |
| S10 | Ranged | 25 | `ph-population-headless-0e22719fcabf4a4baffbdb7d2dc33960` |
| S11 | Independent | 44 | `ph-population-headless-cda612d2f69f47559727b7d0e72f8586` |
| S12 | Rendered detailed | 29 | `ph-population-rendered-b6f7838cfa2d4b27939f2feed856e3a8` |
| S13 | Rendered ordinary | 24 | `ph-population-rendered-4ba44f35408a49af8a11ac1bf1c8ae88` |
| S14 | Boundaries | 47 | `enemy-spellcasting-headless-bc5eb74903a643509f1f7db56ac2effd` |
| S15 | Retry | 140 | `enemy-spellcasting-headless-727692fa9aa8474da36132200bf6dc69` |
| S16 | Native writer and reader | 102 + 24 | `enemy-spellcasting-headless-7bcd886447794eeabc7d2111adda6c9f` |

The Windows root certificate store warning is excluded by the headless
launcher. It also appeared on the small script runs, which reported no
assertion failures. No remote content was needed.

After the owned processes exited, checked containment, reparse points,
activity, evidence hashes and archive recovery for these 16 roots only.
Verified 159 archived non-cache entries. Including automatic launcher
cleanup, removed 179 files (3,931,930 logical bytes) and retained 149
files (4,306,254 logical bytes) with logs, reports, receipts and inputs.
No copied build or export. Global storage unmeasured.

No PH-25, IMP-041, joint integration or milestone readiness change.
Comprehensive feature qualification, broad regression, integration,
stress and platform checks and Windows debug/release exports remain
deferred, awaiting explicit user instruction and authorization.
