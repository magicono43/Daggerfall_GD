# M2 P2 ordinary-play review

**P2 is user-accepted, including its repairs**; see the
[acceptance record](M2-PLAYABLE-P2-ACCEPTANCE-2026-12-02.md). Individual numbered
checklist outcomes were not separately reported. Automated controls and reviewed
captures remain in the [delivery ledger](M2-PLAYABLE-P2-2026-12-02.md).
Run the maintained `main_project/project.godot` normally with ordinary persistent
development storage and configured classic data. No fixture/review command or
`.runs` content is needed. New Game remains the creator; use **Start M2 Encounter**.

1. Enter M2, walk/turn away from the opening and pause. Open inventory: it should
   show the authored Explorer with an empty inventory and usable stock controls.
   For the repaired 09:44 save case, also jump/crouch, traverse the log/step and
   walk off it before saving; those retained movement histories must remain usable.
2. Choose **Save → New Save**, enter a recognizable name and Confirm. Check the
   committed slot and its character/name/time/location details. The missing-preview
   placeholder is expected.
3. Quit normally through the discard/quit confirmation. Launch a fresh process
   using the same storage/content, choose **Load Game**, select the slot and load.
   Check saved position/facing, name/pools/inventory and restored textures/lighting.
   Resume walking and looking.
   Before moving or running, press Jump: the first fresh press should jump while
   standing. Try another jump after landing. Holding Space across a load must not
   replay a jump; releasing and pressing it again should work.
4. Save that loaded session again, then load it again. It should continue the same
   character/visit with one body and no possessions or grants appearing. Try the
   configured Quicksave control and confirm it stays in that character group.
5. Open Save and cancel New Save and Overwrite. Open Load and choose **Keep
   Playing** at confirmation. Check that the current session and committed slot
   remain usable. Pause/settings/resume and view/HUD controls should still work.
6. Return to title and start another M2 session. Its first Save picker should show
   a distinct character ID, while the earlier character's committed saves remain
   available through Load's character groups.

Automated failure injection covers rejected loads, failed overwrite, unsupported
native inventory factories and covered late recovery. This checklist does not ask
you to corrupt ordinary save files. No opponents/combat, loot, action doors,
spatial audio, matching preview or full M3 opening is claimed.
