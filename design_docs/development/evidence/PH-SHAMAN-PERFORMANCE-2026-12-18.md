# PH Orc Shaman casting performance · 2026-12-18

**Later gameplay change.** For current stock timings and human retest steps
see [the shared interval follow-up](PH-SHAMAN-COOLDOWN-2026-12-18.md).
This report preserves the preceding six-cast baseline. Use
`-Focus shaman-independent` to reproduce that policy on the current build.

[Assignment](../handoffs/PH-ORC-SHAMAN-CASTING-PERFORMANCE-PROMPT.md) · [IMP-041](../tasks/IMP-041.md) · [NPC-016](../../design/systems/NPC/NPC-016.md) · [selection](../ENEMY_SPELLCASTING_CONTRACT.md) · [costs](../MAGIC_CASTING_PIPELINE_CONTRACT.md) · [presentation](../MAGIC_SPELL_PRESENTATION_CONTRACT.md)

## Reproduce in the room

From the repository root on Windows run

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -Interactive
```

Leave the sword sheathed, keep the camera still and let the Shaman approach. The first spell is Absorption at about 0.45 s of play. Expect Invisibility at 1.02 s and a visible caster again on Paralysis at 2.08 s. Watch through the three following attacks (about six seconds total). Return to title or close the review. This switch leaves the live game in control and has no timed verdict. Omit it for the measured auto-exit case. The automated runs below used the same arrival without manual input.

The player's visit seed was unavailable. Fixture material `0000000000000000000000000000000000000000000000000000000000000083` through the ordinary seed derivation and DATA opening clock produces the pair. WORLD draws once per profile and classic flag. Both `ground-melee-baseline` flag 6 records resolve to `dungeon-orc-shaman` in the live source map. This is a substitute seed, with no resident or spell override in the stock runs.

| Live actor | Original layout address | Checked body centre (m) | HP / magicka |
| --- | --- | --- | --- |
| enemy-28 | placement-00002/record-00027 · B0000009.RDB | −1.825, 13.731, −29.325 | 39 / 230 |
| enemy-32 | placement-00003/record-00025 · B0000006.RDB | 11.200, 32.932, 8.225 | 60 / 230 |

The isolated survey arrival adds `border-0` to the PH geometry route. Ground probes at both markers informed the choice of the first room. The exact sole at (−1.825, 12.875, −34.825) faces +Z at yaw −180°, pitch 0°, 5.5 m from enemy-28. The check requires level support, clear ray and all 42 enabled PH bodies. Original collision, doors, relevance, sensing, movement and all inhabitants stay enabled. The stock test gets failed Orcish, hostile visual contact on tick 1 and a live player track on all 360 ticks. Enemy-28 and enemy-5 are the two scheduled spell actors. Only enemy-28 evaluates candidates. The second room did not need a timing pass.

## Comparison method

All run IDs below refer to the ledger at the end. HEAD `51a902d827cd531b6cf71c70939f0ea4e8e90a9d`. R3 uses the initial fixture over the unchanged gameplay. R4 adds temporary inclusive sub-timers, removed before repair. The final working tree is uncommitted. Each directory records the actual source and engine hashes, classic inputs, fixture, result and logs. Read `room.json` alongside the result. No player profile, existing visit or installed mod was used.

Windows Godot 4.7.2.stable.official.ed1daf0bf, Intel UHD Graphics 630, Forward+ D3D12, 1152×648 window and world viewport, vsync 1, 60 FPS limit, physics 60 Hz. Stock classic material, enhanced AI on, infighting off. See `observations.environment` for all effective settings. Fresh process and APPDATA/LOCALAPPDATA per run, shared project imports, no external driver or OS cache flush. The launcher makes no build copy. After entry the test holds host physics for three setup frames and twelve settling frames, then runs six seconds of ordinary live ticks through the shell. No stepped calendar substitution or forced presentation. It stops host physics at tick 360.

Draw intervals are consecutive frame-post-draw wall times in ms. Each draw records the number of physics ticks it consumed, including zero. Physics and process spans are bounded by early/late scene probes. Frame labels include any draw containing a selected tick, so catch-up draws can cross groups. Median uses the middle pair for even counts and p95 uses nearest rank. The main comparison disables per-actor and viewport timers. The phase counters, cast signals and draw stamps remain on. Separate `-AIDetails` captures tie opportunities to actors, check work and sample viewport monitors. GPU samples are asynchronous. Wall time outside the scene spans does not by itself establish GPU execution time.

## What the player sees

Two distinct costs lined up with the encounter. The AI repeatedly evaluated a 15-spell book before its start roll. Separately, the first visible offensive impact compiled a 3D surface and specialization. A live buff by itself was cheap here. This run reproduced uneven pacing and a large hitch. The mean remained near the cap even before repair, so sustained very low FPS over the player's original visit remains unconfirmed.

| Run, detail off | Draws | Median / p95 / max ms | Draws >25 / >33⅓ ms | Draws with 0 / 1 / 2 / 3 ticks | Physics median / p95 / max ms |
| --- | ---: | --- | --- | --- | --- |
| R5 peaceful control | 360 | 16.54 / 17.36 / 31.12 | 2 / 0 | 2 / 356 / 2 / 0 | 6.47 / 7.30 / 26.66 |
| R3 stock before | 354 | 14.50 / 28.80 / 81.10 | 62 / 1 | 1 / 347 / 5 / 1 | 7.39 / 21.07 / 26.49 |
| R14 repaired | 356 | 16.54 / 21.80 / 61.71 | 8 / 3 | 2 / 350 / 2 / 2 | 7.65 / 14.32 / 26.98 |
| R17 repaired repeat | 359 | 16.45 / 21.62 / 32.38 | 3 / 0 | 0 / 358 / 1 / 0 | 8.23 / 13.49 / 27.13 |
| R22 peaceful control, after | 360 | 16.65 / 17.40 / 34.24 | 2 / 1 | 0 / 360 / 0 / 0 | 6.96 / 7.89 / 28.15 |

The short intervals alternating with the late ones explain the lower pre-repair median. R14 tick 11 took 61.71 ms with only 6.97 ms physics, 1.77 ms process, 0.38 ms enemy spells and 0.009 ms MAGIC. No decision, cast or buff was active. Two three-tick draws followed at 35.71 and 34.20 ms. Cause outside the measured spans is unknown. Tick 11 was 12.52 ms in R13 and 12.93 in R17. R17's worst was the first active tick (12.09 ms sensing). Tick 300 still combined a calendar boundary (8.17 ms) with a decision in a 28.00 ms draw. Residual release and decision intervals can exceed 16.67 ms. There is no new frame budget or zero-hitch claim.

| Live state | R3 draws · median / p95 / max ms | R17 draws · median / p95 / max ms |
| --- | --- | --- |
| Initial pursuit, ticks 2–14 | 12 · 14.19 / 28.80 / 28.80 | 12 · 14.69 / 22.92 / 22.92 |
| All selection opportunities | 72 · 26.87 / 30.36 / 32.58 | 72 · 20.02 / 23.11 / 28.00 |
| Failed start rolls | 66 · 26.75 / 30.15 / 32.58 | 66 · 19.93 / 22.76 / 28.00 |
| Actual starts | 6 · 28.48 / 31.13 / 31.13 | 6 · 20.89 / 23.96 / 23.96 |
| Other wind-up ticks | 65 · 16.18 / 17.41 / 17.86 | 66 · 16.33 / 18.61 / 18.98 |
| Releases | 6 · 22.72 / 81.10 / 81.10 | 6 · 23.75 / 26.47 / 26.47 |
| Other recovery ticks | 22 · 16.12 / 18.77 / 27.12 | 24 · 14.15 / 19.68 / 20.52 |
| Absorption alone, 27–60 | 34 · 16.03 / 29.93 / 30.40 | 34 · 16.78 / 23.54 / 23.96 |
| Absorption + Invisibility, 61–124 | 64 · 13.46 / 29.69 / 31.13 | 64 · 16.59 / 20.57 / 23.11 |
| Visible again, 125–360 | 231 · 14.86 / 27.67 / 81.10 | 236 · 16.45 / 21.02 / 28.00 |
| After final release, 291–360 | 70 · 13.17 / 27.98 / 32.58 | 70 · 16.37 / 21.40 / 28.00 |

R4 identified the decision ticks. R13 and R16 independently reproduced their exact indices. The 62.5 ms cadence, stock order (bow, ranged, close, self, melee) and 1/16 self chance are unchanged. Wind-up, recovery and other eligibility constraints leave 72 actual selections in this window. Enemy spell work averaged 13.58 → 5.08 ms on those ticks, 13.45 → 4.87 on misses and 15.00 → 7.34 on starts. The first selection at tick 4 cost 17.81 → 10.63 ms. Mean physics on selection ticks fell from 20.39 to 12.12 ms.

Over all ticks mean enemy spells fell from 3.03 to 1.33 ms. Sensing was 2.08 → 2.06, player motion 1.93 → 2.01, movement 0.72 → 1.12, enemy combat 0.29 → 0.32 and presentation 0.61 → 0.66 ms. Movement p95 rose from 0.93 to 2.07 ms (1.96 in R14). No movement code or per-tick Shaman positions changed. No player door input or extra isolation of door time. The other scheduled spell actor averaged 0.13 ms in R4 and 0.14 ms in R13. On 244 buffed ticks outside a cast the MAGIC median was 0.01 ms both times, calendar median 0.16 ms both and p95 0.20 → 0.17 ms. The quiet control forces only Orcish peace with a disposable sheathed value of 200 and verifies no targeting or casts. Its enemy spell mean stayed at 0.40 → 0.41 ms.

## Attribution and repair

R4 nested observations are inclusive totals divided by 72 decisions. They overlap, especially in the six decisions with additional ready and attempt checks. They establish where work went. The detail-off runs establish wall time.

| Before, enemy-28 | Calls | ms per opportunity |
| --- | ---: | ---: |
| Full candidate evaluation | 72 | 13.792 |
| Duplicate and sort IDs | 72 | 0.006 |
| Individual learned selections | 1,080 | 1.393 |
| Purpose | 1,080 | 0.054 |
| Utility | 1,080 | 2.210 |
| Power / vital / component / timed reads | 1,080 / 1,080 / 1,080 / 720 | 0.242 / 0.149 / 0.766 / 0.469 |
| Affordability | 750 | 5.544 |
| Admission compatibility, including 12 actual admissions | 762 | 2.041 |
| Cost signature / counter policy and digest, within compatibility | 762 each | 0.705 / 1.088 |
| Initial validation / price / conditions | 762 each | 0.772 / 1.178 / 0.434 |
| Aim | 750 | 4.395 |
| Narrow pose / sight / fresh pose | 750 / 327 / 327 | 0.986 / 1.175 / 0.395 |
| Close contact preparation | 111 | 1.575 |
| Range-qualified full ranged lanes / visible ally checks | 0 / 0 | 0 |
| Start gate | 72 | 0.030 |

The list was examined even for all 66 misses. A multi-frame cache would have needed invalidation for knowledge, target, range, obstructions, active effects, current resources and provider changes. Instead, the stock synchronous path checks the full learned list in stable ID order with the existing live DATA summary, taking detached settings from the book. It rejects an entire strictly out-of-range group, visits authored categories up to the first viable group or melee and evaluates **all** viable members of that group before drawing. The first useful, affordable member supplies the geometry for identical lanes within this call. Touch and caster-centred area stay separate. Bow remains separate. Every actual release rechecks the selected target.

The quote still checks the models, composition, actor, restrictions, current entry and payment. Payload compatibility fingerprints remain on real admission, paid work and restore. Speculative stock quotes skip the two unused hashes. No price, aim or candidate list survives the call. The only longer-lived selection belongs to the existing outstanding decision until acknowledgement or retirement. The owner still releases work on completion. No change to SAVE schema, RNG, cadence, presentation callbacks or content. Measurements are optional, latest actor interval only in NPC, bounded to 360 ticks in the fixture, absent from SAVE.

R7 first grouped reads (306 utility / 236 cost / 154 aim) and R8 prospective quote changes still did unnecessary ranged work. The final range check brings the full window to **234 / 164 / 82**, versus **1,080 / 750 / 750**. The test checks these ceilings alongside the 72 decisions, six starts, exact spell IDs, costs, active effect counts, signals and draws. R13 measured enemy-28 at 4.47 ms mean per decision. Sorting remains cheap. Capturing the learned settings still scales with book size. Expensive queries now follow reachable priorities, and geometry follows distinct delivery lanes. The real 15-spell book and the three-spell override exercise different sizes. A long viable winning group still requires individual utility and prices.

### First use and release

| Spell | Start → release tick | Debit → remaining | R3 previous / release / next draw ms | R17 previous / release / next draw ms | MAGIC ms R3 → R17 |
| --- | --- | --- | --- | --- | --- |
| enemy-spell-absorption | 15 → 27 | 5 → 225 | 16.22 / 23.09 / 10.70 | 14.44 / 22.30 / 12.82 | 6.07 → 6.12 |
| starter-invisibility-normal | 49 → 61 | 5 → 220 | 16.87 / 22.03 / 11.81 | 17.50 / 22.16 / 13.07 | 6.16 → 6.56 |
| enemy-paralysis | 113 → 125 | 7 → 213 | 16.32 / 81.10 / 27.12 | 18.61 / 26.47 / 13.77 | 9.71 → 8.61 |
| enemy-shock-touch | 199 → 211 | 5 → 208 | 16.01 / 22.89 / 11.68 | 17.80 / 23.75 / 13.82 | 7.75 → 8.57 |
| enemy-shock-touch | 237 → 249 | 5 → 203 | 15.89 / 22.55 / 12.23 | 15.99 / 23.75 / 13.54 | 7.70 → 8.04 |
| enemy-shock-touch | 278 → 290 | 5 → 198 | 17.25 / 22.16 / 13.12 | 15.01 / 24.55 / 13.72 | 7.61 → 8.21 |

Tick 125 had 17.73 ms physics and 4.02 ms process in R3. The very next draw contained three ticks. R4 repeated at 83.04 ms, with surface 175 → 176, specialization 72 → 73 and canvas 4 → 5 on the impact. World GPU was about 10.8 ms there. The Shaman had already animated and submitted two self spells. This was the first actual offensive impact billboard. R6 changed **only** preparation of that surface. Tick 125 fell to 27.40 ms, surface and specialization stayed at 176 and 73, canvas still changed and the recurring p95 remained 28.77 ms. An unrelated 51.18 ms peak then occurred on tick 113 with 42.15 ms physics, including 28.09 ms enemy spells. R13 measured 28.56 ms at first impact and 23.32 ms p95 over 360 draws with details enabled.

The shared private 32×32 setup draw now includes one 1×1 white texture on the same unshaded nearest-filtered billboard, freed with the viewport after draw. No real spell resource or audio preloaded. This deliberately prepares one pipeline earlier. Time from engine start to the last pre-sample draw was about 29.23 s in R4 and 29.09 s in R6, 30.34 s in R13. R3 versus R17 content preparation took 13.71 vs 13.89 s, PH entry 4.65 vs 4.80 s. Process and file-cache variation exceed what can be attributed to a single setup draw here. Its isolated startup cost remains unmeasured. There was no comparable hitch on the following gameplay frame. Headless does no warm draw.

## Gameplay and mod support review

Compared the complete start/release event dictionaries, final timed states, all per-stream logical/raw counts, first contact and the 360 (cast phase, live target, active effect count) samples against R3. R2, R4, R6, R11, R13, R14, R16 and R17 agreed. Detailed stock runs also agreed on the Shaman's position string at every tick. Combat used 72/72 draws, npc-tactics 84/85, magic 11/11, npc-perception 1/1 and npc-population 6/6. No divergent choice, timing, payment or effect was seen. The check compares draw counts and observed results, without storing RNG histories. Both self effects were present with their own powers (100 and 1) and calendar expiry 12597428880000 ms. Offensive release broke normal Invisibility. Absorption survived the window. The short mod case below covers actual extension and natural expiry. R13 recorded all twelve release/impact notifications and six release plus four impact audio submissions. No manual listening or human appraisal is claimed.

* The published stock adapter includes native spells and classic conversions in its summaries. Its required live provider and fingerprint checks still apply. Grouping requires the known registry, perception, physical, restriction, book and effect owners. A derived contact world was called individually and returned the same ordered self candidates as grouping. A derived counter retained its compatibility callback. A stale entry could not qualify and missing knowledge failed closed. These probes consumed no extra RNG. The review added the custom counter fallback and checked it in R16. No schema, shipped catalog, package priority, content lock or provider permission change.
* R12 publishes a real isolated package with an explicit three-spell list (fire dart, new Strength spell, lesser heal), new tactics and purpose, 100% ranged and self chances and ranged minimum zero. Loose patches put self first, raise the minimum cost to 110 and change the timed model and clock. The first fixture R10 reached the Strength cap and correctly switched to fire dart. Adding 11 cap room in the fixture allowed a second useful cast. Starts at 4/23 and payments at 16/35 left 230 → 120 → 10. One power-11 effect extended by 8,400 calendar ms with 350 ms gameplay units, then expired at tick 101. No spell was affordable afterwards. Grouping remained active with this publication. This is a controlled override test only.
* R18 injected failures after choice, ready and start. Retry kept the assigned decision and consumed only outstanding chances. R21 checked obsolete healing, stale sight, visible/hidden ally obstruction, changed facing, no debit on cancellation, later release and independent paid delivery after caster removal. R20 exercised unpaid cancellation, paid flight, fractional cadence, recovery, same-process restore and independent reader without replay. These existing controls use a derived entry provider and a single authored caster. Their timings do not measure this room.
* R15 exposed a fixture assumption. A wounded Shaman could choose Resist Fire while the retry test asserted a heal. Retry and the native writer/reader now share the existing boundaries heal/fire-dart book for assertions that specifically require that sequence. R19 exposed missing current map setup under suspended physics. The writer now calls the normal automap owner before capture and checks readiness. Neither fix changes a shipped list or bypasses SAVE validation. The retry assertions are unaffected by this native-only initialization.
* R12–R14 precede the final guards for custom and controlled providers and the stricter test assertions. Their ordinary providers take the same branches. R16 checks the final custom behavior and work ceilings, R17 repeats final stock wall timing. The existing detailed renderer evidence remains applicable because the billboard, cues, graphics settings and render sampler did not change. The final native harness edit only runs in the native course.

### Exact automated commands

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman-quiet
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-mod -AIDetails
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage retry
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage boundaries
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage native
```

