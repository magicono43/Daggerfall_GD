# Spellbook UI polish — first reference pass

User requested the fast-ui-polish workflow against seven supplied DFU screenshots.
Started **8:07:44 PM EST (UTC−05:00), December 9, 2026**; estimate35–55minutes
after inspection. Initial worktree clean at
`c744bf617b4c749cfd80f67e8e25697452facf06`. Windows, Godot4.7.2 `ed1daf0bf`;
native dependencies unchanged. Changes remain uncommitted for visual review.
Applied [fast-ui-polish](../../../.agents/skills/fast-ui-polish/SKILL.md) and the
bounded [DFU trace](../../../.agents/skills/trace-dfu-behavior/SKILL.md).

## Presentation and retained behavior

- Three centered effect panels, with one/two-line captions and blank unused
  panels. More than three native components remain reachable by scrolling.
- Classic bitmap text, nearest texture sampling and consistent parameter order.
  The previous en dash in settings was unsupported by FONT0003 and selected the
  tiny scalable-font fallback for the entire label. Native ASCII formatting now
  avoids that fallback; unsupported locale glyphs retain the existing font path.
- Current MAGIC quotes beside learned names, subdued unaffordable rows, red
  affordable selection, magicka in a separate right-aligned header, truncated
  long titles and a narrow scrollbar with working classic selection arrows.
- Original stone captions/borders remain when their baseline pixels actually
  match the selected geometry and wording. Replaced artwork, relocated controls
  and localized/custom captions receive explicit text. A synthetic replacement
  frame caught and qualified this distinction; no custom image needs baked labels.
- Clicking an effect opens centered parchment with its actual captured settings
  and replaceable explanatory text. Long descriptions scroll inside the popup.
  Click, Enter and Escape dismiss inspection without readiness or effect work.
- Delete opens a parchment Yes/No confirmation. No has initial semantic focus;
  focus ink appears with keyboard navigation. Cancellation, exact learned identity
  and stale-prompt rejection remain intact. Buttons behind a popup cannot act.
- The book now leaves the real dungeon visible beneath its dimming. The generic
  startup backdrop is hidden specifically for the ordinary spellbook branch.

Explicit Ready remains available under UI-014; successful readiness still passes
through MAGIC and normal input handoff. The preview uses real current spells,
not the reference character's names, spell costs or unsupported Cure Paralysis
family. Instant healing displays N/A for unsupported duration/chance rather than
inventing active parameters. Spell icons still follow authored spell data.
No effect mechanics, baseline learned loadout, balances or SAVE schemas changed.

UI owns only the current rows/quote projections, selection, sort, modal content,
focus and exact pending confirmation. Quote caches serve the visible book and
release on close/retirement. A confirmation exists until cancellation, an owner
result or teardown. Popup epochs reject callbacks from a dismissed prompt even
when the same entry is selected again. No completed-action history is retained.

## DFU description trace and source mapping

Pinned local `reference_material/daggerfall-unity-1.1.1-cve-2025`, MIT:

- `Assets/Scripts/Game/UserInterfaceWindows/DaggerfallSpellBookWindow.cs`,
  `PopulateSpellsList`, `SetupMain`, `SetEffectLabels`, `SpellEffectPanelClick`,
  `ShowEffectPopup` and Delete confirmation: current cost/name rows, three logical
  effect panels, group/subgroup labels, instantiated effect settings, classic
  description tokens and a click-to-close message box. The unchanged external
  `SPBK00I0.IMG`, `ICON00I0.IMG`, `MASK04I0.IMG` supply frame and icons.
- `MagicAndEffects/Effects/Restoration/HealHealth.cs` selects TEXT.RSC1248;
  `Regenerate.cs` selects1266 and `FortifySpeed.cs` selects1238.
- `MagicAndEffects/EntityEffectMCP.cs`, `EntityEffectMacroDataSource`, supplies
  duration/chance base/increase/divisor and magnitude endpoints/increases/divisor
  from that effect's settings. These are classic text tokens with effect-setting
  substitutions, not arbitrary executable spellbook UI code.

The recreation uses the existing DATA text catalog and literal typed substitutions
with project-authored prose for the delivered families. It does not import all
TEXT.RSC macros or copy their unrelated mechanics. The existing external FONT0003,
creation parchment and Yes/No media targets are reused through normal replacement
selection. Reference/base/classic files and the seven external screenshots remain
read-only. Their SHA256 identities are retained in the audit directory.

## Focused verification and reproducible preview

