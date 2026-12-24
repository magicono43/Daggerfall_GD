# Authoring discovery

The [installed two-town example](../../tests/exterior_area_cases.gd) creates
the `hamlets` package, a later `limits` package and isolated loose overrides.
None of those places is added to the stock PH floor. The examples below
use the [normal DATA operations](../../scripts/data/GEOGRAPHY_INPUTS.md).
List each JSON file in the package manifest with its domain capability.
An override in `Overrides/` can win a field after package order resolves.
A field such as `data`, `areas` or `buildings` replaces its complete value.
Restart for content changes. Published sessions are locked.

See [Local maps and destination selection](MAPS.md) for the current
map interface, grant visibility, name retention and mod examples.

## Starting knowledge

`data.geography-inputs-v1` can add a site to its own package path. This
example for `atlas` adds two geography records without physical layouts.

```json
{
  "domain":"geography.inputs","path":"packs/atlas","operation":"add",
  "entries":[
    {"id":"harbor","value":{
      "schema":"geography-inputs-v1","kind":"location","mappings":[],
      "data":{"name":"Lantern Harbor","region":"packs/classic#region-17",
        "position":[109,158],"type":0,"dungeon":2,"map_reveal":true,
        "initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false},
        "entry_reveal":"exact",
        "disclosures":{"guide":{"precision":"partial","duration_ms":3600000,"revocable":true}}}
    }},
    {"id":"abbey","value":{
      "schema":"geography-inputs-v1","kind":"location","mappings":[],
      "data":{"name":"Abbey","region":"packs/classic#region-17",
        "position":[109,158],"type":0,"dungeon":2,"map_reveal":true,
        "initial_discovery":{"value":false,"policy":"authored-v1","classic_behavior_verified":false},
        "entry_reveal":"none"}
    }}
  ]
}
```

Set `initial_discovery.value` to true for a permanent mark on a **new**
character. Existing characters retain their own starting sites even when
defaults change or other locations are installed. Keep the original
package, domain, path and record ID. Changing a position or display name
does not change that identity. Membership is separate from knowledge.

For the [pinned external source](PROVENANCE.md), `MapsFile.cs` reads bit
30 of the location table field and `DFRegion.cs` defines type 12 as a
graveyard. `ContentReader.cs` leaves forgotten graveyards unresolved.
The pinned 17-byte MAPS.BSA rows contain 11,199 set flags among 15,251
locations. Of 774 graveyards, 191 are set and 583 clear. Region 0
`place-00011` (Tombs of Klerd) starts unknown and `place-00091`
(Birker Graveyard) starts known. Use the published flag, with no blanket
type correction or random rediscovery. This preserves the mixed data
and author overrides. The classic executable's interpretation and any
further forgotten-place rules remain unverified. The ordinary opening
supplies PH independently, for 11,200 stock sites. Source data stays
external. DFU 1.1.1 is an MIT-licensed behavior reference. No DFU code,
classic content or replacement geography was added.

## Entry and inspection

