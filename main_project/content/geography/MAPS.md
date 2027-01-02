# Local maps and destination selection

This covers IMP-026 Increments 2 and 3, including TIME-012. See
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

Basic and Detailed both show the normal background on uncovered roads,
water and shorelines. Detail adds landmarks where disclosure permits.
Rain and water depth have no effect on the map palette.

Outdoors, Travel (stock M) opens the full Iliac Bay overview. Click a
region at any time. With the map focused, press Enter during the four
red flashes to open your region, or after them to choose from the list.
I'm At (A) repeats identification in the displayed view. W returns to the
overview. Exit, Back or another M goes back one level.

In a region, toggle the four groups in the legend. Click a pin, use List
(L or I), or enter up to 32 characters in Find (F) and press Enter.
Choose a result if prompted. Wait for two flashes or press Enter to skip
to the question. Escape cancels. Yes opens a quote. Begin is separate.
Right-click centers 2× zoom on the pointer and toggles it off. Hold Shift
to track the pointer while zoomed. Drag or use the arrows to pan.
Home or middle click recenters. Shift+middle click opens the list.
Choose Cautious or Reckless (S), Inns or Camp Out (N).
The wheel toggles a group over its buttons. Check carried gold, trip
cost and travel days (rounded up). T explains why Ship is unavailable.
Press B to begin, including free trips. A known disease or poison requires
Yes. Changed terms require a fresh Begin, even if the days look the same.

E on release or Back closes the quote, including during the brief day
countdown. You can still cancel at zero until departure. Once you leave,
the screen goes black until the destination is ready, then fades in.
Retry continues unfinished work with the fare and time already spent.
Back from a region opens the overview. Repeat M to leave.

In a dungeon or building, Travel leaves you in play and shows
“You cannot travel while indoors.” V still opens the local map.
In Journal (K) or Notebook (J), Show on Map for a destination or region
gives the same notice above the page. Your search and place on the page
stay intact. A known exact building link can still open its town map.

Tab and Shift+Tab step focus, Enter activates, Escape goes back. On the
selected controller X steps focus, the D-pad moves the map or focus,
shoulders zoom, Y inspects, right stick click recenters the regional
map, Confirm activates and Back returns. The
stock pause and live menu setting use the same CORE gates as Automap.
Only independent simulation advances in live mode.

## Indoor notes and connections

In an occupied building or dungeon, explore first and press V. Double-click
a known surface, type a note and press Enter or keypad Enter to save.
Shift+Enter adds a line. Escape cancels. Tab or D-pad up/down reveals
Save, Cancel and, on existing notes, Delete. Controller Confirm saves
from the inline field. Hover over an orange diamond for its
first line. Ctrl-click to inspect or double-click to edit the full text.
Delete in the editor or double right-click the pin to remove it. Middle-click
Exit for all notes here, including text whose surface is forgotten. T from
a building opens its town map. Building labels stay separate.

After a successful teleport, explore both ends. Hover over a purple marker
for the direction and connection. Double-click it to move the map camera
to the other end. Raise the slice if one end is above it. Tab cycles the
beacons and eligible markers. N acts on the selection. On the map, use
controller shoulders to select, Y to inspect and Confirm to act. Forgetting
a dungeon removes its connections. Explore to find old pins and use a
gate again to relearn its direction.

The parchment grows and scrolls for longer notes. Stock accepts up to
500 characters. Correct a rejected draft in place. An existing longer
note stays intact if a mod lowers the limit.

The little dungeon outline points north. Green marks the ordinary start
once the arrival is disclosed. Red shows you and wins on overlap. In
Privateer's Hold the New Game landing differs from that start. The 3D
green beacon still leads to the actual arrival.

Close and reopen V during the same dungeon visit to face the same
direction and refocus on your current position. Top keeps its height.
3D uses the old camera's distance to you, so panning or walking can
change the zoom. Space switches cameras. Right-click the compass to
reset the active view or the grid to reset just its pivot. Leaving or
loading clears both remembered views.

