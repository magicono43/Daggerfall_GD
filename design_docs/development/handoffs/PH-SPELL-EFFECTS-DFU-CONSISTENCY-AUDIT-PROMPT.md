# Spell effects — DFU consistency and player-facing text audit

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Audit every previously delivered spell effect against the pinned Daggerfall
Unity (DFU) 1.1.1 build.** Tell me what still needs work, especially **what
players read, how it is worded and formatted, and when they see it**. Include
the seven recently delivered effects. Use Explore Privateer's Hold (PH) as
the main playable route. Give me a prioritized plan I can use to commission
fixes. **This assignment authorizes the audit and a written report only.**
Leave game code, content, tests, translations and project decisions unchanged.

## Starting point

Follow [AGENTS.md](../../../AGENTS.md), especially Default UI fidelity, and
use [trace-dfu-behavior](../../../.agents/skills/trace-dfu-behavior/SKILL.md).
Record the actual revision and relevant local changes. Preparation saw
`d95edb2`. Preserve existing work and keep all reference and classic data
read-only. Godot paths below start at `main_project/`.

Start with [IMP-033](../tasks/IMP-033.md), [IMP-034](../tasks/IMP-034.md)
and [IMP-058](../tasks/IMP-058.md). Follow [IMP-040](../tasks/IMP-040.md)
and [IMP-064](../tasks/IMP-064.md) for movement and utilities. Use the
[magic specifications](../../design/systems/MAGIC/), applicable
[approved gameplay decisions](../../design/GAMEPLAY_DECISIONS.md),
[architecture](../../analysis/architecture/ARCHITECTURAL_DECISIONS.md)
and [authoring guide](../../../main_project/content/magic/README.md).
Check the [earlier audit](../evidence/PH-MAGIC-SYSTEM-AUDIT-2026-12-16.md),
[follow-up repairs](../evidence/PH-MAGIC-FOLLOWUP-2026-12-16.md) and
[seven-effect delivery](../evidence/PH-SEVEN-SPELL-EFFECTS-2026-12-17.md).
Reconcile earlier findings with today's implementation. Flag closed issues,
partial fixes and regressions without treating earlier recommendations or
passing tests as user approval.

## Establish coverage before drawing conclusions

1. Inventory shipped effects, variants, recipes and grants from
   `scripts/magic/definitions.gd`, `content/magic/`, the classic spell importer,
   `content/scenarios/ph_geometry.json` and NPC loadouts. Join by stable IDs,
   provider, variant and classic type/subtype, following the importer's signed
   subtype convention. Spell names alone are ambiguous. Distinguish an effect
   from a spell containing it and a learned entry displaying that spell.
2. At preparation the authored `magic.definitions` additions contained **130
   effects and 137 spells**. PH had **45 grants**. Just **60 effect IDs**
   had a direct `effects.<id>.description` key in `content/text/spellbook.csv`.
   Recount, account for imports and trace shared captions, provider fallbacks,
   prepared variants and generated rows before reporting gaps. A direct key
   count cannot establish what appears. Explain count changes.
3. Account for **every effect ID** in a compact table or linked appendix.
   Give its DFU counterpart or closest analogue, reach, text source, wording
   and layout verdict, behavior verdict, evidence type and finding IDs.
   Mark missing equivalents and unknowns explicitly. Map each PH grant to
   its effects, including all slots of mixed spells.
   Distinguish PH, other player routes, NPC-only, authored/mod-only,
   data-only and unavailable. Group identical paths only if all IDs remain
   findable and their text, settings and trigger differences are covered.
   Include healing, damage, attributes, resources, conditions, defenses,
   control, travel, illusion, detection, social, object, door and soul effects.
   Include Light's existing text and feedback. Its redesign remains deferred.
   Leave MageLight, new effect implementation, Spell Maker UI, general menu
   redesign and unrelated NPC work outside scope.

## Follow the actual text from source to screen

Use stock English first. Begin with one older healing spell and one effect
with no obvious description key. Work each example from the list through
inspection, casting, feedback and dismissal. Apply the same comparison to
the remaining inventory. Cover these distinct surfaces.

- **Book and tooltips.** Compare spell names, cost prefixes, available
  magicka, effect captions versus full titles, target and element labels,
  icon tooltips, hover and selection colors, price breakdowns and missing
  effect fallbacks. Check for internal IDs leaking into player text.
- **Description parchment.** Compare exact title, prose, values and order of
  Duration, Chance and Magnitude. Preserve intended line breaks and blank
  lines in paired preformatted examples. Check sentence case, punctuation,
  quotes, spaces, range separators, units, singular/plural, per-level
  divisors, zero and unused fields, N/A, repeated values in prose, centering
  versus left alignment, font, scale, margins, wrapping, clipping, scrolling
  and dismissal. Separate authored breaks from automatic wrapping.
- **In play.** Trace ready, target, release, payment, rejection, failure,
  resistance, immunity, reflection, absorption, successful application,
  recast, early break, expiry, cancellation, Dispel and restore where
  applicable. Include object pickers, prompts, HUD notices, active-effect
  names/icons, lifetime or charge labels and warnings. Check channel,
  trigger, ordering, cue, duration, suppression, duplicates, overwrites,
  focus and return to play. Record intentional silence. A submitted string
  or debug reason may never be visible. Preserve hidden-effect disclosure.
- **Meaning.** Verify that text describes actual targets, elements, cost,
  chance, power, duration, stacking, restrictions and outcomes. Prioritize
  discrepancies that could change a player's decision. If mechanics differ,
  explain the smallest relevant difference and whether it is approved.
  Recommend the closest accurate DFU-style copy. Separate requests for a
  gameplay decision from safe presentation corrections.

