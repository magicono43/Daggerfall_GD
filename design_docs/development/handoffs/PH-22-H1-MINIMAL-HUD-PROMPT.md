# PH-22 H1 — Minimal HUD for ordinary play

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**.
Read root `AGENTS.md`. Issuing this file as an implementation prompt authorizes
the bounded HUD implementation, integration and necessary presentation interfaces
below. Preparing it starts no implementation, runtime checks or other chat.
Leave changes uncommitted for the user's GitHub Desktop workflow.

## User direction and finish line

The user requests work on **crosshair, compass, interaction-mode indicators,
temporary notifications, alignment with displayed controls, readable labels,
sizing, HUD composition and vitals display**. Make **DFU-style Minimal HUD the
project's stock default**. The user will attach **two DFU Minimal HUD screenshots**
when issuing this prompt. Inspect both before implementing the visual layout;
they are the primary visual references for proportions, placement, artwork,
spacing and the amount of screen occupied. They are not included in this file,
and preparation has not inspected or inferred their exact contents.

Deliver a coherent, working HUD in the normal **Explore Privateer's Hold** route,
not only a mockup, diagnostic panel or controlled preview. Implement missing
presentation components and integrate existing ones. Do not stop at an audit or
plan. Show actual current rendered captures for the user to judge the result.
Use a small early rendered iteration to establish the visual direction, then
complete all named HUD components within this assignment.

If the references are missing from the issuing chat, inspect the existing code
and local DFU evidence and continue independent work, but request the missing
images before claiming reference-based appearance acceptance. Resolve ordinary
layout and styling details with judgment; do not ask the user to specify every
pixel. A screenshot is visual guidance, not permission to change gameplay rules.

This is a bounded **PH-22 H1** contribution using UI-006, UI-007 and AV-005/006,
with supporting IMP-002/011/016/024 interfaces. It deliberately brings the
HUD-only UI-007 contribution forward from **IMP-026**. Do not require the whole
IMP-025/057 exterior/maps chain simply to show heading, aim, modes and notices.
This does not implement discovery/maps or make full IMP-026 dispatchable.

## Baseline and delivered prerequisites

Preparation inspected clean HEAD `d1af3cc399ece1aaf629f7dbf69ad26ab86e8373`.
Inspect current HEAD/status again before editing; preserve later user work.

- [IMP-011](../tasks/IMP-011.md) is accepted in its input/bindings/resolved-camera
  scope. Physical controller/IME qualification and named joint gates remain open.
- [IMP-016 acceptance](../evidence/IMP-016-ACCEPTANCE-2026-11-24.md) delivers CHAR
  vital projections and UI-006 vitals/disclosed-effect foundations. Reuse them;
  acceptance does not mean every later breath/effect provider is available.
- [IMP-024](../tasks/IMP-024.md), its
  [view/HUD evidence](../evidence/IMP-024-INCREMENT-2-2026-12-01.md) and
  [P5 acceptance](../evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md) supply real
  world/view composition, independent HUD sampling and local presentation.
  Preserve their recorded acceptance scopes and remaining parent/joint gates.
- Current source inspection finds a label-and-bar `vitals_view.gd`, a native
  loaded-session notice and text interaction feedback; it did not find dedicated
  production compass/crosshair components. Treat this as a starting observation,
  not a runtime qualification or proof that all feedback is broken.
- Explore PH already has real walking, doors/locks, climbing, the melee test kit,
  inventory and current native continuation. Preserve those providers. Stock hand
  switching changes the active weapon while retaining normal **unmirrored** HUD
  art/anchors; explicit mod mirroring remains supported. See the
  [hand presentation decision/evidence](../evidence/PH-15-C1-HAND-PRESENTATION-2026-12-05.md).

