# Agent delegation

Use this guide only when delegation is explicitly requested. The lead remains
responsible for the combined result. [Project instructions](../../AGENTS.md),
applicable skills and user limits apply to every agent. An assignment cannot
expand permissions or authorize further delegation.

## Divide the work

- Keep closely coupled decisions and shared edits with one owner. Split out
  independent questions, isolated changes or requested independent reviews.
  Share existing findings when doing so preserves review independence.
- Give each agent a short brief with the outcome, constraints, relevant
  paths or symbols, allowed edits and checks, and where to stop. Pass along
  user decisions missing from the repository. Prefer fresh context when the
  brief suffices. Link to source and evidence instead of copying transcripts.
- Leave source files unchanged unless assigned edits. Give each edited file
  and test run one owner at a time. Agree on shared interfaces first. Follow
  [concurrency limits](../../AGENTS.md#concurrent-execution--user-preference-2026-11-29)
  and isolate run outputs. Flag conflicts and blockers promptly.

## Return and integrate

- Return findings or changes with file and symbol locations, checks and
  results, evidence paths, uncertainties and remaining work. Keep full
  diagnostics available at their source. For follow-ups reuse the agent's
  context while current and send only what changed.
- The lead reviews diffs and decisive evidence, resolves conflicts, checks
  affected interfaces and consolidates the final report.
  [Reuse valid evidence](TARGETED_VERIFICATION.md#reuse-evidence-2026-12-10)
  across assignments. Preserve independent reviews, required checks and
  [verification limits](../../AGENTS.md#verification-and-completion).
