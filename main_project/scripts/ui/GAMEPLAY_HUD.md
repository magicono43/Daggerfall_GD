# Gameplay HUD — PH-22 H1

## Reserve and notice refresh, 2026-12-21

The [paired PH-22 measurements](../../../design_docs/development/evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md#follow-up-on-the-suspected-regression)
cover the ordinary HUD with steady reserves, new deliveries and a held stack.
Keep fresh owner reads, aim and heading, interpolation and hidden expiry on
their existing schedules. The reserve animator publishes a read-only layer
snapshot on demand. It replaces that snapshot when a pool or maximum changes,
a trail moves or disabling animation snaps it to the target. The preceding
canvas packet stays intact. A replacement view still gets its own writable
deep copy. Retirement drops both the model and the derived layers.

Waiting entries expire in place even when a policy update gives a later
entry a shorter lifetime. Both the legacy top line and the stack use the
same formatted first row. The first named language result or visible skill
batch reads the published career policy. Keep only the 35 skill labels for
that registry, content ticket and session. A source or ticket change drops
them before the next use. Missing or failed reads remain retryable. Session
retirement releases the labels. Anonymous and filtered notices need no
career lookup. Text still resolves in the current locale for each event.
These projections are absent from SAVE.

## Refresh and lifetime, 2026-12-12

`SessionShell.advance_actor_presentation` refreshes the scoped vitals view
before the passive HUD's priority-110 process. Each eligible refresh takes a
fresh detached CHAR read, including metadata used by replacement views.
The view updates only changed pools and exact labels. The session still checks
MAGIC's revision every refresh and validates each new disclosed snapshot.
Availability and all disclosed group fields determine content changes. An
unavailable or malformed read clears disclosed slots and shows unavailable
details. A valid empty list removes that warning. A binding generation fences
callbacks from the revision, snapshot and art providers.

UI retains only the current model, ordered IDs, configured compact slots,
their icon resolutions and the present controls. Stable rows change in place,
including lifetimes and warnings. Dropped slots release their art when the
current projections and canvas packet are replaced. Both HUD styles consume
the same ordered disclosure. The passive array is replaced as a unit so
changes cannot mutate the preceding packet during comparison. Custom views
receive deep detached packets. No redraw timer gates aim, heading, notices
or animation. Binding replacement and retirement discard derived preparation.
Restore reads current owners and persists none of this state in SAVE.
See [geometry and input](../av/VIEW_COMPOSITION.md) and the
[measurement ledger](../../../design_docs/development/evidence/PH-HUD-UPDATES-2026-12-12.md).

**Presentation cost follow-up, 2026-12-07:** The stock canvas retains only the
last submitted style for each currently owned notice label. Equal colour/font/
size/shadow settings no longer reapply theme overrides when heading or reserves
change. Current text, wrapping, positions, visibility, scale, font selection and
DATA profile changes still apply through `present`; no HUD refresh rate changes.
The small derived style map is replaced with current styles and freed with the
session canvas. Custom view factories, semantic notice timing and native SAVE
remain unchanged. See [focused native-label/image checks and profiling](../../../design_docs/development/evidence/PH-RESIDENT-PRESENTATION-2026-12-07.md).

UI-006/007 presentation is composed in the ordinary session shell. The bounded
UI-007 delivery is brought forward from IMP-026; discovery/maps and the parent
Implementation remain pending. Godot 4.7.2, Windows focused verification only.

`gameplay_hud.gd` coordinates passive drawing and finite notices. It does not
admit gameplay actions. `vitals_view.gd` retains the CHAR/MAGIC read models and
native-resolution details window. CORE supplies scope/readiness/HUD gates,
MOVE/view supplies heading/aim/mode, CHAR supplies reserves and MAGIC supplies
only disclosed groups. Missing MAGIC is not an empty completed MAGIC provider.

## Defaults and geometry

Missing `view/hud_style` quietly initializes to `minimal`; the supported explicit
alternative is `labeled`. Existing `view/hud_layout=overlay|docked`, UI size,
world resolution/framing and HUD sampling remain independent. No world-rendering
default changes. The shipped `actor.baseline:vitals/player` selects `minimal`;
`stock-bars` and `numbers` authored alternatives remain supported through the
existing labeled component. A Minimal user preference does not override an
authored numbers/stock-bars selection. The legacy vital anchor/width controls
apply to that component; Minimal placement belongs to the HUD profile below.

`view/crosshair` and `view/compass` each default true and persist through the
existing accepted/effective/persisted settings owner. Actual stock View and HUD
controls use its existing live-application and Retry Save behavior. A failed
write retains accepted live presentation; it does not claim persistence.

## Optional FPS counter

`presentation/show_fps` is a live application preference, default false. The
stock **Pause → Settings → Show FPS counter** control applies it through the
existing accepted/effective/persisted settings owner. A failed write leaves the
live choice applied with Retry Save feedback; rejection retains the prior choice.
Compatible existing settings quietly acquire the default on their next load.

`framerate_counter.gd` is a display-resolution application overlay at the top
right, above menus. It reads `Engine.get_frames_per_second()` and refreshes its
label at most four times per second using monotonic real time. It shows actual
engine FPS, rather than an NPC update duration or the reciprocal of that duration.
Its independent application lifetime keeps it visible during pause/settings,
title and HUD hiding; it does not advance TIME or AI. Mouse/focus are disabled.
The off state hides/clears the label, resets the one refresh deadline and disables
processing. No frame samples/history, session facts or native SAVE fields are
introduced. Application teardown releases the node. See the
[focused counter evidence](../../../design_docs/development/evidence/FPS-COUNTER-2026-12-06.md).

All passive target rectangles derive from AV's published **canvas** frame/dock,
already transformed from physical pixels. Reference units use a 320×240 fitting
area times effective UI size; stock reserves occupy about 16% of frame height.
Bottom components use the dock when one exists. The crosshair follows the actual
owner aim reference (centre in captured look, mapped pointer in cursor mode).
It is hidden when that reference has no valid world mapping. It grants no target
identity or eligibility. Geometry is shared with independent input mapping tests.

Heading is `atan2(actual_camera_forward.x, -actual_camera_forward.z)`, clockwise
from project north -Z toward east +X. It includes actual parent rotation, uses
current camera state after load and grants no map discovery.
The classic compass strip is one 258-pixel revolution plus a 64-pixel wrap window.
When the compass is visible, [utility presentation](../av/utility_magic.gd)
supplies normalized horizontal bearings and authorized tints for current
detectors. Straight ahead is centred. Left and right clamp at ±90°.
The canvas draws an original five-by-three pointer directly above the
box at its actual scale. Topic icons, descriptions and hit areas are
absent. HUD retirement and source expiry remove these passive pointers.

The passive HUD may use a transparent sampled SubViewport with input disabled;
the same canvas-coordinate rectangles survive sampling. Menus and details remain
in the display viewport, above first-person art and HUD. The minimum notice glyph
height is 12 canvas pixels, with at least eight source pixels when sampled.
Stock Status (H) always opens the summary and health messages.
Vitals (I) opens exact values and the full disclosed list, even with no
groups, overflow or the HUD hidden. Both actions are remappable.
Labeled retains Details and effect buttons. Minimal indicators stay passive.
Stock Pause has no vitals command. See the [optional stock shortcut](../../../design_docs/development/STATUS_INFO_CONTRACT.md#data-text-and-view-replacement).

## Published DATA and media contract

`ui.hud:profiles/minimal`, adapter/capability `hud-profiles-v1` /
`data.hud-profiles-v1`, is ordinary locked DATA. Shipped → enabled mod → captured
loose add/replace/patch precedence and field provenance are the existing registry
rules. Patch replaces a top-level field, so a `targets`, `assets` or `notices`
patch supplies that complete checked field. Unknown fields, missing targets,
nonfinite/out-of-range geometry, bad formats and invalid policies reject before
menu entry with DATA contributor attribution.

Stable whole-view ID: `gameplay-hud`. Target IDs: `crosshair`, `compass`, `mode`,
`vitals`, `effects`, `routine`, `announcement`. Every target declares normalized
anchor [0..1], offset [-320..320] reference units, size [1..320] reference units,
RGBA [0..1] and a bounded nonempty label. Offsets/size change drawing rectangles;
crosshair alignment is based on owner aim. Optional `assets` maps crosshair,
health/fatigue/magicka/breath, compass/compass-strip and the four modes to stable
media target IDs. Empty or unavailable cosmetic assets use generated cues. No
arbitrary paths or package callbacks are loaded from these records.

Stock media IDs are `hud.health`, `hud.fatigue`, `hud.magicka`, `hud.compass`,
`hud.compass-strip`, `hud.mode.steal|grab|info|talk`. They use the existing
`media.assets` resolver and replacement precedence. Classic pixels are read
from the active external source (MAIN03/04/05I0.IMG, COMPASS.IMG, COMPBOX.IMG,
ART_PAL.COL); none are copied into the repository. COMPBOX index 0 is transparent.
The bounded interface-art decoder allowlist adds these five files only. The four
unmodified DFU MIT mode icons and their license/provenance live in
`content/ui/hud/`. Optional art/font decoding is cached by the existing
application-lifetime art owner, not repeated on every frame or rebind.

`vitals-view-v1.view` additionally accepts `minimal`; existing bar/number formats,
labels, colors, visibility, order, 8..64 heights, capacity and alternate whole
numeric view remain validated. Minimal uses target height relative to native 32,
and profile vital target size/placement. Zero maximum draws empty; full reserves
stay visible. Breath visibility is strictly the existing CHAR projection.

Disclosed effects retain UI-006's stable warning-first order. Up to the configured
capacity is projected to compact icons; fitting omitted groups use +N. Warning
is steady. Exact labels and contributions are available through Vitals. Hidden
effects never enter order/count. Icons are resolved when their keys enter the
configured compact slots. Layout/notice redraw does not sort or copy the full definition catalog.

Both layouts use MAGIC's compact eligibility. Disease and poison (including
enemy weapon exposure) default to Details only. The independent
[Vitals switches](../../content/magic/README.md#compact-effect-icons)
cannot disclose hidden effects. Protecting against poison is ordinary spell
magic. Labeled and Minimal share the spellbook cell. Spells without
disclosed artwork use classic cell 1, the DFU Spell Maker default.
Unavailable assigned art and generic non-spell effects keep the diamond.
The warning outline in Minimal and the ! on both
layouts retain their separate lifetime signal.

## Whole drawing-view replacement

`StartupProviderBoundary.stage_hud_view(provider, version, factory)` stages a
trusted, selected-package/version-attested factory before registration closes.
Its unbound signature is `() -> Control`. It must return a fresh unparented
control exposing `present(Dictionary) -> void` and `capabilities()` equal to
`{contract: "hud-view-v1", targets: [the seven IDs above, in that order]}`.
Factories are checked/probed before DATA menu publication. The profile's provider
selects stock `stock.minimal-hud-v1` or a prepared registration. Target edits apply
to the selected view via the same validated profile. No executable mod loader is
introduced; actual executable admission remains with the approved MOD runtime.

The coordinator supplies a bounded presentation packet: profile; frame/dock;
scale; owner aim validity/reference; heading/cardinal; cue preferences; current
mode/label; current vital projection/configuration; compact disclosed effects and
total; resolved textures/fonts; current routine and announcement strings. Additive
`routine_rows`, `routine_scroll` and `vital_layers` fields supply the scrolling
stack and three reserve layers; older whole-view factories can retain the strings.
`present`
must draw passively, retain no completed outcome history, and preserve the scope,
disclosure and exact-details route. The wrapper disables pointer/focus admission.
It frees the old canvas before installing a newly bound view. Runtime failure to
create a required view rejects HUD preparation, leaving CORE recovery in charge.

## Notices and message classification

MOVE emits `routine_notice(scope, descriptor)` only from actual mode commitment or
completed activation input. The blocked Steal route on a living WORLD enemy
has an empty reason, so it leaves the mode announcement alone. Other refusals
retain their own feedback. PLAYER input reports accepted ready/hand changes
and fresh player `no_ammunition` refusals. HUD resolves the latter through
`hud:combat.ammunition` for the mid-screen route. The shell submits committed native-load success (and quicksave
success). No retained result is polled for notification. Redraw, rebind, same-mode
selection and native hydration emit no new mode notice.

Descriptors contain stable owner `key`, bounded semantic `context`, text and
optional `channel` (`routine` or `announcement`), `group` and `supersedes`. Explicit
mode/hand/drawn facts select editable HUD templates. Interaction merging uses
classified reason/outcome keys plus real target/revision and mode; unclassified
results receive a distinct scoped notice sequence context. That cursor is reset
on binding/retirement, absent from SAVE, and never changes gameplay request IDs.
Localized strings
alone never establish semantic equivalence. Deferred/required interactions keep
their existing prompt/pending follow-up routes. Save failure, settings Retry Save,
load disclosure, required art, controller reconnect and owner recovery are not
converted into expiring notices. Pending item/remains work prevents the ordinary
bare-world branch from hiding its recovery controls. Quicksave failure keeps a
message surface rather than silently disappearing under the Minimal view.

Stock policy now follows DFU PopupText: one-second initial hold, one-second
row scroll, seven rows plus the outgoing row, one reference unit of spacing.
Timer speed is `1 + 0.8 * max(0, row_count - 7)`. New rows extend a nonnegative
hold, or the next row delay if scrolling already began. Labels clip at the frame
top. Monotonic elapsed time integrates each crossed row boundary independently.
The approved finite/semantic differences remain: 32 waiting routines, 30-second
maximum relevance, merge within 0.75 seconds, font size 9, merging enabled.
Saturation drops the oldest *waiting* routine. A semantic repeat changes its
count without extending relevance or the scrolling timer. Distinct announcements
queue unless explicitly superseded.
Replacing a current routine/announcement requires an explicit matching supersession
group; superseded waiting entries are released too.

The journal's Messages view reads the last 50 accepted texts in order.
`notify` resolves routes and wording. `hud_notices.submit` retains one
literal per valid publication before queue merging, supersession and expiry.
Repeated submissions remain separate. Rejected, stale and filtered notices,
and map refusals presented only by the journal, contribute nothing. No
frame, receipt, descriptor, selection, semantic key or callback is retained
for this purpose. The scoped sequence identifies a live slot and invalidates
the visible Messages page. Overwriting releases the old text. A same-session
bind preserves the list. Retirement and replacement clear it. Native Load
starts empty and may publish its own new success notice. No SAVE or replay.

`notices.routes` maps stable owner keys to `routine|announcement|off`. Unlisted
keys default off except for additive defaults in `gameplay_hud.notify`.
Skill gains, equipping, equipped and language success default to routine.
Indoor World Map refusal also defaults to routine, including on older
profiles. Set `travel.indoors` to `off` to suppress the gameplay row.
Context `world-map` merges fresh repeats under the normal policy.
[Map localization](../../content/geography/MAPS.md#example-package)
supplies the text. The journal masks the HUD and presents its own
temporary line, using the same hold and scroll durations.
G uses `quick-use.empty` for a successful empty list and `quick-use.pending`
for outstanding dose work without a carried choice. Both default to routine
in either HUD style with context `magic-item`. The [quick-use catalog](../../content/text/quick_use.csv)
supplies the text. An explicit route overrides the default.
Door magic, spell choice and protected mechanisms default to announcement.
Stock top popups include hand changes, native load/save success,
pick results, empty remains, arrow transfers and the disclosed `interaction.enemy`
and `interaction.body` descriptions. Each fresh named click can append a row.
The corpse owner suppresses further responses after an empty loot attempt.
Draw/sheath, generic Info diagnostics and normal door movement have no popup.
The mode template uses the DATA labels steal, grab, info and dialogue.
Modes, too-far and stale feedback, locked toggles, lock
inspection, restricted retries and direct prepared door outcomes use the
1.5-second mid-screen announcement. Their `current-interaction` group
makes a newer interaction replace obsolete mid-screen feedback. Generic blocked,
unimplemented and diagnostic outcome strings do not enter the native popup.
Required owner surfaces remain independently available.

**PH-22, 2026-12-21.** NPC supplies a committed public type, mapped skill key
and session-local sequence under the [sensing contract](../../../design_docs/development/NPC_SENSING_CONTRACT.md).
The top route `encounter.pacified` uses group `encounter`, context
`language-<sequence>` and a fivefold initial hold. The existing spellbook text
keys `encounter.pacified` and `encounter.unseen` select the typed named line
or localized anonymous fallback. Use the published career label. Never
invent a label or expose a raw key. Legacy profiles without this route
also use routine. Disable it explicitly with `"off"`. Changing `magic.ready`
or clearing an aim prompt cannot suppress the language line. When canceling
a scrolling prompt, promote the waiting row with its remaining delay.
Retain neither presentation cursor nor queue in SAVE. See [tested examples](../../../design_docs/development/evidence/PH-22-ENCOUNTER-FEEDBACK-2026-12-21.md).

Legacy complete v1 notice records receive optional scrolling/routing defaults
without altering published DATA. A supplied routes map replaces that map, allowing
mods to choose explicit semantics. Timings/row count/spacing/acceleration and
routes are validated. Ranges: duration 0.1..30, merge 0..10, relevance 0.1..60,
capacity 1..64, rows 1..16, scroll 0.1..10, spacing 0..16, acceleration 0..4,
announcement duration 0.1..30, font size 8..32; at most 64 stable route keys.

Minimal reserves have no persistent empty background. Main fill changes
immediately on loss, leaving a dark temporary trail; gain highlights the new
amount while the texture catches up. Optional `vitals_animation` supplies enabled,
hold (0.5s), retrigger hold (0.25s), interpolation (0.4s), loss/gain RGBA maps for
health/fatigue/magicka. Missing legacy fields receive checked defaults. Holds
allow 0..3s, interpolation 0.01..3s; colors require all three finite RGBA values.
Maximum changes reset the visual ratio immediately. Zero maximum clears every
layer. Breath uses its existing immediate owner projection. These are UI-only
comparisons; no CHAR pool or TIME mutation occurs.

Monotonic real time (`Time.get_ticks_msec`) expires both displayed channels and
queued relevance even while covered/HUD-hidden/paused. Revealing does not replay
expired entries. No notice timer calls TIME, advances gameplay or resolves an
owner decision. Native SAVE contains none of this presentation state.

| Record | Owner / required consumer | Release |
| --- | --- | --- |
| Current routine / announcement | UI notice presenter / passive canvas | Display expiry, explicit supersession, or scope retirement |
| Queued descriptor + semantic key/count | UI notice presenter / next display | Queue relevance expiry, overflow, supersession, display completion or retirement |
| Current reserve ratios and unfinished interpolation | UI vital animator / passive canvas | Old comparison replaced by current ratio; interpolation metadata released at completion; all state released at retirement. Not in SAVE |
| Current HUD packet/effect/icon projection | UI / current canvas and details | Replacement revision or scope retirement; no past-result list |
| Decoded optional art/fonts | Existing AV art owner / current views | Application content-owner disposal; configuration remains locked during play |

Current SAVE boundaries, missing real MAGIC/breath integrations, named parent/joint
gates and broad/export qualification remain unchanged. See the dated PH-22 H1
evidence for exact tested source identity, current captures and pending checks.