From PowerShell7, the direct course performs only this screen's checks:

```powershell
& 'C:\Users\Kirk\.cache\codex-runtimes\codex-primary-runtime\dependencies\native\powershell\pwsh.exe' -NoProfile -File 'C:\Godot\Projects\Daggerfall_GD\main_project\tools\verify_magic_selection.ps1' -Mode rendered -Stage polish -Interactive
```

Omit `-Interactive` for the automated screen course. Replace mode with `headless`
for the independent owner/input check, or use `-Stage polish-mod` for the narrow
replacement-frame/caption/layout course. Interactive review is disposable: it
installs labeled grants, fixes seed/clock and holds ordinary simulation. It does
not modify real character storage or publish grants to the ordinary starter book.

Selected final reports under `main_project/tests/.runs/`:

| Root | Result |
| --- | --- |
| `magic-selection-rendered-4ad62171e44d49c0b49edcb775a43431` |73/73 rendered stock-screen assertions; final reference captures. |
| `magic-selection-headless-a42348c7784647ef8a778330dd767390` |25/25 actual package media/text/profile and legacy-header assertions. |

Before the optional-header follow-up, independent headless stock65 and rendered
custom25 assertions also passed in `magic-selection-headless-dcc67e2db2d0454d9ded796a5c7a80c0`
and `magic-selection-rendered-8ee69a0baf86483abddaa76ae4087591`. Their custom-frame
captures remain reviewed iteration evidence; they are not counted in the final98
assertions with exact current runtime/fixture hashes. The final follow-up makes
the magicka header opt-in for layouts that declare its rectangle; older layouts
keep their original full-width name. The custom course tests that detached legacy
projection through the actual stock rebuild as well as DATA validation.

Real F, pointer controls, keyboard routes, quotes, selected identity, sorting,
manual reorder, confirmation/cancellation/stale callbacks, actual ranged Ready,
owner cancellation and scope teardown are exercised. Checks include one/three/four
effects, long names and literal braces, long mod prose scrolling, viewport bounds,
smaller UI scaling, legacy v1 profiles without the optional header field and invalid
header geometry. Inspection changes no pools, practice, calendar or RNG state.
The composition includes the complete current adapters/classic content and33
learned entries. Row pricing uses owner point queries on open/book/caster-context
changes, not repeated catalog construction per frame. No performance budget or
comprehensive catalog qualification is claimed.

Launchers verify captured runtime/fixture/classic hashes before returning. Final
headless emits the known Windows certificate-store diagnostic; rendered stderr
and script/resource-leak scans are clean. Generated input is not physical-device
testing. Earlier parse/fixture failures and superseded visual iterations remain
separately recorded. Maintained older selector/mod UI assertions were adapted to
effect panels and parchment; their whole suites were not rerun or counted passing.
Iteration repairs prime the row-cost stamp so the initial poll does not rebuild
controls during the first pointer click, preserve literal braces in owner labels,
and compare numeric JSON coordinates with native pixel metadata without confusing
float/int array identities. Custom-frame captions are independently exercised
through actual DATA/media selection rather than inferred from the stock image.

Reviewed final captures include `spellbook-three-effects.png`,
`spellbook-one-effect.png`, `spellbook-healing-details.png`, all three complex effect
popups, `spellbook-delete-confirmation.png`, long-description end and the synthetic
replacement-frame/details captures. Human acceptance of this visual direction
remains open. Comprehensive feature/project/regression/platform/corpus checks and
Windows debug/release exports are **deferred, awaiting explicit user instruction
and authorization**. Parent IMP-033/milestone status is unchanged.

Cleanup, source freshness, image hashes, compact retained evidence and final
document-link checks are recorded in `main_project/tests/.runs/spellbook-polish-dev/`.
The18 exact owned roots were compacted after every owned launcher returned and
ordinary non-elevated engine/decoder inventory was empty. Path containment,
no-reparse checks, written manifests and verified input archives guarded removal
of282 files /8,014,937 logical bytes. Independent verification checked228 archive
members,178 retained evidence hashes and both final current-source reports. The
post-compaction snapshots retain214 files /6,564,051 logical bytes /6,868,000
allocated unique bytes, excluding the audit directory. No full build/export,
unrelated root or player/reference/external data was removed. See the
[cleanup record](../RUN_ARTIFACT_CLEANUP.md).

Completed the first reference pass **8:47:29 PM EST (UTC−05:00), December9,
2026**; elapsed39minutes45seconds. User visual approval remains pending.