### Primary comparison sources

Under [DFU Assets](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/),
trace `Scripts/Game/UserInterfaceWindows/DaggerfallSpellBookWindow.cs`
through the effect panel, tooltip and `SetTextTokens` calls. Inspect
`DaggerfallMessageBox.cs`, `DaggerfallHUD.cs`, `Scripts/Game/UserInterface/`
(`PopupText.cs`, `HUDActiveSpells.cs`), `Scripts/Game/MagicAndEffects/`
(`Effects/`, `EntityEffect.cs`, `EntityEffectManager.cs`) and actual callers.
Follow each effect's **SpellBookDescription**, distinct from its Spell Maker
description. Trace `Scripts/Game/TextManager.cs` and `Scripts/Utility/`
(`TextProvider.cs`, `MacroHelper.cs`, `MacroDataSource.cs`,
`DaggerfallSpellReader.cs`) into the active localization and classic fallback.
Read [the localization files](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/)
including `Internal_RSC.csv`, `Internal_Strings.csv` and `Internal_Spells.csv`.
Parse quoted multiline CSV properly. Resolve macros against equivalent spell
settings and distinguish layout tokens, CSV escaping and literal punctuation.
Identify the actual winning source. Label reconstructions and uncertain
substitutions explicitly.

On Godot's side trace `scripts/ui/spellbook_text.gd` (`describe`),
`spellbook_view.gd`, `spellbook_popup.gd`, `scripts/data/text_catalog.gd`,
`content/text/spellbook.csv`, `content/ui/spellbook.json` and
`scripts/av/spellbook_art.gd`. Continue through `scripts/magic/`
(`spellbook.gd`, `casting.gd`, `health_effects.gd`, `timed_effects.gd` and
the family owner), `scripts/session/session_shell.gd`, `scripts/ui/gameplay_hud.gd`,
`hud_notices.gd`, `scripts/char/vitals_view.gd`, `content/ui/hud.json` and
relevant LOC profiles. Check localized strings, literal fallbacks and code
that joins or filters them. Flag fixes that should live in a shared formatter
versus one effect's copy. Preserve stable keys, typed placeholders, literal
mod text, package and loose precedence and learned/save compatibility.

### Specific leads to verify

- Compare Heal Health (RSC 1248) to both lesser and full variants. Look for
  differences between the two-line panel caption and popup title, and how
  magnitude ranges and per-level prose expand.
- Compare DFU's localized target/element tooltip methods with assignments
  in `spellbook_view.gd`. Check the actual hover result. Look for generic
  detail rows that hide missing prose or duplicate an authored formula.
- Inspect Jumping (1277), Tongues / Comprehend Languages (1305) and Sphere
  of Negation / Disintegrate (1215). DFU copy may promise a different jump
  boost or translation ability. Check whether Chance represents a cast roll,
  an encounter score bonus or a later defensive roll. Show how to preserve
  DFU's voice without misleading the player.
- Compare the current direct Open and Lock grants to the separately
  supported prepared versions. Check target instructions, charge and payment
  wording against each route. Check Normal versus True concealment, warning
  suppression, HUD overflow and the seven new effects alongside older ones.
  Verify each lead independently and continue through the full inventory.

## Evidence and delivery

Cover the full inventory by source and data inspection. Reuse compatible
captures and reports after checking the exact surface, settings and inputs.
For example, the December 17 stock book, description and active-effect
captures are under `main_project/tests/.runs/magic-utility-rendered-72d495cf888f4f2faa571979f850ab58/`
if still available. Compare representative Godot and DFU states at equivalent
logical scale. Use available screenshots and source measurements. State
what was observed live, reconstructed, inferred or left unverified.

Use only proportionate focused checks for unresolved findings. Smoke-test
setup first. Inspect current launchers and fixtures before choosing a route.
Choose only relevant selectors from the repository root. Examples include
the following routes.

```powershell
& ./main_project/tools/verify_magic_selection.ps1 -Mode rendered -Stage polish
& ./main_project/tools/verify_magic_utility.ps1 -Mode rendered -Stage seven-book
& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage locks-open
```

Separate fixture grants and controlled clocks from ordinary play. Keep
storage disposable. Record exact new roots, settings and findings. Follow
[cleanup policy](../RUN_ARTIFACT_CLEANUP.md) only for this audit's outputs.
Comprehensive qualification, broad suites, corpus sweeps and Windows exports
remain deferred awaiting explicit user instruction and authorization.

Write a dated `PH-SPELL-EFFECTS-DFU-CONSISTENCY-AUDIT-YYYY-MM-DD.md` in
[development evidence](../evidence/). Lead with the highest-impact findings,
coverage totals and recommended fix order. Include the inventory, paired
text examples, visual comparisons and a clear list of remaining unknowns.
For each actionable finding give a stable ID, priority, confidence, affected
IDs and reach, trigger, exact source paths and keys or RSC numbers, current
and DFU output, player impact, **specific proposed wording or layout**,
suggested owner and a small regression check. Cite short exact excerpts
where needed. Rank misleading instructions, wrong values and unreadable
text above cosmetic differences. Consolidate shared causes, list affected
exceptions and suggest small follow-up batches in dependency order.
Separate confirmed defects, intentional differences, unresolved decisions,
optional improvements and already-fixed issues. Include matches so I can
see what can be left alone.

Leave changes uncommitted. Return the report link, the most useful fixes,
a short human comparison route and any decisions I need to make. Do not
implement fixes or advance parent, PH-21 or milestone status.
