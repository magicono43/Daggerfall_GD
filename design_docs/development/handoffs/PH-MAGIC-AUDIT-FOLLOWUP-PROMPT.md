# Privateer’s Hold magic follow-up — targeted Open and Lock, utility spells and concealment

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
When issued, **implement and verify all the changes below**. Follow
[AGENTS.md](../../../AGENTS.md) and the repository’s
[implement-increment skill](../../../.agents/skills/implement-increment/SKILL.md).
Deliver production behavior, data and text, focused maintained regressions,
updated decisions/contracts and a dated evidence note. **Finish with a mod
support review of the delivered changes** as specified in section 5. Leave
changes uncommitted. Preparing this prompt starts no implementation or qualification.

## Authority and starting point

The user’s **2026-12-16 follow-up** chooses direct targeting for both spells.
This supersedes the [audit](../evidence/PH-MAGIC-SYSTEM-AUDIT-2026-12-16.md)’s
recommendation to keep paid preparation as the stock behavior. Use the audit
for evidence, especially MA-01, MA-02, MA-04–08 and probes P/M. Its proposed
Open wording is superseded below. Keep the work to this follow-up.

Recheck Git status and current interfaces. Prepared at
`03af22b3e24212e343fc01625ebd61affbf64047` with the audit and its original prompt
untracked. Preserve both and later user work. Read the relevant delivery entries
in [IMP-064](../tasks/IMP-064.md), [IMP-033](../tasks/IMP-033.md),
[IMP-042](../tasks/IMP-042.md), [IMP-034](../tasks/IMP-034.md) and
[IMP-058](../tasks/IMP-058.md). Real casting, ordinary dungeon doors, the
[physical book](../evidence/PH-27-PHYSICAL-SPELLBOOK-FOLLOWUP-2026-12-13.md),
[object utility](../evidence/MAGIC-OBJECTS-2026-12-10.md) and timed sources
exist.

This is a focused change to delivered features. Leave broader task gates open.
Record the new decisions as dated amendments in
[GAMEPLAY_DECISIONS.md](../../design/GAMEPLAY_DECISIONS.md) and the affected
specifications and contracts. Preserve approval history. Update MAGIC-027-D01
for the stock targeting change and MAGIC-004-D08 for the narrow training
exceptions. Preserve MAGIC-027-D02/D03 power and motion, MOVE-019-D10
[ordinary interactions](../evidence/PH-CONTEXT-INTERACTIONS-2026-12-16.md),
[recent player casting rules](../evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md)
and [recovery](../evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md).

Use [MAGIC-027](../../design/systems/MAGIC/MAGIC-027.md),
[MAGIC-003](../../design/systems/MAGIC/MAGIC-003.md),
[MAGIC-004](../../design/systems/MAGIC/MAGIC-004.md),
[MAGIC-005](../../design/systems/MAGIC/MAGIC-005.md),
[MOVE-018](../../design/systems/MOVE/MOVE-018.md),
[MOVE-021](../../design/systems/MOVE/MOVE-021.md) and the current
[casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md),
[selection](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md) and
[object](../MAGIC_OBJECT_UTILITY_CONTRACT.md) contracts. Paths below beginning
`scripts/`, `content/`, `tests/` or `tools/` are under `main_project/`.

## 1. Open and Lock

**User decision, including the Spell Maker clarification.** Change the
stock spells to direct door targeting. **On Touch** and **Target At Range**
are choices when authoring a spell in the future custom Spell Maker. Each
finished spell has one fixed target type. No spellbook toggle, per-cast mode
prompt or duplicate starter grants. Expose both supported targets on both
effect definitions now, with validated authored and modded spells exercising
each. Follow [MAGIC-012](../../design/systems/MAGIC/MAGIC-012.md) shared
target/element and whole-composition rules. Leave construction, purchase and
the actual Spell Maker UI to [IMP-047](../tasks/IMP-047.md).

**Suggested stock assignment.** Use **Target At Range** for the existing
`starter-open` and `starter-lock` so the
player can try the projectile in PH. Keep their learned identities. Prove
On Touch through authored grants in an isolated fixture.

