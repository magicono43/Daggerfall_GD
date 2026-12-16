# Live gameplay recovery · 2026-12-16

[Assignment](../handoffs/PH-POLISH-GAMEPLAY-ERROR-RECOVERY-PROMPT.md) ·
[PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) ·
[IMP-002](../tasks/IMP-002.md) · [IMP-021](../tasks/IMP-021.md) ·
[CORE-016](../../design/systems/CORE/CORE-016.md) ·
[CORE-018](../../design/systems/CORE/CORE-018.md) ·
[UI-007](../../design/systems/UI/UI-007.md)

## Reproduction and fix

On Windows at `6465d2d`, Explore Privateer's Hold, defeat the rat at the
junction, open its remains, take the single item and close inventory.
The fixture uses the existing controlled corner pose and lethal profile.
The real ITEM mutation committed. A test participant wrapping WORLD applied
the required consequence but lost its acknowledgement. The same course can
then interrupt final ITEM release after the acknowledgement succeeds.

Before the fix, inventory opened modal failure feedback. Once dismissed,
closing inventory left an empty window stack with both gameplay gates open
and the mouse captured. The outstanding MOVE entry independently disqualified
the live view. Deferred rendering exposed the Active session panel and
its buttons without a window owning input. Opening actual Pause then hid
Retry. The inverse was possible when a required provider held input but the
shell had no corresponding controls. The [December 15 remains repair](PH-PLAYTEST-FOLLOWUP-2026-12-15.md)
covered corpse preparation only.

The shell now chooses the live view from lifecycle, current window ownership,
shutdown and controller state. The deferred render reconciles current failures
before drawing. A live recovery layer owns UI input and HUD suppression. The
failing owner supplies its simulation hold. Adding another simulation hold
here would veto exact settlement. A required choice cannot be dismissed by
Escape. Controls check the current scope, window and outstanding reason.
Retry respects lost focus and controller disconnect. Successful recovery
restores the underlying view. Return to Title uses CORE's normal discard flow.

### What stays live

| Request or fact | Player route | Ownership and release |
| --- | --- | --- |
| Unavailable shortcuts, conflicting quick actions, missing designated quicksave, busy or unsettled quick request | Temporary HUD text | No shortcut replay. A real write or load failure keeps its existing SAVE message or decision surface. Uncertain publication stays with SAVE and can be retried in Pause. |
| Refused hand or ready change, ordinary spell refusal, unavailable interaction, rejected mechanism, input overflow | Timed HUD notice | Preserve the actual input or owner decision. Ordinary wall occlusion and an action waiting for its release edge stay silent. Existing decisions still own their windows. |
| [Item handoff](../WORLD_RETRIEVAL_CONTRACT.md) | Items moved. Retry the handoff in Pause before saving. | MOVE retains only outstanding required phases and ITEM release. The lease closes normally. Required acknowledgement and final receipt release govern native capture. Expiry, filtering, Resume and reopening Pause cannot acknowledge a transfer. |
| [Unready remains](../CORPSE_PREPARATION_CONTRACT.md) | Timed notice and Retry remains preparation in Pause | The existing corpse owner finishes preparation and custody. Inspection and native capture retain their owner checks. |
| [Unavailable enemy artwork](../ENEMY_PRESENTATION_CONTRACT.md) | HUD notice and Retry enemy presentation in Pause | AV retains failed presentation bindings until retry, removal or retirement. No substitute actor or simulated outcome. Entry and restore checks still apply. |

### What suspends play

