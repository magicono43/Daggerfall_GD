# PH-15 C1 — Player combat, test weapons and feedback polish

Work in `C:\Godot\Projects\Daggerfall_GD`, using Godot **4.7.2**.
Read root `AGENTS.md`. Issuing this file as an implementation prompt authorizes
the bounded repairs, slice weapon-kit integration and necessary owner interfaces
below. Preparing it starts no implementation, runtime verification or other chat.
Leave changes uncommitted for the user's GitHub Desktop workflow.

## User direction and finish line

The user is happy with climbing for the current vertical slice and wants to move
on to **player combat and polish**, especially:

1. Finding and fixing bugs in the first-person/HUD attack animations.
2. Making more weapons available in the actual vertical slice for testing.
3. Improving related feedback, including sounds when attacks hit walls/solid
   collision, and other concrete combat presentation problems found in play.

Treat these as priorities for investigation and implementation, not an assertion
that every animation or sound is broken. Reproduce concrete problems, preserve
before evidence and fix their owning boundary. Use judgment for closely related
polish and incorporate further user observations. Do useful independent work
before asking for missing reproduction details; do not stop at an audit/plan.

Deliver through **Explore Privateer's Hold**, stock combat input and ordinary
inventory/equipment. A debug weapon cycler, mocked HUD playback or standalone
combat room alone does not deliver this slice improvement. Give the user a short
weapon roster and a practical review route when finished.

This is a bounded contribution to **PH-15**, combat presentation within **PH-22**,
and combat-related cues within **PH-19**. It is not completion of those whole
rows, reopening all of accepted IMP-019, full dungeon population or a new combat
design. Preserve the current walking, doors, climbing, locks and native owners.

## Current baseline and delivered prerequisites

Inspect current HEAD and working tree before editing. Preparation inspected clean
HEAD `212fdcbe096031fc44b8cc6bca7a8fda66143c0f` (the user committed the preceding climbing work). Do not assume
that later user changes belong to this assignment.

- [IMP-019](../tasks/IMP-019.md) and its
  [acceptance](../evidence/IMP-019-ACCEPTANCE-2026-11-30.md) deliver accepted player
  admission/timing, contact, physical settlement, first-person art and feedback
  foundations. Its mod repairs are also accepted in that recorded scope.
- [P5 acceptance](../evidence/M2-PLAYABLE-P5-ACCEPTANCE-2026-12-03.md) accepts the
  bounded local audio/presentation contribution and Persistent Playable Build
  Plan. It does not establish complete PH population, soundscape or all M2 gates.
- The current PH scenario has real nonmagical player combat capability but
  **no population and an empty fresh inventory**. Its validator explicitly
  requires empty possessions; the entry provider initializes `pool:[]`.
  Adding JSON items without extending the validated entry contract will fail.
- Classic first-person mappings already cover ITEM templates113..130, fists and
  a declared werecreature profile. Reuse the existing media/definitions rather
  than creating another weapon renderer. A bow art mapping does not establish
  a working ranged gameplay provider.
- The user now considers climbing satisfactory **for slice testing**. Preserve
  the current guaranteed climbing checks,15° entry, lip speed, pillar/connected
  contact fixes and nonblocking qualified banners. The latest repair is in the
  [climbing feedback ledger](../evidence/IMP-040-C1-FEEDBACK-2026-12-04.md).
  This statement does not claim full IMP-040/M4 qualification.

Use the [PH review](../PRIVATEERS_HOLD_RECREATION_REVIEW.md) and
[dependency guide](../PRIVATEERS_HOLD_IMPLEMENTATION_DEPENDENCIES.md), especially
PH-15/19/22, to keep unfinished providers distinct from this assignment.

## Authority and useful entry points

Read the relevant portions, expanding only where a concrete dependency requires:

- `design_docs/design/systems/COMBAT/COMBAT-001.md` through `COMBAT-005.md`,
  `COMBAT-010.md`, `COMBAT-012.md` and `COMBAT-013.md` for selected behavior;
  `design_docs/design/systems/AV/AV-007.md` and `AV-008.md` for presentation.
