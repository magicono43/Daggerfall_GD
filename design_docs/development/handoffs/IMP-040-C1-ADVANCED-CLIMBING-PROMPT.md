# IMP-040 C1 / PH-28 — Advanced climbing, rappelling and connected surfaces

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**.
Issuing this file as the implementation prompt authorizes the bounded production
work and necessary owner/framework integration below. Preparing this file starts
no implementation, other agent/chat, runtime verification or export. Leave all
changes uncommitted for the user's GitHub Desktop workflow.
Implement game/owner/tool code in GDScript and reuse existing native adapters;
this assignment selects no new library, runtime language or toolchain.
Keep reference material, base data and external classic files read-only.

## User direction and objective

Deliver **climbing through the ordinary game**, using DFU **Advanced Climbing**
as the default interaction baseline, including rappelling and its supported
wall/ledge transitions. This is IMP-040's first approved increment, **Climb and
edges**, brought forward as the user-selected **PH-28** contribution. Privateer's
Hold is the first real consumer, not the owner of a special-purpose motor.

The user additionally requires:

- Transfer between connected perpendicular walls while climbing: inside corners
  and exposed outside corners, including connections between separate geometry
  records/colliders. A 90-degree normal change must not force a drop and re-grab.
- Climb around solid 3D pillars, specifically the large pillars in the giant
  staircase room. Support successive facets/curved contact normals, both lateral
  directions, reversing partway, and upward/downward movement while wrapping.
- Preserve the recent improvements to stairs, small stair-side ramps, wall
  sliding, camera motion, damaging falls and ordinary jump collision retention.

**Connected-wall and pillar traversal are explicit project requirements, not a
claim about working DFU behavior.** The user specifically clarified that these
are additions they want beyond DFU. Corner-related reference code is research
material; finding it does not satisfy this extension or establish DFU runtime
parity. Neither transition may be deferred as optional polish.

Use the established main scene/title/session. **Explore Privateer's Hold** must
allow real climbing on eligible source geometry, including reaching the named
room through the operating doors/passages. Existing survey entries can assist
review but cannot be the only way to use the feature. No separate climbing demo,
debug-only attach button, PH-name branch, per-pillar scripted path or alternate
player controller qualifies. Keep NPC climbing and unrelated traversal out of
this increment; shared interfaces must remain usable by later consumers.

## Authorization, prerequisites and current state

Read [IMP-040](../tasks/IMP-040.md). The full task remains an M4 package with
formal dependencies on IMP-012/025/033/060. **This assignment explicitly brings
the climbing/rappel/edge subset forward without implementing exterior residency,
spellcasting, property, mounts, ships or Recall first.** Do not ask again merely
because those full-task dependencies remain unfinished. Preserve their formal
edges and readiness limits; this is not permission to complete all of IMP-040.

Reusable delivered foundations include:

- Accepted [IMP-012](../evidence/IMP-012-ACCEPTANCE-2026-11-25.md): one MOVE
  authority, ground/posture/surface/air/fall/platform foundations in their
  documented scopes. Climbing itself has not been delivered by that acceptance.
- Accepted IMP-006's RNG/formula registry; see [its task](../tasks/IMP-006.md).
  A climbing-specific RULE-011 consumer is still required. Existing stealth
  arithmetic does not establish climbing implementation.
- Accepted [IMP-013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md) LOC and
  [IMP-023](../evidence/IMP-023-ACCEPTANCE-2026-12-01.md) native owner frameworks.
  New climbing modes/contact restoration remain work in this assignment.
- [PH-01 delivery](../evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md),
  [source/route register](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md) and
  [nonmagical door delivery](../evidence/IMP-042-D1-2026-12-03.md): real five-block
  source geometry, ordinary entry, operating doors and selected bookshelf passage.
- [First movement repair](../evidence/PH-MOVEMENT-POLISH-2026-12-03.md) and
  [second stair-feel pass](../evidence/PH-STAIR-FEEL-2026-12-03.md). The user reports
  the result is significantly better. This is movement-feel feedback, not formal
  acceptance of complete PH traversal or M2/M3.

Preparation HEAD is `096d58315add46c586f975e2580b96646ac65366`, with the second
movement pass still uncommitted. Inspect current HEAD/status and actual files;
preserve all later user work. Never reset, switch branches, commit, push, merge,
rebase or change remotes without explicit authorization.

## Required reading