| Owner and retained work | Safe recovery |
| --- | --- |
| MOVE performed activity, landing, crush or pending mechanism commitment | Retry the outstanding proof, consequence or acknowledgement. No displacement replay. Unresolved clearance needs a verified safe proposal. Reconstruction or a stop with no replayable operation offers title and quit. |
| [First-person art and required cues](../FIRST_PERSON_FEEDBACK_CONTRACT.md) | Retry samples current art while retaining the original gate. Missing required one-shot cues have no replay contract. Return to title to repair the selected content. |
| Enemy spell decision, [enemy attack](../ENEMY_ATTACK_COMMITMENT_CONTRACT.md) and [player attack](../PLAYER_ATTACK_TIMING_CONTRACT.md) | Resume the owner's current decision or admitted packet. Player cancellation stops remaining cancellable work. Issued obligations still require settlement. |
| [Physical arrows](../PHYSICAL_ARCHERY_CONTRACT.md), [magic](../MAGIC_CASTING_PIPELINE_CONTRACT.md) and effect retirement | Retry the retained index or phase. Continue after the completed owner. A failed precondition before arrows or casting retains only the unfinished stage and current interval. Clear that record on handoff or retirement. |
| TIME failed due work or interrupted exhaustion recovery | Reconcile the original scheduler ticket or protected collapse through its owner. Ordinary bounded scheduling and rest keep their existing progress paths. Incapacity without a usable recovery action offers title and quit. |
| Missing required service or unrecoverable clock, sensing or movement failure | CORE takes the session out of readiness. A live scope can return to title through lifecycle retirement. The empty-session startup recovery flow is unchanged. |

No processing history or SAVE format change. The only queued handoff reminder
is a session ID until the first unobstructed view or retirement. It rechecks
MOVE in constant time. Failed collapse presentation is scoped until retry
or retirement. Owners retain their own facts. A notice cannot modify gates,
acknowledge delivery or dismiss another menu. Stock routing uses existing
bounded merging, announcement replacement and HUD visibility. The 46 new
`play.*` strings are project-authored entries in the replaceable recovery
catalog. No external assets, new libraries or reference values were added.

## Focused evidence

Godot 4.7.2 stable `ed1daf0bf`, Windows source plus local changes, disposable
roots, fixed inputs and normal classic source selection. Rendered checks ran
Forward+ D3D12 on Intel UHD Graphics 630. Each run retains its own fixture,
report and source identity where generated. Headless engine logs include the
known Windows root certificate store warning.

| Tools under `main_project/tools` | Mode | Result |
| --- | --- | --- |
| `verify_ph_population.ps1 -Focus recovery` | headless | 106 passed |
| `verify_ph_population.ps1 -Focus recovery` | rendered | 120 passed |
| `verify_ph_population.ps1 -Focus corner` | rendered | 361 passed on the existing remains path |
| `verify_magic_casting.ps1 -Stage recovery` | headless | 83 passed before the later input-origin and quicksave presentation fixes |
| `verify_magic_casting.ps1 -Stage recovery` | rendered | 84 passed with those fixes |
| `profile_launch.ps1 -Stage stock` | headless | 11 passed after reconciling the sole inventory delta. 70 domains and 88 resources unchanged. Recovery strings 11 → 57, total records 39,662 → 39,708. Later input and UI changes leave this inventory intact. |

The PH checks draw samples through all 13 added routes, then exercise real
F11, movement, Q, controller Start and Back, Escape, inventory closure and
Info. Missing quickload went from one rebuild and a modal pause to zero
rebuilds and uninterrupted play. Three fresh repeats created three submissions,
no queued backlog and no rebuilds. Six idle ticks with outstanding delivery
produced zero new submissions and zero panel rebuilds both before and after.
Six suspended ticks also held the clock steady with zero submissions or
rebuilds. These are event counts, not latency or throughput measurements.

Inspected rendered quickload and handoff notices. Both fit two lines with
the play view unobstructed and the pointer captured. Pause shows Resume
and Retry item handoff without a stale save error. Expiry and a disabled
handoff route left the one committed result outstanding. A quicksave was
refused. Lost acknowledgement and failed release retained Retry. Completion
left one acquired item, one consequence, an empty source and no MOVE or ITEM
delivery records. The interaction capture boundary then accepted current state.

The required-art override and controlled failure exercised actual cursor release,
focused Retry, failed controller confirmation, the independent focus hold,
keyboard recovery without a gameplay edge and the next ordinary time interval.
The movement check replaced the interval participant for one performed step.
The calendar check returned an invalid due projection and then restored the
normal provider. Retrying preserved the pose and exact calendar endpoint.
A required combat cue exercised confirmed title return and stale notice rejection.
The controlled spell receiver lost acknowledgement after delivery, then failed
cleanup. The focused screen and subsequent successful retry preserved payment,
practice and one delivery while leaving a separate simulation pause intact.

