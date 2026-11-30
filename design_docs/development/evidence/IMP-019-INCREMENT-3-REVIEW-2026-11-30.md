# Increment 3 — human encounter review

The increment is implemented and targeted-verified; appearance/gameplay acceptance
is yours. This is a bounded real-owner encounter with controlled absent MAGIC/
WORLD inputs, not a complete New Game, native SAVE or Increment-4 presentation.

From the repository, open the direct preview without running a test suite first:

```powershell
& ./main_project/tools/review_physical_settlement.ps1
```

If your terminal starts elsewhere or does not have PowerShell 7 on PATH:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -NoProfile -Command "& 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_physical_settlement.ps1'"
```

Each launch uses disposable storage. X toggles readiness, Z changes hand, right
mouse attacks in stock Press mode. Enter toggles the cursor, I opens the real
stock inventory, Esc opens the menu. Use **Finish encounter** or close the window
when done. The classic rat is an explicitly synthetic course actor. Physical
capsules remain authoritative but are not presented as replacement enemies.

1. Attack the nearby actor. Its real CHAR health falls; fatigue pays one captured
   swing cost, and ITEM condition/raw CHAR practice settle through their owners.
   The panel distinguishes resolved physical damage, actual primary loss and
   restoration. Direction bonuses can change the amount from the scripted
   left-swing assertion's fixed 12.
2. Enable **Enemy attacks**. Accepted NPC sensing/commitment now causes real player
   health loss. Turn it off to stop admitting new attacks; already committed work
   retains its obligations. This control is a fixture restriction provider.
3. Toggle **Classic enemy visuals**. Art visibility changes presentation, not
   collision, damage, random results or actor count. Hurt cues come from actual
   settled outcomes. Classic death omission means no corpse, not invisible loot.
4. Open the inventory and try a different equipped hand/source. Ordinary ITEM
   preparation and COMBAT timing still apply. First-person fist/weapon art,
   complete impact/audio/knockback and door/corpse/quest effects remain later work.

The independent rendered check and direct preview smoke use simulated stock input,
not physical-device qualification. The review establishes deterministic focus
while its explicit clock drives setup; independent pause remains blocking and is
covered by the owner fixture. Human judgement of appearance remains open.

Reviewed captures, preserved at their original child paths after cleanup:

- [Encounter ready](../../../main_project/tests/.runs/verification-rendered-29fd3bafdc8e4854881155f37a31cf30/project/tests/.runs/scenario-1/physical-encounter-ready.png)
- [Player hit](../../../main_project/tests/.runs/verification-rendered-29fd3bafdc8e4854881155f37a31cf30/project/tests/.runs/scenario-1/physical-player-hit.png)
- [Enemy hit](../../../main_project/tests/.runs/verification-rendered-29fd3bafdc8e4854881155f37a31cf30/project/tests/.runs/scenario-1/physical-enemy-hit.png)

See the [delivery ledger](IMP-019-INCREMENT-3-2026-11-30.md) and
[contract](../PHYSICAL_SETTLEMENT_CONTRACT.md) for controlled providers, retry
semantics and deferred readiness gates. No comprehensive checkpoint or export was
run, and none is authorized merely by reviewing/accepting this increment.
