# Modding a dungeon entrance

The [outdoor player drop rule](../items/OUTDOOR_DROPS.md) independently
controls the exterior lifetime. It counts committed game time through
both sides of the crossing. See the example for the 60-minute package
and 30-minute loose override.

PH-21 adds paired, named passages through the locked DATA domain
`world.arrivals`. The stock record is [packs/ph#entrance](ph_crossing.json).
It connects [two layouts](ph_geometry_layout.json) at
`packs/classic#place-04310`. Original classic data remains read-only.
DFU 1.1.1 supplies the reference interpretation under its
[MIT license](../layouts/DFU_LICENSE.txt). Persistent state and
the reset rules follow the [project decisions](../../../design_docs/design/systems/LOC/LOC-013.md).

## Bounded exterior areas

WORLD projects the dry host and physical area bounds into the
[terrain cell](../../scripts/world/TERRAIN.md). A town's
presence rectangle controls membership independently. Use explicit
[terrain edits](../geography/TERRAIN.md) for a raised approach, pavement,
water or road exclusions. Check the whole support grid of every affected
host. Crossing and native placement require actual geometry. Only a
qualified, whole, single dry RMB on a paired route can open its
perimeter onto installed terrain. The original floor and authored
entrance bounds remain authoritative. Isolated hosts stay bounded.

Under `world.arrivals`, the additional `exterior-area-v1` schema uses
the same ordered package capability and stable `packs/<package>#<record>`
identities. A package may add records in its own namespace. Patches
replace whole fields. Loose additions use `packs/loose`. The following
original example works on the existing dry PH host without a town or any
new classic files. Enable the package before publication.

`Mods/boundary/mod.json`

```json
{
  "manifest_version": 1, "id": "boundary", "name": "Boundary stone",
  "version": "1.0.0", "capabilities": ["data.dungeon-crossing-v1"],
  "content": ["stone.json"]
}
```

`Mods/boundary/stone.json`

```json
{
  "domain": "world.arrivals", "path": "packs/boundary", "operation": "add",
  "entries": [{
    "id": "stone",
    "value": {
      "schema": "exterior-area-v1", "kind": "feature",
      "host": "packs/ph#exterior", "center": [58.5, 1, -63.6],
      "size": [2, 2, 2], "tint": [0.63, 0.55, 0.45],
      "provenance": {"source": "Original dry masonry example"}
    }
  }]
}
```

An optional later `Overrides/stone.json` can change just this occurrence.

```json
{
  "domain": "world.arrivals", "path": "packs/boundary", "operation": "patch",
  "entries": [{"id": "stone", "value": {"size": [1.5, 2, 1.5]}}]
}
```

Each record requires a nonempty provenance object, a host layout and one
explicit kind. Axes are east, up and south in **authored host metres**,
before WORLD translation. The zone is bounded by a real dry RMB floor
and its LOC fence. At PH the inclusive bounds are (0, −2, −102.4) to
(102.4, 32, 0). A centre and full size specify an axis-aligned box.
All components must be finite within ±8192 m. Dimensions are at least
0.05 m. The full box must fit the host.

* `feature` adds a solid box, with an optional RGB `tint` from 0 to 1.
  The example uses the default. AV supplies original pixel masonry and
  the selected world material preset. No geography record is inferred.
* `frame` anchors a dry host without a paired door. Supply `site` matching
  the layout's geographic location and `tile_origin` as two integer southwest
  tile coordinates from 0 to 127. Omit centre and size. The 6.4 m tile
  conversion must keep the entire extent inside the declared map pixel.
  A paired host already has its anchor. A frame grants no travel action.
* `town` supplies its own distinct geographic `site` in the host pixel,
  an authored RMB `layout` at that site, the box and a nonempty ordered
  `markers` array. Each marker has a unique stable `id`, a capsule centre
  `position` inside the box and `yaw` in degrees from −180 to 180.
  For example, `{"id":"square","position":[50,0.91,-56],"yaw":90}`.
  The first is the default, subsequent entries are ordered backups.
  Placement translates the child layout by centre X/Z and preserves
  its authored floor datum. Centre Y bounds geometry only. The measured
  collision and [door links](../../scripts/loc/LOCATION_DOORWAYS.md)
  must qualify. Active triggers, actor or loot records requiring missing
  owners, arbitrary terrain, interior transfer and special axes of travel
  are outside this static profile.

The [two-town installer](../../tests/exterior_area_cases.gd) is a runnable
example with additional `data.geography-inputs-v1` and `data.layout-inputs-v1`
capabilities. It builds two guarded occurrences from the
[authored hall fixture](../../tests/location_doorway_cases.gd) and patches
west's ordered markers in `Overrides/hamlets.json`. Source model
guards use the player's pinned classic edition. No artwork is redistributed.
Changing effective area, site, host or referenced block content invalidates
an incompatible native generation. See [WORLD requests and lifetime](../../scripts/world/ARRIVALS.md#bounded-exterior-residency).

## Town footprints

In the [Twin Falls fixture](../../tests/exterior_area_cases.gd), enable
`hamlets` followed by `limits`. This complete loose contribution to
`Overrides/hamlets.json` demonstrates a west edge and three independent
policy rectangles. Preserve any marker edits in the same override.

```json
{
  "domain": "world.arrivals", "path": "packs/hamlets", "operation": "patch",
  "entries": [{
    "id": "west",
    "value": {
      "footprint": {"bounds": [35, -95, 64, -45], "priority": 0, "hidden": false},
      "areas": {
        "law": [35, -95, 65.5, -45],
        "ambience": [35, -95, 62, -45],
        "discovery": [36, -94, 63, -46]
      }
    }
  }]
}
```

* Coordinates are horizontal host metres before origin translation,
  in the order minimum X, minimum Z, maximum X, maximum Z. Positive X
  points east and negative Z north. Include the minimum edges, exclude
  the maxima. Height does not select a town. Both dimensions must be
  finite, at least 0.05 m, and wholly on the prepared floor.
* The 8 m cells shortlist candidates. Compare scalar endpoints at MOVE
  precision. At a translated boundary the earlier of direct and
  translated float32 roundings belongs to the positive side. No margin
  or camera offset applies. The same host can supply both sides of a
  pixel seam where supported. The single-pixel production guard remains.
* Omit `footprint` for a legacy occurrence without ordinary membership.
  Preparation distance, collision box, marker, doorway and feature
  overlap never imply presence. Keep all applicable sites. Highest
  integer priority (−32768 through 32767) wins a single lookup.
  Overlapping rectangles of equal priority fail publication. Distinct
  display names are optional. Site identities must be distinct.
* Optional `areas` replaces the entire policy object. Each listed
  rectangle applies only to its named policy. A public town offers
  discovery on entry to the intersection with its discovery rectangle,
  defaulting to the full footprint. A hidden one makes no automatic
  offer. Status reveals a hidden name only from current authorized
  knowledge. A current, committed arrival applies the site's
  [discovery policy](../geography/DISCOVERY.md). A read or detached
  offer cannot award a mark. Towns with a footprint can also declare
  the optional `buildings` array against their linked RMB layout.
* Effective footprint and area edits participate in the required
  host version. Restore the original providers to load an incompatible
  generation. The prepared definitions stay locked for a live session.

## Change the landing and abandoned drops

New Game with **Start In Dungeon** off uses the same published
`world.arrivals` / `packs/ph#entrance` as a real exit. Keep this address,
site, both layouts, guarded planes and paired return consistent. Door
names can change together. The stock outward distance is 0.40 m.
[WoodlandGate](../../tests/ph_crossing_mods.gd) renames both sides and
sets 0.80 m. Its loose landing patch wins at 1.20 m. Missing pairs block
publication. Changed required route versions block reload. Restore the
matching inputs and restart to recover a slot. No spawn callback or
readiness override is provided.

For a text pack, add English keys `creation.start_in_dungeon` and
`creation.start_in_dungeon_info` in the `settings` collection, then supply
translations. The setting itself remains the profile boolean
`creation/start_in_dungeon`. Starting gear and spells come from
`session.scenarios` / `catalog#privateers-hold-grants`. Patch a complete
career row and use existing validated item and spell definitions. A later
gold patch cannot repair a broken career reference.

An installed mod declares capability `data.dungeon-crossing-v1` and lists
its JSON contribution in the manifest's `content` array. For example,
put these files in a new package under the active storage root's `Mods/`
and enable it before entering the main menu.

`mod.json`

```json
{
  "manifest_version": 1,
  "id": "woodland.example",
  "name": "Woodland approach",
  "version": "1.0.0",
  "capabilities": ["data.dungeon-crossing-v1"],
  "content": ["entrance.json"]
}
```

`entrance.json`

```json
{
  "domain": "world.arrivals",
  "path": "packs/ph",
  "operation": "patch",
  "entries": [{
    "id": "entrance",
    "value": {
      "outside_offset": [-0.8485281, 0, 0.8485281],
      "retention": {"keep_abandoned_drops": true}
    }
  }]
}
```

The same contribution works as `Overrides/landing.json`. This loose
override is used in the [maintained example](../../tests/ph_crossing_mods.gd).
It places the player 1.2 m out along the PH door normal and keeps ordinary
drops in the dungeon when the player returns. Stock uses 0.40 m and clears
ordinary abandoned dungeon drops. Neither choice deletes protected items or
changes the disposition of outdoor drops.

`patch` replaces each supplied top-level field in full. A later loose
file can replace only the offset while keeping the installed policy.
`replace` supplies the whole resource and retains every existing ID.
`add` uses `packs/<package-id>` or `packs/loose` for loose additions.
The origin identity survives replacement. The registry records winners
per field and locks one validated combination at menu publication.
Restart to change sources. Keep the same required content when loading
a save. Route versions include provider/file/version provenance, the full
crossing value and the selected geographic, layout, Start and endpoint
block identities and values. This conservative compatibility check also detects
presentation-only edits to a crossing record.

## Pair new doors

Use [the stock JSON](ph_crossing.json) as a complete schema example.
A new layout requires `data.layout-inputs-v1`. Add a new geographic
location under `data.geography-inputs-v1` if needed. Sites can share a
pixel, including the pixel already containing PH.

1. Give the crossing a stable ID. Set `site`, `dungeon`, `exterior` to
   exact path and ID references. Both layouts must have that site.
   Choose a `doorway` unique within the site and the corresponding
   `arrival` route ID. Keep the route ID unique within both layouts,
   including any building entrances. A `doorway` is separate from the
   crossing record ID. The current visit provider retains one dormant
   visit. Connect as many doors as needed between the same pair of
   layouts. These explicit pairs retain their own exterior layouts.
   [Automatic classic dungeons](#automatic-classic-dungeons) use the
   streamed terrain host, consuming the previous pending reset only when
   the next dungeon visit commits.
2. In the dungeon's `arrivals`, name a route of kind `doorway` with that
   exact arrival ID and doorway. Use an explicit `dungeon-start` landing,
   `selection: "authored-order"` and no backups. Its return ID is the
   doorway, and its site, layout, placement and record must match the
   exterior. Multiple entrances can share one landing. A Start landing
   can specify a validated sole-based MOVE placement policy, including
   local corrections tried in order after the exact pose.
3. Each `exit` and `entrance` declares a distinct static plane. Supply
   occurrence transform, block, placement, local record, source plane
   number and the guard for the effective record transform, payload and
   model. Use lowercase SHA-256 and an empty payload digest for authored
   blocks. Classic blocks use their exact payload hash. Inspect the
   [source qualification](../../../design_docs/development/evidence/PH-21-DOORWAY-GEOMETRY-2026-12-20.md)
   for PH. DATA checks declarations, site and return joins, placement,
   source payload and ambiguity. LOC verifies the effective record, model
   and actual static surface at preparation. A mismatch cannot silently
   turn into a different door.
4. Give the exterior a dry actor environment and placement policy. The
   present provider supports a rectangular extent covered by an
   axis-aligned RMB floor. The optional `nature_archive` and
   `nature_border` select the scenery and distant border. Broader
   layouts need their own qualified WORLD preparation provider.
   Use `outside_offset` in horizontal layout metres, with zero Y,
   length above 0.001 m through 2 m, on the outward side. MOVE checks
   capsule support, sweep and clearance at the selected threshold.
5. Specify `tile_origin` in east/north tile units from the pixel's
   southwest corner. All passages into a shared exterior agree on this
   value. All passages into a shared dungeon agree on ordinary drop
   retention. Keep the bounded extent inside one prepared pixel.
6. Set `fade.first`, `fade.exit` and `fade.enter` in seconds from 0 to
   10, with a nonempty localized `blocked` refusal up to 512 characters.
   Existing `move.interactions` policy `profiles#ordinary` supplies
   `reach.door` and `feedback.far`. Include provenance for your values.
7. Supply the associated mechanism admission and any required population,
   treasure, resource and session bindings. A new arrival alone does
   not grant a scenario, campaign entry, quest support or executable code.

[The alternate site fixture](../../tests/ph_neighbor_crossing.gd) builds
an actual installed package, including the layout pair, mechanism declaration
and scenario replacement. It reuses the five original blocks, creates
separate site and doorway identities and changes the RMB occurrence name
and geographic origin. It uses the normal passage API with delayed readiness.
The smaller [neighbor definitions](../../tests/ph_crossing_mods.gd) exercise
two doors per site and lookup growth only. They do not claim playable
multi-block exteriors.

## Position and publication

[WORLD](../../scripts/world/arrival_routes.gd) looks up
`resolve(site, doorway, "enter"|"exit")` by exact site and doorway.
Only assembly and preflight need the side-specific `for_layout` list,
sorted by stable doorway ID. [DATA](../../scripts/data/dungeon_crossings.gd)
prepares the two indexes once for a valid final candidate, discards them on
failure or replacement and exposes detached results through the active
content ticket. No visit, operation, player or collision handle is cached.

The conversion `world-rmb-pixel-metres-v1` uses the
[layout frame](../../scripts/data/layout_geometry_frame.gd) scale of 0.025 m
per classic layout unit. DFU `RMBLayout` uses 256 units per tile. There are
128 tiles per pixel, so its width is 819.2 m. DFU `TerrainHelper` and
`DFLocation.HasCustomLocationPosition()` supply the [72,55] tile origin
for a one-block CUST location. The initial pixel is the effective
[geographic definition](../../scripts/data/GEOGRAPHY_INPUTS.md).
Subtract the active translation from MOVE's local pose. Add local X to
6.4 times the tile X to get east metres. Add local Z to 819.2 minus
6.4 times the tile Y to get south metres. Use floor division by the
pixel width to derive pixel changes and retain the remainder as the
continuous offset from the northwest corner. Height is relative to the
prepared datum. Indoors, report the geographic site origin regardless of
MOVE's pose. Native exterior restore verifies the inverse and placement
against ready geometry. A change of origin alone has zero geographic
effect. Crossing a pixel edge requires both banks and their current
link. The [terrain contract](../../scripts/world/TERRAIN.md#physical-publication)
also defines closed tangencies, four-way corners and the physical tolerances.

## Floating origin

[Stock policy](origin.json) supplies `world.origin`, path `policy`, stable
ID `active`, schema `world-origin-v1`. The installed manifest capability
is `data.world-origin-v1`. Put this minimal patch in a declared package
content file or in the selected profile's `Overrides/origin.json`.

```json
{
  "domain": "world.origin",
  "path": "policy",
  "operation": "patch",
  "entries": [{"id": "active", "value": {"horizontal_m": 96, "vertical_m": 48}}]
}
```

`horizontal_m` is radial XZ distance, 0.5 through 256 metres inclusive.
`vertical_m` is absolute Y, 0.5 through 128 metres inclusive. Stock uses
256 and 128. Both must be finite numbers. A complete replacement must keep
the ID, schema and nonempty string `provenance`. The ordinary ordered MOD
intake applies installed packages followed by captured loose files. Patch
only the keys you own. DATA retains winners per field and locks the published
ticket. A changed distance first affects a new publication and never moves
a saved position in preflight. A changed anchor or missing required coverage
can invalidate a save. Restore the matching definitions to recover it.

WORLD corrects each due axis group to the nearest quarter metre in one
operation. Large interiors use the same policy. Very low settings increase
transform work and are useful for local testing. Mods cannot raise the fixed
512 m radial or 256 m vertical safety limits, bypass capsules or change the
conversion, authorization, settlement or timing. No script hook is needed.

See [the DATA checks](../../../design_docs/development/evidence/PH-21-ARRIVAL-DATA-2026-12-20.md)
and [the PH-21 delivery record](../../../design_docs/development/evidence/PH-21-CROSSING.md)
for the crossing lifecycle, verification and remaining gates.

## Geographic settlements

[Local maps and building names](../geography/MAPS.md) use the
published southwest origin, placed RMB order and doorway identities
below. A generated access policy no longer generates a label when the
block streams. LOC assigns a seeded or literal sign at first exact
disclosure. The stock Gothway east shop uses the MAPS seed 2609. A
fresh English assignment reads “First Class Supply Store”.

### Automatic classic sites

With `classic_locations` enabled on the host, an original MAPS site with
published geographic and classic layout records is eligible for streaming.
No per-town arrival record is needed. For the exterior, DATA resolves
the selected RMB records and uses the original block order, tile origin
and climate. For each building, LOC requires an actual placed exterior
door and a corresponding interior exit before entry. Source NPCs and
doors need their winning resources. A discovered portal describes the
structural connection. The destination becomes usable once LOC and WORLD
qualify its geometry and visit.

Use [the scoped patch example](../../../design_docs/development/evidence/M3-AUTOMATIC-LOCATIONS-2026-12-23.md#replaceable-defaults-and-source-limits)
to change access, names or discovery. The keys under
`building_rules.overrides` are slash-separated local classic site,
placement and building IDs. These are source identities, independent of
encounter order. Supply `open` and `close` together in local hours.
The interval includes opening time and excludes closing time. Type and
occurrence patches merge fields by key, with later loose fields winning.
Missing access or unsupported action owners cannot be supplied by a
display string. To change the geometry, replace the effective DATA layout
or block and qualify its guards. An explicit area owns its footprint.
A declared building and its links take precedence over generated ones.
Setting the switch to false keeps explicit areas and disables automatic
coverage on that host.

### Authored settlements

A separate authored street needs three winning records. See the complete
[layout](gothway_layout.json), [settlement](settlements.json) and the
[installed author example](../../tests/settlement_cases.gd) in `install`.
The latter writes a real profile-local `Mods/Crossroads` package for
`town-mod`. It has no script capability. Its three content files use
`add`, path `packs/crossroads`, id `market`, with these domains and
manifest capabilities.

| File | Domain | Capability | Purpose |
| --- | --- | --- | --- |
| sites.json | geography.inputs | data.geography-inputs-v1 | Location, pixel [109,159], region 17, initially unknown |
| layouts.json | layout.inputs | data.layout-inputs-v1 | Authored layout referencing the guarded classic GENRAM00 block |
| areas.json | world.arrivals | data.dungeon-crossing-v1 | Dry host, origin, approaches, access, feedback, fade and discovery policy |

The geographic site and layout have independent full references, both
`packs/crossroads#market` in this example. Reuse the physical host
`packs/ph#exterior`. A pixel query gives candidates. Physical membership
requires the projected point in a winning footprint. Multiple sites may
share a pixel with distinct dry beds. Keep a terrain sample (25.6 m) clear
of each pixel edge and avoid overlapping beds, height and water edits.
Use a distinct placed identity for each instance even on a shared template.

- `tile_origin` is the southwest corner in 6.4 m tiles east and north
  within the pixel. Align to four tiles. Pixel rows increase south. Local
  X increases east, Y up and Z south. Each RMB spans 16 tiles (102.4 m).
  The example uses [100,40], east of the 4 × 3 stock grid at [32,40].
  Its block has grid index zero, identity placement transform and keeps
  the stable occurrence id `placement-00003`. Order blocks west to east
  then south to north. Supply a filled, rectangular grid, up to 8 × 8.
- Copy only the fourth guarded block into the one-block grid. Remove the
  unrelated model 162 guard. Preserve the real block SHA-256, building
  parent, model SHA-256, plane, record and flat guards. Classic transforms
  use 0.025 m units and a 2048-unit turn. Check the complete payload
  before using a correction. An authored block uses an empty payload
  guard where allowed. A model or actor mismatch leaves the unit
  unavailable. Reusing the source requires the player's compatible files.
- The building is `building-0014`. Keep interior `general-store`,
  landing record 657, source flat 199/8, facing [0,0,-1], and the
  guarded 25 mm sill. The east-facing exterior plane 8 of record 640
  pairs with interior plane 0 of record 648 through `shop-east`.
  `outside_offset` [1.1,0,0] is in metres from the exterior door.
  A second independent exit needs a distinct matched exterior. An
  entry-only alias explicitly names its canonical return. Omitted doors
  remain solid under `unlinked = unavailable`.
- Use [98,0.91,-58.575] for the example's ordered approach. X and Z
  are metres from the grid origin. Y is capsule-centre height above
  current dry terrain. Yaw is in degrees. A general arrival still needs
  WORLD authorization, local limits, live geometry and MOVE clearance.
  These are inputs for later travel providers.
- The authored layout uses RMB metadata directly. It has type 9,
  quality 3, seed 0 and faction 0. Its declared public hours are
  [6,23), except `suns-rest`. Keep physical lock, permission,
  opening hours, Info and successful-entry grant flags independent.
  Closure and refusal grant no entry. Generic schedules, property
  exceptions, lockpicking of these surfaces, AI and services have no
  provider here. The appearance guard on occupant 661 is required.

`town-loose` puts a competing `patch` in `Overrides/market.json` for
`buildings`, and `Overrides/room.json` for layout `data`. Both must
supply the full affected field. The displayed name becomes Wayside
Trading Post and the same exit now uses 1.45 m. The English example
also adds this row to `Overrides/wayside.csv` using the
[HUD catalog](../text/hud.csv) header.

```csv
text-catalog-v1,text-token-v1,hud,en,building.quality.270,add,en,false,false,,false,The shelves are freshly stocked.
```

Use `hud` keys `building.closed` (retain %d1 and %d2),
`building.locked`, `building.unavailable`, `building.quality.<record>`
and `building.name.<area-id>.<door-id>`. A locale may override the
presentation independently of the assigned discovery name. Normal
catalog fallback precedes the quality TEXT.RSC record. Avoid unrelated
keys in a shared catalog. Publish anew after file changes. A changed
required spatial binding can disqualify a save even when its knowledge
identities still exist. Restore the matching content to resume it.

The building's optional `lighting` object replaces all three room values.
Ambient energy defaults to 0.86 (0.05–1), camera light energy to 0.5
(0–3) and range to 5 metres (2–20). The Wayside override sets
`{"ambient":0.8,"energy":0.4,"range":5.5}`. Dungeon light profiles
and the exterior sky keep their own bindings.

## Automatic classic dungeons

With `classic_locations` enabled, the stock `entrance` record supplies
`dungeon_rules`. No per-site scene, spawn coordinates or door list is
needed. The exterior occurrence and plane identify the return gate even
when two gates share a Start marker. Stock Privateer's Hold retains its
explicit opening, ordinary entrance and reviewed corrections.

For example, install the following contribution with capability
`data.dungeon-crossing-v1` or place it in the loose Overrides directory.

```json
{
  "domain": "world.arrivals",
  "path": "packs/ph",
  "operation": "patch",
  "entries": [{
    "id": "entrance",
    "value": {
      "dungeon_rules": {
        "sites": {
          "packs/classic#place-04311": {
            "profile": "classic-dungeon-1",
            "outside_distance": 1.8,
            "actions": {
              "placement-00006/record-00165": {"kind":24,"damage":5,"trigger":1},
              "placement-00006/record-00307": {"kind":9,"spell":7},
              "placement-00006/record-00138": {
                "kind":30,
                "flag":42,
                "when":{"flag":42,"set":false},
                "text":"How many keys open all six doors?",
                "answers":["one","1"]
              }
            }
          }
        }
      }
    }
  }]
}
```

This selects the orc stronghold profile at Castle Masterwing. A later
patch to just `outside_distance` at the same site keeps that profile.
Distance is measured in metres from the actual exterior face. Valid
values range from 0.5 to 4. The supported site fields are `profile`,
`outside_distance`, `doors` (LOC profile), `actions` and `treasure`
(player-level ITEM loot profile). Global `profiles` and `fixed` dictionaries patch
one original numeric dungeon type or mobile ID at a time. Values are
NPC population or archetype IDs, respectively. See the [stock rules](ph_crossing.json)
and [encounter profiles](../npc/classic_dungeons.json).

### Action overrides

Keys identify a **placement and record within that site**. Use the exact
occurrence shown in the LOC binding diagnostics. Another copy of the
same block has its own actions. A later loose patch with just
`{"damage":7}` at the first key changes the health multiplier from five
to seven and keeps trigger 1. Fields merge within an occurrence. Use
the same capability as above. The merged `kind` must match the source
code. The example replaces the spell with Wizard's Fire and requires an
answer at the existing six-door control. It preserves all six source links.
The example asks the question while flag 42 is clear. A correct answer
sets the flag and releases the six doors. Approaching the same switch
after a save and reload leaves it inactive. These are character-wide
classic story flags. Choose an appropriate index for your content or
leave both fields out.

| Field | Meaning |
| --- | --- |
| `trigger` | 0 linked only, 1 walk on, 2 or 6 direct, 3 walk into, 5 weapon strike, 8 direct/strike/walk into, 9 direct/walk into, 10 door |
| `damage` | Integer 0–255. Action 21 uses the lower range parameter with a minimum of one. Actions 22–25 multiply by player level. Action 28 drains that many magicka points with a minimum of one. |
| `flag` | Classic story index 0–63. Action 31 otherwise uses the original index. Actions 12 and 30 may explicitly set one on success. The value persists with the character. |
| `when` | A non-door control may require one classic story flag and its boolean state. LOC checks the linked segment before executing it. A question starts a new segment after a correct answer. |
| `motion_axis` | Optional for an exceptional-axis model of kind 1 or 8. Supply both the exact original `raw` byte (7–255) and `use` (1–6). Source identity, resources, links and motion limits are still checked. |
| `spell` | Action 9 only. Use the original spell index, 0–255, with a unique winning MAGIC mapping. The caster level is the player's level. |
| `text` | Replace a message (11), question (12) or door warning (99), or explicitly supply dialogue (29). Up to 2048 characters. Without a patch the HUD translation key is `dungeon.action.<TEXT.RSC number>`, then the original text. |
| `answers` | Replace the list on a question, or supply together with `text` for a linked activate control (30). Use 1–64 nonempty strings of at most 20 characters. The comparison ignores case and leading/trailing input spaces. |

At `packs/classic#place-04467` the occurrence `placement-00009/record-00317`
has raw axis 10 in the reviewed data. The example override
`{"kind":8,"motion_axis":{"raw":10,"use":4}}` requests a rotation
about Godot negative Y for that input. This illustrates a mod choice.
It does not establish intended movement in classic.
Translation and rotation use their respective classic axis conventions.
The raw record remains available to diagnostics. In the absence of an
override a missing dialogue handler produces no message. A lock action
on scenery does not change a nearby door. Either can still have a valid
successor.

Changing a source kind, removing a required link, or targeting an
unresolved action rejects the override when preparing that layout.
Unknown classic codes cannot be enabled through this patch. Replacing
a block with an authored one requires explicit owner bindings.
A site `doors` profile keeps automatic actions. A full
`loc.mechanisms` layout declaration takes ownership of the mechanism
list, including which actions are executable.

### Trapdoor and frame contacts

A moving panel can intersect its original frame. Under `dungeon_rules`,
`rotation_contacts` maps a stable RDB block ID to an array of contact
groups. See [the W0000002.RDB example](ph_crossing.json). The source is
a rotating model. Each of its one to sixteen peers must be fixed scenery
in the same block. Each entry includes a block-local record key, the
canonical decoded record SHA-256 and the ARCH3D model payload SHA-256.
The loader expands matching pairs for each placement independently.
Editing either record or mesh restores ordinary collision for that
pair. The frame remains solid to actors. This cannot waive collision
for a translation, moving peer, whole compound body or actor.

A newer package or loose patch replaces the array for each named block.
To clear the shipped exception, patch the `packs/ph#entrance` value
with the following fields.

```json
{"dungeon_rules":{"rotation_contacts":{"packs/classic#block-1018":[]}}}
```

A changed mechanism binding requires a compatible save generation.
See [action and enemy evidence](../../../design_docs/development/evidence/M3-DUNGEON-MECHANICS-2026-12-23.md).

The effective layout and block winners remain authoritative. When
patching `layout.inputs`, preserve the complete classic source data field
and its mapping. Explicit assembly, context, arrivals, treasure and
population declarations take precedence over generated defaults. Keep
the original gate and Start bindings or supply a complete authored pair
for a changed route. A `loc.mechanisms` layout admission overrides generated
door behaviour. For door relationships, an explicit assembly replaces
automatic pair selection and the stock border rule. Empty outer edges
of original B blocks retain their solid, visible leaf. For example, when
the signed west cell is absent, an unlinked door on that western edge
cannot open into the void. Explicit door overrides can select such a
leaf. Known linked controls can only dispatch a complete supported path.
A missing or incompatible required reference prevents
use of that binding. Republish after editing. Restore with compatible
winners, placements, marker identities and actor definitions.

See [the implementation evidence](../../../design_docs/development/evidence/M3-AUTOMATIC-DUNGEONS-2026-12-23.md)
for source coverage, limits and remaining gameplay owners.
