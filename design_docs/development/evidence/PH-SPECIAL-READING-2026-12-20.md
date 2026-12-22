# PH-14 books, maps and readable paper, 2026-12-20

**2026-12-22 follow-up.** The [notebook and book Info checks](PH-22-PRESENTATION-POLISH-2026-12-22.md)
cover transparent torn edges and the selected edition's title and author.
The stock border repair below now matches the alpha-corrected pixels.

This is the reading portion of the [special loot assignment](../handoffs/PH-14-PH-27-SPECIAL-LOOT-AND-ITEM-USE-PROMPT.md).
Its boundaries are [ITEM-016](../../design/systems/ITEM/ITEM-016.md),
[DATA-018](../../design/systems/DATA/DATA-018.md),
[UI-014](../../design/systems/UI/UI-014.md),
[WORLD-014](../../design/systems/WORLD/WORLD-014.md),
[UI-016](../../design/systems/UI/UI-016.md) and
[ITEM-017](../../design/systems/ITEM/ITEM-017.md).

## Inputs and differences

The pinned DFU 1.1.1 release supplies MIT-licensed mappings, policy and English
interface strings. The [inventory provenance](../../../main_project/content/items/PROVENANCE.md)
retains the license notice. Original text, images, fonts and audio remain in the
player's external installation. No copies of the books ship in the project.

* `Assets/Resources/books.txt` has SHA-256
  `fc7cc31254346bb5eee466b4cbb784ca47202659399d0e3319d22b9fa8b8c951`.
  Compare `Game/Items/ItemHelper.GetRandomBookID`, `ItemBuilder.CreateRandomBook`,
  `Game/LocalizedBook` and `API/BookFile` below DFU's `Assets/Scripts`.
  Of 92 entries, IDs 0–9, 20–22, 25–89 and 100–111 are eligible here.
  IDs 112 and 113 depend on LiftedCurse, absent from the PH state.
  The explicit `special-bk` pool samples the 90 eligible identities directly.
  This eliminates DFU's repeated attempts and fallback bias. Additional works
  require an explicit construction profile and loot membership.
* Template 277 uses two cover styles at 209.2–3. Each work's initial price
  comes from the first little-endian word of its original header and the
  low 15 bits after the classic multiply, add and right shift by 16.
  The value is `300 + result % 501`. All 90 values are checked against the
  external files. Prices and variants are gameplay data independent of edition.
  The installed classic texts are the original-language fallback.
  The classic source check validates header, directory and controls, then locks
  the bytes. The reader honors actual end-of-page markers because some directory
  offsets fall inside a paragraph. This avoids displaying a suffix twice.
* Template 287 at 209.8 is the discovery map under both source aliases.
  Compare `Internal/PlayerGPS.DiscoverRandomLocation`,
  `Game/UserInterfaceWindows/DaggerfallInventoryWindow`, record 499
  and the read-map and unavailable-book strings. The first announcement
  variant is the replaceable default. The item requires deliberate carried
  Use and remains after exhaustion. The same-pixel test exercises location
  identity rather than DFU's pixel-based discovery.
* The two recipe Info dialogs show the paper and its instructions in order.
  Explicit Use displays its title and ingredients. Only the currently
  accessible paper can supply an alchemy recipe. Reading, Info and
  inventory transfer never brew, teach, consume a paper or add ingredients.

## Ownership and native restore

DATA extends the regular construction and loot profiles. A single published
`readables.works:catalog` adapter owns the work, edition and map policy lookup.
An independent file resolver on the UI path would bypass contribution recovery,
read mutable external data again and duplicate the source checks used for
inventory and restore. Title queries return a header. Only an authorized open
decodes and lays out a classic body. Content tickets scope the index and media.

ITEM resolves each use against the actor, session, lease, inventory, revision
and copy identity. The reader rechecks on navigation and while displayed.
The parent retains selection and scroll and resumes on Back. Closing discards
the page list, images and layer. WORLD stores one character passage per work
with identity, edition digest, anchor and offset. Navigation updates it.
The same work may be read from another copy. Explicit translated anchors
correspond between custom editions. Original byte anchors require the same
edition. If correspondence fails, the reader starts at the beginning with a
notice and preserves the previous bookmark until actual movement.
The supported language controls sit outside the modal reader. The selected
language applies on reopening. There is no in-reader locale switch. Resizing
fits the same logical canvas. A changed layout repaginates on open.