The [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
[dependency guide](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md) distinguish
delivered foundations from unfinished population, maps, rest and other owners.
Missing unrelated features do not block the requested HUD contribution.

## Authority and implementation entry points

Read the applicable portions of these documents and follow actual callers:

- `design_docs/design/systems/UI/UI-006.md` and `UI-007.md`: vitals, disclosure,
  cues and notices; UI-001/002/003/004 for windows, routing, mod replacements,
  scaling and input ownership. UI-009 applies to changed preference controls.
- `design_docs/design/systems/AV/AV-005.md` and `AV-006.md`: world/HUD/menu
  composition; `CORE/CORE-016.md` for independent HUD visibility and input gates;
  `MOVE/MOVE-018.md` and `MOVE-019.md` for targeting and interaction modes.
  Paths in this bullet are under `design_docs/design/systems/`.
- Current decisions in `design_docs/design/GAMEPLAY_DECISIONS.md`, including
  **UI-007-D03** (this user's Minimal default), and approved GAD-02/11/12 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`.
- [View composition contract](../../../main_project/scripts/av/VIEW_COMPOSITION.md),
  [view/cursor contract](../../../main_project/scripts/input/VIEW_CURSOR.md),
  [state lifetime policy](../STATE_LIFETIME_POLICY.md) and existing native owner
  contracts only where this change touches their boundaries.

Repository-root entry points (not permission for unrelated refactors):

| Boundary | Current files |
| --- | --- |
| Normal HUD creation, binding, reveal, menus and loaded-session notice | `main_project/scripts/session/session_shell.gd` |
| Vitals, disclosed effects, overflow/details and sampled HUD | `main_project/scripts/char/vitals_view.gd`; `main_project/content/actors/vitals.json`; `main_project/scripts/data/vitals_policy.gd`, `actor_baseline.gd` |
| View targets, shared displayed geometry and view preferences | `main_project/scripts/av/view_composition.gd`, `view_geometry.gd`; `main_project/content/av/view.json`; `main_project/scripts/data/view_profiles.gd` |
| Actual camera, aim and scoped action input | `main_project/scripts/input/view_cursor.gd`, `action_input.gd`, `action_bindings.gd` |
| Committed interaction mode and results | `main_project/scripts/move/world_interaction.gd`; `main_project/content/move/interactions.json`; `main_project/scripts/data/interactions.gd` |
| Existing focused driver patterns | `main_project/tests/view_composition_cases.gd`, `ph_combat_cases.gd`, `ph_door_cases.gd`; `main_project/tools/verify_view_composition.ps1`, `verify_ph_combat.ps1`, `verify_ph_doors.ps1` |

For focused local DFU evidence, the read-only snapshot is
`reference_material/daggerfall-unity-1.1.1-cve-2025/`. Its
`Assets/Scripts/Game/UserInterfaceWindows/DaggerfallHUD.cs` composes
`UserInterface/HUDCrosshair.cs`, `HUDCompass.cs`, `HUDInteractionModeIcon.cs`,
`HUDVitals.cs`, `HUDBreathBar.cs`, `HUDActiveSpells.cs` and `PopupText.cs` (the
`UserInterface/` directory is also under `Assets/Scripts/Game/`). Trace only the
assets/settings/behavior needed to interpret the two references. DFU source is
evidence and a permitted data source under PROJECT-DATA-D01; GDScript recreation
still follows project ownership. Use the trace-dfu-behavior skill if that source
investigation becomes substantive.

## Required HUD behavior

### Minimal default, sizing and composition

Implement the attached examples' Minimal presentation as the default for fresh
settings and for a missing HUD-style preference. Preserve deliberate supported
user choices; do not reset preferences on each launch. Record how Minimal maps
onto existing settings. HUD **style**, overlay/docked layout, world resolution,
HUD pixelation and UI size are distinct choices; do not conflate them or change
the approved world-rendering defaults to obtain the look. Retain existing
supported alternatives coherently; building a new full classic/docked HUD is
not a prerequisite to delivering Minimal.

Replace intrusive developer-style gameplay chrome with the intended compact
presentation, while keeping diagnostics in appropriate review/setup surfaces
and all required recovery controls reachable. Reuse the media/font/art paths;
preserve retro artwork proportions. Choose readable contrast, spacing and
fallback artwork. Match visual and hit-test rectangles through the existing
published geometry and inverse transforms, including window resize, UI scale,
framing/letterboxing and HUD sampling. Menus and details remain readable at
display resolution. Avoid per-frame full definition copying, node reconstruction
or asset decoding; refresh current projections and changed layout efficiently.

### Crosshair and compass

Both default on, with independently effective visibility settings under UI-007.
The crosshair follows the **actual gameplay viewport and aim reference**, rather
than the whole window center when framing/docked space changes. Preserve cursor
mode, menu input consumption and owner targeting behavior. It is a passive cue;
it cannot grant targeting eligibility or invent target-identification feedback.

The compass reflects actual resolved heading using the project's LOC/WORLD/view
coordinate convention. Verify cardinal directions rather than guessing yaw sign
or north. It must update during ordinary looking/turning and reconstruct from
current state after load. Do not invent map knowledge, detection markers or a
MAGIC provider; show additional indicators only from authorized real projections.

### Interaction-mode indicators and temporary notifications

Show an intelligible icon for the committed current mode using the reference
presentation. Support the existing steal/grab/info/talk selection and cycling
handlers, including remapped controls. An unavailable gameplay action may remain
unavailable with truthful feedback; an icon does not implement theft/dialogue.
Show brief mode-change feedback only when the owner actually changes mode,
without duplicate notices from redraw, rebind or repeated selection.

Provide a reusable session-scoped routine-notice presentation for real committed
outcomes in this slice, including applicable mode changes, interaction feedback
and the existing load-result notice. Classify existing message/recovery routes
before adapting them: temporary notices cannot replace required decisions,
save failures, pending work or persistent recovery controls. Use owner-declared
semantic keys/context, not localized text alone, for eligible repeat merging.
Distinct outcomes queue briefly; saturation discards the oldest queued routine
notice under UI-007. Mid-screen replacement requires explicit supersession.
Choose sensible editable timing/capacity/style defaults and document them.

Presentation uses real time, so routine notices can expire while paused/covered
or HUD-hidden without replaying on reveal. No gameplay clocks advance because a
notice is shown. Required prompt/recovery ownership remains with CORE/UI/domain
owners. Keep only currently displayed/queued work and the metadata still needed
for its finite merge/display window; release it on expiry/supersession/session
retirement. No permanent receipt history, session-long dedup set or saved toast
queue. Observe committed owner events once through scoped bindings; do not turn
repeated rendering/polling of a retained result into a fresh notification.

### Vitals, labels and details

Give health/fatigue/magicka a compact, legible presentation matching the visual
references. Preserve UI-006's steady visibility, **including full reserves**,
correct zero-maximum handling and access to exact values in status/details.
Breath is contextual under the real owner-reported holding/recovery state.
DFU screenshot omissions alone do not change these approved visibility rules.
Preserve disclosed effect warning/overflow/detail access; redesign their compact
appearance only as needed to fit the HUD, without implementing missing magic.

The minimal overlay need not retain permanent verbose text labels or a large
details button if the references use compact art. Keep every indicator
identifiable and its exact/status information reachable through an appropriate
existing or scoped UI action. Where labels are shown, support readable text,
long/modded/localized content and enlarged UI without overlap, off-screen controls
or unusable hit regions. Passive HUD elements must not intercept gameplay input;
interactive details follow the window/focus/cursor owner.

## Ownership, modding and scope

CORE owns session readiness/HUD preference/hide reasons; MOVE/view owns heading,
aim and interaction facts; CHAR owns pools; MAGIC owns effect disclosure; UI/AV
present read-only projections. New narrow owner projections or scoped outcome
signals needed for these components are authorized. Do not move gameplay
authority into HUD callbacks, create a second camera/targeting model, or change
combat, movement, interaction reach, pools, depletion/recovery or discovery rules.

Modding is the highest priority. Publish stable HUD component/target identities
and validated DATA/MOD configuration for appearance/assets, anchors/offsets,
scale/format/labels and relevant notice policy, reusing established publication
and replacement contracts. Existing `vitals-view-v1` has restricted width/height
and bar/number formats; deliberately extend the owned validator/consumer contract
if compact reference art needs more, rather than bypassing validation or forcing
geometry through unrelated fields. Expose supported whole-view replacement under
UI-003 as well as individual edits. Preserve deterministic shipped→mod→captured
loose precedence, provenance, pre-menu validation and content locking. Do not
hardcode stock art/positions into generic gameplay owners or create an arbitrary
untrusted callback/script path. Record any added adapter/capability schema.

Keep `reference_material/`, `base_data_files/` and external classic data read-only.
Reuse classic/DFU assets through supported media paths where appropriate; record
source/licensing and intentional differences for any adopted asset/data. New
libraries or a new HUD framework are not required by this assignment.

HUD instances/notices are runtime state. Application preferences persist through
CORE settings; native load rebuilds current HUD facts and binds the new scope
without replaying prior notices. Define the owner, consumers and release condition
of new processing records. No new SAVE history or old-save migration is requested.

Exclude inventory/map/rest/character-screen redesign, full IMP-026 discovery/maps,
new enemies/magic/detection, dual wielding, broad balance changes and a whole
PH-22/M2/M3 acceptance exercise. Preserve the current first-person art and
unmirrored stock hand policy while checking that it composes below HUD/menus.

## Focused verification and delivery

Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
for the functional increment. Apply
[fast-ui-polish](../../../.agents/skills/fast-ui-polish/SKILL.md) to visual
iterations: actual rendered previews plus affected controls, then proportionate
headless/rendered checks for the new cue/notification/configuration boundaries.
These are independent evidence; screenshot review alone does not qualify owner
integration. Do not rerun unrelated suites after each spacing adjustment.

### Production integration and focused headless checks

Exercise real HUD projections and stock handlers through fresh Explore PH:
heading/cardinal conventions, mode selection with same-mode repetition, vital
changes/zero maximum, notice ordering/merge/supersession/expiry and scope cleanup.
Check HUD preference versus independent hide reasons, pause/input handoffs and
session replacement/load rebuilding current state without stale cues/notices.
Use clearly labeled controlled fixtures only for unavailable breath/effect sources
or hard-to-trigger boundary cases; do not claim their real providers are complete.

### Rendered appearance and input alignment

Inspect genuine current PH captures against both supplied examples: ordinary
Minimal HUD, changed vitals, changed mode/notice and enlarged/readable layout.
Select a small representative set of supported resize/aspect/UI-scale/retro/HUD
sampling cases justified by the changed geometry, not an automatic full matrix.
Check that crosshair/aim and actual control hit regions match displayed positions;
menus/details retain focus, Back/cancel and scrolling without click-through,
accidental attacks or a HUD flash. Verify correct first-person/HUD/menu layering.
Return a direct reproducible preview command and a short human comparison route.

### Preferences and mod boundary

Exercise actual stock settings handlers for changed controls. Verify application
independently from persistence: accepted changes, rejected input, failed saving
and fresh-process relaunch. Check default Minimal with fresh disposable storage
and preservation of supported explicit choices. Verify at least one real mod
appearance/placement or format override, one notice-policy override and invalid
input at their changed consumers, with attribution and safe rejection/fallback.
Do not run a broad mod-support audit.

### Launcher selection, evidence and deferred gates

Inspect current launchers before reuse. `verify_view_composition.ps1` has
`-Mode headless|rendered` but uses a bounded composition fixture and a relaunch
course; it is not by itself ordinary PH HUD acceptance. `review_room.ps1` still
forwards the now-retired `-WalkingRoom` switch to
`review_physical_settlement.ps1`, so do not advertise it as a working direct HUD
preview without repairing/replacing that route. The maintained PH combat/door
drivers illustrate current normal-entry/storage/source-identity patterns; their
whole courses are not mandatory HUD checks. Add a small maintained HUD-specific
driver/preview if needed and report its **actual verified** commands/selectors.
Do not invent a passing command or revive old receipt-history fixtures.

Use disposable storage and record exact HEAD/source/input identity. Preserve
before/after captures, reference interpretation, delivered components, targeted
results, any intentional differences and relevant reused-evidence freshness
limits in `design_docs/development/evidence/PH-22-H1-MINIMAL-HUD-<date>.md`.
Update affected contracts, decisions and PH/task progress links without rewriting
prior acceptance. Distinguish implemented, machine-checked, human-reviewed and
pending providers. Do not claim whole PH-22, parent IMPs or milestones complete.

Comprehensive checkpoints, broad regression/stress/corpus/platform matrices and
Windows debug/release exports remain **deferred, awaiting explicit user instruction
and specific scope authorization**. This prompt authorizes proportionate targeted
checks of this change and directly affected callers, not that broader work.

Follow [artifact cleanup](../RUN_ARTIFACT_CLEANUP.md): compact understood inactive
task-owned outputs after containment/activity/evidence checks, preserve compact
reports and necessary reviewed captures/unique recovery inputs, and retain no
copied build without an active recorded need. No commit/push/branch switch.
Finish with concise changes, exact checks, remaining limits and actual screenshots
plus a practical review route for all named HUD components.

## Preparation record — not implementation evidence

Started 2026-12-05 11:05:21 EST (UTC−05:00). Preparation reads current source,
launchers, approved specifications and delivery/acceptance records. The two future
reference images have not been supplied here. No implementation, engine/runtime
check, comprehensive checkpoint, export, other agent/chat or Git publication is
started by preparing this prompt. Completed preparation 2026-12-05 11:09:44 EST,
elapsed 4 minutes 23 seconds. All 14 local handoff links and 35 named authority/
implementation/launcher paths resolved; current launcher restrictions were
inspected and `git -c core.safecrlf=false diff --check` passed. The handoff,
user-direction record and two PH indexes remain uncommitted documentation only.