- [Player timing](../PLAYER_ATTACK_TIMING_CONTRACT.md),
  [contact](../PLAYER_CONTACT_CONTRACT.md),
  [first-person/feedback](../FIRST_PERSON_FEEDBACK_CONTRACT.md),
  [current local audio](../M2_LOCAL_PRESENTATION_CONTRACT.md),
  [current combat/impact lifetime](../COMBAT_IMPACT_STATE_CONTRACT.md) and
  [state lifetime policy](../STATE_LIFETIME_POLICY.md).
  Later lifetime refinements override historical receipt/history requirements.
- [Current nonmagical door delivery](../evidence/IMP-042-D1-2026-12-03.md) refines
  older contact-contract statements that door providers are still future work.
  Inspect the actual mechanism provider before changing door impact handling.
- Approved GAD-02/06/09/11 in
  `design_docs/analysis/architecture/ARCHITECTURAL_DECISIONS.md`; current applicable
  gameplay decisions in `design_docs/design/GAMEPLAY_DECISIONS.md`.

Implementation entry points, paths relative to the repository root:

| Boundary | Files |
| --- | --- |
| Stock attack input, capture, timeline and contacts | `main_project/scripts/input/player_combat_input.gd`; `scripts/combat/player_attacks.gd`, `player_contacts.gd`, `player_contact_world.gd`, `physical_settlement.gd` under `main_project/` |
| First-person HUD/view and feedback | `main_project/scripts/av/first_person_visuals.gd`, `first_person_model.gd`, `combat_feedback.gd`, `view_composition.gd`, `local_audio.gd` |
| Normal composition and fresh/native entry | `main_project/scripts/session/session_shell.gd`, `m2_entry_provider.gd`, `native_local_provider.gd`; `main_project/scripts/data/m2_scenarios.gd` |
| Equipment and published content | `main_project/scripts/item/equipment.gd`; `main_project/content/scenarios/ph_geometry.json`, `content/combat/first_person.json`, `player_attacks.json`, `feedback.json`, `content/items/equipment.json`, `content/av/local_audio.json` under `main_project/` |
| Validators | `main_project/scripts/data/first_person_visuals.gd`, `combat_feedback.gd`, `item_equipment.gd`, `local_audio_policy.gd` |

Follow actual callers; these are entry points, not permission to refactor every
listed owner. CORE owns session/gates, ITEM owns possessions/equipment, CHAR owns
pools/practice, COMBAT owns attacks/contact/settlement, LOC owns geometry facts,
and AV presents their results. SAVE coordinates current owner snapshots.

## Required implementation

### First-person attack animation repairs

Audit actual ready/unready, idle, wind-up, commitment, recovery and cancellation
with fists and the selected weapons. Check applicable directions and hands,
rapid/repeated input, switching equipment, moving, pause/menu focus and returning
to play. Identify the real cause of wrong/missing/stuck frames, positioning,
mirroring, clipping/layering or source mismatch before changing mappings/timing.
Do not claim a specific bug merely because it appears in this review list.

Use COMBAT's captured source/hand/direction and eligible elapsed/marker/duration.
Keep `presentation()` observation side-effect free: rendering must not call
admission/readiness reconciliation that can cancel an attack. AV cannot create
commitment markers, damage, contact, fatigue or practice. Skipped/repeated render
frames sample the current pose without replaying gameplay or sounds. Preserve
source-switch/interruption rules instead of animating a replacement weapon as
the old committed strike. Classic anchors, direction mappings and limited
left-hand mirroring remain explicit DATA choices; do not blanket-mirror all art.

### A real, replaceable slice weapon kit

Choose a practical small roster of **ordinary nonmagical melee weapons** from
current resolved definitions, covering distinct art families and supported hand
arrangements: for example a dagger/blade, axe, blunt weapon and two-handed weapon,
alongside fists. Exact roster/material choices are engineering discretion; list
what was selected and why. Prefer useful coverage over dumping the whole catalog.

