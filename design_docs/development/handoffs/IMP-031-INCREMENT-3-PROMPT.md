# IMP-031 Increment 3 · Cross-owner quest actions

Implement **[IMP-031 Increment 3](../tasks/IMP-031.md#approved-offer-and-reward-increments)**
for M3 in `C:\Godot\Projects\Daggerfall_GD`, Windows first on Godot 4.7.2.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, playable replaceable content, a command and
provider table, focused maintained tests, author documentation, evidence
and a final mod support review with in-scope repairs. Script paths below
start at `main_project/scripts/`.

A quest must be able to **read a condition, observe a committed event
and request a gameplay change**. Demonstrate all three using current
owners. A requested action advances its dependent branch only after
the owner confirms the promised result.

## A short playable assignment

Ship one original, one-time Mages Guild errand using the existing
[desk](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#short-player-route).
Use a weather report from another settlement as the objective. Keep
the defaults in DATA. Use the following route for review.

1. A created nonmember visits Gothway Garden's downstairs representative
   at noon. Save **before taking work**. With Guild quest player selection
   enabled, finish A Cold Draft by stepping outside and return to the desk.
   Use the existing guild outcome rule to make the new job available
   after A Cold Draft succeeds. Keep the original opening pool, random selection,
   Blue Chalk, repeatable jobs and member rules intact.
2. Accept through **Get Quest**. Bind a real destination, give clear
   instructions in K, disclose the authorized location on M and start
   a visible deadline. Use Gothway Garden → Burgley for the stock check
   (`packs/classic#place-04328` → `packs/classic#place-04329`). Use
   [Place, reveal and site clocks](../../../main_project/scripts/quest/DEFINITIONS.md#places-and-crossings)
   with validated data and a reachable route. Allow enough time for
   ordinary Fast Travel to meet the deadline. Preserve other issuers'
   eligibility and avoid promising a journey to the origin itself.
3. Once outside, offer **one explicit choice** of guild-arranged
   transport. Name the destination and terms. Yes requests a single
   scripted transfer. No leaves the ordinary map and walking route
   open. A safe ordinary refusal can offer the same alternative.
   No movement on preview, dismissal, stale input or acceptance alone.
4. At the actual destination outdoors, earn a line matching the current
   weather. Cover all supported skies without requiring the player to
   wait for a rare roll. Resolve the authored on-time or late outcome
   once, including a modest on-time reward through Increment 2 and
   readable History. Confirm the giver releases. A transport result,
   entering the destination and recording the weather are distinct facts.
5. Provide a second playable variant through installed quest data. Require
   a qualifying player spell release for its objective. Use a character
   with an available spell. The stock errand stays playable without magic.

Add content through [HallWork](../../../main_project/content/faction_quest/HallWork.txt),
`data/faction_quest_inputs.gd`, [guild jobs](../../../main_project/scripts/mod/README.md#guild-jobs)
and [provenance](../../../main_project/content/faction_quest/PROVENANCE.md#guild-assignments).
Follow `quest/guild_offers.gd::_pool`, `generate`, the social offer
binding and `quest/runtime.gd::_activate`. No production checks for a
specific quest, town, marker, spell name, button position or test mode.

## Baseline and scope

Recheck HEAD, working tree, [task and prerequisites](../tasks/IMP-031.md#prerequisites-and-proposed-integration),
roadmap, readiness and [M3](../MILESTONES.md#m3). All four prerequisites
are accepted. The user accepted [guild offers](../evidence/IMP-031-1-GUILD-OFFERS-2026-12-27.md#user-acceptance)
through `bf64aff9` and [rewards](../evidence/IMP-031-2-REWARDS-2026-12-27.md#user-acceptance)
through `b5dbaced`. Those already supply live starts, ordered consequences,
claims and recovery. [M3 Fast Travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
and [site crossings](../evidence/IMP-029-1-SITES-2026-12-24.md#user-acceptance)
are available. Verify scripted transport from its own QUEST trigger
through to the owner result and dependent task.

Read [QUEST-021](../../design/systems/QUEST/QUEST-021.md) in full,
[D01–03](../../design/GAMEPLAY_DECISIONS.md#quest-021-interview-decisions),
[QUEST-006](../../design/systems/QUEST/QUEST-006.md) and approved
[GAD-02](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-02--authoritative-state-ownership),
03, 05, 07, 08, 09 and 11 as applicable. Use the [indexes](../../indexes/README.md)
for QUEST-005/008–011/013–014/018–020/022–023, CORE-020, DATA-012,
TIME-005–007/012–015, MAGIC-003–005, WORLD-002–004/012–013 and
MOVE-026/027. Preserve earlier approved behavior and the recorded
status of architecture proposals.

## Make the command contract enforceable

Start with [static definitions](../../../main_project/scripts/quest/DEFINITIONS.md#admission),
[admission](../../../main_project/scripts/quest/EXECUTION.md#admission)
and [reward settlement](../../../main_project/scripts/quest/EXECUTION.md#reward-settlement).

- Inventory the live registry and dispatch paths. Maintain one linked
  per-command table including individual reward operations and implicit owner
  handoffs. Record ID/version and declaration provider, role, actual
  owner and consumer, targets and typed arguments, attribution, permissions
  and explicit exceptions, commit milestone, possible outcomes, retry,
  lifetime, SAVE boundary and success/refusal/interruption evidence or
  named open gate. Identify purely local commands compactly. Check the
  inventory against production declarations so drift is detectable.
- Trace `quest/command_registry.gd::resolve`, `quest/definition_parser.gd`
  binding and event checks, `quest/definition_catalog.gd` including
  `_check_guild_programs`, `initiation_compatible` and `validate_places`,
  and DATA candidate publication. Today's guild check accepts provider
  and version separately from `quest/runtime.gd::_resolve`, its BUILTIN
  list, direct task calls and `quest/execution_ports.gd::supports`.
  Make supported forms agree across these paths. Keep execution fixed
  to explicit owner interfaces. Content cannot name scripts or methods.
- Give the new native forms typed stable IDs, explicit source and scope,
  allowed task modes and deterministic outcome branches. Validate exact
  versions, required handlers, static references against final winners,
  legal event combinations, permissions, exceptions and branch targets
  before exposing executable work, including reachable child programs.
  Reject malformed, ambiguous, conflicting or unsupported bindings with
  source, span, command, provider and reason. An optional prefix still
  needs a valid binding. Preserve historical inspection without executing
  prefixes, static `runtime_available=false` and atomic plan replacement.
- Recheck dynamic capability at selection, acceptance, queued activation
  and actual use as applicable. Keep live checks out of pure validation.
  A missing owner is different from a false predicate. Never spend
  history, pay, move or reroll an offer on failed admission. Keep existing
  ITEM transfers, NPC restrictions and placement, foe and death handoffs,
  FACT, discovery, messages, rewards and cleanup under their current owners.
  Fix in-scope inconsistencies without rewriting working domain protocols.

## Connect the three paths

**Weather condition.** Use a narrow read through TIME for the declared
outdoor area. Check the current WORLD binding, group and committed day.
`time/exterior_climate.gd::establish` selects a missing daily group
through RNG. Never call it to answer a quest. No remote generation,
stale indoor projection, AV inference or draw on a condition read.
Validate `data/travel_policy.gd` SKIES including Cloudy. Leaving the
area is a nonmatch. Handle missing required climate explicitly. Test
midnight, changed group, shelter, return and a modded winner. Evaluate
current truth at the declared boundary and keep an earned report stable.

**Cast observer.** Follow [MAGIC-004](../../design/systems/MAGIC/MAGIC-004.md)
and `magic/casting.gd` from ready, cancel and attempt through
`_release`, `_continue_release` and retry. The current released signal
lacks spell, effects and source. The paid path trims the selection before
its final acknowledgement. Capture just the verified identifiers needed
while they are available. Deliver an owner-authenticated fact once at
committed release, preserving it through outstanding delivery. A
projectile release need not hit. Readying, cancellation, failed
preparation, a debit alone and an AV cue cannot count.

- Let authors match by stable spell ID or declared effects from a
  permitted source. Specify matching semantics for multiple effects. Exercise
  actual learned player casting. Distinguish item, NPC, trap and scripted
  origins even when a self-targeted trap names the player. Reject
  unsupported policies. Preserve existing payment, application, flight,
  practice, recast and NPC consumers.
- Use scoped subscriptions like `quest/runtime.gd::index_politics` and
  authenticated delivery like `quest/site_bindings.gd::changed`.
  Preserve one event source per event task. Bind only after activation,
  retain the match needed by each waiting task, wake in authored order
  and unsubscribe on consumption, drop, end or retirement. Test two
  watchers, wrong source, duplicate delivery, an earlier cast, repeated
  eligible casts and no replay from opening the book or restoring.
  If offering a first-match predicate, distinguish it from a fresh event.

**Scripted transport.** Use [WORLD-003](../../design/systems/WORLD/WORLD-003.md),
[MOVE-027](../../design/systems/MOVE/MOVE-027.md) and the
[local arrival contract](../../../main_project/scripts/world/ARRIVALS.md#local-arrival-requests).
Limit this profile to an authorized general destination on the current
exterior host. Declare the spell-cost waiver explicitly. The arranged
transfer has no fare or journey-time advance. It grants no free cast,
Recall, guild service, travel refill or permanent travel privilege.

- Trace `session/session_lifecycle.gd::admit_crossing`,
  `world/arrival_crossing.gd::teleport`, `_local_request`, `_authorized`,
  `_advance_local`, `_end_local` and `move/placement_authority.gd::local_arrival`.
  Add a scoped path through the composed provider. Bind the exact live
  quest, origin, destination, marker policy, access, content, generation
  and crossing ticket. Recheck access for each candidate and at commit.
  Never pass an unconditional access callback, a raw mod pose or a
  fabricated trip. Preserve competing activity and movement guards.
- General arrival currently uses the existing frame. See the
  [failed distant test and local replacement](../evidence/IMP-029-1-SITES-2026-12-24.md#evidence-reuse-and-limits).
  The 512 m XZ limit in `data/origin_policy.gd` matters between towns.
  `world/spatial_frame.gd::land` and
  `world/arrival_crossing.gd::matches_landing` currently require
  travel authority. Share checked frame transfer and rollback as needed
  with explicit scripted authority. Preserve floating origin precision,
  terrain, streets, occupants, bounded corrections, context, climate
  and collision. Never raise the limit or directly move the player.
  An approach can be outside town. Validate a promised in-town landing
  against actual membership. Use only authorized general backups.
- A pending result can already say `ok=true`. Completion may signal
  before the initiating call returns. Bind the request before dispatch,
  correlate both paths and consume the authoritative outcome once.
  Success requires the promised placement and published playable
  context. No quest execution inside a callback. Preserve valid source
  on refusal and covered recovery on unsafe failure. Ensure bounded
  progress or actionable recovery if delivery is lost.
- For **ordinary Fast Travel** use `time/fast_travel.gd` quote, begin,
  calendar settlement, `world/arrival_crossing.gd::land_trip` and
  `time/fast_travel.gd::_finish`. Maintain terms, fare,
  actual elapsed time and interruption. A map mark, estimate, canceled
  preview or streamed cell cannot complete an objective. Observe actual
  endpoints through [WORLD and QUEST](../../../main_project/scripts/world/ARRIVALS.md#quest-observers).
  Avoid double progression from both the operation and site event.
  Preserve arrival on foot and existing hidden-site disclosure rules.

## Ordering, recovery and lifetime

Use `quest/task_pass.gd` condition, claim, `_visit`, `_perform` and
`operation_id` paths with `quest/runtime.gd::_tick`, `deliver`,
`retry` and `_commit_end`. Scope the operation to character, instance,
definition ID and signature, task, run, ordinal and provider version. Keep session,
content and generation guards separate. A legitimate authored repeat
gets a new run. A first-command wait or retry cannot increment it again.

- Separate requested, pending, committed, ordinary rejection and
  recovery-required results. Route validated ordinary alternatives
  exactly once. Block the dependent suffix and required closing work
  until resolved. Let unrelated eligible work progress. An uncertain
  result needs an exact owner lookup before another write. A known
  noncommit needs current eligibility. Missing, mismatched and stale
  replies give no authority. Avoid reissuing movement on a lost reply
  or inferring success from the player's later position.
- Extend `quest/execution_ports.gd::decision`, availability, reconciliation
  and receipt release as needed. Generic receipt compatibility and
  release currently assume ITEM. Keep the reward protocol intact.
  Wire `quest/recovery.gd`, `quest/fault_trace.gd` and Journal Check or
  Retry. A technical failure cannot select a penalty or roll back
  committed siblings. Preserve exact authority through acknowledgement,
  including failed notification, abandonment and cleanup.
- Respect [committed time](../../../main_project/scripts/quest/EXECUTION.md#committed-time-and-outcomes).
  Expiry wins at equality for an uncommitted timed objective. Preserve
  earlier committed effects through delayed replies. Settle deadlines
  during travel and recovery. Preserve due-time assignments. Defer
  presentation and dependent owner calls to an eligible pass. No
  synthetic ticks or modal deadlocks.
- Apply [state lifetime](../STATE_LIFETIME_POLICY.md). Keep only current
  facts, scoped cursors and outstanding delivery. Release consumed results,
  subscriptions, retry controls and holds. Keep earned knowledge, History
  and actual owner changes. No completed command ledger.
- Extend [controlled reconstruction](../../../main_project/scripts/quest/EXECUTION.md#recovery-and-lifetime)
  from `quest-execution-8` in `quest/reconstruction.gd`. Check affected
  signatures, cursor, target, claims, owner progress and compatibility
  before replacing anything. Rebuild watches and invalidate old controls.
  Refuse unsafe in-flight crossings, delivery and callbacks. Keep
  [native refusal](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal),
  the pre-offer warning and last good save. Hand concrete action and
  timed travel cases to [IMP-038](../tasks/IMP-038.md#reward-fixtures-from-imp-031)
  for joint native resume. Same-session reconstruction cannot close it.

## Reference and presentation

Before editing follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Recheck pinned DFU 1.1.1 under
[Questing/Actions](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/Questing/Actions)
and the actual caller and resource paths. Static findings to preserve
or distinguish explicitly under QUEST-021 follow.

- `Weather.CheckTrigger` infers some weather from fog and leaves Cloudy
  false. Use actual game weather here. `CastSpellDo` compares classic
  effects against a cached readied spell, cleared on cast. Trace
  `EntityEffectManager.SetReadySpell` and `PlayerSpellCasting_OnReleaseFrame`.
  The approved observer requires committed release.
- `TeleportPc.Update` waits on respawn for dungeon placement. Do not
  copy its direct transform write or first-marker fallback. Document
  the exterior profile separately from unsupported legacy forms.
- `Prompt.Update`, `QuestMachine.CreateMessagePrompt` and
  `Prompt.MessageBox_OnButtonClick` supply a transparent Yes/No prompt
  with no click-anywhere decision or Escape answer. Follow the
  [stock question comparison](../evidence/IMP-030-2-TEXT-2026-12-26.md#rendered-comparison),
  [travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#source-and-presentation-comparison)
  and [rewards](../evidence/IMP-031-2-REWARDS-2026-12-27.md#dfu-comparison).
  Reuse `quest/message_delivery.gd`, Journal, HUD, arrival cover and
  recovery controls. Only an authorized choice can schedule the action.
  Release the prompt hold before dispatch. A popup callback cannot move
  the player or pay an award.

Compare settled stock renders at 1152×648 with available references
and source measurements. Check offer, K objective and deadline, transfer
choice, loading/arrival, rejection or recovery and final History.
Check localized text, clipping, actual mouse and keyboard, focus,
cue timing, interruption and input restoration. Keep debug details
and undisclosed destinations out of player text.

## Focused verification

Use isolated DEV-014 profiles. Start with setup smoke, invalid declarations,
small owner and rejection cases. Then test the affected real paths.
**No complete PH walkthrough.** Start directly in the hall, on the
departure street or at the required casting state. Controlled setup
may provide the eligible history, time, spell or blocked marker. Keep
the real desk, exit, choices, placement, casting, deadline, money,
Journal and recovery connected. Show the ordinary route independently
of fixture shortcuts. No debug start in shipped UI.

1. Reject an unknown required operation after a valid reward declaration,
   an unavailable child handler, wrong version, forbidden exception,
   malformed event and changed target before any effect. Lose an owner
   after publication. Check the exact refusal or recovery phase.
2. Exercise immediate and streamed landings. Delay actual coverage,
   revoke permission, obstruct a marker, cancel and retire the session.
   Compare pose, frame, collision, endpoint, discovery, task cursor,
   weather, charge, deadline and gates. Duplicate the synchronous answer
   and callback. Reject the wrong ticket and a retired session's reply.
   Inject lost acknowledgement after placement and a fault
   after an earlier committed reward. Prove Check or Retry resumes only
   outstanding work. Confirm a real repeat has a distinct run.
3. Exercise both choices from the hall. On the ordinary trip verify a
   real timed consequence at destination and interruption. Confirm
   interruption outside the target pays no arrival reward. On the
   scripted route check the exact cost exception, no extra journey
   time, no duplicate crossing and no unrelated waiver. Test just
   before, at and after cutoff cheaply at the owner. Keep the existing
   [short trip](../../../main_project/tests/fast_travel_cases.gd)
   and [Clue](../../../main_project/tests/fixtures/quest/clue.txt)
   assertions. Burgley already has independent knowledge. Use a genuinely
   unknown authorized site separately to show disclosure and cleanup.
4. Reconstruct supported waiting, matched and interrupted states. Reject
   forged progress, obsolete controls and incompatible bindings before
   mutation. Verify fresh-process pre-offer load and native refusal
   during the quest and after ending. Preserve Blue Chalk's paid,
   blocked and claimed states where shared code changed.

These PowerShell 7 commands from repo root are **existing selectors**.
Extend [guild cases](../../../main_project/tests/guild_offer_cases.gd),
the owner stages and launcher identity records with focused action
cases. The existing inspection reader exercises Blue Chalk. Set
`$applicant` to the fresh applicant writer's absolute directory under
`main_project/tests/.checks/ph-crossing-<mode>-<id>` with `crossing.json`
and `user/saves`. Keep Membership and QuestSites separate. Choose
affected cases, batch fixes, run independent headless and rendered
commands and rerun only invalidated evidence.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-pack
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-execute
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-time
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-rewards
& ./main_project/tools/verify_magic_casting.ps1 -Mode headless -Stage recovery
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership applicant
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -Membership inspection -ReadRun $applicant
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest -QuestSites
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-fast-quest -QuestSites
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-quest-stop -QuestSites
```

Before coding compare indexed subscriptions and targeted wakeups with
scanning active scripts. Measure matched publication, desk and short
travel before and after, then isolate ready versus streamed placement,
release with zero and multiple watchers, unrelated subscriptions,
idle frames, callback work and teardown. Preserve the 100 ms eligible
pass and owner pacing. Track owner reads, draws, allocations, latency,
worst frames and retained work. No new per-frame world scans or polling
of sleeping actions. Follow [cost comparisons](../TARGETED_VERIFICATION.md#compare-costs)
and [profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) with
cold isolated profiles, normal capture, all current adapters, installed
read-only classic data, DATA opening, 32 zero seed bytes and fixed input.
Run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
for baseline and shipped changes. Reconcile each delta against source
and the [75 domains, 97 resources, 41,140 records](../evidence/IMP-031-2-REWARDS-2026-12-27.md#costs-and-inventory)
including 652 faction-quest inputs before updating reviewed inventory.
Repeat after corrections. Record exact roots under
`main_project/tests/.runs/launch-audit-headless-<id>` and
`main_project/tests/.runs/magic-casting-headless-<id>` as applicable.

## Leave later providers explicit

Record unavailable rows and their future acceptance checks. Do not
enable a command just because DFU has a class or a menu has a service.

- `TrainPc` grants training on popup close in DFU. Keep training with
  [IMP-046](../tasks/IMP-046.md) and CHAR-016. The
  [guild pricing work](../evidence/IMP-032-3-BENEFITS-2026-12-26.md#user-acceptance)
  supplies terms. Future free training
  waives only price and commits on a declared choice or trigger, with
  actual time, fatigue, practice, cooldown, deadline and retry checks.
  A quote or generic skill write cannot qualify it.
- `SetPlayerCrime` and legal standing await IMP-043/044 jurisdiction
  and attribution. Keep broader attack, encounter, specific lock writes,
  scripted casting, weather mutation, specialist magic (IMP-034/047/064)
  and [wider travel](../tasks/IMP-059.md#m4-integrations) gated until
  the corresponding owner and command contract qualify. Preserve
  existing supported interactions. No universal bypass.
- Leave executable mod providers to IMP-050/051, campaign registration
  to IMP-036 and joint persistence to IMP-038. PH-25, comprehensive
  qualification, broad regression, integration, corpus, stress,
  performance and platform sweeps and Windows debug/release export
  builds and qualification are **deferred, awaiting explicit user
  instruction and authorization**.

## Finish with a mod support review

Apply [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. Extend the [pack guide](../../../main_project/scripts/mod/README.md#author-a-quest-pack)
with a working installed example. Exercise a folder, dependent ZIP and
winning loose override. Change destination and approved marker order,
sky or spell filter, source, branch, terms and localized prompt. Prove
the winning behavior through actual play, owner commitment and supported
reconstruction. Keep optional media independent. For QUEST-021.1
extend the [controlled registration cases](../../../main_project/tests/quest_owner_cases.gd)
around `quest/command_registry.gd::register_plan` with a host-approved
test binding to a real supported owner operation. Prove both success
and refusal under the same checks. Keep this authority out of packages
and preserve production provider restrictions. Record executable mod
registration as open.

Reject duplicate IDs, bad dependencies, ambiguous legacy matches, bad
references, spoofed owner authority and unsupported exception combinations
without partial publication or silent fallback. Attribute an earlier
broken reference despite a later unrelated patch. Repair through Retry
with the valid winner intact. Check locks, stale callbacks, invalidation,
release and translated layout. Fix in-scope gaps and repeat affected checks.

Update IMP-031, affected contracts, author docs, navigation and progress.
Run `& ./tools/validate_documentation_indexes.ps1`. Map all [task criteria](../tasks/IMP-031.md#acceptance)
and four QUEST-021 criteria to live, controlled, reused and open portions.
Follow [evidence reuse](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
with [rewards](../evidence/IMP-031-2-REWARDS-2026-12-27.md#verification-ledger),
[sites](../evidence/IMP-029-1-SITES-2026-12-24.md#commands-and-run-roots)
and [recovery](../evidence/IMP-028-4-QUEST-2026-12-24.md#reproduction-and-exact-runs).
Record grouped results, commands, paths, build and content identities,
costs, reuse limits, repairs and remaining gates. Limit [cleanup](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
to understood inactive outputs of this assignment. Report changed files,
evidence, gaps and a short human route. Leave changes uncommitted and
stop for user review. No automatic Increment 3, parent or M3 acceptance.
