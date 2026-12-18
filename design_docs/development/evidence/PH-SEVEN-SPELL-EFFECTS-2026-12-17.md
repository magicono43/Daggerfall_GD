# Seven additional Privateer's Hold effects · 2026-12-17

[Assignment](../handoffs/PH-SEVEN-SPELL-EFFECTS-PROMPT.md) · [Authoring and replacements](../../../main_project/content/magic/README.md) · [Earlier magic work](PH-MAGIC-FOLLOWUP-2026-12-16.md)

Focused Windows delivery from 9914c10 with the user's handoff already present.
Use a fresh Explore Privateer's Hold session. Existing grants and their order
are intact. Light's recipes, visuals and mechanics are unchanged. No MageLight,
Spell Maker interface, general catalogue work, PH-21 or unrelated NPC feature.
IMP-033, IMP-034, IMP-040, IMP-058 and IMP-064 stay open. Human acceptance
and missing real integrations remain pending. Comprehensive regression,
platform, stress and milestone qualification and Windows debug and release
exports are deferred awaiting explicit user instruction and authorization.

## Reference and decisions

Read the pinned [DFU 1.1.1 effect sources](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/)
and callers under Assets/Scripts/Game. DFU source is MIT reference. The local
licensed classic data remains external and read-only. No source data, DFU art
or sound was copied into the game tree. Use the current 89-byte SPELLS.STD
importer with 255 decoded as signed -1 for the subtype. MAGIC-006/007/009,
023, 025, 026, NPC-012, RULE-017/018/019 and PROJECT-DATA-D01 govern the
native behavior and the deliberate balance and presentation differences.

DFU duration and chance costs below are coefficient pairs. The PH column
shows the actual spellbook label, settings and observed level-one magicka
cost before any fixture price override. In this table +n means per level.
The seven shipped native profiles use offset 0 and coefficients 1 and 1
for each supported component and the current RULE-018 school/target/minimum
calculation. This makes each example usable within 25 magicka. Native costs
are intentionally different from DFU training and purchase prices.

| DFU family and key | DFU costs and RSC | PH recipe and measured cost |
| --- | --- | --- |
| Alteration/Climbing 28/255 | duration 20,20 · 1278 | Climbing, native playtest 5+1 rounds · 5 |
| Alteration/Jumping 27/255 | duration 20,8 · 1277 | Jumping #036 legacy 38, 3+1 rounds · 5 |
| Destruction/Disintegrate 5/255 | chance 80,140 · 1215 | Sphere of Negation #051 legacy 55, 20+2% projectile · 7 |
| Illusion/ShadowNormal 24/0 | duration 20,80 · 1273 | Shadow Form #042 legacy 45, 1+1 rounds · 5 |
| Illusion/ShadowTrue 24/1 | duration 40,120 · 1274 | Shadow (True), native playtest 5+1 rounds · 5 |
| Mysticism/ComprehendLanguages 44/255 | duration 60,68 and chance 40,68 · 1305 | Tongues #045 legacy 49, 1+1 rounds and 20+2 score · 6 |
| Thaumaturgy/SpellResistance 22/255 | duration and chance 20,100 · 1270 | Spell Resistance #037 legacy 39, 1+1 rounds and 25+2% · 7 |

All six buffs here use self and magic. Definitions allow all five delivery
modes with magic except caster-only Comprehend Languages. NPC locomotion
enhancements remain unavailable in the current MOVE adapter. Disintegrate
supports the four non-self modes and all five elements. Additional matching
records such as Spell Shield #020 and Hand of Decay #052 resolve without
adding more PH grants. No name or PH test ID selects mechanics.

## Observations by consumer

- **Climbing.** Followed DFU PlayerSpeedChanger's doubled climb rate into
  MOVE. Actual retained wall grip, standing walk 4.43038 m/s, measured upward
  1.47679 → 2.95358 → 1.47679 m/s at the same wall. Casting on the wall,
  recast, separate flags, expiry and another active Fortify source were
  exercised. MOVE's 3 m/s cap still applies. Current PH's temporary 100%
  climbing policy masked the success bonus (raw 105 throughout). With the
  controlled lower base of 40 and the same skill inputs the calculation
  changed 51 → 57 → 51. The stock policy was left intact.
