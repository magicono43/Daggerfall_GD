# IMP-020 — Mod-support repairs and reevaluation, 2026-11-29

**Outcome: F1–F3 repaired; focused reevaluation passed. No remaining defect was
found in the rechecked paths.** This follow-up addresses F1–F3 in the
[review](IMP-020-MOD-SUPPORT-REVIEW-2026-11-29.md), authorized by the user's request
to fix the listed issues and reevaluate afterwards. The earlier read-only review
scope is historical; this request authorizes these production repairs and their
maintained regression coverage. It does not authorize the deferred comprehensive
checkpoint or exports.

Start: **2026-11-29 12:51:47 EST (UTC−05:00)**. Estimate: 25–45 minutes.
Base revision: `331858d4de54873fc07fa96ef0332c6f0061fea0`, with the preceding
review/tracking documentation changes preserved. No agents, other chats, branch
changes, commits or pushes were used. The user retains acceptance and GitHub
Desktop commits.

## Repairs and reevaluation scope

| Finding | Repair | Maintained evidence |
| --- | --- | --- |
| F1: malformed interval divisor publishes | DATA checks all divisor/floor types and ranges before conversion or interval-envelope arithmetic. Valid policies retain the same calculation. | Actual malformed folder-package patch must produce an invalid candidate, active ticket -1 and zero monitored script errors. A 56-case matrix covers object/array/null/bool/string/negative/fractional values across eight arithmetic-policy operands without script errors. Existing ordered-interval/positive-animation bounds remain. |
| F2: hidden global sensing stock dependency | Sensing preflights each actual observer's resolved profile before changing elapsed time/memory, then uses its cached profile during observation. There is no unreferenced global stock query. Alert queries use each retained contribution's captured decay and work with empty rosters. | All sensing-derived courses publish a reordered complete profile replacement with no stock and explicitly map shipped/course-added archetypes by stable ID. Existing package/loose precedence assertions now apply to `course-sight`; real registered actors observe through that resolved policy. A real package legacy omission fails reference validation; direct legacy mapping checks also remain. Empty-roster alert and interval checks are maintained. |
| F3: permanent Speed zero crosses publication | Archetype DATA validation requires permanent Speed 1..1,000,000, matching the existing CHAR/COMBAT timing contract. Other attributes retain 0..1,000,000. Live Speed zero remains supported. | An actual package with authored Speed zero blocks publication, repairing the package restores readiness, and a distinct Speed-one archetype constructs through real NPC/CHAR/ITEM/LOC/MOVE. Its actual CHAR projection and COMBAT update without intent must succeed. Pure timing coverage retains positive animation at live Speed zero; that assertion is not a real MAGIC debuff test. |

No baseline stock value, identity, schema version, gameplay policy, random stream,
native dependency or SAVE behavior was changed. The supported-domain correction
rejects previously accepted unusable zero permanent Speed; it does not clamp or
silently rewrite it. General registry error-monitoring hardening remains the
original optional improvement; these repairs remove the identified unsafe adapter
arithmetic rather than broadening the shared registry implementation.

The construction, sensing and commitment contracts document these exact boundaries.
The existing four increment acceptances and original review/audit history retain
their original scopes.

Changed implementation: `main_project/scripts/data/enemy_attacks.gd`,
`scripts/data/enemy_archetypes.gd` and `scripts/npc/sensing.gd` under that project.
Maintained coverage changes are `tests/attack_cases.gd`, `tests/sensing_cases.gd`
and the attack/sensing/movement assertion inventories. No production movement,
CHAR, ITEM, geometry, settings or COMBAT settlement code was changed. The three
contracts and task/backlog/readiness tracking are synchronized with this evidence.

## Targeted verification ledger

Windows Godot **4.7.2**, real current adapter composition, disposable storage and
the guarded read-only `C:/Games/Daggerfall/arena2` source. The maintained launchers
use `-TimeoutSeconds 300`. Focused commands run sequentially. Source/input hashes,
expected/actual assertions, native/bank identities, classic source hashes and
original diagnostics belong to each report. No inventory was weakened or shortened
for final qualification.

The local [driver](../../../main_project/tests/.runs/imp020-mod-support-repairs/qualify.ps1)
and its [qualification ledger](../../../main_project/tests/.runs/imp020-mod-support-repairs/qualification.json)
pin the exact commands; the frozen-input manifest pins the changed executable/test
inputs. Each row invokes `verify_<mode>.ps1 -Suite <suite> -Fixture <suite>-v1
-ClassicSource C:/Games/Daggerfall/arena2 -TimeoutSeconds 300`.

| Focused selection | Result | Report |
| --- | --- | --- |
| enemy-attacks, headless | **175 passed** | [report](../../../main_project/tests/.runs/verification-headless-4b52a6a8a54c4471a2c71f96f7634a39/report.json) |
| enemy-attacks, independent rendered | **181 passed** | [report](../../../main_project/tests/.runs/verification-rendered-22c0a82f6cee4db39e1b9beda5ad3757/report.json) |
| npc-sensing, headless | **159 + 3 fresh-process checks passed** | [report](../../../main_project/tests/.runs/verification-headless-399a9312c3ef4f69853d8b9c5fb57cfa/report.json) |
| npc-sensing, independent rendered | **161 + 3 fresh-process checks passed** | [report](../../../main_project/tests/.runs/verification-rendered-072ba5622417409194193fed6fc8b2e2/report.json) |
| npc-movement, affected-owner headless | **146 + 4 fresh-process checks passed** | [report](../../../main_project/tests/.runs/verification-headless-ca047dcac1bc40469cc93635d4000d07/report.json) |

