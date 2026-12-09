# Timed buffs and debuffs — delivered for review

The subsequent [timed mod review](MAGIC-TIMED-MOD-SUPPORT-2026-12-09.md) repairs
component/source identity, enemy utility, long-caption projection and coupled
CHAR domain handling. It introduces native timed payload v2, explicitly rejecting
v1 without migration. The delivery evidence below retains its original scope
and input identities.

User requested real timed buffs/debuffs connected to casting and shared enemy
hooks. Started **2:56:09 PM EST (UTC−05:00), December 9, 2026**, estimated3–5h.
Initial worktree clean at `cbc31e09a5b6bea956a9fae521b6120018975730`.
Godot4.7.2 `ed1daf0bf`; existing native adapters/dependencies unchanged.
Changes are uncommitted. No comprehensive checkpoint or exports authorized.

## Scope and owners

See [the bounded contract](../MAGIC_TIMED_EFFECTS_CONTRACT.md). Families are
attribute fortification (eight attributes), Paralysis, Silence and Free Action.
MAGIC owns continuous lifetime/suppression/current source state, CHAR applied
stat source values and derived pools, TIME chronological expiry, UI current
disclosure, and NPC pure usefulness/actual shared admission. No periodic damage,
regeneration, persistent attribute drain, Shield, reflection or constant/equipment
family is claimed.

`magic.timed:profiles` declares effect and timing records, including school,
recipients, save adjustment, attribute/cap contribution, timing, stacking,
supported duration domain and expiry warning. New native loadouts/costs are
authored replaceable tuning; no unverified classic aliases were invented.
Existing Free Action's classic type26 metadata is enabled through the real
family, retaining its source/license mapping. The ordinary PH book additionally
offers Strength fortification, Free Action and Silencing Dart; the Shaman has
supported native buff/control spells. Actual DATA publication remains atomic,
locked, point-indexed and subject to package/loose precedence.

The existing health receiver now dispatches these qualified continuous families
alongside immediate health components, retaining authored order, actual payment,
chance, defenses and technical retry. Paralysis checks hard immunity/Free Action
before ordinary chance/save. Status saves are binary (R>0 retains full duration);
fortification retains its mitigated resolved magnitude. Compatible source-local
extension preserves power without another magnitude roll or bonus.

CHAR prepares a source replacement without publication, then MAGIC/CHAR commit
coherently and release the one pending result. Current applied source values are
saved as CHAR state and checked against actual MAGIC contributions. Source
cleanup recalculates surviving values; no subtraction from clamped totals or
resource refill. NPCs retain their existing level-based magicka formula rather
than being silently switched to the player's Intelligence formula.

TIME enables only the actual first-party continuous-expiry composition through
the new narrow boundary. Other due-owner/native/partial-MOVE profiles remain
blocked by their existing checks. Prior performed MOVE work settles before a
boundary; point next-due reads use owner-maintained minima. Due expiry consumes
the same ordinary interval and reauthorizes its original later-owner delivery
after the TIME hold, without new time. Input order for this composition remains
the existing ordinary frame order. Explicit simulated operations retain the
chronological scheduler's interruption/actual-endpoint behavior.

CORE's disclosed-effects directory now validates the composed service list.
This was necessary to expose the new actual MAGIC provider to the existing HUD.
No UI objects are saved or granted effect authority. Suppression and per-component
lifetimes remain inspectable; generic cosmetic fallback is supported.

## Focused verification ledger

Maintained entry: `main_project/tools/verify_magic_timed.ps1`, isolated storage,
fixed seed, normal full startup adapters and actual PH geometry. The controlled
fixture replaces population with one guarded Shaman placement, zero start odds
and0.01m physical reach for player/status courses. It preserves all assigned
knowledge when exercising an additional manual coordinator grant. The AI course
uses explicit guaranteed odds/preference/range controls and three supported
assigned spells; real MAGIC/CHAR/NPC/MOVE/physics remain active. These are not
whole-map/corpus or physical-device acceptance claims.

All run names below are under `main_project/tests/.runs/`. Maintained launchers
check source/fixture/native/classic input hashes again at exit and validate
result, process exit and engine errors independently.