- **Jumping.** DFU AcrobatMotor's enhanced term maps to E = 0.6. At 60 Hz
  the first integrated vertical speed changed 4.391667 → 7.091667 → 4.391667
  m/s (4.5 × 0.6 added at launch). Heights above takeoff were 0.55806 →
  1.37805 → 0.55806 m, apex ticks 28/44/28. The source expired during
  flight. The existing impulse, collision/landing route and Slow Fall
  restriction survived. No repeated jump boost or cross-activation.
- **Disintegrate.** DFU EntityEffectManager.AssignBundle lines 521–594
  applies the first MagicRound immediately after admission. A zero retained
  save cancels it. A positive retained percentage admits the binary effect.
  Native delivery reads current HP after settlement and uses CHAR's exact
  drain through the normal lethal path. In the fixed fixture a failed 0%
  chance and cold immunity left all 750 HP intact. A marked 750-HP victim
  lost exactly 750 despite a lost intake acknowledgement. One defeat, one
  placed nonblocking corpse with a ready ITEM container (empty in this
  fixture) and one stored soul survived cold load. No arbitrary damage,
  loot removal or second intake. A 100% ward canceled a returned projectile.
  Without the ward, one return killed the caster with original caster,
  reflector and return count 1 recorded. The real stock projectile was
  readied and released separately from these controlled outcomes.
- **Shadow (Normal).** DFU EnemySenses and the established illusion gate
  keep priority Invisibility, Chameleon at 8%, then Shadow at 4%.
  Invisibility used no draw. Switching to Chameleon in an unassigned window
  and crossing the next boundary assigned two percentiles across those two
  windows. Two Shadows used one percentile (41) in the next 62.5 ms window,
  blocking sight with pursuit memory still present. Existing observer family
  counters run first and geometry still gates perception. No wall bypass.
  Friendly casts, a failed offensive chance and full immunity left Normal
  intact. Successful hostile Soul Trap broke it. The physical test delivered D0 = 3
  with all health loss absorbed by Shield. Only Normal broke.
- **Shadow (True).** Survived the same hostile application and selective
  Normal removal. The stock paid Dispel picker removed the selected source.
  Real sight returned with no second language award. Both tiers expired
  normally after restore. A package-granted NPC used a genuine self cast and
  the NPC target projection reported Shadow. A second fixture exercised
  autonomous NPC choice. The shaman paid for
  Invisibility, Chameleon and True Shadow in that order, with one source
  each and no immediate redundant cast. No stock enemy grants were added.

- **Comprehend Languages.** DFU EnemySenses.FixedUpdate, EnemyEntity's
  language mapping and FormulaHelper.CalculateEnemyPacification informed
  NPC-012 and RULE-019. Published mappings include Orcish for the orc and
  shaman, Impish for the imp, Etiquette for the archer and Streetwise for
  the thief. Unmapped bodies use none. The imp and archer had stale
  classifications. Resolve once at first accepted hostile player detection,
  before attack or alert. Ordinary score is live skill + floor(Personality/10).
  For Etiquette and Streetwise it is floor(skill/10) + floor(Personality/5).
  Add 10 sheathed or −25 drawn, then E = B + I × floor(L/D) from release.
  Clamp to 0–200 and require one bounded(200) result below it. Tongues gave
  22 without a magic draw. A different 200-point recast extended the original
  22. Expiring it before approach led to failure, an alert and +1 Orcish.
  Casting late and reacquiring sight did not retry. With a freshly applied
  200-point test bonus the same seeded 3 m encounter succeeded on approach,
  with no alert or target, +3 Orcish and “Pacified Orc Shaman using Orcish
  skill.” Social failure gives zero. The outcome remained peaceful past
  expiry and fresh load. Accepted hostile magic then ended protection.
  The 200-point fixture makes the contrast deterministic. The ordinary
  player grant adds 22 at level one and cannot guarantee success.
