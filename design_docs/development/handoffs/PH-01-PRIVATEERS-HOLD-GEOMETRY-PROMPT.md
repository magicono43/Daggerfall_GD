# PH-01 assignment — Privateer's Hold source register and geometry entry

Work in `C:\Godot\Projects\Daggerfall_GD` using Godot **4.7.2**.
Issuing this file as the implementation prompt authorizes the PH-01 scope below,
including necessary focused changes to existing frameworks and proportionate
checks. Preparation alone starts no implementation, agent/chat, runtime test or
export. Leave changes uncommitted for the user's GitHub Desktop workflow.

## Objective and current user direction

Begin the full Privateer's Hold recreation through a source/route register and
an **initial playable five-block geometry composition using the ordinary entry
vehicle already used by Start M2 Encounter**. This is an implementation assignment,
not merely another source investigation or a new isolated feature demo.

The user accepts P5 and considers the Persistent Playable Build Plan complete,
but wants a better/full dungeon vertical slice before progressing toward M3.
This PH-01 assignment refines the original source-register-only review item: it
also authorizes the initial geometry integration needed to inspect the result
in ordinary play. It consumes part of PH-02's foundation; do not claim all PH-02
traversal/connection qualification, working doors, full dungeon readiness or M3.

## How to treat M2 and judge this increment

**The user is now steering this vertical slice by feel, increment by increment.
Mostly ignore the M2 requirements/checklists as written for this work.** M2 and
the old bounded room/rat plan are historical context and sources of reusable
implementation, not the definition of this increment's scope or completion.

This prompt and the user's current feedback control what to build. Deliver a
concrete geometry experience the user can inspect and react to; the user decides
whether it feels satisfactory and what to tackle next. Do not turn old M2
acceptance rows, formal milestone gates, rat-specific tests, or unreported
checklist items into prerequisites or a reason to stop PH-01. Do not preserve the
old encounter or spend this increment restoring its full feature loop merely to
make those old requirements pass. No new M2 scope-exception approval is needed
for the replacement and framework changes already authorized here.

Reuse the established technical methods because they help produce a cohesive
game, while changing obsolete room-test assumptions where needed. Apply focused
checks for the work actually changed, describe real limitations honestly, and
keep owner/data/lifetime boundaries sound. This does not mean reporting a failed
check as passing or disguising missing functionality. Comprehensive checks and
exports remain separately authorized work, not an automatic end-of-increment gate.

The user's specific directions are:

- **Reuse the same title/main-scene/session entry path.** It may retain the
  current entry label or use clear geometry-review wording. A new special launcher
  must not become the only way to inspect the dungeon.
- **You may replace the current room-test composition completely.** Keep the
  ordinary entry infrastructure, but remove/retire the authored rat, its loot,
  scene instances and obsolete room-only scaffolding if useful. You do not have
  to keep the rat, the former room setup or its exact fixture behavior. “Fresh”
  means a fresh dungeon composition built through the established systems.
- **Reuse and extend earlier implementations.** Start with the delivered DATA
  import/publication, LOC assembly/markers, MOVE placement/ground control,
  CORE entry/gates, and AV material/view/audio consumers. Adapt those systems
  where this real dungeon exposes a limitation. Do not construct a parallel
  dungeon importer, coordinate conversion, geometry/session owner or hardcoded
  Privateer's Hold scene just because the existing code needs a focused change.
- **Operating doors can wait.** No lockpicking, bashing, secret-door operation,
  door AI, lever/lift execution or IMP-042 implementation is required here.
  Preserve their source identities and metadata for later work.
- **Some blocks/regions are intentionally disconnected from the main dungeon.**
  Disconnection alone is not a bug or a failed acceptance criterion. Preserve
  the intended source placement and separate components; do not move blocks,
  invent connectors, carve passages or require one fully connected graph.

These directions supersede narrower interpretations of PH-01 in the earlier
review draft. They authorize routine implementation choices within this scope;
do not stop to request separate permission just to remove the rat or modify a
room-specific validator. A concrete gameplay/architecture conflict still follows
AGENTS.md's clarification rule.

## Required reading and delivered foundations

Read root `AGENTS.md` and `.agents/skills/implement-increment/SKILL.md`. State
reliable start/end times in EST and a scope-based estimate. Use the current
state-lifetime and targeted verification policies.

Read these current scope/evidence roots:

- [Recreation review list](../PRIVATEERS_HOLD_RECREATION_REVIEW.md), PH-01/02 and
  the current user-scope note; [unfinished dependency matrix](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
- [Source assessment](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.md) and
  [numeric inventory](../evidence/PRIVATEERS-HOLD-ASSESSMENT-2026-12-03.inventory.json).
  They are source observations, not proof of full geometry/traversal readiness.
- [IMP-010](../tasks/IMP-010.md), [IMP-061](../tasks/IMP-061.md) and
  [IMP-013](../tasks/IMP-013.md); read their applicable approved DATA/LOC/
  placement specifications. In particular, LOC-009 preserves deliberate
  separation and validates **intended** traversable connections.
- Relevant placement/ground and presentation interfaces in
  [IMP-012](../tasks/IMP-012.md) and [IMP-024](../tasks/IMP-024.md).
- [IMP-061 acceptance](../evidence/IMP-061-ACCEPTANCE-2026-11-23.md),
  [IMP-013 acceptance](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md),
  [IMP-024 world-presentation acceptance](../evidence/IMP-024-INCREMENT-1-ACCEPTANCE-2026-12-01.md)
  and [P5/playable-plan acceptance](../evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md).
  Earlier component work is delivered in its recorded scope; reuse it rather
  than reopening entire Implementations. Full Privateer's Hold connections and
  later gameplay owners remain unfinished integrations.
- Approved GAD-01/03/07/11 decisions in
  [ARCHITECTURAL_DECISIONS](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md);
  GAD-04/current SAVE contracts if the native path is affected.
  [STATE_LIFETIME_POLICY](../STATE_LIFETIME_POLICY.md) controls retained work.

The full later IMP-025/033/041/042 implementations are **not prerequisites for
this geometry-only contribution**. Do not turn deferred doors, population or
exterior traversal into reasons to delay the source/geometry work. Missing real
providers must still be reported truthfully where those capabilities are exposed.

Preparation HEAD: `7c0986bc3f709f9d15aa18620f51283aa0e316b2`, initially clean.
Inspect actual HEAD/status and preserve later user changes. Do not commit, push,
switch branches, merge/rebase or alter remotes.

## Existing methods and useful entry points

Inspect the implementation and callers, not only the older prose descriptions.
Useful current paths, relative to the repository root:

| Responsibility | Existing implementation /contract |
| --- | --- |
| Normal boot and title action | `main_project/project.godot`, `scenes/startup.tscn`, `scripts/startup/startup_shell.gd`, `scripts/session/session_shell.gd` (`start_m2`) |
| Fresh entry composition and readiness | `main_project/scripts/session/m2_entry_provider.gd`, `scripts/session/native_local_provider.gd`, `scripts/session/native_local_motion.gd`, CORE lifecycle and shell fresh-entry handoff |
| Explicit authored scenario/requirements | `main_project/scripts/data/m2_scenarios.gd`; `main_project/content/scenarios/m2.json`, `content/scenarios/m2_melee.json`, `content/scenarios/m2_layout.json`, `content/scenarios/m2_resources.json` |
| Existing rat-specific composition to retire/adapt if chosen | `main_project/content/npc/m2_encounter.json`, `scripts/session/m2_encounter_facts.gd`; check actual consumers before removing files |
| DATA source identities and layouts | `main_project/scripts/data/layout_inputs.gd`, `scripts/data/layout_formats.gd`, `scripts/data/layout_geometry_frame.gd`; `content/layouts/profile.json`, `content/layouts/PROVENANCE.md`, `content/layouts/dungeon_assembly.json`, `content/layouts/dungeon_arrivals.json` |
| Shared LOC block staging/commit/query | `main_project/scripts/loc/dungeon_assembly.gd`, `scripts/loc/dungeon_geometry.gd`, `scripts/loc/dungeon_materials.gd`, `scripts/loc/dungeon_markers.gd`; [assembly contract](../../../main_project/scripts/loc/DUNGEON_ASSEMBLY.md), [marker contract](../../../main_project/scripts/loc/DUNGEON_MARKERS.md) |
| Actual actor placement and walking | `main_project/scripts/move/actor_placement.gd` and the shell's ground/MOVE owner bindings |
| Existing world/view/audio consumers | `main_project/scripts/av/world_materials.gd`, `scripts/av/world_billboards.gd`, `scripts/data/world_presentation.gd`, `scripts/av/view_composition.gd`, `scripts/av/local_audio.gd`; [world presentation](../../../main_project/scripts/av/WORLD_PRESENTATION.md), [view composition](../../../main_project/scripts/av/VIEW_COMPOSITION.md) |
| Source-only inspection support | `main_project/tools/observe_privateers_hold.py`; `main_project/tests/dungeon_cases.gd`, `main_project/tests/dungeon_marker_cases.gd`, `main_project/tests/dungeon_fixture_geometry.gd` as relevant existing patterns |

Paths beginning with `scripts/`, `content/` or `scenes/` within a table cell refer
to `main_project/`; Godot `res://` starts there, not at the repository root.

**Known room-test constraint:** `scripts/data/m2_scenarios.gd` currently requires exactly one
opponent for `m2-melee-room`; entry/native-capability selection also distinguishes
that case from the walking scenario. Removing the rat is therefore more than
deleting a JSON entry. You may make the focused schema/selection/provider changes
needed for an explicit geometry-only composition. Keep typed validation and actual
owner readiness; do not preserve a fake opponent or disable shared validation.
Do not silently reuse a melee-required capability after removing its required
owners. Update the intended scenario/native identity and affected consumers
coherently, without an old-save migration project.

## Authorized deliverables

### 1. Source/region/route register

Reuse the pinned source identities for location `packs/classic#place-04310`
(region17 /ordinal179 /location ID50049 /map ID187853213). Its placements are:

| Placement | Block | Native grid |
| --- | --- | --- |
| placement-00001 | S0000999.RDB /block-1094 | (0,0) |
| placement-00002 | B0000009.RDB /block-0917 | (−1,0) |
| placement-00003 | B0000006.RDB /block-0914 | (0,−1) |
| placement-00004 | B0000003.RDB /block-0911 | (1,0) |
| placement-00005 | B0000012.RDB /block-0920 | (0,1) |

Record stable labels/references for recognizable regions, intended connections,
separate components, entrance/exit candidates, deferred door/mechanism records
and population/treasure markers. Labels aid review; they must not replace source
identities or become another gameplay authority. Clearly distinguish actual
walked routes, intended routes blocked by deferred owners, survey-only viewpoints
and deliberately disconnected/non-player regions.

Do not infer connectivity from block-grid adjacency. Disconnected content is
preserved and classified, not automatically “repaired.” Validate an edge only
where it is an intended/declared connection. A malformed required edge, missing
required resource or actual unintended seam remains a genuine defect; absence
of an edge between intentionally separate regions is not one.

Use the prior inventory as a baseline: 365 model instances /137 unique model
selectors, 186 flats and 71 source light records across five placements. Inventory
is not an instruction to activate all markers or instantiate 71 dynamic lights.
Preserve 25 fixed/17 random enemy markers and eight treasure markers as data;
spawning those populations/loot is later work. Keep unknown action27 explicitly
non-executing with its original parameters, target and provenance. Preserve known
actions, links and exceptional-axis annotations without executing guessed behavior.

### 2. Initial five-block geometry through the existing entry

Publish/select the full source placement composition using normal DATA → LOC
preparation and existing CORE/MOVE readiness. Reuse classic decoders, resource
registration and actual materials/textures/billboards. Qualify newly required
model/texture selectors rather than assuming the old central-only resource
manifest covers them.

Preserve the approved single geometry conversion:
`dungeon-geometry-metres-v1`, 0.025 metre/classic layout unit, 2,048 units /51.2 m
per block side, with existing point/normal/rotation/winding rules. Do not copy
Unity world vectors or introduce another scale/floor-snap conversion.

Stage and validate before coherent activation. A failed/stale candidate must not
replace current geometry, leak staging nodes or release another requester's hold.
Use actual capsule support/clearance at the opening and any chosen review landing;
no unvalidated teleport/position assignment. Keep the documented authorized DFU
north-facing baseline without claiming original-executable facing verification.

Retain normal walk/look, camera/HUD, pause/settings, return-to-title and re-entry
through existing owners. The goal is a useful ordinary-entry geometry review,
including views of separate components where appropriate, not a promise that
every imported region is reachable on foot from the main cave.

### 3. Defer operating doors without losing future bindings

Door/action records remain identified and available for later PH-03–06. They may
remain static/closed and be listed as deferred. If they obstruct useful geometry
inspection, an explicitly labelled temporary **geometry-review** policy may omit
door-leaf rendering/collision or provide checked survey landings through existing
placement interfaces. Keep those choices scoped/replaceable and retain original
record identities; do not represent omitted/open-looking leaves as real unlocked
doors or executed actions. Do not add global noclip, indiscriminately remove
structural walls, or falsify a required connection's validation.

A door-blocked path or inactive lift is an explicitly deferred route, not evidence
that disconnected blocks must be moved together. Secret-door logic, locks,
bashing, lever chains, lift motion and exterior exit operation stay pending.
The source register can identify them without requiring their implementation.

### 4. Focused framework corrections and cohesive reuse

You may alter existing schemas/adapters/assembly/entry/view/placement code where
necessary to express this composition correctly. Keep each change at its owning
boundary, useful beyond this dungeon, with concrete current consumers. For
example, a reusable explicit scenario requirement or disconnected-layout rule is
appropriate; a new parallel importer or `if PrivateersHold` bypass in a domain
owner is not. Do not invent a speculative dungeon framework for future needs.

Preserve validated shipped→MOD→loose precedence, stable source/placement/record
identities, deterministic publication, guarded corrections, content locking and
failure recovery. Ordinary source/correction choices may use classic/DFU data
under standing policy; record provenance/licensing and intentional differences.
External classic data, `base_data_files/` and all `reference_material/` stay
read-only. No native adapter/toolchain replacement is requested.

## State, SAVE and intentional retirement of old scaffolding

Do not retain the rat or obsolete test-room state solely to satisfy old tests.
You may update/retire fixtures that assert the intentionally removed composition,
while preserving generic owner behavior and unrelated user work. Historical P1–P5
acceptance/evidence remains intact; it describes the accepted earlier composition.

Keep current supported save/preview/settings services where their real providers
still apply and they are useful to this geometry increment. They are not a demand
to recreate the whole M2 loop: old M2-specific controls may be adapted or disabled
clearly rather than making unrelated restoration work consume the increment.
A changed layout/scenario must carry truthful content/capability
identity. Check any retained ordinary save/load controls against a fresh generation
of the chosen composition; do not expose a successful save that omits a required
owner. If a new phase/capability is unsupported, gate that exact boundary visibly
and record it. PH-20's later population/door/effect/full-dungeon native qualification
is not required here. Do not add migrations or resurrect history-based tests.

For every new/changed record state its owner, purpose, required consumers and
release condition. DATA owns definitions, LOC geometry/bindings, MOVE physical
pose/support, CORE session/gates, AV presentation and SAVE owner snapshots.
Preparation/correction/survey work lives only until its actual delivery/cancel/
retirement boundary. Current scene bindings and useful source metadata have
their existing lifetimes. No cumulative action receipts/dedup journals.

## Acceptance and proportionate verification

Deliver maintained focused checks and a short ordinary-play review route:

1. Normal project startup/title action reaches the chosen PH geometry composition
   through existing CORE/DATA/LOC/MOVE, with real textures and a valid player pose.
   No special fixture is required for the human review.
2. All five source placements/identities and selected resources are represented;
   a removed rat stays removed. Counts/roles are explainable against the pinned
   inventory, including deliberately omitted review-only door leaves.
3. Show representative main-region and separate-component captures, source-aware
   labels/coordinates and an explicit connection/deferred-route register. Do not
   assert “all blocks connected” or “all regions reachable from spawn.”
4. Verify actual support/collision, intended seams and frame/UV/winding behavior
   for the changed scope. A declared bad required edge/resource rejects. An
   intentional disconnected component succeeds as a valid layout condition.
5. Check stale/cancelled preparation, return-to-title/re-entry and removal of old
   geometry/rat/audio/callbacks. Repeated entry must not duplicate nodes or binding
   state. Reuse the useful pause/view/settings behavior; check retained save/load/
   preview controls if present and state the current supported boundary. Do not
   add those controls solely to satisfy old M2 requirements.
6. Assess changed startup/assembly/query cost with the actual five-block composition
   and normal adapter set. Record observed time/memory where useful; no invented
   performance budget, whole-catalog copying or broad benchmark matrix.

Use independent headless and rendered commands for this focused scope, disposable
storage and controlled inputs. Reuse maintained fixture patterns and add a narrow
PH-01 selection/runner if needed. Check current commands before copying them.
Existing rat-specific `-Custody`/`-LocalPresentation` courses are not mandatory
wholesale regressions when their composition is deliberately replaced; preserve
the relevant generic boundary checks in an appropriate successor fixture.

Use `main_project/tests/.checks/` for new outputs. Do not inspect/inventory `.runs`.
Some older dungeon/view launchers still target `.runs`; adapt a scoped output path
before using them and do not launch their broad matrices. The read-only observer
is available for a genuinely needed fresh source observation, with an explicit
new absolute output under `.checks/`; unchanged pinned observations may be reused
with source/freshness checks instead of repeating expensive preparation.

Comprehensive dungeon/project checkpoints, corpus sweeps, broad integration/
regression/stress/performance/platform matrices and Windows debug/release exports
are **deferred, awaiting explicit user instruction and authorization for their
specific scope**. This implementation prompt does not authorize them. Do not
split or rename a broad matrix to evade that boundary.

## Completion package

Provide changed files, concise implementation/reuse decisions, source/region/route
register, the exact geometry-review policy, representative captures and an ordinary
title-entry review checklist. Record independent focused results, source/engine
identity, intentional disconnected components, deferred doors/routes/native states,
remaining PH-02 work and any real blockers. Update PH-01/PH-02 progress in the
review/dependency documents. Give the user a short feel-based review checklist
and a useful stopping point for this increment, without imposing a formal M2
acceptance ceremony or claiming unrelated later work complete.

Keep reports/logs/captures and compact unique inputs; remove understood inactive
reproducible payloads under the cleanup policy, using exact safe paths and activity/
evidence checks. No full copied build is needed for the review. Leave changes
uncommitted and report reliable actual end time in EST. User review/acceptance,
later dungeon systems, full vertical-slice satisfaction and M3 remain separate.
