# Fresh attack hold and camera capture — December 8, 2026

User reported that holding click-drag Attack during an existing animation did
not lock camera movement as it does in DFU, and authorized the repair. Started
**20:36:31 EST (UTC−05:00)** with a clean working tree; estimated15–25 minutes
after the initial trace. This is a focused input repair, not a comprehensive
combat/feature checkpoint or a change to accepted attack mechanics.

## Reproduction, source and authority

Baseline `ph-attack-look-headless-54fe5403c2bc4b31b578853370c0d403` records25/28
assertions passing. The fresh mouse hold during windup had no reservation, and
the next100×30 drag changed facing from `(1.840101,0)` to
`(7.973769,1.840101)` and changed actual camera rotation. No script error occurred.
The actual attack identity remained intact. `player_combat_input.edge` returned
on `readiness.available == false` before setting `_held` or reserving its look
source. Existing capture that began before admission already remained held during
recovery; the uncovered path was releasing/repressing during the animation.

Pinned `reference_material/daggerfall-unity-1.1.1-cve-2025/`:

- `Assets/Scripts/Game/PlayerMouseLook.cs#Update`, around246, suppresses look when
  `InputManager.HasAction(SwingWeapon)` is true, swing mode is0 and the screen
  weapon is not a bow; it immediately calls `SetFacing(lookCurrent)` to stop drift.
  This condition does not depend on the current attack animation being idle.
- `InputManager.HasAction` checks the current action set. Its default Mouse1
  binding maps to SwingWeapon; `FindKeyboardActions` polls `GetKey` into that
  set each held frame. This is held-action suppression, not only a press edge.
- `WeaponManager.Update` handles current attacks/cooldowns and new swing
  recognition separately. Suppressing look does not itself admit another attack.

Approved [COMBAT-003](../../design/systems/COMBAT/COMBAT-003.md) already specifies
that gesture holds reserve mouse/look-stick motion throughout swing/recovery,
that ineligible motion is discarded, and that future gestures need fresh motion
after readiness. [MOVE-003](../../design/systems/MOVE/MOVE-003.md) owns facing,
smoothing, cursor/input arbitration and scoped reservations. Keyboard look remains
under its existing source arbitration; this is not a universal look-input ban.
No DFU source or classic/base input was modified. The source behavior is statically
traced; no original-executable or DFU runtime-parity claim is made.

## Repair, mods and lifetime

The production change is the eligibility guard in
`scripts/input/player_combat_input.gd`: if readiness succeeds but new attack
admission is unavailable, only Gesture mode with a visible, voluntarily eligible
non-bow source may continue into the existing hold/reservation path. Press/repeat
entry and real restriction gates retain their prior behavior. The diagnostic
result still reports current readiness rather than falsely reporting a new attack.

The existing `mouse` / `after_interval` paths continue clearing mouse samples and
controller neutral state during ineligible phases. The repair introduces no attack
queue, additional RNG draw, timing change, extra owner query or graph copy. Source
selection, commitment, fatigue/practice and combat settlement remain owner logic.
Recognition still uses resolved DATA direction/threshold/window and current
Controls settings; there is no new hardcoded gesture threshold or mod interface.

The existing `_held` state and corresponding view token serve only the current
gesture/look hold. Release, input/context/device invalidation, actual restrictions,
settings changes, disposal and retirement release it; ineligible displacement is
never retained. New motion after recovery may start a swing while the mouse stays
held, while controller capture still requires fresh neutral/deflection. No new
record, receipt, persistent state or SAVE schema is added. UI interruption cannot
rearm an old physical hold on return.

## Focused verification

