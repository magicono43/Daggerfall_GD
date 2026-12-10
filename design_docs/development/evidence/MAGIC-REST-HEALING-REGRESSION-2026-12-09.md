# Rest after instant healing — regression repair

Started **7:45:25 PM EST (UTC−05:00), December 9, 2026**; estimated20–35minutes.
Initial worktree clean at `879c5bdc89f5f0c0cf74e516579781a8c53132c5`.
Godot4.7.2 `ed1daf0bf`, Windows; existing native dependencies unchanged.
The user reported the ordinary R action showing “Unable to verify rest conditions.
Required settlement needs recovery.” after an instant healing cast. The supplied
`2026-12-09_19-44.png` has SHA256
`C1656BDED15157FA271955E4AFE2BCEDC375D81E59121312860FEB305736A941`.
Investigation/repair follows the
[diagnose-regression skill](../../../.agents/skills/diagnose-regression/SKILL.md).

## Cause and correction

The required `magic-timed` rest guard reported revision0 for its valid, initially
empty state. TIME's participant contract requires a positive revision, so its
fail-closed validation classified rest eligibility as unverified. Instant healing
publishes no timed source and leaves that cursor unchanged. The same problem
also blocked rest before any casting. The cast was complete: no pending health
delivery and casting was quiet. There was no healing settlement to recover.

`git blame` identifies the zero revision projection in the initial continuous
timed-effect commit `4ddcbd18daef9ec5789e067f7803465adf5a079e`, December9,
5:10:25PM EST. It predates periodic effects. Earlier rest checks published timed
sources before admission and missed this empty-source state.

MAGIC now projects `_revision + 1` through `rest_query()`. Initial revision1 is
valid; the first real publication advances it again. The internal zero-based
cursor, current/native state and exhausted-cursor bound remain unchanged; their
maximum leaves room for this positive offset. TIME's validation and real casting,
pending-delivery and paralysis restrictions are preserved. No invented effect,
receipt history, save-format change, source-data change or balance change.

The maintained periodic fixture/launcher now has a focused `rest` course covering
this actual TIME/MAGIC boundary. It uses ordinary Explore PH, stock F/spellbook
Ready, R, sleep choice and duration confirmation, real casting/CHAR/TIME and
production scope teardown/reentry. Pool setup, seed, clock, encounter data and
input delivery are controlled; the fixture enemy is retired through its real
coordinator to isolate legitimate threat. This is automated production-handler
evidence, not a claim of physical hardware input or a whole-scene visual review.

## Focused verification

Commands, from the repository root:

```powershell
& ./main_project/tools/verify_magic_periodic.ps1 -Mode headless -Stage rest -TimeoutSeconds 240
& ./main_project/tools/verify_magic_periodic.ps1 -Mode rendered -Stage rest -TimeoutSeconds 240
```

All roots below are under `main_project/tests/.runs/` and retain exact fixture,
source/engine/classic identity hashes, results and logs.

| Run | Outcome |
| --- | --- |
| `magic-periodic-headless-6b820f84af204b43ac01214d8aba39b2` | Original reproduction:4 failures among31 assertions. Guard revision0, fresh R blocked, unfinished cast misclassified as unverified, and R after settled instant healing reproduced the exact reported popup. |
| `magic-periodic-headless-9bac47fd16bd4f949f542d9675deeb37` | After runtime repair,56 assertions with3 fixture failures: the added paralysis case lacked a learned grant. Actual fresh/healing admission and one-hour recovery passed. |
| `magic-periodic-rendered-8b9b6bba8f35491595a7acb8c2738b3c` | Same missing fixture grant,3 failures among59 assertions. Preserved separately from the product failure. |
| `magic-periodic-headless-f13e928adecb4564807e5b11125c1dda` | Final:58/58 passed. |
| `magic-periodic-rendered-4d8ac529aa7d43d4a64b81fc54cf9f36` | Final:61/61 passed. Reviewed `rest-after-instant-healing.png`: normal three-mode rest selection. |

The fixture correction explicitly grants its already-authored self-paralysis
spell through scenario DATA and stops dependent checks if casting fails. No
production caster validation was relaxed. Both final independent commands exited0
and rechecked their captured source/classic identities at completion.

Final coverage includes empty guard validity; fresh R; a real heal through the
stock book; ordinary restriction during windup; finished heal with no outstanding
work or timed source; all three rest modes eligible; an actual hour of sleep,
magicka recovery and no replayed healing; real paralysis restriction and expiry;
advancing guard revision; fresh-scope reset/reentry; production teardown. Rest
inspection changes no calendar, vital pool or RNG state. No script/resource-leak
diagnostic appeared. Headless emitted only the known Windows root certificate
store diagnostic; rendered stderr was empty.

## Limits and retention

This repair leaves parent IMP-039/058, other spell families and their integrations
open. Comprehensive feature/project/regression/corpus/platform checkpoints and
Windows debug/release exports are **deferred, awaiting explicit user instruction
and authorization**. None was run or counted as passing.

Cleanup/final evidence checks are recorded in
`main_project/tests/.runs/rest-heal-regression-dev/`; reports and original failures
remain at the paths above. See the [cleanup policy/record](../RUN_ARTIFACT_CLEANUP.md).
All five owned launchers returned; ordinary engine/decoder inventory was empty.
Strict path/no-reparse checks, a written deletion plan and verified input archives
preceded removal of97 disposable files /1,853,807 logical bytes. Independent
verification checked85 archive members and41 retained evidence hashes, absent
payload directories, all captured inputs for both final runs, document links and
the original four product failures. The five compacted roots retained51 files /
668,518 logical bytes /733,272 allocated unique bytes at measurement, excluding
the small audit directory. No full build/export, unrelated root or player data was
removed. Changes remain uncommitted for user review.

Completed **8:01:25 PM EST (UTC−05:00), December 9, 2026**; elapsed16minutes.
