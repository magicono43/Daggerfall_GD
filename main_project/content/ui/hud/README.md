# DFU Minimal HUD mode icons

Unmodified `icon-grab.png`, `icon-info.png`, `icon-steal.png`, `icon-talk.png`
from the pinned read-only DFU 1.1.1 snapshot's `Assets/Resources/Icons/`.
Daggerfall Workshop copyright 2009–2023, MIT; see `DFU_LICENSE.txt`.

| File | SHA-256 |
| --- | --- |
| icon-grab.png | 538E58CF76E906F0E5A80D660D881A978B746AA40F1D00478B3EC05004C1373F |
| icon-info.png | 0DA9FB99D17295ADC81F610FB7216417DB5B724AD63EC6C0C2BE8FFC0F7DEFBC |
| icon-steal.png | C14D1611F6CEA0E859C74E90BBF318D1B042F09808FA163F1EB13529CD7AA9FF |
| icon-talk.png | 3BF72AC10D9C632EF1B78F62DBBB3091626E397C5AF1E3D7E498AD518A48C04C |

`hud_art.gd` declares replaceable `hud.mode.*` media targets and decodes these
optional images once. Classic compass/reserves and FONT0003 remain external,
read-only, through the active classic media source; their bytes are not bundled.
