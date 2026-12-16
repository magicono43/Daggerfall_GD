# Privateer's Hold — Starting cave climbing hitch and blocked wall transition

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Locate, reproduce, diagnose and fix both symptoms from playtest note 4.**
In the cave where **Explore Privateer's Hold** starts, I climbed a wall and
tried to move past an angled transition piece. The frame rate dropped
drastically and I couldn't climb onto the connecting surface. I suspect the
climbing solver repeatedly tried an impossible move. Test that explanation
against the evidence. The hitch and the blocked transition may have different
causes.

**Performance is part of acceptance.** Keep ordinary climbing inexpensive.
The fix should let me follow a valid connected wall smoothly and stay responsive
even when I hold a direction against geometry I genuinely cannot traverse.

Follow [AGENTS.md](../../../AGENTS.md) and the
[playtest handoff](PH-HUMAN-PLAYTEST-AND-POLISH-PROMPT.md). Use the repository's
diagnosis, performance review and implementation workflows. Start with
[IMP-040 C1](../tasks/IMP-040.md), [MOVE-011](../../design/systems/MOVE/MOVE-011.md)
and [IMP-012](../tasks/IMP-012.md). Recheck current changes. Preparation saw
`04039a0`. Paths below are relative to `main_project/`.

## Reproduce beside the wall

- The [opening marker](../evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md)
  is `placement-00001/record-00216` at (12.750, 0.625, −41.800) metres.
  That's the arrival anchor. The exact wall, direction and height are unknown.
  Inspect the nearby angular joins in the assembled cave. Try climbing upward
  and moving sideways or diagonally across the join. Record the wall and
  adjacent face identities, approach, facing, contact height, held inputs
  and a labeled rendered view so I can recognize the spot.
- Create a short selectable case in `tools/verify_ph_climbing.ps1`. Spawn
  **at a safe footing facing the affected wall** using a test-only validated
  arrival if the normal spawn isn't close enough. See `tests/ph_border_slopes.gd`
  for local setup. Keep stock collision and real input. Verify the grip and
  correct seam before measuring. Avoid a dungeon walk, direct pose changes
  during travel and edits to the shipped opening. The current `contact` route
  in `tests/ph_climbing_cases.gd` walks through doors to a different wall.

## Measure before editing

Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling) at
60 Hz physics. Compare the same starting pose, input, duration, seed, build
settings, warm-up and capture method before and after. Separate an ordinary
wall climb, stationary grip, crossing the problem seam and sustained input
against a real obstruction. Release or reverse input to check responsiveness.

- Capture actual frame intervals and player physics time, including typical,
  p95 and worst values. Pair them with progress along the wall, grip state
  and blocked ticks. Distinguish a single spike from sustained stalls and
  multiple physics steps per rendered frame. Keep measurement runs isolated.
- Trace `scripts/move/ground_coordinator.gd` through `climbing.gd` (`plan`
  and `top_out`), `placement_authority.gd` and `climb_surface.gd` (`follow`,
  `fragment`, `probe`, `connected`, `sample_bridge`). Check what gets repeated
  during the continuation preview, committed movement and blocked upward
  ledge search. Count relevant work per physics step, such as fragments,
  retries, rays and shape sweeps. Keep instrumentation opt-in and bounded.
  If these costs don't explain the hitch, follow the actual frame trace.

## Fix and verify

- Correct the responsible shared logic. Keep extra work local to the contact
  that needs it. Avoid globally increasing probe density, reach or retry
  limits. Check for tiny steps, alternating contacts and repeated searches
  with no useful progress. Keep unsuccessful work bounded without freezing
  valid movement. Respond promptly to changes in input, pose or geometry.
- Preserve continuous contact, full capsule clearance, speed limits, real
  gaps and ceilings, mod policy, skill timing and RNG. A failed movement
  proposal must not farm practice. Preserve [corner and ledge fixes](../evidence/IMP-040-C1-FEEDBACK-2026-12-04.md)
  and [border-floor exclusions](../evidence/PH-BORDER-SLOPES-2026-12-16.md).
  If the exact join is physically impassable, demonstrate why, fix the hitch
  there and prove traversal on a nearby valid join. No forced snaps or
  cave-specific bypasses.
- Add maintained coverage for both progress and bounded work. Use
  `tests/climb_surface_cases.gd` for a small controlled case where helpful.
  Verify the real cave with independent focused headless and rendered runs.
  Compare like-for-like costs on the normal wall too. Investigate regressions
  before delivery. Reuse unaffected evidence and avoid broad suites.

Report the location and screenshot, causes, fix, before/after measurements,
changed files, exact focused commands and shortest human retest. State any
remaining uncertainty about matching my seam. Update affected evidence and
clean only current-task outputs per AGENTS.md. Leave changes uncommitted.
Comprehensive checks, stress sweeps and exports await explicit authorization.
