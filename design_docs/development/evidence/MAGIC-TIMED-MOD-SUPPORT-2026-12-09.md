# Timed spell effects — mod support review and repairs

User requested the review and repair of any findings. Started **5:10:51 PM EST
(UTC−05:00), December 9, 2026**; initial estimate60–90minutes. Initial worktree
clean at `4ddcbd18daef9ec5789e067f7803465adf5a079e`. Existing native dependencies
unchanged; Godot4.7.2 `ed1daf0bf`. Changes remain uncommitted. This uses the
[review-mod-support skill](../../../.agents/skills/review-mod-support/SKILL.md).

## Findings and repairs

| Finding | Actual consequence / evidence | Repair |
| --- | --- | --- |
| F1 — repeated authored components shared one source key | A valid mod self spell with5-point and11-point copies of the same fortification effect produced+5 and one contribution, rather than+16 and two. A later component extended the first without resolving its own power. | Include the component ordinal in the captured, fingerprinted spell source. Preserve it in current/native state. Incumbent lookup, extension and replacement distinguish siblings; selective removal retains the other component. |
| F2 — timed utility bypassed eligibility/purpose checks | Actual pure enemy probes considered recipient-ineligible, zero-chance, zero-duration and zero-power buffs useful. The immediate branch also treated damage as useful for any purpose other than `heal-self`, including a zero-benefit `buff-self` spell with a harmful price. | Apply recipient/chance checks before family dispatch; check resolved timed duration and possible power/cap benefit. Immediate health usefulness explicitly matches `harm` or `heal-self`. No hidden defenses or random draws are consulted. |
| F3 — refresh utility matched effect ID rather than learned source/policy | After one mod buff was active, actual NPC candidate generation excluded a different useful learned spell using that effect. The same test showed impossible candidates surviving. Independent stacking could also be incorrectly treated as a refresh. | Supply the actual captured NPC intent to whole-spell utility. Match its learned component source for early refresh; independent contributions remain useful below the live cap. |
| F4 — valid DATA captions exceeded the HUD projection domain | A published spell/effect label longer than256 characters invalidated the whole disclosed-effects model, hiding unrelated active entries. | Bound only compact group/component captions to256 characters with an explicit ellipsis. Keep full resolved definitions and source identity unchanged. Actual details scrolling remains available. |
| F5 — separate attribute bounds missed a coupled vital limit | Sixteen independent1,000,000-point Strength/cap components fit the separate attribute/cap domains, but the16th exceeded CHAR's internal fatigue maximum and left a paid cast in permanent same-ticket recovery. | CHAR supplies the pure coupled domain check. MAGIC uses it before source publication, and native prospective/resumable source validation uses the same check. The unsupported component returns `modifier-domain`;15 valid sources remain and no recovery work is retained. |

Before-fix reproductions are retained under
`magic-timed-mod-headless-0a8b0167e9f44c54841ad17d07c84e8d` and
`magic-timed-mod-headless-159d57a14ee04fa9b792ccc6f02778d0` in
`main_project/tests/.runs/`. The latter uses real NPC readiness/aim and candidate
generation; the first fixture's missing explicit aim was corrected separately.
No gameplay assertion was weakened to hide a production failure.

F4's before-fix result is
`magic-timed-mod-headless-6f5050e5bf6b4365b2a9f1567bcc8228`; both full DATA strings
published successfully, while HUD validation failed. F5's before-fix result is
`magic-timed-mod-headless-32af1549a4574ecb930c65b0a65a410d`:15 sources were committed,
the16th failed, and saving/publication remained held. These are focused functional
domain cases, not catalog/stress sweeps. Required formula/provider failures keep
their existing technical recovery semantics; the repair does not guess outputs
for invalid or unavailable custom formula providers.

F1 changes source semantics, so the active-effect native participant now uses
**`magic-timed-native-v2`**. It retains component identity and validates its
integer domain. V1 timed payloads are explicitly rejected; their merged state
cannot generally recover independent authored components. They require the
original compatible build/configuration or a separately supported migration.
The review adds no silent migration, effect deletion or activation replay.
Saves without this optional participant retain the existing owner-link checks;
required live timed state cannot be omitted. DATA schema `magic-timed-v1`, the
four first-party providers and their versions are unchanged.

## Reviewed customization path

The fixture publishes a separate package with an explicit dependency on its
controlled encounter package. It adds independent effect/variant IDs, non-stock
labels, reversed definition order, a new10-second relative timing ID, costs,
native multi-component spells, complete player grants and an eight-spell enemy
assignment/purpose set. A captured loose override changes the alias's warning
policy and wins with `@loose` provenance. The invalid loose reference rejects the
complete candidate. Live profile edits are refused without changing publication.

