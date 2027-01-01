# Authoring terrain, surfaces and plants

Use the existing [MOD intake](../../scripts/mod/README.md) and
[DATA publication](../../scripts/data/DEFINITION_PUBLICATION.md).
The shipped [terrain.json](terrain.json) is the complete default.
The [schema](../../scripts/data/terrain_schema.gd) defines numeric bounds.
See [WORLD terrain](../../scripts/world/TERRAIN.md) for units, sample
spacing, ownership and the limits of physical publication.

## A working package

In the selected disposable profile, put these files together under
`Mods/garden/`. Enable the package before menu entry. Changes after
publication require restart. The stock schema has no script permission.

**mod.json**

```json
{
  "manifest_version": 1, "id": "garden", "name": "Winter garden",
  "version": "1.0.0", "capabilities": ["data.terrain-v1"],
  "content": ["plant.json", "hue.json"]
}
```

**plant.json**

```json
{
  "domain": "world.terrain", "path": "packs/garden", "operation": "add",
  "entries": [
    {
      "id": "frost",
      "value": {
        "schema": "terrain-v1", "kind": "plant", "behavior": "decorative",
        "habitat": "land", "climates": ["packs/classic#climate-231"],
        "surfaces": ["packs/stock#grass"], "height_m": [0, 1000],
        "max_slope_deg": 35, "density": 0.25, "weight": 3, "variants": 4,
        "seasons": ["winter"], "provenance": "Winter garden"
      }
    },
    {
      "id": "floor",
      "value": {
        "schema": "terrain-v1", "kind": "edit", "pixel": [109, 158],
        "site": "packs/classic#place-04310", "rect_m": [450, 310, 615, 520],
        "priority": 1, "blend_m": 12.8, "channels": {"height_m": 318},
        "provenance": "Raise the complete approach and its support vertices"
      }
    },
    {
      "id": "path",
      "value": {
        "schema": "terrain-v1", "kind": "edit", "pixel": [109, 158],
        "site": "", "rect_m": [590, 400, 690, 425], "priority": 1,
        "blend_m": 0, "channels": {"surface": "packs/stock#stone", "exclude": true},
        "provenance": "Independent stone path outside the clearing"
      }
    }
  ]
}
```

**hue.json**

```json
{
  "domain": "world.terrain", "path": "packs/stock", "operation": "patch",
  "entries": [{"id": "meadow", "value": {"material": "winter", "turns": 1}}]
}
```

**Overrides/hue.json** can supply just a later color name. Keep this
file under the profile root, outside `Mods/garden`.

```json
{
  "domain": "world.terrain", "path": "packs/stock", "operation": "patch",
  "entries": [{"id": "meadow", "value": {"material": "amber"}}]
}
```

