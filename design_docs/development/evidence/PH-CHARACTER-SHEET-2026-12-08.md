# Character Sheet — December8, 2026

User requested the screenshot/DFU Character Sheet, Inventory-style paper doll,
clickable controls and the project-defined binding. Started **14:17:17 EST
(UTC−05:00)** from clean HEAD `2274a57e5e1421769b360ae8c88fd0ae30f6aba4`;
initial estimate45–75 minutes. Changes remain uncommitted. Used
`trace-dfu-behavior` and `implement-increment` for the bounded feature and focused
qualification; no comprehensive checkpoint or export was authorized or run.

## Delivered behavior and boundary

The approved default is **N**, through existing logical `character` remapping.
Ordinary Explore Privateer's Hold opens the external classic frame, current owner
facts and Inventory's actual equipment/appearance compositor. Attribute and grouped
skill details, validated Rename, current health-condition information and Inventory
navigation work. Esc/current binding/Exit close through normal window ownership;
children dismiss before the sheet. Mouse use hides navigation borders, while
keyboard/controller navigation retains usable focus. Covered CORE confirmations
yield input and resume the same child on cancellation.

CHAR owns current identity, permanent/live values, vitals, level and current pending
count. ITEM owns physical coins and carry capacity/load. UI converts fatigue using
CHAR's resolved scale and displays truncated whole kilograms, following DFU's
overview. The unit conversion divides by validated units-per-kg rather than first
multiplying into nanokg, preserving large admitted mod values without int64 overflow.
No screenshot values are assigned to gameplay to imitate the reference character.

Name uses the shared grapheme validator and native Unicode field, including raw
paste rejection and IME ownership. An expected actor/content/revision guards the
CHAR commit; stale child signals cannot submit a newer draft. Rename changes no
durable character identity, portrait, history or skills. Existing CHAR native state
and save metadata capture the current name with no schema/migration or rename log.

The [current contract](../CHARACTER_SHEET_CONTRACT.md) specifies every control,
owner, state purpose, consumer and release boundary. Level eligibility/rewards,
banking, guild affiliations, Spellbook, Log and qualified frozen History are
explicitly unavailable where their real owners are missing. No common-citizen,
healthy, guildless, bank balance, XP percentage, reward roll or backstory is invented.
The authored PH actor's `m2-authored` biography identity is not proof of completed
history. Full UI-012 automatic safe allocation/manual claim/mandatory progression
remain gated by real CHAR-013/014/015 integration. IMP-039 remains not dispatchable;
no parent task, human acceptance, milestone or full SAVE gate is closed.

## DFU evidence and implementation mapping

Pinned read-only source:
`reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/UserInterfaceWindows/DaggerfallCharacterSheetWindow.cs`
(DFU1.1.1 snapshot, MIT; static source evidence, not original-executable parity).

- `Setup`: `INFO00I0.IMG`, paper doll at200,8, main value labels, eight attribute
  panels at24-pixel steps and the native control rectangles. Name, Level, Gold,
  Health, Affiliations, four skill groups, Inventory, Spellbook, Log, History and
  Exit are clickable; Race/Class/Fatigue/Encumbrance are display fields.
- `UpdatePlayerValues`: current player identity/level/coins/vitals/load and live
  attributes; drained/increased coloring. DFU's early level/HP mutation is not
  adopted: approved UI-012/CHAR-015 require owner-validated allocation/commit.
- Name/level/gold/health/affiliation/skill/navigation event handlers establish
  their purposes and button-click cues. Group skills open details; Name opens a
  text prompt. Toggle/Back/Exit close through window lifecycle.
- Existing project Inventory art and `paperdoll_compositor.gd` provide morphology,
  head/body, appearance/equipment layering and current-source caching. The sheet
  uses the same resulting texture and replacement targets, omitting armor labels
  and equipment hit actions rather than duplicating equipment authority.

