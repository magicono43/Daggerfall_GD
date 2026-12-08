# Character Sheet mod-support review — December8, 2026

User explicitly requested a Character Sheet mod-support review and authorized
repairs. Started **15:49:53 EST (UTC−05:00)**, HEAD
`2274a57e5e1421769b360ae8c88fd0ae30f6aba4`, with the previous Character Sheet
implementation still uncommitted. Preserved that work. Estimated25–40 minutes
after the initial trace. This is a scoped extension review, not comprehensive
project/feature qualification, an export checkpoint or user acceptance.

## Findings and repairs

| Finding | Reproduction / consequence | Repair |
| --- | --- | --- |
| P1 — valid Inventory replacement hides Character Sheet facts | An actual selected package supplies an Inventory view implementing every required ordinary/native method, delegating behavior while deliberately omitting stock `context`/`requester` fields. Gold/load become `?`, and the real paper doll disappears, including after native load. These fields are not part of the Inventory replacement contract. | Read the interaction coordinator's existing admitted player binding through a scoped detached projection. ITEM still validates each query. Share the original currency calculation through `snapshot_context`; stock Inventory remains a wrapper over it. No duplicated authority/binding history is created. |
| P2 — accepted geometry contradicts renderer minimums | The schema accepted1px-high controls/value surfaces and subpixel widths even though the native font/focus minimums could enlarge them. | Reject unsupported control/value/attribute dimensions before publication. Controls≥3×8, values≥1×8, attribute column≥3×19. Clip value glyphs to their authored field so alternate font metrics cannot draw into a neighbor/outside the field. |
| P2 — relocating a value can erase its caption | A valid layout puts Name's value on the opposite side of its caption. The prefix width calculation becomes negative; the native minimum leaves a1px stripe rather than the catalog's Alias caption. | Reserve inline space only for an intersecting value on that row; otherwise use the control's full width. Clamp the backing and label to their own control geometry. |

The baseline reproduction is
`main_project/tests/.runs/ph-character-rendered-999b36610cdf4556b7c0a82be126239c/`.
Its failed report records the missing facts and accepted tiny geometry; the capture
also shows the one-pixel caption. The initial caption test checked only positive
width, which the1px native minimum satisfied. Maintained coverage now requires
the full100px width for a separately positioned value.

## Trace and supported scope

`character_sheet_mod_review.gd` uses the maintained Character Sheet launcher and
real normal Explore Privateer's Hold entry. It installs `sheet.review` with
declared Character/ITEM/media/text capabilities, attested Character and Inventory
factories, real640×400 PNG frame export/target, profile changes, an explicit
catalog label/message and a captured loose control override. It exercises normal
discovery, validation, precedence, atomic publication, actual owner queries and
rendered consumers. The blue PNG is a generated disposable decoder/layout input,
not user artwork or copied classic pixels. Original/reference/base inputs remain
read-only, and all mods/storage are isolated from real player data.

The profile reverses the eight attribute identities, moves the Name field/caption,
changes captions and selects a whole view. Loose History coordinates supersede
package coordinates. The catalog's Alias supersedes profile Persona, and its long
affiliation message reaches a scrolling popup. The higher-resolution frame remains
logically320×200; media replacement does not move the controls. The replacement
Inventory stays navigable. Rename still uses CHAR validation and preserves time,
vitals/practice and durable identity; actual native save/load rebinds the new
current context and retains the renamed character.

`player_inventory_context` returns a detached copy of the already-stored admitted
binding and a weak requestor. It rejects foreign scope/actor/retired reads; ITEM
owns current possessions/access, not the interaction coordinator or UI. The
existing `bind_player`/retirement paths replace/release the binding. No new stored
context, receipt, journal or SAVE field is added. Tests mutate a returned context
without changing the original and inspect both unavailable reads and cleared
binding storage at retirement. Shared stock currency queries preserve the original
filtering, overflow/accounting checks and coin-selection result.

Source inspection also checked the trusted factory signatures/target set,
pre/post-capabilities freshness checks, runtime fallback, literal catalog grammar,
required profile fields, owner validation, current-content locking and art cache
lifetime. The application-lifetime image cache is consistent with the current
single committed content generation; this review adds no hot reload. Supported
geometry remains the native logical canvas, with matching frame assets or a
whole-view replacement for substantial layout changes. This does not add arbitrary
new attributes, skills, controls, progression or untrusted executable UI scripts.

## Focused checks and evidence reuse

Godot4.7.2 official `ed1daf0bf`, Windows; D3D12/Forward+ for rendered checks.
Launchers record source/engine/native/selected classic identities, verify input
freshness and use disposable APPDATA/LOCALAPPDATA/user roots. Synthetic input
exercises real handlers; physical-controller/IME or human acceptance is not claimed.

