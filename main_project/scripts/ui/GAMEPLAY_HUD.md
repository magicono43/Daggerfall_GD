# Gameplay HUD — PH-22 H1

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

All passive target rectangles derive from AV's published **canvas** frame/dock,
already transformed from physical pixels. Reference units use a 320×240 fitting
area times effective UI size; stock reserves occupy about 16% of frame height.
Bottom components use the dock when one exists. The crosshair follows the actual
owner aim reference (centre in captured look, mapped pointer in cursor mode).
It is hidden when that reference has no valid world mapping. It grants no target
identity or eligibility. Geometry is shared with independent input mapping tests.

Heading is `atan2(actual_camera_forward.x, -actual_camera_forward.z)`, clockwise
from project north -Z toward east +X. It includes actual parent rotation, uses
current camera state after load and adds no detection markers or map discovery.
The classic compass strip is one 258-pixel revolution plus a 64-pixel wrap window.

The passive HUD may use a transparent sampled SubViewport with input disabled;
the same canvas-coordinate rectangles survive sampling. Menus and details remain
in the display viewport, above first-person art and HUD. The minimum notice glyph
height is 12 canvas pixels, with at least eight source pixels when sampled.
Stock Status (H, remappable) opens exact values and all disclosed effect details.
Pause also exposes **Vitals and effects**. No passive cue consumes a click.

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
is steady. Exact labels and contributions are available through Status. Hidden
effects never enter order/count. Icons are resolved only when disclosure revision
changes. Layout/notice redraw does not sort or copy the full definition catalog.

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
total; resolved textures/fonts; current routine and announcement strings. `present`
must draw passively, retain no completed outcome history, and preserve the scope,
disclosure and exact-details route. The wrapper disables pointer/focus admission.
It frees the old canvas before installing a newly bound view. Runtime failure to
create a required view rejects HUD preparation, leaving CORE recovery in charge.

## Notices and message classification

MOVE emits `routine_notice(scope, descriptor)` only from actual mode commitment or
completed activation input. PLAYER input emits it only after accepted ready/hand
owner requests. The shell submits committed native-load success (and quicksave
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

Stock presentation policy (editable in `notices`): display 3 real seconds, merge
within 0.75 seconds, queued relevance 8 seconds, four waiting routines, font size
9 reference units, merging enabled. Mode/hand/weapon/repeat wording is editable.
Duration ranges 0.1..30, merge 0..10, queue relevance 0.1..60, waiting capacity
1..16 and font size 8..32. Saturation drops the oldest *waiting* routine, preserving
the displayed one. Repeats update a finite count without extending display or
queue deadlines. Distinct announcements do not replace each other: they queue.
Replacing a current routine/announcement requires an explicit matching supersession
group; superseded waiting entries are released too.

Monotonic real time (`Time.get_ticks_msec`) expires both displayed channels and
queued relevance even while covered/HUD-hidden/paused. Revealing does not replay
expired entries. No notice timer calls TIME, advances gameplay or resolves an
owner decision. Native SAVE contains none of this presentation state.

| Record | Owner / required consumer | Release |
| --- | --- | --- |
| Current routine / announcement | UI notice presenter / passive canvas | Display expiry, explicit supersession, or scope retirement |
| Queued descriptor + semantic key/count | UI notice presenter / next display | Queue relevance expiry, overflow, supersession, display completion or retirement |
| Current HUD packet/effect/icon projection | UI / current canvas and details | Replacement revision or scope retirement; no past-result list |
| Decoded optional art/fonts | Existing AV art owner / current views | Application content-owner disposal; configuration remains locked during play |

Current SAVE boundaries, missing real MAGIC/breath integrations, named parent/joint
gates and broad/export qualification remain unchanged. See the dated PH-22 H1
evidence for exact tested source identity, current captures and pending checks.