- **Spell Resistance.** DFU TryResistance and its custom ChanceSuccess
  motivated the separate interception check. MAGIC-007 uses per-entry
  absorption → reflection → Spell Resistance → applicable cast chance →
  ordinary save. Self delivery skips resistance. Ranged area entries can
  affect their caster. The two-entry area canceled both player entries while
  the shaman received both (eight magic draws total). The real hostile bolt
  took four draws and 7 HP at 0%, one draw and 0 HP at 100%. Recasting
  extended a single ward, absorption refunded with only one draw, the
  returned projectile could be stopped, and selective Dispel removed the ward.
  Caster-only buffs still landed. No new save-bypass mechanic was added.
  Resistance runs upstream of the save decision. An independent save
  exemption is not exposed by this qualified local delivery adapter.

### Ownership and limits

The [timed contract](../MAGIC_TIMED_EFFECTS_CONTRACT.md) retains live sources,
captured settings, power, provenance, expiry and required native links. The
projection for status, mobility and perception is rebuilt on publication and
restore and released with the final source. Death and retirement invalidate
it. Interception decisions survive only unfinished delivery. CHAR owns actual
vitals, lethal facts and practice. Ordinary corpse, inventory and soul owners
retain current facts for their existing lifetimes. NPC keeps one meaningful
first-encounter status per resident until actual actor removal, across
temporary geometry retirement. Only unpaid practice or pending cancellation
and feedback survive to acknowledgement in an interval. SAVE rejects
unfinished work. No new action log, deduplication history or migration.

Language eligibility requires the current unclaimed local WORLD context,
a monster or class body and a supported mapping. No claimed quest exception
or companion relationship provider is composed here. No new quest, party,
translation or dialogue behavior is claimed. Existing observer counters,
wall tests, stochastic partial-save distribution, low-level career absorption
and unrelated locomotion paths were inspected or reused within their
existing limits. This work does not requalify all of those systems.

## Measurements

Windows, official Godot 4.7.2 ed1daf0bf, working tree at each run as identified
in its source manifest, isolated user storage and installed project imports.
Local arena2 at C:/Games/Daggerfall/arena2. Rendered observations use Intel UHD
Graphics 630, D3D12 Forward+. No concurrent demanding job during measurement.
No forced OS cache purge or export. Launch audit used the stock complete
composition. The fixture roll stream uses 32 zero seed bytes and DATA opening
time. Performance samples are local diagnostics.

The existing concealment-performance control used uncapped rendered PH,
the same idle cave and short alternating walks before and after implementation.
The Shadow course uses the same setup. Values in µs are median / p95 of whole
physics ticks. Control Normal and True are Invisibility. Shadow Normal uses
six 250 ms legs per state (92 ticks) to stay inside its short shared-round
lifetime. Other states use 16 legs, about 245 ticks. Removal is controlled.

| State | Earlier control | Later control | Shadow |
| --- | ---: | ---: | ---: |
| Inactive idle | 6746 / 8313 | 6906 / 9694 | 6841 / 7852 |
| Inactive walk | 7193 / 8812 | 7280 / 9503 | 7232 / 8093 |
| Normal idle | 7348 / 9693 | 7078 / 9468 | 7029 / 7945 |
| Normal walk | 7327 / 8411 | 7442 / 9439 | 7200 / 7870 |
| True idle | 6844 / 7544 | 6982 / 8519 | 6861 / 7490 |
| True walk | 7310 / 8778 | 7353 / 9389 | 7221 / 8094 |
| Removed Normal idle | — | — | 6893 / 8182 |
| Removed True idle | — | — | 7023 / 8684 |

Control upper tails varied, including inactive ticks. No general FPS
improvement established. Shadow inactive idle peaked at 22.9 ms, Normal
walk at 8.3 ms and True walk at 14.4 ms. Existing counter observations
averaged 43–45 µs per active read. The detector did not acquire extra
per-frame rolls. A fixed-step single-shaman approach measured the full
sensing phase on the first failed detection at 1534 µs and success at
2442 µs including practice, relationship and notice work. Pre-detection
steps were typically around 500–600 µs. A blocked Shadow window sampled
542/632/578/553 µs for that eligible observer. These are individual traces.
There is no new idle skill read, activity flush or recurring language roll.

