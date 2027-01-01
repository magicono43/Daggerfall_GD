**Creature audio preparation, 2026-12-12.** AV derives squared radius and
eligible attack and legacy bark edges from each validated visual audio binding.
Settled eligible packets advance the current timer even outside the radius or
with Voices Off. Expired distant attract remains due. Silent attract choices
still consume the same cosmetic draws. New attacks use the current COMBAT ID,
with custom presentation dispatch preserved. Local audio owns gain, source
expiry, budget and playback. Defeat immediately releases the living scheduler
and stops that actor's sources independently of corpse readiness. Replacement
or retirement releases the binding. Restore seeds cursors silently and creates
a fresh countdown. No AV history or SAVE data is added. See the
[focused evidence](evidence/PH-STATIC-TRAITS-AUDIO-2026-12-12.md).

# M2 P5 — local sound and matching world previews

**Spell presentation extension, 2026-12-09:** Real spell release/contact now
reuses this local-audio owner for listener-relative player casts and positional
NPC casts/impacts. Its transient sprite layer follows the same preview exclusion
and finite scope rules. See the [bounded contract](MAGIC_SPELL_PRESENTATION_CONTRACT.md);
this does not close full soundscape or hardware listening acceptance.

**PH-15 C1 extension, 2026-12-04:** The real Explore PH player can use a validated
pre-M3 melee kit through ordinary ITEM inventory. Actual committed static contact
now reaches combat feedback/local audio at its contact position. Air swings retain
their separate swing cue, actor results retain settled injury/miss treatment and
LOC retains door bash audio without a second generic impact. Existing mix,
falloff, pause, priority, optional-resource omission and finite retirement apply.
See [C1 evidence](evidence/PH-15-C1-2026-12-04.md); this does not complete the PH
soundscape, population, parent M2 gates or human speaker/headphone review.

Implementation follows the [issued P5 assignment](handoffs/M2-PLAYABLE-INTEGRATION-5-PROMPT.md).
The [execution ledger](evidence/M2-PLAYABLE-P5-2026-12-03.md) distinguishes passing
focused evidence, controlled inputs, human review and deferred gates.
The [December 22 decision](evidence/M2-ACCEPTANCE-2026-12-22.md) closes IMP-024
and the M2 audio and settled preview requirements. Later providers and
export qualification retain their own scope.

## Audio ownership and routing

`AV.local_audio` binds the actual resolved-look camera, including its reparenting
into the world SubViewport. Only that viewport listens in 3D; the sky/color/UI
targets do not supply competing listeners. The shared World3D and actual MOVE
and NPC geometry remain the same. Positional AudioStreamPlayer3Ds use the active
view for localization; AV supplies explicit validated distance gain. Listener and
interface profiles use ordinary non-spatial players.

DATA `av.local-audio:profiles` / `local-audio-v1` joins ordinary shipped → MOD →
captured loose publication. Movement and combat definitions select stable audio
profiles, with reference checks before publication. Movement accepts existing
classic physical ordinals or exact provider/key audio exports, as combat already
does. AV consumes `providers.media.export_resource(...,"audio")` for replacements
and the existing typed classic decoder. Existing inventory equip alerts now use
the same interface playback/mix/session lifetime through their already-registered
logical DATA targets; standalone art inspections keep their original host-owned
path. Native equipment commitment and its scoped revision cursor are unchanged. Classic PCM conversion uses its actual
rate/channel/frame metadata. Invalid selected exports still fail normal DATA
configuration; optional playback failure is classified omission, never a hidden
replacement with another clip. No classic bytes or new native library are added.

