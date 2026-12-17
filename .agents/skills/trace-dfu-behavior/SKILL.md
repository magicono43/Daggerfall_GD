---
name: trace-dfu-behavior
description: Investigate a specific Daggerfall Unity behavior and trace its callers, assets, data, timing and state changes into an evidence-backed recreation plan. Use for focused DFU research supporting UI or gameplay work; investigation alone does not authorize implementation or adopting DFU mechanics as project design.
---

# Trace DFU behavior

Answer a concrete behavior question with source evidence and an appropriate mapping
to this project's interfaces. Avoid an open-ended audit of DFU or the design catalog.

## Follow the behavior

Start from the requested trigger and outcome. Inspect pinned local DFU first.
Follow the real caller, shared helpers and data lookups. Separate authoritative
changes from presentation and track repetition, cancellation and completion.

For UI, follow the result all the way to what the player sees and hears.
Check the window and inherited controls, string keys and substitutions,
font metrics, layout coordinates, color rules and sound selectors. Trace
when feedback appears, expires or clears, including dismissal, reopen and
restore where relevant. Check which settings or optional features affect it.
In Daggerfall_GD use **Default UI fidelity** in `AGENTS.md` for stock behavior.

Identify relevant resource IDs, archive ordinals, frames, palettes and
transparency. Establish timing units, clock and lifecycle from code and data.
Use screenshots to check the corresponding rendered state.

Keep reference_material, base_data_files and external classic data read-only.
If byte inspection or runtime observation is useful, use bounded readers and
disposable outputs. Do not install a new tool, widen a native adapter or build a
general decoder merely to avoid explaining an unresolved investigation boundary.
Use available tools proportionately and preserve source provenance/licensing.

## Establish what the evidence proves

Distinguish source-observed behavior, runtime-observed behavior, inference and
unknowns. Code inspection alone does not prove original-executable parity or
qualify a malformed/unknown data interpretation. Record the source version and
exact file/function or resource identities so another agent can reproduce the trace.

Where visual evidence and code disagree, investigate the relevant setting,
fallback, platform or source variant. Do not quietly choose whichever result is
easiest to implement. State a remaining material ambiguity and the smallest useful
follow-up observation; do not ask the user to perform tests answerable from source.

## Map into the recreation

Inspect the existing implementation and approved contracts for the affected feature.
Identify which owner validates each fact and which UI/AV consumer presents it.
Explain how original resources and behavior fit the existing data/mod replacement
paths, stable identities, lifecycle and timing interfaces. Prefer reuse over a
parallel source of authority or a speculative framework.

When recurring work matters, distinguish the observable timing requirement
from the Unity implementation. Trace poll frequency, objects visited, hidden
work and resource lifetime. Identify a suitable Godot update trigger, what
must stay current and a parity check for a cheaper design. Cite observed cost
only when measured. Source structure alone cannot establish a speedup.

Apply the project's source and correction policy. Keep differences explicit
and replaceable. A presentation match grants no authority to change gameplay.
Resolve material design conflicts with the user.

Report the relevant call path, assets, timing, source evidence, project mapping
and gaps. If implementation was requested, verify the authorized changes
through the applicable increment or polish workflow. Otherwise stop at the
explanation or plan without production changes or delegation.
