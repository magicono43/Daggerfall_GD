# IMP-059 — Playable Fast Travel in M3

Implement the [fourth M3 assignment](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#fast-travel)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
Complete the quote portion of [IMP-059 Increment 1](../tasks/IMP-059.md#approved-travel-increments)
and the **M3 portions of Increments 2 and 3** in one assignment. Continue through
departure, elapsed consequences, playable arrival, native continuation
and the final mod support review with repairs. Follow
[AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. Leave changes uncommitted.

## What the player must be able to do

From a real street, press **M**, find a known town in another map cell,
choose how to travel, see the time and price and confirm the trip. Arrive
in the right town at the quoted time with the correct gold and effects.
Walk, open the local map, inspect a building, use an accessible door and
return to the street. Save, load in a fresh process and travel back.
Demonstrate both a free camp journey and a paid inn journey on foot.
Keep walking and ordinary building and dungeon crossings usable.

Ship this on the existing **New Game → created character → Privateer's
Hold → exterior** and **Load Game** paths with test hooks off. Preserve
the same actor, inventory, calendar, effects, knowledge and world. One
ordinary trip must connect the real owners from selection to arrival.
A calculator, preview, test-only route, coordinate warp or sequence of
isolated fixtures cannot establish completion.

**Test from the nearest useful state.** Use a compatible outside save or
short DEV-014 owner setup on the departure street with a known destination
and real carried coin. Use ordinary controls for the trip and subsequent
interaction. Skip character creation, the PH walkthrough, `journey`,
`corridor` and the long approach to town. Keep setup shortcuts out of the
player menu. Never substitute a fixture placement for the arrival under test.

### Suggested first route

Check [Gothway Garden](../evidence/IMP-026-2-MAPS-2026-12-23.md#try-it-in-the-game)
(`packs/classic#place-04328`, [109,159]) and
[Burgley](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md#trying-the-generated-route)
(`packs/classic#place-04329`, [111,159]) in region 17. Both have stock
street and door evidence. The current map checks find Burgley remotely.
Gothway's `shop-east` now reads **First Class Supply Store** in stock
English per the [corrected naming evidence](../evidence/IMP-026-2-MAPS-2026-12-23.md#vanilla-names).

Verify exact grants, intervening land, actual origin, marker candidates,
opening hours and measured trip terms before relying on that pair. Pick
another proven stock pair if needed. Pin the inputs and independently
calculated expected samples, minutes, charges, arrival poses and access
conditions in tests. Include the correct street or exterior approach
for each supported site type. Support eligible published sites through shared
rules, including declared and automatically assembled destinations.
Never hardcode this pair or promise that every known site can be entered.

## Authority and scope

Recheck HEAD, local edits, callers and evidence before coding. Preserve
user work. The user accepted [IMP-026 Increment 2](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
at `c24e4b0c`, including TIME-012 selection through preview, after
[Playable World Locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance).
PH and M2 stay closed. Leave the old runner alone.

- Read [IMP-059](../tasks/IMP-059.md), the [scoped dependency order](../DEPENDENCY_GRAPH.md#m3-delivery-order),
  [approved gameplay](../../design/GAMEPLAY_DECISIONS.md) and
  [architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md),
  especially GAD-01/03/04/05/06/07/08/11. Follow
  [state lifetime](../STATE_LIFETIME_POLICY.md) and
  [randomness](../RANDOMNESS_CONTRACT.md).
- Reuse accepted [IMP-014](../tasks/IMP-014.md), [IMP-017](../tasks/IMP-017.md),
  [IMP-023](../tasks/IMP-023.md), [IMP-025](../tasks/IMP-025.md) and
  [IMP-057](../tasks/IMP-057.md). Supply the [IMP-035 environment](../tasks/IMP-035.md#approved-environment-increments)
  and [IMP-039 trip UI, recovery and checkpoint](../tasks/IMP-039.md#fixture-and-owner-handoff)
  needed for this trip now. The wider cards retain their own gates.
- [M4 integrations](../tasks/IMP-059.md#m4-integrations) include full
  progression and rest, transport, ships and aboard origins, banking and
  credit, wider threats, legal, property, guild and specialized services.
  Enable only choices whose required providers are valid. Keep unsupported
  alternatives honest. Full IMP-037, merchant population and banking are
  unnecessary for carried inn coin. Keep Fast Travel separate from free
  guild teleportation and summoning. Leave IMP-027 population, live quest
  deadlines and journal providers, IMP-026 Increments 3–4 and IMP-038
  world/quest restore to their scheduled work. Revisit the same route
  with those providers later.

## Trace the stock interaction first

Follow **Default UI fidelity** in AGENTS.md. Before editing, trace the
[pinned DFU scripts](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/)
from `Game/DaggerfallUI.cs` and `Game/UserInterfaceWindows/DaggerfallTravelMapWindow.cs`
to `Game/UserInterfaceWindows/DaggerfallTravelPopUp.cs`. Inspect Setup,
toggles, UpdateLabels, Begin, warning, funds check, cancellation, countdown,
`performFastTravel`, fades and dismissal. Check `TRAV0I04.IMG`,
`GreenCheckbox`, actual fonts, coordinates, keys, scroll, focus, button
sounds, localized refusals, TEXT.RSC 1010 and 454. Compare
`Game/Utility/TravelTimeCalculator.cs` and `Terrain/StreamingWorld.cs`
with the approved rules below.

Match the stock appearance and interaction from the first pass. Preserve
approved differences including browsing while departure is blocked,
precise terms, corrected route arithmetic, actual committed progress
and delayed arrival success. Use the closest stock pattern for added
information. Keep enhancements opt-in. Document provenance, licensing,
corrections and uncertainties. Reference, base and external classic data
stay read-only. Paths below refer to [main_project/scripts](../../../main_project/scripts/).

## Increment 1 · From World Map to a checked quote

### Keep one selection path

`session/session_shell.gd` dispatches `travel` to `place_map.open(false)`.
Follow `ui/place_map_view.gd`, `ui/place_dialog.gd` and
`time/destinations.gd` through `choose` and `preview`. The current result
contains `site`, a detached destination and origin, `travel_ready:false`
and an unavailable reason. Dismissing the child cancels the choice.
`current()` rejects a busy CORE. Revalidate the live selection before
handoff, transfer only the required facts to TIME and give the trip its
own session-scoped operation. Never rely on a closed window or a copied
preview as admission.

Preserve [TIME-012](../../design/systems/TIME/TIME-012.md) for pins,
picker, search and authorized journal links, including same-name and
same-pixel choices. Check WORLD's current exact disclosure and applicable
authority again at commitment. Expiry with another valid exact source
preserves access. Hidden and partial knowledge cannot supply precise
terms. Preserve filters, viewport, focus and valid options on Back or
rejection. Browsing, setup, toggles and decline have no gameplay effects.

### Calculate one route

Apply [TIME-013](../../design/systems/TIME/TIME-013.md). Resolve actual
committed origin and movement context through `world/spatial_frame.gd`,
`world/local_session.gd` and MOVE. `world/place_maps.gd` supplies display
context. Its town can be redacted. Bind stable site and geographic
identities, geography revision, profile, calendar and actor capabilities.
Check `data/geography_inputs.gd`, `data/terrain_inputs.gd` and the
[geography adapter](../../../main_project/scripts/data/GEOGRAPHY_INPUTS.md).
Use authoritative climate, traversability and political samples with
their actual offsets. Keep timing groups separate from weather mappings.

- Try the deterministic direct grid path first. Exclude origin, include
  destination, count each diagonal once and enforce crossing rules.
  If blocked, find a least-time eligible detour with deterministic ties.
  Ship off forbids ocean. Distinguish proven no path from missing inputs
  and incomplete search. Same-cell estimates preserve both IDs and give
  zero intercell time. Require explicit admission for any such move.
- Use checked whole minutes and the exact terrain table. Land time is
  `floor(floor(102 × T / 256) × (512 − M) / 256)`. Foot T is 256.
  Apply the camp factor `floor(300 × step / 256)` per applicable step.
  Cautious uses the sum. For reckless travel, halve each running total
  with floor, then subtract the previous halved total to get that step's
  duration. Convert using 60,000 ms per minute with overflow checks.
  Honor validated overrides. Keep authored estimation assumptions usable
  independently of player options without creating a live quest.
- Return ordered cells or equivalent segments with offsets, terrain,
  mode, region, exposure, land/sea totals and applicable boundaries.
  Use the same adjusted timeline for estimates, risks, pricing, progression
  and interruption location. No stock extra wait for morning or dusk.
  Quote any supported mod wait up front with valid exposure context.

### Price, disclose and confirm

Follow [TIME-014](../../design/systems/TIME/TIME-014.md),
[UI-020](../../design/systems/UI/UI-020.md) and the applicable
[ECON-018](../../design/systems/ECON/ECON-018.md) boundaries.

1. Offer cautious/reckless and camp/inn for eligible overland travel.
   Disclose duration, itemized charges, eligible waivers, required tender,
   available funds, known risks and specific safe reasons for restrictions.
   Stock overland camping costs zero. For positive land time with inns,
   charge 5 carried gold per nonwaived slot. Price the first land leg
   and each further 24 cumulative land hours strictly before the end.
   At a join use the next land region.
   Virtual stays create no booking, access, shelter or sleep benefits.
   Keep waiver, benefit and transport decisions with their owners.
2. Check living actor, stable exterior origin, exact destination, current
   route and capabilities, applicable threat and other owner vetoes,
   equipment, time-sensitive exposure and known placement prerequisites.
   Keep the map browsable on refusal. Use MAGIC knowledge directly,
   following [condition knowledge](../MAGIC_CONDITIONS_CONTRACT.md#knowledge-and-native-save).
   Warn that a known disease or poison can progress and require affirmative
   consent. Reveal no hidden conditions. Respect [MAGIC-028](../../design/systems/MAGIC/MAGIC-028.md)
   where applicable, including daytime vampire departure restrictions.
   Disclose authorized foreseeable exposure. Permission to leave confers
   no protection in transit. Keep absent transformation providers explicit.
3. Require deliberate confirmation even for free travel. Bind the quote
   revision, actor, origin, destination, options, accepted terms and
   disclosed risk consent to one attempt. Recheck immediately before
   payment. Changes to route, duration, risks, fees, waivers or required
   tender require a short change notice and fresh consent. Decline,
   cancelled warnings, invalid data, stale callbacks, veto or insufficient
   funds leave time, possessions and position intact.

## Increment 2 · Depart once and settle actual time

**Payment.** Provide a real scoped ECON fare owner. See
[physical coin and tender](../ITEM_CAPACITY_TENDER_CONTRACT.md#ph-14-g1-current-physical-coin-extension),
[ITEM-009](../../design/systems/ITEM/ITEM-009.md), `item/money.gd`,
`item/construction_owner.gd` and `session/m2_entry_provider.gd`.
The current player declaration uses `custody_binding`. That wallet read
does not authorize tender. Register the narrow production provider,
current revision and `money_quote`/`money_complete` capabilities through
the existing binding path on new and restored characters. Resolve valid
payer and recipient custody, denomination, capacity and native lifetime.
Avoid a second balance or an ever-growing collection of paid fares.

Use ITEM's checked `prepare` and `commit` contract. Spend carried coin
only for inns. Preserve weight, load, identity and inventory display.
A real zero fee requires no token debit. Reconcile ambiguous commits.
If debit succeeded and acknowledgment failed, retry only the outstanding
acknowledgment. Release delivery when consumed. Keep no completed receipt
history. Publish departure once after verified commitment.

**Time.** Follow [TIME-015](../../design/systems/TIME/TIME-015.md),
[TIME-002](../../design/systems/TIME/TIME-002.md),
[TIME-004](../../design/systems/TIME/TIME-004.md) and
[the scheduler contract](../../../main_project/scripts/time/README.md).
Trace `session/session_lifecycle.gd` service binding and
`advance_calendar_request`, `time/calendar_clock.gd`,
`time/due_work.gd` and [activity policies](../../../main_project/scripts/time/ACTIVITY_POLICIES.md).
Register a travel provider through `calendar_activity` and
`calendar_activity_current` at readiness for both new and loaded games.
Give the active trip exclusive clock custody. Apply positive
game-millisecond segments directly, preserving ordinary fractional time.
Respect independent pause, focus, load, shutdown and recovery holds.
The map-to-trip handoff must leave no playable input gap or hold that
deadlocks the activity. Gate competing actions and unsafe saves.

- Settle due instants in `(previous, end]` in chronological dependency
  order. Re-evaluate after mutations. Budget work across frames without
  skipping required events or advancing past an unresolved boundary.
  Use bulk handling only with proven equivalent outcomes. Keep progress
  responsive and truthful. Preparation and real waiting add no game time.
- Integrate `magic/timed_calendar.gd`, [timed effects](../MAGIC_TIMED_EFFECTS_CONTRACT.md),
  [conditions](../MAGIC_CONDITIONS_CONTRACT.md), current actor hazards,
  item expiry, outdoor drops and disclosure deadlines. Honor advance
  versus freeze policies. Stock portable lights use active play time.
  Preserve supported regional obligations. Skip stock ambient encounter
  catch-up. Never run rest encounters, sleep ticks or Medical practice.
- On interruption, stop at the actual committed instant and finish
  applicable work there. Preserve fare, time and consequences. Place a
  living traveler safely at the reached route context through WORLD/MOVE
  or hand off death or transformation to its owner. Never announce the
  original destination, grant arrival bonuses or refund automatically.

## Increment 3 · Arrive, recover and resume

1. **Prepare under cover.** Use [WORLD-003](../../design/systems/WORLD/WORLD-003.md),
   [MOVE-027](../../design/systems/MOVE/MOVE-027.md), `world/arrival_routes.gd`,
   `world/arrival_crossing.gd`, `world/exterior_residency.gd`,
   `data/settlement_index.gd` and `move/placement_authority.gd`.
   Today's `Routes.travel` converts coordinates. It provides no trip
   admission. CORE's `admit_crossing` expects ordinary play or authorized
   Recall. Add a checked travel handoff without impersonating Recall,
   fabricating a doorway or dropping independent gates. Use the same
   contract for resident and unloaded destinations. Keep early preparation
   free of arrival effects.
2. **Place and publish.** Resolve a validated default or declared
   approach-side marker for the selected site. Support data-driven
   ordered backups for general locations only. Prepare terrain, streets,
   collision, required triggers and services under the current lease.
   Account for the destination's origin shift. Try the exact pose, then
   permitted bounded corrections with full shape, facing, support,
   context and barrier checks. Revalidate in live physics. Never use a
   pixel center, random door, unrelated site or unchecked floor as rescue.
   Commit MOVE pose, WORLD geography, membership, visit state and
   discovery coherently. Preserve dormant visits, PH reset rules, items,
   labels and paired exits. No discovery from preview or passing cells.
3. **Deliver the required environment.** `av/exterior_lighting.gd` still
   supplies fixed daylight. `world/local_session.gd` writes and checks
   `local-static-weather-v1`. Connect [TIME-005](../../design/systems/TIME/TIME-005.md),
   [TIME-006](../../design/systems/TIME/TIME-006.md),
   [TIME-007](../../design/systems/TIME/TIME-007.md) and
   [TIME-018](../../design/systems/TIME/TIME-018.md) to the real exterior,
   time advances and native owners. Use the validated climate group,
   seasonal tables and retained group/date result. Resolve skipped days
   only as needed by gameplay. Never reroll in a view, on arrival or load.
   Feed actual timed region, daylight and shelter changes into exposure,
   including `magic/career_passives.gd`. Avoid a frozen origin or final-site
   sample for the whole trip. Stock daylight is 06:00 inclusive to 18:00
   exclusive. Rendered shadows and weather confer no sunlight protection.
   Establish destination weather, sky, light, fog and applicable local
   presentation before first reveal. Keep later changes and building
   entry/return coherent. Skip historical blends on travel and restore.
4. **Complete once.** On successful living cautious arrival after valid
   placement, use [CHAR-018](../../design/systems/CHAR/CHAR-018.md) and
   MAGIC to fill health, fatigue and eligible magicka to current effective
   maxima. Respect no-regeneration. Reckless travel grants no refill.
   For either successful living pace request one applicable
   [CHAR-013 checkpoint](../SKILL_ADVANCEMENT_CONTRACT.md#ownership-and-order)
   at the actual endpoint. Share `char/skill_advancement.gd` evaluation
   with travel-specific authority. Its current participant requires a
   real rest operation. Preserve the strict **more than 360 minutes**
   default interval since the last eligible check and live-mode behavior.
   Publish success once after placement, required effects and presentation
   readiness. Hand control back only under CORE readiness.
5. **Recover safely.** Show committed progress, departure and preparation
   phases as appropriate. Use indeterminate progress when unavailable.
   No stock Stop or UI-driven time. Distinguish denial, interruption,
   technical failure and success. After a late fault keep unsafe scenes
   covered. Use `session/gameplay_recovery.gd` and owner-supported retry,
   authorized fallback with provenance or explicit safe recovery. Reconcile
   first and retry only unfinished work. No duplicate fare, time, placement,
   refill, checkpoint or success. Reject obsolete callbacks after retirement.
6. **Save current facts.** Extend [native owner contracts](../SAVE_NATIVE_OWNER_CONTRACT.md),
   validation, capture coherence and fresh-process restore for the changed
   facts including weather, ITEM custody, actor state, clock and geography.
   Use settled saves. Keep drafts, confirmation UI, derived paths and
   completed trip history out of SAVE. Hold accepted terms, cursor and
   pending decisions only while their real consumers need them. Document
   each owner, purpose, required consumers and release point. Block unsafe
   capture through recovery. Never silently replan or repeat an accepted
   operation. A settled reload adds zero time and resumes ordinary play.

## Performance and focused verification

Before coding follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Trace work per selection, option change, due instant, frame and loaded cell.
Compare eager graph construction with indexed, on-demand direct traversal
and bounded fallback. Compare per-tick catch-up with exact scheduled
boundaries. Plan cancellation, freshness and release. Avoid per-frame
requoting, full-catalog scans, scene activation along the route and work
while idle beyond real owner obligations.

The [map baseline](../evidence/IMP-026-2-MAPS-2026-12-23.md#cost-of-closed-and-open-maps)
includes run 35 at
`main_project/tests/.checks/ph-crossing-headless-2ab5aa2463ed4d75811043386d2cc9ac/origin-stock-result.json`.
This passed 62 checks on the PH exterior only. Confirm dependencies or take
a fresh pre-edit sample. Match Windows 4.7.2 `ed1daf0bf`, headless
`origin-stock`, full stock adapters and DATA, external edition, normal
imports, disposable storage, DATA opening, 32 zero seed bytes, 60 Hz,
60 FPS cap and standard probes. Compare the two result JSON files offline
for preparation, first play, idle × 32, walking × 29, settled × 16,
movement and `pile-1` hit. This launcher has no `-BaselineRun`.

Separately compare map idle, first quote and option changes, short versus
longer or detoured routes and a representative mod addition. Record
visited cells, peak work per pass, actual settled events, arrival latency
and retained resources with the correct terms and endpoints. Isolate
timings and keep probes bounded and opt-in. Correct avoidable regressions.
If shipped DATA domains, resources or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta before changing expectations and repeat after fixes.

### Use small selectable cases

Select only affected checks. Existing examples from the repository root
are below. Verify current launchers. Add direct [DEV-014](../../design/systems/DEV/DEV-014.md)
selectors for route and quote, interruption, payment recovery, arrival
retry and short playable writer/reader cases. Document exact commands.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus origin-stock
& $tool -Mode headless -Focus town-map-inputs
& $tool -Mode rendered -Focus town-map
& ./main_project/tools/verify_ph_gold.ps1 -Mode headless -Focus tender-recovery
```

- Start with setup, publication, geography, markers, owner bindings, clock,
  funds and resources. Stop dependent assertions on setup failure. Reuse
  [settlement placement](../../../main_project/tests/settlement_cases.gd),
  [map cases](../../../main_project/tests/map_cases.gd) and
  [controlled tender](../../../main_project/tests/ph_gold_tender_cases.gd).
  Update the preview-only assertion where appropriate. Preserve proof
  that selection alone commits nothing. Controlled tender cannot prove
  production payment.
- Pin direct and diagonal endpoints, deterministic detour, inaccessible
  water, missing data, same-cell identity, odd reckless rounding, dawn
  and a region boundary. Check zero fare, exactly 24 land hours and one
  minute over (5 and 10 gold before waivers). Cover lack of carried
  funds, expired grants, hidden versus known illness, declined warnings,
  changed terms, repeated Begin and a lost post-debit acknowledgment.
  Compare a real cautious arrival with a reckless one. Test crossing dawn,
  the time of a due effect and a suspended advance without replay.
- Use a short deterministic interruption at a known instant. Assert
  reached placement, same-time effects, retained payment and no later
  ticks. Inject late collision or readiness failure and repeat completion.
  Verify recovery, independent suspension, SAVE gating, pool restrictions,
  strict checkpoint boundaries and stale work across sessions.
- Run the actual stock round trip with independent targeted headless and
  rendered evidence. Compare pre/post ITEM, clock, pose, hazards, weather,
  knowledge, skills and control. Cold-load a settled arrival in a separate
  process. Prove the local door, map and return trip work after load.
  Compare setup, options, refusal, warning, progress and first revealed
  frame to corresponding DFU states using available captures and source
  measurements. Check input, focus, cues and pacing separately. Fix and
  recheck discrepancies. Record intentional differences and uncertainties.
- [Map runs 23, 37–38 and Burgley 42–43](../evidence/IMP-026-2-MAPS-2026-12-23.md#exact-run-roots-and-retention)
  cover earlier maps, doors and continuation. Follow that ledger's
  isolated archive instructions when reusing a writer. Reuse compatible setup and
  unaffected observations with their original identities. Payment, new
  weather, changed preview and trip continuation need fresh evidence.
  Batch fixes and rerun affected boundaries only. Preserve failed evidence
  and distinguish controlled providers from actual gameplay.

Record exact builds, inputs, modes, run roots, expected and observed
results, evidence invalidation, performance, risks and remaining provider
gates. Update contracts, guides, affected cards and M3 evidence. Include a
short human review route with an outside start, choices, price, expected
arrival and return. Leave acceptance to the user. Keep IMP-059 and M3
open. PH-25, comprehensive checkpoints, broad regression, integration,
atlas, performance, stress and platform sweeps and Windows debug/release
exports remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace validated DATA, installed packages and loose winners through
geography, route and rounding, prices, warnings, eligibility, recovery,
arrival markers, environment, [map presentation](../../../main_project/content/geography/MAPS.md)
and SAVE. Preserve stable IDs, localized text, replaceable controls and
views, approved script permissions, deterministic publication and session
locks. UI and scripts cannot confer money, disclosure or travel authority.

In disposable roots install a real package changing a route factor and
fare or recovery policy. Compete with a loose override on one field,
preserving the other. Show the actual winner in the stock controls, TIME
timeline, ITEM debit, arrival and compatible reload. Check a supported
marker change and localized warning where relevant. Reject malformed
rates, incompatible markers or missing references with precise source
diagnostics. Invalidate stale quotes and preparation. Failed candidates
must leave the prior valid publication usable. Include a working author
example and the limits of each extension.

Repair in-scope gaps, add maintained coverage and rerun affected owner,
consumer, rendered and restore checks. Report findings, fixes and residual
limits. Follow [cleanup](../RUN_ARTIFACT_CLEANUP.md) for exact task-owned
inactive outputs, preserving compact evidence and unique inputs. Leave
older runs, live mods, saves and repository-wide storage alone.