Matched ten-tick rendered wall samples had median 6912, 8416 and 6750 µs
before, during and after enhancement. Peak active 11493 µs. The middle
segment moves twice as far and exercises more movement work. The sample
does not isolate the cost of distance, collision substeps and live effects.
No extra geometry query was added by the spell. The larger active cost
deserves observation during ordinary play.

For recurring mobility queries the alternative was to sort and derive on
every read. Four 256-read batches in seven-defense compared that to detached
reads of the published projection. One source took 724–742 vs 1484–1513 µs
per batch. Six sources took 708–716 vs 5986–6029. First reads were 5–6 µs.
The zero-source path now returns the default shape before sorting. Expired
state in seven-mod measured 605–607 µs per 256 public reads. This trades
bounded per-actor storage and publication work for no per-frame source
scan or repeated sort. Publication costs were outside this read comparison.

The opt-in counter probe sums actual policy and stage callbacks per entry.
Two one-source NPC bolts cost 348/290 µs before and 126/154 after skipping
component valuation and capacity reads when no incumbent or career can
absorb. A six-source bolt took 139. Two zero-source area entries went from
214/190 to 75/71. Actual successful absorption still valued the refund
(268 → 241). Disintegrate callbacks went from 228/198/199 to 80/77/74.
Source selection scans current candidates only at interception. Filtering
schools and self permission precedes strongest-power choice and stable
application-order ties. No new poll or RNG draw is needed while inactive.

## Book, feedback and provenance

Compared stock 1152 × 648 captures to the pinned DaggerfallSpellBookWindow
and HUDActiveSpells source measurements. The book uses the classic
SPBK00I0.IMG 259 × 164 frame, ICON00I0.IMG, MASK04I0.IMG, font and palette.
At this viewport the 320 × 200 logical surface scales by 2.7 horizontally
and 3.24 vertically. The book frame spans about 699 × 531 pixels. The DFU
list is (5,13) 110 × 130. Effect panels begin at x138 and y40/78/116,
118 × 28. The 16 × 16 spell icon starts at (149.25,14). Selected names
and long Comprehend Languages text fit. Parchment details display real
duration, chance and magnitude fields, restored focus and selection after
pointer dismissal. The current scroll aperture can show part of the next
row. No general list redesign.

The stock handler opened via F, highlighted the learned entry, accepted a
pointer click on the actual panel, dismissed the parchment, then used the
book Ready handler (double-click, Enter or Confirm in play). Self casts
began on ready. Ranged activation required fresh input. Each spell was
unpaid at 120 ms with rendered hands frame 3, paid once at 200 ms and
advanced through recovery with one school award. A zero-pool attempt failed.
Tests froze automatic physics, controlled time and refilled between spells.
The separate equipment and access owners still gate the physical book.

Checked one OpenBook 384 submission, no page turn on inspection and one
PageTurn 362 on close per spell. DFU's effect-panel ButtonClick occurs in
buy mode only. Existing cast and impact AV routes remain in place.
Audio evidence covers submissions and timing. Speaker output and live
DFU execution remain unverified. DFU text keys youAreAShade and languagePacified inform
the localized shade and pacification messages. Description text adapts
the RSC entries to accurate native behavior, especially the jumping term
and absence of dialogue translation. No verbatim asset export.

Initial review found generic active markers. Opt-in definition icons now
resolve through the existing AV provider for these six timed models and are
cached by the HUD. Observed five real icons and +1 in the stock lower dock,
and an unobstructed named pacification notice. DFU's grid instead supports
multiple sizes (e.g. 16 × 16 from 27,16 with a 24-unit step). The existing
compact dock, stacking of duplicate shade notices and icon overflow remain
project differences. The HUD uses definition art, without tracking per-entry
appearance edits. External and unknown bundles keep their generic marker.
No pixel-perfect equivalence or manual listening claim.

## Mod support and stock publication

The focused review used isolated enabled packages in dependency order,
a loose Overrides directory and the real DATA resolver. The Seven fixture
adds authored multi-entry spells and grants, a 750-HP actor and controlled
save settings. Seven-mod gives a real NPC a Shadow self-buff, edits its
purpose and the effect label, sets Shadow to 19%, then supplies a loose
cost profile, resistance-first order, an explicit counter-hit exception
and a localized CSV replacement. The winning price provider was @loose.
The 12-point chance component reached the actual quotation and debit.
The exempt attack bypassed a 100% source, and the loose prose reached the
actual effect panel. Timers expired. Stable imported identities remained.
A duplicate defense stage failed before session start. Modified captured
language settings failed native validation without changing live sources.
Separate writers/readers republished the same packages, restored compatible
sources, practice, identities and vitals and performed zero synthetic
applications or rolls. DEV logical draw counters restart in a fresh process.