WORLD selects over sorted, authorized regional site IDs without exact marks.
See [the random stream](../RANDOMNESS_CONTRACT.md). A retained decision
belongs to the one active inventory operation. A failed ITEM commit leaves
the map and knowledge unchanged. The same authorized retry uses that site.
Closing Inventory abandons the selection and releases its listener.
Capture blocks outstanding selection. After the last synchronous ITEM
check and any required consumption, WORLD publishes one permanent exact
fact with the site's identity, region, name, position, rule and authored
notebook line. There is no asynchronous downstream write. The notebook
and map availability read this fact. No item receipt, UI token, RNG choice
or delivery log survives success. The mark does not start travel, reveal
automap cells or grant quest credit.

Native preflight checks location and rule identity, target eligibility,
name, position, region, uniqueness, exact availability and note association.
It also validates bookmark type and work identity. Map rules participate in
ITEM's durable content signature. A change to presentation alone can pass
this check and use the anchor fallback. An incompatible gameplay signature,
missing required definition or unsupported site change blocks restoration.
There is no old save conversion.

## Authoring and recovery

Use a `data.readable-v1` contribution with `readables.works` and path
`catalog`. The [stock defaults](../../../main_project/content/items/works.json)
show schema, provenance and the English reader vocabulary. A patch to
`editions` replaces the whole specified locale and preserves other locales.
Complete translation selection tries current locale, declared base, then
explicit classic source. Optional missing exported images display literal
alternative text or a placeholder. Missing required images or unusable
editions skip the whole locale and expose a diagnostic on the work query.
A missing final edition produces unavailable feedback and preserves its copy.
Display text cannot set price or execute commands.

[The installed and loose fixture](../../../main_project/tests/reading_inventory_cases.gd)
supplies a packaged PNG, an illustrated English edition, a geography site
and a loose winner. Each section carries a distinct stable anchor, literal
text and optionally a media export with provider, key, standalone flag,
requirement, alt and caption. New custom locations opt into `map_reveal`.
Stock initially unknown sites permit disclosure unless explicitly hidden.
Policies support current or explicit region, include and hidden lists,
a fixed site and a consumption flag. A fixed or included site cannot
circumvent geographic denial. A bad required reference identifies the
referring contribution or the whole replacement which removed a required
shipped record. Invalid candidates cannot publish a partial index.

The replaceable media targets are `reading.book`, `reading.notebook`,
`reading.open`, `reading.turn` and `reading.exit`. A book may instead use
a custom data-defined view. For example, patch the `reader` record with
this value under `readables.works:catalog`.

```json
{
  "layout": {
    "controls": {
      "previous": [10, 176, 58, 16],
      "next": [96, 176, 58, 16],
      "exit": [250, 176, 58, 16]
    },
    "fields": {
      "title": [12, 8, 296, 10],
      "body": [38, 23, 244, 144],
      "page": [166, 180, 76, 10]
    },
    "ink": "ffe59d",
    "shadow": "372416",
    "paper": "462d14"
  }
}
```

Rectangles specify left, top, width and height on the 320 × 200 canvas.
Layout is a complete replacement field. It uses the chosen `reading.book`
replacement or plain paper, keeping the stock callbacks, input guards,
accessible labels and restore behavior. Stock art already contains buttons
so it is never placed behind custom controls. Editing just the reader's
messages or the illustrations leaves the stock geometry intact. A rejected
layout does not publish. This surface accepts data and media. It adds
no executable book-view provider.

## Focused verification

The small Windows owner test used Godot 4.7.2 `ed1daf0bf`. From the
repository root, with the console executable in `$godot`, the disposable
root in `$run`, and the external installation's ARENA2 in `$classic`, use
the following command.

```powershell
$env:APPDATA = Join-Path $run 'roaming'
$env:LOCALAPPDATA = Join-Path $run 'local'
& $godot --path main_project --headless --max-fps 60 --log-file "$run/owner.log" --script res://tests/readable_cases.gd -- "$run" "$classic"
```

The root `main_project/tests/.runs/reading-static-5bc8c15677d04dbfb8b81c5ceaba4d32`
contains compact owner and preview reports, logs and two reviewed captures. The console
reported the existing Windows certificate-store warning. The check uses
local inputs and makes no network requests. After the owned processes exited,
the empty generated shader directories were removed. Seven evidence files
remain, totaling 84,933 logical bytes.