Stock player steps, landings and free swings are listener-relative. A reached
enemy gets its own positional component cue, including a non-parry miss.
See [settled cues](FIRST_PERSON_FEEDBACK_CONTRACT.md#settled-cues-randomness-and-preferences).
Unclassified actual
supported travel has an explicit stone-style cosmetic fallback in the movement
definition, without claiming a floor material, traction or noise change. Hard
landings/splashes use a higher-priority player-local profile. Settled physical
impacts retain the actual contact point even when initiated by the player.
Creature voices use world routing; optional player pain voices preserve their
non-spatial alert profile. Modded world routing for a player swing or death cue
uses its actual player/view anchor, never a fabricated world origin. Player death remains owned by the existing
death sequence and its independent presentation clock; its explicit alert route
does not alter death-video/menu policy. Ongoing sources require a current owner
projection with exact session/source and finite position; a retired projection
ends that playback. There is no new ambient/weather/door gameplay owner.

The shipped creature-voice profile follows DFU's linear 1–16 m falloff
with gain 0.7 and optional obstruction gain 0.25. The general world-impact
profile, footsteps and doors keep gain 0.8, full gain through
1 metre, zero at 24 metres, quadratic interpolation between them, optional
obstruction gain 0.35, a per-source 24 dB low-pass cutoff of 1800 Hz and
exponential response time 0.15 seconds. Each active world source owns its filter
bus/effect, sent to Master and removed with the source. Off bypasses the effect
entirely. The engine distance filter is disabled: [Godot 4.7.2 source](https://github.com/godotengine/godot/blob/4.7.2-stable/scene/3d/audio_stream_player_3d.cpp#L439)
couples that filter to source gain, which would make opt-in filtering depend on
volume. This implementation keeps obstruction/filtering independent of the
validated mix. The spatial player permits the complete validated gain range up
to cue 2 × source 2 rather than silently applying its default maximum.
Profiles validate finite distance, gain and filter parameters, priority and
a one-shot lifetime limit from 0.1 to 120 eligible seconds. The dungeon
ambience profile allows 60 seconds. Mods can replace these values and routing
subject to each consumer's constraints. Background audio needs a spare slot
in the 16-source AV budget. Foreground audio reclaims the lowest priority
background slot first, oldest on a tie. If all slots are foreground, higher
priority can displace the oldest lower-priority source. Otherwise the new
request is omitted.
A simulation-gated one-shot is omitted at delivery; it is never queued for
resume. An ongoing source admitted while gated stays unstarted until eligible.
Under CORE-016-D07 (2026-12-15 and 2026-12-19), an ordinary pausing window uses
[`SessionGates.acquire_menu_pause`](../../main_project/scripts/session/session_gates.gd).
An owner that also pauses simulation while waiting for a menu response
uses the same method, including spell choices, level allocation and the
mod preferences and translation editors. Each requester keeps its own
token, additional restrictions and release point. Input-only windows
and independent technical holds use their own channels.
Music keeps its independent clock. Only while all
simulation holds are ordinary menus and the session remains eligible do
already-started fixture loops, dungeon ambience, enemy clips and
[spell cast and impact sounds](MAGIC_SPELL_PRESENTATION_CONTRACT.md#timing-preferences-and-lifetime) continue.
Other simulation voices freeze. New world one-shots remain omitted. Focus,
recovery, transitions and explicit music holds retain their own gates.
The [Rest menu](REST_ACTIVITY_CONTRACT.md#gates-clock-and-ordering) uses
TIME's pause token. During active sleep or loiter, its separate settlement
token suspends this playback exception.
Natural finish retires the voice on the next update even across a hold.
Presentation-clock alerts remain eligible during their existing death/UI phase.

World Sound Muffling defaults Off, with no obstruction queries. Opt-in static
obstruction uses a separate read-only LOC `audio_path` projection, excluding real
actor bodies and shortening the endpoint by up to 3 cm to avoid self-contact.
Imported static geometry is attributable; door/action candidates without their
actual state provider and foreign/unsupported geometry use distance-only recovery.
This does not reuse NPC acoustic door transparency or infer an operating door
from collision. At most ten optional rays per active world source per second
are sampled. Supported transitions ease; Off or unsupported input restores neutral
obstruction immediately. Controlled wall/closed-door projections qualify the
optional interface separately from actual room geometry.

Existing application settings own local effects gain/mute and muffling, including
stock equipment alerts in the ordinary encounter. Their stock
controls apply validated live preferences; persistence failure leaves accepted
playback choices effective and uses existing Retry Save. Existing movement volume
and voice/accessibility choices remain independent. No sound history enters SAVE.
NPC noise/hearing, combat, activity and gameplay RNG never consult audible gain,
omission or obstruction. Presentation cue selection retains its own RNG.

### Intermittent dungeon sounds

The [dungeon program](../../main_project/scripts/av/DUNGEON_AMBIENCE.md)
schedules a single independent spatial one-shot at a time. The listener
sets the initial anchor. The sound stays in place if the listener moves.
The optional `inverse` rolloff uses the ratio of near distance to distance
clamped between near and far, raised to the profile exponent. Existing
profiles default to `power`, which reaches silence at the far limit.
The countdown freezes on pause. Sounds started before a menu can finish.
Gameplay hearing, encounters, time advancement and SAVE ignore these cues.
See the [Privateer's Hold results](evidence/PH-DUNGEON-AMBIENCE-2026-12-15.md).

### Fixed dungeon scenery loops

An optional `loop_repair` selects the exact decoded 16-bit mono PCM by
`pcm_sha256`. On first use of a background loop, AV linearly interpolates
inclusive transient frame pairs in `spans` between their intact neighbours
and tapers `seam_frames` per edge on a private copy. AV caches the result
per locked profile and clip until scope retirement. Different PCM, other
formats and one-shots retain the original PCM. On the playback duplicate,
the forward WAV loop ends at the last valid frame index because Godot
4.7.2 can decode that endpoint. See [audio measurements](evidence/PH-HUMAN-ATTACKS-AND-AUDIO-2026-12-15.md).

The PH-19 fire contribution consumes LOC's detached flat selectors and world
anchors from the current committed RDB activation. LOC supplies the effective
placed geometry after classic or authored resolution. DATA
`av.local-audio:dungeon-scenery` binds selectors such as `flat-210-1` to optional
loop media and a world profile in `av.local-audio:profiles`. Each selector can
be added, patched or replaced, with `sound: null` selecting silence. A live
binding accepts a classic ordinal, a numeric `classic_id` or an exact
`provider`/`key` audio export. Selected exports must validate at publication.

AV indexes the matching static anchors once per activation and samples nearby
cells at 100 ms intervals through the actual resolved camera. At most four
fixture loops share the existing 16-source budget. Priority, distance-adjusted
cue gain and stable placement identity order eligible fixtures. Foreground
cues can reclaim a background slot. Range exit releases the voice and its
filter bus. An ordinary menu keeps existing loops playing and suppresses new
admissions. No missed fixture or enemy calls accumulate during the hold.
While CORE withholds layout access, AV suspends sampling. Cancellation
resumes the same activation and loop. CORE retirement and LOC geometry
commit still release replaced state during a hold.
Missing optional clips yield scoped silence with diagnostics shared by the
failed clip for the activation. Geometry replacement or retirement releases
the index, voices and failures. A native load derives new voices from the
restored geometry and listener position. SAVE carries no scenery audio fields
or cursors. See the [PH-19 source trace and evidence](evidence/PH-19-SCENERY-AUDIO-2026-12-13.md).

DATA attributes a missing profile, missing export or incompatible selection
to the selector's corresponding field. If a shipped binding now points at
a non-world profile, the target routing field identifies the contribution
that broke it. See the [recovery checks](evidence/PH-19-WORKFLOW-FOLLOWUP-2026-12-13.md).

## Settled view/capture agreement

`capture(request)` remains synchronous and owner-only, returning placeholder.
Ordinary `publish` awaits `capture_with_preview(request)`. Both use the same
admission, optional delivery of already-performed work, CORE capture hold, owner
capture/validation and detached snapshot. Only the latter extends its own hold
through main-thread render/readback. Preparation also synchronizes already-ready
remains presentation before the owner snapshot, delivering its retained
finalized-text observation. That observation defers while capture is held;
otherwise its no-replay flag could change during the optional render wait and
correctly invalidate required owner coherence. No simulated interval, physics step, AI,
damage, loot or RNG work is requested to obtain an image.

The actual camera renders the shared world into `world`. Normal `processed`
display applies the world color shader directly and adds first-person art. For
the held preview wait, AV enables `world_only` to render that same shader without
first-person art, then disables it after the attempt. Overlapping attempts share
the original camera mask; only the latest attempt restores it, while disposal
invalidates the group and releases the mask. HUD, flash, menus and recovery overlays
remain later passes. World-space transient blood uses a reserved visual layer;
capture temporarily excludes it from the actual camera and restores the mask.
Thus preview reads the processed world before first-person/HUD/menu overlays,
preserving the approved world effects without a second aiming camera or geometry.

SAVE retains the exact origin/provider/root/target/content, owner revisions,
ITEM revision and TIME capture while its token is held. AV binds stable generation
identity and detached-snapshot SHA-256 to view revision, actual camera transform
and projection, target/raster identity and a newly observed pre/post-draw pair.
Every render-boundary check revalidates those revisions and identities; it does
not repeatedly capture/validate the catalog. A changed view/resize/unavailable
renderer/readback/PNG yields placeholder. Changed required owner/session context
remains a required save failure. A prior framebuffer is never stamped as current.

The optional wait is bounded by 16 process frames and 1500 ms checked between
frames. Main-thread rendering/driver stalls cannot be preempted by GDScript.
Readback is bounded by the already-qualified view raster (at most 3840×2160),
then nearest-neighbor reduced preserving aspect to at most 320×200 RGB8 PNG and
the existing 256 KiB bound. Evidence records actual wait/raster/frame/camera and
PNG identity. Required owner failures and publication failures retain existing
recovery and committed-slot preservation semantics.

The worker receives only isolated snapshot data and exact `{identity,
world_only,png}` verified bytes. No render object, owner or guard Callable crosses
that boundary. Existing bundle identity/hash/PNG validation and atomic generation
publication remain authoritative. A missing new preview cannot inherit an old one.

## Record purpose and release

| Owner / current record | Purpose and consumer | Release condition |
| --- | --- | --- |
| AV decoded clip/profile caches | Reusable immutable source/policy for current session playback | Session retirement |
| AV active source | Independent player/cursor/gain/position/filter bus/pause and optional owner anchor | Natural finish, bounded one-shot expiry, preemption, explicit stop, anchor or session retirement |
| AV source diagnostic | Explain current optional obstruction fallback | Input becomes supported/Off, source completion or retirement |
| MOVE feedback cursor / AV movement cursor | Reject duplicate/obsolete producer delivery | Placement reset or session retirement; no per-step set |
| COMBAT cue sequence / AV high-water cursor | Reject old physical deliveries after temporary records are released | Actual producer/session lifetime; one scalar, not an outcome history |
| AV combat decisions and operation index | Select once while actual delivery is outstanding | COMBAT operation release, including ineffective-material explanation keys |
| SAVE held capture / AV draw stamp | Prove one snapshot/view/readback agreement and release only its CORE token | Success, unavailable/stale/timeout, required failure or retirement |
| AV original preview camera mask | Restore the camera after one overlapping capture group; consumed only by its latest attempt | Latest completion or view disposal; no SAVE field |
| SAVE publication job | Encode/stage isolated owner and optional preview bytes | Existing publication terminal/recovery boundary |
| Picker selected preview / one reader | Display one selected exact generation without gameplay reconstruction | Selection/group/layer/root change; stale results discarded; application disposal joins the outstanding bounded worker |

No completed audio actions, SAVE capture dedup set, or cumulative receipt budget is
retained. A published target's existing catalog revision/generation checks reject
stale publication; candidate-only capture has no gameplay effects to deduplicate.
Current P4 CHAR/ITEM/NPC/corpse/movement/rules schemas and supported living,
untouched/partial/empty custody boundaries remain unchanged. Loading reconstructs
current owners; completed footsteps/impacts/deaths are absent and never replayed.