Declare an explicit validated, moddable **pre-M3 slice kit** through the normal
DATA/session/ITEM interfaces. Narrow scenario/provider/validator extensions needed
for it are authorized. Current empty-inventory restrictions must be deliberately
updated, not bypassed. Use real owned item instances, condition, capacity,
equipment transitions and provenance. Make the kit accessible through ordinary
inventory and normal equip/ready controls in Explore PH, with clear review steps.

The kit is fresh-slice setup, not completed M3/New Game grants or full IMP-036.
Give one appropriate kit per fresh character; loading must restore current items,
equipment and condition without granting the kit again. Verify supported current
native round-trip/cold load for the added possessions/equipment. No old-save
migration is requested. Keep identities and definition/content compatibility
explicit; do not weaken validation to accept arbitrary legacy payloads.

Do not enable bows/projectiles, magic/enchantments, unsupported forms or new
combat mechanics merely because their art exists. Those require their real
providers. Do not weaken enemies or globally guarantee combat rolls for testing;
the temporary guaranteed **climbing** policy is unrelated.

### Combat impact audio and related feedback

Treat “hitting walls/collision” primarily as **weapon/world contact**, not an
automatic sound on every player physics collision. Distinguish swing through air,
actual solid impact, actor injury, accuracy miss/deflection and ineffective
material. Polish relevant timing, consistency, mix and readability through the
existing feedback/local-audio owners and published definitions.

Trace the current static-impact and mechanism routes before adding audio.
`physical_settlement.gd` returns static-impact receipts with no actor components;
the existing `environment_struck` signal and its mechanism emission are useful
entry points. AV currently consumes `component_settled` for actor feedback.
Verify actual coverage instead of assuming a returned receipt already produces
audible world feedback. Add/extend a narrow owner-issued committed-contact
projection if needed; do not fabricate actor injury components or drive sounds
from sprite overlap, incidental ray polls or every physics frame.

Preserve COMBAT-005's enemy-first/central-purpose rules, obstruction and closed
versus open/moving-door policy. A sound must not accidentally bash/activate a
door or damage a wall. Stock arc-wall cancellation is still off; collision audio
does not authorize enabling that optional wall-stop mechanic. Thin qualified
banner decorations must retain their existing nonblocking classification.

Use real contact position/source and stable current delivery identity. Exact
retries, cancellation, pause/resume or repeated callbacks must not duplicate a
cue. Define owner, required consumer and release condition for new delivery work;
release it when done. Active playback has its own finite lifetime. No session-long
attack/receipt history, permanent dedup set or compaction journal is allowed.
Respect master/category mute/volume, existing local falloff, pause and retirement.
Choose sensible replaceable stock clips; use surface-specific variants only when
the owner supplies trustworthy surface facts. Missing optional resources and
required-resource recovery must remain truthful and scoped.

## Source, modding and scope constraints

Modding remains the highest priority. Keep kit definitions, frame/hand mappings,
sound choices and applicable tuning on existing DATA/MOD/captured loose paths,
with validation, stable identities, provenance and content locking. Routine
classic/DFU data choices and corrections are authorized under PROJECT-DATA-D01;
record source/license and intentional differences. Keep external classic data,
`base_data_files/` and `reference_material/` read-only. Do not bake per-weapon
exceptions or PH-specific behavior into generic gameplay/AV owners.

Full PH population/loot, flying/ranged/caster enemies, dungeon music/lighting,
all HUD/menu redesign, broad balance work and full M3/IMP-036 are outside this
assignment. Their absence does not block improving the current player kit,
animations and wall feedback. For actor-hit regression checks use real COMBAT/
CHAR owners with controlled target fixtures or an already qualified encounter.
If useful, a small explicitly authored optional combat-review scenario may reuse
the real ground/noncasting provider and PH geometry; do not silently populate
the ordinary dungeon or call that PH-07/08 complete. Default Explore must itself
deliver the weapons/HUD/world-impact improvements.