**Explicit projectile reference.** Follow Silencing Dart in
`content/magic/timed_spells.json:462–470`. Target At Range uses
`"target": "projectile"` and `"element": "magic"`. On Touch uses
`"target": "touch"` with Magic. Change the existing self-targeted rows in
`content/magic/object_spells.json` and the associated eligibility rules.
Reuse the standard Magic missile, speed, collision, lifetime, hands, audio,
flight and impact presentation through `content/magic/casting.json`,
`content/magic/presentation.json` and `scripts/av/spell_presentation.gd`.
Honor modded profiles. Retain the Open/Lock effect, Mysticism school and
door-specific resolution. Do not copy the Silence payload or add a separate
missile implementation.

Preserve the old prepared style as an explicit mod option. Quote the authored
target type’s cost, including its multiplier. Keep both starter spells affordable.

### Targeting, cost and practice

- Ready from either book entry path, aim and cast with Activate. Recast
  readies the same authored spell for fresh aim. No paid self-preparation,
  stored charge, second activation or dual-power picker for stock spells.
  One input must never cast and also operate, inspect or pick the door.
  Keep ordinary actor touch fallthrough and mode behavior unchanged elsewhere.
- **On Touch.** Use current spell touch reach, forward contact and actual
  obstruction. Recheck at release after unpaid wind-up. Refuse invalid contact
  without payment, practice or last-spell update. Keep a valid selection for
  fresh input. Abort before commitment is free.
- **Target At Range must launch a real traveling magical projectile.** Sample
  the current aim, power, settings and live price at release.
  No instant ray unlock, homing or preselected door. Resolve the actual first
  hit, including initial overlap, nearest solid/actor, solid ties and the open
  door’s targetable leaf for Lock. The player may turn or move during travel.
  Do not require touch or interaction distance at impact. A nearer wall or
  actor blocks the shot. Never search through it or apply a door spell to
  a living actor. Preserve ordinary non-door projectile behavior.
- **Validate at contact.** MOVE and LOC must establish the exact current
  session, layout, door identity, revision, hit, capability, access and
  stationary state. A door can change while the shot travels. Freeze the
  admitted result through recovery. Retrying cannot re-aim, retarget or reroll.
  Preserve interruption, silence, resource and source checks.
- **Invalid hit means no magicka cost and no training.** Include empty space,
  expiry, a non-door impact, ambiguous, stale, moving or ineligible doors,
  Open on an unlocked door, Lock on a locked door and explicit protection
  without an authorized exception. No effect draw, lock mutation, motion,
  lockpicking practice or collateral interaction. For a launched miss,
  resolve the refund once through CHAR. Retain the normal release debit and
  return at most that actual debit, respecting current pool limits. No free-source
  gains or practice before impact. Cover overlapping flights, intervening
  pool changes, recovery, death and retirement without granting resources to
  a replacement actor. Preserve normal Recast semantics for actual releases.
- **Valid contact earns school practice once even if the attempt fails.**
  Open needs an eligible locked door and Lock an eligible unlocked one. An
  ordinary lock above the caster’s power is a genuine paid attempt. Settle
  the cost once. Apply the single configured spell chance roll (stock
  75 + 2 × level, capped), then the deterministic power rule. Never refund
  failure on a valid hit. Distinguish unsupported or protected locks from a
  normal numeric power failure. Keep unrelated spells’ payment, RNG and
  training rules. Document the door-specific exceptions to MAGIC-005-D02
  and MAGIC-004-D08.
- Open succeeds at difficulty ≤ captured caster level. Unlock and request
  opening. Lock assigns that level to an unlocked door and requests closing
  if open. LOC owns lock changes and noncrushing motion. A committed result
  survives blocked or delayed motion. No duplicate debit, practice, motion,
  unlock cue or notice on recovery.
- Preserve prepared mods’ activation, charges, power, replacement, Abort and
  dual-power choice, including Grab/Talk versus Info. No training from merely
  preparing or canceling. Defer door practice to the first valid use, at most
  once per contributing cast. Preserve supported self bundles. Reject
  unsupported direct combinations before publication, especially any that
  could refund an already-applied sibling effect. Never reinterpret older
  charged state as a direct cast.

### Stock English feedback

Use the **exact Open column**, including capitalization and punctuation. The
Lock column is proposed matching copy. Localize these messages and honor
overrides. Map outcomes by operation and reason, never English
string matching. Show the aim prompt upon readiness after the book closes or
on Recast. Report refusal or actual impact/expiry once, never success at launch.
Supersede only the matching prompt or stale result. Handle a late projectile
without overwriting a newer readiness prompt.
Suppress duplicate generic cast and prepared messages.