Read root `AGENTS.md` and `.agents/skills/implement-increment/SKILL.md`. Give a
reliable EST start time, scope-based estimate and actual end/stop time. Apply
`.agents/skills/trace-dfu-behavior/SKILL.md` for focused source research. Do not
audit the entire design catalog, reference corpus or historical generated runs.

- Primary rules: [MOVE-011](../../design/systems/MOVE/MOVE-011.md),
  [MOVE-012](../../design/systems/MOVE/MOVE-012.md),
  [RULE-011](../../design/systems/RULE/RULE-011.md), and CHAR-020 under
  `design_docs/design/systems/CHAR/`. Relevant supporting rules are MOVE-004/005/
  006/007/009/010, RULE-001/003/004, CHAR-002/011/012 and depletion rules as needed.
- Approved GAD-03/05/06/07/09/10 in
  [ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
- [State lifetime](../STATE_LIFETIME_POLICY.md),
  [ordinary activity](../ORDINARY_ACTIVITY_STATE_CONTRACT.md),
  [combat/impact state](../COMBAT_IMPACT_STATE_CONTRACT.md),
  [native owner](../SAVE_NATIVE_OWNER_CONTRACT.md) and
  [SAVE completion](../SAVE_COMPLETION_CONTRACT.md) contracts.
- Current `main_project/scripts/move/{GROUND,AIR,POSTURE_SURFACES}.md`,
  [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
  [PH dependency matrix](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).

Historical specification statements that no coding was authorized describe their
approval stage; issuing this prompt supplies bounded implementation authority.
Current state-lifetime policy supersedes old action-history/receipt wording.
The user's explicit connected-surface requirement is mandatory; keep other
approved climbing rules rather than copying every DFU shortcut or bug.

## DFU baseline and intentional differences

Use the pinned read-only DFU 1.1.1 tree
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`. This handoff's
observations are static source evidence, not a DFU runtime comparison:

| Source | Relevant observation / investigation anchor |
| --- | --- |
| `SettingsManager.cs`; `Game/UserInterfaceWindows/DaggerfallAdvancedSettingsWindow.cs` | `AdvancedClimbing` setting, UI binding and application. Default this project's delivered scheme to advanced-style behavior; do not conflate this setting with the enhanced-climbing effect. |
| `Game/PlayerMotor.cs`, `FixedUpdate` | On-foot path calls `RappelChecks` before `ClimbingCheck`. The `HangingChecks` call is commented out. |
| `Game/Player/ClimbingMotor.cs` | `ClimbingCheck`, `CalcFrequencyAndToleranceOfWallChecks`, `GetClimbedWallInfo`, `ClimbMovement`, `IsClimable`, `ClimbingSkillCheck`, save/restore. Advanced up/down/sideways/idle, airborne grabs, edge/top-out handling, shallow-overhang corrections and release paths. Corner code does not prove the user's required routes work in DFU. |
| `Game/Player/PlayerMoveScanner.cs` | Real wall/adjacent-surface/ledge/behind-wall discovery used by climb and rappel; follow actual caller data and contact meaning. |
| `Game/Player/RappelMotor.cs` | `InitialSetRappelType`, `RappelChecks`, `CurlDown`, `CurlOver`, `ResetRappelState`: backing off ledges, reachable below-/above-behind surfaces, positioning then wall attachment; active-stage save restriction. |
| `Game/Player/PlayerSpeedChanger.cs`, `GetClimbingSpeed`; `Game/Formulas/FormulaHelper.cs`, `CalculateClimbingChance` | Speed/chance reference inputs and modifier order. Advanced controls are not the magical enhanced-climbing multiplier. |

Adopt the approved unified scheme: Forward up, Backward down, Left/Right along
the wall, secure idle hold, deliberate airborne grabs, checked top-out/ground
exit, Crouch release and a bounded Jump wall exit. Include validated ledge-to-wall
rappelling by backward departure, including relevant reachable behind-wall edge
cases. No separate Climb/Rappel button or second classic control mode is needed.

Preserve deliberate project differences already selected in MOVE-011/012:
release cannot cure slipping; no perfect-climbing bypass, per-frame practice,
unchecked position correction, forced-contact restore or fake grounded wall
ejection. Consume the Crouch exit/abort edge without also toggling posture.
Rappel positioning has actual collision checks, guaranteed grip only after real
attachment, one completion practice award and no second entry roll. Reference
curve values (0.7 s /1.60 units) are not automatically target defaults.

Ceiling hanging, underside chains, ropes/items, water/swimming/levitation,
mounts/ships and Recall are outside this increment. `HangingMotor.cs` exists but
its main call is disabled in the pinned motor, and MOVE-012 explicitly excludes
that feature. Gentle wall/ledge/overhang negotiation remains in scope where
eligible continued contact and a complete capsule route exist. Do not turn it
into ceiling climbing or arbitrary through-solid assistance.

## Existing owners to extend

Paths are repository-relative; check current interfaces and their callers.

| Boundary | Entry points / required extension |
| --- | --- |
| Physical MOVE | `main_project/scripts/move/ground_coordinator.gd`, `placement_authority.gd`, `ground_gait.gd`, `air_history.gd`. Ground and air currently share the real capsule; add climb/rappel arbitration and contact state here or through cohesive MOVE helpers, not another body writer. |
| Input/view | `main_project/scripts/input/action_input.gd`, `action_bindings.gd`, `view_cursor.gd`; `main_project/scripts/session/session_shell.gd`. Reuse actual resolved input, focus/menu gates and checked camera origins. No raw key polling in the motor. |
| CHAR/TIME | `main_project/scripts/char/actor_state.gd`, `activity_owner.gd`, `activity_math.gd`; actual coordinator/provider clock bindings in `main_project/scripts/session/`. `ground_capabilities` currently exposes Speed/Running/Jumping, not the complete climbing/Luck/racial context. Existing activity event kinds include `climb-check` and `rappel-complete`; that does not mean real climb motion/preview/provider admission is implemented. |
| RULE/DATA/MOD | `main_project/scripts/rule/{formula_registry,actor_formulas,stealth_formula,session_randomness,random_source}.gd`; `main_project/scripts/data/{ground_policy,air_policy,activity_policy}.gd`; `main_project/content/move/`. Add climbing-specific validated policy/formula/purpose bindings through normal publication. |
| Surface identity/eligibility | `main_project/scripts/loc/dungeon_assembly.gd`, `dungeon_geometry.gd`, `mechanisms.gd`; `main_project/scripts/world/local_session.gd`. Use actual ready collision, stable source identities and current owner-managed mechanism state. |
| SAVE/CORE | `main_project/scripts/move/native_persistence.gd`, `native_history.gd`; `main_project/scripts/session/native_local_provider.gd`, `session_lifecycle.gd`, `session_gates.gd`; existing SAVE participants/reconstruction. Current MOVE native modes are standing/airborne; climb state and validation are not already supported. |
| Affected consumers/tests | `main_project/scripts/session/m2_encounter_facts.gd` reads scoped MOVE `performed_velocity`, not retained air command. Reuse `main_project/tests/ph_stair_feel_cases.gd`, `ph_movement_cases.gd`, `ph_geometry_cases.gd` and maintained PH drivers as appropriate. |

## Required production behavior

### Contact, corners and pillars

Separate input intent, geometry eligibility, RULE outcome and actual attachment.
Ordinary stationary solid environment requires no hand-placed climb markers.
Exclude enemies and currently moving mechanisms; revalidate if an attached
stationary object starts moving. Decorative non-solid artwork is not a wall.

Use the real standing capsule and full-shape routes, not thin rays alone.
Use the established Godot geometry frame and metres/eligible seconds. Classic
positions already received their 0.025 m conversion during import; do not convert
them again or copy Unity axes/world vectors directly into Godot queries.
Preserve desired crouch and restore it safely after exit. A normal change can
occur on one collider's faceted mesh or across distinct source records: neither
collider identity nor normal equality alone defines valid continued support.
Discover actual physically connected surfaces with validated local tolerances.

Implement contact-frame changes around concave and convex corners, including
90 degrees, without a transient fall, detached re-grab or repeated entry award.
Keep continuation timer phase and grip/slip state through valid transfers.
Adhesion/corner correction consumes bounded physical travel; it cannot add
speed, cut a diagonal through a pillar, bridge unrelated gaps or ignore ceilings.
Cap combined input magnitude, retain analog strength and permit reversing.
Keep camera control coherent; do not snap facing just to conceal a contact change.

Identify the actual solid 3D pillar records and usable height bands in PH's giant
staircase/two-pillar room; record their source identities and navigation route.
Demonstrate both directions around their reachable faces and full circuits where
the real surrounding geometry allows. Choose a valid band around trim/plinths
rather than replacing the pillar with a cylinder or omitting collision. A genuine
geometry obstruction must be reported with its exact location; it is not a pass
or permission to waive the user's pillar requirement. Generic fixtures must also
prove full wrap and connected-wall transitions, not just these specific records.

When a proposed transfer/top-out is blocked, keep a valid existing grip rather
than clipping or inventing new support. Genuine support loss transitions from
the actual pose. Qualification must distinguish a blocked route from an actual
skill failure; passing a roll never overrides shape/contact eligibility.

### Checks, speed, fatigue and exits

Implement RULE-011's climbing arithmetic with coherent live CHAR Climbing/Luck,
racial context and actual qualified enhancement facts. Start/continue/air-grab/
recovery base chances are 70/50/40/20; preserve the approved modifier ordering,
final truncation and final 0–100 handling, without another 95% chance cap.
Use the existing RULE registry and scoped purpose-defined RNG, not an ad hoc
generator, hard-coded success or a replacement source for all gameplay draws.
The actual qualified no-effects PH context can supply the ordinary baseline.
Missing effect/water providers must not become fabricated favorable facts;
controlled enhancement cases prove interfaces, while real MAGIC/water-owner
joint integration remains explicitly pending outside this dry-dungeon subset.

Resolve and document exact supported numeric domains, cadence precision, wall
angle/reach/clearance bounds, slipping physics, speed-modifier ordering and the
bounded wall-exit impulse/cost contract before integrating them. These are
engineering/tuning dependencies within the approved rules. Use source evidence,
existing real Jump/CHAR billing and tested Godot-scale geometry; ask only for a
concrete material policy conflict, not routine tuning or the sequencing already
authorized here. Publish replaceable baselines through shipped→MOD→captured-loose
definitions and declared formula hooks, preserving provenance and content locks.

Standing Walk/3 is the climb-speed baseline, doubled only by actual enhanced
climbing. Run/Sneak requests add no climb bonus. Advanced controls alone confer
no skill or speed enhancement. Specify which Walk/climb modifiers apply once;
do not stack arbitrary ground gait changes into climb speed.

Use eligible simulation time for entry/continuation/recovery scheduling, with
the approved approximate 0.77/0.82/0.27 s cadences pinned as validated tuning.
Stationary secure hold incurs actual CHAR climbing fatigue without continuation
rolls/practice. Slip recovery still checks when input is released. Integrate
CHAR-020 activity/practice, real clock ownership, depletion and scope gates;
extend ordinary-only preview/admission where necessary instead of charging
resources directly from MOVE. A genuine check awards qualifying practice once,
including failure; a successful rappel awards its separate completion use once.

Successful supported grip/recovery ends the current fall segment through MOVE's
protection contract. Failed grabs, mere contact, corner proposals and rappel
positioning do not erase a fall. Slip/release/support loss resumes unprotected
history correctly. Validate top-out, ground return, consumed Crouch release,
bounded Jump exit and analog-aware same-wall regrab gates. Neither held input
nor touching another facet may farm practice, protection or re-entry events.

Preserve the accepted ordinary-jump behavior: actual launch motion resumes after
temporary blockage, without ordinary air steering. Do not reuse that branch as
an unrestricted climb exit or allow simultaneous ground/air/climb writers.

### Native state, pause and lifetime

Support normal Save/Load while securely attached and while slipping, after any
required pending check/activity delivery settles. Extend real owner capture,
validation, reconstruction and current-mode interfaces, including coherent
CHAR/TIME/RULE state. Rebind stable wall/contact context after actual restored
geometry (including doors/secrets) is ready; validate standing shape and contact.
Retain current grip/slip state, timer phase, relevant velocity/fall protection,
desired posture and useful regrab gate. Never persist Node/RID pointers or force
contact for a grace period. Restore performs no entry roll, cost/practice replay
or new transition award. Missing/incompatible support uses explicit placement
recovery rather than an unrelated spawn.

Rappel positioning is an explicitly save-blocked short transition, with a clear
reason and owned SAVE restriction. Pause suspends physical/time/fatigue progress
without catch-up. Releasing Backward after entry does not abort; fresh Crouch does.
Actual grip, abort, failure and teardown release only this feature's save block.
Do not freeze simulation by confusing a save restriction with a simulation hold.
No unfinished-rappel serialization or queued automatic save is required.

For every retained record name owner, purpose, required consumer and release
condition. Keep only current contact/mode/timers/gates and genuinely unfinished
assigned check/application work. Release completed RULE/CHAR/MOVE delivery work
once its required consumers finish; current practice/pools are CHAR facts.
No cumulative check/corner/transition receipt history, dedup set, replay journal
or hash-chain compaction. Native stores supported current state, not the path
used to reach it. Do not add old-save/history migrations without instruction.

## Focused acceptance and verification

Build maintained focused checks through production owner interfaces and the
ordinary entry, using disposable storage and controlled seed/clock/input. Run
independent headless and rendered commands for this scope. Synthetic collision
fixtures supplement actual PH routes; they do not replace the real feature.

1. Start/retry climbing, secure idle, up/down/sideways/diagonal/analog control,
   failed air grabs, successful grabs, slipping/recovery, Crouch/Jump exits,
   same-wall re-entry, top-out and ground return. Reject unsuitable/moving walls,
   missing facts and insufficient standing clearance. Preserve real fall damage.
2. Both directions across connected inside and outside 90-degree corners, with
   same-collider and distinct-collider examples; reverse on a corner, climb
   diagonally through it, stop/hold after it. No incidental fall, extra entry
   roll/practice, timer reset, speed bonus or capsule overlap.
3. Actual PH large pillars, with stable recorded identities and height bands:
   wrapping both ways, reversing, ascending/descending across faces, stopping
   after normal changes, and a circuit where clear. Also test generic square and
   faceted pillars. Nearby disconnected walls/gaps, blocked backside clearance,
   overhangs and low ceilings must not become unearned attachments or teleports.
4. Backward ledge departure into validated rappel, release-Backward continuation,
   Crouch abort, short-drop rejection, blocked/lost-target failure, guaranteed
   actual grip and one completion award. Preserve prior fall history until grip;
   save-block ownership survives pause and is released on every exit/teardown.
5. RULE modifier/order/bounds and a real mod/loose override through its consumer;
   queries/rendering/blocked requests draw nothing. Technical retry cannot roll,
   charge or award twice. Full PH geometry must not be copied/rebuilt per query
   or frame; inspect affected full-composition cost if shared paths change.
6. Independent fresh-process native restoration of secure climbing and slipping,
   timer phase, practice/pools, posture, contact identity and subsequent motion.
   Reject unavailable/changed support honestly. Loaded state does not replay
   checks/awards; completed work stays released. Exercise failed/aborted rappel
   save availability and session replacement separately.
7. Preserve affected walking/stair/ramp, near-head-on wall motion, jumping,
   damaging/fatal falls, camera clearance and `performed_velocity` semantics.
   Select relevant maintained PH routes; reuse fresh unaffected evidence instead
   of repeating every historical suite.

Current preserved routes include
`main_project/tools/verify_ph_stair_feel.ps1 -Mode headless -Route surfaces`
and `-Mode rendered -Route jumps`; its other current routes are `stairs`,
`seams`, `probes`. They are regression aids, not an existing climbing course.
Extend/create a focused climbing driver and report its actual tested commands.
Do not revive retired old M2 entry/persistence selections or substitute an old
fixture whose current title/provider contract no longer matches.

**No comprehensive checkpoint is authorized.** Full-project/feature matrices,
corpus sweeps, broad stress/platform qualification and Windows debug/release
exports remain deferred awaiting explicit user instruction and authorization.
Required later gates remain recorded; do not waive them or count them as passing.

## Completion and human review

Deliver the production feature and document new owner interfaces, chosen tuning,
DFU provenance/licensing, intentional differences and current native boundaries.
Update IMP-040/PH-28 progress and affected contracts without marking the whole
IMP-040/M4/PH/M2 milestone complete. Retain the existing deferred-check ledger.
Report changed files, focused results, unavailable cases and exact remaining
provider/integration obligations. Leave all changes uncommitted.

Provide a short ordinary-play review route: entry controls, wall controls,
perpendicular transfer, the real pillar routes, backward ledge rappel, release/
wall Jump, pause and Save/Load. State how legitimate skill failures differ from
geometry bugs; never secretly enable perfect climbing to make the review work.
Keep prompts/feedback appropriate for players, without per-frame check popups.
The user judges feel after delivery; the next agent must not assert that review
has already passed.

Preserve compact reports, exact input/source identities, unique failure inputs
and reviewed captures. Clean understood inactive disposable outputs using the
current artifact policy, with containment/inactivity/evidence checks. Preparing
or completing this assignment never authorizes unrelated historical cleanup.
