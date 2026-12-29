# Stealth practice — current state and temporary delivery

**December 29, 2026.** [Playtest E](evidence/M3-PLAYTEST-01-E-2026-12-29.md)
checks current population saves and Rest. Visit departure releases the old
roster's observations but preserves both player-minute cursors. A zero
award still closes the minute. An eligible sleep may consume the bank
without resetting either cursor. The December 2 formats below describe
that delivery. The current scheduler also carries relevance in sensing v3.

User authorization: 2026-12-02, implement the previously deferred sensing-practice
lifetime change and correct directly related issues. Follow the
[state lifetime policy](STATE_LIFETIME_POLICY.md). Work started **21:48:06 EST
(UTC−05:00)** on clean `0908fb4`; changes remain uncommitted.
Completed **22:11:02 EST (UTC−05:00)**, approximately 23 minutes.

## What remains and why

| Owner | Current state | Temporary work | Release condition |
| --- | --- | --- | --- |
| NPC sensing | `_practice_cursor`: last reported player game minute + 1; zero before any report | `_practice_pending`: one request for the first genuine player roll that minute | CHAR accepts the exact award and `release_perception_practice` succeeds |
| CHAR | Skill practice total and `stealth_practice_cursor`: last awarded minute + 1 | `_perception_pending`: one exact request/result outside the actor record | Bound NPC consumer releases the delivery |

The cursors prevent another observer, late delivery or same-minute native Load
from awarding the use twice. They are constant-size admission state, overwritten
by the next applicable minute; they do not contain earlier requests or awards.
They end with their actor/session. There is no collection indexed by past minute,
4,096-report limit, checkpoint prefix, hash chain, replay or compaction process.

Current per-pair Stealth/illusion results still serve detection cadence and
skipped-minute reuse under NPC-010. Applicable observations, pursuit memory,
hostility and alert state retain their existing gameplay purpose. This increment
changes practice delivery storage, not concealment/detection mechanics or RULE
probabilities. First qualifying observer order, DATA-configured amount and CHAR's
published practice cap are preserved. Bypasses/reused rolls award no extra use.

## Commitment, recovery and rejection

An actual player roll creates at most one unfinished report. CHAR commits the
award and current minute atomically, retaining its exact result for a lost return.
NPC accepts that result, asks CHAR to release, then removes its own request.
Duplicate calls while pending return the assigned result; closed/obsolete calls
fail current admission. A capped or zero-use award completes the same release path.

Failed preparation, acknowledgement or release preserves only that unfinished
work. A new sensing interval must settle it before advancing sensing clocks or
sampling another minute, preventing a pending-report queue. A delivery latch
rejects recursive provider callbacks. Retirement clears both scoped copies and
cannot finish an award in a replacement scope. A committed award can still be
acknowledged after later death; living checks apply before a new award, rather
than stranding an already-committed result.

## Native SAVE and callers

CHAR uses **`char-native-v4`**; sensing uses **`sensing-native-idle-v2`** or
**`sensing-native-live-v2`**. The enclosing combat format remains v2. Current
player totals/cursor and sensing cursor are saved directly; neither owner saves
the temporary report/result. Pending delivery rejects capture until it settles.
CHAR rejects the old `perception_practice` table and sensing rejects old `practice`
tables/formats. No old-save migration is supplied or required by this task.

Aggregate native validation now checks cursor agreement, including walking-only
capabilities, instead of requiring matching completed reports. Actual session and
ITEM participant registration both expect CHAR v4. Current M2 activity tests and
sensing retirement assertions use the new interfaces. The original audit's
deferred note is explicitly superseded; current planning/contracts no longer
describe this path as unimplemented legacy accumulation.

## Targeted owner checks

`Godot 4.7.2 --headless --audio-driver Dummy --path main_project --script
res://tests/stealth_lifetime_cases.gd`: **72 checks, zero failures, exit 0**.
The maintained course uses real NPC/CHAR delivery, seeded NPC RNG and native
sensing validation/hydration. DATA lookup, CORE readiness, TIME endpoints,
relationships and geometry are controlled. It exercises:

- Two observers, same-minute repeats, slow odd-minute reuse and fast bypass.
- Lost acknowledgements, assigned-result retry, new-interval blocking, release
  faults, recursive callback rejection and retirement during provider delivery.
- 5,000 further eligible practice minutes beyond the old 4,096-report boundary,
  with no completed reports or temporary-work accumulation.
- Native sensing round-trip, same-minute Load deduplication, next-minute award,
  malformed/old payload rejection and cross-owner cursor disagreement.
- Configurable award amounts, CHAR caps, zero-use policy and completion of a
  committed award after later death.

The final run reported no resource leaks. The known Windows root-certificate-store
warning appeared; it is unrelated to this state path.

## Stock native integration checks

`res://tests/m2_stealth_cases.gd` uses stock M2 entry, the complete current adapter
composition, real declared RULE dispatch/RNG, actual CHAR, stock Save and native
reconstruction in a separate process. Only the test clue/context and eligible
sample timing are controlled; this does not qualify rat geometry/detection feel.

| Independent execution | Writer | Cold reader | Result |
| --- | --- | --- | --- |
| Headless, isolated fresh root | 29 | 23 | Passed, exits 0 |
| Rendered, isolated fresh root | 29 | 24 | Passed, exits 0 |

Both modes save actual Stealth practice with no minute-report tables, reject a
cursor mismatch and malformed/old CHAR state, restore all seven captured owner
projections, and reject a same-minute reaward after cold Load. No successful
entry/SAVE provider is substituted. The rendered run used the final production
source; the later owner-test additions cover caps/zero-use/death retry without
changing that production source.

Maintained invocation: `main_project/tools/verify_m2_persistence.ps1 -Mode headless
-Stealth` (or `-Mode rendered -Stealth` as a separate execution). It selects only
these two stages. Its current output root is `tests/.checks/`, also accepted by
the confined fixture boundary and ignored by Git. This avoids inspecting the old
`.runs` tree; it does not loosen confinement to arbitrary player storage.

Compact reports/source identity are retained under
`main_project/tests/.checks/stealth-20261202-headless/` and
`main_project/tests/.checks/m2-persistence-rendered-67c5549673fe4aab978d86c0cc22d635/`.
Disposable user/roaming storage and an unnecessary generated screenshot are removed
after both processes exit. No `.runs` contents, historical evidence or large
reference/data directories were inspected. External classic data stayed read-only.

## Script and documentation checks

Stock startup and both new GDScripts parsed successfully; the real headless/rendered
launches also loaded them through the stock shell. PowerShell launcher parsing and
`git diff --check` passed. All 14 local Markdown links in added text resolved.
A scoped production-script scan found no old CHAR v3/sensing v1 schema consumers
or completed practice-table readers.

## Scope limits and deferred gates

This closes the specific practice-history follow-up. It does not rewrite unrelated
ITEM/progression owners or resolve NPC retired-contact provider integration.
Existing parent acceptance and M2/full-provider gates remain unchanged. Broad
regression/performance/platform sweeps, comprehensive qualification and Windows
exports remain **deferred, awaiting explicit user instruction and authorization**.
