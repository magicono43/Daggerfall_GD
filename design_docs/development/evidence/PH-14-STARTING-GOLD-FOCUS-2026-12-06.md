# PH starting gold and mouse focus

User request: add 100–200 starting gold and suppress the yellow navigation border
after clicking Gold and entering an amount with the mouse.
Started **2026-12-06 09:29:41 EST**, clean HEAD
`2e65f5505ea605631f4f77340da088c187801fd0`. Changes remain uncommitted.
Completed implementation and focused checks **2026-12-06 09:42:37 EST**,
elapsed **12 minutes 56 seconds**. User visual/feel acceptance remains open.

## Implementation

All thirteen fresh Explore PH kits (weapon kit and twelve armor outfits) now
declare **150 gold** through optional `coins` entries on `pre-m3-melee-kit-v1`.
Each coin entry has a unique stable ID, denomination profile and positive whole
quantity. The bounded list validates against actual custody denominations through
the scenario adapter's declared `item.capacity-tender` reference domain. Existing
kits omitting this field remain valid. Installed/loose scenario overrides can
change or omit these values through the existing DATA path.

ITEM's existing fresh-inventory ticket captures the selected kit. Money previews
require that exact ticket, requester, declaration and captured entry; they reuse
the ordinary instrument record builder. Complete equipment plus coin mass passes
the existing capacity admission before possession allocation. Coins then enter
through normal collection insertion, including membership indexes and delivery
release. The player retains custody-only permission, with no ongoing intake
authority. The fresh setup record releases after inventory binding; no permanent
grant receipt or second wallet is introduced. At baseline this adds 0.375 kg.

Native load restores current owner state and never runs fresh kit grants. Existing
native scenario compatibility fingerprints the complete selected kit definition:
**PH saves from the earlier kit definition are incompatible**. This change does
not introduce a migration or relax compatibility checks. New saves retain spent
funds and current pile contents.

`inventory_input.gd` previously treated Enter, Left/Right and Home/End in a
quantity editor as keyboard navigation, including when Gold was opened by mouse.
It now preserves modality during editing/confirmation. Tab remains an explicit
navigation switch; keyboard/controller-opened prompts retain visible focus.
Text input focus/caret and confirmation remain active.

## Focused evidence

The maintained `review_ph_gold.ps1 -Focus kit-focus` route uses the unmodified
baseline scenario, actual stock pointer/key/controller events, a real 15-coin
drop, save/load and a fresh steel armor selection. It checks 150 initial coins,
exact mass, custody-only permissions, rejected late grants, typed input, no mouse
border before any subsequent mouse movement, retained keyboard/controller focus,
135 restored coins without a top-up, and the intact twelve-piece armor kit plus
its new purse. Input devices are simulated events, not physical-device testing.

Earlier equipment/source-loot courses explicitly install the shared disposable
`starting_coins_fixture.gd` scenario override to retain their source-only roster.
This isolates their original loot conservation/equipment assertions; the new
unmodified-kit course covers the starting purse. It does not change production
configuration or fabricate coins.

## Results and reproduction

All run roots below are under `main_project/tests/.runs/`, using Godot 4.7.2.
The final rendered/headless runs' complete recorded runtime/content/fixture
identities match current sources. Each launcher uses isolated player storage.

| Focused check | Result / exact root |
| --- | --- |
| Unmodified kit, mouse/keyboard/controller, drop, native reload, armor kit — rendered | **48 passed**, `ph-gold-stock-rendered-9d1b5ea3b3db4e11b49b79cafb0c87ba` |
| Same focused route — independent headless command | **45 passed**, `ph-gold-stock-headless-f2bc0463c8c845fe8a0d4ab8a3f6b090` |
| Existing tender participant using the shared instrument record builder | **38 passed**, `ph-gold-headless-e7a3dfe8094746e2be3eeed74c221d0a` |
| Source-only zero-purse entry and standalone audio lifetime | **11 passed**, `ph-gold-stock-headless-201a3611f8734dd195e6a6d37cf3844a` (earlier focused input identity; the later coin-insertion correction does not run with this explicit zero-purse fixture) |

The tender run predates only a kit-focus fixture assertion correction; all of its
production code matches current sources. It is reused within that exact scope.
Reviewed the final `starting-gold-typed.png` and
`starting-gold-mouse-confirmed.png` in the passing rendered root: the latter has
135 carried gold, 15 remote gold and no yellow Gold focus border before any
subsequent mouse movement.

Reproduce the focused rendered route in PowerShell from any directory:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\review_ph_gold.ps1' -Mode rendered -Focus kit-focus -TimeoutSeconds 150
```

Five development runs remain as failure evidence, not passes: missing declared
cross-domain reference (fixed); a direct initial coin allocation that omitted
collection membership (replaced by ordinary insertion); stale fixture view
references after scene replacement; and rendered/headless fixture assertions
that counted NPC possessions rather than the player's carried collection.
No incomplete run is counted as successful.

## Cleanup and remaining gates

Compacted nine exact owned roots after owned launchers returned and ordinary
engine/decoder inventory was empty. Launcher/final cleanup removed 99 isolated
files /4,972,357 logical bytes. Independent verification checked 71 recovery
archive entries, 84 retained evidence hashes and 681 final runtime hashes.
Retained 102 compact report/input/capture files /2,160,796 logical bytes. No full
copied project, export or build was created/retained. Exact descendant/no-reparse
checks, verified archives and repeated activity checks guarded native PowerShell
deletion. Earlier roots, external data and production player storage were untouched;
allocated bytes were not measured. See
`main_project/tests/.runs/ph-gold-kit-focus-20261206/{deletion-plan,cleanup-verification,independent-verification}.json`.

Diff whitespace checks and all newly introduced relative documentation links
passed. The link audit records six pre-existing missing historical IMP-017 handoff
links without changing them. No new broken link was introduced.

The repository's fast UI polish skill is used for the rendered focus iteration;
the new authoritative grants also receive focused owner/persistence checks.
Comprehensive verification, broad regression matrices and Windows exports remain
**deferred, awaiting explicit user instruction and authorization**. No parent,
milestone or human appearance/feel acceptance is claimed.
