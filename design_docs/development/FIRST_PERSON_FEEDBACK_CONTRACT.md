**Player Shield exception, 2026-12-18 · COMBAT-012-D13.** On an incoming
`physical-melee` result for the player with a positive CHAR Shield debit,
use the contact position and impact sound even if no health was lost.
Start the existing flash and give a surviving player the usual optional
voice roll with the incoming `requested` amount for severity. This is the
exception to the actual-loss rules below. Both full and partial absorption
qualify. Keep the measured loss, final survival, blood, ordinary injury
rules and player preferences separate. No new timers or SAVE state.

The optional `shield_melee` field on `av.combat-feedback:profiles/stock`
controls only this presentation. `enabled:false` returns to health-only
feedback. `voice:false` and `flash:false` individually ignore the absorbed
portion. `impact` replaces the regular impact list, and `natural_impact`
can specialize unarmed strikes. Enabled defaults to true, including in
older replacements without the field. Clip preparation shares the existing
budget. See the [patch examples](../../main_project/content/combat/PROVENANCE.md#player-shield-feedback)
and [targeted evidence](evidence/PH-SHIELD-MELEE-FEEDBACK-2026-12-18.md).

**Combat media, 2026-12-17.** The selected hand can prepare idle and attack
frames while hidden. MAGIC readiness permits the same for casting hands.
A low priority worker per layer decodes detached classic inputs. The main
thread resolves replacement assets and publishes up to two decoded frames
per layer per update. Each layer limits speculative classic images and
replacement images separately to 2,097,152 pixels each. Samples that arrive
earlier use the ordinary loader immediately. Hand, direction, material,
dye, mirroring, logical geometry and the owner clock still control display.
Retire workers and cached textures with the view.

Before reveal, the current local audio cache can prepare up to 64 clips
totalling 48 seconds from resolved combat mappings, resident voices and
selected spell profiles. Actual cues retain all selection, preference,
priority and playback decisions. Unavailable or skipped clips follow the
ordinary live path. See the [evidence](evidence/PH-COMBAT-MEDIA-2026-12-17.md).

**Resident impact art, 2026-12-17.** Before fresh or restored reveal, AV
may prepare complete texture sequences for resolved enemy models within a
262,144 pixel preparation budget. Share art by ordered source within the
locked scope. Keep timing, size, accessibility, requiredness and cue choice
with the actual event. Omitted or failed preparation falls back to normal
first-use loading and recovery. Release the textures at retirement and
rebuild from current content on restore. No SAVE field or cue replay.
See the [measurements and mod checks](evidence/PH-PLAYER-HIT-2026-12-17.md).

**Physical archery extension, 2026-12-10:** Actual first-person bow frames sample captured COMBAT time, including full-draw holding and cooldown hiding. Current arrow visuals and release/impact audio observe COMBAT; neither presentation refresh nor a cosmetic failure creates or repeats a shot. No-ammo input uses the DATA HUD announcement route. See [physical archery](PHYSICAL_ARCHERY_CONTRACT.md).

**2026-12-16, first contact.** Classic impact animation setup uses the
already decoded first image for both its frame count and texture. Subsequent
frames keep their original order, validation and timing. See [first-hit
measurements](evidence/PH-GALLERY-AND-DEATH-MESSAGES-2026-12-16.md) and the
[optional enemy messages](CORPSE_PREPARATION_CONTRACT.md).

**2026-12-05 PH-15 C2:** PH-15 C2 carries ITEM dye appearance separately from gameplay material, validates required classic remaps and isolates effective remaps in the texture cache. See [weapon material presentation](WEAPON_MATERIAL_PRESENTATION_CONTRACT.md).

**Delivery lifetime refinement, 2026-12-02:** Existing swing/miss/impact choices
remain AV-owned. Deduplication lasts only through COMBAT's current delivery;
finished voices/animations release themselves, without retaining old attack
records. Required-art recovery keeps one useful diagnostic until recovery/retirement.
No new clips or gameplay RNG draws are introduced. See the
[current contract](COMBAT_IMPACT_STATE_CONTRACT.md) and
[targeted evidence](evidence/COMBAT-IMPACT-SIMPLIFICATION-2026-12-02.md).

# First-person presentation and settled feedback — IMP-019 Increment 4

**2026-12-08 weapon unsheathe audio:** COMBAT's successful live sheathed-to-drawn
`request_ready` transition emits one `weapon_readied` packet with current session,
actor and ITEM-selected source. Rejected requests, sheathing, selected-hand
changes, temporary visibility restoration and native reconstruction emit no cue.
AV rechecks the current scope/player/drawn source and uses the existing
`item.equipment:profiles/equip-sounds` weapon-family map and
`inventory.equip.<family>` media target. Natural/empty/shield hands remain silent.
Short blades use377, long blades378, two-handed blades379, staff380,
mace/hammer413, flail414, axe415 and bow416 (DAGGER.SND ordinals), following pinned
DFU `WeaponManager.SetWeapon/ToggleSheath`, `FPSWeapon.PlayActivateSound` and
`DaggerfallUnityItem.GetEquipSound`. No second selector table or gameplay source
authority is introduced. Package/captured-loose DATA and media replacements apply.

Optional feedback `audio.draw` selects a local audio profile; omission inherits
`audio.swing` / the existing player-swing default. The stock listener routing uses
Effects volume/mute and the eligible simulation clock, sharing the existing swing
priority. Each fresh draw has an ID unique among live voices; the scalar cursor
resets on scope retirement and is not a receipt/history. Local audio releases
finite playback on completion/retirement. AV's existing active-voice list also
tracks draw cues, stopping them before a local AV retirement resets its cursor;
rebinding presentation does not replay drawn intent. Completed voice metadata is
removed by the existing expiry loop. A missing optional cue retains only one
current `weapon-draw` diagnostic until success or retirement, never a gameplay
hold or queued replay. No draw receipt, voice or cursor enters native SAVE. See
[repair evidence](evidence/PH-WEAPON-DRAW-AUDIO-2026-12-08.md).

**2026-12-08 death audio:** Active NPC pain/contact playback carries a current
actor tag solely to stop those sounds on confirmed defeat. Expiry, defeat and
scope retirement release that tag; dead actors cannot emit new owned cues.
CORPSE body fall remains a separate ready-remains cue. No history or native field
is added. See [focused evidence](evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).

**Enemy feedback follow-up, 2026-12-07:** Ordinary slice physical IDs explicitly
map to rat/bat/orc/skeleton/thief profiles. Armed misses/zero contacts use the
defender's declared parry alternatives; natural attacks and NPC misses against
the player use source swing/miss. Positive settled loss retains ordinary impact
and eligible splatter. Skeleton uses non-blood bone fragments, archive 380 record
2. Optional profile `body_fall:[clips]` uses the same ordinal/media-export
validation and reference closure as other clips; empty/omitted means silence.
CORPSE's live readiness transition supplies the real corpse point, and AV routes
the chosen cue through world-impact / Effects. Voices does not gate body fall.
Playback has its existing finite lifetime; native reconstruction is silent and
no completed fall/attack history enters SAVE. See
[source trace, checks and limits](evidence/PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

**User hand-presentation clarification, 2026-12-05:** Shipped classic profiles
now declare `mirror_left:[]`. Either selected hand uses the same ordinary artwork
and per-direction anchor; switching still changes the real COMBAT/ITEM source.
The existing validated `mirror_left` list and dedicated per-hand profiles remain
available to mods. This supersedes the older shipped idle/down/up mirroring choice
recorded below, without enabling dual wielding or changing attack/hand timing.
See the [follow-up evidence](evidence/PH-15-C1-HAND-PRESENTATION-2026-12-05.md).

**PH-15 C1 extension, 2026-12-04:** `combat-feedback-v1` optionally declares
`environment:{natural:[clips],weapon:[clips]}` through the same validated DATA,
MOD and captured loose path. COMBAT's current committed static contact supplies
source identity and actual point; AV uses the existing impact audio profile and
priority without fabricating actor components. Empty alternatives mean silence.
The default is Hit2 (109) for natural contact and Parry6 (433) for weapons,
following the attributed DFU WeaponManager distinction. LOC retains its ordinary
door-bash cue (7), now at the contact point; AV does not layer another generic
impact over it. Current pending delivery attests callbacks; operation release
removes choices/dedup while active playback has its own finite lifetime. No
surface material, damage, wall-stop mechanic or new gameplay RNG is inferred.
See [C1 execution](evidence/PH-15-C1-2026-12-04.md) for animation observations,
targeted results and limits; earlier acceptance remains in its recorded scope.

Gameplay authority remains AV-007/008 and COMBAT-012/013, with GAD-02/06/09/11.
This contract describes the bounded implementation. User acceptance, parent
IMP-019, M2, native SAVE and the deferred joint providers remain separate gates.

## Composition and action authority

The stock session shell composes `av/first_person_visuals.gd` and
`av/combat_feedback.gd`, retaining the existing classic enemy renderer and real
MOVE capsules. `player_combat.presentation()` projects captured scalar timing,
source and hand facts without contact histories. It deliberately does **not**
call `readiness()`: that simulation/input reconciliation path can cancel an
attack. ITEM supplies a narrow art projection, including enchantment, captured
separately at admission. Optional art lookup cannot reject admission.

AV samples elapsed/marker/duration, cancellation and settlement. It cannot issue
an attack marker, contact, cost, practice or health request. A skipped render
samples the current pose; sprite and model retries never replay gameplay. Sway
uses committed MOVE surface distance on a separate view transform, bounded to
5% of the logical viewport with response 0..20. Root defaults and individual
profiles can declare idle/wind-up/recovery weights in 0..1. Disabled amplitude or
response clears the offset. It does not move the aim camera.

`av.first-person:profiles/stock` (`first-person-visuals-v1`) is normal DATA
add/replace/patch content with captured loose precedence, provenance, atomic
reference validation and run-long locking. Source mappings can select dedicated
left/right profiles. Profiles are classic CIF, exported sprite sequences, or
exported animated models. All supplied action directions and hand placements
are explicit. Marker-normalized mappings preserve captured gameplay durations.
Optional profiles can name one terminal compatible presentation fallback; source
identity remains unchanged. Optional failure is cached/diagnosed and omitted;
explicit retry clears only presentation caches. Required failure acquires a
scoped CORE recovery hold. The [live recovery screen](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md)
keeps that hold across failed attempts. Retry samples the current presentation
without advancing gameplay. Success, a confirmed end of visibility or retirement
releases this hold. A required one-shot combat cue has no safe replay.
Its screen offers confirmed return to title or shutdown.

The 2026-11-30 mod-review repair permits `idle` plus up to 64 stable authored
action direction IDs in classic `directions`, sprite `sequences`, and model
`clips`. Partial action maps are allowed, but `idle` is mandatory. Classic stock
directions retain their seven-element legacy anchor arrays; additional direction
IDs require `alignment` and `offset` objects keyed exactly like `directions`.
Missing optional directions use a matching declared terminal fallback or produce
an attributable omitted frame without poisoning usable idle/action bindings.
Missing required directions enter the same scoped recovery path. None of these
paths substitutes a gameplay direction or advances the owner marker. Model FOV
is applied from the selected profile on every sample, independently of shared
immutable mesh identity. Every nested profile is type-checked before fallback
traversal, and DATA rejects adapter validation errors or invalid return types
instead of treating them as successful publication.

## Classic media and provenance

`classic-image-v1` now dispatches WEAPO*.CIF to the separately attributed
`classic-weapon-cif-v1` decoder: ready IMG except bow, then bounded 76-byte
animation headers, 31 offsets and bounded RLE frames. Offset/extent, dimensions,
run output and contiguous frame-table validation precede allocation/consumption.
Frames use the source's main dimensions, matching the traced reader rather than
inventing different last-frame geometry. Active classic access caches immutable
source bytes and reports file/palette SHA-256, address, remap and converter.

Baseline mappings cover ITEM templates 113..130, natural fists, and the declared
werecreature profile. Dagger/tanto use WEAPON02; staff 01; blades 04; mace 05;
flail 06; hammer 07; axes 08; bow 09; fists 10; werecreature 11. Enchanted melee
uses WEAPO1xx, including the magic axe record permutation. Material tables remap
palette indices 112..127; ART_PAL.COL index zero is transparent. Source assets
remain external and read-only. Native 320×200 positions use explicit bottom,
left/right/centre anchors and offsets; stock left-hand mirroring is restricted
to idle/down/up, as traced in FPSWeapon, rather than mirroring every direction.

Evidence is the pinned DFU 1.1.1 `API/CifRciFile.cs`, `Utility/WeaponBasics.cs`,
`Utility/ImageProcessing.cs`, `Game/FPSWeapon.cs`, `Game/EnemyBlood.cs`,
`Game/EnemySounds.cs`, `Game/Items/DaggerfallUnityItem.cs` and `SoundClips.cs`.
DFU is MIT, copyright Daggerfall Workshop; existing repository attribution remains
applicable. Tables and recreation code follow PROJECT-DATA-D01. No original
executable parity is claimed. The 503-frame probe covers the specifically listed
17 weapon files; it is not a dungeon corpus or project checkpoint.

## Animated media and composition

`animated-view-glb-v1` is a distinct model export profile. Static GLB remains
static. The new profile admits embedded glTF triangle/material dependencies and
named LINEAR/STEP translation, unit-quaternion rotation and positive-scale tracks.
The view profile is capped at 16 MiB, 256 nodes, 64 meshes, 2,048 accessors,
4,096 buffer views, 100,000 total primitive vertices and 600,000 indices.
It permits at most 64 clips, 512 total tracks and 262,144 input/output keys, with
at most 65,536 keys per accessor and bounded times/transforms. Sparse accessors,
external URIs, scripts, events, skins/morphs and arbitrary scenes are rejected.
Transform animation is qualified; skeletal animation is not claimed.

Each consumer constructs its own visual nodes and continuously samples the
validated clip against captured owner progression. Shared media remains immutable.
Dedicated placements are explicit. The transparent view-model viewport owns a
separate world containing only view meshes, with profile FOV 50..100 degrees,
near 0.01 m and far 10 m. World walls cannot hide the whole weapon, and this pass
contains no world objects that could be revealed through walls. Sprites/models
and player injury overlay precede stock HUD/menu controls. Full AV-005 retro and
AV-006 effects composition awaits the real IMP-024 providers; this pass does not
certify those joint gates.

Bow ready art and compatible authored clip/sprite resource bindings exist. Real
bow/cast release, MAGIC form selection and projectile origin remain their future
owner contracts; no visual callback supplies them. No unqualified form override,
released projectile or casting gameplay is enabled here.

## Settled cues, randomness and preferences

COMBAT emits retained component results after required movement admission.
`av.combat-feedback:profiles/stock` (`combat-feedback-v1`) declares model/anatomy,
impact/parry/voice/swing maps, classic or exported image cue sequences, accessibility
tags, dimensions, timing and requiredness. Sound entries are classic ordinals or
exact declared media audio exports. Missing optional audio is attributable silence.
The course anatomy and NPC voice baseline are explicitly synthetic and do not
infer species or gender from the rat/knight pictures.
An explicit `combat.physical` definition ID in the models map takes precedence
over the declared humanoid/monster fallback. Publication validates those IDs;
settlement forwards the resolved definition's stable `identity.record`.

Physical blood and pain require actual settled loss L. D0, delivered Dp, L,
restoration, death and separate effect receipts remain distinct. Material rejection
emits one nonmodal explanation per attack. During player melee, AV keeps only
the explanation flag across target releases until COMBAT settles the attack
or the session retires. Each reached component still has its own impact
decision and release. See [M3 playtest C](evidence/M3-PLAYTEST-01-C-2026-12-29.md).

Under [playtest AC](evidence/M3-PLAYTEST-02-AC-2027-01-01.md), a current player
melee component consumes the free swing for that attack before the next
presentation poll. A failed roll counts as contact. Keep the component's
positional miss, parry or hit decision, including optional silence. Two
reached targets may play the same recording. A marker with no such delivery
still plays the listener-relative swing. Later sweep samples never cancel a
voice already started. AV reuses its session swing cursor and clears it at
retirement. No sound history enters SAVE.

`swing_sources` maps weapon profile IDs to arrays of classic ordinals or
exact audio exports (`provider`, `key`). An absent entry uses `swing` and an
empty array requests silence. A patch replaces the whole map, so carry forward
peer entries. Missing or incompatible exports reject preparation with the
referring field's source, even after a later patch changes another field.

Miss/zero/prevention use explicit
deflection/miss treatment. Lethal injury can emit impact/blood, with no surviving
pain voice or ordinary force. Surviving eligible humanoid voice chance is 40%;
the stock rational `heavy_threshold` is 1/4, exactly `4*L >= intake.maximum`.
Thresholds and bounded 0..8 cue priorities are explicit replaceable data.
Player voice mappings use CHAR's narrow
race/gender projection; unavailable mappings omit rather than infer a form.

AV owns a separate RNG, seeded at its own entropy boundary. Fixtures pin its seed;
gameplay stream names, derivation, draws and snapshots are unchanged. Cue identities
retain choices before optional resource work. Duplicate events cannot reroll or
replay. Explicit settled TIME packets advance cues once, independently of render
polling or a later UI hold. Cues born at a packet boundary do not consume its
preceding elapsed time. There are at most eight combat audio voices and sixteen blood billboards;
impact priority exceeds voice, which exceeds swing. Equal-priority overflow omits
the new cue. Optional playback never participates in physical acknowledgement.

Application settings are Blood On, Flashing Normal, NPC pain voices On and
Player Pain Voices Off. Stock Settings handlers use the normal settings owner,
with application and persistence outcomes reported separately. Off/Reduced affect
active cues independently of audio, camera and gameplay. Reduced player flash is
a bounded steady alternative; optional mod flashing without a validated steady
alternative is suppressed under Reduced/Off. Stock enemy hurt profiles declare
baked-in blood. Blood Off substitutes the ordinary living/attack presentation for
those frames; clean mod hurt profiles can explicitly declare otherwise. Existing
enemy cue/attack priorities remain intact. Required cue failure retains gameplay
and enters scoped content recovery; return-to-menu retirement releases that hold.

## Required COMBAT → NPC → MOVE force

COMBAT retains an intake/component/target request after settlement, separate from
AV. NPC attests that exact request, survival, captured layout/position, explicit
CHAR body weight and selected movement policy. Relocation, retirement, player
target, absent intake and Dp=0 are distinct ineligible outcomes. Invalid positive
weight requirements fail for recovery rather than supplying invented mass.
Lost acknowledgement retries only this obligation, after retained health/ITEM work.

Optional `knockback` on a movement profile explicitly enables the bounded policy;
legacy profiles without it remain unqualified. Shipped profiles declare enabled,
resistance, conversion, minimum/maximum force, travel cap, decay and direction
tolerance. Initial force uses `40*Dp² / ((W+10*Dp)*3.95)`, clamped to
15/3.95..40/3.95, then multiplied by 1−resistance. Remaining force is separate
from the 25/3.95 m/s travel cap. Decay is 80/3.95 force units/s. This retains the
DFU relationship using the already documented one reference unit = one Godot metre
baseline. It is replaceable project tuning, not original-executable validation.
The coefficients are authored `strength_factor:40`, `damage_factor:10` and
`conversion:3.95`; owners do not hide stock coefficients in the formula.

Stock `combination:"stronger"` replaces remaining force/direction only for a
strictly stronger proposal. Equal or weaker proposals neither add nor refresh it.
An explicitly authored `replace` policy can instead replace on every positive
proposal; unsupported additive semantics fail validation. Exact retries retain their admission.
Ground direction is horizontal; squared magnitude <= tolerance² omits the impulse.
Air/aquatic numeric proposals retain 3D direction. New force is not charged the
elapsed interval preceding its acceptance. Subsequent eligible time is integrated
analytically in <=50 ms collision segments; duplicate packets and pause add no
travel or decay. MOVE uses its existing full-capsule route/collision authority,
with retained environmental contact obligations. No actor shoving, wall damage,
teleport or upward ground launch is introduced.

Active force suppresses voluntary movement and new enemy attack admission.
Already-started attacks retain their owner timing unless an independent interruption
applies. The [dry NPC fall extension](NPC_MOVEMENT_CONTRACT.md#forced-displacement-and-landing-2026-12-16)
allows movement beyond support and keeps voluntary ledge avoidance. The separate
landing uses the published `move.air:policy#player` unit conversion, gravity,
speed cap, safe distance, rate and hard threshold and the selected
`move.landing-damage` hook. The stock scale is one metre per reference unit.
After CHAR settlement, optional feedback uses the published landing clips
and spatial combat impact route. A wall alone produces no landing injury.
Swimming and wider environmental qualification remain open. The later
[encounter contract](M2_ENCOUNTER_PERSISTENCE_CONTRACT.md) supersedes the
original unsupported combat restore gate.
