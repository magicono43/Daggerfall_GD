# PH-22 career traits in Privateer's Hold

**2026-12-21, [IMP-036](../tasks/IMP-036.md) and [IMP-034](../tasks/IMP-034.md).**
After [created-character entry](PH-22-CREATED-ENTRY-2026-12-21.md), the user
asked to finish partial and missing class advantages and disadvantages,
follow pinned DFU, and give each trait a focused check. They specifically
kept bare fists usable with Forbidden Weaponry / Hand-to-Hand and requested
the PH fixture for automated use only. No new title, creator or player
control is involved.

## What a player gets

| Choices | Actual effect |
| --- | --- |
| Acute Hearing | Enemy one-shots use 125% range, including a 16 m stock creature call at 20 m. The source profile, other sounds and NPC detection stay unchanged. |
| Adrenaline Rush | Below integer max health / 8 the ordinary bonus is 5 accuracy for the attacker or −5 against the defender. |
| Athleticism | Ordinary fatigue rate ×0.9 and +0.1 of base jump impulse. |
| Expertise | The matching skill gains level to hit and integer level / 3 + 1 damage, including unarmed and archery. |
| Bonus to Hit, Phobia | Add or subtract attacker level from physical damage against the matching group. The name of the advantage does not describe an accuracy bonus. |
| Immunity, Resistance, Low Tolerance, Critical Weakness | Each matching tolerance kind contributes once to the applicable save (+50, +25, −25, −50). See hard blocks below. |
| Increased Magery | The five variants give 1×, 1.5×, 1.75×, 2× or 3× Intelligence before other capacity changes. |
| Light / Darkness Powered Magery | Light-powered penalties apply indoors or at night. Darkness-powered penalties apply in sunlight. The reduced variant subtracts floor(33% of raw capacity). Unable sets maximum to zero even with other bonuses. Decreases clamp and increases give no free points. Normal paid casting checks affordability. |
| Rapid Healing | For a qualifying sleep hour the Medical addition rises from 60 to 100. Light means day outside, darkness means indoors or night. No change to where rest is permitted. |
| No Spell Point Regeneration | Sleep grants zero magicka. Heal-until still ignores the blocked pool. |
| Regenerate Health | One HP per eligible four-minute boundary. Light means day outside a dungeon, even in a normal building. Darkness means night or dungeon. Immersed requires actual MOVE swimming. No banking at full health. |
| Damage from Sunlight / Holy Places | Each exposed source costs 12 HP per four game minutes. Sunlight requires day outside prison and interiors. Holy sites are temples or faction 849 buildings, plus explicit DATA interior overrides. |
| Spell Absorption | Destruction only for career absorption. Full recipient price must fit, with the existing original-caster budget rule. General, light and darkness use the same day/inside distinction as Rapid Healing. |
| Forbidden weapon, shield, armor and material | The actual ITEM mapping rejects restricted items. Unarmed admission has no equipped weapon to reject. |

The [physical contract](../PHYSICAL_SETTLEMENT_CONTRACT.md) uses the
Humanoid bonus on Human affinity. An orc, orc warlord or centaur has a
humanoid group in other DFU queries, but fails the Human affinity branch
of `GetBonusOrPenaltyByEnemyType`. Their combat records alone use `none`
for the career adjustment. The grouped NPC definitions stay intact.

[Ordinary conditions](../MAGIC_CONDITIONS_CONTRACT.md) keep their explicit
poison and disease types. A spell-type save combines the spell element with
the applicable paralysis or disease flag in one roll. Disease and paralysis
immunity block before the ordinary save. A matching class low tolerance
or critical weakness removes the racial hard block, after which the
normal mixed score applies. Other immunities follow RULE-017's early
threshold before Willpower. Class absorption respects existing
[countermagic](../MAGIC_COUNTERMAGIC_CONTRACT.md) order and payment.

## Ownership, timing and replacement

CHAR owns validated CLASS flags or creator choices, live stats, derived
maxima and actual pools. WORLD supplies the committed area and location.
A staged crossing cannot change the environment. Reconcile on successful
entry and crossing, at relevant daylight edges, and when CHAR rebuilds
stats. MOVE supplies a narrow swimming read. Rest uses its own qualifying
hour under the [rest contract](../REST_ACTIVITY_CONTRACT.md). AV extends
only the detached enemy playback profile.

MAGIC binds one player policy per session. Its next deadline joins the
[existing timed schedule](../MAGIC_TIMED_EFFECTS_CONTRACT.md) after other
same-instant sources. A genuine boundary reconciles capacity, then heals,
then handles sunlight and holy damage. The ordinary protected periodic
intake performs CHAR mutation, reaction, death and release. The current
dispatch holds only unconsumed work through TIME acknowledgement. A lost
intake reply resumes the same request. Retirement drops site, configuration,
schedule, listeners and any transient work. No per-pulse history, learned
spell, dispellable source or status icon is produced.

