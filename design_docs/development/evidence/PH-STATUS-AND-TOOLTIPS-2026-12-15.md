# Privateer's Hold playtest notes 5 and 6 · December 15, 2026

## What changed

- **Status.** H still opens the summary. Advancing shows “You are healthy.”
  when MAGIC has no symptoms to disclose. This includes silent incubation.
  Both English sources keep the same `healthy` key. Disclosed messages take
  precedence over the empty state. Missing or invalid providers still give
  `unknown_health` and available pools. The sheet's Health dialog uses the same
  [read-only projection](../STATUS_INFO_CONTRACT.md). No condition, RNG, input
  or page logic changed.
- **Hover.** The [Character Sheet](../CHARACTER_SHEET_CONTRACT.md) no longer
  echoes visible captions or values. Accessible names follow the resolved
  captions. Abbreviations still expand, clipped fields and skill rows retain
  full text, and name validation retains its reason. A package can add
  `character` text key `hint.gold` separately from `label.gold`. The existing
  view factory, geometry, catalog and loose precedence remain in effect.
- **Other stock menus.** Classic Inventory tabs, modes and Exit are quiet.
  Gold still updates its details panel. Wagon availability, item names, slots,
  paper-doll details and scroll arrows remain. Spellbook actions, confirmation
  buttons and icon picker footer omit caption echoes. Full spell names,
  clipped action captions, effect details and icon hints remain. Available
  Rest choices omit echoes both on opening and after eligibility refresh.
  Refusal reasons, compressed captions, duration guidance and exact Stop/result
  elapsed times remain. Automap help, unavailable Pause actions and save
  metadata/diagnostics convey additional information and were left alone.

Sheet overflow checks use the current label on a tooltip request. Spellbook
resolves each action caption once on rebuild. Rest reuses the existing
quarter-second eligibility check and the resolved name. Only the tests add
waits. Gameplay polling, owner state, SAVE fields and data record counts are unchanged.

### Changed files

Under `main_project/`, changes are confined to the following files.

- `content/text/status.csv`, `content/ui/status.json`, `content/text/spellbook.csv`
- `scripts/ui/` — `character_sheet_view.gd`, `inventory_classic.gd`, `rest_view.gd`,
  `spellbook_view.gd`, `spellbook_popup.gd`, `spellbook_icon_picker.gd`
- `tests/` — `ph_status_cases.gd`, `magic_conditions_cases.gd`, `ph_character_sheet_cases.gd`,
  `magic_selection_cases.gd`, `physical_spellbook_cases.gd`, `spellbook_polish_cases.gd`
- `tools/verify_ph_character_sheet.ps1` adds the focused `hover` stage.

Under `design_docs/development/`, this note accompanies `STATUS_INFO_CONTRACT.md`,
`MAGIC_CONDITIONS_CONTRACT.md`, `CHARACTER_SHEET_CONTRACT.md` and
`PRIVATEERS_HOLD_RECREATION_REVIEW.md`. The supplied handoff is unchanged.

## Source comparison

Read-only [DFU 1.1.1](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/LICENSE)
source, MIT, under `Assets/Scripts/Game/`. No reference artwork or code was copied.
`DaggerfallUI.cs` 981–998 creates plain buttons. `UserInterface/BaseScreenComponent.cs`
39–41 and 818–822 draws a configured tooltip after its hover delay unless
suppressed. The following files are under `UserInterfaceWindows/`.

| DFU source | Observed behavior |
| --- | --- |
| `DaggerfallCharacterSheetWindow.cs` 134–203, 270, 778–791 | Hotkeys and click handlers, including Level progress and Gold banking, without caption tips. Godot keeps its own bounded level and banking dialogs. |
| `DaggerfallInventoryWindow.cs` 368–383, 470–547, 981–993, 2199–2205, 2244–2259 | Item lists, paper doll and accessory slots carry detail. Gold hover updates the info panel. Ordinary action buttons have no caption tips. |
| `DaggerfallSpellBookWindow.cs` 394–448, 572–574 and `DaggerfallMessageBox.cs` 356–370 | Plain commands and confirmation buttons. Spell, target and element icons have explanatory text. |
| `DaggerfallRestWindow.cs` 147–171, `DaggerfallPauseOptionsWindow.cs` 85–138 and `DaggerfallAutomapWindow.cs` 260–271 | Rest and pause actions use ordinary buttons. Automap supplies specific instructions and shortcuts. |

