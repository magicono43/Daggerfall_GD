# Privateer's Hold vertical slice — user acceptance

**Complete and accepted on 2026-12-22.** The user confirmed the decision
for the playable slice on `main` at `3b69d32a83aae3397b453dbee0bc15ebd8c32e01`.

> Yes, I’m satisfied with the playable slice. Close PH and lift the hold.

This closes the Privateer's Hold work requested after the
[December 3 P5 acceptance](M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md) and
lifts the PH-specific hold on milestone progression. Future planning can
move beyond PH. The [review packages](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#reviewable-work-packages)
and [prompt list](../handoffs/PH-VERTICAL-SLICE-PROMPT-PLANNING.md) retain
their IDs and history. They no longer define a queue of required PH work.

## Accepted playable scope

* **Start and continue.** From the [title](../../../main_project/scripts/startup/README.md#after-continue),
  New Game takes the [created character](PH-22-CREATED-ENTRY-2026-12-21.md)
  into the cave with starting gear, any starting spells and [career traits](PH-22-CAREER-TRAITS-2026-12-21.md).
  Load Game resumes a compatible native save. Explore, Survey and outfit
  selections belong to test fixtures.
* **Play the dungeon.** The five blocks support doors, secrets, the throne
  lift, climbing, combat, magic, [loot](PH-SPECIAL-LOOT-2026-12-20.md),
  rest, [encounters](PH-08-16-AMBIENT-ROSTER-2026-12-20.md), progression
  and the automap. The slice also includes [weapon poisons](PH-08-14-WEAPON-POISON-2026-12-21.md),
  [quick use](PH-27-QUICK-USE-2026-12-21.md), [portable lights](PH-14-18-PORTABLE-LIGHTS-2026-12-21.md),
  [encounter feedback](PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md) and
  [creator, inventory and notebook fixes](PH-22-PRESENTATION-POLISH-2026-12-22.md).
* **Leave and return.** The [exit](PH-21-CROSSING.md#delivered-boundary)
  leads to the wooded clearing with [outdoor drops](PH-21-14-OUTDOOR-DROPS-2026-12-21.md).
  Successful re-entry renews the visit using [classic or alternate enemy selection](PH-07-21-RETURN-SELECTION-2026-12-21.md).

## Verification and milestone boundaries

The decision rests on user satisfaction. The linked checks retain their
original builds and scopes. The [earlier cave-to-clearing journey](PH-21-CROSSING.md#isolating-the-navigation-failures)
used Explore. The [career checks](PH-22-CAREER-TRAITS-2026-12-21.md#focused-verification)
covered creation, exit, return, saving and a separate-process load.
This update only checked documentation and links.

* Outstanding checks include PH-02 traversal and collision across all
  branches and the combined PH-20 save, failed load and cold restore
  course. The decision supplies no individual PH-22/23 device or play
  results. PH-24 mod and performance findings retain their recorded scope.
* PH-25 remains open. The whole-dungeon checkpoint, comprehensive
  qualification, broad sweeps and Windows debug and release exports are
  **deferred, awaiting explicit user instruction and authorization**.
* Parent IMP tasks, including IMP-024, and formal M2 joint gates keep
  their existing status. The tutorial, campaign opening and wider world
  remain separate from the [PH start](../tasks/IMP-036.md). Starting M3
  still requires user direction and its own prerequisites.
