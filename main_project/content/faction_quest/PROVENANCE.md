# DFU faction and quest source profile v1

Selected under PROJECT-DATA-D01 for IMP-009 increment 3 on 2026-11-21.
Source: read-only `reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/`.
This is the repository's local DFU 1.1.1 Release snapshot (exact upstream commit
unavailable). `DFU_LICENSE.txt` reproduces its root MIT license, copyright
2009–2023 Daggerfall Workshop, SHA-256
`6e5e22fa760938ab398743150787896bd20fcf4936aad0122704700bad1e669a`.
Authored comments and credits, including Template 1.11 / Donald Tipton table
attribution and individual quest authors, remain in the complete source text.
This records the snapshot's license/provenance; it does not claim new ownership
of underlying Daggerfall content or authorize redistribution of external ARENA2.

All 278 selected text files are byte-for-byte copies: one faction source,
265 quests, two selection lists, ten shared tables. The authoritative explicit
identity/hash assignment is `profile.json`, SHA-256
`cf66ec631c3462417eae0ea6aa7fbe3797d4fa9232e9f1eaaed3cf894962ac56`.
Its quest IDs are fixed assignments, not a runtime sorted-filename convention.
Changing a filename, display name or array order cannot change the assignment.
Local `.gitattributes` disables line-ending conversion for pinned text/profile
bytes so their original hashes survive commit and a fresh checkout.
There are 366 faction records, 188 list rows (187 Classic + 1 DFU), and 1,270
shared-table rows. This profile intentionally includes unlisted demonstration,
main-story and tutorial source files without offering/executing/registering them.
`QuestPacks/` has no authored pack in this snapshot: only a readme instructing
users to extract packs there, `.gitignore`, and Unity metadata. None is treated
as a successful empty quest pack.

## Opening adaptations, 2026-12-27

Under the same source and license above, [Tutorial](Tutorial.txt)
and [Brisienna](Brisienna.txt) adapt [the tutorial](Quests/_TUTOR__.txt)
and [the invitation](Quests/_BRISIEN.txt) respectively. Preserve the
original files, credits, profile hashes and assignments. These additional
files supply version 1 executable programs for those same two records.
They retain QRC wording and IDs where applicable, rework instructions for
available controls and the submitted route, and translate QBN tasks into
owner commands. The invitation uses reviewed regional inn slots and
minute precision. See [source decisions and limits](../../../design_docs/development/evidence/IMP-036-2-OPENING-2026-12-27.md).
No new source receipts or third-party libraries.

## Increment 3 local additions, 2026-12-26

[StreetWatch.txt](StreetWatch.txt) is new project-authored English text and
QBN for IMP-030. The project licensing terms apply. It uses no imported
quest text, music or new external assets. Under the existing packs/dfu
namespace, [the adapter](../../scripts/data/faction_quest_inputs.gd)
publishes street-watch and three original lists work-commoners,
work-merchants and work-nobility. Each Watch row points at that definition.
These four additions have stable IDs and no DFU source receipt. Keep the
278 pinned files and their profile unchanged. Of the validated pinned
scripts only quest-001 passed admission, a demonstration with no supported
social offer. Reusing an unsupported list entry would have required
executing only part of a script.

The job promises no pay. Crossing out of the specific issuing shop completes
the check. Returning presents the outcome. The site resolver and actual
entrance determine the objective. All lists and the new script are subject
to the normal required-content, patch and content-lock rules.

## Original inputs

DFU's `Utility/ContentReader.cs` explicitly selects packaged FACTION.TXT.
`API/FactionFile.cs` supplies tag parsing, tab hierarchy and OR-combined repeated
flags evidence. `Game/Questing/QuestMachine.cs`, `QuestListsManager.cs` and
`Utility/Table.cs` establish text/list/table transport and field evidence. Their
RNG, numeric custom-ID allocation, mutable faction merging, basename resolver,
lenient executable parser and live quest creation are not adopted.

The original selected `C:/Games/Daggerfall/arena2/FACTION.TXT` has 366 blocks,
74,224 bytes, SHA-256
`9ffe5cad99a61e15764e9cf8535ab562ce599dde52ce5d23bf5b4f82ad773c5e`.
Packaged FACTION.TXT has SHA-256
`365cb347fa3e93b99c1646e06009955dc9510fc4143eeca447f5f835bce00cb5`.
119 block payloads differ (including hierarchy/whitespace and authored fields).
The complete original/selected block comparison inventory is retained in
`tests/faction_quest_source_observation.json`: per-ID comparison payload hashes,
line counts and changed tag names, without copying original classic payloads.
The comparison algorithm is recorded there. It does not assert that every change
has the same mechanical significance.
The coherent DFU baseline deliberately adopts these packaged changes together.
IMP-032 adds derived policy before overlays. The original profile and
source bytes remain pinned. [Guild translations](../../scripts/data/faction_guild_policy.gd)
use the DFU 1.1.1 MIT Guilds classes' exact deity, order and ordinary IDs
and guild skill lists. [FACT](../../scripts/fact/catalog.gd) supplies the
approved FACT-011 threshold rows. A temple hall names its exact deity.
No first-child selection, generic shop 510 membership or inferred service.
The published interpretation converts one-based geography once. It keeps
vampire territories separately in raw metadata. The original classic
comparison above remains historical. See [Increment 1 evidence](../../../design_docs/development/evidence/IMP-032-1-STANDING-2026-12-25.md).

No further faction value correction or script rewriting is applied. Case-folded
tags and repeated-flag OR are documented format interpretation, with original
tag values/lines preserved in receipts.

