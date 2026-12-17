# Authored dungeon lighting

A dungeon scenario selects a published `av.dungeon-lighting:profiles` record
with `"lighting": {"profile": "<id>"}` in `session.scenarios:catalog`.
Privateer's Hold uses the shipped `privateers-hold` profile. The M2 test rooms
and explicit legacy scenario overrides can still use the three-field
inspection-light policy.

LOC projects activated RDB occurrence identities, transformed light and flat
anchors, source radii converted to metres, and classic flat selectors. An
authored block can supply the same validated RDB record types and placements.
The rig prepares during covered entry/native presentation, initializes from
the committed MOVE eye position and facing, and retires with the session. Opening, review
routes and native restore use this path.

| Profile field | Presentation behavior |
| --- | --- |
| `ambient` | Background RGB, ambient RGB and energy. This establishes the visibility floor in areas without local light. |
| `classic` | Base RGB, energy, range multiplier, minimum/maximum range in metres and omni attenuation. The authored position and converted radius determine each light. Zero-radius records contribute no light. |
| `fixtures` | Map keyed by `flat-<archive>-<record>`. The matching numeric archive/record, RGB and energy style the nearest source light in that occurrence within `match_metres`. If a source has several flats, the closest styles it. Equal distances use stable record IDs. For a flat without an eligible source light, `range_metres` and `height_metres` define a localized light at its world anchor plus the vertical offset. |
| `view_distance` | 3D eye-to-emitter distance in metres (12–64). Stock 51.5. The last 5 m before the 0.75 m resampling allowance fade with camera distance, from 45.75 to 50.75 m in stock. This does not enlarge an emitter's illuminated area. |
| `light_limit`, `shadow_limit` | Integer fixed-light slots (1–24, stock 24) and shadow slots (0–2, stock 0). Shadows cannot exceed the light budget. MAGIC Light has its own presentation owner. |
| `cluster_depth_metres` | Optional minimum camera depth for Forward+ clustering (0–4000 m, stock 512). Omit in a full profile or set to 0 to leave the original projection alone. Positive values round up to whole metres and always accommodate the layout, up to the existing camera far plane. |
| `view_bias` | Optional multiplier (0–8, stock 5). When candidates outnumber slots, favor volumes toward the view. Zero or omitted in a complete profile keeps distance-only ranking. |
| `turn_degrees`, `snap_degrees` | Optional angular change since the last sampled direction for reranking (1–15°, default 3°) and for immediate replacement (at least the turn threshold, at most 180°, default 30°). |
| `swap_seconds` | Optional duration for a gradual slot change (0–0.5 s, stock 0.16 s). Each half fades one light. Zero or omitted in a complete profile switches immediately. |

Stock defines sixteen selectors from classic archive 210. Eight are burning
flats. The others cover candles, a chandelier, lit hanging fixtures and the
cool brazier. Fire fixtures use warmer colors than the base RDB lights and
flame sprites keep their existing animation. Stock uses DFU 1.1.1's initial
3× converted radius with 2–15 m clamps. All 71 PH radii fit (3–15 m).
The seven fixture-only lights still use authored metres. Stock fixed lights
cast no shadows, so light can spill through nearby thin surfaces. The two
unknown RDB light fields remain in LOC's source data.

## Authoring a profile

DATA supports `add`, `replace`, and top-level `patch` through packages
and loose overrides. A package can require `data.dungeon-lighting-v1`.
Use `add` with a complete v1 record and a new ID, then patch the scenario's
`lighting.profile` through the complete `lighting` field. A `replace` replaces
the whole profiles resource. Keep every still-selected ID. Order is shipped,
enabled package order, then loose files. Omitted patch fields inherit the
previous winner. Supply complete nested groups such as `fixtures` and `ambient`.

To restore the old eight-slot policy, save this as a JSON file under
`Overrides/` before launching. Set the optional controls to zero in a
patch because the shipped profile already opts into them.

```json
{
  "domain": "av.dungeon-lighting",
  "path": "profiles",
  "operation": "patch",
  "entries": [
    {
      "id": "privateers-hold",
      "value": {
        "view_distance": 22,
        "light_limit": 8,
        "shadow_limit": 0,
        "cluster_depth_metres": 0,
        "classic": {
          "color": [0.86, 0.87, 1],
          "energy": 0.95,
          "range_scale": 2.35,
          "min_metres": 2,
          "max_metres": 11.5,
          "attenuation": 1.4
        },
        "view_bias": 0,
        "swap_seconds": 0
      }
    }
  ]
}
```

Selectors accept archives 0–511 and records 0–127, matching the packed
LOC texture format. A valid selector can target a flat in another dungeon.
DATA validates finite ranges, RGB, selector identity, budgets and scenario
references. Malformed contributions and missing selected profiles use
DATA-003 recovery. Removing the shipped selection via replacement identifies
that replacement even after later additions. An invalid authored selection
identifies its field provider. Native gameplay identity excludes the scenario's cosmetic
lighting selection and tuning.

## Renderer and mod interaction

On entry LOC includes the actor environment, placed model bounds and record
anchors in one bounding box. AV fits the world camera to at least its diagonal
plus 128 m of clearance for movement, effects and billboards. With no qualified
extent, or outside that box, the original far plane applies. Stock PH uses
512 m instead of 4000 m so the renderer can skip more light volumes at
unrelated depths. The camera can still see the whole dungeon. A larger modded
layout grows the fit automatically. A mod that draws beyond the declared
world can increase the field or set it to zero. Retirement releases the fit.

While only the fixed rig lights the dungeon, AV omits direct specular work
on its own atlas shaders. All fixed lights already have zero specular energy.
Shadows, filtering, cutouts, emission and normal maps remain available.
The first spell light restores ordinary shaders and the last one's removal
reactivates the fixed variant. Live presets inherit the current mode. Custom
shader replacements and legacy camera inspection lighting retain their own
shading. These settings and caches stay outside gameplay SAVE.

## Selection and lifetime

The AV rig owns its environment, fixed-size light pool and cell index.
At entry it associates fixtures within their occurrences and indexes the
emitters once. A 0.75 m change in committed view position resamples the
surrounding cells. Turning reranks only that local set when oversubscribed.
Camera bob, aim jitter below the threshold and idle frames do no selection
work. The selection uses no scene traversal or physics queries.

Rank by distance minus radius. For a positive gap in an oversubscribed pool,
multiply by `1 + view_bias × (1 − clamp(dot(forward, direction_to_light), 0, 1))`.
This is a continuous preference. Nearby offscreen volumes remain eligible and
lights covering the eye receive no penalty. Subtract 1 m for retained choices
and break ties by stable source ID. Occlusion is not inferred. A visible flame
can still lose its light in dense scenes.

During gradual swaps the rig retains only the current desired set, fading
departing lights down before reusing their slots. A reversal retargets the
displayed energy. The rig releases the set and stops processing once settled.
Covered initialization, displacements beyond 1.5 m and fast turns switch
immediately. Session teardown releases both subscriptions, the environment,
light nodes, any pending blend and the index. SAVE restores
committed pose and layout, then the view derives the environment and eligible
fixed lights from current DATA before reveal.

This is a presentation consumer of MOVE and LOC. TIME, stealth/detection and
MAGIC retain their own state. Positional fire and torch audio keeps its separate
AV playback scope, range and mix.
