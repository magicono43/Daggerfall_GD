# Shield and elemental resistance — implementation and mod review

User request: real Shield and elemental resistance through casting/shared enemy
hooks, followed by a mod support review and repairs. Session began
**2026-12-10 00:10:43 EST**. Initial HEAD
`314efe72ad3b67b34fd98adcb4f371bac6a88513`; initial worktree clean.
Scope is defined by the [defense contract](../MAGIC_DEFENSE_EFFECTS_CONTRACT.md),
MAGIC-022 and RULE-017. No parent/milestone acceptance is claimed.

Completed implementation, focused checks, mod review/repairs and cleanup at
**2026-12-10 01:07:28 EST** (56 minutes 45 seconds elapsed).
Changes remain uncommitted for the user's review.

Primary changed files: MAGIC's `shield_absorption.gd`, `timed_effects.gd`,
`timed_native.gd`, `health_effects.gd` and `definitions.gd`; CHAR's `actor_state.gd`,
`lethal_events.gd` and `vital_records.gd`; DATA's casting/timed/NPC-purpose adapters;
the new `content/magic/defense_*.json` and `content/npc/defense_spellcasting.json`;
Shaman/PH loadouts and spellbook copy; the maintained defense fixture/launcher and
startup fixture dispatch; the affected contracts/task/cleanup evidence. The stock
spellbook fixture's expected starter count is updated to nine.

## Implementation

- New versioned Shield and five elemental-resistance models, effect definitions,
  authored spells/costs and enemy-purpose records use normal DATA publication.
  Ordinary PH adds Shield/Resist Fire. The Orc Shaman's replaceable explicit
  loadout adds both; all five elements are available for authored spells.
- Shared CHAR health intake settles finite MAGIC Shield capacity before health
  and lethal prevention. Original physical, magic and fall callers remain intact;
  periodic damage reaches that same boundary. Exact retries cannot spend twice.
- Compatible recast refills by the incoming accepted magnitude, capped at the
  original capacity, and extends duration. Explicit coverage/refill/depletion,
  ordering, alternative stacking and timing remain data-owned.
- Initial matching resistance contributions add/clamp to100, make one granted
  cancellation draw, then use ordinary retained saves on failure. Chance is
  resistance power, with no startup chance draw. Periodic defense remains retained.
- Existing casting hands/impact/audio consumers present the real casts. HUD
  details disclose capacity/chance and lifetime. Native current timed v3 includes
  spent Shield capacity and restores without refill or completed-action replay.

## Mod support review

Reviewed custom IDs/variants, supported policies, package/loose precedence,
candidate rejection, current owner queries, enemy utility, source limits,
chronological expiry, native compatibility and processing-state release.

| Finding from code inspection | Correction and maintained coverage |
| --- | --- |
| Timed/shared health model queries returned mutable cached policy. A consumer could alter validated nested coverage. | Detached projections in both owners; custom nested-array mutation cannot change subsequent queries or behavior. |
| A retained depleted Shield with `refill:none` could appear useful near expiry and keep extending an empty pool. | Source-aware AI rejects that compatible non-refilling candidate; an actual retained mod pool is advanced to its warning boundary. |
| Independent/new defense sources could remain useful at the128-source limit. | AI distinguishes compatible merge/replacement from a new source; actual paid casts fill128 sources before the usefulness check. |
| Broad in-progress CHAR authorization would also be live inside foreign callbacks. | Preparation/commit/cancel have narrow synchronous phases, closed during foreign calls; prevention callback probes cannot redirect, spend or cancel the original Shield plan. |
| Native resistance validation accepted zero-strength sources that live admission never creates. | Positive1–100 accepted resistance strength required; Shield's explicit retained-zero capacity remains valid. |

No arbitrary new script mechanism or classic alias is introduced. Values/costs
are authored native training choices; DFU's MIT Alteration Shield and Elemental
Resistance source informed the approved behavior. Original/reference/classic data
remain read-only. Full original balance parity is not claimed.

## Focused verification

Maintained launcher: `main_project/tools/verify_magic_defenses.ps1`.
Actual Godot4.7.2 `ed1daf0bf001b61586d9930840f2f1394092c079` processes use isolated
APPDATA/LOCALAPPDATA and disposable mod roots, fixed seed, actual ordinary PH
adapters/geometry and paid casting. Controlled bound COMBAT/MOVE consumers isolate
typed damage admission; the prevention source is controlled. This does not claim
a physical fall traversal or full combat/poison/item-prevention qualification.

All eight selected reports below passed, totaling647 assertions across the named
headless/rendered courses. Production, fixture, engine and classic-source hashes
are checked independently by
`main_project/tests/.runs/magic-defenses-dev/verify.py`; no scoped stale-source
exception is needed for these selected reports. This is focused defense evidence,
not comprehensive project qualification.

All run roots are beneath `main_project/tests/.runs/`. Commands use
`tools/verify_magic_defenses.ps1 -Mode <mode> -Stage <stage>` from `main_project/`.
Native automatically launches its separate fresh-process reader.