All casts use ordinary MAGIC admission/payment/delivery, actual CHAR values,
normal TIME expiry and the shared enemy API. The tactical opportunity odds are
explicitly zero for the manual review; actual NPC candidate generation still
uses ordinary perception/geometry and owner queries. The separate ordinary NPC
course exercises autonomous selection. Low-cost mod coefficients keep the test
affordable; they do not bypass payment or redefine the shipped baseline.

Trace inspected: manifest capabilities/dependency order → DATA add/patch/reference
validation and atomic publication → captured loose precedence/content lock →
MAGIC's published point index and timed models → actual casting admission and
component ownership → CHAR modifier source → NPC utility/shared casting →
HUD disclosure and native linking/reconstruction. No new runtime script language,
permission, provider injection, correction table or external dependency is added.
First-party actions remain limited to the declared four families. Existing
elemental presentation/hand adapters remain unchanged. HUD generic fallback is
explicitly supported; no new per-family icon customization surface is claimed.

## Focused verification

Maintained entry:
`main_project/tools/verify_magic_timed_mod_support.ps1 -Mode headless|rendered -Stage basic|invalid|native`.
`native` runs writer and fresh reader against the same isolated package/profile.
`domain` exercises the focused coupled-vital boundary. `magic_timed_mod_cases.gd`
extends the existing real-entry fixture. Reports pin
runtime/content/fixture/native/classic identities and recheck them at process exit.
Neither original data nor the user's actual mods/settings/saves are changed.

| Check | Evidence under `main_project/tests/.runs/` | Result |
| --- | --- | --- |
| Mod authoring/precedence, repeated-source values/recast/removal, source-aware NPC utility, long captions and shared casts | `magic-timed-mod-headless-a1aa276095154639a66f16a775306865/basic-result.json` |66 passed |
| Stock selector, custom labels/components, sorting/Ready, bounded long captions and scrollable HUD details | `magic-timed-mod-rendered-1b251f87eee84a52881c7041beb5f552/basic-result.json` |73 passed; four reviewed captures retained |
| Coupled derived-vital domain and native-resumption guard; safe partial bundle and selected removal | `magic-timed-mod-headless-e71d5324e47d4336b9103fb080746d6d/domain-result.json` |18 passed; no stuck publication/save hold |
| Mod-added repeated and enemy sources, full authored long captions, actual writer/load/fresh reader, recast and sibling removal | `magic-timed-mod-headless-f222f543cf5148e6ae0a3dfc8f2e7fc9/native-result.json` and `native-reader-result.json` |78 +25 passed |
| Invalid captured loose timing reference | `magic-timed-mod-headless-3b30ca5b725e4c469115a2be00807cc2/invalid-result.json` |2 passed |
| Existing immediate healing/damage caller | `magic-health-headless-adc7a3ef179f4a26be9525f9ba5176b6/basic-result.json` |32 passed |
| Ordinary suppressed Paralysis/Free Action/Silence native state on v2 | `magic-timed-headless-dcca74d564034135a26699a455ddd6eb/native-result.json` and `native-reader-result.json` |69 +16 passed |
| Ordinary autonomous enemy timed casting/defeat cleanup | `magic-timed-headless-37f8ca83bd734221bb4e021844c9eea9/npc-result.json` |18 passed |
| Lost application/expiry acknowledgement and exact recovery/release | `magic-timed-headless-d3678dfa295f45718a69261c0b4665d7/retry-result.json` |45 passed |
| Comprehensive feature/project, corpus/platform/stress and exports | Not executed | **Deferred, awaiting explicit user instruction and authorization** |

An intermediate native-reader fixture incorrectly tried to use the fresh-entry
debug pool supplier, which is deliberately absent from native composition.
The corrected reader pays its recast from actual captured magicka and passes.
That original result and its successful writer remain preserved. Captured native
state retains current power/lifetimes/actor pools/practice; no cast, application,
practice or RNG is replayed by loading. Old-format and missing-component checks
reject without mutating live state. Normal SAVE preflight uses the v2 participant;
no claim is made to a v1 migration or classic/DFU save import.

The final pure-query observation is confined to the standalone basic course.
Runtime/content are frozen for the final mod/native/rendered/domain courses.
The immediate/NPC/retry/ordinary-status-native evidence precedes only F4's compact
caption formatter and F5's additional pure fatigue-domain guard. Their existing
code paths, modest values, field formats and original assertions are unchanged:
default captions fit256 characters and default derived fatigue fits the domain.
These directly affected caller results are reused only within that scope; the
new actual boundary/native/rendered courses qualify the added behavior. Exact
source identity differences are retained in the final check record.
Successful final engine/error and resource-lifetime logs are checked separately
from assertion counts. Headless certificate-store noise is the existing explicit
environment exclusion, not an effect failure.

