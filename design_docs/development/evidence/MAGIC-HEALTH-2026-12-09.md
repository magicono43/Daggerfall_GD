# Immediate healing/damage — execution ledger

User authorization: actual healing and damage connected to casting/shared NPC
hooks; the user explicitly chose a small ordinary PH starter spellbook/loadout.
Start: **December 9, 2026, 8:23:32 AM EST (UTC−05:00)**. Initial worktree was
clean at `45e5b897739535c1c183170d04009425db7edbac` (the previous casting
delivery was committed by the user).
Godot 4.7.2 `ed1daf0bf`, Windows; changes remain uncommitted.
End: **December 9, 2026, 10:00:10 AM EST (UTC−05:00)**. Bounded implementation, targeted checks,
review instructions and owned-run cleanup are complete; user acceptance remains open.

Immediate healing/damage is implemented and targeted-verified for review. See the
[current owner contract](../MAGIC_IMMEDIATE_HEALTH_CONTRACT.md). This is the
immediate-health subset of IMP-058 admission / IMP-034 vitals, not parent or
milestone completion. No autonomous AI casting, timed families, complete defensive
engine or source-catalog/comprehensive/export qualification is claimed.

## Development findings

- The ordinary kit originally authorized equipment profiles only. A carried
  spellbook needed an explicit ITEM-owned supply profile, collection type,
  capacity admission and native representation; merely granting learned entries
  would leave the stock item-access requirement unsatisfied.
- The initial entry failures preserved a truthful failure instead of publishing
  partial play. The construction-pool boundary now admits the explicit supply
  profile while ordinary construction/random generation remains equipment-only.
- The first real heal reached CHAR and correctly restored zero at full health,
  retaining payment. Wound setup initially had performed MOVE custody outstanding;
  the fixture now settles it through the actual activity boundary before its
  separate typed setup request. Wounded healing then passed.
- A new fixture inference error stopped parsing; its exact owned process was
  stopped normally, the failed logs retained, and the typed declaration repaired.
- Completed health/roll/request work is released after its consumer finishes.
  Technical retry retains the same request/result, not a cumulative action log.
  NPC reaction delivery remains retained until MAGIC acknowledges that consumer.
- Fresh-process restoration initially exposed a fixture profile error: its mod
  was enabled for that process only. The writer/reader now persist that explicit
  profile in disposable storage through the real startup choice. Required-rule
  rejection was correct; no live-content adoption workaround was added.
- A post-load wound helper was not an authorized restored CHAR source. That
  unnecessary setup was removed; real native continuation and death tests use
  supported restored owner state.
- The rendered inventory check initially used I instead of the stock B binding.
  The corrected check exercises B and the actual Misc filter handler. Existing
  visual audio initialization remains in `bind`; current real damage drives the
  existing hurt cue without a new AV receipt history.
- An attempted absorption fixture using authored NPC spell lists was correctly
  rejected by the current noncasting population closure. Those guards remain
  intact. A separate data-only fixture instead patches the actual player career
  flag and proves the real self-absorption/refund boundary. Ordinary NPC data and
  the Explorer's career flags remain unchanged.
- The old selector preview expected an empty book and unavailable controller
  Ready. Its maintained preview now expects the two real starter entries, actual
  carried-book access and ranged readiness awaiting fresh gameplay input.

## Targeted results and freshness

Complete ordinary adapters and classic inputs are used; only explicit fixture
data, pool setup and NPC decisions/grants are controlled. The health executor,
casting, CHAR intake, geometry, native coordination and HUD are production paths.

Commands use Godot 4.7.2 with isolated APPDATA/LOCALAPPDATA and GUID `.runs` roots.
Each launcher records HEAD, engine/runtime/native-library hashes, fixture and
selected classic hashes, and checks unchanged inputs on return. The only benign
engine message excluded from failure is the host root-certificate-store warning.
There are no script/resource errors in the passing results.

| Focused command | Actual result / report |
| --- | --- |
| `verify_magic_health.ps1 -Mode headless -Stage native` | **161 writer +21 fresh-reader assertions passed**; [writer](../../../main_project/tests/.runs/magic-health-headless-6ce2dce66c2d4ad7b0e5a10a8efeef15/native-result.json), [reader](../../../main_project/tests/.runs/magic-health-headless-6ce2dce66c2d4ad7b0e5a10a8efeef15/native-reader-result.json) |
| `verify_magic_health.ps1 -Mode rendered -Stage native` | **163 writer +23 fresh-reader assertions passed**; [writer](../../../main_project/tests/.runs/magic-health-rendered-54c9b5310f4d4b39b473596e73390b07/native-result.json), [reader](../../../main_project/tests/.runs/magic-health-rendered-54c9b5310f4d4b39b473596e73390b07/native-reader-result.json) |
| `verify_magic_health.ps1 -Mode rendered -Stage mod` | **143 assertions passed**, including published innate fire immunity and no admission draws on early immunity; [report](../../../main_project/tests/.runs/magic-health-rendered-fce9d85d1fb94b5db596b7109f631555/mod-result.json) |
| `verify_magic_health.ps1 -Mode headless -Stage absorption` | **46 assertions passed**, including actual refund5, second damage7, only two magnitude draws and no refund beyond debit; [report](../../../main_project/tests/.runs/magic-health-headless-dc99ab64934b4a94b2e2655157d57a0c/absorption-result.json) |
| `verify_magic_health.ps1 -Mode headless -Stage invalid` | **8 assertions passed**: invalid operation, mismatched school and missing model reject without partial MAGIC publication, repaired candidate validates; [report](../../../main_project/tests/.runs/magic-health-headless-85cbbf0bdec14f8092c732ee8457faf7/invalid-result.json) |
| `verify_magic_health.ps1 -Mode rendered -Stage basic` | **34 assertions passed** with ordinary two-spell PH and no qualification package; [report](../../../main_project/tests/.runs/magic-health-rendered-7d43d76916a24945891d772c16d67788/basic-result.json) |
| `verify_magic_casting.ps1 -Mode headless -Stage native` | **218 writer +21 fresh-reader assertions passed** for the directly affected controlled receiver/API regression; [writer](../../../main_project/tests/.runs/magic-casting-headless-a08df55c7c924578985729d4db9fdd6e/native-result.json), [reader](../../../main_project/tests/.runs/magic-casting-headless-a08df55c7c924578985729d4db9fdd6e/native-reader-result.json) |
| `verify_magic_selection.ps1 -Mode headless -Stage preview` | **37 assertions passed**, including actual starter-book access, stock selectors/remapping, simulated controller Ready and cancellation; [report](../../../main_project/tests/.runs/magic-selection-headless-61b1c5d449684579bba513ba6da6e796/preview-result.json) |

