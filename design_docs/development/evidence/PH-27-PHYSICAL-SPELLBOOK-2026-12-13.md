# PH-27 and IMP-064 physical spellbook use

## Reference and implementation

Static inspection of the pinned, read-only DFU 1.1.1 Release snapshot covered
`DaggerfallInventoryWindow.cs`, `DaggerfallUI.cs` and
`DaggerfallSpellBookWindow.cs` under `Assets/Scripts/Game`. The inventory item
callbacks send Use with the local or remote collection. `UseItem` checks the
item's override, quest handling and registered per-template delegate before the
built-ins. Its spellbook branch shows a no-spells message or posts
`dfuiOpenSpellBookWindow`. `DaggerfallUI` checks the carried collection and casting
animation, then pushes the Window. The selector's Exit closes its window and
the selected-use callback sets a ready spell and returns to the HUD. This trace
describes DFU source behavior. Original-executable behavior remains unverified.

- ITEM resolves General Use from the selected construction profile after checking
  the admitted actor/requester, exact item or stack identity, revision, custody,
  membership and current collection access. Quest-bound and other special-use
  records require their respective owner. General Use with no declared route
  and an unavailable explicit action both return a refusal. The bounded handler
  requires the book in carried custody. A visible remote book gives a retrieval
  message. The selected book can belong to a different valid profile or stack
  from another owned copy.
- The `item-construction-v1` `spellbook` profile declares the default
  `open-spellbook`; an optional `default_action` accepts `open-spellbook` or
  `none`. Existing shipped data carries the spellbook kind. Mods can patch the
  construction profile, the existing MAGIC access policy, the starting supplies
  and the spellbook view independently through normal publication. MAGIC
  checks the exact selected template when its requirement is enabled. The view
  uses the actor's common learned list, including the existing empty-state
  presentation. Opening consumes zero items, magicka and gameplay time attributable
  to the action, and creates zero knowledge entries or casts.
- Stock Inventory Use submits the selection to the session shell. The shell
  opens the existing spellbook over the same inventory layer. Back yields focus
  to the retained inventory item when it remains available. Successful readiness
  closes the spellbook, the exact inventory origin and the Character Sheet if it
  was the parent. This uses the normal input quarantine and automatic-release
  policy for the chosen spell. Failed readiness keeps the spell selection. The
  window stack owns pause, HUD, music and input holds for each layer, including
  the configured window pause policy.
- The synchronous ITEM/MAGIC check releases its detached result immediately.
  The spellbook view retains the inventory layer identity until close or
  retirement. If a replacement factory fails, the recovery window retains only
  the source identity, revision, custody context, actor/session and inventory
  layer needed by the shell to validate the built-in retry. Cancel, retry and
  retirement release that packet. Native SAVE uses existing ITEM possessions
  and MAGIC knowledge/casting participants. Menu state and recovery packets are
  transient and are never restored or replayed.

The extra work is paid only by an explicit Use or recovery retry. It consists of
an exact ITEM read, current custody checks, a construction-profile lookup and a
MAGIC policy lookup. There is no new idle activity or catalog traversal. The
existing selector still owns spell browsing, art and input. This increment adds
no runtime profile benchmark or SAVE schema change.

## Focused verification

Godot `4.7.2.stable.official.ed1daf0bf` on Windows, with repository base
`26f4852` plus the working changes, ordinary **Explore Privateer's Hold**,
the configured local classic source, a fixed actor seed and disposable user
storage. Each run retains `source-identity.json`, fixture, assertion report and
engine logs. The rendered course used native mouse picking. Controller input
was injected through the production input routes.

| Course | Outcome and evidence |
| --- | --- |
| Headless stock `item-use` | 58 passing assertions. Production owners and stock control signals in ordinary PH, including a blocked Ready after dropping the last carried book and session retirement. [Report](../../../main_project/tests/.runs/magic-selection-headless-3086156a384d41a390cdfc54e15663a8/item-use-result.json) |
| Rendered stock `item-use` | 59 passing assertions. Stock controls, exact source, duplicate activation, pause/input/HUD, Back focus, keyboard/controller, ranged Ready, direct hotkey, Character Sheet, ground retrieval refusal and access loss. [Report](../../../main_project/tests/.runs/magic-selection-rendered-8fcd4e2fa9e746a3be3e9c81ad204d07/item-use-result.json) · [Capture](../../../main_project/tests/.runs/magic-selection-rendered-8fcd4e2fa9e746a3be3e9c81ad204d07/physical-book-from-inventory.png) |
| Headless `item-use-mod` | 34 passing assertions. Published loose per-profile defaults, extra copies and learned access override. The package-attested view opens, Cancel restores the origin, and the fallback succeeds with the same copy. A production WORLD/ITEM custody move invalidates a later fallback and another copy remains usable. [Report](../../../main_project/tests/.runs/magic-selection-headless-f75d1f5e0b9b42cea1d62f418669c375/item-use-mod-result.json) |
| Headless `item-use-native` / `item-use-reader` | 16 writer and 19 fresh-process reader assertions passed. The stock save after closing the book restores the same physical identity, quantity and learned entries through normal load. The reader opens the restored book through stock Inventory Use without replaying any menu or ready state. [Writer](../../../main_project/tests/.runs/magic-selection-headless-5a3c38ffecbf4c7cb025f680e12eef78/item-use-native-result.json) · [Reader](../../../main_project/tests/.runs/magic-selection-headless-5a3c38ffecbf4c7cb025f680e12eef78/item-use-reader-result.json) |

Run via [verify_magic_selection.ps1](../../../main_project/tools/verify_magic_selection.ps1)
with the mode and stage above. Initial headless attempts exposed insufficient
process-frame settling and fixture shutdown. The maintained course waits for UI
rendering, checks dismissal using the actual controls and returns through title
retirement. The final rendered run covers the late synchronous invalidation of
inventory callbacks when the selector takes ownership.

After the owned processes exited, nine exact run roots were compacted. Each
`compaction.json` records its original runtime files and the hash-verified
archive containing retained settings, mod inputs, logs and native save inputs.
Stage reports, source identities and rendered captures remain in their original
locations. No copied build was used.

## Scope still open

Ordinary texts and passage restoration, maps, potions, lights, enchanted/item
powers, quest interception and composite mutating actions are separate work.
Parent and milestone acceptance, comprehensive verification and Windows export
qualification await their own approved checkpoints. Physical controller and
in-person review remain open.
