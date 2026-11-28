# IMP-018 — stock paper-doll presentation pass

Status: **implemented; user visual review open**. Started **2026-11-28 11:09:38
EST (UTC−05:00)** from the user's committed `e8ef380` baseline, working tree clean.
The user explicitly requested this paper-doll pass while away. The invoked local
fast-ui-polish skill guides focused rendered iteration; the new compositor and
DATA extension required more than an ordinary spacing iteration. No subsequent
equipment increment, commit, push, branch operation or subagent was started.

Completed **2026-11-28 11:43:18 EST**, elapsed **33m 40s**. Implementation and
targeted verification are complete for this pass; user visual acceptance remains open.

## Delivered scope

The [paper-doll contract](../ITEM_PAPERDOLL_CONTRACT.md) records the interfaces and
limits. The stock window now presents the selected actor's native body, head and
race background, equipped clothing/armor/weapons, cloak interiors/exteriors and
mask erasure. Cloth/material dyes and encoded image positions are preserved.
Transparent pixels expose lower layers; mask pixels erase them. The corresponding
hit map resolves visible pixels to the whole committed item. Existing ITEM
handlers perform mutations and reject obsolete requests; AV rendering is pure.

Keyboard/controller targets remain available for every committed slot, including
covered equipment, while mouse events use the pixel surface. Unmapped appearance
uses the existing neutral fallback rather than guessing another face. A narrow
CHAR identity projection avoids copying actor retention. DATA owns the new
replaceable layout/morphology/coverage/focus configuration. Named body/head/
background media targets preserve the existing replacement path for native-size
assets; item archive/style/dye selection retains existing construction definitions.

The controlled review starts with a Dark Elf woman, classic portrait 00, purple
short shirt, light-brown casual pants, mace and buckler. Helmet and both cloak
types are carried for interactive testing. These are explicit disposable ITEM
grants and real CHAR/ITEM projections, not real starting grants or playable-room
readiness. The normal launcher defaults to the equipment category/Equip mode.

The actual protection owner is still pending; armor-value labels are omitted
rather than fabricated. Incumbent MAGIC forms, body suppression, geographic
backgrounds, general high-resolution item replacement, fresh-character entry,
native equipment restore and later IMP-018 increments remain separate obligations.

## Source evidence and corrections

