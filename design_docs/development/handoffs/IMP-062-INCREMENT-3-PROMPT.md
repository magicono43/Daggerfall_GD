# IMP-062 Increment 3 · Regional projection

Implement **only [IMP-062 Increment 3](../tasks/IMP-062.md#approved-political-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable content, maintained targeted
coverage, owner and author documentation, evidence and a closing mod
support review with in-scope repairs.

## Playable outcome

Regional conditions evolve in ordinary created games, including away
from the player. After a scheduled plague begins, ask **Any news?** in
an affected settlement. Eligible local speech and a regional notice
describe the same event. The inn stays open under ordinary rules.
Install a declarative quarantine for one service and phase. That service
now refuses an otherwise valid request, while Talk, unrelated providers
and other regions keep working. When the restriction ends, fresh access
works again subject to normal checks.

Save while conditions coexist, load in a new process and continue to
the next change. WORLD, service access, authored QUEST conditions and
the economic handoff must agree on the committed region and time.
No debug menu, guaranteed stock outbreak, automatic quest, disease
application or legal consequence.

## Baseline and authority

Recheck HEAD, local work and [task prerequisites and GAD-02/05/06](../tasks/IMP-062.md#prerequisites-and-proposed-integration).
[IMP-014](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md),
[IMP-032](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
and [IMP-030](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance)
are accepted within their recorded limits. Build on
[Increment 1](../evidence/IMP-062-1-RELATIONSHIPS-2026-12-26.md#user-acceptance)
and [Increment 2 through `36366e4a`](../evidence/IMP-062-2-POLITICS-2026-12-26.md#user-acceptance).
Script paths below start at `main_project/scripts/`.

Read [FACT-008](../../design/systems/FACT/FACT-008.md) in full with
[D01, D02 and A01](../../design/GAMEPLAY_DECISIONS.md#fact-008-interview-decisions),
[FACT-007](../../design/systems/FACT/FACT-007.md),
[RULE-022](../../design/systems/RULE/RULE-022.md) and
[approved GAD-01/03/04/10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions).
Map each FACT-008 criterion to live evidence, controlled market evidence
and remaining joint checks. [IMP-037](../tasks/IMP-037.md#approved-trade-increments)
depends on this contribution and owns actual regional pricing and trade.

## Publish stable inputs

Follow [DATA-009](../../design/systems/DATA/DATA-009.md), the
[political input contract](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#political-inputs),
`data/faction_quest_inputs.gd::validate_places`, `fact/catalog.gd::region`
and `fact/political_policy.gd::build`. Resolve required joins against
final winners before publishing. Bind immutable policy, ordered region
keys, actors, allowed subjects and alternatives to the content ticket.
Return narrow detached reads with scope, revision, effective instant and
explicit unavailable or invalid outcomes.

- Reconcile the 62 classic region entries with the 44 positive-region
  type-7 province records. Raw regions are one-based. Raw 16 is the
  [unused river](../../../main_project/content/faction_quest/PROVENANCE.md#province-borders).
  Declare coverage and exclusions explicitly. Distinguish a location
  without a political region from missing required data. Never substitute
  Random Ruler, array position or the player's current town.
- Check Daggerfall 201 → region 17, Glenpoint 202 → 18, Wayrest 207 → 23,
  Merchants 510, Thieves Guild 42 and Dark Brotherhood 108. Resolve temple
  36 for region 17 and 84 for 18 from DFU `MapsFile.RegionTemples`.
  Building title and temple sign mappings serve a different purpose.
  Daggerfall has two type-8 covens, 423 and 428. Make the selected
  mapping deterministic, replaceable and independent of dictionary order.
- Multiple political actors can share a region. The accepted North Harbor
  override adds another type-7 actor in region 23. Keep its wars and news
  while identifying the explicit provincial power source for that market.
  Keep geography separate from `actors[id].region`, which can be blank
  when public news is disabled. Reject unresolved or ambiguous required
  mappings with the responsible field, target and contributor.

## Settle conditions and political feedback

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
on the pinned, read-only DFU 1.1.1 sources. Trace `PlayerEntity.Update`,
`RegionPowerAndConditionsUpdate` (especially lines 1938–2104), the flag
helpers, `PersistentFactionData.FindFactionByTypeAndRegion`, `ChangePower`,
and `FormulaHelper.RandomizeInitialRegionalPrices` and `UpdateRegionalPrices`.
Check actual branches, integer divisions, draw order and resource IDs.
Document source, licensing, corrections and intentional differences.

1. Extend [political settlement](../../../main_project/scripts/fact/STANDING.md#political-settlement)
   through `fact/standing.gd::plan`, `apply_due`, `fact/politics.gd::apply`
   and `fact/political_update.gd::diplomacy`. Process all participating
   regions including unloaded ones. Use current seven-day power and
   38-day diplomacy schedules. Run condition transitions with diplomacy
   after war updates by default. Preserve weekly drift once on ties.
   Keep valid cadence overrides and explicit dependency checks.
2. FACT owns famine and plague (inactive → beginning → ongoing → ending
   → inactive), crime waves, temple persecution with exact subject and
   witch burnings (active/inactive). Permit coexistence. Record source,
   region, phase and any required subject. Project all current wars by
   existing reciprocal identity, including concurrent wars and manual
   declaration or peace. Ending one war cannot hide another. Never emit
   a second declaration or victory for regional display.
3. Derive replaceable defaults for eligibility, transitions, power effects,
   public changes and feedback from the trace. Pin numerical examples for
   each family, including which phases cost power and when subjects clear.
   DFU resets condition counters inside the faction loop, so its merchant
   thresholds of three cannot fire there. Count distinct qualifying regions
   across a coherent pass, document the correction under PROJECT-DATA-D01
   and test below and at the threshold. With other inputs neutral, two
   High regions give no merchant bonus, three give +1 once. Check Low
   and famine (−1 each), war (+1) and the separate per-region crime wave
   effects on both guilds. Specify rounding, shared subjects, clamp order
   and actual power deltas. Keep balance replaceable under FACT-008.
4. Use the [checked political RNG branch](../RANDOMNESS_CONTRACT.md#imp-062-political-updates)
   and RULE-001/003. Pin deterministic order and draw counts, including
   guaranteed checks. Keep unrelated streams independent. Validate before
   committing staged state, random assignments and required NPC/QUEST
   deliveries. No draws or mutations from projection, rendering, notice
   reads or restore. Consumers must see a whole committed revision.

## Connect TIME and the economic handoff

Follow [TIME-004](../../design/systems/TIME/TIME-004.md) and the
[production dispatch order](../../../main_project/scripts/time/SCHEDULER.md#chronology-budgets-and-recovery).
Trace `time/calendar_clock.gd::ordinary`, `activity`,
`magic/timed_calendar.gd::next_due`, `time/due_work.gd::_process_pass`
and `time/fast_travel.gd::_advance`. Keep one qualified dispatcher,
constant-cost idle deadline checks and the ordinary shortcut. Process
`start < due <= actual end` using checked native milliseconds. Preserve
QUEST, normalization, notice expiry, power and diplomacy ordering, the
sentence exception for normalization alone, interruption and TIME holds.
Reject cycles and undefined interacting precedence.

Implement the production exchange between FACT, TIME and ECON now.
Keep daily price generation, multipliers, price RNG, quotes and settlement
with IMP-037. The repository currently has provider access and travel
fares. Use a controlled ECON participant **only** for the missing daily
market in targeted tests. In ordinary play keep regional simulation and
services live without that participant. Explicitly distinguish a market
that is not installed from a failed required step. Never synthesize Normal
bands, tick a dummy market or block ordinary play on a future provider.

- With a market bound, process days chronologically, each in stable
  region order. Politics reads the **previous completed publication**.
  After all due politics, supply that day's committed merchant and
  provincial powers by stable region, boundary, revision and policy.
  On quiet days use already committed power. ECON alone publishes the
  whole day's prices and mutually exclusive bands for later feedback.
  Expose its publication identity and readiness alongside the regional
  view. Keep stock Low below 500, High above 2000 and equality Normal.
- A failed required step leaves politics committed, the previous market
  publication intact and affected trade unready. Retain the exact pending
  inputs and assigned decisions through budget yields and recovery. Block
  later dependent politics. Reconcile ambiguous replies before retry.
  Exercise loss of both apply and release replies. Never duplicate rolls,
  events, notifications or prior days. No required work on observer signals.
  Release delivery records after acknowledgment.

## Make the projection useful in play

**WORLD and services.** Connect `world/local_session.gd::presence`,
`world/spatial_frame.gd::resolve` and `world/talk_places.gd::geography`
to a checked regional read for local and remote consumers. Distinguish
pixel coverage from the settlement or provider's bound region. Use the
actual site for remote queries and the assigned room for interiors.
Avoid copying the political graph on movement or leaking hidden locations.

Apply explicit [ECON-001](../../design/systems/ECON/ECON-001.md) rules
through `econ/provider_access.gd`, `npc/placed_people.gd::_offer`,
`confirm` and `npc/conversation.gd::_choose`. Restrict only the named
service, region and phase. Preserve reach, staffing, hours, membership,
permissions, reservations, Info, dialogue and established obligations.
Recheck at submission. Reject stale offers before effects and give a
localized reason. A news entry alone never closes a service.

**News and quests.** Extend [NPC-021](../../design/systems/NPC/NPC-021.md)
and [regional news](../../../main_project/scripts/npc/CONVERSATION.md#regional-political-news).
`npc/regional_news.gd::prepare`, `wording` and `valid` currently expect
political actors and specific event shapes. Add typed regional events,
explicit audience, stable occurrence identity, lifetime and variants.
Publish notable starts and ends once. Optional phase or price crossings
require authored rules. Preserve first eligible notice, spoken weighting,
suppression, repeat allowance and expiry. Check DFU `TalkManager` and
TEXT.RSC 1410 and 1475–1478. Follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [prior comparison](../evidence/IMP-062-2-POLITICS-2026-12-26.md#rendered-comparison).
Compare settled localized Talk and denial renders with stock DFU or
the closest established pattern. Verify focus, wrapping, input, sounds,
timing and dismissal separately.

Extend [QUEST conditions](../../../main_project/scripts/quest/DEFINITIONS.md#command-contracts)
for current regional state and explicitly recorded transitions. Follow
`quest/runtime.gd::index_politics`, `prepare_politics`, `record_politics`,
admission, `quest/task_pass.gd::_condition` and reconstruction. Validate
region, subject and phase. Retain only matching facts needed by active
jobs independently of news expiry. Release subscriptions on completion.
No backfill from rumors, automatic cancellation or implicit rewards.

**SAVE.** Extend [standing v5 and placed v2](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing)
with appropriate versioning, capture revisions, fingerprints, preflight,
links, hydration and retirement. In `fact/politics.gd::capture` only
`rules.ids` powers survive. Restore rebuilds passive powers from defaults.
Preserve changes to affected temples and covens without giving them rulers
or ordinary diplomatic participation. Check current phases, subjects,
war references, ordinals, live postings, FACT's press digest and any
bound market's publication and progress. Rebuild derived indexes without
replay. Reject inconsistent saves before replacing play. Gate unsettled
capture and preserve [QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).
No migrations, completed-event logs or persisted RNG streams. Apply
[state lifetime](../STATE_LIFETIME_POLICY.md) throughout.

## Focused verification and cost

Before editing, compare indexed regional reads and staged changes with
full graph copies or repeated scans. Take [matched measurements](../TARGETED_VERIFICATION.md#compare-costs)
against the [Increment 2 costs](../evidence/IMP-062-2-POLITICS-2026-12-26.md#cost-comparison).
Both 369 and 497 faction cases had 137 active actors. Idle checks took
about 13 µs each and the combined power and diplomacy jump took about
27 ms. Include a separate active growth case with more regions, concurrent
conditions, listeners and eligible news. Compare cold preparation, idle
and movement reads, quiet days, due work, maximum slice, retries, capture
size, hydration and release. Check work shifted to first use or consumers.

Use DEV-014 with disposable storage. Start with a setup smoke and a small
two-region graph with controlled seed, time and inputs. Preposition in
town, outside or just before a deadline. Keep fixtures to setup, controlled
failures and the missing market. Exercise real creation, owner calls,
player actions and Load Game. **No full Privateer's Hold walkthrough.**

1. Extend [political cases](../../../main_project/tests/quest_politics_cases.gd)
   (`calendar`, `_compare`, `LostPolitical`, writer and reader) and check
   [standing helpers](../../../main_project/tests/quest_fact_cases.gd)
   that move time. Align all cursors. Compare 38 days together and split,
   including ordered transitions, powers, wars, draws and daily publications.
   Check 12597638400000 and the day-146034 tie at 12617337600000, one ms
   early, exact start and end, pause, reversal and budget one. Vary
   registration order. Check real ordinary, short loiter and interrupted
   Fast Travel endpoints. A skipped visit creates no local interaction.
2. Change yesterday's bands and today's inputs independently. Prove the
   feedback lag, quiet days, 499/500/2000/2001 and two versus three
   distinct qualifying regions. Fail after the first region. Assert no
   partial publication, held input and capture, exact recovery and release
   after duplicate or lost replies. Compare a fresh settled restore with
   the next uninterrupted step, including controlled market progress.
3. In region 17 combine plague, persecution of 36 and overlapping wars.
   Check region 18 separately. Cover every condition family, phase exit,
   peace, expiry at equality, unchanged updates and current versus recorded
   QUEST reads. In [Gothway Garden](../evidence/IMP-062-2-POLITICS-2026-12-26.md#player-route-and-boundaries)
   use [Talk (4)](../../../main_project/tests/talk_cases.gd) → General →
   Any news? twice. Compare occurrence with the eligible notice. Control
   competing news through setup. Check remote place-04135 and place-05478.
   Save before accepting work. Fresh readers must preserve changed passive
   power, live and expired news behavior and the next deadline. Reject bad
   phase, subject, progress and content links without disturbing play.
4. Extend [Burgley's inn](../../../main_project/tests/placed_cases.gd)
   (`_inn`, place-04329, record-00491). Test the placed trainer's `train`
   offer before, during and after an explicit quarantine. Include an offer
   open at the change. Stock plague alone permits access. Keep Talk and an
   unaffected service usable. Claim only the delivered service boundary.

Use these existing PowerShell 7 controls from the repository root by
impact. Add narrow selectors for new assertions. Set `$writer` to the
matching fresh writer root under `main_project/tests/.checks/`. With
`-PoliticalUpdates`, the `stock` writer supports `stock` and `ongoing`
readers. The `mod` writer supports `mod` and `mod-ongoing` readers. Run
independent headless and rendered commands with separate reader processes.
Batch repairs before repeating the affected real route.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact-growth
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-repair
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -PoliticalUpdates stock
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -PoliticalUpdates stock -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -PoliticalUpdates stock -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-inn
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest-stop -Standing
```

For shipped DATA domain, resource or record count changes, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`.
Use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
under `main_project/tests/.runs/` with all adapters, installed classic data,
cold cache, DATA opening clock, 32 zero seed bytes and normal capture.
Reconcile every delta from [75 domains, 97 resources and 41,117 records](../evidence/IMP-062-2-POLITICS-2026-12-26.md#diagnosis-and-reuse-limits)
against source before updating inventory. Repeat after corrections.

## Open gates

Leave live daily pricing and trade to IMP-037, rewards to IMP-031,
opening integration to IMP-036, joint persistence to IMP-038, LAW to
IMP-043/044 and executable mods to IMP-050/051. Physical boards remain
separate under MOVE-023. PH-25, comprehensive qualification, broad
regression, integration, corpus, stress, performance and platform sweeps
and Windows debug/release export builds and qualification remain
**deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
to the completed feature. Install disposable folder, ZIP and supported
loose overrides through real publication. Exercise the shared Harbor
region, subject selection, odds, power effects, public visibility, audience,
localized variants, quest filters and service rules. Follow changed winners
through TIME, WORLD, news, access and restore. Verify stable IDs, detached
reads and content locks. Check ambiguous mappings, bad ranges, references
and phases. Attribute an invalid field to its contributor even after an
unrelated later patch. Repair through Retry and preserve the later winner.
Fix in-scope gaps, repeat affected checks and publish a working
[author example](../../../main_project/scripts/mod/README.md#political-updates).

Update the task, contracts, [IMP-037 dependency](../tasks/IMP-037.md#prerequisites-and-proposed-integration),
indexes and evidence.
Map all three contributions to parent acceptance and distinguish prior,
new, controlled and pending joint evidence. Follow the [prior ledger](../evidence/IMP-062-2-POLITICS-2026-12-26.md#verification-ledger)
and [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
Run `& ./tools/validate_documentation_indexes.ps1`. Limit [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to eligible exact new roots. Report files, commands, measured outcomes,
evidence paths, review findings and repairs, a short human route and
remaining risks and gates. Leave changes uncommitted. Stop after
Increment 3 for user review. Parent IMP-062 and M3 remain open.