An ordinary public town grants permanent exact discovery on committed
entry by default. `entry_reveal` can be `none`, `partial` or `exact`.
The [footprint and optional discovery area](../scenarios/DUNGEON_CROSSINGS.md#town-footprints)
must both admit the final pose. A hidden footprint makes no entry offer.
Use explicit sources for restricted knowledge. This `data.dungeon-crossing-v1`
patch targets the installed west hall and both its doors.

```json
{
  "domain":"world.arrivals","path":"packs/hamlets","operation":"patch",
  "entries":[{"id":"west","value":{"buildings":[
    {"placement":"a","building":"hall","inspect":true,"enter":false,"name":"",
      "disclosures":{"guide":{"precision":"exact","duration_ms":60000,"revocable":true}}}
  ]}}]
}
```

The footprint, placement and linked LOC interior must resolve. Unlisted
buildings on the bounded host default to both triggers enabled and no assigned name. Disable
both for a building requiring explicit authorization. An empty name stays
empty in WORLD. Info shows a localized generic residence in that case.
A discovered building alone never awards parent-site discovery. The two trigger
flags confer no lock, service or alias authority. Optional aliases require
an independently attested exact building disclosure.

Each `disclosures` key names a source at this particular target. The
active owner must independently authorize the character, target, source
and operation. A policy alone issues nothing. Precision is `partial` or
`exact`. `duration_ms` counts committed game milliseconds, with zero for
no deadline. `revocable` allows source withdrawal independently of expiry.
Another grant survives withdrawal. No raw grant API is exposed to mods.
For [geographic settlements](../scenarios/DUNGEON_CROSSINGS.md#geographic-settlements)
each qualified child requires its own explicit access and discovery policy.
Only the live crossing owner can attest entry while releasing the exact
committed endpoint. Loading or closing the popup gives no grant. Current
building policy is resolved from DATA even after the street is unloaded.
Live QUEST and service sources remain pending.

## Inventory maps

For `data.readable-v1` this example uses the two sites above. Use a
dependency on `atlas` when authoring in another package.

```json
{
  "domain":"readables.works","path":"catalog","operation":"patch",
  "entries":[{"id":"map-stock","value":{
    "region":"current","fixed":"","consume":true,
    "include":["packs/atlas#harbor","packs/atlas#abbey"],"hidden":[],
    "weights":{"packs/atlas#harbor":3}
  }}]
}
```

The stock map draws uniformly among eligible sites in the committed
region lacking an effective exact grant. An authored map can name a
specific region. `map_reveal` defaults to true for classic records and
false for authored ones. A map rule can narrow that permission. An
empty `include` admits the region's permitted set. Lists are unique
and disjoint. For a weighted random map, supply an explicit include
list. Unspecified weights are one. Positive integer weights and their
sum must fit the unsigned 32-bit bound. Here the two unknown sites get
probabilities 3/4 and 1/4. Remaining sites renormalize after discovery.
For a fixed map start from the stock rule, set `fixed` to a permitted
ID and omit weights. Set `consume` false for reuse. A map produces an
exact permanent mark and one historical localized notebook entry.
Changing required working map rules may invalidate existing saves.

## Presentation and local retention

Optional loose text in `Overrides/local.csv` can replace the unnamed
fallback and distinguish a lost choice from ordinary exhaustion.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,hud,en,building.unnamed,add,en,false,false,,false,Local dwelling
text-catalog-v1,text-token-v1,reading,en,target.unavailable,add,en,false,false,,false,That destination is unavailable.
```

The existing reading keys `discovery` and `note` each require one
`%map`. Keep `exhausted` distinct. No label can authorize disclosure.
For `data.automap-profile-v1`, an example of a larger dungeon queue is

```json
{
  "domain":"loc.automap","path":"profiles","operation":"patch",
  "entries":[{"id":"default","value":{"retention":{
    "cap":7,"unlimited":false,"discovery_carryover":true,"highlight_carryover":false
  }}}]
}
```

Stock remembers five dungeons. Set `unlimited` true to skip eviction.
[LOC](../../scripts/loc/AUTOMAP.md) retains dormant notes separately
and hides incompatible segments. Interior maps have their own scopes.
See [native SAVE](../../../design_docs/development/SAVE_NATIVE_OWNER_CONTRACT.md)
for compatibility limits.

## Loading a character with missing places

Try the atlas example with a known starting site. Save away from it.
Keep the package enabled with a compatible manifest. Remove just the
optional site from the resource and restart. Resolve any remaining DATA
references before loading. Cancel leaves the original generation alone.
Continuing keeps the original owner keys, starting grant, earned sources,
assignment and personal name but hides unavailable marks. The notebook
keeps its historical wording. Save again and restore the compatible
records. A stable site follows its current name and authorized position.
Expired sources stay expired. Editing still needs exact disclosure of
both the parent site and the building.

A conflicting identity, missing map rule, changed return link, occupied
room, placed property or pile support can still block play. Repair the
inputs and retry the same generation. Keep package order, capabilities
and required policies compatible. Moving a mark never moves a possession.

For a different message, put this in `Overrides/map.csv` before startup.
Use neutral language without revealing hidden places.

```csv
schema,codec,collection,locale,key,operation,base,optional,essential,placeholders,suppress,value
text-catalog-v1,text-token-v1,save-slots,en,load.inactive_map,replace,en,false,false,,false,Your unavailable marks will be kept.
```
