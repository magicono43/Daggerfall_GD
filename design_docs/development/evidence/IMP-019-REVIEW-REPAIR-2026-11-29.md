# IMP-019 review launcher and inventory follow-up

User requested cleanup of the closed review builds, automatic compaction, and
confirmation that the attack course should use the polished IMP-017 inventory.
Session started 2026-11-29 at 18:48:53 EST (UTC−05:00).
Completed at 19:02:12 EST; elapsed 13 minutes 19 seconds.

The player-attack, enemy-attack and NPC-movement review launchers previously
returned immediately after opening the visible window. They now wait for their
owned child, close the active receipt on successful exit and call the existing
guarded compactor. Smoke failures, nonzero exits and still-active children retain
their builds. Keep the terminal open through compaction. All four affected
PowerShell files parse; the player launcher exercised the real engine/compactor
path end to end. The enemy/movement courses were not rerun as broader gameplay
qualification for this launcher-only change.

The player course inherited a synthetic `fixture-portrait` from an actor fixture.
That identity has no published paper-doll head mapping. It now selects the
published `classic-00` portrait, preserving the existing stock inventory renderer.
The bounded review smoke opens that inventory through its owner, checks the
polished skin and composed doll, and saves `player-review-inventory.png`.
Player verification also holds read-only source guards and records hashes for
the inventory frame, fonts and appearance inputs it now explicitly exercises.
No inventory UI redesign or combat settlement change was made.

Focused verification:

- Rendered `verification-rendered-f92c67740a56498ea40ecaad7a453c40`: 206 checks
  plus six fresh-process settings checks passed. Its visible review smoke passed
  14 checks, 141 frames and one timing marker. The reviewed capture shows the
  polished frame and real doll. Automatic compaction removed 218,708,590 copied
  or cache bytes; child evidence remains at its original paths.
- Independent headless `verification-headless-828836160b244d799cc40d30bb86e3d0`:
  202 checks plus six fresh-process settings checks passed.
- Earlier rendered `verification-rendered-143a4a5f55fa41ccb301a6cb1c06c473`
  passed, then the launcher correctly rejected source freshness after concurrent
  launcher edits. The final rendered run used a fresh copy. A trailing blank line
  was subsequently removed from `verify.ps1`; final headless evidence covers that
  whitespace-only version. No executable change followed the final rendered run.
- `git diff --check` passed. Existing known certificate-store diagnostics remain
  recorded in engine logs; no new script diagnostics occurred.

Cleanup covered the three user review roots ending `47af701b…`, `763e6ce3…` and
`e96f9d35…`, plus the three repair verification roots above. Old receipt PIDs were
absent and ordinary non-elevated process inventory established inactivity.
One compaction was deferred by the activity guard when headless verification
started; after its exit, recovery revalidated every archived source entry,
retained evidence hash and exact undeleted payload count/length before deletion.
The original deferral receipt remains as history. Path containment and reparse
checks applied throughout. Six roots compacted: **11,673 files / 1,310,211,701
logical copied/cache bytes removed** before source-archive overhead. No copied
project remains in those roots. Logs, reports, typed inputs, captures and source
archives were retained. External/classic/reference data and unrelated work were
preserved.

Exact root identities, receipt/archive/report hashes and final changed-source
hashes are in [the compact audit](IMP-019-REVIEW-REPAIR-2026-11-29.audit.json).
Ignored recovery scripts are under `main_project/tests/.runs/imp019-review-repair/`.
The original increment audit remains historical and unchanged. Human acceptance,
physical-device qualification, later combat integrations and parent/M2 completion
remain open. Comprehensive checks and exports remain **deferred, awaiting explicit
user instruction and authorization**.
