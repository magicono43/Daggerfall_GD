# Custom spell icon packs

Install this as a normal folder or packaged mod. Original/classic assets remain
read-only. A pack can contain more than69 icons; its per-icon stable IDs are
independent of display order, atlas position, pack label and package load order.

Example folder:

```text
Mods/Arcana/
  mod.json
  exports.json
  icons.json
  arcana.png
```

`mod.json`:

```json
{
  "manifest_version": 1,
  "id": "example.arcana",
  "name": "Arcana spell symbols",
  "version": "1.0.0",
  "capabilities": ["data.media-v1", "data.spell-icon-pack-v1"],
  "content": ["exports.json", "icons.json"]
}
```

`exports.json` uses the existing media export contract:

```json
{
  "domain": "media.assets", "path": "exports", "operation": "add",
  "entries": [{"id": "atlas", "value": {
    "schema": "media-declarations-v1", "kind": "export", "type": "image",
    "file": "arcana.png", "profile": "png-v1"
  }}]
}
```

`icons.json` defines three stable symbols in a three-column atlas. For example,
`arcana.png` could be96×32 pixels with three32×32 cells. Transparent padding is
part of the authored PNG. Higher resolutions retain the same grid contract.

```json
{
  "domain": "ui.spell-icons", "path": "packs", "operation": "add",
  "entries": [{"id": "example.arcana", "value": {
    "schema": "spell-icon-pack-v1",
    "label": "Arcana symbols", "order": 20,
    "atlas": {"provider": "example.arcana", "key": "atlas"},
    "columns": 3, "rows": 1,
    "icons": [
      {"id": "healing-sun", "label": "Healing sun", "cell": [0, 0]},
      {"id": "ember", "label": "Ember", "cell": [1, 0]},
      {"id": "ward", "label": "Protective ward", "cell": [2, 0]}
    ],
    "provenance": {"source": "Your artwork and license information"}
  }}]
}
```

The picker lists Classic plus custom packs, ordered by `order` ascending and then
stable pack ID. An icon array supplies its display order. Only the current page
of78 icons is realized. Pack labels and icon labels are literal DATA strings;
normal patches can replace them. Shared picker captions use the `spellbook` text
collection (`labels.classic_icons`, `labels.previous_icons`, `labels.next_icons`,
`labels.missing_icon`, plus the existing picker captions).

Use `patch` for existing pack fields and `replace` for a complete resource
replacement. An `icons` array patch replaces that complete array; it is not an
ordinal merge. Dependent packages run after their providers. Captured loose
`Overrides/` contributions win afterward and remain frozen until restart. An
atlas export may reference another declared package or captured `@loose` export.

Keep pack and icon IDs stable after release. Renaming labels, reordering arrays
or moving a stable icon to another cell does not change a saved selection.
`classic` is reserved; the existing `spellbook.icons` media target still replaces
the69 classic cells. Custom packs add independent IDs, not additional classic
integer ordinals.

Validation rejects duplicate icon IDs within one pack, malformed identities,
out-of-grid cells, missing/wrong-type exports, and image dimensions that do not
divide into integral square cells. Columns/rows and per-pack icon arrays use
bounded integer/container admission (up to65,536 entries, subject to the shared
DATA/JSON limits). Different packs can use the same local icon ID. Square cells
may contain non-square art with transparent padding.

MAGIC's `set_icon(exact_intent, expected_icon, new_icon)` accepts a classic integer
or `{"pack":"example.arcana","icon":"healing-sun"}`. New custom selections
must exist in the current published pack index. `null` restores the spell's
resolved default. The request and browse projections are detached. Changes affect
only current learned-entry appearance and book revision; casting settings,
gameplay source revisions, payments and effects are unchanged.

Native knowledge v3 stores that optional current appearance reference. A personal
choice from a missing/removed pack or retired icon remains intact and displays a
disclosed `?`, with no substitute classic icon. Reinstall the ID to recover its
artwork, choose another icon, or use Default. Required spell/effect/provider
compatibility continues through normal native recovery. Native spell definitions
may also use the structured icon value as their default; it remains part of their
existing immutable definition/settings compatibility contract. Pack additions
and personal icon edits do not modify those definitions.

Pack metadata, image realization and picker widgets are presentation. Pack IDs
cannot introduce spell effects or execute scripts. DATA owns the immutable index,
AV realizes each used atlas once and releases it on disposal, MAGIC owns current
personal appearance, and UI owns only the open picker/page/focus state.