The native runs cover actual wounded/full health, current cost/practice, authored
entry order, chance failure, safe prepayment rejection, lost-intake return,
lost-NPC-consequence acknowledgement, no duplicate mutation/draw, receipt release,
touch/area physical qualification, NPC own-level healing, real projectile damage,
NPC defeat and terminal player death without a later heal reviving the player.
They save current health/book custody plus already-paid flight, reject changed
required rules and obsolete tickets, and resume in the same and a fresh process
without synthetic effects, admission draws, payment or practice on load.

The NPC route is selected from real nearby resident pairs using the actual native
sweep; observed caster `enemy-13` to target `enemy-12`, squared distance
51.2885131835938m². It uses explicit coordinator grants/free-NPC payment and fixture
cost/save modifiers; it establishes the shared real receiver and consequences,
not baseline AI spell choice, naturally learned grants or source spell balance.
The fixture's 10m touch/area radii are explicit mod values; ordinary PH remains
3m/4m. Ordinary baseline NPC innate defenses are explicitly neutral unless authored.

Final headless native measured **1,000 health compatibility point queries in
65,934µs**, with one unchanged MAGIC index build, using the complete adapter
composition and current classic data volume. Rendered native measured73,477µs.
Its startup health adapter copy/validation cost was5,350/112µs within a15,274,502µs
complete preparation. These are observations, not invented performance budgets
or broad scaling/stress qualification. No whole catalog is cloned for those
health point queries.

Reviewed captures: [actual healing and HUD hands](../../../main_project/tests/.runs/magic-health-rendered-54c9b5310f4d4b39b473596e73390b07/real-healing.png)
and [ordinary carried book in Misc](../../../main_project/tests/.runs/magic-health-rendered-7d43d76916a24945891d772c16d67788/starter-spellbook.png).
The book currently uses the stock inventory's text fallback. Traveling spell/
impact VFX and dedicated effect audio remain open. These rendered/simulated-input
observations do not establish physical-device or human acceptance.

All passing rows use the same final first-party runtime/content/native inputs.
Later fixture changes add isolated absorption coverage and Misc-tab assertions;
the last selector-only change updates its preview expectations/controller Ready
for the now-real starter loadout. It changes no inherited helper or health/casting
case. Source-freshness evidence records those fixture-only differences; earlier
passing cases are reused in that verified scope. Earlier development failures
remain in the exact owned-root manifest rather than being counted as passes.

## Remaining gates

| Gate | Status |
| --- | --- |
| Immediate-health focused checks and human review instructions | Passed in the recorded scope; [human review](MAGIC-HEALTH-REVIEW-2026-12-09.md) provided |
| Human review / user acceptance | Pending |
| Full IMP-058 defenses/lifetime and remaining IMP-034 families | Not delivered by this bounded slice |
| IMP-041 autonomous enemy casting/grant selection | Pending real AI integration |
| Full source-catalog qualification | Deferred, awaiting explicit user instruction and authorization |
| Comprehensive regression/stress/platform checkpoint and every Windows export | Deferred, awaiting explicit user instruction and authorization |
| Parent IMP-033/034/058, PH-12/27 and M3 | Open |

## Cleanup and completion

Compacted **22 exact owned inactive roots** after every launcher returned and
ordinary engine/decoder inventory was empty. Removed275 files /8,590,866 logical
bytes after verifying251 archived unique-input members and203 retained evidence
hashes. Independent post-cleanup verification checked archives, evidence and
absence of disposable payloads. Retained224 files /4,352,357 logical bytes in
those roots, excluding the small shared audit. Allocated storage is unmeasured.
Original failures, source/fixture identities, native/mod/settings inputs, reviewed
captures and compact logs/reports remain. No full build/export was created or
retained. Exact containment/no-reparse checks guarded removal; no unrelated roots,
player storage, reference/base/external data or installed library was removed.

Audits are in `main_project/tests/.runs/magic-health-dev/`: three deletion plans,
cleanup results and independent `cleanup-verification.json` /
`casting-cleanup-verification.json` / `selection-cleanup-verification.json`,
`source-freshness.json`, exact manifests and `absorption-source.json` (read-only
CLASS16 identity). The metadata-only `.runs` retention sample is23,328,943,546
logical bytes /173,679 files with no reparse traversal. Its eight largest older
consumers remain protected in `retention.json`; no historical content audit or
deletion was performed. Final `git diff --check` passed. Changes remain uncommitted.

Implemented scope: DATA policy/models and pure RULE math, MAGIC execution and
native flight, CHAR defender/intake, NPC current consequence, HUD/existing hurt
presentation, actual ITEM starter book and authored PH learned grants, maintained
targeted fixtures/launcher and affected current task/contracts. No new library,
native build option or media/runtime dependency was introduced. Human acceptance
and all remaining gates above are open.
