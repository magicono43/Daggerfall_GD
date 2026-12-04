# Privateer's Hold movement follow-up — 2026-12-03

User-authorized repair of stair ascent/descent, excessive near-head-on wall
sliding, damaging-fall recovery and jumping at the small stair-side ramps.
Started **17:43:10 EST (UTC−05:00)**. Implementation and focused verification are
complete. User feel review and the separate parent/milestone gates remain open.

## Reproduction and scope

The user's routes identify the first staircase beyond the cave door, the next
staircase toward the dead-end doorway, and the stairs toward the bookcase secret
door room. The focused course uses the ordinary production PH title entry,
source geometry, actual full player capsule, stock movement/Activate input and
disposable storage. Navigation queries only plan routes; they do not place the
actor, alter source meshes or set door poses. Survey entry is identified
separately and does not establish continuous cave-to-bookcase traversal.

Original user logs are preserved under
`main_project/tests/.checks/ph-movement-user-evidence/`: a landing remained pending
with `prevention-sources-required`, and a later stair-side contact requested
`air-contact` recovery. These logs identify failures, not their exact physical
coordinates or proof that recent door work introduced them.

The original focused staircase failure is preserved in
`ph-movement-headless-8f008e7687e444158c87538e5ec4f457`: record-00102 / model 58008,
position (24.17922,2.149989,-16.2), `obstacle_top_outside_step_policy`.
The next tread at 1.638 m was compared with a centre floor at 0.924 m rather than
the current capsule sole at 1.250 m. The full-shape route is still required.
After correcting that metric, ascent reaches the 6.4 m landing; descent separately
reproduces a finite upper-lip obstruction. The contact witness in
`ph-movement-headless-b242de91ca614758a1c8b9f5345e248b` reports the actual rounded
landing contact at (19.35,6.4,-16.2), whereas the centre ray sees the lower sloped
tread at 6.138 m. Route-planner corrections and their failed runs are distinct from
these actual production movement failures.

## Owning boundaries

- MOVE bounds step lift from the current capsule sole, follows measured walkable
  contacts at finite stair lips, and retains full-shape up/across/down clearance.
  Global capsule dimensions, step limits and walk/support angles are unchanged.
- MOVE wall constraints retain the magnitude of projected input. Repeated contact
  with the same wall does not repeatedly reduce that component or normalize it
  back to full gait speed. Inherited takeoff speed uses the constrained component.
- CHAR supplies its existing checked no-effects prevention directory in the
  bounded PH physical scenario. The composition binds it on fresh entry and
  native load; actual CHAR obligations, ITEM sources and WORLD claims/access
  still guard absence. Missing required prevention owners continue to reject.
- MOVE's air fallback witness includes actual safe-margin recovery contacts.
  At the source record-00335 stair side, the unsafe cast fraction was outside rest-info
  tolerance. The ordinary witness excluded recovery and lost a real normal;
  a recovery-inclusive read-only witness reports (0.707107,0.707107,0). Only the
  normal is used. The witness never contributes displacement or pose recovery.

The exact source record-00335 contact was reproduced after an independent cold load in
`ph-movement-headless-71fa5f419b634c8c965fa67a992e124b`. It began at
(38.10087,26.77514,-38.47917), requested (0.000694,-0.001215,0.018460), and
reported cast fractions [0.5625,0.625] with a clear start and obstructed endpoint.
Actual endpoint contacts and the recovery-inclusive witness agreed on the source
ramp normal. The corrected original input passes in
`ph-movement-headless-2a44678b531947b996ffb9b744058eeb`: real air departure,
landing and no recovery. The maintained default course writes a fresh on-foot
source-side native input and loads it in a separate process; it does not depend
on an ignored historical output to exercise this boundary.

No imported source geometry, texture mapping, global slope/step value, capsule size,
classic/reference data, dependency or library was changed. The stock definitions
remain DATA/mod resolved. The course's existing loose lighting patch changes
presentation only. These defects were present in the task-start working tree;
their exact introduction was not isolated or attributed to a particular agent.

No permanent action/landing history or new SAVE schema is introduced. MOVE retains
only its current motion/unfinished landing delivery; CHAR owns pools, pending
lethal delivery and actual death state. Completed processing follows the existing
release/acknowledgement rules. Native SAVE remains limited to supported settled
current state; dead-player capture and later effect/claim owners are not newly
qualified by this repair.

## Verification ledger

All four focused launches pass, **266 assertions** total, including two separate
cold-reader processes. These are independent commands with disposable storage,
not exported builds or general feature qualification.

| Mode / route | Assertions | Evidence under `main_project/tests/.checks/` |
| --- | ---: | --- |
| Headless `all` | 72 writer + 14 cold reader | [a639feff](../../../main_project/tests/.checks/ph-movement-headless-a639feff4a374b0aaa2a48a365746cc4/movement-review-result.json), [reader](../../../main_project/tests/.checks/ph-movement-headless-a639feff4a374b0aaa2a48a365746cc4/movement-contact-reader-result.json) |
| Headless `falls` | 41 | [5e13adb2](../../../main_project/tests/.checks/ph-movement-headless-5e13adb2548d4dd29c8538bb8d585447/movement-review-result.json) |
| Rendered `all` | 78 writer + 16 cold reader | [8ef44ad6](../../../main_project/tests/.checks/ph-movement-rendered-8ef44ad6180c4f48a4c78ce46135a489/movement-review-result.json), [reader](../../../main_project/tests/.checks/ph-movement-rendered-8ef44ad6180c4f48a4c78ce46135a489/movement-contact-reader-result.json) |
| Rendered `falls` | 45 | [4a602adb](../../../main_project/tests/.checks/ph-movement-rendered-4a602adbfbc34bc5add7ba80c2fde107/movement-review-result.json) |