## Verification, evidence and delivery

Use [implement-increment](../../../.agents/skills/implement-increment/SKILL.md)
and focused regression investigation as applicable. Preserve the original
reproduction before repair; keep a short list of fixed, not-reproduced and still
pending observations. Verify the actual stock handlers and owner results.

**Launcher warning:** Current `verify_m2_persistence.ps1` rejects the retired
P1–P5 selections after PH replaced the room/rat composition.
`review_combat_feedback.ps1` wraps `review_physical_settlement.ps1`, whose old
Feedback/SmokeTest routes are retired for current lifetimes.
`review_player_attacks.ps1` can automatically run an older rendered suite.
Do not blindly execute historical commands or revive histories to satisfy them.
Inspect current fixtures first. `verify_combat_feedback_units.ps1` bundles units,
503 weapon frames and preference probes; it is not a mandatory whole bundle for
every polish iteration. Select coverage justified by the changed boundary.

Add/extend a maintained focused PH combat driver if needed. Existing
`main_project/tools/verify_ph_climbing.ps1` and `verify_ph_doors.ps1` illustrate
normal entry, source identities/guards and isolated-storage patterns, not combat
acceptance commands. Record the actual new commands and selectors. Do not mutate
hashed inputs while a runner is active. Run one demanding engine job at a time
unless safe capacity/isolation warrants otherwise; independent light work may
continue. Preparing this prompt authorizes no runtime command now.

When issued, proportionate targeted verification is authorized, including
independent headless and rendered checks of changed behavior and affected callers:

- Ordinary PH entry, inventory/equip/ready and all selected weapon animations;
  cancellation/switch/pause/input gating and correctly completed recovery.
- Actual attack admission/commitment and unchanged once-only gameplay outcomes;
  no render-rate-dependent markers, costs or extra contacts.
- Committed solid impact versus air/actor/miss, correct door/decoration treatment,
  lost-ack/repeated-delivery behavior and no repeated collision audio spam.
- Real playback admission/position, preferences, retirement and bounded active
  resources. Review renders/captures; physical speaker/headphone acceptance is
  not proved by an audio node merely existing.
- Current kit/equipment SAVE and independent fresh-process load, with no duplicate
  grants or replayed attack/audio. Changed DATA/MOD mappings should receive a
  focused real override plus invalid-input/fallback check at the affected boundary.

Choose a small representative subset per iteration; do not turn this list into
an automatic comprehensive feature/project matrix. Comprehensive checkpoints,
broad regressions/stress/corpus/platform sweeps and Windows debug/release exports
remain **deferred, awaiting explicit user instruction and scope authorization**.
Do not infer that authority from this prompt, an increment number or prior passes.

Update the existing task/owner contracts and a compact execution ledger with
exact build/input identity, before/after evidence, chosen roster/cue provenance,
targeted results, reused evidence/freshness limits and deferred integrations.
Keep prior acceptance history and PH IDs intact; do not mark whole PH rows,
IMP-024/M2/M3 or other parent tasks complete from this polish work.
Follow [artifact cleanup](../RUN_ARTIFACT_CLEANUP.md): compact understood inactive
task-owned outputs, preserve reports/captures/unique recovery inputs, verify
containment/activity and avoid retaining copied builds. Leave commits/pushes to
the user. End with concise changes, results, remaining limits and a short human
review: how to obtain/equip each weapon, attack, hit a wall/door and compare cues.

## Preparation record — not implementation evidence

Prepared from2026-12-04 18:50:16 to2026-12-04 18:59:54 EST (UTC−05:00).
Documentation inspection checked15 local handoff links and32 named implementation/
launcher paths, read current launcher restrictions and passed `git diff --check`.
The PH review/dependency indexes link this assignment. No implementation, runtime
suite, export, other agent/chat, commit or push was started. These documentation
changes remain uncommitted; the findings above are source inspection, not a new
combat qualification result.