| Independent focused command | Result | Exact root under `main_project/tests/.runs/` |
| --- | --- | --- |
| Rendered `review` |52 assertions pass: real installed Character/Inventory replacements, HD media, catalog/loose precedence, caption/value bounds, rename, native continuation and binding release | `ph-character-rendered-f07a346eedc744489a5ae73edcce3a8f` |
| Headless `review` |50 assertions pass through an independent command | `ph-character-headless-b10bf8ab70a74c6b9b0287d02c9a0e54` |
| Stock headless `logic` |78 assertions pass, including shared currency/paper-doll reads and actual native rename save/load | `ph-character-headless-a01b3185287147e3aa32411eb837f0c1` |
| Stock rendered `preview` |63 assertions pass; current main/skill/rename captures inspected | `ph-character-rendered-a316024a14544ebe94a4196060f780ab` |
| Headless `review-invalid` |7 assertions pass: tiny control/value rejection, no DATA ticket and corrected atomic publication | `ph-character-headless-f933ad11963442d3b490635226b26ec0` |
| Headless `review-media-invalid` |5 assertions pass: corrupt export rejection, no DATA ticket and corrected PNG publication | `ph-character-headless-4113b117da7d4553b99d14f2c8cfb0dc` |

Total **255 assertions across six scoped commands**. The modded capture is a
synthetic blue frame/layout test, not a proposed replacement for the production
screen. Stock rendering remains classic. The renderer clips value glyphs to the
declared field; profile authors still own their layout choices and overlaps.
Final audit compares all478 hashed runtime script/content inputs from the stock
rendered run against the current working tree: zero changes. `git diff --check`
passes. The stock isolated headless sample measured101 real model reads in171,303µs
(~171ms total), with38 residents and the complete current adapter composition;
repeated reads did not rebuild the current paper doll. The earlier implementation
sample was178,346µs for the same count. These are observations, not an invented
performance budget or a comprehensive scaling acceptance.

Original failures remain and are not counted as passing. The known Windows
root-certificate-store diagnostic is the only excluded engine error; script errors
and other errors fail the launcher. Headless control-signal checks and rendered
pointer checks retain their original distinction; no physical-device result is
claimed.

Two early post-repair failures were fixture corrections: a hardcoded21kg expected
load did not represent the live owner at that observation instant, and changing a
captured loose file between candidate retries does not replace its established
snapshot. The test now derives load independently from the delegate's actual ITEM
request and keeps loose input fixed while correcting installed package fields.
Those changes preserve the approved accounting/publication rules. Production no
longer reads the delegate's private fields; that access exists only in the test
oracle for the compatibility case.

Reproduce the scoped review:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_character_sheet.ps1' -Mode rendered -Stage review
```

`review-invalid` tests tiny geometry rejection/correction; `review-media-invalid`
tests corrupt PNG rejection/correction. Existing `logic` and rendered `preview`
cover the directly affected stock consumers and native continuation.

Broader startup/creation/Inventory/HUD/Rest/SAVE regression matrices, stress/
platform sweeps and Windows debug/release exports remain **deferred, awaiting
explicit user instruction and authorization**. Real future progression, bank,
guild, spellbook, quest and frozen-history integrations, physical-device/IME and
human visual/button acceptance retain their existing gates. No parent task,
milestone, SAVE schema or acceptance status changes.

## Retention and current change surface

After all owned launchers returned and an ordinary non-elevated engine/decoder
inventory was empty, compacted12 exact owned inactive roots. Removed193 disposable
files /7,435,852 logical bytes after verifying163 archived unique-input members
and95 retained evidence hashes. Retained119 files /2,068,046 logical bytes in the
roots, excluding the small shared ledger; allocated storage unmeasured. Exact
containment/no-reparse checks, manifests and verified ZIPs guarded isolated
user/roaming/local removal. Original failures, source/fixture identities, native
continuation inputs, logs and reviewed captures remain. No copied project/full
build/export was created. Earlier/unrelated roots, shared caches, real player
storage and external/reference/base data were excluded. Records are under
`main_project/tests/.runs/ph-character-mod-review-dev/`, including owned roots,
cleanup-verification, freshness and changed-files; each root retains
`character-mod-review-compaction.json`.

Repairs affect Character Sheet profile validation/model/value/caption rendering,
the interaction coordinator's narrow binding projection, and the shared currency
snapshot adapter. Maintained review coverage adds `character_sheet_mod_review.gd`
and three direct launcher stages. The Character Sheet/capacity contracts and task
execution evidence document the new consumer and unchanged ownership/SAVE limits.
The previous uncommitted implementation remains present; nothing is committed or
discarded by this review.

Finished **16:23:51 EST (UTC−05:00)**; elapsed **34.0 minutes**. The bounded
review, authorized repairs and focused verification are complete. Listed human,
future-owner and comprehensive/export gates remain open.