The room selector writes a separate trace. Keep `-CapturePerformance` and the existing combat comparator on their own course. The headless sandbox reported its known root-certificate warning. No external service is used.

## Files for review

Under `main_project/` the changes are grouped by owner.

* `scripts/npc/spellcasting.gd` and `scripts/npc/sensing.gd` cover selection, provider checks and optional query counts.
* `scripts/data/definition_registry.gd`, `scripts/magic/spellbook.gd`, `scripts/magic/casting.gd` and `scripts/magic/health_effects.gd` cover adapter identity, selection and prospective quotes.
* `scripts/av/arrow_visuals.gd` and `scripts/av/spell_presentation.gd` share the private warm draw and actual sprite material setup.
* `scripts/startup/startup_shell.gd`, `tools/verify_ph_population.ps1`, `tests/ph_shaman_cases.gd`, `tests/ph_shaman_mod.gd` and `tests/enemy_spellcasting_cases.gd` provide routing, checks and controlled setup.

Under `design_docs/development/` this report accompanies the three contracts and task linked above, [local profiling](../PERFORMANCE_ENGINEERING.md) and the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md). R3 and R17 have matching classic source manifests. Rechecked R17's 746 and R20/R21's 681 recorded files against the final tree. No differences. The PowerShell launcher parsed successfully.

