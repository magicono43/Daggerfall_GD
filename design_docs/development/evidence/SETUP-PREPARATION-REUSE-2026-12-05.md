# Setup Continue preparation reuse — 2026-12-05

User authorized the next [launch-audit](LAUNCH-DELAY-AUDIT-2026-12-05.md)
recommendation after the [text-copy optimization](TEXT-INTAKE-COPY-OPTIMIZATION-2026-12-05.md):
avoid repeated full preparation when continuing from setup, preserve validation
and mod support, and measure the additional improvement. Clean starting HEAD:
`688380a1647ce95f569a3d5cc8a925e8c97f0c23`. Session started **15:11:05 EST**;
initial estimate30–60 minutes. Changes remain uncommitted.

## Implemented boundary

`StartupController.commit_content_menu` offers the existing successful ticket to
`StartupProviderBoundary.prepare_content`. The provider accepts it only if DATA
still owns that valid unpublished candidate, MOD revision/profile/planning input
matches, and the current byte fingerprint matches the one captured for that
preparation. It obtains a fresh detached projection from DATA; it never treats
the controller's mutable resource projection as authoritative.

The fingerprint covers the explicit shipped `res://content` tree, declared
adapter filesystem contributions, active classic inventory and complete enabled
folder/ZIP package bytes. It is an SHA256 identity over bytes/path names and MOD
inputs, not a size/mtime shortcut. Existing file-read and MOD package boundaries
check paths/links. Missing/unreadable/unsupported observations disable reuse and
fall back to normal clean preparation, where the owning validators decide the
outcome. Files are observed **after** trusted view-factory callbacks, so a callback
cannot change a payload after observation and have the old candidate reused.
Fresh setup preparation observes inputs again after validation/staging; a change
between those observations leaves no reuse identity. Continue then prepares
afresh, rather than treating a pre-change fingerprint as proof for newer bytes.
The full enabled-package fingerprint is conservative; very large packs add hash
work even for payloads not used by this DATA configuration. No large-mod scaling
qualification or new performance budget is claimed.

Changed payloads, selection/order/profile, rescan, omission, a replaced/stale DATA
ticket, or failed full/composite preparation rebuild normally. Discovery metadata
still follows MOD's existing explicit Rescan rules. Loose DATA/media deliberately
keeps its first-intake/restart-only policy; external loose edits are not silently
adopted by Continue or by explicit Rebuild Definitions.

Only DATA validation is reused. Every Continue still refreshes formula eligibility
and registrations, inventory/HUD factories, font/locale staging, selected MIDI bank
and mod preference stores. A failed companion check blocks entry and clears the
reuse identity. DATA/RULE reservations, reentrant request rejection, checked menu
readiness, atomic profile persistence, assignment-only publication and run locking
remain in their original order. No invalid candidate becomes menu-ready. A valid
candidate can support an outstanding menu/profile/publication retry, with checks
and reservations repeated. Explicit **Rebuild Definitions** always prepares cleanly.

Direct startup that immediately commits to the menu does not gather a fingerprint
that cannot be reused. Cached application content is not persisted between runs.

| Record | Owner / purpose / consumer | Release and SAVE boundary |
| --- | --- | --- |
| Current successful `{ticket,digest}` | Startup provider / decide whether DATA can be reused on Continue | Replaced on another preparation; cleared on composite failure, successful commitment or disposal. Not in SAVE. |
| Temporary file/hash map and current MOD input | Ephemeral input observer / produce one fingerprint | Released after observation; only digest/count/byte total returns. No history or disk cache. |
| Validated unpublished definitions/indexes | Existing DATA/adapters / pending publication | Existing clean rebuild, omission, commit transfer or disposal rules; candidate is not gameplay/SAVE readiness. |
| Latest preparation timings | Provider / focused diagnostics | Replaced per call; scalar measurements only, no action history. |