| Event | Open · user wording | Lock · proposed wording |
| --- | --- | --- |
| Readied | Cast at a locked door. | Cast at an unlocked door. |
| Successful lock-state change | Unlock Successful. | Lock Successful. |
| Failed spell chance | Unlock Failed. | Lock Failed. |
| Valid lock exceeds power | Lock is too powerful. | No corresponding branch |
| Already in requested state | Door is already unlocked. | Door is already locked. |
| Protected against magic | This lock resists magic. | This lock resists magic. |
| No valid door in reach | You must target a door. | You must target a door. |

Retain meaningful busy, interruption and resource feedback where applicable.
Check visible results even after a previous failure or a modded prepared picker.

**Implementation entry points.** Under `scripts/`, trace
`ui/spellbook_view.gd`, `magic/spellbook.gd`, `input/player_magic_input.gd`,
`magic/casting.gd`, `combat/magic_contact_world.gd`,
`magic/health_effects.gd`, `magic/object_spells.gd`, `magic/object_native.gd`,
`move/world_interaction.gd`, `loc/mechanisms.gd`, `ui/gameplay_hud.gd` and
`ui/hud_notices.gd`. Check `data/object_spell_rules.gd:39–78` and the current
self-only assumptions across validators. Review `content/magic/object_*.json`,
`content/magic/casting.json`, `content/loc/mechanism_profiles.json` and
`content/ui/hud.json`, including fallback wording and custom profile winners.
The current sweep returns a point and actor without a stable door binding.
The current release path also awards practice before flight ends. Trace
`combat/magic_contact_world.gd:92–154`, `magic/casting.gd:442–566,585–684`,
`char/actor_state.gd:927–945` and [spell presentation](../MAGIC_SPELL_PRESENTATION_CONTRACT.md).
Extend those validated boundaries. Keep Recast independent from deferred awards.

**Future static building doors.** Design the door operation so a later
[LOC-003](../../design/systems/LOC/LOC-003.md) entrance can resolve a stable
doorway and [MOVE-020](../../design/systems/MOVE/MOVE-020.md) can retain the
lock change. Open unlocks and Lock secures the entrance. Neither swings static
art, transports the player, grants legal access or suppresses LAW. Entry needs
a separate activation. Document that boundary. Implement real supported PH
doors now. Leave exterior loading, crime systems, unavailable quest/artifact
providers and container spells pending.

## 2. Recall and Identify

Follow [Recall](../MAGIC_TRAVERSAL_RECALL_CONTRACT.md), the object contract
and MA-02/05/07. Inspect `scripts/session/session_shell.gd:367–405`,
`scripts/magic/{recall,object_spells}.gd`, `scripts/item/magic_utility.gd:51–103`
and the stock spellbook and HUD.

- **Recall.** Route the actual committed outcome to visible gameplay after the
  picker closes. Use “Anchor set.” after successful capture and “No Recall
  anchor has been set.” when Teleport lacks an anchor. Report successful arrival
  and blocked arrival accurately. Retain literal mod text and sentence case.
  Do not write only to the hidden shell label. Stay quiet on cancel. Retain
  committed cost on cancel/failure, preserve the old anchor after failure, and
  consume it only on successful arrival according to policy. Keep local scope.
- **Identify.** Show the actual release cost and separate per-batch cost,
  including “0 now” and “5 per batch” for the current pure starter at skill 10.
  Use live quotes. Color readiness against release affordability and make batch
  affordability clear in the picker. After each resolved batch show
  “{identified} of {attempted} items identified.” in the continuing picker, or
  visibly after it closes if terminal. Keep retryable errors in the active view.
- **Close the practice loophole.** Pure Identify may still open at zero
  magicka. Defer its practice contribution until the first genuinely paid,
  nonempty valid batch of that cast. Award once even if every item roll fails.
  No practice for opening, canceling, empty, stale, invalid or unaffordable
  submissions, or additional batches of that cast. Each valid batch still pays
  once. Keep other components’ release costs and awards, including same-school
  entries. Respect mod practice modes, ratios and true debit. Keep only pending
  entitlement and unfinished settlement scoped to the picker. Cover lost
  acknowledgement after payment, item change and practice with no repeat.
