# Character Sheet dialog refinement — December 8, 2026

User supplied17 DFU captures and requested the behavior/content of Name, Level,
Gold, Health, Affiliations, four skill groups and eight attributes. Started
**17:46:41 EST (UTC−05:00)** with a clean working tree. Estimated35–55 minutes
after the initial trace. This is a bounded UI refinement, not full IMP-039,
comprehensive verification, Windows export qualification or human acceptance.

## DFU evidence and project mapping

Pinned source: `reference_material/daggerfall-unity-1.1.1-cve-2025/`.

| Trigger / source | Observed behavior and recreation |
| --- | --- |
| `DaggerfallCharacterSheetWindow.NameButton_OnMouseClick` | Input message box with current name and localized label. Stock recreation now uses one inline label/editor row in shallow parchment, preserving the existing CHAR-007 validation, IME, cancel, expected revision and native name persistence boundaries. |
| `ShowSkillsDialog`, `TextProvider.GetSkillSummary`, `DaggerfallSkills.GetPrimaryStat` | Skill name, live percent and primary-attribute abbreviation; miscellaneous pairs alternate across two columns. Hand-to-Hand adds a base damage-range footer. Recreation uses stable current career groups/live CHAR values, validated DATA display mappings and COMBAT's same resolved `RULE.hand_range` calculation. No formula copied into UI. |
| `AddAttributePopupButton`, `StatButton_OnMouseClick`, `TextProvider.GetStatDescriptionTextID` | Text records0–7 are selected by attribute and expanded through the Stats macro context. `Internal_RSC.csv` contains their descriptions and `%str/%int/%wil/%agi/%end/%per/%spd/%luc`, `%ark`, `%dam/%enc/%spc/%spt/%mad/%thd/%hea/%hmd` fields. `DaggerfallStatsMCP` selects localized decile ratings from `Internal_Strings.csv`. Recreation publishes literal descriptions/ratings/templates in DATA and checked catalog keys, with current owner numbers inserted once. No generic classic macro executor is added. |
| `LevelButton_OnMouseClick` | DFU independently displays fractional progress from `(S-S0+28)/15`. CHAR-014/RULE-007 require shared resolved thresholds, preserved earned target/backlog and progress toward the next unearned level. That owner integration is not delivered, so recreation retains actual level/pending count and explicit unavailability rather than fabricating86% or importing a conflicting UI-only formula. |
| `DaggerfallBankingWindow.CreateBankingStatusBox/GetLoansLine` | Four columns at native60px stops; `None` follows only a known empty bank query. Recreation shows the four headings and the current banking-unavailable message. Physical coins remain the real ITEM overview value. No false empty account/loan state is created. |
| `HealthButton_OnMouseClick/CreateHealthStatusBox`, `ShowAffiliationsDialog` | Health reuses the existing checked Status condition projection. Missing MAGIC conditions remain unknown, not a claim that full HP means healthy. Missing guild/FACT membership information remains unavailable, not an assertion of no affiliations. |

DFU's description and rating wording is presentation evidence; it does not certify
that every described future mechanic is implemented. Derived damage/capacity,
resistance/agility, growth/healing and pools use current CHAR results, including
resolved formula overrides. Growth retains permanent Endurance as its owner input.
Hand damage is the skill-based base range, before Strength/swing/target/critical
adjustments. No gameplay formula, progression state, reward or SAVE schema changed.

Descriptions retain native line breaks and centered headings, with left-aligned
body text. Popups fit content, then scroll within validated limits. Name edits
keep the current input when validation fails. Ordinary skill rows dismiss on a
fresh click/Confirm; a row with differing permanent/live values retains its
UI-012-D02 detail path. Existing keyboard/controller focus rules, scope retirement,
Inventory return, click-anywhere information dismissal and held-input guards remain.

## Mod and lifetime boundaries

See the updated [contract](../CHARACTER_SHEET_CONTRACT.md). New required
`ui.character:profiles/details` is independent of the existing default layout
profile. All35 governing display mappings, eight descriptions/titles/ten-word
rating arrays,13 templates and dialog dimensions are validated before publication.
Ordered package/loose overrides and109 new typed/literal `character` catalog keys
use existing infrastructure. Unknown identities/placeholders, incomplete ratings
and widths too narrow for the editor reject. Decile indices clamp at both ends,
avoiding DFU's high-value sentinel array overflow for modded attributes. Inserted
text cannot become code or a second macro substitution; literal braces stay literal.

Provenance in the record distinguishes DFU MIT source/mapping implementation from
classic-derived description vocabulary supplied by its localization files. This
is no new license grant for classic assets. Reference/base/external data remain
read-only; no original image/archive is bundled.

CHAR's sheet read adds six detached scalar formula results. COMBAT's new
`hand_damage_projection` validates current player/session and returns the base
range plus scope/actor/revision/content; foreign or unavailable state rejects.
Neither read creates an operation, receipt, cache history or SAVE payload. The
current dialog/model exists only until dismissal, close, replacement or retirement.
The data record has the existing immutable publication lifetime.

## Focused verification

