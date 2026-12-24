# IMP-027 Increment 2 — Placed people and services

Implement **Increment 2 only** of [IMP-027](../tasks/IMP-027.md#approved-population-increments)
in `C:\Godot\Projects\Daggerfall_GD` on Windows, Godot **4.7.2**.
Follow [AGENTS.md](../../../AGENTS.md) and
[implement-increment](../../../.agents/skills/implement-increment/SKILL.md).
Use GDScript in `main_project/`. Deliver the production integration,
focused checks, documentation and final mod support review with repairs.
Preserve user work and leave changes uncommitted.

## What the player should experience

Walk into Gothway Garden, enter **First Class Supply Store** and inspect
the person inside. Info should show their name. Grab or Talk should
reach that exact person's current interaction, with a short explanation
when the expected service is unavailable. Return later or load an indoor
save and recognize the same person. While waiting near closing time, see
the service become unavailable even if the clerk is still in view.
Travel to Burgley, visit **Lady Perane's Market**, then return to Gothway
by Fast Travel and check the original clerk and shop again.

**Keep the post-PH integration policy.** Ship on the ordinary New Game →
created character → PH → exterior and Load Game paths with test hooks off.
Use the actual town, entry door, occupied room, clock, actor, target,
feedback and native save. Preserve street pedestrians, door greetings,
lighting, local maps, discovery, travel, control and the matching exit.
A separate demo or a fixture that supplies the answer cannot prove this.

**Test from the nearest useful state.** Start outside, just before the
town edge or beside the shop, or use a compatible occupied save for a
reader check. Skip creation, the PH walkthrough, `journey`, `corridor`
and long approaches. Use normal controls for the operation being proved.
Keep setup shortcuts out of the game menu.

## Accepted baseline and scope

Recheck HEAD, local changes, recent history and the cited callers before
editing. This handoff was prepared against `a91d8be2` on 2026-12-23.

- [IMP-007](../tasks/IMP-007.md), [IMP-013](../evidence/IMP-013-ACCEPTANCE-2026-11-24.md)
  and [IMP-025](../tasks/IMP-025.md) are accepted. Use the accepted
  [playable locations](../evidence/M3-PLAYABLE-LOCATIONS-2026-12-23.md#user-acceptance)
  at `a061f857`, [maps](../evidence/IMP-026-2-MAPS-2026-12-23.md#user-acceptance)
  at `c24e4b0c` and [M3 Fast Travel](../evidence/IMP-059-FAST-TRAVEL-2026-12-23.md#m3-acceptance)
  at `49068eb5`.
- The user accepted [outdoor civilians](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#user-acceptance)
  at `a91d8be2`. [This M3 assignment](../M3_WORLD_LOCATIONS_AND_TRAVEL.md#placed-people-and-services)
  adds persistent placed actors and explicit service attachments. Keep the
  accepted street pool, vacancy rules and mobile interaction separate.
- Read [NPC-004](../../design/systems/NPC/NPC-004.md) and its
  [decisions](../../design/GAMEPLAY_DECISIONS.md#npc-004-interview-decisions),
  [LOC-007](../../design/systems/LOC/LOC-007.md) and its
  [decisions](../../design/GAMEPLAY_DECISIONS.md#loc-007-interview-decisions).
  Apply [GAD-01 through 07 and 10 through 12](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
  and GAD-08 at service boundaries. Architecture reviews remain proposals.

**Deliver service identity, availability and checked handoff now.**
The ordinary game must resolve a real provider, its service and owning
context and give usable feedback. Use available owners. Exercise missing
consumers through small controlled participants on the same interfaces.
Demonstrate the selected provider and rejection reason even where the
later service has no live transaction yet. Never grant goods, access,
membership or a quest outcome just because a person was placed.

Keep full quest and board routing with [IMP-029](../tasks/IMP-029.md),
conversation with [IMP-030](../tasks/IMP-030.md), faction gameplay with
IMP-032, merchant stock, prices and transactions with
[IMP-037](../tasks/IMP-037.md#approved-trade-increments) and the later
quest/world restore with [IMP-038](../tasks/IMP-038.md). Preserve the
existing tender owner. Leave broader name banks, furniture and property
to Increment 3. Avoid dummy shops, fabricated dialogue, new property
rights and unrelated dungeon or crowd rewrites.

## Start with the person who is already there

Paths in this section are relative to `main_project/scripts/`.

1. Inspect [Gothway's layout](../../../main_project/content/scenarios/gothway_layout.json)
   and [street access](../../../main_project/content/scenarios/settlements.json).
   Site `packs/classic#place-04328`, GENRAM00.RMB, `placement-00003`,
   `building-0014`, `shop-east` and `general-store` already lead to
   `record-00661`, texture 184/17, faction 510. The sign is a separate
   [assigned building name](../evidence/IMP-026-2-MAPS-2026-12-23.md#vanilla-names).
   Use these values as test anchors. Derive production behavior from
   resolved definitions across supported locations.
2. Follow [DATA-005](../../design/systems/DATA/DATA-005.md) through
   `data/layout_formats.gd` and `data/layout_inputs.gd` for the person
   record, address, flags, transform, art and faction. Compare
   `data/settlement_inputs.gd` and `data/classic_buildings.gd`. The
   existing people list guards interior, record, texture and faction.
   Preserve declared guards and aliases when adding generated rooms.
   Exercise [automatic Burgley](../evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md#coverage-and-boundaries),
   `packs/classic#place-04329`, `placement-00000`, `building-0010`.
3. In `loc/location_assembly.gd` trace `_records`, `_binding_identity`,
   `_placed_flats`, `_candidate_extension` and readiness. LOC already
   draws a sprite via `loc/dungeon_traversal.gd`, creates a static capsule
   and records a scoped occupant with `services:false`. Building metadata
   starts with `service_binding_ready:false`. Connect these representations
   to validated current assignments. Avoid double sprites, duplicate
   bodies and global readiness flags. Check authored media as well as
   classic texture records.
4. Follow `world/building_routes.gd` selection, membership and validation,
   `world/arrival_crossing.gd` staging, recheck, commitment and recovery,
   `world/local_session.gd`, `session/session_lifecycle.gd` and
   `session/session_shell.gd` through `present_arrival`, reveal and load.
   `npc/civilian_population.gd` releases street bodies at building entry.
   A placed clerk has an independent lifecycle.

## Implement the behavior

### Placement and identity

- Follow [LOC-005](../../design/systems/LOC/LOC-005.md),
  [LOC-006](../../design/systems/LOC/LOC-006.md) and
  [MOVE-026](../../design/systems/MOVE/MOVE-026.md). Key a physical slot
  by actual site, layout, block occurrence, building, interior instance
  and local placement record. Validate active variant, version and ticket.
  In `world/building_routes.gd`, the child visit changes with the access
  revision and `parent_site` can identify the exterior host. Neither field
  identifies the permanent occupant. Use LOC's current `binding()` to
  qualify the live reference.
  Different entrances to one room share its occupants. Two copies of a
  template have distinct occupants. Preserve each door's own return.
- NPC assigns a stable actor ID independently of the slot. Preserve it on
  reconstruction, supported relocation, outfit change or authored rename.
  Replacement requires a distinct ID. Never identify a person by name,
  faction, position hash, texture, scene instance or current array order.
  Keep actor, placement, establishment, service, provider assignment and
  transient activation identity separate.
- Stage eligible people against the actual room. Check support, physical
  clearance, mutual occupancy, entry and exit paths, marker roles, moving
  doors and required resources. Try only eligible authored alternatives in
  deterministic order. An optional person with no valid pose stays absent.
  An eligible required person with no valid pose fails preparation with
  the precise room, slot and cause. Preserve existing required source
  checks. Distinguish deliberate absence from broken content.
- Make at most one actor active per slot. Commit occupancy, view, body,
  targeting and provider binding coherently before exposure. On abort,
  supersession or failure release provisional work and retain or recover
  the valid source through the existing crossing owner. Preserve the
  exterior crowd and vacancies on refusal. A retry must publish once.

### Names and presentation

- Before editing trace pinned DFU 1.1.1 under
  `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/`.
  Follow `Internal/DaggerfallInterior.cs` AddPeople and UpdateNpcPresence,
  `Game/StaticNPC.cs` SetLayoutData, GetDisplayName and quest association,
  `Game/Utility/NameHelper.cs` and `Game/PlayerActivate.cs`
  ActivateStaticNPC → PresentNPCInfo or StaticNPCClick. Check
  `Game/TalkManager.cs`,
  `Game/UserInterfaceWindows/DaggerfallMerchantServicePopupWindow.cs` and
  `Game/UserInterfaceWindows/DaggerfallGuildServicePopupWindow.cs`
  for intended destinations. Compare guild, house ownership and schedule
  exceptions. Avoid copying group reactivation and global last-click state.
- Honor authored names and fixed individual names. For configured generated
  names trace DFU's flags, source address, building key, location index
  and regional bank. Pin a representative input and output. Apply
  [DATA-017](../../design/systems/DATA/DATA-017.md) now to required placed
  naming. Reuse validated patterns behind `data/civilian_policy.gd` where
  appropriate. Preserve Unicode, punctuation, duplicate names and
  explicitly absent surnames. Reject missing required parts and undeclared
  fallbacks. Keep `loc/building_names.gd` signs and player labels distinct.
- Settle a name once under NPC with versioned inputs. Follow the
  [randomness contract](../RANDOMNESS_CONTRACT.md#imp-027-outdoor-civilians).
  Use deterministic assignment or an explicitly owned source. Preserve
  outdoor, enemy and other streams. Queries, retried delivery, redraw,
  locale changes and restoration cannot reroll. A bank edit affects
  future assignments. Keep reference material, `base_data_files/` and
  external classic data read-only. Record provenance, license and any
  approved corrections or differences.

### Presence and service access

- LOC reevaluates **each affected occupant** on preparation, relevant
  condition changes, committed time advances, rest or loiter, skipped
  boundaries and restore. Check `time/calendar_clock.gd` committed and
  settled events and `time/rest_activity.gd`. Reconcile the actual
  endpoint after a skip. Reopening cannot erase an unrelated ownership,
  faction, quest or permission restriction.
- Defer routine appearance or disappearance while visible or during an
  active interaction with that person. Recheck eligibility, occlusion,
  occupancy and activation before applying it. Discard obsolete pending
  changes. Do not hide a person solely because service closed.
- Resolve service access **immediately**, including during a physical
  deferral. Use [ECON-001](../../design/systems/ECON/ECON-001.md) for
  applicable service checks. Reuse the clock, regional holidays and
  validated policy behind `world/building_routes.gd` status. Separate
  entrance permission, continued presence, permitted dialogue, service
  hours and current provider authority. Preserve guild exceptions and
  independent shelf rules. An open door is insufficient authorization.
- Bind explicit capabilities and operating contexts from validated data.
  The [published faction source](../../../main_project/content/faction_quest/Factions/FACTION.TXT)
  maps 510 to The Merchants. `data/faction_quest_inputs.gd` offers a
  narrow mapping query and structural lookup. See `_faction` in
  `data/classic_building_policy.gd`. Keep the clerk's name separate from
  the group label. Never infer membership, permission or a transaction
  from it. Resolve supported stock roles consistently across
  declared and generated locations. Do not turn every indoor person into
  a merchant.
- Default service ownership to the establishment. Authorized successors
  can continue its service, stock and obligations. A moved or replaced
  clerk retains their own personal history and quest links. Also support
  actor-owned services through the same interface. An independent
  provider can operate outdoors or at an inn in authorized contexts
  without a synthetic faction or shop. Stock follows the designated owner.
  Prove that continuity with an owner-backed test participant where
  commerce is pending. Never duplicate ECON state or [ITEM custody](../../design/systems/ITEM/ITEM-025.md).

### Targeting, confirmation and substitution

- Trace `move/world_interaction.gd` target, `_current`, `_activate`,
  `dispatch_routes` and `_feedback`, `move/interaction_targets.gd` and
  WORLD's `interaction_access`. The generic NPC path expects enemies or
  a street lease. Resolve the actual placed body before an unrelated door
  or enemy fallback. Respect nearest solid hits, current scoped bindings,
  release-time mode, blocked input, the shop greeting and fade gates.
  Check `data/interactions.gd` and [stock profiles](../../../main_project/content/move/interactions.json).
  Avoid changing existing enemy and mobile permissions.
- Follow [MOVE-018](../../design/systems/MOVE/MOVE-018.md),
  [MOVE-019](../../design/systems/MOVE/MOVE-019.md) and the applicable
  [MOVE-023](../../design/systems/MOVE/MOVE-023.md) rules. **Info (3)**
  shows only the public name, using DFU's `youSee` HUD line “You see %s.”
  **Grab (2)** and **Talk (4)** request eligible interactions. Preserve
  safe Steal behavior. Unsupported actions cannot silently open another
  service, steal or progress a quest. Compare the 3,072-unit ray (76.8 m)
  for static Info and 256-unit activation reach (6.4 m), including
  `youAreTooFarAway`, against approved policy. Keep ranges replaceable.
- Recheck the original session, actor, placement, service, owner,
  provider, permissions and interaction revision at confirmation.
  A changed provider requires a new interaction. Reject stale choices
  with an explanation before effects. Approachable unavailable staff
  explain the reason and still allow eligible ordinary dialogue. An absent
  provider supplies nothing. Use the normal localized unavailable response
  for pending owners. Keep optional observers effect-free.
- Follow [QUEST-015](../../design/systems/QUEST/QUEST-015.md). An explicit
  reservation observes or replaces only the specified actor and action.
  Preserve other actions and same-faction peers. Release by owner.
  Distinguish muted, hidden, unloaded and replaced actors. Validate a
  substitution's original disposition, replacement, placement and separate
  provider authorization together. A failed substitution preserves the
  original occupant and provider. Competing changes cannot double-occupy
  a slot. Never transfer an open interaction to the newcomer.

## Native continuation and release

Follow [state lifetime](../STATE_LIFETIME_POLICY.md), [occupied buildings](../SAVE_NATIVE_OWNER_CONTRACT.md#occupied-buildings-and-their-parent-street)
and [outdoor civilians](../SAVE_NATIVE_OWNER_CONTRACT.md#outdoor-civilians).
Inspect `session/native_local_provider.gd`, `save/reconstruction.gd`,
`npc/civilian_native.gd` and `data/placed_name_compatibility.gd`. Document
each fact's owner, consumers and release point.

| State | Required lifetime |
| --- | --- |
| DATA definitions, mappings and provenance | Resolve against the locked publication. Keep compatibility and required IDs in owner records. Release prepared indexes with their content. |
| Actor ID, assigned name, personal facts, current moves or replacements | NPC and applicable owners retain needed facts across unloaded rooms and visits. Reconstruct unchanged authored facts from compatible definitions. Preserve durable references to the original person. |
| Service owner, current provider assignment, applicable quest reservation | Restore owner-defined state and revalidate before enabling interaction. Release on authorized change or end of the obligation. Keep stock and transaction state with their owners. |
| LOC placement, live targets, pending visibility change, open choice and holds | Rebuild against current conditions and ready geometry. Revoke obsolete work on change, cancellation, departure or session teardown. Release only the requesting owner's holds. |

Preserve `base/civilians`, dormant dungeon state, current room doors, map
and parent street. Coordinate reconstruction before revealing actors or
accepting input. Validate cross-owner links and reject missing, duplicate
or incompatible records through supported recovery. Changed keys need an
explicit validated migration or checked refusal. Never guess by proximity.
Use settled capture boundaries. Block unsupported in-flight saves. No
serialized nodes, callbacks, stale menus, visit logs or completed receipts.
Loading cannot replay the greeting, entry, discovery, service or quest.

## Performance and focused verification

### Before editing the runtime

Follow [local profiling](../PERFORMANCE_ENGINEERING.md#local-profiling).
Compare indexed room and actor lookups with rescanning all placements.
Compare per-frame polling with updates on relevant time and owner changes.
Measure the existing shop entry, occupied idle, targeting and exit before
editing. Repeat with the same inputs and a supported larger room or extra
provider package. Track preparation and first playable time, lookups,
visibility probes and bodies retained after departure alongside correct
occupancy and timely closure. Keep timers and pending work proportional to
affected actors. Avoid preparing actors for the entire atlas, copying the
faction graph per query or checking every hidden room each frame.

The [Increment 1 comparison](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#final-staging-and-growth)
includes run 43 at
`main_project/tests/.checks/ph-crossing-headless-eac83982dbdd45cab920cba843302bf8/result.json`.
It passed 88 checks. Match headless `town-crowd-cost`, Windows Godot
4.7.2 `ed1daf0bf`, normal imports, full stock adapters and DATA, external
classic edition, DATA opening, 32 zero seed bytes, disposable storage,
60 Hz, 60 FPS cap and standard probes. Compare compatible result JSON
files offline. This launcher has no `-BaselineRun`. Separate preparation,
quiet × 34, crossing × 57, first idle × 34, walking × 43, the first
150 sampled door ticks and returned idle × 34. The returned crowd was
24. Door wall time includes suspension. This does not measure indoor
interaction cost. Keep timing runs isolated and new probes bounded and
opt-in. Fix avoidable regressions. If shipped DATA domains, resources
or counts change, run
`& ./main_project/tools/profile_launch.ps1 -Mode headless -Stage stock`,
reconcile every delta before updating expectations and repeat after fixes.

### Start small and prove the real route

Add focused [DEV-014](../../design/systems/DEV/DEV-014.md) selectors.
Reuse [settlement cases](../../../main_project/tests/settlement_cases.gd)
`_enter`, `_leave`, `_trip` and `_auto_exit`. The existing rendered
occupant check aims at the sprite. Extend it through the actual click.
Check [civilian continuation](../../../main_project/tests/civilian_cases.gd)
and [travel cases](../../../main_project/tests/fast_travel_cases.gd)
`outside`, `_shop` and `_ride`. Verify the [launcher](../../../main_project/tools/verify_ph_crossing.ps1)
before use. Select only affected examples. Each reader takes the specified
preceding run directory, including its `crossing.json` and save.

```powershell
$tool = './main_project/tools/verify_ph_crossing.ps1'
& $tool -Mode headless -Focus town-crowd-cost
& $tool -Mode rendered -Focus town-door
& $tool -Mode headless -Focus town-crowd-writer
# Set $writer to the crowd writer's run directory.
& $tool -Mode headless -Focus town-crowd-reader -ReadRun $writer
# Set $indoor to the crowd reader's run directory.
& $tool -Mode headless -Focus town-crowd-inside -ReadRun $indoor
& $tool -Mode rendered -Focus town-fast-writer
# Set $burgley to the Fast Travel writer's run directory.
& $tool -Mode rendered -Focus town-fast-reader -ReadRun $burgley
& $tool -Mode rendered -Focus town-fast-day
```

1. Smoke test sources, assignments, geometry, actual actor art, calendar,
   controls and fixture prerequisites first. Stop dependent assertions
   on setup failure. Check two entrances to one room, two copies of one
   layout and two identical-looking, same-name people with distinct
   providers. Block the primary, then every alternative. Prove optional
   absence, required failure, clean rollback and one successful retry.
   Verify the matching actor and service for each lookalike through real
   targeting. Reject an old confirmation even after switching back.
2. Check a clerk still visible at 23:00, an active interaction, a stale
   confirmation, turning away and reopening with one exclusion still
   active. Start just before a boundary. Use actual committed TIME,
   including a supported rest or loiter and a multi-boundary skip. If a
   particular room disallows rest, preserve that restriction and exercise
   the same TIME owner with controlled setup. No long real-time waits.
   Check changed providers, failed substitution, competing reservations,
   independent dialogue eligibility, release and old callbacks after load.
3. Gather independent focused headless and rendered evidence. Use the
   [short street approach](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#try-the-streets).
   Inspect the door, enter during 06:00–22:59 outside Sun's Rest, dismiss
   the greeting and use Info, Grab and Talk on the actual clerk. Check
   occlusion, distance and no Steal fallback. Save inside, load in a
   separate process, verify identity and service context, leave by the
   paired exit and re-enter. Check that failed entry and indoor reload
   preserve a reserved street vacancy until its qualifying exit.
4. Extend the [populated trip](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#populated-travel-and-reload).
   The paid trip with Inns takes 208 minutes and 5 gold to Burgley.
   Its cold reader visits the market and returns after dark. Prove actual
   generated-room interaction there. For the Gothway revisit use the
   earlier Reckless Camp Out trip both ways, 121 minutes and 0 gold each.
   Check the same establishment, actor and name after daylight return.
   A direct landing or in-memory lookup alone cannot establish either visit.
5. Apply **Default UI fidelity** before editing. Compare stock rendered
   actor placement, Info, too-far and unavailable feedback with corresponding
   DFU states, available captures and source measurements. Check
   `Assets/StreamingAssets/Text/Master Localization CSV Files/Internal_Strings.csv`,
   HUD layout, timing, cues, dismissal, focus and control independently.
   Fix discrepancies and record intentional differences, assumptions and
   anything unverified. Keep enhancements opt-in.

Reuse the [prior ledger](../evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md#exact-run-roots-and-retention)
only where dependencies match. Runs 45/46 cover paid travel and cold
return, 48 indoor continuation and 49 daylight return. They establish
the old routes. New placed identities, room activation, timing and
SAVE joins require fresh evidence. Use fresh writers when the schema
requires them. Batch fixes and repeat only invalidated observations.

Update the task, affected contracts, M3 evidence and author guide. Record
builds, fixtures, modes, expected and actual outcomes, controlled versus
real providers, exact roots, performance, failures and pending checks.
Include a short human route from outside. Leave acceptance to the user.
Keep Increment 3, IMP-027, later provider integrations and M3 open.
PH-25, comprehensive verification, broad regression, integration, atlas,
performance, stress and platform sweeps and Windows debug/release exports
remain **deferred, awaiting explicit user instruction and authorization**.

## Finish with a mod support review

Use [review-mod-support](../../../.agents/skills/review-mod-support/SKILL.md).
Trace stable IDs, placement alternatives, presence conditions, names,
appearance, capabilities, service ownership, provider changes, operating
contexts, interaction mappings and localized reasons from definitions
through publication, live use and compatible reload. Preserve approved
script permissions, provenance, atomic validation and content locks.

In isolated storage install a real package. Move an existing clerk,
change their appearance or display name and prove the same actor survives
re-entry and reload. Explicitly replace them with a new actor. Check that
staff history remains separate and only an authorized successor can
continue the establishment's obligations. Exercise a factionless,
actor-owned service through a real placed target outdoors or in an inn.
Verify the same owner retains its stock reference across supported moves.

Compete with a loose override on one field and prove unaffected fields
survive. Reload after a compatible bank edit and check both existing and
new names. Test a broken reference followed by an unrelated valid patch,
ambiguous assignment and failed publication. Identify the responsible
contributor, keep the last good publication usable and prove repair,
stale rejection and restart behavior.

Provide a working author example. **Repair in-scope findings**, add
maintained coverage and repeat affected consumer, rendered and restore
checks. Report findings, fixes and remaining limits. Follow
[cleanup](../RUN_ARTIFACT_CLEANUP.md) for exact task-owned inactive outputs.
Preserve compact evidence and unique inputs. Leave older runs, live mods,
saves and global storage inventories alone.
