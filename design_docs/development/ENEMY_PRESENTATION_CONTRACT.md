**2026-12-23 · [Dungeon follow-up](evidence/M3-DUNGEON-FOLLOWUP-2026-12-23.md).**
A transforming profile supplies all three single-direction sequences
`transform`, `winged` and `winged-attack`. Use NPC transition progress,
then a looping winged pose or the existing release timing. An optional
`winged-cast` sequence supplies the fourth spell frame. Mobile 29
uses archive 284 records 23, 22, 21 and 20. No animation callback
decides flight, damage or allegiance. Normal states still require eight
explicit directions.

**PH-08 / PH-16, 2026-12-20.** [Additional in-world profiles](evidence/PH-08-16-AMBIENT-ROSTER-2026-12-20.md)
share images by resource identity. Optional profile booleans `spectral`
and `no_shadow` default to false. The former applies DFU's spectral
palette conversion to classic images only. Prepared and live texture
lookups distinguish that conversion. Media substitutions provide their
own pixels. The latter disables sprite shadows independently. Both die
with the profile's content ticket. Player material failure emits one
localized `play.material_ineffective` routine notice per attack.

**Physical archery extension, 2026-12-10:** Optional bow action sequences sample the shared NPC tactical owner wind-up/recovery, using the real Archer/Thief ranged records. They never launch ammunition. Procedural airborne shafts sample current COMBAT flights, and feedback observes attested release/contact cues. See [physical archery](PHYSICAL_ARCHERY_CONTRACT.md).

**IMP-021 Increment 2, 2026-11-30:** The [corpse preparation contract](CORPSE_PREPARATION_CONTRACT.md) adds confirmed-death capture, narrow checked ordinary equipment/custody cleanup, retained recovery and nonblocking remains. Assigned loot is never rerolled. Real QUEST/MAGIC/arrow, unsupported support modes, native multi-owner SAVE and Increment-3 retrieval retain their explicit gates. See the increment execution evidence for actual qualification scope.

# Classic enemy presentation — IMP-020 follow-up

**PH sprite submission, 2026-12-12.** Each display draw reads the actual
view, current MOVE snapshot and live concealment, including hidden actors
and unavailable poses. MAGIC skips effect selection only when that actor's
current records are empty. Stock casting supplies detached
`sprite_timing(scope,actor)` without the first-person hand policy. Custom
providers and subclasses keep their existing `presentation(actor)` contract.
Melee, cast and bow use their own captured timelines in increasing priority.
Hurt and death take precedence, with Blood Off falling back to the selected
living state for blood-bearing hurt art. Omitted death stays hidden until
replacement or the next applicable state. A draw invalidated by a provider
retry or retirement cannot finish submitting the old sequence.

AV compares the binding's current image ID and the native horizontal flip
with the selected frame and sequence. One texture may back different sizes
or pivots. Even one image and sector may require a new flip and reflected
pivot on a state transition. Physical facing, phase, sole and enabled
capsule shape remain live. No retained eligibility, action timeline or new
SAVE state. Binding replacement and retirement drop submitted image state.
See [the measured course](evidence/PH-SPRITE-BILLBOARD-2026-12-12.md).

**Concealment submission follow-up, 2026-12-11:** Each draw still reads current
MAGIC concealment and native color, preserving current RGB and immediate source
changes. Native visibility and color are submitted only when changed. Desired
alpha is compared as a native-precision `Color`, including Chameleon's0.3 value.
No effect cache or new SAVE state is introduced. Optional latest-render color-write
counts reset on each measured render and release on scope retirement. See the
[history, native-node coverage and measurement limits](evidence/PH-PERFORMANCE-HISTORY-2026-12-11.md).

**2026-12-08 cue/death correction:** Stock creatures use optional
`audio.attract:{delay_seconds:[min,max],radius_metres,move_chance:{numerator,denominator}}`
and `attack_chance:{numerator,denominator}`. Attract applies while stationary or
moving, independently of awareness. Stock timing is 3–9 seconds, move/bark 20/80,
with 50% creature attack cues. Thief has silent move/bark and a separate 20% human
combat grunt. This supersedes the unmuted generic human clips described below.
Legacy profiles without the optional fields keep their declared schedule.
Only current timer/attack cursors and isolated cosmetic RNG exist; no SAVE or
gameplay RNG is involved. Confirmed defeat stops this actor's creature sources
and prevents new dead-visual schedulers. See
[source, ownership and focused checks](evidence/PH-ENEMY-AUDIO-DOORS-2026-12-08.md).

