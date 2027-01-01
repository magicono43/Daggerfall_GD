# UI-006 vitals and disclosed effects

PH-22 H1 adds the stock Minimal drawing view and a checked `minimal` selection
under the same `vitals-view-v1` schema. The current
[HUD contract](../ui/GAMEPLAY_HUD.md) describes its vertical classic reserves,
warning/overflow icons, scoped whole drawing-view registration and native Vitals
details. The legacy labeled component remains an explicit alternative. UI-006's
owner, disclosure, full-reserve and contextual-breath rules below remain binding.

IMP-024 Increment 2 adds independent gameplay-HUD sampling and overlay/docked
composition through [the view contract](../av/VIEW_COMPOSITION.md). The gameplay
rows scroll within their available area, while details stay native resolution.
Sampling preserves focus identity and coherent GUI coordinate transforms;
covered HUD controls and their embedded viewport reject input.
Pause and settings windows acquire CORE's existing HUD-hide channel (user polish
request, 2026-12-01). Nested windows retain independent tokens: returning from
settings to pause keeps both native and sampled gameplay HUD hidden; resuming
releases the last menu token without overriding the user's HUD preference.

The normal shell composes `vitals_view.gd`. CHAR supplies the detached narrow
`presentation_projection(session,actor)` containing coherent current/max pools,
units and owner breath visibility; it does not copy receipts, sources or the
whole actor record. A mode provider declares `player_actor` on CHAR's existing
service binding. A view may explicitly bind another current actor for controlled
qualification. Retirement clears its model, controls and opening state.

Health/fatigue/magicka remain visible at full capacity. Zero maximum renders
empty without division. Exact authoritative values are shown in Details, including
fatigue's internal-64 units; UI does not round or convert gameplay state. Breath
shows at zero while holding and during owner-reported partial gradual recovery.
Uninitialized/instant inactive breath is hidden. No display clock consumes or
refills reserve, estimates drowning or changes an activity.

## MAGIC-010 disclosure boundary

A ready MAGIC service declares `disclosed_effects:true`. Its methods are
`disclosed_effects_revision(session,actor)` and `disclosed_effects(session,actor)`.
The latter returns the complete detached `disclosed-effects-v1` model:

```
{schema, revision, groups:[
  {id, label, icon, compact, components:[
    {id, label, lifetime, effective, suppressed, warning}
  ]}
]}
```

Revision is strict integer 0..1e9; labels/lifetime descriptions are bounded
strings; state flags are strict booleans. Group and component identities are
unique in their scopes. Model bounds are 4,096 groups/256 components per group,
not caps on active gameplay effects. Unsupported display state is unavailable;
UI never deletes effects to fit. Hidden contributions/groups must be omitted by
the owning disclosure projection, including labels/counts/warnings. The controlled
provider intentionally owns a hidden record that never crosses this interface.
No real MAGIC runtime is inferred from that fixture.

Only an effective, nonsuppressed warned component earns the steady `!` marker.
Warned groups get first slots. Within tiers, existing order is retained; new
identities sort deterministically. Compact-eligible omitted groups count toward
reachable `+N` overflow. Details include all disclosed groups/components with
owner lifetime/suppression descriptions; the UI never infers expiry from a local
timer or treats a mixed group as having one universal countdown.

MAGIC supplies the DFU Spell Maker default (classic cell 1) for spells
without disclosed art. Missing assigned artwork and generic non-spell
effects still use a diamond. Supported bundled texture
paths can supply a Texture2D icon; loading is restricted to image extensions.
Both layouts use the same texture, including a MEDIA Image or RGBA result.
Labeled keeps the group label and tooltip with the art. A separate ! signals
expiry. Minimal remains passive and also outlines the warned slot.
Registered image targets also resolve through the real locked MEDIA replacement
owner. Unavailable/malformed disclosure is explicitly marked unavailable, not
reported as a ready empty effect set.
Unknown source labels remain exactly what the disclosure owner supplied.
Unchanged revisions avoid repeated full effect snapshots and group/control
reconstruction, including ordinary pool updates. Changed snapshots are
validated and copied only on publication to the view; public model queries detach.

## Customization and interaction