Counts overlap across inherited courses and modes; they are not unique combined
gameplay assertions. Final commands passed their complete maintained inventories,
with no unexpected script/leak diagnostics. The existing certificate-store
diagnostic retains its runner-allowlisted meaning. These are focused checks, not
the deferred comprehensive checkpoint.

The [source audit](../../../main_project/tests/.runs/imp020-mod-support-repairs/source-audit.json)
confirms that **each** final report matches all **1,087 recorded source hashes**
and **five project/native/bank input hashes** in the final workspace. Executable
and maintained test inputs remained frozen throughout the final sequence. Each
course uses guarded classic read handles; the final attack headless report alone
records 134 classic files with identical before/after hashes. Original reports
retain the complete input identities and access proof.

The [rendered attack capture](../../../main_project/tests/.runs/verification-rendered-22c0a82f6cee4db39e1b9beda5ad3757/project/tests/.runs/scenario-1/attack-course.png)
was inspected: actor/source/intended target, positive wind-up/recovery, marker,
interval and controlled outcome diagnostics remain readable. Three controlled
receipts and the simulated-input/no-real-damage labels are visible. This is not a
physical-device or real damage qualification.

For the affected shared sensing path, the full-composition 34-NPC-plus-player
attack course's ten updates measured **0.723548 s headless / 0.748023 s rendered**.
The earlier review reused a 0.716961 s headless observation. The course now has
new regression setup and profiles, so this is a bounded cost observation rather
than an exact controlled benchmark or invented performance budget. The source
trace still uses cached point profiles, with linear observer preflight and no
whole-catalog copying or graph reconstruction on queries. Most actors are
attack-disabled; active population/full entry remains unqualified.

Development failures are preserved separately. The first headless run stopped at
one assertion because fixture mappings for course-added archetypes preceded their
additions; the mappings now sort after `slots.json`. The second ran 174 assertions
but failed the new no-intent assertion because its follow-up query was made while
the fixture's simulation hold was active. The corrected assertion examines the
actual COMBAT update's per-actor `no_intent` outcome. Its later-added legacy test
also made that earlier run inventory-incomplete. Neither run is a final pass.

## Reassessment and remaining obligations

The reevaluation follows the changed definitions through real package discovery,
validation, precedence, locked publication and the actual sensing/construction/
COMBAT consumers. F1 is closed by explicit rejection without script defaults;
F2 by actual no-stock observations plus strict legacy-reference and empty-roster
checks; F3 by pre-publication rejection plus actual positive-boundary construction
and COMBAT behavior. Original documented limits remain: controlled resolution/effect/
door providers are not real damage, MAGIC or door mutation; neutral capsules do
not qualify custom meshes/art; retained in-memory state is not native SAVE.
Native code, reference/classic/base data and active user settings/mods remain
unchanged. No new library, executable script runtime or speculative mod API was
introduced.

| Deferred obligation | Status |
| --- | --- |
| Comprehensive IMP-020/project checkpoint; broad regression/stress/platform sweeps; Windows debug/release checkpoint exports | **Still require separate explicit manual user permission.** This repair request and its focused checks do not authorize them. No gate waived or counted passed. |
| Real IMP-019/041 damage/material/component route, COMBAT-012 displacement | Open real-owner integrations. |
| IMP-034/064 MAGIC concealment/protection/restrictions | Open. |
| IMP-042 door locks/holds/mutation/links/occupancy/noise | Open. |
| IMP-021 corpse/loot, IMP-029 quest death | Open. |
| IMP-023/native NPC/equipment SAVE, coherent partial operations and independent released attacks | Open. |
| WORLD population/streaming/full entry and active-population performance | Open; the 34-NPC-plus-player course still has most attacks disabled. |
| Physical-device qualification, user parent acceptance and M2 | Open. Simulated fixture input and bounded increment acceptance do not close these gates. |

## Cleanup and completion

All five final commands returned successfully before cleanup. An ordinary
non-elevated process check found no Godot/Startup/FFmpeg activity. The exact seven
owned roots (two failed development runs and five final runs) were checked for
containment, reparse points and explicit retention markers before compaction.
Unknown/different payloads were archived; copied runtime payloads were removed only
after matching authoritative originals. No unrelated root or previous human-review
build was touched.

The [cleanup summary](../../../main_project/tests/.runs/imp020-mod-support-repairs/cleanup-summary.json)
records **12,775 files / 1,504,669,055 logical bytes removed**, with **10,276 source
archive entries** independently SHA-256 verified and **332 child evidence files**
retained at their original paths. Original reports, failed assertions, typed
fixtures, logs and reviewed captures remain. A final sample across these roots
and the repair evidence directory found **389 files / 67,231,748 logical bytes**;
no copied DLL, executable, PCK or bank remained. Source archives are compact
evidence, not runnable builds. No allocated-space claim or unrelated historical
artifact sweep was made; the pre-existing retention backlog remains outside this
targeted cleanup.

All eight frozen executable/test inputs still matched after cleanup. The task,
backlog/readiness records, three contracts and original review's follow-up pointer
are synchronized. Review/repair document links resolve and `git diff --check`
passed. Acceptance/audit history is preserved and all changes remain uncommitted
for GitHub Desktop review.

**End: 2026-11-29 13:16:40 EST (UTC−05:00); elapsed 24 minutes 53 seconds.**
This completes the authorized repairs and focused reevaluation; the separate
comprehensive-qualification authorization and real-owner/parent/M2 gates remain
open.
