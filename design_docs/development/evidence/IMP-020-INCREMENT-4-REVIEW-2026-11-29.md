# IMP-020 Increment 4 — visible attack course

This is a disposable, bounded review of the real COMBAT coordinator with real registered CHAR/ITEM/MOVE/LOC bodies. Hit results are explicitly controlled acknowledgements: **no damage, door mutation, native SAVE or full game entry**. Automated time/input is simulated and does not constitute physical-device testing or user acceptance.

Full-path launcher (PowerShell 7):

```powershell
& 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_enemy_attacks.ps1'
```

Without `-VerifiedReport`, it first creates a fresh independently rendered verification build and then opens the visible course. Preparation takes several minutes because it uses the complete current content composition. A matching retained report can be passed with `-VerifiedReport`; source/native/bank hashes are checked before reuse. `-SmokeTest` opens the same visible course, checks its actual lifecycle and closes automatically. Ordinary launch remains open for human review with a 24-hour build-retention expiry. Close the window when finished.

The green body is the enemy; the blue body is the captured intended player target. The white blade follows the captured simulation timeline and has no independent gameplay authority. Gold marks wind-up, a short red flash marks commitment, and green marks recovery/readiness. The panel shows stable actor/attack identity, intended target/source, phase, once-only marker, remaining interval, wind-up/recovery duration, controlled outcome and receipt count. The interval runs alongside animation and does not discard unfinished recovery.

Review these bounded behaviors:

1. Watch several attacks. Each has wind-up, one marker, recovery and a retained controlled result. Receipt count advances once per contact, including when visual frames skip.
2. Toggle **Pause eligible simulation**. Elapsed simulation, interval and blade hold; resume continues the same captured swing.
3. Toggle **Paralysis** during wind-up. That unfinished swing cancels and interval freezes. Clearing it allows a fresh decision after the remaining interval/opportunity; it does not resume the canceled swing.
4. Toggle **Knockback** during wind-up. The existing swing/interval can progress, while new starts wait. This is the restriction policy only; no actual displacement is simulated by that checkbox.
5. Move the target outside reach during wind-up. The captured attack can miss and never redirects or becomes a door bash. Return the target for future decisions.

Pause/paralysis/knockback/target controls belong only to this explicit review fixture. Desktop focus is isolated during this disposable timed review; ordinary product focus suspension remains separately checked. No settings are written to the user's normal app storage. Enhanced default On, saved Off and independent door capability retain their actual owner behavior.

The final [execution record](IMP-020-INCREMENT-4-2026-11-29.md) and machine audit identify exact reports, captures, native window/process, observed automated interaction/liveness, cleanup and retained build expiry. The later mod review and comprehensive checkpoint remain unstarted; broader verification awaits that review and separate explicit manual user permission.


Validated live launch: PID 18200 / native window 13370404, actual viewport handle matched. Heartbeats advanced 27→39 simulated seconds and 10→15 controlled receipts. All controls were left Off (unpaused, not paralyzed/knocked back, target in reach). The agent inspected the interactive layout but did not operate these controls with a physical device. The final report reused for this active build is [here](../../../main_project/tests/.runs/verification-rendered-47af701b488147eeb132a9c429e524c7/report.json); its 167 checks and independent 161-check headless counterpart retain exact input identities. Build expiry: 2026-11-30 11:48:32 EST; preserve while the native review remains active.
