---
name: fast-ui-polish
description: Polish an existing UI against reference screenshots and user feedback. Use focused rendered comparisons and interaction checks for presentation changes. Use the implementation workflow for new features or owner changes.
---

# Fast UI polish

Keep the iteration to the requested screen or related controls. Preserve user
changes, behavior, owner boundaries and mod overrides. Screenshots guide
appearance without expanding scope. Reuse existing fonts, decoders and styles.
Aim for 5–15 minutes on ordinary tweaks. Explain material extra work if the
change needs functional repair.

## Compare the same state

- In Daggerfall_GD follow **Default UI fidelity** in the repository's
  `AGENTS.md`. Locate the corresponding DFU window, shared controls and
  resources. Use the user's reference and approved differences. Keep the
  original assets read-only.
- Match the content, locale, display settings and interaction state. Measure
  in logical UI coordinates, accounting for viewport margins, aspect correction
  and scaling. Compare glyphs, baselines, row spacing, padding and bounds.
  Check the first and last rows of lists and short and long variants as relevant.
- Use current code and disposable storage. Check what the launcher actually
  runs. Prefer a direct preview and add a narrow selector only if worthwhile.
  Preserve normal verification entries and verify prepared inputs are current.
- Capture after layout and drawing settle. Inspect the render alongside the
  reference, fix discrepancies within scope and recapture before handoff.
  Exercise affected handlers, including edges, focus, scrolling, clipping,
  confirm and cancel. Check sound, timing and transient states in motion.
- If drawing or resource use changed, check idle, close and reopen for repeated
  work, stale state and duplicate callbacks. Preserve background obligations.
  Pure appearance changes need no benchmark.

## Verification and handoff

Reuse unaffected evidence with its identity and reason. Batch compatible
changes. If behavior, validation, ownership, publication, persistence or
lifetime changes, expand targeted checks and cover the defect at its boundary.
Keep assertions and named gates intact. Broader regressions, comprehensive
checks and exports require explicit authorization for that scope.

Show the current screenshot and a reproducible preview command. On Kirk's
machine give full paths to PowerShell 7 and the script. Label controlled states
and simulated input. Record checks, differences and deferred work. Ask for
feedback on the specific visual change and leave acceptance to the user.

Leave changes uncommitted unless requested. Clean only authorized, inactive
outputs created by this task. Preserve compact evidence, unique inputs and
uncertain roots. Skip historical inventories, rehashes and global storage totals.