The [owner test](../../../main_project/tests/readable_cases.gd) passed
360 checks. It read and decoded all 90 eligible titles. The digest over
the work-to-source hash mapping was
`faf257d2bc10ff608ab2900ce11a60428eb1bafe9d95792d94effe325a588ec5`.
The real font checks covered complete layouts for books 0, 1, 31, 88,
101, 107 and 111. The widest text measured 299 of 300 source pixels.
All measured pages contained visible glyphs. Two short notes fit one
journal page. Controlled WORLD peers exercise interrupted consumption,
exact retry with a new request, reusable maps, fixed and random exhaustion,
abandonment and altered or duplicated native marks. Replacing a catalog
exposed a mutable message-table alias in the focused test. The adapter
now detaches that table, preserves input resources across publication
tickets and attributes a missing shipped work to the removing replacement.
The compatibility test changes a locale and a map rule separately.
The layout test moves the three controls, exercises their callbacks,
retains the passage through repagination and rejects overlapping controls.
It also checks that no usable edition returns an explicit failure.
The maintained `catalog_projection_faults.gd` probe for `readables.works`
checks that a missing fixed site reports the same responsible field and
omission token under full and selected geography projections. The narrow
test confirms the live source and work remain intact.

Initial DATA validation took about 384 ms in this selector. Array construction
for each byte dominated validation. Direct comparisons reduced the same
90-book pass to about 60 ms. With 10 and 100 added short editions, validation
took 60.9 and 63.1 ms, and 1,000 fixed visible title queries took 4.42
and 4.48 ms. These are local adapter observations, separate from full startup.
The original bodies remain locked as bytes until requested. They incur no
periodic layout cost. Image and glyph resources live only as long as their
owner requires them. The local reader checks permissions on page actions,
at most every 0.2 seconds while paused and each frame during live UI.
The cache generator pin changed to
`2a3fc7c7bfb662474ffc9484b19abf2eef5cecc65710c02a8efc21cd026d7943`
for geography lookups and the shared classic reader. The structural
geography and layout byte pins remain unchanged. A first computation
used the system's text encoding. The corrected pin uses normalized
UTF-8 generator source bytes, matching Godot.

### UI references

DFU `DaggerfallBookReaderWindow` uses `BOOK00I0.IMG` and a classic
300 × 159 panel at (10, 21). The visible arrow controls start at (181, 188)
and (208, 188), and Exit at (277, 187). The previous hotspot is restricted
to its visible eight-pixel height. The original declaration extends below
the image. The ordinary text color is `#f3ef2c` with a one-pixel
`#5d4d0c` shadow. The classic title and body codes select
`FONT0001` and `FONT0003`. Approved paged navigation and saved passage
replace continuous scrolling. The title, author and page count remain
available through the reader. Opening, page movement and explicit Exit
use OpenBook 384, PageTurn 362 and ButtonClick 360.

DFU `DaggerfallQuestJournalWindow` uses `LGBK00I0.IMG`, a title at
(30, 22) in `FONT0000`, and a 238 × 138 panel at (30, 38). The note
body uses `FONT0002` for small text. The bound Notebook action defaults
to J. This view revisits authored discovery entries. General journal
categories and note editing remain outside the map handoff.

### PH player interaction

`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-items -TimeoutSeconds 145`
passed 154/154 at `main_project/tests/.checks/ph-crossing-rendered-54d22a290b5b4a0da1197918ff119bee`.
Windows Forward+ D3D12 used the real Explore, interaction, Inventory,
presentation, audio and WORLD owners with controlled rare pile selection
and camera approach. The opening remote read measured 32.6 ms, the
carried control 10.1 ms and a separate remote copy 21.2 ms. These are
synchronous UI dispatch measurements including owner authorization.
The first and second copies were never taken by the reader itself.
Book 0 reopened on passage `classic-611` after both keyboard and wheel
navigation. The previous control at page one was silent. The test checked
actual interface-clock voices at opening, transition and explicit Exit,
originating mode, selection focus, stale callbacks, modal simulation gates
and unchanged calendar time. Subjective volume and device latency were
not measured.

