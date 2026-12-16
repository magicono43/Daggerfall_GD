# Privateer's Hold — Magic, spell effects and performance audit

Work in `C:\Godot\Projects\Daggerfall_GD` on Windows with Godot 4.7.2.
**Audit the existing magic system and recommend the most valuable fixes and
optimizations.** Use the current implementation as evidence. I want to know
what players experience, where behavior differs from Daggerfall Unity (DFU),
which differences matter, and how the code could be faster, more reliable
and easier to mod. Start with the Open spell example below, then review the
other implemented families. This assignment is for the audit and a written
report. Leave gameplay, content, test and performance changes for follow-up.

## Scope and authority

Follow [AGENTS.md](../../../AGENTS.md). Recheck the working tree and record
the revision audited. Preparation saw `03af22b`. Use the repository skills
for [DFU tracing](../../../.agents/skills/trace-dfu-behavior/SKILL.md),
[mod review](../../../.agents/skills/review-mod-support/SKILL.md) and
[performance review](../../../.agents/skills/review-performance/SKILL.md)
for their relevant analyses. The audit scope above governs delivery.

Start with [IMP-033](../tasks/IMP-033.md), [IMP-034](../tasks/IMP-034.md)
and [IMP-058](../tasks/IMP-058.md). Follow their current delivery records,
applicable [MAGIC specifications](../../design/systems/MAGIC), approved
[decisions](../../design/GAMEPLAY_DECISIONS.md) and family contracts as needed.
Use the [content guide](../../../main_project/content/magic/README.md) as an
index. Reconcile it with the actual published definitions, handlers and callers.
Paths beginning with `res://` below are relative to `main_project/`.

Cover implemented magic across the game. Use Privateer's Hold for practical
reproduction. Distinguish learned, NPC-only, mod-only, data-only and unavailable
paths. Group aliases sharing a handler, but check whether different data changes
behavior. Identify missing wiring separately from documented future work.
DFU is a comparison baseline. Preserve approved project differences and give
moddability highest priority. Keep all reference and classic data read-only.

## First worked example — How should Open work and what should it say?

I'm open to changing how Open works. DFU's approach feels awkward to me,
but I want consistency wherever it helps the player. Explain the current
experience in plain language. Compare keeping our mechanics with clearer
feedback, following DFU more closely, and a simpler alternative if warranted.
Recommend one and explain why. If two options already coincide, say so.

Trace from both spellbook entry paths through readying, the paid cast,
preparation, door activation and the final HUD. Separate “spell selected”
from “Open is now prepared” and “the door resisted.” Compare these DFU
English strings against the text the player actually sees.

| DFU event | Localization key | DFU English |
| --- | --- | --- |
| Successful player preparation | `readyToOpen` | “Ready to open.” |
| Failed effect chance at preparation | `spellEffectFailed` | “Spell effect failed.” |
| Door too powerful when activated | `openFailed` | “Lock is too powerful.” |

Check [Open.cs](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/Scripts/Game/MagicAndEffects/Effects/Mysticism/Open.cs)
and [Internal_Strings.csv](../../../reference_material/daggerfall-unity-1.1.1-cve-2025/Assets/StreamingAssets/Text/Master%20Localization%20CSV%20Files/Internal_Strings.csv).
Verify trigger conditions, timing, channel, successful activation or silence,
recasting and cancellation. If our rules lack a corresponding DFU branch,
explain why. Prefer DFU wording where it accurately describes the action.
If the recommended design changes when or how a door is targeted, show the
exact messages and timing that would make that sequence clear.

Start at `res://scripts/magic/casting.gd` (`feedback`),
`res://scripts/magic/object_spells.gd`, `res://scripts/loc/mechanisms.gd`,
`res://content/loc/mechanism_profiles.json`, `res://scripts/ui/gameplay_hud.gd`
and `res://content/ui/hud.json`. One lead is the stock `open_failed` text,
“The lock is too difficult for the prepared Open spell.” Verify the full
route, including generic messages, filtering, overwritten notices and
modded wording. Record exact current and recommended text per event.

Check [object utility rules](../MAGIC_OBJECT_UTILITY_CONTRACT.md) and the
[December 16 interaction decisions](../evidence/PH-CONTEXT-INTERACTIONS-2026-12-16.md).
Treat the Grab/Talk versus Info distinction as an intentional current decision.
For each option compare player inputs, target selection, when magicka and
charges are spent, failed or canceled attempts, recasts and simultaneous
Open/Lock preparations. Include mod and save consequences. Identify any
decision a redesign would supersede and leave it for my approval.
Inspect `res://tests/ph_lock_cases.gd` for what the fixtures actually prove.
Useful focused entry points from the repository root are
`& ./main_project/tools/verify_magic_objects.ps1 -Mode headless -Stage doors`
and `& ./main_project/tools/review_ph_hud.ps1 -Mode rendered -Stage locks-open`.
Check whether each starts with a prepared power or exercises the cast itself.
Use a short real cast to fill any presentation gap where practical.

