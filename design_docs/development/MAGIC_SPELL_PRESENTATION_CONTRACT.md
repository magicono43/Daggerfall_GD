# Spell projectile and impact presentation

**2026-12-28 · Local delivery.** A visible missile follows the current
MAGIC position and remaining eligible time, including steering. A piercing
contact emits one impact cue after commit. Fields and settled contacts
are never visible as stalled missiles. A nonempty field event uses the
spell's ordinary impact profile once at the field center. An empty sample
or native reconstruction emits nothing. Preserve the existing renderer
budget independently of gameplay recipient count. See the
[focused book and impact review](evidence/IMP-033-DELIVERY-2026-12-28.md).

**2026-12-18.** The existing private 32×32 projectile setup draw also submits
the stock flight/impact billboard material using one generated white pixel.
The separate world retires after that draw. Headless skips it. No gameplay
cue, content selection, sound or SAVE record is created. Actual spells retain
their selected texture, geometry and timing. See the [first-impact comparison](evidence/PH-SHAMAN-PERFORMANCE-2026-12-18.md).

**2026-12-17.** The [PH spell feedback follow-up](evidence/PH-SPELL-EFFECTS-DFU-FOLLOWUP-2026-12-17.md)
uses the existing HUD routes. A fresh manual Ready requests 0.4 seconds of
hold before scrolling. Obsolete aim work ends on cancellation, replacement,
release or retirement. Automatic selection and native restore start no prompt.
Ordinary HUD rows merge only with equal key, context and rendered text inside
the configured interval. Independent paid results share the bounded queue.
The HUD owns presentation time, including scaling by the configured routine
duration. No text or notice is a SAVE fact.

**2026-12-17 PH extension.** Seven effect descriptions resolve through the spellbook
text collection. New self-source profiles can set `spell_icon` to true to use the
resolved spell definition's icon in the existing compact HUD. Unknown sources keep
the generic marker. Shade feedback follows accepted application. Pacification
feedback follows delivered practice and respects the current sensing policy and
sight disclosure. See the [seven-effect evidence](evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).

**2026-12-17.** Before fresh or restored reveal, use resident spell IDs
and the current ready selection to resolve the same exact or elemental
profiles as live cues. On player selection, prepare missing eligible
sequences and clips. Keep only complete ordered sequences, up to 1,048,576
speculative pixels per scope. Normal delivery handles misses, diagnostics
and optional omissions. Preparing textures never advances a flight, plays
a cue or adds SAVE state. See [combat media](evidence/PH-COMBAT-MEDIA-2026-12-17.md).

**2026-12-16 amendment.** Direct ranged door spells follow the selected Magic flight, hand, sound and impact profiles. Readiness, contact and expiry use separate localized feedback. A later readiness prompt takes precedence over a late result. Restoring a flight reconstructs its remaining travel without replaying launch. See the [PH magic follow-up](evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md).

User-authorized extension, 2026-12-09: connect projectile/impact visuals and sounds
to the delivered casting and immediate-health owners. This is a bounded sprite
and audio slice of AV-008/009, not acceptance of IMP-024/033 or M3. See the
[execution ledger](evidence/MAGIC-SPELL-PRESENTATION-2026-12-09.md).

**Mod review/repairs, 2026-12-09:** Owner-declared audio targets and aliases now
validate without requiring an authored replacement record. Selected DATA target
records retain precedence and type checking. An unavailable optional impact is
diagnosed before budget eviction, preserving valid active feedback. See the
[focused review](evidence/SPELL-PRESENTATION-MOD-SUPPORT-2026-12-09.md).

## Authority and source

MAGIC owns release, trajectory, contact, payment and delivery. CHAR and the health
receiver own actual healing/damage. AV observes synchronous, exact-current scoped
notifications and a narrow detached projection of current flights. It creates no
colliders, effect requests, vital edits or gameplay RNG draws. Missing optional
media can omit a cue with a profile diagnostic; it cannot block or repeat effects.

Pinned DFU 1.1.1 `Assets/Scripts/Game/DaggerfallMissile.cs` supplies elemental
archives Fire 375, Cold 376, Poison 377, Shock 378, Magic 379, record 0 flight at 5 fps and
record 1 impact at 15 fps. `EntityEffectManager.GetCastSoundID` returns **container
IDs** 349–353 (magic/poison/shock/fire/cold). Its uint playback overload resolves
through `SoundReader.GetSoundIndex`; these are physical ordinals 81–85, not 349–353.
Elemental `Assets/Prefabs/Missiles/*Missile.prefab` impact clips use physical
ordinals 86–90 in the same element order. The focused source probe decodes every
selected frame and all ten actual PCM records. Classic pixels/audio remain in
external read-only ARENA2; palette is ART_PAL.COL with transparent index 0. Derived
metadata uses the existing [DFU MIT notice](../../main_project/content/magic/DFU_LICENSE.txt).

Native sprite heights 0.7 m flight / 1.6 m impact are explicit replaceable choices,
not original-executable size parity. A camera-facing, nearest-filtered unshaded
sprite retains depth testing and follows the exact authoritative point. Its
transient layer 19 is excluded from native preview capture like settled blood.
Stock adds no dynamic light, trail or flight-loop sound. Meshes, particles,
lights, trails and arbitrary executable VFX providers remain future qualification.

