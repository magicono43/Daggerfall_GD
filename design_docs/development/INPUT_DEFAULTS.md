# Input defaults

**PH-27 / PH-14, 2026-12-21.** G opens the dedicated magic-item and potion
picker through the rebindable `magic_item` action. F retains learned spells.
Inspect with navigation or one click. Use, Enter or double-click confirms.
A new toggle or Back (Escape) dismisses on release. An aimed power still
requires a fresh cast gesture and C can cancel unpaid readiness.
The user permits trying unidentified Used powers, including a Holy Candle.
See the [quick-use evidence](evidence/PH-27-QUICK-USE-2026-12-21.md).

IMP-019 Increment 1 consumes existing X / right mouse / Z through stock logical
input. Controls now exposes Gesture (default), Press-once and Hold-to-repeat,
gesture sensitivity/window scales (both 1), and left-hand bows (default Off,
changeable only without a character session). Recognition settings reset transient
input; an admitted swing retains its captured facts. See the
[player admission contract](PLAYER_ATTACK_TIMING_CONTRACT.md).

Keyboard/mouse choices confirmed by the user on 2026-11-18. Unlisted actions use the DFU ResetDefaults assignments from the inspected source. The first keyboard/mouse slot is assigned below and the second starts unbound. Physical key position is binding identity; displayed labels follow the active layout.

