# PH Orc Shaman shared casting interval · 2026-12-18

[IMP-041](../tasks/IMP-041.md) · [NPC-016-D04](../../design/GAMEPLAY_DECISIONS.md#npc-016-interview-decisions) · [COMBAT-015](../../design/systems/COMBAT/COMBAT-015.md) · [mod example](../ENEMY_SPELLCASTING_CONTRACT.md) · [earlier performance baseline](PH-SHAMAN-PERFORMANCE-2026-12-18.md)

## Player retest

```powershell
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -Interactive
```

Leave the sword sheathed and hold still for six seconds. In this seed the nearer
Shaman vanishes about 0.27 seconds in, reappears on Shock Touch at 3.58 seconds
and releases Paralysis at 5.65 seconds. The automated course used the same
arrival without player input. Other seeds, movement and Reflex choices can
change the sequence. The original playtest seed and player assessment remain open.

## What changed

The user approved shared melee timing for close and self spells only.
The pinned read-only DFU 1.1.1 source under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/`
uses `EnemyMotor.cs` 469–473, 570–633 and 808–817 for ranged preference,
touch admission and mode-dependent eligibility. `DoTouchSpell` requires
an expired timer and resets it at spell start. `EnemyAttack.cs` 64–86 and
114–131 separate the melee Speed roll from the interval. The project keeps
purposeful self-heals and buffs in both AI modes, including before contact.
This is a deliberate extension of DFU's mode-specific choices. No external
code or assets were imported. Shipped provenance retains DFU MIT mapping,
external classic input and project tuning distinctions.

Previously a close or self spell could win a 1/16 chance every 62.5 ms
after recovery regardless of melee time. Stock now uses 1/1 so there is
no second random wait after expiry. A chance draw still occurs for a
chosen candidate, preserving the configurable odds and retry protocol.
Only actual melee attacks roll the Speed gate. Bow 1/32 and ranged 1/40,
range, priority, targeting, release, costs and MAGIC recovery remain as
before. Ranged attempts neither read the interval as an eligibility rule
nor restart it. Changing when actions occupy the actor and draw from the
existing streams can change later outcomes for the same seed.

One COMBAT clock per enemy avoids divergent melee and spell expiry, a
second SAVE record and any need to synchronize timer resets. The existing
stock formula in eligible seconds is
`max(0, U − 50 × (player level − 10) + Reflex adjustment) / 980`.
U is a uniform integer from 1500 through 3000 inclusive. CHAR provides
−900, −450, 0, +450 or +900 from Very High to Very Low. At level 1 Average
the range is 1.990–3.520 s. Very high level can yield zero. Casting,
recovery, viability and the next opportunity still constrain the next start.

NPC skips cooling categories at the exact offset before expensive checks.
It can revisit them later in a long packet. The remaining book is still
read for independent shots. A point read and two optional category names
bound the extra eligibility work. No timer sweep, new cache or history.
COMBAT commits the roll once after MAGIC admission checks and before
start observers. The packet tail counts once. Late cancellation or an
obsolete heal keeps elapsed time and waives payment if unreleased.
The ordinary pause, disable, paralysis, relevance and actor retirement
rules still govern current state.

The outstanding NPC decision keeps only work needed for acknowledgement.
A failed interval acquisition leaves the same MAGIC request retryable.
After a successful start the ordinary cast owns wind-up and release.
Existing `base/rules` enemy state owns the current remainder and phase until
expiry or retirement. Native restore drops unpaid wind-up, retains paid
work under its own owner and resumes the clock without replay. No new
schema or migration. Existing saves with a recorded caster tactics signature
that differs from the current profile can fail the normal content check.

## Mod support review and repairs

Reviewed DATA publication, policy selection, grouped and individual reads,
admission, timing, content locks and restore through the actual consumers.

* `npc.spellcasting` / `profiles` / `stock-caster` serves the Imp and
  Orc Shaman. Archer and Thief share its bow priority. The optional v1
  `melee_cooldown` list accepts only unique `close` and `self` values.
  A full v1 policy without the field or an explicit empty array uses
  independent odds. Ordinary partial patches retain unspecified fields.
  For the previous behavior clear the list **and** set both chances to 1/16.
  Nested objects such as `close` need the full settings including yaw.
* No runtime archetype or spell ID special cases. The coordinator uses
  resolved delivery modes and current DATA policy. Duration uses the
  actor's `combat.enemy-attacks` profile. The admission read goes through
  the public COMBAT profile interface to honor overrides. Both pure grouped
  and custom contact paths skip blocked candidates. The custom provider
  still receives individual reads for enabled spells.
* The previous [content example](../../../main_project/content/npc/README.md)
  omitted the required bow route when patching the shared profile, counted
  four categories and omitted supported self-buffs. Corrected the example
  and purpose notes. Added an explicit close-only membership example.
* The room rejected a package containing an unused tactics record with
  `["ranged"]`. The issue identified the package and record and MAGIC
  published no partial index. After correcting the package and rescanning,
  the loose order, close-only membership, cost and duration won over the
  new package policy. The new Strength spell started twice at ticks 4
  and 23 with no timer and paid 110 each at 16 and 35. One effect
  extended then expired. With 10 magicka remaining, melee started its
  own interval at tick 83. The independent loose profile reproduced all
  six original casts, effects and draws.
* Validation and existing mod capabilities suffice. No extra script
  privilege, runtime loader, stock resource count or dependency changed.
  The stock composition check passed with 70 domains, 88 resources and
  40,008 records.

## Shaman room and cost

Windows Godot 4.7.2 stable, base `d9b8220096c0c4fb73a178a5e4d486a1a92b6310`
plus uncommitted changes. The preceding [R16 and R17](PH-SHAMAN-PERFORMANCE-2026-12-18.md)
supply the pre-change comparison. C11, C12, C17 and C18 use the same room,
31 zero bytes then 0x83, DATA opening, 60 Hz, 360 live ticks, stationary
player, enhanced AI, failed Orcish, normal weighted population, collision
and ordinary gameplay. The added arrival faces enemy-28 from 5.5 m. Both
source slots resolve to Shamans among 42 residents. Enemy-32 is in the other
room. Only enemy-28 makes spell choices here. The three stock captures agree
on exact offsets, observed intervals, releases, payments and random counts.

| Stock action | Start tick | Interval drawn (s) | Release tick | Cost | Magicka left |
| --- | ---: | ---: | ---: | ---: | ---: |
| Invisibility | 4 | 3.251020408 | 16 | 5 | 225 |
| Shock Touch | 203 | 2.018367347 | 215 | 5 | 220 |
| Paralysis | 327 | 2.330612245 | 339 | 7 | 213 |

The previous sequence paid for two buffs and four offensive spells at ticks
27, 61, 125, 211, 249 and 290. The last offensive gaps were 0.63 and 0.68 s.
Now the two offensive releases are 2.07 s apart. This is a seeded observation,
not a guaranteed minimum. C11 checked the remainder on every tick. MAGIC
continued to release after 200 ms with impact cues and Invisibility broken
on the first offensive release. The stock room consumed 6 combat, 15 tactical
and 5 magic logical draws. C12 retained the original 72, 84 and 11.

Rendered captures used Intel UHD Graphics 630, Forward+ D3D12, 1152×648,
vsync 1, 60 FPS cap. Timing in ms. Total spell and melee columns sum shell
phase timings over 360 ticks. Draw samples measure consecutive post-draw
intervals. Median averages the middle pair and p95 uses nearest rank.

| Case | Spell total | Melee total | Spell p95 / peak | Draw median / p95 / peak |
| --- | ---: | ---: | ---: | ---: |
| R16 earlier headless, details | 459.11 | 108.19 | 4.96 / 14.05 | — |
| C12 independent headless, details | 464.02 | 115.91 | 4.39 / 10.14 | — |
| C11 stock headless, details | 262.62 | 108.01 | 1.75 / 11.13 | — |
| R13 earlier rendered, details | 468.66 | 118.90 | 4.48 / 13.01 | 16.45 / 23.32 / 32.96 |
| C17 stock rendered, details | 249.97 | 102.12 | 1.37 / 10.94 | 16.65 / 17.22 / 33.77 |
| R17 earlier rendered, details off | 480.07 | 114.98 | 5.63 / 10.63 | 16.45 / 21.62 / 32.38 |
| C18 stock rendered, details off | 249.86 | 105.63 | 1.39 / 10.99 | 16.54 / 19.62 / 31.17 |

Opportunities reaching utility fell from 72 to 3. Utility, cost and aim calls
fell from 234 / 164 / 82 to 15 / 12 / 4. Total work fell with fewer actions.
The first decision remains the most expensive in C18 at tick 4, about
0.37 ms above R17's peak. C17's peak draw was the first frame. No new
surface or specialization pipeline was detected. C18's peak was tick 149,
away from release. Release draws were 17.87, 24.36 and 27.43 ms. Content
preparation and entry were 13.57 and 4.74 s against R17's 13.89 and 4.80 s.
These short samples do not establish general frame budgets or performance
for larger modded populations.

## Focused verification

From the repository root, using the normal disposable launchers and isolated
Godot user directories. The owner script uses a disposable APPDATA and
LOCALAPPDATA and a dedicated engine log.

```powershell
& $Godot --headless --path main_project --log-file $Log --script res://tests/npc_spell_cooldown_cases.gd
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage retry
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage basic
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage boundaries
& ./main_project/tools/verify_enemy_spellcasting.ps1 -Mode headless -Stage native
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-independent -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode headless -Focus shaman-mod -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman -AIDetails
& ./main_project/tools/verify_ph_population.ps1 -Mode rendered -Focus shaman
```

The separate enemy courses use the fixed zero seed, controlled single caster
and calendar steps with actual CHAR, MAGIC and COMBAT. C15 forced a 250 ms
packet after melee and observed Shock Touch at offset 174.5 ms, the first
opportunity after expiry. C16 used a package attack profile fixed at 300 ms.
Failures after choice, after ready, immediately before the interval draw
and after start retained exactly the outstanding work. C9 cancelled an
obsolete heal unpaid and admitted a projectile while time remained. C10
restored the remainder across unpaid cancellation, a paid ranged flight
and a new process, without a new start, payment or cue.

C14 caught an attempted stricter eligibility check that rejected a retained
packet after a hold. COMBAT now checks the exact settled interval and session
across recovery. C16 covers that path and C17–C18 cover ordinary admission
on the final code. An ordinary interval already passes this same settlement
check in NPC before dispatch. The earlier headless runs remain evidence for
the unchanged paths, including the normal long packet, publication, restore
and custom reads. The later edits to retry assertions and documentation
do not alter those inputs. The owner math and stock candidate were unchanged
after C1 and C3. Failures in the ledger are superseded, never counted as passes.

### Task-owned runs

Exact directories under `main_project/tests/.runs/`. The launchers record
individual fixture, source identity, environment, results and engine logs.
C1 is the short engine-log-only script.

| ID | Directory | Observation |
| --- | --- | --- |
| C1 | `npc-spell-cooldown-2b112b0d67724ef6ad1942ad80a483d3` | Owner math, Reflex settings, zero clamp, categories and validation, 27 pass. |
| C2 | `ph-population-headless-52377cf5b1da404eb1ead92ee5f3d50a` | Initial room discovery, 29 pass. |
| C3 | `launch-audit-headless-69d3e725dd0444ddbc43c215a2e5fd63` | Stock inventory, 11 pass. |
| C4 | `ph-population-headless-8b79a4f264f34719830e2498d2d4ec5a` | Fixture tried to reload locked loose files. Switched recovery to package rescan. |
| C5 | `enemy-spellcasting-headless-9f85c6211be7464a88bea6b6ae4c2fcf` | Fixture incorrectly expected zero instead of a 12.5 ms prior remainder. Corrected comparison at actual offset. |
| C6 | `ph-population-headless-9a4ad8ec62db4790a502141ddee2b9b0` | Fixture assumed no later melee after self exemption. Separated the later physical fallback. |
| C7 | `enemy-spellcasting-headless-13f8d4ddf400457daf5381fb7eb61f81` | Initial retry, 113 pass. |
| C8 | `enemy-spellcasting-headless-dd14301a0980496db28c403a43546ebd` | Initial combat crossing, 56 pass. |
| C9 | `enemy-spellcasting-headless-d5698e294b574c6389a0bf8d9700313c` | Cancellation and independent projectile, 47 pass. |
| C10 | `enemy-spellcasting-headless-ef6a84f96c9d4288b38b8dd4db19d00c` | Native writer 102 and separate reader 24 pass. |
| C11 | `ph-population-headless-1a40b54357ef4d31b38c58b1eea234ea` | Stock headless details, 31 pass. |
| C12 | `ph-population-headless-d8902214c537487c820a90329ce6b7c6` | Independent headless details, 32 pass. |
| C13 | `ph-population-headless-484a6585bf364492a40522b48049b300` | Modded headless, rejection, correction and priority, 24 pass. |
| C14 | `enemy-spellcasting-headless-5c9dbb66a0ff410d9ed340c9d46f7bf0` | Retry failed on stale eligibility across a hold. Added stop on failed setup and corrected the guard. |
| C15 | `enemy-spellcasting-headless-3e05235e19ed4319b342f5fd67e99216` | Long packet and both melee crossings, 57 pass. |
| C16 | `enemy-spellcasting-headless-76fe73f4af784e46bee900a4d3dc0306` | Final recovery with pre-draw fault, 140 pass. |
| C17 | `ph-population-rendered-3062340a92de484db7029740b142b34f` | Rendered details, 26 pass. |
| C18 | `ph-population-rendered-ce73cb79e0594049b4d35fe623779cc6` | Rendered details off, 23 pass. |

After the owned processes exited, checked activity, containment and reparse
points for those 18 roots only. Verified 214 recoverable noncache entries
and preserved reports and logs. Compaction removed 234 files (67,582,737
logical bytes) including automatic launcher cleanup. Retained 178 files
(10,633,914 logical bytes). No copied build or export. Global storage unmeasured.

No change to PH-25, IMP-041, joint integration or milestone acceptance.
Comprehensive feature, regression, platform and stress verification and
Windows debug/release exports remain deferred, awaiting explicit user
instruction and authorization.
