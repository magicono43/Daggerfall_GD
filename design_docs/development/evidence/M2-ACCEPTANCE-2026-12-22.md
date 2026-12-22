# M2 and IMP-024 — user acceptance, 2026-12-22

**The user confirmed the remaining M2 work as verified and complete.**
This closes [M2](../MILESTONES.md#m2), including [IMP-024](../tasks/IMP-024.md)
and the joint gameplay, presentation and native save checks. All 15 M2
tasks are accepted in their assigned scopes. The decision followed the
[Privateer's Hold acceptance](PH-VERTICAL-SLICE-ACCEPTANCE-2026-12-22.md)
and a review of `main` at `c809d8a`.

> I'd consider the ones you listed as verified and confirmed as complete now. And I'd say ignore the old verification runner in this case, so much has changed in terms of testing policy that I think it doesn't matter anymore.

## Accepted scope

| Area | What the user's confirmation closes | Existing evidence |
| --- | --- | --- |
| Room presentation | The remaining view and HUD review, graphics settings, local and positional sound, and agreement between the save thumbnail and the saved scene | [World presentation](IMP-024-INCREMENT-1-ACCEPTANCE-2026-12-01.md), [view and HUD](IMP-024-INCREMENT-2-2026-12-01.md), [audio and previews](M2-PLAYABLE-P5-2026-12-03.md) |
| Playable encounter | Entry, movement, collision, pause and input, enemy placement, melee timing and damage, death, looting and equipment | [Playable plan](M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md), [melee and retrieval](PH-HUMAN-RETRIEVAL-2026-12-20.md), [equipment](PH-LOOT-EQUIP-2026-12-20.md#targeted-verification) |
| Native continuation | Saving, quitting and resuming the character and possessions in a fresh process, including preservation of the active session when a load is refused | [Restore](IMP-023-ACCEPTANCE-2026-12-01.md), [character continuation](PH-22-CREATED-ENTRY-2026-12-21.md#focused-verification), [incompatible load](PH-21-14-OUTDOOR-DROPS-2026-12-21.md#reproduction-and-evidence) |

## Runner decision and next milestone

The user removed legacy runner registration from this M2 decision. There
is no remaining assignment to wire `enemy-placement-combat` or
`native-failed-restore` into [the shared runner](../../../main_project/tools/verify.ps1)
or revive the retired room tests. Those selections remain unavailable.
The decision leaves current testing policy and M3 quest fault and retry
coverage in place.

The linked reports retain their original builds and limits. Verification
of the remaining scope is user-confirmed. No new engine run, individual
device result, automated checkpoint or export is claimed. PH-25, broader
qualification and Windows debug and release exports remain deferred
pending explicit user instruction and authorization.

M2 no longer blocks the [first M3 assignments](../PRE_IMPLEMENTATION_AUDIT_2.md#verified-implementation-order).
In particular, IMP-024 clears the last listed prerequisite for
[IMP-025](../tasks/IMP-025.md). M3 implementation awaits user direction.
Later provider, world and campaign requirements retain their own scope.