`timed-mod-review-dev/final-verification.json` independently checks262 assertions
at exact current input hashes, plus180 directly affected caller assertions reused
only within the stated scope. Counts include repeated entry/setup checks and are
not a claim of unique cases or a comprehensive checkpoint. The standalone final
course ran without competing engine jobs:100 actual candidate queries for an
eight-spell caster took215,826µs with the full current adapter/classic catalog.
DATA index builds remained1, with no RNG, pool, practice or active-source changes.
This is a focused cost observation, not a frame budget or crowd/stress pass.

The reviewed renders preserve the stock selector's stable captured selection
through sorting and Ready, both component lifetimes, three live HUD markers and
scrollable bounded long captions. Full authored captions remain in DATA. Native
results preserve all current components/labels/values and allow a paid recast to
extend the correct loaded siblings; selected removal and expiry remain scoped.

## Lifetime, limits and remaining gates

Changed owners and maintained coverage:

- [Timed effects](../../../main_project/scripts/magic/timed_effects.gd): component
  source matching, source-aware utility, bounded captions and prospective domains.
- [Shared delivery](../../../main_project/scripts/magic/health_effects.gd) and
  [enemy casting](../../../main_project/scripts/npc/spellcasting.gd): eligibility /
  purpose checks and captured-intent handoff.
- [CHAR](../../../main_project/scripts/char/actor_state.gd) and its
  [modifier helper](../../../main_project/scripts/char/magic_modifiers.gd): shared
  coupled attribute/fatigue domain for live and native source checks.
- [Timed native owner](../../../main_project/scripts/magic/timed_native.gd) and
  [native profile](../../../main_project/scripts/session/native_local_provider.gd):
  v2 component-bearing current state and explicit old-format rejection.
- [Review fixture](../../../main_project/tests/magic_timed_mod_cases.gd), its
  [launcher](../../../main_project/tools/verify_magic_timed_mod_support.ps1) and
  the existing startup fixture dispatcher: real isolated authoring/owner coverage.

Contracts, authoring guide, task/prerequisite notes and backlog/readiness records
are synchronized. No baseline content value or external source was changed.

MAGIC owns each active component/source until expiry, selected removal, recipient
or scope retirement. CHAR owns the applied source projection until replacement /
removal. Assigned intake/expiry/removal results exist only until their actual
consumer releases them; prepared publication state ends on completion/retirement.
The new component field is a current source fact, not a receipt history. Native
capture requires settled effects and stores current state plus the already
supported unfinished casting/delivery state. No completed action tree is added.

Documented scope remains attribute fortification, Paralysis, Silence and Free
Action. Whole-game-ms dispatch, gameplay rate >=1, frozen relative profiles and
locked timing/model compatibility remain the declared limits. Periodic effects,
other families, general timing migration, constants/equipment and universal
Dispel/Cure rules remain separate. This is not a comprehensive modding claim.
Parent IMP-033/034/058, PH/milestone/joint gates and user acceptance stay open.

## Cleanup and completion

After all owned launchers returned, non-elevated engine/decoder inventory was
empty. Exact strict-descendant/no-reparse checks compacted22 owned roots and
sandboxes, removing475 disposable files /4,140,185 logical bytes.457 archived
unique-input members and182 retained report/identity/log/capture hashes passed
independent post-cleanup verification; all selected runtime payload directories
are absent. No full build/export was created or retained. Reproduction inputs,
settings, mod definitions, native saves, original failures and reviewed captures
remain in verified archives or at their original evidence paths. See
`timed-mod-review-dev/cleanup-plan.json`, `cleanup.json` and
`cleanup-verification.json`.

The owned sample changed from7,233,877 logical /8,040,336 allocated unique bytes
(657files) to3,607,310 logical /3,798,568 allocated unique bytes (225files), before
small later audit writes. The prior same-day global inventory and its eight
largest protected consumers remain explicitly historical metadata; no current
global size is claimed and no unrelated roots were removed. Real user storage,
external/classic/reference/base data, installed tools, credentials and security
settings were unchanged. Git changes remain uncommitted for the user's review.

Completed **6:12:13 PM EST (UTC−05:00), December 9, 2026**, elapsed **1h 1m 22s**. All five confirmed findings are repaired within the reviewed scope. Changes remain uncommitted; parent/acceptance and comprehensive/export gates remain open.