## Audit the rest of the system

1. **Definitions and casting.** Map stock spells and effect families to their
   source, school, costs, scaling, eligible targets, delivery and actual
   consumers. Trace selection, affordability, release, interruption, recast,
   magicka, practice and RNG. Check self, touch, projectile, area and combined
   effects, including player and [enemy casting](../ENEMY_SPELLCASTING_CONTRACT.md).
   Look for duplicate payment, mismatched displayed costs, missed targets,
   friendly-fire errors and inconsistent application order.
2. **Effects.** Review immediate and periodic damage, healing, regeneration,
   drain/transfer, attributes, fortification, conditions and cures, paralysis,
   silence, Free Action, defenses, countermagic, concealment, detection, light,
   social effects, traversal, Recall, object utility and soul capture where
   delivered. Check chances, magnitude, duration, stacking, replacement,
   resistance, reflection, absorption, dispelling and expiry. Follow actual
   consequences into the receiving owner. Compare high-risk branches to DFU.
   Include normal versus True Invisibility on attacking or casting.
3. **Player feedback.** Extend the Open comparison to other implemented
   spells and shared events. Review spellbook descriptions, effect names,
   status and icons, prompts, exact wording, sound and visuals. Flag missing,
   misleading, duplicated or overly technical feedback and cases where silence
   is intentional. Trace localized text, hardcoded fallbacks and overrides.
4. **Reliability and mod support.** Check session transitions, death, rest,
   time advancement, pause, interrupted work, save/load and cleanup. Look for
   expired effects still acting, duplicate ticks, leaked state and lost or
   replayed consequences. Apply [state lifetime](../STATE_LIFETIME_POLICY.md).
   Review stable IDs, validation, replacement precedence, source matching,
   hardcoded assumptions, duplicated formulas and extension points. Explain
   concrete failure modes and recommend the smallest effective correction.

Account for recent [casting during paralysis and climbing](../evidence/PH-PLAYTEST-FOLLOWUP-2026-12-15.md),
[physical spellbook use](../evidence/PH-27-PHYSICAL-SPELLBOOK-FOLLOWUP-2026-12-13.md)
and [error recovery](../evidence/PH-GAMEPLAY-ERROR-RECOVERY-2026-12-16.md).
Use newer decisions when older evidence disagrees.

## Dedicated optimization review

Follow [performance engineering](../PERFORMANCE_ENGINEERING.md#local-profiling).
Review the [first Imp](../evidence/PH-IMP-AUTOMAP-PERFORMANCE-2026-12-11.md)
and [concealment](../evidence/PH-CONCEALMENT-PERFORMANCE-2026-12-11.md)
repairs before recommending changes. Recheck whether those paths still apply.

- Trace what runs per frame, physics step, cast, target, magic round and
  active effect. Look for idle work, repeated scans, duplicate queries,
  deep copies, allocations, unnecessary HUD updates, expensive AI spell
  selection, first-use loading and avoidable settlement or validation work.
  Separate ongoing costs from first cast, impact, expiry and restore spikes.
- Pick the most promising paths for a small measured comparison using existing
  instrumentation. Examples include idle versus active effects, first versus
  repeated casts, or one versus several affected actors. Keep input, seed,
  cache state where applicable, build and capture settings comparable. Keep
  physics at 60 Hz. Measure in isolation and pair cost with correct outcomes.
- Report actual timings, query counts or allocations where available, with
  workload and limits. Separate measured costs from suspected ones. For each
  material opportunity give the change, likely benefit, risk, dependencies
  and a focused way to verify it. Include freshness and invalidation for
  proposed caches. Preserve gameplay timing, owner validation, RNG order,
  mod overrides and SAVE. Don't claim a speedup without before/after evidence.

## Deliverable

Write one dated Markdown audit in `design_docs/development/evidence/`.
Lead with the highest-impact findings and a short recommended work order.
Include a coverage table by family, the Open design recommendation, a player-facing
text comparison table, a ranked optimization section and unresolved questions.
For each actionable finding give a stable ID, priority, confidence, player or
modder impact, exact source locations, expected and actual behavior, proof or
short reproduction, suggested correction and regression check. Consolidate
shared causes. Distinguish confirmed defects, suspected issues, intentional
differences, planned gaps and optional improvements. Say what was inspected,
observed in-game, inferred or left unverified.

Use focused source inspection, reusable evidence and only proportionate
disposable checks for individual findings. Start small and stop dependent
checks on setup failure. No comprehensive qualification, broad test or
performance matrices, corpus sweeps or exports. Clean only current-task
outputs per AGENTS.md. Leave changes uncommitted. Return the report link,
top recommendations, evidence limits and any decisions I need to make.
