# PH-21 — Privateer’s Hold exterior landing, exit, return and reset

Work in `C:\Godot\Projects\Daggerfall_GD`, Windows, Godot **4.7.2**.
**Implement the round trip, measure its cost, then review mod support, fix
findings and retest.** Start at **Explore Privateer's Hold**. Walk to the
real exit, activate it, emerge outside at the correct entrance, walk around,
turn back and enter the same dungeon in the same session. Make that entrance
usable by the eventual wider world through the same production interface.

## Scope and authority

This assignment, when issued, covers [PH-21](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#continuation-usability-and-acceptance)
and the necessary bounded pieces of [IMP-025](../tasks/IMP-025.md) and
PH-20. Use a **real, bounded exterior around the PH entrance**. Provide
source-backed terrain or ground, collision, recognizable scenery, outdoor
presentation and enough space to approach the entrance from different angles.
Keep the edge safe for walking, jumping, climbing and magical movement. Make
the temporary extent explicit and replaceable. A title return, result screen,
debug teleport or generic test platform cannot satisfy this assignment.

Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI fidelity,
read-only sources, performance, state lifetime, verification and Git. Use
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Prepared on 2026-12-20 at `1f88ccb`. Recheck HEAD, local edits, current
contracts and callers before coding. Preserve user work and saves.

* Read the [dependency notes](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md#best-places-to-jump-next)
  and IMP-025’s linked WORLD specs. IMP-010/012/013/020/061 have scoped
  acceptance. [IMP-024](../tasks/IMP-024.md) supplies playable presentation,
  with parent and joint checks open. Whole IMP-025 is planning READY and
  marked not dispatchable. This PH assignment leaves that status intact.
  Qualify the actual missing PH bindings and providers here. Where real
  prerequisites are absent, implement the necessary bounded part under the
  approved owners. Surface a material design conflict with concrete options.
* Apply [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md) and
  [GAD-01–07, 10–12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md).
  Follow [MOVE-026](../../design/systems/MOVE/MOVE-026.md), [MOVE-027](../../design/systems/MOVE/MOVE-027.md),
  [LOC-011](../../design/systems/LOC/LOC-011.md), [LOC-013](../../design/systems/LOC/LOC-013.md),
  [LOC-014](../../design/systems/LOC/LOC-014.md) and [LOC-020](../../design/systems/LOC/LOC-020.md).
  Consult LOC-003/009/015–019, MOVE-018–020/022, WORLD-007/018,
  ITEM-022 and COMBAT-021 at their affected boundaries.
* Leave the streaming radius, world partitioning and terrain technology
  open. Full [IMP-057](../tasks/IMP-057.md) terrain and seams,
  [IMP-026](../tasks/IMP-026.md) world maps, travel, weather simulation,
  new enemy or loot families, campaign quests and the M3 opening remain
  separate. Preserve working dungeon features throughout.

## 1. Prove both ends before building the transition

Capture the section 4 baseline before editing. Check source and live
geometry early. Build a small repeatable check for hit surfaces and both
capsule landings before relying on a long playthrough.

* Trace [PH-EXIT-01](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md#deferred-doors-mechanisms-exit-and-markers)
  at `placement-00001/record-00172`, model 70300 EXT. Verify the visible arch,
  actual static plane, transforms, normal, reach, occlusion and adjacent
  surfaces. Distinguish static traversal from animated doors, nearby walls,
  attack/bashing and other interaction targets.
* Resolve site `packs/classic#place-04310`. [The source comparison](../evidence/PH-LEVEL-ONE-POPULATION-2026-12-19.md)
  distinguishes exterior key 50049 from dungeon LocationId 50050.
  [PH layout](../../../main_project/content/scenarios/ph_geometry_layout.json)
  links to exterior `placement-00000` with a **blank record**. Identify
  and qualify the actual RMB entrance and outside landing. The
  [assembly example](../../../main_project/scripts/loc/LOCATION_ASSEMBLY.md)
  covers a different site. Reuse [doorway guards](../../../main_project/scripts/loc/LOCATION_DOORWAYS.md)
  and [marker tickets](../../../main_project/scripts/loc/DUNGEON_MARKERS.md).
  Validate effective source hashes, plane, placement and return links.
* Keep the initial north-facing cave `new-game-opening` (199/8, record-00216).
  Ordinary return uses **Start** (199/10, record-00118), close to the arch.
  [That anchor failed an earlier capsule probe](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md#review-landings-and-actual-route-status).
  Reproduce on current geometry. Test exact pose first, then only permitted
  local corrections with swept clearance, support, headroom and facing.
  Resolve any genuine source mismatch with a guarded, replaceable correction
  and evidence. Never substitute a survey, cave, arbitrary door or origin.

Trace read-only DFU 1.1.1 under
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
Check `Game/PlayerActivate.cs` (release, static door, 3.2 m reach,
`youAreTooFarAway`), `Game/PlayerEnterExit.cs` (TransitionDungeonExterior,
TransitionDungeonInterior and StartDungeonInterior), `Terrain/StreamingWorld.cs`
(PositionPlayerToDungeonExit), `Utility/RMBLayout.cs`, `Utility/RDBLayout.cs`,
`Game/Automap.cs` and `Game/FadeBehaviour.cs`. Compare outward offset and facing,
return orientation, black frame and fade (outside 0.7 s or 1.5 s on first
initialization, inside 0.5 s). Check actual strings, cues and dismissal.
Ordinary exit needs no confirmation. Only if the owned-cart option
applies, follow [MOVE-022](../../design/systems/MOVE/MOVE-022.md#dungeon-wagon-access)
including Cancel, revalidating the original exit and ownership. DFU uses
TEXT.RSC 38. Do not fabricate a cart. Record provenance, licensing and
intentional differences. Approved rules govern reset and recovery.

## 2. Give WORLD a reusable arrival contract

Before coding, trace both directions and compare extending the current
local preparation path with factoring out destination preparation behind
WORLD. Document the smallest safe choice, including peak cost of staging.
Keep one production path for immediate and delayed destinations
([WORLD-003](../../design/systems/WORLD/WORLD-003.md)). Describe the actual
request, readiness results, cancellation, commit, failure and retirement
interfaces with an example of how a future streaming provider plugs in.

* PH supplies data. A caller submits the source site, doorway and intent.
  Resolve destination and return link from validated definitions. Separate the site,
  layout, placement, door, marker, visit and transient residency. Never key
  a site solely by pixel, scene object or array index. No PH special cases
  in shared gameplay. Allow another world provider to prepare the destination
  without rewriting activation, commit, SAVE or reset.
* WORLD resolves [geography](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md),
  active origin, residency, bounds and visit. Use versioned conversion
  and `data/layout_geometry_frame.gd` where applicable. Preserve subpixel
  exterior position and the indoor site anchor. LOC provides resolved
  layouts, guarded hits, geometry and anchors. MOVE owns the local pose.
  Keep durable positions independent of scene origin. Match operation,
  session, content, assignment and frame at publication. A changed origin
  alone causes no movement, fall, discovery or arrival.
* CORE permits one active crossing. Consume input, own suspension and save
  gates, keep unrelated modal/focus gates, allow cancellation and bounded
  recovery. Loading adds zero game time or catch-up debt. Check source,
  permissions and target again at commit. Require ready collision and
  gameplay in the immediate surroundings, validated placement and required
  owner state. Publish destination and pose together before notifying
  consumers. Deliver required reactions exactly once. Only committed
  crossings publish boundary changes. A load restores presence without
  replaying entry. Clear stale impulses, camera interpolation and input
  on traversal. Preserve valid effects and player state.
* Keep the valid source recoverable until success. On failure resume it
  unchanged. If recovery is genuinely impossible, retain the CORE hold
  and surface explicit recovery. Ignore superseded callbacks. Prevent
  queued clicks, double exits and old activations after reload. Retire
  obsolete target leases, simulation, bodies, projectiles, automap views,
  music, lights and audio through their owners. Respect unresolved work.
  Rebind outdoor/indoor HUD, movement, rest, status and presentation
  from committed context. Check disabled actions for honest feedback.

Trace these current seams under `main_project/scripts/` before changing them.

* `session/session_shell.gd` → `move/world_interaction.gd` (`edge`, `target`,
  `_activate`) → `world/local_session.gd` (`interaction_access`).
* `session/session_lifecycle.gd` (`layout_request_current`, `layout_activation_session`),
  `loc/location_assembly.gd`, `loc/dungeon_assembly.gd` (activate retires
  the previous root), `move/placement_authority.gd` (`_commit`). Give live
  transitions scoped authority without weakening fresh-entry or load checks.
* `session/m2_entry_provider.gd` (`_initialize_m2`), `world/dungeon_population.gd`,
  `world/dungeon_treasure.gd` and `world/ground_piles.gd`. Factor visit
  preparation behind checked fresh-entry and return requests. Never rerun character creation,
  starter grants, tutorial, initial spellbook or new-session seeding.
* `session/native_local_provider.gd`, `world/local_session.gd` (`_validate_context`,
  `save_validate_links`), `loc/automap.gd` and `loc/automap_memory.gd`.
  An exterior area tag or stored reset flag alone proves no working transition.

## 3. Commit reset only on successful return

| Boundary | Required stock behavior |
| --- | --- |
| Failed exit, internal movement or native load inside | Same visit, contents, actors, mechanisms and map highlights. |
| Committed departure | Mark reset due for that site. Preserve the durable facts needed until disposition. Release live indoor resources and current highlights. Future committed departure sources such as teleport should use this same hook. |
| Outside save/load, failed or cancelled re-entry | Preserve exterior pose and pending reset. No consumed reset, deletion, partial spawn or rerolled retry. |
| Successful re-entry | Commit one new visit and owner dispositions together. Consume the due reset once. Repeated trips remain safe. |

* Stage protected claims first. Preserve player identity, equipment and
  possessions, gold, progression, vitals, active effects and applicable
  cooldowns. Apply [population](../DUNGEON_POPULATION_CONTRACT.md),
  [treasure](../DUNGEON_TREASURE_CONTRACT.md) and
  [mechanism](../../../main_project/scripts/loc/MECHANISMS.md) fresh policies.
  Retire transient rest encounters. Refresh ordinary enemies, loot, doors,
  locks, failed picks, switches and lift. Retire ordinary corpses, their
  ordinary contents and abandoned dungeon drops. No invented kills, credits
  or pickups. Keep outdoor drops separate under WORLD-007. Check protection
  per item, including mixed piles.
* Use current level, resolved selection preference and visit inputs. Cover
  return after leveling with the supported roster and document its limits.
  A valid classic roll may repeat a species. Preserve assigned decisions,
  including empty results, for retries of the same pending work. Exhausted
  required slots fail preparation. Leave exhausted optional slots empty. Ensure
  renewed source identities cannot collide with previously acquired items.
* Preserve quest assignments, deaths and recoverable items. Resolve supported
  retention through owner checks. Refuse unsupported required claims safely.
  Use controlled claims for unavailable QUEST integrations and name the real
  joint check still pending. Preserve [automap](../../../main_project/scripts/loc/AUTOMAP.md)
  knowledge and notes while starting fresh visit highlights and the actual
  arrival cue. Keep discovery separate from residency.
* Apply [state lifetime](../STATE_LIFETIME_POLICY.md),
  [native ownership](../SAVE_NATIVE_OWNER_CONTRACT.md) and
  [reconstruction](../SAVE_RECONSTRUCTION_CONTRACT.md). Block unresolved
  captures. Persist settled state on both sides, including dormant knowledge,
  relevant disposition obligations and reset eligibility. Preflight changed
  required bindings before replacement. Restore pose against ready geometry
  without replaying entry. Document format and compatibility limits. Retain
  no per-crossing history. Track each temporary record’s consumer and release.

## 4. Measure and verify

Treat this as architectural work. Use [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling)
and [review-performance](../../../.agents/skills/review-performance/SKILL.md)
from design onward. Record the call frequency, growth factors and useful
result. Keep per-frame targeting local to the active geometry. Avoid
whole-world scans, background dungeon simulation and duplicate preparations.
Define invalidation, cancellation and release for any cache or staged work.

* **Before editing**, establish a current stock entry control with
  `& ./main_project/tools/profile_launch.ps1 -Mode rendered -Stage pair -CapturePerformance`.
  Repeat once after relevant changes. Record both exact printed roots,
  build, zero seed, same input, 60 FPS cap and capture. Compare setup/cache
  miss with setup and saved settings/cache hit with saved settings. Check
  the Explore button reaches the correct cave, playable HUD and first draw.
  Use `main_project/tools/compare_performance.ps1` offline with
  `-Baseline` and `-Candidate` pointing to corresponding `fresh-profile.json`
  or `saved-profile.json` files. Population’s `-BaselineRun` takes a trace
  directory and does not apply here. [Earlier entry timings](../evidence/PH-ENTRY-PERFORMANCE-2026-12-12.md)
  (`launch-audit-rendered-be4fe817ee354f3d9aabb0caefb48dbe`) provide historical context only.
* Measure new work separately on the full five-block, 42-slot, eight-pile
  composition. Compare ordinary idle/approach, first exit and return with a
  repeat trip. Time collision readiness, placement, reset, first playable
  frame and release separately from the fade. Record worst frame and peak
  residency. Compare live roots, bodies, callbacks and handoff counts at
  equivalent settled stops. Release superseded MOVE `_receipts` while
  keeping the current placement policy. Vary one factor, such as adding unrelated route definitions
  while holding the selected door fixed. Check the same destination and
  outcomes, and no accumulating work across trips. Report tradeoffs and
  fix avoidable regressions. For shipped DATA changes run
  `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
  and reconcile all inventory deltas.

Add selectable, maintained PH-21 checks. Follow IMP-003/DEV-014. Use isolated
storage, deterministic input, independent headless and rendered runs and
separate-process native readers. Smoke-test setup before dependent steps.

1. Prove both stock bindings and safe poses. Use a second fixture site
   with distinct doors and delayed readiness through the same production
   contract. Swap only data and the preparation provider. Verify a same-pixel
   neighbor cannot change the destination. Reassign residency or change
   the frame mid-request. A late completion cannot activate, reset or
   release another operation’s gates. Check missing or ambiguous links,
   obstruction, repeated input, lost access and cancellation.
2. Demonstrate one ordinary title → cave → arch → outdoors → return route.
   Use actual input on both sides. Keep focused failure fixtures short.
   Exercise a looted corpse, depleted pile, abandoned drop, carried gear,
   changed mechanism and map note. Fail exit and return separately, including
   after selection. Assert the reset stays due after failed return. Retry,
   cross again and compare owner identities, RNG, custody and map state.
   Prove the same player continues without duplicate grants or lost progress.
3. Cold-load inside before departure, outside with reset due, and inside
   after return. Check incompatible content recovery. Compare rendered
   approach, fade, outside view, facing back at the entrance and returned
   arch with DFU at comparable scale. Check timing, focus, sound and input
   release separately. Record assumptions and unverified differences.

Reuse unaffected [loot and save evidence](../evidence/PH-LOOT-REFUSALS-2026-12-20.md#focused-verification).
Its rendered writer/reader root `dungeon-treasure-rendered-b4e2e64c5a8a464fbe730f33cc1d6cd4`
covers indoor custody only. Recheck changed joins selectively, e.g.
`verify_ph_population.ps1 -Mode headless -Focus retry` or
`review_dungeon_treasure.ps1 -Mode headless -Focus entry` under
`main_project/tools/`. Explain invalidations and keep unaffected evidence.

## 5. Finish with mod review, repairs and delivery

After implementation and focused checks, perform [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace shipped → installed mod → loose override through publication, effective
provider, actual play and restore. Demonstrate a replacement doorway/landing
and a changed reset trigger or retention policy with visible results. Cover
source guards, multiple entrances, malformed links, stale versions, content
locks, protected custody and atomic rejection. Show a validated mod example
and the extension path for another dungeon. Preserve stable IDs and
determinism. **Fix in-scope findings, add regression coverage and rerun
affected stock and mod checks before reporting.**

Update the PH review, affected task evidence, owner contracts and mod guide.
Include exact commands, build/data/run identities, before/after measurements,
screens, open dependencies, changed files and a short human round-trip route.
[Clean only this task’s inactive outputs](../RUN_ARTIFACT_CLEANUP.md).
Leave changes uncommitted. Do not claim parent, milestone or human acceptance.
PH-25, comprehensive qualification, broad sweeps and Windows exports remain
deferred, awaiting explicit user instruction and authorization.