## DATA and customization

`av.spells:profiles`, schema `spell-presentation-v1`, capability
`data.spell-presentation-v1`, uses normal shipped → package → captured loose
precedence. Add/replace/top-level patch follows existing DATA ownership and menu
locking. `content/magic/presentation.json` is the complete shape example.

- Required `default` policy maps all five elements and optional exact native or
  classic spell IDs to profiles. A spell mapping wins over its element mapping;
  it is cosmetic and never grants a usable spell. Budgets 1–256 independently cap
  visible flights, active impact sprites and pending audio; `queue_ms` 50–5000
  bounds genuinely unpresented audio in eligible simulation time.
- Profiles declare optional `flight`/`impact` (null permits omission), impact
  target modes, cast/impact audio and provenance. Stock self mode has a cast sound
  and existing HUD hands, without a ranged explosion. Touch/area/contact gets one
  contact cue, not one explosion per affected recipient. Resistance/zero damage
  still permits a contact cue; it does not imply physical injury or blood.
- Visuals use a classic archive/record or 1–128 normal image-export references
  `{provider,key}`, including captured `@loose`. Heights are metres, fps is 0.1–120,
  `steady_frame` is a validated frame index (classic 0), and impact `max_ms` 1–10000
  bounds its one-shot sequence. All frames preserve image aspect ratio.
- Audio clips are null, physical classic ordinals, ordinary `{provider,key}`
  audio exports or `{target}` references. Routes are validated existing
  `av.local-audio` profile IDs; priorities 0–8 use the shared voice budget. Stock
  player casts select listener-relative `player-swing`, NPC casts `creature-voice`,
  and actual impacts `world-impact`. These names select routing/mix parameters;
  they do not change the cue's spell identity or mechanics.

Logical audio targets may refer to an immutable AV owner declaration, its alias,
or a normal authored media target. MEDIA exposes only canonical identity/type for
pre-menu reference validation; it does not decode a baseline or expose callables.
Selected target replacements win over owner baselines. Unsupported target types
and absent identities reject rather than silently selecting a stock clip.
Captured loose payload files belong under `Overrides/media/`; declarations live
elsewhere in `Overrides/` and exports reference `media/<file>`. Both bytes and
declarations are captured on initial intake; editing them requires restart.

Malformed schema, missing selected profiles/media exports/audio routes and absent
mapped spell identities reject the candidate atomically before menu publication.
Classic decode failures remain classified optional runtime faults. No JSON script
paths or unvalidated render resources are loaded. Source sequences/profile queries
are cached per session; every-frame point queries copy only current small flight
projections, not the spell catalog or captured effect trees.

## Timing, preferences and lifetime

Release cues follow successful release cleanup. Immediate contact cues follow
that release. Ranged impacts follow successful actual delivery commit, before
required receiver cleanup; the existing in-flight committed flag prevents an
acknowledgement retry from presenting again. Failed commits emit nothing until
the same unfinished delivery succeeds. A scoped scalar cursor plus synchronous
owner proof rejects duplicate/stale callbacks without completed-cast receipt sets.

Flight sprites exist only while their current owner flight is visible. Position
and phase advance from current position/remaining lifetime. Impact age consumes
settled eligible CORE intervals after its birth interval, ending at the smaller
of full sequence duration and max_ms. Pending audio ends on submission, eligible
expiry, cosmetic budget eviction or scope retirement. Only active voice IDs are
kept until shared playback ends. Impact/audio budget pressure never culls gameplay
flights, effects or RNG. Equal-priority pending audio evicts oldest; distinct stock
impacts have higher priority than cast cues. Impact sprite pressure evicts oldest.
Only a successfully prepared replacement consumes an impact slot; an unavailable
optional sprite does not evict an existing valid sprite. Its independently valid
audio can still play for that actual contact.

Blood Off hides tagged stock/mod sprites live. Flashing Reduced/Off selects the
declared steady frame, retaining projectile identity. These sprites add no screen
flash/light. Audio follows existing live mute/effects gain, spatial falloff,
muffling, pause and scope retirement. Owner simulation holds stop new audio
submission and eligible animation age; current visual identification remains.

Under CORE-016-D07 (2026-12-19), a player or NPC cast or impact sound that
has started can finish during an ordinary menu pause. This follows the cue
across stock and replacement clips and listener or spatial routes. The
[local audio service](M2_LOCAL_PRESENTATION_CONTRACT.md) keeps the same
voice and cursor. An overlapping focus or technical hold still pauses it.
Closing a window never resubmits a completed sound.

No AV processing records enter SAVE. Current casting-native-v2 flights and
magic-knowledge-native-v3 remain authoritative. Load silently reconstructs sprites
at current restored points/lifetimes; animation phase may restart cosmetically.
Completed cast/impact sounds and sprites never replay. A resumed flight can later
produce one new genuine contact cue. Session retirement releases nodes, queued
cues, active sounds, resource caches and scoped diagnostics. This adds no save
migration or autonomous NPC selection/cadence.
