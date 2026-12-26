---
name: fast-ui-polish
description: Refine existing UI against screenshots or feedback with focused render and interaction checks. Use implementation guidance for features or owner changes.
---

# Fast UI polish

Stay on the requested screen or related controls. Preserve user changes, behavior,
owner boundaries and mod overrides. Reuse fonts, decoders and styles. Aim for
5–15 minutes on ordinary tweaks. Explain material extra work for functional repair.

## Compare the same state

- Follow [Default UI fidelity](../../../AGENTS.md#default-ui-fidelity).
  Locate the active DFU window, shared controls and resources by handler,
  string key or asset ID. Check parent layout and inherited defaults before
  attributing a difference to the local control. Honor the user's reference
  and approved differences without expanding scope. Keep assets read-only.
- Match content, locale, settings and interaction state. Measure in logical
  coordinates accounting for viewport margins, scaling and aspect correction.
  Compare glyphs, baselines, row spacing, padding and bounds. Check first/last
  rows and short/long variants where relevant.
- Check what the launcher runs and that prepared inputs are current. Prefer
  a direct preview with disposable storage. Add a narrow selector only if
  worthwhile and preserve normal verification entry points.
- Capture after layout and drawing settle. Compare side by side, fix in scope
  and recapture. Exercise affected handlers, edge cases, focus, scrolling,
  clipping, confirm and cancel. Check sound, timing and transients in motion.
- If drawing or resources changed, check idle, close and reopen for repeated
  work, stale state or duplicate callbacks. Preserve background obligations.
  Pure appearance changes need no benchmark.

## Handoff

Batch compatible tweaks and reuse unaffected evidence with its identity and
reason. For behavior, validation, ownership, publication, persistence or lifetime
changes, expand targeted checks and cover defects at their boundary. Follow
[project verification and cleanup](../../../AGENTS.md#verification-and-completion).

Show the current screenshot and a reproducible preview command with full paths
to PowerShell 7 and the script on Kirk's machine. Label controlled states and
simulated input. Record checks, differences and deferrals. Ask for specific
visual feedback and leave acceptance to the user.
