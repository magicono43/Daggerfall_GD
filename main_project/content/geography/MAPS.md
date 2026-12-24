# Local maps and destination selection

This is the IMP-026 Increment 2 interface, including TIME-012. See
[discovery](DISCOVERY.md), [street definitions](../scenarios/DUNGEON_CROSSINGS.md#geographic-settlements),
[the indoor automap](../../scripts/loc/AUTOMAP.md) and
[native saves](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#placed-names-and-personal-labels).

## Player route

Open Automap (stock V) on a street. Pan with arrows or drag, turn with
Q/E or right drag, zoom with the wheel or +/− and recenter with Home or
the compass. D changes detail. Click a known building or use Inspect (I)
to choose one. Use Label (N), enter literal text and Save or press Enter.
Escape cancels a draft. Clear forgets only the personal text. Towns (T)
lists known local-map candidates. Its Region and Find controls work while
away. A known place without usable geometry can still lack a local map.
Inside a building, V opens the existing interior map. Town Map (T with
stock controls) shows the parent. Back returns to the interior camera.
In the wilderness the town picker gives access to remote settlements.

Travel (stock M) opens the current region. Use World (W) for the overview,
click a region or use List (L). Click a pin, use List or Find (F), or
choose a row with the focus controls. Toggle the four groups in the legend.
Right-click toggles 2× zoom. Shift and pointer move the zoomed window.
I'm At (A) returns to the current region. A known destination opens a
preview. From a safe street, select an exact place in another cell to
see a quote. Choose Cautious or Reckless (S), Inns or Camp Out (N).
The wheel toggles a group over its buttons. B begins, including free
trips. Read the precise minutes, carried coin, charges and risk lines
below the classic panel. Scroll if needed. A warning requires Yes.
T explains the unavailable ship option. E on release or Back closes
the child. Back from a region opens the overview. Repeat M to leave.

Tab and Shift+Tab step focus, Enter activates, Escape goes back. On the
selected controller X steps focus, the D-pad moves the map or focus,
shoulders zoom, Y inspects, Confirm activates and Back returns. The
stock pause and live menu setting use the same CORE gates as Automap.
Only independent simulation advances in live mode.

## Winning inputs and lifetime

* DATA publishes region membership separately from the narrower map-item
  pool. The lookup is keyed by full geographic identity. A location or
  region may add `data.map_text`, e.g.
  `{"fr":{"name":"Les Jardins","aliases":["Jardins"]}}`.
  Match the active locale, language, then `default`. The unchanged source
  name is the final fallback. Geography patches replace their full
  affected field. Preserve source receipts and required layout joins.
* WORLD supplies disclosed rows to TIME. Only exact sites have searchable
  names, aliases, pixels or hits. Current partial clues authorize a region
  only. The current set includes saved defaults and effective grants.
  A building grant cannot promote a site. A local shape can be anonymous.
  Disable both building triggers for restricted structures. Until exact
  disclosure, the raster for that placement withholds all structure
  pixels because classic pixels have no per-building ownership attribute.
  The ground layer stays independent. The same block in another placement
  has independent authorization.
* With the current character, site, layout, placement and building, the
  first successful Info, entry or attested exact source assigns the name.
  Repeated entrances use that assignment. A string `name` is literal,
  including the empty string. `{"source":"classic-seed"}` uses effective
  access metadata and opts into the classic name override. The bundled
  `previous` string serves only the earlier street fingerprint. It is
  never a display fallback. Generated streets use MAPS metadata joined to
  each placed RMB. An exact `disclosures` policy on a building may also
  set a literal `alias` and boolean `quest`. Sorted active sources break
  alias ties. Personal labels take priority over aliases, then the
  retained assignment. A for-sale display remains separate. Info uses
  the underlying assignment or the localized unnamed fallback.
* The time owner keeps an index only for this opening and content ticket.
  Stock queries use the selected region. Search runs on submission.
  Exact text ranks before prefixes. Near matching considers substrings,
  then bigram similarity for queries of at least three characters.
  `ranking: similarity` also orders fuzzy matches by score. Display name
  and stable identity break ties. The result cap is 1–256, stock 64.
  The manual list is paged. Hidden rows never contribute to the cap.
  Neither camera state nor this index belongs in SAVE.
* The host owns selection and control routing. A journal provider can call
  `session_shell.open_map_link(owner, request)` with `session`, `character`,
  full `site` and `precision` (partial or exact). The current CORE provider
  must attest the request through `authorizes_map_link`. WORLD knowledge
  is still required. A filtered exact reference can be previewed without
  changing the filter. Pin, Find, picker and exact link all use
  [TIME selection](../../scripts/time/destinations.gd). Read `preview()`
  again before consuming the exact identity and current origin. There
  is no commit method on that selection. [TIME](../../scripts/time/fast_travel.gd)
  checks the current opening, actors, access, threats, route, price and
  consent again on Begin. Real journal integration remains open.

## Fast Travel package

These are the inputs used by the [playable mod check](../../tests/fast_travel_cases.gd).
Use an isolated user profile. Create `Mods/Roads/mod.json`, enable Roads
and publish on a fresh start. Place the other three files beside it.

```json
{
  "manifest_version": 1,
  "id": "roads",
  "name": "Roads",
  "version": "1.0.0",
  "capabilities": ["data.dungeon-crossing-v1", "data.automap-profile-v1"],
  "content": ["roads.json", "garden.json", "messages.json"]
}
```

In `roads.json` patch the host route. The wait is outdoors at the last
cell. It adds elapsed minutes and exposure without adding lodging slots.

```json
{
  "domain": "world.arrivals", "path": "packs/ph", "operation": "patch",
  "entries": [{"id": "entrance", "value": {"travel": {
    "foot": 200, "inn": 7, "wait": 850,
    "recovery": ["health", "fatigue"],
    "weather": {"Woodlands": {"winter": {"Snow": 1}}}
  }}}]
}
```

In `garden.json` replace the ordered approach list. The coordinates are
in the settlement's local metres. A travel marker must project to the
selected cell and land in its footprint. Authored bounds, support, live
collision and required street readiness still apply.

```json
{
  "domain": "world.arrivals", "path": "packs/classic", "operation": "patch",
  "entries": [{"id": "gothway", "value": {"markers": [
    {"id": "garden-road", "position": [407, 0.91, -58.575], "yaw": -90}
  ]}}]
}
```

In `messages.json` bind Begin to physical G and replace the fallback
warning. Use locale keys instead of `default` for individual languages.

```json
{
  "domain": "loc.automap", "path": "profiles", "operation": "patch",
  "entries": [{"id": "default", "value": {"places": {
    "trip_keys": {"begin": 71},
    "translations": {"default": {"warning": "Road fever may worsen. Continue?"}}
  }}}]
}
```

Put this final file in `Overrides/night.json` outside the package. Only
the inn rate wins here. The stock controls show 1,010 minutes and 9 gold
from Gothway Garden to Burgley for cautious walking with inns. The free
reckless camp return takes 943 minutes and uses the new street marker.

```json
{
  "domain": "world.arrivals", "path": "packs/ph", "operation": "patch",
  "entries": [{"id": "entrance", "value": {"travel": {"inn": 9}}}]
}
```

See [policy fields and bounds](../../scripts/data/travel_policy.gd).
Foot, horse and cart factors use 256 as unity. Terrain values are
subtracted from 512. Camp applies to each step before cumulative reckless
halving. The optional `rounding` policy uses `floor` (stock) or `ceil` at
those same integer divisions. Horse, cart and ship estimates
give authors no player transport rights. `camp_allowed`, `inn_allowed`
and `closed` (full site IDs) can restrict options. `recovery` lists
eligible cautious pools. CHAR and MAGIC retain final authority.

`groups` maps a geographic climate category to a weather group separately
from `terrain`. A weather patch replaces a season's whole weight table.
New groups require winter, spring, summer and fall. Use nonnegative
integers with a positive sum. `schedules` accepts region IDs or `default`
with optional `@winter` etc. Each row has four whole hours for dawn,
dusk, light activation and light deactivation. Region with season wins
over region alone, then seasonal default and default. Stock is
`[6,18,17,8]`. Keep the same winning content for a supported reload.

The classic art target is `maps.travel`. Patch non-overlapping `places.trip`
rectangles and distinct `places.trip_keys` in the [map profile](../../scripts/data/place_map_profile.gd).
Preserve format markers such as `{minutes}`, `{place}`, `{slots}` and `{gold}`.
A replacement map view still delegates trip setup to the host child.
No view, localization, installed data or restricted script may approve
payment, grant knowledge or advance the clock.

## Example package

The installed manifest uses the existing DATA operations.

```json
{
  "manifest_version": 1, "id": "crossroads", "name": "Crossroads", "version": "1.0.0",
  "capabilities": ["data.dungeon-crossing-v1", "data.automap-profile-v1"],
  "content": ["rules.json", "maps.json"]
}
```

Use this as `Mods/Crossroads/rules.json`.

```json
{
  "domain": "world.arrivals", "path": "packs/ph", "operation": "patch",
  "entries": [{"id":"entrance","value":{"building_rules":{"overrides":{
    "place-04329/placement-00000/building-0010":{"name":"Burgley Exchange","locked":true}
  }}}}]
}
```

In `Overrides/market.json` use the same envelope with only
`{"name":"Burgley Mercantile"}` at that address. The installed lock
survives. Try a fresh first disclosure to see the new assignment.
An established name stays with the building across compatible bank edits.

Use this as `Mods/Crossroads/maps.json`.

```json
{
  "domain": "loc.automap", "path": "profiles", "operation": "patch",
  "entries": [{"id":"default","value":{"places":{
    "scope":"world", "matching":"prefix", "limit":8,
    "colors":{"shop":"d49336","pin":"ffdd42"},
    "symbols":{"pin":"diamond"}, "keys":{"detail":66},
    "translations":{"default":{"town":"Villes"}},
    "components":{"fr":{"First Class":"Première classe"}}
  }}}]
}
```

The optional `places` field replaces the preceding group. Omitted settings
inherit the [stock table and validation](../../scripts/data/place_map_profile.gd).
It defines allowed color slots (six hex digits), symbols (square, diamond,
ring or cross), layers, logical town/region control rectangles, physical
key codes and unique non-overlapping targets. Filters map numeric type
strings to towns, homes, temples or dungeons. Scope is region or world,
matching is exact, prefix or near, ranking is prefix or similarity.
Translate UI keys and type labels in `translations`. Retain template
markers. Use `components` for retained name pieces. Translation never
looks up a new position in a bank or changes a literal personal label.

The [building policy](../../scripts/data/classic_building_policy.gd)
supports complete replacement banks and per-type suffix and access
patches. Optional `building_rules.recipes` accepts type-keyed `patterns`,
region-keyed `cultures` (Breton or Redguard) and `rulers`, site-keyed
`palaces` and `temples` mapping temple faction codes to published DFU
display faction numbers. Supply complete recipe groups. Expansion uses
%cn for the settlement, %rt for the regional title and %ef for the
proprietor. Unresolved required bindings are errors. No live FACT or
QUEST service is inferred by selecting a bank.

## Trusted rendering

`stock.place-maps` uses the AMAP frame and compass, `maps.legend`,
`maps.overview`, `maps.border`, `maps.find`, `maps.enabled`,
`maps.disabled`, directional arrows and `maps.region-NN-page` targets.
See [source selectors](../../scripts/data/map_sheets.gd). Replacement
images must use the same logical coordinates as the classic picker and
FMAP offsets. Missing art never authorizes a synthetic location.

Use `stage_automap_view(package, version, factory)` before publication.
The selected enabled package/version must match. A standard zero-argument
method on a retained RefCounted returns a fresh detached Control. Set
`places.view` to that package ID. The Control declares these methods.

```gdscript
func capabilities() -> Dictionary:
	return {"contract":"place-map-view-v1","targets":["town","region","world"]}

func display(model: Dictionary) -> bool:
	scene = model
	queue_redraw()
	return true
```

Define the view's own `scene` and `_draw()`. Use the detached `mode`,
`viewport`, `transform`, `detail`, `map`, `marker`, `selected`,
`region`, `sheet`, `page`, `pins`, `dots`, `filters` and `title`.
The host owns the frame, hit testing, input, child windows and selection.
Returning false offers built-in recovery for this opening. The renderer
receives no owner capabilities. Trusted engine code still has the
existing trust boundary. No package script is loaded by path, and
restricted scripts gain no new access. The indoor `automap-view-v1`
contract is unchanged. See the [isolated integration fixture](../../tests/map_mod_cases.gd)
for a deliberately refusing provider and competing changes.