New `tests/ph_attack_look_cases.gd` enters ordinary Explore Privateer's Hold with
the complete current adapters and actual stock input/view/COMBAT. A scoped
simulation-only hold controls phase timing; explicit calls to the stock shell's
calendar advance settle real owners between samples. Production native viewport
input and the ordinary delivery path drive capture. Checks inspect both retained
facing and the actual `Camera3D.rotation`, not a mocked camera or capture flag alone.
An actual Controls-owner application enables smoothing and selects melee modes.
Storage/seed/clock/input are isolated/controlled; production gameplay state is not
edited to manufacture attack phases.

The course covers windup and recovery represses, entry smoothing, no accumulation
or queued swing, fresh post-recovery motion, release with no displaced-motion
replay and live look during animation after release, unaffected Press-once look,
UI interruption/quarantine, mode-change cleanup and a synthetic selected-controller
stick/neutral/deflection/release path. It does not claim physical-controller or
human playtesting. Current native input holds are transient by existing contract;
no new native continuation matrix is required or claimed for this guard-only edit.

Roots under `main_project/tests/.runs/`:

| Root | Result |
| --- | --- |
| `ph-attack-look-headless-54fe5403c2bc4b31b578853370c0d403` | Original25/28 reproduction described above. |
| `ph-attack-look-rendered-593dca8f206e4f22a38783b4eb924307` |124/125 checks passed after repair. The Press-once comparison sent motion in the same immediate interval as a Controls change, inside the existing post-settings view fence. Corrected the fixture to settle that fence before fresh motion; production fencing was preserved. Also made the release comparison occur before any fresh look input, without manually clearing pending state. |
| `ph-attack-look-rendered-4234097967d7453cb1e4263fb0fa2c22` |125 passing final-code Windows/D3D12 assertions, independent real camera/rendered command. |
| `ph-attack-look-headless-0416ec29144c428188b3e393bf55fadc` |124 passing final-code independent headless assertions. |

The focused launcher `tools/verify_ph_attack_look.ps1` records exact engine/native
DLL/runtime source/content/classic hashes and rejects changes during a run. It
does not run a preceding combat suite, import a copied project or build an export.
Only the known OS root-certificate diagnostic occurred in the final runs. The
independent final-code commands total **249 passing assertions**. Prior reports
remain preserved supporting/reproduction evidence, not extra final qualification.

Full combat regressions, comprehensive feature/project verification, broad
performance/stress sweeps and Windows exports remain **deferred, awaiting explicit
user instruction and authorization**. Existing IMP-019/PH/milestone acceptance is
unchanged; user interaction acceptance remains open.

Reproduce in PowerShell7:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_attack_look.ps1' -Mode rendered -Stage stock -TimeoutSeconds 240
```

Use `-Mode headless -Stage stock` for the independent headless command.

Changed files: the eight-line input guard/comment change in
`player_combat_input.gd`, the direct fixture selector in `startup_shell.gd`, new
`ph_attack_look_cases.gd` / `verify_ph_attack_look.ps1`, and the timing contract,
IMP-019 contribution notes and this evidence. Changes remain uncommitted; no
commit, branch switch, new dependency, native build or source-data mutation occurred.

Compacted exactly four owned inactive roots after launchers returned and ordinary
engine/decoder inventory was empty. Removed36 disposable files /1,687,747 logical
bytes after verifying24 archived unique-input members and30 retained evidence
hashes. Retained38 files /726,460 logical bytes in those roots, excluding the
small shared ledger; allocated storage unmeasured. Reports, failures, identities,
the rendered capture and unique disposable inputs remain. Exact containment,
no-reparse and archive/hash checks guarded runtime-tree removal. No earlier root,
real player storage, shared cache or external/reference/base source was touched.
Receipts: `main_project/tests/.runs/ph-attack-look-dev/cleanup-verification.json`
and `freshness.json`. Final review rechecked all491 recorded runtime inputs with
no changes; `git diff --check` passed. Deferred gates above remain pending.

Completed **20:48 EST (UTC−05:00)**, approximately11½ minutes elapsed. Existing
input/recognition behavior made the production repair small and shorter than
the initial estimate. User playtesting/interaction acceptance remains open.
