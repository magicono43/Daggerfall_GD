# PH-14 / PH-18 — Portable lights and partial lantern refuelling

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot **4.7.2**.
**Implement working torches, lanterns, oil and partial refuelling in ordinary
Explore Privateer's Hold.** Include DFU's ordinary candle alongside the
existing Holy Candle. Connect acquisition, Inventory, actual illumination,
fuel, custody and native continuation. Deliver maintained focused checks
and documentation. **Finish with a mod support review, fix in-scope
findings and repeat affected checks.**

A player can light a torch, switch to a lantern, top it up while it burns,
keep the unused oil, drop and recover the bottle, save and resume. A spent
torch disappears. An empty lantern stays in the pack for the next refill.
Switching back to a partially used light resumes its own burn progress.

## Assignment and current foundations

* Follow [AGENTS.md](../../../AGENTS.md), including timing, Default UI
  fidelity, read-only sources, Git and verification limits. Use
  [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
  and [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
  Recheck HEAD, local work and newer evidence. Prepared on clean `main`
  at `e680b2f`, after the Inventory optimization review.
* Start with [IMP-064](../tasks/IMP-064.md), specifically its item action
  and physical light work for [PH-14/15/18](../PRIVATEERS_HOLD_RECREATION_REVIEW.md#exploration-items-and-recovery).
  Use the delivered [PH dependencies](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md).
  This bounded assignment includes affected parts of [IMP-017](../tasks/IMP-017.md)
  and [IMP-018](../tasks/IMP-018.md), [IMP-012](../tasks/IMP-012.md) water
  context, [IMP-014](../tasks/IMP-014.md) timing, [IMP-024](../tasks/IMP-024.md)
  presentation and [IMP-023](../tasks/IMP-023.md) continuation. Full IMP-064
  remains outside this assignment.
* Apply [ITEM-018-D01–D12](../../design/systems/ITEM/ITEM-018.md),
  [ITEM-015](../../design/systems/ITEM/ITEM-015.md), ITEM-002, ITEM-005/006/007,
  ITEM-010/013/019, [RULE-025](../../design/systems/RULE/RULE-025.md),
  [UI-013](../../design/systems/UI/UI-013.md), UI-002/003/004,
  [gameplay decisions](../../design/GAMEPLAY_DECISIONS.md#item-018-interview-decisions),
  PROJECT-DATA-D01, [approved architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md#approved-decisions)
  and [state lifetime](../STATE_LIFETIME_POLICY.md).
* Reuse [Holy Candle](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#implementation-and-source-boundaries),
  [quick use](../evidence/PH-27-QUICK-USE-2026-12-21.md#binding-commitment-and-release),
  [fresh grants](../evidence/IMP-017-INVENTORY-GRANTS-2026-12-21.md),
  [Inventory repairs](../evidence/INVENTORY-OPTIMIZATIONS-MOD-REVIEW-2026-12-21.md#findings-and-repairs)
  and [crossing](../evidence/PH-21-CROSSING.md#delivered-boundary).
  Preserve [fixed lighting](../evidence/PH-18-DISTANCE-LIGHTING-2026-12-16.md),
  ambient levels, spell Light and held effects independently.

## Trace sources and choose replaceable defaults

Before editing trace the [pinned DFU 1.1.1 scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/).
Check `Game/Items/ItemEnums.cs`, `Game/Items/DaggerfallUnityItem.cs`
(`IsLightSource`, initialization and stacking), `Game/Formulas/FormulaHelper.cs`
(`IsItemStackable`) and `Game/Items/ItemHelper.cs` starting supplies.
Compare the pinned templates to [the published inputs](../../../main_project/content/items/dfu-item-templates.json)
and real inventory art. These are source-based starting values for
replaceable profiles. Document units, mappings, any corrections, licensing
and intentional differences in [item provenance](../../../main_project/content/items/PROVENANCE.md).

| Template | Stock item | Fuel units from hitPoints | Range from capacityOrTarget | World texture archive / record |
| --- | --- | ---: | ---: | --- |
| 247 | Torch | 50 | 14 | 210 / 6 |
| 248 | Lantern | 100 | 16 | 200 / 10 |
| 252 | Oil | 25 per bottle | — | 205 / 3 |
| 253 | Candle | 16 | 8 | 210 / 3 |
| 269 | Holy Candle | 20 | 10 | 210 / 4 |

* Follow `Game/UserInterfaceWindows/DaggerfallInventoryWindow.cs` local
  and remote item clicks, UseItem, active background and transfer through
  `Game/DaggerfallUI.cs` MessageBox, dismissal and refresh. Compare
  `Game/Entities/PlayerEntity.cs` LightSource and `Game/EnablePlayerTorch.cs`
  Update with item lighting enabled. DFU uses condition, a shared timer,
  range from template, 1.25 intensity multiplier and guttering below
  three. Verify the stock art, click route, sounds and feedback timing.
* Apply the approved project differences. DFU can pick the first
  nonquest lantern and remove a whole oil unit only if it fits. Here
  the player chooses the exact target and keeps any remainder. Track
  fuel separately from condition and enchantment cost. Retain fractional
  burn per unit. Never supply an automatic infinite light or change dungeon
  brightness to disguise missing illumination.

## Get real items into play

Paths below are relative to `main_project/`. Follow [construction](../ITEM_CONSTRUCTION_CONTRACT.md),
[fresh-entry outfits](../ARMOR_PRESENTATION_OUTFITS_CONTRACT.md#authored-definitions-and-fresh-selection),
[collections](../ITEM_COLLECTIONS_CONTRACT.md#requests-planning-and-commitment)
and [capacity](../ITEM_CAPACITY_TENDER_CONTRACT.md).

1. Add a selectable **Portable lights** Fresh-entry outfit in
   `content/scenarios/ph_geometry.json` through the existing title control.
   This is a proposed PH review loadout. There are 13 choices under the
   current limit of 16. Include a practical weapon, the usual supplies
   and coins, a torch, ordinary candle, two independently selectable
   lanterns and at least two full bottles together. Start unlit. Preserve
   existing outfits, default equipment, actor, encounter and loot odds.
   A normal player must be able to exercise the full feature without a
   harness, save edit or debug grant.
2. Trace `scripts/data/m2_scenarios.gd`, `scripts/data/slice_item_kit.gd`,
   `scripts/session/m2_entry_provider.gd`, `scripts/session/native_local_provider.gd`
   and `scripts/item/construction_owner.gd` from candidate validation through
   preview, capacity, allocation, insertion, grant acceptance and restore.
   Entries currently assume equipment/ammo, supplies use `_fresh_spellbook`
   and the equipment grant adds provenance rejected by plain special items.
   Extend the typed path narrowly. Validate kit membership and legitimate
   provenance without blocking identical oil from stacking. Grant once
   on fresh entry only, with no RNG draw or unacknowledged delivery.
   Verify the original default and a prior outfit still start unchanged.
3. Extend `scripts/data/item_construction.gd`, `scripts/data/item_collections.gd`,
   `content/items/collections.json` and relevant profile contributions.
   Oil currently declares `pending.oil-v1` with substance and volume.
   Bind real semantics for full, partial and disposable empty units.
   Light profiles must work outside the religious type. Keep existing
   `content/items/religious.json` and valid candle overrides working.
   Check initialization, `special_record`, `scripts/item/magic_utility.gd`,
   encounter eligibility, Info, icons, movement, capacity and native
   validation against actual evolving contents. Preserve ITEM's exact
   mass and price rules. Declare the bottle weight policy explicitly.

## Implement the interaction and settlement

* Follow [Inventory UI](../ITEM_EQUIPMENT_CONTRACT.md#stock-ui-and-supported-customization)
  and [bindings](../INPUT_DEFAULTS.md). Trace `scripts/ui/inventory_classic.gd`,
  `scripts/ui/inventory_view.gd`, `scripts/ui/inventory_info.gd`,
  `scripts/session/session_shell.gd` and ITEM `resolve_use` / `use_item`.
  **B → Use** on a carried light toggles it. Match DFU's local Equip
  shortcut for lights through the same checked toggle. Keep oil under
  Use. Require carried custody for both ends. Preserve existing remote
  pickup, equipment, removal, quantity and refusal paths. No stock hand
  slot, silent weapon change, fallback action or implicit enchantment.
* Use on oil selects that exact bottle or one homogeneous unit from the
  selected stack. Present a focused classic lantern choice with disclosed
  names, remaining fuel/capacity, active indication, explicit confirmation
  and Back. Use the closest DFU list pattern and current scoped controls.
  Distinguish same-name units without internal IDs. Keep full, missing,
  incompatible and inaccessible outcomes truthful. Do not silently choose
  a replacement. Inspect, scroll, cancel and reopen without mutation.
* Keep Inventory available after toggle or refill. Restore selection,
  scroll and focus safely. Cover keyboard, pointer, controller, pause,
  live `no_ui_pause`, held input, duplicate presses and recycled rows.
  Check the gold active tint (0.6, 0.5, 0, 0.5), Misc visibility, stack
  count versus volume, remaining fuel and warning. Use replaceable,
  localized text. Check `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`
  rows 832–837, keys `lightDouse`, `lightLight`, `lightDies`, `lightEmpty`,
  `lightRefuel`, `lightFull`. Substitute the disclosed item for `%it`.
  Match click-to-dismiss feedback and HUD depletion, with accurate new
  wording for partial transfer and missing targets. Keep the existing
  localized override paths and avoid duplicate cues or raw internal statuses.
* Retain the December 21 decision. A Holy Candle's primary action controls
  the flame. Right-click in Use mode and G independently select an eligible
  Cast When Used power, including unknown items unless the mod requires
  identification. Ordinary lights and oil stay out of G. Preserve hidden
  details, `scripts/magic/casting.gd` `light_burned`, exact-source tracking,
  exhaustion cancellation of unpaid aim and already released effects.
* ITEM revalidates requester, session, actor, custody, bindings, exact
  typed source and destination IDs, revisions, content, access and
  protection before commitment. The shell validates layer, render and
  window generations. Only proven uninterrupted burn on that same active
  source may advance a live selection. Recompute capacity at commit.
  Keep live refuelling usable and reject stale callbacks after movement,
  source switch, coverage, repaint, retirement or replacement.
* Use `scripts/item/collections.gd` planning, admission and commit rules.
  Validate the entire split, quantity, ID allocation, load, membership,
  destination and provider plan before any mutation. For stock 1:1 units
  transfer `min(bottle volume, capacity − lantern fuel)` with checked
  arithmetic. A full target changes nothing. A partial pour keeps the
  bottle and its remainder. Consume exactly one disposable bottle when
  emptied. A split isolates one unit before mutation and leaves the
  original stack's other units intact. Keep numeric membership order and
  invalidate the relevant collection revision so `scripts/item/capacity.gd`
  sees the right load after split, consumption or exhaustion. Check its
  cached result against the actual possessions. Never merge unequal contents,
  erase partial state or silently refill on transfer. No separately
  committed split that survives a rejected pour. Repeated confirmation,
  interruption or retry cannot pay or credit twice.

## Burn, lifetime and SAVE

* Extend `scripts/item/portable_light.gd`. The current validator requires
  positive fuel, restore recognizes religious items only and exhaustion
  always calls `retire_used_unit`. One active carried light per player.
  Validate the replacement before dousing the previous one. Split one
  eligible stacked light safely when applicable. Dousing, switching or
  a successful transfer out retains fuel and progress. Extinguish within
  the checked transfer, including drops. Failed moves leave the flame
  untouched. No automatic recipient ignition. Check destruction and
  `scripts/item/visit_custody.gd` during exit and successful re-entry.
* Use eligible CORE intervals in the session shell and existing TIME
  contract. Debit one unit per **20 active unpaused seconds**, carrying
  sub-interval nanoseconds and processing all elapsed whole intervals
  up to exhaustion. No duplicate packet, pause, wait, travel, loading or
  offline debit. Active refill preserves light, residual time and cadence.
  Zero extinguishes once. Retain empty refillable lanterns, retire ordinary
  spent torches and candles once. No generic damage, Breaks or spell fee.
* Reuse `scripts/move/placement_authority.gd` `traversal_water_context(true)`
  at the carried source's breathing point. Validate activation, continued
  eligibility and restore. Submersion douses ordinary flames with fuel
  retained. Surfacing does not relight. Swimming alone is insufficient.
  Keep waterproof overrides. AV `sync_carried_light` projects current
  range, energy, color and low-fuel flicker only. Rendering and its RNG
  never govern fuel or gameplay. No orphan light after retirement.
* Follow [ITEM persistence](../ITEM_PERSISTENCE_CONTRACT.md#preflight-and-publication)
  and [native owners](../SAVE_NATIVE_OWNER_CONTRACT.md). Generalize the
  one-lit-unit check in `scripts/item/persistence.gd` and rebuild the
  active reference from validated current possessions. Preserve identity,
  fuel, fraction, volume, ownership, compatible definitions and clock.
  Reject corrupt, duplicate, orphaned or incompatible state before live
  replacement. No auto-ignition, new fee, refill, replay or silent migration.
  UI selections live only for the current interaction. Retain unfinished
  work only for a named recovery consumer until settled, or explain a
  brief capture block. Document purpose, consumers and release of each
  record. No permanent operation history.

## Focused checks and cost

Before editing and after integration use [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling)
from the repository root. Run
`& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-items`
with the same Godot 4.7.2 install, warmed import cache, 60 fps cap,
32 zero seed bytes, DATA opening clock, five-block Explore and eight
controlled SpecialLoot piles. Use fresh disposable storage, ordinary
observers, no extra capture and no competing measurement. Record both
exact `main_project/tests/.checks/ph-crossing-headless-<guid>/` roots,
`source-identity.json`, `special-items-fixture.json` and
`special-items-result.json`. Compare `observations.light_100_intervals_us_false`
and `light_100_intervals_us_true` offline for 100 one-ms packets with
the flame off/on. Protect exact boundary, active ID and custody results.
[Earlier timings](../evidence/PH-SPECIAL-LOOT-2026-12-20.md#determinism-and-cost)
predate Inventory changes. Keep idle work constant, at most the needed
water sample per active interval and no repeated pack scan, sort, provider
lookup or grid rebuild per burn tick. Compare picker open and refresh
with two lanterns and a scrolling list separately. Check startup with
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`
for shipped DATA changes. Reconcile every delta and repeat after fixes.

1. Smoke test profiles, exact art, publication, outfit preflight and carried
   identities first. Add small selectable maintained checks for transaction
   and clock failures, then real entry, independent headless and rendered
   play, and a separate-process writer/reader. Extend existing launchers
   and document actual new commands. Use disposable roots.
2. With two full 25-unit bottles and a burning **98/100** lantern 19 seconds
   into its interval, transfer **2**. Expect 100, one full bottle and the
   separated bottle holding 23. One more eligible second leaves 99.
   Pour that same 23 into a second empty lantern, retire just that bottle
   and keep the other flame unchanged. Check conservation, mass, IDs and
   focus. Exercise no space, incompatible oil, denied split, stale or
   double confirmation, failed transfer, successful drop and recovery.
3. Check just before and at the boundary, long and repeated intervals,
   switching, failed switch, paused and live UI, rest/loiter, submersion,
   empty-lantern reuse and final torch depletion. Save with a burning light
   and partial bottle, cold-load, cross the next boundary and verify no
   replay. Cover a depleted lantern, consumed torch, incompatible load and
   PH departure/return. Separate controlled wet-point evidence from actual
   dry PH gameplay. No new swimming area is required.
4. Compare focused stock Godot renders at comparable scale with available
   DFU references and source measurements. Check the same cave view unlit,
   lit, low and extinguished, Inventory tint and Info, selection, refusal
   and partial refill. Check clipping, translation, focus, dismissal and
   cue timing separately. State assumptions and unverified details.
5. Reuse `tests/special_loot_visit.gd`, `tests/enchanted_inventory_cases.gd`,
   `tests/quick_use_cases.gd` and Inventory harnesses. The
   [earlier candle case](../evidence/IMP-018-INVENTORY-PERFORMANCE-2026-12-21.md#reproduction-and-retained-evidence)
   (rendered `d564f11d63fc4e269185f8c1fabc0e42`, 166) and
   [quick-use writer and reader](../evidence/PH-27-QUICK-USE-2026-12-21.md#focused-checks-and-cost)
   (rendered `5d6ad26c5f3742d1b12bd130858ca2f0`, 182 + 16) establish
   earlier behavior. Recheck affected controls, timing and persistence,
   adapting fixtures to dismiss new feedback through production input.
   Preserve other valid evidence after checking dependencies. Existing
   adjacent selectors include `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus special-powers`
   and `& ./main_project/tools/verify_ph_crossing.ps1 -Mode headless -Focus quick-strict`.
   Neither covers the new refuel operation.

## Finish with a mod support review and delivery

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md)
after implementation. **Repair in-scope defects and rerun affected checks.**

* Exercise real publication and consumers with an installed mod changing
  burn interval, capacity or bottle volume, waterproofing and a visible
  warning or light property. Override one field again with a loose file.
  Verify precedence, unrelated fields, actual transfer, burn, Inventory
  and rendered output, then compatible continuation. Exercise custom
  stacking and an alternative supported exhaustion/container disposition.
  Check translated prompts, selected Inventory replacement and normal
  callbacks without granting views mutation authority.
* Reject invalid rates, capacities, incompatible fuel references and
  unavailable providers with precise attribution. Prove atomic rejection,
  stale-ticket invalidation and recovery by omitting only the faulty input
  while retaining a later valid edit. Exercise the repaired candidate.
  Document working mod examples, compatibility and remaining limitations.
  Keep separate clock, equipment-hand, multiple-source and placed-light
  extensions under ITEM-018's full owner gates. Refuse unsupported requests
  explicitly. No new world-light simulation, weather, crafting, vendor
  system, loot rebalance or automatic infinite-light mode.
* Update affected tasks, contracts, PH records, controls, provenance,
  reviewed DATA inventory and focused evidence. Report changed files,
  findings, repairs, checks and exact roots, identities, costs, retained
  evidence, exclusions and a short human route. From Fresh-entry outfit
  choose Portable lights, light a full lantern, close Inventory and play
  until its first debit. Use the oil on that lantern, confirm 24 units
  remain in the opened bottle, then save and reload. Include a quick
  way to see depletion with a disposable override.
  Follow [run cleanup](../RUN_ARTIFACT_CLEANUP.md) for exact
  current-task inactive roots only. Keep compact evidence. Leave changes
  uncommitted for user review.
* PH-25, comprehensive qualification, broad regression, performance or
  platform sweeps and Windows debug/release exports remain **deferred,
  awaiting explicit user instruction and authorization**. No whole
  IMP-064, ITEM-018, PH, milestone or human acceptance is implied.