| Gameplay action | Keyboard/mouse |
| --- | --- |
| Move forward / backward | W / S |
| Strafe left / right | A / D |
| Turn left / right | Left Arrow / Right Arrow |
| Look | Mouse |
| Look up / down | Insert / Delete |
| Center view | Home |
| Float up / down | Page Up / Page Down |
| Jump | Space |
| Crouch | Left Ctrl, Toggle default |
| Slide | Unbound |
| Run | Left Shift |
| Sneak | Left Alt |
| Autorun | Middle mouse |
| Activate/interact | Left mouse |
| Gameplay cursor toggle | Enter |
| Ready/sheath weapon | X |
| Attack / bow draw-release | Right mouse |
| Switch hand | Z |
| Cast Spell — open spellbook selector | F |
| Recast spell | Q |
| Abort spell | C |
| Use magic item | G |
| Rest / transport | R / T |
| Steal / grab / info / talk mode | 1 / 2 / 3 / 4, top number row |
| Next / previous interaction mode | ] / [, added compatibly in IMP-021 Increment 3; controller slots start unbound |
| Character sheet | N |
| Inventory | B |
| Status | H |
| Vitals and disclosed effects | I (Assignment Y, 2027-01-01) |
| Quest log / notebook | K / J |
| Automap / travel map | V / M |
| Screenshot | F8 |
| Quicksave / quickload | F9 / F11 |
| Options/recovery | Escape, reserved |
| Developer console | Physical grave/tilde key, with or without Shift |
| Spellbook selector | F through Cast Spell |
| HUD visibility toggle | F7 |

**PH reading controls, 2026-12-20.** Use in Inventory opens a readable book.
Previous and Next accept clicks, the mouse wheel, Page Up and Page Down,
the arrow keys or the D-pad. Exit and Back close the reader. The Notebook
action (J by default) opens and closes earned map notes. These views consume
opening input and preserve the existing Back and controller bindings.
The [reading surface](evidence/PH-SPECIAL-READING-2026-12-20.md) is distinct
from the quest log and travel map.

**PH portable light controls, 2026-12-21.** In **B → Clothing & Misc**,
choose Use or Equip and select a carried light to light, switch or douse it.
Use on Oil opens the lantern list. Navigate with the arrows, Home / End,
Page Up / Down, wheel, pointer or controller. Confirm with Refuel, Enter,
double-click or controller Confirm. Back, Escape or B cancels the choice.
Info gives fuel or volume. Click a message or press Confirm to dismiss.
Right-click a Holy Candle in Use mode or press G for a separate eligible
Cast When Used power. Unknown powers remain usable unless their published
policy requires identification. See [the route and checks](evidence/PH-14-18-PORTABLE-LIGHTS-2026-12-21.md).

**Status and Vitals, 2027-01-01.** H opens the summary, then health, even
with active effects. I opens exact pools and all disclosed contributions in
either HUD layout. Both actions are remappable in Controls. Vitals starts
with the second keyboard/mouse slot and both controller slots empty. Existing
profiles keep explicit clears and custom bindings. If I is already assigned,
a missing Vitals action stays unbound with a notice. I retains Info, Inspect
and Identify in the respective inventory, map and service windows.
See the [Status contract](STATUS_INFO_CONTRACT.md) and
[shortcut priority](../design/systems/UI/UI-002.md#priority-parameters-and-configuration).

**Character Sheet implementation, 2026-12-08:** N opens the classic overview,
retaining logical-action remapping. Current owner facts, validated Rename,
attribute/skill details and Inventory navigation are implemented; undelivered
progression and related owners remain explicit. See the
[bounded Character Sheet contract](CHARACTER_SHEET_CONTRACT.md).

Cast Spell opens the spellbook selector, matching GameManager.cs in the DFU reference. Selection/readying and subsequent casting follow MAGIC-003 and UI-014, including automatic self-target policy. Opening the selector alone does not execute a spell.

Toggle crouch changes desired posture once per accepted press and retains MOVE-006's clearance and restore rules. The Hold/Toggle setting remains available. No collision or forced-posture rule changes.

Console accepts either Shift state on the same physical key, produces one toggle per fresh press, and consumes the input in its owning context. F7 is the separately rebindable HUD toggle.

## Controller baseline

The user's instruction retains DFU defaults for controls not listed. Use axes 1/2 for movement and axes 4/5 for camera with axis inversion off. DFU button 0 supplies left click, button 3 right click, button 2 middle click and button 1 Back. Physical labels are device-dependent. Additional gameplay buttons from the earlier draft are unapproved. Preserve the independently reserved Menu/Start recovery route required by MOVE-002. One explicitly selected gameplay controller remains the approved initial policy.

## Menu and binding capture

Confirm uses Enter or left mouse and controller A. Back uses Escape and controller B. Navigate with arrow keys, D-pad or eligible left stick. Preserve the independent reserved Menu/Start recovery route. Controller UI Confirm and Back have two configurable slots, with the first assigned initially. Capture waits for its opening input to release. Ordinary menu repeat belongs to UI and cannot repeat gameplay shortcuts.

Keyboard modifiers supported initially are Shift, Ctrl and Alt, one modifier per binding. Treat left/right identities explicitly and show them. Mouse buttons and wheel steps can bind discrete actions. Controller triggers can bind eligible discrete/held actions using a documented threshold and hysteresis. Axis assignment is separate from button capture. Invalid or unsupported inputs return a validation reason.

## Approved response defaults

The user approved these response defaults on 2026-11-18. Mouse horizontal/vertical sensitivity starts at 0.10 degrees per reported relative-motion unit, adjustable independently. Default inversion is off. Controller trigger press/release thresholds are 0.55/0.45. Controller cursor speed is 800 UI reference pixels/second at full stick, with the same linear deadzone mapping and resolution-independent UI coordinates. Keyboard look has smoothing off. Other camera rates and deadzones use the already approved IMP-011 values.

Run and Sneak initially use Hold with independent Hold/Toggle settings retained. A user may deliberately leave any nonreserved gameplay action unbound. Binding a shortcut executes only when its owner is available. Actual action support and eligibility come from the approved feature owner.

## Verification

Validate the complete map for overlapping contexts. Exercise keyboard and mouse together, a selected controller and device disconnect, reserved menu access, explicit conflict Replace/Cancel, staged resets and deliberate unbound persistence. Verify trigger hysteresis, mouse displacement and rate-based look separately. Test gameplay cursor speed at two viewport sizes and matched eligible elapsed time.