**Stair/feedback follow-up, 2026-12-07:** The same optional audio interface now
covers stock rat/orc/skeleton/thief alongside bat. Sensing's
`presentation_target(scope,actor)` exposes only its current registered target
cursor, without copying planning observations or granting attack authority.
Per-instance target/attack cursors/countdown retain the lifetime below. Thief
class clips are deliberately enabled (DFU normally mutes them). Skeleton classic
hurt and record 380/2 fragments are non-blood effects. See
[bounded execution and source choices](evidence/PH-STAIRS-ENEMY-FEEDBACK-2026-12-07.md).

**PH-07/08 P2 bat voice, 2026-12-07:** An optional resolved visual `audio` block
contains `profile`, `move`, `bark`, `attack`, `move_ns`. Clips use existing local
audio clip references (integer or provider/key), with -1 meaning absent; target
aliases are not this interface. DATA validates the complete audio profile/clip
closure. Stock mobile 3 uses 124/125/126, routed through existing local audio and
the Voices preference. AV consumes current sensing target, active attack and
physical movement; it owns only the current target/attack edge and movement-cue
countdown per visual instance. These release with the instance, never enter SAVE
or consume gameplay RNG. Initial synchronization seeds current awareness without
replaying acquisition. Art/audio does not grant movement, attacks or awareness.

**Individual pose follow-up, 2026-12-07:** MOVE additionally publishes detached
`presentation_versions(session, requested_bindings)`: one current generation per
live body, with unavailable/foreign entries marked unreusable. AV refreshes only
changed bodies when the surrounding MOVE/LOC/CORE context still matches. A
context, physical parent-frame or binding change revalidates the entire snapshot;
the existing before/after stamp and callback epoch still fence publication. Versions are removed
with bodies; AV retains only versions for its current snapshot. Construction and
native reconstruction use the same generation boundary, with no native schema
change. Providers lacking this optional capability keep the existing whole-batch
or point-read path. See [resident presentation evidence](evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md).

**Presentation cost follow-up, 2026-12-07:** AV reuses its detached MOVE physical
snapshot between animation/render callbacks only while current MOVE/LOC/CORE
generation stamps and visual bindings match. MOVE changes its generation on
construction/native reconstruction, actual position or yaw changes (including a
blocked turn), clearance changes, death collision retirement and removal. LOC
rechecks content, source availability, scope and activation; CORE must be ready,
safe and idle. Binding scans, remains events, explicit retry and retirement
release the snapshot. Provider/binding changes during a read cannot publish it.
Unstamped providers retain fresh reads. This is internal AV current state, never
SAVE data, an AI observation cache or a timed update policy. Every draw still
resolves the live camera, orientation, COMBAT timeline and cue/animation frame.
See [focused rendering and crowd evidence](evidence/PH-PRESENTATION-COST-2026-12-07.md).

**Frame-cost/turning follow-up, 2026-12-06:** MOVE owns stepped physical yaw;
AV still selects orientation every draw. Existing image/direction keys suppress
unchanged texture/size/pivot/mirror submissions. Current sole poses still update;
hidden debug capsule meshes update when enabled. New bindings initialize all
properties. No animation clock, cue priority, direction mapping or appearance
identity changes. Same-frame native Sprite3D comparisons use the former
unconditional calculations; natural frame timing excludes that fixture overhead.
See [frame diagnosis and facing trace](evidence/PH-RAT-FRAMES-AND-TURNING-2026-12-06.md).

**Rat-kiting performance follow-up, 2026-12-06:** AV reuses the current visual
directory when NPC's `visual_stamp(session)` is unchanged. The stamp contains
only residency/defeat generation, DATA ticket and CORE state/safety/busy fences;
it contains no pose, animation or awareness data. NPC increments it on actual
publication, removal, defeat and native association reconstruction. Corpse-owner
changes, explicit retry and retirement invalidate AV's shortcut. A consumer epoch
also rejects publication when such a callback occurs during the scan. Resource
and tree attachment still recheck binding/generation. Providers without a stamp
retain polling. Every animation/render call reads current MOVE poses and COMBAT
timelines. No native schema, gameplay decision or art mapping changes. See
[measurements and lifecycle checks](evidence/PH-RAT-KITING-2026-12-06.md).