Review also found a pre-existing cache eligibility pin mismatch. Compared
the ten pinned generator files from 26f4852 through 9914c10. Only
classic_access.gd differed, in hand and mobile pixel decoding outside the
two geography/layout generators. Updated the generator digest from
16a85598… to a4105f71… after checking the inputs. Unchanged authored cache
payload pins and normal content validation remain mandatory. Shipped DATA
now has 70 domains, 88 resources and 39,776 rows, up 33 from 39,743.
The reviewed change is 7 casting prices (124→131), 9 definitions (259→268),
1 immediate health profile (17→18), 6 timed models (41→47) and 10 text
records (112→122). The scenario, sensing, body mappings and counter policy
change existing rows. The last audit qualified the cache with no guard problems and 11.83 s
for folder selection, versus 11.85 s on the earlier reconciled pass.
No native toolchain or library change.


## Review files

- `design_docs/development/` — `MAGIC_CASTING_PIPELINE_CONTRACT.md`, `MAGIC_COUNTERMAGIC_CONTRACT.md`, `MAGIC_DEFINITIONS_SELECTION_CONTRACT.md`, `MAGIC_IMMEDIATE_HEALTH_CONTRACT.md`, `MAGIC_SPELL_PRESENTATION_CONTRACT.md`, `MAGIC_TIMED_EFFECTS_CONTRACT.md`, `MAGIC_TRAVERSAL_RECALL_CONTRACT.md`, `MAGIC_UTILITY_SOCIAL_CONTRACT.md`, `NPC_SENSING_CONTRACT.md`
- `design_docs/development/tasks/` — `IMP-033.md`, `IMP-034.md`, `IMP-040.md`, `IMP-058.md`, `IMP-064.md`
- `main_project/content/magic/` — `README.md`, `counter_policy.json`, `health.json`, `additional_costs.json`, `additional_models.json`, `additional_spells.json`
- `main_project/content/npc/` — `archers.json`, `casters.json`, `sensing.json`
- `main_project/content/scenarios/` — `ph_geometry.json`
- `main_project/content/text/` — `spellbook.csv`
- `main_project/scripts/char/` — `actor_state.gd`, `vitals_view.gd`
- `main_project/scripts/combat/` — `npc_native_links.gd`
- `main_project/scripts/data/` — `casting_rules.gd`, `counter_rules.gd`, `enemy_archetypes.gd`, `health_effect_rules.gd`, `npc_spellcasting.gd`, `sensing_policy.gd`, `shipped_cache.gd`, `timed_effect_rules.gd`, `utility_rules.gd`
- `main_project/scripts/magic/` — `countermagic.gd`, `definitions.gd`, `health_effects.gd`, `timed_effects.gd`, `timed_native.gd`, `traversal.gd`, `traversal_profiles.gd`, `utility_effects.gd`
- `main_project/scripts/npc/` — `enemy_construction.gd`, `sensing.gd`, `spellcasting.gd`
- `main_project/scripts/rule/` — `effect_health_math.gd`, `language_pacification.gd`
- `main_project/scripts/session/` — `m2_encounter_facts.gd`, `native_local_motion.gd`, `session_shell.gd`
- `main_project/scripts/ui/` — `gameplay_hud.gd`
- `main_project/tests/` — `magic_timed_cases.gd`, `magic_utility_cases.gd`, `npc_stock_crowd_facts_cases.gd`, `ph_climbing_cases.gd`, `ph_concealment_performance.gd`, `stock_composition.gd`, `magic_seven_cases.gd`
- `main_project/tools/` — `review_ph_hud.ps1`, `verify_magic_utility.ps1`
- `design_docs/development/evidence/` — `PH-SEVEN-SPELL-EFFECTS-2026-12-17.md`