Commands from the repository root:

```powershell
& ./main_project/tools/verify_ph_movement.ps1 -Mode headless -Route all -TimeoutSeconds 480
& ./main_project/tools/verify_ph_movement.ps1 -Mode headless -Route falls -TimeoutSeconds 360
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route all -TimeoutSeconds 600
& ./main_project/tools/verify_ph_movement.ps1 -Mode rendered -Route falls -TimeoutSeconds 480
```

The writer walks through the stair doorway into the source dead-end room at
(3.288,13.71,-3.588), and repeats descent/ascent. The bookcase
course descends/ascends and performs real jumps at both source record-00335 side strips.
Both new cold inputs reproduce the original source-side pose exactly:
(38.1,26.77618,-38.8799). The reader leaves support, lands without recovery and
walks away. Independent full-volume queries remain clear over 15,633 headless /
15,641 rendered writer samples and 62/74 cold-reader samples.

Wall input at 0° produces no drift. Over 20 physical frames, 3° tangential travel
is 0.077286 m walking /0.123672 m running; at 45° it is 1.044235 m /1.670799 m.
Those values agree with the input's actual projected speed. Both fall commands
settle 30 damage over 11.166842 m (31→1 health), then a native-load drop settles
33 damage over 11.605566 m (1→0 health / normal death). Pending MOVE landing work
is empty and CHAR reports zero pending outcomes. No pose, distance or health is
assigned to manufacture those results.

Reviewed rendered captures show the cave passage, upper landing, dead-end room,
bookcase ramp after jumps, independent cold-load contact, survivable fall and
normal death screen. The death capture's fixture caption overlays the header;
that annotation is not production UI. Final logs contain no movement, script,
shutdown-resource or recovery error. The pre-existing Windows certificate-store
startup diagnostic remains separately recognized by the runner.

Source identity is HEAD `e1f2eb7f5e42c21e6c0b1076aa9a25b7da099100` plus the
uncommitted repair, Godot 4.7.2 (`ed1daf0bf`), console launcher SHA-256
`C8F0A6BC45A19B33541501E57F6F7CD972AB18453743266339D495CBBE846643`.
Each root retains 411 input file hashes; all 1,644 final hashes still match.
The complete current composition prepares in 25.493 s headless /25.544 s rendered;
the independently launched readers reuse valid persisted preparation in 0.326 s /
0.336 s. These different preparation scopes are not a before/after performance
comparison. Added service composition is a single binding, with no catalog copy
or per-frame publication. Classic resources remain read-locked and manifest
checked during the commands.

The supplemental shared NPC kernel witness uses a detached fixture body and
actual PH sloped-tread geometry, plus a legal step and taller-step/low-ceiling
controls. It is not populated NPC gameplay qualification. A deliberately
quantized flat-box approach from x=199.65 with 0.05 m fragments stops at an exactly
tangential cap contact (`step_destination_support`); the old and new lift metrics
both admit its 0.4 m obstacle, so this is separate from the repaired player/source
lift check. Its failed report is retained in
`ph-movement-headless-b8f97a32e7704c08b0b41f2d09c84701`. The scoped control starts
at x=199.69 to test the measured contact/clearance route; full continuous NPC box
approach behavior remains a later NPC/MOVE owner qualification, not claimed here.
The fixture's initially unparented motor was also corrected to release its
Node/resources; final runs have no associated shutdown error.

## Changed files and cleanup

`placement_authority.gd` owns the general capsule repair; `actor_state.gd` owns
the prevention proof/service, bound by `m2_entry_provider.gd` and
`native_local_provider.gd`. The fixture router, PH geometry test seam,
`ph_movement_cases.gd` and `verify_ph_movement.ps1` provide maintained coverage.
MOVE owner contracts, the impact contract, IMP-012/042 notes and PH-01 evidence
link this repair without changing their broader acceptance status.

Cleanup qualified 29 exact owned inactive roots after all launchers returned and
ordinary non-elevated engine/decoder inventory was empty. Archived 230 input
entries with readback size/SHA-256 checks, removed 937,386 logical bytes of
disposable runtime storage, and independently verified 231 retained evidence
hashes. Allocated/free-space savings are unmeasured. The original failing native
input remains extracted: 10 files / 54,577 bytes in the 925a3719 root, required by
`-Route replay -ReplayFrom <that-root>`. Release the extraction after user movement
feel review while preserving that native input as regression evidence. No cache,
copied full build or export is retained there. No `.runs` inventory or unrelated
deletion was performed. See the [cleanup summary](../../../main_project/tests/.checks/ph-movement-cleanup-summary.json),
[receipts](../../../main_project/tests/.checks/ph-movement-cleanup.json) and
[bounded script](../../../main_project/tests/.checks/ph-movement-cleanup.ps1).

Comprehensive feature/project qualification, broad regression/integration/stress/
platform/corpus matrices and Windows debug/release exports are **deferred,
awaiting explicit user instruction and authorization of that specific scope**.
No full IMP-042, PH or milestone acceptance is inferred.

## Delivery

All focused commands, capture review, cleanup, final source-identity comparison,
17 new local document/evidence links and `git diff --check` pass. Four historical
IMP-012 TXT handoff links were already absent in HEAD and remain unchanged; this
repair does not recreate retired assignments. Changes are uncommitted for the
user's GitHub Desktop review. Player feel review remains open.

Completed **2026-12-03 19:02:17 EST (UTC−05:00)**; started17:43:10 EST.
