# Spellbook follow-up and casting-hand repair

User requested six follow-ups using two DFU screenshots and a short reference
recording. Started **9:32:14 PM EST (UTC−05:00), December9,2026**; estimate
30–50minutes. Initial worktree clean at
`40451f2638dcdcfe51070b8146afc930c4a96c99`. Godot4.7.2 `ed1daf0bf`, Windows;
native dependencies unchanged. Applied
[fast-ui-polish](../../../.agents/skills/fast-ui-polish/SKILL.md),
[diagnose-regression](../../../.agents/skills/diagnose-regression/SKILL.md) and
[trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Changes remain uncommitted for user review.
Completed **10:22:23 PM EST (UTC−05:00), December 9, 2026**; elapsed49m9s.

## Spellbook and HUD checks

- Removed the stock Ready button and its occupied rectangle. Double-click,
  Enter/Space and controller Confirm retain the checked MAGIC selection command
  and normal input handoff. Whole-view-v2 keeps its semantic `ready` target;
  older profile control/label metadata is accepted, with the obsolete stock button
  rectangle ignored. This follows the user's explicit follow-up preference.
- Removed the unselected instruction. A genuinely empty book retains its empty
  state. Hover/selected-hover/cursor style variants no longer paint translucent
  row boxes; selected ink and keyboard focus remain.
- The scrollbar is hidden when the actual ItemList range fits the viewport. A
  scrollable book uses a straight light thumb over the classic track. Arrows,
  native scrolling and owner selection remain connected.
- Successful health restoration uses semantic HUD key `magic.restored`, off by
  default. This silences ordinary healing and initial/later regeneration pulses.
  HUD authors can route it to `routine` or `announcement` through the existing
  profile. Failures, resistance and current active-effect disclosure retain their
  existing routes. Only presentation changes; no owner consequence is skipped.

The stock-small course uses the actual seven-spell ordinary book and tests
keyboard/double-click selection without an attack. Populated/custom-profile
courses cover scrolling, confirmation, exact identities, geometry and mod text.
Generated pointer input waits for layout and subtracts ItemList's content scroll.
Early wrong-row/out-of-bounds failures were preview-helper defects, not a broken
gameplay handoff. Native activation also explicitly claims its GUI event before
closing the window. The valid selection remains subject to actual MAGIC checks.

## Casting hands — all five elements

The supplied5.099-second,1280×720,30fps clip identifies itself as DFU1.1.1. It
provides intended appearance, not an execution trace of this project. Bounded
extraction used already-pinned local FFmpeg. Reference/classic files and supplied
media stay read-only; identities and extracted views are retained in the audit.

Local DFU `Assets/Scripts/Game/FPSSpellCasting.cs`, `SetCurrentAnims`,
`UpdateSpellCast`, `AlignLeftHand` and `AlignRightHand` load six single-frame CIF
records, play `0,1,2,3,4,5,0`, and inset records0/5 (also fire4) by the declared
screen-width fraction. `CifRciFile.PaletteName` supplies ART_PAL.COL. Bounded source
decoding confirmed all30 source records exist; source pixels were complete.

The defect was `sampled_frame in p.small`: JSON indices are float-valued and the
sample is an integer. Godot array membership distinguished them, so all five
elements missed their small-frame insets. Poses were pinned to the outer edges.
`membership-before.json` preserves the exact reproduction. The real-owner course
`magic-periodic-headless-abbe01132fb54e4088ae4e4eb63cd4ce` produced16 inset failures
out of221 assertions: actual0 versus expected85.76px in its640px viewport.

The AV renderer now compares validated numeric frame identities explicitly.
Selected offsets, media overrides, mirroring, dimensions and eligible timing are
preserved. There is no decoder rewrite, camera/framing change, timing change,
source mutation or SAVE schema change. A corrected rendered iteration found only
Rect2 precision differences (171.520004 versus171.52); its assertion now uses
numeric approximation and still rejects the original zero inset. Separate test
HUD-reference, initial-focus and pointer-coordinate failures remain preserved.

The direct `hands` course uses complete normal providers, actual paid elemental
casts, CHAR/TIME and the replacement-aware first-person consumer. It captures
all seven eligible steps of all five elements, checks frame/inset, completes
recovery, then tests real healing, initial/later regeneration and opt-in HUD
notifications. Seed, focus, simulation holds, pool setup and disposable grants
are controlled. Actual encounter coordination removes fixture threats. This is
generated-input evidence, not physical-device or whole-feature acceptance.

## Final focused results

All six fresh final commands passed against the current runtime/content and
fixture hashes at the unchanged HEAD above: **740 assertions**, including
**45 retained captures**. Independent report, source-hash, log, capture and scoped
documentation-link checks passed. Reports retain exact input identities.

| Focused course | Mode | Assertions | Run suffix |
| --- | --- | ---: | --- |
| Populated spellbook and affected controls | Headless | 67 | `3d8f0f1dcfa84576a6975755bd53520a` |
| Populated spellbook and affected controls | Rendered | 75 | `c669506831d745babc8b75bd01b192aa` |
| Ordinary book, hidden scroll, hover and activation | Rendered | 16 | `9b58c22143e04b44ab8585ba8953231d` |
| Replacement profile and legacy metadata | Headless | 24 | `56673509d07842ddb9f5861ab41eb907` |
| Five-element hands and restoration routing | Headless | 226 | `6b93512d29e043258c06016d4f1e9336` |
| Five-element hands and restoration routing | Rendered | 332 | `29956f39633f4c97ad54fd0c418f0fb9` |

Reviewed the ordinary book with the pointer over its selected row, the populated
book with its white scrollbar, and the 35-frame elemental contact sheet. The
retained `magic-hands-slow.gif` shows the seven actual magic frames at 4× slower
playback for review; actual gameplay still uses the declared 40ms frame timing.

Compacted sixteen exact owned inactive roots after all launchers returned and the
ordinary engine/decoder inventory was empty. Removed196 disposable files /
7,196,330 logical bytes after archive verification. Independent verification
confirmed145 archived unique-input members,238 retained evidence hashes and the
absence of every planned payload. Post-compaction:270 files /23,143,610 logical
bytes /23,562,176 allocated unique bytes, excluding the small separate audit.
Zero copied full builds/exports remain. Original iteration failures, source/mod/
settings inputs, logs and reviewed captures remain. Exact containment/no-reparse
checks guarded native PowerShell removal; unrelated roots, real player storage,
reference/base/external data and installed tools were excluded. No global or
historical tree scan was repeated.

## Focused commands and limits

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_magic_selection.ps1' -Mode rendered -Stage polish -Interactive
```

This opens a disposable populated review book. Omit `-Interactive` for automatic
checks; `polish-small` uses ordinary grants and `polish-mod` a replacement frame,
labels and layout. Hand review uses `verify_magic_periodic.ps1 -Mode rendered
-Stage hands -TimeoutSeconds 240`, with independent headless owner/geometry checks.

Exact final report identities, current source/fixture hashes, reviewed captures
and cleanup verification are in `main_project/tests/.runs/spellbook-followup-dev/`.
Broader feature/project/regression/corpus/platform checkpoints and Windows debug/
release exports are **deferred, awaiting explicit user instruction and
authorization**. User visual acceptance, parent and milestone completion remain
open. No commit or push was made.
