# IMP-062 Increment 1 · Relationships and propagated standing

Implement **only [IMP-062 Increment 1](../tasks/IMP-062.md#approved-political-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, replaceable content, maintained tests, owner
and author documentation, evidence and a closing mod support review with
in-scope repairs.

## Playable outcome

A created character's chosen background affects how connected factions
regard them. In New Game select the Arkay answer from the stock biography
below. Once play begins, the Order of Arkay, its parent, related services
and a rival have the correct individual standings. Save and load the
character. The values survive without a second application.

In a short occupied-shop case, let an authorized consequence to one
faction change a **different** faction's standing. The intended clerk's
real quest response must change at the threshold. Recheck a pending offer
and the relevant guild qualification against the same new values. Change
a relationship, then compare a fresh consequence with retrying the old
one. Only the fresh consequence uses the new routes.

Use ordinary created-character entry, Load Game, published DATA, session
FACT, NPC, MOVE, QUEST, TIME and SAVE with test controls off. A fixture may
supply approved changes via the real provider and skip travel. Graph-only
tests cannot establish integration. No debug diplomacy menu, new automatic
quest, guaranteed membership or invented political events.

## Authority and current baseline

Recheck HEAD, local edits, [task and GAD-02/05/06](../tasks/IMP-062.md#prerequisites-and-proposed-integration),
[GAD-04](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-04--native-save-publication-and-restore)
and [GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication).
[IMP-014](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md) and
[IMP-032 through `7eeaff85`](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
supply TIME and FACT. [IMP-030 through `378836e2`](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#user-acceptance)
supplies live Talk, social jobs and supported presentation reconstruction.
Its native quest-save limit remains. Script paths below start at
`main_project/scripts/`.

Deliver [FACT-003 D01–02](../../design/systems/FACT/FACT-003.md) and
[FACT-006 D01–02](../../design/systems/FACT/FACT-006.md) including their
A01 defaults in the [decision log](../../design/GAMEPLAY_DECISIONS.md#fact-006-interview-decisions).
Apply [DATA-009](../../design/systems/DATA/DATA-009.md), FACT-001/002/004,
[CHAR-006](../../design/systems/CHAR/CHAR-006.md) and
[QUEST-019](../../design/systems/QUEST/QUEST-019.md) for identity,
standing, creation and consequence boundaries. Read FACT-007/008 for
the handoff only. The architecture review contains proposals.

## Publish the graph and settle relationships

1. Follow [input contracts](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#fact-gameplay-publication),
   [provenance](../../../main_project/content/faction_quest/PROVENANCE.md),
   `data/faction_quest_formats.gd`, `data/faction_quest_inputs.gd::_generate_baseline`,
   `graph`, `validate_references` and `fact/catalog.gd::build`.
   The adapter omits zero slots and sorts children by stable key. Its
   original receipts retain positions and line order. Keep ordinary sorted
   queries. Publish a separate validated compatibility order from the final
   winners. Preserve three indexed ally and three enemy slots including
   holes, repeats and supported overlaps. Never resurrect superseded edges
   from original receipts. Document deterministic placement for additions,
   overrides and reparenting. Resolve special roles through validated aliases.
2. DATA owns immutable definitions. Session FACT owns effective directional
   links, source, capacity, revision and reciprocal war state. Keep hierarchy,
   diplomacy, membership, player standing and LAW distinct. Query outgoing
   direction only. Preserve authored asymmetry and cycles. Reject native
   self-links, same-direction contradictions, invalid ancestry and missing
   targets. Count distinct shared outgoing allies and enemies separately,
   ignoring empty slots. Keep these counts separate from propagation weights.
3. Validate authority, cause, fresh scope, revision, endpoints and both
   capacities before a simulated bilateral start. Change both sides together
   or neither. Never evict a neighbor. End only the applicable source. An
   already satisfied request settles unchanged. Reject stale or unauthorized
   requests explicitly. Notify after commitment only. No implicit standing
   change, transitive edge or duplicate rumor.
4. Stock war requires two province factions, a valid shared border and
   existing rivalry. Preserve a single reciprocal war identity and separate
   wartime hostility. Ordinary expiry cannot end war. Native peace removes
   war-only hostility, preserving independent rivalry. Explicit compatibility
   peace clears matching enemy links both ways while retaining unrelated slots.
   Expose checked declaration and peace operations for Increment 2.

Use stable WORLD regions. `fact/catalog.gd::region` converts positive raw
regions 1–62 to zero-based geography and excludes vampire territories.
`data/geography_inputs.gd::_political` resolves a single pixel.
Provide a narrow, validated WORLD adjacency query and replaceable source.
Trace DFU `borderRegions`, `IsEnemyStatePermanentUntilWarOver` and
`FactionFile` conversion before choosing the mapping. Check padding,
asymmetry and actual province joins. The DFU row commented Daggerfall
is index 7 while faction 201 carries raw region 18 (geography 17).
Do not join by comments, silently turn zero padding into region 0 or
infer borders from settlement proximity. Document provenance, any
PROJECT-DATA-D01 corrections and concrete positive and negative pairs.

## Propagation and settlement

Use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
on the pinned 1.1.1 source. Follow `BiogFile.ApplyEffects`,
`StartGameBehaviour`, `ChangeReputeWith.Update` and `Quest.cs` into
`PersistentFactionData.ChangeReputation` and `PropagateReputationChange`.
Check `FactionFile.RelinkChildren`, `GuildNpcServices`, the start/end and
directional methods and `PlayerEntity.RegionPowerAndConditionsUpdate`.
Keep approved native differences from DFU's one-sided writes, empty-slot
counts and peace cleanup.

- Preserve [the direct contract](../../../main_project/scripts/fact/STANDING.md#direct-consequence-delivery).
  Default new and modded effects to direct. Only explicit policies or
  qualified imported intent propagate. Preserve authorized absolute sets
  and direct normalization. Use the bound faction, never a display name,
  dialogue ancestor or current region substituted for the issuer.
- **Compatibility.** For each of three slot pairs write half to the ally
  then negative half to the enemy, truncating toward zero. These writes
  are direct. For a knightly initiator (guild group 9) apply full to self
  then invoke the same policy on Generic Knightly Order 844. Otherwise
  ascend to the root or stop at Dark Brotherhood 108. With children,
  visit that node and descendants depth first in child order. Full applies
  to the initiator, actual roots and questors 63, 851, 804, 807, 240 and
  846. Others receive half. The stop alone grants no full bonus. Without
  children apply full to the initiator. A selected deity then invokes
  Generic Temple 450. Generic calls start with their own slots. Retain
  every valid path and clamp **each write** to −100…100.
- **Native policies.** Validate routes, depth, repeated-path semantics,
  signed weights and rounding. Sum contributions per target and clamp
  **once per faction**. Require order-independent totals and safe
  intermediate arithmetic. Reject invalid references, overflow and
  nonterminating special routes before mutation. Allow finite cycles.
- Extend `fact/standing.gd::change` without breaking existing direct
  callers. Plan against one coherent graph and standing revision. Publish
  all final values together under the existing authority, busy and capture
  guards. Return initiating ID and detached previous, new and actual
  amounts for every affected target, including zero changes. Signal once
  per changed faction in documented deterministic order. The first listener
  must already see every final value. Block reentrant writes.
- Keep request identity, exact retry and `acknowledge` semantics. Return an
  outstanding result even after another change or a different relationship
  graph. Reject conflicting packets and obsolete sequences. Release results
  after consumption. Keep only current facts, scoped cursors and unfinished
  delivery under [state lifetime](../STATE_LIFETIME_POLICY.md). Define the
  retained target/result handoff to QUEST-019. Full quest reward dispatch
  and durable retry remain IMP-031/038.

## Wire the live owners

**New Game.** Follow [biography intent](../../../main_project/scripts/char/CREATION_STARTING.md#biography-evaluation-and-retained-intent)
from `data/actor_input_formats.gd::effect`, `char/biography_evaluator.gd::evaluate`
and `char/creation_biography_inputs.gd::evaluate_biography` through
`char/created_player.gd::capture`, `session/m2_entry_provider.gd`,
`session/session_lifecycle.gd` and `fact/standing.gd::bind`. Today
`creation` checks faction aliases but applies no faction amounts.
The evaluator has ordered obligations. Captured `origin.factions` sums by
target and loses effect boundaries. Hand off only the active, validated
faction obligations needed for fresh initialization. Apply each classic
`rf` once in question/effect order including its initiating leg, before
play becomes ready. No partial character on failure. No effects in preview,
answer revision, rerender or load. Preserve career/social inputs, RR,
inert AE/AF and the separate starting grants. Avoid saving a replay list.
Check truthful biography feedback under [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
if changed.

**Consumers.** Exercise `npc/conversation.gd::standing_changed` and
`fact/talk_reception.gd` with an affected and unrelated speaker. Keep
refusal invalidation scoped. Trace `quest/execution_ports.gd::faction_input`,
`quest/social_offers.gd::_pool`, `_current` and
`fact/membership.gd::qualify`. Revalidate old choices against current
standing without replacing actors, rerolling or silently awarding rank.
Preserve existing quest-before-normalization ties, 112-day drift, exemptions
and guild review timing. Relationships and propagation need no new clock
or random draws.

**Save and load.** Extend [base/standing](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing)
and the versioned FACT owner contracts. Include revision tracking,
preflight, links, hydration and retirement. Save resulting standings,
effective relationship state, sources, legacy positions and active war
participants. Distinguish removed links from untouched defaults. Validate
required identities, policy, counts, direction and reciprocal invariants.
Preserve authorized one-way edges and existing guild recovery. Reject bad
state before replacing play. Rebuild derived indexes without replaying
events or biography, reintroducing removed edges or recomputing settled
results. Outstanding deliveries block unsafe capture. Preserve the last
valid generation and [existing QUEST refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal).

## Targeted verification and cost

Before editing, compare validated adjacency and slot indexes with copying
or scanning the graph per request. Take matched [costs](../TARGETED_VERIFICATION.md#compare-costs)
using [369 and 497 factions](../evidence/IMP-032-1-STANDING-2026-12-25.md#growth-and-exact-dispatch)
and real subscribers. Compare cold publication, first and repeat direct
and propagated writes, link changes, idle, 112-day normalization, save,
restore and release. Count visited edges, writes, notifications, NPC
memory scans and retained results. Keep idle free of graph work. Check
spikes and shifted costs with timing isolated.

Use small maintained DEV-014 cases with fixed clock, seed, identities and
content. Smoke-test setup and data resolution first. Start at the relevant
creator answer, outside or in the shop. **No complete PH walkthrough or
long travel.** Batch owner fixes before repeating affected live paths.

1. Pin a tiny graph, two provinces and a nonborder control. Test direct
   isolation, −3 giving ally −1 and enemy +1, holes, duplicate slots,
   hierarchy overlap, reversed order and both generic branches. At +98,
   +5 then −5 gives +95 in compatibility and +98 under native summation.
   Check cancellation, caps, termination, overflow, invalid targets,
   observer visibility, reentry, retry after graph change and release.
   Verify directional counts, full reciprocal refusal, repeat transitions,
   expiry during war and both peace policies with and without independent
   hostility. Assert no unintended standing, RNG or event changes.
2. Extend [created entry](../../../main_project/tests/created_entry_cases.gd).
   Isolate stock `BIOG00T0.TXT` question 11(b), `rf82 +5`. Check this
   effect's ordered contributions by classic alias from the pinned data.
   Others in the biography must be accounted for separately.

   `98 −2, 21 +5, 82 +5, 83 +2, 453 +2, 454 +2, 456 +2, 455 +2, 241 +2, 450 +5, 240 +5, 810 +2, 813 +2, 811 +2`

   Compare two +1 effects with a single +2 to expose premature aggregation.
   Cover manual revision, automatic biography, a rejected entry and a
   fresh-process load.
3. Extend the [occupied route](../evidence/IMP-032-1-STANDING-2026-12-25.md#player-route-and-boundaries)
   in [standing cases](../../../main_project/tests/quest_fact_cases.gd).
   Keep the direct and normalization controls. In a separate case verify
   the ZIP reparenting of Lantern chapter to Fighters Guild 41. At −1,
   propagate +2 from 41 with just the +1 child contribution to reach 0.
   At Gothway Garden clerk `record-00661`, use Talk (4) and
   [A letter of credit](../../../main_project/tests/fixtures/quest/standing.txt).
   Prove refusal changes to signing and the assistant stays unrelated.
   Mirror [work_writer](../../../main_project/tests/quest_play_cases.gd)
   with an indirect loss before Yes. Require stale rejection without
   activation. Save **before** quest activation and bind the fixture
   independently in the reader. Never clear live quest state to save.
   Check loaded war, source removal and slot order, then the next effect.
   Reject tampered or missing required links safely.

Existing PowerShell 7 entry points from repo root follow. Select by impact.
Add narrow selectors for new cases and document exact commands. These
controls alone do not cover propagation. Set `$writer` to the successful
matching writer root under `main_project/tests/.checks/`. Use separate
fresh readers and independent headless and rendered commands. Inspect the
settled shop response and interaction. Compare any changed stock UI
against DFU at matched scale, including cue timing and dismissal.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-fact-growth
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-repair
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Standing
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -Standing -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Standing -ReadRun $writer
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Work
```

If shipped DATA domains, resources or record counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
from root with installed classic data, all adapters, cold cache, DATA
opening clock, 32 zero seed bytes and normal capture. Use
[local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) under
`main_project/tests/.runs/`. Reconcile each delta from the
[75 domains, 97 resources and 41,116 records](../evidence/IMP-030-4-JOURNAL-2026-12-26.md#stock-inventory)
against source before updating inventory. Repeat after corrections.

## Open gates

Leave timed politics, odds, rulers, power, war progression, simultaneous
political boundaries and regional projections to Increments 2–3. Actual
market consumption stays with IMP-037, quest rewards with IMP-031,
opening integration with IMP-036, joint SAVE with IMP-038, LAW with
IMP-043/044 and later mod runtimes with IMP-050/051. PH-25, comprehensive
qualification, broad regression, integration, corpus, stress, performance
and platform sweeps and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Perform [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
on the delivered work. Extend the [clerk example](../../../main_project/scripts/mod/README.md#attach-a-faction-to-a-clerk).
Use disposable folder, ZIP and supported loose overrides through normal
publication. Exercise reparenting, slot order, capacity, border, policy,
weights and rounding, direct versus imported biography intent and modded
save/load. Show a later winner changes the actual recipient and consumer.
Check malformed overrides, contributor attribution, immutable reads and
safe recovery. Repair in-scope gaps and repeat affected checks.

Update task, contracts, author guides and indexes. Record new evidence
using the [ledger format](../evidence/IMP-032-1-STANDING-2026-12-25.md#verification-ledger)
and [reuse rules](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10).
Run `& ./tools/validate_documentation_indexes.ps1`. Apply
[cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy) only to exact
eligible new roots. Report files, measured results, evidence paths,
failures, reuse limits, mod findings and repairs, a short human review
route and remaining gates. Leave changes uncommitted for user review.
Stop after Increment 1. Acceptance, parent and M3 completion remain open.
