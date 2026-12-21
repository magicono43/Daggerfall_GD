# PH-27 / PH-14 — Quick use of magic items and potions

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement the dedicated quick-use picker in ordinary Explore Privateer's
Hold. Press G by default, inspect a carried potion or Cast When Used item,
then explicitly drink or activate it. Allow unidentified magic items through
both quick use and Inventory Use. Deliver the working interaction, focused
checks and documentation. Finish with a mod support review, repair in-scope
findings and retest.**

**User decision, December 21, 2026.** Match DFU here. The player can try an
unidentified Cast When Used item under its ordinary base name. Keep its
enchanted name and power details hidden. Using it does not Identify it.
Make the identification requirement moddable.
This supersedes the earlier implementation's Identify prerequisite, including
the secondary power on a Holy Candle. Preserve all other knowledge, custody,
action and resource rules. An unidentified potion remains drinkable under
its own existing policy.

## Starting point and authority

* Follow [AGENTS.md](../../../AGENTS.md) including timing, Default UI fidelity,
  Git, read-only sources and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Recheck HEAD, worktree, recent deliveries and live callers before editing.
  This assignment was prepared on clean `main` at `faeea6f`.
* Start with [IMP-033](../tasks/IMP-033.md) and [IMP-064](../tasks/IMP-064.md)
  for the [PH-27 selector](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#additional-scope-choices-to-review)
  and [PH-14 item use](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery).
  Follow [PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md),
  [IMP-002](../tasks/IMP-002.md) and [IMP-011](../tasks/IMP-011.md) for input
  and windows, [IMP-034](../tasks/IMP-034.md), [IMP-047](../tasks/IMP-047.md)
  and the affected [IMP-018](../tasks/IMP-018.md) and [IMP-023](../tasks/IMP-023.md)
  joins for item powers, drinking, casting and continuation. Scope is the
  interaction above, a bounded part of these tasks.
* Apply [UI-014-D02, rules 4–7](../../design/systems/UI/UI-014.md),
  [window routing](../../design/systems/UI/UI-002.md),
  [UI customization](../../design/systems/UI/UI-003.md), UI-004/005,
  [input defaults](../INPUT_DEFAULTS.md), CORE-016/018,
  [ITEM-015](../../design/systems/ITEM/ITEM-015.md),
  [ITEM-019](../../design/systems/ITEM/ITEM-019.md) D01/D03/D08,
  [ITEM-017](../../design/systems/ITEM/ITEM-017.md) D01/D04/D05/D09,
  [MAGIC-014](../../design/systems/MAGIC/MAGIC-014.md) and
  [MAGIC-016](../../design/systems/MAGIC/MAGIC-016.md). Respect
  [PROJECT-DATA-D01](../../design/GAMEPLAY_DECISIONS.md),
  [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions)
  and [state lifetime](../STATE_LIFETIME_POLICY.md).
* [Special loot](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries)
  already delivers Inventory Use. Reuse the [36 regular magic profiles](../evidence/PH-REGULAR-MAGIC-2026-12-20.md#ownership-and-deliberate-baselines)
  (22 Used) and [20 potion recipes](../evidence/PH-SPECIAL-ALCHEMY.md#current-state-and-execution).
  [Physical spellbook](../evidence/PH-27-PHYSICAL-SPELLBOOK-2026-12-13.md#reference-and-implementation)
  covers F, a different selector. [Weapon poison](../evidence/PH-08-14-WEAPON-POISON-2026-12-21.md#ownership-and-release)
  is a separate on-hit fact. None establishes quick use.
* Read [selection](../MAGIC_DEFINITIONS_SELECTION_CONTRACT.md),
  [casting](../MAGIC_CASTING_PIPELINE_CONTRACT.md#preparation-input-and-release),
  [item powers](../ITEM_PROTECTION_POWERS_CONTRACT.md#ph-regular-magic-integration-2026-12-20)
  and [equipment UI](../ITEM_EQUIPMENT_CONTRACT.md#stock-ui-and-supported-customization).
  Follow live bindings, spellbook v2 and current owners where older examples
  lag. Leave artifacts, new powers, enchanting, alchemy production, services,
  hotbars, new lights, loot distribution and unrelated spellbook work out.

## Trace the interaction before editing

Use the read-only [pinned DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Trace `Game/InputManager.cs` → `Game/GameManager.cs` → `Game/DaggerfallUI.cs`
→ [DaggerfallUseMagicItemWindow.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallUseMagicItemWindow.cs).
DFU uses U. Keep the project's approved **G** and rebound `magic_item`.
On push DFU refreshes in player collection order, one entry per item
with Cast When Used or potion, using `LongName` without testing identification.
Check `Game/Items/DaggerfallUnityItem.cs` and `Game/Items/ItemHelper.cs`
(`ResolveItemName`, `ResolveItemLongName`), including the hidden material
prefix. Compare `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs`
UseItem and `Game/MagicAndEffects/EntityEffectManager.cs` potion and
enchantment dispatch. DFU closes before dispatching the selected action.
Check its deferred close on a fresh toggle or Back press and release,
which input it consumes and what happens before the next gameplay frame.

* Measure `Game/UserInterfaceWindows/DaggerfallListPickerWindow.cs`,
  `Game/UserInterface/ListBox.cs` and the actual resources. Start with the
  transparent parent, centered 200×128 `PICK00I0.IMG` on 320×200,
  list at (26,27) sized 138×72, nine rows, default font and one-pixel
  spacing. Check 9×9 arrows at (179,10) and (179,108), track at (181,23)
  sized 5×82, thumb, clipping, shadows and normal/hover/selected colors.
  Audit `scripts/ui/classic_list_picker.gd` and `scripts/av/creation_art.gd`
  for reusable controls and media. Keep creation behavior independent.
* Match single click and navigation to inspect, double click or Enter to
  confirm, arrows, wheel, drag, dismissal and fresh bound-action toggle.
  Trace `SoundClips.ButtonClick` against the sound mapping and keep the
  confirmation click separate from an actual drink or spell cue.
  DFU's empty check emits `noItemToActivate` (“You have no usable magic item”)
  from `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`.
* Apply UI-014 deliberately where DFU skips or closes the window. Show a
  clear localized empty state with reachable Back, including on loss of the
  final entry. Provide safe highlighted detail, explicit Use, Back and
  refusal feedback with minimal additions to stock presentation. Keep a
  valid refused selection open with its reason. Follow the owner's successful
  handoff. Keep enhancements opt-in.

## Implement one shared rule and two real entry points

Paths below are relative to `main_project/`.

1. **Separate use from knowledge.** In `scripts/item/enchantments.gd`,
   `can_use` currently rejects every unknown unit. Replace that test with a
   validated, stable DATA policy for Cast When Used. For example, extend
   the existing power schema in `scripts/data/magic_loot.gd` and
   `content/items/magic_loot.json` with an optional boolean requiring
   identification. Stock and compatible omission allow unknown use.
   Let installed and loose content explicitly require identification and
   override it back to allowed. Reject malformed values at publication.
   Use the same effective rule for candidate discovery, Inventory,
   explicit use, readiness, source revalidation and applicable native restore.
   Honor locked definitions, signatures, dependencies and content tickets.
   Keep hidden power data with the owners. A view cannot grant permission.
2. **Disclose only what is allowed.** Membership and an available Use action
   may tell the player they can try the item. Show the permitted base label
   and physical facts until Identify. Preserve per-unit disclosure even for
   identical-looking units with different powers. Check `disclosure`,
   `scripts/item/magic_utility.gd`, `scripts/ui/inventory_names.gd`,
   `scripts/ui/inventory_info.gd`, Inventory filters, tooltips, icons,
   accessibility, sorting, prompts, HUD readiness, cancellation, refusals and
   replacement views. Use localized, replaceable text for new controls,
   details and reasons. No hidden true name, material, power, effect text,
   price or payload via alternate paths. Observable spell effects still
   happen. Neither activation nor condition loss grants knowledge. Keep
   Identify pending guards and reveal only authorized details on success.
3. **Open through normal input.** Trace `scripts/input/action_bindings.gd`,
   `scripts/input/binding_configuration.gd`, `scripts/input/action_input.gd`,
   `scripts/startup/startup_shell.gd` and `scripts/session/window_stack.gd`.
   `magic_item` already has priority after spellbook and before status.
   Complete the missing action in `scripts/session/session_shell.gd`.
   Follow `scripts/ui/spellbook_view.gd` routing, scoped holds, focus and
   consumed-input conventions. Respect pause and live `no_ui_pause`,
   other modals, remapping, text capture, controllers, focus loss, death
   and session retirement. Consume opening/closing gestures, held keys,
   repeats and the confirming click or release. Back, Escape and a fresh
   toggle leave no attack, cast, interaction, instant reopen or duplicate
   close. Restore the correct prior focus and release only owned gates.
4. **Build a fresh, detached list.** Use the real player requester from
   `core.interactions.player_inventory_context`, the ordered projection in
   `scripts/item/collections.gd` and owner-approved capability and display
   reads. Include one row per eligible carried entry, including equipped
   items once. Keep distinct same-name instances and exact potion units.
   Exclude remote containers, loot, inaccessible or unsupported items,
   plain lights, books, recipes, ingredients, maps, coatings and powers
   with only Held, Strikes or passive triggers. Distinguish a temporarily
   blocked action from a missing source. Never activate on open, rebuild,
   scrolling, highlight, sorting or Back.
5. **Validate the explicit choice.** See `scripts/ui/inventory_view.gd`
   (`_capture`) and `scripts/item/construction_owner.gd`
   (`resolve_use`, `use_item`). Bind the real requester, actor, session,
   inventory, custody context, typed ID, revision, action, current layer,
   render/window generations and content. Recheck on Use, including
   access, bindings, pending work and the exact resolved action. Never
   match by index, label or template. `SessionShell.use_inventory_item`
   specifically guards the top Inventory layer. Keep that guard intact.
   Give the picker its own validated entry and share owner dispatch and
   successful handoff where appropriate. Never spoof Inventory, accept
   arbitrary UI targets or call payment, effect or consumption internals.
   Invalidate covered, stale, repeated and late callbacks. Refresh by
   identity on relevant change, keeping focus safe if a row disappears.
   Never silently choose a neighbor or retry a different action.
6. **Preserve dual use.** In `scripts/ui/inventory_classic.gd`, Inventory
   Use still lights or douses a Holy Candle. Right-click in Use mode can
   activate its Used power under the same policy, even when unknown in
   stock. In the picker explicitly select `use_action = "enchantment"`.
   A refused or stale power must never toggle the light. Preserve
   `scripts/magic/casting.gd` handling of `light_burned` for the exact
   burning source, exhaustion and already released effects.

## Outcomes, lifetime and native continuation

* **Potion.** Route through ITEM to `scripts/magic/potion_use.gd`. Use the
  exact carried dose and its saved payload, including unknown potions.
  Preserve existing activity permissions independently of spell restrictions.
  A valid no-benefit drink still consumes one. An invalid attempt spends
  nothing. Close on success and deliver drink cue 349 once on commitment.
  For `drink_pending` preserve the owner's exact retry, recovery and capture
  block until resolved. Back, interruption or a second press cannot lose
  the remaining work, consume a neighbor or duplicate the effect.
* **Power.** Respect current MAGIC admission including silence and sufficient
  condition. A successful ready closes the picker and hands input back
  once. Defer automatic self-cast as Inventory does. Aimed casts require
  fresh gameplay input. Cancellation before release is free. Revalidate
  the same source, charge its declared condition cost (stock 10) once
  on committed release including miss or resistance, and preserve flight
  and effects after the last paid use breaks the source. Neither action
  spends player magicka, grants spell practice or replaces learned recast.
* UI owns only transient rows, focus and callbacks until refresh, close
  or retirement. ITEM owns custody, knowledge, dose and condition. MAGIC
  owns readiness, in-flight work and live effects. Specify the purpose,
  consumer and release point of any new state. Drop finished work once
  required delivery or recovery ends. Keep selector state, receipts and
  action histories out of SAVE. At supported boundaries restore current
  owner facts without replaying use, sound, payment or readiness callbacks.
  Respect existing capture blocks and incompatible content rejection.

## Focused evidence and cost

Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Before editing and after integration, from the repository root run
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-items`.
Use the same 32 zero seed bytes, opening clock, 60 fps settings, five-block
PH and eight forced SpecialLoot piles, disposable storage, matching import
cache and ordinary observers without extra captures or competing work.
Record each exact `main_project/tests/.checks/ph-crossing-headless-<guid>/`
root, `source-identity.json`, `special-items-fixture.json` and
`special-items-result.json`. Compare `observations.inventory_refresh`
elapsed_us, visible_buttons and carried_entries offline. Check four idle
frames without Inventory rebuild and correct use of the unknown dose.
The [earlier rendered redraw](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#determinism-and-cost)
is context only. For the new picker separately measure first open and
refresh as carried entries grow from a short list to more than nine rows
with duplicates and many ineligible items. Check closed idle, open idle,
scroll and highlight for needless scans, catalog copies or control rebuilds.
Keep live gameplay ticking where required. Rebuild on relevant changes
and protect exact selection. If shipped DATA domains, resources or record
counts change, run `& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
and reconcile deltas under AGENTS.md.

1. Smoke test definitions, resources, actions, real custody and fixture
   identities first. Add short maintained owner and picker stages. In
   `tests/enchanted_inventory_cases.gd` replace “Unknown power cannot be
   deliberately readied” with stock success and continued concealment.
   Move the refusal assertion to an actual stricter mod. Try unknown
   `regular-014` Light and `regular-013` Force Bolt via both interfaces.
   Assert the expected effect actually occurs and the same unit still
   shows its base name on reopening. Verify readiness feedback cannot
   disclose the spell name before the player has identified the item.
   Check two matching wands, Identify only one and verify the untouched
   twin stays hidden. Exercise an unknown dual-use candle, a strict
   refusal, unknown and identified potions, a final dose, interruption,
   cancellation, stale source and last paid cast.
2. Add selectable independent headless and rendered checks through the real
   PH input, window, ITEM and MAGIC path. Use controlled loot for reliable
   cases and demonstrate ordinary pickup → G → Use → gameplay. Check
   empty, mixed and scrolling lists, remap and priority, focus and Back,
   rapid confirmation, refusal then recovery, changed custody, pause/live
   updates and close/reopen. Compare focused stock captures with matching
   DFU states at comparable scale using available images and source
   measurements. Check long localized text, scaling, clipping, cue order
   and input timing separately. Record assumptions and unverified details.
3. Prove focused fresh-process continuation with compatible current saves
   for relevant settled doses, effects, unknown knowledge, supported
   readied item source and depleted condition. Check changed policy or
   source rejection where required. No restored picker or replay.
   Distinguish fixtures, actual providers, physical input and human review.
4. Reuse [special loot rendered evidence](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#rendered-checks-and-cold-readers)
   (`special-powers` run `d0f1766eec3d44e193a2790441785698`, 284 checks)
   and [alchemy writer and reader](../evidence/PH-SPECIAL-ALCHEMY.md#final-headless-writer-and-cold-reader)
   (`8b9db5e375bf4202a58da608d4fd4f5a`, 174 + 27) only for unaffected
   behavior after checking dependencies. The former Identify gate and
   changed consumer paths need fresh evidence. Existing adjacent selectors
   below do not cover the new window. Use the ones affected, batch fixes
   and rerun only invalidated observations.

```powershell
& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-powers -TimeoutSeconds 160
& ./main_project/tools/review_dungeon_treasure.ps1 -Mode headless -Focus alchemy-writer
& ./main_project/tools/verify_magic_selection.ps1 -Mode headless -Stage item-use-refusal
```

## Finish with the mod support review and delivery

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after integration. **Fix findings within this assignment and repeat the
affected publication, consumer, rendered or restore checks.**

* Through disposable real installed and loose roots prove stock unknown
  success, installed identification required, then a later loose override
  allowing use again. With the stricter rule verify neither entry point nor
  direct owner requests can bypass it. Show safe absence or refusal, zero
  spend, no secret disclosure, success after Identify and unchanged potion
  eligibility. Exercise changed winners, stable IDs and invalidation.
  Reject a malformed rule or reference atomically with the correct field
  and provider named. Preserve prior usable content. Omit only the faulty
  input and show an unrelated later valid customization survives rebuild.
  Provide a working mod example, defaults and precedence documentation.
* Support approved targeted edits and whole-selector replacement. Consult
  `scripts/ui/spellbook_views.gd`, `scripts/data/spellbook_profile.gd`,
  `content/ui/spellbook.json` and `scripts/startup/provider_boundary.gd`.
  Define stable picker targets and a bounded, disclosure-safe view contract.
  Verify translated labels, permitted sorting, layout, art, cues and a
  package-authorized replacement through the real window. Check
  pre-menu validation, trust limits, unavailable or failing factories,
  safe built-in recovery and stale callbacks. A view receives only
  allowed display data and scoped actions. Preserve accessibility, owner
  decisions, input consumption and exactly one settlement under overrides.
  Compare a representative added workload with stock at publication and use.
* Record the dated user clarification in current task and contract notes,
  [input defaults](../INPUT_DEFAULTS.md) and [loot provenance](../../../main_project/content/items/LOOT_PROVENANCE.md)
  including the candle. Preserve historical approvals and label the earlier
  Identify requirement superseded. Document source provenance, intentional
  DFU differences, changed files, checks, exact identities and roots, costs,
  reused evidence, failures, repairs and remaining gates. Give a short
  reproducible human route with an obtainable example, expected labels,
  activation, cancellation, Identify and a strict override comparison.
* Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md) for this task's exact
  inactive roots only. Keep compact evidence and necessary captures.
  Leave changes uncommitted for user review. PH-25, comprehensive checks,
  broad regression, performance or platform sweeps and Windows debug and
  release exports are **deferred, awaiting explicit user instruction and
  authorization**. Claim no parent, milestone or human acceptance.