- **Recall + Identify.** Include the specific MA-05 validation repair. Share
  the resolved-provider rule for at most one post-cast interaction. Reject an
  unsupported executable combination at candidate validation before publishing
  an unusable learned row. Name conflicting slots and the responsible provider.
  Preserve structural-only inputs, valid mixed Identify + healing, the previous
  publication on rejection and runtime safeguards. See
  `scripts/magic/definitions.gd:173–230` and `health_effects.gd:80–103`.

## 3. Concealment, starting cost and spell descriptions

- **MA-04.** Follow [MAGIC-025](../../design/systems/MAGIC/MAGIC-025.md)
  D04 and the [utility contract](../MAGIC_UTILITY_SOCIAL_CONTRACT.md).
  Propagate explicit meaningful acceptance from the receiving owner to the
  shared hostility checks. Trace `scripts/magic/health_effects.gd:339–452`,
  `timed_effects.gd:312–363`, `utility_effects.gd:74–102` and
  `scripts/session/m2_encounter_facts.gd:272–302`. Reproduce audit M with
  Normal Invisibility then affordable self-target Silence, chance 100%, zero
  duration. No Silence applied, so invisibility must survive. Cover refused
  contributions, zero admitted drain, misses, full resistance, absorption,
  healing and buffs. Preserve valid hostile control and genuine DOT creation
  or extension even without a second initial pulse. Later ticks must not break
  renewed peace or concealment. Check Normal and True Invisibility and
  Chameleon, source-specific flags, caster-specific peace and retries. Preserve
  positive physical D0 behavior including Shield. No blanket break on casting.
- **MA-06.** Fresh Explore PH has skill 10 and 25 maximum magicka. The stock
  `starter-silence` quote is 37. Make Silencing Dart affordable from that full
  pool through a replaceable training cost or equivalent supported data alias.
  Preserve its school, strength, duration, defenses and behavior. Keep
  `enemy-silence`, global pricing and starting stats unchanged. Prove an
  actual paid cast, correct low-funds refusal and unchanged enemy quote.
  See `content/magic/timed_{spells,costs}.json`, `scripts/rule/spell_cost.gd`.
- **MA-08.** Fill the seven missing descriptions in
  `content/text/spellbook.csv` for Open, Lock, Identify, Create Item, Soul
  Trap, Dispel Undead and Dispel Daedra. Explain actual targeting, requirements,
  costs, temporary lifetime, soul capture prerequisites and banishment limits
  as applicable. Check `scripts/ui/spellbook_text.gd`, the rendered popup,
  renamed effects, translations, modded settings and prepared variants.
  **Do not add a Soul Trap notice when a creature survives**, change its
  death-prevention rule or implement MA-03. Its spellbook description is in
  scope. Leave general Dispel feedback changes, MA-09/10 and the MP optimization
  backlog out of this assignment.

## 4. Integration and focused verification

**Keep ownership and lifetime explicit.** Respect
[STATE_LIFETIME_POLICY.md](../STATE_LIFETIME_POLICY.md). Validate session,
actor, learned source, content ticket and original operation. Release work after
the last required consumer, including failure recovery. No action histories,
permanent receipts, duplicate notices or gameplay replay. Check paused input,
death, retirement, aborted wind-up, new session and relevant native SAVE
capture/restore. Retain compatible current state. A restored selection needs
fresh input. Preserve in-flight capture and validate pending refund and practice
terms. Restore before impact in a new process, resolve one hit and one miss in
separate examples, and check no repeated launch, debit, award or refund.
Open pickers and unresolved commitments still block capture.
Validate exact identities before replacing the outgoing session. Document
fingerprint/schema impacts and explicit incompatibility. No silent migration.