**Full classic visual catalog follow-up, 2026-11-30:** The user authorized
finishing the remaining mappings. The normal DATA catalog now includes 62 classic
appearance selectors, 76 profiles and 3,899 addressable frames across 59 archives.
Existing rat/knight/watch identities and synthetic gameplay archetypes are
preserved. `kind:"appearance"` declares `classic_id`, `label`, male/female profile
IDs and provenance under `enemy-visuals-v1`; normal atomic references and mod/loose
precedence apply. `Data.appearance(definitions,id,gender)` returns a detached narrow
profile selection; unknown selectors fail, unused Horse explicitly omits.
NPC content owners bind selected profiles through their existing `visual` field.
This does not infer canonical stats or enable future special attack/form routes.
See [catalog delivery, source trace and direct gallery](evidence/ENEMY-VISUAL-CATALOG-2026-11-30.md)
and `content/npc/classic_visual_inventory.json` for exact mappings, corrections,
source sequences and remaining route-selection obligations.

**IMP-019 Increment 4 accessibility extension, 2026-11-30:** Stock profiles declare
`hurt_blood:true`. Blood Off substitutes the ordinary living/attack pose for those
baked-in-blood hurt frames, including an active cue. Clean authored profiles can
declare false. Cue/attack priorities and the sole existing renderer are preserved;
see the [first-person/feedback contract](FIRST_PERSON_FEEDBACK_CONTRACT.md).

**IMP-019 Increment 3:** Increment 3 binds actual scoped COMBAT hurt/CHAR terminal outcomes with controlled:false. Cosmetic failure cannot replay gameplay; classic death omission remains no corpse. See the [physical settlement contract](PHYSICAL_SETTLEMENT_CONTRACT.md).

This adds the bounded mobile sprite path to accepted IMP-020. It does not accept
IMP-024, deliver first-person weapons (IMP-019 Increment 4), or supply damage,
corpses, loot, MAGIC, native SAVE, full entry or M2. Gameplay authority remains
with the existing owners and accepted contracts.

## Composition and read-only interfaces

The stock `session_shell` composes `av/enemy_visuals.gd` beside MOVE actor
placement. NPC's indexed `visual_actor(session,actor)` projects only current
identity, visual binding, content ticket and layout ticket. Legacy archetypes-v1
without `visual`, and explicit `visual:"none"`, intentionally omit presentation;
they do not depend on a shipped fallback profile. Explicit missing profile refs
fail DATA publication. Physical admission never depends on image availability.

AV activates only available NPC actors. MOVE `sensory_pose` supplies current
physical centre, facing and current capsule height; the visual sole is centre
minus half that height. Historical placement receipts are not current poses.
COMBAT `presentation` projects only active flag, attack ID, phase, captured
wind-up/recovery, elapsed nanoseconds, marker and cancellation. No histories,
provider callbacks, random draws or settlement requests enter these projections.

After TIME, sensing, COMBAT/player COMBAT and NPC movement settle normally, the
shell offers that same current packet to AV. AV rejects held/unsettled/repeated
packets, advances idle/move/cue phase only by eligible nanoseconds, and samples
actual displacement to distinguish idle from movement. Attack poses read COMBAT
elapsed time directly, including after skipped rendering. No wall-time catch-up
or animation callback can admit, restart, cancel, retime or damage an actor.

Rendering re-evaluates camera-relative direction from the actual physical facing.
There are eight 45-degree sectors: front 0, actor-left 2, rear 4, actor-right 6.
Half-sector ties choose the next positive sector; values within one millionth
of a sector of an exact half-sector snap to that boundary to absorb float32
axis conversion error. Camera vertical offset does not choose direction. Loop
phase is normalized against the front sequence duration and retained across
direction changes, safely resampling unequal sequence counts. Idle/move changes
start their declared loop; attacks use their own captured timeline.