`actor.baseline:vitals#player` is a locked checked DATA definition, with shipped,
resolved MOD and captured-loose precedence. Its `vitals-view-v1` schema supplies
the supported complete data-defined view selection (`minimal`, `stock-bars` or `numbers`),
four named targets (`health`, `fatigue`, `magicka`, `breath`), row order, labels,
per-target bar/numbers format, visibility, height 8..64, finite RGBA colour
components 0..1, left/right anchoring, width
220..600 reference pixels, compact capacity 1..32 and effect-row visibility.
The common `details` action always remains available. Whole record replacement
resolves before targeted top-level patches through the existing DATA adapter;
missing/duplicate/unknown targets and unsupported view kinds reject before menu.
No executable package loader or general UI expression system is added.

Default is Minimal classic green/orange/blue reserves with conditional cyan
breath and eight compact effects. Labeled alternatives retain left/right anchor
and width 280 defaults; Minimal placement/size/media are supplied by `ui.hud`.
These are project-authored visual defaults informed by the attached DFU examples. Numeric
replacement and targeted edits cannot change the owner projections or disclosure.
The `hud-view-v1` registration in the linked HUD contract supports a trusted,
package-attested whole drawing-view replacement. It is separate from these
data-defined selections and introduces no arbitrary package script-path loader.

Labeled Details and effect buttons use the window stack's `vitals_details`
opening, pause/no-UI-pause policy, input context and close routing. The Vitals
action reaches the same view. Covered HUD controls are inactive. Inspecting,
closing, hiding/revealing, resizing or rebuilding controls produces no gameplay
request, RNG draw, duration advancement or application notice. Detail opening is
transient and not serialized. Independent HUD hide reasons cannot strand the
already-open inspection window. Exact values/overflow remain reachable there.

HUD placement uses actual viewport coordinates and adapts to measured row height.
Details scroll/reflow in the available area with a contrasting background and
focusable stock Close action. Theme scaling changes text/control hit regions
together. Compact capacity is an upper bound: measured available space reserves
overflow access, and a crowded view moves the count to the reachable details
action. Exact detail labels wrap and scroll, including long modded labels.
Rendered qualification includes actual framebuffer sampling, since a
Control's `visible` property alone does not establish that it paints on screen.

Gameplay effect restoration, actual equipment/career sources, native SAVE and
real breath consumption/drowning remain with their named owners. This view does
not make those unavailable integrations ready.

## Active effects and Status

Assignment Z, 2027-01-01. The optional booleans `disease_icons` and
`poison_icons` in `actor.baseline/vitals/player` each default to false.
MAGIC sets compact eligibility only after checking knowledge. A disclosed
illness stays in Details even when it has no slot. Waiting conditions cannot
use a slot. Neither layout includes detail-only rows in warning order,
tooltips or overflow. See the [mod example](../../content/magic/README.md#compact-effect-icons).

Assignment Y, 2027-01-01. Remappable Vitals (I) opens full details from
Minimal or Labeled, including with zero disclosed groups. Escape returns.
Stock Status (H) opens the summary followed by health. The Status button
in Details always opens those built-in messages directly. Only the
[opt-in policy](../../../design_docs/development/STATUS_INFO_CONTRACT.md#data-text-and-view-replacement)
consults disclosed groups for routing. A registered Status replacement
keeps precedence. Stock Pause omits the vitals action.
The HUD catalog still resolves `effects.menu` for existing translations.
It creates no Pause control. Edit `effects.details` for the Labeled HUD
button and `effects.status` for the action inside the details window.

Group related visible components by their current bundle, preserving
separate copies, effective and suppressed state, spent Shield pool,
equipment dependency and timing units. Identified held powers are
detail-only. Never expose hidden actor names, undisclosed conditions or
unknown item powers. Current inventory revision participates when an
equipment link exists. A personal icon change invalidates the view.
Fallback art and overflow affect only compact slots.
An extended or refreshed timer keeps its combined expiry and a separate
detail row for each remaining cast. Show the original order and time
until each share ends. Later extension windows are queued. Refresh
windows count down together. These details consume no compact slots.

The model supplies warning thresholds. Compare simultaneous expiration
cohorts as a unit, including surviving strongest reserves. Default steady
warnings remain visible under pause. An optional boolean `blink` on
`actor.baseline/vitals/player` alternates the stock minimal warning
slot every 250 ms during simulation. Preserve the slot and full details.
Localized `hud/effects.*` labels are read at bind. No gameplay owner
subscribes to presentation time, visibility or inspection.