Original INFO/font/palette/paper-doll pixels remain external/read-only. New
`character.frame` adds one bounded optional IMG selector to `classic_access.gd`.
No proprietary pixels, new library, mod language, native adapter or dependency
version is added. Classic text catalogs use the existing `keep` import convention;
metadata for Character/Rest/Status prevents Godot interpreting these project CSVs
as its own translation tables. An exploratory editor import generated reproducible
translation/UID artifacts; these were removed. No unrelated authored file or user
settings were overwritten, and editor-settings save errors are not qualification
evidence. Subsequent qualification uses isolated runtime launchers.

## Mod and lifecycle coverage

`ui.character:profiles/default` / `character-sheet-profile-v1` exposes complete
supported geometry, labels/messages, attribute order and selected trusted view.
The ordinary DATA/package/captured-loose pipeline rejects invalid bounds before
publication and recovers atomically after correction. Attribute headings track
stable identity when reordered; substantial stone-frame layout edits should be
paired with the frame media target or a whole-view replacement.

Text collection `character`, media `character.frame` and reused `inventory.doll.*`
targets remain replaceable. Explicit catalog translations win without erasing
profile overrides via shipped English fallback. Typed catalog keys accept literal
text, not arbitrary executable placeholders. `character_views.stage` reuses the
package-attested factory contract and validates22 semantic targets, exact object
argument classes, callback errors, detached/fresh instances and post-capabilities
lifetime. Runtime failure offers explicit built-in view/Cancel for that opening;
the configured provider remains unchanged on the next opening.

No cumulative requests or action histories are added. The current sheet model,
child/detail/name draft and input-down set release on close/cancel/retirement.
Scalar view/child generations invalidate old callbacks. Quarter-second live refresh
reads bounded CHAR state; paper-doll and ITEM reads occur on opening/return, not
every frame. Native capture remains at the existing settled boundary and never
serializes UI state or unfinished allocation.

## Focused verification

Godot4.7.2 official `ed1daf0bf`, Windows; D3D12/Forward+ for rendered commands.
`verify_ph_character_sheet.ps1` launches the direct maintained
`ph-character-v1` fixture using real normal PH entry, current complete adapter
composition, disposable APPDATA/LOCALAPPDATA/user/mod roots and fixed seed/opening
clock. It records source/engine/native/selected classic hashes and checks them
again after each command. Mouse/keyboard/controller inputs are synthetic events
through real handlers; this is not physical-device or IME qualification.

| Focused command | Result | Exact root under `main_project/tests/.runs/` |
| --- | --- | --- |
| Headless `logic` |78 assertions pass: actual owner values, rename validation/stale callbacks, CORE coverage, simulated controller, no-UI-pause/remap, art failure, exact large-unit conversion, real native save/load, cached point reads | `ph-character-headless-5b960df04e09456fad71471b448ae80b` |
| Rendered stock `preview` |63 assertions pass, including actual Name-button picking, control/caption bounds and three captures | `ph-character-rendered-c2aeef2612f64731b1757939ae795e13` |
| Rendered installed `mod` |49 assertions pass: attested view, reversed attribute order, Origins caption, loose control coordinates, exact control/caption bounds and actual Name-button picking | `ph-character-rendered-8a605a8293ad46af8c43a535d422217b` |
| Headless invalid layout / corrected candidate |4 assertions pass, no partial DATA ticket and atomic recovery | `ph-character-headless-84c3c2205cbf4413847a7c138ff476c8` |
| Headless runtime factory failure |45 assertions pass, explicit fallback for one opening, repeated configured failure and Cancel recovery | `ph-character-headless-92ede7af95274f9484525cac0b6c698f` |

Total **239 assertions across five focused commands**, not a comprehensive matrix.
The last two rows reuse the unchanged profile validator/publication path and
factory failure/recovery contract; later fixes concerned child rendering/hit
geometry and have independent current-source headless/rendered evidence above.
Final audit compares all478 hashed runtime script/content inputs from the final
stock rendered run against the working tree: zero changes. `git diff --check`
passes. Inspected the final stock, grouped-skill, Rename/error and modded captures.
The mod capture exposed and now guards against both default Button minimum-size
expansion and Label metrics assigned before the bitmap font: captions remain
inside their actual classic hit regions rather than covering neighboring rows.