The selected installation also contains 306 QBN and 303 QRC files. Those are
original binary quest transports, unselected here. They are neither DFU text
scripts nor claimed semantically equivalent. No binary decompiler, alternate
installation or fabricated text substitution is used. Main actors/items/spells
retain their accepted source profiles and independent semantic gates.

Only these copied resources and their license/profile are included in the PCK.
Read them via Godot `FileAccess` at `res://content/faction_quest/`, never through
the absolute-filesystem contribution reader. Later package/loose JSON envelopes
can replace declared data through the normal checked DATA/MOD pipeline; shipped
fingerprints never override a validated later contribution.

## Province borders

2026-12-26, PROJECT-DATA-D01. The
[WORLD baseline](../../scripts/world/province_borders.gd) is a derived
table from the same MIT-licensed DFU release, Assets/Scripts/Game/Player/
PersistentFactionData.cs lines 43–114, with the license above. No new
external bytes. It is the 648th record under packs/dfu. The script is
the generator and later winners replace the pair list normally.

The 62 rows contain eleven bytes each. DFU compares a zero-based faction
region directly with those bytes and indexes by the region. The source
warns of an order mismatch. That access would also compare trailing
padding with region zero. Correct it as follows. Retain 45 populated
rows. Sort the distinct positive targets numerically. In raw units they
are 1, 2, 6, 10, 12, 16–24, 27 and 33–62. Pair rows with that list in
order and discard zero padding. All 208 directed entries then match
their reverse with no self-edge. Deduplicate to 104 pairs. Subtract one
from both keys per API/FactionFile.cs region conversion (1083–1088).
This mapping is inferred from those checks. Comments and proximity
are not joins. Raw 16 is the unused river with no stock province.

Daggerfall (201) has raw 18, geography 17. Row 7 maps to 18, with
neighbors 20, 59, 19, 43 and 61. Thus Betony (203, geography 19) and
Glenpoint (202, geography 18) qualify. Wayrest (207, geography 23) and
Alik'ra (508, geography 0) do not. A rivalry and both province types
are separately required. This is a corrected project baseline, with
no claim of original executable parity.

## Political simulation inputs

2026-12-26, PROJECT-DATA-D01. Reuse the existing final winners, raw
faction fields, corrected province mapping and shared biography names.
No added domain, packaged resource, record or external executable.
[Default policy](../../scripts/fact/political_policy.gd) is a project
interpretation of the same MIT DFU source and approved FACT decisions.
See the [source comparison](../../../design_docs/development/evidence/IMP-062-2-POLITICS-2026-12-26.md#source-comparison)
for the game-time anchor, filters, deviations and local text inputs.
Classic assets remain external and subject to their original terms.

## Regional conditions

2026-12-26. The [mapping](../../scripts/fact/regional_policy.gd) joins
the packaged FACTION.TXT classic aliases and one-based regions to pinned
DFU 1.1.1 Assets/Scripts/API/MapsFile.cs regionTemples. Same MIT license
as above. No new resource, classic copy or catalog entry. Of 62 entries,
44 have a positive-region province. Exclude geography 2–4, 6–8, 10,
12–15 (15 is raw 16, the river), 24–25 and 27–31. No lookup falls
back to faction 852, to the Empire, to another region or to an unnamed
province. Geography 17/18/23 binds province 201/202/207 and temple
36/84/92. Mara (88) is type 2 in the source, already an active group.
Other mapped temples are type 9. Building signs are unrelated.
For the two exact coven ties use the smaller alias explicitly, 421
over 427 in region 1 and 423 over 428 in 17. An empty coven disables
burnings. No DFU last partial match.

Under PROJECT-DATA-D01 count distinct regions across the completed
pass, correcting PlayerEntity.cs lines 2061–2104 where counters are
local to one faction. Preserve separate crime effects. Keep news
selection independent from the old flag-value RNG. See the
[settlement examples](../../scripts/fact/STANDING.md#regional-conditions)
and [author controls](../../scripts/mod/README.md#regional-conditions).

## Guild assignments

[Blue Chalk](BlueChalk.txt), [A Cold Draft](ColdDraft.txt),
[The Outer Ward](WardRound.txt), [The Sky Ledger](SkyLedger.txt) and [the hall list](HallWork.txt) are
original project content under the project's terms, outside DFU's
receipt inventory. They use the existing required giver and issuer
building crossing commands. They do not include DFU quest scripts,
classic work IDs or imported reward schedules. The group, audience and minimum conventions
come from the pinned QuestList-Classic header and QuestListsManager.
Only Blue Chalk opts into an original one-time inspection fee of 12 gold,
+1 direct issuer standing, six ordinary arrows (`dfu-item-131`) and one
iron dagger (`dfu-item-113`). A small cash fee and common supplies keep
this a minor job. Ammunition can stack and the weapon has a distinct
identity, condition and carried weight. Both use the existing replaceable
ITEM catalog and its provenance. No new asset or license is introduced.
The Sky Ledger uses the same original project terms. Its almanac,
seven weather lines, guide and eight-gold award are new writing and
balancing choices for a short errand. The two ordered destinations
reference the existing classic geography IDs for Burgley and Gothway
Garden. Excluding the issuer permits the second destination when
Burgley issues the job. A successful A Cold Draft unlocks the offer.
The [installed variant](../../tests/fixtures/quest/GuildSignal/signal.json)
uses the same license and existing spell and location definitions.
The historical lists stay inspectable. See [authoring](../../scripts/mod/README.md#guild-jobs).
