# Privateer’s Hold player clothing samples, 2026-12-20

The stock female Breton Explorer received Tights (`dfu-item-213`, grey) in
the default visit and a Brassiere (`dfu-item-182`, aquamarine) with Alternate
Random Enemy Selection enabled. Both were random items in the second of
eight piles in fixture order, with `female-human`, archive 237 and style 0.
Neither visit rolled clothing on an enemy.

## Coverage

[The fixture](../../../main_project/tests/ph_loot_samples.gd) reads CHAR
at readiness and checks actual ITEM custody. In each visit all 42 residents
matched the [earlier sample](PH-LOOT-SAMPLES-2026-12-20.md) on class, coins,
arrows, starting gear and random category counts, total records and equipped
counts. Outfit items inherited the Explorer’s body. Fixed bow supplies and
ordinary weapon and armor rolls retained their authored body.

To exercise positive clothing selections for every source, isolated ITEM
diagnostics used PCG32 stream 54 and the same published stock profiles.
Across eight playable races and both genders per source, all 48 cases
matched the expected [DFU body and stock mapping](../../../main_project/content/items/LOOT_PROVENANCE.md#player-armor-and-clothing),
child pool ID, record identity and selected template.

| Source | Level-one seed | Female template | Male template |
| --- | ---: | ---: | ---: |
| Pile N and Orc A | 32 | 191 | 179 |
| Skeleton H | 3 | 199 | 178 |

Missing appearance, unknown race and unknown gender each returned
`invalid_loot_appearance` on those same selections. The 16,000 isolated
samples over eight profiles, levels 1 and 10 and seeds 0–999 returned
identical aggregate distributions to the earlier run. No live draws, item
allocations, assignment facts or pending work remained from diagnostics.

Separate singleton grants exercised real generation, collection insertion,
inventory projection, equipment bindings and decoded icons for all 35 female
and 41 male templates. ITEM previews and AV reads covered all 99 human
styles per gender (99 female and 97 male source records) and style 0 on
each template for Elf, Argonian and Khajiit bodies. All icons had visible
pixels. All ten dyes yielded distinct images for each human Short Shirt
tested (`dfu-item-202` and `dfu-item-165`, style 0).

## Entry and assignment cost

One matched pair per visit on Windows Godot 4.7.2 `ed1daf0bf`, headless,
60 FPS ceiling, classic source, clock 0, 32 zero seed bytes, default then
alternate. Times in milliseconds use the earlier provider and ITEM
assignment boundaries. The meter records IDs after timing each assignment
and before NPC equipment is added. Body assertions run after entry.

| Visit | Calls / random records | Entry | Preparation within entry | Total assignment | Per random record | Peak call |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Default | 28 / 41 | 3,107.431 → 3,153.446 | 1,777.828 → 1,770.845 | 58.530 → 62.395 | 1.428 → 1.522 | 6.094 → 6.813 |
| Alternate | 31 / 56 | 3,450.406 → 3,368.518 | 1,824.866 → 1,782.255 | 80.456 → 76.472 | 1.437 → 1.366 | 7.425 → 7.128 |

The same five-record Skeleton and six-record Warrior remained the peaks,
both without clothing. The two matched clothing piles took 2.492 → 2.578
and 2.238 → 2.329 ms. Later pile outcomes can shift when the template
changes because ITEM skips draws for single choices, including styles.
Pile gold changed from 264 to 315 and 225 to 238. Alternate pile three
changed from clothing to armor. Single comparisons with different contents
cannot isolate a timing trend or the cost of appearance resolution alone.

## Reproduction

Use [the launcher](../../../main_project/tools/review_loot_assignment.ps1)
with the switches below. Exact roots under `main_project/tests/.runs/`
retain fixture, source identities, logs and results at HEAD `80b8568`
with working edits. The new `loot.json` SHA-256 was
`4970a1fe94ecc9f7c5096ddebff90648841a47085e028ac731427ac4121e65e6`.

| Selector | Passed | Root |
| --- | ---: | --- |
| Earlier `-Headless -Samples` | 255 | `loot-assignment-e9b7e37baee6422696b263b5c5dca84e` |
| `-Headless -Clothing` | 984 | `loot-assignment-041521a9e4d54df5af9813046398cdd7` |
| `-Headless -Samples` | 376 | `loot-assignment-aae51154a380434c9684da4b3d76b65a` |

Both new children exited 0 with only the existing Windows root certificate
store diagnostic on stderr. The launcher compacted their disposable storage
and both retained archive hashes checked out. These checks cover stock
construction and isolated selections. They do not establish override,
rendered interaction, equip, SAVE, comprehensive or export qualification.