**Before coding**, trace the callers and select relevant comparisons under
[performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare using the existing sweep’s hit data with adding another physics query.
Avoid extra idle scans. Record queries per step and impact with one and several
nearby colliders. Compare the same affordable Silencing Dart control before
and after the shared contact changes, supplying adequate fixture magicka on
both runs. Verify the starter independently without a refill. Keep physics at 60 Hz.
Check book rebuilds/quotes with 38 learned entries and a larger authored list
if the selector changes. Audit P’s warm headless 38-row loop is a reference
only (`tests/.runs/ph-magic-audit-20261216-1536`, 60 Hz/60 cap, stock Explore,
zero seed, paused selector, 13.11 ms quote median, 14.28 ms separate rebuild).
Establish matching fresh controls where needed. Preserve the existing no-due
concealment and MOVE batching repairs. Keep profiling bounded and isolated.
For shipped inventory changes run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile intended deltas before updating the reviewed inventory.

**Focused checks only.** Start with setup and owner-level reproductions, stop
dependent assertions on setup failure, then exercise affected real routes in
independent headless and rendered processes. Add short maintained selectors
where needed. Existing launch points from the repository root include

```powershell
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage doors
& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage locks-open
```

- Audit H (52 checks) patches chance to 100% and R (56) chooses favorable seed
  material. Both perform real casts under the old preparation rules. Update
  `tests/magic_object_cases.gd` and `tests/ph_lock_cases.gd`, keeping explicit
  prepared-mod coverage. Add a genuine failed roll and a protected refusal.
  Recheck the actual PH landing `placement-00001/record-00284`, raw 16,
  difficulty 2, at controlled levels 1 and 2. Compare charges where relevant,
  cost, practice, draws, lock state, motion, actual passage and visible wording.
  Test both delivery types for each spell. In a rendered check watch the
  Magic missile travel beyond touch range. Confirm no early unlock or practice,
  then move aim away during flight. Check a blocked shot, expiry, stale target,
  repeated input and lost acknowledgement. Verify that Silencing Dart still
  hits actors under its own rules. Exercise F and Inventory Use with real input,
  Recast and Abort. Inspect rendered prompts and final text.
- Reproduce the audit's no-anchor Recall and zero-magicka Identify cases.
  Verify visible results, successful and blocked arrival, canceled and repeated
  batches, mixed billing and practice totals. Isolate the MA-05 invalid pair
  from the MA-04 mod fixture so its expected rejection cannot suppress the
  concealment test.
- Update directly dependent fixtures such as `tests/automap_ph_route.gd:253–256`
  (avoid toggling a just-opened door) and
  `tests/spellbook_appearance_cases.gd:96–97` (use a genuinely unaffordable
  control). Preserve the original traversal and palette assertions.
- Select only affected cases. Current options include `verify_magic_objects.ps1`
  stages `items`, `native`, `native-reader`, `verify_magic_traversal.ps1`
  stage `recall`, `verify_magic_utility.ps1` stage `dot`,
  `verify_magic_selection.ps1` stages `item-use`, `appearance`, and
  `review_ph_hud.ps1` stage `locks-mod`. Recheck launcher inputs. Use a
  separate-process reader for changed persisted state. Record new run roots
  and which prior observations still apply. Reuse unaffected evidence.

## 5. Required final mod support review

After implementation and focused verification, use the repository’s
[review-mod-support skill](../../../.agents/skills/review-mod-support/SKILL.md).
Cover all changed features. Follow representative changes from discovery
through validation, publication, content locking and actual gameplay or UI.
Use disposable roots. Never edit live mods, saves, reference or classic data.

- Exercise shipped → enabled package → loose override precedence. Check
  fixed touch/projectile definitions, a prepared variant, a changed price or
  practice rule, concealment flags, and renamed or localized text. Verify
  that the actual hit, charge, refund, training and displayed outcome follow
  the winning data. Keep normal Magic presentation overrides working.
- Check invalid composition, missing references and field provenance when a
  later patch changes only the label. Rejection must leave the prior publication
  usable. Check current SAVE identities and supported resource lifetimes.
  Update the [content guide](../../../main_project/content/magic/README.md)
  with usable examples, including `magic.objects` and `magic.counter`.
- Report findings with source paths, impact and evidence. Distinguish
  inspection, controlled fixtures and real integrations. Correct defects
  that prevent the requested behavior, add focused regressions and recheck
  affected consumers. Report unrelated gaps separately. State explicitly if
  no actionable issues remain and identify untested boundaries.

Report decisions, implementation, supported mod examples, before/after
observations, human review steps, checks, limitations and changed files.
Update affected task evidence. Clean only this assignment’s exact inactive
outputs per [cleanup policy](../RUN_ARTIFACT_CLEANUP.md). Leave the audit’s
evidence roots untouched. Comprehensive qualification, broad regression,
stress/platform sweeps and Windows debug/release exports remain **deferred,
awaiting explicit user instruction and authorization**. No commits or pushes.
