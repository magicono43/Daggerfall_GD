# IMP-020 Increment 2 — Sensing and target intent

Work in `C:/Godot/Projects/Daggerfall_GD` using the repository
`implement-increment` skill and AGENTS.md. Implement only IMP-020 Increment 2.
Do not create another chat or agent. Leave changes uncommitted; preserve existing
working-tree work. The user reviews, commits and pushes through GitHub Desktop.

## Authorization and prerequisites

The user explicitly considers Increment 1 complete on 2026-11-29. Read:
- `design_docs/development/tasks/IMP-020.md` (approved four-increment plan).
- `design_docs/development/evidence/IMP-020-INCREMENT-1-ACCEPTANCE-2026-11-29.md`.
- `design_docs/development/evidence/IMP-020-INCREMENT-1-2026-11-29.md`
  and its audit JSON, and `design_docs/development/NPC_CONSTRUCTION_CONTRACT.md`.
- Accepted prerequisite records:
  `design_docs/development/evidence/IMP-012-ACCEPTANCE-2026-11-25.md`,
  `IMP-014-ACCEPTANCE-2026-11-26.md`, `IMP-016-ACCEPTANCE-2026-11-24.md`,
  `IMP-018-ACCEPTANCE-2026-11-28.md` in that same directory.

Increment 1 delivers validated DATA/MOD archetypes, retained NPC construction,
real initial ITEM gear, separate MOVE capsules and actual authored ground
placement under ready LOC geometry. Its six shipped definitions are course
content, not a complete classic population catalog. Runtime actor IDs are transient;
native NPC SAVE and branch allocation are unavailable. It passed 106 headless /
108 rendered assertions plus affected owner checks. Earlier additional passes
remain version-scoped. At handoff HEAD is
`393b0ecf5486abce6fbdc8eb241d762523e76092`; accepted Increment-1 code is
uncommitted. Inspect status/diffs before editing; do not require a clean tree.

## Authority and deliverables