The saved TIME millisecond and interval determine the next strictly later
multiple. At 13:30 the first stock check is 13:32, then 13:36. This is an
explicit absolute phase choice under [MAGIC-030](../../design/systems/MAGIC/MAGIC-030.md)
and [MAGIC-028](../../design/systems/MAGIC/MAGIC-028.md). It avoids resetting
DFU's process-relative magic round count at reload. The exposure at that
instant determines eligibility. Pauses, offline time and reload create
no ticks. Multiple qualifying environmental choices enable the same
effect once. This intentionally avoids order-dependent overwrite and
DFU's single-value flag comparisons for combined options.

Native CHAR saves contain choices and current pools. Staging derives the
unrestricted bound independently of the session being replaced. The link
check joins the validated saved WORLD area and TIME stamp for a reduced
or disabled maximum. Out-of-range saves are rejected. Activation reconstructs
the effective limit before play. A replaced passive policy participates in
the CHAR compatibility fingerprint. This adds no action journal or save
migration.

[`magic.definitions:catalog#career-passives`](../../../main_project/content/magic/definitions.json)
declares dawn and dusk hours (06:00 inclusive to 18:00 exclusive), interval
in game minutes, amounts, hearing and reduction percentages. Its optional
site list is empty in stock. Populate `holy_interiors` with distinct qualified
`geography.inputs` location IDs. DATA selects only those targets and rejects
missing or non-location records. The ordinary package and loose patch
precedence applies. The [stock composition](../../../main_project/tests/stock_composition.gd)
delta was one record in this catalog, 289 to 290. No domain or path was
added. The three adjusted combat records changed no count.

## Provenance and limits

Pinned Daggerfall Unity 1.1.1 (MIT), read-only. The reference paths below
are relative to its `Assets/Scripts`. Implementation and fixtures are
project-authored. No classic or DFU assets were copied.

* `API/DFCareer.cs` and `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`
  for bit assignments and equipment checks.
* `Game/Formulas/FormulaHelper.cs`, `Utility/EnemyBasics.cs` and
  `Internal/DaggerfallEnemy.cs` for attack targets, proficiency, healing,
  tolerances and enemy voice distance.
* `Game/MagicAndEffects/Effects/Special/PassiveSpecialsEffect.cs`,
  `Game/MagicAndEffects/EntityEffectManager.cs`, `Game/PlayerEnterExit.cs`
  and `Utility/DaggerfallDateTime.cs` for environmental conditions,
  hard immunities, absorption and daylight.

Current WORLD visits are dungeon/exterior. There is no stock PH temple,
prison or Daedra encounter. Building, prison, water and Daedra predicates
have controlled coverage. Holy damage also has a live modded interior
course. These checks do not qualify future building, swimming-level,
transformation, artifact or improvement-enchantment providers. No claim
of original-executable parity, separate audio hardware comparison or
complete IMP-034, IMP-036 or milestone acceptance. Comprehensive regression,
full feature and platform qualification, and Windows debug/release export
checks are **deferred, awaiting explicit user instruction and authorization**.

## Focused verification

Windows, Godot 4.7.2 stable `ed1daf0bf`, working tree based on
`7ddd002e667d27c2be30d7499536af3fcdbad50a`. Each completed launch keeps the
engine and input hashes in `source-identity.json`, the fixture, per-stage
checks, logs and wall times. The rendered runs used D3D12 Forward+.
The stock check used the complete adapter composition with classic data.
The resulting inventory was 73 domains, 94 resources and 40,653 records.

The [runner](../../../main_project/tools/profile_launch.ps1) accepts
`-Mode headless` or `-Mode rendered`. The [PH fixture](../../../main_project/tests/career_trait_cases.gd)
creates a custom career using deterministic creator inputs and saves
inside PH after a real exit and return. `-Stage traits-write` also starts a
separate `traits-read` process. A later `-Stage traits-read -TitleSeed <absolute-writer-root>`
uses the verified disposable archive's settings and native saves, then
loads that character directly in PH without creation or opening clips.
`-Stage traits-ph` runs the fresh course without writing a save.
No prepared save or shortcut ships with the game.

| Stage | Headless | Rendered | Boundary |
| --- | ---: | ---: | --- |
| `stock` | 11 | — | Inventory and selected-reference checks |
| `traits-write` | 287 | 287 | Creation, PH, 90 options, passage, retry, native save |
| `traits-read` | 201 | 202 | Independent restore, saved time and area, 90 options again, additional rendered load-frame check |
| `traits-holy` | 99 | 99 | Loose override, interception, sleep, daylight, death and release |
| `created-smoke` | 76 | — | Ordinary preset creation through the shared title setup |

* The [option tests](../../../main_project/tests/career_trait_rules.gd) iterate
  the published class policy. Each selection must validate on its own and
  have a case. They use the production rule, equipment, activity, MOVE and
  MAGIC code with controlled inputs where needed. The live class also
  admits a bare-fist attack with the prohibition selected. Enemy playback
  at 18 m has positive gain with Acute Hearing and zero with the original
  profile. No layout, new cue or player-facing string changed.