In the following package or a loose patch, add `"entrance_source":"arrival"`
and/or `"dungeon_reopen":"reset"` inside `value` for the earlier behavior.
Defaults are `"start"` and `"refocus"`. Set `"note_style":{"input":"e3df00","caret":"9a8600c8"}`
for editable RGB and caret RGBA. Each of these fields is optional.
The stock `"note_editor":"inline"` shows a prompt and caret. Choose
`"note_editor":"buttons"` to show actions immediately and use Enter for
new lines with explicit Save. The stock `"hover_outline":false` leaves
the compass and button artwork clear under the mouse. Set it to `true`
for the earlier translucent outline. Keyboard and controller navigation
still show focus. The prompt and action names come from `text`.
Supply complete groups when replacing `micromap` (including `enabled`
and `entrance`), `navigation`, `text` or `note_style`. See the
[shipped values](../ui/automap.json). Keep `profiles` and `default` stable.

### Automap package example

In a disposable profile, put this in `Mods/Waymarks/mod.json`.

```json
{
  "manifest_version": 1, "id": "waymarks", "name": "Waymarks", "version": "1.0.0",
  "capabilities": ["data.automap-profile-v1"], "content": ["map.json"]
}
```

Put the following in `Mods/Waymarks/map.json`. Enable Waymarks before
starting the session. This example forgets a dungeon as soon as you
enter another one. Use a separate character for the test.

```json
{
  "domain":"loc.automap", "path":"profiles", "operation":"patch",
  "entries":[{"id":"default","value":{
    "retention":{"cap":1,"unlimited":false,"discovery_carryover":true,"highlight_carryover":false},
    "notes":{"max_chars":12},
    "scan":{"range_m":12,"down_m":3,"interval_s":0.2,"protection_m":0.1},
    "colors":{
      "background":"282c30","current":"ffffff","camera_clear":"314d79","prior":"a6a6a6",
      "player":"ff0000","pivot":"0000ff","entrance":"00ff00","note":"ff8c00",
      "teleporter_in":"37ffd9","teleporter_out":"22bff4","connection":"33f1ac",
      "ink":"f3ef2c","black":"000000","purple":"331a4d","red":"4d1a33"
    }
  }}]
}
```

To compete on just the scan, use this in `Overrides/scan.json`.

```json
{
  "domain":"loc.automap", "path":"profiles", "operation":"patch",
  "entries":[{"id":"default","value":{
    "scan":{"range_m":10,"down_m":3,"interval_s":0.2,"protection_m":0.1}
  }}]
}
```

