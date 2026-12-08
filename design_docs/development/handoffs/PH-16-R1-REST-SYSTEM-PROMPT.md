# PH-16 R1 — Rest, DFU presentation and future owner integration

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**.
Read root `AGENTS.md`. Issuing this file as an implementation prompt authorizes
the bounded implementation and proportionate targeted checks below. Preparing
it starts no implementation, runtime verification, new chat or agent.
Leave changes uncommitted for the user's GitHub Desktop workflow.

## User request and finish line

The user requests a working **rest system using DFU's rest-window interface,
presentation and associated functionality**, with explicit integration points
for later systems, including skill advancement and leveling. Deliver ordinary
play in **Explore Privateer's Hold**, through the stock remappable Rest action
(currently **R**), rather than a standalone preview or test-only recovery call.

Implement **Rest for a while**, **Rest until healed** and **Loiter**, numeric
prompts, actual progress/counters, Stop/Back behavior, real clock advancement,
CHAR recovery/Medical practice, current-enemy safety admission/interruption,
truthful outcomes and settled native continuation. Match DFU's rest artwork,
composition and interaction flow through the existing UI/media infrastructure.
Provide narrow checked owner interfaces and scoped observer notifications so
future progression, leveling, effects, lodging and encounters can participate.
Do not stop at an audit, mockup, list of proposed hooks or plan.

This is **PH-16 R1**, a scoped rest contribution from **IMP-039**, with supporting
CORE-019/TIME/UI work. It deliberately brings basic dungeon rest forward without
implementing the whole progression/magic/economy chain. Full skill increases,
level eligibility/rewards/allocation and their UI remain later work; preserve
current raw practice so those owners can consume it when delivered. Do not
grant fake levels or clear practice through a placeholder callback.

## Baseline and dependency honesty

Preparation inspected clean HEAD
`b5ae973ce6008b3ddffd940398eca911f63fd34f` on **2026-12-08**.
Recheck current HEAD/status and preserve later user work.

- [IMP-014 acceptance](../evidence/IMP-014-ACCEPTANCE-2026-11-26.md) supplies real
  calendar, chronological due-work scheduling and declared activity policies.
  Its controlled providers do **not** establish real rest/MAGIC/QUEST integration.
- [IMP-016 acceptance](../evidence/IMP-016-ACCEPTANCE-2026-11-24.md) supplies CHAR
  pools, derived values, raw practice, activity/exhaustion and recovery foundations.
  Existing exhaustion recovery is not already an authorized general rest API.
- Current combat, NPC sensing/movement, real PH source population, doors,
  inventory, native continuation and HUD are delivered within their documented
  scopes. Relevant evidence includes
  [P5 acceptance](../evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md),
  [Minimal HUD delivery](../evidence/PH-22-H1-MINIMAL-HUD-2026-12-05.md) and
  [latest enemy/door repair](../evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).
  Read the current owner contracts rather than copying old persistence formats.
- [IMP-039](../tasks/IMP-039.md) as a **full task** lists IMP-033/058 dependencies
  and is not dispatchable as a whole. Preparation found no delivered production
  MAGIC/QUEST implementation under `main_project/scripts/` and no IMP-033/058
  delivery evidence. Recheck, because later work may have changed this.
  This assignment authorizes the bounded PH rest path plus necessary interfaces;
  it does not declare those prerequisites delivered or full IMP-039 dispatchable.
- [PH dependency guide](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md) and
  [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), especially PH-16/20/22/29,
  distinguish basic rest from full progression. IMP-049 is a **later encounter
  integration**, not a circular prerequisite preventing rest from starting.

Explicitly inventory enabled participants at activation. Connect any real timed
effect, restriction or due-work owner already enabled in the current build.
A deliberately absent system can be out of this slice's capability profile;
an enabled required participant cannot be omitted or silently treated as safe.
If real effects now exist, their elapsed consequences must run through TIME.
Do not introduce fake production success providers for missing systems.

## Authority and useful entry points

Read the assigned [IMP-039 task](../tasks/IMP-039.md) and these applicable specs:

- `design_docs/design/systems/TIME/TIME-002.md`, `TIME-004.md`, `TIME-009.md`,
  `TIME-010.md`, `TIME-011.md`: explicit advancement, consequences, eligibility,
  modes, stop and terminal settlement.
