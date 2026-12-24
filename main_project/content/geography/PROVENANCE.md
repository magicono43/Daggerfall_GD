# Geographic baseline provenance

**M3 travel.** The [weather rows](../../scripts/data/travel_policy.gd)
adapt the pinned DFU 1.1.1 `WeatherTable.json` under the
[MIT notice](DFU_LICENSE.txt). The classic user edition supplies the
two PAK maps and `TRAV0I04.IMG` at runtime. The extra Gothway Garden
street approach is project-authored from the existing east road.
See [the comparison and corrections](../../../design_docs/development/evidence/IMP-059-FAST-TRAVEL-2026-12-23.md).

`profile.json` is project-authored identity/mapping metadata for the observed
`C:/Games/Daggerfall/arena2` installation, inventoried 2026-11-22. It does not
redistribute MAPS.BSA, WOODS.WLD, CLIMATE.PAK or POLITIC.PAK. Exact lengths/hashes,
counts, independent pins and discovery flag counts are recorded in
`tests/geography_source_observation.json`. No claim of original-release
authenticity is made. Required classic data stays external and read-only.

Region names and climate labels/encoding evidence derive from read-only DFU
1.1.1 Release snapshot `reference_material/daggerfall-unity-1.1.1-cve-2025`,
`Assets/Scripts/API/{MapsFile,WoodsFile,PakFile,DFLocation,DFRegion}.cs` and
`Utility/ContentReader.cs`. DFU is Copyright (C) 2009–2023 Daggerfall Workshop,
MIT licensed; its license is included as `DFU_LICENSE.txt` and explicitly
exported/read from the PCK. The exact snapshot commit is unavailable. Independent
GDScript readers implement documented formats; no procedural terrain sampler,
Unity scale, default climate fallback or source mutation is adopted.

Source choice follows PROJECT-DATA-D01: external classic geographic content with
DFU's region labels and checked format/alignment evidence gives a coherent,
moddable baseline. No packaged geographic correction is required to publish this
profile. Discovery uses raw source flags as a replaceable creation default.
The [graveyard observations](DISCOVERY.md#starting-knowledge) record the
unverified classic interpretation. The POLITIC unused
71-byte creator attribution is recognized exactly and has no gameplay effect.
All sample and climate overrides remain authoritative after baseline resolution.

IDs were assigned once and frozen in this versioned profile. Rerunning
`tools/observe_geography.py` verifies the same selected edition; it refuses to
rewrite a changed profile. Future editions need curated explicit mappings,
not renumbering by source order, name or position. Profile edits require updating
the pinned hash and independent fixture evidence deliberately.

## PH discovery maps, 2026-12-20

The original mappings and source flags are unchanged. The published
`geography.inputs` adapter derives a sorted list of eligible location IDs
per region from winning definitions. This follows DFU 1.1.1
`Assets/Scripts/Internal/PlayerGPS.cs` for initially known locations.
The implementation keeps the stable site key so adjacent or overlapping
locations retain independent disclosure.

A location's optional boolean `data.map_reveal` permits or denies discovery
by this source. Classic sites default to permitted and new authored sites
default to denied. WORLD excludes effective exact grants for this particular
character, including their starting set. Changing a default cannot exclude
an older character's unknown target. A map can restrict the candidates
further through `region`, `hidden`, `include` and `fixed`.
The `map-sites` point query exposes only regional IDs. WORLD checks current
character marks, authorizes the selected site and resolves the required name
and position. An uncommitted or rejected candidate cannot publish its index.
The [PH reading example](../../../design_docs/development/evidence/PH-SPECIAL-READING-2026-12-20.md)
shows how a new same-pixel site opts in. A map grant neither loads an
unrelated layout nor marks local automap cells.