## Reproduction and evidence limits

Run from the repository root with `& ./main_project/tools/<script>`.
Each mode is an independent invocation. Counts are assertions, including
setup and teardown. See the run ledger below for exact roots. Hashes and
fixture settings are in the per-course reports. Use the named phase result
when a cold reader shares a writer root.

| Script and selector | Headless | Rendered |
| --- | --- | --- |
| profile_launch.ps1 -Stage stock | 11 passed | — |
| verify_ph_climbing.ps1 -Route casting | 43 passed | 43 passed |
| review_ph_hud.ps1 -Stage concealment-performance -MaxFps 0 | — | 40 before and 40 after |
| review_ph_hud.ps1 -Stage concealment-shadow -MaxFps 0 | — | 40 passed |
| verify_magic_utility.ps1 -Stage seven-book | 151 passed | 168 passed |
| same launcher, seven-defense + fresh seven-corpse | 102 + 15 passed | 102 + 16 passed |
| seven-return | 64 passed | 64 passed |
| seven-language | 70 passed | — |
| seven-save + fresh seven-reader | 59 + 23 passed | 60 + 24 passed |
| physical | — | 102 passed |
| npc | 17 passed | — |
| seven-mod and seven-invalid | 26 and 3 passed | — |

Also ran Godot directly with `--headless --path main_project --script res://tests/npc_stock_crowd_facts_cases.gd`
and isolated storage and log. All 18 assertions passed, including one
Shadow counter with two independently concealed peers. Headless Windows
reported its known local certificate-store warning. No network dependency
or credential change. No broad suite, exported executable or corpus sweep.

The movement course predates the icon-only change and the empty traversal
fast path. The latter returns the same empty shape, compared directly to
a fresh derivation. The full PH control predates the final absorption
optimization, which runs only on delivery. The Shadow course includes
active icons. The headless reflection and negative language cases predate
the refund fast path. The settled results and RNG evidence are retained.
Rendered return, both combat modes and both restored-peace courses exercise
the final eligibility path. The final fixture-only bow correction is confined
to the npc selector. Each observation belongs to its recorded build.

### Earlier attempts and corrections

Initial stock failed on an Array API misuse, then exposed the stale pin.
The reviewed count initially reported +30 and then +33 after the three
feedback entries. The climbing setup needed deferred entry readiness.
The mixed area case initially used area-self, correctly excluding its caster.
The first reflected death assertions passed but process teardown leaked
resources. Returning to title after death fixed teardown. The first reader
incorrectly expected a prior process's diagnostic draw counter. The first
illusion check mixed integer and JSON numeric types and straddled two windows.
A success notice from Dispel contaminated a later recovery check, now
separately asserted and cleared. Saving a corpse required actual owner
preparation and map readiness. The fresh reader had enough restored mana
to attack without a test-only refill. A mod query was moved to the resolved
policy before first sensing. The old autonomous NPC fixture omitted the
required bow tactic and the new concealment field. All affected boundaries
were corrected and rechecked. Failed attempts are retained for diagnosis and
excluded from passing results.

### Human playtest

1. Start Explore Privateer's Hold with the physical spellbook. Press F and
   scroll to the appended entries. Select an effect panel for details,
   click to dismiss, then double-click the spell or press Enter. Refill by
   resting safely or use fresh sessions between examples.
2. Compare a jump on open level ground before and after Jumping. Begin
   climbing a reachable wall and cast Climbing while gripping it. Watch the
   speed return to normal on expiry.
3. Approach with Shadow Form and land a hit. Repeat with Shadow (True)
   and inspect the surviving effect. Dispel it if desired.
4. Cast Tongues before a fresh orc first detects you, with weapons sheathed.
   A success names the enemy and skill. Failure has no second attempt.
5. Use Spell Resistance before a hostile caster releases a spell. Try
   Sphere of Negation on a living target, aim and activate after readying.
   Both are chance-based. Inspect the ordinary corpse after a successful kill.


### Exact run ledger

Prefixes below are relative to `main_project/tests/`. Append the displayed
GUID to each prefix. Each row identifies one independent root. Earlier
attempts are listed with their limiting observation.

`.runs/ph-hud-rendered-`