| Mode/stage | Assertions | Exact run-root suffix |
| --- | ---: | --- |
| Headless basic |99| `magic-defense-headless-bbb42c0d78ce4c98bb9f2cf9c75bddd3` |
| Rendered basic |122| `magic-defense-rendered-551aec4500d24f14a59b9f5c1e88bc4f` |
| Headless resistance |98| `magic-defense-headless-779a946923cc469385b472c90f70a9dc` |
| Headless NPC |18| `magic-defense-headless-6ba62a4819184d8a89a75315932fc0ee` |
| Headless mod review |251| `magic-defense-headless-ef98af27f4c14536bdd4361823158b94` |
| Headless invalid candidate |3| `magic-defense-headless-3a007aa6a1a046c38ad928152d3cee9e` |
| Headless native writer/restore |38| `magic-defense-headless-cf9ddb250b374f3daa81a9fbbeb9b030` |
| Headless native fresh reader |18| Same native root, `native-reader-result.json` |

The basic courses cover fully/partially absorbed physical, magical, fall and
periodic damage; zero damage; explicit spending bypass; capped compatible refill;
expiry; exact committed redelivery; lost magic-intake acknowledgement; unavailable
lethal prevention; changed-intent rejection; hostile callback probes; settled
prevention; immediate processing-plan release; and valid HUD disclosure.

Resistance covers additive/clamped sources, distinct matching elements, actual
assigned NPC projectiles for all five elements, one cancellation draw per effect,
failed cancellation followed by one save/two magnitude draws, and exact intake
retry without repeated health loss or RNG. The NPC course exercises autonomous
normal selection/payment and suppresses premature refresh of both active defenses.

The mod course publishes custom aliases, names, coverage/refill/depletion and
strongest/independent behavior through real package/loose resolution. It verifies
native current custom sources, suppressed-source resumption, detached model reads
and actual128-source admission before the AI-cap check. One thousand model plus
elemental point reads with128 live contributions took434,758 microseconds in the
complete current adapter/classic composition, with no catalog rebuild, RNG draw
or source mutation. That measurement ran without a competing engine job; it is
an observed focused cost, not an invented performance budget.

Native courses use actual snapshots and reconstruction. Starting/remaining
capacity, timing, resistance strength, pools and practice restore exactly, with
no synthetic cast, completed-effect replay or refill. Real spell damage consumes
the restored Shield. An inflated native pool rejects validation.

Reviewed captures in the rendered root: `starter-shield-casting-hands.png`,
`starter-resist-fire-casting-hands.png`, `defense-active-pools.png`. Hands are
complete; HUD details show25/25 absorption and30% cancellation with duration.
Captures precede intentional fault injection so short-lived recovery notices do
not obscure them. No new standalone art/audio assets were needed; both defenses
use the existing Magic-element casting and self-impact presentation.

Earlier runs and failures are preserved as compact iteration evidence. Fixture
repairs included completing the controlled prevention release method, affordable
maximum-strength test costs, keeping assigned NPC knowledge coherent with AI,
refreshing aim from current geometry, accounting for ordinary magnitude RNG,
portable JSON integer normalization and using production services after native
reconstruction. The rendered fixture restores focus before attempting input.
These corrections did not weaken owner checks or bypass payment/delivery.

No selected run reported a script error or exit-time resource leak. Headless
processes report the existing Windows root-certificate-store diagnostic, explicitly
recognized by the launcher; no network request is part of these checks.

## Artifact cleanup

All owned launchers returned and ordinary non-elevated engine/decoder inventory
was empty. The written, exact-path/no-reparse cleanup plan admitted21 owned roots.
Compaction removed491 disposable files /4,058,185 logical bytes, preserving473
verified archived input members and189 retained evidence hashes. Independent
archive/evidence/absence and exact final-source checks passed for all eight
selected reports. Post-compaction:231 files /4,777,429 logical bytes /5,064,424
allocated unique bytes, excluding the small separate audit directory. No full
build/export was created or retained.

Original failures, reports/logs, source/fixture identities, mod/settings/native
inputs and reviewed captures remain. Other run roots, real player storage,
project/reference/base/external data and installed tools were excluded. See
`main_project/tests/.runs/magic-defenses-dev/{cleanup-plan,cleanup,verification}.json`.
The independent verifier uses the bundled Python3.12 executable; the machine's
bare `python` command is only an unavailable WindowsApps alias.

## Deferred checks and readiness limits

- Comprehensive feature/project regression, broad stress/platform/corpus sweeps
  and Windows debug/release exports: **deferred, awaiting explicit user instruction
  and authorization**. This request authorizes focused implementation/review checks.
- Full IMP-033/058, parent/milestone and user acceptance remain open. Reflection,
  Spell Resistance, granted absorption, constant/equipment sources and unsupported
  poison/source families are outside this assignment.
- Native admission of unfinished Shield/lethal prevention and changed-content
  migration remain unsupported. Settle genuine work before capture; no request
  journal or receipt migration is added.