| Scope | Evidence | Status / remaining work |
| --- | --- | --- |
| Final scripts/fixtures compile through actual entry | Final headless/rendered logs below; development probe `timed-effects-dev/compile.log` | Passed; no script errors in final courses |
| Existing immediate health caller | `magic-health-headless-3535e83a87914b0d80fc5149a915d33b/basic-result.json` |32 passed; real healing/damage and published starter grants |
| Actual buff/control, stock selector/hands, motor restrictions, suppression/reactivation, new-paralysis protection, HUD details and rest interruption | `magic-timed-rendered-e68d1d1f3ea946949d941e359b40fae4/conditions-result.json` |83 passed; seven captures preserved, including readable suppressed-state details |
| Actual enemy AI buff/control selection, full-cost execution and defeated-recipient cleanup | `magic-timed-headless-de54f1483fed412c8756d71860459897/npc-result.json` |18 passed; ordinary owners with labelled tactical controls |
| Active/suppressed native writer and fresh reader | `magic-timed-headless-360ff90b3bbf4b49a698a59bcda17bca/native-result.json` and `native-reader-result.json` |69 +16 passed; four accepted contributions, exact timers/pools/stats/practice and suppression, no new cast/effect callbacks |
| Lost intake/expiry acknowledgements, actual recovery, original later-owner interval and result release | `magic-timed-headless-4452fea8caa54338a04d985ae1e49939/retry-result.json` |45 passed; no repeated source/payment/MAGIC roll, practice delivered once through completion |
| Package→loose policy, independent/strongest/replace/refresh/removal, caps, no refill/clamping, gameplay/calendar/frozen timing, unsafe/zero duration | `magic-timed-headless-969aea7932184ce0b1ea0023b28612f5/mod-result.json` |114 passed; actual casts and explicit loiter, no forged TIME commitment |
| Missing required timing reference | `magic-timed-headless-dfc2e45f8e81465cb3d78cbd2ba5877a/invalid-result.json` |2 passed; complete candidate rejected with the required clock diagnostic |
| Comprehensive / platform / corpus / exports | Not executed | **Deferred, awaiting explicit user instruction and authorization** |

These are379 selected assertions across bounded courses, including their repeated
entry/basic checks. `timed-effects-dev/final-verification.json` independently
checks final results, logs and source identities. Native/NPC/retry/mod/immediate
courses match all current input hashes. The render matches every runtime/content
hash; its only later fixture change fixes the separate health course's obsolete
two-spell expectation, in an unexecuted parent `run` branch. The invalid-candidate
report predates only CHAR/MAGIC recipient-retirement cleanup and that unrelated
fixture assertion. Its DATA validator/content identity and rejection path remain
current; it never enters an actor scope. No older development pass substitutes
for these named final scopes.

The final mod course ran without competing engine jobs.1000 iterations of actual
cached timed-model, provider restriction and CHAR attribute point queries took
37,655µs with the complete current adapters/classic catalog and two actual active
sources. DATA index builds stayed at1, with no RNG/state changes. This is a focused
cost observation, not a performance budget or crowd/stress qualification. Point
next-due reads use maintained minima; physical source proofs use current scalar
revisions rather than whole-catalog or effect-tree hashing.

Development failures remain preserved: the empty-opponent fixture did not provide
the required player progression composition; the corrected guarded encounter uses
the real provider. A manual-grant fixture initially omitted assigned AI knowledge
and then omitted its deliberate cast request; both fixture errors were repaired.
The HUD service-directory defect was repaired in production. Native fixture parse
errors were caught before qualification; the owned failed process was stopped,
and the maintained compile probe now includes the fixture script.

Additional preserved development failures caught float/integer native model
fingerprint differences, fixed by normalization before hashing. A controlled
clock course initially supplied an unsupported >1-second combat interval; it now
uses separately eligible bounded intervals. A first rendered fixture disabled
the host physics loop without delivering queued input; the corrected course
calls the real stock input handler explicitly. The aborted fixture reported
exit resources still in use; successful final courses have no ObjectDB/resource
leak warning or engine errors (headless certificate-store noise is the known
environment exclusion). A mixed-source save fixture initially exceeded the
player's ordinary affordability, then omitted a declared required chance setting.
Its final labelled low-cost profile preserves complete settings and real payment.
The old health fixture's two-spell count was replaced by exact published-grant
comparison. No gameplay assertion was weakened to hide a production failure.