Godot4.7.2, real ordinary Explore Privateer's Hold entry, fixed seed/DATA opening
clock, external `C:/Games/Daggerfall/arena2`, isolated disposable storage. Launchers
record exact source/native DLL/engine/classic hashes and reject changes during a
run. Rendered Windows/D3D12 and headless are independent commands, not inferred
from one another. No physical-controller or human acceptance claim is made.

| Run root under `main_project/tests/.runs/` | Result / scope |
| --- | --- |
| `ph-character-rendered-3f3de4babb624f2986f99f1e37bde58b` | Initial candidate rejected: a trailing bare CR in DFU's final Agility rating was retained during text extraction. Trimmed the source rating and corrected the generated catalog. Original failed report preserved; no runtime error or partial publication. |
| `ph-character-rendered-0b2406a031a44a64b863de8a9f0a8d5e` |111 passing development preview assertions, before dismissal/long-text refinements. |
| `ph-character-headless-c9aaa3f13e2b4bea8f0238792f05ea52` |97 passing development assertions, including content fit, all eight expansions, skill columns, actual range/current-scope rejection, inline input, unknown banking, long-text scrolling and unchanged time/vitals/practice. |
| `ph-character-headless-10b50d5137af463abef380b001ed5f1b` |87 passing development assertions through an actual installed `sheet.fixture` package. Its `MIGHT` title and all-Luck display mapping reach real controls; existing default-profile/loose geometry/factory paths remain valid. Malformed detail mapping/placeholders/ratings/narrow geometry reject. |
| `ph-character-rendered-8be0f0f556eb42c2921d10f25c5dbba8` |115 passing development Windows preview assertions. Capture inspection found an omitted Agility explanation phrase sharing a source line with a macro; restored it and added maintained coverage. Also corrected the baseline career label to Hand-to-Hand. |
| `ph-character-rendered-76d88455aa27493d9b7650dea79fb2e9` |116 passing final-code Windows preview assertions. Actual native Name hit region, Enter/cancel/invalid rename, keyboard and simulated selected-controller paths, all attribute headings/live values and complete Agility explanation, group column counts/percent/attribute cells, real Inventory return and CORE cover, remap/retirement, long-text scrolling and content-size checks.16 actual captures retained. |
| `ph-character-headless-2bcdb65d5dca474daa014006187912dc` |88 passing final-code installed-package assertions, including the Agility text repair. |

Final-code headless and rendered commands total204 assertions. Prior development
passes are supporting evidence only. Inspected captures for inline Rename,
Strength/Endurance and the other attribute layouts, Major's hand range,
Miscellaneous's two columns, banking headers and rejected name input. Only the
known OS certificate-store diagnostic occurred; launchers reject other engine or
script errors. Earlier native save/load and full mod-review results remain prior
evidence, not newly repeated qualification. No unrelated suite or export ran.

Reproduce the focused rendered preview in PowerShell7:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_ph_character_sheet.ps1' -Mode rendered -Stage preview -TimeoutSeconds 240
```

Append `-Interactive` to remain in disposable gameplay for review; the default
documented Character Sheet binding is **N** and current remapping remains honored.
For the independent installed-data case, use `-Mode headless -Stage mod`.

Full advancement/allocation, bank/guild/condition owners and Spellbook/Log/History
remain explicit integration obligations. Comprehensive presentation/project
matrices, exported Windows checks and broader native continuation qualification
are **deferred, awaiting explicit user instruction and authorization**. The user
still judges appearance. Parent task/milestone readiness is unchanged.

Changed production files: `character_sheet_view.gd` and `character_sheet_model.gd`
(rendering/composition); `actor_state.gd` and `physical_settlement.gd` (bounded
read-only projections); `character_sheet_profile.gd`, new `character_details.gd`
and `content/ui/character_details.json` (validated replaceable metadata);
`content/text/character.csv` (109 catalog keys) and `content/char/career.json`
(Hand-to-Hand spelling). Maintained `ph_character_sheet_cases.gd` coverage and the
Character Sheet contract/IMP-039 contribution notes accompany them. No commits,
branch switches, exports or unrelated gameplay changes were made.

Compacted exactly seven owned inactive run roots after launchers returned and the
ordinary engine/decoder inventory was empty. Removed67 reproducible files /
2,558,653 logical bytes, after verifying49 archived unique-input members and97
retained evidence hashes. Retained111 files /4,831,641 logical bytes in those
roots (excluding small shared ledgers); allocated storage unmeasured. Captures,
logs, failures, identities and unique disposable inputs remain. Containment and
no-reparse checks guarded each runtime-tree removal. No shared cache, installed
tool, real player storage or earlier/unrelated root was touched. Receipts:
`main_project/tests/.runs/ph-character-dialog-dev/cleanup-verification.json` and
`ph-character-dialog-final-dev/combined-cleanup.json`. Final source freshness
rechecked all493 recorded runtime inputs with no changes; `git diff --check`
passed. Comprehensive gates remain deferred as stated above.

Completed **18:04 EST (UTC−05:00)**, approximately17½ minutes elapsed. The existing
owners and preview launcher made this shorter than the initial estimate. Changes
are uncommitted and ready for the user's appearance review.