Main implementation: `scripts/startup/startup_controller.gd`,
`provider_boundary.gd`, new `preparation_inputs.gd`, and DATA's narrow
`candidate_current`/`preparation_sources` queries. See
[publication contract](../../../main_project/scripts/data/DEFINITION_PUBLICATION.md#candidate-entry-and-lock-boundaries)
and [startup notes](../../../main_project/scripts/startup/README.md).

## Additional launch improvement

Fresh baseline already includes the delivered text-copy fix. Same unchanged
`profile_launch.ps1 -Mode rendered` routes, Godot4.7.2/D3D12 Forward+/Intel UHD630,
complete ordinary composition, external classic source read-only, isolated storage
and real Explore PH readiness/retirement. Each measurement ran without competing
verification/import jobs. Before and final after publish **47 domains,58 resources,
38,616 records**. No gameplay/content/validator was removed.

| Interval / milestone | Before | Final after | Difference |
| --- | ---: | ---: | ---: |
| Continue call | **18.506s** | **3.505s** | **15.001s less /81.1%** |
| Process start → rendered main menu via setup | 50.990s | 36.935s | 14.055s less |
| Process start → rendered PH via setup | **54.911s** | **40.772s** | **14.139s less /25.7%** |
| DATA preparation count through setup/Continue | **2** | **1** | Same authoritative DATA ticket retained |
| Saved direct startup → rendered PH | 33.219s | 30.974s | Observation only; this route already prepared once |

Continue's input check measured1.021s over589 files /186,029,846 bytes. Provider
preparation on Continue measured1.860s including the check and detached DATA
projection; the rest of the3.505s call is the existing commit/projection work.
Initial setup still performs full validation and its two identity observations
measured2.077s combined. Final saved startup reports zero
fingerprinted files/bytes and no reused DATA; its lower measured time is not a
claimed benefit of removing a duplicate it never had.

These are single sequential before/after samples, with50ms external marker
polling and engine microsecond timers. OS/driver/shader caches were not flushed;
not a cold-cache or statistical benchmark. Timing varies between runs. The
maintained driver adds only three bounded diagnostic snapshots in the after
version; those observation changes are identified separately from production code.

Exact roots under `main_project/tests/.runs/`:

- Baseline: `launch-audit-rendered-f6de879bbca9498cb822121256a04b7c`.
- Early iteration: `launch-audit-rendered-ec1457568a3749a080b47f9d813149a0`.
  Passed8 fresh +7 saved route checks; later removed unnecessary fingerprinting
  from direct startup and moved observation after trusted factory callbacks.
- Second iteration: `launch-audit-rendered-4853b66bd5a94bcc9ad3d3f9e39ecd4e`.
  Passed8 fresh +7 saved checks before adding the post-validation stability check.
- Final: `launch-audit-rendered-ceb8dc508f204fa0a8fae71cd118f579`.
  Passed8 fresh +7 saved route checks; `continue_preparation_status.reused_data`
  true, final DATA serial1. No missing real PH provider was substituted.
- `setup-preparation-optimization-20261205/comparison.json` records values and
  source-identity comparison. Engine SHA256 and HEAD match. Changed measured
  inputs are the three production `.gd` files plus the diagnostic test driver;
  the only added measured runtime input is `preparation_inputs.gd`. All other
  measured runtime input hashes match.

Reproduce the launch route:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -Command '& C:/Godot/Projects/Daggerfall_GD/main_project/tools/profile_launch.ps1 -Mode rendered -TimeoutSeconds 360'
```

## Focused verification

New direct runner `verify_setup_preparation.ps1` runs the maintained courses in
the actual project with disposable storage and read-only handles on the four
classic containers. It does not copy historical `.checks` or run an editor import.
Reports capture HEAD/engine/runtime identities and reject script errors or changed
inputs. Its independent headless boundary entry uses real CORE/MOD/DATA storage,
folder/ZIP contributions and classic readers, one bounded definition schema, one
explicit controlled source reader, and controlled staging/failure probes. These
probes do not qualify real font/media/CHAR/WORLD providers; the rendered benchmark
supplies real ordinary composition and actual PH entry evidence separately.

| Course | Result / root |
| --- | --- |
| Initial boundary course | 46 assertions pass; `setup-preparation-headless-1e03a1f5258c41c2bf91e8db4dfbe36a`. |
| Second boundary course | 50 assertions pass; `setup-preparation-headless-141bbfb34d6944be9e7f54a6ad2c526e`. |
| Final boundary course | **53 assertions pass**; `setup-preparation-headless-3ec4ac1ca8d04f3db6c8e813078b0898`, including input changes during validation. |
| Initial maintained publication launch | `setup-preparation-headless-bfa99590d4934e91943f6b4f9ffdcf2d` rejected: new direct runner omitted the maintained course's required `unreadable_root` fixture. Corrected to supply an exclusively locked disposable source, matching the existing runner. Original error/report retained; not counted as a pass. |
| Maintained publication, pre-stability-check version | 111 headless assertions pass; `setup-preparation-headless-bffb39d3c7f64dceaa57a43fa0fea561`. |
| Final maintained rendered publication | **117 assertions pass**; `setup-preparation-rendered-6c636bb8779f445da176a00fe21ae115`, including actual omission and Continue controls. `publication-main-menu.png` reviewed. |
| Final maintained headless publication | **111 assertions pass**; `setup-preparation-headless-14a3305e262640fbaeecd4c9ca652deb`. |

Boundary coverage includes unchanged reuse and no repeated validators; real menu
failure; tampered detached resources ignored; UI settings not invalidating DATA;
explicit rebuild; MOD revision/profile change; folder payload change without
rescan; ZIP byte change; changed invalid references blocking entry; omission and
rescan recovery; declared source edit/deletion/repair; same-size controlled
classic-source edit; captured loose override; independent DATA ticket replacement;
file changes during factory callbacks; changed font-staging failure; new invalid
formula registration; publication/profile failures; Save and Continue; reentrancy;
successful commit release; idempotent Continue and post-entry setup locking.
The final source-mutation case verifies a file changed during validation cannot
leave a usable pre-change fingerprint and must be revalidated on Continue.

Focused commands (PowerShell7 executable as in the measurement command):

```powershell
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage boundaries
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode headless -Stage publication
& C:/Godot/Projects/Daggerfall_GD/main_project/tools/verify_setup_preparation.ps1 -Mode rendered -Stage publication
```

The runner pins complete inventories of53 boundary,111 headless publication and
117 rendered publication assertions, verifies fixture identity and every result,
and rejects unexpected engine errors or a missing rendered provider. No simulated
keyboard route is claimed as physical-device testing. The existing Windows
root-certificate-store diagnostic remains unrelated and unchanged.

No new libraries/native adapters, persistence migration or gameplay rules.
Comprehensive feature/project regressions, broad mod/performance/platform sweeps
and Windows debug/release exports remain **deferred, awaiting explicit user
instruction and authorization**. Prior accepted IMP-005/007 boundaries and open
real-owner/joint/parent gates retain their status. Remaining launch-audit proposals
are not implemented by this task.

## Cleanup and completion

All owned launchers returned; non-elevated Godot/decoder inventory was empty.
Compacted11 exact owned inactive direct-launch roots, preserving and verifying
133 unique runtime/input archive entries before removing133 isolated files
/3,484,467 logical bytes. No copied project/export or full build was created or
retained. Typed fixtures, source identities, reports, original harness failure,
logs and reviewed captures remain at their paths; compact runtime/shipped/locked
fixture bytes are recoverable from each root's `recovery-inputs.zip`. The earlier
standalone text-ownership development result in
`setup-prepare-f930117fedc340ada55439c7db154472` contains only its report and is
retained without a runtime payload.

Independent verification checked133 recovery entries,128 retained evidence hashes
and872 current runtime-input hashes across final measurement/publication identities;
it independently rechecked53/111/117 final assertion inventories and the measured
2→1 DATA preparation count. Exact plans and receipts:
`main_project/tests/.runs/setup-preparation-optimization-20261205/cleanup.json`,
per-root deletion plans and `verification.json`. Absolute containment, no-reparse
checks, source activity evidence and archive/evidence hashes guarded native
PowerShell deletion. No historical artifact scan, external/user-data mutation or
allocated-space claim. `git diff --check` passed.

Finished **2026-12-05 15:39 EST**. Changes remain uncommitted for user review.