## Review and remaining limits

1. Start a fresh **Explore Privateer's Hold** entry. Press **F**, Ready **Lesser
   Fortify Strength**, and inspect the hands, effect marker and current Strength.
   Permanent Strength and current fatigue remain unchanged by the capacity gain.
2. Ready **Free Action** to see its lifetime. Ready **Silencing Dart**, aim and
   make a fresh left-click for real projectile/contact delivery. Ordinary enemy
   chance, range, affordability and defenses still apply.
3. Appropriate Shamans have a Strength buff, touch Paralysis and projectile
   Silence in their assigned book. Their tactics and purposes are DATA-owned.
   The controlled course guarantees opportunities only for reproducible review.
4. Click the effect marker/details to inspect effective/suppressed components and
   expiry warnings. The captured motor check uses logical keyboard events through
   actual MOVE, not a physical-device acceptance claim. Existing elemental
   projectile/impact AV is reused through the ordinary released-delivery path;
   this increment adds no independent AV clock or new effect-specific assets.

Authoring and provider limits are in the [contract](../MAGIC_TIMED_EFFECTS_CONTRACT.md)
and [magic authoring guide](../../../main_project/content/magic/README.md). Timing
conversion/migration, sub-millisecond dispatch, periodic regeneration/damage,
attribute drain/repair, Shield, reflection, constant/equipment sources and general
Dispel/Cure eligibility remain outside this bounded delivery. Native captures
require settled owner boundaries; unfinished effect settlement is not advertised
as a supported mid-operation save. Parent IMP-033/034/058, PH-12/27, milestone /
joint gates and user acceptance remain open.

## Changed implementation and cleanup

New `timed_effect_rules.gd`/four timed content files supply replaceable definitions,
costs and loadouts. `timed_effects.gd` and `timed_native.gd` own current sources,
expiration, suppression and persistence. `magic_modifiers.gd` adds CHAR's coherent
applied-source reconciliation and native numeric-domain check. Existing casting
admission, actual enemy assignment/AI, physical restrictions, TIME/CORE readiness,
native linking and HUD disclosure consumers use these owners. Maintained entry is
`magic_timed_cases.gd` / `verify_magic_timed.ps1`; the immediate health fixture now
compares its book with current authored grants. Affected contracts/tasks and
backlog/readiness notes are synchronized; no parent status is closed.

After all owned launchers returned, non-elevated engine/decoder inspection was
empty. Exact strict-descendant/no-reparse checks compacted36 owned roots/sandboxes,
removing511 disposable files /5,614,036 logical bytes.484 archived unique-input
members and295 retained report/identity/log/capture hashes passed preservation
and independent post-cleanup verification; all selected payload directories are
absent. No copied full builds or exports were created/retained. Required mod,
settings, native save, failure and reproduction inputs remain in verified ZIPs;
unique development scripts remain intact. See `timed-effects-dev/cleanup.json`,
`cleanup-plan.json` and `cleanup-verification.json`.

The owned-root sample changed from12,658,579 logical /13,664,128 allocated unique
bytes (806files) to7,666,343 logical /8,030,304 allocated unique bytes (365files),
before later small audit metadata writes. Global retention was not rescanned.
The same-day prior inventory `enemy-spell-ai-dev/storage-before.json` remains a
labelled historical sample:23,353,410,795 logical /19,292,406,408 allocated unique
bytes,175,150files, exceeding the8GiB review trigger. Its eight largest unrelated
roots (about215–263MB each) are identified/protected in this cleanup record.
No unrelated history, real user storage, external/reference/base data, installed
tool, credential or security setting was changed.

Completed **5:09:11 PM EST (UTC−05:00), December 9, 2026**, elapsed **2h 13m 2s**. Changes remain uncommitted for user review.