### Exact run roots

All names below are children of `main_project/tests/.runs/`. The compacted
roots retain reports, identities, logs, reviewed captures and verified inputs.

| Root | Purpose |
| --- | --- |
| `ph-population-headless-fe404b9364d14589a65a57e937bbc499` | First baseline with unreliable close timing, superseded |
| `ph-population-headless-df48e4b5f3664104a360d766a0201440` | Corrected pre-fix reproduction, 5 failures in 35 checks. The cue observation still had pending delivery. |
| `ph-recovery-parse-20261216` | Intermediate shell parse |
| `launch-audit-headless-42c57bc556f141818f19b4c2de598250` | Expected stock inventory mismatch before updating the reviewed count |
| `launch-audit-headless-5136ea047d3a4e3c93ac5bbd42921bf0` | Reviewed stock count pass |
| `ph-population-headless-90b9702ffa1b462c88dc4aa9b96bae82` | Initial repaired handoff pass, 74 checks |
| `magic-casting-headless-10fc763298c543fda427c086c19da668` | Isolated spell fixture tried zero intake on a full pool. Corrected the initial condition. |
| `magic-casting-headless-5c7cd39aa8c049d6922cf0843f299271` | Headless spell pass |
| `ph-population-rendered-c1781db8824f4a56bdcb5f6734c739a2` | First rendered run exposed the missing pre-selection Q notice and stale save header. Superseded. |
| `ph-population-headless-7ab3af67f56e4662beda618373aeaf57` | Final headless PH recovery |
| `ph-population-rendered-d506eeb0973b408582ecfe59b6610dd5` | Final rendered PH recovery |
| `ph-population-rendered-7362786ec3d04238bbfd718887cd944e` | Rendered remains regression |
| `magic-casting-rendered-a83e1c30acf44e5db27f0bc030eeb945` | Rendered spell recovery |

All owned processes returned. Verified containment, inactivity, no reparse
points and recoverability before removing disposable storage. The initial
stock run shares two identical cached inputs with the verified stock archive.
Rechecked 12 archives across 13 roots. Retained 142 files, 14,784,527 logical
bytes. No copied project or export. Global storage was not measured.

## Files for review

| Directory | Changed files |
| --- | --- |
| `main_project/scripts/session` | `session_shell.gd`, new `gameplay_recovery.gd` |
| `main_project/scripts/move` | `world_interaction.gd`, `ground_coordinator.gd` |
| `main_project/scripts/ui` | `gameplay_hud.gd`, `inventory_view.gd` |
| `main_project/scripts/input` | `player_combat_input.gd`, `player_magic_input.gd` |
| `main_project/scripts` | `av/first_person_visuals.gd`, `magic/casting.gd`, `save/capture_coordinator.gd`, `startup/startup_shell.gd` for fixture selection |
| `main_project/content` | `ui/hud.json`, `text/recovery.csv` |
| `main_project/tests` | New `ph_recovery_cases.gd`, `magic_casting_cases.gd`, `ph_hud_cases.gd`, `stock_composition.gd` |
| `main_project/tools` | `verify_ph_population.ps1`, `verify_magic_casting.ps1` |
| `design_docs/development` | This evidence, the linked PH review, IMP-002 and IMP-021 tasks, world retrieval, first-person feedback, enemy presentation, player and enemy attack, physical archery and magic casting contracts |

## Limits and shortest retest

Start Explore Privateer's Hold with no designated quicksave. Press F11,
walk immediately and let the text expire. Press Escape twice to open and
close the real Pause menu. Q before casting also exercises a safe refusal.
The lost acknowledgement, release, due-plan, art, cue and paid-spell failures
are controlled injections. There is no player-facing fault switch.

Separate failure injections for every attack, projectile, mechanism, exhaustion,
enemy presentation, service-loss and uncertain-storage branch were outside
these focused checks. Their routing was reviewed against owner interfaces.
No fresh process restore or broad HUD, combat, mod, performance or platform
qualification was run. Comprehensive verification and Windows debug and release
exports remain deferred, awaiting explicit user instruction and authorization.
No parent, joint integration or milestone gate was closed.