Each actor has independent phase, cue and Sprite3D nodes. DATA image results and
AV textures share by content ticket and exact classic address or media export;
duplicate image definitions may have different size/pivot while sharing pixels.
AV realizes each selected profile completely before showing it. It does not
copy the complete definition graph per frame. Session retirement frees nodes,
profiles and textures; actor/layout retirement removes only current instances.
Classic source bytes belong to DATA's application cache, cleared on source
activation/disposal, with a 64-archive technical intake limit.

Resource realization is synchronous in v1. Activation rechecks session/actor,
content/layout binding and visual generation after realization and again after
engine tree attachment, before publishing the instance. Future async
providers must preserve these checks. Late scoped cue tokens reject after actor,
layout or session retirement; retirement itself never means death.

## Definitions, replacements and recovery

`av.enemy-visuals:catalog`, schema `enemy-visuals-v1`, is a DATA adapter registered
through the ordinary startup provider boundary. Supported operations are add,
whole-resource replace and record-field patch. Nested state/source objects are
replaced as complete fields, following existing patch conventions. Package order,
captured loose precedence, definition/field provenance, atomic publication and
run-long locking are the normal DATA/MOD mechanisms.

| Kind | Supported fields beyond schema/kind/provenance |
| --- | --- |
| image | `source`, positive metre `world_size:[x,y]`, normalized `pivot:[x,y]` |
| profile | positive `scale`, `sampling:nearest/linear`, `states`, `death:omit/cue` |

Sources are checked classic `{kind:"classic",archive,record,frame}` addresses or
exact `{kind:"media",provider,key}` image exports through `media_replacements`.
Exports use its existing checked PNG codec and captured package/loose resources.
New archive references use the locked classic source, never arbitrary paths.
Source bytes remain external and read-only. Image size is independent of raster
resolution: higher-resolution exports retain their explicit metre size/pivot.

Profiles require idle, move, attack and hurt, and death only when `death:"cue"`.
Each state has exactly eight directions, each with an explicit ordered `images`
array, boolean `mirror`, and `strike` index. Idle/move/hurt/death declare positive
`fps`; nonattack strike is zero. Attack has **no fps field**: its strike index is
positive and within the sequence. Wind-up distributes all prestrike entries over
captured wind-up; the marker selects the strike entry; recovery distributes the
remaining entries over captured recovery. Repeated image IDs intentionally hold
a pose longer within a phase. Changing sequence/strike cannot move the marker.
The final recovery entry remains selected until the owner ends the attack.

Validation rejects unknown forms/fields, wrong kinds, missing image/profile/export
references, missing directions, invalid strike indices, empty/oversized sequences
and nonfinite arithmetic. Size is 0.001–64 m per axis, profile scale 0.01–16,
pivots 0–1, loop/cue fps 0.1–120, sequences 1–256 frames, archives 0–999,
records 0–4095 and frames 0–255. These are supported technical domains, not
performance budgets or full-population readiness claims. Required actual classic
record/frame decoding is checked when preparing the actor's complete profile.

Missing or malformed selected art produces attributable AV recovery, showing no
substitute capsule/species/placeholder as success. The actor, stats and collision
remain admitted. During play, AV identifies the affected actor in diagnostics.
A [timed HUD notice](evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md)
points to **Retry enemy presentation** in Pause. The failure alone grants no
simulation hold. Installed content changes require configuration repair and
restart. No optional image
fallback exists. Deliberate legacy omission and explicit death omission are the
only baseline omissions. Extra spell, ranged and transformation
states require their respective qualified bindings above. Animated 3D
models, procedural shaders and executable sprite providers remain unsupported.

Sprites use upright camera billboards, unlit palette color, alpha scissor at 0.5,
world depth and Classic nearest sampling. Each frame's normalized pivot is placed
at the live sole; horizontal pivot mirrors with the image. Art contributes no
CollisionObject3D, target, obstruction, hit volume or actor identity. The explicit
debug capsule overlay is a transparent mesh derived from the actual MOVE shape.
It adds no collider. Shared scenery batching/Enhanced presets remain IMP-024.

## Hurt/death cue seam and missing providers