Read approved `design_docs/design/systems/NPC/NPC-008.md`, `NPC-009.md`,
`NPC-010.md`, `NPC-011.md`, their NPC-008/009/010/011-A01 and D01–D03
entries in `design_docs/design/GAMEPLAY_DECISIONS.md`, and
`design_docs/design/systems/RULE/RULE-011.md`. Read applicable MAGIC-025/026
concealment/pacification and CHAR-012 practice contracts for boundary requirements,
without implementing their future owners. Approved architecture authority is
GAD-01/02/03/07/09/10/11 in
`design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
System review proposals retain their own status.

Deliver NPC-owned eligibility/allegiance, observations, target intent, stealth/
illusion coordination, prior encounter, pursuit memory/prediction and dungeon
alert. Movement toward a destination is Increment 3; an intent never grants a hit.

1. Keep team, reaction, pairwise relationships and target separate. Apply explicit
   owner-authorized ally/protection/quest restrictions. Add the player-facing
   infighting setting, default off, through existing settings/UI owners. Off
   forbids ordinary proactive unrelated enemy acquisition; allies and local
   retaliation follow NPC-008. On permits eligible different-team acquisition.
   Suppression on either participant matters. Reevaluate on setting/relationship
   changes; a friendly-fire outcome does not automatically change a whole team.
2. Implement validated moddable eligibility/scoring/reassessment policies. Baseline
   score is max(0,R-d)+10*visible+5*untargeted_enemy. Preserve current eligible
   target on exact ties, otherwise stable ordering. Exclude self/dead/unavailable/
   stale actors. Raw geometric visibility used in ranking is distinct from
   accepted detection. Retaliation consumes attributed settled outcomes, preserving
   a hidden attacker's available clue precision rather than copying live position.
3. Use real ready LOC/MOVE geometry for sight cone/range and acoustic obstruction.
   Stock sight is a 180-degree full cone with explicit scale and strict boundaries.
   Walls/closed solid doors occlude sight; ordinary doors can pass hearing while
   walls block it. Stock hearing maintains previously established contact only,
   returns a bounded approximate area, and cannot acquire by loud actions. Preserve
   exact visual history separately. Alternate senses/noise acquisition require
   validated explicit policies, precision and concealment interaction.
4. Coordinate NPC-010 checks with explicit eligible simulation and game-time
   windows. Retain per-pair illusion results for the nominal 62.5 ms eligible
   interval; no catch-up draw storm, paused draws or query-driven checks. Apply
   current Invisibility/counter barriers and approved family precedence. Initial
   capability/illusion providers may be controlled, clearly labeled interfaces;
   do not impersonate real MAGIC. Missing required providers return unavailable.
5. Implement the missing narrow RULE-011 Stealth formula/interface as needed:
   D=trunc(d/g), remaining-hidden chance=clamp(2*floor(D*S/1024),0,100), with
   explicit native/classic scale and signed rounding. Detection uses the same
   roll's complement. Use owned RULE randomness with retained check identities;
   choose/document an explicit perception purpose/binding without perturbing
   existing generation/combat/progression/loot/quest streams. Once per pair/game
   minute; below-half-speed player rolls only on even minutes. Prior encounter
   allows fast-movement bypass only with a valid clue; cover blocks wall tracking.
   Actual player rolls report at most one Stealth use per game minute across all
   observers through CHAR's accepted intake. Reuse/bypasses/illusion-only checks
   award none; retain acknowledgement recovery without rerolling.
6. Preserve observation source, precision, age and scope. Presence has no destination.
   Fresh positional contact refreshes the default 12.5 eligible-active-second
   pursuit budget. Expiry removes active destination, not lifetime prior encounter.
   Enhanced Combat AI uses consecutive accepted visual samples and bounded
   prediction after sight loss, never hidden live movement. Use the existing
   settings owner for its approved setting as needed; no navigation or attack
   authority follows from prediction.
7. Track dungeon alert per contributor: living eligible hostile observers targeting
   the player refresh on accepted sight only. Strict expiry is more than 480 game
   minutes. One removal cannot clear other contributors or another dungeon.
   Preserve contributions across supported residency changes, with explicit scope/
   identity contracts. Existing code is a bounded LOC course, not a global WORLD/
   streaming/death/rest provider; qualify controlled scope/removal seams honestly.
   No fabricated rest interruption, kill, loot, quest or death outcomes.

Resolve routine scale, cadence, uncertainty/prediction bounds, supported schema and
provider choices within approved contracts; record explicit replaceable values and
provenance. Modding has priority over vanilla parity. Classic/DFU/project-authored
baselines are authorized; keep reference_material/, base_data_files/ and external
classic data read-only. Do not silently invent missing material gameplay rules.

## Implementation entry points and constraints

- `main_project/scripts/npc/enemy_construction.gd`: scoped construction owner,
  actor_available/encounter_activated, projections/counts, cancellation recovery.
  Preserve its late-ITEM-grant fence, retained acknowledgements and geometry/session
  retirement. No sensing service exists yet.
- `main_project/scripts/session/session_lifecycle.gd`, `session_shell.gd`:
  CORE service composition, requester gates, lifetime and owned random bindings.
- `main_project/scripts/move/actor_placement.gd`, `PLACEMENT.md`;
  `scripts/loc/dungeon_assembly.gd`, `location_assembly.gd`,
  `LOCATION_ASSEMBLY.md`, `DUNGEON_ASSEMBLY.md`, and
  `scripts/data/layout_geometry_frame.gd` under main_project:
  actual physics space/ticket/pose, bounded environment and geometry replacement.
  New narrow read-only sensory projections belong at their actual owner.
- `main_project/scripts/data/enemy_archetypes.gd`, `content/npc/`,
  `scripts/startup/provider_boundary.gd`: ordinary DATA/MOD add/replace/patch,
  provenance, validation and locked atomic publication. Extend supported policies
  through these contracts; do not hardcode owner tuning or clone whole catalogs.
- `main_project/scripts/char/actor_state.gd`, `scripts/char/README.md`:
  live actor state and practice intake; `scripts/rule/`, 
  `design_docs/development/RANDOMNESS_CONTRACT.md`: owned formulas/draws.
  The current RULE implementation has no Stealth formula; add the bounded missing
  interface rather than assuming it exists or implementing unrelated climbing.
- `main_project/scripts/time/calendar_clock.gd`, `due_work.gd`, `README.md`,
  `SCHEDULER.md`: real clocks and chronology. CORE gates simulation; no wall-clock
  timers or rendered-frame cadence may decide perception.
- `main_project/scripts/startup/settings_owner.gd` and stock settings callers:
  declared preferences, live application, persistence and failure outcomes.

CHAR owns vitals/live skill/practice; MOVE owns physical pose; LOC owns geometry;
MAGIC owns effects/protection; QUEST/FACT/LAW retain their relationships/restrictions.
Use narrow scoped projections and checked requests. UI queries do not mutate AI,
draw, refresh memory, or award practice. Retire stale callbacks/identities on
session/geometry change. Record native restore as unavailable unless its real
separate dependency is delivered; in-memory retention is not native SAVE.

## Acceptance and verification

Extend the real bounded Increment-1 course with sight/acoustic blockers and targets.
Use controlled capabilities/effects/relationships/hostile outcomes where their real
owners are pending, with actual registered actors and physics for geometric claims.
Verify success/rejection, strict boundaries, observer/scope isolation, exact retry,
partial acknowledgement recovery, duplicate/stale callbacks, pause, setting changes,
removal and retirement. Specifically cover:
- stable scoring/ties, infighting off/on, allies/quest suppression, local hidden
  retaliation without omniscience or team-wide escalation;
- sight blocked by wall/door, hearing through ordinary door only after contact,
  wall-blocked hearing, exact/approximate/presence precision;
- per-window draw counts, even-minute Stealth, cross-observer practice dedup,
  cover versus fast bypass, illusion counters without geometry bypass;
- 12.5 active-second expiry, prior encounter surviving expiry, bounded prediction
  without hidden samples, independent alert contributors and strict 480-minute
  expiry in the correct dungeon;
- invalid/missing policies/refs/providers, valid package/loose overrides, query
  purity and meaningful complete-composition startup/query cost observations.

The existing maintained selectors are `enemy-construction/enemy-construction-v1`
and affected owner selections in `main_project/tools/verify.ps1`. Baseline commands:
`./main_project/tools/verify_headless.ps1 -Suite enemy-construction -Fixture enemy-construction-v1 -ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300`
and independently `verify_rendered.ps1` with the same arguments.
There is no sensing selector yet: add/qualify its exact maintained roster rather
than claiming a nonexistent command passed. Select affected settings/session/
TIME/RULE/CHAR/MOVE/LOC/publication regressions based on actual changes. For stock
preference controls, test actual handler and live application separately from
saving, including rejection, failed save and fresh-process relaunch.

Carry forward Increment-1's versioned ledger; do not rerun unrelated whole suites,
IMP-018 exports/stock smoke, or both Windows exports by default. Broader combined
checks/exports remain at the appropriate parent checkpoint, expanding early for
concrete shared-boundary risks. Run heavy checks sequentially.

Provide a focused reproducible rendered review of accepted/rejected observations,
target changes and memory expiry with truthful settled diagnostics; neutral art is
fine. No pursuit movement or attack demonstration is required. Record exact
commands, source/input identities, controlled scope, failures/repairs, results and
deferred gates in `design_docs/development/evidence/IMP-020-INCREMENT-2-<actual-date>.md`.
Update task/progress and affected contracts. Apply standing .runs cleanup through
`RUN_ARTIFACT_CLEANUP.md`, preserving compact evidence and captures.

## Leave open

Increments 3/4 movement/doors/attack commitment; IMP-019/041 live COMBAT,
IMP-034/064 real MAGIC concealment/casting/pacification, IMP-042 door mutation,
IMP-021 corpses/loot, IMP-029 quest death, IMP-023 native NPC/equipment SAVE,
full population/rest/streaming integration, full game entry, parent acceptance
and M2. Construction spell metadata is not casting readiness. Completing this
assignment does not accept it on the user's behalf.

