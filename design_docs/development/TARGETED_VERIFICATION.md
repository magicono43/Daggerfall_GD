# Targeted verification and evidence

Use the applicable sections for checks, repairs and handoffs. The
[authorization and scope rules](../../AGENTS.md#verification-and-completion)
control all execution, including required gates. Documentation-only edits
need only text, link and skill checks.

## Start small (2026-12-10)

1. Check current interfaces and launchers before reusing commands or tests.
   Exercise changed behavior and directly affected callers through production
   interfaces, with disposable storage and controlled seed, clock and input
   where relevant. Include authorized automated and manual checks.
2. Smoke test invocation, setup, resources, preconditions and the intended
   branch at the smallest meaningful owner/interface before long navigation,
   gameplay, simulation or cold loads. Check stock counts and cache assumptions
   when content or shared providers change. Stop dependent assertions on setup
   failure. Distinguish fixture and product defects without weakening either test.
3. Isolate failures in short maintained reproducers. Prefer selectable stages
   sharing assertions for a single validator, callback or persistence join.
   Fix and retest faulty setup there. Batch compatible repairs, pass the small
   checks, then run the affected real course. Preserve success, rejection,
   interruption, repeat, retry and restore assertions as specified.
4. Use independent headless and rendered commands under IMP-003/DEV-014 for
   the applicable delivered scope. Check affected frame, presentation and
   playback behavior in a focused render. Keep required separate-process
   restores. Controlled fixtures prove only their boundary. Preserve named
   ordinary-entry, real-provider and milestone checks.

## Launch cache requalification

Run `& ./main_project/tools/requalify_launch_cache.ps1` from the repo root
after final edits to any file in [shipped_cache.gd](../../main_project/scripts/data/shipped_cache.gd)'s
`GENERATORS` list (including comments), changes to the list, or a reported
generator mismatch. Skip unrelated work. A matching LF-normalized fingerprint
returns `SKIP` without a copy or engine launch. Record it as a match only.

The [tool](../../main_project/tools/requalify_launch_cache.ps1) runs the
[launch checks](../../main_project/tools/profile_launch.ps1) on a mismatch.
Before updating `GENERATOR_HASH`, it compares fresh and canonical contents,
original digests and packet sizes and hashes, then tests an isolated candidate
for cold writes, fresh-process hits, source rejection, independent fallback,
failed writes, repair, reopening and mod/loose precedence. It checks input
identity and confirms the update with headless stock and rendered cache runs.

Record the digest and `qualification.json` path. Reuse only successful runs
with `closed.json`. Investigate failures without hand-editing pins or weakening
checks. A failed confirmation restores the prior file if unchanged.

After a hard stop, rerun the command. Wait for any surviving launch child.
The tool reconciles `main_project/tests/.runs/launch-cache.pending` before
checking for a match, restores only a verified unconfirmed pin and starts
fresh if needed. Add `-RecoverOnly` to stop after recovery. Give interrupted
runs no credit. Preserve conflicting edits, legacy or damaged markers and
backups for investigation. Never delete a marker to force a skip. Apply the
normal inactivity and retention rules to any abandoned copy.

## Read verification output

Keep the runner's exit, status, mode, stage, counts, new warnings, failures and
evidence path. Use the default summary. For diagnosis, read the relevant saved
report or log with [show_verification.ps1](../../main_project/tools/show_verification.ps1)
before loading full files or repeating a run. [Examples and output levels](../../main_project/tests/README.md#inspect-saved-verification-output)
cover missing evidence, grouped diagnostics and detailed comparisons. Follow up
on omitted entries, unexpected messages and truncated values relevant to the
change. Check raw evidence for any required observation missing from the summary.
An offline view cannot qualify a run, replace required visual review or change
the checks, modes or evidence to retain.

## Compare costs

For targeted or architectural work prefer a matching [local profiling selector](PERFORMANCE_ENGINEERING.md#local-profiling).
Reuse owner assertions and traces. Pair new bounded, opt-in counters with
useful results. Compare completed reports offline with matched inputs and
capture settings. Separate manual hitch windows, matched timings and population
growth. Never invent timing budgets. Profiling tools grant no extra authority.

## Reuse evidence (2026-12-10)

- Keep one compact ledger in the existing progress record. Record checks,
  expected and actual results, relevant code and working-tree changes, build,
  fixtures, data, dependencies, configuration and open gates. Identify skipped
  or unavailable checks. Never count failed, interrupted, incomplete, missing
  or invalidated evidence as passing.
- For each change identify affected observations and why. Check behavior,
  callers and inputs. Reuse unaffected passes under their original identity
  with the reason. Never present older evidence as a run of the latest build.
  A shared filename, new commit or whole-file hash, documentation edit or late
  review fix alone does not require a rerun.
- Add focused evidence for changed boundaries. Rerun affected modes and restore
  cases when behavior changes. Repeat a long course only if the change or an
  unresolved failure can invalidate observations. Intermediate edits do not
  automatically trigger all modes and restores. Reuse compatible saved
  generations for reader checks under matching formats and definitions.
- Recheck prepared artifacts against required inputs and expected outputs.
  Rebuild or revalidate stale executables and artifacts when inputs change.
  Reused evidence cannot make an outdated build current.

## Isolate runs and retain evidence

Follow [concurrency rules](../../AGENTS.md#concurrent-execution--user-preference-2026-11-29)
even for separately authorized checkpoints. Large imports/builds, exports,
full-catalog suites, heavy rendering, media and stress runs compete for resources.
Overlap lightweight independent work when practical. Reduce overlap for CPU/GPU,
memory or disk pressure. Isolate storage/output roots, fixture environments and
logs. Preserve exact source/input identities. Concurrent modes still require
independent commands and evidence.

Record each exact root when its job starts. Follow the
[current cleanup procedure](RUN_ARTIFACT_CLEANUP.md#default-retention-policy)
within standing authorization. No repeat task-level approval is needed.

- Qualify only candidate roots. Check containment, no reparse points, inactivity
  and evidence preservation. Prefer owned-child exit evidence and reliable
  non-elevated activity checks. Never remove active or uncertain outputs.
- Preserve compact reports/logs, identities, necessary reviewed captures and
  unique inputs, using verified recoverable archives where appropriate. Remove
  reproducible copied projects, exports, dependency copies and caches after use.
  A report link alone cannot justify a full build. Active debugging/review
  exceptions need a purpose and expiry.
- Reading old evidence or matching a prefix confers no ownership. Cleanup grants
  no authority to run tests or exports for regeneration, bypass permissions or
  remove authoritative files, installed tools or external data.
- Report this task's retention. Measure allocated bytes
  only when needed. Historical reports, global warnings and the 8-GiB trigger
  remain separate backlog. Reuse a relevant inventory with date and limits or
  leave global size unmeasured without blocking delivery.