The material becomes `amber`, the package's one quarter turn survives,
and stock grass keeps its surface ID. On a paired exterior the
[renderer](../../scripts/av/WORLD_PRESENTATION.md#generated-terrain) reads
that assignment on the generated strip outside the original RMB. Its
authored floor texture remains intact. The opening climate
in the separate [integration fixture](../../tests/terrain_cases.gd)
is intentionally remapped to 232, so its frost rule also selects 232.

## Supported changes

- References are exact `packs/<origin>#<id>`. Add under your package ID
  or `packs/loose` for direct loose additions. Replacements preserve all
  existing IDs and types. Patch replaces supplied top-level fields as
  wholes, including `channels` and eligibility arrays. An unrelated later
  field keeps its own winner. Read the definition to inspect each source.
- `packs/stock#active` selects the seed, coarse and local scales, detail
  amplitude, ocean level, beach band, rock threshold, host blend and
  nature clearance in metres. Stock elevation uses bicubic interpolation
  and two Perlin samples. Overriding `seed`, `coarse_m`, `local_m`,
  `detail_m`, `sea_m` or `beach_m` selects the original v1 bilinear
  and seeded detail rules. Edits still apply after height generation.
  Its four surface references each resolve
  to a `surface` with a default `appearance`. An appearance names an
  integer visual slot, quarter turns, material and transition rule.
  See the [slot mapping](../../scripts/av/WORLD_PRESENTATION.md#generated-terrain).
  MOVE owns any future changes to traction or gait.
- On `packs/stock#active` the optional `street_water` policy controls the
  physical bed under verified classic settlement ground. Patch this whole
  field to change the depths or remove a record. A complete v1 replacement
  without it keeps flat streets. The only supported mode here is
  `surface-only`. Use each of the following reviewed low-six-bit records
  at most once across both lists. Either list may be empty. Depths in metres
  satisfy `0.05 <= shallow_m <= full_m <= 1.6`. For example, this loose
  patch makes even the full channel a ford under stock MOVE thresholds.

  ```json
  {
    "domain":"world.terrain", "path":"packs/stock", "operation":"patch",
    "entries":[{"id":"active","value":{"street_water":{
      "mode":"surface-only", "full":[0],
      "shallow":[5,6,8,20,21,23,30,31,33,34,35,36,49],
      "full_m":0.46, "shallow_m":0.32
    }}}]
  }
  ```

  Shipped depths are 1.28 m and 0.32 m. The water surface is the unchanged
  local street datum. The bed slopes up to all dry edges. Replacing a texture,
  palette or appearance never assigns a depth. An authored block without
  a verified classic source has no implicit channel.
- Rectangles use half-open west, north, east, south offsets in metres
  within one pixel. Split a crossing footprint into pieces. Include every
  lattice point you intend to change. A very narrow rectangle can miss
  every vertex at the current 25.6 m spacing. Margins can extend outside
  the pixel. A settlement edit names its same-pixel location. An empty
  site makes an independent feature. Omit the height channel to keep the
  underlying ground. An empty set of edits is valid.
- Priority is an integer from −32768 through 32767. Higher values apply
  last per channel. Equal priorities on overlapping channels, including
  height margins, fail publication. Exclusions compose by union.
  `appearance` can override just the art. `surface` assigns gameplay
  identity and uses its default art unless an explicit appearance wins.
  Use `exclude: true` for roads and other clearances. Maintain dry,
  level support at all bounded floors. Check neighboring layouts as well
  as the target. A blend reaching their support can refuse the assignment.
- A water channel takes an object such as
  `{"reference":"inlet","level_m":55,"mode":"depth-enabled"}`.
  Its plane uses the same datum as the bed. Stock ocean uses
  `surface-only`. A depth-capable plane by itself gives no movement,
  fall protection or breathing permissions. A bridge on actual dry
  support retains the MOVE contact rules.
- Plant habitats are `land`, `shore` and `aquatic`. Empty climates,
  surfaces or seasons mean unrestricted on that axis. Use exact typed
  references, inclusive elevation band and maximum slope in degrees,
  probability from 0 to 1, positive integral weight and variant count.
  Seasons are winter, spring, summer and fall. The grid has one candidate
  per owned vertex. Stock placement ignores season and visual quality.
  Rules can vary eligibility. V1 accepts only decorative behavior.
  Unsupported required dependencies fail during intake.
- In unmodified classic climates, [stock scenery](../../scripts/world/TERRAIN.md#nature-and-lifetime)
  uses 6.4 m tiles, the full climate archive and height-scaled density.
  The shipped woodland and scrub entries supply v1 defaults when a mod
  replaces a stock plant rule or adds an eligible plant to that climate.
  These cases use one weighted v1 pool on the support vertices, with no
  duplicate stock pass. Nonclassic climates also use the v1 pool.
  Replacement surface or appearance definitions and remapped profile
  surface references retain authored layer weights. Local surface,
  appearance and water edits retain them on affected quads.
- For altered source samples or extensions, follow
  [geography](../../scripts/data/GEOGRAPHY_INPUTS.md). Its separate
  `data.geography-inputs-v1` capability requires complete, nonoverlapping
  height, detail and climate data. Authored tiles have no political
  channel in v1. Geography and terrain edits cannot grant travel rights.

<a id="provisional-terrain-window"></a>

## Terrain window

Use the same `data.terrain-v1` capability. Add the following file to an
installed package's content list or put it in the profile's
`Overrides/window.json`. A patch replaces the **whole** `window` object.
Installed package order applies first and a later loose patch wins.

```json
{
  "domain": "world.terrain", "path": "packs/stock", "operation": "patch",
  "entries": [{"id": "active", "value": {
    "window": {"radius": 2, "capacity": 16, "inactive": 2, "rows_per_tick": 2}
  }}]
}
```

| Integer | Range | Shipped | Effect |
| --- | --- | --- | --- |
| `radius` | 0–8 | 1 | Map pixels each way from the player. Clip the square at the published extent. |
| `capacity` | 1–128 | 12 | Total cell slots per mapped assignment, including unfinished and cached cells. |
| `inactive` | 0–127 and less than capacity | 3 | Maximum completed departures to keep when space permits. |
| `rows_per_tick` | 1–32 | 4 | Plant rows per scheduled nature step. Each row covers 32 v1 sites or 4 × 128 stock tiles. |

The example asks for 25 pixels before clipping. At most 16 can coexist.
Required cells take priority, even outside the square. The cache may be
empty when demand fills the budget. A very small capacity can prevent
an arrival or cause recovery during movement. See [scheduling and
release](../../scripts/world/TERRAIN.md#scheduling-and-release).

Older complete v1 replacements without this field inherit the validated
shipped window. A malformed field fails publication. Inspect the winning
`active` field for its provider. Changing only the window preserves the
landscape revision, heights and plant trials. Restart after changing
locked content. No script capability or new player setting is required.

## Working publication examples

In the [garden and grower fixture](../../tests/terrain_cases.gd) the
height edit covers the 318 m entrance stencil. The paving changes
contact at sample (19, 16) while the path excludes plants at (26, 16).
The [two readers](../../tests/exterior_area_cases.gd) use the same outside
save. Keep the grower turn and change only `meadow.material` in loose
data, then restart. The camera looks along the generated grass at
X 110 m, Z −59 m in the host frame. A lighting or art change can reload
without changing the saved gameplay support.

The [lake example](../../tests/terrain_play_cases.gd) places adjacent
grass and rock at 316 m and a bed at 310 m with water at 313 m.
The northern part keeps surface swimming. The southern part uses
`depth-enabled`. These use separate stable pool references. A supported
bridge above either column stays dry. For a crossing edit, see
`terrain-seams` in the garden fixture. It splits a 334 m stone pad across
four pixels and assigns distinct priorities to overlapping 25.6 m blends.
If another floor loses its flat dry stencil, inspect the reported
samples and contributing field sources, reduce the margin or move
the rectangle and restart. Do not enlarge the door's travel extent.