* At the opening the player's raw 87 magicka became 59/59. Leaving restored
  the limit to 87 and left the current amount at 59. A lost post-intake
  reply blocked capture until reconciliation. Sunlight took health from
  41 to 29 exactly once. One indoor recovery brought it to 30. Reload kept
  30 until the next pulse raised it to 31. A staged save one point above
  the indoor cap failed, passed for an exterior day, and failed at dusk.
* The second career used a disposable override marking only the interior
  of `packs/classic#place-04310` holy. Damage interrupted sleep after
  240,000 game ms with zero recovery hours. The exterior disabled paid
  casting, then dusk restored the limit with zero free points. An incoming
  Fire Dart used the current defender and recipient quote with full and
  empty pools. Returning to holy ground ultimately killed the player and
  left no outstanding intake or new deadline.

### Cost and diagnostics

With actual PH state the probe called `calendar_next_due` 1,000 times
one millisecond before the boundary and 1,000 times at it. Each pair
returned 0 and 1,000 due results, retained no work and preserved the
deadline. The figures are elapsed microseconds per batch on these runs.

| Mode | Fresh before / due | Loaded before / due |
| --- | ---: | ---: |
| Headless | 10,697 / 17,873 | 9,659 / 11,545 |
| Rendered | 7,369 / 9,092 | 8,565 / 9,162 |

Idle planning compares a cached deadline. An indoor player with only
powered magery has no timed wakeup. A due health pulse reads the current
pools and checks MOVE only for the immersed variant. Replacement site
references use selected rows and the stock list requests none. Saved
capacity checks rederive the player only when a penalty applies, in
addition to the ordinary owner validation. These samples do not isolate
startup or save latency and do not establish a performance budget.

Headless Godot reported the known Windows certificate-store diagnostic.
Both modes retained the existing single ObjectDB exit warning also seen
on the [earlier title route](PH-22-CREATED-ENTRY-2026-12-21.md).
The separate listener retention during fixture development did not recur.
No script errors or resource-in-use reports remained on the passing routes.

### Local evidence and cleanup

Each row identifies `main_project/tests/.runs/launch-audit-<mode>-<id>`.
Earlier results identify corrections or input reuse only. The independent
archive reader check remains valid for the unchanged archive extraction,
title entry and saved class. The final pair covers the expanded rule and
persistence assertions.

| Mode | ID | Observation |
| --- | --- | --- |
| headless | `1b77b300660048be9ab1319619c4a8eb` | Stock inventory caught the one new passive record. Reconciled above. |
| headless | `b81f2e99a483481baaa1f8f9be123fee` | Interim stock passed before the holy-site reference extension. |
| headless | `651d07b4e089476db24d407f359293c9` | PH test stopped at an injected lost reply. Fixture now resumes TIME. |
| headless | `35c65cf09e0749f291be2ef7ebcaf22d` | First writer left a captured listener alive. Replaced it with a bound method. |
| headless | `1a99a7325dde49af985d709a66274043` | Interim write/read passed 119/25. Input for the standalone reader. |
| headless | `982040eb8a2542f78388ea215ce83b60` | Interim PH passed 249, including the first 90-option table. |
| headless | `11a0514bdb3d4e53ae61f06b808b1663` | Holy fixture hit integer overflow. Divide first when converting a long interval. |
| headless | `17819384f53943aba533f5a77b5fcfd1` | Entrance threat correctly blocked rest. Use the safe opening. |
| headless | `3bf7f9affd6f4b8e9bc5069201ee2581` | Interim holy passed 90 after those fixture corrections. |
| headless | `2252e7b1df244ea7bc74d1bb4c3e553e` | Standalone reader passed 193 using the archived fifth run. |
| headless | `143c7f1d77704794b61f8b7b60fe1504` | Holy passed 97 before adding terminal and transition checks. |
| headless | `b1c42211188045b4b6f9ec81f9632706` | Stock caught the missing projection fault case. Added the broken site to the guard. |
| headless | `d36608b1d7604cc7a4ca9ebbfe8aba65` | Stock passed 11, including inventory and projection checks. |
| headless | `66c4e1bbb77c424eb98bb07662b86ca1` | Final write/read passed 287/201. |
| headless | `04c12083d5424d888271dd353bbec29b` | Final holy passed 99. |
| rendered | `483db3e62bc948fca2e16016f9d5c9d9` | Final write/read passed 287/202. |
| rendered | `8647b1b98a3b4310adacabde4f04c1b3` | Final holy passed 99. |
| headless | `a55b1d5c320043c38ae5139efe51b098` | Preset smoke passed 76. |

The remaining local helper root is `main_project/tests/.runs/ph-career-traits-dev-7ddd002`.
After child exit, containment and reparse checks, the 19 exact roots retain
241 files (6,429,911 logical bytes), including 128 verified archive members.
Kept the small reports, diagnostic logs, covered-load frame, source hashes,
test inputs and helpers. Removed reproducible caches and unpacked copies.
No repository-wide storage inventory was performed.