- `f5cc449886d14d3594491976a499ada3` · control before
- `1dc6b1e4a9614bdbb3b52ba994192018` · control after
- `383c42c5170d4cd4bbd41b5b4b53a297` · Shadow

`.runs/launch-audit-headless-`

- `7d7a7d0278504b2fad833681bea65a8b` · array error
- `34c84e144a2b4c67824a41771372d438` · pin mismatch
- `e04c59e986164d7c8f6722254c5a5311` · inventory delta
- `2800ba65aefb40468cb412eb187d46a8` · reviewed pass
- `fa7312ed31b74790bfcfc07d8077a872` · final pass

`.checks/ph-climb-casting-headless-`

- `46d30018c3d94341ad13dc4e3c06e501` · setup not ready
- `2eb04fd8625e4da4b8cd07b3f4d30d35` · wall and takeoff

`.checks/ph-climb-casting-rendered-`

- `a3d40696b6314adc8c14b5971993a9bb` · wall and takeoff

`.runs/magic-utility-headless-`

- `111c31b2dd0a41299ef75efc8099e8f7` · book before icon correction
- `06bf53b926fd424496e523cc3761a56c` · wrong area fixture
- `80c9c13302454d45bc5e5606591afc6b` · defense before performance probe
- `67ae0b848800466989a47ae6309625a8` · initial failure/late casting case
- `97312eb39cbb4d0d8d24b6ced09ff59b` · return teardown leak
- `d21119c1184c410198e108c5d77f5dc5` · reader counter mismatch
- `dddea084b0aa49d3965ea9eec69c8712` · window accounting
- `782d1684971d468a98265eb63715f7ac` · return
- `62a0e20aad744b9b9927289b18715587` · language, Shadow, Dispel
- `babcac4a64154fbd873675c61a00a2f5` · Dispel notice in recovery probe
- `be097546e63c436ba67ad3df1ed82f98` · save before corpse ready
- `8376c409f04a45a691b1b0f167e0285a` · invalid order rejected
- `c9c702b48db443a8aa9128f93d391697` · save before map ready
- `b68e136259984eeca71e30ad7af78d8e` · defense + corpse, before price fast path
- `059302da35ac485baa5836669d6186a4` · refill unavailable on reader
- `57227b4589c24e4b9c9e1e90bc99520a` · policy read before sensing
- `27bef346106b41db9f800055b5e3f1ca` · mod
- `890aeca8c1e94dffbade45dd44eb7762` · book
- `2e72d865e50847cba2ade8dba97bfa9f` · defense + corpse after fast path
- `eca0f927aee14361a19dfa9a7f0eb4e7` · save + reader
- `d28a26c258d04545bde4d07834c2da4f` · legacy bow omission
- `bce02e4ffbcc49648999425685c1df82` · autonomous NPC

`.runs/magic-utility-rendered-`

- `d15af2efdfd141a5853a3bc3d92bf97e` · book before icon correction
- `72d495cf888f4f2faa571979f850ab58` · book, descriptions and active HUD
- `d146e8731b5b4c08bb5b7b647ff1e096` · physical
- `13878a543f1943ed8ce93a85521cfe97` · save + reader, pacification HUD
- `f1f63b349caf4704919e4bc2ce647c90` · defense + corpse
- `cecb8f0a2a3946539adab57e60bab884` · return

`.runs/seven-crowd-headless-`

- `4835ab30992f4e0d8fa92ebfb3fd25ff` · observer counter isolation

### Retention

Only the 40 exact roots above were considered. All owned jobs exited.
Non-elevated process checks found no active Godot. Checked containment
and rejected reparse points, then verified every archived noncache input
by SHA-256 before removing inactive user and roaming copies. The archive
contains 879 entries (3,407,252 logical bytes, 1,018,447 bytes compressed).
Removed 96 reproducible shader and launch cache files totalling 75,643,020
logical bytes in the final cleanup. The launch runner also compacted its
own successful audit storage. No full build was retained. Reports,
source identities, reviewed renders and logs stay in their original roots.
The exact plan, archive and verification are under
`main_project/tests/.runs/ph-seven-effects-20261217/`. Global allocation
and historical runs were outside scope.