Composition binds one cue provider with an explicit controlled flag. Packets have
exact `{token,id,state,provenance}` fields; token includes session, actor, content,
layout and visual generation. Only hurt/death are supported. Duplicate IDs are
idempotent, wrong providers/stale tokens reject, and the bounded 256-ID per-instance
retention fails explicitly at capacity. Cosmetic Hurt never stuns or cancels an
attack. A declared death sequence holds its last pose; baseline `death:"omit"`
hides art only. Neither creates a corpse, item or kill outcome.

IMP-019 Increments 1/2 are accepted; ordered damage/death remains later work at
this assignment's source identity. Therefore the course's cue provider and hit
acknowledgements are explicitly controlled. No CHAR damage/death subscription is
fabricated. Future actual owner integration must cite committed facts through
this scoped seam and retain CHAR/COMBAT ownership.

## Classic source mapping and provenance

Read-only evidence: pinned DFU `Assets/Scripts/Internal/DaggerfallMobileUnit.cs`
(`UpdateOrientation`, `GetStateAnims`, `CacheRecordSizesAndFrames`, foot alignment),
`Internal/Base/MobileUnit.cs`, `Internal/DaggerfallEnemy.cs`,
`Utility/EnemyBasics.cs`, `API/BlocksFile.cs` and `MeshReader.cs`.
DFU is MIT-licensed under the repository's existing attribution; new runtime code
is project-authored. Classic imagery remains Bethesda game content supplied by
the user's installation; no classic pixels/corpus are bundled into source.

| Representative art | Archive | Decoded records / frames | Explicit stock archetypes |
| --- | --- | --- | --- |
| Rat | TEXTURE.255 | 20 / 80 | course-monster |
| Male knight | TEXTURE.488 | 20 / 60 | course-class, course-custom |
| City watch | TEXTURE.399 | 20 / 55 | course-watch |

These are representative **appearance choices** for synthetic course stats, not
canonical creature stat definitions. No label, order, policy or capsule chooses
a species. `content/npc/visuals.json` records each frame identity, source SHA-256,
mapping provenance, size and pivot. The authoring helper reads headers only;
runtime interpretation uses the existing checked classic decoder.

Move records are 0–4, attack 5–9, hurt 10–14, idle 15–19. The eight orientation
offsets are `0,1,2,3,4,3,2,1`, mirroring directions 5–7. Rat idle instead mirrors
1–3, matching DFU's special table. Attack uses DFU's first declared sequence,
removing nonimage `-1` damage markers: rat `0,1,2 | 3,4,5`, knight
`0,0,1 | 2,2,1,0`, watch `0,1 | 2,3,4`; `|` is the declared visible strike.
Alternate random/multistrike callbacks are intentionally not imported. Existing
COMBAT admits and settles its single operation on its own captured marker.

Native record extent is `(pixels + trunc(pixels*scale/256))*0.025` metres per
axis, matching DFU's BlocksFile scale divisor and MeshReader global scale and
the project's existing metre frame. Native record frames share their canvas;
per-image pivots support authored replacements. ART_PAL.COL supplies RGB-u8,
palette index 0 is transparent, top-left pixel order is retained. Loop baseline
move is 6 fps, idle/hurt 4 fps. Scenery animal/light 5/12 defaults do not apply.
Classic mobile has no death animation in this traced path: DFU's separate corpse
replacement is outside scope, hence explicit baseline death omission.

PROJECT-DATA-D01 authorizes this replaceable DFU-informed baseline. No original
executable comparison or exact-vanilla animation/timing parity is claimed.
## Focused playtest follow-up, 2026-12-06

AV consumes NPC's detached `visual_roster` and MOVE's invocation-local
`sensory_poses` batch when available, with original point-query fallbacks for
controlled/custom providers. Equal layout tickets share one LOC space resolution
inside that call; each body still validates its own scope, ticket and world.
At that delivery there was no cross-frame pose cache. The current qualified
physical snapshot reuse is defined in the 2026-12-07 presentation-cost extension
above; animation cadence, art and quality remain unchanged.
Opt-in diagnostic timers retain only the latest callback's synchronize/render
CPU durations; they are not gameplay/native state. See
[playtest evidence](evidence/PH-PLAYTEST-FEEDBACK-2026-12-06.md).
