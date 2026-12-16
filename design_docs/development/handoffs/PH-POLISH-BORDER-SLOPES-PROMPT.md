# Privateer's Hold — Walk the steep border corridors at normal speed

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Locate the slope from playtest note 13, reproduce the behavior, explain the
cause, fix it and verify the result.** In our build walking uphill slows me
down and feels like it's trying to put me into climbing mode. I checked DFU.
On these specific border-block slopes I can walk up and down at normal speed
without entering climb mode. The steepness looks odd, but that's intended.
Keep the geometry and make these passages feel like ordinary walking.

**Spawn any dedicated test fixture right beside the slope.** Start on safe,
supported ground a few steps from the foot, facing uphill. Walk across the
bottom seam, up the full slope and onto the upper landing, then turn around
and walk back down. A separate downhill start can use the upper landing.
Do not walk from the dungeon entrance to set up or repeat this test.

## Locate the actual passage

Follow [AGENTS.md](../../../AGENTS.md) and the
[playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). Use the repository's
regression diagnosis, DFU tracing and implementation workflows as applicable.
Recheck HEAD and the working tree. At `b5364d9`, joining the
[PH placement register](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md),
[bounds groups](../evidence/PRIVATEERS-HOLD-PH01-REGIONS.json) and
[`move.ground` connector list](../../../main_project/content/move/ground.json)
gives these leads. IDs in the table are zero-padded placement and record numbers.

| Border block | Placement | Record | Model / floor plane |
| --- | --- | --- | --- |
| South B0000006.RDB | 00003 | **00055** | 67027 / 6 |
| South B0000006.RDB | 00003 | 00002 | 67027 / 6 |
| West B0000009.RDB | 00002 | 00007, 00028 | 67027 / 6 |
| North B0000012.RDB | 00005 | 00002 | 61030 / 1 |

Start with **`placement-00003/record-00055`**. Only this candidate shares the
opening's source bounds group. Bounds overlap cannot establish walkability.
Confirm the actual transformed floor, its approaches and the symptom in the
assembled dungeon. Record stable IDs, world coordinates, facing, a recognizable
landmark and a rendered view for me. If this lead fails, follow the geometry
and observed behavior. Check equivalent affected copies without assuming every
steep face belongs to this class.

Use a test-only arrival through the normal placement and clearance checks in
the real PH scene. Keep stock collision, movement, climb settings and input.
Assert the starting support, expected ramp identity and direction before
measuring. Leave the shipped opening, survey entries and saves alone. Don't
move the player directly during measured travel or use noclip.

## Diagnose before changing behavior

Read [IMP-012](../tasks/IMP-012.md), [IMP-040 C1](../tasks/IMP-040.md),
[MOVE-007](../../design/systems/MOVE/MOVE-007.md) and
[MOVE-011](../../design/systems/MOVE/MOVE-011.md). Review the
[existing connector permissions](../evidence/IMP-012-steep-connectors-2026-11-25.md)
and [later climbing work](../evidence/IMP-040-C1-FEEDBACK-2026-12-04.md).
Earlier isolated passes don't establish current behavior with climbing active.

- Trace input through `ground_coordinator.gd`, `ground_gait.gd`,
  `placement_authority.gd`, `climbing.gd` and `climb_surface.gd` under
  `res://scripts/move/`. Check the live LOC floor grant, support and collision
  normals, movement consumed at both seams and the climb probe's actual hit.
  Determine whether climb entry accumulates, rolls or activates, or whether
  movement stalls merely feel like climbing. Check both symptoms independently.
- Before editing, compare steady flat walking with uphill and downhill at the
  same input and gait. Measure actual distance along the surface per second,
  horizontal progress, crossing time and any stalled ticks. Separate entry,
  middle and exit. MOVE-007 measures speed along the surface. A steep grade
  naturally reduces horizontal progress. Check DFU's movement calculation
  before interpreting that difference. If matching DFU would require exceeding
  the approved gait speed, explain the measured conflict and ask only about
  that decision. Continue fixing independent climb or contact defects.
- Fix the responsible shared behavior for validated connector floors. Preserve
  exact source matching, mod overrides, full capsule clearance and normal wall
  climbing. Avoid coordinate hacks, global slope or climb threshold changes,
  geometry edits and blanket exemptions for a block or model.

## Focused proof and delivery

Add a short selectable case to the current PH movement or climbing harness.
See `main_project/tools/verify_ph_movement.ps1` and
`main_project/tools/verify_ph_climbing.ps1`. The existing `ramp-probe`
checks different geometry. The historical `review_ground.ps1` is retired.
Provide the exact command for repeating the near-slope case.

Run independent targeted headless and rendered checks in isolated storage.
Use held walking input long enough to expose delayed climb entry. Check
continuous supported travel at normal gait both ways, no unintended climb
attempts, rolls or practice, and no sticking, sliding or false falls. Include
a genuine climbable wall and an unqualified steep face as controls. Keep
physics at 60 Hz. Compare the same route before and after, including a relevant
cost such as physics queries per step if recurring work changes.

Update affected evidence. Report the confirmed location, cause, fix, measured
results, changed files, remaining uncertainties and shortest human retest.
Leave changes uncommitted. Clean only this task's outputs per AGENTS.md.
The starting-cave hitch, unrelated movement work and PH-21 are separate.
Comprehensive checks, corpus sweeps and exports remain deferred pending
explicit authorization.