The isolated headless sample in
`ph-character-headless-029d61ac3dc746fe8a280061cb178068` observed101 real model
reads in178,346µs (~178ms total) with38 resident actors and the complete current
content composition. Repeated reads did not rebuild the current paper-doll pose.
Model/CHAR/currency/compositor/art/capacity input hashes still match the six
read-path files; the later caption fixes do not enter this read path. This is an
observation with no competing verification job, not an invented performance budget
or broad scaling acceptance. Full current preparation was also exercised by every
fixture; wider performance/platform sweeps remain deferred.

Original failed reports/logs remain and are not counted as passing. Development
failures included an unnecessarily inherited Status fixture (now derives directly
from the existing PH geometry harness), an invalid Array API in the new validator,
canvas scale lost after rebuild, Name Enter routing before deferred focus, and a
fixture's inferred dictionary boolean (fixed before launching further checks).
Two parser-failed jobs were stopped by their exact owned PIDs and retain logs.
The first factory fixture incorrectly expected one-opening fallback to change
configured precedence; it now tests the correct later failure/Cancel behavior.
Headless has no native pointer picking surface: its Name control signal tests the
production callback, while the independent rendered runs verify actual coordinate
picking. The initial headless coordinate assertion is retained as failed fixture
evidence, consistent with the existing Rest harness convention. These corrections
do not weaken the rendered pointer or owner/native assertions.
Only the known Windows root-certificate-store diagnostic is excluded by launchers;
script errors and other engine errors fail checks.

Focused interactive preview:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_character_sheet.ps1' -Mode rendered -Stage preview -Interactive
```

Other scoped stages: `logic` (native rename save/load and bounded point reads),
`mod` (installed factory/profile and loose geometry), `invalid` (reject/recover),
`factory` (runtime failure, explicit fallback for one opening, later failure and
Cancel). These are focused feature paths, not a broad regression matrix.

Physical-controller/IME and human visual/button acceptance, future real owner
integrations and named parent gates remain open. Broader startup/creation/HUD/
Inventory/Rest/SAVE regressions, stress/platform sweeps and Windows debug/release
exports are **deferred, awaiting explicit user instruction and authorization**.

## Retention and changed surface

Compacted26 exact owned inactive roots in two batches after all relevant launchers
returned and ordinary non-elevated engine/decoder inventories were empty. Removed
261 disposable files /13,599,879 logical bytes after verifying189 archived unique
input members and203 retained evidence hashes. Retained255 files /4,667,898 logical
bytes in the run roots, excluding the small shared ledgers; allocated storage was
not measured. Containment/no-reparse checks, manifests and verified ZIPs guarded
isolated user/roaming/local removal. Original failures, fixture/source identities,
native continuation inputs, logs and reviewed captures remain. No copied project,
full build/export or external/reference/base-data mutation was created. Earlier/
unrelated runs, shared caches and real player mods/settings/saves were excluded.

Records live in `main_project/tests/.runs/ph-character-dev/` and
`main_project/tests/.runs/ph-character-finish-dev/`, including exact owned roots,
cleanup-verification, combined-cleanup, runtime/performance freshness and changed
files. Each owned root retains its `character-compaction.json` receipt.

Production changes: bounded CHAR read/rename interfaces; Character Sheet DATA/text,
art, view and factory registry; normal session/startup routing and classic optional
image selection. Added the direct fixture/launcher and keep-import metadata.
The contract, input defaults, CHAR README and IMP-039 scoped execution record are
synchronized without changing prior acceptance or parent readiness.

Finished **15:08:59 EST (UTC−05:00)**; elapsed **51.7 minutes**. The bounded
Character Sheet implementation and focused verification are complete. Human
button/visual acceptance and the listed future-owner/comprehensive gates remain
open.
