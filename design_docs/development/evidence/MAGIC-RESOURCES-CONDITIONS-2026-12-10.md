# Resource/stat and ordinary-condition increment — 2026-12-10

**Independent mod review, 2026-12-10:** The follow-up repaired condition-native
source validation, authored Status/identification, condition/attribute NPC
usefulness and terminal condition replacement cleanup. See the
[review/repair ledger](MAGIC-RESOURCES-CONDITIONS-MOD-REVIEW-2026-12-10.md) for new
targeted evidence, scoped reuse and unchanged deferred parent/export gates.
Original dated working-tree/completion statements below retain their history.

User assignment: fatigue/magicka healing, damage and regeneration; attribute
damage/repair, drains/transfers; poison/disease progression, eligibility and cure.
Baseline: committed `17a8738`, initially clean. Work remains uncommitted for the
user's review. Start: **08:21:35 EST (UTC−05:00)**. Initial estimate 3–5 hours.
Completed: **10:15:21 EST (UTC−05:00)**; elapsed **1h 53m 46s**.

## Delivered scope and authority

- [Resource effects](../MAGIC_RESOURCE_EFFECTS_CONTRACT.md): typed current pools,
  explicit fatigue units, regeneration/damage pulses and actual-loss transfers.
- [Attribute damage](../MAGIC_ATTRIBUTE_DAMAGE_CONTRACT.md): current source
  penalties, ordinary permanent−1 budget, repair and matching-attribute transfer,
  coherent limits and selected eligible spell-bundle Dispel.
- [Ordinary conditions](../MAGIC_CONDITIONS_CONTRACT.md): poison onset/active/residue,
  disease calendar progression/recovery, binary susceptibility/save admission,
  repair versus cure, symptoms, native current state and rat/bat contact delivery.
- [Resource consequences](../MAGIC_RESOURCE_CONSEQUENCES_CONTRACT.md): real player
  exhaustion/death consumers for direct/periodic loss and source-capacity clamps.

Approved MAGIC-017–021, CHAR-011/018/021/022/023 and existing casting, timing,
state lifetime and DATA contracts govern the increment. The user selected
**unsupported NPC fatigue-depletion delivery**, recorded as CHAR-022-D07. Nothing
adopts a new NPC incapacitation or forced-time rule. Qualifying a future NPC
behavior adapter remains explicit; nondepleting fatigue loss is supported.

The single timed calendar facade orders timed expiry/pulses before condition
events at a shared instant, and delegates actual progression once. Required
source state validates across CHAR, timed-native **v5** and required ordinary
conditions-native **v1**. Restore reconstructs current state without new admission,
initial damage, repair, cure, recovery or random draws. Older source formats and
generations lacking required owner state have no implicit migration.

## Focused verification ledger

Each family ledger records exact isolated roots, engine/input identities, actual
results, reviewed captures and cleanup. Source-exact-at-execution results are
distinguished from scoped reuse after later unrelated changes. A failed global
input guard is never represented as a globally passing launcher. Current engine
is Godot4.7.2 on Windows; classic/reference inputs remain unchanged and read-only.

| Scope | Evidence and actual result |
| --- | --- |
| Resources | [Family ledger](MAGIC-RESOURCES-2026-12-10.md): headless60/rendered61, actual transfer75, periodic42, terminal transfer17, package/loose27, native writer32/fresh-process reader15 with explicit scoped freshness; isolated performance29, 1,000 compatibility queries116,764µs with unchanged index/RNG |
| Attributes | [Family ledger](MAGIC-ATTRIBUTES-2026-12-10.md): native/current-state166, rendered stock handlers143, NPC55, capacity129 and transfer35 with explicit scoped freshness, invalid/reserved candidates3 each |
| Conditions | [Family ledger](MAGIC-CONDITIONS-2026-12-10.md): headless93/rendered95, actual NPC66, chronological lethal handling57, native38, physical contact/native41, benign-versus-hostile31, compound elemental ward26 each for poison/disease contact, invalid candidate4; final physical fault/pause24 and bonus-cleanup capacity25 |
| Condition query scaling | PASS529:128 actual independent conditions, a129th paid ordinary no-effect with no onset/count draw, 10,000 indexed queries16,742µs versus11,138µs empty; unchanged DATA build count1, RNG and current state |
| Player exhaustion | Exact reports below: actual direct/periodic/source-capacity outcomes, protected hour, independent suspension and no repeated recovery/practice |

Exhaustion report roots below are beneath `main_project/tests/.runs/`:

| Root | Focused result |
| --- | --- |
| `magic-exhaustion-rendered-649fcaa9737a46208bd01c16fde00cd1` | PASS30: real paid same-instant damage/healing, receipt handoff, one protected hour/recovery/Medical award, independent rendered capture reviewed |
| `magic-exhaustion-headless-84bbbdc470a74b908e7ec871998c3137` | PASS46: recurring recovery/depletion within one episode, work-budget1, independent pause before and during pending TIME continuation, exact final release |
| `magic-exhaustion-headless-31694dfbbc0d4b2b98e8e98b66947380` | PASS33: source-capacity fatigue clamp and original caster attribution, one hour followed by genuine incapacity, no automatic repeat/completed-hour receipt, explicit SAVE rejection |
| `magic-exhaustion-headless-be11f737c4ce4be1b24ff31a7b06d045` | PASS15: actual source-clamp lethal handling retains original caster/effect in the current CHAR death fact, releases modifier publication, no revival/extra hour |
| `magic-exhaustion-headless-2d301871adb34a04ac27abae64692d0e` | PASS32: actual periodic zero-fatigue cutoff and chronological protected-hour source progression |
| `magic-exhaustion-headless-c796e29961654d139d66e389846eb17d` | PASS13: actual danger classification, normal CHAR death and no forced recovery hour/revival |
| `magic-exhaustion-headless-3b08a8b1cad1467381c4f7dcf8c89110` | PASS2: unimplemented NPC consequence policy cannot publish |

These launchers completed their input guards at execution. Later contact-only
handoff/ward logic does not enter these non-contact courses. Later UI formatting,
source identity/future-envelope refinements do not change their admitted valid
player effects. The work-budget/pause result includes the current TIME suspension
repair. The rendered result independently exercises current ordinary collapse.
The final source-capacity courses execute the pure current modifier consequence
projection; earlier ordinary-pool courses do not enter that projection.
`magic-exhaustion-dev/source-freshness.json` records exact later input differences
for every selected exhaustion report. The final enemy-attack delta is confined to
existing physical replay/collapse interruption; these non-contact courses do not
enter it. Family ledgers retain their own bounded freshness assessments.

Focused review found and repaired actual boundary failures: a transfer trying to
start NPC recovery after player death; a condition fatigue descriptor reaching
CHAR under the wrong canonical unit; and immediate contact exhaustion discarding
the admitted physical hit. The last repair retains only the exact unfinished
physical parent/component and waits for its real release before recovery time.
Independent pause and unrelated holds remain binding. The condition ledger owns
the real-hit/retry checks. Ordinary poison/disease share the native `poison` ward,
the documented DFU `DiseaseOrPoison` baseline, independently of spell visuals.
Physical exposure does not gain spell absorption/reflection.

An additional real pause/retry exposed a caller defect after the physical hit had
already settled: enemy COMBAT rechecked ordinary simulation admission and left
the shell interval pending under the collapse hold. The repair acknowledges only
the exact retained, currently settled CORE packet after all issued obligations
finish, and stops before new cadence/actor admission. The existing current packet
and result supply the proof; no extra receipt/history was introduced. Independent
read-only review found no further issue. The condition contact courses qualify
the actual damaged pools, packet/parent release, pause/RNG invariance and recovery.

## Change map and artifact retention

The main runtime additions are `magic/resource_effects.gd`, `paired_transfer.gd`,
`attribute_damage.gd`, `conditions.gd`, `conditions_native.gd`,
`condition_contacts.gd`, `timed_calendar.gd` and `char/resource_consequences.gd`.
They integrate with actual casting, CHAR source publication, TIME, physical
settlement, NPC consumers, native SAVE and stock vitals/status presentation.
Resolved DATA profiles/models/spells/costs and validation companions carry the
replaceable baseline; contracts and task progress link this ledger.

Root exhaustion cleanup compacted18 exact inactive owned roots, independently
verifying332 archived unique-input members and145 retained evidence hashes before
and after removing338 reproducible payload files /1,708,271 logical bytes.
Reports, original failures, input identities, reviewed capture and recoverable
mod/settings/native inputs remain. No copied build/export was created. Exact
plans and verification live in `magic-exhaustion-dev/` and
`magic-exhaustion-followup-dev/`; family cleanup is recorded
in each linked ledger. Unrelated roots and real player storage are excluded.
Condition cleanup preserved and SHA-verified1,215 files /10,085,509 logical bytes
across38 exact inactive roots, removing only6 reproducible shader caches
/818,240 bytes. No copied builds/exports remain; allocated size was not measured.
Incidental task-generated editor metadata was removed separately:260 untracked
script UID files and one shader UID. Every source sibling and all521 tracked
script UID files remain; original UID bytes/hashes are recoverable from the
`magic-exhaustion-dev/` manifests. No engine was active during removal.

Final review: all requested ordinary families are implemented and targeted-verified
within these documented adapters and native boundaries. The final condition
scaling report retains601 matching recorded inputs. Git whitespace validation is
clean, HEAD remains `17a8738`, and reference/base/classic sources are unchanged.
Changes are uncommitted for the user's review.

## Limits and deferred gates

Held/equipped/passive sources, consumables, crafting, weapon coatings, special
transformation infections and established transformation cures are outside this
request. Ordinary profiles are not proof of those integrations. Optional linked
or cross-pool transfers, dose accumulation/refresh policies and unsupported owner
adapters remain explicitly bounded by the family contracts.

Unfinished collapse/incapacitation SAVE is rejected, not reconstructed as healthy.
Full cross-location Recall and earlier unqualified NPC movement/social adapters
remain outside this increment. No parent IMP-034/058/033/064 or milestone
acceptance is claimed. Comprehensive checkpoints, broad regression/platform/corpus
sweeps and Windows debug/release exports remain **deferred, awaiting explicit
user instruction and authorization**. Permission to open testing windows does
not expand that scope.
