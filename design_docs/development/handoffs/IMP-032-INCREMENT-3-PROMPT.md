# IMP-032 Increment 3 · Benefits and persistence

Implement **only [IMP-032 Increment 3](../tasks/IMP-032.md#approved-faction-increments)**
in `C:\Godot\Projects\Daggerfall_GD` on Windows with **Godot 4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and the repository's
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production GDScript, data, localized UI, maintained focused checks,
owner and author contracts, evidence and a closing mod support review with repairs.

## What the player should experience

Return to Gothway Garden with a created character. A representative offers
their own service and explains an ordinary rank restriction. Earn the rank
and the decision changes. An eligible member can enter after hours while
the service stays closed. A qualifying Mages Guild visit restores missing
magicka once. A knight can leave an armor selection, load the game and
return to the same choices. The World Map shows the correct inn savings.

Use ordinary **New Game and Load Game** sessions. Integrate the existing
hall, character, inventory, travel and save owners. Keep supported routes
playable with fixture controls off. A test can shorten the approach,
prepare owner facts or install content. A detached entitlement table,
debug menu or simulated success cannot finish this assignment.

## Baseline and scope

Recheck HEAD, working changes, callers and [the task's approved GADs](../tasks/IMP-032.md#prerequisites-and-proposed-integration).
IMP-006/009/014/016 are accepted within the [M2 limits](../evidence/M2-ACCEPTANCE-2026-12-22.md).
The user accepted [identity and standing](../evidence/IMP-032-1-STANDING-2026-12-25.md#user-acceptance)
and [membership through `16563406`](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#user-acceptance)
on December 25. Start from the [working hall](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#short-player-route)
and [current limits](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#reuse-and-remaining-gates).
Read the [FACT decisions](../../indexes/FACT.md), FACT-009–012 for existing
rules, the four approved features below, [GAD-10](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-10--content-and-mod-publication)
and [GAD-11](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-11--presentation-and-gameplay-timing).
Script paths below start at `main_project/scripts/`.

FACT owns eligibility, exact membership and claim status. Implement the
full benefit decisions and real consumers where owners exist. For absent
owners exercise the production request, revalidation, rejection and retry
boundary with controlled providers. Keep unsupported actions explicitly
unavailable in stock play. No placeholder payments, property or quest starts.

## Route the representative's service · [FACT-014](../../design/systems/FACT/FACT-014.md)

- Trace MOVE → `npc/placed_people.gd` → `npc/guild_visit.gd` →
  `fact/membership.gd::visit`. The due review already runs here. Read
  committed `earned` after it. Never substitute potential `qualified`,
  player level or a caller-selected set. Preserve [membership authority](../../../main_project/scripts/fact/STANDING.md#membership-and-recruitment),
  observing and replacing QUEST claims and the single NPC participant.
- Today `data/faction_guild_policy.gd::label` maps numeric roles to captions
  and keys. `npc/guild_visit.gd::_choose` treats Talk and Service as
  unavailable. Replace the service stub with validated routes. Separate
  `data/placed_policy.gd::guild_provider` and `econ/provider_access.gd::resolve`
  staffing, hours and restrictions from membership eligibility. Preserve
  the public application path. Neither its exception nor a fabricated
  row flag authorizes fulfillment.
- Bind the session, character, active set, membership instance if present,
  provider, establishment, exact guild and variant, service, content ticket,
  request and terms. Revalidate through the current MOVE target after
  modal release, then again before any commitment. Keep harmless movement
  revisions from invalidating otherwise identical terms. Reject lost reach,
  changed staff, revoked authority, lost eligibility and stale callbacks
  from an earlier membership. Register each custom route with its gate.
  The handler gets checked context and must revalidate at commitment.
- Distinguish absent, undiscovered, visible locked with reason, authorized
  and technically unavailable. Show the specific ordinary requirement
  even if downstream fulfillment is pending. Hide secret labels, shortcuts and invocation
  until discovered. Use the same gate for clicks, hotkeys and custom routes.
  Inspecting costs nothing. A missing handler cannot imply rank denial.
  Get Quest still requires QUEST-002. Keep general Talk with IMP-030.
- Inventory all stock role mappings, trainer lists and concrete guild and
  deity gates against pinned DFU. Resolve explicit variant override, guild
  policy, then declared baseline. For Mages test public spell buying,
  member spellmaking, magic items at 3, soul gems at 4, enchanting at 5,
  summoning at 6 and teleport at 8. Check equality, one below, another
  deity and the wrong set. Preserve distinct spell routes and the soul
  gem check inside magic merchandise. Preserve guild-specific training
  skills separately from membership skills.

## Apply benefits through their owners · [FACT-015](../../design/systems/FACT/FACT-015.md)

- Use `world/building_routes.gd::status` and `select` with
  `move/world_interaction.gd` and `world/local_session.gd`. Let matching
  Fighters and Mages enter at rank 6, Thieves and Brotherhood at any member
  rank. Bypass only ordinary entrance hours. Preserve locks, permissions,
  closures, crossing checks and the actual clock that `npc/placed_people.gd`
  reads via `hours` for staffing. Never turn an entrance check into rank review.
- Connect matching Fighters hall rest permission to
  `time/rest_activity.gd::query`. Check safe and unsafe cases through
  [CORE-019](../../design/systems/CORE/CORE-019.md). Preserve threat, site, safety, recovery
  and interruption rules. Prevent dungeon encounter generation in halls.
  The earlier Fighters probe hit an unavailable treasure binding at
  record-00564. Use a valid hall or an authored occupied equivalent.
  Keep the binding check and report any unverified stock location.
- Once per authorized Mages service **entry** after review, refill only
  the missing amount up to current maximum for an exact member whose
  career prevents natural regeneration. Reuse preset and custom trait
  interpretation in `char/rest_recovery.gd` and authenticated CHAR
  `char/actor_state.gd::vital_intake`, acknowledgement and release.
  Check full, ordinary and ineligible characters, duplicate callback,
  cancellation, load and a later new visit. No refill from query or redraw.
- Quote [training](../../design/systems/CHAR/CHAR-016.md) for an offered
  skill by stable ID. Actual level ×100 gold for members or ×400 for
  eligible nonmembers gives 500/2,000 at level 5. Permanent 50 passes,
  51 fails. CHAR and TIME retain cooldown, fatigue, duration and practice.
- Use checked fixed-point Fighters terms. For base x and rank r calculate
  `floor(x * floor(256 * (10 ± r) / 10) / 256)`, minus for repairs and plus
  for eligible generated quest gold. At 100 and rank 5 expect 50 and 150.
  At 100 and rank 1 expect 89 and 109. Respect repair owner minima, generated minimum
  one and unchanged authored fixed/ranged rewards unless explicitly adjusted.
  Show the discount and final price. Recheck before payment and renew
  acceptance after a price change under [RULE-021](../../design/systems/RULE/RULE-021.md).
  Bind the original issuer and freeze rank and payable amount on first
  settlement under [QUEST-019](../../design/systems/QUEST/QUEST-019.md).
  Later changes cannot reprice or repeat it. Require explicit partner
  and stacking rules with order and limits.

## Keep earned claims and apply travel savings · [FACT-017](../../design/systems/FACT/FACT-017.md)

- At an authorized order representative, support an explicit current-rank
  armor claim per character, order and stable rank. On first open draw a
  uniform **3–6** choices under [RULE-003](../../design/systems/RULE/RULE-003.md).
  Map DFU pieces 102–108 and rank material from Iron through [ITEM-003](../../design/systems/ITEM/ITEM-003.md).
  Preserve generated choices across dismissal and reload, and the exact
  selected piece across blocked delivery. Use real ITEM construction,
  compatibility and collection admission. Trace `item/construction_owner.gd`
  and `item/collections.gd` before extending scoped authority. Bind the
  picker to choice IDs. Check a full inventory, a later successful retry
  and dismissal without creating unowned items. No general grant capability.
- Commit delivery and used claim together. Retry a lost reply without
  another item, draw or notice. Discard unused choices after success.
  No skipped-rank grants. Suspend a pending choice until that rank qualifies
  again. Demotion, resignation, rejoining and switching sets cannot erase
  or multiply entitlements.
- Once per character and order at rank ≥9 require no owned house. Ask ECON
  for eligible local homes, select uniformly, retain on technical retry
  and revalidate before joint allocation and consumption. An empty list
  or confirmed loss of eligibility leaves the claim open. Sale never resets
  a used claim. Use controlled housing until IMP-060.
- Wire [TIME-014](../../design/systems/TIME/TIME-014.md) into live Fast Travel.
  `time/fast_travel.gd::_build` currently omits the waiver map accepted by
  `econ/travel_fare.gd::price`. Supply eligibility per priced land region.
  Compare the order's resolved home region with each lodging slot's
  region. Home rooms are free at every member rank, other regions at 4.
  Verify the real `ui/travel_popup.gd` preview, regional boundary, camp,
  fully waived zero, partial fare, changed terms at Begin and actual carried
  coin after a lost payment acknowledgement. Revalidate before booking or
  departure. Changed prices require fresh acceptance. Keep settled trips unchanged.
  Rank 6 waives eligible ship fare. Return this entitlement without enabling
  missing sea travel, granting ownership, booking a room or stacking credits.

## Extend the existing native path · [FACT-018](../../design/systems/FACT/FACT-018.md)

- Start with [required base/standing v2](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-032-direct-standing),
  `fact/standing.gd` and `fact/membership_native.gd`. Preserve direct
  standing, social inputs, processed normalization boundary, both sets,
  exact variants, ranks, dates, departure rules, recruitment cursors,
  contacts and deadlines. Version the new facts. Keep used claims and
  pending choices, selections and necessary delivery links independently
  of active membership. No speculative migrations or DFU/classic import.
- Follow capture revision and blockers through `save/capture_coordinator.gd`,
  `save/generation_bundle.gd`, `save/restore_preflight.gd` and CORE
  reconstruction. Check candidate key sets, bounds, uniqueness, provenance,
  chronology, group capacity and outstanding obligations. Validate
  cross-owner links and declare actual dependencies
  before replacement. A required mismatch in either set, broken ITEM link
  or unresolved obligation blocks with an actionable reason. Preserve
  the live session and last committed generation. A delivered piece can
  later leave inventory without reopening the claim. Keep QUEST refusal
  precedence and [unsupported work](../SAVE_NATIVE_OWNER_CONTRACT.md#imp-029-quest-refusal)
  explicit. Use controlled reconstruction only beyond supported native scope.
- Current validation demands identical faction keys and a resolvable
  organization for every row. Implement narrow versioned compatibility
  rules. Only explicitly optional unresolved memberships without obligations
  or required dependents may be retained inactive. Establish eligibility
  from trusted owner policy. Never downgrade required standing or ignore
  content locks. Initialize new definitions only by declared policy.
  Preserve original IDs, provenance and history across another save.
  Exclude inactive records from benefits, rank review and dispatch.
  A returning package requires explicit validated reactivation, including
  capacity and dependency checks, without join effects.
- Apply FACT-018-D01 through the later [SAVE-005-D02](../../design/systems/SAVE/SAVE-005.md)
  and [native selection contract](../SAVE_SLOT_WORKFLOW_CONTRACT.md#native-selection-and-core-confirmation).
  Explain the affected membership, reason and lost access before replacement.
  Use attested consequences in `session/session_lifecycle.gd::complete_preflight`
  and `session/session_shell.gd`. Include them in discard confirmation or
  the cancellable disclosure when no prompt applies. Preserve the approved
  reading interval and continuation. No separate recovery acknowledgement.
  Exercise cancellation, continuation and stale selection from title and
  live play, including suppressed discard prompts.
- Rebuild derived indexes and entitlements after required CHAR, set and
  owner state is ready. Emit one Session Restored. Load performs no
  review, normalization, invitation, grant, recharge, payment, clock
  advance or reward reroll. Resume unfinished work only at its authorized
  trigger. Apply [state lifetime](../STATE_LIFETIME_POLICY.md) to each
  handoff. Distinguish durable used claims from transient receipts.
  Release acknowledged work, stale prompts and retired scopes.

## Verify the affected routes

Before UI edits use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md)
and [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
Follow pinned DFU `PlayerActivate`, `Services.GetService`, concrete
`CanAccessService` overrides, `DaggerfallGuildServicePopupWindow`
OnPush and DoGuildService, the training and rest windows and
`KnightlyOrder.ReceiveArmor` through SetChooseOne and dismissal.
Check serviceMembersOnly, 3100, 465, 463 and 461. Use the
[existing panel measurements](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#dfu-trace-and-rendered-comparison).
Compare settled stock service, denial, refill and picker renders, input,
focus, release, timing, cues and localized labels. Check hidden shortcuts
and the R/S resignation collision in `ui/dungeon_message.gd`. Record
source provenance, licensing and intentional differences including
3–6 choices versus DFU's inclusive 4–7 loop. Keep enhancements opt-in.

Use [targeted verification](../TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
and the [membership ledger](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#verification-ledger).
Smoke-test the actual provider first. Gothway Garden `packs/classic#place-04328`,
placement-00009/building-0000 has a lower +Z door. At noon record-00230
offers Get Quest (guild-63). Find the actual service actor for each other
case. Use [the hall setup](../../../main_project/tests/membership_cases.gd)
or start by the door, inside an occupied hall or outdoors with a known
destination. The accepted rank-2 Mage is a useful control. Prepare a
qualifying no-regeneration career for the positive refill. **No full PH
walkthrough, repeated creator course or long approach.**

Add focused selectors for the new outcomes. Start with owner, refusal,
retry and release checks. Batch fixes before the shortest real route.
Use independent DEV-014 headless and rendered commands, disposable storage
and separate processes for native writers and readers. Show a pending
selection, delivered inventory and exhausted claim after reload. Include
a changed rank between quote and commitment and a rejected replacement
over live play. Reuse unaffected evidence only with matching dependencies.

Existing adjacent commands from repo root in PowerShell 7 follow. Choose
by change. Set `$writer` to a compatible write run directory. Generate
fresh inputs after incompatible changes. Pair mod with reload or mismatch
on its own writer.

```powershell
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership
& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage quest-membership-growth
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership probe
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest -Membership write
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-placed-quest-read -ReadRun $writer -Membership read
& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus town-placed-quest-read -ReadRun $writer -Membership read
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-route
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus town-fast-payment
```

Before edits compare keyed entitlement reads and indexed claims with
rescanning per visitor, frame or travel slot. Use [prior costs](../evidence/IMP-032-2-MEMBERSHIP-2026-12-25.md#cost-comparison)
where fresh. Measure matched first and repeated interactions, idle work,
route pricing, capture and restore, then separately grow actual guilds,
services and claims. Keep travel proportional to segments and avoid
copying catalogs. For [publication](../PERFORMANCE_ENGINEERING.md#local-profiling)
compare `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
with full adapters, installed classic data, isolated cold cache, 32 zero
launch seed bytes, DATA opening clock and normal capture. Reconcile any
changes from 75 domains, 97 resources and 41,059 records against source.
Repeat after corrections.

Leave IMP-030/031 dialogue, offers and general rewards, IMP-037/046 pricing,
training, repairs and FACT-016 temple effects, IMP-039 broader recovery,
IMP-040/045/060 transport, banking, lodging and property, and later IMP-059
checks open. Preserve MAGIC-028, LAW, unsupported stock initiations, IMP-062
politics and propagation, IMP-036 opening and IMP-038 joint SAVE gates.
PH-25, comprehensive qualification, broad regression, integration, corpus,
stress, performance and platform sweeps and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
**Repair in-scope findings and repeat the affected real consumer checks.**

- Extend [membership publication](../../../main_project/scripts/data/FACTION_QUEST_INPUTS.md#membership-rules)
  and [the author guide](../../../main_project/scripts/mod/README.md#configure-a-hall-and-initiations).
  Check the exact shapes in `fact/catalog.gd` and `fact/guild_rules.gd`.
  Preserve membership-v1 and complete `fact_v1` replacement. Validate
  final references and registrations atomically before publication.
  Invalidate affected caches and stale tickets. Keep executable provider
  qualification with IMP-050/051 and respect Luau and GDScript permissions.
- Extend [Lantern, Night.zip and loose overlays](../../../main_project/tests/guild_overlay.gd).
  Prove alias-free additions and variant precedence through the occupied
  hall. Change a gate, hidden service, localization, shortcut, partner
  benefit, training or repair terms, reward pool and regional waiver.
  Check unchanged siblings, reordered identical labels, optional removal,
  required refusal, return and restore. Reject malformed ranges, overflow,
  cycles, conflicts and broken links. Attribute an earlier bad reference
  correctly after a later unrelated patch. Repair and retain the valid edit.
- Update task evidence, contracts, indexes and delivery status. Run
  `& ./tools/validate_documentation_indexes.ps1` for navigation changes.
  Report files, findings, repairs, commands, roots, build and fixture
  identities, expected and actual outcomes, costs, reuse limits and a
  short human route. Map all three increments to parent acceptance criteria.
  Distinguish live, controlled, deferred and unverified coverage.
  [Clean only exact inactive task outputs](../RUN_ARTIFACT_CLEANUP.md#default-retention-policy).
  Preserve compact evidence, unique inputs, historical runs and user saves.
  Leave changes uncommitted and Increment 3, parent and M3 acceptance to
  the user. Do not start IMP-030.