## Focused verification

Based on `b4cbfa2` plus the working changes. Official Windows Godot 4.7.2
`ed1daf0bf`, D3D12 Forward+ for rendered runs. Launchers used isolated storage,
the DATA opening clock, fixed zero seed and synthetic inputs. Exact roots under
`main_project/tests/.runs/` retain fixture, source, engine and classic identities.
The launchers exclude the Windows root certificate store warning from failures.

| Launcher under `main_project/tools/` | Mode and stage | Passed | Run root |
| --- | --- | ---: | --- |
| `verify_ph_status.ps1` | headless preview | 64 | `ph-status-headless-8c745ff9fdf74bc48cc735532eae71d5` |
| `verify_magic_conditions.ps1` | headless basic | 105 | `magic-conditions-headless-998047c6d863421e8747ccabcc33078e` |
| `verify_ph_status.ps1` | headless mod | 31 | `ph-status-headless-cfb3baac84fd4acaa68c18bf146a99f1` |
| `verify_ph_status.ps1` | rendered preview | 67 | `ph-status-rendered-c03d4631ded4424cae9646c5d68cdfed` |
| `verify_ph_character_sheet.ps1` | headless hover | 104 | `ph-character-headless-091ce35afc4b4bbea1b59e9087085004` |
| `verify_ph_character_sheet.ps1` | rendered hover | 130 | `ph-character-rendered-527e74d9a1714b148ee1e9d56851754d` |
| `verify_ph_character_sheet.ps1` | rendered mod | 98 | `ph-character-rendered-bb8bfea9134f471fb34e3922543cc611` |
| `verify_magic_selection.ps1` | rendered polish-mod | 34 | `magic-selection-rendered-9180b8f24db04e79be73a95f2223be58` |

Ordinary PH supplied the healthy player. The absence test removed MAGIC's
actual section. A package supplied “You feel well.” and French text won
when requested. Controlled spell definitions exercised real exposure, delayed
symptoms, unchanged illness state and RNG on inspection, and a disclosed
residual poison alongside a hidden disease.

The first headless hover run `ph-character-headless-ef0d6fb74f954ebfb34575e841c3e415`
caught a blank icon name. Both stock sources used an untyped index. Correcting
the existing `labels.icon_number` reference to `{index:string:plain}` restored
“Spell icon 1”. The passing hover runs checked both catalog and consumer.
The icon correction did not change the earlier Status or condition inputs.
Later Spellbook test edits did not change the stock and sheet runs' dependencies.

Rendered tests waited beyond the configured delay, checked GUI picking and
counted visible popup panels. Gold 150 and Level 1 stayed visible, with
identical hover captures and correct dialogs by click and Enter. STR expanded.
Inventory Use, Spellbook Delete → No, icon picker Cancel and Rest → duration →
Back worked. A controlled refusal showed a reason until the next eligible
read. The sheet package displayed “Coins” and a separate banking hint,
plus a deliberately clipped Level value. A replacement Spellbook frame
showed the full clipped “Change sorting order” hint and no hint for “Leave”.

### Repeat the two stock previews in PowerShell

```powershell
$pwsh = "$env:USERPROFILE\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe"
& $pwsh -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_status.ps1' -Mode rendered -Stage preview
& $pwsh -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_character_sheet.ps1' -Mode rendered -Stage hover
```

After all launchers exited, verified containment, no reparse points and no
active engines or decoders. Verified 78 ZIP members before removing 119 runtime
and cache files across those nine roots. Retained 102 files (2,938,023 logical
bytes), including original reports, captures, inputs and retention manifests.
No builds or exports were produced. Historical roots and player data were untouched.

Human playtest and physical device acceptance remain open. No native save
compatibility claim. Comprehensive regression, stress and platform checks,
PH-25 and Windows debug/release exports remain deferred pending explicit
user instruction and authorization. PH-21 and other playtest items are separate.