## Run ledger

Exact children of `main_project/tests/.runs/`. All are closed. Direct launches retained compact reports, logs, input identities, traces where measured and hash-verified disposable input archives including the native generations. Removed only their inactive sandbox payloads and reproducible caches. No copied projects or exports. The 23 directories retain 7,131,971 logical bytes in total. No historical inventory.

| Ref | Directory | Coverage |
| --- | --- | --- |
| R0 | `ph-population-headless-e72a5f9a1d1a40dc99fd8e2e08453af8` | Initial seed probe, 10 pass. Rays included actor, excluded from clearance evidence. |
| R1 | `ph-population-headless-2797f3e4298544ed93cb73bb8ce35f69` | Marker survey excluding actor, 10 pass. |
| R2 | `ph-population-headless-fd2bfe5fe1d742e89be9b35618b2aea7` | Baseline headless + details, 15 pass. |
| R3 | `ph-population-rendered-645a394056d845fb9d14d73d9736e524` | Baseline rendered, details off, 17 pass. |
| R4 | `ph-population-rendered-df4b1dfe5f5f45a599341706b95f7ef5` | Baseline + temporary nested timers and details, 17 pass. |
| R5 | `ph-population-rendered-1a87692fe2d24a7392c992e0d886789d` | Quiet before, 16 pass. |
| R6 | `ph-population-rendered-7f9c02f3bc5242ae9b28ce8ef35da770` | Surface warm-up only + details, 17 pass. |
| R7 | `ph-population-headless-817cedef9ac1406b98ea948c2c9deb5d` | Grouped selection + details, 17 pass. |
| R8 | `ph-population-headless-b8eee32f482b4c9eb6aa8800a2829233` | Quote optimization + details, 17 pass. |
| R9 | `ph-population-rendered-6597ef61e7a24aa6992aeaf17ac5db02` | Before group range rejection, details, 17 pass. p95 21.91 ms, peak 43.71 ms at tick 38. |
| R10 | `ph-population-headless-b58def1573a940fc8dc4d8566f747c30` | Shaman mod setup failed extension expectation at cap. Superseded by R12. |
| R11 | `ph-population-headless-f51132c8e2b94bdabb2d89d314a7eb8c` | Stock + details, 29 pass. |
| R12 | `ph-population-headless-62ea156d1dc34dd48f6e833720d6a360` | Shaman mod + details, 22 pass. |
| R13 | `ph-population-rendered-cc10f77faa234d658b0db41c064b25ea` | Stock + details, 26 pass. |
| R14 | `ph-population-rendered-60f4fa14a7644ca3a043e32ebe1f639f` | Stock details off, 22 pass. Early outlier retained. |
| R15 | `enemy-spellcasting-headless-d51872b2cb2e4107b325cf4c7a86164c` | Retry failed later healing assumption. Superseded by R18. |
| R16 | `ph-population-headless-2e91850fe8914c99a437d499bbfef665` | Final stock + details, 30 pass. |
| R17 | `ph-population-rendered-006815b4af0848719019668c28e8d08f` | Final stock details off repeat, 22 pass. |
| R18 | `enemy-spellcasting-headless-cf06f85c52ee45649c9d2575ef12dc82` | Retry, 104 pass. |
| R19 | `enemy-spellcasting-headless-35d8494848334d5d84311b27763ab626` | Native rejected missing visit setup. Superseded by R20. |
| R20 | `enemy-spellcasting-headless-3af4832c5cb84c6eb26b0376e50b803c` | Native, 98 pass. Separate native-reader, 23 pass. |
| R21 | `enemy-spellcasting-headless-d254a639d5a74f88b732a83638218cf2` | Boundaries, 45 pass. |
| R22 | `ph-population-rendered-c5003a439da94d63b86144ab1bd31050` | Quiet after, 16 pass. |

The manual player assessment and exact original visit remain open. This focused follow-up leaves PH-21 and unrelated tuning untouched. No PH-25, IMP-041 or M4 acceptance change. Comprehensive feature/integration verification, platform and stress sweeps and Windows debug/release export qualification are deferred, awaiting explicit user instruction and authorization.