- `design_docs/design/systems/CORE/CORE-016.md`, `CORE-018.md`, `CORE-019.md`:
  suspension, shortcuts and structured threat/veto decisions.
- `design_docs/design/systems/CHAR/CHAR-012.md`, `CHAR-013.md`, `CHAR-014.md`,
  `CHAR-015.md`, `CHAR-020.md`, `CHAR-021.md`; `RULE/RULE-008.md` under the same
  systems root: current practice, future progression contract, drain exclusion
  and actual recovery. Full CHAR-013/014/015 implementation is excluded here.
- `design_docs/design/systems/UI/UI-020.md`, plus applicable UI-001/002/003/004
  and UI-009 for windows, focus, replacement, scaling and changed preferences.
- Current `GAMEPLAY_DECISIONS.md` under `design_docs/design/`, especially the
  above feature decisions and PROJECT-DATA-D01; approved GAD-02/03/04/05/06/09/11
  in `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- [State lifetime policy](../STATE_LIFETIME_POLICY.md),
  [ordinary activity contract](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
  [combat/impact contract](../COMBAT_IMPACT_STATE_CONTRACT.md), and affected
  current native persistence contracts. Historical receipt tables do not
  override the lifetime policy.

Paths below are repository-root relative. Follow actual callers before editing:

| Boundary | Current starting points |
| --- | --- |
| Normal gameplay shell, windows, input routing and composition | `main_project/scripts/session/session_shell.gd`, `session_lifecycle.gd`, `window_stack.gd`; `main_project/scripts/startup/startup_shell.gd` |
| Remappable Rest action and fresh input edges | `main_project/scripts/input/action_bindings.gd`, `binding_configuration.gd`, `action_input.gd` |
| Authoritative calendar and declared due work | `main_project/scripts/time/calendar_clock.gd`, `due_work.gd`, `activity_policies.gd`; `README.md`, `SCHEDULER.md`, `ACTIVITY_POLICIES.md` in that directory |
| CHAR pools/practice and coherent existing recovery | `main_project/scripts/char/actor_state.gd`, `activity_owner.gd`, `native_persistence.gd`, `ACTIVITY.md`, `VITAL_INTAKE.md` |
| Replaceable recovery data/formulas | `main_project/content/actors/recovery.json`, `activity.json`; `main_project/scripts/data/recovery_policy.gd`; `main_project/scripts/rule/actor_formulas.gd` |
| Actual threat facts | `main_project/scripts/npc/sensing.gd`, `movement.gd`; current enemy roster/CHAR/COMBAT and PH composition callers |
| Classic artwork, font and native UI examples | `main_project/scripts/av/inventory_art.gd`, `creation_art.gd`, `hud_art.gd`; `main_project/scripts/ui/inventory_classic.gd`; existing classic image/font readers |
| HUD and native completion | `main_project/scripts/ui/gameplay_hud.gd`; `main_project/scripts/save/`; session shell's real native preparation/reconstruction |

The existing R binding/window priority is an entry foundation, not proof of a
working rest owner. `sensing.alert()` currently returns `rest_authorized:false`:
its alert projection alone is not a rest eligibility decision. Reuse relevant
facts while adding the purpose-specific checked boundary required by CORE-019.

## DFU presentation and behavior trace

Use the **trace-dfu-behavior** skill for this focused trace. The read-only pinned
source is `reference_material/daggerfall-unity-1.1.1-cve-2025/`.
Main source: `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallRestWindow.cs`.
Follow its actual input-message-box/message-box, shortcut, media and HUD helpers
as needed. Preparation observed these source facts, not a live DFU playtest:

- `Setup`/`LoadTextures`: `REST00I0.IMG` selection art,
  `REST01I0.IMG` Hours past, `REST02I0.IMG` Hours remaining. Black backdrop,
  centered selection panel at native y=50, standard vitals retained. The three
  selection button rects are `(4,13,48,24)`, `(53,13,48,24)`, `(102,13,48,24)`.
  Counter panel is `105×41` at y=50; Stop rect `(33,26,40,10)` within it.
- `ShowStatus`: full-rest shows elapsed whole hours; timed sleep and loiter
  show remaining hours. Duration prompts and completion/interruption messages
  use the standard DFU popup/input style. Preserve the recognizable artwork,
  proportions, labels, sound feedback and flow, with accessible focus labels.
- Numeric callbacks: timed sleep limit99; loiter limit from
  `Assets/Resources/defaults.ini.txt` (stock3). Choice/Stop hotkeys are supplied
  by `DaggerfallShortcut`; opening Rest binding and Back close/stop the window.
  Trace actual shortcut values rather than guessing them or bypassing rebinding.
- `TickRest`: ten-game-minute segments, real pacing constants0.75 sleep/1.25
  loiter. **The actual comparison divides these by `minutesPerTick` (10), not
  the six segments per hour.** Record the observed effective pacing if adopting
  it; a variable named “per hour” does not prove actual hour duration. Preserve
  responsive, configurable pacing and slower stock loiter under TIME-010.
- `TickVitals`: completed sleep hours recover pools and add Medical1; loiter
  does neither. `IsPlayerFullyHealed` excludes prohibited magicka regeneration.
- `RestFinishedPopup_OnClose` calls RaiseSkills; `OnPop` raises OnSleepEnd when
  totalHours>6; `Update` raises OnSleepTick per UI update during sleep. **Do not
  copy those callback timings as gameplay authority.** Approved TIME-011 moves
  required effects into settled gameplay and limits long-sleep qualification
  to actual sleep. A future tick consumer must declare its semantic cadence.

Resolve original IMG assets through existing external classic-data/media and
DATA/MOD paths. Do not commit classic proprietary image bytes or alter external
data. Record provenance/licensing for any permitted copied DFU material. Use
existing font/aspect/nearest-filter and display geometry conventions, with
matching hit targets after resize/UI scaling. Do not stretch the artwork to
fill the screen or substitute an unrelated generic panel as the final result.
Add localized/moddable labels and any needed exact elapsed-time information
without losing DFU's compact composition. Keep truthful actual subhour elapsed
time available, including interrupted/Stop outcomes.

## Required runtime behavior

1. **Admission and modes.** Pure eligibility queries and opening/cancelling the
   window spend no game time, heal nothing, award nothing and move nobody.
   Timed sleep accepts1–99 whole hours; loiter1–3; valid mod limits apply.
   Zero cancels without commitment; invalid/overflow/above-limit input gives
   clear feedback. Heal-until already satisfied terminates at zero time before
   any bed movement. Keep blocked choices intelligible and independently
   eligible alternatives usable.
2. **Real dungeon safety.** CORE/TIME consumes current scoped NPC/COMBAT/CHAR
   threat facts before admission and immediately before each segment commits.
   Define/document explicit native-metre policy, awareness/pursuit and freshness
   using current owner facts and routine source/tuning judgment. A hostile
   adjacent enemy blocks even before the next sensing pass; occluding a pursuing
   enemy briefly does not make sleep safe. Dead/inactive/allied/pacified actors
   follow actual owner semantics. Never turn missing required facts or failed
   evaluation into permission. Generic messages must not reveal hidden enemy
   names/counts/positions. Do not let rest itself expire the only threat proof
   through accelerated time without proper owner settlement. Untriggered
   spawners alone do not block under TIME-009; enabled encounter owners still
   get their actual opportunity/eligibility rules.
3. **Clock and gates.** One TIME activity owns explicit calendar advancement;
   default segments are at most600,000 game milliseconds, split earlier for
   exact endpoints/due consequences/recovery. Ordinary gameplay contributes
   zero time/cost during the same rest-owned interval. Integrate the rest window
   with the activity's legitimate hold; do not globally unpause or exclude all
   window holds to get time flowing. Independent pause/focus/load/recovery and
   a covering required prompt block fresh advancement. Delayed frames do not
   authorize catch-up time. Stop remains responsive during bounded processing.
   Ordinary AI/movement is not replayed for every accelerated minute; declared
   elapsed owners and new threat facts still participate before further advance.
4. **Recovery.** CHAR owns coherent capped pools plus Medical1 per completed
   eligible sleep hour, including full-pool timed hours. Reuse current RULE
   formulas/data, live Medical/Endurance/maxima, Rapid Healing and explicit
   restrictions; share arithmetic without invoking exhaustion as a sleep hack.
   Interior PH uses approved Darkness classification, not visible lamp brightness.
   Preserve breath. Loiter gives no sleep recovery/practice. Partial hours carry
   within this request across segment splits, never between separate requests.
   Heal-until excludes NoRegenSpellPoints magicka, reevaluates changing state
   and explains a different required unrecoverable deficit rather than looping
   forever or using an arbitrary maximum sleep timeout.
5. **Boundary and terminal ordering.** Due gameplay consequences and fresh
   restrictions at a timestamp precede recovery. A disqualifying event at an
   hour boundary prevents that tick/practice; prior committed results remain.
   A valid final hour recovers once. Stop prevents the next uncommitted segment;
   already committed eligible work finishes settlement. Seal actual elapsed
   and reason once, settle required participants, release only owned holds,
   then permit normal handoff under the remaining gates. Death, technical
   recovery, gameplay interruption, Stop and completion have deterministic
   precedence and truthful messages. Never automatically restart after a veto.

## Integration points, ownership and lifetime

Implement useful, documented interfaces, exercised by controlled test consumers.
Use existing TIME/CORE declaration and checked provider patterns; this does not
call for a new general plugin bus or scripting runtime. Distinguish:

- **Pure start/continue restrictions and exact cutoff/due-work participants**:
  scoped ownership, current revision/context, allowed/blocked/failed outcomes,
  requiredness, deterministic reason priority and declared optional fallback.
  Future examples: lodging expiry, quest deadlines, disease/poison/hunger,
  transformation/recovery restrictions and encounters. Removal/retirement must
  remove subscriptions and registrations. Never authorize arbitrary new gameplay
  restrictions merely by making registration possible.
- **Required recovery/end actions**: checked requests with actual activity,
  actor/session, mode, endpoints, positive elapsed and completed sleep hours.
  Support TIME-011's future living-sleep CHAR-013 checkpoint (including Stop or
  gameplay interruption; excludes loiter/zero/death). CHAR owns the strict
  `>360 game minutes` gate and skill/level rules. Future CHAR-014/015 rewards/UI
  remain downstream of CHAR's real result. Support the future MAGIC/ITEM
  eligible-effect reroll at **seven completed sleep hours**, excluding loiter,
  zero/death; this is not a global enchantment refresh. Absent undelivered
  consumers are explicit inactive capabilities, not successful fake awards or
  a backlog of historical checkpoints to replay after installing a system.
- **Optional observers/presentation**: scoped started/progress/settled outcome
  projections, sufficient for UI and later notifications. Required gameplay
  cannot depend on an optional signal listener, popup dismissal, a rendered
  frame, redraw or rebuilding the window. A failed observer must not repeat a
  mutation; a failed required participant must hold handoff with explicit recovery.

Choose concrete API names using current conventions. Document each request,
projection and retained record with **owner, purpose, consumers and release
condition**, units, ordering, failure/retry and supported SAVE boundary.
Keep one current activity, finite current phase/cursors and only genuinely
unfinished assigned decisions/results. Release acknowledged segments/ticks/end
actions when consumers finish. No cumulative segment/tick/outcome receipts,
session-long dedup sets, replay journals, hash chains or permanent finished-hook
records. The existing TIME calendar code still contains legacy receipt retention;
bring the paths used by this assignment into current lifetime policy, including
necessary caller acknowledgement/release, without launching an unrelated owner
rewrite. Historical scheduler docs/tests are evidence, not authority to add logs.

Keep mode policy, limits, pacing, reason priorities/messages, safety tuning and
supported recovery parameters explicit under validated DATA definitions, stable
identities, installed-package and captured-loose precedence. Retain existing
RULE and CHAR authority. Demonstrate a real mod/loose override plus malformed
candidate rejection/atomic recovery; unsupported executable policy fails clearly.
Do not hard-code replacement values in UI or per-frame copy/rebuild catalogs.

## SAVE boundary and exclusions

Deliver **settled-only saves** for this increment. While activity/required
settlement is unfinished, Save/quicksave must reject or stay unavailable with
truthful feedback; Load/replacement must not silently abandon required work.
Allow normal save after coherent completion/Stop/interruption. Cold native load
must preserve actual calendar/fraction, current pools/practice and relevant real
owner facts without offline wall-time advance, replayed recovery/checkpoints,
resumed UI pacing or a saved “safe” boolean. Revalidate new requests normally.
Do not introduce active-rest SAVE support, old-format migrations or saved finished
history to simplify replay protection. Update compatibility declarations if the
enabled composition requires it; preserve unrelated supported boundaries.

Future lodging/bed access must use owner entitlements and MOVE placement. Rest
in PH stays in place; do not teleport to a raw marker or implement inns, LAW
vagrancy, guild/housing rights, travel, training, full magic, random encounter
generation, full progression or level allocation here. Document those real-owner
integration obligations and test their interfaces with labelled controlled
providers only. Do not claim broader system behavior from those fixtures.

## Targeted verification and delivery evidence

Use the **implement-increment** skill. Establish a small early rendered capture
of the real rest window before completing the full path. Add maintained focused
tests and a reproducible selector/launcher if needed, checking current launcher
interfaces before copying commands. Existing patterns include
`main_project/tools/verify.ps1`, `verify_ph_population.ps1`, `verify_m2_persistence.ps1`
and `review_ph_hud.ps1`; there is no existing rest-suite command to assume works.
Use disposable isolated storage with controlled clock/seed and real production
requests. Run independent headless and rendered commands for this scope.

Cover, without expanding into a comprehensive matrix:

- Stock R/remapped entry, all three choices, limits/zero/invalid values, input
  dialogs, Stop/Back/repeat input, focus, covering prompt, resize/UI scale and
  no held attack/movement leaking through window close. Inspect actual captures
  of selection, numeric prompt, active counter and terminal message.
- Deterministic clock/pool/Medical deltas across hour splits; full-pool timed
  sleep, partial Stop/restart, heal-until full/NoRegen/unrecoverable cases,
  loiter's absence of sleep rewards, and unchanged breath/ordinary fatigue.
- Real nearby-enemy denial, pursuit briefly occluded, defeated enemy exclusion
  and a changed threat interrupt; labelled controlled exact-boundary veto/due
  event, same-instant interruption before healing, required query failure/retry.
- Scoped hook lifecycle, deterministic priority independent of message text,
  optional observer failure, required action lost acknowledgement/reconciliation,
  stale/duplicate callbacks, no rewards on dismissal, loiter/zero/death exclusions,
  six-versus-seven-hour future reroll qualification, and CHAR checkpoint payloads.
  Controlled progression consumers must not mutate production levels/practice.
- Save blocked while active/pending, settled Stop/completion native capture and
  **independent cold-process load**, no replay/offline gains, and a fresh rest
  request after load. Confirm temporary records stop accumulating across repeated
  activities while actual pools/practice remain current gameplay facts.
- Real DATA/MOD override behavior and malformed rejection. Assess shared startup
  and point-query cost using current full PH composition if changed; reuse fresh
  evidence appropriately rather than run a broad benchmark campaign.

Record source/build identity, trace provenance, expected/actual outcomes, reviewed
captures, exact reproducible commands, human review steps and any unavailable
checks. Update IMP-039 scoped execution evidence, affected owner contracts and
PH-16/20/22 progress links accurately. **Do not mark parent IMP-039, PH-16 as a
whole, PH-29, full SAVE or a milestone accepted/complete.** Preserve acceptance
history. Keep a ledger of real future progression/MAGIC/QUEST/ECON/LAW/encounter
integrations and presentation/human review still open.

Comprehensive project/feature/mod/SAVE/traversal/performance/platform matrices,
full-corpus sweeps and Windows debug/release exports remain **deferred, awaiting
explicit user instruction and authorization for that exact scope**. Issuing this
prompt does not authorize them. Apply
[RUN_ARTIFACT_CLEANUP.md](../RUN_ARTIFACT_CLEANUP.md) to owned inactive outputs,
preserving compact evidence and unique inputs. No commit/push/branch changes.

The completion report should name what works in normal PH play, show rendered
captures, explain the extension interfaces and inactive future capabilities,
report targeted checks and remaining limits, list changed files and leave the
result ready for the user's review. Use judgment for routine implementation and
permitted DFU source/data choices; stop only the affected work if a concrete
material gameplay/architecture conflict remains, and continue independent work.
