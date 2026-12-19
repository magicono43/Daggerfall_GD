# Spell projectile/impact review

Use normal startup with your configured read-only ARENA2 and choose **Explore
Privateer's Hold**. The ordinary starter book contains Lesser Healing and Fire
Dart. F opens the spellbook. Inspect Fire Dart, choose Ready, close the selector
and make a fresh cast input while looking down the corridor. Existing HUD hands
precede release; the fire sprite travels along the real flight and bursts at its
actual wall/actor contact. Listen for a player cast cue and a spatial impact cue.
Lesser Healing uses its cast cue and real health result without a ranged burst.

Use normal Blood/Flashing and audio preferences. Reduced/Off should keep a steady
projectile. Mute and effects volume apply live; spatial impacts use the existing
falloff/muffling. Press Escape during the cast sound or open Inventory during
the impact. The animation should freeze while the sound finishes. Wait until
the clip ends, then close the window and check that it stays silent. Try the same
with Lesser Healing and Character Sheet. Save during a flight, then load.
Its sprite should reconstruct silently and subsequently impact once.

For isolated disposable storage and an interactive ordinary profile:

```powershell
& ./main_project/tools/verify_spell_presentation.ps1 -Mode rendered -Stage review -Interactive
```

This exercises stock real casting/effects before opening a fresh ordinary PH
spellbook for inspection. Close the window when finished. It does not install the
clinical NPC spells or replacement-media package used by `native`/`mod` checks.
The package fixture's green/blue sprites and tone are explicitly verification
inputs, not shipped replacement art. Review actual speakers/headphones separately
from the captured mixer evidence. Human acceptance and comprehensive/export gates
remain open; see the [execution ledger](MAGIC-SPELL-PRESENTATION-2026-12-09.md).
