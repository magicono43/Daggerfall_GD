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
the committed MOVE eye position, and retires with the session. Opening, review
routes and native restore use this path.

| Profile field | Presentation behavior |
| --- | --- |
| `ambient` | Background RGB, ambient RGB and energy. This establishes the visibility floor in areas without local light. |
| `classic` | Base RGB, energy, range multiplier, minimum/maximum range in metres and omni attenuation. The authored position and converted radius determine each light. Zero-radius records contribute no light. |
| `fixtures` | Map keyed by `flat-<archive>-<record>`. The matching numeric archive/record, RGB and energy style the nearest source light in that occurrence within `match_metres`. If a source has several flats, the closest styles it. Equal distances use stable record IDs. For a flat without an eligible source light, `range_metres` and `height_metres` define a localized light at its world anchor plus the vertical offset. |
| `view_distance`, `light_limit`, `shadow_limit` | Distance in metres for the local selection, simultaneous environmental light limit (1–12), and opt-in shadow limit (0–2). These limits apply to the fixed-light rig. MAGIC light has its own presentation owner. |

Stock defines sixteen selectors from classic archive 210. Eight are burning
flats. The others cover candles, a chandelier, lit hanging fixtures and the
cool brazier. Fire fixtures use warmer colors than the base RDB lights and
flame sprites keep their existing animation. Stock lights hold their intensity
and range and use no dynamic shadows. Short ranges limit spill between nearby
rooms. The two unknown RDB light fields remain in LOC's source data.

DATA supports `add`, `replace`, and top-level `patch` through packages
and loose overrides. A package can require `data.dungeon-lighting-v1`.
A patch to a nested group such as `fixtures` supplies the complete group.
For example, a loose contribution can lift ambient visibility:

```json
{
  "domain": "av.dungeon-lighting",
  "path": "profiles",
  "operation": "patch",
  "entries": [
    {
      "id": "privateers-hold",
      "value": {
        "ambient": {"background": [0.012, 0.013, 0.018], "color": [0.72, 0.75, 0.85], "energy": 0.46}
      }
    }
  ]
}
```

Selectors accept archives 0–511 and records 0–127, matching the packed
LOC texture format. A valid selector can target a flat in another dungeon.
DATA validates finite ranges, RGB, selector identity, budgets and scenario
references. Malformed contributions and missing selected profiles use
DATA-003 recovery. Native gameplay identity excludes the scenario's cosmetic
lighting selection and tuning.

The AV rig owns its environment, fixed-size light pool and cell index.
At entry it associates fixtures within their occurrences and indexes the
emitters once. A 0.75 m change in committed view position resamples the
surrounding cells. Selection ranks distance to the lit volume, keeps a 1 m
retention margin for active sources, and fades each light near the outer
boundary. Selection excludes camera bob and uses no polling or physics
queries. The session releases the scene handles and index. SAVE restores
committed pose and layout, then the view derives the environment and eligible
fixed lights from current DATA before reveal.

This is a presentation consumer of MOVE and LOC. TIME, stealth/detection and
MAGIC retain their own state. Positional fire and torch audio keeps its separate
AV playback scope, range and mix.
