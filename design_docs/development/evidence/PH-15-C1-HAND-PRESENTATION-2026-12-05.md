# PH-15 C1 — stock hand presentation follow-up

Started 2026-12-05 10:31:04 EST (UTC−05:00), from clean HEAD
`3983a4d015d11b44ec51228a09b9074aa65921ad`.
User direction: hand switching selects the weapon in the same HUD presentation;
stock classic art should not be flipped for left-hand selection. This is recorded
as COMBAT-002-D20 and refines the earlier C1 presentation choice.

## Change and preserved boundaries

All 17 shipped classic profiles formerly declared idle/down/up in `mirror_left`.
The existing renderer used that list both to flip pixels and exchange the left/
right anchor. The shipped lists are now empty, with the user's direction recorded
in DATA provenance. Per-direction animation/anchor maps remain unchanged. No
renderer special case, new application preference or gameplay hand/source change
is introduced. The existing DATA validator, mod list overrides and dedicated hand
profiles remain available for intentional custom presentation.

No new state, delivery work or SAVE format is introduced. Logical selected hand,
owned equipment, attack capture, preparation and native restoration remain owned
by their existing interfaces. This neither implements dual wielding nor accepts
whole PH rows, M3 or a parent checkpoint.

## Focused rendered verification

Command: `main_project/tools/verify_ph_combat.ps1 -Mode rendered -Focus hands`.
The two small stages enter actual Explore PH, equip an owned dagger on the right
and mace on the left using stock inventory controls, then switch through stock Z.
They inspect idle and actual captured down/up/side strikes. A view-only reference
uses the identical captured source/time with right-hand presentation to compare
frame and anchor without changing COMBAT/ITEM facts. The second process publishes
a real `hand.mirror-review` package enabling only mace/down mirroring, checking
that mod opt-in remains available while idle/up/side retain ordinary treatment.

Godot 4.7.2 Windows rendered run
`ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c` passed **141 stock checks**
and **137 mod opt-in checks**. Reports:
[stock](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands-result.json),
[mod](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands-mod-result.json).
Source hashes, classic input identities, fixtures and engine logs remain in that
root. The only engine diagnostic was the expected root-certificate-store warning.
`git -c core.safecrlf=false diff --check` passed.

Reviewed actual rendered captures:
[right-selected dagger idle](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands/hand-right-dagger-idle.png),
[left-selected mace idle](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands/hand-left-mace-idle.png),
[stock mace down strike](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands/combat-hand-left-mace-down-strike.png),
[explicit mod mirror](../../../main_project/tests/.checks/ph-combat-rendered-604d6b27904641a38031b8e3fc992a1c/hands-mod/combat-hand-left-mace-down-strike.png).

Initial run `ph-combat-rendered-99c3a81275d149b8b5e09c5e4bbad2aa` passed the
stock stage but failed mod expectations: reusing the first stage's storage
automatically reopened locked stock content before installing the review mod.
The maintained runner now gives these independent variants isolated startup
storage; the existing kit writer/reader storage relationship is unchanged. The
successful rerun above verifies real package publication and field attribution.
The failed evidence remains retained and is not counted as passing.

Earlier kit, contact, SAVE and interruption evidence remains valid only within
its unchanged scope. Comprehensive checks and exports remain deferred, awaiting
explicit user instruction and scope authorization; human appearance review is open.

## Artifact retention

After all jobs ended and ordinary engine/decoder process inventory was empty,
compacted only the four explicitly listed owned roots (initial root, successful
root and its two stage roots). Containment/no-reparse checks and verified recovery
ZIPs preceded native PowerShell removal of disposable sandbox payloads. Removed
**38 files / 2,501,889 logical bytes**; no copied full builds/exports retained.
Reports, logs, captures and source/fixture identities remain. Independent
verification passed **38 recovery entries, 58 retained evidence hashes and 422
runtime source hashes**. See `main_project/tests/.checks/ph-hand-cleanup.json`
and `ph-hand-cleanup-verification.json`. No unrelated roots, player storage or
external data were changed; allocated/free-space savings are unmeasured.

Implementation and focused verification completed 2026-12-05 10:41:48 EST
(UTC−05:00), elapsed 10 minutes 44 seconds. Changes remain uncommitted.