The loose scan wins at 10 m. The package's green connector, 12-character
edit limit and one-dungeon policy survive. Existing longer text remains
readable. Each supplied top-level field replaces the whole group. Omit
`places` to preserve the outdoor settings. To translate, copy the full
`text` group from [the stock record](../ui/automap.json), including both
`teleporter_in` and `teleporter_out`. Older complete v1 groups without
both labels get stock English. Use six RGB hex digits per color. To remap
N to J copy the complete `keys` group and set `note` to 74. Keep shortcuts
distinct. These files require no script permissions. Only a trusted
package can register a whole indoor view under the
[view contract](../../scripts/loc/AUTOMAP.md#publication-and-customization).
Restart after changing content. A running session keeps its locked publication.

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
* The host owns selection and control routing. The [journal](../../scripts/quest/journal.gd)
  builds a scoped request for the active entry with `map_request(anchor)`.
  `session_shell.open_map_link(owner, request)` requires the current CORE
  provider and matching journal layer, character, ticket, recorded place,
  precision and current WORLD knowledge. Unknown or moved references
  retain their own feedback. An admitted filtered exact link can preview without
  changing the filter. Pin, Find, picker and exact link all use
  [TIME selection](../../scripts/time/destinations.gd). Read `preview()`
  again before consuming the exact identity and current origin. There
  is no commit method on that selection. [TIME](../../scripts/time/fast_travel.gd)
  checks the current opening, actors, access, threats, route, price and
  consent before counting and at handoff. A browsing override cannot
  authorize a trip.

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
    "trip": {"begin": [221, 97, 49, 11]},
    "trip_details": true, "trip_sun_warning": true, "trip_tick_ms": 80,
    "translations": {"default": {"warning": "Road fever may worsen. Continue?"}}
  }}}]
}
```

Put this final file in `Overrides/night.json` outside the package. Only
the inn rate wins here. The detailed quote shows 1,010 minutes and 9 gold
from Gothway Garden to Burgley for cautious walking with inns. The free
reckless camp return takes 943 minutes and uses the new street marker.

```json
{
  "domain": "world.arrivals", "path": "packs/ph", "operation": "patch",
  "entries": [{"id": "entrance", "value": {"travel": {"inn": 9}}}]
}
```

The optional `places` settings are independent. All three flags default
to false. Keep the complete group in each winning patch.

| Field | Effect |
| --- | --- |
| `trip_details` | Add a scrollable breakdown at (49,128), 223×43. Keep trip controls clear of it. |
| `trip_sun_warning` | Ask about foreseeable sunlight exposure for a known vulnerability. A known illness still requires confirmation. Neither choice changes damage or daytime vampire restrictions. |
| `trip_progress` | Show localized departure, committed minutes and arrival preparation on the cover. Failure and interruption messages remain available in either mode. |
| `trip_tick_ms` | Whole milliseconds from 0 to 5000, default 50. The first tick can be immediate. Later ticks wait until the interval has passed. Zero skips the countdown and keeps departure checks. |

For a loose presentation override, add `Overrides/display.json`. This
replaces all of `places`, restoring the classic quote, stock warning policy
and button positions. It changes Begin to H, skips the countdown and
shows progress. Remove the file and restart to restore the package view.
Use the following arrival text only for this Burgley example.

```json
{
  "domain": "loc.automap", "path": "profiles", "operation": "patch",
  "entries": [{"id": "default", "value": {"places": {
    "trip_keys": {"begin": 72}, "trip_progress": true, "trip_tick_ms": 0,
    "translations": {"default": {"preparing": "Entering Burgley..."}}
  }}}]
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

## Placed people package

Copy [mod.json](../../tests/fixtures/InnStaff/mod.json) and
[staff.json](../../tests/fixtures/InnStaff/staff.json) together into
`Mods/InnStaff/` in a disposable profile. Enable `inn.staff` before starting
a session. Optionally put [the loose example](../../tests/fixtures/inn_staff_loose.json)
in `Overrides/placed.json`. It changes both staff images to 184/2 and opens the reading cabinet to nonmembers. Enter First Class Supply Store in Gothway Garden during opening hours.
Both people answer to Éloi. Use Info, then Grab or Talk on each. The clerk
offers the store's Sell route. The assistant offers training. In Burgley
the factionless trainer has a personal service separate from the keeper.
The example contains no transaction code.

In a stock Burgley inn, use Info (3) to identify a person, then Talk (4)
or Grab (2) and click. The keeper offers Room (R), Talk (T), Food & Drinks
(F) and Goodbye (G). Room and Food & Drinks explain availability. Enter
or Escape returns to the same choice. Talk uses that person's conversation.
Goodbye leaves the menu. A patron can talk without offering inn services.
Paying for inns during Fast Travel gives no local booking.
See [tavern customization](../../scripts/mod/README.md#configure-talk).

Use the existing `data.dungeon-crossing-v1` capability to patch
`world.arrivals`, path `packs/ph`, entry `entrance`, field `placed`. Patches
merge the dictionaries `slots`, `banks`, `regions` and `merchants` by key.
Each supplied slot field replaces that field, including a complete array,
successor map or service. Nested service attributes are supplied together.
Use distinct package-qualified keys. A later unrelated field leaves earlier
values and diagnostic attribution intact. Content is locked during play.

* Supply `room` in order as site, layout, block occurrence, building and
  interior instance. Use the resolved local `record` as anchor. Omit
  `extra` to dress, move or rename that original. Only one override may
  claim it. Use `extra: true` and explicit poses to add a distinct person.
  Door aliases use the same room. A physical copy needs its own assignment.
* List `poses` as one to sixteen [x, y, z] offsets in room metres from the
  imported foot. The default is the original foot. Required records have
  priority over optional records, then existing records over additions,
  then stable keys. Set `required` false for optional absence if no spot
  is usable. Missing source guards and failed image loads still fail.
  Use a classic [archive, record] pair or a declared image export with
  `provider`, `key` and `type` set to `image` for `art`. Exports use
  `data.media-v1` and the normal media loader.
* Set `name` for an explicit public name, or choose a `bank` for a
  generated name on a source with a classic address. Fixed individual
  factions supply their own name unless overridden. Use a regional
  `regions` mapping or the stock regional selection. Each custom bank
  needs nonempty `male` and `female` part lists. Each part contains
  alternative strings. `surname` may be an empty array. `join` separates
  the assembled given and family names. Bank edits affect new names.
* Use `presence` for [inclusive opening hour, exclusive closing hour]
  and `conditions` to specify individual exclusions from `ownership`,
  `faction`, `quest` and `permission`. Ownership and guild-house membership
  still apply independently. Service closing alone does not hide the clerk.
  Use `dialogue` for ordinary speech eligibility and `faction` for a
  numeric role, including 0 for none. A role grants no membership.
* A `service` requires a stable `id`, an `owner` of `establishment` or
  `actor`, and one `capability` from `sell`, `sell-repair`, `bank`, `inn`,
  `guild`, `train` or `dialogue`. Set `hours` to `building`, `guild`,
  `always` or a daily hour pair. List allowed rooms in `contexts`,
  including this room. A context allows operation there and does not
  move a person. List `original` and any authorized `successors` keys
  in `providers`. An actor-owned service accepts only its original.
  The example's deputy can serve the store, the visitor cannot.
  A substitution needs an explicit owner request. The definitions alone
  cannot replace a person or authorize a transfer of property.
* The stock role table maps merchant social group and building type to
  capabilities. `guilds` lists service faction IDs. Explicit assignments
  take precedence. The `npc-visible` policy in
  [interactions.json](../move/interactions.json) controls placed reach
  and actions. Supply its whole `placed` object when changing the mapping.
  [HUD text](../text/hud.csv) uses `placed.*` keys and a plain name token.
  Keep the normal unavailable route where a service owner is pending.

See [native compatibility](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#placed-people)
and [the exercised example](../../../design_docs/development/evidence/IMP-027-2-PLACED-PEOPLE-2026-12-23.md).
Restart the session after an edit. Preserve source and actor keys, authorized
successors, service identity and any currently assigned pose. Incompatible
saves are rejected. No script permission or new package capability is implied.

## Furniture and name banks

The same [InnStaff example](../../tests/fixtures/InnStaff/staff.json)
changes two matching 41805 cabinets at the shop door. With the loose
override enabled, use **4** and click the farther one to read `book-0`.
The nearer drawer remains private without verified ownership. A package
cannot grant membership, a deed, permission to take or a completed sale.

In `placed.banks`, replace each named definition as a unit. The
`pattern` ID identifies that bank's ordered multipart pattern. Omit it
for `multipart`. Use a stable local ID like `single` and describe the
actual parts in data. Never put code in this field. For example,

```json
{
  "packs/inn.staff#family": {
    "pattern": "two-parts",
    "male": [["Ra’"], ["zirr", "shan"]],
    "female": [["Élo"], ["ïse"]],
    "surname": [],
    "join": " "
  }
}
```

The empty surname consumes no draw or separator. Alternatives preserve
spaces and punctuation. Each selected part needs at least one nonblank
choice, up to eight parts per group and 64 characters per choice.
The join is at most eight characters. Placed results must fit 256
characters. Character entry has its own 31-grapheme check. Preview
through `data/name_banks.gd` with `preview(id, bank, seed, gender)`,
where 0 selects male and 1 female. Inspect `ok`, `kind`, `pattern` and
`name`. Use `placed.regions` to map a published region reference to
the new ID or choose `bank` on a slot. A slot selection wins over
the region. Street packages have their own purpose-specific mappings.
Use the existing weighted sets and patterns in `char.identity` for
creation and `char.biography.race_contexts` for biography.

Patch `placed.fixtures` by qualified local key. Supply the five-element
`room` above, a unique source `record`, the exact `model` (classic
number or a typed model export matching the authored record), and `role`.
The [shipped table](../scenarios/ph_crossing.json) checks type 3
shelf offsets first, then household groups and offsets. Other decoration
has no action. An explicit role wins. Later patches merge by field.
Changing role clears earlier role-specific fields, so include the new
role's required fields together. A six-digit RGB `tint` can change
independently on mesh fixtures. For example, add the following sibling
to the loose example's `fixtures` dictionary to reskin the drawer.

```json
"packs/inn.staff#drawer": {"tint":"a0d8ff"}
```

| Role | Additional fields and behavior |
| --- | --- |
| `reading` | `work` must resolve in `readables.works` under `catalog`. `members` requires a boolean. |
| `shop` | `stock` names a local stock source, scoped to this fixture and establishment. The room must allow shops. |
| `private`, `storage` | `container` is a local custody designation. Only `storage` can be enabled by a deed owner. |
| `decoration` | No additional fields. The original geometry still blocks the ray. |

Keep ID, occurrence, source record and container designation across
appearance edits. A missing, reclassified or reassigned drawer can
block load even when the player is outside. Restore the compatible
package and restart to recover. See [furniture custody](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md#occupied-furniture).
Set defaults on `move.interactions` in `profiles/ordinary`. Replace
`fixtures` as a unit, and set `private_prompt` separately. Optional
`hud` catalog entries `fixture.prompt`, `fixture.members`, `fixture.closed`,
`fixture.unavailable` and `fixture.` followed by the interactive role
override these strings using the selected locale. Restart after edits.

## Outdoor civilian package

[Install Night Streets](../../tests/fixtures/NightStreets/mod.json) by placing
that manifest and [people.json](../../tests/fixtures/NightStreets/people.json)
together in `Mods/NightStreets/` under a disposable mod profile. Enable
`night.streets` and load a fresh game with the classic files available.
Optionally copy [the competing loose file](../../tests/fixtures/night_streets_loose.json)
to `Overrides/street.json`. Apply content changes before opening a session.
Check Gothway Garden at 13:30. The example deliberately moves regional dawn
to 14:00 and enables pedestrians at night. It changes the shared regional
light schedule too. Omit the `travel` field to keep normal daylight hours.

The example uses the existing `data.dungeon-crossing-v1` capability,
`world.arrivals`, path `packs/ph`, patch entry `entrance`, field
`civilians`. Use the equivalent crossing for another supported exterior.
Conflicting profiles for one exterior are rejected. The package sets a
13-person ceiling and 1 m/s. The loose file wins only the ceiling (8) and
pace (1.8 m/s). Expect a mix of watch and ordinary roles, with the same
regional name, and a different ordinary sprite and portrait than stock.
Fewer can appear while safe hidden positions are unavailable.

| Setting | Stock and supported input |
| --- | --- |
| `day`, `night` | Booleans, true and false. Use [the travel schedule](#fast-travel-package) for dawn and dusk. Eligibility follows settled daylight, independent of city lights. |
| `density`, `cap` | Integers 0–256. Multiply density (24) by whole-town block count divided by 16, rounded down and clamped to 1–4. Apply the ceiling (96), then subtract current death vacancies with a floor of zero. |
| `building_return`, `town_return` | Both true. Turn either off to keep reservations across that kind of return. With both off, reservations stay with the town across saves. No clock reset. |
| `visibility`, `distance` | Metres. Require behind or solid occlusion within 120 (0–512). Prefer retirement beyond 150 (4–512), still subject to visibility and holds. Admission samples nearby loaded streets up to the distance limit. |
| `pace`, `approach`, `threat` | 1.3 m/s (0.1–5), 2.5 m (0–12), 18 m (0–120). The player must also meet the calm approach conditions. |
| `street`, `forward`, `turn` | Percentages 0–100. Stock 80, 90, 2.5. Street preference is independent. A turn takes precedence over continuing forward on the same roll. A blocked direction never grants movement. |
| `retry`, `failures` | Wait 0.5 simulation seconds (0.1–30). After 5 failures (integer 1–100) request safe retirement. Held or visible actors may recover. |
| `roles`, `ordinary`, `watch` | Ordered weights for ordinary/watch [31,1], ordinary male/female [1,1], watch male/female [1,0]. The watch uses a shared armored sprite and outfit 0. No combat or arrest authority. |
| `outfits`, `faces` | Four ordinary outfit weights and 24 portrait offsets, respectively. All stock weights equal. |
| `ancestry` | Optional dictionary of weights keyed by Breton, Nord or Redguard. Otherwise the settlement's climate selects a supported appearance. Independent of weather table edits. |
| `places` | Dictionary keyed by geographic location ID. Per-place settings win over host settings. Nested tables (`regions`, `banks`, `looks`, `places`) cannot be placed inside a place. |

Use nonnegative integer weights up to 1,000,000 per entry with a positive
total. Partial patches preserve unrelated fields. Weights replace a whole
selector. `places` merges by site and setting. `regions`, `banks` and
`looks` merge by key, replacing a complete mapping or bank at that key.

### Street names and portraits

1. Choose a regional `regions` mapping by stable region ID. Without one,
   the classic region table selects Breton or Redguard. For additional
   regions without an explicit mapping the chosen ancestry supplies the
   bank. These mappings serve outdoor pedestrians only. Character names,
   building names and existing indoor people have their own consumers.
2. A mapping can select the stock biography inputs `Breton`, `Redguard`,
   `Nord` or a stable `packs/<package-id>#<bank-id>` declared in `banks`.
   Use your own package ID for new banks. For each of `male`, `female`,
   `surname`, supply an ordered array of components. Each component is
   a nonempty array of words. The game chooses one word per component
   and concatenates them in order. Use `surname: []` for a single name.
   `join` separates the two parts only when a surname exists. Each part
   supports up to eight components, each word up to 64 characters and
   the join up to eight. Unicode, punctuation and duplicate names are valid.
   To repeat the reload case, patch the complete example bank with
   `"female": [["Léa"]]` in a new loose file. Existing Zoë d'Arcy
   assignments survive. New people use the revised spelling.
3. Map `looks` by ancestry, sex and zero-based outfit, for example
   `"Breton-female-0": {"archive": 455, "portrait": 24}`.
   Choose a world archive and portrait base from the same ancestry
   and sex row below. Each pair is the stock archive/base for that
   outfit. The face offset is added to the base. Watch archive 399
   is reserved. These are references into the player's classic files.
   Packages contain no classic art.

| Ancestry and sex | 0 | 1 | 2 | 3 |
| --- | --- | --- | --- | --- |
| Breton male | 385/192 | 386/216 | 391/288 | 394/240 |
| Breton female | 453/72 | 454/72 | 455/24 | 456/72 |
| Redguard male | 381/336 | 382/312 | 383/336 | 384/312 |
| Redguard female | 395/144 | 396/144 | 397/120 | 398/96 |
| Nord male | 387/240 | 388/264 | 389/168 | 390/192 |
| Nord female | 392/72 | 393/0 | 451/48 | 452/0 |

[Validated defaults and selection](../../scripts/data/civilian_policy.gd)
and [verification](../../../design_docs/development/evidence/IMP-027-1-OUTDOOR-CIVILIANS-2026-12-23.md)
describe the supported inputs. Names are settled data. Activation feedback
still uses the existing interaction text and HUD catalog. No new script
capability or global callback grants access to actors, placement or outcomes.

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
    "allow_indoor_browsing":true,
    "colors":{"shop":"d49336","pin":"ffdd42"},
    "symbols":{"pin":"diamond"}, "keys":{"detail":66},
    "translations":{"default":{"town":"Villes","travel_indoors":"Vous ne pouvez pas voyager à l’intérieur."}},
    "components":{"fr":{"First Class":"Première classe"}}
  }}}]
}
```

The optional `places` field replaces the preceding group. Omitted settings
inherit the [stock table and validation](../../scripts/data/place_map_profile.gd).
The example enables indoor inspection for Travel and authorized links.
`allow_indoor_browsing` accepts a JSON boolean only and defaults to false.
To restore denial, copy this envelope to `Overrides/indoor.json` and
change the boolean to false. Repeat any other settings you want to keep.
`translations` selects the locale, then its language, then `default`.
Missing keys use stock text. `travel_indoors` supplies both refusal
surfaces and the separate indoor departure reason. The [HUD route](../../scripts/ui/GAMEPLAY_HUD.md#notices-and-message-classification)
is `travel.indoors`. Restart after changing the content profile.

Each playtest AF setting is independent. Set any subset in the winning
`loc.automap` patch. This example restores the extra top controls, opens
in the current region, enables pointer borders on both maps, disables
pin outlines, flashes cyan every 300 ms and swaps Find with I'm At.

```json
{
  "domain": "loc.automap", "path": "profiles", "operation": "patch",
  "entries": [{"id": "default", "value": {"places": {
    "region_first": true, "extra_controls": true, "pointer_borders": true,
    "outlines": false, "identify_ms": 300, "colors": {"identify": "00ffff"},
    "region": {"find": [3,186,45,11], "at": [3,175,45,11]}
  }}}]
}
```

These four booleans default to false, false, false and true respectively.
`identify_ms` accepts integers from 100 through 5000 per lit or dark phase
(default 500). Without `colors.identify` the map reads FMAP_PAL slot 244.
The winning `places` replaces the entire previous field. Omitted options
use stock defaults. Set `scope` to `world` separately to enable cross-region
Find, including on the overview. Entry and search never grant knowledge.
Translate `travel_question` and `travel_target` (keep `{place}`) separately.

To tint streets in both views, use this alternative `maps.json` with
the Crossroads manifest above. Include any other desired `places` options
in this same field. Installed and loose patches replace the whole field.

```json
{
  "domain": "loc.automap", "path": "profiles", "operation": "patch",
  "entries": [{"id":"default","value":{"places":{
    "layers":{"roads":true},
    "colors":{"ground":"26344a","road":"19cdd2","shop":"d49336"}
  }}}]
}
```

Omitting `layers.roads` is equivalent to `false`, even with a road color
or record list. No road textures are built. Stock ground, road and shop
colors are `534a3c`, `776950` and `be5518`. With roads enabled, the default
`places.road_records` is `[46,47,55]` (straight, dirt corner, grass corner).
Supply 1–64 distinct integers from 0 through 63. For the former look use
`"places":{"layers":{"roads":true},"road_records":[4,19,20,21,22]}`.
That also tints shallow water. The 16×16 ground lookup ignores rotation
and flip bits. The 64×64 structure raster above it uses the full byte.
For example, structure 4 remains a shop. These settings only affect the
built-in renderer, including recovery from a refusing trusted view.

The stock table defines allowed color slots (six hex digits), symbols (square, diamond,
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

## Continuing a saved visit

Use Info on the door, V to open the town map and N on the selected
building to set a personal label. In the shop, V shows your room and
T shows its parent. Save with the maps closed. On loading, the room
note stays on its original surface. Clear the label outside to read the
retained sign. [Outdoor drops](../items/OUTDOOR_DROPS.md) keep aging
while the player is inside.

For missing places, see [discovery recovery](DISCOVERY.md#loading-a-character-with-missing-places).
Both ends of an earned connection still require disclosure. The
[local note and direction rules](../../scripts/loc/AUTOMAP.md) apply
independently of site recovery.
