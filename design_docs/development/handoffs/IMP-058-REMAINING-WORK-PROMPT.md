# IMP-058 · Remaining effect defense, lifetime and restoration

Implement the remaining [IMP-058](../tasks/IMP-058.md) work as **one M3
assignment** in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot
4.7.2. Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable definitions, maintained targeted
checks, owner contracts, evidence and a closing mod support review with
repairs. Script paths below start at `main_project/scripts/`.

**Playable result.** A created character can equip a real enchanted item,
cast a ward, receive a mixed spell from an enemy and see which protection
remains. A suppressed source can outlast the stronger one. After a native
load, waiting, travel and removing the item produce the same next tick,
surviving protection and resource changes as uninterrupted play. Demonstrate
this with normal controls and real consumers. Use short separate cases for
outcomes that cannot coexist.

## Baseline and scope

Prepared at `0ecff3dd`. Recheck the working tree, recent commits, definitions
and callers. The user accepted [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md)
and [IMP-033](../evidence/IMP-033-DELIVERY-2026-12-28.md#user-acceptance).
Both [New Game starts](../evidence/IMP-036-2-OPENING-2026-12-27.md#user-acceptance)
and [native recovery](../evidence/IMP-038-3-RECOVERY-2026-12-27.md#user-acceptance)
are live. Use the [three approved increments](../tasks/IMP-058.md#approved-effect-engine-increments)
as one checklist. Read the [five specs](../tasks/IMP-058.md#approved-specifications-and-expected-functionality),
their decision sections, [GAD-02/04/05/09/11](../tasks/IMP-058.md#prerequisites-and-proposed-integration)
and [GAD-06](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-06--random-streams-and-retained-outcomes).
Map [acceptance](../tasks/IMP-058.md#acceptance) to code and evidence before
editing. Close remaining gaps across the full checklist.

- Reuse the [health receiver](../MAGIC_IMMEDIATE_HEALTH_CONTRACT.md#ordered-admission-and-authoritative-mutation),
  [countermagic](../MAGIC_COUNTERMAGIC_CONTRACT.md#interception),
  [Shield and elemental defenses](../MAGIC_DEFENSE_EFFECTS_CONTRACT.md),
  [timed](../MAGIC_TIMED_EFFECTS_CONTRACT.md) and
  [periodic](../MAGIC_PERIODIC_EFFECTS_CONTRACT.md) owners. Direct returns,
  Spell Resistance, ordered events, equipment powers, cold restoration
  and coverage warnings already have focused delivery. Earlier absence
  statements carry their original dates.
- Preserve [IMP-033 delivery](../MAGIC_CASTING_PIPELINE_CONTRACT.md#spell-specific-delivery--2026-12-28).
  Spatial contacts, per-event candidates and lingering fields belong to
  casting and COMBAT. A new field sample can admit effects again. A tick
  of an admitted effect on an actor follows its own schedule. Street and
  placed people currently provide physical contacts only. Keep unsupported
  recipients out of effect admission.
- Use delivered families and real item providers now. [IMP-034](../tasks/IMP-034.md)
  retains remaining family behavior and [IMP-047](../tasks/IMP-047.md)
  retains crafting and additional enchantment integrations. Record exact
  missing joint providers. Keep transformations, unimplemented origins,
  civilian combat, paid services and new quest mechanics outside this work.

## Admission and defenses

Apply [MAGIC-006](../../design/GAMEPLAY_DECISIONS.md#magic-006-interview-decisions)
and [MAGIC-007](../../design/GAMEPLAY_DECISIONS.md#magic-007-interview-decisions).

1. Trace `magic/health_effects.gd::_prepare`, `delivery_commit`, `_run`
   and `_entry` from player, NPC, item, potion, trap and field callers.
   Preserve pure preparation, complete definition validation and captured
   offense. For each recipient process repeated entries in authored order.
   Recheck current applicability, life and hard immunity, then absorption,
   reflection, Spell Resistance, applicable on-cast chance, RULE-017 save
   and accepted startup or combination. Earlier committed effects can
   change later eligibility. A failed entry cannot extend an incumbent,
   start a payload or cancel unrelated valid entries.
2. Keep chance, save, immunity and each interception permission independent.
   Validate explicit source exceptions. Free casting implies none. Ordinary
   caster-only mode skips Spell Resistance and effect saves. Self in a
   ranged blast keeps its original mode. For genuine chance checks use
   `clamp(B + I × floor(L / D), 0, 100)`, positive D and one RULE-001
   draw in 1–100 even at the endpoints. Chance failure consumes no save.
   Reuse the retained save across relevant fields, applying the declared
   binary rule or safe truncation. Distinguish chance as defensive strength
   from an on-cast gate. Keep elemental cancellation and finite Shield
   intake at their own stages.
3. Finish `data/counter_rules.gd`, `data/timed_effect_rules.gd`,
   `magic/countermagic.gd::intercept` and `chance`. The existing order
   and permissions cover only part of the promised customization.
   Support validated defense and source order, school, effect, source
   and self eligibility, scaling, valuation, capacity and refund policies.
   Preserve older supported defaults. Baseline Destruction absorption
   tries the best eligible timed ward, applicable career, then active
   persistent capability, stopping at first success. Filter before ranking.
   `magic/equipment_powers.gd::prepare` currently represents the persistent
   item as a 100% ward. Distinguish it so it cannot displace a rolled ward
   or spend a spurious draw. Use actual defender level for ward absorption,
   captured defensive power for reflection and Spell Resistance, and the
   defender's committed site and TIME for [career light/dark](../evidence/PH-22-CAREER-TRAITS-2026-12-21.md#ownership-timing-and-replacement).
4. Value one effect at the recipient's current normal RULE-018 cost
   including target multiplier and configured minimum. By default require
   room for the full value before rolling. Apply CHAR recovery before
   the next entry. All self-refunds across targets, penetrations, fields
   and returns share the original actual-debit balance. A free cast has
   zero self budget. Other recipients use their own capacity. Insufficient
   room or budget passes to later defenses. Support explicit partial,
   full-pool, valuation and cap overrides with bounded arithmetic.
5. Reflect only the intercepted component to its previous sender. Preserve
   original power, attribution, mode and separate reflector identity.
   One bounce by default, independently per original recipient, component
   and event. Preserve the validated 0–16 limit. At the limit continue
   admission. A gone or dead destination dissipates the return. Missing
   required providers trigger recovery. Keep direct returns immediate.
   Implement the opt-in **physical return** through checked flight,
   obstruction, expiry, streaming and same-location SAVE. Specify targeting,
   collision and loss rules. No extra explosion, recast, release practice,
   item wear, payment, Recast update or QUEST cast notification.
6. Audit cast-keyed pending work against `magic/local_delivery.gd::_commit`,
   sibling returns and later samples. One cast can need several independent
   chains and one refund balance. Retain only unresolved work and assigned
   decisions through acknowledgement. Inject failure after a refund and
   return launch. Resume exactly without choosing a new target, repeating
   damage, drawing again, emitting duplicate feedback or blocking siblings.

## Lifetime, overlapping sources and real elapsed time

Use [MAGIC-008](../../design/GAMEPLAY_DECISIONS.md#magic-008-interview-decisions),
[MAGIC-009](../../design/GAMEPLAY_DECISIONS.md#magic-009-interview-decisions)
and [TIME scheduling](../../../main_project/scripts/time/SCHEDULER.md#chronology-budgets-and-recovery).

- Follow `magic/timed_effects.gd::admit`, `incumbent`, `effective_ids`,
  `_publish_change`, `remove_contributions` and
  `char/magic_modifiers.gd`. Keep matching identity, bundle identity,
  component ordinal and effective grouping distinct. Define validated
  family keys, compatible clocks, ownership and comparison. Audit the
  language exception, repeated components, personalized copies, potions
  and mixed durations. Preserve independent instances. Extension adds
  accepted lifetime and refresh takes the maximum. Both keep incumbent
  power and phase without a fresh initial payload. Admit replacement
  before switching, with explicit initial and phase semantics.
- Preserve constituent provenance for selective cancellation, Cure,
  Dispel, expiry and source loss. Define how each supported merge consumes
  time and what remains after one contributor ends. Keep unrelated sources
  separate. Strongest-only uses family comparisons. Ties keep the effective
  incumbent, then stable application order. Suppressed sources age and
  advance phase without payload or debt. On resumption wait for a genuine
  due tick. Respect contextual counter eligibility and independent Shield
  capacity. Reconcile survivors atomically before CHAR limits, without a
  transient clamp, free refill, reward or grant.
- Use [actual item powers](../evidence/PH-REGULAR-MAGIC-2026-12-20.md#ownership-and-deliberate-baselines)
  through `item/enchantments.gd` and `magic/equipment_powers.gd`.
  Exercise overlapping equipped and cast sources, displacement, break,
  unequip and re-equip. Preserve held power, wear and reroll phases under
  the existing rules. Removing one item affects only its dependent work.
  A released independent payload can outlive its source.
- Trace `magic/timed_calendar.gd::next_due`,
  `magic/timed_effects.gd::_calendar_apply_timed` and `_advance_actor`,
  `magic/periodic_payload.gd`,
  `time/due_work.gd`, `time/rest_activity.gd` and `time/fast_travel.gd`.
  Default N rounds means immediate application, up to N−1 later payloads
  at shared game-minute boundaries and cleanup at boundary N. Test just
  before a boundary. Keep instant, continuous and periodic behavior
  distinct. Preserve retained defenses. Any supported recurring chance
  requires explicit cadence, scope and a fresh identity per genuine check.
- Validate independent duration, interval, alignment and clock settings.
  Preserve eligible-gameplay seconds independent of calendar speed, phase
  fractions and the declared advance or freeze rule. Simulated conversion
  uses the operation's fixed normal game-seconds-per-gameplay-second rate.
  Pause, loading, focus suspension and offline time add nothing. Keep
  explicit rest and travel advancement separate from ordinary suspension.
- Preserve indexed deadlines and deterministic ties across effects,
  conditions, objects, outdoor expiry, career, QUEST and FACT. No duplicate
  poison/disease progression or retroactive ticks. Respect expiry before
  payload and same-instant rechecks. Compare a budgeted jump with sequential
  advancement, including a source created mid-interval. No fixed catch-up
  cap. Stop at actual death or applicable interruption and report elapsed
  and remaining time. Yield or recover with CORE gates and exact unfinished
  work intact. Never expose a future calendar before settlement.

## Native continuation and the player HUD

Apply [MAGIC-010](../../design/GAMEPLAY_DECISIONS.md#magic-010-interview-decisions)
and [state lifetime](../STATE_LIFETIME_POLICY.md). Trace
`magic/timed_native.gd::save_validate`, `save_validate_links`,
`save_reconstruct`, `magic/equipment_powers.gd::native_links`,
`magic/native_persistence.gd`, `save/reconstruction.gd` and
`session/session_lifecycle.gd::complete_readiness`.

Preserve current power, retained percentages, source and component
identity, remaining pools, suppression, tie order, expiry and next phase.
Save outstanding independent flights, fields, supported returns and shared
budget coherently. Explain blocked busy saves. Keep active attribution
when an original caster disappears. Distinguish unresolved links from
missing required sources. Validate the exact active equipment unit,
owner, power and slot before releasing gameplay. Rebuild modifiers,
vitals, indexes and HUD once. No startup roll, equip wear, restored pool
top-up, tick, practice, quest event or repeated message. Release consumed
receipts, retired references and caches. No cumulative histories.

**Changing timing rules.** Current `base/active-effects` v5 checks the
exact model, signature and gameplay rate. Follow
[MAGIC-008-D06–08](../../design/systems/MAGIC/MAGIC-008.md#configuration-native-migration-and-old-profile-continuation)
and [the current SAVE policy](../../../AGENTS.md#state-lifetime--user-policy-2026-12-02).
Implement disclosed continuation for existing effects with a supported
saved timing profile while new applications use the current profile.
Resolve both before the run locks. Validate identity, version, semantics,
provider, context and allowed combinations. Never trust executable behavior
from a save, merge unlike units or silently reset a timer. If the saved
profile cannot run safely, offer restoration of the required configuration.
Preserve the outgoing session and original save through failed preflight.

Keep explicit timer conversion gated on separate user authorization.
Document the proposed mapping of remaining duration, fractional phase and
next due event for compatible timing changes, and label conversion open.
No historical save migration, general compatibility layer or replay.

For player-facing changes follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Trace pinned [EntityEffectManager](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/EntityEffectManager.cs)
from `AssignBundle` through interception, `DoMagicRound` and
`RestoreInstancedBundleSaveData`. Preserve the approved individual returns
and full time accounting despite DFU's bundle redirect and
[broker catch-up cap](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/EntityEffectBroker.cs).
Check [HUDActiveSpells](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterface/HUDActiveSpells.cs)
`ShowIcon`, `UpdateIcons`, `AlignIcons`, `Update`, tooltips and actual
localized defense notices. Use the [existing compact dock comparison](../evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md#book-feedback-and-provenance).

- `magic/timed_effects.gd::disclosed_effects` groups by a component-specific
  key today. Group related visible effects by authorized spell/source
  without combining different copies or exposing hidden actors, infections
  or unidentified properties. Maintain inspectable per-contribution
  suppression, truthful mixed lifetimes, charges, dependency and units.
  Keep internal sources hidden. Preserve personalized art, generic fallback,
  overflow and full details regardless of compact capacity.
- Follow `warning_losses` through `char/vitals_view.gd`,
  `ui/gameplay_hud.gd`, `ui/minimal_hud_canvas.gd::draw_effects` and
  `session/session_shell.gd`. Warn for actual loss of effective coverage,
  including simultaneous expirations. Keep steady warnings by default,
  support validated optional blinking and thresholds, pause legibility
  and localized labels. H opens details and Escape returns. Hiding,
  blinking, inspecting or rebuilding UI cannot drive gameplay.

## Prove the integration with focused checks

Before editing compare indexed deadline and revision updates with scanning
all sources each frame, and bounded return scheduling with nested receiver
calls. Use [matched comparisons](../TARGETED_VERIFICATION.md#compare-costs)
and [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
For affected paths take serial headless before/after measurements with
the same full adapters, fresh isolated caches, 32 zero seed bytes, DATA
opening clock, fixed actions and standard capture. Use interception and
timing below. Separate idle, one mixed hit, simultaneous due work, HUD
refresh, cold load and retirement. Record actual draws and outcomes with
time, peak gaps, scans, allocations and outstanding work. Compare a small
versus larger representative live set separately. Preserve
[MOVE batching](../evidence/PH-CONCEALMENT-PERFORMANCE-2026-12-11.md#repair-and-ownership)
and [HUD refresh costs](../evidence/PH-HUD-UPDATES-2026-12-12.md#ordinary-hud-checks).
Fix avoidable regressions. For shipped DATA changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile deltas from [75 domains, 97 resources and 41,149 records](../evidence/IMP-033-DELIVERY-2026-12-28.md#review-findings-and-reproduction)
and repeat after corrections.

Choose the smallest relevant DEV-014 cases from the root in PowerShell 7.
These are starting points. Extend the maintained harnesses to cover the
new paths. Smoke-test setup and owner-level failures first, batch fixes,
then rerun affected real routes.

```powershell
& ./main_project/tools/verify_magic_counter.ps1 -Mode headless -Stage interception
& ./main_project/tools/verify_magic_periodic.ps1 -Mode headless -Stage timing
& ./main_project/tools/verify_magic_health.ps1 -Mode headless -Stage fields
& ./main_project/tools/verify_magic_timed.ps1 -Mode headless -Stage native
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-powers
& ./main_project/tools/verify_magic_utility.ps1 -Mode rendered -Stage seven-book
```

- Extend [counter cases](../../../main_project/tests/magic_counter_cases.gd)
  with pinned draws for mixed success, resistance, chance failure,
  full versus insufficient capacity, ward plus career plus equipment,
  two original recipients and a capped return chain. Check reflected
  and unreflected siblings, source departure, missing provider, retry
  and exact release. Preserve [eligibility before strongest selection](../evidence/MAGIC-COUNTERMAGIC-2026-12-10.md#final-source-composition-review-follow-up).
- Use [periodic cases](../../../main_project/tests/magic_periodic_cases.gd)
  for competing deadlines, suppression, retry, pause and an interrupted
  activity. Reuse [established long-interval evidence](../evidence/MAGIC-PERIODIC-2026-12-09.md#focused-implementation-checks)
  when unchanged. Compare current active states, exact endpoints, RNG,
  consumed item units, current pools and eligible notifications.
- **No full PH walkthrough.** Start beside the actor or with the equipment
  via disposable owner setup. For created play use Settings / Setup →
  clear Start In Dungeon → New Game → Overview → OK, answer the opening
  and use Inventory, F and H. Reuse the [outside writer and Burgley route](../evidence/IMP-033-DELIVERY-2026-12-28.md#what-the-playable-route-proves)
  for [real Fast Travel](../../../main_project/scripts/time/README.md#fast-travel-in-m3)
  where needed. Use `profile_launch.ps1` in headless mode with
  `-Stage created-outside` and pass the absolute writer root to
  `-Stage created-travel -TitleSeed $outside`. Extend the existing
  [created route](../../../main_project/tests/created_entry_cases.gd)
  at the departure and arrival boundaries. Label grants, poses and
  forced rolls. A recording receiver
  cannot prove production consequences.
- `native` launches a separate reader. `fields` includes a changed-content
  process and repaired reader. Extend cold checks for an active and
  suppressed pair with equipment, remaining phase, a spent defense and
  a live return. Test changed timing, wrong unit, lost optional art,
  incompatible provider and repaired retry on the preserved generation.
  Compare next results with uninterrupted play. Prove safe refusal leaves
  an outgoing session intact and post-replacement failures use CORE recovery.
- Run independent rendered checks. Extend the [active HUD case](../../../main_project/tests/magic_seven_cases.gd)
  and reuse the [warning and feedback evidence](../evidence/PH-SPELL-EFFECTS-DFU-FOLLOWUP-2026-12-17.md#player-visible-changes)
  for unchanged controls. Compare settled stock icons, overflow,
  details, expiry and defense messages at comparable scale with pinned
  references and measurements. Check localization, clipping, focus,
  remapped input, controller, dismissal, cue timing and load separately.
  Fix discrepancies. Record deliberate differences and unverified details.
  Give a short human route including how to obtain the test sources.

## Finish with a mod support review

After integration apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Update [magic authoring](../../../main_project/content/magic/README.md).
Use isolated installed folder, dependent ZIP and loose inputs through
real discovery, deterministic publication, content lock, play and restore.

- Demonstrate altered defense order, independent permission, valuation or
  capacity, physical return, alternate clock, overlapping source policy
  and warning presentation. Follow winners through actual draws, resource
  changes, expiry, visible results and reload. Keep defaults replaceable.
- Reject malformed ordering, unbounded returns, unsafe numbers, ambiguous
  combinations, invalid provider references and unsupported timing. Check
  attribution when a later package patches a different field, prior
  publication and save preservation, repair and clean retry. Fix in-scope
  findings and repeat affected checks.

Update IMP-058, related MAGIC, DATA, ITEM, TIME, SAVE, UI and mod contracts,
readiness and indexes. Run `& ./tools/validate_documentation_indexes.ps1`
and inspect the diff. Report files, findings, commands, source identities,
costs and exact output roots. Map criteria to direct, controlled,
[reused](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10) and open
evidence with freshness limits. Track the selected
`main_project/tests/.runs/<harness>-<mode>-<id>` and
`main_project/tests/.checks/ph-crossing-<mode>-<id>` roots from creation.
Restrict [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) to
understood inactive current-task outputs. Preserve unique evidence.

Leave changes uncommitted for user review. No automatic IMP-058, IMP-034
or M3 acceptance. PH-25, comprehensive qualification, broad regression,
integration, corpus, stress, performance and platform sweeps and Windows
debug/release export builds and qualification are **deferred, awaiting
explicit user instruction and authorization**.