I inspected `readable-open.png`, `readable-next.png`, `readable-recipe.png`,
`readable-map.png` and `readable-notebook.png` at 1152 × 648 against the
source measurements above. The book spans the central 864 × 648 pixels.
The large heading, smaller author/title line, body, arrows and Exit fit
the supplied parchment. The two centered popups showed the stamina
recipe and the precise location without clipping. Reading map item 105
consumed that one unit and recorded The Moorfield Cemetery at (98, 186).
Notebook displayed the same name and entry. The first image review also
found a painted Dialog Notes switch outside this feature's scope.
The fix extends adjacent border texels over (31, 187, 69, 11) only
for the exact baseline journal texture. Replacement images are untouched.
Comparisons use the pinned assets and DFU control definitions. No matching
live Unity capture was available.

The focused preview passed 356 checks on D3D12 before the later projection,
test-observation and late media checks were added to the headless run.
The first custom image was blank because it preceded scene readiness.
The preview now waits for tree initialization and checks rendered pixels.
I reviewed both 960 × 720 outputs. The corrected notebook has a continuous
lower border with no inactive button. The custom layout shows its moved
controls, wraps the title and paginates the same text into 22 pages
instead of 15. This is an isolated presentation check with controlled
inputs, separate from PH interaction. The preview command used the same
environment variables and root as the owner run.

```powershell
& $godot --path main_project --resolution 960x720 --position 40,40 --max-fps 60 --log-file "$run/preview.log" --script res://tests/readable_cases.gd -- "$run" "$classic" preview
```

The later combined headless writer at
`ph-crossing-headless-854e093bf54a486ab40b838104e1565a` failed the
native WORLD plain-value check. First bookmark assignment with GDScript
dot syntax had used a runtime StringName key. The fix creates the field
with an explicit String. The owner check now builds and validates a first
bookmark alongside an actual map fact. The PH visit asserts native bounded
JSON compatibility before saving. A failed write does not count as
restore evidence.

The corrected headless `special` writer at
`ph-crossing-headless-317fbfb7800f49a2bb53febd5ca4f1ae` passed 396
checks, including indoor, outside and returned generations. The first
outside reader found a separate fixture bug. Ordinary JSON observations
contained integral floating-point pixels (98.0, 186.0), which native
bounded JSON correctly rejects as noncanonical. The test now parses and
checks its own observation independently and canonicalizes pixels when
writing new observations. A two-case reproducer checks both representations
and the unchanged strict native decoder.

The separate-process `outside` check passed 70/70 on that same writer root
with the test fix. It compared the bookmark and exact one notebook mark,
checked that the consumed map remained absent and found no reopened window.
These runs use `verify_ph_crossing.ps1 -Mode headless`, first with
`-Focus special` and then `-Focus outside -ReadRun $writerRoot`. The
writer remains valid for the test-only read correction. This is scoped
evidence for the delivered PH interactions. It does not qualify world
travel, arbitrary readable scripts, full journal editing, comprehensive
integration or Windows exports.

### Installed illustration recovery

The first `special-mod` course at
`ph-crossing-headless-1462747ff0c14e7489e14dfaadce1c26` exposed a
registration-order defect. The winning English edition was the loose
override. The book still fell back to the classic source because the
reader retained the null media reference present when ITEM registered.
The map portion correctly selected the added same-pixel Lantern Harbor.
The run passed 310 of 311 checks and did not establish illustrated
edition support.

The provider boundary now binds the registered reader to the same MEDIA
owner whichever service registers first. The narrow regression creates
the ordinary ITEM-before-MEDIA startup order. A controlled package supplies
a real PNG and an exact provider key. The test checks that the image is
read once, the whole English edition qualifies and the prepared pixels
are reusable at presentation. The PH selector also checks the bound
instance, selected locale and diagnostics alongside title and image count.

`& ./main_project/tools/verify_ph_crossing.ps1 -Mode rendered -Focus special-mod -TimeoutSeconds 200`
passed 424/424 at
`main_project/tests/.checks/ph-crossing-rendered-2d676bac1be547c59dd42106dba01db8`.
I inspected the opening, second page, map and notebook captures. The Harbor
Light by Mira retained the loose title, packaged 120 × 60 illustration at
492 × 246 pixels, centered caption and unobstructed text. The English
edition had no usability diagnostics. Price remained 580. Reopening
another copy displayed the second page at `harbor`. The fixed map used
no random choice and disclosed only `packs/reading.review#harbor` at
(109, 158), leaving one Lantern Harbor notebook entry. The stock-only
border correction removed the inactive painted switch.
