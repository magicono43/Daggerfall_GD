# IMP-025 Increment 3 — Location bounds and nearby object queries

Implement the [third approved increment](../tasks/IMP-025.md#approved-exterior-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**. Use GDScript
in `main_project/`. Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
When issued, this assignment authorizes Increment 3, targeted checks and the
closing mod support review with in-scope repairs. Leave changes uncommitted.

## What the player should experience

Walk from one town into the next without changing map pixel. Status reflects
where the character actually stands. In the gap neither town is current.
Teleporting changes presence at the accepted destination. Loading there
restores the same presence without another entry. Detect Treasure points
toward a nearby nonempty pile and loses it when emptied. A spell affecting
nearby enemies acts on those eligible when the spell commits.

**Finish these connections in the ordinary game.** Wire both New Game with
the created character and Load Game through the shared WORLD implementation.
Use the existing movement, arch, arrival, Status, casting, HUD and SAVE
paths. A standalone scene, test listener or unused public API cannot establish
completion. A missing connection to an existing owner stays open.

**Test by the shortest useful route.** Start outside, a step from the boundary,
beside the arch, or near the required actors. Reuse compatible native saves.
No full PH walkthrough, `journey`, `corridor` or routine creator replay.
Fixtures can arrange inputs, local geometry and timing. Drive the behavior
being judged through real owners and normal controls. Keep setup shortcuts
out of player menus.

## Read first

The user accepted [Increment 1](../evidence/IMP-025-1-ORIGIN-2026-12-22.md)
at `c315944` and [Increment 2](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md)
at `7042318`, the clean `main` baseline reviewed on 2026-12-22. Check HEAD,
working changes and interfaces again before editing. Preserve concurrent work.
The [listed prerequisites](../DEPENDENCY_GRAPH.md#direct-task-prerequisites)
are satisfied through [M2 acceptance](../evidence/M2-ACCEPTANCE-2026-12-22.md)
and the [delivered providers](../handoffs/IMP-025-INCREMENT-2-PROMPT.md#baseline-and-authority).
Keep the M2 runner decision intact.

- Apply [WORLD-013](../../design/systems/WORLD/WORLD-013.md) and
  [WORLD-017](../../design/systems/WORLD/WORLD-017.md), both D01–03 and their
  linked approval decisions. Follow [GAD-07](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#gad-07--world-coordinates-and-placement)
  with GAD-01–04, 10 and 11. Preserve WORLD-001–004, WORLD-006 and DATA-004.
- Read the matching parts of [WORLD-012](../../design/systems/WORLD/WORLD-012.md),
  [WORLD-014](../../design/systems/WORLD/WORLD-014.md),
  [QUEST-014](../../design/systems/QUEST/QUEST-014.md) and
  [MAGIC-025](../../design/systems/MAGIC/MAGIC-025.md).
  Implement the shared context and eligibility interfaces needed here.
  Respect the later owner gates below.
- Start with [WORLD frames, residency and arrivals](../../../main_project/scripts/world/ARRIVALS.md),
  [exterior authoring](../../../main_project/content/scenarios/DUNGEON_CROSSINGS.md#bounded-exterior-areas),
  [geography inputs](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md)
  and [LOC doorway identities](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md).
  Keep `reference_material/`, `base_data_files/` and external classic files read-only.

## Implementation

Paths below start at [main_project/scripts/](../../../main_project/scripts/).
Trace callers and establish the relevant cost baselines below before editing.

### 1. Determine presence from authored bounds

- Inspect `data/exterior_areas.gd`, `data/dungeon_crossings.gd`,
  `loc/exterior_occurrence.gd` and `world/exterior_residency.gd`. The
  existing 8 m grid and town boxes describe preparation and collision demand.
  Use the published definitions and indexes where appropriate. Give ordinary
  presence an explicit authored footprint and validate optional owner areas
  separately. The preparation band, loaded buildings, a solid feature or the
  host floor confer no town membership.
- Define and document coordinate units, frame, shape, edge inclusion, precision,
  parentage, overlap selection and compatibility. Preserve existing valid
  packages. Resolve every applicable footprint from the committed point,
  including those spanning pixels. Keep host-relative authored metres,
  origin translation and geographic conversion consistent at seams. Validate
  finite bounds, stable references and deterministic precedence independent of
  load order. A single-location lookup needs an explicit rule for ambiguous
  overlaps. Distinguish valid absence, ambiguity and unavailable required data.
- Keep host, settlement, nested interior, building instance, door, visit,
  physical activation, site region and political region distinct. Retain the
  surrounding town when entering its building. Use LOC containment and the
  verified entrance when supplied. Respect a dungeon's anchored geography.
  Law, ambience and discovery areas apply only to their declared policies.
  Preserve custody, pending resets, expiry, encounter access and return mapping
  when moving among towns on one host.

### 2. Publish a coherent change and use it

- Follow `startup/startup_shell.gd` through `residency.before_step`, MOVE and
  `world/spatial_frame.gd` initialization, synchronization, shift and publication.
  Join `world/local_session.gd::placed` and `finish_boundary`, and
  `world/arrival_crossing.gd` for doors, coordinate/general teleport and Recall.
  Resolve the accepted, possibly corrected pose. A requested marker or prepared
  destination is provisional. Preserve the public source during a pending hold.
- Publish one coherent previous/current context with changed fields, scope,
  transition identity, cause and verified door when applicable. The first
  callback must see the committed position, memberships and matching frame.
  A direct A → B change has no artificial wilderness step. Deliver ordered
  exit A before entry B. Keep parent presence across a child change. Use
  committed endpoints for teleport and travel, skipping intervening places.
  No duplicate reactions on retry or reentrant reads. Initialization, load,
  activation, retirement, cancelled or failed placement and a pure rebase
  produce no live crossing. Real motion coincident with a shift counts once.
- Preserve the current `boundary_changed` doorway contract. In particular,
  `magic/career_passives.gd` subscribes to it. Check door observers, automap,
  music and rest for accidental changes. Keep a presence read available
  independently of a new event. Offer eligible entries to the discovery
  boundary. Hidden sites require authorized disclosure. Keep existing legal,
  quest and discovery facts intact.
- Connect `local_session.status_context` and `session/status_info.gd` to the
  current public location. Today the fallback uses `_state.location`, the host,
  and [the Status profile](../../../main_project/content/ui/status.json).
  Preserve overrides and the PH interior label. Use the authorized settlement
  name or appropriate public region outside towns. Keep unavailable or hidden
  information safe. Opening Status grants no knowledge. Never replace the
  durable host ID with the current town merely to change the label.

### 3. Share proximity facts between passive and immediate consumers

- WORLD provides scoped, detached observations. Bind origin, session, current
  layout, content, residency, activation, frame, requested use, metric, range,
  filters and freshness. Return stable subject identity and authorized facts.
  Distinguish valid empty, unavailable coverage and invalid or expired context.
  Query eligible live subjects across a ready seam within the chosen scope.
  Exclude other interiors, retired actors and unloaded subjects. A blocked
  line of sight is distinct from unavailable spatial data. Reads must never
  load an area, reveal a room or grant interaction or target rights.
- Use current owner inputs. Inspect `npc/enemy_construction.gd::utility_actor`,
  MOVE poses via `npc/sensing.gd`, MAGIC timed effects and soul marks,
  `local_session.utility_loot`, ITEM collection summaries and
  `combat/corpse_preparation.gd::utility_subjects`. Preserve multiple categories,
  stable order and deduplication without a target cap. Keep actor, corpse and
  pile identities distinct.
  Check death, pickup, emptying, despawn, eligibility changes, reused handles,
  unload and session replacement. No stale or duplicate subjects after rebasing.
- **Passive detection.** Route the candidate scan in
  `magic/utility_effects.gd::presentation` through WORLD. Preserve the
  [detection contract](../MAGIC_UTILITY_SOCIAL_CONTRACT.md#detection-and-illumination-consumers),
  `data/utility_rules.gd` validation
  and [shipped profiles](../../../main_project/content/magic/utility_models.json).
  Stock uses 3D distance strictly below 14 m, 100 ms eligible-gameplay refresh,
  through-wall sensing and compass direction. Enemy uses class/monster
  eligibility independent of hostility. Magic uses active magical effects.
  Treasure uses nonempty loot including ready corpses. Preserve mod tags,
  independent categories, optional sight tests, composed auras and Light.
  No disclosure of contents, effect details or hidden geometry.
- Follow `av/utility_magic.gd::refresh` and
  `session/session_shell.gd::translate_presentation`. The shell already shifts
  cached subject positions. Translate once or invalidate coherently before
  drawing. Retire incompatible observations promptly even inside a refresh
  interval. Preserve the explicit unavailable state and clear it on recovery.
  Keep passive age and refresh separate from authoritative action checks.
- **Gameplay commitment.** Use `magic/object_spells.gd::_banish` as a second
  live consumer. At initial target assignment query the current eligible set,
  including newly qualifying actors absent from passive results. Follow
  [banishment](../MAGIC_OBJECT_UTILITY_CONTRACT.md#banishment) for its own
  radius, groups, sight, protection and stable one-roll-per-eligible-actor
  order. NPC validates the removal. Keep assigned unfinished work on an exact
  retry without rerolling or widening that cast. Preserve quest protection,
  payment and absence without corpse or reward. Detection is never required
  to cast. Keep normal attack, access, visibility and sensing rules with their
  owners. No global change to combat or rest radii.

### 4. Preserve SAVE and presentation

Follow [state lifetime](../STATE_LIFETIME_POLICY.md), [native owners](../SAVE_NATIVE_OWNER_CONTRACT.md),
[capture](../SAVE_CAPTURE_FORMAT_CONTRACT.md), [preflight](../SAVE_PREFLIGHT_CONTRACT.md),
[reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md) and [completion](../SAVE_COMPLETION_CONTRACT.md).
Document each record's owner, purpose, consumers and release. Validate required
footprint and scope versions for paired and standalone assignments. Preserve
compatible legacy cases. Keep the running session on preflight refusal and use
covered CORE recovery after destructive replacement. Reconstruct membership
and query bindings from current owner state before reveal, after the saved
pose, origin and dependencies agree. Preserve active effects and supported
pending work without replay. No serialized indexes, observations, runtime
leases, entry histories or permanent deduplication sets.

Follow **Default UI fidelity** for affected Status and detection presentation.
Trace pinned DFU under `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Check `Internal/PlayerGPS.cs` location rectangles, nearby filters and flags,
`Game/DaggerfallUI.cs` Status, `Utility/MacroHelper.cs` city/region macros,
`Game/MagicAndEffects/Effects/Thaumaturgy/` Detect spells and
`Game/UserInterface/HUDCompass.cs`. Compare focused stock renders, direction,
timing, input and dismissal. Use authored footprints and project cadence in
place of DFU's blanket margin and periodic scan. Keep enhancements opt-in.

## Focused checks and performance

Use [performance guidance](../PERFORMANCE_ENGINEERING.md#local-profiling)
at architectural depth. Compare reusing the current area grid and owner reads
with maintaining a separate spatial index. Account for idle ticks, pose changes,
activation churn, passive refresh, bursts of casts, invalidation and teardown.
Keep cost proportional to relevant changes. Avoid scene or catalog scans per
frame, duplicate detector scans and unbounded caches.

**Before editing**, reuse compatible evidence or capture a matching baseline.
[Increment 2](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md#cost-and-scale) ran
Windows Godot 4.7.2 `ed1daf0bf` over `c315944`, delivered at `7042318`. Match
the project import cache, isolated fresh storage, DATA opening clock, zero
seed, 60 Hz physics, 60 FPS cap and observer settings. The stock headless
`main_project/tests/.checks/ph-crossing-headless-d2c77563d81c43a7ae5e80f1fbdc4458/origin-stock-result.json`
recorded 32 idle and 29 walking ticks averaging 2.288 and 2.983 ms. Protect
displacement and the same pile hit. Compare a populated exterior separately.
The earlier shared combat trace had one mismatch and a matching repeat.
Keep that limitation if citing it.

Use the relevant PowerShell selectors below from the repository root. Smoke
test prerequisites first. Stop dependent assertions if setup fails. Keep or
add short selectable stages alongside existing assertions.

```powershell
$cross = './main_project/tools/verify_ph_crossing.ps1'
& $cross -Mode headless -Focus origin-stock
& ./main_project/tools/verify_magic_utility.ps1 -Mode headless -Stage crowd
& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage banishment
& ./main_project/tools/verify_ph_status.ps1 -Mode headless -Stage logic
# Compatible retained writers. These selectors read copies of the exterior.
$headlessWriter = 'main_project/tests/.checks/ph-crossing-headless-dd97a17f9a384b37805317c07c1fb4b6'
$renderedWriter = 'main_project/tests/.checks/ph-crossing-rendered-51a626f4d42d4a7f84e581ea5cb7fea7'
& $cross -Mode headless -Focus area-routes -ReadRun $headlessWriter
& $cross -Mode rendered -Focus origin-view -ReadRun $renderedWriter -EdgeDelayMilliseconds 1300
```

- [Crowd](../../../main_project/tests/magic_utility_cases.gd) measures 100
  presentation reads after a real Detect Enemy cast. Compare before/after
  `crowd-result.json` under each printed `main_project/tests/.runs/magic-utility-headless-<id>`.
  Record elapsed time, actual population, correct subjects and DATA builds.
  Check no detector versus active, refresh latency and one growth case.
  Verify fresh action selection separately from cached lookup time.
  If shipped DATA domains, resources or counts change, run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
  reconcile the inventory and repeat after corrections.
- [Exterior cases](../../../main_project/tests/exterior_area_cases.gd)
  already supply west/east Twin Falls in pixel [109,158], an independent rock,
  controlled delay and real movement and teleport. The original writers and
  fresh readers passed 78/73 checks headless and 81/84 rendered for residency.
  They predate the new membership rules. If incompatible, use `-Focus origin-areas`
  in the affected mode to create a new writer. Use a task-owned root for
  `-Focus outside -ReadRun`, which writes into that directory. Extend the
  short reader for new checks. Reuse unaffected [created-exit evidence](../evidence/IMP-025-2-RESIDENCY-2026-12-22.md#focused-checks).

### Demonstrate the result

1. Walk across both bounds and the gap. Check Status via its actual binding,
   stable IDs despite duplicate names, optional owner areas, a direct shared
   edge, overlap after reorder, a cross-pixel footprint and the same edge
   during rebase. Extend the controlled geography setup in
   [the origin cases](../../../main_project/tests/world_origin_cases.gd) for
   the pixel seam. Keep stock single-pixel authoring safeguards intact.
   Assert exact boundary behavior and coherent callback reads. Use controlled
   LOC containment for an unavailable building transition.
2. Check pending, denied, corrected and successful arrivals. Teleport across
   a third site with no intermediate entry. Check one exit before one entry,
   repeated delivery, hidden versus eligible disclosure, and no false event on
   unload, delayed completion or load. Keep the PH visit and real arch working.
3. Cast stock detectors with live loot and actors. Check just below, at and
   above 14 m, stacked floors, a wall, adjacent ready coverage, other interiors,
   empty versus unavailable, pickup, death, effects ending and reactivation.
   A marker through a wall cannot authorize a hit. Change eligibility between
   refresh and [real banishment](../../../main_project/tests/magic_object_cases.gd).
   Prove newly eligible inclusion, stale exclusion, deterministic single
   settlement and retry. Check duplicate categories and representation cleanup.
4. Save at an edge with a supported active detector, restore outdoors in a
   fresh process and verify presence, rebuilt indicators and no entry replay.
   Reject incompatible required mappings before replacement. Run independent
   focused headless and rendered checks with separate roots. Supply a brief
   human route starting at the tested edge, including Status and a pile.
   Isolate failures, batch fixes and repeat affected checks only.

## Delivery and remaining gates

The dry host proves the bounded integration. Use controlled inputs for absent
providers and record exactly where those checks stop. Leave wider context, discovery and
map persistence with [IMP-026](../tasks/IMP-026.md), real terrain windows and
seams with [IMP-057](../tasks/IMP-057.md), civilians with IMP-027 and wider
Recall with IMP-040. No new building traversal, travel system, LAW or QUEST
implementation. Identify the real joins still due, including hidden discovery
and nested entry. Preserve the current bounded host and placement guards.

Update the task, affected contracts and compact evidence. Map the parent
criteria to accepted, newly demonstrated and still outstanding work. Record
changes, build and input identities, results, prior evidence reused and why,
costs, remaining risks and [cleanup](../RUN_ARTIFACT_CLEANUP.md) of exact
task-owned roots only. Leave Increment 3 and IMP-025 acceptance to the user.
M3 stays open. PH-25, comprehensive checkpoints, broad sweeps and Windows
debug/release exports remain **deferred, awaiting explicit user instruction
and authorization**. No commit or push.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Fix in-scope findings and repeat the affected checks before reporting.

- Trace shipped definitions, ordered installed packages and later captured loose
  edits through validation, atomic publication, content locking and actual
  consumers. Move one footprint and an independent optional area. Demonstrate
  the changed crossing and Status result while the other site, doors, placement,
  custody and unrelated policies retain their identities.
- Exercise validated scope, eligibility, category/tag, range, passive freshness,
  sensing and disclosure changes through a real cast. Verify a changed indicator
  and current action validation. Keep owner authority, through-wall targeting
  restrictions and hidden information intact.
- Reject invalid bounds, unresolved overlaps, stale references and unsafe
  profiles without partial publication. Attribute the broken field to its
  provider, preserve later unrelated valid edits during recovery and verify
  SAVE compatibility. Document minimal working examples, units and limits.
  End with findings by impact, fixes, consumer evidence, rechecks and open risks.
