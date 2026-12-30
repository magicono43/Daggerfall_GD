# Privateer's Hold entry after PH-22

**[IMP-036 Increment 1](../../../design_docs/development/evidence/IMP-036-1-STARTS-2026-12-27.md).**
The creator samples live advancement and supplies on open. At final
submission it reads the effective Start In Dungeon setting. A changed
choice invalidates an unsubmitted preview without changing attire.
Submission seals the reviewed character and route through intro callbacks
and Retry Begin Game. Cancellation releases admission. Failure keeps the
single immutable submission until success, restart or exit. A failed
cleanup retains the draft token until safe return to Overview.

Preflight qualifies grants and the selected layout. Both paths use one
CHAR allocation, discovery, starting ITEM, MAGIC, ECON and FACT bindings.
The default cave prepares the opening, population, authored treasure,
automap and local lighting. The [exterior path](../world/ARRIVALS.md#publication-and-release)
builds only the selected entrance's host, collision and terrain. It binds
the same player and interaction services with no staged dungeon actors.
For a fresh exterior, LOC selects entrance art from
[TIME's opening context](../time/README.md#initialization-and-owner-snapshots)
during preflight. CORE initializes the clock at baseline. Terrain then
uses the live season. Ordinary arrivals and native reconstruction continue
to select art from the live or restored date.
TIME resolves the actual tile's group under cover. RULE permits one weighted
draw against the pending new-session source only for this TIME owner and
ticket. Normal draws still require their existing authority.

CORE verifies the committed capsule, camera, regional and account bindings
and exterior sky before release. [Increment 2](../../../design_docs/development/evidence/IMP-036-2-OPENING-2026-12-27.md)
checks the registration plan and required definitions at preflight.
Keep the submitted draft, route, registry and ticket through intro and
bind the committed character after regional and service checks. Native
completion returns first. Only fresh creation installs [the QUEST
driver](../quest/opening.gd) in the current operation. Reveal the prepared
camera behind one dialog over the creator. CORE rechecks ownership,
pose, view, region, character and accounts after the final continuation.
One success releases entry holds. On required failure restore the cover,
retire owners and retry with a new operation after cleanup succeeds.

**IMP-037 Increment 1.** Both the creator and the authored scenario use
[ECON accounts](../econ/accounts.gd). During gated initialization CHAR
reserves a durable ID. The actual operation holds the sole retry result
until CORE finishes, including a failed attempt. The sequence file and
complete staged reservations survive failure. WORLD discovery consumes
that same ID. After MAGIC and starting ITEM succeed the provider attests
`accounts_current` and calls `economy.initialize(self,ticket,character)`.
The complete candidate installs once before population and reveal.
A stale provider, wrong ID, missing DATA or absent grant proof fails closed.
Every started automap worker is joined. Entry failure uses covered cleanup,
then the creator retries the retained submission under a new operation.
CORE retirement releases the regional facts even if provider cleanup stalls.

The player [native profile](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#regional-accounts)
restores this required owner. [Full IMP-036](../../../design_docs/development/tasks/IMP-036.md)
uses the same initializer and grant boundary. Account readiness conveys
no market, travel or property service authority.

**IMP-025 Increment 1.** Both fresh paths bind [WORLD's current frame](../world/ARRIVALS.md#current-frame)
after the actual capsule commits. Native completion joins the accepted
restore pose to the already translated geometry before reveal. A missing
required PH anchor fails entry. The old standalone rooms remain local.

On the [current title](../startup/README.md#after-continue), Load Game
continues a compatible native character. New Game → Overview → OK admits
one CHAR submission to CORE. A separate `privateers-hold-grants` record
supplies grants. Only the site, local services and entry preparation are
shared with the PH fixture. The cave landing resolves `new-game-opening` →
`opening` → `placement-00001/record-00216` through the prepared layout
and actual capsule. North is the approved DFU baseline. No ordinary door
or exterior fallback is substituted. The opening clock, map, AI, audio,
lighting, player, inventory and HUD join under cover. CORE releases its
holds after readiness. The PH-only `ph-created-interior-v1` origin
remains separate from the submitted route and quest participation.
The [entry record](../../../design_docs/development/evidence/PH-22-CREATED-ENTRY-2026-12-21.md)
covers lifetimes, controls, provenance and compatibility. The dated
instructions below describe earlier deliveries.

The checked preset remains `session.scenarios` / `catalog` /
`privateers-hold-geometry`. The test fixture can select its default cave,
six review routes and fourteen alternatives to the default kit by ID.
Mods can change the published choices. The provider checks the current
content ticket, digest, route, outfit and advancement before CORE entry.
Restore uses the saved identity and current possessions. It never needs
a fresh selection or grants. See [fixture use](../../tests/README.md#title-and-ph-fixtures)
and [delivery evidence](../../../design_docs/development/evidence/PH-22-MAIN-MENU-2026-12-21.md).

**2026-12-05 PH-15 C2:** PH-15 C2 retains the four steel weapon families and adds nine explicit material dagger variants (13 possessions, kit cap 16). Fresh grants use normal ITEM admission; native load restores current possessions only. See [material contract](../../../design_docs/development/WEAPON_MATERIAL_PRESENTATION_CONTRACT.md).

**PH-15 C1, 2026-12-04:** Explore PH declares a versioned replaceable pre-M3 melee
kit in scenario `requirements.possessions`: steel dagger, mace, battle axe and
claymore. Its authored Warrior career permits the roster through normal CHAR
restrictions. DATA validates stable entries and construction/material/body/equipment
references; this is not M3/New Game grants. ITEM performs real fresh construction,
condition, custody and carried-capacity admission before readiness. Its fresh
preparation ends when the provider binds the view; construction/insertion receipts
are released. Native continuation restores current ITEM/equipment and validates
the scenario identity and exact declared construction pool, without regranting.
No old-save migration or population is added. See
[C1 execution](../../../design_docs/development/evidence/PH-15-C1-2026-12-04.md).

**User acceptance, 2026-12-03:** P5 is accepted and the Persistent Playable Build Plan is complete by user instruction. See [acceptance](../../../design_docs/development/evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md). The user requests a [full Privateer's Hold recreation review](../../../design_docs/development/PRIVATEERS_HOLD_RECREATION_REVIEW.md) before further milestone progression because the current vertical slice is not yet satisfactory. That list is proposed work for review, not implementation dispatch. Individual unreported device results, parent IMP-024/formal M2 joint gates, comprehensive checks/exports and M3 authorization remain separate. Earlier P5 acceptance-pending and plan-incomplete statements retain their dated scope.

**P5 implementation delivered for review, 2026-12-03:** Local audio and matching world previews are implemented with focused evidence in the ledger. See [current contract](../../../design_docs/development/M2_LOCAL_PRESENTATION_CONTRACT.md) and [ledger](../../../design_docs/development/evidence/M2-PLAYABLE-P5-2026-12-03.md). P1-P4 acceptance remains intact; P5/IMP-024/M2 acceptance and deferred comprehensive/export gates remain open.

**P4 user-accepted / P5 handoff prepared, 2026-12-02:** The user accepts delivered P4; see [acceptance](../../../design_docs/development/evidence/M2-PLAYABLE-P4-ACCEPTANCE-2026-12-02.md) and the [P5 assignment](../../../design_docs/development/handoffs/M2-PLAYABLE-INTEGRATION-5-PROMPT.md). P1–P4 now supply the same ordinary combat/loot/native-custody loop. P5 assigns remaining local sound and matching settled-world preview; it is prepared, not started. Preparation starts no implementation, agent/chat or runtime verification. Parent IMP-024, formal SAVE/AV/M2 joint gates and M3 remain open. Comprehensive checks, corpus sweeps and Windows exports remain deferred awaiting explicit user instruction and specific scope authorization. Earlier acceptance-pending/preparation statements retain their dated scope; no unreported human device result is inferred.

**Current P4 production capability, 2026-12-02:** Start M2 Encounter extends the same Explorer/rat/room through authored ordinary loot, stock Activate/Grab retrieval and settled native living/untouched/partial/empty custody branches. See the [current contract](../../../design_docs/development/M2_CUSTODY_PERSISTENCE_CONTRACT.md), [execution ledger](../../../design_docs/development/evidence/M2-PLAYABLE-P4-2026-12-02.md) and [human review](../../../design_docs/development/evidence/M2-PLAYABLE-P4-REVIEW-2026-12-02.md). Use fresh current saves; ITEM/NPC/corpse/interaction registrations advance without migration. P4 is user-accepted; P5 and formal M2 gates remain open; comprehensive checks/exports await explicit scope authorization. Older post-defeat/possession restrictions below record P3's scope.

**P3 user-accepted / P4 prepared, 2026-12-02:** See [acceptance](../../../design_docs/development/evidence/M2-PLAYABLE-P3-ACCEPTANCE-2026-12-02.md) and [P4 assignment](../../../design_docs/development/handoffs/M2-PLAYABLE-INTEGRATION-4-PROMPT.md). Post-defeat custody/ordinary retrieval is P4 work; preparation changes no runtime capability.

**Later Stealth lifetime extension, 2026-12-02:** Current CHAR native format is v4; sensing native is v2. Only the current practice cursor survives delivery. See [Stealth state contract](../../../design_docs/development/STEALTH_PRACTICE_STATE_CONTRACT.md). Earlier dated format/version statements record their original increment.

**Combat/impact simplification, user-authorized 2026-12-02:** Current-state and temporary delivery work replace completed combat/landing/crush histories. Miss feedback is preserved; completed processing records are released after their purposes finish. Native formats intentionally advance to CHAR v3 /MOVE v3 /combat v2, without migration. See [current contract](../../../design_docs/development/COMBAT_IMPACT_STATE_CONTRACT.md) and [targeted evidence](../../../design_docs/development/evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md). Current user review, P3/M2 acceptance and comprehensive/export gates remain open; no comprehensive checks/exports are authorized. Earlier history/compatibility statements describe their recorded versions.

**Ordinary activity simplification, 2026-12-02:** Current CHAR saves use
`char-native-v4` /`activity-state-v1` and `movement-native-v3`. The user explicitly declined save
compatibility; start a fresh session. Earlier P2/P3 compatibility statements
below are historical. Ordinary costs/practice now keep fixed current state and
only unfinished runtime work, with no receipt history or checkpoint/hash system.
See [contract](../../../design_docs/development/ORDINARY_ACTIVITY_STATE_CONTRACT.md)
and [targeted evidence](../../../design_docs/development/evidence/ACTIVITY-SIMPLIFICATION-1-2026-12-02.md).
`verify_m2_persistence.ps1 -Mode headless|rendered -Activity` replaces the removed
`-EncounterRetention` selection. Combat/physical-impact processing now follows
the current lifetime contract; P3 user review
and all comprehensive/export/parent gates remain separate.

# Historical PH-01 entry and M2 integration

PH-01 replaces the title default with `privateers-hold-geometry` /
`dungeon-geometry-native-v1`, label **Explore Privateer's Hold**, layout
`packs/ph#privateers-hold`. Five title survey choices submit captured explicit
routes through the same provider/CORE/LOC/MOVE lifecycle. They start fresh checked
sessions; they do not teleport the current actor. No opponents/combat/effects/
possessions are required, so no capacity-dependent encounter binding or enemy/
combat service is created. Historical scenario identities remain distinct.
Full capsule placement and readiness remain required. Captured entry data clears
after delivery; current/prepared assembly receipts release at their actual end.
Settled geometry saves, cold loads and matching rendered previews retain the
existing providers; door/population/effect native states are not enabled.
The old room integration runners explicitly stop with a retirement message.
Use `tools/verify_ph_geometry.ps1 -Mode headless|rendered`. See the
[ledger](../../../design_docs/development/evidence/PRIVATEERS-HOLD-PH01-2026-12-03.md)
and [source/register/review route](../../../design_docs/development/evidence/PRIVATEERS-HOLD-PH01-SOURCE-REGISTER.md).
Earlier P1–P5 sections below describe their historical accepted composition.
No full-dungeon, milestone, export or M3 readiness is implied.

P3 implementation under the issued assignment connects the live encounter. The title now
selects `session.scenarios:catalog#m2-melee-room` / `m2-melee-native-v1` in the
same room, with one actual ground rat, stock player movement/fists and real
ordered physical settlement. Required no-effects, no-possession and unclaimed
context facts come from CHAR/ITEM/WORLD/LOC/MOVE, with checked CHAR lethal-source
and existing corpse acknowledgements. The authored Explorer is unchanged.
See the [P3 contract](../../../design_docs/development/M2_ENCOUNTER_PERSISTENCE_CONTRACT.md),
[execution ledger](../../../design_docs/development/evidence/M2-PLAYABLE-P3-2026-12-02.md)
and [human review](../../../design_docs/development/evidence/M2-PLAYABLE-P3-REVIEW-2026-12-02.md).

Existing `m2-walking-room` / `m2-walking-native-v1` saves retain their exact
required definitions and disabled combat. Native completion selects the validated
saved capability, not the new title default. Fresh generations use current native formats; older P2/P3 compatibility evidence
below describes historical versions. Current restore preserves physical state,
jump high-waters and held-input
quarantine. New Game opens the creator and follows the fresh path above.

Living-enemy saves retain current observations, physical state and cooldown/cadence.
Completed attacks, assigned past numeric outcomes and delivery receipts are released. Finish a swing or settle required
recovery in ordinary play before pausing to save; capture never advances or
clears work. Proximity/hostility alone do not block Save. Saving this encounter
after opponent defeat remains explicitly unavailable pending P4; no corpse path
or original component acceptance is weakened. P3 acceptance, P4/P5, M3 and formal
IMP-024/M2 gates remain open. Comprehensive checks and exports remain deferred
awaiting explicit user instruction and authorization.

P3 selections extend `tools/verify_m2_persistence.ps1`: `-Encounter` (independent
writer → normal exit → cold reader), `-EncounterEntry`, `-EncounterBoundaries`,
`-EncounterDeaths`, `-InvalidEncounterReferences`, and `-LegacyWalking -SourceRun
<actual-P2-input-root>`, each with `-Mode headless|rendered`. Diagnostic
`-EncounterReader -SourceRun <actual-P3-writer-root>` reuses an unmodified actual
generation, with source reuse recorded. These are narrow selections, not an
inherited project/feature checkpoint or permission for exports.

P1 is [user-accepted, 2026-12-02](../../../design_docs/development/evidence/M2-PLAYABLE-P1-ACCEPTANCE-2026-12-02.md).
The issued [P2 handoff](../../../design_docs/development/handoffs/M2-PLAYABLE-INTEGRATION-2-PROMPT.md)
extends this same path with walking persistence. See the
[P2 owner contract](../../../design_docs/development/M2_WALKING_PERSISTENCE_CONTRACT.md)
and [execution ledger](../../../design_docs/development/evidence/M2-PLAYABLE-P2-2026-12-02.md).
P1 and [P2 are user-accepted](../../../design_docs/development/evidence/M2-PLAYABLE-P2-ACCEPTANCE-2026-12-02.md),
including the save/walk-off and cold-jump repairs. No unreported individual
physical-device PASS or IMP-024/M2 acceptance is inferred. The
[P3 assignment](../../../design_docs/development/handoffs/M2-PLAYABLE-INTEGRATION-3-PROMPT.md)
has now been implemented in the distinct capability described above. The following
P1/P2 sections retain their original walking-only delivery scope; current new entry
uses P3. Walking-only saves keep their validated capability.

Normal `project.godot` startup publishes `session.scenarios:catalog#m2-walking-room`
and `layout.inputs:packs/m2#opening-room`. The title's **Start M2 Encounter**
submits a captured `new` selection through the existing CORE lifecycle and
`m2_entry_provider.gd`. New Game uses the creator and opening above.
Ordinary play uses the existing persistent development
storage policy. No fixture flag, test scripts, generated package or `.runs` input
is needed to play.

## Content and supported scope

The scenario explicitly supplies the level-one M2 Explorer, supported requirements,
layout/location/arrival references and bounded presentation lighting. There are
no possessions, required effects or live opponents. Save/Quicksave and native
dungeon load are connected through the existing owners. Combat and loot remain
pending. Existing qualified native exterior loads retain their provider path.
CHAR durably allocates the save-character number before fresh reveal; ITEM creates
the actual empty inventory and stock arrangement without a starting grant. The
actor uses existing `classic-00` portrait art for the stock inventory paper doll.

DATA validates the actor's assignment bounds/career and required layout/location/
opening references before publication. CHAR validates and derives the actual
actor through its fresh interface. JSON assignment integers are explicitly
normalized at that typed boundary. Unsupported required collaborators reject.
The coordinator supplies no permissive combat/effect/property substitutes.

`content/scenarios/m2_layout.json` reuses source `packs/classic#block-1094`
(S0000999.RDB), location `packs/classic#place-04310`, placement-00001 and the
guarded record-00216 cave marker. It preserves the existing sole-anchor capsule
policy, fixed six-slot texture baseline and explicit dry actor environment.
DFU north-facing is the user-authorized documented baseline; original executable
facing and full Privateer's Hold are not qualified. All original block records,
unknown actions and exceptional-axis metadata remain imported and pending their
gameplay owners. No corpus sweep or action execution is implied.

`m2_resources.json` promotes the bounded review's observed inventory (102 models,
30 texture archives) into normal source registration. Original bytes remain in
the user's read-only classic installation; no classic assets are shipped here.
Source hashes, marker guards and original provenance are retained. Authored actor,
lighting and orchestration are project content. Lighting supplies presentation
visibility, with no torch custody, stealth or weather semantics. Existing classic
asset licensing and DFU conversion notices continue to apply.

The scenario and layout use ordinary shipped → MOD → captured loose precedence,
stable identity, field attribution and run-long content locking. For example a
loose JSON contribution can change presentation without replacing the actor:

```json
{"domain":"session.scenarios","path":"catalog","operation":"patch","entries":[{"id":"m2-walking-room","value":{"lighting":{"ambient":0.6,"energy":0.9,"range":14}}}]}
```

This is a whole lighting-field patch; values outside the declared bounds reject.
Missing required references reject publication. Changes after content capture
require restart under the existing DATA policy.

## Covered ordering and retirement

CORE admits/captures the request and holds simulation/input/save. The coordinator
prepares real LOC geometry/resources during cancellable preflight, keeping an
outgoing session intact on rejection. Only that original operation can activate
the preparation after replacement. CORE initializes TIME; CHAR then constructs
the authored actor during the real clean baseline.

TIME's `fresh_actor_clock` supplies milliseconds elapsed since its initialized
fresh calendar origin. The stock year-405 absolute calendar remains unchanged.
CHAR converts this bounded elapsed baseline to its microsecond activity domain;
feeding absolute calendar-epoch microseconds would exceed that domain's existing
exact-integer limit. Walking uses `native_local_motion.gd` and consumes only
already-settled ordinary TIME intervals, with actual CHAR traits/voluntary state,
unchanged custody, batching and proof identities. Native restore uses its saved
CHAR/MOVE cursors and never calls this fresh-clock projection.

WORLD's checked `initialize_fresh` requires the current provider, exact CORE new
initialization and ready matching LOC collision. It publishes an explicit bounded
`world-dungeon-visit-v1` context while gameplay remains gated. P2 capture emits the
explicit dungeon/scenario variant of `world-local-native-v1`; native validation
checks the saved walking capability and required current content. Reconstruction
omits LOC's RMB `area` argument for RDB geometry and restores saved MOVE pose,
facing/history/clocks without choosing an opening marker or repeating discovery.

MOVE validates and commits the actual standing capsule against the named marker
and WORLD access. Ground runtime, HUD, input reset and actual view target must
prepare before CORE publishes readiness. Fresh reveal shares the native view
target preparation and existing chrome/recovery policy, without manufacturing a
native completion packet. Pause/settings preserve pose and hide HUD through the
stock gates. Recovery controls remain independent. Session retirement releases
geometry, capsule, actor, motion proofs, lighting and scoped callbacks. Retry
starts a new request. No alternate controller or second owner store exists.

## Historical verification boundary

The P1 entry launcher is retired. Its headless and rendered modes used to select
the real title action/provider using isolated storage and fixed RNG material.
`-InvalidReference -Mode headless` checks invalid loose references in a separate
process because loose inputs are captured for the application. Controlled failures
remove a reader binding or block the actual landing with a physics body; classic
bytes remain unchanged. Historical P1 results remain in its delivery ledger.
`tools/verify_m2_persistence.ps1 -Mode headless|rendered` selects the real stock
save/load path with a separate writer and cold reader. Its `-BoundaryFailures`
selection qualifies required-data/factory rejection and late covered recovery;
`-ExteriorCompatibility` is one narrow legacy exterior restore/walk/re-save route.
See the P2 ledger for final results, controlled boundaries and reviewed captures.
Human ordinary-play review is separate from simulated inputs. P3–P5, M3, formal
IMP-024/M2 acceptance, comprehensive checks and all Windows exports remain pending;
the latter checks await explicit scope authorization.

P3 ordinary-play follow-up: [activity-retention repair](../../../design_docs/development/evidence/M2-PLAYABLE-P3-ACTIVITY-RETENTION-2026-12-02.md)
The former acknowledgement/checkpoint repair is superseded by current-state
activity and combat/impact delivery release. Do not reintroduce its hash prefix,
receipt history or removed `-EncounterRetention` course. Use `-Activity` or
`-Consequences` with fresh saves; prior repair evidence is historical.