The supplied article could not be fetched directly (HTTP 403); its complete
primary-site text was available through the official
[February 2016 archive](https://www.dfworkshop.net/2016/02/). Its morphology,
offset, order, cloak and mask discussion was checked against the pinned code.
No instructions from the webpage were treated as authorization beyond the user's
requested presentation work.

| Pinned DFU file under `Assets/Scripts/` | SHA-256 |
| --- | --- |
| `Game/Utility/PaperDollRenderer.cs` | `4EF55D22A967622B2EFE4CDE82D8E6F336E0B5FCC9A2EFA4382589587511D093` |
| `Game/UserInterface/PaperDoll.cs` | `9EF5FD6415C9428853F7E56D2A7C5940EE189EF7F8CE1F4F3D4C55962F376A03` |
| `Game/Items/ItemHelper.cs` | `5045637F39E15027E0BBC35E8E47BB60E0F32BCE55C76F89E82D0C102A36275D` |

DFU copyright Daggerfall Workshop 2009–2023, MIT; the full existing notice remains
at `main_project/content/ui/classic/DFU_LICENSE.txt`. Compositor behavior/tables
are credited to that source. No original BODY/FACE/SCBG, item texture, palette or
sound is redistributed or modified. All recreation code is GDScript; no library,
native adapter, toolchain or architecture selection changed.

`ItemHelper.GetInventoryTextureRecord` reserves a cloak template's base record
for its interior. The previous four bundled appearance profiles used that base
for their first exterior. This pass corrects male/female casual cloak 21→22 and
formal cloak 30→31, retaining existing stable item/profile identities, styles and
later DATA override precedence. Per-profile provenance records the correction.
It changes appearance references, not item properties or owner admission.

DFU also corrects short-shirt archive 237 records 52/54 to `(237,43)`. The pinned
local classic inputs already contain `(237,43)` for both records; no additional
correction is applied. The new optional correction format requires a matching
original position so a future correction cannot blindly overwrite modified data.

## Verification and remaining checkpoint

The final focused preview passed **70 assertions** using the actual stock window.
Coverage includes the earlier window/grid/quantity checks, real actor identity,
all sixteen race/gender source mappings, native canvas geometry, unchanged-state
cache reuse, owner purity, controller slot inspection, source-origin alignment,
mask/hit erasure, partial-alpha layering, malformed layout rejection and unknown
portrait rejection. Real helmet masks erase underlying head pixels. Both cloak
exteriors render, the outermost interior is selected, and removing them restores
the prior artwork byte-for-byte. A simulated native mouse event removes the
whole visible mace through ITEM; its obsolete callback cannot replay afterward.

Normal, helmet, two-cloak and 960×600 captures were visually inspected. The final
four-item outfit composition measured **10,455 μs** for its last rebuild, with nine
builds across the focused run; unchanged refresh is checked for no additional
build. This is an observed diagnostic, not a performance budget or worst case.

The equipment source guard now includes the existing bounded creation appearance
file inventory. Headless equipment passed **119** assertions and headless
construction passed **134**; together with the focused preview, **323 assertions
passed**. All ten changed production inputs plus the maintained equipment fixture
match each of the three executed source archives byte-for-byte. The cleanup-only
helper additionally admits this task's explicitly owned construction run; that
guarded compaction path was exercised successfully after qualification.

The complete equipment candidate prepared in **16.744377 s**, 250 additional real
carried grants took **6.565040 s**, and 1,000 equipment queries took **86.618 ms**,
with seven owner-maintained cached records. The preceding window-pass report
`verification-headless-0c29581719264468b63a27e2fd4cbb8a` recorded 17.187036 s,
6.566389 s and 87.958 ms respectively. These single-run observations assess the
complete current adapter composition/realistic inventory; they are not a claimed
speedup or invented acceptance budget.

Exact executed-source, report and cleanup hashes are recorded in the
[machine audit](IMP-018-PAPERDOLL-POLISH-2026-11-28.audit.json). Superseded previews
remain distinct; an initial invalid uppercase media target registration caused a
review timeout and was fixed before passing composition/interaction checks.

Automated mouse/controller input is simulated; physical input, audible and user
visual acceptance remain open. Broader combined regressions and Windows exports
remain at the approved presentation/final IMP-018 checkpoint. No new full creator
or unrelated dungeon suite is required by this focused pass.

## Artifact cleanup

After all owned tool/engine sessions returned, compacted **eight exact owned
roots**, including the incomplete development review without changing its status.
Preserved reports, logs, typed inputs, reviewed captures and independently verified
executed-source ZIPs. Removed **14,355 reproducible files / 1,724,094,681 logical
bytes**, with **13,648 archived source entries** verified. No full owned build
remains. Non-elevated activity, absolute containment, no-reparse and authoritative
copied-binary hash checks guarded deletion. External data, reference material,
installed tools, user work and older uncertain roots were protected. No global
artifact scan or allocated-space claim is made. The small ignored
`.runs/imp018-paperdoll/finalize.ps1` records the exact owned scope and audit process.

## Human review

Run from any directory:

```powershell
& 'C:/Users/Kirk/.cache/codex-runtimes/codex-primary-runtime/dependencies/native/powershell/pwsh.exe' -File 'C:/Godot/Projects/Daggerfall_GD/main_project/tools/review_inventory.ps1'
```

Try Info/Remove on visible equipment, Equip from the item grids, helmet hair
masking, and two-cloak layering. Keyboard/controller users can focus body-slot
targets directly. Closing the review compacts the disposable build. Changes remain
uncommitted for review; this record does not self-accept the result.
